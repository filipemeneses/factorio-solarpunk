-- Cuts a pet's name to the longest that fits, in whole letters.
local LONGEST = 60 -- bytes: 60 plain letters, or 20 Chinese ones

return function(name)
  if #name <= LONGEST then return name end
  -- With the byte after the last that fits, the letter it belongs to goes, whether it is the next one or half of this one.
  return (name:sub(1, LONGEST + 1):gsub("[^\128-\191][\128-\191]*$", ""))
end
