// node art/preview/rover_mask.cjs <renders/main__passes> <freshly packed sheets> (requires pngjs)
// Bake the tint mask and exposed rust together, keeping untinted oxide under paint chips.
const fs = require('node:fs');
const path = require('node:path');
const { PNG } = require('pngjs');
const dir = process.argv[3];
const file = suffix => path.join(dir, 'solarpunk-solar-rover-' + suffix + '.png');
const sheets = [1, 2].map(n => PNG.sync.read(fs.readFileSync(file('main-' + n))));
// Contact shadows affect the main sprite crop, so read the packer's offsets.
const layout = fs.readFileSync(path.join(dir, 'solarpunk-solar-rover-main.lua'), 'utf8');
const rows = Number(layout.match(/lines_per_file = (\d+)/)[1]);
const height = Number(layout.match(/height = (\d+)/)[1]);
const [, sx, sy] = layout.match(/by_pixel\(\s*([-\d.]+),\s*([-\d.]+)/);
const left = 160 + 2 * sx - sheets[0].width / 2;
const top = 128 + 2 * sy - height / 2;
const mask = new PNG({ width: 184, height: 128 * 64 });
// Sorted Blender object indices after rover_model.py adds the front arches.
const arches = new Set([125, 126, 128, 130]);
const hood = 132, badge = 326;
const panels = new Set([...arches, hood, badge]);
const clamp = x => Math.max(0, Math.min(1, x));
function noise(x, y) {
    const u = Math.floor(x), v = Math.floor(y);
    function hash(a, b) {
        const n = Math.sin(a * 127.1 + b * 311.7) * 43758.5453;
        return n - Math.floor(n);
    }
    const row = b => hash(u, b) * (1 - x + u) + hash(u + 1, b) * (x - u);
    return row(v) * (1 - y + v) + row(v + 1) * (y - v);
}

for (let i = 0; i < 64; i++) {
    const ids = PNG.sync.read(fs.readFileSync(path.join(process.argv[2], String(i), '0000_id.png')),
                              { skipRescale: true });
    if (ids.width !== 640 || ids.height !== 512 || ids.depth !== 16) throw Error('Unexpected ID pass');
    const main = sheets[Math.floor(i / rows)];
    const heights = PNG.sync.read(fs.readFileSync(path.join(process.argv[2], String(i), '0000_height.png')),
                                  { skipRescale: true });
    const angle = i * Math.PI / 32, c = Math.cos(angle), s = Math.sin(angle);
    const wear = new Map();
    let samples = 0;
    for (let j = 0; j < ids.data.length; j += 4) {
        const id = ids.data[j];
        if (!panels.has(id)) continue;
        // Main and mask are independently cropped from a 320 x 256 canvas.
        const x = Math.floor((j / 4 % ids.width) / 2);
        const y = Math.floor(j / (8 * ids.width));
        if (x < 68 || x >= 252 || y < 39 || y >= 167) throw Error('Panel outside crop');
        const src = 4 * (((i % rows) * height + y - top) * main.width + x - left);
        const dst = 4 * ((i * 128 + y - 39) * mask.width + x - 68);
        // Undo the rig's 45 degree camera projection and clockwise turn. The same
        // chip must follow the metal, even when seen from the opposite direction.
        const z = heights.data[j] * 16 / 65535;
        const right = (j / 4 % 640 + 0.5 - 320) / 128;
        const north = (256 - Math.floor(j / 2560) - 0.5) * Math.SQRT2 / 128 - z;
        const u = c * right - s * north, v = s * right + c * north;
        const edge = arches.has(id)
            ? Math.min(0.15 - Math.abs(Math.abs(u) - 0.7), 0.312 - Math.abs(v - (v > 0 ? 0.78 : -0.72)))
            : Math.min(0.32 - Math.abs(u), 0.25 - Math.abs(v - 0.78));
        const grain = noise(u * 67, (v + z * 0.2) * 67);
        const pits = 0.55 * noise(u * 15, v * 15) + 0.45 * grain;
        const chip = id === badge ? 0 : clamp((pits + 0.38 * clamp(1 - edge / 0.06) - 0.72) * 10);
        const pixel = wear.get(dst) || {src, count: 0, chip: 0, light: 0, grain: 0};
        const gamma = arches.has(id) ? 0.68 : 0.92;
        const value = id === badge ? 240 : 255 * (main.data[src] / 255) ** gamma;
        pixel.light += value * (1.08 - 0.23 * grain);
        pixel.count++;
        pixel.chip += chip;
        pixel.grain += grain;
        wear.set(dst, pixel);
        samples++;
    }
    if (samples < 1000) throw Error('Missing body panels in direction ' + i);
    for (const [dst, {src, count, chip, light, grain}] of wear) {
        const shade = Math.min(255, Math.round(light / count));
        mask.data.fill(shade, dst, dst + 3);
        mask.data[dst + 3] = Math.round(255 * (count - chip) / 4);
        if (!chip) continue;
        const rust = [157, 70, 31];
        const brightness = (0.35 + 0.65 * shade / 255) * (1.65 - grain / count);
        const mix = chip / (4 - count + chip);
        for (let k = 0; k < 3; k++) {
            main.data[src + k] = Math.round(main.data[src + k] * (1 - mix) + rust[k] * brightness * mix);
        }
    }
}
sheets.forEach((sheet, i) => fs.writeFileSync(file('main-' + (i + 1)), PNG.sync.write(sheet)));
fs.writeFileSync(file('mask'), PNG.sync.write(mask, { colorType: 4 }));
