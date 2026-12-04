-- Markdown, YAML and Docker (LazyVim extras plus lua/plugins/markup.lua).
---@param t SmokeTest
return function(t)
  local check = t.check
  local function diags(source, lnum)
    return vim.tbl_filter(function(d)
      return (d.source or ""):lower():find(source, 1, true) and (lnum == nil or d.lnum == lnum)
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
  local function attaches(name, server, exe)
    if not t.has(name, exe) then
      return false
    end
    local client = t.wait(60000, function()
      return vim.lsp.get_clients({ bufnr = 0, name = server })[1]
    end)
    check(name, client)
    return client ~= nil
  end
  local function pause(ms)
    t.wait(ms, function()
      return false
    end)
  end

  local dir = t.sample("markup")

  -- Markdown
  vim.cmd.edit("README.md")
  attaches("Markdown: marksman attaches", "marksman", "marksman")
  if t.has("Markdown: markdownlint runs with a markdownlint config", "markdownlint-cli2") then
    vim.cmd("silent write")
    pause(5000)
    check("Markdown: no markdownlint without a config", #diags("markdownlint") == 0, messages())
    vim.fn.writefile({ '{ "MD013": { "line_length": 40 } }' }, dir .. "/.markdownlint.json")
    vim.cmd("silent edit!")
    vim.cmd("silent write")
    check(
      "Markdown: markdownlint runs with a markdownlint config",
      t.wait(20000, function()
        return #diags("markdownlint", 2) > 0
      end),
      messages()
    )
  end

  -- YAML: GitHub workflow validated against its SchemaStore schema
  vim.cmd("silent! %bwipeout!")
  vim.cmd.edit(".github/workflows/ci.yml")
  if not attaches("YAML: yaml-language-server attaches", "yamlls", "yaml-language-server") then
    -- nothing to check
  elseif t.offline then
    t.skip("YAML: the workflow schema flags an unknown key", "schemas are downloaded from schemastore.org")
  else
    check(
      "YAML: the workflow schema flags an unknown key",
      t.wait(30000, function()
        return #vim.tbl_filter(function(d)
          return d.lnum == 5
        end, vim.diagnostic.get(0)) > 0
      end),
      messages()
    )
  end

  -- Docker
  vim.cmd("silent! %bwipeout!")
  vim.cmd.edit("docker/Dockerfile")
  attaches("Docker: dockerfile language server attaches", "dockerls", "docker-langserver")
  if t.has("Docker: hadolint flags the :latest tag", "hadolint") then
    check(
      "Docker: hadolint flags the :latest tag",
      t.wait(20000, function()
        return #diags("hadolint", 0) > 0
      end),
      messages()
    )
  end
end
