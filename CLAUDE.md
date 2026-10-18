# CLAUDE.md

## Architecture Overview

This is a Neovim configuration using **lazy.nvim** as the plugin manager with a modular structure under the `batman` namespace.

**Entry Point:** `init.lua` loads core configs in sequence:
1. `batman.configs.options` - Editor settings (leader key, clipboard, etc.)
2. `batman.configs.filetypes` - Custom file type detection
3. `batman.configs.keymaps` - Global keybindings
4. `batman.configs.autocmds` - Auto commands
5. `batman.configs.lazy` - Plugin manager bootstrap and plugin loading

**Plugin Organization:** All plugins are modularized in `lua/batman/plugins/` by category:
- `lsp.lua` - LSP configuration using mason and lspconfig
- `completion.lua` - nvim-cmp with Copilot integration
- `editor.lua` - Telescope, mini.files, grug-far, treesj, trouble, which-key
- `syntax.lua` - Treesitter configuration with text objects
- `git.lua` - Gitsigns, git-blame, hunk.nvim
- `interface.lua` - Bufferline, edgy, mini.statusline, noice
- `formatting.lua` - conform.nvim (stylua, prettier)
- `lint.lua` - nvim-lint (actionlint, markdownlint, statix)
- `ai.lua` - Copilot, claude-code.nvim, avante.nvim
- `colorscheme.lua` - tokyonight theme

Each plugin file returns a table (or array of tables) with lazy.nvim plugin specs.

## Development Commands

**Format Lua code:**
```bash
stylua lua/
```

**Check Neovim config health:**
```
:checkhealth
```

**Plugin management (inside Neovim):**
```
:Lazy          # Open plugin manager UI
:Lazy sync     # Update and install plugins
:Lazy clean    # Remove unused plugins
```

**LSP/Tool installation:**
```
:Mason         # Open Mason UI to manage LSP servers and tools
```

**Linting/Formatting from command line:**
- Lua formatting uses `.stylua.toml` (2 spaces, 160 col width, single quotes)
- No external test runner configured

## Key Patterns & Conventions

**Augroup naming:** All autocmds use `batman-<name>` pattern via helper function in `autocmds.lua`:
```lua
local function augroup(name)
  return vim.api.nvim_create_augroup('batman-' .. name, { clear = true })
end
```

**Leader key:** `<space>` (both mapleader and maplocalleader)

**Keymap groups (which-key):**
- `<leader>b` - [B]uffer operations
- `<leader>c` - [C]ode actions (format, rename, actions)
- `<leader>d` - [D]ocument/diagnostics
- `<leader>g` - [G]it operations
- `<leader>h` - Git [H]unk operations
- `<leader>s` - [S]earch (Telescope)
- `<leader>t` - [T]oggle (blame, diagnostics, terminal)

**Plugin loading strategy:** Uses lazy.nvim's `event`, `cmd`, `keys` for lazy loading. Most plugins use `VeryLazy` event.

**LSP configuration:** Uses modern `vim.lsp.config()` API (not deprecated lspconfig pattern). Per-server configs for:
- `eslint` - ESLint with format on save
- `jsonls` - JSON with schemastore integration
- `lua_ls` - Lua with Neovim API awareness (lazydev.nvim)
- `vtsls` - TypeScript/JavaScript (replaces tsserver)
- `yamlls` - YAML with schemastore
- `statix` - Nix linting

**LSP keybindings** (set on LspAttach):
- `gd` - Go to definition
- `gr` - Go to references
- `gI` - Go to implementation
- `gD` - Go to declaration
- `<leader>D` - Type definition
- `<leader>ds` - Document symbols
- `<leader>rn` - Rename symbol
- `<leader>ca` - Code action
- `<leader>th` - Toggle inlay hints

**Completion sources priority:**
1. Copilot (group_index = 2)
2. nvim-lsp
3. luasnip
4. path
5. buffer

**Treesitter text objects:** Extensive keybindings in `syntax.lua`:
- Movement: `]f/[f` (function call), `]m/[m` (method/function), `]c/[c` (class)
- Selection: Neovim's built-in `an`/`in` (visual mode) expand/shrink by treesitter node
- Text objects: `am/im` (function), `af/if` (call), `ac/ic` (class), `aa/ia` (parameter)

**Treesitter setup:** Uses nvim-treesitter's `main` branch (master is incompatible with Neovim 0.12). Highlighting and indent are enabled per buffer in a `FileType` autocmd, which auto-installs missing parsers. Installing parsers requires the `tree-sitter` CLI (0.26.1+).

## Important Implementation Details

**File type detection:** GitHub Actions workflows are detected as `yaml.ghaction` for proper linting with actionlint (see `filetypes.lua:6`).

**Clipboard integration:** Uses system clipboard with `vim.opt.clipboard = 'unnamedplus'` (see `options.lua:19`).

**Format on save:** Handled by conform.nvim with LSP fallback and 1s timeout (see `formatting.lua:23-30`).

**Linting triggers:** Auto-runs on `BufEnter`, `BufWritePost`, `InsertLeave` (see `lint.lua:15-20`).

**Terminal integration:** flatten.nvim allows opening files from `:term` and external terminals (Wezterm, Kitty) in the current Neovim instance.

**AI tools:** Three AI integrations configured:
- `copilot.lua` - GitHub Copilot (suggestions/panel disabled, only cmp source)
- `claude-code.nvim` - Claude Code integration (recently added)
- `avante.nvim` - Claude/Copilot chat interface

## Adding New Plugins

1. Create or edit a plugin file in `lua/batman/plugins/`
2. Return a lazy.nvim spec table:
   ```lua
   return {
     'author/plugin-name',
     event = 'VeryLazy',  -- or cmd, keys, ft
     dependencies = { 'dep1', 'dep2' },
     config = function()
       -- setup code
     end,
     keys = {
       { '<leader>x', '<cmd>Command<cr>', desc = 'Description' },
     },
   }
   ```
3. Restart Neovim - lazy.nvim auto-imports from `batman.plugins` (see `lazy.lua:30`)

## Adding LSP Servers

1. Add server name to `mason-tool-installer` in `lsp.lua:23`
2. Add server-specific config in the LSP setup loop (see `lsp.lua:114-174`)
3. Restart Neovim to auto-install via mason-tool-installer

## Adding Formatters/Linters

**Formatter (conform.nvim):**
1. Add to `formatters_by_ft` in `formatting.lua:9-16`
2. Add tool name to mason-tool-installer in `lsp.lua:23`

**Linter (nvim-lint):**
1. Add to `linters_by_ft` in `lint.lua:7-11`
2. Add tool name to mason-tool-installer in `lsp.lua:23`
