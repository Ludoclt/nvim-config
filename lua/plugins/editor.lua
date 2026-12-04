-- Projects picker (<leader>fp, `p` on the dashboard): recent projects, plus
-- every project found under these directories. Pick one to switch to it:
-- the session saved for it is restored, else the file picker opens there.

-- Directories holding projects, searched two levels deep. Missing ones are
-- skipped.
local dev_dirs = {
  "~/dev",
  "~/Dev",
  "~/projects",
  "~/Projects",
  "~/src",
  "~/code",
  "~/git",
  "~/repos",
}

return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          projects = {
            dev = vim.tbl_filter(function(dir)
              return vim.fn.isdirectory(vim.fn.expand(dir)) == 1
            end, dev_dirs),
            patterns = {
              ".git",
              "Makefile",
              "CMakeLists.txt",
              "package.json",
              "pyproject.toml",
              "Cargo.toml",
              "pom.xml",
              "build.gradle",
            },
          },
        },
      },
    },
  },
}
