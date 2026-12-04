-- Python: the LazyVim python extra brings basedpyright (types, navigation),
-- ruff (lint, format, import sorting), debugpy and venv-selector.
--
-- Interpreter: a .venv at the project root (uv, `python -m venv .venv`,
-- poetry with in-project venvs) is used automatically. basedpyright half
-- finds it on its own, but then flags its packages with "Stub file not
-- found": it gets the interpreter path explicitly here. <leader>cv picks
-- another one (conda, pyenv, poetry, pipenv...) and remembers it per project.

--- The project's .venv interpreter, if any.
---@param root string?
local function venv_python(root)
  local python = root and vim.fs.joinpath(root, ".venv", "bin", "python")
  return python and vim.fn.executable(python) == 1 and python or nil
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        basedpyright = {
          settings = {
            basedpyright = {
              -- "recommended" (the default) flags every missing annotation:
              -- too noisy for scripts and other people's code.
              analysis = { typeCheckingMode = "standard" },
            },
          },
          before_init = function(_, config)
            local python = venv_python(config.root_dir)
            if python then
              config.settings.python = vim.tbl_deep_extend("force", config.settings.python or {}, {
                pythonPath = python,
              })
            end
          end,
        },
      },
    },
  },
}
