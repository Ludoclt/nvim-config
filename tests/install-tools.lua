-- Install every Mason package this config asks for, synchronously, then quit.
-- Run by scripts/smoke-test.sh so that the language server checks do not race
-- Mason's background installs:
--   nvim --headless -c "luafile tests/install-tools.lua"

-- Packages whose download may fail upstream without failing the run: the
-- registry pins jdtls to an Eclipse snapshot that gets deleted after a while.
-- The checks that need them are skipped, see t.has in tests/smoke.lua.
local optional = { jdtls = true }

local function main()
  require("lazy").load({ plugins = { "mason.nvim", "mason-lspconfig.nvim" } })
  local registry = require("mason-registry")

  local wanted, packages = {}, {}
  local failed = {}
  local refreshed = false
  local function install_all()
    -- The server -> package mapping comes from the registry: build it now.
    local to_package = require("mason-lspconfig").get_mappings().lspconfig_to_package
    for _, name in ipairs(LazyVim.opts("mason.nvim").ensure_installed or {}) do
      wanted[name] = true
    end
    for server, opts in pairs(LazyVim.opts("nvim-lspconfig").servers or {}) do
      local enabled = opts == true or (type(opts) == "table" and opts.enabled ~= false and opts.mason ~= false)
      if server ~= "*" and enabled then
        if to_package[server] then
          wanted[to_package[server]] = true
        else
          io.stdout:write("not installed by Mason: " .. server .. "\n")
        end
      end
    end
    for name in pairs(wanted) do
      local ok, pkg = pcall(registry.get_package, name)
      if not ok then
        failed[#failed + 1] = name .. " (not in the registry)"
      else
        packages[#packages + 1] = pkg
        -- LazyVim may already be installing it in the background: then just wait.
        if not pkg:is_installed() and not pkg:is_installing() then
          io.stdout:write("installing " .. name .. "\n")
          pkg:install({})
        end
      end
    end
  end
  -- The callback may run in a fast event, where plugins cannot be required.
  registry.refresh(vim.schedule_wrap(function()
    local ok, err = pcall(install_all)
    if not ok then
      failed[#failed + 1] = tostring(err)
    end
    refreshed = true
  end))
  -- Quitting Neovim mid-install can leave the package directory without its
  -- executables: Mason then calls the package installed and never repairs it.
  local bin_dir = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "bin")
  local function missing_bins(pkg)
    return vim.tbl_filter(function(bin)
      return vim.fn.executable(vim.fs.joinpath(bin_dir, bin)) == 0
    end, vim.tbl_keys(pkg.spec.bin or {}))
  end
  local function busy()
    for _, pkg in ipairs(packages) do
      if pkg:is_installing() then
        return true
      end
    end
    return false
  end
  local function settle()
    vim.wait(1000, function()
      return false
    end)
    vim.wait(20 * 60 * 1000, function()
      return not busy()
    end, 500)
  end

  vim.wait(5 * 60 * 1000, function()
    return refreshed
  end, 200)

  -- LazyVim installs some packages on its own: let those finish first. An
  -- earlier Neovim that quit mid-install leaves a lockfile behind, and the
  -- install then fails: retry those with force.
  settle()
  local errors = {}
  for _, pkg in ipairs(packages) do
    if not pkg:is_installed() or #missing_bins(pkg) > 0 then
      io.stdout:write("installing " .. pkg.name .. " (forced)\n")
      pkg:install({ force = true }, function(success, err)
        errors[pkg.name] = not success and tostring(err) or nil
      end)
    end
  end
  settle()

  local skipped = {}
  for _, pkg in ipairs(packages) do
    local err = errors[pkg.name]
    if not pkg:is_installed() then
      if optional[pkg.name] and err and err:find("Failed to download file", 1, true) then
        skipped[#skipped + 1] = pkg.name
        local prefix = vim.env.GITHUB_ACTIONS and "::warning::" or "warning: "
        io.stdout:write(("\n%s%s: download failed upstream, its checks are skipped\n"):format(prefix, pkg.name))
      else
        failed[#failed + 1] = ("%s (%s)"):format(pkg.name, err or "see :MasonLog")
      end
    else
      for _, bin in ipairs(missing_bins(pkg)) do
        failed[#failed + 1] = ("%s (%s not in mason/bin)"):format(pkg.name, bin)
      end
    end
  end
  vim.fn.writefile(skipped, vim.fs.joinpath(vim.fn.stdpath("state"), "smoke-skipped-tools"))

  if #failed > 0 then
    io.stdout:write("Mason install failed: " .. table.concat(failed, ", ") .. "\n")
    vim.cmd("cquit! 1")
  end
  io.stdout:write(("Mason packages ready (%d wanted)\n"):format(vim.tbl_count(wanted)))
  vim.cmd("qall!")
end

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.schedule(function()
      local ok, err = pcall(main)
      if not ok then
        io.stdout:write("Mason install crashed: " .. tostring(err) .. "\n")
        vim.cmd("cquit! 1")
      end
    end)
  end,
})
