local candidates = require 'searchcmp.candidates'

local M = {}

---@class searchcmp.CommandLineMapping
---@field callback function|string
---@field opts vim.keymap.set.Opts

---@class searchcmp.Session
---@field buffer integer
---@field cursor { row: integer, column: integer }
---@field candidates searchcmp.Occurrence[]
---@field index integer
---@field last_completion string|nil
---@field command_line_mappings table<string, searchcmp.CommandLineMapping|false>
local session

---@param key string
---@return string
local function keycode(key)
  return vim.keycode(key)
end

---@param command string
---@return boolean
local function is_search_command(command)
  return command == '/' or command == '?'
end

---@param lhs string
---@return searchcmp.CommandLineMapping|false
local function save_mapping(lhs)
  local mapping = vim.fn.maparg(lhs, 'c', false, true)
  if vim.tbl_isempty(mapping) then
    return false
  end

  return {
    callback = mapping.callback or mapping.rhs,
    opts = {
      desc = mapping.desc,
      expr = mapping.expr == 1,
      noremap = mapping.noremap == 1,
      nowait = mapping.nowait == 1,
      replace_keycodes = mapping.replace_keycodes == 1,
      script = mapping.script == 1,
      silent = mapping.silent == 1,
    },
  }
end

---@param lhs string
---@param mapping searchcmp.CommandLineMapping|false
local function restore_mapping(lhs, mapping)
  vim.keymap.del('c', lhs)
  if mapping then
    vim.keymap.set('c', lhs, mapping.callback, mapping.opts)
  end
end

local function install_completion_mappings()
  session.command_line_mappings = {
    ['<Tab>'] = save_mapping '<Tab>',
    ['<S-Tab>'] = save_mapping '<S-Tab>',
  }

  vim.keymap.set('c', '<Tab>', function()
    return M.complete(1, '<Tab>')
  end, { desc = 'Select the next searchcmp candidate', expr = true })
  vim.keymap.set('c', '<S-Tab>', function()
    return M.complete(-1, '<S-Tab>')
  end, { desc = 'Select the previous searchcmp candidate', expr = true })
end

---@param direction integer
---@param fallback string
---@return string
function M.complete(direction, fallback)
  if not session or not is_search_command(vim.fn.getcmdtype()) then
    return keycode(fallback)
  end

  if not vim.api.nvim_buf_is_valid(session.buffer) then
    M.reset()
    return keycode(fallback)
  end

  local command_line = vim.fn.getcmdline()
  if command_line ~= session.last_completion then
    session.candidates =
      candidates.occurrences_for_prefix(session.buffer, session.cursor, command_line, 1)
    session.index = 0
  end

  if #session.candidates == 0 then
    return ''
  end

  session.index = ((session.index + direction - 1) % #session.candidates) + 1
  local candidate = session.candidates[session.index]
  session.last_completion = candidate.word
  return keycode '<C-E><C-U>' .. candidate.word
end

---@param command string '/' or '?'
function M.start(command)
  if not is_search_command(command) then
    error(('Unsupported search command: %s'):format(command))
  end

  local window = vim.api.nvim_get_current_win()
  local cursor = vim.api.nvim_win_get_cursor(window)
  session = {
    buffer = vim.api.nvim_win_get_buf(window),
    cursor = { row = cursor[1] - 1, column = cursor[2] },
    candidates = {},
    command_line_mappings = {},
    index = 0,
  }
  install_completion_mappings()
  vim.api.nvim_feedkeys(keycode(command), 'n', false)
end

function M.reset()
  if not session then
    return
  end

  for lhs, mapping in pairs(session.command_line_mappings) do
    restore_mapping(lhs, mapping)
  end
  session = nil
end

return M
