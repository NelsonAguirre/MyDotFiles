return {
  "nvim-treesitter/nvim-treesitter",
  build = ":TSUpdate",
  lazy = false,
  config = function()
    require("nvim-treesitter").setup({
      highlight = { enable = true, additional_vim_regex_highlighting = false },
      indent = { enable = true },
      auto_install = true,
    })

    -- Instala parsers faltantes al iniciar (verifica archivos)
    local install_dir = vim.fn.stdpath("data") .. "/site/parser"
    local required = { "lua", "python", "javascript", "latex" }
    
    -- Verifica después de un retraso
    vim.defer_fn(function()
      for _, lang in ipairs(required) do
        if vim.fn.filereadable(install_dir .. "/" .. lang .. ".so") == 0 then
          vim.cmd("TSInstall " .. lang)
        end
      end
    end, 3000)
  end,
}
