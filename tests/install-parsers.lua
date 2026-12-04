-- Install the treesitter parsers this config asks for, then quit.
-- Run by scripts/smoke-test.sh:
--   nvim --headless -c "luafile tests/install-parsers.lua"
--
-- LazyVim already installs missing parsers in the background when
-- nvim-treesitter loads. Starting a second install of the same parsers next
-- to it makes two builds write the same files, which fails with
-- "dlopen failed". So: let LazyVim's install run, wait until it stops making
-- progress, and only then install what is still missing.

local function main()
  require("lazy").load({ plugins = { "nvim-treesitter" } })
  local wanted = LazyVim.opts("nvim-treesitter").ensure_installed or {}
  local ts = require("nvim-treesitter")
  local function missing()
    local installed = {}
    for _, lang in ipairs(ts.get_installed("parsers")) do
      installed[lang] = true
    end
    return vim.tbl_filter(function(lang)
      return not installed[lang]
    end, wanted)
  end

  local left, last_change = #missing(), vim.uv.now()
  vim.wait(10 * 60 * 1000, function()
    local now = #missing()
    if now ~= left then
      left, last_change = now, vim.uv.now()
    end
    return now == 0 or vim.uv.now() - last_change > 60 * 1000
  end, 1000)

  local rest = missing()
  if #rest > 0 then
    io.stdout:write("installing what is left: " .. table.concat(rest, ", ") .. "\n")
    ts.install(rest, { summary = true }):wait(10 * 60 * 1000)
  end
  rest = missing()
  if #rest > 0 then
    io.stdout:write("parsers not installed: " .. table.concat(rest, ", ") .. "\n")
    vim.cmd("cquit! 1")
  end
  io.stdout:write(("treesitter parsers ready (%d)\n"):format(#wanted))
  vim.cmd("qall!")
end

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.schedule(function()
      local ok, err = pcall(main)
      if not ok then
        io.stdout:write("parser install crashed: " .. tostring(err) .. "\n")
        vim.cmd("cquit! 1")
      end
    end)
  end,
})
