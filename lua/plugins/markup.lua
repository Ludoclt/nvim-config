-- Markdown, YAML and Docker. The LazyVim extras bring marksman, rendered
-- markdown and a browser preview, yaml-language-server with SchemaStore
-- schemas (GitHub workflows, docker compose, Kubernetes...), the Dockerfile and
-- compose language servers, and hadolint.
--
-- markdownlint only runs in projects with a markdownlint config: its default
-- rules (line length, heading styles...) flag most READMEs written without it.

local markdownlint_configs = {
  ".markdownlint-cli2.jsonc",
  ".markdownlint-cli2.yaml",
  ".markdownlint-cli2.cjs",
  ".markdownlint-cli2.mjs",
  ".markdownlint.jsonc",
  ".markdownlint.json",
  ".markdownlint.yaml",
  ".markdownlint.yml",
  ".markdownlint.cjs",
  ".markdownlint.mjs",
}

return {
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters = {
        ["markdownlint-cli2"] = {
          condition = function(ctx)
            return vim.fs.find(markdownlint_configs, {
              upward = true,
              path = ctx.dirname,
              stop = vim.uv.os_homedir(),
            })[1] ~= nil
          end,
        },
      },
    },
  },
}
