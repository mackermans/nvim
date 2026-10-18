return {
  -- Collection of small QoL plugins: picker, explorer, notifier, indent guides, ...
  -- https://github.com/folke/snacks.nvim
  {
    'folke/snacks.nvim',
    priority = 1000,
    lazy = false,
    ---@type snacks.Config
    opts = {
      bigfile = { enabled = true },
      dashboard = { enabled = true },
      explorer = { enabled = true },
      gitbrowse = {
        notify = false,
        -- copy the url instead of opening it
        open = function(url)
          vim.fn.setreg('+', url)
        end,
        -- jj keeps git on a detached HEAD, so link to the commit
        what = 'permalink',
      },
      indent = { enabled = true, animate = { enabled = false } },
      input = { enabled = true },
      notifier = { enabled = true },
      picker = { enabled = true },
      quickfile = { enabled = true },
      scope = { enabled = true },
      scroll = { enabled = true },
      statuscolumn = { enabled = true },
      words = { enabled = true },
    },
    keys = {
      -- Search
      {
        '<leader>sh',
        function()
          Snacks.picker.help()
        end,
        desc = 'Help',
      },
      {
        '<leader>sk',
        function()
          Snacks.picker.keymaps()
        end,
        desc = 'Keymaps',
      },
      {
        '<leader>sf',
        function()
          Snacks.picker.files()
        end,
        desc = 'Files',
      },
      {
        '<leader>sp',
        function()
          Snacks.picker.pickers()
        end,
        desc = 'Pickers',
      },
      {
        '<leader>sw',
        function()
          Snacks.picker.grep_word()
        end,
        desc = 'Word / selection',
        mode = { 'n', 'x' },
      },
      {
        '<leader>sg',
        function()
          Snacks.picker.grep()
        end,
        desc = 'Grep',
      },
      {
        '<leader>sd',
        function()
          Snacks.picker.diagnostics()
        end,
        desc = 'Diagnostics',
      },
      {
        '<leader>sR',
        function()
          Snacks.picker.resume()
        end,
        desc = 'Resume last search',
      },
      {
        '<leader>s.',
        function()
          Snacks.picker.recent()
        end,
        desc = 'Recent files',
      },
      {
        '<leader>sn',
        function()
          Snacks.picker.files { cwd = vim.fn.stdpath 'config' }
        end,
        desc = 'Neovim config files',
      },
      {
        '<leader>s/',
        function()
          Snacks.picker.grep_buffers()
        end,
        desc = 'Grep open buffers',
      },
      {
        '<leader>/',
        function()
          Snacks.picker.lines()
        end,
        desc = 'Search current buffer',
      },
      {
        '<leader><leader>',
        function()
          Snacks.picker.buffers()
        end,
        desc = 'Buffers',
      },

      -- Files and buffers
      {
        '<leader>e',
        function()
          Snacks.explorer()
        end,
        desc = 'File explorer',
      },
      {
        '<leader>bd',
        function()
          Snacks.bufdelete()
        end,
        desc = 'Delete buffer',
      },

      {
        '<leader>sN',
        function()
          Snacks.picker.notifications()
        end,
        desc = 'Notification history',
      },

      -- Git
      {
        '<leader>gg',
        function()
          Snacks.lazygit()
        end,
        desc = 'Lazygit',
      },
      {
        '<leader>gy',
        function()
          Snacks.gitbrowse()
        end,
        desc = 'Copy file URL',
        mode = { 'n', 'v' },
      },

      -- Terminal and scratch buffer
      {
        '<c-/>',
        function()
          Snacks.terminal()
        end,
        desc = 'Toggle terminal',
        mode = { 'n', 't' },
      },
      {
        '<c-_>', -- what most terminals send for <c-/>
        function()
          Snacks.terminal()
        end,
        desc = 'which_key_ignore',
        mode = { 'n', 't' },
      },
      {
        '<leader>.',
        function()
          Snacks.scratch()
        end,
        desc = 'Scratch buffer',
      },

      -- Jump between LSP references of the word under the cursor
      {
        ']]',
        function()
          Snacks.words.jump(vim.v.count1)
        end,
        desc = 'Next Reference',
      },
      {
        '[[',
        function()
          Snacks.words.jump(-vim.v.count1)
        end,
        desc = 'Prev Reference',
      },
    },
    init = function()
      vim.api.nvim_create_autocmd('User', {
        pattern = 'VeryLazy',
        callback = function()
          Snacks.toggle.inlay_hints():map '<leader>th'
          Snacks.toggle.dim():map '<leader>td'
          Snacks.toggle.scroll():map '<leader>ts'
          Snacks.toggle.zen():map '<leader>tz'
        end,
      })
    end,
  },
}
