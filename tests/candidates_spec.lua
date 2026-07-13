package.path = './lua/?.lua;./lua/?/init.lua;' .. package.path

local candidates = require 'searchcmp.candidates'

describe('searchcmp.candidates', function()
  local original_unpack
  local original_vim
  local lines

  before_each(function()
    lines = { 'foo bar foo baz foo=bar foo.bar foo9 dev/null' }
    original_unpack = _G.unpack
    original_vim = _G.vim
    _G.unpack = function(values)
      return values[1], values[2], values[3]
    end
    _G.vim = {
      api = {
        nvim_buf_call = function(_, callback)
          callback()
        end,
        nvim_buf_get_lines = function()
          return lines
        end,
      },
      fn = {
        match = function(text, pattern)
          if pattern == [[\u]] and text:find '%u' then
            return 0
          end
          return -1
        end,
        matchstrpos = function(line, _, offset)
          local start_column, end_column = line:find('[%w_]+', offset + 1)
          if not start_column then
            return { '', -1, -1 }
          end
          return { line:sub(start_column, end_column), start_column - 1, end_column }
        end,
        strcharpart = function(text, start, length)
          if length == nil then
            return text:sub(start + 1)
          end
          return text:sub(start + 1, start + length)
        end,
        strchars = function(text)
          return #text
        end,
      },
      o = {
        ignorecase = false,
        magic = true,
        smartcase = false,
      },
    }
  end)

  after_each(function()
    _G.unpack = original_unpack
    _G.vim = original_vim
  end)

  it('completes from a prefix within a word', function()
    lines = { 'echo' }

    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, 'ch', 1)

    assert.are.same({ 'cho' }, { result[1].word })
    assert.are.same(1, result[1].column)
  end)

  it('returns candidate words', function()
    lines = { 'echo' }

    local result = candidates.for_prefix(1, { row = 0, column = 0 }, 'ch', 1)

    assert.are.same({ 'cho' }, result)
  end)

  it('completes a multi-word prefix through its final word', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, 'foo b', 1)

    assert.are.same({ 'foo bar', 'foo baz' }, { result[1].word, result[2].word })
  end)

  it('completes a multi-word prefix that begins within a word', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, 'oo b', 1)

    assert.are.same('oo bar', result[1].word)
    assert.are.same(1, result[1].column)
  end)

  it('completes a prefix with punctuation', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, 'foo=b', 1)

    assert.are.same('foo=bar', result[1].word)
  end)

  it('matches literal escaped characters and preserves their escaping', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, [[dev\/nu]], 1)

    assert.are.same([[dev\/null]], result[1].word)
  end)

  it('matches literal escaped spaces and preserves their escaping', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, [[foo\ b]], 1)

    assert.are.same([[foo\ bar]], result[1].word)
  end)

  it('matches literal escaped punctuation and preserves its escaping', function()
    lines = { 'foo-bar' }

    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, [[foo\-b]], 1)

    assert.are.same([[foo\-bar]], result[1].word)
  end)

  it('does not complete an unescaped slash', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, 'dev/nu', 1)

    assert.are.same({}, result)
  end)

  it('matches escaped magic characters literally', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, [[foo\.b]], 1)

    assert.are.same([[foo\.bar]], result[1].word)
  end)

  it('does not complete Vim regular-expression constructs', function()
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, [[foo\d]], 1)

    assert.are.same({}, result)
  end)

  it('preserves candidate casing when completing escaped slashes', function()
    lines = { 'Dev/null' }
    vim.o.ignorecase = true
    local result = candidates.occurrences_for_prefix(1, { row = 0, column = 0 }, [[dev\/nu]], 1)

    assert.are.same([[Dev\/null]], result[1].word)
  end)
end)
