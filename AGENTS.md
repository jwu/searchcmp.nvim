# AGENTS.md

## Project

This repository is `searchcmp.nvim`, a Neovim plugin written in Lua. It will provide completion for Neovim search input.

The project targets:

- Neovim 0.11+
- Lua plugin conventions for Neovim
- a small public API with opt-in configuration

## Key structure

- `plugin/searchcmp.lua` — auto-loaded entry point; add commands, autocmds, and `<Plug>` mappings here when needed
- `lua/searchcmp/init.lua` — public Lua API surface
- `lua/searchcmp/` — implementation modules
- `lua/searchcmp/health.lua` — `:checkhealth searchcmp` integration when runtime behavior exists
- `doc/searchcmp.txt` — Vim help; keep in sync with user-visible behavior
- `tests/` — Busted tests
- `.agents/skills/effective-neovim/` — local Neovim development guidance

## Current behavior

The plugin completes current-buffer word prefixes during `/` and `?` searches,
following Neovim's `ignorecase` and `smartcase` settings. Candidates are ordered by their distance from the cursor;
`<Tab>` moves forward and `<S-Tab>` moves backward. It defines only opt-in
`<Plug>` mappings, has no external dependencies, and targets Neovim 0.11+.

Ask before changing candidate sources, matching, case handling, ranking, trigger keys,
command-line UI behavior, mappings, commands, dependencies, or public APIs.

## Working rules

- Use 2 spaces for indentation.
- Keep plugin startup light and defer `require()` calls from commands/autocmd callbacks.
- Do not force users to call `setup()` for basic functionality.
- Prefer `<Plug>` mappings over automatic default mappings.
- Prefer one scoped user command with subcommands over several global commands.
- Use LuaCATS annotations for public APIs and configuration.
- Add or update Busted tests with implementation changes.
- When user-visible behavior changes, update both `README.md` and `doc/searchcmp.txt`.
- Provide `lua/searchcmp/health.lua` before releasing functionality that has dependencies or configuration.

## Commands

```sh
just fmt
just lint
just test
just check
```

The test suite is intentionally empty until behavior is specified.

## Safety / ask first

Ask before:

- choosing search-completion sources, matching, ranking, or acceptance semantics
- adding default mappings, commands, or popup UI behavior
- introducing runtime dependencies
- changing public APIs or compatibility guarantees
- performing unrelated large refactors
