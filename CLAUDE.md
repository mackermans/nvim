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
- `lsp.lua` - LSP configuration using lspconfig (servers installed via nix)
- `completion.lua` - blink.cmp with Copilot integration (blink-copilot)
- `snacks.lua` - snacks.nvim: picker, explorer, notifier, dashboard, statuscolumn, indent guides, scope, scroll, words (LSP reference highlights), gitbrowse, lazygit, terminal, scratch, zen/dim, bufdelete, input, bigfile, quickfile
- `editor.lua` - grug-far, treesj, todo-comments, mini.surround, trouble, which-key
- `syntax.lua` - Treesitter configuration with text objects
- `git.lua` - Gitsigns, hunk.nvim
- `interface.lua` - Bufferline, mini.statusline, noice
- `formatting.lua` - conform.nvim (stylua, prettier)
- `lint.lua` - nvim-lint (actionlint, markdownlint, statix)
- `ai.lua` - Copilot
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
:LazyCooldown  # Update plugins to versions at least 14 days old (also `U` in the Lazy UI, so `<leader>lU`)
:Lazy sync     # Update and install plugins (skips the cooldown)
:Lazy clean    # Remove unused plugins
```

**LSP/Tool installation:** LSP servers, formatters and linters are installed via nix in `~/.dotfiles/users/batman/home.nix` (no Mason).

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

**Keymap groups (which-key, defined in `editor.lua`):**
- `<leader>b` - Buffer
- `<leader>c` - Code (format, join/split, Trouble symbols/LSP); `<leader>cx` - Swap (treesitter)
- `<leader>g` - Git (hunks via gitsigns, copy URL via `Snacks.gitbrowse`, `gg` lazygit)
- `<leader>s` - Search (snacks picker; `ss`/`sS` = LSP document/workspace symbols, `sr` = grug-far)
- `<leader>t` - Toggle (git blame, inlay hints, dim, smooth scroll, zen)
- `<leader>x` - Diagnostics / Quickfix (Trouble)
- Top-level: `<leader><leader>` buffers, `<leader>/` search buffer, `<leader>e` explorer, `<leader>.` scratch buffer, `<leader>l` Lazy; `<C-/>` toggles a terminal

Keep descriptions short and plain (no `[X]` mnemonics); which-key already shows the group name.

**Plugin loading strategy:** Uses lazy.nvim's `event`, `cmd`, `keys` for lazy loading. Most plugins use `VeryLazy` event.

**Plugin update cooldown:** `lua/batman/cooldown.lua` adds `:LazyCooldown` and replaces `U` in the Lazy UI. It records when commits and tags were first seen in `stdpath('state')/lazy-cooldown.json` and only updates to ones older than `M.days`. `u` (single plugin), `S` and `:Lazy update`/`sync` still go to the latest.

**LSP configuration:** Uses modern `vim.lsp.config()` API (not deprecated lspconfig pattern). Per-server configs for:
- `eslint` - ESLint with format on save
- `jsonls` - JSON with schemastore integration
- `lua_ls` - Lua with Neovim API awareness (lazydev.nvim)
- `tsc` - TypeScript/JavaScript via TypeScript 7's native `tsc --lsp` (uses the project's `node_modules/.bin/tsc`)
- `yamlls` - YAML with schemastore
- `statix` - Nix linting

**LSP keybindings** (set on LspAttach):
- `gd` - Go to definition (snacks picker)
- `grr` / `gri` / `grt` - References / implementation / type definition (snacks picker, overriding the built-ins)
- `gD` - Go to declaration
- `grn` / `gra` / `K` - Rename / code action / hover (Neovim built-ins)
- `<leader>ss` / `<leader>sS` - Document / workspace symbols
- `<leader>th` - Toggle inlay hints (`Snacks.toggle`)
- `]]` / `[[` - Jump to next / previous reference of the word under the cursor (`Snacks.words`)

**Completion sources** (blink.cmp, `sources.default`): lsp, copilot, snippets (friendly-snippets via `vim.snippet`), path, buffer. Accept with `<Tab>`/`<C-y>`; `<C-l>`/`<C-h>` jump between snippet placeholders.

**Treesitter text objects:** Extensive keybindings in `syntax.lua`:
- Movement: `]f/[f` (function call), `]m/[m` (method/function), `]c/[c` (class)
- Selection: Neovim's built-in `an`/`in` (visual mode) expand/shrink by treesitter node
- Text objects: `am/im` (function), `af/if` (call), `ac/ic` (class), `aa/ia` (parameter)
- `ii`/`ai` and `[i`/`]i` belong to `Snacks.scope` (indent scope), not treesitter

**Treesitter setup:** Uses nvim-treesitter's `main` branch (master is incompatible with Neovim 0.12). Highlighting and indent are enabled per buffer in a `FileType` autocmd, which auto-installs missing parsers. Installing parsers requires the `tree-sitter` CLI (0.26.1+).

## Important Implementation Details

**File type detection:** GitHub Actions workflows are detected as `yaml.ghaction` for proper linting with actionlint (see `filetypes.lua:6`).

**Clipboard integration:** Uses system clipboard with `vim.opt.clipboard = 'unnamedplus'` (see `options.lua:19`).

**Format on save:** Handled by conform.nvim with LSP fallback and 1s timeout (see `formatting.lua:23-30`).

**Linting triggers:** Auto-runs on `BufEnter`, `BufWritePost`, `InsertLeave` (see `lint.lua:15-20`).

**AI tools:** `copilot.lua` - GitHub Copilot (suggestions/panel disabled, only a blink.cmp source)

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

1. Install the server binary via nix (`~/.dotfiles/users/batman/home.nix`)
2. Add server-specific config with `vim.lsp.config('<name>', {...})` in `lsp.lua` (optional, lspconfig provides defaults)
3. Add the server name to the `vim.lsp.enable { ... }` list at the end of `lsp.lua`

## Adding Formatters/Linters

**Formatter (conform.nvim):**
1. Add to `formatters_by_ft` in `formatting.lua`
2. Install the tool via nix

**Linter (nvim-lint):**
1. Add to `linters_by_ft` in `lint.lua`
2. Install the tool via nix
