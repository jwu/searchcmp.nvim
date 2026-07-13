local M = {}

---@class searchcmp.Occurrence
---@field word string
---@field row integer 0-indexed buffer row
---@field column integer 0-indexed byte column
---@field end_column integer 0-indexed exclusive byte column

---@param word string
---@param prefix string
---@param case_sensitive boolean
---@return boolean
local function matches_prefix(word, prefix, case_sensitive)
  if not case_sensitive then
    word = word:lower()
    prefix = prefix:lower()
  end
  return word:sub(1, #prefix) == prefix
end

---@param occurrence searchcmp.Occurrence
---@param cursor { row: integer, column: integer }
---@return boolean
local function contains_cursor(occurrence, cursor)
  return occurrence.row == cursor.row
    and occurrence.column <= cursor.column
    and cursor.column < occurrence.end_column
end

---@param occurrence searchcmp.Occurrence
---@param cursor { row: integer, column: integer }
---@return boolean
local function is_after_cursor(occurrence, cursor)
  return occurrence.row > cursor.row
    or (occurrence.row == cursor.row and occurrence.column >= cursor.column)
end

---@param occurrence searchcmp.Occurrence
---@param cursor { row: integer, column: integer }
---@return boolean
local function is_before_cursor(occurrence, cursor)
  return occurrence.row < cursor.row
    or (occurrence.row == cursor.row and occurrence.end_column <= cursor.column)
end

---@param occurrences searchcmp.Occurrence[]
---@param prefix string
---@param cursor { row: integer, column: integer }
---@param direction integer 1 for forward, -1 for backward
---@param case_sensitive? boolean defaults to true
---@return searchcmp.Occurrence[]
function M.order_occurrences(occurrences, prefix, cursor, direction, case_sensitive)
  if case_sensitive == nil then
    case_sensitive = true
  end
  local matching = {}
  for _, occurrence in ipairs(occurrences) do
    if matches_prefix(occurrence.word, prefix, case_sensitive) then
      table.insert(matching, occurrence)
    end
  end

  if #matching == 0 then
    return {}
  end

  local pivot
  if direction > 0 then
    for index, occurrence in ipairs(matching) do
      if contains_cursor(occurrence, cursor) or is_after_cursor(occurrence, cursor) then
        pivot = index
        break
      end
    end
    pivot = pivot or 1
  else
    for index = #matching, 1, -1 do
      local occurrence = matching[index]
      if contains_cursor(occurrence, cursor) or is_before_cursor(occurrence, cursor) then
        pivot = index
        break
      end
    end
    pivot = pivot or #matching
  end

  local candidates = {}
  local seen = {}
  for offset = 0, #matching - 1 do
    local index = ((pivot - 1 + (offset * direction)) % #matching) + 1
    local occurrence = matching[index]
    if not seen[occurrence.word] then
      seen[occurrence.word] = true
      table.insert(candidates, occurrence)
    end
  end

  return candidates
end

---@param occurrences searchcmp.Occurrence[]
---@param prefix string
---@param cursor { row: integer, column: integer }
---@param direction integer 1 for forward, -1 for backward
---@param case_sensitive? boolean defaults to true
---@return string[]
function M.order(occurrences, prefix, cursor, direction, case_sensitive)
  local words = {}
  for _, occurrence in
    ipairs(M.order_occurrences(occurrences, prefix, cursor, direction, case_sensitive))
  do
    table.insert(words, occurrence.word)
  end
  return words
end

return M
