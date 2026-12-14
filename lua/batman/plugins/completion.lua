return {
  { -- Autocompletion
    'saghen/blink.cmp',
    event = { 'InsertEnter', 'CmdlineEnter' },
    -- use a release tag to download pre-built binaries
    version = '1.*',
    dependencies = {
      -- `friendly-snippets` contains a variety of premade snippets.
      --    See the README about individual language/framework/plugin snippets:
      --    https://github.com/rafamadriz/friendly-snippets
      'rafamadriz/friendly-snippets',
      'fang2hou/blink-copilot',
    },
    ---@module 'blink.cmp'
    ---@type blink.cmp.Config
    opts = {
      -- See `:help blink-cmp-config-keymap`
      keymap = {
        preset = 'none',

        -- Select the [n]ext / [p]revious item
        ['<C-n>'] = { 'select_next', 'fallback_to_mappings' },
        ['<C-p>'] = { 'select_prev', 'fallback_to_mappings' },
        ['<Down>'] = { 'select_next', 'fallback' },
        ['<Up>'] = { 'select_prev', 'fallback' },
        ['<C-j>'] = { 'select_next', 'fallback' },
        ['<C-k>'] = { 'select_prev', 'fallback' },

        -- Scroll the documentation window [b]ack / [f]orward
        ['<C-b>'] = { 'scroll_documentation_up', 'fallback' },
        ['<C-f>'] = { 'scroll_documentation_down', 'fallback' },

        -- Accept ([y]es) the completion, or the first item if none is selected.
        --  This will auto-import if your LSP supports it.
        --  This will expand snippets if the LSP sent a snippet.
        ['<C-y>'] = { 'select_and_accept', 'fallback' },
        ['<Tab>'] = { 'select_and_accept', 'fallback' },

        -- Manually trigger completion, or toggle the documentation if already open
        ['<C-Space>'] = { 'show', 'show_documentation', 'hide_documentation' },
        ['<C-e>'] = { 'cancel', 'fallback' },

        -- Move to the next / previous snippet expansion location
        ['<C-l>'] = { 'snippet_forward', 'fallback' },
        ['<C-h>'] = { 'snippet_backward', 'fallback' },
      },

      completion = {
        -- Select the first item, but don't insert it until accepted
        list = { selection = { preselect = true, auto_insert = false } },
        documentation = { auto_show = true },
      },

      sources = {
        default = { 'lsp', 'copilot', 'snippets', 'path', 'buffer' },
        providers = {
          copilot = {
            name = 'copilot',
            module = 'blink-copilot',
            async = true,
          },
        },
      },

      cmdline = {
        keymap = { preset = 'cmdline' },
        completion = { menu = { auto_show = true } },
      },
    },
    opts_extend = { 'sources.default' },
  },
}
