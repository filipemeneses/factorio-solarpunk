# Item icons

Every item icon is modelled for 64 px in one Blender studio, so they match vanilla's and each other.
`icon_studio.py` makes the garden tiers, paths, overgrown concretes, seed bomb and sapling;
`building_icons.py` makes the buildings and the rover.

```
blender -b --factory-startup --python art/icons/icon_studio.py -- RENDER_DIR [name ...]
blender -b --factory-startup --python art/icons/building_icons.py -- RENDER_DIR [name ...]
python art/icons/grade.py RENDER_DIR solarpunk/graphics/icons solarpunk/graphics/technology
```

`grade.py` needs numpy and Pillow. The last folder is for the grove's technology picture. The whole set renders in well under a minute on a GPU.

## Tiles and the seed bomb

Measured from vanilla's landfill, concretes, Gleba soils and capsules (Factorio 2.1). Brightness is 0-255.

| | Rule |
|---|---|
| Angle | Camera pitched 45°. Blocks turned 20°: a wide front, a narrow left side |
| Block | Height 0.74 of the width, as concrete's. Longest side 60 px of 64 |
| Light | Key from the upper left. Top brightest (vanilla concrete about 160), left side about half that, front darkest (about 45) |
| Foot | Fronts darken toward the bottom. No cast shadow: vanilla's icons have none |
| Rim | Convex edges painted pale. A weak cool rim light from the back right |
| Range | Darkest 5% below about 35, brightest 5% about 185-235, mean about 75-120 |
| Shape | 5-12 big forms, not hundreds of fine ones. Tops are quilted into about 3 x 3 cushions, like landfill |
| Palette | Olive-yellow greens, warm grey stone, red-brown soil. One strong accent per icon |
| Test | Judge at 32 px beside vanilla, not at full size |

## Fluids

Vanilla draws liquids as drops and gases as molecules. Its molecules are 56-60 px wide, 41-43 px tall and cover 33-45% of
the square, with no edge wear. They are lit brighter than items (mean about 100-145), but fall to near black at the
lower right, and their hydrogens are pale grey. Round things use `turn_key`, which brings the key light to the front and
dims the blue rim.

## Buildings

Vanilla doesn't shrink a building for its icon, it redraws it: squat, with a few exaggerated parts.

- **Redraw, don't shrink.** Shorten towers, thicken struts and enlarge the part that says what it does.
- **Angle:** lower than the game's camera, 22-30° for tall things and 40-48° for wide ones, so fronts show.
- **Vehicles** face the lower right, as the car and tank do: turned 44° from side-on, camera at 42°.
- **Light:** the same upper-left key, brought round to the front, and the cool rim from the right.
- **Surface:** pale worn edges, dark dirty corners, soot streaking down. Nothing clean but glass and blades.
- **Accents:** fire, sunlit glass, copper or orange, one or two an icon. Fires glow bright.
- **Fill the slot.** The longest side is 61 px. Vanilla's machines cover about 55-75% of the square and its poles
  8-26%; ours cover about 50-65%, poles about 30%, and turbines about 25%, as far as three blades go.
- **Keep it calm.** No leaves outside the planter and tracker: they turn to noise at 32 px. Pure white stays under
  about 5% of the icon, and buildings are sharpened less than tiles (`grade.py`).
- **Mold and grass:** new buildings get a touch: a green stain or two and at most two small tufts at the foot.
- **Shadow:** only the lamp-post pole, wind pole, charging post and rover have the soft dark one that vanilla's car and small poles have.

## Telling them apart

- **Garden grass:** lawn first, three daisies.
- **Flower meadow:** long grass, red poppies.
- **Cottage garden:** purple lupin spires, the only tier that breaks upward.
- **Flower garden:** big pink, red and cream roses.
- **Flower carpet:** no lawn, each cushion a different colour.
- **Overgrown concretes:** vanilla's own block shapes, taken over by moss.
- **Seed bomb:** clay, seeds and crossed twine, with a sprout.
- **Sapling:** a stem and few big leaves over a tied sack of roots. The stem must show between them, or it is a potted
  herb. Vanilla's tree icons are dark and have many small leaves; the seeds are acorns.
- **Solar kiln and furnace:** stone with an arched mouth, against a steel tank with rusty hoops and a grate. Both under the same pale, ringed lens.
- **Retrofit workbench:** the machine on its wheel and the orange arm that holds the new half, without the timber frame. The wheel has 12 thick teeth where
  the building's has 24. Icon and technology picture come from factorio-art's `retrofit-workbench/pictures.py MOD`, not from `building_icons.py`.
- **Wind turbines:** slim blades on steel legs, against broad blades on a stout concrete tower.
- **Biogas:** a big round body in straw yellow-green, where petroleum gas is a black cross. No red atoms: those are sulfuric acid.
- **Fertilizer:** an open sack with a blue patch. The sprout stays small and to one side, as the seed bomb has the big one.
- **Biogas digester:** a khaki steel drum like the storage tank's, told apart by its cream band, black hose, and the dark
  slurry inside a pale ring. Its rust stays brown: orange is the rainwater collector's copper.
- **Biogas generator:** the only wheel lying flat, in the only copper ring.
- **Restoration port:** the roboport's hatch and arms round a pool of the game's clear water, with a drone over it. It has its own
  grade in `grade.py`: shadows as dark as the roboport's, strong colour, and a light blur instead of sharpening. Its body, rims, square gate, blue arms and red wires are the roboport's. Its technology picture is
  the building's own sprites, from factorio-art's `restoration-port/technology.py MOD`.
- **Garden pond:** a ring of pale stones round dark blue-green water, with one white lily. The three shapes in its window are
  the same icon; the item is the rectangle. Keep the gaps between stones thin, or they look like teeth.
- **Daisugi grove:** the building's real claw and shed, not simplified ones, with the claw three to four times too large. No tree.
  factorio-art's `daisugi-grove/icon_scene.py` renders `claw`, `shed` and `technology`. `icon_layers.py` there joins the first two
  with a black shadow between them. Save them as `daisugi-grove.png` and `daisugi-grove-technology.png` for `grade.py`. Don't run that folder's older `icons.py` over them.
- **Sun lily:** three petals of five big plates each in a pale float pipe, and the pole for the wires, though the real one has five petals. Smaller plates turn to dots at 32 px.
- **Sunflower tracker:** six broad petals with one line across, though the real one has ten.
- **Wind pole:** the big electric pole's blue lattice, under two big half-drum scoops.
- **Solar locomotive:** a smooth moulded nose with a dark windscreen and blue cells on the roof, against the diesel's open grille.
- **Charging post:** a blue-grey steel cabinet with four lit bars, a blue and a red wire, and an orange plug on a yellow cable, after the accumulator.

## Alerts

`graphics/icons/alerts` holds the restoration port's two alert icons, flat triangles like the game's own. They are drawn by
`examples/solarpunk-alerts/build.py` in the factorio-art repo.

## Shortcuts

`graphics/icons/shortcuts` holds the two tree shortcuts and the tool's cursor icon, flat like the game's own. They are drawn
by `examples/solarpunk-shortcuts/build.py` in the factorio-art repo.
