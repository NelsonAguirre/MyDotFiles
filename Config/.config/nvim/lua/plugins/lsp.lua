return {
  {
    -- for lsp features in code cells / embedded code
    "jmbuhr/otter.nvim",
    dev = false,
    dependencies = {
      {
        "neovim/nvim-lspconfig",
        "nvim-treesitter/nvim-treesitter",
      },
    },
    opts = {
      verbose = {
        no_code_found = false,
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    opts = function()
      -- Configuración para Neovim 0.11+ (vim.lsp.config)
      if vim.lsp.config then
        vim.lsp.config('markdown_oxide', {
          filetypes = { "markdown", "rmd", "qmd", "md" },
        })

        vim.lsp.config('pyright', {
          capabilities = vim.lsp.protocol.make_client_capabilities(),
          settings = {
            python = {
              analysis = {
                autoSearchPaths = true,
                useLibraryCodeForTypes = true,
                diagnosticMode = "workspace",
              },
            },
          },
        })
      else
        -- Fallback para versiones anteriores
        local capabilities = vim.lsp.protocol.make_client_capabilities()
        capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = false

        local lsp_flags = {
          allow_incremental_sync = true,
          debounce_text_changes = 150,
        }
        require("lspconfig").markdown_oxide.setup({
          filetypes = { "markdown", "rmd", "qmd", "md" },
        })

        require("lspconfig").pyright.setup({
          capabilities = capabilities,
          flags = lsp_flags,
          mason = false,
          settings = {
            python = {
              analysis = {
                autoSearchPaths = true,
                useLibraryCodeForTypes = true,
                diagnosticMode = "workspace",
              },
            },
          },
        })
      end
    end,
  },
}
