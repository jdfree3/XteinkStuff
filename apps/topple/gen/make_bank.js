// Topple Buddies puzzle banks: node apps/topple/gen/make_bank.js (writes app/data)
// Each line: n*n grid chars ('.' empty, 'o' domino, 'S' start, 'E' end, 'i' straight pip, 't' turn pip)
// then n*n chars for the solution: the direction to the next domino in the chain (u r d l), 'e' at the end, '.' elsewhere.
const fs = require('fs'), path = require('path');
const E = require('./engine.js');
const DIRS = 'urdl', DR = [-1, 0, 1, 0], DC = [0, 1, 0, -1];
function encode(p) {
  const n = p.n, grid = new Array(n * n).fill('.'), sol = new Array(n * n).fill('.');
  p.cells.forEach((x, v) => { grid[x] = v === p.S ? 'S' : v === p.E ? 'E' : p.marks[v] === 1 ? 'i' : p.marks[v] === 2 ? 't' : 'o'; });
  for (let i = 0; i < p.path.length; i++) {
    const a = p.cells[p.path[i]];
    if (i === p.path.length - 1) { sol[a] = 'e'; break; }
    const b = p.cells[p.path[i + 1]], ar = a / n | 0, ac = a % n, br = b / n | 0, bc = b % n;
    const d = br < ar ? 0 : bc > ac ? 1 : br > ar ? 2 : 3;
    sol[a] = DIRS[d];
  }
  return grid.join('') + sol.join('');
}
const plan = [['easy', '6x6-easy', 250], ['medium', '7x7-medium', 250], ['hard', '8x8-hard', 200]];
for (const [lv, file, count] of plan) {
  const out = []; let seed = 1;
  while (out.length < count) { const p = E.generate(lv, 7000 + seed++ * 7919); if (p) out.push(encode(p)); }
  fs.writeFileSync(path.join(__dirname, '..', 'app', 'data', file + '.txt'), out.join('\n') + '\n');
  console.log(file, out.length);
}
