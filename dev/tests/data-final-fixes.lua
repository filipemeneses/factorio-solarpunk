-- Checks of the art, which a headless run never loads and a script can't read. A failure stops the game
-- from loading, which fails the test.

-- Rolling stock on rail ramps: without its own sloped pictures and wheels a train stays level there and
-- comes away from its wheels. Vanilla's are 160 frames, 1.25 degrees apart.
if mods["elevated-rails"] then
  local FRAMES, STEP = 160, 1.25

  local function check_sheet(sheet, label)
    assert(sheet, label .. " is missing")
    if sheet.layers then
      for i, layer in ipairs(sheet.layers) do check_sheet(layer, label .. " layer " .. i) end
      return
    end
    assert(sheet.direction_count == FRAMES, label .. " has " .. tostring(sheet.direction_count) .. " frames")
    local room = #(sheet.filenames or {}) * (sheet.line_length or 0) * (sheet.lines_per_file or 0)
    assert(room >= FRAMES, label .. " has room for only " .. room .. " frames")
  end

  local function check_pictures(train, key)
    local pictures, label = train[key], train.name .. " " .. key
    if not pictures then return end
    check_sheet(pictures.sloped, label .. ".sloped")
    assert(pictures.slope_angle_between_frames == STEP, label .. " has the wrong angle between frames")
  end

  for _, kind in pairs({"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon"}) do
    for name, train in pairs(data.raw[kind] or {}) do
      if name:find("^solarpunk%-") then
        for _, key in pairs({"pictures", "front_light_pictures", "wheels"}) do check_pictures(train, key) end
        assert(train.elevated_rail_sound, name .. " has no elevated_rail_sound")
        assert(train.drive_over_elevated_tie_trigger, name .. " has no drive_over_elevated_tie_trigger")
      end
    end
  end
end

-- The timber canopy: the game lights a section only where the lamps have an entry for its picture.
local canopy = data.raw["simple-entity-with-owner"]["solarpunk-timber-canopy"]
assert(#canopy.stateless_visualisation_variations == #canopy.pictures and #canopy.lower_pictures == #canopy.pictures,
  "every growth of the timber canopy needs its own post, shadow and lamps")

-- "Toggle visibility of tall entities" makes these see-through and lets the mouse through. Nothing else may lose its mouse unasked.
local TALL =
{
  ["solarpunk-timber-canopy"] = true, ["solarpunk-solar-canopy"] = true, ["solarpunk-wind-turbine"] = true,
  ["solarpunk-timber-wind-turbine"] = true, ["solarpunk-wind-turbine-2"] = true, ["solarpunk-journey-tree"] = true,
  ["solarpunk-offshore-wind-turbine"] = true, ["solarpunk-offshore-substation"] = true,
  ["solarpunk-green-bridge"] = true, ["solarpunk-green-bridge-end-west"] = true, ["solarpunk-green-bridge-end-east"] = true,
  ["solarpunk-green-bridge-end-north"] = true, ["solarpunk-green-bridge-end-south"] = true, -- the ends draw its span
}
for kind in pairs(defines.prototypes.entity) do
  for name, entity in pairs(data.raw[kind] or {}) do
    if name:find("^solarpunk%-") then
      assert((entity.tall or false) == (TALL[name] or false), name .. " should " .. (TALL[name] and "" or "not ") .. "be marked as tall")
      TALL[name] = nil
    end
  end
end
assert(not next(TALL), "no prototype " .. tostring(next(TALL)))

-- Shadows of a character are never cut into pieces. Renai Transportation copies every character and puts one empty pixel in place of its
-- shadows, and the game can't cut that: it stopped while it loaded the sprites.
for name, character in pairs(data.raw["character"]) do
  for _, animations in pairs(character.animations or {}) do
    for key, animation in pairs(animations) do
      for _, layer in pairs(type(animation) == "table" and animation.layers or {}) do
        assert(not (layer.draw_as_shadow and (layer.dice or layer.dice_x or layer.dice_y)), name .. ": the shadow of " .. key .. " is cut into pieces")
      end
    end
  end
end

-- Pictures cut into pieces (`dice`), which keeps empty space out of video memory. With more than one picture and `repeat_count` the game draws only
-- the first round and then nothing. One that is cut in one place and whole in another lies in video memory twice. And of what a script draws
-- with a first layer in pieces, the game shows nothing once the point it hangs on is a little out of view, so there the first layer has to be whole.
do
  local cut, whole = {}, {}
  local function look(value, seen)
    if seen[value] then return end
    seen[value] = true
    local file = value.filename or type(value.filenames) == "table" and value.filenames[1]
    file = type(file) == "string" and file:find("^__solarpunk__/graphics/") and file .. " at " .. (value.x or 0) .. ", " .. (value.y or 0)
    if file and value.dice then
      assert((value.repeat_count or 1) == 1 or (value.frame_count or 1) == 1, file .. " is cut into pieces and repeated")
      cut[file] = true
    elseif file then whole[file] = true end
    for _, inner in pairs(value) do if type(inner) == "table" then look(inner, seen) end end
  end
  for kind, prototypes in pairs(data.raw) do
    local drawn = kind == "animation" or kind == "sprite" or kind == "rotated-animation"
    for name, prototype in pairs(prototypes) do
      if name:find("^solarpunk%-") then
        look(prototype, {})
        assert(not (drawn and (prototype.layers and prototype.layers[1] or prototype).dice), name .. " vanishes at the edge of the screen")
      end
    end
  end
  assert(next(cut), "nothing is cut into pieces")
  for file in pairs(cut) do assert(not whole[file], file .. " is cut into pieces in one place and whole in another") end
end

-- The journey tree: a string of every light there is, on every look with flowers, and what each lights at night. While it gives, its five crowns shine too.
do
  local tree, lights = data.raw["simple-entity-with-owner"]["solarpunk-journey-tree"], 0
  for _, light in ipairs(require("__solarpunk__/prototypes/base/journey-lights")) do
    if data.raw["item"][light.item] then lights = lights + 1 end
  end
  assert(#tree.stateless_visualisation_variations == #tree.pictures, "every look of the journey tree needs its own night")
  for i = 2, #tree.pictures do
    assert(#tree.pictures[i].layers == 2 + lights, "look " .. i .. " of the journey tree lacks a string of lights")
    local lit, sap, crowns = 0, 0, 0
    for _, shown in ipairs(tree.stateless_visualisation_variations[i]) do
      local file = shown.animation.filename
      if file:find("/glow%-") then lit = lit + 1 elseif file:find("/sap%-") then sap = sap + 1 elseif shown.light then crowns = crowns + 1 end
    end
    assert(lit == lights, "look " .. i .. " of the journey tree lacks the light of a string")
    assert(sap == (i % 2 == 0 and 1 or 0), "light rises in the wood of the journey tree when it gives, and only then: look " .. i)
    assert(crowns == (i % 2 == 0 and 5 or 0), "the crowns of the journey tree shine when it gives, and only then: look " .. i)
  end
end

-- What we copy from the game must not keep the upgrade that another mod gave it. Bob's Logistics gives the locomotive one, and the game stopped
-- when a third mod then moved only Bob's into another group. Without the crash a solar locomotive would become a coal one.
for kind in pairs(defines.prototypes.entity) do
  for name, entity in pairs(data.raw[kind] or {}) do
    if name:find("^solarpunk%-") and not name:find("^solarpunk%-tests%-") and entity.next_upgrade then
      assert(entity.next_upgrade:find("^solarpunk%-"), name .. " has another mod's " .. entity.next_upgrade .. " as its next upgrade")
    end
  end
end
