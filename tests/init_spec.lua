package.path = './lua/?.lua;./lua/?/init.lua;' .. package.path

describe('searchcmp', function()
  it('exports a module', function()
    assert.is_table(require 'searchcmp')
  end)
end)
