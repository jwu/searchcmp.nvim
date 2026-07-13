local matcher = require 'searchcmp.matcher'

describe('searchcmp.matcher', function()
  local occurrences = {
    { word = 'apple', row = 0, column = 0, end_column = 5 },
    { word = 'apricot', row = 0, column = 8, end_column = 15 },
    { word = 'apple', row = 1, column = 0, end_column = 5 },
    { word = 'apex', row = 1, column = 8, end_column = 12 },
    { word = 'banana', row = 2, column = 0, end_column = 6 },
  }

  it('returns prefix matches in forward order from the cursor', function()
    local result = matcher.order_occurrences(occurrences, 'ap', { row = 0, column = 10 }, 1)

    assert.are.same({ 'apricot', 'apple', 'apex' }, {
      result[1].word,
      result[2].word,
      result[3].word,
    })
  end)

  it('returns prefix matches in backward order from the cursor', function()
    local result = matcher.order_occurrences(occurrences, 'ap', { row = 0, column = 10 }, -1)

    assert.are.same({ 'apricot', 'apple', 'apex' }, {
      result[1].word,
      result[2].word,
      result[3].word,
    })
  end)

  it('keeps the current word occurrence first for a matching prefix', function()
    local result = matcher.order_occurrences(occurrences, 'ap', { row = 0, column = 10 }, 1)

    assert.are.same({ word = 'apricot', row = 0, column = 8, end_column = 15 }, result[1])
  end)

  it('can match prefixes without case sensitivity', function()
    local result = matcher.order_occurrences(
      { { word = 'Apple', row = 0, column = 0, end_column = 5 } },
      'ap',
      {
        row = 0,
        column = 0,
      },
      1,
      false
    )

    assert.are.same('Apple', result[1].word)
  end)

  it('returns no candidates when the prefix does not match', function()
    local result = matcher.order_occurrences(occurrences, 'carrot', { row = 0, column = 0 }, 1)

    assert.are.same({}, result)
  end)
end)
