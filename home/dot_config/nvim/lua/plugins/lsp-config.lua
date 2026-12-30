local function format_go(event)
  local client = vim.lsp.get_clients({ bufnr = event.buf, name = "gopls" })[1]
  if not client then
    return
  end

  -- 保存対象のバッファで import の整理を待ってから整形する。
  local start = { line = 0, character = 0 }
  local params = {
    textDocument = vim.lsp.util.make_text_document_params(event.buf),
    range = { start = start, ["end"] = start },
    context = { diagnostics = {}, only = { "source.organizeImports" } },
  }
  local response, err = client:request_sync("textDocument/codeAction", params, 2000, event.buf)
  if not response or response.err then
    local reason = response and response.err.message or err
    vim.notify("gopls: import の整理に失敗しました (" .. tostring(reason) .. ")", vim.log.levels.WARN)
  else
    for _, action in ipairs(response.result or {}) do
      if action.edit then
        vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
      end
    end
  end
  vim.lsp.buf.format({ bufnr = event.buf, id = client.id, timeout_ms = 2000 })
end

return {
  {
    "neovim/nvim-lspconfig",

    event = { "BufReadPre", "BufNewFile" },

    dependencies = {
      "mason-org/mason-lspconfig.nvim",
    },

    config = function()
      local servers = require("config.lsp_servers")

      for server, config in pairs(servers) do
        vim.lsp.config(server, config)
        vim.lsp.enable(server)
      end

      vim.api.nvim_create_autocmd("BufWritePre", {
        group = vim.api.nvim_create_augroup("GoFormat", { clear = true }),
        pattern = "*.go",
        callback = format_go,
      })

      vim.diagnostic.config({
        virtual_text = true,
        signs = true,
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          border = "rounded",
          source = "if_many",
        }
      })
    end
  }
}
