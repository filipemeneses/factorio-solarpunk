/** Render README recipe diagrams from the base profile's dump and local Factorio data. */
const { createCanvas, loadImage } = require('@napi-rs/canvas');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../..');
const data = process.env.FACTORIO_DATA || 'D:/SteamLibrary/steamapps/common/Factorio/data';
const raw = JSON.parse(fs.readFileSync(path.join(root, 'dev/profiles/base/script-output/data-raw-dump.json')));
const locale = fs.readFileSync(path.join(root, 'solarpunk/locale/en/solarpunk.cfg'), 'utf8');
const names = new Map();
for (const section of locale.split(/^\[/m)) {
    if (!/^(item|entity)-name\]/.test(section)) continue;
    for (const [, id, name] of section.matchAll(/^(solarpunk-[\w-]+)=(.+)$/gm)) names.set(id, name);
}
const gardens = ['garden-grass', 'flower-meadow', 'cottage-garden', 'flower-garden', 'flower-carpet'];
const paths = ['gravel-path'];
const overgrown = ['overgrown-concrete', 'overgrown-refined-concrete'];

async function icon(name) {
    const source = name.startsWith('solarpunk-')
        ? path.join(root, 'solarpunk/graphics/icons', name.slice(10) + '.png')
        : path.join(data, 'base/graphics/icons', name + '.png');
    return loadImage(source);
}

// Match the recipe row at https://wiki.factorio.com/Steel_furnace.
// Keep the Wiki's 40px slots and widen the row for four-ingredient recipes.
const slotSize = 40, plusGap = 18, arrowGap = 32, rowHeight = 79;
function equationWidth(recipe) {
    return 2 * slotSize + arrowGap + recipe.ingredients.length * (slotSize + plusGap);
}

function clock(ctx, x, y) {
    ctx.save();
    ctx.translate(x, y);
    ctx.shadowColor = 'black';
    ctx.shadowBlur = 4;
    ctx.lineWidth = 2;
    ctx.strokeStyle = 'white';
    ctx.fillStyle = '#101010';
    ctx.beginPath();
    ctx.arc(0, 0, 8, 0, 2 * Math.PI);
    ctx.fill();
    ctx.stroke();
    ctx.shadowBlur = 0;
    ctx.beginPath();
    ctx.moveTo(0, -5);
    ctx.lineTo(0, 0);
    ctx.lineTo(4, 0);
    ctx.stroke();
    ctx.restore();
}

function slot(ctx, x, y, image, count) {
    ctx.save();
    ctx.translate(x, y);
    ctx.fillStyle = '#212121';
    ctx.fillRect(0, 0, 40, 40);
    ctx.fillStyle = '#454545';
    ctx.fillRect(1, 0, 38, 1);
    ctx.fillStyle = '#191919';
    ctx.fillRect(1, 39, 38, 1);
    ctx.fillStyle = '#313131';
    ctx.fillRect(1, 1, 38, 38);
    if (image) {
        // Smaller mip levels are packed to the right of the first square.
        ctx.drawImage(image, 0, 0, image.height, image.height, 4, 4, 32, 32);
    } else {
        clock(ctx, 20, 20);
    }
    ctx.font = 'bold 16.8px Arial, sans-serif';
    ctx.textAlign = 'right';
    ctx.fillStyle = 'black';
    ctx.shadowColor = 'black';
    ctx.shadowBlur = 1;
    for (const [dx, dy] of [[0, 1], [0, -1], [1, 0], [-1, 0]]) {
        ctx.shadowOffsetX = dx;
        ctx.shadowOffsetY = dy;
        ctx.fillText(String(count), 37, 35);
    }
    ctx.shadowColor = 'transparent';
    ctx.fillStyle = 'white';
    ctx.fillText(String(count), 37, 35);
    ctx.restore();
}

async function render(file, rows) {
    // Align the five upgrades with the tile swatches above the panel.
    const horizontal = file === 'garden-tiles';
    const columns = horizontal ? rows.length : 1;
    const cellWidth = horizontal ? 182 : Math.max(308, ...rows.map(r => equationWidth(r) + 20));
    const width = cellWidth * columns;
    const canvas = createCanvas(width, rowHeight * rows.length / columns);
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#242324';
    ctx.fillRect(0, 0, width, canvas.height);
    ctx.font = '14px Arial, sans-serif';
    for (const [index, recipe] of rows.entries()) {
        const top = Math.floor(index / columns) * rowHeight;
        ctx.save();
        ctx.translate((index % columns) * cellWidth, top);
        ctx.fillStyle = '#141414';
        ctx.fillRect(0, 0, cellWidth, 2);
        if (horizontal) ctx.fillRect(0, 0, 2, rowHeight);
        ctx.fillStyle = '#3e3e3e';
        ctx.fillRect(0, rowHeight - 2, cellWidth, 2);
        ctx.fillStyle = '#c1c1c1';
        const time = recipe.energy_required ?? 0.5;
        const title = rows.length === 1 ? 'Recipe' : names.get(recipe.name);
        ctx.fillText(horizontal ? title + '  (' + time + ' s)' : title, 4, 17);
        ctx.textAlign = 'center';
        const gap = horizontal ? 16 : plusGap;
        const arrow = horizontal ? 22 : arrowGap;
        const inputs = horizontal ? recipe.ingredients : [{ amount: time }, ...recipe.ingredients];
        const span = inputs.length * (slotSize + gap) - gap + arrow + slotSize;
        let x = (cellWidth - span) / 2;
        const y = 29;
        for (const [i, input] of inputs.entries()) {
            if (i) {
                ctx.fillText('+', x + slotSize + gap / 2, y + 24);
                x += slotSize + gap;
            }
            slot(ctx, x, y, input.name ? await icon(input.name) : null, input.amount);
        }
        ctx.fillText('→', x + slotSize + arrow / 2, y + 24);
        const [output] = recipe.results;
        slot(ctx, x + slotSize + arrow, y, await icon(output.name), output.amount);
        ctx.restore();
    }
    fs.writeFileSync(path.join(__dirname, 'recipe-' + file + '.png'), canvas.toBuffer('image/png'));
}

// Families of tiers share one panel.
const families = { 'garden-tiles': gardens, 'garden-paths': paths, 'overgrown-concrete': overgrown, 'wind-turbines': ['wind-turbine', 'wind-turbine-2'] };

async function main() {
    const grouped = new Set(Object.values(families).flat());
    for (const [file, ids] of Object.entries(families)) {
        await render(file, ids.map(id => raw.recipe['solarpunk-' + id]));
    }
    for (const recipe of Object.values(raw.recipe)) {
        if (recipe.hidden || !recipe.name.startsWith('solarpunk-')) continue;
        const id = recipe.name.slice(10);
        if (!grouped.has(id)) await render(id, [recipe]);
    }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
