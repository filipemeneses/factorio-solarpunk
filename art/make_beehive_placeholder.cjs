/** Stand-in art for the beehive, honey and beeswax, until the real art comes from factorio-art.
 *  Run with @napi-rs/canvas on NODE_PATH: node art/make_beehive_placeholder.cjs */
const { createCanvas } = require('@napi-rs/canvas');
const fs = require('node:fs');
const path = require('node:path');
const out = path.resolve(__dirname, '../solarpunk/graphics');
const save = (canvas, file) => fs.writeFileSync(path.join(out, file), canvas.toBuffer('image/png'));

let seed = 7;
const random = () => (seed = seed * 16807 % 2147483647) / 2147483647;
const rect = (g, colour, x, y, w, h) => { g.fillStyle = colour; g.fillRect(x, y, w, h); };

// A stack of hive boxes seen as the game sees a chest: front face below, top face above.
// (cx, foot) is the middle of the lower front edge.
function hive(g, cx, foot, boxes) {
    seed = 7;
    const w = 92, front = 26, top = 46, left = cx - w / 2;
    for (const x of [left + 4, left + w - 14]) rect(g, '#4a3a2a', x, foot - 8, 10, 12); // legs
    let y = foot - 8;
    for (let box = 0; box < boxes; box++) {
        y -= front;
        const shade = g.createLinearGradient(left, 0, left + w, 0);
        shade.addColorStop(0, box % 2 ? '#d9d2bd' : '#cfc7b0');
        shade.addColorStop(1, box % 2 ? '#aaa28c' : '#9f9782');
        rect(g, shade, left, y, w, front);
        for (let i = 0; i < 26; i++) { // worn paint and mould
            rect(g, random() < 0.6 ? 'rgba(110,88,58,0.45)' : 'rgba(86,104,58,0.5)', left + random() * (w - 8), y + random() * (front - 3), 2 + random() * 7, 1 + random() * 2);
        }
        rect(g, 'rgba(40,30,20,0.75)', left, y + front - 2, w, 2);
        rect(g, 'rgba(50,38,25,0.8)', cx - 9, y + 9, 18, 5); // hand hold
    }
    rect(g, '#1c140d', cx - 20, foot - 14, 40, 5); // the way in
    rect(g, '#8a7350', cx - 26, foot - 9, 52, 5);
    // the tin roof
    rect(g, '#7d858a', left - 2, y - 3, w + 4, 6);
    const tin = g.createLinearGradient(0, y - top, 0, y);
    tin.addColorStop(0, '#8f989c');
    tin.addColorStop(1, '#b4bcbe');
    rect(g, tin, left - 2, y - top, w + 4, top - 3);
    for (let i = 0; i < 30; i++) rect(g, 'rgba(142,84,44,0.35)', left + random() * (w - 8), y - top + random() * (top - 8), 2 + random() * 9, 1 + random() * 3);
    for (let i = 0; i < 18; i++) rect(g, 'rgba(92,120,52,0.7)', left + random() * 24, y - top + random() * 12, 3, 3);
    rect(g, '#6d5b45', cx + 10, y - 30, 20, 14); // the stone that holds it down
    rect(g, '#8b7a62', cx + 10, y - 32, 20, 10);
    for (let i = 0; i < 26; i++) { // grass at its feet
        g.strokeStyle = random() < 0.5 ? '#5d7a35' : '#76913f';
        g.lineWidth = 2;
        const x = left - 4 + random() * (w + 8);
        g.beginPath(); g.moveTo(x, foot + 5); g.lineTo(x + random() * 8 - 4, foot - 3 - random() * 9); g.stroke();
    }
}

const W = 160, H = 224, CX = 80, FOOT = 166; // the tile centre is at (80, 128)
for (let boxes = 1; boxes <= 3; boxes++) {
    const c = createCanvas(W, H);
    hive(c.getContext('2d'), CX, FOOT, boxes);
    save(c, `entity/solarpunk-beehive/hive-${boxes}.png`);
}
{
    const c = createCanvas(224, 128), g = c.getContext('2d');
    g.fillStyle = 'black';
    g.beginPath(); g.moveTo(20, 104); g.lineTo(112, 104); g.lineTo(196, 78); g.lineTo(196, 36); g.lineTo(104, 36); g.lineTo(20, 60); g.fill();
    save(c, 'entity/solarpunk-beehive/shadow.png');
}
{
    const c = createCanvas(64, 64), g = c.getContext('2d');
    g.scale(0.46, 0.46);
    hive(g, 69, 130, 2);
    save(c, 'icons/beehive.png');
}
{
    const c = createCanvas(64, 64), g = c.getContext('2d');
    const glass = g.createLinearGradient(12, 0, 52, 0);
    glass.addColorStop(0, '#f6b52e'); glass.addColorStop(0.35, '#ffd873'); glass.addColorStop(1, '#b8670d');
    g.fillStyle = glass; g.beginPath(); g.roundRect(11, 18, 42, 42, 9); g.fill();
    g.strokeStyle = 'rgba(70,35,5,0.8)'; g.lineWidth = 2; g.stroke();
    rect(g, '#efe4c4', 15, 32, 34, 15); rect(g, '#c98a1c', 27, 35, 10, 9);
    g.fillStyle = '#8d9598'; g.beginPath(); g.roundRect(13, 7, 38, 12, 3); g.fill();
    rect(g, '#c3cacb', 15, 9, 34, 3);
    save(c, 'icons/honey.png');
}
{
    const c = createCanvas(64, 64), g = c.getContext('2d');
    g.fillStyle = '#a87a22'; g.beginPath(); g.moveTo(5, 32); g.lineTo(42, 44); g.lineTo(42, 57); g.lineTo(5, 45); g.fill();
    g.fillStyle = '#8c6118'; g.beginPath(); g.moveTo(42, 44); g.lineTo(59, 26); g.lineTo(59, 39); g.lineTo(42, 57); g.fill();
    g.fillStyle = '#e8c65c'; g.beginPath(); g.moveTo(5, 32); g.lineTo(23, 15); g.lineTo(59, 26); g.lineTo(42, 44); g.fill();
    g.strokeStyle = '#b98f2f'; g.lineWidth = 2;
    for (const [x, y] of [[23, 28], [34, 24], [38, 34]]) {
        g.beginPath();
        for (let i = 0; i <= 6; i++) g.lineTo(x + 6 * Math.cos(i * Math.PI / 3), y + 4 * Math.sin(i * Math.PI / 3));
        g.stroke();
    }
    save(c, 'icons/beeswax.png');
}
