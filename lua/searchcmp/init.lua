local M = {}

---@param command '/' or '?'
function M.start(command)
  require('searchcmp.session').start(command)
end

---@param direction integer 1 for the next candidate, -1 for the previous candidate
---@param fallback string key notation returned when completion is inactive
---@return string
function M.complete(direction, fallback)
  return require('searchcmp.session').complete(direction, fallback)
end

function M.reset()
  require('searchcmp.session').reset()
end

return M
