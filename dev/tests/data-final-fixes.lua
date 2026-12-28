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
  ["solarpunk-timber-wind-turbine"] = true, ["solarpunk-wind-turbine-2"] = true,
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

-- What we copy from the game must not keep the upgrade that another mod gave it. Bob's Logistics gives the locomotive one, and the game stopped
-- when a third mod then moved only Bob's into another group. Without the crash a solar locomotive would become a coal one.
for kind in pairs(defines.prototypes.entity) do
  for name, entity in pairs(data.raw[kind] or {}) do
    if name:find("^solarpunk%-") and not name:find("^solarpunk%-tests%-") and entity.next_upgrade then
      assert(entity.next_upgrade:find("^solarpunk%-"), name .. " has another mod's " .. entity.next_upgrade .. " as its next upgrade")
    end
  end
end
