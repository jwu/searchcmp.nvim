local matcher = require 'searchcmp.matcher'

local M = {}

---@param prefix string
---@return boolean
local function is_case_sensitive(prefix)
  return not vim.o.ignorecase or (vim.o.smartcase and vim.fn.match(prefix, [[\u]]) ~= -1)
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

local magic_characters = {
  ['.'] = true,
  ['*'] = true,
  ['['] = true,
  [']'] = true,
  ['~'] = true,
  ['^'] = true,
  ['$'] = true,
}

-- Escapes not listed here preserve an ordinary character literally in Vim patterns.
local regular_expression_escapes = {
  ['.'] = true,
  ['*'] = true,
  ['['] = true,
  ['~'] = true,
  ['+'] = true,
  ['='] = true,
  ['?'] = true,
  ['{'] = true,
  ['('] = true,
  [')'] = true,
  ['|'] = true,
  ['<'] = true,
  ['>'] = true,
  ['@'] = true,
  ['&'] = true,
  ['_'] = true,
  ['%'] = true,
  ['z'] = true,
  ['a'] = true,
  ['A'] = true,
  ['b'] = true,
  ['C'] = true,
  ['d'] = true,
  ['D'] = true,
  ['e'] = true,
  ['f'] = true,
  ['F'] = true,
  ['h'] = true,
  ['H'] = true,
  ['i'] = true,
  ['I'] = true,
  ['k'] = true,
  ['K'] = true,
  ['l'] = true,
  ['L'] = true,
  ['m'] = true,
  ['M'] = true,
  ['n'] = true,
  ['o'] = true,
  ['O'] = true,
  ['p'] = true,
  ['P'] = true,
  ['r'] = true,
  ['s'] = true,
  ['S'] = true,
  ['t'] = true,
  ['u'] = true,
  ['U'] = true,
  ['v'] = true,
  ['V'] = true,
  ['w'] = true,
  ['W'] = true,
  ['x'] = true,
  ['X'] = true,
  ['Z'] = true,
}

for digit = 0, 9 do
  regular_expression_escapes[tostring(digit)] = true
end

---@class searchcmp.LiteralPrefix
---@field text string
---@field escaped boolean[] one entry per byte in `text`

---@param prefix string
---@return searchcmp.LiteralPrefix|nil
local function parse_literal_prefix(prefix)
  local characters = {}
  local escaped = {}
  local index = 1

  while index <= #prefix do
    local character = prefix:sub(index, index)
    if character == '\\' then
      local escaped_character = prefix:sub(index + 1, index + 1)
      local is_literal_escape = escaped_character == '/'
        or escaped_character == '\\'
        or vim.o.magic and magic_characters[escaped_character]
        or not regular_expression_escapes[escaped_character]
      if escaped_character == '' or not is_literal_escape then
        return nil
      end
      table.insert(characters, escaped_character)
      table.insert(escaped, true)
      index = index + 2
    elseif character == '/' or vim.o.magic and magic_characters[character] then
      return nil
    else
      table.insert(characters, character)
      table.insert(escaped, false)
      index = index + 1
    end
  end

  return { text = table.concat(characters), escaped = escaped }
end

---@param prefix searchcmp.LiteralPrefix
---@param phrase string
---@return string
local function render_phrase(prefix, phrase)
  local parts = {}
  local phrase_index = 1

  for _, is_escaped in ipairs(prefix.escaped) do
    if is_escaped then
      table.insert(parts, '\\')
    end
    table.insert(parts, phrase:sub(phrase_index, phrase_index))
    phrase_index = phrase_index + 1
  end

  return table.concat(parts) .. phrase:sub(phrase_index)
end

---@param line string
---@param start_column integer
---@param prefix_end integer
---@return integer|nil
local function final_word_end(line, start_column, prefix_end)
  local offset = start_column
  while offset < #line do
    local _, word_start, word_end = unpack(vim.fn.matchstrpos(line, [[\k\+]], offset))
    if word_start == -1 or word_start >= prefix_end then
      return nil
    end
    if prefix_end <= word_end then
      return word_end
    end
    offset = word_end
  end
end

---@param buffer integer
---@param prefix string
---@param case_sensitive boolean
---@return searchcmp.Occurrence[]
function M.collect_phrases(buffer, prefix, case_sensitive)
  local literal_prefix = parse_literal_prefix(prefix)
  if not literal_prefix then
    return {}
  end

  local occurrences = {}
  local comparable_prefix = case_sensitive and literal_prefix.text or literal_prefix.text:lower()

  vim.api.nvim_buf_call(buffer, function()
    for row, line in ipairs(vim.api.nvim_buf_get_lines(buffer, 0, -1, false)) do
      local offset = 0
      while offset < #line do
        local word, word_start, word_end = unpack(vim.fn.matchstrpos(line, [[\k\+]], offset))
        if word_start == -1 then
          break
        end

        for character_index = 0, vim.fn.strchars(word) - 1 do
          local leading = vim.fn.strcharpart(word, 0, character_index)
          local start_column = word_start + #leading
          local remainder = line:sub(start_column + 1)
          local comparable_remainder = case_sensitive and remainder or remainder:lower()
          local prefix_end = start_column + #literal_prefix.text
          local phrase_end = final_word_end(line, start_column, prefix_end)
          if
            comparable_remainder:sub(1, #literal_prefix.text) == comparable_prefix and phrase_end
          then
            local phrase = line:sub(start_column + 1, phrase_end)
            table.insert(occurrences, {
              word = render_phrase(literal_prefix, phrase),
              row = row - 1,
              column = start_column,
              end_column = phrase_end,
            })
          end
        end
        offset = word_end
      end
    end
  end)

  return occurrences
end

---@param occurrences searchcmp.Occurrence[]
---@return searchcmp.Occurrence[]
local function collect_word_suffixes(occurrences)
  local suffixes = {}

  for _, occurrence in ipairs(occurrences) do
    for character_index = 0, vim.fn.strchars(occurrence.word) - 1 do
      local leading = vim.fn.strcharpart(occurrence.word, 0, character_index)
      table.insert(suffixes, {
        word = vim.fn.strcharpart(occurrence.word, character_index),
        row = occurrence.row,
        column = occurrence.column + #leading,
        end_column = occurrence.end_column,
      })
    end
  end

  return suffixes
end

---@param buffer integer
---@param prefix string
---@param case_sensitive boolean
---@return searchcmp.Occurrence[]
local function collect_for_prefix(buffer, prefix, case_sensitive)
  if prefix:find '[^%w_]' then
    return M.collect_phrases(buffer, prefix, case_sensitive)
  end

  local words = M.collect(buffer)
  if prefix == '' then
    return words
  end
  return collect_word_suffixes(words)
end

---@param buffer integer
---@param cursor { row: integer, column: integer }
---@param prefix string
---@param direction integer
---@return searchcmp.Occurrence[]
function M.occurrences_for_prefix(buffer, cursor, prefix, direction)
  local case_sensitive = is_case_sensitive(prefix)
  return matcher.order_occurrences(
    collect_for_prefix(buffer, prefix, case_sensitive),
    prefix,
    cursor,
    direction,
    case_sensitive
  )
end

---@param buffer integer
---@param cursor { row: integer, column: integer }
---@param prefix string
---@param direction integer
---@return string[]
function M.for_prefix(buffer, cursor, prefix, direction)
  local case_sensitive = is_case_sensitive(prefix)
  local occurrences = matcher.order_occurrences(
    collect_for_prefix(buffer, prefix, case_sensitive),
    prefix,
    cursor,
    direction,
    case_sensitive
  )
  local words = {}
  for index, occurrence in ipairs(occurrences) do
    words[index] = occurrence.word
  end
  return words
end

return M
