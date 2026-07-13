local matcher = require 'searchcmp.matcher'

local M = {}

---@param prefix string
---@return boolean
local function is_case_sensitive(prefix)
  if not vim.o.ignorecase then
    return true
  end
  if vim.o.smartcase and vim.fn.match(prefix, [[\u]]) ~= -1 then
    return true
  end
  return false
end

---@param buffer integer
---@return searchcmp.Occurrence[]
function M.collect(buffer)
  local occurrences = {}

  vim.api.nvim_buf_call(buffer, function()
    for row, line in ipairs(vim.api.nvim_buf_get_lines(buffer, 0, -1, false)) do
      local offset = 0
      while offset < #line do
        local word, start_column, end_column = unpack(vim.fn.matchstrpos(line, [[\k\+]], offset))
        if start_column == -1 then
          break
        end

        table.insert(occurrences, {
          word = word,
          row = row - 1,
          column = start_column,
          end_column = end_column,
        })
        offset = end_column
      end
    end
  end)

  return occurrences
end

---@param buffer integer
---@param cursor { row: integer, column: integer }
---@param prefix string
---@param direction integer
---@return searchcmp.Occurrence[]
function M.occurrences_for_prefix(buffer, cursor, prefix, direction)
  return matcher.order_occurrences(
    M.collect(buffer),
    prefix,
    cursor,
    direction,
    is_case_sensitive(prefix)
  )
end

---@param buffer integer
---@param cursor { row: integer, column: integer }
---@param prefix string
---@param direction integer
---@return string[]
function M.for_prefix(buffer, cursor, prefix, direction)
  return matcher.order(M.collect(buffer), prefix, cursor, direction, is_case_sensitive(prefix))
end

return M
