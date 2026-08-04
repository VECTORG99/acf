-- src/utils.lua
-- Utility functions for the sample project.

local Utils = {}

-- Split a string by delimiter.
function Utils.split(str, delim)
  local parts = {}
  for part in string.gmatch(str, "[^" .. delim .. "]+") do
    table.insert(parts, part)
  end
  return parts
end

-- Trim whitespace from both ends.
function Utils.trim(str)
  return str:match("^%s*(.-)%s*$")
end

return Utils
