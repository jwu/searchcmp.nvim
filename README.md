# searchcmp.nvim

A native Neovim search-completion plugin for `/` and `?`.

While entering a search, `<Tab>` completes text from the current buffer. A prefix
can begin within a word: `ch` completes to `cho` from `echo`, and `oo b`
completes to `oo bar` from `foo bar`. For a prefix containing a separator, such
as `foo b` or `foo=b`, it completes the same-line text through the final word,
for example to `foo bar` or `foo=bar`.
A slash must be escaped to complete a literal slash: `dev\/nu` completes to
`dev\/null`, while `dev/nu` does not provide candidates. Escaped ordinary
characters, `\`, and magic characters also match their buffer text while
preserving the escape; for example, `foo\ b` completes to `foo\ bar`, `foo\-b`
completes to `foo\-bar`, and `foo\.b` completes to `foo\.bar`. Vim
regular-expression constructs, such as `\d` and `.*`, do not provide candidates.
Candidates are ordered by their distance
from the cursor: `<Tab>` moves forward through the buffer and `<S-Tab>` moves
backward. Completion is returned as normal command-line input, so `'incsearch'`
immediately updates the active search and cursor. Prefix matching follows Neovim's
`'ignorecase'` and `'smartcase'` settings. The selected text is inserted unchanged,
so regular-expression syntax remains under your control.

## Requirements

- Neovim 0.11+
- No external dependencies

## Installation and setup

`searchcmp.nvim` defines only `<Plug>` mappings and does not override normal-mode
keys. Map the search commands explicitly:

```lua
vim.keymap.set('n', '/', '<Plug>(searchcmp-forward)', { remap = true })
vim.keymap.set('n', '?', '<Plug>(searchcmp-backward)', { remap = true })
```

For a search started by these mappings, searchcmp.nvim temporarily handles
`<Tab>` and `<S-Tab>` in the command line, then restores their previous mappings
when the command line closes. This preserves command-line completion provided by
other plugins, such as blink.cmp, outside of an active searchcmp session. If no
candidate matches a prefix, `<Tab>` leaves the command line unchanged.

## Development

```sh
just check
```
