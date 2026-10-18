return {
  -- Enhance native comments with treesitter
  {
    'folke/ts-comments.nvim',
    opts = {},
    event = 'VeryLazy',
    enabled = vim.fn.has 'nvim-0.10.0' == 1,
  },

  -- Highlight colors
  {
    'NvChad/nvim-colorizer.lua',
    config = function()
      require('colorizer').setup {
        filetypes = { '*' },
        user_default_options = {
          RGB = true, -- #RGB hex codes: #FA0
          RRGGBB = true, -- #RRGGBB hex codes: #FF0000
          names = true, -- "Name" codes: Blue
          RRGGBBAA = true, -- #RRGGBBAA hex codes: #FF000055
          rgb_fn = true, -- CSS rgb() and rgba() functions: rgb(0, 0, 255) rgba(0, 255, 0, 0.5)
          hsl_fn = true, -- CSS hsl() and hsla() functions: hsl(120, 100%, 70%)
          css = true, -- Enable all CSS features: rgb_fn, hsl_fn, names, RGB, RRGGBB
          css_fn = true, -- Enable all CSS *functions*: rgb_fn, hsl_fn
          tailwind = true, -- Enable tailwind color utility classes: text-indigo-500
          -- Available modes: foreground, background
          mode = 'background', -- Set the display mode.
        },
      }
    end,
  },

  -- Show code context
  {
    'nvim-treesitter/nvim-treesitter-context',
    dependencies = {
      'nvim-treesitter/nvim-treesitter',
    },
    opts = {
      max_lines = 3,
    },
  },

  -- Indentation guides
  {
    'lukas-reineke/indent-blankline.nvim',
    event = 'VeryLazy',
    main = 'ibl',
    config = function()
      local api = vim.api

      local exclude_ft = { 'help', 'git', 'markdown', 'snippets', 'text', 'gitconfig', 'alpha', 'dashboard' }

      require('ibl').setup {
        indent = {
          -- -- U+2502 may also be a good choice, it will be on the middle of cursor.
          -- -- U+250A is also a good choice
          char = '▏',
        },
        scope = {
          show_start = false,
          show_end = false,
        },
        exclude = {
          filetypes = exclude_ft,
          buftypes = { 'terminal' },
        },
      }

      local gid = api.nvim_create_augroup('indent_blankline', { clear = true })
      api.nvim_create_autocmd('InsertEnter', {
        pattern = '*',
        group = gid,
        command = 'IBLDisable',
      })

      api.nvim_create_autocmd('InsertLeave', {
        pattern = '*',
        group = gid,
        callback = function()
          if not vim.tbl_contains(exclude_ft, vim.bo.filetype) then
            vim.cmd [[IBLEnable]]
          end
        end,
      })
    end,
  },

  -- Highlight, edit, and navigate code
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false, -- does not support lazy-loading
    build = ':TSUpdate',
    config = function()
      local ts = require 'nvim-treesitter'

      ts.install {
        'bash',
        'css',
        'diff',
        'dockerfile',
        'fish',
        'git_config',
        'gitcommit',
        'html',
        'javascript',
        'jsdoc',
        'json',
        'lua',
        'luadoc',
        'markdown',
        'markdown_inline',
        'nix',
        'python',
        'query',
        'regex',
        'sql',
        'toml',
        'tsx',
        'typescript',
        'vim',
        'vimdoc',
        'yaml',
      }

      vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('batman-treesitter', { clear = true }),
        callback = function(event)
          local lang = vim.treesitter.language.get_lang(event.match)
          if not lang or not vim.tbl_contains(ts.get_available(), lang) then
            return
          end

          local function start()
            if not vim.api.nvim_buf_is_valid(event.buf) or not pcall(vim.treesitter.start, event.buf, lang) then
              return
            end
            -- Some languages depend on vim's regex highlighting system (such as Ruby) for indent rules.
            if lang == 'ruby' then
              vim.bo[event.buf].syntax = 'on'
            else
              vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            end
          end

          -- Autoinstall languages that are not installed
          if vim.tbl_contains(ts.get_installed(), lang) then
            start()
          else
            ts.install(lang):await(vim.schedule_wrap(start))
          end
        end,
      })
    end,
  },

  -- Text objects: select, move and swap
  {
    'nvim-treesitter/nvim-treesitter-textobjects',
    branch = 'main',
    dependencies = {
      'nvim-treesitter/nvim-treesitter',
    },
    init = function()
      -- Disable built-in ftplugin mappings (e.g. ]m in python) so they don't shadow the ones below
      vim.g.no_plugin_maps = true
    end,
    config = function()
      require('nvim-treesitter-textobjects').setup {
        select = { lookahead = true },
        move = { set_jumps = true },
      }

      local select = require 'nvim-treesitter-textobjects.select'
      local move = require 'nvim-treesitter-textobjects.move'
      local swap = require 'nvim-treesitter-textobjects.swap'

      local selects = {
        ['a='] = { '@assignment.outer', 'Select outer part of an assignment' },
        ['i='] = { '@assignment.inner', 'Select inner part of an assignment' },
        ['l='] = { '@assignment.lhs', 'Select left hand side of an assignment' },
        ['r='] = { '@assignment.rhs', 'Select right hand side of an assignment' },

        ['aa'] = { '@parameter.outer', 'Select outer part of a parameter/argument' },
        ['ia'] = { '@parameter.inner', 'Select inner part of a parameter/argument' },

        ['ai'] = { '@conditional.outer', 'Select outer part of a conditional' },
        ['ii'] = { '@conditional.inner', 'Select inner part of a conditional' },

        ['al'] = { '@loop.outer', 'Select outer part of a loop' },
        ['il'] = { '@loop.inner', 'Select inner part of a loop' },

        ['af'] = { '@call.outer', 'Select outer part of a function call' },
        ['if'] = { '@call.inner', 'Select inner part of a function call' },

        ['am'] = { '@function.outer', 'Select outer part of a method/function definition' },
        ['im'] = { '@function.inner', 'Select inner part of a method/function definition' },

        ['ac'] = { '@class.outer', 'Select outer part of a class' },
        ['ic'] = { '@class.inner', 'Select inner part of a class' },
      }
      for lhs, spec in pairs(selects) do
        vim.keymap.set({ 'x', 'o' }, lhs, function()
          select.select_textobject(spec[1], 'textobjects')
        end, { desc = spec[2] })
      end

      local moves = {
        goto_next_start = {
          [']f'] = { '@call.outer', 'Next function call start' },
          [']m'] = { '@function.outer', 'Next method/function def start' },
          [']c'] = { '@class.outer', 'Next class start' },
          [']i'] = { '@conditional.outer', 'Next conditional start' },
          [']l'] = { '@loop.outer', 'Next loop start' },
          [']s'] = { '@local.scope', 'Next scope', 'locals' },
          [']z'] = { '@fold', 'Next fold', 'folds' },
        },
        goto_next_end = {
          [']F'] = { '@call.outer', 'Next function call end' },
          [']M'] = { '@function.outer', 'Next method/function def end' },
          [']C'] = { '@class.outer', 'Next class end' },
          [']I'] = { '@conditional.outer', 'Next conditional end' },
          [']L'] = { '@loop.outer', 'Next loop end' },
        },
        goto_previous_start = {
          ['[f'] = { '@call.outer', 'Prev function call start' },
          ['[m'] = { '@function.outer', 'Prev method/function def start' },
          ['[c'] = { '@class.outer', 'Prev class start' },
          ['[i'] = { '@conditional.outer', 'Prev conditional start' },
          ['[l'] = { '@loop.outer', 'Prev loop start' },
        },
        goto_previous_end = {
          ['[F'] = { '@call.outer', 'Prev function call end' },
          ['[M'] = { '@function.outer', 'Prev method/function def end' },
          ['[C'] = { '@class.outer', 'Prev class end' },
          ['[I'] = { '@conditional.outer', 'Prev conditional end' },
          ['[L'] = { '@loop.outer', 'Prev loop end' },
        },
      }
      for method, maps in pairs(moves) do
        for lhs, spec in pairs(maps) do
          vim.keymap.set({ 'n', 'x', 'o' }, lhs, function()
            move[method](spec[1], spec[3] or 'textobjects')
          end, { desc = spec[2] })
        end
      end

      local swaps = {
        ['<leader>na'] = { 'swap_next', '@parameter.inner', 'Swap parameter with next' },
        ['<leader>nm'] = { 'swap_next', '@function.outer', 'Swap function with next' },
        ['<leader>pa'] = { 'swap_previous', '@parameter.inner', 'Swap parameter with previous' },
        ['<leader>pm'] = { 'swap_previous', '@function.outer', 'Swap function with previous' },
      }
      for lhs, spec in pairs(swaps) do
        vim.keymap.set('n', lhs, function()
          swap[spec[1]](spec[2])
        end, { desc = spec[3] })
      end
    end,
  },
}
