/** Render README recipe diagrams from the base profile's dump and local Factorio data.
 *  node recipes.cjs [name ...]: only recipe-name.png, else all. */
const { createCanvas, loadImage } = require('@napi-rs/canvas');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../..');
const data = process.env.FACTORIO_DATA || 'D:/SteamLibrary/steamapps/common/Factorio/data';
const raw = JSON.parse(fs.readFileSync(path.join(root, 'dev/profiles/base/script-output/data-raw-dump.json')));
const english = path.join(root, 'solarpunk/locale/en');
const locale = fs.readdirSync(english).map(file => fs.readFileSync(path.join(english, file), 'utf8')).join('\n');
const names = new Map();
for (const section of locale.split(/^\[/m)) {
    if (!/^(item|entity)-name\]/.test(section)) continue;
    for (const [, id, name] of section.matchAll(/^(solarpunk-[\w-]+)=(.+)$/gm)) names.set(id, name);
}
names.set('solarpunk-biogas-from-wood', 'From wood').set('solarpunk-biogas-from-raw-fish', 'From fish')
    .set('solarpunk-biogas-from-solarpunk-honey', 'From honey');
// Only garden grass has a recipe: the other tiers grow from it.
const gardens = ['garden-grass'];
const paths = ['gravel-path'];
const boardwalk = ['boardwalk', 'pier'];
const fence = ['timber-fence', 'timber-fence-gate'];
const wall = ['timber-wall', 'timber-wall-gate'];
const overgrown = ['overgrown-concrete', 'overgrown-refined-concrete'];

async function icon(name) {
    const source = name.startsWith('solarpunk-')
        ? path.join(root, 'solarpunk/graphics/icons', name.slice(10) + '.png')
        : path.join(data, 'base/graphics/icons', (['petroleum-gas', 'lubricant'].includes(name) ? 'fluid/' : '') + (name === 'raw-fish' ? 'fish' : name) + '.png');
    return loadImage(source);
}

// Match the recipe row at https://wiki.factorio.com/Steel_furnace.
// Keep the Wiki's 40px slots and widen the row for four-ingredient recipes.
const slotSize = 40, plusGap = 18, arrowGap = 32, rowHeight = 79;
function equationWidth(recipe) {
    return slotSize + arrowGap + recipe.ingredients.length * (slotSize + plusGap) + recipe.results.length * (slotSize + plusGap) - plusGap;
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
    const width = Math.max(308, ...rows.map(r => equationWidth(r) + 20));
    const canvas = createCanvas(width, rowHeight * rows.length);
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#242324';
    ctx.fillRect(0, 0, width, canvas.height);
    ctx.font = '14px Arial, sans-serif';
    for (const [index, recipe] of rows.entries()) {
        ctx.save();
        ctx.translate(0, index * rowHeight);
        ctx.fillStyle = '#141414';
        ctx.fillRect(0, 0, width, 2);
        ctx.fillStyle = '#3e3e3e';
        ctx.fillRect(0, rowHeight - 2, width, 2);
        ctx.fillStyle = '#c1c1c1';
        const time = Math.round((recipe.energy_required ?? 0.5) * 10) / 10;
        const title = rows.length === 1 ? 'Recipe' : names.get(recipe.name) ?? 'Recipe';
        ctx.fillText(title, 4, 17);
        ctx.textAlign = 'center';
        const inputs = [{ amount: time }, ...recipe.ingredients];
        const span = (inputs.length + recipe.results.length) * (slotSize + plusGap) - 2 * plusGap + arrowGap;
        let x = (width - span) / 2;
        const y = 29;
        for (const [i, input] of inputs.entries()) {
            if (i) {
                ctx.fillText('+', x + slotSize + plusGap / 2, y + 24);
                x += slotSize + plusGap;
            }
            slot(ctx, x, y, input.name ? await icon(input.name) : null, input.amount);
        }
        ctx.fillText('→', x + slotSize + arrowGap / 2, y + 24);
        x += slotSize + arrowGap;
        for (const [i, output] of recipe.results.entries()) {
            if (i) {
                ctx.fillText('+', x + slotSize + plusGap / 2, y + 24);
                x += slotSize + plusGap;
            }
            const chance = output.independent_probability ?? 1;
            slot(ctx, x, y, await icon(output.name), chance < 1 ? Math.round(chance * 100) + '%' : output.amount);
        }
        ctx.restore();
    }
    fs.writeFileSync(path.join(__dirname, 'recipe-' + file + '.png'), canvas.toBuffer('image/png'));
}

// Families of tiers share one panel.
const digestion = ['biogas-from-wood', 'biogas-from-solarpunk-honey', 'biogas-from-raw-fish'];
const families = { digestion, 'garden-tiles': gardens, 'garden-paths': paths, 'timber-boardwalk': boardwalk, 'timber-fence': fence, 'timber-wall': wall, 'overgrown-concrete': overgrown, 'wind-turbines': ['wind-turbine', 'timber-wind-turbine', 'wind-turbine-2'] };

const asked = process.argv.slice(2);
const wanted = file => !asked.length || asked.includes(file);

async function main() {
    const grouped = new Set(Object.values(families).flat());
    for (const [file, ids] of Object.entries(families)) {
        if (wanted(file)) await render(file, ids.map(id => raw.recipe['solarpunk-' + id]));
    }
    for (const recipe of Object.values(raw.recipe)) {
        if (recipe.hidden || !recipe.name.startsWith('solarpunk-') || recipe.name.endsWith('-barrel')) continue;
        const id = recipe.name.slice(10);
        if (!grouped.has(id) && wanted(id)) await render(id, [recipe]);
    }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
