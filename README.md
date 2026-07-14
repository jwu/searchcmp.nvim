# searchcmp.nvim

A native Neovim plugin for completing `/` and `?` searches from the current buffer.

## Features

- Complete search prefixes from words in the current buffer
- Complete from within words: `ch` completes to `cho` from `echo`
- Complete same-line phrases through the final word: `foo b` completes to `foo bar`
- Preserve literal search escapes in completed text, including `\/`, `\\`, and escaped magic characters
- Follow Neovim's `'ignorecase'` and `'smartcase'` settings
- Order candidates by their distance from the cursor, wrapping through the buffer
- Update the active search immediately when `'incsearch'` is enabled
- Provide opt-in `<Plug>` mappings without overriding default keys
- Restore existing command-line `<Tab>` mappings when the search command line closes
- No external dependencies

## Requirements

- Neovim 0.11+

## Installation

Using [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  'jwu/searchcmp.nvim',
}
```

Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use { 'jwu/searchcmp.nvim' }
```

Using [vim-plug](https://github.com/junegunn/vim-plug):

```vim
Plug 'jwu/searchcmp.nvim'
```

## Usage

### Start a search-completion session

searchcmp.nvim does not define default mappings. Map its search targets explicitly:

```lua
vim.keymap.set('n', '/', '<Plug>(searchcmp-forward)', { remap = true })
vim.keymap.set('n', '?', '<Plug>(searchcmp-backward)', { remap = true })
```

Start a search with `/` or `?`, type a prefix, then press:

- `<Tab>` to select the next candidate
- `<S-Tab>` to select the previous candidate

Candidates are ordered from the cursor in the search direction and wrap at the
end or beginning of the buffer. Each distinct candidate appears once per
completion cycle. If no candidate matches, `<Tab>` leaves the command line
unchanged.

The selected candidate is inserted as ordinary command-line input. With
`'incsearch'` enabled, Neovim updates the active search and cursor immediately.

### Complete literal search text

A prefix can begin within an `'iskeyword'` word:

- `ch` completes to `cho` from `echo`
- `oo b` completes to `oo bar` from `foo bar`
- `foo=b` completes to `foo=bar`

To complete literal search syntax, escape it as you would in a Vim pattern:

- `dev\/nu` completes to `dev\/null`; `dev/nu` does not produce candidates
- `foo\ b` completes to `foo\ bar`
- `foo\-b` completes to `foo\-bar`
- `foo\.b` completes to `foo\.bar`

Vim regular-expression constructs, such as `\d` and `.*`, do not produce
candidates. Completed text is inserted unchanged, so you retain control of
regular-expression syntax.

## Custom keybindings

Use the `<Plug>` mappings to define your own search keys:

```lua
vim.keymap.set('n', '<leader>/', '<Plug>(searchcmp-forward)', { remap = true })
vim.keymap.set('n', '<leader>?', '<Plug>(searchcmp-backward)', { remap = true })
```

Available `<Plug>` mappings:

| Mapping | Mode | Description |
|---------|------|-------------|
| `<Plug>(searchcmp-forward)` | Normal | Start a forward (`/`) search-completion session |
| `<Plug>(searchcmp-backward)` | Normal | Start a backward (`?`) search-completion session |
| `<Plug>(searchcmp-next)` | Command-line | Select the next candidate in an active session |
| `<Plug>(searchcmp-previous)` | Command-line | Select the previous candidate in an active session |

During an active session, searchcmp.nvim temporarily maps `<Tab>` and `<S-Tab>`
to the next and previous completion actions. It restores their prior
command-line mappings when the command line closes, leaving command-line
completion from other plugins unchanged outside a searchcmp session.

## Lua API

```lua
local searchcmp = require('searchcmp')

-- Start a forward or backward search-completion session
searchcmp.start('/')
searchcmp.start('?')

-- Return an expression-mapping result for the next or previous candidate
local next_key = searchcmp.complete(1, '<Tab>')
local previous_key = searchcmp.complete(-1, '<S-Tab>')

-- Clear the active session
searchcmp.reset()
```

API notes:

- `start(command)` accepts only `'/'` and `'?'`
- `complete(direction, fallback)` returns `fallback` when completion is inactive
- Active sessions are cleared automatically when leaving the command line

## Development

Tests live under `tests/` and use [Busted](https://lunarmodules.github.io/busted/). `just check`
also runs LuaLS type checking for the plugin sources; it requires Neovim and
`lua-language-server` (or a Mason installation at its default location).

```sh
just check
```

## Documentation

See `:help searchcmp` for full vimdoc.
