-- Python, TypeScript, Java and Rust: the LazyVim extras plus lua/plugins/python.lua.
-- Each sample has one type error, checked through the language server.
---@param t SmokeTest
return function(t)
  local check = t.check

  local function diags(source, lnum)
    return vim.tbl_filter(function(d)
      return (d.source or ""):lower():find(source:lower(), 1, true) and (lnum == nil or d.lnum == lnum)
    end, vim.diagnostic.get(0))
  end
  local function messages()
    return table.concat(
      vim.tbl_map(function(d)
        return ("%s:%d %s"):format(d.source or "?", d.lnum + 1, d.message:gsub("\n.*", ""))
      end, vim.diagnostic.get(0)),
      " | "
    )
  end
  --- Open `file`, wait for `server`, then for a diagnostic from `source` on `lnum`.
  local function server_reports(lang, file, server, exe, source, lnum, timeout)
    if not t.has(lang .. ": " .. server .. " attaches", exe) then
      return false
    end
    vim.cmd.edit(file)
    local client = t.wait(timeout, function()
      return vim.lsp.get_clients({ bufnr = 0, name = server })[1]
    end)
    check(lang .. ": " .. server .. " attaches", client)
    if not client then
      return false
    end
    check(
      ("%s: %s reports the type error"):format(lang, source),
      t.wait(timeout, function()
        return #diags(source, lnum) > 0
      end),
      messages()
    )
    return true
  end

  -- Python ---------------------------------------------------------------
  local dir = t.sample("python")
  vim.system({ "python3", "-m", "venv", "--without-pip", ".venv" }, { cwd = dir }):wait()
  local site = vim.fn.glob(dir .. "/.venv/lib/python3*/site-packages", false, true)[1]
  if site then
    vim.fn.writefile({ "VALUE = 42" }, site .. "/only_in_venv.py")
  end
  if server_reports("Python", "main.py", "basedpyright", "basedpyright-langserver", "basedpyright", 9, 60000) then
    check(
      "Python: the project's .venv is used (its module resolves)",
      not messages():find("only_in_venv", 1, true),
      messages()
    )
  end
  if t.has("Python: ruff reports the unused import", "ruff") then
    check(
      "Python: ruff reports the unused import",
      t.wait(30000, function()
        return #diags("ruff", 0) > 0
      end),
      messages()
    )
  end
  check("Python: format on save on with [tool.ruff]", vim.b.autoformat == nil)

  -- TypeScript -----------------------------------------------------------
  vim.cmd("silent! %bwipeout!")
  t.sample("typescript")
  if server_reports("TypeScript", "src/index.ts", "vtsls", "vtsls", "ts", 2, 60000) then
    vim.api.nvim_win_set_cursor(0, { 3, 24 })
    vim.lsp.buf.definition()
    check(
      "TypeScript: go to definition across files",
      t.wait(15000, function()
        return vim.fn.expand("%:t") == "util.ts"
      end),
      "in " .. vim.fn.expand("%:t")
    )
  end
  vim.cmd.edit("src/util.ts")
  check("TypeScript: format on save on with a Prettier config", vim.b.autoformat == nil)

  -- Java -----------------------------------------------------------------
  vim.cmd("silent! %bwipeout!")
  t.sample("java")
  server_reports("Java", "src/main/java/demo/Main.java", "jdtls", "jdtls", "java", 8, 180000)

  -- Rust -----------------------------------------------------------------
  vim.cmd("silent! %bwipeout!")
  t.sample("rust")
  -- rustup installs a rust-analyzer proxy even without the component: run it.
  local analyzer = vim.fn.executable("rust-analyzer") == 1
    and vim.system({ "rust-analyzer", "--version" }):wait().code == 0
  if not analyzer then
    if t.offline then
      t.skip("Rust: rust-analyzer attaches", "rust-analyzer not installed")
    else
      check("Rust: rust-analyzer attaches", false, "rust-analyzer not installed")
    end
  else
    vim.cmd.edit("src/main.rs")
    check("Rust: format on save on in a Cargo project", vim.b.autoformat == nil)
    local client = t.wait(60000, function()
      return vim.lsp.get_clients({ bufnr = 0, name = "rust-analyzer" })[1]
    end)
    check("Rust: rust-analyzer attaches", client)
    if client then
      -- rustc's errors come from `cargo check`, which runs on save.
      vim.cmd("silent write")
      check(
        "Rust: cargo check reports the type error",
        t.wait(180000, function()
          return #vim.tbl_filter(function(d)
            return d.lnum == 5 and d.severity == vim.diagnostic.severity.ERROR
          end, vim.diagnostic.get(0)) > 0
        end),
        messages()
      )
    end
  end
end
