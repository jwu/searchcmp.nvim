if vim.g.loaded_searchcmp then
  return
end
vim.g.loaded_searchcmp = true

vim.keymap.set('n', '<Plug>(searchcmp-forward)', function()
  require('searchcmp').start '/'
end, { desc = 'Start a forward search with searchcmp' })

vim.keymap.set('n', '<Plug>(searchcmp-backward)', function()
  require('searchcmp').start '?'
end, { desc = 'Start a backward search with searchcmp' })

vim.keymap.set('c', '<Plug>(searchcmp-next)', function()
  return require('searchcmp').complete(1, '<Tab>')
end, { desc = 'Select the next searchcmp candidate', expr = true })

vim.keymap.set('c', '<Plug>(searchcmp-previous)', function()
  return require('searchcmp').complete(-1, '<S-Tab>')
end, { desc = 'Select the previous searchcmp candidate', expr = true })

vim.api.nvim_create_autocmd('CmdlineLeave', {
  group = vim.api.nvim_create_augroup('searchcmp', { clear = true }),
  callback = function()
    require('searchcmp').reset()
  end,
})
