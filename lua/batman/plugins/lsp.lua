return {
  -- LSP Configuration & Plugins
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      -- Useful status updates for LSP.
      -- NOTE: `opts = {}` is the same as calling `require('fidget').setup({})`
      { 'j-hui/fidget.nvim', opts = {} },

      -- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
      -- used for completion, annotations and signatures of Neovim apis
      {
        'folke/lazydev.nvim',
        ft = 'lua',
        opts = {
          library = {
            -- Load luvit types when the `vim.uv` word is found
            { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
          },
        },
      },

      -- JSON schema store
      'b0o/schemastore.nvim',

      -- Completion engine, provides LSP capabilities
      'saghen/blink.cmp',
    },
    config = function()
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc)
            vim.keymap.set('n', keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          -- Neovim's built-in LSP maps cover the rest: grn (rename), gra (code action), K (hover)
          -- Override the location ones to show results in the picker
          map('gd', Snacks.picker.lsp_definitions, '[G]oto [D]efinition')
          map('grr', Snacks.picker.lsp_references, '[G]oto [R]eferences')
          map('gri', Snacks.picker.lsp_implementations, '[G]oto [I]mplementation')
          map('grt', Snacks.picker.lsp_type_definitions, '[G]oto [T]ype Definition')
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('<leader>ds', Snacks.picker.lsp_symbols, '[D]ocument [S]ymbols')
          map('<leader>ws', Snacks.picker.lsp_workspace_symbols, '[W]orkspace [S]ymbols')
        end,
      })

      -- Advertise blink.cmp's extra completion capabilities to all servers
      vim.lsp.config('*', { capabilities = require('blink.cmp').get_lsp_capabilities() })

      vim.lsp.config('eslint', {
        flags = {
          allow_incremental_sync = false,
          debounce_text_changes = 1000,
        },
        on_attach = function(client, bufnr)
          client.server_capabilities.documentFormattingProvider = false
          client.server_capabilities.documentRangeFormattingProvider = false
          vim.api.nvim_create_autocmd('BufWritePre', {
            buffer = bufnr,
            command = 'EslintFixAll',
          })
        end,
        settings = {
          -- helps eslint find the eslintrc when it's placed in a subfolder instead of the cwd root
          workingDirectories = { mode = 'auto' },
        },
      })

      vim.lsp.config('jsonls', {
        settings = {
          json = {
            schemas = require('schemastore').json.schemas(),
            validate = { enable = true },
          },
        },
      })

      vim.lsp.config('lua_ls', {
        settings = {
          Lua = {
            completion = {
              callSnippet = 'Replace',
            },
          },
        },
      })

      vim.lsp.config('statix', {})

      -- TypeScript 7 native language server (`tsc --lsp`)
      vim.lsp.config('tsc', {
        on_attach = function(client, bufnr)
          client.server_capabilities.documentFormattingProvider = false
          client.server_capabilities.documentRangeFormattingProvider = false
        end,
        settings = {
          ['js/ts'] = {
            preferences = {
              importModuleSpecifier = 'non-relative',
            },
          },
        },
      })

      vim.lsp.config('yamlls', {
        settings = {
          yaml = {
            schemaStore = {
              -- You must disable built-in schemaStore support if you want to use
              -- this plugin and its advanced options like `ignore`.
              enable = false,
              -- Avoid TypeError: Cannot read properties of undefined (reading 'length')
              url = '',
            },
            schemas = require('schemastore').yaml.schemas(),
          },
        },
      })

      -- Servers are installed via nix (~/.dotfiles/users/batman/home.nix)
      vim.lsp.enable { 'eslint', 'jsonls', 'lua_ls', 'statix', 'tsc', 'yamlls' }
    end,
  },
}
