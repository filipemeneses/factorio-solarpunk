-- Orchard trees (prototypes/base/orchard.lua). The game grows the fruit, hands it over, and draws a tree in leaf. This does the rest:
--   - a tree just planted is a sapling for its first crop. It then has a recipe of its own, as only the recipe tells the game which picture to draw;
--   - what hangs on a tree is laid over it: blossom for the first third of a crop on a tree picked empty, then only leaves, then fruit in three steps;
--   - bees: a hive that is out foraging (scripts/beehive.lua) calls on every tree in its reach, and for the length of a crop that tree bears twice as much. The
--     bonus is a module in the trunk, which is a beacon that reaches only its own tree. A tree in blossom feeds the bees in turn;
--   - with Space Age picked fruit spoils, and this keeps fresh what still hangs on a tree.
-- A player who picks another kind in the tree's window changes its looks and nothing else: the crop goes on where it was.
--
-- storage.orchard: a queue of {tree, kind, young, recipe, progress, bonus, made, bees, guest, look, picture, said}

local built = require("scripts.built")
local hidden_parts = require("scripts.hidden-parts")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local upgrade = require("scripts.upgrade")
local forage = require("prototypes.base.forage")
local KINDS = require("prototypes.base.orchard-kinds")

local TREE, TRUNK, FRUIT, BEES = "solarpunk-orchard-tree", "solarpunk-orchard-tree-trunk", "solarpunk-fruit", "solarpunk-orchard-bees"
local TRUNKS = "orchard_trunks" -- in storage, see scripts/hidden-parts.lua
local EVERY, TURN, STEPS = 3, 1, 60 -- ticks, and looks at some trees until all had theirs: every three seconds
local CROP, FULL = 15, 45 -- fruit of a crop without bees, and the most that hangs. The game stops there
local CROP_TICKS = 600 * 60
local SPOILS = script.active_mods["space-age"] -- prototypes/compat/orchard.lua
local BLOSSOM, HALF_GROWN = 1 / 3, 1 / 2 -- of a crop

local KIND_OF, YOUNG = {}, {} -- by recipe
local function recipe_of(kind, young) return "solarpunk-orchard-" .. kind .. (young and "-young" or "") end
for _, kind in ipairs(KINDS) do
  KIND_OF[recipe_of(kind)], KIND_OF[recipe_of(kind, true)], YOUNG[recipe_of(kind, true)] = kind, kind, true
end

-- Turned, a tree is another one: three pictures for four ways, as in the prototype.
local NUMBER = {[defines.direction.north] = 1, [defines.direction.east] = 2, [defines.direction.south] = 3, [defines.direction.west] = 2}
local WAYS = {defines.direction.north, defines.direction.east, defines.direction.south}

local trunks = hidden_parts(TRUNKS, {TREE}, {TRUNK}, function(tree) return {{TRUNK, tree.position.x, tree.position.y}} end)

local function fruit_on(tree) return tree.get_item_count(FRUIT) end

-- Gives a tree its right recipe. The game would start the crop anew and drop the fruit.
local function set_recipe(record)
  local tree, name = record.tree, recipe_of(record.kind, record.young)
  local hanging = tree.set_recipe(name)
  local output = tree.get_output_inventory()
  for _, item in pairs(hanging or {}) do output.insert(item) end
  tree.crafting_progress, tree.bonus_progress = record.progress, record.bonus
  record.recipe = name
end

local function look_of(record, fruit)
  if record.young then return record.progress >= HALF_GROWN and "young" end
  if fruit > 0 then return "fruit-" .. math.min(math.ceil(fruit / CROP), 3) end
  return record.progress < BLOSSOM and "blossom"
end

local function show(record, look)
  local tree = record.tree
  local sprite = look and TREE .. "-" .. record.kind .. "-" .. look .. "-" .. NUMBER[tree.direction]
  local picture = record.picture
  if record.shown == sprite and (not picture or picture.valid) then return end
  record.shown, record.blossom = sprite, look == "blossom"
  if picture and picture.valid then
    if sprite then picture.sprite = sprite end
    picture.visible = sprite and true or false
  elseif sprite then
    record.picture = rendering.draw_sprite{sprite = sprite, surface = tree.surface, target = tree, render_layer = "object"}
  end
end

local function tell(record, light, key, value)
  if record.said == key and record.told == value then return end
  record.said, record.told = key, value
  record.tree.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk.orchard-" .. key, value}}
end

-- Lets the bees in or out. A trunk can be a new one, without them (scripts/hidden-parts.lua).
local function host(record, tick)
  local set = storage[TRUNKS].sets[record.tree.unit_number]
  local trunk = set and set.parts[1]
  if not trunk or not trunk.entity.valid then return false end
  local busy = record.bees > tick
  local guest = busy and trunk.unit or nil
  if record.guest ~= guest then
    local inside = trunk.entity.get_module_inventory()
    if busy then inside.insert({name = BEES}) else inside.clear() end
    record.guest = guest
  end
  return busy
end

local function visit(record)
  local tree = record.tree
  if not tree.valid then return false end -- its picture went with it
  local recipe = tree.get_recipe()
  local name = recipe and recipe.name
  if name ~= record.recipe then -- a player picked another kind, or none, or pasted one
    record.kind = KIND_OF[name] or record.kind
    set_recipe(record)
  end
  if record.young and tree.products_finished ~= record.made then
    record.young = false
    record.progress, record.bonus = tree.crafting_progress, tree.bonus_progress
    set_recipe(record)
  end
  record.progress, record.bonus = tree.crafting_progress, tree.bonus_progress
  local fruit = fruit_on(tree)
  if SPOILS and fruit > 0 then tree.get_output_inventory()[1].spoil_percent = 0 end
  local busy = host(record, game.tick)
  show(record, look_of(record, fruit))
  if record.young then
    tell(record, "green", "young", tostring(math.ceil((1 - record.progress) * CROP_TICKS / tree.crafting_speed / 3600)))
  elseif fruit >= FULL then tell(record, "yellow", "full")
  elseif busy then tell(record, "green", "with-bees")
  else tell(record, "green", "without-bees") end
end

local function record_of(tree)
  local trees = storage.orchard
  local at = trees and trees.index[tree.unit_number]
  return at and trees.list[at]
end

-- grown: a tree that stood there already, or a copy of one. Others are saplings, whatever the blueprint they came from showed.
local function add(tree, grown)
  storage.orchard = storage.orchard or queue.new()
  if record_of(tree) then return end
  local recipe = tree.get_recipe()
  local name = recipe and recipe.name
  local kept = upgrade.taken(tree)
  local record =
  {
    tree = tree, kind = KIND_OF[name] or KINDS[1], young = not grown or YOUNG[name] or false, recipe = name,
    progress = tree.crafting_progress, bonus = tree.bonus_progress, made = tree.products_finished, bees = 0,
  }
  if kept then
    for key, value in pairs(kept) do record[key] = value end
  elseif not grown and tree.direction == defines.direction.north then -- as placed without a thought: every tree of an orchard is another
    tree.direction = WAYS[math.random(#WAYS)]
  end
  queue.add(storage.orchard, tree.unit_number, record)
  if recipe_of(record.kind, record.young) ~= name then set_recipe(record) end
  visit(record)
end

-- A better tree in the place of this one is as old, and keeps its bees. Its kind and its crop the game hands over.
upgrade.remember(TREE, function(tree)
  local record = record_of(tree)
  return record and {kind = record.kind, young = record.young, bees = record.bees}
end)

local function find_trees()
  storage.orchard = storage.orchard or queue.new()
  for _, record in pairs(storage.orchard.list) do -- the pictures may have changed
    if record.picture then record.picture.destroy() end
    record.picture, record.shown, record.said = nil, nil, nil
  end
  for _, surface in pairs(game.surfaces) do
    for _, tree in pairs(surface.find_entities_filtered{name = TREE}) do add(tree, true) end
  end
end

local lib = {trunks = trunks}

-- The nectar of the trees in blossom in an area, and all its trees that bees can call on.
function lib.forage(surface, area)
  local nectar, trees = 0, {}
  if not (storage.orchard and storage.orchard.list[1]) then return nectar, trees end
  for _, tree in pairs(surface.find_entities_filtered{area = area, name = TREE}) do
    local record = record_of(tree)
    if record then
      trees[#trees + 1] = record
      if record.blossom then nectar = nectar + forage.blossom end
    end
  end
  return nectar, trees
end

function lib.pollinate(trees)
  for _, record in pairs(trees) do record.bees = game.tick + CROP_TICKS end
end

lib.on_init = find_trees
lib.on_configuration_changed = find_trees

lib.events = built.events(TREE, function(tree, event) add(tree, event.name == defines.events.on_entity_cloned) end)

-- Right after a player did something to a tree. All else, such as an inserter that picks it, shows at its next turn.
local function at_once(tree)
  local record = tree and tree.valid and tree.name == TREE and record_of(tree)
  if record then visit(record) end
end
lib.events[defines.events.on_gui_closed] = function(event) at_once(event.entity) end
lib.events[defines.events.on_player_fast_transferred] = function(event) at_once(event.entity) end
lib.events[defines.events.on_entity_settings_pasted] = function(event) at_once(event.destination) end
lib.events[defines.events.on_player_rotated_entity] = function(event) at_once(event.entity) end

lib.on_nth_tick = own_turn.add(EVERY, TURN, function(event)
  local trees = storage.orchard
  if trees and trees.list[1] then queue.step(trees, queue.part(trees, (event.tick - TURN) / EVERY, STEPS), visit) end
end)

return lib
