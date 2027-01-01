-- The name of the item that a player holds, also when it is only its ghost. Nil with an empty hand.
return function(player)
  local stack = player.cursor_stack
  if stack and stack.valid_for_read then return stack.name end
  local ghost = player.cursor_ghost
  local name = ghost and ghost.name
  return type(name) == "userdata" and name.name or name
end
