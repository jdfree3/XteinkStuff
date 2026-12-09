// Topple engine. Dominoes on an n x n grid. Each links to the nearest domino N/E/S/W.
// Goal: one chain START -> END through every domino. Markers: 1 = straight through, 2 = turn.
// Edge state: 0 unknown, 1 link, 2 cut.
function rng(seed) {
  let a = seed >>> 0;
  return () => { a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
}
const DR = [-1, 0, 1, 0], DC = [0, 1, 0, -1];
function build(n, cells) {
  const at = new Map(cells.map((x, i) => [x, i]));
  const adj = cells.map(() => [-1, -1, -1, -1]), edges = [];
  cells.forEach((x, i) => {
    for (const d of [1, 2]) {
      let r = (x / n | 0) + DR[d], c = x % n + DC[d];
      while (r >= 0 && r < n && c >= 0 && c < n) {
        const j = at.get(r * n + c);
        if (j !== undefined) { const e = edges.length; edges.push({ a: i, b: j, d }); adj[i][d] = e; adj[j][(d + 2) % 4] = e; break; }
        r += DR[d]; c += DC[d];
      }
    }
  });
  return { n, cells, adj, edges };
}
const other = (g, e, v) => g.edges[e].a === v ? g.edges[e].b : g.edges[e].a;

function hamPath(g, rand, cap = 30000) {
  const N = g.cells.length, deg = v => g.adj[v].filter(e => e >= 0).length;
  const starts = [...Array(N).keys()].sort((a, b) => deg(a) - deg(b) || rand() - .5);
  for (const s of starts.slice(0, 4)) {
    const seen = new Array(N).fill(false), path = [s]; seen[s] = true; let steps = 0;
    const go = v => {
      if (path.length === N) return true;
      if (++steps > cap) return false;
      const nx = g.adj[v].filter(e => e >= 0).map(e => other(g, e, v)).filter(w => !seen[w]);
      const free = w => g.adj[w].filter(e => e >= 0 && !seen[other(g, e, w)]).length;
      nx.sort((a, b) => free(a) - free(b) || rand() - .5);
      for (const w of nx) { seen[w] = true; path.push(w); if (go(w)) return true; path.pop(); seen[w] = false; }
      return false;
    };
    if (go(s)) return path;
  }
  return null;
}

// Allowed link sets at node v given states. Returns list of 4-bit masks over directions.
function patterns(p, g, st, v) {
  const need = v === p.S || v === p.E ? 1 : 2, mk = p.marks[v] || 0, out = [];
  for (let m = 0; m < 16; m++) {
    let ok = true, k = 0;
    for (let d = 0; d < 4; d++) {
      const e = g.adj[v][d], on = m >> d & 1;
      if (on) { k++; if (e < 0 || st[e] === 2) { ok = false; break; } }
      else if (e >= 0 && st[e] === 1) { ok = false; break; }
    }
    if (!ok || k !== need) continue;
    if (mk === 1 && m !== 5 && m !== 10) continue;
    if (mk === 2 && (m === 5 || m === 10)) continue;
    out.push(m);
  }
  return out;
}
function nodeStep(p, g, st, v) {
  const pats = patterns(p, g, st, v);
  if (!pats.length) return 'x';
  const ch = [];
  for (let d = 0; d < 4; d++) {
    const e = g.adj[v][d]; if (e < 0 || st[e]) continue;
    const all = pats.every(m => m >> d & 1), none = pats.every(m => !(m >> d & 1));
    if (all) ch.push({ e, s: 1 }); else if (none) ch.push({ e, s: 2 });
  }
  return ch;
}
function frags(g, st) {
  const N = g.cells.length, par = [...Array(N).keys()], size = new Array(N).fill(1);
  const find = x => { while (par[x] !== x) x = par[x] = par[par[x]]; return x; };
  let cyc = false;
  g.edges.forEach((e, k) => { if (st[k] !== 1) return; const a = find(e.a), b = find(e.b); if (a === b) cyc = true; else { par[a] = b; size[b] += size[a]; } });
  return { find, size, cyc };
}
function edgeStep(p, g, st) {
  const F = frags(g, st); if (F.cyc) return 'x';
  const N = g.cells.length, fs = F.find(p.S), fe = F.find(p.E);
  if (fs === fe && F.size[fs] < N) return 'x';
  for (let k = 0; k < g.edges.length; k++) {
    if (st[k]) continue;
    const a = F.find(g.edges[k].a), b = F.find(g.edges[k].b);
    if (a === b) return { e: k, s: 2, why: 'loop' };
    if (((a === fs && b === fe) || (a === fe && b === fs)) && F.size[a] + F.size[b] < N) return { e: k, s: 2, why: 'early' };
  }
  return null;
}
function propagate(p, g, st) {
  let changed = true;
  while (changed) {
    changed = false;
    for (let v = 0; v < g.cells.length; v++) {
      const r = nodeStep(p, g, st, v); if (r === 'x') return false;
      for (const c of r) { st[c.e] = c.s; changed = true; }
    }
    for (;;) {
      const r = edgeStep(p, g, st); if (r === 'x') return false; if (!r) break;
      st[r.e] = r.s; changed = true;
    }
  }
  return true;
}
function trial(p, g, st) {
  for (let k = 0; k < st.length; k++) {
    if (st[k]) continue;
    for (const s of [1, 2]) { const t = st.slice(); t[k] = s; if (!propagate(p, g, t)) return { e: k, s: 3 - s, assumed: s }; }
  }
  return null;
}
function grade(p, g, budget) {
  const st = new Array(g.edges.length).fill(0); let trials = 0;
  for (;;) {
    if (!propagate(p, g, st)) return { solved: false };
    if (st.every(s => s)) return { solved: true, trials };
    if (trials >= budget) return { solved: false };
    const t = trial(p, g, st); if (!t) return { solved: false };
    st[t.e] = t.s; trials++;
  }
}
const LEVELS = {
  easy:   { n: 6, k: [17, 20], tr: [0, 0], mk: 2 },
  medium: { n: 7, k: [23, 27], tr: [0, 1], mk: 2 },
  hard:   { n: 8, k: [30, 35], tr: [2, 12], mk: 2 },
};
function generate(level, seed) {
  const L = LEVELS[level], n = L.n, rand = rng(seed);
  const shuf = a => { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rand() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
  for (let attempt = 0; attempt < 400; attempt++) {
    const k = L.k[0] + Math.floor(rand() * (L.k[1] - L.k[0] + 1));
    const cells = shuf([...Array(n * n).keys()]).slice(0, k).sort((a, b) => a - b);
    const g = build(n, cells);
    const path = hamPath(g, rand); if (!path) continue;
    const S = path[0], E = path[path.length - 1];
    const sol = new Array(g.edges.length).fill(2), kind = new Array(k).fill(0);
    for (let i = 0; i + 1 < path.length; i++) { const e = g.adj[path[i]].find(e => e >= 0 && other(g, e, path[i]) === path[i + 1]); sol[e] = 1; }
    for (let i = 1; i + 1 < path.length; i++) {
      const v = path[i], ds = [0, 1, 2, 3].filter(d => g.adj[v][d] >= 0 && sol[g.adj[v][d]] === 1);
      kind[v] = (ds[1] - ds[0]) === 2 ? 1 : 2;
    }
    const p = { n, cells, S, E, marks: {} };
    let ok = grade(p, g, L.tr[1]).solved;
    if (!ok) for (const v of shuf(path.slice(1, -1))) { p.marks[v] = kind[v]; if (grade(p, g, L.tr[1]).solved) { ok = true; break; } }
    if (!ok) continue;
    for (const v of shuf(Object.keys(p.marks).map(Number))) { const m = p.marks[v]; delete p.marks[v]; if (!grade(p, g, L.tr[1]).solved) p.marks[v] = m; }
    const r = grade(p, g, L.tr[1]);
    if (r.trials < L.tr[0] || Object.keys(p.marks).length < L.mk) continue;
    return { ...p, path, sol, trials: r.trials, level, seed, attempt };
  }
  return null;
}
// Next deduction from a known-correct edge state
function hint(p, g, st) {
  for (let v = 0; v < g.cells.length; v++) {
    const r = nodeStep(p, g, st, v);
    if (r !== 'x' && r.length) return { kind: 'node', v, changes: r };
  }
  const r = edgeStep(p, g, st);
  if (r && r !== 'x') return { kind: r.why, changes: [{ e: r.e, s: 2 }] };
  const t = trial(p, g, st);
  if (t) return { kind: 'trial', changes: [{ e: t.e, s: t.s }], assumed: t.assumed };
  return null;
}
if (typeof module !== 'undefined') module.exports = { generate, build, grade, hint, LEVELS, propagate };
