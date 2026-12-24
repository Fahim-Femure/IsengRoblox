// Generator konsep 2D (style tile).
// Setiap aset dideskripsikan sebagai daftar primitif 3D low-poly (kotak, silinder, bola faset, balok).
// Satu model -> semua tampilan (orthografik, 3/4, siluet) memakai proyeksi yang sama,
// sehingga ukuran di gambar = ukuran di Blender. Daftar primitif ini juga menjadi acuan blockout.
//
// Jalankan: node art/concept/_tools/gen.mjs
// Sumbu: X = lebar (kanan +), Y = tinggi (atas +), Z = kedalaman (depan +). 1 unit = 1 stud = 28 cm.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.resolve(HERE, "..");

// ---------------------------------------------------------------- palet
// Grid 8x8 sel @ 64 px pada T_Palette_512. Sel yang belum dipakai = magenta (#FF00FF)
// agar UV yang salah sasaran langsung terlihat.
export const PALETTE = [
  { id: "P00", name: "Charcoal", hex: "#2B2A2E", use: "badan amp (tolex), kenop, badan gelap" },
  { id: "P01", name: "Graphite", hex: "#45434A", use: "gagang mic, pegangan, panel belakang" },
  { id: "P02", name: "Slate", hex: "#6E6A74", use: "logam gelap, tabung stand, ujung konektor" },
  { id: "P03", name: "Silver", hex: "#BDB8B1", use: "grill mic, pelindung sudut, logam terang" },
  { id: "P04", name: "Cream", hex: "#F3E7D1", use: "faceplate panel kontrol" },
  { id: "P05", name: "Sand", hex: "#D8C09C", use: "kayu terang, aksen netral" },
  { id: "P06", name: "Oak", hex: "#B9844F", use: "kayu gitar, meja" },
  { id: "P07", name: "Walnut", hex: "#6F4429", use: "kain grill amp, kayu gelap" },
  { id: "P08", name: "Amber", hex: "#F2A33A", use: "aksen merek fiktif, penunjuk kenop" },
  { id: "P09", name: "Tomato", hex: "#DE5A3E", use: "lampu indikator, aksen merah" },
  { id: "P10", name: "Mustard", hex: "#E9C24A", use: "aksen kuning, pita/strip" },
  { id: "P11", name: "Teal", hex: "#2E8C86", use: "aksen dingin (mixer, badan gitar alternatif)" },
  { id: "P12", name: "Brick", hex: "#A55642", use: "dinding garasi" },
  { id: "P13", name: "Concrete", hex: "#9A948C", use: "lantai garasi" },
  { id: "P14", name: "Foam", hex: "#3D3A5A", use: "panel akustik" },
  { id: "P15", name: "Chalk", hex: "#FAF6EF", use: "putih hangat, tanda, plafon" },
];
const C = Object.fromEntries(PALETTE.map((p) => [p.id, p.hex]));
const AVATAR_GREY = "#CFCAC3"; // hanya untuk figur pembanding, bukan bagian palet

// ---------------------------------------------------------------- vektor
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const norm = (a) => {
  const l = Math.hypot(a[0], a[1], a[2]) || 1;
  return [a[0] / l, a[1] / l, a[2] / l];
};
const avg = (pts) => mul(pts.reduce((s, p) => add(s, p), [0, 0, 0]), 1 / pts.length);
const rad = (d) => (d * Math.PI) / 180;

// ---------------------------------------------------------------- primitif
// Semua primitif cembung: normal diarahkan keluar memakai titik pusat primitif.
function convex(part, color, faces) {
  const all = faces.flat();
  const c = avg(all);
  const out = [];
  for (let pts of faces) {
    // buang titik kembar (kutub bola)
    pts = pts.filter((p, i) => {
      const q = pts[(i + 1) % pts.length];
      return Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]) > 1e-9;
    });
    if (pts.length < 3) continue;
    let n = norm(cross(sub(pts[1], pts[0]), sub(pts[2], pts[0])));
    if (dot(n, sub(avg(pts), c)) < 0) {
      n = mul(n, -1);
      pts = pts.slice().reverse();
    }
    out.push({ pts, n });
  }
  return { part, color, faces: out, c };
}

function box(part, color, [x0, y0, z0], [x1, y1, z1]) {
  const v = (x, y, z) => [x, y, z];
  return convex(part, color, [
    [v(x0, y0, z1), v(x1, y0, z1), v(x1, y1, z1), v(x0, y1, z1)],
    [v(x0, y0, z0), v(x0, y1, z0), v(x1, y1, z0), v(x1, y0, z0)],
    [v(x1, y0, z0), v(x1, y1, z0), v(x1, y1, z1), v(x1, y0, z1)],
    [v(x0, y0, z0), v(x0, y0, z1), v(x0, y1, z1), v(x0, y1, z0)],
    [v(x0, y1, z0), v(x0, y1, z1), v(x1, y1, z1), v(x1, y1, z0)],
    [v(x0, y0, z0), v(x1, y0, z0), v(x1, y0, z1), v(x0, y0, z1)],
  ]);
}

function axisBasis(axis) {
  if (axis === "y") return [[0, 1, 0], [1, 0, 0], [0, 0, 1]];
  if (axis === "z") return [[0, 0, 1], [1, 0, 0], [0, 1, 0]];
  return [[1, 0, 0], [0, 0, 1], [0, 1, 0]];
}

// Silinder / frustum. base = pusat alas, len sepanjang sumbu.
function cyl(part, color, { axis = "y", base, len, r0, r1 = r0, seg = 8, phase = 0.5 }) {
  const [a, u, v] = axisBasis(axis);
  const ring = (r, t) =>
    Array.from({ length: seg }, (_, i) => {
      const ang = ((i + phase) / seg) * Math.PI * 2;
      return add(add(base, mul(a, t)), add(mul(u, Math.cos(ang) * r), mul(v, Math.sin(ang) * r)));
    });
  const A = ring(r0, 0);
  const B = ring(r1, len);
  const faces = [A, B];
  for (let i = 0; i < seg; i++) {
    const j = (i + 1) % seg;
    faces.push([A[i], A[j], B[j], B[i]]);
  }
  return convex(part, color, faces);
}

// Bola faset low-poly (seg x rings).
function ball(part, color, { center, r, seg = 8, rings = 4, squash = 1 }) {
  const lat = Array.from({ length: rings + 1 }, (_, k) => -90 + (180 * k) / rings);
  const pt = (la, lo) => [
    center[0] + r * Math.cos(rad(la)) * Math.cos(lo),
    center[1] + r * squash * Math.sin(rad(la)),
    center[2] + r * Math.cos(rad(la)) * Math.sin(lo),
  ];
  const faces = [];
  for (let k = 0; k < rings; k++)
    for (let i = 0; i < seg; i++) {
      const lo0 = ((i + 0.5) / seg) * Math.PI * 2;
      const lo1 = ((i + 1.5) / seg) * Math.PI * 2;
      faces.push([pt(lat[k], lo0), pt(lat[k], lo1), pt(lat[k + 1], lo1), pt(lat[k + 1], lo0)]);
    }
  return convex(part, color, faces);
}

// Balok persegi dari p0 ke p1, tebal t.
function beam(part, color, p0, p1, t) {
  const d = norm(sub(p1, p0));
  const ref = Math.abs(d[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0];
  const u = mul(norm(cross(d, ref)), t / 2);
  const v = mul(norm(cross(u, d)), t / 2);
  const q = (p, su, sv) => add(add(p, mul(u, su)), mul(v, sv));
  const A = [q(p0, -1, -1), q(p0, 1, -1), q(p0, 1, 1), q(p0, -1, 1)];
  const B = [q(p1, -1, -1), q(p1, 1, -1), q(p1, 1, 1), q(p1, -1, 1)];
  const faces = [A, B];
  for (let i = 0; i < 4; i++) faces.push([A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i]]);
  return convex(part, color, faces);
}

const translate = (prims, o) =>
  prims.map((p) => {
    const faces = p.faces.map((f) => ({ n: f.n, pts: f.pts.map((q) => add(q, o)) }));
    const sep = p.sepFaces ? p.sepFaces.map((sf) => faces[p.faces.indexOf(sf)]) : undefined;
    return { ...p, c: add(p.c, o), faces, sepFaces: sep };
  });

// ---------------------------------------------------------------- palet glow (D8, ART.md §2.1)
// Warna untuk mesh `SM_<...>_Glow` bermaterial Neon. Bukan bagian T_Palette_512.
// Rentang hue sengaja sempit (krem hangat + cyan-violet-pink) supaya warna port bisa memakai hue lain.
export const GLOW = [
  { id: "G00", name: "Warm LED", hex: "#FFE3B0", use: "T3 lampu indikator, T4 trim lembut" },
  { id: "G01", name: "Aqua", hex: "#4FE3E0", use: "T4–T5 aksen utama (cincin, penunjuk)" },
  { id: "G02", name: "Violet", hex: "#A07CFF", use: "T5 bingkai neon" },
  { id: "G03", name: "Rose", hex: "#FF6FB5", use: "T5 aksen denyut (dipakai hemat)" },
];
const G = Object.fromEntries(GLOW.map((g) => [g.id, g.hex]));
const glow = (prim) => ({ ...prim, glow: true, layer: 1 });
const wrap = (prim) => ({ ...prim, layer: 1 }); // melilit bagian lain: gambar sesudahnya

// ---------------------------------------------------------------- model aset
// tier: "base" (geometri lembar orthografik), "T1" (Garage, bekas), "T5" (Pro, neon).
// Proporsi sama di semua tier; tier hanya mengubah warna, detail permukaan, dan mesh glow.
function micDynamic(tier = "base") {
  if (tier === "T5") return micT5();
  const handle = { base: C.P01, T1: C.P02, T5: C.P00 }[tier];
  const p = [
    cyl("Ujung konektor XLR", C.P02, { base: [0, 0, 0], len: 0.05, r0: 0.085 }),
    cyl("Gagang (meruncing)", handle, { base: [0, 0.05, 0], len: 0.45, r0: 0.095, r1: 0.13 }),
    ball("Kepala grill (bola faset)", C.P03, { center: [0, 0.68, 0], r: 0.17, seg: 8, rings: 4 }),
  ];
  if (tier === "T5") {
    p.push(glow(cyl("Cincin neon (_Glow)", G.G01, { base: [0, 0.5, 0], len: 0.045, r0: 0.142 })));
    p.push(glow(cyl("Cincin bawah neon (_Glow)", G.G01, { base: [0, 0.05, 0], len: 0.02, r0: 0.1 })));
  } else {
    p.push(wrap(cyl("Cincin aksen", tier === "T1" ? C.P05 : C.P08, { base: [0, 0.5, 0], len: 0.045, r0: 0.142 })));
  }
  if (tier === "T1") p.push(wrap(cyl("Lakban", C.P13, { base: [0, 0.2, 0], len: 0.08, r0: 0.118, r1: 0.122 })));
  return p;
}
const MIC_PORTS = [{ id: "out", connector: "XLR", signal: "MIC", p: [0, 0, 0], n: [0, -1, 0] }];

function micStand() {
  const legs = [90, 210, 330].map((deg) =>
    beam("Kaki tripod", C.P00, [0, 0.5, 0], [0.85 * Math.cos(rad(deg)), 0.035, 0.85 * Math.sin(rad(deg))], 0.07),
  );
  return [
    ...legs,
    cyl("Hub tripod", C.P00, { base: [0, 0.36, 0], len: 0.26, r0: 0.085 }),
    cyl("Tabung bawah", C.P02, { base: [0, 0.62, 0], len: 2.0, r0: 0.055 }),
    cyl("Kunci tinggi (clutch)", C.P00, { base: [0, 2.62, 0], len: 0.09, r0: 0.085 }),
    cyl("Tabung atas", C.P03, { base: [0, 2.71, 0], len: 1.0, r0: 0.04 }),
    cyl("Klip mic", C.P00, { base: [0, 3.71, 0], len: 0.2, r0: 0.12, r1: 0.14 }),
  ];
}
const MIC_ON_STAND_Y = 3.66; // alas mic saat dijepit klip; kepala mic ~ setinggi mulut avatar

function ampBasic(tier = "base") {
  if (tier === "T5") return ampT5();
  const W = 1.0, D = 0.5, yb = 0.06, yt = 1.66;
  const L = {
    base: { body: C.P00, grill: C.P07, face: C.P04, corner: C.P03, plaque: C.P08, light: C.P09 },
    T1: { body: C.P01, grill: C.P05, face: C.P13, corner: C.P02, plaque: C.P05, light: C.P09 },
    T5: { body: C.P00, grill: C.P14, face: C.P03, corner: C.P03, plaque: C.P08, light: null },
  }[tier];
  const knobX = [-0.38, -0.1, 0.18, 0.46];
  const p = [
    box("Badan (tolex)", L.body, [-W, yb, -D], [W, yt, D]),
    ...[-0.78, 0.78].flatMap((x) =>
      [-0.32, 0.32].map((z) => box("Kaki", C.P01, [x - 0.12, 0, z - 0.1], [x + 0.12, yb, z + 0.1])),
    ),
    ...[-1, 1].flatMap((sx) =>
      [yb, yt].flatMap((y) =>
        [-1, 1].flatMap((sz) => {
          // T1: satu pelindung sudut hilang (depan-atas-kanan)
          if (tier === "T1" && sx === 1 && y === yt && sz === 1) return [];
          const s = 0.085, cx = sx * W, cz = sz * D;
          return [box("Pelindung sudut", L.corner, [cx - s, y - s, cz - s], [cx + s, y + s, cz + s])];
        }),
      ),
    ),
    box("Faceplate kontrol", L.face, [-0.9, 1.3, D], [0.9, 1.58, D + 0.012]),
    ...knobX.map((x, i) =>
      cyl("Kenop", tier === "T1" && i === 2 ? C.P09 : C.P00, { axis: "z", base: [x, 1.44, D + 0.012], len: 0.075, r0: 0.075, r1: 0.065 }),
    ),
    box("Kain grill", L.grill, [-0.88, 0.17, D], [0.88, 1.21, D + 0.016]),
    box("Plakat merek (kosong)", L.plaque, [-0.78, 1.06, D + 0.016], [-0.46, 1.13, D + 0.026]),
    ...[-0.42, 0.42].map((x) => box("Dudukan pegangan", L.corner, [x - 0.07, yt, -0.08], [x + 0.07, yt + 0.07, 0.08])),
    box("Pegangan", tier === "T5" ? C.P00 : C.P01, [-0.42, yt + 0.07, -0.065], [0.42, yt + 0.14, 0.065]),
    box("Pelat port belakang", C.P01, [-0.62, 0.86, -D - 0.012], [0.62, 1.5, -D]),
  ];
  // penunjuk kenop + lampu
  const ptr = tier === "T5" ? (q) => glow(q) : (q) => q;
  knobX.forEach((x) =>
    p.push(ptr(box(tier === "T5" ? "Penunjuk neon (_Glow)" : "Penunjuk kenop", tier === "T5" ? G.G01 : tier === "T1" ? C.P05 : C.P08, [x - 0.012, 1.46, D + 0.087], [x + 0.012, 1.505, D + 0.093]))),
  );
  if (L.light) p.push(cyl("Lampu indikator", L.light, { axis: "z", base: [0.74, 1.44, D + 0.012], len: 0.03, r0: 0.04 }));
  else p.push(glow(cyl("Lampu neon (_Glow)", G.G01, { axis: "z", base: [0.74, 1.44, D + 0.012], len: 0.03, r0: 0.04 })));
  if (tier === "T1") {
    // lakban di tepi depan-atas kiri, cat terkelupas di sisi kanan
    p.push(box("Lakban (depan)", C.P13, [-0.95, 1.585, D], [-0.62, 1.66, D + 0.01]));
    p.push(box("Lakban (atas)", C.P13, [-0.95, yt, 0.25], [-0.62, yt + 0.01, D]));
    p.push(box("Cat terkelupas", C.P07, [W, 0.35, -0.25], [W + 0.006, 0.62, 0.12]));
    p.push(box("Cat terkelupas", C.P07, [W, 0.95, 0.05], [W + 0.006, 1.08, 0.3]));
  }
  if (tier === "T5") {
    // bingkai neon di sekeliling grill + strip neon di bawah faceplate
    const z0 = D + 0.016, z1 = D + 0.04, t = 0.035;
    p.push(glow(box("Bingkai neon atas (_Glow)", G.G02, [-0.9, 1.21, z0], [0.9, 1.21 + t, z1])));
    p.push(glow(box("Bingkai neon bawah (_Glow)", G.G02, [-0.9, 0.17 - t, z0], [0.9, 0.17, z1])));
    p.push(glow(box("Bingkai neon kiri (_Glow)", G.G02, [-0.9, 0.17, z0], [-0.9 + t, 1.21, z1])));
    p.push(glow(box("Bingkai neon kanan (_Glow)", G.G02, [0.9 - t, 0.17, z0], [0.9, 1.21, z1])));
  }
  return p;
}
// Pelat tipis dari p0 ke p1, lebar w, tebal t. `nrm` = arah tebal (normal pelat).
function slab(part, color, p0, p1, w, t, nrm) {
  const d = norm(sub(p1, p0));
  const u = mul(norm(cross(d, nrm)), w / 2);
  const v = mul(norm(cross(u, d)), t / 2);
  const q = (p, su, sv) => add(add(p, mul(u, su)), mul(v, sv));
  const A = [q(p0, -1, -1), q(p0, 1, -1), q(p0, 1, 1), q(p0, -1, 1)];
  const B = [q(p1, -1, -1), q(p1, 1, -1), q(p1, 1, 1), q(p1, -1, 1)];
  const faces = [A, B];
  for (let i = 0; i < 4; i++) faces.push([A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i]]);
  return convex(part, color, faces);
}

// ---------------------------------------------------------------- T5 sci-fi (bentuk ikut berubah)
// Arah gaya disetujui pemilik: futuristik sci-fi. Port tetap di posisi yang sama dengan lembar dasar.
function micT5() {
  const p = [
    cyl("Ujung konektor XLR", C.P02, { base: [0, 0, 0], len: 0.05, r0: 0.085 }),
    cyl("Gagang heksagonal", C.P00, { base: [0, 0.05, 0], len: 0.45, r0: 0.1, r1: 0.14, seg: 6, phase: 0 }),
    ball("Kepala kapsul krom", C.P03, { center: [0, 0.71, 0], r: 0.17, seg: 8, rings: 4, squash: 1.2 }),
    cyl("Kerah krom", C.P03, { base: [0, 0.5, 0], len: 0.045, r0: 0.152, seg: 6, phase: 0 }),
  ];
  // sirip krom radial di pangkal
  for (const deg of [60, 180, 300]) {
    const r = [Math.cos(rad(deg)), 0, Math.sin(rad(deg))];
    const tg = [-r[2], 0, r[0]];
    p.push(slab("Sirip krom", C.P03, add(mul(r, 0.13), [0, 0.06, 0]), add(mul(r, 0.13), [0, 0.24, 0]), 0.09, 0.025, tg));
  }
  // garis neon vertikal di 3 sisi gagang
  for (const deg of [0, 120, 240]) {
    const r = [Math.cos(rad(deg)), 0, Math.sin(rad(deg))];
    p.push(glow(beam("Garis neon gagang (_Glow2)", G.G02, add(mul(r, 0.102), [0, 0.1, 0]), add(mul(r, 0.133), [0, 0.47, 0]), 0.025)));
  }
  // halo neon mengambang di sekeliling kepala (8 ruas)
  const R = 0.235, n = 8;
  for (let i = 0; i < n; i++) {
    const a0 = (i / n) * Math.PI * 2, a1 = ((i + 1) / n) * Math.PI * 2;
    p.push(glow(beam("Halo neon (_Glow)", G.G01, [R * Math.cos(a0), 0.72, R * Math.sin(a0)], [R * Math.cos(a1), 0.72, R * Math.sin(a1)], 0.028)));
  }
  p.push(glow(cyl("Cincin bawah neon (_Glow)", G.G01, { base: [0, 0.05, 0], len: 0.02, r0: 0.108, seg: 6, phase: 0 })));
  return p;
}

function ampT5() {
  const W = 1.0, D = 0.5, yb = 0.22, yt = 1.66;
  const tilt = norm([0, Math.sin(rad(35)), Math.cos(rad(35))]);
  const p = [
    box("Badan", C.P00, [-W, yb, -D], [W, yt, D]),
    box("Panel depan gelap", C.P14, [-0.9, 0.3, D], [0.9, 1.32, D + 0.005]),
    // speaker bulat besar + kerucut
    cyl("Speaker", C.P01, { axis: "z", base: [0, 0.81, D + 0.015], len: 0.03, r0: 0.4, seg: 10 }),
    cyl("Kerucut speaker", C.P03, { axis: "z", base: [0, 0.81, D + 0.045], len: 0.05, r0: 0.13, r1: 0.06, seg: 10 }),
    glow(cyl("Cincin speaker neon (_Glow)", G.G01, { axis: "z", base: [0, 0.81, D + 0.005], len: 0.01, r0: 0.45, seg: 10 })),
    // dek kontrol miring (krom), sisakan area datar kiri untuk PORT_in
    slab("Dek kontrol miring", C.P03, [-0.52, 1.47, D + 0.03], [0.9, 1.47, D + 0.03], 0.26, 0.05, tilt),
    box("Pelat jack krom", C.P03, [-0.86, 1.36, D], [-0.58, 1.56, D + 0.012]),
    // pegangan bersudut
    beam("Tiang pegangan", C.P03, [-0.45, yt, 0], [-0.34, 1.9, 0], 0.08),
    beam("Tiang pegangan", C.P03, [0.45, yt, 0], [0.34, 1.9, 0], 0.08),
    box("Pegangan", C.P00, [-0.38, 1.88, -0.05], [0.38, 1.96, 0.05]),
    glow(box("Strip neon pegangan (_Glow2)", G.G02, [-0.3, 1.96, -0.02], [0.3, 1.975, 0.02])),
    // spoiler belakang
    slab("Spoiler belakang", C.P03, [-0.95, yt + 0.06, -D + 0.08], [0.95, yt + 0.06, -D + 0.08], 0.22, 0.04, norm([0, Math.cos(rad(30)), -Math.sin(rad(30))])),
    // pelat port belakang (posisi sama dengan dasar)
    box("Pelat port belakang", C.P01, [-0.62, 0.86, -D - 0.012], [0.62, 1.5, -D]),
  ];
  // tombol kotak di dek + tutup neon
  for (const x of [-0.3, -0.02, 0.26, 0.54]) {
    const b0 = [x, 1.47 + tilt[1] * 0.025, D + 0.03 + tilt[2] * 0.025];
    p.push(beam("Tombol", C.P00, b0, add(b0, mul(tilt, 0.05)), 0.1));
    p.push(glow(beam("Tutup tombol neon (_Glow)", G.G01, add(b0, mul(tilt, 0.05)), add(b0, mul(tilt, 0.062)), 0.07)));
  }
  // bantalan melayang + cakram neon di bawahnya
  for (const x of [-0.7, 0.7])
    for (const z of [-0.3, 0.3]) {
      p.push(cyl("Bantalan melayang", C.P02, { base: [x, 0.09, z], len: 0.13, r0: 0.16, r1: 0.12, seg: 8 }));
      p.push(glow(cyl("Cakram neon (_Glow)", G.G01, { base: [x, 0.05, z], len: 0.02, r0: 0.13, seg: 8 })));
    }
  // garis neon: tepi depan atas/bawah + X di kedua sisi
  p.push(glow(beam("Tepi neon atas (_Glow2)", G.G02, [-W, yt, D], [W, yt, D], 0.035)));
  p.push(glow(beam("Tepi neon bawah (_Glow2)", G.G02, [-W, yb, D], [W, yb, D], 0.035)));
  for (const sx of [-1, 1]) {
    const x = sx * (W + 0.017); // seluruh balok di luar badan, supaya bidang pemisah bekerja
    p.push(glow(beam("X neon sisi (_Glow2)", G.G02, [x, 0.34, 0.4], [x, 1.54, -0.4], 0.03)));
    p.push(glow(beam("X neon sisi (_Glow2)", G.G02, [x, 0.34, -0.4], [x, 1.54, 0.4], 0.03)));
  }
  return p;
}

const AMP_PORTS = [
  { id: "in", connector: "TS_QUARTER", signal: "INSTRUMENT", p: [-0.72, 1.44, 0.512], n: [0, 0, 1] },
  { id: "line_out", connector: "TRS_QUARTER", signal: "LINE", p: [-0.3, 1.24, -0.512], n: [0, 0, -1] },
  { id: "power", connector: "POWER", signal: "POWER", p: [0.32, 1.06, -0.512], n: [0, 0, -1] },
];

function powerStripBlockout() {
  return [
    box("Badan", C.P01, [-0.8, 0, -0.18], [0.8, 0.18, 0.18]),
    ...[-0.5, -0.17, 0.16, 0.49].map((x) => box("Soket", C.P00, [x - 0.11, 0.18, -0.11], [x + 0.11, 0.2, 0.11])),
    box("Saklar", C.P09, [0.66, 0.18, -0.07], [0.76, 0.22, 0.07]),
    cyl("Kabel (potongan)", C.P00, { axis: "x", base: [0.8, 0.09, 0], len: 0.25, r0: 0.04 }),
  ];
}

function avatar() {
  const g = AVATAR_GREY;
  return [
    box("kaki", g, [-1, 0, -0.5], [-0.02, 2, 0.5]),
    box("kaki", g, [0.02, 0, -0.5], [1, 2, 0.5]),
    box("badan", g, [-1, 2, -0.5], [1, 4, 0.5]),
    box("lengan", g, [-2, 2, -0.5], [-1.02, 4, 0.5]),
    box("lengan", g, [1.02, 2, -0.5], [2, 4, 0.5]),
    cyl("kepala", g, { base: [0, 4.0, 0], len: 1.0, r0: 0.62, seg: 10 }),
  ];
}

// ---------------------------------------------------------------- kamera
function camera(name) {
  switch (name) {
    case "front": return { r: [1, 0, 0], u: [0, 1, 0], t: [0, 0, 1] };
    case "back": return { r: [-1, 0, 0], u: [0, 1, 0], t: [0, 0, -1] };
    case "right": return { r: [0, 0, -1], u: [0, 1, 0], t: [1, 0, 0] };
    case "left": return { r: [0, 0, 1], u: [0, 1, 0], t: [-1, 0, 0] };
    case "top": return { r: [1, 0, 0], u: [0, 0, -1], t: [0, 1, 0] };
    case "bottom": return { r: [1, 0, 0], u: [0, 0, 1], t: [0, -1, 0] };
    case "q34store": {
      const yaw = rad(28), pitch = rad(20);
      const t = [Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)];
      const r = norm(cross([0, 1, 0], t));
      return { r, u: cross(t, r), t, persp: true };
    }
    case "q34hi": {
      // 3/4 tinggi ala kamera tycoon (dari depan-kanan atas), untuk denah plot
      const yaw = rad(16), pitch = rad(38);
      const t = [Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)];
      const r = norm(cross([0, 1, 0], t));
      return { r, u: cross(t, r), t, persp: true };
    }
    default: {
      const yaw = rad(35), pitch = rad(24);
      const t = [Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)];
      const r = norm(cross([0, 1, 0], t));
      return { r, u: cross(t, r), t, persp: true };
    }
  }
}
const LIGHT = norm([-0.45, 0.85, 0.6]);

const hexToRgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const shadeHex = (h, s) =>
  "#" + hexToRgb(h).map((c) => Math.max(0, Math.min(255, Math.round(c * s))).toString(16).padStart(2, "0")).join("");
const f1 = (x) => Math.round(x).toString(); // bilangan bulat: cukup presisi, file lebih kecil
const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

const FONT = `font-family="Inter, Arial, sans-serif"`;
const INK = "#1E1D22";
const MUTED = "#6B6873";

function project(cam, p) {
  return [dot(p, cam.r), -dot(p, cam.u), dot(p, cam.t)];
}

// Proyeksi model ke ruang stud 2D. Kembalikan bbox (stud) untuk penempatan.
function bounds(prims, cam) {
  let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
  for (const p of prims)
    for (const f of p.faces)
      for (const q of f.pts) {
        const [x, y] = project(cam, q);
        x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      }
  return { x0, y0, x1, y1 };
}

// Urutan gambar antar primitif cembung (painter).
// 1) Bidang pemisah: jika B seluruhnya di sisi luar satu muka A, arah muka itu terhadap kamera
//    menentukan siapa di depan. 2) Jika tidak terpisah: kedalaman titik pusat, lalu urutan daftar.
function separation(A, B, t) {
  const verts = (P) => P.faces.flatMap((f) => f.pts);
  let pos = false, neg = false;
  const test = (P, Q, sign) => {
    const qv = verts(Q);
    for (const f of P.sepFaces ?? P.faces) {
      const nt = dot(f.n, t);
      if (Math.abs(nt) < 1e-6) continue;
      const d0 = dot(f.n, f.pts[0]);
      if (qv.every((v) => dot(f.n, v) - d0 >= -1e-6)) {
        const s = nt > 0 ? sign : -sign;
        if (s > 0) pos = true; else neg = true;
        if (pos && neg) return;
      }
    }
  };
  test(A, B, 1);
  if (!(pos && neg)) test(B, A, -1);
  return pos && neg ? 0 : pos ? 1 : neg ? -1 : 0;
}

function orderPrims(prims, t, sep = (A, B) => separation(A, B, t), depth = prims.map((p) => dot(p.c, t))) {
  const n = prims.length;
  const after = Array.from({ length: n }, () => []); // i harus digambar sebelum j
  const indeg = new Array(n).fill(0);
  for (let i = 0; i < n; i++)
    for (let j = i + 1; j < n; j++) {
      const s = sep(prims[i], prims[j]);
      if (s > 0) { after[i].push(j); indeg[j]++; }
      else if (s < 0) { after[j].push(i); indeg[i]++; }
    }
  const key = (i) => [depth[i], i];
  const layer = (i) => prims[i].layer ?? 0;
  const less = (a, b) =>
    layer(a) !== layer(b) ? layer(a) - layer(b) : Math.abs(key(a)[0] - key(b)[0]) < 1e-6 ? a - b : key(a)[0] - key(b)[0];
  const ready = [];
  for (let i = 0; i < n; i++) if (indeg[i] === 0) ready.push(i);
  const out = [];
  const done = new Array(n).fill(false);
  while (out.length < n) {
    if (!ready.length) {
      // siklus: ambil yang paling sedikit melanggar urutan, lalu yang paling jauh
      const rest = [...Array(n).keys()].filter((i) => !done[i]).sort((a, b) => indeg[a] - indeg[b] || less(a, b));
      ready.push(rest[0]);
      indeg[rest[0]] = 0;
    }
    ready.sort(less);
    const i = ready.shift();
    if (done[i]) continue;
    done[i] = true;
    out.push(prims[i]);
    for (const j of after[i]) if (!done[j] && --indeg[j] === 0) ready.push(j);
  }
  return out;
}

let ORDER_BY_SCREEN = false;
// Gambar model. place = {S, ox, oy}: layar = ox + x*S, oy + y*S.
function drawModel(prims, cam, { S, ox, oy }, { silhouette = false, stroke = true } = {}) {
  if (silhouette) {
    // Siluet: satu path hitam (semua muka sebagai sub-path), presisi 0,1 px.
    const r = (v) => (Math.round(v * 10) / 10).toString();
    let d = "";
    for (const p of prims)
      for (const f of p.faces) {
        if (dot(f.n, cam.t) <= 1e-6) continue;
        d += "M" + f.pts.map((q) => { const [x, y] = project(cam, q); return `${r(ox + x * S)} ${r(oy + y * S)}`; }).join("L") + "Z";
      }
    return `<path d="${d}" fill="#000000" fill-rule="nonzero" stroke="#000000" stroke-width="0.6" stroke-linejoin="round"/>`;
  }
  // M2: bagian yang tidak bertumpuk di layar tidak perlu diurutkan (mencegah siklus palsu)
  let ordered;
  if (ORDER_BY_SCREEN) {
    const bb = new Map(prims.map((p) => [p, bounds([p], cam)]));
    ordered = orderPrims(prims, cam.t, (A, B) => { const a = bb.get(A), b = bb.get(B); return a.x1 <= b.x0 || b.x1 <= a.x0 || a.y1 <= b.y0 || b.y1 <= a.y0 ? 0 : separation(A, B, cam.t); });
  } else ordered = orderPrims(prims, cam.t);
  let s = "";
  for (const p of ordered) {
    let halo = "";
    const faces = p.faces
      .filter((f) => dot(f.n, cam.t) > 1e-6)
      .map((f) => ({ f, d: dot(avg(f.pts), cam.t) }))
      .sort((a, b) => a.d - b.d);
    for (const { f } of faces) {
      const pts = f.pts
        .map((q) => {
          const [x, y] = project(cam, q);
          return `${f1(ox + x * S)},${f1(oy + y * S)}`;
        })
        .join(" ");
      let fill;
      if (silhouette) fill = "#000000";
      else if (p.glow) fill = p.color; // Neon: tidak diberi bayangan
      else if (cam.persp) fill = shadeHex(p.color, 0.6 + 0.4 * Math.max(0, dot(f.n, LIGHT)));
      else fill = shadeHex(p.color, 0.72 + 0.28 * dot(f.n, cam.t));
      s += `<polygon points="${pts}" fill="${fill}"${p.alpha ? ` fill-opacity="${p.alpha}"` : ""}${p.noLine ? ` stroke="${p.alpha ? "none" : fill}"` : ""}/>`;
      if (p.glow) halo += `<polygon points="${pts}" fill="none" stroke="${p.color}"/>`;
    }
    // Halo (pendaran Neon) tepat setelah bagiannya, supaya ikut tertutup bagian di depannya.
    if (halo) s += `<g stroke-width="7" stroke-opacity="0.35" stroke-linejoin="round">${halo}</g>`;
  }
  const st = silhouette ? `stroke="#000000" stroke-width="0.6"` : stroke ? `stroke="${INK}" stroke-width="0.8" stroke-linejoin="round"` : "";
  return `<g ${st}>${s}</g>`;
}

function grid(x, y, w, h, place, step) {
  const px = step * place.S;
  let s = `<g stroke="#E4DFD7" stroke-width="1">`;
  const sx = place.ox - Math.floor((place.ox - x) / px) * px;
  for (let gx = sx; gx <= x + w; gx += px) s += `<line x1="${f1(gx)}" y1="${y}" x2="${f1(gx)}" y2="${y + h}"/>`;
  const sy = place.oy - Math.floor((place.oy - y) / px) * px;
  for (let gy = sy; gy <= y + h; gy += px) s += `<line x1="${x}" y1="${f1(gy)}" x2="${x + w}" y2="${f1(gy)}"/>`;
  return s + `</g>`;
}

function dimH(x0, x1, y, label) {
  return (
    `<g stroke="${MUTED}" stroke-width="1"><line x1="${f1(x0)}" y1="${f1(y)}" x2="${f1(x1)}" y2="${f1(y)}"/>` +
    `<line x1="${f1(x0)}" y1="${f1(y - 6)}" x2="${f1(x0)}" y2="${f1(y + 6)}"/><line x1="${f1(x1)}" y1="${f1(y - 6)}" x2="${f1(x1)}" y2="${f1(y + 6)}"/></g>` +
    `<text x="${f1((x0 + x1) / 2)}" y="${f1(y + 18)}" text-anchor="middle" font-size="12" fill="${INK}" ${FONT}>${esc(label)}</text>`
  );
}
function dimV(x, y0, y1, label) {
  const cy = (y0 + y1) / 2;
  return (
    `<g stroke="${MUTED}" stroke-width="1"><line x1="${f1(x)}" y1="${f1(y0)}" x2="${f1(x)}" y2="${f1(y1)}"/>` +
    `<line x1="${f1(x - 6)}" y1="${f1(y0)}" x2="${f1(x + 6)}" y2="${f1(y0)}"/><line x1="${f1(x - 6)}" y1="${f1(y1)}" x2="${f1(x + 6)}" y2="${f1(y1)}"/></g>` +
    `<text x="${f1(x - 8)}" y="${f1(cy)}" text-anchor="middle" font-size="12" fill="${INK}" ${FONT} transform="rotate(-90 ${f1(x - 8)} ${f1(cy)})">${esc(label)}</text>`
  );
}
const studLabel = (v) => `${v.toFixed(2)} stud · ${Math.round(v * 28)} cm`;

function facing(n) {
  const [x, y, z] = n;
  const m = Math.max(Math.abs(x), Math.abs(y), Math.abs(z));
  if (m === Math.abs(z)) return z > 0 ? "menghadap depan" : "menghadap belakang";
  if (m === Math.abs(y)) return y > 0 ? "menghadap atas" : "menghadap bawah";
  return x > 0 ? "menghadap kanan" : "menghadap kiri";
}

// Warna + bentuk penanda konektor (ART.md §4). Di game dibuat kode; di sini hanya acuan.
const CONNECTOR = {
  XLR: { hex: "#FFC83D", shape: "circle" },
  TS_QUARTER: { hex: "#3DBE5A", shape: "triangle" },
  TRS_QUARTER: { hex: "#2A3FA8", shape: "diamond" },
  SPEAKER: { hex: "#E0453A", shape: "square" },
  POWER: { hex: "#2B2B2B", shape: "hexagon", bolt: true },
};
function portMarker(connector, cx, cy, r) {
  const c = CONNECTOR[connector];
  const poly = (pts) => `<polygon points="${pts.map(([x, y]) => `${f1(cx + x)},${f1(cy + y)}`).join(" ")}" fill="${c.hex}" stroke="#FFFFFF" stroke-width="1.5"/>`;
  const ring = (n, rot) => Array.from({ length: n }, (_, i) => { const a = rot + (i / n) * Math.PI * 2; return [r * Math.cos(a), r * Math.sin(a)]; });
  let s;
  if (c.shape === "circle") s = `<circle cx="${f1(cx)}" cy="${f1(cy)}" r="${r}" fill="${c.hex}" stroke="#FFFFFF" stroke-width="1.5"/>`;
  else if (c.shape === "triangle") s = poly(ring(3, -Math.PI / 2).map(([x, y]) => [x * 1.15, y * 1.15 + 1]));
  else if (c.shape === "diamond") s = poly(ring(4, -Math.PI / 2).map(([x, y]) => [x * 1.15, y * 1.15]));
  else if (c.shape === "square") s = poly(ring(4, -Math.PI / 4));
  else s = poly(ring(6, 0).map(([x, y]) => [x * 1.1, y * 1.1]));
  if (c.bolt) s += `<polygon points="${[[1, -5], [-3, 1], [0, 1], [-1, 5], [3, -1], [0, -1]].map(([x, y]) => `${f1(cx + x)},${f1(cy + y)}`).join(" ")}" fill="#FFFFFF"/>`;
  // garis luar gelap tipis supaya terbaca di atas warna apa pun
  // cincin terang #FAF6EF 2 px (ART.md §4): terbaca di badan gelap maupun terang
  return `<g>${s.replace(/stroke="#FFFFFF" stroke-width="1.5"/, `stroke="#FAF6EF" stroke-width="2"`)}</g>`;
}

// Port tampil bila menghadap kamera, atau tegak lurus (edge-on) kecuali port ditandai showEdge: false.
const portVisible = (pt, cam) => { const d = dot(pt.n, cam.t); return pt.showEdge === false ? d > 0.01 : d > -0.01; };

// Penanda port: bentuk + warna konektor, garis penunjuk ke label di kanan.
function drawPorts(ports, cam, place, labelX) {
  const vis = ports
    .filter((pt) => portVisible(pt, cam))
    .map((pt) => {
      const [x, y] = project(cam, pt.p);
      return { pt, sx: place.ox + x * place.S, sy: place.oy + y * place.S, edge: Math.abs(dot(pt.n, cam.t)) < 0.01 };
    })
    .sort((a, b) => a.sy - b.sy);
  let lastY = -Infinity;
  let s = "";
  for (const v of vis) {
    const step = v.edge ? 46 : 34;
    const ly = Math.max(v.sy, lastY + 34);
    lastY = ly + (step - 34);
    s +=
      `<polyline points="${f1(v.sx)},${f1(v.sy)} ${f1(labelX - 30)},${f1(ly)} ${f1(labelX - 4)},${f1(ly)}" fill="none" stroke="${INK}" stroke-width="1"/>` +
      portMarker(v.pt.connector, v.sx, v.sy, 7) +
      `<text x="${f1(labelX)}" y="${f1(ly - 2)}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>PORT_${esc(v.pt.id)}</text>` +
      `<text x="${f1(labelX)}" y="${f1(ly + 12)}" font-size="11" fill="${MUTED}" ${FONT}>${esc(v.pt.connector)} · ${esc(v.pt.signal)}</text>` +
      (v.edge ? `<text x="${f1(labelX)}" y="${f1(ly + 25)}" font-size="10" fill="${MUTED}" ${FONT}>${facing(v.pt.n)}</text>` : "");
  }
  return s;
}

const VIEW_TITLES = {
  front: "DEPAN (+Z)",
  back: "BELAKANG (−Z)",
  left: "SAMPING KIRI (−X)",
  right: "SAMPING KANAN (+X)",
  top: "ATAS (+Y)",
  q34: "TAMPILAN 3/4",
};

// Satu sel tampilan: kotak, judul, grid, model, ukuran, port.
function viewCell(prims, ports, view, x, y, w, h, S, opts = {}) {
  const cam = camera(view);
  const b = bounds(prims, cam);
  const modelW = (b.x1 - b.x0) * S, modelH = (b.y1 - b.y0) * S;
  const hasPorts = ports.some((pt) => portVisible(pt, cam));
  const areaW = hasPorts ? w - 170 : w;
  const ox = x + 40 + (areaW - 40 - modelW) / 2 - b.x0 * S;
  const oy = y + 34 + (h - 34 - 40 - modelH) / 2 - b.y0 * S;
  const place = { S, ox, oy };
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
  s += `<svg x="${x}" y="${y}" width="${w}" height="${h}" overflow="hidden"><g transform="translate(${-x} ${-y})">`;
  if (!cam.persp) s += grid(x, y + 30, w, h - 30, place, opts.gridStep ?? 0.25);
  s += `</g></svg>`;
  s += `<text x="${x + 14}" y="${y + 22}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${esc(opts.title ?? VIEW_TITLES[view])}</text>`;
  s += drawModel(prims, cam, place);
  const sx0 = ox + b.x0 * S, sx1 = ox + b.x1 * S, sy0 = oy + b.y0 * S, sy1 = oy + b.y1 * S;
  if (!cam.persp) {
    s += dimH(sx0, sx1, sy1 + 16, studLabel(b.x1 - b.x0));
    s += dimV(sx0 - 18, sy0, sy1, studLabel(b.y1 - b.y0));
  }
  if (view === "front") {
    const [px, py] = project(cam, [0, 0, 0]);
    const cx = ox + px * S, cy = oy + py * S;
    s += `<g stroke="#2563EB" stroke-width="1.5"><line x1="${f1(cx - 8)}" y1="${f1(cy)}" x2="${f1(cx + 8)}" y2="${f1(cy)}"/><line x1="${f1(cx)}" y1="${f1(cy - 8)}" x2="${f1(cx)}" y2="${f1(cy + 8)}"/></g>`;
    s += `<text x="${f1(cx + 10)}" y="${f1(cy - 6)}" font-size="10" fill="#2563EB" ${FONT}>pivot</text>`;
  }
  if (hasPorts) {
    const ps = drawPorts(ports, cam, place, x + w - 160);
    s += ps;
    if (CUR_SHEET) (PORT_OVERLAYS[CUR_SHEET] ??= []).push({ name: VIEW_TITLES[view], svg: `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${ps}</svg>` });
  }
  return s;
}

// Panel skala: avatar + aset (tampilan depan) + kubus 1 stud.
function scaleCell(items, x, y, w, h, S) {
  const cam = camera("front");
  const ground = y + h - 46;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
  s += `<text x="${x + 14}" y="${y + 22}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>SKALA vs AVATAR (1 stud = ${S} px)</text>`;
  s += `<line x1="${x + 14}" y1="${ground}" x2="${x + w - 14}" y2="${ground}" stroke="${MUTED}" stroke-width="1.5"/>`;
  let cursor = x + 30;
  for (const it of items) {
    const b = bounds(it.prims, cam);
    const ox = cursor - b.x0 * S;
    s += drawModel(it.prims, cam, { S, ox, oy: ground });
    const top = ground + b.y0 * S;
    const cx = ox + ((b.x0 + b.x1) / 2) * S;
    s += `<text x="${f1(cx)}" y="${f1(top - 8)}" text-anchor="middle" font-size="11" fill="${INK}" ${FONT}>${esc(it.label)}</text>`;
    s += `<text x="${f1(cx)}" y="${f1(ground + 16)}" text-anchor="middle" font-size="11" fill="${MUTED}" ${FONT}>${esc((-b.y0).toFixed(2))} stud</text>`;
    cursor += (b.x1 - b.x0) * S + 26;
  }
  // kubus 1 stud
  const cube = [box("1 stud", "#FFFFFF", [0, 0, 0], [1, 1, 1])];
  s += drawModel(cube, cam, { S, ox: cursor, oy: ground });
  s += `<text x="${f1(cursor + S / 2)}" y="${f1(ground - S - 8)}" text-anchor="middle" font-size="11" fill="${INK}" ${FONT}>1 stud</text>`;
  s += `<text x="${x + 14}" y="${y + h - 12}" font-size="10" fill="${MUTED}" ${FONT}>Figur: proporsi blok ±5 stud (perkiraan). Verifikasi tinggi avatar di Studio.</text>`;
  return s;
}

function notesCell(x, y, w, h, title, lines, swatches) {
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
  s += `<text x="${x + 14}" y="${y + 22}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${esc(title)}</text>`;
  let ty = y + 46;
  for (const l of lines) {
    s += `<text x="${x + 14}" y="${ty}" font-size="12" fill="${INK}" ${FONT}>${esc(l)}</text>`;
    ty += 18;
  }
  ty += 8;
  s += `<text x="${x + 14}" y="${ty}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Warna (T_Palette_512)</text>`;
  ty += 10;
  for (const sw of swatches) {
    const p = PALETTE.find((q) => q.id === sw.id);
    s += `<rect x="${x + 14}" y="${ty}" width="22" height="16" rx="3" fill="${p.hex}" stroke="${INK}" stroke-width="0.6"/>`;
    s += `<text x="${x + 44}" y="${ty + 12}" font-size="11" fill="${INK}" ${FONT}>${p.id} ${p.name} ${p.hex} — ${esc(sw.part)}</text>`;
    ty += 21;
  }
  return s;
}

// Bagian-bagian untuk Figma: tiap sel menjadi node SVG terpisah (batas ukuran panggilan MCP).
export const FIGMA_PARTS = {};
function part(sheetName, name, x, y, w, h, inner) {
  (FIGMA_PARTS[sheetName] ??= []).push({
    name, x, y, w, h,
    svg: `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${inner}</svg>`,
  });
  return `<g transform="translate(${x} ${y})">${inner}</g>`;
}

export const PORT_OVERLAYS = {};
let CUR_SHEET = null;
function sheet({ name, subtitle, prims, ports, S, gridStep, scaleItems, scaleS, notes, swatches }) {
  CUR_SHEET = name;
  const W = 1920, H = 1060, cw = 462, ch = 440, g = 12, x0 = 24, r1 = 96, r2 = r1 + ch + g;
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">`;
  s += `<rect width="${W}" height="${H}" fill="#F6F2EC"/>`;
  s += part(name, "Judul", 0, 0, W, 86,
    `<text x="${x0}" y="44" font-size="26" font-weight="700" fill="${INK}" ${FONT}>${esc(name)}</text>` +
    `<text x="${x0}" y="72" font-size="13" fill="${MUTED}" ${FONT}>${esc(subtitle)}</text>`);
  const cols = [0, 1, 2, 3].map((i) => x0 + i * (cw + g));
  ["front", "back", "left", "right"].forEach((v, i) =>
    (s += part(name, VIEW_TITLES[v], cols[i], r1, cw, ch, viewCell(prims, ports, v, 0, 0, cw, ch, S, { gridStep }))));
  s += part(name, VIEW_TITLES.top, cols[0], r2, cw, ch, viewCell(prims, ports, "top", 0, 0, cw, ch, S, { gridStep }));
  s += part(name, VIEW_TITLES.q34, cols[1], r2, cw, ch, viewCell(prims, ports, "q34", 0, 0, cw, ch, S));
  s += part(name, "Skala vs avatar", cols[2], r2, cw, ch, scaleCell(scaleItems, 0, 0, cw, ch, scaleS));
  s += part(name, "Catatan", cols[3], r2, cw, ch, notesCell(0, 0, cw, ch, "CATATAN", notes, swatches));
  return s + `</svg>`;
}

// ---------------------------------------------------------------- lembar
const PORT_NOTE = "Port = titik + label saja. Bentuk/warna port dibuat kode (ART.md §4).";

function micSheet() {
  const mic = micDynamic();
  const stand = micStand();
  return sheet({
    name: "SM_Mic_Dynamic — lembar orthografik (style tile)",
    subtitle: "Geometri dasar, sama untuk semua tier T1–T5 (warna di sini = netral/T2). Kelas kecil · target 200–800 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 300 px, grid 0,25 stud",
    prims: mic,
    ports: MIC_PORTS,
    S: 300,
    gridStep: 0.25,
    scaleS: 48,
    scaleItems: [
      { label: "avatar", prims: avatar() },
      { label: "mic + SM_MicStand", prims: [...stand, ...translate(mic, [0, MIC_ON_STAND_Y, 0])] },
    ],
    notes: [
      "Bentuk: kepala bola faset 8×4 di atas gagang meruncing.",
      "Simetris putar: depan/belakang/kiri/kanan sama.",
      "Ø kepala 0,34 · Ø gagang 0,19→0,26 · panjang 0,85 stud.",
      "Cincin Amber = identitas merek fiktif (tanpa logo/teks).",
      "Di stand: kepala mic ±4,4 stud = setinggi mulut avatar.",
      "Perkiraan: ±150 segitiga (8 sisi).",
      PORT_NOTE,
    ],
    swatches: [
      { id: "P03", part: "kepala grill" },
      { id: "P08", part: "cincin aksen" },
      { id: "P01", part: "gagang" },
      { id: "P02", part: "ujung konektor" },
    ],
  });
}

function ampSheet() {
  const amp = ampBasic();
  return sheet({
    name: "SM_Amp_Basic — lembar orthografik (style tile)",
    subtitle: "Geometri dasar, sama untuk semua tier T1–T5 (warna di sini = netral/T2). Kelas besar · target 800–2.000 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 112 px, grid 0,25 stud",
    prims: amp,
    ports: AMP_PORTS,
    S: 112,
    gridStep: 0.25,
    scaleS: 48,
    scaleItems: [
      { label: "avatar", prims: avatar() },
      { label: "amp", prims: amp },
    ],
    notes: [
      "Combo amp generik: kotak + pegangan + deret kenop.",
      "Badan 2,00 × 1,60 × 1,00 stud (+ kaki & pegangan).",
      "Panel kontrol di depan atas: 4 kenop + lampu.",
      "Grill polos (tanpa pola ikonik), plakat merek kosong.",
      "Pelindung sudut perak = ciri siluet ‘amp’.",
      "Port in di depan; line_out & power di pelat belakang.",
      "Perkiraan: ±600 segitiga.",
      PORT_NOTE,
    ],
    swatches: [
      { id: "P00", part: "badan, kenop" },
      { id: "P07", part: "kain grill" },
      { id: "P04", part: "faceplate" },
      { id: "P03", part: "sudut, dudukan pegangan" },
      { id: "P01", part: "pegangan, kaki, pelat belakang" },
      { id: "P08", part: "penunjuk kenop, plakat" },
      { id: "P09", part: "lampu indikator" },
    ],
  });
}

function paletteSheet() {
  const W = 1920, H = 760;
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">`;
  s += `<rect width="${W}" height="${H}" fill="#F6F2EC"/>`;
  s += `<text x="24" y="44" font-size="26" font-weight="700" fill="${INK}" ${FONT}>Palet usulan — T_Palette_512</text>`;
  s += `<text x="24" y="72" font-size="13" fill="${MUTED}" ${FONT}>512×512 px, grid 8×8 sel @ 64 px. Baris 0–1 terpakai (16 warna). Sel kosong = magenta #FF00FF agar UV yang salah langsung terlihat. Warna port tidak ada di palet (diatur kode).</text>`;
  // grid 8x8 diperbesar
  const cs = 72, gx = 24, gy = 96;
  for (let r = 0; r < 8; r++)
    for (let c = 0; c < 8; c++) {
      const p = PALETTE[r * 8 + c];
      s += `<rect x="${gx + c * cs}" y="${gy + r * cs}" width="${cs}" height="${cs}" fill="${p ? p.hex : "#FF00FF"}" stroke="#FFFFFF" stroke-width="1"/>`;
      if (p)
        s += `<text x="${gx + c * cs + 6}" y="${gy + r * cs + 16}" font-size="11" font-weight="700" fill="${hexToRgb(p.hex).reduce((a, b) => a + b) > 420 ? INK : "#FFFFFF"}" ${FONT}>${p.id}</text>`;
    }
  // legenda
  const lx = 24 + 8 * cs + 40;
  let ly = 110;
  s += `<text x="${lx}" y="${ly - 8}" font-size="12" font-weight="700" fill="${MUTED}" ${FONT}>ID    NAMA        HEX       SEL (kolom,baris)  UV pusat (u,v)     PEMAKAIAN</text>`;
  PALETTE.forEach((p, i) => {
    const c = i % 8, r = Math.floor(i / 8);
    const u = ((c + 0.5) / 8).toFixed(4), v = (1 - (r + 0.5) / 8).toFixed(4);
    const y = ly + 8 + i * 34;
    s += `<rect x="${lx}" y="${y}" width="40" height="26" rx="4" fill="${p.hex}" stroke="${INK}" stroke-width="0.6"/>`;
    s += `<text x="${lx + 52}" y="${y + 18}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${p.id}</text>`;
    s += `<text x="${lx + 96}" y="${y + 18}" font-size="13" fill="${INK}" ${FONT}>${p.name}</text>`;
    s += `<text x="${lx + 196}" y="${y + 18}" font-size="13" fill="${INK}" ${FONT}>${p.hex}</text>`;
    s += `<text x="${lx + 286}" y="${y + 18}" font-size="13" fill="${MUTED}" ${FONT}>(${c},${r})</text>`;
    s += `<text x="${lx + 356}" y="${y + 18}" font-size="13" fill="${MUTED}" ${FONT}>(${u}, ${v})</text>`;
    s += `<text x="${lx + 486}" y="${y + 18}" font-size="13" fill="${INK}" ${FONT}>${esc(p.use)}</text>`;
  });
  return s + `</svg>`;
}

function paletteTexture() {
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512" shape-rendering="crispEdges">`;
  for (let r = 0; r < 8; r++)
    for (let c = 0; c < 8; c++) {
      const p = PALETTE[r * 8 + c];
      s += `<rect x="${c * 64}" y="${r * 64}" width="64" height="64" fill="${p ? p.hex : "#FF00FF"}"/>`;
    }
  return s + `</svg>`;
}

function silhouetteSheet() {
  const mic = micDynamic();
  const items = [
    { label: "Mic + stand", prims: [...micStand(), ...translate(mic, [0, MIC_ON_STAND_Y, 0])] },
    { label: "Amp", prims: ampBasic() },
    { label: "Power strip (blockout sementara)", prims: powerStripBlockout() },
  ];
  const N = "Uji siluet — style tile";
  const W = 1920, H = 980;
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">`;
  s += `<rect width="${W}" height="${H}" fill="#FFFFFF"/>`;
  s += part(N, "Judul", 0, 0, W, 86,
    `<rect width="${W}" height="86" fill="#FFFFFF"/>` +
    `<text x="24" y="44" font-size="26" font-weight="700" fill="${INK}" ${FONT}>${N}</text>` +
    `<text x="24" y="72" font-size="13" fill="${MUTED}" ${FONT}>Hitam polos, tanpa garis dalam. Baris atas ≈ ukuran di layar HP (1 stud = 14 px). Baris bawah diperbesar (1 stud = 56 px). Power strip baru blockout untuk dibandingkan dengan amp (ART.md §6).</text>`);
  const rows = [
    { S: 14, y0: 86, h: 190, base: 210, title: "Ukuran HP — 1 stud = 14 px" },
    { S: 56, y0: 276, h: 704, base: 780, title: "Diperbesar — 1 stud = 56 px" },
  ];
  for (const row of rows) {
    const yb = row.base - row.y0;
    let r = `<rect width="${W}" height="${row.h}" fill="#FFFFFF"/>`;
    r += `<text x="24" y="30" font-size="14" font-weight="700" fill="${INK}" ${FONT}>${row.title}</text>`;
    let cursor = 40;
    for (const v of ["front", "q34"]) {
      const cam = camera(v);
      for (const it of items) {
        const b = bounds(it.prims, cam);
        const ox = cursor - b.x0 * row.S;
        r += drawModel(it.prims, cam, { S: row.S, ox, oy: yb }, { silhouette: true });
        r += `<text x="${f1(cursor + ((b.x1 - b.x0) * row.S) / 2)}" y="${yb + 22}" text-anchor="middle" font-size="11" fill="${MUTED}" ${FONT}>${esc(it.label)}${v === "q34" ? " · 3/4" : " · depan"}</text>`;
        cursor += Math.max((b.x1 - b.x0) * row.S, row.S === 14 ? 150 : 0) + (row.S === 14 ? 40 : 60);
      }
      cursor += row.S === 14 ? 60 : 40;
    }
    s += part(N, row.title, 0, row.y0, W, row.h, r);
  }
  return s + `</svg>`;
}

// ---------------------------------------------------------------- lembar tier (D8)
function tierCell(prims, view, x, y, w, h, S, { title, dark = false }) {
  const cam = camera(view);
  const b = bounds(prims, cam);
  const ox = x + (w - (b.x1 - b.x0) * S) / 2 - b.x0 * S;
  const oy = y + 34 + (h - 34 - (b.y1 - b.y0) * S) / 2 - b.y0 * S;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="${dark ? "#1B1A24" : "#FFFFFF"}" stroke="#DDD6CC"/>`;
  s += `<text x="${x + 14}" y="${y + 22}" font-size="13" font-weight="700" fill="${dark ? "#F3E7D1" : INK}" ${FONT}>${esc(title)}</text>`;
  s += drawModel(prims, cam, { S, ox, oy });
  return s;
}

function tierNotes(x, y, w, h, { lines, glowParts, silPrims, silS }) {
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
  s += `<text x="${x + 14}" y="${y + 22}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>CATATAN TIER</text>`;
  let ty = y + 46;
  for (const l of lines) {
    s += `<text x="${x + 14}" y="${ty}" font-size="12" fill="${INK}" ${FONT}>${esc(l)}</text>`;
    ty += 18;
  }
  ty += 6;
  s += `<text x="${x + 14}" y="${ty}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Mesh glow (Neon, terpisah dari badan)</text>`;
  ty += 10;
  for (const gp of glowParts) {
    const g = GLOW.find((q) => q.id === gp.id);
    s += `<rect x="${x + 14}" y="${ty}" width="22" height="16" rx="3" fill="${g.hex}" stroke="${INK}" stroke-width="0.6"/>`;
    s += `<text x="${x + 44}" y="${ty + 12}" font-size="11" fill="${INK}" ${FONT}>${esc(gp.mesh)} — ${g.id} ${g.name} — ${esc(gp.part)}</text>`;
    ty += 21;
  }
  // siluet T5 dengan efek mati
  const cam = camera("front");
  const b = bounds(silPrims, cam);
  const sy = y + h - 24;
  s += `<text x="${x + 14}" y="${y + h - 10}" font-size="11" fill="${MUTED}" ${FONT}>Siluet T5, efek mati (1 stud = ${silS} px): tetap terbaca sebagai alat yang sama.</text>`;
  s += drawModel(silPrims, cam, { S: silS, ox: x + w - 30 - (b.x1 - b.x0) * silS - b.x0 * silS, oy: sy }, { silhouette: true });
  return s;
}

function tierSheet({ name, subtitle, t1, t5, S, notes, glowParts, silS }) {
  const W = 1920, H = 560, cw = 462, ch = 440, g = 12, x0 = 24, r1 = 96;
  const cols = [0, 1, 2, 3].map((i) => x0 + i * (cw + g));
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">`;
  s += `<rect width="${W}" height="${H}" fill="#F6F2EC"/>`;
  s += part(name, "Judul", 0, 0, W, 86,
    `<text x="${x0}" y="44" font-size="26" font-weight="700" fill="${INK}" ${FONT}>${esc(name)}</text>` +
    `<text x="${x0}" y="72" font-size="13" fill="${MUTED}" ${FONT}>${esc(subtitle)}</text>`);
  s += part(name, "T1 · 3/4", cols[0], r1, cw, ch, tierCell(t1, "q34", 0, 0, cw, ch, S, { title: "T1 GARAGE · 3/4 (tanpa efek)" }));
  s += part(name, "T5 · 3/4", cols[1], r1, cw, ch, tierCell(t5, "q34", 0, 0, cw, ch, S, { title: "T5 PRO · 3/4 (efek nyala)", dark: true }));
  s += part(name, "T5 · depan", cols[2], r1, cw, ch, tierCell(t5, "front", 0, 0, cw, ch, S, { title: "T5 PRO · DEPAN (efek nyala)", dark: true }));
  s += part(name, "Catatan tier", cols[3], r1, cw, ch, tierNotes(0, 0, cw, ch, { lines: notes, glowParts, silPrims: t5, silS }));
  return s + `</svg>`;
}

function micTierSheet() {
  return tierSheet({
    name: "SM_Mic_Dynamic — tier T1 vs T5 (style tile)",
    subtitle: "T1 memakai geometri dasar. T5 = gaya futuristik sci-fi (bentuk ikut berubah); posisi port tetap. Merek = contoh, final dipilih pemilik.",
    t1: micDynamic("T1"),
    t5: micDynamic("T5"),
    S: 300,
    silS: 90,
    notes: [
      "T1 · contoh merek Rustline:",
      "  gagang Slate pudar, cincin Sand pudar, lakban di gagang.",
      "  Tanpa efek. Lakban = bagian badan (MAT_Palette).",
      "T5 · sci-fi · contoh merek Solstice Pro:",
      "  kepala kapsul krom, gagang heksagonal, 3 sirip krom,",
      "  halo neon mengambang, garis neon di gagang.",
      "  Tinggi 0,92 stud (dasar 0,85). Port tetap di bawah.",
      "  Denyut glow + partikel diatur kode/config, tidak digambar.",
    ],
    glowParts: [
      { id: "G01", mesh: "SM_Mic_Dynamic_T5_Glow", part: "halo + cincin bawah" },
      { id: "G02", mesh: "SM_Mic_Dynamic_T5_Glow2", part: "garis gagang" },
    ],
  });
}

function ampTierSheet() {
  return tierSheet({
    name: "SM_Amp_Basic — tier T1 vs T5 (style tile)",
    subtitle: "T1 memakai geometri dasar. T5 = gaya futuristik sci-fi (bentuk ikut berubah); posisi port tetap. Merek = contoh, final dipilih pemilik.",
    t1: ampBasic("T1"),
    t5: ampBasic("T5"),
    S: 112,
    silS: 40,
    notes: [
      "T1 · contoh merek Kettle Audio:",
      "  tolex Graphite pudar, grill Sand, faceplate Concrete.",
      "  1 pelindung sudut hilang, 1 kenop beda warna,",
      "  lakban di tepi kiri atas, cat terkelupas di sisi kanan.",
      "T5 · sci-fi · contoh merek Solstice Pro:",
      "  speaker bulat + cincin neon, dek kontrol miring krom,",
      "  tombol kotak, pegangan bersudut, spoiler belakang,",
      "  bantalan melayang, X neon di sisi. Port di posisi sama.",
    ],
    glowParts: [
      { id: "G01", mesh: "SM_Amp_Basic_T5_Glow", part: "cincin speaker, tombol, cakram" },
      { id: "G02", mesh: "SM_Amp_Basic_T5_Glow2", part: "tepi depan, X sisi, pegangan" },
    ],
  });
}

function glowPaletteSheet() {
  const W = 1920, H = 300;
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><rect width="${W}" height="${H}" fill="#1B1A24"/>`;
  s += `<text x="24" y="44" font-size="26" font-weight="700" fill="#F3E7D1" ${FONT}>Palet glow — mesh _Glow (Neon)</text>`;
  s += `<text x="24" y="72" font-size="13" fill="#BDB8B1" ${FONT}>Terpisah dari T_Palette_512. Warna diset pada MeshPart (material Neon), bukan tekstur. Warna port konektor wajib memakai hue lain (lihat catatan).</text>`;
  GLOW.forEach((g, i) => {
    const x = 24 + i * 300;
    s += `<rect x="${x}" y="100" width="120" height="120" rx="12" fill="${g.hex}" stroke="${g.hex}" stroke-width="10" stroke-opacity="0.35"/>`;
    s += `<text x="${x + 136}" y="130" font-size="16" font-weight="700" fill="#F3E7D1" ${FONT}>${g.id} ${g.name}</text>`;
    s += `<text x="${x + 136}" y="152" font-size="13" fill="#F3E7D1" ${FONT}>${g.hex}</text>`;
    s += `<text x="${x + 136}" y="174" font-size="11" fill="#BDB8B1" ${FONT}>${esc(g.use)}</text>`;
  });
  s += `<text x="24" y="270" font-size="13" fill="#F3E7D1" ${FONT}>Usulan untuk warna port: pakai hue di luar krem/cyan/violet/pink (mis. kuning, hijau, biru tua, merah, putih) + bentuk berbeda. Warna port belum ada di kode, perlu dicek saat ditetapkan.</text>`;
  return s + `</svg>`;
}

// ---------------------------------------------------------------- power strip (final, geometri dasar)
function powerStrip4() {
  const L = 0.8, Wd = 0.18, H = 0.17;
  const p = [
    box("Badan", C.P04, [-L, 0.02, -Wd], [L, H, Wd]),
    // kaki karet
    ...[-0.65, 0.65].flatMap((x) => [-0.12, 0.12].map((z) => box("Kaki karet", C.P01, [x - 0.05, 0, z - 0.04], [x + 0.05, 0.02, z + 0.04]))),
    // ujung badan gelap (tutup)
    box("Tutup ujung", C.P01, [-L - 0.03, 0.02, -Wd - 0.005], [-L, H + 0.005, Wd + 0.005]),
    box("Tutup ujung", C.P01, [L, 0.02, -Wd - 0.005], [L + 0.03, H + 0.005, Wd + 0.005]),
    // saklar + lampu
    box("Saklar", C.P09, [0.58, H, -0.07], [0.72, H + 0.035, 0.07]),
    cyl("Lampu saklar", C.P10, { base: [0.5, H, 0], len: 0.015, r0: 0.02, seg: 6 }),
    // kabel keluar dari ujung kanan + pelindung kabel
    cyl("Pelindung kabel", C.P01, { axis: "x", base: [L + 0.03, 0.095, 0], len: 0.08, r0: 0.05, r1: 0.035, seg: 6 }),
    cyl("Kabel (potongan)", C.P00, { axis: "x", base: [L + 0.11, 0.095, 0], len: 0.22, r0: 0.025, seg: 6 }),
  ];
  // 4 soket: pelat sedikit timbul di atas badan
  for (const x of POWER_SOCKETS_X) p.push(box("Pelat soket", C.P01, [x - 0.12, H, -0.12], [x + 0.12, H + 0.012, 0.12]));
  return p;
}
const POWER_SOCKETS_X = [-0.54, -0.22, 0.1, 0.42];
const POWER_PORTS = POWER_SOCKETS_X.map((x, i) => ({ id: `s${i + 1}`, connector: "POWER", signal: "POWER", p: [x, 0.182, 0], n: [0, 1, 0], showEdge: false }));

function micStandSheet() {
  return sheet({
    name: "SM_MicStand — lembar orthografik",
    subtitle: "Kelas sedang · target 400–1.200 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 78 px, grid 0,5 stud",
    prims: micStand(),
    ports: [],
    S: 78,
    gridStep: 0.5,
    scaleS: 48,
    scaleItems: [
      { label: "avatar", prims: avatar() },
      { label: "stand + mic", prims: [...micStand(), ...translate(micDynamic(), [0, MIC_ON_STAND_Y, 0])] },
    ],
    notes: [
      "Tripod 3 kaki (balok miring) + hub, tabung bawah + atas.",
      "Kunci tinggi (clutch) di sambungan tabung.",
      "Klip mic di puncak: alas mic di 3,66 stud,",
      "  kepala mic ±4,4 stud = setinggi mulut avatar.",
      "Jejak tripod Ø ±1,7 stud. Tanpa port.",
      "Tier: T1 tabung kusam/lakban; T5 sci-fi = kaki bersudut",
      "  + cincin neon di hub (dibuat di lembar tier).",
      "Perkiraan: ±250 segitiga.",
    ],
    swatches: [
      { id: "P00", part: "kaki, hub, clutch, klip" },
      { id: "P02", part: "tabung bawah" },
      { id: "P03", part: "tabung atas" },
    ],
  });
}

function powerStripSheet() {
  return sheet({
    name: "SM_PowerStrip_4 — lembar orthografik",
    subtitle: "Kelas sedang · target 400–1.200 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 140 px, grid 0,25 stud",
    prims: powerStrip4(),
    ports: POWER_PORTS,
    S: 140,
    gridStep: 0.25,
    scaleS: 48,
    scaleItems: [
      { label: "avatar", prims: avatar() },
      { label: "power strip", prims: powerStrip4() },
    ],
    notes: [
      "Panjang dan pipih: badan 1,60 × 0,17 × 0,36 stud.",
      "Badan krem terang = kontras dengan amp yang gelap",
      "  (uji siluet & warna, ART.md §6).",
      "4 soket di atas (PORT_s1–s4), saklar merah + lampu.",
      "Kabel keluar dari ujung kanan (potongan saja;",
      "  kabel sebenarnya digambar kode).",
      "Perkiraan: ±300 segitiga.",
      "Port = titik + label saja. Bentuk/warna port dibuat kode (ART.md §4).",
    ],
    swatches: [
      { id: "P04", part: "badan" },
      { id: "P01", part: "pelat soket, tutup ujung, kaki" },
      { id: "P09", part: "saklar" },
      { id: "P10", part: "lampu saklar" },
      { id: "P00", part: "kabel" },
    ],
  });
}

// ---------------------------------------------------------------- prisma dari garis luar 2D (boleh non-cembung)
// outline: titik (x, y) di bidang depan, z0..z1 = tebal. Normal tiap sisi dihitung dari arah lilitan,
// bukan dari titik pusat. Untuk urutan gambar, hanya muka depan/belakang yang dipakai sebagai bidang pemisah.
function prism(part, color, outline, z0, z1) {
  let pts = outline;
  const area = pts.reduce((s, [x, y], i) => { const [x2, y2] = pts[(i + 1) % pts.length]; return s + x * y2 - x2 * y; }, 0);
  if (area < 0) pts = pts.slice().reverse(); // pastikan berlawanan jarum jam (dilihat dari +Z)
  const F = pts.map(([x, y]) => [x, y, z1]);
  const B = pts.map(([x, y]) => [x, y, z0]);
  const front = { pts: F, n: [0, 0, 1] };
  const back = { pts: B.slice().reverse(), n: [0, 0, -1] };
  const faces = [front, back];
  for (let i = 0; i < pts.length; i++) {
    const j = (i + 1) % pts.length;
    const [ax, ay] = pts[i], [bx, by] = pts[j];
    faces.push({ pts: [B[i], B[j], F[j], F[i]], n: norm([by - ay, -(bx - ax), 0]) });
  }
  const c = avg([...F, ...B]);
  return { part, color, faces, c, sepFaces: [front, back] };
}

// ---------------------------------------------------------------- gitar (D8: 3 arketipe, headstock orisinal)
// Berdiri tegak, leher ke atas, muka depan +Z. Pivot tengah bawah. Ukuran relatif avatar (±2,9 stud).
// PORT_out sama untuk semua arketipe: ujung bawah badan (seperti end-pin jack), menghadap bawah.
const GUITAR_PORTS = [{ id: "out", connector: "TS_QUARTER", signal: "INSTRUMENT", p: [0.05, 0, 0], n: [0, -1, 0] }];

function guitarNeck(headOutline, tuners, z = 0.065) {
  const p = [
    prism("Leher", C.P06, [[-0.085, 0.85], [0.085, 0.85], [0.07, 2.34], [-0.07, 2.34]], -0.02, z),
    prism("Fretboard", C.P07, [[-0.08, 0.98], [0.08, 0.98], [0.066, 2.32], [-0.066, 2.32]], z, z + 0.02),
    prism("Nut", C.P15, [[-0.07, 2.31], [0.07, 2.31], [0.07, 2.34], [-0.07, 2.34]], z, z + 0.03),
    prism("Headstock", C.P06, headOutline, -0.02, 0.04),
  ];
  for (const [x, y] of tuners) p.push(cyl("Tuner", C.P03, { axis: "z", base: [x, y, 0.04], len: 0.03, r0: 0.022, seg: 6 }));
  return p;
}

function guitarS() {
  const body = [[-0.1, 0], [0.2, 0], [0.36, 0.06], [0.48, 0.18], [0.53, 0.36], [0.5, 0.55], [0.42, 0.68], [0.41, 0.8],
    [0.47, 0.98], [0.46, 1.16], [0.38, 1.21], [0.3, 1.1], [0.24, 0.96], [0.12, 0.92], [-0.12, 0.92], [-0.22, 0.98],
    [-0.3, 1.18], [-0.38, 1.29], [-0.48, 1.24], [-0.49, 1.02], [-0.44, 0.82], [-0.46, 0.66], [-0.53, 0.5], [-0.52, 0.28], [-0.44, 0.12], [-0.28, 0.03]];
  const guard = [[-0.3, 0.18], [0.1, 0.1], [0.38, 0.3], [0.36, 0.6], [0.22, 0.86], [0.1, 0.9], [-0.1, 0.9], [-0.3, 0.8], [-0.38, 0.5]];
  // headstock "bilah" asimetris dengan takik: orisinal, tuner 6 segaris
  const head = [[-0.07, 2.33], [0.07, 2.33], [0.1, 2.44], [0.06, 2.6], [0.13, 2.76], [0.05, 2.88], [-0.07, 2.87], [-0.12, 2.7], [-0.11, 2.48]];
  const p = [
    prism("Badan", C.P11, body, -0.07, 0.07),
    prism("Pickguard", C.P04, guard, 0.07, 0.08),
    ...[0.75, 0.6, 0.43].map((y) => box("Pickup single", C.P15, [-0.11, y - 0.03, 0.08], [0.11, y + 0.03, 0.1])),
    box("Bridge", C.P03, [-0.14, 0.24, 0.08], [0.14, 0.32, 0.1]),
    ...[[0.2, 0.4], [0.26, 0.29], [0.3, 0.18]].map(([x, y]) => cyl("Kenop", C.P15, { axis: "z", base: [x, y, 0.08], len: 0.03, r0: 0.035, seg: 8 })),
    ...guitarNeck(head, [0, 1, 2, 3, 4, 5].map((i) => [-0.06 + i * 0.012, 2.42 + i * 0.075])),
  ];
  return p;
}

function guitarT() {
  const body = [[-0.1, 0], [0.2, 0], [0.4, 0.07], [0.5, 0.25], [0.5, 0.5], [0.44, 0.66], [0.4, 0.74], [0.42, 0.85],
    [0.34, 0.91], [0.2, 0.86], [0.11, 0.88], [0.11, 1.05], [-0.12, 1.08], [-0.35, 1.12], [-0.47, 1.02], [-0.5, 0.82],
    [-0.45, 0.68], [-0.5, 0.5], [-0.49, 0.25], [-0.38, 0.07]];
  const guard = [[-0.42, 0.7], [-0.1, 0.6], [0.08, 0.62], [0.09, 0.86], [-0.1, 1.02], [-0.33, 1.07], [-0.45, 0.98]];
  // headstock "dayung segi enam" 3+3: orisinal
  const head = [[-0.07, 2.3], [0.07, 2.3], [0.13, 2.42], [0.13, 2.7], [0.06, 2.82], [-0.06, 2.82], [-0.13, 2.7], [-0.13, 2.42]];
  const tuners = [2.45, 2.58, 2.71].flatMap((y) => [[-0.085, y], [0.085, y]]);
  return [
    prism("Badan", C.P09, body, -0.065, 0.065),
    prism("Pickguard", C.P15, guard, 0.065, 0.075),
    box("Pickup leher", C.P03, [-0.1, 0.82, 0.075], [0.1, 0.88, 0.095]),
    box("Pickup bridge", C.P00, [-0.11, 0.34, 0.065], [0.11, 0.41, 0.09]),
    box("Bridge", C.P03, [-0.15, 0.2, 0.065], [0.15, 0.28, 0.085]),
    ...[[0.26, 0.42], [0.33, 0.52]].map(([x, y]) => cyl("Kenop", C.P03, { axis: "z", base: [x, y, 0.065], len: 0.03, r0: 0.035, seg: 8 })),
    ...guitarNeck(head, tuners, 0.06),
  ];
}

function guitarLP() {
  const body = [[-0.1, 0], [0.2, 0], [0.42, 0.08], [0.55, 0.28], [0.55, 0.5], [0.47, 0.64], [0.45, 0.72], [0.5, 0.85],
    [0.45, 0.98], [0.36, 1.0], [0.26, 0.92], [0.12, 0.88], [0.12, 1.0], [-0.12, 1.04], [-0.3, 1.12], [-0.47, 1.05],
    [-0.52, 0.86], [-0.47, 0.68], [-0.55, 0.5], [-0.54, 0.28], [-0.42, 0.08]];
  const top = body.map(([x, y]) => [x * 0.9, 0.55 + (y - 0.55) * 0.9]);
  // headstock "perisai" meruncing ke atas: orisinal, bukan bentuk "open book"
  const head = [[-0.08, 2.3], [0.08, 2.3], [0.14, 2.45], [0.13, 2.68], [0, 2.84], [-0.13, 2.68], [-0.14, 2.45]];
  const tuners = [2.42, 2.53, 2.64].flatMap((y) => [[-0.085, y], [0.085, y]]);
  return [
    prism("Badan", C.P07, body, -0.085, 0.085),
    prism("Top melengkung", C.P06, top, 0.085, 0.11),
    ...[0.77, 0.5].map((y) => box("Pickup humbucker", C.P00, [-0.14, y - 0.05, 0.11], [0.14, y + 0.05, 0.135])),
    box("Bridge", C.P03, [-0.15, 0.32, 0.11], [0.15, 0.36, 0.135]),
    box("Tailpiece", C.P03, [-0.15, 0.21, 0.11], [0.15, 0.25, 0.135]),
    ...[[0.24, 0.34], [0.37, 0.41], [0.27, 0.2], [0.4, 0.27]].map(([x, y]) => cyl("Kenop", C.P15, { axis: "z", base: [x, y, 0.11], len: 0.035, r0: 0.035, seg: 8 })),
    cyl("Saklar pickup", C.P15, { axis: "z", base: [-0.33, 0.95, 0.11], len: 0.04, r0: 0.02, seg: 6 }),
    ...guitarNeck(head, tuners, 0.11),
  ];
}

function guitarSheet(key, title, model, notes, swatches) {
  return sheet({
    name: `SM_Guitar_${key} — lembar orthografik`,
    subtitle: `${title} · kelas sedang · target 400–1.200 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 112 px, grid 0,25 stud`,
    prims: model,
    ports: GUITAR_PORTS,
    S: 112,
    gridStep: 0.25,
    scaleS: 48,
    scaleItems: [
      { label: "avatar", prims: avatar() },
      { label: "gitar", prims: model },
    ],
    notes,
    swatches,
  });
}
const GUITAR_COMMON = [
  "Senar tidak dimodelkan (terlalu tipis untuk low-poly).",
  "PORT_out di ujung bawah badan, sama untuk 3 arketipe.",
  "Headstock desain sendiri (D8). Tanpa logo/teks.",
];
function guitarSheets() {
  return [
    ["SStyle", guitarSheet("SStyle", "S-style (double-cut)", guitarS(), [
      "Double-cut, tanduk bass lebih panjang dari tanduk treble.",
      "Headstock bilah asimetris dengan takik, 6 tuner segaris.",
      "3 pickup single, pickguard krem, 3 kenop.",
      "Tinggi 2,88 stud · lebar 1,06 · tebal 0,14 (+ leher).",
      ...GUITAR_COMMON,
    ], [{ id: "P11", part: "badan" }, { id: "P04", part: "pickguard" }, { id: "P06", part: "leher, headstock" }, { id: "P07", part: "fretboard" }, { id: "P15", part: "pickup, kenop, nut" }, { id: "P03", part: "bridge, tuner" }])],
    ["TStyle", guitarSheet("TStyle", "T-style (single-cut ramping)", guitarT(), [
      "Single-cut ramping, bahu bass datar.",
      "Headstock dayung segi enam, tuner 3+3.",
      "Pickup leher krom + pickup bridge hitam, 2 kenop.",
      "Tinggi 2,82 stud · lebar 1,00 · tebal 0,13 (+ leher).",
      ...GUITAR_COMMON,
    ], [{ id: "P09", part: "badan" }, { id: "P15", part: "pickguard, nut" }, { id: "P06", part: "leher, headstock" }, { id: "P07", part: "fretboard" }, { id: "P03", part: "pickup leher, bridge, kenop, tuner" }, { id: "P00", part: "pickup bridge" }])],
    ["LPStyle", guitarSheet("LPStyle", "LP-style (single-cut tebal)", guitarLP(), [
      "Single-cut tebal, top melengkung (lapisan kedua).",
      "Headstock perisai meruncing, tuner 3+3 (bukan 'open book').",
      "2 humbucker, bridge + tailpiece, 4 kenop, saklar.",
      "Tinggi 2,84 stud · lebar 1,10 · tebal 0,2 (+ leher).",
      ...GUITAR_COMMON,
    ], [{ id: "P07", part: "badan" }, { id: "P06", part: "top, leher, headstock" }, { id: "P00", part: "humbucker" }, { id: "P03", part: "bridge, tailpiece, tuner" }, { id: "P15", part: "kenop, saklar, nut" }])],
  ];
}

// ---------------------------------------------------------------- mixer 4 channel
// Prisma dari profil samping (z, y) yang direntangkan sepanjang X.
function prismX(part, color, profile, x0, x1) {
  const p = prism(part, color, profile, x0, x1); // dibuat di bidang XY lalu sumbu X<->Z ditukar
  const sw = (v) => [v[2], v[1], v[0]];
  const faces = p.faces.map((f) => ({ pts: f.pts.map(sw), n: sw(f.n) }));
  const sep = [faces[0], faces[1]];
  return { part, color, faces, c: sw(p.c), sepFaces: sep };
}

// Badan meja miring: depan rendah (0,12), belakang tinggi (0,36). Port semua di panel belakang.
const MIXER = { W: 0.75, front: 0.55, back: -0.55, yF: 0.12, yB: 0.36 };
const MIXER_SLOPE = (() => {
  const d = norm([0, MIXER.yB - MIXER.yF, MIXER.back - MIXER.front]); // dari depan ke belakang, naik
  const n = norm(cross([1, 0, 0], d)); // normal permukaan miring (ke atas-depan)
  return { d, n: n[1] < 0 ? mul(n, -1) : n };
})();
// Titik di permukaan miring: x, s = jarak dari tepi depan sepanjang kemiringan, h = tinggi di atas permukaan.
const onSlope = (x, s, h = 0) => add(add([x, MIXER.yF, MIXER.front], mul(MIXER_SLOPE.d, s)), mul(MIXER_SLOPE.n, h));

function mixer4() {
  const { W, front, back, yF, yB } = MIXER;
  const { d, n } = MIXER_SLOPE;
  const L = Math.hypot(yB - yF, front - back);
  const p = [
    prismX("Badan miring", C.P01, [[back, 0.03], [front, 0.03], [front, yF], [back + 0.06, yB], [back, yB]], -W, W),
    prismX("Pipi kayu", C.P07, [[back - 0.01, 0.02], [front + 0.01, 0.02], [front + 0.01, yF + 0.02], [back + 0.05, yB + 0.03], [back - 0.01, yB + 0.03]], -W - 0.04, -W),
    prismX("Pipi kayu", C.P07, [[back - 0.01, 0.02], [front + 0.01, 0.02], [front + 0.01, yF + 0.02], [back + 0.05, yB + 0.03], [back - 0.01, yB + 0.03]], W, W + 0.04),
    slab("Panel atas", C.P11, onSlope(-W + 0.02, L / 2, 0.004), onSlope(W - 0.02, L / 2, 0.004), L - 0.08, 0.008, n),
    slab("Panel master", C.P04, onSlope(0.38, L / 2, 0.011), onSlope(0.7, L / 2, 0.011), L - 0.12, 0.006, n),
    box("Pelat port belakang", C.P00, [-0.7, 0.06, back - 0.012], [0.7, 0.3, back]),
    ...[-0.62, 0.62].flatMap((x) => [-0.42, 0.42].map((z) => box("Kaki", C.P00, [x - 0.06, 0, z - 0.05], [x + 0.06, 0.03, z + 0.05]))),
  ];
  const strip = (x, master = false) => {
    const h0 = master ? 0.014 : 0.008;
    p.push(slab("Jalur fader", C.P00, onSlope(x, 0.1, h0 + 0.003), onSlope(x, 0.48, h0 + 0.003), 0.035, 0.006, n));
    p.push(beam("Tutup fader", C.P15, onSlope(x, master ? 0.36 : 0.26, h0 + 0.006), onSlope(x, master ? 0.36 : 0.26, h0 + 0.064), 0.07));
    if (!master)
      for (const s of [0.6, 0.73, 0.86]) {
        p.push(beam("Kenop", C.P00, onSlope(x, s, h0), onSlope(x, s, h0 + 0.048), 0.065));
        p.push(beam("Penunjuk kenop", C.P08, onSlope(x, s, h0 + 0.048), onSlope(x, s, h0 + 0.054), 0.02));
      }
  };
  [-0.6, -0.36, -0.12, 0.12].forEach((x) => strip(x));
  [0.46, 0.6].forEach((x) => strip(x, true));
  // meter level di panel master
  p.push(slab("Meter", C.P00, onSlope(0.46, 0.8, 0.017), onSlope(0.62, 0.8, 0.017), 0.14, 0.006, n));
  p.push(slab("Meter (nyala)", C.P10, onSlope(0.48, 0.78, 0.022), onSlope(0.56, 0.78, 0.022), 0.05, 0.004, n));
  p.push(slab("Meter (puncak)", C.P09, onSlope(0.56, 0.78, 0.022), onSlope(0.6, 0.78, 0.022), 0.05, 0.004, n));
  return p;
}
const MIXER_PORTS = [
  ["in1", "XLR", "MIC", -0.55], ["in2", "XLR", "MIC", -0.33], ["in3", "TRS_QUARTER", "LINE", -0.1],
  ["in4", "TRS_QUARTER", "LINE", 0.1], ["main_out", "TRS_QUARTER", "LINE", 0.35], ["power", "POWER", "POWER", 0.6],
].map(([id, connector, signal, x]) => ({ id, connector, signal, p: [x, id === "power" ? 0.13 : 0.2, MIXER.back - 0.012], n: [0, 0, -1], showEdge: false }));

function mixerSheet() {
  return sheet({
    name: "SM_Mixer_4ch — lembar orthografik",
    subtitle: "Kelas besar · target 800–2.000 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 130 px, grid 0,25 stud",
    prims: mixer4(),
    ports: MIXER_PORTS,
    S: 130,
    gridStep: 0.25,
    scaleS: 48,
    scaleItems: [
      { label: "avatar", prims: avatar() },
      { label: "mixer", prims: mixer4() },
    ],
    notes: [
      "Badan meja miring (depan 0,12 → belakang 0,36 stud)",
      "  + pipi kayu di kiri-kanan: ciri siluet 'mixer'.",
      "4 channel: jalur fader + 3 kenop; master: 2 fader + meter.",
      "Badan 1,58 × 0,39 × 1,12 stud (termasuk pipi & kaki).",
      "Semua port di pelat belakang (datar):",
      "  in1–in2 XLR, in3–in4 TRS, main_out TRS, power.",
      "Diletakkan di meja; tinggi meja diatur di lembar ruangan.",
      "Perkiraan: ±900 segitiga.",
    ],
    swatches: [
      { id: "P01", part: "badan" },
      { id: "P11", part: "panel atas" },
      { id: "P04", part: "panel master" },
      { id: "P07", part: "pipi kayu" },
      { id: "P00", part: "jalur fader, kenop, pelat port, kaki" },
      { id: "P15", part: "tutup fader" },
      { id: "P08", part: "penunjuk kenop" },
      { id: "P10", part: "meter (P09 untuk puncak)" },
    ],
  });
}

// ================================================================ sisa aset: kepala colokan, ruangan, tier, siluet
// Sel dengan skala otomatis (muat ke kotak).
function fitCell(prims, view, x, y, w, h, { title, dark = false, gridStep = 0, pad = 40, dimsOn = false, sub = "" } = {}) {
  const cam = camera(view);
  const b = bounds(prims, cam);
  const padL = dimsOn ? 46 : pad / 2, padR = pad / 2;
  const S = Math.min((w - padL - padR) / (b.x1 - b.x0), (h - 60 - (dimsOn ? 40 : 0) - (sub ? 14 : 0)) / (b.y1 - b.y0));
  const ox = x + padL + (w - padL - padR - (b.x1 - b.x0) * S) / 2 - b.x0 * S;
  const oy = y + 34 + (h - 34 - (dimsOn ? 40 : 10) - (b.y1 - b.y0) * S) / 2 - b.y0 * S;
  const place = { S, ox, oy };
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="${dark ? "#1B1A24" : "#FFFFFF"}" stroke="#DDD6CC"/>`;
  if (gridStep && !cam.persp) s += `<svg x="${x}" y="${y}" width="${w}" height="${h}" overflow="hidden"><g transform="translate(${-x} ${-y})">${grid(x, y + 30, w, h - 30, place, gridStep)}</g></svg>`;
  s += `<text x="${x + 14}" y="${y + 22}" font-size="13" font-weight="700" fill="${dark ? "#F3E7D1" : INK}" ${FONT}>${esc(title)}</text>`;
  if (sub) s += `<text x="${x + 14}" y="${y + 38}" font-size="11" fill="${dark ? "#BDB8B1" : MUTED}" ${FONT}>${esc(sub)}</text>`;
  s += drawModel(prims, cam, place);
  if (dimsOn && !cam.persp) {
    const sx0 = ox + b.x0 * S, sx1 = ox + b.x1 * S, sy0 = oy + b.y0 * S, sy1 = oy + b.y1 * S;
    s += dimH(sx0, sx1, sy1 + 14, studLabel(b.x1 - b.x0)) + dimV(sx0 - 16, sy0, sy1, studLabel(b.y1 - b.y0));
  }
  return s;
}
const svgWrap = (w, h, inner) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${inner}</svg>`;
function titlePart(name, subtitle, W = 1920) {
  return part(name, "Judul", 0, 0, W, 86,
    `<text x="24" y="44" font-size="26" font-weight="700" fill="${INK}" ${FONT}>${esc(name)}</text>` +
    `<text x="24" y="72" font-size="13" fill="${MUTED}" ${FONT}>${esc(subtitle)}</text>`);
}
function textCell(name, cellName, x, y, w, h, title, lines) {
  let s = `<rect x="0" y="0" width="${w}" height="${h}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${esc(title)}</text>`;
  lines.forEach((l, i) => (s += `<text x="14" y="${46 + i * 18}" font-size="12" fill="${INK}" ${FONT}>${esc(l)}</text>`));
  return part(name, cellName, x, y, w, h, s);
}

// ---------------------------------------------------------------- kepala colokan
// Sumbu colokan = Y. Ujung masuk ke port di y = 0 (pivot, ART.md §5), kabel keluar ke atas.
// Pita warna = mesh terpisah `_Band`, warnanya diset kode = warna konektor (ART.md §4), bukan palet.
const band = (conn, y, r, seg = 10) => wrap(cyl("Pita warna (_Band)", CONNECTOR[conn].hex, { base: [0, y, 0], len: 0.03, r0: r, seg }));
const tail = (y) => [
  cyl("Pelindung kabel", C.P00, { base: [0, y, 0], len: 0.12, r0: 0.05, r1: 0.03, seg: 8 }),
  cyl("Kabel", C.P00, { base: [0, y + 0.12, 0], len: 0.14, r0: 0.024, seg: 6 }),
];
function plugXLR() {
  return [
    ...[[-0.025, -0.014], [0.025, -0.014], [0, 0.028]].map(([x, z]) => cyl("Pin", C.P03, { base: [x, 0, z], len: 0.04, r0: 0.008, seg: 6 })),
    cyl("Ujung logam", C.P03, { base: [0, 0.04, 0], len: 0.07, r0: 0.072, seg: 10 }),
    cyl("Badan", C.P01, { base: [0, 0.11, 0], len: 0.24, r0: 0.078, r1: 0.07, seg: 10 }),
    band("XLR", 0.26, 0.076),
    ...tail(0.35),
  ];
}
function plugJack(conn, rings) {
  return [
    cyl("Ujung", C.P03, { base: [0, 0, 0], len: 0.025, r0: 0.01, r1: 0.022, seg: 8 }),
    cyl("Batang", C.P03, { base: [0, 0.025, 0], len: 0.14, r0: 0.022, seg: 8 }),
    ...rings.map((y) => wrap(cyl("Cincin isolator", C.P00, { base: [0, y, 0], len: 0.01, r0: 0.0235, seg: 8 }))),
    cyl("Badan", C.P01, { base: [0, 0.165, 0], len: 0.22, r0: 0.056, r1: 0.05, seg: 10 }),
    band(conn, 0.33, 0.054),
    ...tail(0.385),
  ];
}
function plugPower() {
  return [
    ...[-0.05, 0.05].map((x) => cyl("Pin", C.P03, { base: [x, 0, 0], len: 0.08, r0: 0.016, seg: 6 })),
    box("Badan", C.P15, [-0.095, 0.08, -0.055], [0.095, 0.3, 0.055]),
    wrap(box("Pita warna (_Band)", CONNECTOR.POWER.hex, [-0.098, 0.24, -0.058], [0.098, 0.27, 0.058])),
    ...tail(0.3),
  ];
}
const PLUGS = [
  ["SM_Plug_XLR", "XLR", plugXLR(), "port XLR (in mixer, out mic)"],
  ["SM_Plug_TS", "TS_QUARTER", plugJack("TS_QUARTER", [0.05]), "1 cincin · port TS (gitar, amp)"],
  ["SM_Plug_TRS", "TRS_QUARTER", plugJack("TRS_QUARTER", [0.05, 0.085]), "2 cincin · port TRS (line)"],
  ["SM_Plug_Power", "POWER", plugPower(), "2 pin bulat · soket power"],
];
function plugsSheet() {
  const N = "Kepala colokan — SM_Plug_XLR / TS / TRS / Power";
  titlePart(N, "Kelas kecil · target 200–800 segitiga · pivot = ujung masuk (y = 0, ART.md §5) · pita warna = mesh _Band diwarnai kode sesuai konektor");
  const views = [["front", "DEPAN"], ["back", "BELAKANG"], ["left", "KIRI"], ["right", "KANAN"], ["top", "ATAS"], ["bottom", "BAWAH (ujung masuk)"], ["q34", "3/4"]];
  const cw = 258, ch = 230, g = 10;
  PLUGS.forEach(([mesh, conn, prims, note], r) => {
    const y = 96 + r * (ch + g);
    views.forEach(([v, t], c) => {
      const x = 24 + c * (cw + g);
      part(N, `${mesh} · ${t}`, x, y, cw, ch, fitCell(prims, v, 0, 0, cw, ch, { title: `${mesh.replace("SM_Plug_", "")} · ${t}`, gridStep: 0.05, dimsOn: v !== "q34", sub: c === 0 ? note : "" }));
    });
  });
  return N;
}

// ---------------------------------------------------------------- ruangan Garage Booth (modular)
// Grid 4 stud. Dinding 4 × 9 × 0,4. Pintu 2 × 6 (avatar 5 stud). Lantai 4 × 4. Panel akustik 2 × 2.
function wallModule() {
  return [
    box("Dinding bata", C.P12, [-2, 0, -0.2], [2, 9, 0.2]),
    box("Plint", C.P13, [-2, 0, 0.2], [2, 0.4, 0.26]),
    box("Lis atas", C.P15, [-2, 8.7, 0.2], [2, 9, 0.25]),
  ];
}
function doorModule() {
  return [
    box("Dinding kiri", C.P12, [-2, 0, -0.2], [-1.2, 9, 0.2]),
    box("Dinding kanan", C.P12, [1.2, 0, -0.2], [2, 9, 0.2]),
    box("Dinding atas", C.P12, [-1.2, 6.2, -0.2], [1.2, 9, 0.2]),
    box("Kusen kiri", C.P15, [-1.2, 0, -0.22], [-1.0, 6.2, 0.28]),
    box("Kusen kanan", C.P15, [1.0, 0, -0.22], [1.2, 6.2, 0.28]),
    box("Kusen atas", C.P15, [-1.0, 6.0, -0.22], [1.0, 6.2, 0.28]),
    box("Daun pintu", C.P06, [-1.0, 0, -0.04], [1.0, 6.0, 0.04]),
    cyl("Gagang", C.P03, { axis: "z", base: [0.72, 3, 0.04], len: 0.12, r0: 0.06, seg: 6 }),
    box("Plint", C.P13, [-2, 0, 0.2], [-1.2, 0.4, 0.26]),
    box("Plint", C.P13, [1.2, 0, 0.2], [2, 0.4, 0.26]),
    box("Lis atas", C.P15, [-2, 8.7, 0.2], [2, 9, 0.25]),
  ];
}
function floorTile() {
  return [
    box("Lantai beton", C.P13, [-2, -0.2, -2], [2, 0, 2]),
    box("Nat", C.P02, [-2, 0, -0.03], [2, 0.006, 0.03]),
    box("Nat", C.P02, [-0.03, 0, -2], [0.03, 0.006, 2]),
  ];
}
function acousticPanel() {
  const p = [box("Panel busa", C.P14, [-1, 0, 0], [1, 2, 0.1])];
  for (const x of [-0.5, 0.5]) for (const y of [0.5, 1.5]) p.push(cyl("Piramida busa", C.P14, { axis: "z", base: [x, y, 0.1], len: 0.16, r0: 0.62, r1: 0.05, seg: 4, phase: 0.5 }));
  return p;
}
// Rakitan: 3 × 3 lantai (12 × 12), dinding belakang (pintu di tengah) dan dinding kiri (panel akustik).
function rotY90(prims) {
  // putar 90° di sekitar sumbu Y: (x, y, z) -> (z, y, -x)
  const r = (v) => [v[2], v[1], -v[0]];
  return prims.map((p) => ({ ...p, c: r(p.c), faces: p.faces.map((f) => ({ n: r(f.n), pts: f.pts.map(r) })), sepFaces: p.sepFaces ? p.sepFaces.map((f) => ({ n: r(f.n), pts: f.pts.map(r) })) : undefined }));
}
function garageBooth() {
  const p = [];
  for (const x of [-4, 0, 4]) for (const z of [-4, 0, 4]) p.push(...translate(floorTile(), [x, 0, z]));
  p.push(...translate(wallModule(), [-4, 0, -6.2]), ...translate(doorModule(), [0, 0, -6.2]), ...translate(wallModule(), [4, 0, -6.2]));
  for (const z of [-4, 0, 4]) p.push(...translate(rotY90(wallModule()), [-6.2, 0, z]));
  for (const z of [-3.5, 0, 3.5]) p.push(...translate(rotY90(acousticPanel()), [-5.94, 3.2, z]));
  // isi contoh untuk skala
  p.push(...translate(ampBasic(), [-3.5, 0, -4]));
  p.push(...translate([...micStand(), ...translate(micDynamic(), [0, MIC_ON_STAND_Y, 0])], [3.0, 0, -3.0]));
  p.push(...translate(powerStrip4(), [-3.8, 0, -1.5]));
  p.push(...translate(avatar(), [3.5, 0, 2]));
  return p;
}
function roomSheet() {
  const N = "Ruangan Garage Booth — modul + rakitan";
  titlePart(N, "Modul grid 4 stud · dinding 4 × 9 × 0,4 · pintu 2 × 6 (avatar ±5) · lantai 4 × 4 · panel akustik 2 × 2 · pivot modul: tengah bawah");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g), r1 = 96, r2 = r1 + ch + g, r3 = r2 + ch + g;
  const cells = [
    ["SM_Wall_Garage · depan", 0, r1, wallModule(), "front", true],
    ["SM_Door_Garage · depan", 1, r1, doorModule(), "front", true],
    ["SM_AcousticPanel · depan", 2, r1, acousticPanel(), "front", true],
    ["SM_AcousticPanel · samping", 3, r1, acousticPanel(), "right", true],
    ["SM_Floor_Garage · atas", 0, r2, floorTile(), "top", true],
    ["SM_Wall_Garage · 3/4", 1, r2, wallModule(), "q34", false],
    ["SM_Door_Garage · 3/4", 2, r2, doorModule(), "q34", false],
    ["SM_AcousticPanel · 3/4", 3, r2, acousticPanel(), "q34", false],
  ];
  for (const [t, c, y, prims, v, dimsOn] of cells) part(N, t, col(c), y, cw, ch, fitCell(prims, v, 0, 0, cw, ch, { title: t, gridStep: v === "q34" ? 0 : 0.5, dimsOn }));
  const room = garageBooth();
  part(N, "Rakitan 3/4", col(0), r3, cw * 2 + g, 560, fitCell(room, "q34", 0, 0, cw * 2 + g, 560, { title: "Rakitan Garage Booth · 3/4 (dinding depan & kanan disembunyikan)" }));
  part(N, "Denah atas", col(2), r3, cw, 560, fitCell(room, "top", 0, 0, cw, 560, { title: "Denah · atas (12 × 12 stud)", gridStep: 4, dimsOn: true }));
  textCell(N, "Catatan", col(3), r3, cw, 560, "CATATAN", [
    "Ruang M0: 12 × 12 stud (3 × 3 modul lantai).",
    "Dinding: bata (P12), plint beton (P13), lis atas (P15).",
    "Pintu: daun kayu (P06), kusen (P15), gagang (P03).",
    "Panel akustik: busa P14, 4 piramida low-poly.",
    "Tidak ada tekstur bata: warna polos dari palet.",
    "Dinding depan & kanan dibuat kode (bisa transparan",
    "  untuk kamera), modulnya sama.",
    "Isi contoh: amp, mic + stand, power strip, avatar.",
    "Tier ruangan (T1–T5) mengikuti tahap studio;",
    "  lembar ini = T1 Garage.",
    "Perkiraan: modul 12–60 segitiga, panel ±50.",
  ]);
  return N;
}

// ---------------------------------------------------------------- tier T1–T5 untuk semua alat
const recolor = (prims, map) => prims.map((p) => (map[p.color] ? { ...p, color: map[p.color] } : p));
const recolorParts = (prims, map) => prims.map((p) => (map[p.part] ? { ...p, color: map[p.part] } : p));
const without = (prims, name, n = Infinity) => { let k = 0; return prims.filter((p) => !(p.part === name && k++ < n)); };
const glowBeam = (name, g, p0, p1, t = 0.02) => glow(beam(name, g, p0, p1, t));
const outlineTrim = (outline, z, g, name, t = 0.018) =>
  outline.flatMap((a, i) => {
    const b = outline[(i + 1) % outline.length];
    if (a[0] > 0 && b[0] < 0 && a[1] > 0.85 && b[1] > 0.85) return [];
    return [glowBeam(name, g, [a[0], a[1], z], [b[0], b[1], z], t)];
  });
const asGlow = (prims, name, g) => prims.map((p) => (p.part === name ? glow({ ...p, color: g, part: p.part + " (_Glow)" }) : p));

const GUITAR_DEFS = {
  SStyle: { model: guitarS, body: () => guitarS()[0], zf: 0.08, fret: 0.085, color: C.P11 },
  TStyle: { model: guitarT, body: () => guitarT()[0], zf: 0.075, fret: 0.08, color: C.P09 },
  LPStyle: { model: guitarLP, body: () => guitarLP()[0], zf: 0.135, fret: 0.13, color: C.P07 },
};
function guitarOutline(key) { return guitarOutlinePts[key]; }
const guitarOutlinePts = {};
function guitarTier(key, t) {
  const D = GUITAR_DEFS[key];
  const base = D.model();
  const outline = guitarOutlinePts[key] || (guitarOutlinePts[key] = base[0].sepFaces[0].pts.map(([x, y]) => [x, y]));
  if (t === 1) return [...recolor(base, { [C.P11]: C.P13, [C.P09]: C.P12, [C.P07]: C.P05, [C.P06]: C.P05 }), box("Lakban", C.P13, [-0.3, 0.12, D.zf], [-0.12, 0.2, D.zf + 0.008])];
  if (t === 2) return base;
  const t3 = [...recolor(base, { [C.P15]: C.P03 }), glow(cyl("LED indikator (_Glow)", G.G00, { axis: "z", base: [-0.3, 0.75, D.zf], len: 0.012, r0: 0.018, seg: 6 }))];
  if (t === 3) return t3;
  if (t === 4) return [...t3, ...outlineTrim(outline, D.zf + 0.011, G.G01, "Trim LED badan (_Glow2)")];
  const dark = recolor(base, { [D.color]: C.P00, [C.P06]: C.P14, [C.P04]: C.P03, [C.P15]: C.P03 });
  const wing = (s) => prism("Sirip krom", C.P03, [[s * 0.44, 0.1], [s * 0.66, -0.04], [s * 0.52, 0.3]].map(([x, y]) => [x, y]), -0.05, 0.05);
  return [
    ...dark, wing(1), wing(-1),
    ...outlineTrim(outline, D.zf + 0.011, G.G02, "Garis neon badan (_Glow2)"),
    glowBeam("Inlay neon fretboard (_Glow)", G.G01, [0, 1.0, D.fret + 0.012], [0, 2.28, D.fret + 0.012], 0.025),
  ];
}
function micTier(t) {
  if (t === 1) return micDynamic("T1");
  if (t === 2) return micDynamic();
  if (t === 5) return micDynamic("T5");
  const t3 = [...recolorParts(micDynamic(), { "Cincin aksen": C.P03 }), glow(cyl("LED indikator (_Glow)", G.G00, { axis: "z", base: [0, 0.36, 0.115], len: 0.012, r0: 0.018, seg: 6 }))];
  if (t === 3) return t3;
  return [...t3, glow(cyl("Cincin LED (_Glow2)", G.G01, { base: [0, 0.47, 0], len: 0.02, r0: 0.136, seg: 8 }))];
}
function ampTier(t) {
  if (t === 1) return ampBasic("T1");
  if (t === 2) return ampBasic();
  if (t === 5) return ampBasic("T5");
  const D = 0.5;
  const t3 = [...asGlow(recolorParts(ampBasic(), { "Faceplate kontrol": C.P03 }), "Lampu indikator", G.G00)];
  if (t === 3) return t3;
  const z0 = D + 0.016, z1 = D + 0.03, th = 0.025;
  return [...t3,
    glow(box("Trim LED grill (_Glow2)", G.G01, [-0.9, 1.21, z0], [0.9, 1.21 + th, z1])),
    glow(box("Trim LED grill (_Glow2)", G.G01, [-0.9, 0.17 - th, z0], [0.9, 0.17, z1])),
    glow(box("Trim LED grill (_Glow2)", G.G01, [-0.9, 0.17, z0], [-0.9 + th, 1.21, z1])),
    glow(box("Trim LED grill (_Glow2)", G.G01, [0.9 - th, 0.17, z0], [0.9, 1.21, z1]))];
}
function standTier(t) {
  const base = micStand();
  if (t === 1) return [...recolor(base, { [C.P03]: C.P05, [C.P02]: C.P13 }), wrap(cyl("Lakban", C.P13, { base: [0, 1.4, 0], len: 0.1, r0: 0.062 }))];
  if (t === 2) return base;
  const t3 = [...recolorParts(base, { "Kunci tinggi (clutch)": C.P03 }), glow(cyl("LED indikator (_Glow)", G.G00, { axis: "z", base: [0, 2.665, 0.085], len: 0.012, r0: 0.015, seg: 6 }))];
  if (t === 3) return t3;
  if (t === 4) return [...t3, glow(cyl("Cincin LED hub (_Glow2)", G.G01, { base: [0, 0.62, 0], len: 0.02, r0: 0.09 }))];
  const legsNeon = [90, 210, 330].map((deg) => glowBeam("Garis neon kaki (_Glow2)", G.G02, [0.1 * Math.cos(rad(deg)), 0.58, 0.1 * Math.sin(rad(deg))], [0.8 * Math.cos(rad(deg)), 0.1, 0.8 * Math.sin(rad(deg))], 0.022));
  return [...recolorParts(base, { "Kaki tripod": C.P03, "Tabung atas": C.P00, "Tabung bawah": C.P03, "Kunci tinggi (clutch)": C.P03 }), ...legsNeon,
    glow(cyl("Cincin neon hub (_Glow)", G.G01, { base: [0, 0.62, 0], len: 0.02, r0: 0.1 })),
    glow(cyl("Cincin neon clutch (_Glow)", G.G01, { base: [0, 2.71, 0], len: 0.015, r0: 0.09 }))];
}
function powerTier(t) {
  const base = powerStrip4();
  if (t === 1) return [...without(recolor(base, { [C.P04]: C.P05 }), "Tutup ujung", 1), box("Lakban", C.P13, [-0.42, 0.17, -0.19], [-0.34, 0.18, 0.19])];
  if (t === 2) return base;
  const t3 = asGlow(recolorParts(base, { "Pelat soket": C.P03 }), "Lampu saklar", G.G00);
  if (t === 3) return t3;
  if (t === 4) return [...t3, glowBeam("Strip LED depan (_Glow2)", G.G01, [-0.78, 0.05, 0.195], [0.78, 0.05, 0.195])];
  const fin = (s) => prismX("Sirip ujung", C.P03, [[-0.2, 0], [0.2, 0], [0.12, 0.26], [-0.12, 0.26]], s > 0 ? 0.83 : -0.89, s > 0 ? 0.89 : -0.83);
  return [...asGlow(recolorParts(without(base, "Tutup ujung"), { Badan: C.P00, "Pelat soket": C.P03 }), "Lampu saklar", G.G01), fin(1), fin(-1),
    glowBeam("Garis neon atas (_Glow2)", G.G02, [-0.78, 0.18, 0.165], [0.78, 0.18, 0.165]),
    glowBeam("Garis neon atas (_Glow2)", G.G02, [-0.78, 0.18, -0.165], [0.78, 0.18, -0.165]),
    glowBeam("Strip neon depan (_Glow)", G.G01, [-0.78, 0.05, 0.195], [0.78, 0.05, 0.195])];
}
function mixerTier(t) {
  const base = mixer4();
  if (t === 1) return [...without(recolor(base, { [C.P11]: C.P13, [C.P07]: C.P05, [C.P01]: C.P02 }), "Tutup fader", 1), box("Lakban", C.P13, [-0.4, 0.06, 0.55], [-0.1, 0.12, 0.56])];
  if (t === 2) return base;
  const t3 = asGlow(recolorParts(base, { "Tutup fader": C.P03 }), "Meter (nyala)", G.G00);
  if (t === 3) return t3;
  if (t === 4) return [...t3, glowBeam("Strip LED depan (_Glow2)", G.G01, [-0.75, 0.06, 0.575], [0.75, 0.06, 0.575])];
  const W = MIXER.W + 0.04 + 0.014;
  const cheekNeon = [-1, 1].map((s) => glowBeam("Garis neon pipi (_Glow2)", G.G02, [s * W, MIXER.yF + 0.03, MIXER.front + 0.01], [s * W, MIXER.yB + 0.04, MIXER.back + 0.05], 0.022));
  return [...asGlow(asGlow(recolor(base, { [C.P01]: C.P00, [C.P11]: C.P14, [C.P07]: C.P03 }), "Tutup fader", G.G01), "Meter (nyala)", G.G03), ...cheekNeon,
    glowBeam("Strip neon depan (_Glow)", G.G01, [-0.75, 0.06, 0.575], [0.75, 0.06, 0.575])];
}
const TIER_DEVICES = [
  ["SM_Mic_Dynamic", micTier], ["SM_MicStand", standTier], ["SM_Amp_Basic", ampTier], ["SM_PowerStrip_4", powerTier],
  ["SM_Guitar_SStyle", (t) => guitarTier("SStyle", t)], ["SM_Guitar_TStyle", (t) => guitarTier("TStyle", t)],
  ["SM_Guitar_LPStyle", (t) => guitarTier("LPStyle", t)], ["SM_Mixer_4ch", mixerTier],
];
const TIER_INFO = [
  ["T1 GARAGE", "bekas: pudar, lakban, bagian hilang · tanpa efek"],
  ["T2 PRACTICE", "bersih = geometri dasar · tanpa efek"],
  ["T3 BAND ROOM", "aksen krom + LED indikator kecil (G00)"],
  ["T4 RECORDING", "trim LED badan (G01) + glow lembut"],
  ["T5 PRO", "sci-fi: bentuk berubah, neon penuh, partikel (kode)"],
];
// Daftar mesh glow per tier: satu mesh per warna, urut kemunculan (ART.md §5).
function glowMeshes(mesh, t, prims) {
  const cols = [];
  for (const p of prims) if (p.glow && !cols.includes(p.color)) cols.push(p.color);
  return cols.map((c, i) => `${mesh}_T${t}_Glow${i ? i + 1 : ""} = ${GLOW.find((g) => g.hex === c).id}`);
}
function tierSheets() {
  const names = [];
  for (const [mesh, fn] of TIER_DEVICES) {
    const N = `${mesh} — tier T1–T5`;
    titlePart(N, "Tampilan 3/4 per tier (ART.md §2.1, D8/D9). Port di posisi sama pada semua tier. Denyut glow, cahaya, partikel diatur kode/config.");
    const cw = 364, ch = 420, g = 12;
    for (let t = 1; t <= 5; t++) {
      const prims = fn(t);
      const x = 24 + (t - 1) * (cw + g);
      part(N, `T${t} · 3/4`, x, 96, cw, ch, fitCell(prims, "q34", 0, 0, cw, ch, { title: TIER_INFO[t - 1][0], sub: TIER_INFO[t - 1][1], dark: t >= 4 }));
      const lines = glowMeshes(mesh, t, prims);
      let s = `<rect x="0" y="0" width="${cw}" height="96" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="12" y="20" font-size="11" font-weight="700" fill="${INK}" ${FONT}>Mesh glow (Neon)</text>`;
      (lines.length ? lines : ["— tidak ada"]).forEach((l, i) => (s += `<text x="12" y="${38 + i * 16}" font-size="10.5" fill="${MUTED}" ${FONT}>${esc(l)}</text>`));
      part(N, `T${t} · glow`, x, 96 + ch + 8, cw, 96, s);
    }
    names.push(N);
  }
  return names;
}

// ---------------------------------------------------------------- siluet final (semua alat)
function silhouetteFinal() {
  const N = "Uji siluet — final (semua alat)";
  titlePart(N, "Hitam polos. Baris 1–2: ukuran HP (1 stud = 14 px), tampilan depan & 3/4. Baris 3: T5 dengan efek mati. Baris 4: diperbesar (1 stud = 40 px).");
  const items = [
    ["Mic + stand", [...micStand(), ...translate(micDynamic(), [0, MIC_ON_STAND_Y, 0])], [...standTier(5), ...translate(micTier(5), [0, MIC_ON_STAND_Y, 0])]],
    ["Gitar S", guitarS(), guitarTier("SStyle", 5)],
    ["Gitar T", guitarT(), guitarTier("TStyle", 5)],
    ["Gitar LP", guitarLP(), guitarTier("LPStyle", 5)],
    ["Amp", ampBasic(), ampTier(5)],
    ["Mixer", mixer4(), mixerTier(5)],
    ["Power strip", powerStrip4(), powerTier(5)],
  ];
  const rows = [
    ["Ukuran HP · depan", 14, "front", 1, 150],
    ["Ukuran HP · 3/4", 14, "q34", 1, 150],
    ["T5 efek mati · depan (ukuran HP)", 14, "front", 2, 150],
    ["Diperbesar · depan", 40, "front", 1, 300],
  ];
  let y = 96;
  for (const [title, S, view, idx, h] of rows) {
    const cam = camera(view);
    let r = `<rect width="1920" height="${h}" fill="#FFFFFF"/><text x="24" y="24" font-size="14" font-weight="700" fill="${INK}" ${FONT}>${esc(title)}</text>`;
    const base = h - 30;
    let cursor = 40;
    for (const it of items) {
      const prims = it[idx];
      const b = bounds(prims, cam);
      const ox = cursor - b.x0 * S;
      r += drawModel(prims, cam, { S, ox, oy: base - b.y1 * S }, { silhouette: true });
      const wpx = (b.x1 - b.x0) * S;
      r += `<text x="${f1(cursor + wpx / 2)}" y="${base + 18}" text-anchor="middle" font-size="11" fill="${MUTED}" ${FONT}>${esc(it[0])}</text>`;
      cursor += Math.max(wpx, 110) + 50;
    }
    part(N, title, 0, y, 1920, h, r);
    y += h + 10;
  }
  return N;
}

// ================================================================ aset M1 tambahan (ART.md §7.2, D11)
// Permukaan miring generik: titik di permukaan = x, s (jarak dari tepi depan sepanjang kemiringan), h (tinggi).
function slopeOf(M) {
  const d = norm([0, M.yB - M.yF, M.back - M.front]);
  let n = norm(cross([1, 0, 0], d));
  if (n[1] < 0) n = mul(n, -1);
  return { d, n, L: Math.hypot(M.yB - M.yF, M.front - M.back), on: (x, s, h = 0) => add(add([x, M.yF, M.front], mul(d, s)), mul(n, h)) };
}

// ---------------------------------------------------------------- mixer 2 channel (Garage Booth)
// Kotak kecil miring tanpa fader (beda siluet dari mixer 4ch): 2 channel kenop + master kenop besar + meter.
const MIXER2 = { W: 0.42, front: 0.36, back: -0.36, yF: 0.1, yB: 0.22 };
function mixer2() {
  const { W, front, back, yF, yB } = MIXER2;
  const S2 = slopeOf(MIXER2);
  const prof = [[back, 0.03], [front, 0.03], [front, yF], [back + 0.05, yB], [back, yB]];
  const bump = [[back - 0.01, 0.02], [front + 0.01, 0.02], [front + 0.01, yF + 0.015], [back + 0.04, yB + 0.02], [back - 0.01, yB + 0.02]];
  const p = [
    prismX("Badan miring", C.P01, prof, -W, W),
    prismX("Bumper karet", C.P00, bump, -W - 0.03, -W),
    prismX("Bumper karet", C.P00, bump, W, W + 0.03),
    slab("Panel atas", C.P04, S2.on(-W + 0.02, S2.L / 2, 0.004), S2.on(W - 0.02, S2.L / 2, 0.004), S2.L - 0.06, 0.008, S2.n),
    box("Pelat port belakang", C.P00, [-0.36, 0.05, back - 0.012], [0.36, 0.19, back]),
    ...[-0.32, 0.32].flatMap((x) => [-0.26, 0.26].map((z) => box("Kaki", C.P00, [x - 0.05, 0, z - 0.04], [x + 0.05, 0.03, z + 0.04]))),
  ];
  const knob = (x, s, w = 0.06, h = 0.045) => {
    p.push(beam("Kenop", C.P00, S2.on(x, s, 0.008), S2.on(x, s, 0.008 + h), w));
    p.push(beam("Penunjuk kenop", C.P08, S2.on(x, s, 0.008 + h), S2.on(x, s, 0.014 + h), 0.018));
  };
  for (const x of [-0.27, -0.08]) for (const s of [0.18, 0.36, 0.54]) knob(x, s);
  knob(0.2, 0.3, 0.11, 0.05);
  p.push(slab("Meter", C.P00, S2.on(0.13, 0.58, 0.012), S2.on(0.33, 0.58, 0.012), 0.08, 0.006, S2.n));
  p.push(slab("Meter (nyala)", C.P10, S2.on(0.15, 0.58, 0.016), S2.on(0.26, 0.58, 0.016), 0.03, 0.004, S2.n));
  p.push(slab("Meter (puncak)", C.P09, S2.on(0.26, 0.58, 0.016), S2.on(0.31, 0.58, 0.016), 0.03, 0.004, S2.n));
  return p;
}
const MIXER2_PORTS = [
  ["in1", "XLR", "MIC", -0.26, 0.12], ["in2", "TS_QUARTER", "INSTRUMENT", -0.09, 0.12],
  ["main_out", "TRS_QUARTER", "LINE", 0.09, 0.12], ["power", "POWER", "POWER", 0.26, 0.1],
].map(([id, connector, signal, x, y]) => ({ id, connector, signal, p: [x, y, MIXER2.back - 0.012], n: [0, 0, -1], showEdge: false }));

function mixer2Sheet() {
  return sheet({
    name: "SM_Mixer_2ch — lembar orthografik",
    subtitle: "Kelas sedang · target 400–1.200 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 220 px, grid 0,1 stud",
    prims: mixer2(), ports: MIXER2_PORTS, S: 220, gridStep: 0.1, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "mixer 2ch", prims: mixer2() }],
    notes: [
      "Mixer sangat kecil untuk Garage Booth (GDD 5.2).",
      "Tanpa fader: 2 channel × 3 kenop + kenop master besar",
      "  + meter. Siluet beda dari mixer 4ch (fader + pipi kayu).",
      "Badan 0,90 × 0,24 × 0,74 stud. Bumper karet kiri-kanan.",
      "Port di pelat belakang: in1 XLR (mic), in2 TS (instrumen,",
      "  hi-Z: gitar akustik langsung), main_out TRS, power.",
      "Perkiraan: ±500 segitiga.",
      PORT_NOTE,
    ],
    swatches: [
      { id: "P01", part: "badan" }, { id: "P04", part: "panel atas" },
      { id: "P00", part: "bumper, kenop, pelat port, kaki, meter" }, { id: "P08", part: "penunjuk kenop" },
      { id: "P10", part: "meter (P09 untuk puncak)" },
    ],
  });
}

// ---------------------------------------------------------------- speaker kecil aktif (tujuan main_out, D11)
// Trapesium tegak (menyempit ke atas) tanpa pegangan atas: beda siluet dari amp (kotak lebar + pegangan).
const SPK = { zb: 0.35 };
const spkOutline = [[-0.45, 0.06], [0.45, 0.06], [0.38, 1.4], [-0.38, 1.4]];
function speakerSmall() {
  const z = SPK.zb;
  return [
    prism("Badan", C.P01, spkOutline, -z, z),
    prism("Baffle depan", C.P00, spkOutline.map(([x, y]) => [x * 0.9, 0.73 + (y - 0.73) * 0.92]), z, z + 0.012),
    ...[-0.34, 0.34].flatMap((x) => [-0.25, 0.25].map((zz) => box("Kaki", C.P00, [x - 0.07, 0, zz - 0.06], [x + 0.07, 0.06, zz + 0.06]))),
    cyl("Surround woofer", C.P02, { axis: "z", base: [0, 0.52, z + 0.012], len: 0.015, r0: 0.29, seg: 12 }),
    cyl("Cone woofer", C.P00, { axis: "z", base: [0, 0.52, z + 0.027], len: 0.035, r0: 0.23, r1: 0.08, seg: 12 }),
    cyl("Dust cap", C.P02, { axis: "z", base: [0, 0.52, z + 0.062], len: 0.012, r0: 0.08, seg: 10 }),
    cyl("Tweeter", C.P03, { axis: "z", base: [0, 1.06, z + 0.012], len: 0.02, r0: 0.11, seg: 10 }),
    cyl("Kubah tweeter", C.P00, { axis: "z", base: [0, 1.06, z + 0.032], len: 0.015, r0: 0.05, seg: 8 }),
    cyl("Lampu power", C.P09, { axis: "z", base: [0.24, 1.26, z + 0.012], len: 0.012, r0: 0.025, seg: 6 }),
    box("Pelat port belakang", C.P00, [-0.3, 0.3, -z - 0.012], [0.3, 0.9, -z]),
  ];
}
const SPK_PORTS = [
  { id: "in", connector: "TRS_QUARTER", signal: "LINE", p: [-0.12, 0.72, -SPK.zb - 0.012], n: [0, 0, -1] },
  { id: "power", connector: "POWER", signal: "POWER", p: [0.12, 0.46, -SPK.zb - 0.012], n: [0, 0, -1] },
];
function speakerSheet() {
  return sheet({
    name: "SM_Speaker_Small — lembar orthografik",
    subtitle: "Kelas sedang · target 400–1.200 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 200 px, grid 0,25 stud",
    prims: speakerSmall(), ports: SPK_PORTS, S: 200, gridStep: 0.25, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "speaker", prims: speakerSmall() }, { label: "amp", prims: ampBasic() }],
    notes: [
      "Speaker aktif kecil: tujuan main_out mixer di M0–M1 (D11).",
      "Input TRS LINE + power (sama dengan main_out mixer 4ch).",
      "Trapesium tegak menyempit ke atas, tanpa pegangan atas:",
      "  siluet beda dari amp (uji di lembar siluet M1).",
      "Woofer + tweeter bulat di depan, lampu power merah.",
      "Badan 0,90 × 1,40 × 0,70 stud.",
      "Perkiraan: ±600 segitiga.",
      PORT_NOTE,
    ],
    swatches: [
      { id: "P01", part: "badan" }, { id: "P00", part: "baffle, cone, kubah tweeter, pelat port, kaki" },
      { id: "P02", part: "surround woofer, dust cap" }, { id: "P03", part: "cincin tweeter" }, { id: "P09", part: "lampu power" },
    ],
  });
}

// ---------------------------------------------------------------- gitar akustik (Solo Acoustic)
const acousticBody = [[-0.2, 0], [0.2, 0], [0.45, 0.08], [0.6, 0.25], [0.64, 0.45], [0.58, 0.66], [0.47, 0.82], [0.46, 0.92],
  [0.52, 1.06], [0.5, 1.2], [0.38, 1.3], [0.2, 1.34], [-0.2, 1.34], [-0.38, 1.3], [-0.5, 1.2], [-0.52, 1.06], [-0.46, 0.92],
  [-0.47, 0.82], [-0.58, 0.66], [-0.64, 0.45], [-0.6, 0.25], [-0.45, 0.08]];
const ACOUSTIC = { zf: 0.17, hole: [0, 0.78] };
function guitarAcoustic() {
  const z = ACOUSTIC.zf, [hx, hy] = ACOUSTIC.hole;
  // headstock "mahkota bertakik" 3+3: orisinal
  const head = [[-0.07, 2.32], [0.07, 2.32], [0.12, 2.45], [0.12, 2.66], [0.05, 2.74], [0, 2.7], [-0.05, 2.74], [-0.12, 2.66], [-0.12, 2.45]];
  const tuners = [2.43, 2.53, 2.63].flatMap((y) => [[-0.09, y], [0.09, y]]);
  return [
    prism("Badan (sisi & punggung)", C.P07, acousticBody, -0.17, z - 0.02),
    prism("Top (soundboard)", C.P05, acousticBody, z - 0.02, z),
    cyl("Rosette", C.P15, { axis: "z", base: [hx, hy, z], len: 0.004, r0: 0.2, seg: 12 }),
    cyl("Lubang suara", C.P00, { axis: "z", base: [hx, hy, z + 0.004], len: 0.004, r0: 0.165, seg: 12 }),
    prism("Pickguard", C.P07, [[0.22, 0.58], [0.38, 0.62], [0.42, 0.8], [0.34, 0.98], [0.24, 0.96], [0.25, 0.78]], z, z + 0.005),
    box("Bridge", C.P07, [-0.2, 0.32, z], [0.2, 0.38, z + 0.03]),
    box("Saddle", C.P15, [-0.15, 0.36, z + 0.03], [0.15, 0.37, z + 0.045]),
    ...guitarNeck(head, tuners, z),
  ];
}
function acousticSheet() {
  const m = guitarAcoustic();
  return guitarSheet("Acoustic", "Akustik (badan bulat tebal)", m, [
    "Gitar akustik untuk Solo Acoustic (GDD 4.1).",
    "Badan bulat 2 lekuk, tebal 0,34 stud: siluet lebih besar",
    "  dan bulat dari gitar listrik. Lubang suara + rosette.",
    "Headstock mahkota bertakik, tuner 3+3 (desain sendiri).",
    "Tinggi 2,74 stud · lebar 1,28 · tebal 0,34 (+ leher).",
    "PORT_out di ujung bawah (end-pin), sama seperti gitar listrik.",
    "Masuk ke mixer lewat input instrumen (in2 mixer 2ch) atau DI.",
    "Senar tidak dimodelkan. Tanpa logo/teks.",
  ], [{ id: "P07", part: "sisi, punggung, bridge, pickguard, fretboard" }, { id: "P05", part: "top (soundboard)" }, { id: "P06", part: "leher, headstock" }, { id: "P15", part: "rosette, saddle, nut" }, { id: "P00", part: "lubang suara" }, { id: "P03", part: "tuner" }]);
}

// ---------------------------------------------------------------- meja rak (slot mixer + slot power)
// Tinggi meja 2,4 stud (setinggi pinggang avatar). Atas = slot mixer, rak bawah = slot power strip.
function rackDesk() {
  const p = [
    box("Daun meja", C.P06, [-1.5, 2.3, -0.8], [1.5, 2.42, 0.8]),
    box("Rak bawah", C.P06, [-1.38, 0.5, -0.68], [1.38, 0.58, 0.68]),
    box("Rel kabel belakang", C.P01, [-1.5, 2.42, -0.8], [1.5, 2.7, -0.72]),
  ];
  for (const x of [-1.4, 1.4]) for (const zz of [-0.7, 0.7]) p.push(box("Kaki", C.P01, [x - 0.06, 0, zz - 0.06], [x + 0.06, 2.3, zz + 0.06]));
  return p;
}
function rackSheet() {
  return sheet({
    name: "SM_Rack_Slot — lembar orthografik",
    subtitle: "Kelas sedang · target 400–1.200 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 120 px, grid 0,5 stud",
    prims: rackDesk(), ports: [], S: 120, gridStep: 0.5, scaleS: 40,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "meja + mixer", prims: [...rackDesk(), ...translate(mixer4(), [0, 2.42, 0]), ...translate(powerStrip4(), [0, 0.58, 0])] }],
    notes: [
      "Meja rak = slot alat (GDD 5.1). Nama mesh masih usulan.",
      "Daun meja 3,0 × 1,6 stud di tinggi 2,42: slot mixer",
      "  (muat mixer 4ch 1,58 × 1,12). Rak bawah: slot power strip.",
      "Rel kabel di belakang: kabel dari port belakang mixer.",
      "Titik slot = empty SLOT_<id> di Blender (seperti PORT_),",
      "  disorot kode saat mode penempatan. Tidak dimodelkan.",
      "Slot alat berdiri (amp, stand) = titik di lantai, oleh kode.",
      "Perkiraan: ±100 segitiga.",
    ],
    swatches: [{ id: "P06", part: "daun meja, rak bawah" }, { id: "P01", part: "kaki, rel kabel" }],
  });
}

// ---------------------------------------------------------------- tier T1–T5 aset M1
const ringGlow = (name, g, [cx, cy, cz], r, seg = 12, t = 0.022) =>
  Array.from({ length: seg }, (_, i) => {
    const a0 = (i / seg) * Math.PI * 2, a1 = ((i + 1) / seg) * Math.PI * 2;
    return glowBeam(name, g, [cx + r * Math.cos(a0), cy + r * Math.sin(a0), cz], [cx + r * Math.cos(a1), cy + r * Math.sin(a1), cz], t);
  });
function mixer2Tier(t) {
  const base = mixer2();
  if (t === 1) return [...without(recolor(base, { [C.P04]: C.P05, [C.P01]: C.P02 }), "Bumper karet", 1), box("Lakban", C.P13, [-0.3, 0.05, 0.36], [-0.05, 0.1, 0.37])];
  if (t === 2) return base;
  const t3 = asGlow(recolorParts(base, { "Bumper karet": C.P03 }), "Meter (nyala)", G.G00);
  if (t === 3) return t3;
  if (t === 4) return [...t3, glowBeam("Strip LED depan (_Glow2)", G.G01, [-0.4, 0.05, 0.375], [0.4, 0.05, 0.375])];
  const W = MIXER2.W + 0.03 + 0.012;
  const sideNeon = [-1, 1].map((s) => glowBeam("Garis neon sisi (_Glow2)", G.G02, [s * W, MIXER2.yF + 0.02, MIXER2.front + 0.01], [s * W, MIXER2.yB + 0.02, MIXER2.back + 0.04], 0.02));
  return [...asGlow(asGlow(recolor(base, { [C.P01]: C.P00, [C.P04]: C.P14 }), "Penunjuk kenop", G.G01), "Meter (nyala)", G.G03), ...sideNeon,
    glowBeam("Strip neon depan (_Glow)", G.G01, [-0.4, 0.05, 0.375], [0.4, 0.05, 0.375])];
}
function speakerTier(t) {
  const base = speakerSmall();
  const zf = SPK.zb + 0.012;
  if (t === 1) return [...recolor(base, { [C.P01]: C.P02, [C.P03]: C.P05 }), box("Lakban", C.P13, [-0.33, 1.12, SPK.zb], [-0.06, 1.2, SPK.zb + 0.016])];
  if (t === 2) return base;
  const t3 = asGlow(recolorParts(base, { Tweeter: C.P03, "Surround woofer": C.P03 }), "Lampu power", G.G00);
  if (t === 3) return t3;
  if (t === 4) return [...t3, ...ringGlow("Cincin LED woofer (_Glow2)", G.G01, [0, 0.52, zf + 0.02], 0.31)];
  const fin = (s) => prismX("Sirip samping", C.P03, [[-0.25, 0.2], [0.25, 0.2], [0.1, 1.2], [-0.1, 1.2]], s > 0 ? 0.4 : -0.47, s > 0 ? 0.47 : -0.4);
  return [...asGlow(recolor(base, { [C.P01]: C.P00, [C.P02]: C.P14 }), "Lampu power", G.G01), fin(1), fin(-1),
    ...ringGlow("Cincin neon woofer (_Glow2)", G.G02, [0, 0.52, zf + 0.02], 0.31),
    ...ringGlow("Cincin neon tweeter (_Glow)", G.G01, [0, 1.06, zf + 0.025], 0.13, 10, 0.018)];
}
function acousticTier(t) {
  const base = guitarAcoustic();
  const z = ACOUSTIC.zf, [hx, hy] = ACOUSTIC.hole;
  if (t === 1) return [...without(recolor(base, { [C.P07]: C.P05, [C.P05]: C.P15, [C.P06]: C.P05 }), "Pickguard"), box("Lakban", C.P13, [-0.48, 0.3, z], [-0.28, 0.38, z + 0.008])];
  if (t === 2) return base;
  const t3 = [...recolorParts(base, { Saddle: C.P03, Rosette: C.P03 }), glow(cyl("LED indikator (_Glow)", G.G00, { axis: "z", base: [-0.42, 0.62, z], len: 0.012, r0: 0.018, seg: 6 }))];
  if (t === 3) return t3;
  if (t === 4) return [...t3, ...ringGlow("Cincin LED rosette (_Glow2)", G.G01, [hx, hy, z + 0.012], 0.2)];
  return [...recolor(base, { [C.P07]: C.P00, [C.P05]: C.P14, [C.P06]: C.P14, [C.P15]: C.P03 }),
    ...outlineTrim(acousticBody, z + 0.011, G.G02, "Garis neon badan (_Glow2)"),
    ...ringGlow("Cincin neon rosette (_Glow)", G.G01, [hx, hy, z + 0.012], 0.2),
    glowBeam("Inlay neon fretboard (_Glow)", G.G01, [0, 1.0, z + 0.032], [0, 2.28, z + 0.032], 0.025)];
}
function rackTier(t) {
  const base = rackDesk();
  if (t === 1) return [...without(recolor(base, { [C.P06]: C.P05 }), "Rel kabel belakang"), wrap(box("Lakban", C.P13, [1.33, 1.0, 0.63], [1.47, 1.12, 0.77]))];
  if (t === 2) return base;
  const t3 = [...recolorParts(base, { Kaki: C.P03 }), glow(box("LED indikator (_Glow)", G.G00, [1.2, 2.33, 0.8], [1.28, 2.39, 0.815]))];
  if (t === 3) return t3;
  if (t === 4) return [...t3, glowBeam("Strip LED bawah meja (_Glow2)", G.G01, [-1.45, 2.28, 0.78], [1.45, 2.28, 0.78])];
  return [...recolor(base, { [C.P06]: C.P00, [C.P01]: C.P03 }),
    glowBeam("Garis neon tepi meja (_Glow2)", G.G02, [-1.5, 2.36, 0.815], [1.5, 2.36, 0.815]),
    glowBeam("Garis neon tepi meja (_Glow2)", G.G02, [1.515, 2.36, -0.8], [1.515, 2.36, 0.8]),
    glowBeam("Garis neon tepi meja (_Glow2)", G.G02, [-1.515, 2.36, -0.8], [-1.515, 2.36, 0.8]),
    glowBeam("Strip neon rel (_Glow)", G.G01, [-1.45, 2.66, -0.71], [1.45, 2.66, -0.71])];
}
TIER_DEVICES.push(["SM_Mixer_2ch", mixer2Tier], ["SM_Speaker_Small", speakerTier], ["SM_Guitar_Acoustic", acousticTier], ["SM_Rack_Slot", rackTier]);

// ---------------------------------------------------------------- ruangan Practice Room (T2)
function wallPractice() {
  return [
    box("Dinding cat", C.P04, [-2, 0, -0.2], [2, 9, 0.2]),
    box("Wainscot", C.P11, [-2, 0, 0.2], [2, 3, 0.24]),
    box("Lis wainscot", C.P15, [-2, 3, 0.2], [2, 3.12, 0.27]),
    box("Plint", C.P01, [-2, 0, 0.24], [2, 0.3, 0.29]),
    box("Lis atas", C.P15, [-2, 8.7, 0.2], [2, 9, 0.25]),
  ];
}
function doorPractice() {
  return [
    box("Dinding kiri", C.P04, [-2, 0, -0.2], [-1.2, 9, 0.2]),
    box("Dinding kanan", C.P04, [1.2, 0, -0.2], [2, 9, 0.2]),
    box("Dinding atas", C.P04, [-1.2, 6.2, -0.2], [1.2, 9, 0.2]),
    box("Wainscot", C.P11, [-2, 0, 0.2], [-1.2, 3, 0.24]),
    box("Wainscot", C.P11, [1.2, 0, 0.2], [2, 3, 0.24]),
    box("Kusen kiri", C.P15, [-1.2, 0, -0.22], [-1.0, 6.2, 0.3]),
    box("Kusen kanan", C.P15, [1.0, 0, -0.22], [1.2, 6.2, 0.3]),
    box("Kusen atas", C.P15, [-1.0, 6.0, -0.22], [1.0, 6.2, 0.3]),
    box("Daun pintu", C.P01, [-1.0, 0, -0.04], [1.0, 6.0, 0.04]),
    box("Kaca pintu", C.P03, [-0.35, 3.6, 0.04], [0.35, 5.0, 0.05]),
    cyl("Gagang", C.P03, { axis: "z", base: [0.72, 3, 0.04], len: 0.12, r0: 0.06, seg: 6 }),
    box("Lis atas", C.P15, [-2, 8.7, 0.2], [2, 9, 0.25]),
  ];
}
function floorPractice() {
  const p = [box("Lantai kayu", C.P06, [-2, -0.2, -2], [2, 0, 2])];
  for (const x of [-1, 0, 1]) p.push(box("Sambungan papan", C.P07, [x - 0.02, 0, -2], [x + 0.02, 0.006, 2]));
  return p;
}
function practiceRoom() {
  const p = [];
  for (const x of [-6, -2, 2, 6]) for (const z of [-4, 0, 4]) p.push(...translate(floorPractice(), [x, 0, z]));
  p.push(...translate(wallPractice(), [-6, 0, -6.2]), ...translate(wallPractice(), [-2, 0, -6.2]), ...translate(wallPractice(), [2, 0, -6.2]), ...translate(doorPractice(), [6, 0, -6.2]));
  for (const z of [-4, 0, 4]) p.push(...translate(rotY90(wallPractice()), [-8.2, 0, z]));
  for (const z of [-2, 2]) p.push(...translate(rotY90(acousticPanel()), [-7.94, 4.2, z]));
  p.push(...translate(acousticPanel(), [-4, 4.2, -6.0]));
  // isi contoh: meja rak + mixer 4ch + power strip, 2 speaker, amp, gitar, mic + stand, avatar
  p.push(...translate([...rackDesk(), ...translate(mixer4(), [0, 2.42, 0]), ...translate(powerStrip4(), [0, 0.58, 0])], [-2, 0, -4.6]));
  p.push(...translate(speakerSmall(), [-4.6, 0, -4.8]), ...translate(speakerSmall(), [0.6, 0, -4.8]));
  p.push(...translate(ampBasic(), [3.2, 0, -4.8]));
  p.push(...translate(guitarS(), [5.0, 0, -3.6]));
  p.push(...translate([...micStand(), ...translate(micDynamic(), [0, MIC_ON_STAND_Y, 0])], [-1.5, 0, 0.5]));
  p.push(...translate(guitarAcoustic(), [-5.5, 0, 0.5]));
  p.push(...translate(avatar(), [4, 0, 2.5]));
  return p;
}
function practiceRoomSheet() {
  const N = "Ruangan Practice Room — modul + rakitan (T2)";
  titlePart(N, "Modul grid 4 stud (sama dengan Garage Booth) · dinding 4 × 9 × 0,4 · pintu 2 × 6 · lantai 4 × 4 · ruang 16 × 12 stud · pivot modul: tengah bawah");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g), r1 = 96, r2 = r1 + ch + g, r3 = r2 + ch + g;
  const cells = [
    ["SM_Wall_Practice · depan", 0, r1, wallPractice(), "front", true],
    ["SM_Door_Practice · depan", 1, r1, doorPractice(), "front", true],
    ["SM_Floor_Practice · atas", 2, r1, floorPractice(), "top", true],
    ["SM_Wall_Practice · samping", 3, r1, wallPractice(), "right", true],
    ["SM_Wall_Practice · 3/4", 0, r2, wallPractice(), "q34", false],
    ["SM_Door_Practice · 3/4", 1, r2, doorPractice(), "q34", false],
    ["SM_Floor_Practice · 3/4", 2, r2, floorPractice(), "q34", false],
  ];
  for (const [t, c, y, prims, v, dimsOn] of cells) part(N, t, col(c), y, cw, ch, fitCell(prims, v, 0, 0, cw, ch, { title: t, gridStep: v === "q34" ? 0 : 0.5, dimsOn }));
  textCell(N, "Catatan modul", col(3), r2, cw, ch, "CATATAN MODUL", [
    "Tier T2 (Practice): bersih, cat polos (ART.md §2.1).",
    "Dinding: cat krem (P04), wainscot teal (P11) setinggi 3,",
    "  lis wainscot & lis atas (P15), plint (P01).",
    "Pintu: daun gelap (P01) + kaca kecil (P03), kusen P15.",
    "Lantai: papan kayu (P06), sambungan (P07) tiap 1 stud.",
    "Ukuran modul sama dengan Garage Booth: tukar modul",
    "  saat studio naik tahap, tata letak tetap.",
    "Panel akustik memakai SM_AcousticPanel yang sama.",
    "Perkiraan: modul 12–80 segitiga.",
  ]);
  const room = practiceRoom();
  part(N, "Rakitan 3/4", col(0), r3, cw * 2 + g, 560, fitCell(room, "q34", 0, 0, cw * 2 + g, 560, { title: "Rakitan Practice Room · 3/4 (dinding depan & kanan disembunyikan)" }));
  part(N, "Denah atas", col(2), r3, cw, 560, fitCell(room, "top", 0, 0, cw, 560, { title: "Denah · atas (16 × 12 stud)", gridStep: 4, dimsOn: true }));
  textCell(N, "Catatan", col(3), r3, cw, 560, "CATATAN RAKITAN", [
    "Ruang 16 × 12 stud (4 × 3 modul lantai), lebih besar",
    "  dari Garage Booth (12 × 12). Ukuran final: usulan.",
    "Isi contoh (alat M1): meja rak + mixer 4ch + power strip,",
    "  2 speaker kecil, amp, gitar S, gitar akustik,",
    "  mic + stand, avatar.",
    "Dinding depan & kanan dibuat kode (bisa transparan",
    "  untuk kamera), modulnya sama.",
    "Panel akustik: 2 di dinding kiri, 1 di dinding belakang.",
  ]);
  return N;
}

// ---------------------------------------------------------------- dekorasi dasar (slot dekorasi, environmentFit)
function posterDecor() {
  return [
    box("Bingkai", C.P15, [-0.75, 0, 0], [0.75, 2.1, 0.04]),
    box("Kertas", C.P08, [-0.66, 0.09, 0.04], [0.66, 2.01, 0.05]),
    cyl("Lingkaran", C.P09, { axis: "z", base: [0, 1.3, 0.05], len: 0.008, r0: 0.45, seg: 12 }),
    box("Garis", C.P00, [-0.5, 0.4, 0.05], [0.5, 0.5, 0.058]),
    box("Garis", C.P00, [-0.5, 0.62, 0.05], [0.2, 0.7, 0.058]),
  ];
}
function rugDecor() {
  const p = [box("Karpet", C.P09, [-2, 0, -1.5], [2, 0.03, 1.5])];
  for (const [a, b] of [[[-2, -1.5], [2, -1.3]], [[-2, 1.3], [2, 1.5]], [[-2, -1.3], [-1.8, 1.3]], [[1.8, -1.3], [2, 1.3]]]) p.push(box("Tepi", C.P10, [a[0], 0.03, a[1]], [b[0], 0.036, b[1]]));
  for (const x of [-0.9, 0, 0.9]) p.push(box("Motif", C.P07, [x - 0.15, 0.03, -0.9], [x + 0.15, 0.036, 0.9]));
  return p;
}
function lampDecor() {
  return [
    cyl("Alas", C.P00, { base: [0, 0, 0], len: 0.08, r0: 0.32, r1: 0.28, seg: 10 }),
    cyl("Tiang", C.P02, { base: [0, 0.08, 0], len: 3.0, r0: 0.04, seg: 6 }),
    cyl("Kap lampu", C.P05, { base: [0, 2.9, 0], len: 0.55, r0: 0.45, r1: 0.26, seg: 10 }),
  ];
}
function decorSheet() {
  const N = "Dekorasi dasar — poster, karpet, lampu lantai";
  titlePart(N, "Slot dekorasi (GDD 5.1) · menaikkan environmentFit (GDD 4.2) · kelas kecil 12–200 segitiga · pivot tengah bawah (poster: tengah bawah, belakang menempel dinding)");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g), r1 = 96, r2 = r1 + ch + g;
  const cells = [
    ["SM_Decor_Poster · depan", 0, r1, posterDecor(), "front", true, 0.25],
    ["SM_Decor_Poster · 3/4", 1, r1, posterDecor(), "q34", false],
    ["SM_Decor_Rug · atas", 2, r1, rugDecor(), "top", true, 0.5],
    ["SM_Decor_Rug · 3/4", 3, r1, rugDecor(), "q34", false],
    ["SM_Decor_FloorLamp · depan", 0, r2, lampDecor(), "front", true, 0.5],
    ["SM_Decor_FloorLamp · 3/4", 1, r2, lampDecor(), "q34", false],
  ];
  for (const [t, c, y, prims, v, dimsOn, gs] of cells) part(N, t, col(c), y, cw, ch, fitCell(prims, v, 0, 0, cw, ch, { title: t, gridStep: gs ?? 0, dimsOn }));
  const scale = [...avatar(), ...translate(lampDecor(), [3, 0, 0]), ...translate(posterDecor(), [-4.2, 2.2, 0])];
  part(N, "Skala vs avatar", col(2), r2, cw, ch, fitCell(scale, "front", 0, 0, cw, ch, { title: "SKALA vs AVATAR (depan)", gridStep: 1, dimsOn: true }));
  textCell(N, "Catatan", col(3), r2, cw, ch, "CATATAN", [
    "Poster 1,5 × 2,1 stud: bentuk abstrak saja.",
    "  Tanpa nama band, logo, atau teks (CLAUDE.md).",
    "Karpet 4 × 3 stud: merah (P09), tepi mustard (P10),",
    "  motif garis walnut (P07). Rata lantai, tinggi 0,04.",
    "Lampu lantai 3,45 stud: alas P00, tiang P02, kap P05.",
    "  Cahaya = PointLight oleh kode (batas per ruangan).",
    "Tier dekorasi: belum ditetapkan; lembar ini = T1–T2.",
    "Kosmetik berbayar (GDD 8.3) memakai slot yang sama.",
  ]);
  return N;
}

// ---------------------------------------------------------------- uji siluet aset M1
function silhouetteM1() {
  const N = "Uji siluet — aset M1 tambahan";
  titlePart(N, "Hitam polos, berdampingan dengan alat yang mudah tertukar (ART.md §6). Baris 1–2: ukuran HP (1 stud = 14 px). Baris 3: T5 efek mati. Baris 4: diperbesar (1 stud = 40 px).");
  const items = [
    ["Speaker kecil", speakerSmall(), speakerTier(5)],
    ["Amp", ampBasic(), ampTier(5)],
    ["Power strip", powerStrip4(), powerTier(5)],
    ["Mixer 2ch", mixer2(), mixer2Tier(5)],
    ["Mixer 4ch", mixer4(), mixerTier(5)],
    ["Gitar akustik", guitarAcoustic(), acousticTier(5)],
    ["Gitar S", guitarS(), guitarTier("SStyle", 5)],
    ["Meja rak", rackDesk(), rackTier(5)],
  ];
  const rows = [
    ["Ukuran HP · depan", 14, "front", 1, 150],
    ["Ukuran HP · 3/4", 14, "q34", 1, 150],
    ["T5 efek mati · depan (ukuran HP)", 14, "front", 2, 150],
    ["Diperbesar · depan", 40, "front", 1, 300],
  ];
  let y = 96;
  for (const [title, S, view, idx, h] of rows) {
    const cam = camera(view);
    let r = `<rect width="1920" height="${h}" fill="#FFFFFF"/><text x="24" y="24" font-size="14" font-weight="700" fill="${INK}" ${FONT}>${esc(title)}</text>`;
    const base = h - 30;
    let cursor = 40;
    for (const it of items) {
      const prims = it[idx];
      const b = bounds(prims, cam);
      const ox = cursor - b.x0 * S;
      r += drawModel(prims, cam, { S, ox, oy: base - b.y1 * S }, { silhouette: true });
      const wpx = (b.x1 - b.x0) * S;
      r += `<text x="${f1(cursor + wpx / 2)}" y="${base + 18}" text-anchor="middle" font-size="11" fill="${MUTED}" ${FONT}>${esc(it[0])}</text>`;
      cursor += Math.max(wpx, 110) + 50;
    }
    part(N, title, 0, y, 1920, h, r);
    y += h + 10;
  }
  return N;
}

// ================================================================ band legendaris (GDD 16, D13) — tile Rock: Copper Howl
// Figur R15: 15 bagian (kepala, torso atas/bawah, lengan atas/bawah, tangan, kaki atas/bawah, sepatu).
// Kulit = abu netral, kepala tanpa wajah (tidak meniru orang nyata).
function r15({ shirt, sleeve = shirt, forearm = sleeve, pants, shoes, skin = AVATAR_GREY, flare = 0 }) {
  const p = [];
  for (const s of [-1, 1]) {
    const x0 = s < 0 ? -0.98 : 0.02, x1 = s < 0 ? -0.02 : 0.98;
    p.push(box("Sepatu", shoes, [x0 - 0.02 - (s < 0 ? flare : 0), 0, -0.52], [x1 + 0.02 + (s > 0 ? flare : 0), 0.25, 0.56]));
    p.push(box("Kaki bawah", pants, [x0 - (s < 0 ? flare : 0), 0.25, -0.5 - flare / 2], [x1 + (s > 0 ? flare : 0), 0.95, 0.5 + flare / 2]));
    p.push(box("Kaki atas", pants, [x0, 1.0, -0.5], [x1, 2.0, 0.5]));
    const a0 = s < 0 ? -2 : 1.04, a1 = s < 0 ? -1.04 : 2;
    p.push(box("Lengan atas", sleeve, [a0, 3.05, -0.48], [a1, 4.0, 0.48]));
    p.push(box("Lengan bawah", forearm, [a0, 2.2, -0.46], [a1, 3.0, 0.46]));
    p.push(box("Tangan", skin, [a0 + 0.06, 1.9, -0.4], [a1 - 0.06, 2.15, 0.4]));
  }
  p.push(box("Torso bawah", pants, [-1, 2.0, -0.5], [1, 2.35, 0.5]));
  p.push(box("Torso atas", shirt, [-1, 2.4, -0.5], [1, 4.0, 0.5]));
  p.push(cyl("Kepala (tanpa wajah)", skin, { base: [0, 4.05, 0], len: 0.95, r0: 0.6, seg: 10 }));
  return p;
}
// Logo Copper Howl dalam 3D: cakram arang + bulan sabit amber (dua cakram bertumpuk), menghadap +z atau −z.
function howlBadge(cx, cy, z, r, dir = 1) {
  const d = dir;
  return [
    cyl("Logo (cakram)", C.P00, { axis: "z", base: [cx, cy, d > 0 ? z : z - 0.02], len: 0.02, r0: r, seg: 12 }),
    cyl("Logo (sabit)", C.P08, { axis: "z", base: [cx - 0.12 * r, cy, d > 0 ? z + 0.02 : z - 0.03], len: 0.01, r0: r * 0.72, seg: 12 }),
    cyl("Logo (sabit, potong)", C.P00, { axis: "z", base: [cx + 0.1 * r, cy + 0.06 * r, d > 0 ? z + 0.03 : z - 0.04], len: 0.01, r0: r * 0.6, seg: 12 }),
  ];
}
const HOWL_MEMBERS = [
  { id: "rook", name: "Rook", role: "vokal", trait: "jaket rumbai amber + celana cutbray",
    build() {
      const p = r15({ shirt: C.P08, pants: C.P07, shoes: C.P00, flare: 0.1 });
      p.push(box("Kaus dalam", C.P15, [-0.3, 2.45, 0.5], [0.3, 3.95, 0.52]));
      for (const x of [-0.85, -0.6, -0.35, 0.35, 0.6, 0.85]) {
        p.push(box("Rumbai keliman", C.P07, [x - 0.05, 2.05, 0.5], [x + 0.05, 2.4, 0.53]));
        p.push(box("Rumbai keliman", C.P07, [x - 0.05, 2.05, -0.53], [x + 0.05, 2.4, -0.5]));
      }
      for (const s of [-1, 1]) for (const y of [2.35, 2.75, 3.15, 3.55]) p.push(box("Rumbai lengan", C.P07, s < 0 ? [-2.12, y, -0.06] : [2, y, -0.06], s < 0 ? [-2, y + 0.3, 0.06] : [2.12, y + 0.3, 0.06]));
      p.push(box("Rambut panjang", C.P07, [-0.62, 3.55, -0.7], [0.62, 4.9, -0.25]));
      p.push(cyl("Rambut atas", C.P07, { base: [0, 4.75, 0], len: 0.3, r0: 0.64, r1: 0.5, seg: 10 }));
      p.push(...howlBadge(0, 3.2, -0.52, 0.42, -1));
      return p;
    } },
  { id: "vela", name: "Vela", role: "gitar (pemegang alat legendaris)", trait: "mantel panjang arang + syal amber menjuntai",
    build() {
      const p = r15({ shirt: C.P00, pants: C.P07, shoes: C.P00 });
      p.push(box("Mantel kiri", C.P00, [-1.06, 0.9, -0.56], [-0.08, 2.4, 0.56]));
      p.push(box("Mantel kanan", C.P00, [0.08, 0.9, -0.56], [1.06, 2.4, 0.56]));
      p.push(box("Sepatu bot", C.P00, [-1.0, 0, -0.54], [-0.0, 0.6, 0.58]), box("Sepatu bot", C.P00, [0.0, 0, -0.54], [1.0, 0.6, 0.58]));
      for (const y of [2.7, 3.1, 3.5]) p.push(box("Kancing", C.P08, [-0.16, y, 0.5], [-0.04, y + 0.1, 0.54]));
      p.push(wrap(cyl("Syal (lilitan)", C.P08, { base: [0, 3.9, 0], len: 0.25, r0: 0.66, seg: 10 })));
      p.push(box("Syal (juntaian)", C.P08, [0.35, 1.3, 0.5], [0.68, 3.95, 0.6]));
      p.push(box("Syal (juntaian belakang)", C.P08, [-0.55, 2.6, -0.6], [-0.25, 3.95, -0.5]));
      p.push(cyl("Rambut pendek", C.P00, { base: [0, 4.6, 0], len: 0.42, r0: 0.64, r1: 0.45, seg: 10 }));
      return p;
    } },
  { id: "dune", name: "Dune", role: "bass", trait: "rompi walnut + sabuk lebar bergesper logo",
    build() {
      const p = r15({ shirt: C.P07, sleeve: AVATAR_GREY, pants: C.P01, shoes: C.P07 });
      p.push(box("Dada (terbuka)", AVATAR_GREY, [-0.25, 2.45, 0.5], [0.25, 3.95, 0.51]));
      p.push(wrap(box("Sabuk lebar", C.P00, [-1.03, 2.05, -0.53], [1.03, 2.38, 0.53])));
      p.push(...howlBadge(0, 2.21, 0.53, 0.24, 1));
      for (const [y, w] of [[3.0, 0.5], [3.3, 0.36], [3.6, 0.22]]) p.push(box("Jahitan busur", C.P08, [-w, y, -0.53], [w, y + 0.08, -0.5]));
      p.push(cyl("Ikat rambut atas", C.P07, { base: [0, 4.85, -0.1], len: 0.4, r0: 0.28, r1: 0.12, seg: 8 }));
      return p;
    } },
  { id: "brann", name: "Brann", role: "drum", trait: "ikat kepala amber lebar dengan ekor + kaus garis",
    build() {
      const p = r15({ shirt: C.P15, sleeve: AVATAR_GREY, pants: C.P01, shoes: C.P00 });
      for (const y of [2.6, 3.0, 3.4, 3.8]) p.push(wrap(box("Garis kaus", C.P00, [-1.01, y, -0.51], [1.01, y + 0.12, 0.51])));
      for (const s of [-1, 1]) p.push(wrap(box("Gelang tangan", C.P15, s < 0 ? [-2.03, 2.2, -0.49] : [1.01, 2.2, -0.49], s < 0 ? [-1.01, 2.42, 0.49] : [2.03, 2.42, 0.49])));
      p.push(cyl("Rambut", C.P07, { base: [0, 4.6, 0], len: 0.45, r0: 0.63, r1: 0.5, seg: 10 }));
      p.push(wrap(cyl("Ikat kepala", C.P08, { base: [0, 4.4, 0], len: 0.26, r0: 0.66, seg: 10 })));
      p.push(beam("Ekor ikat kepala", C.P08, [-0.15, 4.5, -0.66], [-0.4, 3.4, -0.85], 0.16), beam("Ekor ikat kepala", C.P08, [0.15, 4.5, -0.66], [0.3, 3.6, -0.82], 0.16));
      return p;
    } },
];

// Gitar legendaris Copper Howl: LP-style (ART.md §2.2) dengan "taring" di sisi bass dan headstock bertelinga.
const howlBody = [[-0.1, 0], [0.2, 0], [0.42, 0.08], [0.55, 0.28], [0.55, 0.5], [0.47, 0.64], [0.45, 0.72], [0.66, 1.02],
  [0.36, 1.0], [0.26, 0.92], [0.12, 0.88], [0.12, 1.0], [-0.12, 1.04], [-0.3, 1.12], [-0.47, 1.05],
  [-0.52, 0.86], [-0.47, 0.68], [-0.55, 0.5], [-0.86, 0.36], [-0.54, 0.22], [-0.42, 0.08]];
const crescent = (cx, cy, r, ri, off, n = 10) => {
  const pts = [];
  for (let i = 0; i <= n; i++) { const a = rad(-100 + (200 * i) / n); pts.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]); }
  for (let i = n; i >= 0; i--) { const a = rad(-90 + (180 * i) / n); pts.push([cx + off + ri * Math.cos(a), cy + ri * Math.sin(a)]); }
  return pts;
};
function howlGuitar() {
  const top = howlBody.map(([x, y]) => [x * 0.9, 0.55 + (y - 0.55) * 0.9]);
  // headstock "telinga" dua ujung asimetris: orisinal
  const head = [[-0.08, 2.3], [0.08, 2.3], [0.15, 2.46], [0.1, 2.62], [0.24, 2.9], [0.02, 2.74], [-0.18, 2.98], [-0.15, 2.5]];
  const tuners = [2.42, 2.53, 2.64].flatMap((y) => [[-0.09, y], [0.09, y]]);
  return [
    prism("Badan", C.P07, howlBody, -0.085, 0.085),
    prism("Top amber", C.P08, top, 0.085, 0.11),
    prism("Pickguard sabit", C.P15, crescent(0.28, 0.6, 0.2, 0.15, 0.08), 0.11, 0.116),
    ...[0.77, 0.5].map((y) => box("Pickup humbucker", C.P00, [-0.14, y - 0.05, 0.11], [0.14, y + 0.05, 0.135])),
    box("Bridge", C.P03, [-0.15, 0.32, 0.11], [0.15, 0.36, 0.135]),
    box("Tailpiece", C.P03, [-0.15, 0.21, 0.11], [0.15, 0.25, 0.135]),
    ...[[0.3, 0.24], [0.4, 0.33], [0.42, 0.18]].map(([x, y]) => cyl("Kenop", C.P15, { axis: "z", base: [x, y, 0.11], len: 0.035, r0: 0.035, seg: 8 })),
    cyl("Inlay logo", C.P00, { axis: "z", base: [-0.32, 0.36, 0.11], len: 0.006, r0: 0.08, seg: 10 }),
    cyl("Inlay logo (sabit)", C.P15, { axis: "z", base: [-0.33, 0.36, 0.116], len: 0.004, r0: 0.055, seg: 10 }),
    ...guitarNeck(head, tuners, 0.11),
  ];
}
const arcGlow = (name, g, [cx, cy, z], r, a0, a1, seg = 5, t = 0.02) =>
  Array.from({ length: seg }, (_, i) => {
    const p = rad(a0 + ((a1 - a0) * i) / seg), q = rad(a0 + ((a1 - a0) * (i + 1)) / seg);
    return glowBeam(name, g, [cx + r * Math.cos(p), cy + r * Math.sin(p), z], [cx + r * Math.cos(q), cy + r * Math.sin(q), z], t);
  });
function howlLegendary() {
  return [
    ...howlGuitar(),
    ...outlineTrim(howlBody, 0.122, G.G00, "Trim lolong (_Glow)"),
    ...[0.12, 0.2, 0.28].flatMap((r) => arcGlow("Gelombang lolong (_Glow2)", G.G03, [-0.2, 0.42, 0.118], r, 140, 220, 4, 0.018)),
  ];
}
const HOWL_MESH = "SM_Guitar_Legend_CopperHowl";

// Pajangan luar studio (satu desain untuk semua band). Aksen = mesh `_Accent`, diwarnai sel palet warna utama band.
function displayPedestal(accent = C.P08, { neck = true } = {}) {
  const p = [
    cyl("Alas oktagon", C.P00, { base: [0, 0, 0], len: 1.0, r0: 1.4, seg: 8 }),
    wrap(cyl("Cincin aksen (_Accent)", accent, { base: [0, 0.72, 0], len: 0.14, r0: 1.43, seg: 8 })),
    cyl("Pelat atas", C.P01, { base: [0, 1.0, 0], len: 0.1, r0: 1.3, seg: 8 }),
    box("Pelat nomor seri", C.P03, [-0.42, 0.3, 1.29], [0.42, 0.6, 1.315]),
    box("Dudukan", C.P01, [-0.3, 1.1, -0.22], [0.3, 1.3, 0.22]),
    box("Penyangga leher", C.P01, [-0.05, 1.1, -0.42], [0.05, 3.5, -0.32]),
    ...[[-0.9, -0.9], [0.9, -0.9], [-0.9, 0.9], [0.9, 0.9]].map(([x, z]) => box("Tiang vitrin", C.P03, [x - 0.04, 1.1, z - 0.04], [x + 0.04, 4.6, z + 0.04])),
    cyl("Tutup vitrin", C.P00, { base: [0, 4.6, 0], len: 0.16, r0: 1.3, seg: 8 }),
    glow(cyl("Lampu sorot (_Glow)", G.G00, { base: [0, 4.57, 0], len: 0.03, r0: 0.5, seg: 8 })),
  ];
  return neck ? p : p.filter((q) => q.part !== "Penyangga leher");
}
const pedestalWith = (guitar, accent) => [...displayPedestal(accent), ...translate(guitar, [0, 1.3, -0.1])];
const pedestalWithFlat = (item, accent) => [...displayPedestal(accent, { neck: false }), ...translate(item, [0, 1.3, 0])];

function howlLogoSvg(cx, cy, R, dark = false) {
  const bg = dark ? "#1B1A24" : "none";
  let s = bg !== "none" ? `<rect x="${cx - R * 1.4}" y="${cy - R * 1.4}" width="${R * 2.8}" height="${R * 2.8}" rx="12" fill="${bg}"/>` : "";
  s += `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${C.P00}"/>`;
  s += `<circle cx="${cx - 0.12 * R}" cy="${cy}" r="${0.72 * R}" fill="${C.P08}"/>`;
  s += `<circle cx="${cx + 0.1 * R}" cy="${cy - 0.06 * R}" r="${0.6 * R}" fill="${C.P00}"/>`;
  for (const k of [0.95, 1.18, 1.41]) {
    const r = k * R, a = rad(38);
    s += `<path d="M ${f1(cx + r * Math.cos(a))} ${f1(cy - r * Math.sin(a))} A ${f1(r)} ${f1(r)} 0 0 1 ${f1(cx + r * Math.cos(a))} ${f1(cy + r * Math.sin(a))}" fill="none" stroke="${dark ? C.P15 : C.P07}" stroke-width="${f1(R * 0.09)}" stroke-linecap="round"/>`;
  }
  return s;
}

const LEG_DIR = "legendary/copper-howl";
function howlIdentity() {
  const N = "Copper Howl — kartu identitas (band legendaris · Rock)";
  titlePart(N, "Band fiktif orisinal (GDD 16.1, D13) · tema Kota Rock (GDD 6) · tile persetujuan pertama dari 4 band");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g), r1 = 96, r2 = r1 + ch + g;
  let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>LOGO</text>`;
  s += howlLogoSvg(170, 220, 105);
  s += howlLogoSvg(380, 140, 34, true) + howlLogoSvg(380, 300, 34);
  s += `<text x="14" y="${ch - 30}" font-size="11" fill="${MUTED}" ${FONT}>Cakram arang + bulan sabit amber + 3 busur "lolongan".</text>`;
  s += `<text x="14" y="${ch - 14}" font-size="11" fill="${MUTED}" ${FONT}>Tanpa huruf; tetap terbaca di ukuran ikon (kanan).</text>`;
  part(N, "Logo", col(0), r1, cw, ch, s);
  textCell(N, "Identitas", col(1), r1, cw, ch, "IDENTITAS", [
    "Nama: COPPER HOWL",
    "Genre: hard rock / arena rock",
    "Era inspirasi: akhir 70-an (nuansa saja, tanpa meniru",
    "  band, kostum, atau pose yang dikenal).",
    "",
    "Lore: Empat sekawan dari kota pabrik tembaga fiktif",
    "  Brasston yang berlatih di gudang kawat bekas. Konser",
    "  terakhir mereka mati listrik, dan penonton terus",
    "  bernyanyi sampai pagi; sejak itu mereka muncul",
    "  hanya sesekali, di studio yang dianggap 'layak'.",
    "",
    "Anggota: Rook (vokal), Vela (gitar),",
    "  Dune (bass), Brann (drum).",
    "Alat legendaris: gitar tanda tangan Vela (LP-style),",
    "  merek fiktif Aurora Strings (ART.md §2.3), tanpa logo.",
  ]);
  s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>PALET BAND (dari T_Palette_512)</text>`;
  [["P08", "warna utama (aksen pedestal)"], ["P07", "warna kedua"], ["P00", "dasar gelap"], ["P15", "terang"]].forEach(([id, use], i) => {
    const p = PALETTE.find((q) => q.id === id);
    s += `<rect x="14" y="${44 + i * 62}" width="80" height="50" rx="6" fill="${p.hex}" stroke="${INK}" stroke-width="0.6"/>`;
    s += `<text x="106" y="${64 + i * 62}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${p.id} ${p.name} ${p.hex}</text><text x="106" y="${82 + i * 62}" font-size="11" fill="${MUTED}" ${FONT}>${esc(use)}</text>`;
  });
  s += `<text x="14" y="310" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Warna efek Legendary (palet glow)</text>`;
  [["G00", "trim lolong + percik bara"], ["G03", "gelombang lolong"]].forEach(([id, use], i) => {
    const gg = GLOW.find((q) => q.id === id);
    s += `<rect x="14" y="${322 + i * 30}" width="40" height="22" rx="4" fill="${gg.hex}" stroke="${INK}" stroke-width="0.6"/><text x="64" y="${338 + i * 30}" font-size="11" fill="${INK}" ${FONT}>${gg.id} ${gg.name} ${gg.hex} — ${esc(use)}</text>`;
  });
  s += `<text x="14" y="${ch - 14}" font-size="10.5" fill="${MUTED}" ${FONT}>Bukan warna port (kuning, hijau, biru tua, merah, arang; ART.md §4).</text>`;
  part(N, "Palet", col(2), r1, cw, ch, s);
  textCell(N, "Cek nama", col(3), r1, cw, ch, "CEK NAMA (pencarian web 2026-12-09)", [
    "\"Copper Howl\" band: tidak ada band/merek musik",
    "  dengan nama itu. Hasil terdekat: Howl (Norwegia,",
    "  AS), Great Howl, The Native Howl, The Copper",
    "  Children: nama berbeda.",
    "Cadangan (juga bersih): Rust Comet, Ember Turbine.",
    "Nama anggota = nama panggung fiktif, satu kata.",
    "Rincian: art/concept/legendary/NAME_CHECK.md.",
    "",
    "Aturan: tidak meniru band nyata (nama, logo,",
    "  kostum ikonik, riasan, formasi, pose). Tanpa wajah.",
    "Logo tanpa petir/huruf ala band terkenal.",
  ]);
  const lineup = HOWL_MEMBERS.flatMap((m, i) => translate(m.build(), [(i - 1.5) * 5.2, 0, 0]));
  part(N, "Formasi", col(0), r2, cw * 2 + g, ch, fitCell(lineup, "front", 0, 0, cw * 2 + g, ch, { title: "FORMASI · depan (Rook, Vela, Dune, Brann)" }));
  part(N, "Alat legendaris", col(2), r2, cw, ch, fitCell(howlLegendary(), "q34", 0, 0, cw, ch, { title: "ALAT LEGENDARIS · efek nyala", dark: true }));
  part(N, "Pajangan", col(3), r2, cw, ch, fitCell(pedestalWith(howlGuitar(), C.P08), "q34", 0, 0, cw, ch, { title: "PAJANGAN LUAR STUDIO · 3/4" }));
  return N;
}
function howlMembers() {
  const N = "Copper Howl — anggota (kostum depan & belakang, proporsi R15)";
  titlePart(N, "Figur R15 (15 bagian) setinggi ±5 stud · kulit abu netral, kepala tanpa wajah · satu ciri visual kuat per anggota · grid 1 stud");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g);
  HOWL_MEMBERS.forEach((m, i) => {
    const prims = m.build();
    part(N, `${m.name} · depan`, col(i), 96, cw, ch, fitCell(prims, "front", 0, 0, cw, ch, { title: `${m.name.toUpperCase()} · ${m.role} · depan`, sub: `ciri: ${m.trait}`, gridStep: 1, dimsOn: true }));
    part(N, `${m.name} · belakang`, col(i), 96 + ch + g, cw, ch, fitCell(prims, "back", 0, 0, cw, ch, { title: `${m.name.toUpperCase()} · belakang`, gridStep: 1, dimsOn: true }));
  });
  return N;
}
function howlGuitarSheet() {
  return sheet({
    name: `${HOWL_MESH} — lembar orthografik`,
    subtitle: "LP-style (ART.md §2.2) · gitar tanda tangan Vela · kelas sedang · target 600–1.200 segitiga · pivot tengah bawah · 1 stud = 112 px, grid 0,25 stud",
    prims: howlGuitar(), ports: GUITAR_PORTS, S: 112, gridStep: 0.25, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "gitar", prims: howlGuitar() }],
    notes: [
      "Dasar LP-style + 'taring' runcing di sisi bass bawah dan",
      "  tanduk tajam di sisi treble: siluet beda dari gitar biasa.",
      "Headstock 'telinga' dua ujung asimetris (desain sendiri).",
      "Top amber + pickguard bulan sabit + inlay logo band.",
      "Merek: Aurora Strings (fiktif, ART.md §2.3). Tanpa teks.",
      "Tinggi 2,98 stud · lebar 1,52 · tebal 0,2 (+ leher).",
      "PORT_out sama dengan gitar biasa (satu config port).",
      "Hanya kosmetik: kualitas = gitar LP T5 (GDD 16.2).",
    ],
    swatches: [{ id: "P07", part: "badan, fretboard" }, { id: "P08", part: "top" }, { id: "P15", part: "pickguard sabit, kenop, nut" }, { id: "P06", part: "leher, headstock" }, { id: "P00", part: "humbucker, inlay" }, { id: "P03", part: "bridge, tailpiece, tuner" }],
  });
}
function howlLegendarySheet() {
  const N = `${HOWL_MESH} — tier Legendary`;
  titlePart(N, "Legendary = di atas T5: bentuk khas band + satu efek tanda tangan. Denyut, cahaya, dan partikel diatur kode/config. Port di posisi sama.");
  const cw = 364, ch = 420, g = 12, x = (i) => 24 + i * (cw + g);
  const cells = [
    ["T5 PRO (LP-style biasa)", "pembanding: sci-fi neon violet/aqua", guitarTier("LPStyle", 5), "q34", true],
    ["LEGENDARY · efek nyala", "trim lolong G00 + gelombang lolong G03", howlLegendary(), "q34", true],
    ["LEGENDARY · efek nyala · depan", "", howlLegendary(), "front", true],
    ["LEGENDARY · efek mati", "uji siluet: bentuk tetap khas tanpa efek", howlGuitar(), "q34", false],
  ];
  cells.forEach(([t, sub, prims, v, dark], i) => part(N, t, x(i), 96, cw, ch, fitCell(prims, v, 0, 0, cw, ch, { title: t, sub, dark })));
  textCell(N, "Efek tanda tangan", x(4), 96, cw, ch, "EFEK TANDA TANGAN: \"LOLONG\"", [
    "Mesh glow (Neon), satu warna per mesh:",
    `  ${HOWL_MESH}_Glow = G00`,
    "    (trim tepi badan)",
    `  ${HOWL_MESH}_Glow2 = G03`,
    "    (3 busur di dekat taring)",
    "Kode: busur menyala bergantian dari dalam",
    "  ke luar (±1,2 dtk), lalu jeda.",
    "Partikel: percik bara G00 naik pelan dari",
    "  headstock (sedikit, mati di mode hemat).",
    "Beda dari T5: warna hangat (G00/G03), bukan",
    "  violet/aqua; bentuk badan & headstock khas.",
    "Tidak ada warna port (ART.md §4).",
    "Mode kualitas rendah: partikel & denyut mati,",
    "  Neon tetap (ART.md §2.1).",
  ]);
  return N;
}
function pedestalSheet() {
  const N = "SM_Display_Pedestal — pajangan alat legendaris (luar studio)";
  titlePart(N, "Satu desain untuk semua band · aksen = mesh _Accent berwarna utama band · kelas sedang 200–600 segitiga · pivot tengah bawah · area pajangan plot (GDD 16.2)");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g), r1 = 96, r2 = r1 + ch + g;
  const ped = pedestalWith(howlGuitar(), C.P08);
  part(N, "Depan", col(0), r1, cw, ch, fitCell(ped, "front", 0, 0, cw, ch, { title: "DEPAN (+Z) · dengan gitar Copper Howl", gridStep: 0.5, dimsOn: true }));
  part(N, "Samping", col(1), r1, cw, ch, fitCell(ped, "right", 0, 0, cw, ch, { title: "SAMPING KANAN (+X)", gridStep: 0.5, dimsOn: true }));
  part(N, "Atas", col(2), r1, cw, ch, fitCell(displayPedestal(), "top", 0, 0, cw, ch, { title: "ATAS (+Y) · tanpa gitar", gridStep: 0.5, dimsOn: true }));
  part(N, "3/4", col(3), r1, cw, ch, fitCell(ped, "q34", 0, 0, cw, ch, { title: "TAMPILAN 3/4" }));
  // pelat nomor seri
  let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>PELAT NOMOR SERI (SurfaceGui oleh kode)</text>`;
  s += `<rect x="40" y="70" width="382" height="140" rx="8" fill="${C.P03}" stroke="${C.P02}" stroke-width="3"/>`;
  s += howlLogoSvg(100, 140, 36);
  s += `<text x="156" y="118" font-size="20" font-weight="700" fill="${C.P00}" ${FONT}>COPPER HOWL</text>`;
  s += `<text x="156" y="146" font-size="14" fill="${C.P01}" ${FONT}>Gitar tanda tangan Vela</text>`;
  s += `<text x="156" y="186" font-size="30" font-weight="700" fill="${C.P00}" ${FONT}>#012 / 500</text>`;
  ["Pelat 0,84 × 0,3 stud, logam P03.", "Teks & logo digambar kode (SurfaceGui), bukan mesh:", "  nama band, nama alat, nomor seri / pasokan.", "Nomor seri dari server (GDD 16.2), unik per alat."]
    .forEach((l, i) => (s += `<text x="14" y="${250 + i * 18}" font-size="12" fill="${INK}" ${FONT}>${esc(l)}</text>`));
  part(N, "Pelat seri", col(0), r2, cw, ch, s);
  part(N, "Skala", col(1), r2, cw, ch, fitCell([...avatar(), ...translate(ped, [3.6, 0, 0])], "front", 0, 0, cw, ch, { title: "SKALA vs AVATAR (depan)", gridStep: 1, dimsOn: true }));
  part(N, "Aksen", col(2), r2, cw, ch, fitCell([C.P08, C.P14, C.P11, C.P09].flatMap((a, i) => translate(displayPedestal(a), [(i - 1.5) * 3.1, 0, 0])), "front", 0, 0, cw, ch, { title: "AKSEN PER BAND (_Accent)", sub: "P08 Copper Howl · P14 Lantern Quarter · P11 Neon Abacus · P09 Starling Avenue" }));
  textCell(N, "Catatan", col(3), r2, cw, ch, "CATATAN", [
    "Alas oktagon Ø 2,8 stud, tinggi 1,1; vitrin s.d. 4,76.",
    "Cincin aksen (_Accent) = warna utama band.",
    "Tiang vitrin P03; kaca = part transparan oleh kode",
    "  (tidak digambar agar alat terlihat).",
    "Lampu sorot di tutup: _Glow G00 + SpotLight (kode).",
    "Dudukan + penyangga leher: muat gitar & alat lain",
    "  setinggi ≤ 3,3 stud; alat lebar memakai dudukan",
    "  datar (diatur per band).",
    "Pelat seri menghadap depan (+Z) = sisi jalan plot.",
    "Warna dasar: P00 alas/tutup, P01 pelat & dudukan.",
  ]);
  return N;
}
function silhouetteGeneric(N, subtitle, items) {
  titlePart(N, subtitle);
  const rows = [["Ukuran HP · depan", 14, "front", 1, 150], ["Ukuran HP · 3/4", 14, "q34", 1, 150], ["Diperbesar · depan", 40, "front", 1, 330]];
  let y = 96;
  for (const [title, S, view, idx, h] of rows) {
    const cam = camera(view);
    let r = `<rect width="1920" height="${h}" fill="#FFFFFF"/><text x="24" y="24" font-size="14" font-weight="700" fill="${INK}" ${FONT}>${esc(title)}</text>`;
    const base = h - 30;
    let cursor = 40;
    for (const it of items) {
      const prims = it[idx];
      const b = bounds(prims, cam);
      r += drawModel(prims, cam, { S, ox: cursor - b.x0 * S, oy: base - b.y1 * S }, { silhouette: true });
      const wpx = (b.x1 - b.x0) * S;
      r += `<text x="${f1(cursor + wpx / 2)}" y="${base + 18}" text-anchor="middle" font-size="11" fill="${MUTED}" ${FONT}>${esc(it[0])}</text>`;
      cursor += Math.max(wpx, 100) + 40;
    }
    part(N, title, 0, y, 1920, h, r);
    y += h + 10;
  }
  return N;
}
function howlSilhouette() {
  return silhouetteGeneric("Uji siluet — Copper Howl (anggota + alat legendaris vs T5 biasa)",
    "Hitam polos. Alat legendaris dengan efek mati harus terbedakan dari gitar T5 biasa (ART.md §6). Baris 1–2: ukuran HP (1 stud = 14 px). Baris 3: diperbesar (1 stud = 40 px).", [
      ...HOWL_MEMBERS.map((m) => [m.name, m.build()]),
      ["Legendaris (efek mati)", howlGuitar()],
      ["LP T5", guitarTier("LPStyle", 5).filter((q) => !q.glow)],
      ["S T5", guitarTier("SStyle", 5).filter((q) => !q.glow)],
      ["T T5", guitarTier("TStyle", 5).filter((q) => !q.glow)],
      ["LP T2", guitarLP()],
      ["Pajangan + gitar", pedestalWith(howlGuitar(), C.P08)],
    ]);
}

// ================================================================ band legendaris: kerangka generik (Jazz, Elektronik, Pop)
const ringGlowY = (name, g, [cx, cy, cz], r, seg = 10, t = 0.02) =>
  Array.from({ length: seg }, (_, i) => {
    const a0 = (i / seg) * Math.PI * 2, a1 = ((i + 1) / seg) * Math.PI * 2;
    return glowBeam(name, g, [cx + r * Math.cos(a0), cy, cz + r * Math.sin(a0)], [cx + r * Math.cos(a1), cy, cz + r * Math.sin(a1)], t);
  });
const star4 = (cx, cy, r, ri = r * 0.35) => Array.from({ length: 8 }, (_, i) => {
  const a = rad(90 + i * 45), rr = i % 2 ? ri : r;
  return [cx + rr * Math.cos(a), cy + rr * Math.sin(a)];
});
const swatchCell = (B, cw, ch) => {
  let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>PALET BAND (dari T_Palette_512)</text>`;
  B.palette.forEach(([id, use], i) => {
    const p = PALETTE.find((q) => q.id === id);
    s += `<rect x="14" y="${44 + i * 62}" width="80" height="50" rx="6" fill="${p.hex}" stroke="${INK}" stroke-width="0.6"/>`;
    s += `<text x="106" y="${64 + i * 62}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${p.id} ${p.name} ${p.hex}</text><text x="106" y="${82 + i * 62}" font-size="11" fill="${MUTED}" ${FONT}>${esc(use)}</text>`;
  });
  s += `<text x="14" y="310" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Warna efek ${B.gradeName ?? "Legendary"} (palet glow)</text>`;
  if (!B.glows.length) s += `<text x="14" y="336" font-size="11.5" fill="${MUTED}" ${FONT}>Tanpa glow: grade ${esc(B.gradeName)} hanya warna band + 1 aksen (ART.md §2.4).</text>`;
  const many = B.glows.length > 2;
  B.glows.forEach(([id, use], i) => {
    const gg = GLOW.find((q) => q.id === id);
    if (many) s += `<rect x="14" y="${322 + i * 15}" width="40" height="12" rx="3" fill="${gg.hex}" stroke="${INK}" stroke-width="0.6"/><text x="64" y="${332 + i * 15}" font-size="10.5" fill="${INK}" ${FONT}>${gg.id} — ${esc(use)}</text>`;
    else s += `<rect x="14" y="${322 + i * 30}" width="40" height="22" rx="4" fill="${gg.hex}" stroke="${INK}" stroke-width="0.6"/><text x="64" y="${338 + i * 30}" font-size="11" fill="${INK}" ${FONT}>${gg.id} ${gg.name} ${gg.hex} — ${esc(use)}</text>`;
  });
  s += `<text x="14" y="${ch - 14}" font-size="10.5" fill="${MUTED}" ${FONT}>Bukan warna port (kuning, hijau, biru tua, merah, arang; ART.md §4).</text>`;
  return s;
};
function bandIdentity(B) {
  const N = `${B.name} — kartu identitas (${B.kind ?? "band legendaris"} · ${B.theme})`;
  titlePart(N, B.identitySub ?? `Band fiktif orisinal (GDD 16.1, D13, D14) · tema ${B.city} (GDD 6)`);
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g), r1 = 96, r2 = r1 + ch + g;
  let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>LOGO</text>`;
  s += B.logo(170, 220, 105) + B.logo(380, 140, 34, true) + B.logo(380, 300, 34);
  B.logoNote.forEach((l, i) => (s += `<text x="14" y="${ch - 30 + i * 16}" font-size="11" fill="${MUTED}" ${FONT}>${esc(l)}</text>`));
  part(N, "Logo", col(0), r1, cw, ch, s);
  textCell(N, "Identitas", col(1), r1, cw, ch, "IDENTITAS", B.identity);
  part(N, "Palet", col(2), r1, cw, ch, swatchCell(B, cw, ch));
  textCell(N, "Cek nama", col(3), r1, cw, ch, "CEK NAMA (pencarian web 2026-12-09)", B.nameCheck);
  const lineup = B.members.flatMap((m, i) => translate(m.build(), [(i - (B.members.length - 1) / 2) * 5.2, 0, 0]));
  part(N, "Formasi", col(0), r2, cw * 2 + g, ch, fitCell(lineup, "front", 0, 0, cw * 2 + g, ch, { title: `FORMASI · depan (${B.members.map((m) => m.name).join(", ")})` }));
  part(N, "Alat legendaris", col(2), r2, cw, ch, fitCell(B.legend(), "q34", 0, 0, cw, ch, { title: B.glows.length ? `ALAT ${(B.gradeWord ?? "legendaris").toUpperCase()} · efek nyala` : `ALAT ${(B.gradeWord ?? "").toUpperCase()} · 3/4 (tanpa glow)`, dark: B.glows.length > 0 }));
  part(N, "Pajangan", col(3), r2, cw, ch, fitCell(B.display(), "q34", 0, 0, cw, ch, { title: "PAJANGAN LUAR STUDIO · 3/4" }));
  return N;
}
function bandMembers(B) {
  const N = `${B.name} — anggota (kostum depan & belakang, proporsi R15)`;
  titlePart(N, "Figur R15 (15 bagian) setinggi ±5 stud · kulit abu netral, kepala tanpa wajah · satu ciri visual kuat per anggota · grid 1 stud");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g);
  B.members.forEach((m, i) => {
    const prims = m.build();
    part(N, `${m.name} · depan`, col(i), 96, cw, ch, fitCell(prims, "front", 0, 0, cw, ch, { title: `${m.name.toUpperCase()} · ${m.role} · depan`, sub: `ciri: ${m.trait}`, gridStep: 1, dimsOn: true }));
    part(N, `${m.name} · belakang`, col(i), 96 + ch + g, cw, ch, fitCell(prims, "back", 0, 0, cw, ch, { title: `${m.name.toUpperCase()} · belakang`, gridStep: 1, dimsOn: true }));
  });
  return N;
}
function bandLegendarySheet(B) {
  const N = `${B.mesh} — tier Legendary`;
  titlePart(N, "Legendary = di atas T5 (D14): bentuk khas band + satu efek tanda tangan. Denyut, cahaya, dan partikel diatur kode/config. Port di posisi sama.");
  const cw = 364, ch = 420, g = 12, x = (i) => 24 + i * (cw + g);
  const cells = [
    [B.compareT5[0], B.compareT5[1], B.compareT5[2], "q34", true],
    ["LEGENDARY · efek nyala", B.effectShort, B.legend(), "q34", true],
    ["LEGENDARY · efek nyala · depan", "", B.legend(), "front", true],
    ["LEGENDARY · efek mati", "uji siluet: bentuk tetap khas tanpa efek", B.inst(), "q34", false],
  ];
  cells.forEach(([t, sub, prims, v, dark], i) => part(N, t, x(i), 96, cw, ch, fitCell(prims, v, 0, 0, cw, ch, { title: t, sub, dark })));
  textCell(N, "Efek tanda tangan", x(4), 96, cw, ch, `EFEK TANDA TANGAN: "${B.effectName}"`, B.effectLines);
  return N;
}
function bandSilhouette(B) {
  const w = B.gradeWord ?? "legendaris";
  return silhouetteGeneric(`Uji siluet — ${B.name} (anggota + alat ${w} vs T5 biasa)`,
    B.gradeName === "Rare"
      ? "Hitam polos. Rare boleh bersiluet sama dengan arketipe dasarnya (pembeda = warna band + 1 aksen; ART.md §2.4, D17); dicek tetap terbaca sebagai alatnya. Baris 1–2: ukuran HP (1 stud = 14 px). Baris 3: diperbesar (1 stud = 40 px)."
      : `Hitam polos. Alat ${w} dengan efek mati harus terbedakan dari alat T5 biasa (ART.md §6, ${B.gradeName === "Mythical" || B.gradeName === "Epic" ? "§2.4, D16" : "D14"}). Baris 1–2: ukuran HP (1 stud = 14 px). Baris 3: diperbesar (1 stud = 40 px).`, [
      ...B.members.map((m) => [m.name, m.build()]),
      [B.gradeName === "Rare" ? "Rare" : `${w[0].toUpperCase() + w.slice(1)} (efek mati)`, B.inst()],
      ...B.silCompare,
      ["Pajangan + alat", B.display()],
    ]);
}
function writeBand(B) {
  const dir = `legendary/${B.id}`;
  write(`${dir}/${B.id}_identity.svg`, composeSheet(bandIdentity(B), 1920, 1000));
  write(`${dir}/${B.id}_members.svg`, composeSheet(bandMembers(B), 1920, 1000));
  write(`${dir}/${B.mesh}_sheet.svg`, B.instSheet());
  write(`${dir}/${B.mesh}_legendary.svg`, composeSheet(bandLegendarySheet(B), 1920, 540));
  write(`${dir}/${B.id}_silhouette.svg`, composeSheet(bandSilhouette(B), 1920, 780));
}

// ---------------------------------------------------------------- JAZZ: Lantern Quarter
function lanternMic() {
  const p = [
    cyl("Konektor", C.P03, { base: [0, 0, 0], len: 0.12, r0: 0.075, seg: 8 }),
    cyl("Batang", C.P01, { base: [0, 0.12, 0], len: 0.2, r0: 0.06, seg: 8 }),
    box("Palang yoke", C.P03, [-0.26, 0.3, -0.04], [0.26, 0.34, 0.04]),
    box("Lengan yoke", C.P03, [-0.26, 0.34, -0.04], [-0.21, 0.64, 0.04]),
    box("Lengan yoke", C.P03, [0.21, 0.34, -0.04], [0.26, 0.64, 0.04]),
    cyl("Kenop yoke", C.P04, { axis: "x", base: [-0.32, 0.54, 0], len: 0.06, r0: 0.05, seg: 8 }),
    cyl("Kenop yoke", C.P04, { axis: "x", base: [0.26, 0.54, 0], len: 0.06, r0: 0.05, seg: 8 }),
    cyl("Tutup bawah", C.P14, { base: [0, 0.34, 0], len: 0.06, r0: 0.175, seg: 8 }),
    cyl("Kisi (grille)", C.P03, { base: [0, 0.4, 0], len: 0.28, r0: 0.15, seg: 8 }),
    cyl("Tutup atas", C.P14, { base: [0, 0.68, 0], len: 0.09, r0: 0.18, r1: 0.08, seg: 8 }),
    ball("Finial", C.P04, { center: [0, 0.8, 0], r: 0.045, seg: 6, rings: 3 }),
  ];
  for (let i = 0; i < 8; i++) {
    const a = ((i + 0.5) / 8) * Math.PI * 2, r = 0.165;
    p.push(wrap(beam("Jeruji lentera", C.P04, [r * Math.cos(a), 0.4, r * Math.sin(a)], [r * Math.cos(a), 0.68, r * Math.sin(a)], 0.022)));
  }
  return p;
}
const lanternLegend = () => [
  ...lanternMic(),
  glow(cyl("Cahaya lentera (_Glow)", G.G00, { base: [0, 0.44, 0], len: 0.2, r0: 0.1, seg: 8 })),
  ...ringGlowY("Cincin asap (_Glow2)", G.G02, [0, 0.37, 0], 0.2),
  ...ringGlowY("Cincin asap (_Glow2)", G.G02, [0, 0.7, 0], 0.2),
];
function lanternLogo(cx, cy, R, dark = false) {
  let s = dark ? `<rect x="${cx - R * 1.4}" y="${cy - R * 1.4}" width="${R * 2.8}" height="${R * 2.8}" rx="12" fill="#1B1A24"/>` : "";
  s += `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${C.P14}"/>`;
  const w = R * 0.5, h = R * 0.7;
  s += `<path d="M ${f1(cx - w * 0.75)} ${f1(cy - h * 0.45)} L ${f1(cx)} ${f1(cy - h * 0.95)} L ${f1(cx + w * 0.75)} ${f1(cy - h * 0.45)} Z" fill="${C.P04}"/>`;
  s += `<rect x="${f1(cx - w / 2)}" y="${f1(cy - h * 0.42)}" width="${f1(w)}" height="${f1(h * 0.95)}" rx="${f1(R * 0.06)}" fill="${C.P04}"/>`;
  for (const k of [-0.25, 0, 0.25]) s += `<rect x="${f1(cx + k * w - R * 0.03)}" y="${f1(cy - h * 0.34)}" width="${f1(R * 0.06)}" height="${f1(h * 0.8)}" fill="${C.P14}"/>`;
  s += `<rect x="${f1(cx - w * 0.7)}" y="${f1(cy + h * 0.53)}" width="${f1(w * 1.4)}" height="${f1(R * 0.1)}" fill="${C.P03}"/>`;
  s += `<circle cx="${cx}" cy="${f1(cy - h * 1.05)}" r="${f1(R * 0.08)}" fill="none" stroke="${C.P04}" stroke-width="${f1(R * 0.04)}"/>`;
  return s;
}
const LANTERN = {
  id: "lantern-quarter", name: "Lantern Quarter", theme: "Jazz", city: "Kota Jazz", accent: C.P14,
  mesh: "SM_Mic_Legend_LanternQuarter",
  palette: [["P14", "warna utama (aksen pedestal)"], ["P11", "warna kedua"], ["P04", "terang hangat"], ["P03", "logam"]],
  glows: [["G00", "cahaya lentera di dalam kisi"], ["G02", "cincin asap"]],
  logo: lanternLogo, logoNote: ["Cakram indigo + lentera krem bergaris (kisi mic).", "Tanpa huruf; terbaca di ukuran ikon (kanan)."],
  identity: [
    "Nama: LANTERN QUARTER",
    "Genre: cool jazz / jazz lounge",
    "Era inspirasi: akhir 50-an – 60-an (nuansa saja).",
    "",
    "Lore: Kuartet yang dulu bermain tiap malam di sebuah",
    "  klub bawah tanah fiktif bernama The Quarter. Klub itu",
    "  diterangi satu lentera di atas panggung. Konon mic",
    "  lentera mereka hanya mau dipakai di studio yang",
    "  sunyinya terdengar.",
    "",
    "Anggota: Marlo (vokal), Ives (piano),",
    "  Saul (bass), Tova (drum).",
    "Alat legendaris: mic lentera vintage, merek fiktif",
    "  Solstice Pro (ART.md §2.3), tanpa logo/teks.",
  ],
  nameCheck: [
    "\"Lantern Quarter\" band: tidak ada band atau merek",
    "  dengan nama itu. Terdekat: Lantern (band rock",
    "  Philadelphia), Lanterns on the Lake: nama berbeda.",
    "Cadangan (juga bersih): Indigo Parlor. Terdekat:",
    "  Indigo Swing, Indigo Thursday: nama berbeda.",
    "Nama anggota = nama panggung fiktif, satu kata.",
    "Rincian: art/concept/legendary/NAME_CHECK.md.",
    "",
    "Aturan: tidak meniru band nyata (nama, logo, kostum",
    "  ikonik, riasan, formasi, pose). Tanpa wajah.",
  ],
  members: [
    { name: "Marlo", role: "vokal", trait: "gaun panjang teal + stola krem",
      build() {
        const p = r15({ shirt: C.P11, forearm: AVATAR_GREY, pants: C.P11, shoes: C.P00 });
        p.push(cyl("Gaun panjang", C.P11, { base: [0, 0.22, 0], len: 2.2, r0: 1.3, r1: 0.98, seg: 10 }));
        p.push(wrap(box("Stola", C.P04, [-1.08, 3.55, -0.56], [1.08, 4.02, 0.56])));
        for (const s of [-1, 1]) p.push(box("Ujung stola", C.P04, s < 0 ? [-2.08, 2.6, -0.3] : [2, 2.6, -0.3], s < 0 ? [-2, 3.6, 0.3] : [2.08, 3.6, 0.3]));
        p.push(cyl("Rambut", C.P00, { base: [0, 4.6, 0], len: 0.42, r0: 0.63, r1: 0.5, seg: 10 }));
        p.push(ball("Sanggul", C.P00, { center: [0, 4.75, -0.62], r: 0.32, seg: 8, rings: 4 }));
        return p;
      } },
    { name: "Ives", role: "piano", trait: "jas indigo + dasi kupu-kupu krem besar",
      build() {
        const p = r15({ shirt: C.P14, pants: C.P14, shoes: C.P00 });
        p.push(box("Kemeja", C.P15, [-0.24, 2.9, 0.5], [0.24, 3.98, 0.51]));
        p.push(prism("Dasi kupu-kupu", C.P04, [[-0.06, 3.76], [-0.62, 3.58], [-0.62, 4.06], [-0.06, 3.88]], 0.5, 0.6), prism("Dasi kupu-kupu", C.P04, [[0.06, 3.76], [0.62, 3.58], [0.62, 4.06], [0.06, 3.88]], 0.5, 0.6));
        p.push(box("Simpul dasi", C.P04, [-0.08, 3.72, 0.5], [0.08, 3.92, 0.63]));
        p.push(box("Saputangan saku", C.P04, [-0.82, 3.35, 0.5], [-0.55, 3.5, 0.52]));
        for (const y of [2.6, 2.85]) p.push(box("Kancing jas", C.P03, [-0.34, y, 0.5], [-0.24, y + 0.1, 0.53]), box("Kancing jas", C.P03, [0.24, y, 0.5], [0.34, y + 0.1, 0.53]));
        p.push(box("Belahan jas", C.P00, [-0.05, 2.4, -0.53], [0.05, 3.2, -0.5]));
        p.push(cyl("Rambut", C.P00, { base: [0, 4.65, 0], len: 0.36, r0: 0.63, r1: 0.48, seg: 10 }));
        return p;
      } },
    { name: "Saul", role: "bass", trait: "kerah tinggi arang + baret walnut",
      build() {
        const p = r15({ shirt: C.P00, pants: C.P07, shoes: C.P07 });
        p.push(cyl("Kerah tinggi", C.P00, { base: [0, 3.95, 0], len: 0.3, r0: 0.5, seg: 10 }));
        p.push(cyl("Baret", C.P07, { base: [0.12, 4.88, 0.04], len: 0.16, r0: 0.74, r1: 0.6, seg: 10 }));
        p.push(cyl("Pentil baret", C.P07, { base: [0.12, 5.04, 0.04], len: 0.08, r0: 0.05, seg: 6 }));
        p.push(wrap(box("Sabuk", C.P01, [-1.02, 2.0, -0.52], [1.02, 2.15, 0.52])));
        return p;
      } },
    { name: "Tova", role: "drum", trait: "kemeja kotak krem-teal + suspender",
      build() {
        const p = r15({ shirt: C.P04, forearm: AVATAR_GREY, pants: C.P01, shoes: C.P00 });
        for (const y of [2.75, 3.25, 3.75]) p.push(wrap(box("Kotak (horizontal)", C.P11, [-1.01, y, -0.51], [1.01, y + 0.1, 0.51])));
        for (const z of [0.51, -0.52]) for (const x of [-0.72, -0.22, 0.28]) p.push(box("Kotak (vertikal)", C.P11, [x, 2.4, z], [x + 0.1, 4.0, z + 0.01]));
        for (const z of [[0.5, 0.54], [-0.54, -0.5]]) for (const x of [-0.62, 0.47]) p.push(box("Suspender", C.P00, [x, 2.35, z[0]], [x + 0.15, 4.0, z[1]]));
        p.push(cyl("Rambut", C.P07, { base: [0, 4.6, 0], len: 0.45, r0: 0.63, r1: 0.5, seg: 10 }));
        return p;
      } },
  ],
  inst: lanternMic, legend: lanternLegend,
  // mic kecil: dipajang di atas tiang pendek (1,2 stud) agar sejajar mata di dalam vitrin
  display: () => [...displayPedestal(C.P14, { neck: false }), cyl("Tiang pajangan mic", C.P01, { base: [0, 1.3, 0], len: 1.2, r0: 0.06, seg: 8 }), ...translate(lanternMic(), [0, 2.5, 0])],
  instSheet: () => sheet({
    name: "SM_Mic_Legend_LanternQuarter — lembar orthografik",
    subtitle: "Mic kondenser vintage berbentuk lentera · kelas kecil · target 400–800 segitiga · pivot tengah bawah · 1 stud = 400 px, grid 0,1 stud",
    prims: lanternMic(), ports: MIC_PORTS, S: 400, gridStep: 0.1, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "mic", prims: lanternMic() }],
    notes: [
      "Mic legendaris Marlo: kepala berbentuk lentera",
      "  (kisi + 8 jeruji + tutup bersudut) di atas yoke.",
      "Beda dari mic dinamis biasa: tegak bersudut, bukan bola.",
      "Merek: Solstice Pro (fiktif, ART.md §2.3). Tanpa teks.",
      "Tinggi 0,84 stud · lebar 0,64 (yoke + kenop).",
      "PORT_out XLR di dasar, sama dengan SM_Mic_Dynamic.",
      "Dipasang di klip stand biasa (SM_MicStand).",
      "Hanya kosmetik: kualitas = mic T5 (GDD 16.2).",
    ],
    swatches: [{ id: "P14", part: "tutup atas & bawah" }, { id: "P03", part: "kisi, yoke, konektor" }, { id: "P04", part: "jeruji, kenop, finial" }, { id: "P01", part: "batang" }],
  }),
  compareT5: ["T5 PRO (mic biasa)", "pembanding: sci-fi neon violet/aqua", micTier(5)],
  effectName: "Asap lentera", effectShort: "cahaya lentera G00 + cincin asap G02",
  effectLines: [
    "Mesh glow (Neon), satu warna per mesh:",
    "  SM_Mic_Legend_LanternQuarter_Glow = G00",
    "    (inti cahaya di dalam kisi)",
    "  SM_Mic_Legend_LanternQuarter_Glow2 = G02",
    "    (cincin atas & bawah kisi)",
    "Kode: inti berkedip pelan seperti api lilin",
    "  (redup-terang ±2 dtk, acak kecil).",
    "Partikel: asap tipis G02 berpilin naik dari",
    "  tutup atas (sedikit, mati di mode hemat).",
    "Beda dari T5: bentuk lentera + cahaya hangat",
    "  di dalam, bukan cincin aqua di kepala bola.",
    "Tidak ada warna port (ART.md §4).",
  ],
  silCompare: [["Mic T5", micTier(5).filter((q) => !q.glow)], ["Mic T2", micDynamic()]],
};

// ---------------------------------------------------------------- ELEKTRONIK: Neon Abacus
const ABACUS = { W: 0.8, front: 0.4, back: -0.4 };
const ABACUS_PANEL = { front: 0.08, back: -0.35, yF: 0.14, yB: 0.3 };
function abacusSynth() {
  const { W, front, back } = ABACUS;
  const S2 = slopeOf(ABACUS_PANEL);
  // profil cembung → semua muka dipakai untuk urutan gambar (prisma non-cembung hanya memakai tutup ujung)
  const convexX = (...a) => { const q = prismX(...a); delete q.sepFaces; return q; };
  const fin = [[back - 0.02, 0], [front + 0.02, 0], [front + 0.02, 0.16], [back + 0.06, 0.52], [back - 0.02, 0.52]];
  const p = [
    convexX("Badan", C.P00, [[back, 0.03], [0.08, 0.03], [0.08, 0.14], [back + 0.05, 0.3], [back, 0.3]], -W, W),
    box("Rak tuts", C.P00, [-W, 0.03, 0.08], [W, 0.1, front]),
    convexX("Sirip ujung", C.P03, fin, -W - 0.05, -W),
    convexX("Sirip ujung", C.P03, fin, W, W + 0.05),
    slab("Panel kontrol", C.P11, S2.on(-W + 0.02, S2.L / 2, 0.004), S2.on(W - 0.02, S2.L / 2, 0.004), S2.L - 0.04, 0.008, S2.n),
    box("Pelat port belakang", C.P01, [-0.6, 0.06, back - 0.012], [0.6, 0.26, back]),
    ...[-0.65, 0.65].flatMap((x) => [-0.3, 0.3].map((z) => box("Kaki", C.P01, [x - 0.05, 0, z - 0.04], [x + 0.05, 0.03, z + 0.04]))),
  ];
  // tuts 2 oktaf di rak depan
  const n = 15, kx0 = -0.72, kw = 1.44 / n;
  for (let i = 0; i < n; i++) p.push(box("Tuts putih", C.P15, [kx0 + i * kw + 0.004, 0.1, 0.11], [kx0 + (i + 1) * kw - 0.004, 0.125, front - 0.01]));
  for (let i = 0; i < n - 1; i++) if (![2, 6, 9, 13].includes(i)) p.push(box("Tuts hitam", C.P00, [kx0 + (i + 1) * kw - 0.022, 0.125, 0.2], [kx0 + (i + 1) * kw + 0.022, 0.15, front - 0.01]));
  // abakus: 4 rel dengan manik
  const beads = [[-0.6, -0.48, -0.2], [-0.52, -0.3, -0.1, 0.05], [-0.62, -0.4, -0.05], [-0.56, -0.36, -0.22, 0.0]];
  [0.1, 0.18, 0.26, 0.34].forEach((s, r) => {
    p.push(beam("Rel abakus", C.P03, S2.on(-0.7, s, 0.02), S2.on(0.15, s, 0.02), 0.012));
    for (const x of beads[r]) p.push(ball("Manik abakus", C.P09, { center: S2.on(x, s, 0.02), r: 0.032, seg: 6, rings: 3 }));
  });
  for (const x of [0.32, 0.48, 0.64]) for (const s of [0.14, 0.3]) {
    p.push(beam("Kenop", C.P15, S2.on(x, s, 0.008), S2.on(x, s, 0.05), 0.06));
    p.push(beam("Penunjuk kenop", C.P09, S2.on(x, s, 0.05), S2.on(x, s, 0.056), 0.016));
  }
  return p;
}
const ABACUS_PORTS = [
  { id: "out", connector: "TRS_QUARTER", signal: "LINE", p: [-0.3, 0.16, ABACUS.back - 0.012], n: [0, 0, -1], showEdge: false },
  { id: "power", connector: "POWER", signal: "POWER", p: [0.3, 0.16, ABACUS.back - 0.012], n: [0, 0, -1], showEdge: false },
];
function abacusLegend() {
  const S2 = slopeOf(ABACUS_PANEL);
  const wave = [];
  for (let i = 0; i < 14; i++) {
    const x0 = -0.7 + i * 0.1, x1 = x0 + 0.1;
    wave.push(glowBeam("Gelombang sinus (_Glow)", G.G01, S2.on(x0, 0.04 + 0.025 * Math.sin(x0 * 9), 0.014), S2.on(x1, 0.04 + 0.025 * Math.sin(x1 * 9), 0.014), 0.016));
  }
  return [...asGlow(abacusSynth(), "Manik abakus", G.G03).map((q) => (q.part === "Manik abakus (_Glow)" ? { ...q, part: "Manik abakus (_Glow2)" } : q)), ...wave];
}
function abacusLogo(cx, cy, R, dark = false) {
  let s = dark ? `<rect x="${cx - R * 1.4}" y="${cy - R * 1.4}" width="${R * 2.8}" height="${R * 2.8}" rx="12" fill="#1B1A24"/>` : "";
  s += `<rect x="${f1(cx - R)}" y="${f1(cy - R)}" width="${f1(2 * R)}" height="${f1(2 * R)}" rx="${f1(R * 0.28)}" fill="${C.P00}"/>`;
  const rows = [[-0.55, -0.2, 0.15], [-0.4, 0.3], [-0.6, -0.3, 0.0, 0.5]];
  rows.forEach((bs, i) => {
    const y = cy + (i - 1) * R * 0.55;
    s += `<rect x="${f1(cx - R * 0.78)}" y="${f1(y - R * 0.03)}" width="${f1(R * 1.56)}" height="${f1(R * 0.06)}" fill="${C.P15}"/>`;
    for (const b of bs) s += `<circle cx="${f1(cx + b * R)}" cy="${f1(y)}" r="${f1(R * 0.13)}" fill="${i === 1 ? C.P09 : C.P11}"/>`;
  });
  return s;
}
const NEON_ABACUS = {
  id: "neon-abacus", name: "Neon Abacus", theme: "Elektronik", city: "Kota Elektronik", accent: C.P11,
  mesh: "SM_Synth_Legend_NeonAbacus",
  palette: [["P11", "warna utama (aksen pedestal)"], ["P00", "dasar gelap"], ["P15", "terang"], ["P09", "aksen manik"]],
  glows: [["G01", "gelombang sinus di panel"], ["G03", "manik abakus menyala"]],
  logo: abacusLogo, logoNote: ["Kotak arang + 3 rel abakus dengan manik teal/merah.", "Tanpa huruf; terbaca di ukuran ikon (kanan)."],
  identity: [
    "Nama: NEON ABACUS",
    "Genre: synth-pop / electro",
    "Era inspirasi: awal 80-an (nuansa saja).",
    "",
    "Lore: Trio yang bertemu di sebuah toko kalkulator",
    "  bekas dan merakit synth pertama mereka dari",
    "  abakus rusak. Mereka menghitung ketukan dengan",
    "  manik, bukan metronom. Lagu mereka tidak pernah",
    "  diputar dua kali dengan urutan yang sama.",
    "",
    "Anggota: Kip (synth), Lume (synth & vokal),",
    "  Pell (drum machine).",
    "Alat legendaris: synth abakus, merek fiktif",
    "  Ohmwerk (ART.md §2.3), tanpa logo/teks.",
  ],
  nameCheck: [
    "\"Neon Abacus\" band: tidak ada band atau merek",
    "  dengan nama itu. Terdekat: Neon (band Australia,",
    "  Inggris), Abacus (prog rock Jerman), The Brave",
    "  Little Abacus: nama berbeda.",
    "Dibuang: \"Polyglass\" (dipakai merek atap komersial).",
    "Nama anggota = nama panggung fiktif, satu kata.",
    "Rincian: art/concept/legendary/NAME_CHECK.md.",
    "",
    "Aturan: tidak meniru band nyata (nama, logo, kostum",
    "  ikonik, riasan, formasi, pose). Tanpa wajah, tanpa",
    "  helm penuh ala duo elektronik terkenal.",
  ],
  members: [
    { name: "Kip", role: "synth", trait: "jaket putih bahu kotak lebar + poni miring",
      build() {
        const p = r15({ shirt: C.P15, pants: C.P00, shoes: C.P15 });
        p.push(box("Bantalan bahu", C.P15, [-2.18, 3.72, -0.55], [-0.9, 4.18, 0.55]), box("Bantalan bahu", C.P15, [0.9, 3.72, -0.55], [2.18, 4.18, 0.55]));
        p.push(box("Kerah", C.P00, [-0.35, 3.75, 0.5], [0.35, 4.0, 0.53]));
        p.push(box("Rambut", C.P00, [-0.64, 4.62, -0.64], [0.64, 5.12, 0.64]));
        p.push(box("Poni miring", C.P00, [-0.7, 4.25, 0.2], [0.1, 5.0, 0.68]));
        return p;
      } },
    { name: "Lume", role: "synth & vokal", trait: "jumpsuit teal + pita visor hitam",
      build() {
        const p = r15({ shirt: C.P11, pants: C.P11, shoes: C.P00 });
        p.push(wrap(box("Sabuk", C.P00, [-1.02, 2.1, -0.52], [1.02, 2.3, 0.52])));
        p.push(box("Ritsleting", C.P03, [-0.04, 2.4, 0.5], [0.04, 4.0, 0.52]));
        p.push(wrap(box("Pita visor", C.P00, [-0.64, 4.42, -0.1], [0.64, 4.64, 0.66])));
        p.push(cyl("Rambut", C.P15, { base: [0, 4.65, 0], len: 0.4, r0: 0.63, r1: 0.45, seg: 10 }));
        return p;
      } },
    { name: "Pell", role: "drum machine", trait: "headphone besar di leher + sepatu merah",
      build() {
        const p = r15({ shirt: C.P01, pants: C.P00, shoes: C.P09 });
        for (const s of [-1, 1]) p.push(cyl("Cangkir headphone", C.P09, { axis: "x", base: [s < 0 ? -0.78 : 0.62, 3.9, 0.22], len: 0.16, r0: 0.24, seg: 10 }));
        p.push(box("Bando headphone", C.P00, [-0.66, 3.82, 0.48], [0.66, 3.92, 0.56]));
        p.push(box("Rompi", C.P00, [-1.02, 2.4, -0.52], [-0.2, 3.7, 0.52]), box("Rompi", C.P00, [0.2, 2.4, -0.52], [1.02, 3.7, 0.52]));
        p.push(cyl("Rambut", C.P09, { base: [0, 4.62, 0], len: 0.42, r0: 0.63, r1: 0.4, seg: 10 }));
        return p;
      } },
  ],
  inst: abacusSynth, legend: abacusLegend,
  display: () => pedestalWithFlat(abacusSynth(), C.P11),
  instSheet: () => sheet({
    name: "SM_Synth_Legend_NeonAbacus — lembar orthografik",
    subtitle: "Synth meja (perangkat synth, GDD 5.3) · kelas besar · target 800–2.000 segitiga · pivot tengah bawah · 1 stud = 140 px, grid 0,1 stud",
    prims: abacusSynth(), ports: ABACUS_PORTS, S: 140, gridStep: 0.1, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "synth", prims: abacusSynth() }],
    notes: [
      "Synth legendaris Neon Abacus: 2 oktaf tuts di rak depan,",
      "  4 rel 'abakus' bermanik di panel miring, 6 kenop.",
      "Sirip logam tinggi di kedua ujung: siluet beda dari mixer.",
      "Merek: Ohmwerk (fiktif, ART.md §2.3). Tanpa teks.",
      "Badan 1,70 × 0,52 × 0,84 stud (termasuk sirip).",
      "Port belakang: out TRS (LINE), power. Port synth biasa",
      "  belum ada di config (M2): posisi ini usulan.",
      "Hanya kosmetik: kualitas = synth T5 (GDD 16.2).",
    ],
    swatches: [{ id: "P00", part: "badan, tuts hitam" }, { id: "P11", part: "panel kontrol" }, { id: "P03", part: "sirip, rel" }, { id: "P09", part: "manik, penunjuk kenop" }, { id: "P15", part: "tuts putih, kenop" }, { id: "P01", part: "pelat port, kaki" }],
  }),
  compareT5: ["T5 PRO (mixer 4ch biasa)", "pembanding terdekat: belum ada synth T5", mixerTier(5)],
  effectName: "Sinus", effectShort: "gelombang sinus G01 + manik G03",
  effectLines: [
    "Mesh glow (Neon), satu warna per mesh:",
    "  SM_Synth_Legend_NeonAbacus_Glow = G01",
    "    (garis gelombang sinus di tepi panel)",
    "  SM_Synth_Legend_NeonAbacus_Glow2 = G03",
    "    (manik abakus)",
    "Kode: gelombang bergeser ke kanan mengikuti",
    "  tempo lagu; manik menyala satu per satu",
    "  seperti hitungan (1-2-3-4).",
    "Partikel: kotak piksel kecil G01 naik dari",
    "  sirip (sedikit, mati di mode hemat).",
    "Beda dari T5: sirip logam + manik, bukan pipi",
    "  neon violet. Tidak ada warna port.",
  ],
  silCompare: [["Mixer 4ch T5", mixerTier(5).filter((q) => !q.glow)], ["Mixer 2ch T5", mixer2Tier(5).filter((q) => !q.glow)], ["Power strip T5", powerTier(5).filter((q) => !q.glow)]],
};

// ---------------------------------------------------------------- POP: Starling Avenue
const starlingBody = [[-0.1, 0], [0.2, 0], [0.36, 0.06], [0.48, 0.18], [0.53, 0.36], [0.5, 0.55], [0.42, 0.68], [0.41, 0.8],
  [0.56, 1.08], [0.64, 1.36], [0.46, 1.22], [0.3, 1.1], [0.24, 0.96], [0.12, 0.92], [-0.12, 0.92], [-0.22, 0.98],
  [-0.36, 1.22], [-0.54, 1.5], [-0.58, 1.24], [-0.49, 1.02], [-0.44, 0.82], [-0.46, 0.66], [-0.53, 0.5], [-0.52, 0.28], [-0.44, 0.12], [-0.28, 0.03]];
const starlingGuard = [[-0.4, 0.3], [0.05, 0.16], [0.42, 0.3], [0.32, 0.5], [0.0, 0.4], [-0.32, 0.56]];
function starlingGuitar() {
  // headstock "bulu" dengan 3 takik di sisi kanan: orisinal
  const head = [[-0.07, 2.33], [0.07, 2.33], [0.12, 2.46], [0.06, 2.52], [0.14, 2.62], [0.08, 2.68], [0.15, 2.8], [-0.04, 2.94], [-0.11, 2.7], [-0.1, 2.45]];
  return [
    prism("Badan mutiara", C.P15, starlingBody, -0.07, 0.07),
    prism("Pickguard sapuan", C.P09, starlingGuard, 0.07, 0.08),
    ...[0.74, 0.58].map((y) => box("Pickup single", C.P03, [-0.11, y - 0.03, 0.07], [0.11, y + 0.03, 0.095])),
    box("Bridge", C.P03, [-0.14, 0.22, 0.08], [0.14, 0.29, 0.1]),
    ...[[0.28, 0.46], [0.36, 0.36]].map(([x, y]) => cyl("Kenop", C.P03, { axis: "z", base: [x, y, 0.08], len: 0.03, r0: 0.035, seg: 8 })),
    ...guitarNeck(head, [0, 1, 2, 3, 4, 5].map((i) => [-0.055, 2.42 + i * 0.075])),
  ];
}
function starlingLegend() {
  const trim = starlingGuard.map((a, i) => { const b = starlingGuard[(i + 1) % starlingGuard.length]; return glowBeam("Garis sapuan (_Glow)", G.G03, [a[0], a[1], 0.088], [b[0], b[1], 0.088], 0.018); });
  const stars = [[0.5, 1.2, 0.07], [-0.44, 1.3, 0.08], [-0.28, 0.72, 0.05]].map(([x, y, r]) => glow(prism("Bintang kilau (_Glow2)", G.G02, star4(x, y, r), 0.07, 0.082)));
  return [...starlingGuitar(), ...trim, ...stars];
}
function starlingLogo(cx, cy, R, dark = false) {
  let s = dark ? `<rect x="${cx - R * 1.4}" y="${cy - R * 1.4}" width="${R * 2.8}" height="${R * 2.8}" rx="12" fill="#1B1A24"/>` : "";
  s += `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${C.P09}"/>`;
  const pts = star4(0, 0, R * 0.62, R * 0.18).map(([x, y]) => `${f1(cx + x)},${f1(cy - y)}`).join(" ");
  s += `<polygon points="${pts}" fill="${C.P15}"/>`;
  s += `<path d="M ${f1(cx - R * 0.75)} ${f1(cy + R * 0.45)} Q ${f1(cx)} ${f1(cy + R * 0.85)} ${f1(cx + R * 0.75)} ${f1(cy + R * 0.3)}" fill="none" stroke="${C.P14}" stroke-width="${f1(R * 0.1)}" stroke-linecap="round"/>`;
  return s;
}
const STARLING = {
  id: "starling-avenue", name: "Starling Avenue", theme: "Pop", city: "Kota Pop", accent: C.P09,
  mesh: "SM_Guitar_Legend_StarlingAvenue",
  palette: [["P09", "warna utama (aksen pedestal)"], ["P15", "mutiara / terang"], ["P14", "warna kedua"], ["P03", "metalik"]],
  glows: [["G03", "garis sapuan pickguard"], ["G02", "bintang kilau"]],
  logo: starlingLogo, logoNote: ["Cakram merah + bintang kilau 4 sudut + sapuan indigo.", "Tanpa huruf; terbaca di ukuran ikon (kanan)."],
  identity: [
    "Nama: STARLING AVENUE",
    "Genre: pop / dance-pop",
    "Era inspirasi: akhir 90-an – 2000-an (nuansa saja).",
    "",
    "Lore: Empat teman satu jalan fiktif, Starling Avenue,",
    "  yang dulu latihan koreografi di atap gedung. Konser",
    "  pertama mereka diadakan di jalan itu sendiri.",
    "  Sejak itu, setiap tur dimulai dari studio kecil",
    "  di jalan yang sama.",
    "",
    "Anggota: Juno (vokal utama), Remy (vokal),",
    "  Tali (vokal & keys), Nico (gitar).",
    "Alat legendaris: gitar tanda tangan Nico (S-style),",
    "  merek fiktif Bluefret (ART.md §2.3), tanpa logo/teks.",
  ],
  nameCheck: [
    "\"Starling Avenue\" band: tidak ada band atau merek",
    "  dengan nama itu. Terdekat: Starling (LA), Starling",
    "  Electric, Starling Arrow, The Starling Band, Banded",
    "  Starling: nama berbeda.",
    "Cadangan (juga bersih): Sugar Satellite. Terdekat:",
    "  Sun Satellite, Sugar (band AS): nama berbeda.",
    "Nama anggota = nama panggung fiktif, satu kata.",
    "Rincian: art/concept/legendary/NAME_CHECK.md.",
    "",
    "Aturan: tidak meniru grup pop nyata (nama, logo,",
    "  kostum ikonik, formasi, pose). Tanpa wajah.",
  ],
  members: [
    { name: "Juno", role: "vokal utama", trait: "jaket perak menggembung",
      build() {
        const p = r15({ shirt: C.P03, pants: C.P14, shoes: C.P15 });
        p.push(box("Jaket gembung", C.P03, [-1.14, 2.3, -0.64], [1.14, 4.06, 0.64]));
        p.push(box("Lengan gembung", C.P03, [-2.14, 2.9, -0.62], [-0.98, 4.1, 0.62]), box("Lengan gembung", C.P03, [0.98, 2.9, -0.62], [2.14, 4.1, 0.62]));
        for (const y of [2.85, 3.45]) p.push(wrap(box("Jahitan gembung", C.P02, [-1.15, y, -0.65], [1.15, y + 0.05, 0.65])));
        p.push(box("Rambut panjang", C.P08, [-0.66, 3.6, -0.72], [0.66, 4.95, -0.2]));
        p.push(cyl("Rambut atas", C.P08, { base: [0, 4.7, 0], len: 0.35, r0: 0.66, r1: 0.5, seg: 10 }));
        return p;
      } },
    { name: "Remy", role: "vokal", trait: "hoodie merah dengan tudung",
      build() {
        const p = r15({ shirt: C.P09, pants: C.P14, shoes: C.P15 });
        p.push(box("Tudung", C.P09, [-0.62, 3.6, -0.9], [0.62, 4.45, -0.45]));
        p.push(box("Kantong depan", C.P07, [-0.6, 2.5, 0.5], [0.6, 2.95, 0.54]));
        for (const x of [-0.2, 0.15]) p.push(box("Tali hoodie", C.P15, [x, 3.3, 0.5], [x + 0.05, 3.95, 0.53]));
        p.push(cyl("Rambut", C.P00, { base: [0, 4.65, 0], len: 0.38, r0: 0.63, r1: 0.5, seg: 10 }));
        return p;
      } },
    { name: "Tali", role: "vokal & keys", trait: "dua sanggul tinggi + rok indigo",
      build() {
        const p = r15({ shirt: C.P15, forearm: AVATAR_GREY, pants: C.P14, shoes: C.P09 });
        p.push(cyl("Rok", C.P14, { base: [0, 1.6, 0], len: 0.8, r0: 1.22, r1: 1.02, seg: 10 }));
        p.push(cyl("Rambut", C.P07, { base: [0, 4.6, 0], len: 0.42, r0: 0.63, r1: 0.5, seg: 10 }));
        for (const x of [-0.5, 0.5]) p.push(ball("Sanggul", C.P07, { center: [x, 5.05, 0], r: 0.3, seg: 8, rings: 4 }));
        return p;
      } },
    { name: "Nico", role: "gitar (pemegang alat legendaris)", trait: "topi bucket indigo + rompi panjang",
      build() {
        const p = r15({ shirt: C.P14, pants: C.P04, shoes: C.P00, flare: 0.1 });
        p.push(box("Rompi panjang", C.P15, [-1.06, 1.4, -0.56], [-0.18, 4.0, 0.56]), box("Rompi panjang", C.P15, [0.18, 1.4, -0.56], [1.06, 4.0, 0.56]));
        p.push(box("Rompi panjang (belakang)", C.P15, [-1.06, 1.4, -0.58], [1.06, 4.0, -0.5]));
        p.push(cyl("Topi bucket", C.P14, { base: [0, 4.72, 0], len: 0.34, r0: 0.88, r1: 0.6, seg: 10 }));
        return p;
      } },
  ],
  inst: starlingGuitar, legend: starlingLegend,
  display: () => pedestalWith(starlingGuitar(), C.P09),
  instSheet: () => sheet({
    name: "SM_Guitar_Legend_StarlingAvenue — lembar orthografik",
    subtitle: "S-style (ART.md §2.2) · gitar tanda tangan Nico · kelas sedang · target 600–1.200 segitiga · pivot tengah bawah · 1 stud = 112 px, grid 0,25 stud",
    prims: starlingGuitar(), ports: GUITAR_PORTS, S: 112, gridStep: 0.25, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "gitar", prims: starlingGuitar() }],
    notes: [
      "Dasar S-style double-cut, tanduk dipanjangkan dan",
      "  disapu ke atas seperti sayap burung: siluet khas.",
      "Headstock 'bulu' dengan 3 takik (desain sendiri).",
      "Badan mutiara + pickguard sapuan merah.",
      "Merek: Bluefret (fiktif, ART.md §2.3). Tanpa teks.",
      "Tinggi 2,94 stud · lebar 1,22 · tebal 0,14 (+ leher).",
      "PORT_out sama dengan gitar biasa (satu config port).",
      "Hanya kosmetik: kualitas = gitar S T5 (GDD 16.2).",
    ],
    swatches: [{ id: "P15", part: "badan mutiara, nut" }, { id: "P09", part: "pickguard" }, { id: "P03", part: "pickup, bridge, kenop, tuner" }, { id: "P06", part: "leher, headstock" }, { id: "P07", part: "fretboard" }],
  }),
  compareT5: ["T5 PRO (S-style biasa)", "pembanding: sci-fi neon violet/aqua", guitarTier("SStyle", 5)],
  effectName: "Kilau", effectShort: "garis sapuan G03 + bintang kilau G02",
  effectLines: [
    "Mesh glow (Neon), satu warna per mesh:",
    "  SM_Guitar_Legend_StarlingAvenue_Glow = G03",
    "    (garis tepi pickguard sapuan)",
    "  SM_Guitar_Legend_StarlingAvenue_Glow2 = G02",
    "    (3 bintang kilau di sayap & badan)",
    "Kode: bintang berkelip bergantian; garis",
    "  sapuan menyala dari bawah ke atas (±1 dtk).",
    "Partikel: kilau kecil G03 berhamburan saat",
    "  dimainkan (sedikit, mati di mode hemat).",
    "Beda dari T5: badan mutiara + sayap, bukan",
    "  badan gelap bersirip. Tidak ada warna port.",
  ],
  silCompare: [["S T5", guitarTier("SStyle", 5).filter((q) => !q.glow)], ["T T5", guitarTier("TStyle", 5).filter((q) => !q.glow)], ["S T2", guitarS()], ["Copper Howl", howlGuitar()]],
};
const BANDS = [LANTERN, NEON_ABACUS, STARLING];

// ================================================================ grade band istimewa (GDD 16.0, ART.md §2.4, D16)
// Warna grade untuk label UI + aksen pajangan. Dipilih dengan jarak warna CIE76 ΔE ≥ 30 terhadap
// semua warna port (ART.md §4), cincin port, dan palet glow G00–G03; label selalu memuat nama grade.
export const GRADES = [
  { id: "rare", name: "Rare", label: "RARE", hex: "#3A9AD9", ink: "#1E1D22", word: "biru langit", supply: 5000, count: 25 },
  { id: "epic", name: "Epic", label: "EPIC", hex: "#B8D84A", ink: "#1E1D22", word: "limau", supply: 1500, count: 10 },
  { id: "legend", name: "Legendary", label: "LEGENDARY", hex: "#E07A1F", ink: "#1E1D22", word: "jingga", supply: 500, count: 4 },
  { id: "mythic", name: "Mythical", label: "MYTHICAL", hex: "#A3195B", ink: "#FAF6EF", word: "anggur", supply: 50, count: 1 },
];
const PORT_REF = [["XLR", "#FFC83D"], ["TS", "#3DBE5A"], ["TRS", "#2A3FA8"], ["SPEAKER", "#E0453A"], ["POWER", "#2B2B2B"], ["cincin", "#FAF6EF"], ["G00", G.G00], ["G01", G.G01], ["G02", G.G02], ["G03", G.G03]];
const toLab = (h) => {
  const c = hexToRgb(h).map((v) => v / 255).map((v) => (v > 0.04045 ? ((v + 0.055) / 1.055) ** 2.4 : v / 12.92));
  const [r, g, b] = c;
  const x = (r * 0.4124 + g * 0.3576 + b * 0.1805) / 0.95047, y = r * 0.2126 + g * 0.7152 + b * 0.0722, z = (r * 0.0193 + g * 0.1192 + b * 0.9505) / 1.08883;
  const f = (t) => (t > 0.008856 ? Math.cbrt(t) : 7.787 * t + 16 / 116);
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
};
const deltaE = (a, b) => { const p = toLab(a), q = toLab(b); return Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]); };
const relLum = (h) => { const [r, g, b] = hexToRgb(h).map((v) => v / 255).map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
const contrast = (a, b) => { const [x, y] = [relLum(a), relLum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
const gradeChip = (gr, x, y, w = 150, h = 34) =>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h / 2}" fill="${gr.hex}"/><text x="${x + w / 2}" y="${y + h / 2 + 5}" text-anchor="middle" font-size="15" font-weight="700" letter-spacing="1" fill="${gr.ink}" ${FONT}>${gr.label}</text>`;

// Contoh satu alat (S-style) di empat grade.
const sBodyEpic = [[-0.1, 0], [0.2, 0], [0.36, 0.06], [0.48, 0.18], [0.53, 0.36], [0.5, 0.55], [0.42, 0.68], [0.41, 0.8],
  [0.47, 0.98], [0.46, 1.16], [0.38, 1.21], [0.3, 1.1], [0.24, 0.96], [0.12, 0.92], [-0.12, 0.92], [-0.22, 0.98],
  [-0.3, 1.18], [-0.52, 1.44], [-0.47, 1.1], [-0.44, 0.82], [-0.46, 0.66], [-0.53, 0.5], [-0.52, 0.28], [-0.44, 0.12], [-0.28, 0.03]];
const S_GUARD = [[-0.3, 0.18], [0.1, 0.1], [0.38, 0.3], [0.36, 0.6], [0.22, 0.86], [0.1, 0.9], [-0.1, 0.9], [-0.3, 0.8], [-0.38, 0.5]];
function gradeRareGuitar() {
  return [...recolor(guitarS(), { [C.P11]: C.P08, [C.P04]: C.P00 }),
    prism("Aksen garis (1 aksen)", C.P15, [[-0.4, 0.2], [-0.36, 0.13], [0.44, 0.5], [0.4, 0.57]], 0.08, 0.086)];
}
function gradeEpicGuitar() {
  const base = guitarS();
  return [prism("Badan", C.P14, sBodyEpic, -0.07, 0.07), ...recolor(base.slice(1), { [C.P04]: C.P03 }),
    prism("Detail unik: tanduk sirip", C.P03, [[-0.3, 1.18], [-0.52, 1.44], [-0.4, 1.2]], 0.07, 0.082)];
}
const gradeEpicLegend = () => [...gradeEpicGuitar(), ...S_GUARD.map((a, i) => { const b = S_GUARD[(i + 1) % S_GUARD.length]; return glowBeam("Trim pickguard (_Glow)", G.G01, [a[0], a[1], 0.088], [b[0], b[1], 0.088], 0.018); })];
// Mythical: ilustrasi tingkat detail saja (bentuk final menunggu Gate 3).
const mythBody = [[0, 0], [0.32, 0.05], [0.55, 0.24], [0.62, 0.5], [0.52, 0.78], [0.3, 0.98], [0.14, 1.05], [0.2, 0.82], [0.3, 0.56],
  [0.22, 0.3], [0.0, 0.2], [-0.22, 0.3], [-0.3, 0.56], [-0.2, 0.82], [-0.14, 1.05], [-0.3, 0.98], [-0.52, 0.78], [-0.62, 0.5], [-0.55, 0.24], [-0.32, 0.05]];
function gradeMythGuitar() {
  const head = [[-0.07, 2.33], [0.07, 2.33], [0.16, 2.5], [0.06, 2.62], [0.18, 2.86], [0.0, 2.72], [-0.18, 2.86], [-0.06, 2.62], [-0.16, 2.5]];
  return [
    prism("Badan sabit ganda", C.P00, mythBody, -0.07, 0.07),
    prism("Inti", C.P14, [[-0.12, 0.36], [0.12, 0.36], [0.16, 0.6], [0, 0.78], [-0.16, 0.6]], -0.05, 0.08),
    box("Pickup", C.P03, [-0.1, 0.62, 0.08], [0.1, 0.68, 0.1]),
    box("Bridge", C.P03, [-0.12, 0.4, 0.08], [0.12, 0.46, 0.1]),
    ...guitarNeck(head, [0, 1, 2].flatMap((i) => [[-0.09, 2.42 + i * 0.09], [0.09, 2.42 + i * 0.09]]), 0.065),
  ];
}
const gradeMythLegend = () => [...gradeMythGuitar(),
  ...arcGlow("Busur luar (_Glow)", G.G02, [0, 0.55, 0.075], 0.66, -60, 240, 12, 0.02),
  glow(prism("Inti menyala (_Glow2)", G.G01, [[-0.08, 0.42], [0.08, 0.42], [0.11, 0.6], [0, 0.72], [-0.11, 0.6]], 0.08, 0.086)),
  ...ringGlow("Cincin melayang (_Glow3)", G.G00, [0, 1.7, -0.02], 0.28, 12, 0.02),
  glowBeam("Inlay fretboard (_Glow4)", G.G03, [0, 1.0, 0.097], [0, 2.28, 0.097], 0.022)];

function gradeSystemSheet() {
  const N = "Sistem grade — warna, label, dan alat per grade (Rare · Epic · Legendary · Mythical)";
  titlePart(N, "GDD 16.0, ART.md §2.4, D16 · grade = kelangkaan, terpisah dari tier studio T1–T5 · label selalu warna + nama grade (teks) · warna di UI & aksen pajangan, tidak di dekat port");
  const cw = 364, g = 12, x = (i) => 24 + i * (cw + g);
  // baris 1: kartu grade
  GRADES.forEach((gr, i) => {
    const near = PORT_REF.map(([k, v]) => [k, deltaE(gr.hex, v)]).sort((a, b) => a[1] - b[1]);
    let s = `<rect width="${cw}" height="290" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>${gradeChip(gr, 14, 14, 170, 38)}`;
    s += `<rect x="${cw - 104}" y="14" width="90" height="56" rx="6" fill="${gr.hex}" stroke="${INK}" stroke-width="0.6"/>`;
    [
      [`${gr.hex} · ${gr.word}`, 700], [`Teks label: ${gr.ink} · kontras ${contrast(gr.hex, gr.ink).toFixed(1)}:1`, 400],
      [`ΔE terdekat: ${near[0][0]} ${near[0][1].toFixed(0)}, ${near[1][0]} ${near[1][1].toFixed(0)} (min ≥ 30)`, 400],
      [`Jumlah band: ${gr.count} · pasokan per alat: ${gr.supply.toLocaleString("id-ID")}`, 400],
      [{ rare: "Alat: arketipe + warna band + 1 aksen, tanpa glow", epic: "Alat: arketipe + 1 detail unik + 1 mesh _Glow", legend: "Alat: bentuk khas + 1–2 glow + denyut/partikel (D14)", mythic: "Alat: bentuk unik + glow multi-mesh beranimasi" }[gr.id], 400],
      [{ rare: "Anggota: kit kostum bersama (ganti warna/aksesori)", epic: "Anggota: semi-unik, 1 bagian khusus per anggota", legend: "Anggota: unik", mythic: "Anggota: unik · pajangan khusus sendiri" }[gr.id], 400],
      [{ rare: "Mesh: SM_<Kategori>_Rare_<BandId>", epic: "Mesh: SM_<Kategori>_Epic_<BandId>", legend: "Mesh: SM_<Kategori>_Legend_<BandId>", mythic: "Mesh: SM_<Kategori>_Mythic_<BandId>" }[gr.id], 400],
    ].forEach(([t, w], k) => (s += `<text x="14" y="${92 + k * 26}" font-size="12" font-weight="${w}" fill="${INK}" ${FONT}>${esc(t)}</text>`));
    part(N, `Kartu ${gr.name}`, x(i), 96, cw, 290, s);
  });
  textCell(N, "Aturan warna", x(4), 96, cw, 290, "ATURAN WARNA GRADE", [
    "Jarak warna CIE76 ΔE ≥ 30 ke: port XLR, TS,",
    "  TRS, SPEAKER, POWER, cincin port #FAF6EF,",
    "  dan glow G00–G03 (dihitung generator).",
    "Ungu ditolak: ΔE 26 ke glow violet G02.",
    "Antar-grade: ΔE ≥ 60 (mudah dibedakan).",
    "Label = pil warna + NAMA GRADE (teks),",
    "  kontras teks ≥ 4,5:1 (WCAG AA).",
    "Dipakai di: label item, panel band, pelat",
    "  seri, aksen pajangan. Tidak di badan alat",
    "  dan tidak di dekat port.",
  ]);
  // baris 2–3: alat di 4 grade (+ T5 pembanding)
  const items = [
    ["T5 (TIER, bukan grade)", "S-style T5 biasa · pembanding", guitarTier("SStyle", 5).filter((q) => !q.glow), guitarTier("SStyle", 5), null],
    ["RARE", "warna band + 1 aksen garis · tanpa glow", gradeRareGuitar(), gradeRareGuitar(), GRADES[0]],
    ["EPIC", "tanduk sirip (1 detail unik) + 1 _Glow", gradeEpicGuitar(), gradeEpicLegend(), GRADES[1]],
    ["LEGENDARY", "contoh: Starling Avenue (D15)", starlingGuitar(), starlingLegend(), GRADES[2]],
    ["MYTHICAL", "ilustrasi saja · final di Gate 3", gradeMythGuitar(), gradeMythLegend(), GRADES[3]],
  ];
  const ch = 420, r2 = 96 + 290 + g, r3 = r2 + ch + g;
  items.forEach(([t, sub, off, on, gr], i) => {
    const addChip = (svg) => (gr ? svg + gradeChip(gr, cw - 130, 10, 116, 26).replace(/font-size="15"/, 'font-size="12"') : svg);
    part(N, `${t} · efek mati`, x(i), r2, cw, ch, addChip(fitCell(off, "q34", 0, 0, cw, ch, { title: `${t} · efek mati`, sub })));
    part(N, `${t} · efek nyala`, x(i), r3, cw, ch, addChip(fitCell(on, "q34", 0, 0, cw, ch, { title: `${t} · efek nyala`, dark: true, sub: gr ? "" : "neon sci-fi tier T5" })));
  });
  // baris 4: contoh pemakaian
  const r4 = r3 + ch + g, h4 = 300;
  let s = `<rect width="${cw * 2 + g}" height="${h4}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>CONTOH UI: KARTU ITEM &amp; PELAT SERI</text>`;
  GRADES.forEach((gr, i) => {
    const bx = 14 + i * 186;
    s += `<rect x="${bx}" y="40" width="174" height="150" rx="10" fill="#FBF9F5" stroke="${gr.hex}" stroke-width="3"/>`;
    s += gradeChip(gr, bx + 10, 50, 154, 28).replace(/font-size="15"/, 'font-size="12"');
    s += `<text x="${bx + 12}" y="104" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Nama alat band</text><text x="${bx + 12}" y="122" font-size="11" fill="${MUTED}" ${FONT}>Nama band</text>`;
    s += `<text x="${bx + 12}" y="150" font-size="13" font-weight="700" fill="${INK}" ${FONT}>#0012 / ${gr.supply.toLocaleString("id-ID")}</text>`;
    s += `<rect x="${bx}" y="204" width="174" height="64" rx="6" fill="${C.P03}" stroke="${C.P02}" stroke-width="2"/><rect x="${bx}" y="204" width="12" height="64" rx="3" fill="${gr.hex}"/>`;
    s += `<text x="${bx + 22}" y="226" font-size="11" font-weight="700" fill="${C.P00}" ${FONT}>${gr.label}</text><text x="${bx + 22}" y="254" font-size="16" font-weight="700" fill="${C.P00}" ${FONT}>#0012 / ${gr.supply}</text>`;
  });
  s += `<text x="14" y="${h4 - 12}" font-size="11" fill="${MUTED}" ${FONT}>Atas: kartu item di toko/koleksi. Bawah: pelat seri pajangan, dengan strip grade di kiri (SurfaceGui oleh kode).</text>`;
  part(N, "Contoh UI", x(0), r4, cw * 2 + g, h4, s);
  s = `<rect width="${cw}" height="${h4}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>PAJANGAN: AKSEN GRADE</text>`;
  s += fitCell([...displayPedestal(C.P09), box("Strip grade (_Grade)", GRADES[2].hex, [-0.42, 0.62, 1.29], [0.42, 0.68, 1.318])], "front", 0, 24, cw, h4 - 24, { title: "", pad: 30 }).replace(/<rect[^>]*\/>/, "");
  part(N, "Pajangan grade", x(2), r4, cw, h4, s);
  textCell(N, "Catatan pajangan", x(3), r4, cw * 2 + g, h4, "CATATAN", [
    "Rare, Epic, Legendary memakai SM_Display_Pedestal (D14). Cincin _Accent tetap warna band;",
    "  grade ditambahkan sebagai strip tipis _Grade di atas pelat seri (warna grade, oleh kode).",
    "Mythical memakai pajangan khusus sendiri (Gate 3), dengan warna anggur #A3195B.",
    "Mesh glow tetap satu warna palet glow per mesh (_Glow, _Glow2, ...). Mythical boleh ≥ 3 mesh.",
    "Semua grade lulus uji siluet dengan efek mati; Epic ke atas harus beda dari alat T5 biasa:",
    "  Epic lewat detail bentuk unik (contoh: tanduk sirip), bukan lewat warna saja.",
    "Rare boleh mirip siluet arketipe dasar (sengaja murah); pembedanya warna band + aksen.",
    "Angka pasokan & peluang dari config (GDD 16.0), disetel lewat playtest.",
  ]);
  return N;
}

// ---------------------------------------------------------------- kit kostum bersama (anggota band Rare)
// Slot warna: a = utama, b = kedua, c = aksen (diambil dari palet band). Semua bagian menempel di figur R15.
const SKIN = AVATAR_GREY;
const KIT_BASE = {
  kaus: { name: "Kaus + jins", build: (s) => r15({ shirt: s.a, forearm: SKIN, pants: s.b, shoes: s.c }) },
  kemeja: { name: "Kemeja + celana kain", build: (s) => [...r15({ shirt: s.a, pants: s.b, shoes: C.P00 }), box("Kerah", s.c, [-0.5, 3.8, 0.5], [0.5, 4.0, 0.53]), box("Plaket kancing", s.c, [-0.05, 2.4, 0.5], [0.05, 3.8, 0.52])] },
  cutbray: { name: "Lengan panjang + cutbray", build: (s) => [...r15({ shirt: s.a, pants: s.b, shoes: s.c, flare: 0.12 }), wrap(box("Garis lengan", s.c, [-2.02, 3.3, -0.5], [-1.02, 3.42, 0.5])), wrap(box("Garis lengan", s.c, [1.02, 3.3, -0.5], [2.02, 3.42, 0.5]))] },
  gaun: { name: "Atasan + rok panjang", build: (s) => [...r15({ shirt: s.a, forearm: SKIN, pants: s.b, shoes: s.c }), cyl("Rok panjang", s.b, { base: [0, 0.25, 0], len: 2.15, r0: 1.28, r1: 0.98, seg: 10 })] },
};
const KIT_HAIR = {
  pendek: { name: "Pendek", build: (h) => [cyl("Rambut pendek", h, { base: [0, 4.65, 0], len: 0.38, r0: 0.63, r1: 0.48, seg: 10 })] },
  panjang: { name: "Panjang", build: (h) => [cyl("Rambut atas", h, { base: [0, 4.7, 0], len: 0.35, r0: 0.65, r1: 0.5, seg: 10 }), box("Rambut panjang", h, [-0.63, 3.6, -0.7], [0.63, 4.9, -0.25])] },
  sanggul: { name: "Sanggul", build: (h) => [cyl("Rambut atas", h, { base: [0, 4.62, 0], len: 0.4, r0: 0.63, r1: 0.5, seg: 10 }), ball("Sanggul", h, { center: [0, 4.85, -0.6], r: 0.3, seg: 8, rings: 4 })] },
  kuncir: { name: "Kuncir", build: (h) => [cyl("Rambut atas", h, { base: [0, 4.62, 0], len: 0.4, r0: 0.63, r1: 0.5, seg: 10 }), beam("Kuncir", h, [0, 4.75, -0.6], [0, 3.7, -0.85], 0.22)] },
  mengembang: { name: "Mengembang", build: (h) => [ball("Rambut mengembang", h, { center: [0, 4.8, -0.05], r: 0.86, seg: 10, rings: 5, squash: 0.8 })] },
  poni: { name: "Poni miring", build: (h) => [box("Rambut", h, [-0.64, 4.62, -0.64], [0.64, 5.1, 0.64]), box("Poni miring", h, [-0.7, 4.3, 0.2], [0.15, 5.0, 0.68])] },
};
const KIT_HAT = {
  kupluk: { name: "Kupluk", build: (s) => [cyl("Kupluk", s.c, { base: [0, 4.6, 0], len: 0.5, r0: 0.66, r1: 0.42, seg: 10 }), wrap(cyl("Lipatan kupluk", s.b, { base: [0, 4.55, 0], len: 0.16, r0: 0.68, seg: 10 }))] },
  pet: { name: "Topi pet", build: (s) => [cyl("Topi pet", s.c, { base: [0, 4.75, 0], len: 0.32, r0: 0.66, r1: 0.5, seg: 10 }), box("Lidah topi", s.c, [-0.45, 4.75, 0.3], [0.45, 4.81, 1.0])] },
  bucket: { name: "Bucket", build: (s) => [cyl("Topi bucket", s.c, { base: [0, 4.72, 0], len: 0.34, r0: 0.88, r1: 0.6, seg: 10 })] },
  baret: { name: "Baret", build: (s) => [cyl("Baret", s.c, { base: [0.12, 4.88, 0.04], len: 0.16, r0: 0.74, r1: 0.6, seg: 10 })] },
};
const KIT_OUTER = {
  jaket: { name: "Jaket terbuka", build: (s) => [box("Jaket kiri", s.b, [-1.06, 2.3, -0.56], [-0.22, 4.04, 0.56]), box("Jaket kanan", s.b, [0.22, 2.3, -0.56], [1.06, 4.04, 0.56]), box("Jaket belakang", s.b, [-1.06, 2.3, -0.58], [1.06, 4.04, -0.5]),
    box("Lengan jaket", s.b, [-2.06, 2.2, -0.52], [-0.98, 4.06, 0.52]), box("Lengan jaket", s.b, [0.98, 2.2, -0.52], [2.06, 4.06, 0.52])] },
  rompi: { name: "Rompi", build: (s) => [box("Rompi kiri", s.b, [-1.04, 2.4, -0.53], [-0.2, 3.95, 0.53]), box("Rompi kanan", s.b, [0.2, 2.4, -0.53], [1.04, 3.95, 0.53]), box("Rompi belakang", s.b, [-1.04, 2.4, -0.55], [1.04, 3.95, -0.5])] },
  mantel: { name: "Mantel panjang", build: (s) => [box("Mantel kiri", s.b, [-1.08, 0.9, -0.58], [-0.1, 4.04, 0.58]), box("Mantel kanan", s.b, [0.1, 0.9, -0.58], [1.08, 4.04, 0.58]),
    box("Lengan mantel", s.b, [-2.06, 2.2, -0.52], [-0.98, 4.06, 0.52]), box("Lengan mantel", s.b, [0.98, 2.2, -0.52], [2.06, 4.06, 0.52])] },
  hoodie: { name: "Hoodie", build: (s) => [box("Badan hoodie", s.b, [-1.04, 2.3, -0.54], [1.04, 4.03, 0.54]), box("Tudung", s.b, [-0.62, 3.6, -0.9], [0.62, 4.42, -0.45]), box("Kantong", s.c, [-0.6, 2.5, 0.54], [0.6, 2.92, 0.58]),
    box("Lengan hoodie", s.b, [-2.04, 2.2, -0.5], [-1.0, 4.04, 0.5]), box("Lengan hoodie", s.b, [1.0, 2.2, -0.5], [2.04, 4.04, 0.5])] },
};
const KIT_ACC = {
  syal: { name: "Syal", build: (s) => [wrap(cyl("Syal", s.c, { base: [0, 3.9, 0], len: 0.24, r0: 0.66, seg: 10 })), box("Ujung syal", s.c, [0.3, 2.6, 0.52], [0.6, 3.92, 0.62])] },
  sabuk: { name: "Sabuk gesper", build: (s) => [wrap(box("Sabuk", C.P00, [-1.03, 2.05, -0.53], [1.03, 2.32, 0.53])), box("Gesper", s.c, [-0.18, 2.08, 0.53], [0.18, 2.3, 0.57])] },
  gelang: { name: "Gelang", build: (s) => [wrap(box("Gelang", s.c, [-2.03, 2.2, -0.49], [-1.01, 2.42, 0.49])), wrap(box("Gelang", s.c, [1.01, 2.2, -0.49], [2.03, 2.42, 0.49]))] },
  headphone: { name: "Headphone leher", build: (s) => [...[-1, 1].map((k) => cyl("Cangkir headphone", s.c, { axis: "x", base: [k < 0 ? -0.78 : 0.62, 3.9, 0.22], len: 0.16, r0: 0.24, seg: 10 })), box("Bando", C.P00, [-0.66, 3.82, 0.48], [0.66, 3.92, 0.56])] },
};
function kitMember({ base, hair, hairColor, hat, outer, acc = [] }, s) {
  return [...KIT_BASE[base].build(s), ...(outer ? KIT_OUTER[outer].build(s) : []), ...(hair ? KIT_HAIR[hair].build(hairColor) : []), ...(hat ? KIT_HAT[hat].build(s) : []), ...acc.flatMap((a) => KIT_ACC[a].build(s))];
}
const KIT_DEMO_SLOTS = { a: C.P04, b: C.P11, c: C.P08 };
function costumeKitSheet() {
  const N = "Kit kostum bersama — anggota band Rare (R15, ganti warna & bagian)";
  titlePart(N, "ART.md §2.4, D16 · 4 pakaian dasar + 18 bagian tukar · slot warna a (utama) / b (kedua) / c (aksen) dari palet band · rambut: warna rambut terpisah · kulit abu netral, tanpa wajah");
  const S = KIT_DEMO_SLOTS;
  const cw = 364, g = 12, x = (i) => 24 + i * (cw + g);
  Object.entries(KIT_BASE).forEach(([k, b], i) => part(N, `Dasar · ${b.name}`, x(i), 96, cw, 400, fitCell(b.build(S), "front", 0, 0, cw, 400, { title: `DASAR ${i + 1} · ${b.name}`, sub: `id: ${k}`, gridStep: 1 })));
  let sl = `<rect width="${cw}" height="400" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>SLOT WARNA (contoh)</text>`;
  [["a", "utama (atasan)", S.a], ["b", "kedua (bawahan, luaran)", S.b], ["c", "aksen (sepatu, topi, aksesori)", S.c]].forEach(([k, t, hx], i) => {
    sl += `<rect x="14" y="${40 + i * 56}" width="60" height="40" rx="6" fill="${hx}" stroke="${INK}" stroke-width="0.6"/><text x="86" y="${58 + i * 56}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>slot ${k}</text><text x="86" y="${74 + i * 56}" font-size="11" fill="${MUTED}" ${FONT}>${esc(t)}</text>`;
  });
  ["Warna slot = 3 warna dari palet band (T_Palette_512).", "Di Blender: setiap bagian = mesh terpisah, UV ke", "  sel palet; ganti warna = pindah UV / ubah", "  Color di Roblox (satu material per mesh).", "Rambut: P00, P01, P05, P07, P08, P15.", "Anggaran: figur + 3–4 bagian ≤ 1.500 segitiga."]
    .forEach((l, i) => (sl += `<text x="14" y="${232 + i * 18}" font-size="12" fill="${INK}" ${FONT}>${esc(l)}</text>`));
  part(N, "Slot warna", x(4), 96, cw, 400, sl);
  // katalog bagian: tiap bagian dipasang di figur netral
  const mannequin = r15({ shirt: "#E4E0DA", pants: "#D2CDC6", shoes: "#BDB8B1" });
  const catalog = [
    ...Object.entries(KIT_HAIR).map(([k, v]) => ["Rambut", v.name, k, v.build(C.P07)]),
    ...Object.entries(KIT_HAT).map(([k, v]) => ["Topi", v.name, k, [...KIT_HAIR.pendek.build(C.P00), ...v.build(S)]]),
    ...Object.entries(KIT_OUTER).map(([k, v]) => ["Luaran", v.name, k, v.build(S)]),
    ...Object.entries(KIT_ACC).map(([k, v]) => ["Aksesori", v.name, k, v.build(S)]),
  ];
  const pw = 196, ph = 250, per = 9;
  catalog.forEach(([grp, name, k, prims], i) => {
    const px = 24 + (i % per) * (pw + 12), py = 96 + 400 + g + Math.floor(i / per) * (ph + g);
    part(N, `${grp} · ${name}`, px, py, pw, ph, fitCell([...mannequin, ...prims], grp === "Rambut" || grp === "Topi" ? "back" : "front", 0, 0, pw, ph, { title: `${grp.toUpperCase()} · ${name}`, sub: `id: ${k}`, pad: 20 }));
  });
  // contoh rakitan + uji ganti warna
  const r3 = 96 + 400 + g + 2 * (ph + g);
  const P1 = { a: C.P15, b: C.P09, c: C.P00 }, P2 = { a: C.P11, b: C.P01, c: C.P10 }, P3 = { a: C.P05, b: C.P07, c: C.P14 };
  const ex = [
    ["Band contoh A · vokal", { base: "kaus", outer: "jaket", hair: "panjang", hairColor: C.P00, acc: ["syal"] }, P1],
    ["Band contoh A · gitar", { base: "cutbray", hair: "mengembang", hairColor: C.P07, acc: ["sabuk"] }, P1],
    ["Band contoh B · bass", { base: "kemeja", outer: "rompi", hair: "pendek", hairColor: C.P05, hat: "baret" }, P2],
    ["Band contoh B · drum", { base: "kaus", hair: "kuncir", hairColor: C.P08, hat: "pet", acc: ["gelang"] }, P2],
  ];
  ex.forEach(([t, spec, pal], i) => part(N, t, x(i), r3, cw, 420, fitCell(kitMember(spec, pal), "front", 0, 0, cw, 420, { title: t.toUpperCase(), sub: `${spec.base} + ${[spec.outer, spec.hair, spec.hat, ...(spec.acc || [])].filter(Boolean).join(" + ")}` })));
  const same = { base: "gaun", outer: "jaket", hair: "sanggul", hairColor: C.P00, acc: ["headphone"] };
  part(N, "Uji ganti warna", x(4), r3, cw, 420, fitCell([P1, P2, P3].flatMap((pal, i) => translate(kitMember(same, pal), [(i - 1) * 4.8, 0, 0])), "front", 0, 0, cw, 420, { title: "UJI GANTI WARNA · rakitan sama", sub: "gaun + jaket + sanggul + headphone, 3 palet band" }));
  return N;
}

// ================================================================ Mythical — 3 opsi konsep ringan (Gate 3)
const ringBeams = (name, col, [cx, cy, cz], r, plane = "xy", seg = 12, t = 0.05, a0 = 0, a1 = 360) =>
  Array.from({ length: seg }, (_, i) => {
    const p = rad(a0 + ((a1 - a0) * i) / seg), q = rad(a0 + ((a1 - a0) * (i + 1)) / seg);
    const pt = (a) => (plane === "xy" ? [cx + r * Math.cos(a), cy + r * Math.sin(a), cz] : plane === "xz" ? [cx + r * Math.cos(a), cy, cz + r * Math.sin(a)] : [cx, cy + r * Math.sin(a), cz + r * Math.cos(a)]);
    return beam(name, col, pt(p), pt(q), t);
  });
const tilt = (prims, deg) => { const c = Math.cos(rad(deg)), s = Math.sin(rad(deg)); const r = (v) => [v[0] * c - v[1] * s, v[0] * s + v[1] * c, v[2]]; return prims.map((p) => ({ ...p, c: r(p.c), faces: p.faces.map((f) => ({ n: r(f.n), pts: f.pts.map(r) })), sepFaces: p.sepFaces ? p.sepFaces.map((f) => ({ n: r(f.n), pts: f.pts.map(r) })) : undefined })); };
// A. Aphelion Desk — gitar halo (badan cincin)
function haloGuitar(lit = false) {
  const cy = 0.66, R = 0.64, r = 0.4, n = 14, p = [];
  for (let i = 0; i < n; i++) {
    const a0 = (i / n) * Math.PI * 2, a1 = ((i + 1) / n) * Math.PI * 2;
    if (i === 3) continue; // celah di atas tempat leher masuk
    p.push(convex("Badan cincin", C.P14, [[0.07, 0], [-0.07, 0]].flatMap(() => []).concat([
      [[R * Math.cos(a0), cy + R * Math.sin(a0), 0.07], [R * Math.cos(a1), cy + R * Math.sin(a1), 0.07], [r * Math.cos(a1), cy + r * Math.sin(a1), 0.07], [r * Math.cos(a0), cy + r * Math.sin(a0), 0.07]],
      [[R * Math.cos(a0), cy + R * Math.sin(a0), -0.07], [r * Math.cos(a0), cy + r * Math.sin(a0), -0.07], [r * Math.cos(a1), cy + r * Math.sin(a1), -0.07], [R * Math.cos(a1), cy + R * Math.sin(a1), -0.07]],
      [[R * Math.cos(a0), cy + R * Math.sin(a0), -0.07], [R * Math.cos(a1), cy + R * Math.sin(a1), -0.07], [R * Math.cos(a1), cy + R * Math.sin(a1), 0.07], [R * Math.cos(a0), cy + R * Math.sin(a0), 0.07]],
      [[r * Math.cos(a0), cy + r * Math.sin(a0), -0.07], [r * Math.cos(a0), cy + r * Math.sin(a0), 0.07], [r * Math.cos(a1), cy + r * Math.sin(a1), 0.07], [r * Math.cos(a1), cy + r * Math.sin(a1), -0.07]],
    ])));
  }
  p.push(box("Palang pickup", C.P02, [-r - 0.02, cy - 0.06, -0.03], [r + 0.02, cy + 0.06, 0.09]));
  p.push(box("Pickup", C.P15, [-0.12, cy - 0.04, 0.09], [0.12, cy + 0.04, 0.11]));
  for (const a of [200, 250, 330]) p.push(ball("Kenop bulan", C.P15, { center: [R * 0.82 * Math.cos(rad(a)), cy + R * 0.82 * Math.sin(rad(a)), 0.09], r: 0.05, seg: 6, rings: 3 }));
  const head = [[-0.07, 2.33], [0.07, 2.33], [0.2, 2.5], [0.07, 2.62], [0.12, 2.86], [0, 2.74], [-0.12, 2.86], [-0.07, 2.62], [-0.2, 2.5]];
  p.push(...guitarNeck(head, [0, 1, 2].flatMap((i) => [[-0.09, 2.43 + i * 0.09], [0.09, 2.43 + i * 0.09]]), 0.065).map((q) => (q.part === "Leher" ? { ...q } : q)));
  if (lit) {
    p.push(...ringGlow("Tepi dalam (_Glow)", G.G02, [0, cy, 0.075], r + 0.015, 14, 0.02));
    p.push(glowBeam("Palang menyala (_Glow2)", G.G01, [-r, cy, 0.095], [r, cy, 0.095], 0.025));
    for (const a of [40, 160, 280]) p.push(glow(ball("Bulan orbit (_Glow3)", G.G00, { center: [(R + 0.2) * Math.cos(rad(a)), cy + (R + 0.2) * Math.sin(rad(a)), 0.0], r: 0.06, seg: 6, rings: 3 })));
    p.push(glow(prism("Bintang headstock (_Glow4)", G.G03, star4(0, 2.7, 0.06), 0.04, 0.05)));
  }
  return p;
}
function planetariumDisplay(item) {
  return [
    cyl("Alas bundar", C.P14, { base: [0, 0, 0], len: 0.9, r0: 1.7, seg: 12 }),
    cyl("Cincin alas", C.P15, { base: [0, 0.9, 0], len: 0.08, r0: 1.5, seg: 12 }),
    ...tilt(ringBeams("Orbit", C.P03, [0, 2.3, 0], 1.45, "xz", 16, 0.05), 18).map((q) => wrap(q)),
    ...tilt(ringBeams("Orbit", C.P03, [0, 2.6, 0], 1.25, "xz", 16, 0.05), -24).map((q) => wrap(q)),
    ball("Planet", C.P11, { center: [1.3, 2.75, 0.3], r: 0.16, seg: 8, rings: 4 }),
    ball("Planet", C.P15, { center: [-1.1, 2.1, -0.5], r: 0.12, seg: 8, rings: 4 }),
    ...translate(item, [0, 0.98, 0]),
  ];
}
// B. Tidebell — lira lonceng
function bellLyre(lit = false) {
  const p = [
    cyl("Kaki lira", C.P05, { base: [0, 0, 0], len: 0.15, r0: 0.42, r1: 0.36, seg: 10 }),
    box("Pangkal", C.P05, [-0.32, 0.15, -0.1], [0.32, 0.32, 0.1]),
    ...[-1, 1].flatMap((s) => [beam("Lengan lira", C.P05, [s * 0.28, 0.3, 0], [s * 0.52, 1.2, 0], 0.11), beam("Lengan lira", C.P05, [s * 0.52, 1.2, 0], [s * 0.38, 2.1, 0], 0.11), beam("Ujung lengan", C.P05, [s * 0.38, 2.1, 0], [s * 0.55, 2.35, 0], 0.09)]),
    box("Palang atas", C.P03, [-0.42, 2.05, -0.05], [0.42, 2.13, 0.05]),
  ];
  for (let i = 0; i < 6; i++) { const x = -0.22 + i * 0.088; p.push(beam("Senar", C.P15, [x, 0.32, 0], [x, 2.05, 0], 0.012)); }
  [-0.3, -0.1, 0.1, 0.3].forEach((x, i) => {
    p.push(beam("Tali lonceng", C.P03, [x, 2.05, 0.12], [x, 1.75 - i * 0.06, 0.12], 0.012));
    p.push(cyl("Lonceng", C.P03, { base: [x, 1.6 - i * 0.06, 0.12], len: 0.16, r0: 0.09, r1: 0.04, seg: 8 }));
  });
  if (lit) {
    for (const q of p.filter((q) => q.part === "Lonceng")) Object.assign(q, glow({ ...q, color: G.G00, part: "Lonceng (_Glow)" }));
    p.push(...[-1, 1].map((s) => glowBeam("Trim lengan (_Glow2)", G.G02, [s * 0.555, 1.2, 0.06], [s * 0.415, 2.1, 0.06], 0.02)));
    p.push(glowBeam("Senar tengah (_Glow3)", G.G01, [0, 0.32, 0.01], [0, 2.05, 0.01], 0.016));
    p.push(...arcGlow("Riak pasang (_Glow4)", G.G03, [0, 0.12, 0.43], 0.3, 200, 340, 6, 0.016));
  }
  return p.map((q) => (q.part === "Lonceng (_Glow)" ? glow(q) : q));
}
function tideDisplay(item) {
  return [
    cyl("Kolam batu", C.P13, { base: [0, 0, 0], len: 0.45, r0: 1.75, seg: 12 }),
    cyl("Air", C.P11, { base: [0, 0.45, 0], len: 0.02, r0: 1.55, seg: 12 }),
    cyl("Batu tengah", C.P05, { base: [0, 0.45, 0], len: 0.35, r0: 0.6, r1: 0.5, seg: 8 }),
    box("Tiang lengkung", C.P05, [-1.45, 0.45, -1.2], [-1.15, 4.0, -0.9]),
    box("Tiang lengkung", C.P05, [1.15, 0.45, -1.2], [1.45, 4.0, -0.9]),
    ...ringBeams("Lengkung", C.P05, [0, 4.0, -1.05], 1.3, "xy", 8, 0.3, 0, 180),
    ...translate(item, [0, 0.8, 0]),
  ];
}
// C. Clinker Loom — genderang tempa
function forgeDrum(lit = false) {
  const p = [
    ...[90, 210, 330].map((a) => beam("Kaki besi", C.P02, [0, 0.9, 0], [0.75 * Math.cos(rad(a)), 0, 0.75 * Math.sin(rad(a))], 0.08)),
    cyl("Badan tong", C.P12, { axis: "z", base: [0, 1.35, -0.45], len: 0.9, r0: 0.62, seg: 10 }),
    cyl("Kulit depan", C.P05, { axis: "z", base: [0, 1.35, 0.45], len: 0.02, r0: 0.56, seg: 10 }),
    ...[-0.3, 0.3].map((z) => wrap(cyl("Simpai besi", C.P00, { axis: "z", base: [0, 1.35, z - 0.04], len: 0.08, r0: 0.645, seg: 10 }))),
    beam("Tiang gantungan", C.P00, [0.75, 0, -0.3], [0.75, 2.6, -0.3], 0.1),
    beam("Lengan gantungan", C.P00, [0.75, 2.6, -0.3], [0.2, 2.6, -0.3], 0.08),
    beam("Rantai", C.P02, [0.25, 2.6, -0.3], [0.25, 2.25, -0.3], 0.03),
    cyl("Simbal landasan", C.P08, { base: [0.25, 2.18, -0.3], len: 0.06, r0: 0.38, r1: 0.12, seg: 10 }),
  ];
  if (lit) {
    for (const a of [0, 72, 144, 216, 288]) p.push(glowBeam("Celah bara (_Glow)", G.G00, [0.63 * Math.cos(rad(a)), 1.35 + 0.63 * Math.sin(rad(a)), -0.3], [0.63 * Math.cos(rad(a)), 1.35 + 0.63 * Math.sin(rad(a)), 0.3], 0.03));
    p.push(...ringGlow("Tepi kulit (_Glow2)", G.G03, [0, 1.35, 0.475], 0.56, 10, 0.022));
    p.push(...ringBeams("Tepi simbal", G.G02, [0.25, 2.2, -0.3], 0.38, "xz", 10, 0.02).map(glow).map((q) => ({ ...q, part: "Tepi simbal (_Glow3)" })));
  }
  return p;
}
function furnaceDisplay(item) {
  return [
    box("Alas besi", C.P00, [-1.6, 0, -1.6], [1.6, 0.6, 1.6]),
    box("Pelat tungku", C.P12, [-1.45, 0.6, -1.45], [1.45, 0.7, 1.45]),
    ...[[-1.4, -1.4], [1.4, -1.4], [-1.4, 1.4], [1.4, 1.4]].flatMap(([x, z]) => [box("Tiang", C.P01, [x - 0.12, 0.6, z - 0.12], [x + 0.12, 4.0, z + 0.12]), cyl("Cerobong", C.P02, { base: [x, 4.0, z], len: 0.7, r0: 0.16, r1: 0.12, seg: 6 })]),
    box("Balok atas", C.P01, [-1.5, 3.9, -1.5], [1.5, 4.05, 1.5]),
    ...translate(item, [0, 0.7, 0]),
  ];
}
// anggota: siluet cepat dari R15 + bentuk khas
const cape = (col, top = 3.95, bot = 0.6, w = 1.15) => prism("Jubah belakang", col, [[-w, bot], [w, bot], [w * 0.92, top], [-w * 0.92, top]], -0.72, -0.56);
const MYTH_OPTIONS = [
  { key: "A", id: "aphelion-desk", name: "Aphelion Desk", genre: "cosmic space-rock / prog", era: "pertengahan 70-an",
    lore: "Kuartet yang konon merekam album terakhirnya di observatorium yang lalu hilang dari peta; mereka hanya kembali ke kota yang sudah 'memulai dari awal' (prestige).",
    palette: ["P14", "P02", "P15", "P11"], glows: "G02 + G01 + G00 + G03 (4 mesh)",
    logo(cx, cy, R) { let s = `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${C.P14}"/><line x1="${cx}" y1="${cy - R * 0.9}" x2="${cx}" y2="${cy + R * 0.9}" stroke="${C.P15}" stroke-width="${f1(R * 0.06)}"/>`; for (let i = 0; i < 9; i++) { const a = rad(i * 40 - 90); s += `<circle cx="${f1(cx + R * 0.68 * Math.cos(a))}" cy="${f1(cy + R * 0.68 * Math.sin(a))}" r="${f1(R * (i === 0 ? 0.13 : 0.07))}" fill="${i === 0 ? C.P11 : C.P15}"/>`; } return s; },
    members: () => [
      [...r15({ shirt: C.P14, pants: C.P02, shoes: C.P15 }), cape(C.P14), cyl("Kerah tinggi", C.P15, { base: [0, 3.9, 0], len: 0.5, r0: 0.7, r1: 0.85, seg: 10 })],
      [...r15({ shirt: C.P15, pants: C.P14, shoes: C.P02 }), ...ringBeams("Halo", C.P03, [0, 5.25, 0], 0.55, "xz", 10, 0.06), cyl("Rambut", C.P02, { base: [0, 4.6, 0], len: 0.45, r0: 0.64, r1: 0.4, seg: 10 })],
      [...r15({ shirt: C.P02, pants: C.P02, shoes: C.P14 }), box("Bahu orbit", C.P15, [-2.3, 3.85, -0.3], [2.3, 4.0, 0.3]), cyl("Rambut tinggi", C.P11, { base: [0, 4.6, 0], len: 0.9, r0: 0.55, r1: 0.25, seg: 8 })],
      [...r15({ shirt: C.P11, pants: C.P14, shoes: C.P15 }), cape(C.P02, 3.95, 1.6, 1.05), box("Antena", C.P15, [-0.04, 5.0, -0.04], [0.04, 5.6, 0.04]), ball("Ujung antena", C.P15, { center: [0, 5.65, 0], r: 0.1, seg: 6, rings: 3 })],
    ],
    instName: "Gitar halo (badan cincin terbuka, bulan orbit)", inst: haloGuitar, display: planetariumDisplay, displayName: "Planetarium: alas bundar + 2 cincin orbit miring + planet kecil",
  },
  { key: "B", id: "tidebell", name: "Tidebell", genre: "ambient / world-fusion", era: "tanpa era (dongeng pesisir)",
    lore: "Trio pemusik pesisir yang mengikuti air pasang dari kota ke kota; lira loncengnya hanya berbunyi saat studio benar-benar hening.",
    palette: ["P11", "P05", "P15", "P03"], glows: "G00 + G02 + G01 + G03 (4 mesh)",
    logo(cx, cy, R) { let s = `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${C.P11}"/><path d="M ${f1(cx - R * 0.35)} ${f1(cy + R * 0.15)} Q ${f1(cx - R * 0.35)} ${f1(cy - R * 0.55)} ${f1(cx)} ${f1(cy - R * 0.55)} Q ${f1(cx + R * 0.35)} ${f1(cy - R * 0.55)} ${f1(cx + R * 0.35)} ${f1(cy + R * 0.15)} Z" fill="${C.P15}"/>`; for (const k of [0.32, 0.5]) s += `<path d="M ${f1(cx - R * 0.7)} ${f1(cy + R * k)} q ${f1(R * 0.35)} ${f1(-R * 0.15)} ${f1(R * 0.7)} 0 t ${f1(R * 0.7)} 0" fill="none" stroke="${C.P05}" stroke-width="${f1(R * 0.07)}"/>`; return s; },
    members: () => [
      [...r15({ shirt: C.P11, pants: C.P11, shoes: C.P05 }), cyl("Jubah panjang", C.P11, { base: [0, 0.2, 0], len: 2.3, r0: 1.35, r1: 1.0, seg: 10 }), cyl("Topi lebar", C.P05, { base: [0, 4.85, 0], len: 0.2, r0: 1.1, r1: 0.6, seg: 10 })],
      [...r15({ shirt: C.P05, pants: C.P03, shoes: C.P05 }), box("Selendang", C.P15, [-1.6, 2.7, -0.6], [1.6, 3.95, 0.6]), cyl("Rambut", C.P15, { base: [0, 4.6, 0], len: 0.4, r0: 0.64, r1: 0.5, seg: 10 }), beam("Kepang", C.P15, [0, 4.7, -0.6], [0, 2.6, -0.8], 0.22)],
      [...r15({ shirt: C.P03, pants: C.P11, shoes: C.P03 }), prism("Tudung kerang", C.P15, [[-1.0, 3.9], [1.0, 3.9], [0.8, 5.0], [0, 5.5], [-0.8, 5.0]], -0.75, -0.3)],
    ],
    instName: "Lira lonceng (lengan lira + 6 senar + 4 lonceng gantung)", inst: bellLyre, display: tideDisplay, displayName: "Kolam pasang: kolam batu berair + lengkung batu di belakang",
  },
  { key: "C", id: "clinker-loom", name: "Clinker Loom", genre: "industrial / post-punk", era: "awal 80-an",
    lore: "Lima pekerja pengecoran yang memukul ritme dari tungku tua; ketukan mereka konon bisa menyalakan bara di kota mana pun.",
    palette: ["P00", "P12", "P08", "P02"], glows: "G00 + G03 + G02 (3 mesh)",
    logo(cx, cy, R) { let s = `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${C.P00}"/><path d="M ${f1(cx - R * 0.6)} ${f1(cy + R * 0.2)} L ${f1(cx + R * 0.6)} ${f1(cy + R * 0.2)} L ${f1(cx + R * 0.35)} ${f1(cy + R * 0.5)} L ${f1(cx - R * 0.35)} ${f1(cy + R * 0.5)} Z" fill="${C.P02}"/>`; for (const [dx, h] of [[-0.3, 0.55], [0, 0.8], [0.3, 0.55]]) s += `<path d="M ${f1(cx + (dx - 0.12) * R)} ${f1(cy + R * 0.15)} L ${f1(cx + dx * R)} ${f1(cy + R * (0.15 - h))} L ${f1(cx + (dx + 0.12) * R)} ${f1(cy + R * 0.15)} Z" fill="${dx === 0 ? C.P08 : C.P12}"/>`; return s; },
    members: () => [
      [...r15({ shirt: C.P02, pants: C.P00, shoes: C.P00 }), box("Celemek kulit", C.P12, [-0.9, 0.9, 0.5], [0.9, 3.8, 0.58]), box("Kacamata las (di topi)", C.P08, [-0.62, 4.75, -0.1], [0.62, 4.95, 0.66])],
      [...r15({ shirt: C.P12, pants: C.P02, shoes: C.P00 }), box("Sarung tangan besar", C.P00, [-2.15, 1.75, -0.55], [-0.95, 2.6, 0.55]), box("Sarung tangan besar", C.P00, [0.95, 1.75, -0.55], [2.15, 2.6, 0.55])],
      [...r15({ shirt: C.P00, pants: C.P12, shoes: C.P02 }), cyl("Topi tinggi kerja", C.P02, { base: [0, 4.7, 0], len: 0.9, r0: 0.6, r1: 0.55, seg: 8 }), box("Rantai bahu", C.P08, [-1.0, 3.2, 0.5], [1.0, 3.32, 0.56])],
      [...r15({ shirt: C.P08, pants: C.P00, shoes: C.P12 }), box("Bantalan bahu besi", C.P02, [-2.2, 3.7, -0.6], [-0.9, 4.2, 0.6]), cyl("Rambut", C.P00, { base: [0, 4.6, 0], len: 0.6, r0: 0.62, r1: 0.2, seg: 6 })],
      [...r15({ shirt: C.P02, pants: C.P02, shoes: C.P00 }), cape(C.P12, 3.95, 1.0, 1.1), cyl("Kupluk", C.P00, { base: [0, 4.55, 0], len: 0.55, r0: 0.66, r1: 0.4, seg: 10 })],
    ],
    instName: "Genderang tempa (tong besar + tripod besi + simbal landasan)", inst: forgeDrum, display: furnaceDisplay, displayName: "Tungku: alas besi + 4 tiang bercerobong + balok atas",
  },
];
function mythicOptionsSheet() {
  const N = "Mythical — 3 opsi konsep ringan (Gate 3: pilih satu)";
  titlePart(N, "GDD 16.0, ART.md §2.4, D16 · 1 band Mythical, muncul setelah prestige pertama di kota mana pun · bentuk alat sepenuhnya unik · glow multi-mesh beranimasi · pajangan khusus · grade anggur #A3195B");
  const W = [412, 500, 300, 240, 372], g = 12, xs = W.reduce((a, w, i) => (a.push(i ? a[i - 1] + W[i - 1] + g : 24), a), []), ch = 440;
  MYTH_OPTIONS.forEach((o, r) => {
    const y = 96 + r * (ch + g);
    let s = `<rect width="${W[0]}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="15" font-weight="700" fill="${INK}" ${FONT}>OPSI ${o.key} · ${esc(o.name.toUpperCase())}</text>`;
    s += gradeChip(GRADES[3], W[0] - 138, 8, 124, 26).replace(/font-size="15"/, 'font-size="12"');
    s += o.logo(70, 100, 46);
    const lines = [`Genre: ${o.genre}`, `Era/inspirasi: ${o.era}`, `Anggota: ${o.members().length}`, `Glow: ${o.glows}`];
    lines.forEach((l, i) => (s += `<text x="132" y="${70 + i * 20}" font-size="12" fill="${INK}" ${FONT}>${esc(l)}</text>`));
    const words = o.lore.split(" "); const wrapped = [""]; for (const w of words) { if ((wrapped[wrapped.length - 1] + " " + w).length > 60) wrapped.push(w); else wrapped[wrapped.length - 1] += (wrapped[wrapped.length - 1] ? " " : "") + w; }
    s += `<text x="14" y="176" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Lore</text>`;
    wrapped.forEach((l, i) => (s += `<text x="14" y="${196 + i * 17}" font-size="11.5" fill="${INK}" ${FONT}>${esc(l)}</text>`));
    s += `<text x="14" y="${300}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Palet band</text>`;
    o.palette.forEach((id, i) => { const p = PALETTE.find((q) => q.id === id); s += `<rect x="${14 + i * 96}" y="310" width="86" height="40" rx="6" fill="${p.hex}" stroke="${INK}" stroke-width="0.6"/><text x="${14 + i * 96}" y="366" font-size="10.5" fill="${MUTED}" ${FONT}>${p.id} ${p.name}</text>`; });
    s += `<text x="14" y="${ch - 34}" font-size="11" fill="${MUTED}" ${FONT}>Alat: ${esc(o.instName)}</text><text x="14" y="${ch - 16}" font-size="11" fill="${MUTED}" ${FONT}>Pajangan: ${esc(o.displayName)}</text>`;
    part(N, `${o.key} · identitas`, xs[0], y, W[0], ch, s);
    const mem = o.members();
    let ms = `<rect width="${W[1]}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>SILUET ANGGOTA (depan)</text>`;
    const cam = camera("front"), Ssil = Math.min(44, (W[1] - 40) / (mem.length * 5.0)); let cur = 22;
    for (const m of mem) { const b = bounds(m, cam); ms += drawModel(m, cam, { S: Ssil, ox: cur - b.x0 * Ssil, oy: ch - 40 - b.y1 * Ssil }, { silhouette: true }); cur += (b.x1 - b.x0) * Ssil + 14; }
    part(N, `${o.key} · anggota`, xs[1], y, W[1], ch, ms);
    part(N, `${o.key} · alat nyala`, xs[2], y, W[2], ch, fitCell(o.inst(true), "q34", 0, 0, W[2], ch, { title: "ALAT · efek nyala", dark: true }));
    let ss = `<rect width="${W[3]}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>SILUET ALAT</text><text x="14" y="40" font-size="11" fill="${MUTED}" ${FONT}>efek mati · depan</text>`;
    const ip = o.inst(false), b = bounds(ip, cam), Si = Math.min((W[3] - 40) / (b.x1 - b.x0), (ch - 90) / (b.y1 - b.y0));
    ss += drawModel(ip, cam, { S: Si, ox: W[3] / 2 - ((b.x0 + b.x1) / 2) * Si, oy: ch - 30 - b.y1 * Si }, { silhouette: true });
    part(N, `${o.key} · siluet alat`, xs[3], y, W[3], ch, ss);
    part(N, `${o.key} · pajangan`, xs[4], y, W[4], ch, fitCell(o.display(o.inst(false)), "q34", 0, 0, W[4], ch, { title: "IDE PAJANGAN KHUSUS · 3/4" }));
  });
  return N;
}

// ================================================================ Mythical terpilih: Tidebell (Gate 3) — set lengkap, efek mewah
const TB_MESH = "SM_Lyre_Mythic_Tidebell";
// lapisan efek (satu warna per mesh; warna boleh dipakai ulang di mesh lain)
const TB_FX = [
  ["bells", "Lonceng (_Glow)", "G00", "4 lonceng menyala hangat"],
  ["arms", "Trim lengan (_Glow2)", "G02", "garis violet di kedua lengan lira"],
  ["strings", "Senar (_Glow3)", "G01", "6 senar aqua"],
  ["crown", "Mahkota gelombang (_Glow4)", "G03", "busur gelombang di atas palang"],
  ["ripple", "Riak pasang (_Glow5)", "G01", "3 riak di depan kaki lira"],
  ["drops", "Tetes orbit (_Glow6)", "G00", "5 tetes cahaya mengorbit"],
];
function tidebellLyre(fx = []) {
  const on = new Set(fx === "all" ? TB_FX.map((f) => f[0]) : fx);
  const p = [
    cyl("Kaki lira", C.P05, { base: [0, 0, 0], len: 0.15, r0: 0.46, r1: 0.38, seg: 10 }),
    wrap(cyl("Cincin kaki", C.P03, { base: [0, 0.1, 0], len: 0.04, r0: 0.465, seg: 10 })),
    box("Pangkal", C.P05, [-0.34, 0.15, -0.11], [0.34, 0.33, 0.11]),
    prism("Hiasan kerang", C.P15, [[-0.12, 0.17], [0.12, 0.17], [0.16, 0.26], [0, 0.32], [-0.16, 0.26]], 0.11, 0.13),
    box("Palang atas", C.P03, [-0.44, 2.05, -0.05], [0.44, 2.14, 0.05]),
    ...ringBeams("Mahkota gelombang", C.P03, [0, 2.14, 0], 0.42, "xy", 8, 0.05, 15, 165),
    ball("Mutiara mahkota", C.P15, { center: [0, 2.6, 0], r: 0.07, seg: 8, rings: 4 }),
  ];
  for (const s of [-1, 1]) {
    p.push(beam("Lengan lira", C.P05, [s * 0.28, 0.3, 0], [s * 0.54, 1.2, 0], 0.12), beam("Lengan lira", C.P05, [s * 0.54, 1.2, 0], [s * 0.4, 2.1, 0], 0.12), beam("Ujung lengan", C.P05, [s * 0.4, 2.1, 0], [s * 0.6, 2.38, 0], 0.1));
    p.push(beam("Filigri perak", C.P03, [s * 0.36, 0.45, 0.065], [s * 0.56, 1.2, 0.065], 0.025), beam("Filigri perak", C.P03, [s * 0.56, 1.2, 0.065], [s * 0.44, 2.0, 0.065], 0.025));
    p.push(ball("Mutiara ujung", C.P15, { center: [s * 0.63, 2.42, 0], r: 0.07, seg: 8, rings: 4 }));
  }
  for (let i = 0; i < 6; i++) { const x = -0.22 + i * 0.088; p.push(beam("Senar", C.P15, [x, 0.33, 0], [x, 2.05, 0], 0.012)); }
  [-0.3, -0.1, 0.1, 0.3].forEach((x, i) => {
    p.push(beam("Tali lonceng", C.P03, [x, 2.05, 0.13], [x, 1.76 - i * 0.06, 0.13], 0.012));
    p.push(cyl("Lonceng", C.P03, { base: [x, 1.6 - i * 0.06, 0.13], len: 0.16, r0: 0.09, r1: 0.04, seg: 8 }));
  });
  const fxOf = (k) => TB_FX.find((f) => f[0] === k);
  const gcol = (k) => G[fxOf(k)[2]];
  const out = p.map((q) => (on.has("bells") && q.part === "Lonceng" ? glow({ ...q, color: gcol("bells"), part: fxOf("bells")[1] }) : on.has("strings") && q.part === "Senar" ? glow({ ...q, color: gcol("strings"), part: fxOf("strings")[1] }) : q));
  if (on.has("arms")) for (const s of [-1, 1]) out.push(glowBeam(fxOf("arms")[1], gcol("arms"), [s * 0.6, 1.2, 0.07], [s * 0.46, 2.1, 0.07], 0.022), glowBeam(fxOf("arms")[1], gcol("arms"), [s * 0.34, 0.33, 0.07], [s * 0.6, 1.2, 0.07], 0.022));
  if (on.has("crown")) out.push(...arcGlow(fxOf("crown")[1], gcol("crown"), [0, 2.14, 0.04], 0.5, 15, 165, 8, 0.022));
  if (on.has("ripple")) for (const r of [0.55, 0.72, 0.9]) out.push(...ringGlowY(fxOf("ripple")[1], gcol("ripple"), [0, 0.03, 0.15], r, 12, 0.02).filter((q) => q.c[2] > 0.15));
  if (on.has("drops")) for (let i = 0; i < 5; i++) { const a = rad(i * 72 + 20); out.push(glow(ball(fxOf("drops")[1], gcol("drops"), { center: [0.85 * Math.cos(a), 1.3 + 0.55 * Math.sin(a), 0.35 * Math.sin(a + 1)], r: 0.05, seg: 6, rings: 3 }))); }
  return out;
}
const TB_PORTS = [{ id: "out", connector: "TS_QUARTER", signal: "INSTRUMENT", p: [0, 0.24, -0.11], n: [0, 0, -1] }];
function tidebellParticles(n = 14, seed = 3) {
  const out = []; let s = seed;
  const rnd = () => ((s = (s * 9301 + 49297) % 233280) / 233280);
  for (let i = 0; i < n; i++) out.push(glow(ball("Partikel (kode, bukan mesh)", i % 2 ? G.G01 : G.G00, { center: [(rnd() - 0.5) * 1.6, 0.6 + rnd() * 2.2, (rnd() - 0.5) * 0.6], r: 0.02 + rnd() * 0.02, seg: 4, rings: 2 })));
  return out;
}
function tideDisplayMythic(item = tidebellLyre(), lit = false) {
  const p = [
    cyl("Kolam batu", C.P13, { base: [0, 0, 0], len: 0.45, r0: 1.75, seg: 12 }),
    wrap(cyl("Bibir kolam", C.P05, { base: [0, 0.34, 0], len: 0.08, r0: 1.78, seg: 12 })),
    cyl("Air", C.P11, { base: [0, 0.45, 0], len: 0.03, r0: 1.55, seg: 12 }),
    cyl("Batu tengah", C.P05, { base: [0, 0.45, 0], len: 0.35, r0: 0.62, r1: 0.52, seg: 8 }),
    box("Tiang lengkung", C.P05, [-1.45, 0.45, -1.25], [-1.15, 4.1, -0.95]),
    box("Tiang lengkung", C.P05, [1.15, 0.45, -1.25], [1.45, 4.1, -0.95]),
    ...ringBeams("Lengkung batu", C.P05, [0, 4.1, -1.1], 1.3, "xy", 10, 0.3, 0, 180),
    ball("Kunci lengkung (mutiara)", C.P15, { center: [0, 5.45, -1.1], r: 0.18, seg: 8, rings: 4 }),
    box("Pelat nomor seri", C.P03, [-0.45, 0.12, 1.63], [0.45, 0.36, 1.7]),
    box("Strip grade (_Grade)", GRADES[3].hex, [-0.45, 0.36, 1.63], [0.45, 0.4, 1.71]),
    ...[45, 135, 225, 315].map((a) => prism("Kerang bibir", C.P15, [[-0.1, 0], [0.1, 0], [0.13, 0.09], [0, 0.15], [-0.13, 0.09]].map(([x, y]) => [x, y]), -0.04, 0.04)).map((q, i) => translate(rotYdeg([q], [45, 135, 225, 315][i]), [1.72 * Math.cos(rad([45, 135, 225, 315][i])), 0.5, 1.72 * Math.sin(rad([45, 135, 225, 315][i]))])[0]),
    ...translate(item, [0, 0.8, 0]),
  ];
  if (lit) {
    p.push(...arcGlow("Inlay lengkung (_Glow)", G.G00, [0, 4.1, -0.93], 1.12, 0, 180, 10, 0.03));
    for (const r of [0.8, 1.1, 1.4]) p.push(...ringGlowY("Riak kolam (_Glow2)", G.G01, [0, 0.49, 0], r, 14, 0.025));
  }
  return p;
}
function rotYdeg(prims, deg) {
  const c = Math.cos(rad(deg)), s = Math.sin(rad(deg)); const r = (v) => [v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c];
  return prims.map((p) => { const faces = p.faces.map((f) => ({ n: r(f.n), pts: f.pts.map(r) })); return { ...p, c: r(p.c), faces, sepFaces: p.sepFaces ? p.sepFaces.map((sf) => faces[p.faces.indexOf(sf)]) : undefined }; });
}
const TIDEBELL = {
  id: "tidebell", name: "Tidebell", theme: "semua kota", city: "semua kota (setelah prestige)", accent: GRADES[3].hex,
  kind: "band Mythical", gradeName: "Mythical", gradeWord: "mythical", identitySub: "Band fiktif orisinal (GDD 16.0, D16) · grade Mythical #A3195B · muncul setelah prestige pertama, di kota mana pun · pasokan 50",
  mesh: TB_MESH,
  palette: [["P11", "warna utama (air pasang)"], ["P05", "pasir / kayu lira"], ["P15", "mutiara / kerang"], ["P03", "perak (filigri, lonceng)"]],
  glows: TB_FX.map(([, part, gid, use]) => [gid, `${part.replace(/ \(.*/, "")}: ${use}`]),
  logo: MYTH_OPTIONS[1].logo, logoNote: ["Cakram teal + lonceng mutiara + dua gelombang pasir.", "Tanpa huruf; terbaca di ukuran ikon (kanan)."],
  identity: [
    "Nama: TIDEBELL",
    "Genre: ambient / world-fusion",
    "Era inspirasi: tanpa era (dongeng pesisir fiktif).",
    "",
    "Lore: Trio pemusik pesisir yang mengikuti air pasang",
    "  dari kota ke kota. Lira lonceng mereka hanya",
    "  berbunyi saat studio benar-benar hening. Mereka",
    "  hanya singgah di kota yang sudah 'memulai dari",
    "  awal' (prestige pertama).",
    "",
    "Anggota: Maren (vokal & lira), Sefa (lonceng",
    "  tangan), Ondo (dengung bass).",
    "Alat Mythical: lira lonceng, merek fiktif",
    "  Solstice Pro (ART.md §2.3), tanpa logo/teks.",
  ],
  nameCheck: [
    "\"Tidebell\" band: tidak ada band atau merek",
    "  dengan nama itu. Terdekat: Tide Bends, Tide Lines,",
    "  Tidepools: nama berbeda.",
    "Opsi lain Gate 3: Aphelion Desk, Clinker Loom",
    "  (bersih, tidak dipakai). Dibuang: Orrery Nine",
    "  (mirip Orpheus Nine), Halcyon Orrery, Ashgrove",
    "  Engine.",
    "Nama anggota = nama panggung fiktif, satu kata.",
    "Rincian: art/concept/legendary/NAME_CHECK.md.",
    "Aturan: tanpa wajah, tanpa kostum/riasan ikonik",
    "  band nyata.",
  ],
  members: [
    { name: "Maren", role: "vokal & lira", trait: "jubah teal bergelombang + topi lebar berpita kerang",
      build() {
        const p = r15({ shirt: C.P11, pants: C.P11, shoes: C.P05 });
        p.push(cyl("Jubah panjang", C.P11, { base: [0, 0.2, 0], len: 2.3, r0: 1.35, r1: 1.0, seg: 10 }));
        for (const y of [0.45, 0.75]) p.push(wrap(cyl("Gelombang keliman", C.P05, { base: [0, y, 0], len: 0.08, r0: 1.36 - (y - 0.2) * 0.15, seg: 10 })));
        p.push(cyl("Topi lebar", C.P05, { base: [0, 4.85, 0], len: 0.2, r0: 1.15, r1: 0.6, seg: 10 }));
        p.push(wrap(cyl("Pita topi", C.P15, { base: [0, 4.93, 0], len: 0.1, r0: 0.7, seg: 10 })));
        p.push(box("Ekor pita", C.P15, [-0.3, 3.9, -0.8], [-0.1, 4.95, -0.72]), box("Ekor pita", C.P15, [0.1, 4.1, -0.8], [0.3, 4.95, -0.72]));
        return p;
      } },
    { name: "Sefa", role: "lonceng tangan", trait: "selendang mutiara + kepang panjang + lonceng di sabuk",
      build() {
        const p = r15({ shirt: C.P05, pants: C.P03, shoes: C.P05 });
        p.push(box("Selendang", C.P15, [-1.6, 2.75, -0.6], [1.6, 3.95, 0.6]));
        p.push(cyl("Rambut", C.P15, { base: [0, 4.6, 0], len: 0.4, r0: 0.64, r1: 0.5, seg: 10 }));
        p.push(beam("Kepang", C.P15, [0, 4.7, -0.6], [0, 1.9, -0.8], 0.22));
        p.push(wrap(box("Sabuk", C.P11, [-1.02, 2.05, -0.53], [1.02, 2.3, 0.53])));
        for (const x of [-0.6, -0.2, 0.2, 0.6]) p.push(cyl("Lonceng sabuk", C.P03, { base: [x, 1.85, 0.55], len: 0.2, r0: 0.11, r1: 0.05, seg: 8 }));
        return p;
      } },
    { name: "Ondo", role: "dengung bass", trait: "tudung kerang besar beralur",
      build() {
        const p = r15({ shirt: C.P03, pants: C.P11, shoes: C.P03 });
        p.push(prism("Tudung kerang", C.P15, [[-1.05, 3.85], [1.05, 3.85], [0.85, 5.0], [0, 5.6], [-0.85, 5.0]], -0.78, -0.3));
        for (const x of [-0.5, 0, 0.5]) p.push(beam("Alur kerang", C.P05, [x * 1.6, 3.95, -0.8], [x * 0.3, 5.4, -0.8], 0.06));
        p.push(box("Tunik", C.P03, [-1.06, 1.4, -0.56], [1.06, 2.4, 0.56]));
        p.push(wrap(box("Sabuk tunik", C.P11, [-1.08, 2.2, -0.58], [1.08, 2.4, 0.58])));
        return p;
      } },
  ],
  inst: () => tidebellLyre(), legend: () => [...tidebellLyre("all"), ...tidebellParticles()],
  display: () => tideDisplayMythic(tidebellLyre(), false),
  silCompare: [["Gitar akustik T5", acousticTier(5).filter((q) => !q.glow)], ["Mic + stand T5", [...standTier(5), ...translate(micTier(5), [0, MIC_ON_STAND_Y, 0])].filter((q) => !q.glow)], ["Copper Howl", howlGuitar()]],
};
function tidebellSheet() {
  return sheet({
    name: `${TB_MESH} — lembar orthografik`,
    subtitle: "Lira lonceng · alat Mythical (bentuk sepenuhnya unik) · target 1.500–2.500 segitiga · pivot tengah bawah · 1 stud = 112 px, grid 0,25 stud",
    prims: tidebellLyre(), ports: TB_PORTS, S: 112, gridStep: 0.25, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "lira", prims: tidebellLyre() }],
    notes: [
      "Lira tegak: 2 lengan kayu berfiligri perak, palang perak,",
      "  mahkota gelombang + mutiara, 6 senar, 4 lonceng gantung.",
      "Kaki bundar + hiasan kerang. Berdiri sendiri di lantai.",
      "Tinggi 2,67 stud · lebar 1,40 · tebal 0,92 (kaki).",
      "PORT_out TS (INSTRUMENT) di belakang pangkal: masuk",
      "  ke input instrumen mixer atau DI (GDD 3.3).",
      "Merek: Solstice Pro (fiktif, ART.md §2.3). Tanpa teks.",
      "Hanya kosmetik: kualitas = instrumen T5 (GDD 16.2).",
    ],
    swatches: [{ id: "P05", part: "lengan, kaki, pangkal" }, { id: "P03", part: "palang, mahkota, filigri, lonceng" }, { id: "P15", part: "senar, mutiara, kerang" }],
  });
}
function tidebellStoryboard() {
  const N = `${TB_MESH} — storyboard efek beranimasi (Mythical)`;
  titlePart(N, "Efek mewah berlapis: 6 mesh glow (satu warna per mesh) + partikel + cahaya. Satu siklus ±6 dtk saat band dimainkan; idle saat dipajang. Diatur kode/config.");
  const frames = [
    ["1 · DIAM (idle, dipajang)", "0,0 dtk", ["bells", "ripple"], false, ["Lonceng berpendar pelan (napas 3 dtk).", "Riak berjalan keluar, lambat."]],
    ["2 · PETIK", "0,0–1,0 dtk", ["bells", "strings", "ripple"], false, ["Cahaya senar merambat naik", "  dari pangkal ke palang (0,4 dtk)."]],
    ["3 · LONCENG BERURUTAN", "1,0–2,5 dtk", ["bells", "strings", "arms", "ripple"], false, ["4 lonceng menyala kiri→kanan,", "  tiap bunyi = satu riak baru."]],
    ["4 · GELOMBANG MAHKOTA", "2,5–4,0 dtk", ["strings", "arms", "crown", "ripple"], false, ["Mahkota menyala dari tepi ke", "  mutiara tengah; lengan berdenyut."]],
    ["5 · PUNCAK PASANG", "4,0–5,0 dtk", "all", true, ["Semua lapisan + 5 tetes mengorbit.", "Partikel gelembung cahaya naik."]],
    ["6 · MODE HEMAT", "selalu", ["bells", "strings"], false, ["Kualitas rendah: Neon statis,", "  tanpa partikel/orbit/denyut."]],
  ];
  const cw = 300, ch = 400, g = 12, x = (i) => 24 + i * (cw + g);
  frames.forEach(([t, time, fx, parts, lines], i) => {
    const prims = [...tidebellLyre(fx), ...(parts ? tidebellParticles() : [])];
    part(N, t, x(i), 96, cw, ch, fitCell(prims, "q34", 0, 0, cw, ch, { title: t, sub: time, dark: true }));
    let s = `<rect width="${cw}" height="90" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
    lines.forEach((l, k) => (s += `<text x="12" y="${26 + k * 18}" font-size="11.5" fill="${INK}" ${FONT}>${esc(l)}</text>`));
    const act = fx === "all" ? TB_FX.map((f) => f[0]) : fx;
    s += `<text x="12" y="76" font-size="10" fill="${MUTED}" ${FONT}>aktif: ${esc(act.join(", "))}</text>`;
    part(N, `${t} · keterangan`, x(i), 96 + ch + 8, cw, 90, s);
  });
  // tabel mesh glow + aturan
  const y3 = 96 + ch + 8 + 90 + g;
  let s = `<rect width="${cw * 3 + g * 2}" height="300" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>MESH GLOW (Neon) — satu warna per mesh</text>`;
  TB_FX.forEach(([k, part, gid, use], i) => {
    const gg = GLOW.find((q) => q.id === gid);
    s += `<rect x="14" y="${44 + i * 34}" width="40" height="22" rx="4" fill="${gg.hex}" stroke="${INK}" stroke-width="0.6"/>`;
    s += `<text x="64" y="${60 + i * 34}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${TB_MESH}_${part.match(/\((_Glow\d*)\)/)[1].slice(1)} = ${gid}</text><text x="470" y="${60 + i * 34}" font-size="11.5" fill="${MUTED}" ${FONT}>${esc(use)}</text>`;
  });
  s += `<text x="14" y="${44 + 6 * 34 + 14}" font-size="11" fill="${MUTED}" ${FONT}>Warna dipakai ulang di mesh berbeda (G00, G01) agar tiap lapisan bisa dianimasikan sendiri.</text>`;
  part(N, "Mesh glow", x(0), y3, cw * 3 + g * 2, 300, s);
  textCell(N, "Aturan efek", x(3), y3, cw * 3 + g * 2, 300, "ATURAN & PERFORMA", [
    "Partikel: gelembung cahaya G00/G01 (ParticleEmitter, ≤ 20/dtk), hanya di frame 5. Kabut tipis di kaki lira.",
    "Cahaya: 1 PointLight hangat di lonceng (redup ↔ terang), tidak dihitung dalam batas lampu ruangan saat dipajang.",
    "Suara: tiap lonceng membunyikan nada lonceng pendek (aset audio sendiri, orisinal).",
    "Batas: semua jumlah partikel & lampu dari config; mode kualitas rendah = frame 6 (Neon statis).",
    "Warna efek tidak memakai warna port (ART.md §4) maupun warna grade (D17).",
    "Uji siluet: lira dengan efek mati tetap terbaca (lembar siluet).",
    "Kemewahan datang dari lapisan & urutan animasi, bukan dari menambah warna di luar palet glow.",
  ]);
  return N;
}
function tidebellDisplaySheet() {
  const N = "SM_Display_Mythic_Tidebell — pajangan khusus (Kolam Pasang)";
  titlePart(N, "Pajangan khusus Mythical (bukan pedestal bersama) · kelas besar 800–2.000 segitiga · pivot tengah bawah · area pajangan plot (GDD 16.2) · strip grade anggur #A3195B");
  const cw = 462, ch = 440, g = 12, col = (i) => 24 + i * (cw + g), r1 = 96, r2 = r1 + ch + g;
  const d = tideDisplayMythic(tidebellLyre(), false), dl = tideDisplayMythic(tidebellLyre("all"), true);
  part(N, "Depan", col(0), r1, cw, ch, fitCell(d, "front", 0, 0, cw, ch, { title: "DEPAN (+Z)", gridStep: 0.5, dimsOn: true }));
  part(N, "Samping", col(1), r1, cw, ch, fitCell(d, "right", 0, 0, cw, ch, { title: "SAMPING KANAN (+X)", gridStep: 0.5, dimsOn: true }));
  part(N, "Atas", col(2), r1, cw, ch, fitCell(d, "top", 0, 0, cw, ch, { title: "ATAS (+Y)", gridStep: 0.5, dimsOn: true }));
  part(N, "3/4", col(3), r1, cw, ch, fitCell(d, "q34", 0, 0, cw, ch, { title: "TAMPILAN 3/4 · efek mati" }));
  part(N, "3/4 nyala", col(0), r2, cw, ch, fitCell(dl, "q34", 0, 0, cw, ch, { title: "TAMPILAN 3/4 · efek nyala (idle + puncak)", dark: true }));
  let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>PELAT NOMOR SERI (SurfaceGui)</text>`;
  s += `<rect x="40" y="70" width="382" height="140" rx="8" fill="${C.P03}" stroke="${C.P02}" stroke-width="3"/><rect x="40" y="70" width="382" height="14" rx="4" fill="${GRADES[3].hex}"/>`;
  s += TIDEBELL.logo(100, 146, 36);
  s += `<text x="156" y="122" font-size="20" font-weight="700" fill="${C.P00}" ${FONT}>TIDEBELL</text><text x="156" y="146" font-size="13" fill="${C.P01}" ${FONT}>Lira lonceng · MYTHICAL</text><text x="156" y="188" font-size="30" font-weight="700" fill="${C.P00}" ${FONT}>#07 / 50</text>`;
  ["Pelat di bibir kolam depan, strip grade anggur di atas.", "Teks & logo oleh kode; nomor seri dari server."].forEach((l, i) => (s += `<text x="14" y="${250 + i * 18}" font-size="12" fill="${INK}" ${FONT}>${esc(l)}</text>`));
  part(N, "Pelat seri", col(1), r2, cw, ch, s);
  part(N, "Skala", col(2), r2, cw, ch, fitCell([...avatar(), ...translate(d, [4.2, 0, 0])], "front", 0, 0, cw, ch, { title: "SKALA vs AVATAR (depan)", gridStep: 1, dimsOn: true }));
  textCell(N, "Catatan", col(3), r2, cw, ch, "CATATAN", [
    "Kolam batu Ø 3,5 stud berair (P11) + batu tengah",
    "  tempat lira berdiri; lengkung batu 5,6 stud di belakang.",
    "4 kerang di bibir kolam, mutiara di kunci lengkung.",
    "Mesh glow pajangan (terpisah dari lira):",
    "  SM_Display_Mythic_Tidebell_Glow = G00 (inlay lengkung)",
    "  SM_Display_Mythic_Tidebell_Glow2 = G01 (riak kolam)",
    "Air: part transparan + tekstur riak bergerak (kode).",
    "Tanpa kaca: lira terbuka, dijaga collision invisible.",
    "Strip grade (_Grade) = #A3195B, oleh kode.",
  ]);
  return N;
}

// ================================================================ roster band Rare + Epic (D16 Gate 4) — data
// kolom: id, nama, grade, tema, genre/era, palet [P..], alat + arketipe, detail (Epic: detail unik + glow; Rare: aksen), lore, cek nama, sudah ada arketipe dasar?
export const ROSTER = [
  ["ember-turbine", "Ember Turbine", "epic", "Rock", "stoner / hard rock · 70-an", ["P12", "P00", "P08"], "Gitar LP-style", "sirip pembuang panas di sisi bass · _Glow G00", "Band bengkel yang menyetel amplinya sepanas mesin jet.", "bersih (Turbine, Ember: nama lain)", true],
  ["clinker-loom", "Clinker Loom", "epic", "Rock", "industrial / post-punk · awal 80-an", ["P00", "P12", "P02"], "Drum kit (snare)", "simpai rantai di snare · _Glow G00", "Pekerja pengecoran yang memukul ritme dari tungku tua.", "bersih 2026-12-09 (The Loom: nama lain) · ganti nama", false],
  ["indigo-parlor", "Indigo Parlor", "epic", "Jazz", "swing · 40-an", ["P14", "P04", "P03"], "Mic kondenser", "kisi kipas art-deco · _Glow G02", "Orkes kecil penghuni ruang dansa hotel yang sudah lama tutup.", "bersih (Indigo Swing: nama lain)", false],
  ["moonlit-tram", "Moonlit Tram", "epic", "Jazz", "bossa nova · 60-an", ["P11", "P05", "P15"], "Gitar akustik", "headstock pantograf trem · _Glow G01", "Duo yang hanya bermain di gerbong trem terakhir malam hari.", "bersih (Tram, The Moonlit Wild: nama lain)", true],
  ["aphelion-desk", "Aphelion Desk", "epic", "Elektronik", "space-synth · pertengahan 70-an", ["P14", "P02", "P15"], "Synth", "sirip orbit di ujung · _Glow G02", "Kuartet yang konon merekam di observatorium yang hilang.", "bersih 2026-12-09 (Aphelion: band/label lain) · ganti nama", false],
  ["bitrate-beacon", "Bitrate Beacon", "epic", "Elektronik", "chiptune · 2000-an", ["P11", "P00", "P10"], "Controller", "layar piksel timbul · _Glow G01", "Dua penjaga mercusuar yang membuat lagu dari konsol bekas.", "bersih 2026-12-09 (tidak ada hasil musik) · ganti nama", false],
  ["sugar-satellite", "Sugar Satellite", "epic", "Pop", "bubblegum / girl-group · 60-an", ["P09", "P15", "P10"], "Mic dinamis", "cincin antena satelit · _Glow G03", "Trio penyanyi yang suaranya pertama kali diputar lewat radio amatir.", "bersih (Sun Satellite: nama lain)", true],
  ["penthouse-curfew", "Penthouse Curfew", "epic", "Pop", "city pop · 80-an", ["P11", "P09", "P15"], "Keyboard", "panel bulan sabit · _Glow G03", "Band atap gedung yang lagunya selalu selesai saat lampu kota padam.", "bersih 2026-12-09 (Penthouse, Curfew: nama lain) · ganti nama", false],
  ["juniper-ferry", "Juniper Ferry", "epic", "Akustik", "folk duo · 60-an", ["P06", "P05", "P11"], "Gitar akustik", "pickguard daun juniper · _Glow G00", "Duo yang bermain di kapal feri antarpulau setiap Minggu.", "bersih (Juniper, The Junipers: nama lain)", true],
  ["static-porch", "Static Porch", "epic", "Podcast", "talk radio malam · 80-an", ["P01", "P08", "P04"], "Mic broadcast", "lengan teleskop · _Glow G00", "Siaran obrolan tengah malam dari teras rumah penyiarnya.", "bersih (Static Stage, Porch Talk: nama lain)", false],
  ["brittle-coil", "Brittle Coil", "rare", "Rock", "grunge · 90-an", ["P01", "P07", "P13"], "Gitar S-style", "lakban garis di badan", "Band garasi yang semua amplinya pinjaman.", "bersih 2026-12-09 (Coil, Brittle Bones: nama lain) · ganti nama", true],
  ["rust-comet", "Rust Comet", "rare", "Rock", "garage punk · 70-an", ["P12", "P00", "P15"], "Gitar T-style", "stiker komet (bentuk, tanpa teks)", "Trio cepat yang lagunya tak pernah lebih dari dua menit.", "bersih (Rust, Comet: nama lain)", true],
  ["brine-fins", "Brine Fins", "rare", "Rock", "surf rock · 60-an", ["P11", "P15", "P05"], "Gitar S-style", "garis ombak di pickguard", "Band pantai yang berlatih di gudang papan selancar.", "bersih 2026-12-09 (Brine, The Fins: nama lain) · ganti nama", true],
  ["gravel-sparrow", "Gravel Sparrow", "rare", "Rock", "rockabilly · 50-an", ["P09", "P15", "P00"], "Gitar T-style", "binding dua warna", "Kuartet jalanan yang tampil di pom bensin pinggir kota.", "bersih (Gravel, Sparrows: nama lain)", true],
  ["tin-basilisk", "Tin Basilisk", "rare", "Rock", "heavy metal · 80-an", ["P00", "P03", "P12"], "Gitar LP-style", "garis taring perak di top", "Band metal yang panggungnya dibuat dari kaleng daur ulang.", "bersih (Tin Hat: nama lain)", true],
  ["folded-margin", "Folded Margin", "rare", "Rock", "emo · 2000-an", ["P14", "P15", "P09"], "Bass", "pickguard origami", "Band sekolah yang menulis lirik di pesawat kertas.", "bersih 2026-12-09 (tidak ada hasil musik) · ganti nama", false],
  ["saffron-quay", "Saffron Quay", "rare", "Jazz", "blues · 50-an", ["P08", "P07", "P00"], "Amp", "grill kain bermotif garis", "Pemain blues dermaga yang amplinya selalu basah garam.", "bersih (Saffron, Dusk Saffron: nama lain)", true],
  ["cobalt-tea-room", "Cobalt Tea Room", "rare", "Jazz", "gypsy jazz · 30-an", ["P14", "P05", "P04"], "Gitar akustik", "rosette biru kobalt", "Trio senar yang bermain di kedai teh sempit.", "bersih (Cobalt, Tea Rooom: nama lain)", true],
  ["punchcard-organ", "Punchcard Organ", "rare", "Jazz", "soul jazz · 60-an", ["P07", "P08", "P04"], "Keyboard", "pipi kayu bergaris", "Pemain organ kantor akuntan yang baru bermain setelah jam tutup.", "bersih 2026-12-09 (PunchCard, The Organ: nama lain) · ganti nama", false],
  ["damson-alley-five", "Damson Alley Five", "rare", "Jazz", "big band · 40-an", ["P14", "P08", "P15"], "Mic kondenser", "cincin ungu di kepala mic", "Lima pemain dari satu gang yang bergantian memakai satu mic.", "bersih 2026-12-09 (Damson Sky, Damson Blaze: nama lain) · ganti nama", false],
  ["chenille-lobby", "Chenille Lobby", "rare", "Jazz", "lounge · 60-an", ["P09", "P07", "P04"], "Bass", "pelat jari beludru", "Band lounge hotel dengan karpet merah yang tak pernah diganti.", "bersih 2026-12-09 (Chenille Sisters: nama lain) · ganti nama", false],
  ["persimmon-strobe", "Persimmon Strobe", "rare", "Elektronik", "italo-disco · 80-an", ["P09", "P03", "P15"], "Synth", "garis persik di panel", "Duo disko yang lampunya lebih terkenal daripada lagunya.", "bersih 2026-12-09 (Persimmon: nama lain) · ganti nama", false],
  ["vault-daybreak", "Vault Daybreak", "rare", "Elektronik", "house · 90-an", ["P11", "P00", "P10"], "Mixer 4ch", "pipi kayu diganti teal", "DJ bawah tanah yang pestanya selalu selesai saat subuh.", "bersih 2026-12-09 (Vault, Daybreak: nama lain) · ganti nama", true],
  ["cabinet-scanline", "Cabinet Scanline", "rare", "Elektronik", "synthwave · 2010-an", ["P14", "P09", "P11"], "Synth", "strip grid di sirip", "Produser yang merekam ulang suara mesin arkade tua.", "bersih 2026-12-09 (tidak ada hasil musik) · ganti nama", false],
  ["dynamo-trellis", "Dynamo Trellis", "rare", "Elektronik", "drum & bass · 90-an", ["P11", "P10", "P00"], "Controller", "pad berwarna daun", "Kolektif yang tampil di kebun kota dengan genset sewaan.", "bersih 2026-12-09 (Dynamo, Trellis: nama lain) · ganti nama", false],
  ["pastel-motorway", "Pastel Motorway", "rare", "Elektronik", "vaporwave · 2010-an", ["P15", "P11", "P09"], "Keyboard", "tuts pastel", "Musisi kamar yang hanya membuat lagu untuk jalan tol malam.", "bersih (The Pastels: nama lain)", false],
  ["gumdrop-signal", "Gumdrop Signal", "rare", "Pop", "bubblegum · 60-an", ["P09", "P15", "P11"], "Mic dinamis", "cincin permen di gagang", "Grup vokal yang lagunya diputar di toko permen.", "bersih (Gumdrop Conspiracy: nama lain)", true],
  ["airmail-sequins", "Airmail Sequins", "rare", "Pop", "disco · 70-an", ["P14", "P10", "P15"], "Bass", "garis emas di badan", "Band disko yang mengirim kartu pos ke setiap kota yang dikunjungi.", "bersih 2026-12-09 (The Sequins: nama lain) · ganti nama", false],
  ["saturday-origami", "Saturday Origami", "rare", "Pop", "teen pop · 2000-an", ["P15", "P09", "P14"], "Gitar S-style", "pickguard lipat origami", "Grup remaja yang hanya latihan di hari Sabtu.", "bersih (Origami Angel: nama lain)", true],
  ["marigold-concourse", "Marigold Concourse", "rare", "Pop", "city pop · 80-an", ["P08", "P11", "P15"], "Synth", "kenop marigold", "Band pusat perbelanjaan yang lagunya diputar di eskalator.", "bersih 2026-12-09 (Marigold, Concourse: nama lain) · ganti nama", false],
  ["lilac-freeway", "Lilac Freeway", "rare", "Pop", "indie pop · 2010-an", ["P14", "P15", "P05"], "Keyboard", "tuts lilac", "Band jalan raya yang menulis lagu di bus antarkota.", "bersih (Lilac Daze, Lilac Kings: nama lain)", false],
  ["willow-bench", "Willow Bench", "rare", "Akustik", "singer-songwriter · 70-an", ["P06", "P11", "P15"], "Gitar akustik", "rosette daun dedalu", "Penyanyi taman yang selalu duduk di bangku yang sama.", "bersih (Under The Willow: nama lain)", true],
  ["thistle-and-rail", "Thistle & Rail", "rare", "Akustik", "bluegrass", ["P07", "P05", "P14"], "Gitar akustik", "pickguard bunga thistle", "Kelompok senar yang bermain di stasiun kereta kecil.", "bersih (Thistle & Lace, The Rails: nama lain)", true],
  ["kettle-and-toast", "Kettle & Toast", "rare", "Podcast", "podcast pagi · masa kini", ["P08", "P15", "P07"], "Mic broadcast", "spons mic dua warna", "Dua sahabat yang siaran sambil sarapan.", "bersih 2026-12-09 (Toast Club, Scared Little Toaster: nama lain) · ganti nama", false],
  ["deadbolt-broadcast", "Deadbolt Broadcast", "rare", "Podcast", "drama radio misteri · 40-an", ["P14", "P00", "P10"], "Mic kondenser", "cincin mata burung hantu (bentuk)", "Biro detektif radio yang kasusnya selalu selesai jam 3 pagi.", "bersih 2026-12-09 (Deadbolt: nama lain) · ganti nama", false],
];
// usulan gelombang M3 (pemilik memilih): Epic 4 + Rare 8, diutamakan alat yang arketipe dasarnya sudah ada (M0–M1)
export const M3_PICK = ["ember-turbine", "moonlit-tram", "sugar-satellite", "juniper-ferry", "brittle-coil", "tin-basilisk", "brine-fins", "saffron-quay", "cobalt-tea-room", "vault-daybreak", "gumdrop-signal", "willow-bench"];
function rosterSheet() {
  const N = "Roster 35 band istimewa — Rare 25 + Epic 10 (Gate 4: setujui nama)";
  titlePart(N, "GDD 16.0, D16 · tema: 4 kota (GDD 6) + akustik & podcast · semua nama dicek di internet 2026-12-09 (legendary/NAME_CHECK.md) · ★ = usulan gelombang M3 (Epic 4 + Rare 8)");
  const cols = [["", 26], ["Grade", 92], ["Nama", 190], ["Tema", 92], ["Genre / era", 230], ["Palet", 80], ["Alat (arketipe)", 140], ["Detail grade", 270], ["Lore (1 baris)", 450], ["Cek nama", 270]];
  const rowH = 30, y0 = 96;
  let s = `<rect width="1920" height="${rowH * (ROSTER.length + 1) + 30}" fill="#FFFFFF"/>`;
  let x = 24;
  const xs = cols.map(([, w]) => { const v = x; x += w; return v; });
  cols.forEach(([t], i) => (s += `<text x="${xs[i] + 6}" y="20" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(t)}</text>`));
  ROSTER.forEach(([id, name, grade, theme, genre, pal, inst, detail, lore, check, hasBase], r) => {
    const y = 30 + r * rowH;
    if (r % 2) s += `<rect x="20" y="${y}" width="1880" height="${rowH}" fill="#F8F5F0"/>`;
    const gr = GRADES.find((g) => g.id === grade);
    if (M3_PICK.includes(id)) s += `<text x="${xs[0] + 6}" y="${y + 20}" font-size="15" fill="${C.P08}" ${FONT}>★</text>`;
    s += gradeChip(gr, xs[1] + 4, y + 5, 80, 20).replace(/font-size="15"/, 'font-size="10.5"').replace(/y="(\d+(\.\d+)?)" text-anchor/, (m, v) => `y="${y + 19}" text-anchor`);
    s += `<text x="${xs[2] + 6}" y="${y + 20}" font-size="12.5" font-weight="700" fill="${INK}" ${FONT}>${esc(name)}</text>`;
    s += `<text x="${xs[3] + 6}" y="${y + 20}" font-size="11.5" fill="${INK}" ${FONT}>${esc(theme)}</text>`;
    s += `<text x="${xs[4] + 6}" y="${y + 20}" font-size="11.5" fill="${INK}" ${FONT}>${esc(genre)}</text>`;
    pal.forEach((pid, k) => (s += `<rect x="${xs[5] + 6 + k * 22}" y="${y + 7}" width="18" height="16" rx="3" fill="${C[pid]}" stroke="${INK}" stroke-width="0.5"/>`));
    s += `<text x="${xs[6] + 6}" y="${y + 20}" font-size="11.5" fill="${INK}" ${FONT}>${esc(inst)}${hasBase ? "" : " ¹"}</text>`;
    s += `<text x="${xs[7] + 6}" y="${y + 20}" font-size="11" fill="${MUTED}" ${FONT}>${esc(detail)}</text>`;
    s += `<text x="${xs[8] + 6}" y="${y + 20}" font-size="11" fill="${INK}" ${FONT}>${esc(lore)}</text>`;
    s += `<text x="${xs[9] + 6}" y="${y + 20}" font-size="10.5" fill="${MUTED}" ${FONT}>${esc(check)}</text>`;
  });
  const yb = 30 + ROSTER.length * rowH + 16;
  s += `<text x="24" y="${yb}" font-size="11" fill="${MUTED}" ${FONT}>¹ arketipe dasar alat ini (bass, keyboard, synth, drum, controller, mic kondenser/broadcast) baru dirancang di M2 (ART.md §7.3); lembar Rare/Epic-nya menunggu itu. ★ dipilih dari alat yang dasarnya sudah ada.</text>`;
  part(N, "Tabel roster", 0, y0, 1920, rowH * (ROSTER.length + 1) + 30, s);
  return N;
}

// ================================================================ gelombang M3: band Rare + Epic (D16 Tahap E, D19)
const ARCH = {
  S: { cat: "Guitar", label: "Gitar S-style", base: () => guitarS(), ports: GUITAR_PORTS, S: 112, grid: 0.25, t5: () => guitarTier("SStyle", 5), neck: true },
  T: { cat: "Guitar", label: "Gitar T-style", base: () => guitarT(), ports: GUITAR_PORTS, S: 112, grid: 0.25, t5: () => guitarTier("TStyle", 5), neck: true },
  LP: { cat: "Guitar", label: "Gitar LP-style", base: () => guitarLP(), ports: GUITAR_PORTS, S: 112, grid: 0.25, t5: () => guitarTier("LPStyle", 5), neck: true },
  AC: { cat: "Guitar", label: "Gitar akustik", base: () => guitarAcoustic(), ports: GUITAR_PORTS, S: 112, grid: 0.25, t5: () => acousticTier(5), neck: true },
  MIC: { cat: "Mic", label: "Mic dinamis", base: () => micDynamic(), ports: MIC_PORTS, S: 380, grid: 0.1, t5: () => micTier(5), neck: false },
  AMP: { cat: "Amp", label: "Amp", base: () => ampBasic(), ports: AMP_PORTS, S: 110, grid: 0.25, t5: () => ampTier(5), neck: false },
  MIX: { cat: "Mixer", label: "Mixer 4ch", base: () => mixer4(), ports: MIXER_PORTS, S: 130, grid: 0.25, t5: () => mixerTier(5), neck: false },
};
const wrapText = (str, n = 52) => {
  const out = [""];
  for (const w of str.split(" ")) {
    const cur = out[out.length - 1];
    if (cur && (cur + " " + w).length > n) out.push("  " + w);
    else out[out.length - 1] = cur ? cur + " " + w : w;
  }
  return out;
};
const tiltAt = (prims, deg, c) => translate(tilt(translate(prims, [-c[0], -c[1], -c[2]]), deg), c);
const camel = (id) => id.split("-").map((w) => w[0].toUpperCase() + w.slice(1)).join("");
// logo sederhana dari motif (tanpa huruf)
function motifLogo(motif, pal) {
  const [a, b, c] = pal.map((id) => C[id]);
  return (cx, cy, R, dark = false) => {
    let s = dark ? `<rect x="${cx - R * 1.4}" y="${cy - R * 1.4}" width="${R * 2.8}" height="${R * 2.8}" rx="12" fill="#1B1A24"/>` : "";
    s += `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${a}"/>`;
    const P = (pts, col) => `<polygon points="${pts.map(([x, y]) => `${f1(cx + x * R)},${f1(cy - y * R)}`).join(" ")}" fill="${col}"/>`;
    const L = (x1, y1, x2, y2, col, w = 0.08) => `<line x1="${f1(cx + x1 * R)}" y1="${f1(cy - y1 * R)}" x2="${f1(cx + x2 * R)}" y2="${f1(cy - y2 * R)}" stroke="${col}" stroke-width="${f1(w * R)}" stroke-linecap="round"/>`;
    const Ci = (x, y, r, col) => `<circle cx="${f1(cx + x * R)}" cy="${f1(cy - y * R)}" r="${f1(r * R)}" fill="${col}"/>`;
    switch (motif) {
      case "fins": for (const y of [0.35, 0, -0.35]) s += P([[-0.55, y - 0.1], [0.45, y - 0.1], [0.6, y + 0.1], [-0.4, y + 0.1]], y ? b : c); break;
      case "tram": s += L(-0.5, -0.35, 0.5, -0.35, b, 0.1) + P([[0, 0.65], [0.3, 0.15], [0, -0.3], [-0.3, 0.15]], "none").replace('fill="none"', `fill="none" stroke="${b}" stroke-width="${f1(0.08 * R)}"`) + Ci(0, 0.65, 0.09, c); break;
      case "satellite": s += Ci(0, 0, 0.32, b) + `<ellipse cx="${cx}" cy="${cy}" rx="${f1(0.72 * R)}" ry="${f1(0.22 * R)}" fill="none" stroke="${c}" stroke-width="${f1(0.08 * R)}" transform="rotate(-20 ${cx} ${cy})"/>` + L(0.32, 0.32, 0.6, 0.6, b, 0.06) + Ci(0.62, 0.62, 0.07, c); break;
      case "leaf": s += P([[0, 0.7], [0.4, 0.2], [0.25, -0.35], [0, -0.55], [-0.25, -0.35], [-0.4, 0.2]], b) + L(0, 0.6, 0, -0.55, c, 0.06); break;
      case "tape": s += P([[-0.7, -0.3], [-0.6, -0.48], [0.7, 0.3], [0.6, 0.48]], b) + P([[-0.7, 0.3], [-0.6, 0.48], [0.7, -0.3], [0.6, -0.48]], c); break;
      case "fang": s += P([[-0.45, 0.4], [-0.1, 0.4], [-0.27, -0.45]], b) + P([[0.1, 0.4], [0.45, 0.4], [0.27, -0.45]], b) + L(-0.6, 0.45, 0.6, 0.45, c, 0.08); break;
      case "wave": for (const k of [0.25, -0.15]) s += `<path d="M ${f1(cx - 0.7 * R)} ${f1(cy - k * R)} q ${f1(0.35 * R)} ${f1(-0.3 * R)} ${f1(0.7 * R)} 0 t ${f1(0.7 * R)} 0" fill="none" stroke="${k > 0 ? b : c}" stroke-width="${f1(0.12 * R)}" stroke-linecap="round"/>`; break;
      case "sun": s += Ci(0, -0.15, 0.35, b); for (let i = 0; i < 7; i++) { const t = rad(15 + i * 25); s += L(0.45 * Math.cos(t), -0.15 + 0.45 * Math.sin(t), 0.7 * Math.cos(t), -0.15 + 0.7 * Math.sin(t), c, 0.07); } s += `<rect x="${f1(cx - R)}" y="${f1(cy + 0.15 * R)}" width="${f1(2 * R)}" height="${f1(0.06 * R)}" fill="${c}"/>`; break;
      case "cup": s += P([[-0.45, 0.25], [0.35, 0.25], [0.28, -0.35], [-0.38, -0.35]], b) + `<circle cx="${f1(cx + 0.45 * R)}" cy="${f1(cy - 0.0 * R)}" r="${f1(0.16 * R)}" fill="none" stroke="${b}" stroke-width="${f1(0.07 * R)}"/>` + L(-0.55, -0.45, 0.45, -0.45, c, 0.07) + L(-0.15, 0.4, -0.05, 0.6, c, 0.05) + L(0.05, 0.4, 0.15, 0.6, c, 0.05); break;
      case "aurora": for (const [r, col] of [[0.7, b], [0.5, c], [0.3, b]]) s += `<path d="M ${f1(cx - r * R)} ${f1(cy + 0.3 * R)} A ${f1(r * R)} ${f1(r * R)} 0 0 1 ${f1(cx + r * R)} ${f1(cy + 0.3 * R)}" fill="none" stroke="${col}" stroke-width="${f1(0.1 * R)}"/>`; break;
      case "drop": s += P([[0, 0.6], [0.35, 0.05], [0.3, -0.3], [0, -0.45], [-0.3, -0.3], [-0.35, 0.05]], b) + Ci(-0.1, 0.05, 0.08, c) + Ci(0.12, -0.15, 0.06, c); break;
      case "willow": s += L(-0.6, 0.5, 0.6, 0.5, b, 0.08); for (const x of [-0.45, -0.2, 0.05, 0.3, 0.5]) s += L(x, 0.5, x - 0.05, -0.2 - Math.abs(x) * 0.3, c, 0.05); break;
    }
    return s;
  };
}
function makeSpecial(sp) {
  const A = ARCH[sp.arch];
  const gr = GRADES.find((g) => g.id === sp.grade);
  const mesh = `SM_${A.cat}_${gr.name === "Epic" ? "Epic" : "Rare"}_${camel(sp.id)}`;
  const slots = { a: C[sp.palette[0][0]], b: C[sp.palette[1][0]], c: C[sp.palette[2][0]] };
  const inst = () => sp.inst(A.base());
  const legend = () => (sp.glow ? [...inst(), ...sp.glow()] : inst());
  const flatItem = (p) => (sp.arch === "AMP" ? rotYdeg(p, 45) : p);
  const pedestal = (item) => [...(A.neck ? pedestalWith(item, slots.a) : pedestalWithFlat(flatItem(item), slots.a)), box("Strip grade (_Grade)", gr.hex, [-0.42, 0.62, 1.29], [0.42, 0.68, 1.318])];
  return {
    ...sp, gr, mesh, slots, A,
    theme: sp.theme, city: sp.cityLabel ?? `Kota ${sp.theme}`, accent: slots.a,
    kind: `band ${gr.name}`, gradeName: gr.name, gradeWord: gr.name.toLowerCase(),
    identitySub: `Band fiktif orisinal (GDD 16.0, D16, D19) · grade ${gr.name} ${gr.hex} · tema ${sp.theme} · pasokan ${gr.supply.toLocaleString("id-ID")} · gelombang M3`,
    palette: sp.palette, glows: sp.glowSpec ? [sp.glowSpec] : [],
    logo: motifLogo(sp.motif, sp.palette.map((p) => p[0])), logoNote: [`Motif: ${sp.motifName}.`, "Tanpa huruf; terbaca di ukuran ikon (kanan)."],
    identity: [
      `Nama: ${sp.name.toUpperCase()}`, `Genre: ${sp.genre}`, `Era inspirasi: ${sp.era} (nuansa saja).`, "",
      ...sp.lore, "",
      ...wrapText(`Anggota: ${sp.members.map((m) => `${m.name} (${m.role})`).join(", ")}.`),
      `Alat ${gr.name}: ${A.label}, merek fiktif ${sp.brand}.`, "  Tanpa logo/teks di alat (ART.md §2.3).",
    ],
    nameCheck: [...wrapText(`"${sp.name}" band: ${sp.check}.`), "Nama anggota = nama panggung fiktif, satu kata.", "Rincian: special/roster/ROSTER.md,", "  legendary/NAME_CHECK.md.", "", "Aturan: tidak meniru band nyata (nama, logo,", "  kostum ikonik, riasan, formasi, pose). Tanpa wajah."].flat(),
    members: sp.members.map((m) => ({ ...m, build: () => [...kitMember(m.kit, slots), ...(m.extra ? m.extra(slots) : [])] })),
    inst, legend,
    display: () => pedestal(inst()),
    compareT5: [`T5 PRO (${A.label} biasa)`, "pembanding: sci-fi neon violet/aqua", A.t5()],
    silCompare: [[`${A.label} T5`, A.t5().filter((q) => !q.glow)], [`${A.label} T2`, A.base()]],
  };
}
function specialInstSheet(B) {
  const gr = B.gr;
  return sheet({
    name: `${B.mesh} — lembar orthografik`,
    subtitle: `${B.A.label} · grade ${gr.name} (${gr.hex}) · band ${B.name} · pivot tengah bawah · 1 stud = ${B.A.S} px, grid ${String(B.A.grid).replace(".", ",")} stud`,
    prims: B.inst(), ports: B.A.ports, S: B.A.S, gridStep: B.A.grid, scaleS: 48,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: B.A.cat.toLowerCase(), prims: B.inst() }],
    notes: [...B.instNotes, `Merek: ${B.brand} (fiktif, ART.md §2.3). Tanpa teks.`, "Port sama dengan arketipe dasarnya (satu config port).", `Hanya kosmetik: kualitas = ${B.A.label} T5 (GDD 16.2).`],
    swatches: B.instSwatches,
  });
}
function epicFxSheet(B) {
  const N = `${B.mesh} — grade Epic (efek)`;
  titlePart(N, "Epic = arketipe + 1 detail bentuk unik + 1 mesh _Glow (ART.md §2.4, D16). Denyut diatur kode/config. Port di posisi sama.");
  const cw = 364, ch = 420, g = 12, x = (i) => 24 + i * (cw + g);
  const cells = [
    [B.compareT5[0], B.compareT5[1], B.compareT5[2], "q34", true],
    ["EPIC · efek nyala", B.glowShort, B.legend(), "q34", true],
    ["EPIC · efek nyala · depan", "", B.legend(), "front", true],
    ["EPIC · efek mati", "uji siluet: detail unik tetap terbaca", B.inst(), "q34", false],
  ];
  cells.forEach(([t, sub, prims, v, dark], i) => part(N, t, x(i), 96, cw, ch, fitCell(prims, v, 0, 0, cw, ch, { title: t, sub, dark })));
  textCell(N, "Efek", x(4), 96, cw, ch, "DETAIL & EFEK EPIC", [...B.fxLines, "", `${B.mesh}_Glow = ${B.glowSpec[0]}`, "Satu mesh, satu warna palet glow.", "Kode: denyut lembut ±2 dtk saat dimainkan.", "Mode hemat: Neon statis.", "Tidak ada warna port (ART.md §4)."]);
  return N;
}
function writeSpecial(B) {
  const dir = `special/${B.grade}/${B.id}`;
  write(`${dir}/${B.id}_identity.svg`, composeSheet(bandIdentity(B), 1920, 1000));
  write(`${dir}/${B.id}_members.svg`, composeSheet(bandMembers(B), 1920, 1000));
  write(`${dir}/${B.mesh}_sheet.svg`, specialInstSheet(B));
  if (B.grade === "epic") write(`${dir}/${B.mesh}_epic.svg`, composeSheet(epicFxSheet(B), 1920, 540));
  write(`${dir}/${B.id}_silhouette.svg`, composeSheet(bandSilhouette(B), 1920, 780));
}
// bantuan bentuk
const gBeamPath = (name, g, pts, z, t = 0.02) => pts.slice(1).map((q, i) => glowBeam(name, g, [pts[i][0], pts[i][1], z], [q[0], q[1], z], t));
const SPECIALS = [
  // ---------------- EPIC
  { id: "ember-turbine", name: "Ember Turbine", grade: "epic", theme: "Rock", arch: "LP", genre: "stoner / hard rock", era: "70-an", brand: "Aurora Strings",
    palette: [["P12", "warna utama (aksen pedestal)"], ["P00", "dasar gelap"], ["P08", "aksen panas"], ["P03", "logam"]],
    lore: ["Lore: Band bengkel yang menyetel amplinya", "  sepanas mesin jet; gitarnya diberi sirip", "  pembuang panas agar tidak meleleh."],
    motif: "fins", motifName: "3 sirip miring", check: "bersih (Turbine, Ember: nama lain)",
    inst: (b) => [...recolor(b, { [C.P07]: C.P12, [C.P06]: C.P08 }), ...[0.72, 0.84, 0.96].map((y) => prism("Detail unik: sirip panas", C.P00, [[-0.48, y], [-0.68, y + 0.02], [-0.68, y + 0.06], [-0.48, y + 0.05]], -0.06, 0.06))],
    glow: () => [0.72, 0.84, 0.96].map((y) => glowBeam("Tepi sirip (_Glow)", G.G00, [-0.5, y + 0.04, 0.065], [-0.67, y + 0.045, 0.065], 0.018)),
    glowSpec: ["G00", "tepi sirip panas"], glowShort: "tepi sirip panas G00",
    fxLines: ["Detail unik: 3 sirip pembuang panas", "  di sisi bass badan atas (siluet beda).", "Glow: tepi luar ketiga sirip."],
    instNotes: ["LP-style warna bata + top amber.", "Detail unik: 3 sirip baja di sisi bass atas.", "Lebar 1,22 stud (+sirip) · tinggi 2,84 · tebal 0,22."],
    instSwatches: [{ id: "P12", part: "badan" }, { id: "P08", part: "top" }, { id: "P00", part: "sirip, humbucker" }, { id: "P03", part: "bridge, tuner" }],
    members: [
      { name: "Kade", role: "vokal", trait: "kacamata las di dahi", kit: { base: "kaus", outer: "jaket", hair: "panjang", hairColor: C.P00 }, extra: () => [box("Kacamata las", C.P08, [-0.64, 4.7, -0.1], [0.64, 4.92, 0.68])] },
      { name: "Rivo", role: "gitar", trait: "coverall montir + kunci di saku", kit: { base: "kemeja", hair: "mengembang", hairColor: C.P07 }, extra: (s) => [box("Coverall", s.b, [-1.04, 0.3, -0.54], [1.04, 4.0, 0.54]), box("Kunci pas", C.P03, [0.5, 2.6, 0.54], [0.62, 3.3, 0.58])] },
      { name: "Bix", role: "bass", trait: "sarung tangan bengkel besar", kit: { base: "kaus", hair: "pendek", hairColor: C.P05, hat: "kupluk" }, extra: () => [box("Sarung tangan", C.P08, [-2.1, 1.8, -0.5], [-0.98, 2.5, 0.5]), box("Sarung tangan", C.P08, [0.98, 1.8, -0.5], [2.1, 2.5, 0.5])] },
      { name: "Moss", role: "drum", trait: "rompi rantai bahu", kit: { base: "cutbray", outer: "rompi", hair: "kuncir", hairColor: C.P07 }, extra: () => [box("Rantai bahu", C.P03, [-1.06, 3.85, 0.5], [1.06, 3.95, 0.57])] },
    ] },
  { id: "moonlit-tram", name: "Moonlit Tram", grade: "epic", theme: "Jazz", arch: "AC", genre: "bossa nova", era: "60-an", brand: "Solstice Pro",
    palette: [["P11", "warna utama (aksen pedestal)"], ["P05", "pasir"], ["P15", "terang"], ["P03", "logam pantograf"]],
    lore: ["Lore: Duo yang hanya bermain di gerbong trem", "  terakhir malam hari; headstock gitarnya", "  meniru pantograf trem."],
    motif: "tram", motifName: "pantograf belah ketupat + bulan", check: "bersih (Tram, The Moonlit Wild: nama lain)",
    inst: (b) => [...recolor(b, { [C.P07]: C.P11 }), beam("Detail unik: pantograf", C.P03, [0, 2.68, 0.02], [-0.16, 2.96, 0.02], 0.03), beam("Detail unik: pantograf", C.P03, [0, 2.68, 0.02], [0.16, 2.96, 0.02], 0.03), beam("Detail unik: pantograf", C.P03, [-0.16, 2.96, 0.02], [0, 3.16, 0.02], 0.03), beam("Detail unik: pantograf", C.P03, [0.16, 2.96, 0.02], [0, 3.16, 0.02], 0.03), beam("Detail unik: pantograf", C.P03, [-0.18, 3.16, 0.02], [0.18, 3.16, 0.02], 0.035)],
    glow: () => [glowBeam("Kabel trem (_Glow)", G.G01, [-0.18, 3.18, 0.04], [0.18, 3.18, 0.04], 0.022)],
    glowSpec: ["G01", "palang pantograf"], glowShort: "palang pantograf G01",
    fxLines: ["Detail unik: pantograf belah ketupat", "  di atas headstock (siluet lebih tinggi).", "Glow: palang atas pantograf,", "  berkedip seperti percikan kabel trem."],
    instNotes: ["Akustik sisi teal + top pasir.", "Detail unik: pantograf logam di atas headstock.", "Tinggi 3,18 stud · lebar 1,28 · tebal 0,34."],
    instSwatches: [{ id: "P11", part: "sisi, punggung, bridge" }, { id: "P05", part: "top" }, { id: "P03", part: "pantograf, tuner" }, { id: "P15", part: "rosette, saddle" }],
    members: [
      { name: "Lua", role: "vokal & gitar", trait: "topi kondektur + syal", kit: { base: "gaun", hair: "sanggul", hairColor: C.P00, acc: ["syal"] }, extra: (s) => [cyl("Topi kondektur", s.a, { base: [0, 4.75, 0], len: 0.3, r0: 0.62, r1: 0.66, seg: 10 }), box("Lidah topi", C.P00, [-0.4, 4.75, 0.35], [0.4, 4.8, 0.85])] },
      { name: "Teo", role: "perkusi", trait: "rompi kondektur + lencana", kit: { base: "kemeja", outer: "rompi", hair: "pendek", hairColor: C.P07 }, extra: () => [cyl("Lencana", C.P03, { axis: "z", base: [-0.6, 3.5, 0.53], len: 0.03, r0: 0.12, seg: 8 })] },
    ] },
  { id: "sugar-satellite", name: "Sugar Satellite", grade: "epic", theme: "Pop", arch: "MIC", genre: "bubblegum / girl-group", era: "60-an", brand: "Kettle Audio",
    palette: [["P09", "warna utama (aksen pedestal)"], ["P15", "terang"], ["P10", "aksen kuning"], ["P03", "logam"]],
    lore: ["Lore: Trio penyanyi yang suaranya pertama kali", "  diputar lewat radio amatir; mic mereka", "  dikelilingi cincin antena kecil."],
    motif: "satellite", motifName: "planet + cincin orbit + antena", check: "bersih (Sun Satellite: nama lain)",
    inst: (b) => [...recolorParts(b, { "Gagang (meruncing)": C.P09, "Cincin aksen": C.P10 }), ...tiltAt(ringBeams("Detail unik: cincin antena", C.P03, [0, 0.68, 0], 0.26, "xz", 12, 0.025), 20, [0, 0.68, 0]), beam("Detail unik: antena", C.P03, [0.18, 0.82, 0], [0.32, 1.02, 0], 0.02), ball("Detail unik: ujung antena", C.P10, { center: [0.33, 1.04, 0], r: 0.03, seg: 6, rings: 3 })],
    glow: () => tiltAt(ringGlowY("Cincin satelit (_Glow)", G.G03, [0, 0.68, 0], 0.265, 12, 0.016), 20, [0, 0.68, 0]),
    glowSpec: ["G03", "cincin antena satelit"], glowShort: "cincin satelit G03",
    fxLines: ["Detail unik: cincin antena miring", "  mengelilingi kepala mic + antena kecil.", "Glow: cincin, berputar pelan (kode)."],
    instNotes: ["Mic dinamis gagang merah + cincin kuning.", "Detail unik: cincin satelit miring + antena.", "Tinggi 1,07 stud · lebar 0,6 (cincin)."],
    instSwatches: [{ id: "P09", part: "gagang" }, { id: "P03", part: "grill, cincin antena" }, { id: "P10", part: "cincin aksen, ujung antena" }],
    members: [
      { name: "Pippa", role: "vokal utama", trait: "pita rambut raksasa", kit: { base: "gaun", hair: "mengembang", hairColor: C.P07 }, extra: (s) => [prism("Pita rambut", s.b, [[-0.7, 5.0], [0, 5.2], [0.7, 5.0], [0.7, 5.5], [0, 5.3], [-0.7, 5.5]], -0.08, 0.08)] },
      { name: "Mimi", role: "vokal", trait: "jubah pendek berkilau", kit: { base: "gaun", hair: "kuncir", hairColor: C.P00 }, extra: (s) => [cape(s.c, 3.95, 2.2, 1.1)] },
      { name: "Nova", role: "vokal", trait: "anting satelit besar", kit: { base: "cutbray", hair: "panjang", hairColor: C.P05 }, extra: (s) => [-1, 1].map((k) => ball("Anting satelit", s.c, { center: [k * 0.72, 4.2, 0], r: 0.14, seg: 6, rings: 3 })) },
    ] },
  { id: "juniper-ferry", name: "Juniper Ferry", grade: "epic", theme: "Akustik", cityLabel: "semua kota (akustik)", arch: "AC", genre: "folk duo", era: "60-an", brand: "Kettle Audio",
    palette: [["P06", "warna utama (aksen pedestal)"], ["P05", "pasir"], ["P11", "daun"], ["P15", "terang"]],
    lore: ["Lore: Duo yang bermain di kapal feri", "  antarpulau setiap Minggu; pickguard", "  gitarnya berbentuk daun juniper."],
    motif: "leaf", motifName: "daun + tulang daun", check: "bersih (Juniper, The Junipers: nama lain)",
    inst: (b) => [...without(recolor(b, { [C.P07]: C.P06 }), "Pickguard"), prism("Detail unik: pickguard daun", C.P11, [[0.22, 0.52], [0.5, 0.58], [0.84, 0.96], [0.46, 0.88], [0.26, 0.74]], ACOUSTIC.zf, ACOUSTIC.zf + 0.008)],
    glow: () => gBeamPath("Tulang daun (_Glow)", G.G00, [[0.27, 0.58], [0.5, 0.74], [0.8, 0.94]], ACOUSTIC.zf + 0.012, 0.016),
    glowSpec: ["G00", "tulang daun"], glowShort: "tulang daun G00",
    fxLines: ["Detail unik: pickguard daun yang", "  menjulur keluar tepi badan (siluet beda).", "Glow: tulang daun, menyala dari pangkal", "  ke ujung."],
    instNotes: ["Akustik sisi oak + top pasir.", "Detail unik: pickguard daun hijau menjulur.", "Lebar 1,48 stud (+daun) · tinggi 2,74 · tebal 0,34."],
    instSwatches: [{ id: "P06", part: "sisi, punggung, leher" }, { id: "P05", part: "top" }, { id: "P11", part: "pickguard daun" }, { id: "P15", part: "rosette, saddle" }],
    members: [
      { name: "Wren", role: "vokal & gitar", trait: "jas hujan nelayan", kit: { base: "gaun", hair: "panjang", hairColor: C.P07 }, extra: (s) => [box("Jas hujan", s.c, [-1.08, 1.2, -0.58], [1.08, 4.05, 0.58]), box("Tudung", s.c, [-0.62, 3.7, -0.9], [0.62, 4.5, -0.45])] },
      { name: "Abe", role: "harmoni", trait: "topi kapten feri", kit: { base: "kemeja", outer: "rompi", hair: "pendek", hairColor: C.P15 }, extra: () => [cyl("Topi kapten", C.P15, { base: [0, 4.75, 0], len: 0.3, r0: 0.64, r1: 0.7, seg: 10 }), box("Lidah topi", C.P00, [-0.4, 4.75, 0.35], [0.4, 4.8, 0.85])] },
    ] },
  // ---------------- RARE
  { id: "brittle-coil", name: "Brittle Coil", grade: "rare", theme: "Rock", arch: "S", genre: "grunge", era: "90-an", brand: "Rustline",
    palette: [["P01", "warna utama (aksen pedestal)"], ["P07", "kedua"], ["P13", "aksen lakban"], ["P15", "terang"]],
    lore: ["Lore: Band garasi yang semua amplinya", "  pinjaman; gitarnya ditambal lakban."],
    motif: "tape", motifName: "dua lakban bersilang", check: "bersih (Coil, Brittle Bones: nama lain)",
    inst: (b) => [...recolor(b, { [C.P11]: C.P01, [C.P04]: C.P07 }), box("Aksen: lakban", C.P13, [-0.48, 0.3, 0.08], [0.5, 0.36, 0.087]), box("Aksen: lakban", C.P13, [-0.46, 0.44, 0.08], [0.48, 0.5, 0.087])],
    instNotes: ["S-style grafit + pickguard walnut.", "Aksen: 2 strip lakban di badan bawah.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P01", part: "badan" }, { id: "P07", part: "pickguard" }, { id: "P13", part: "lakban" }],
    members: [
      { name: "Grit", role: "vokal & gitar", trait: "kit: kaus + jaket + rambut panjang", kit: { base: "kaus", outer: "jaket", hair: "panjang", hairColor: C.P05 } },
      { name: "Sully", role: "bass", trait: "kit: kemeja + kupluk", kit: { base: "kemeja", hair: "pendek", hairColor: C.P07, hat: "kupluk" } },
      { name: "Ode", role: "drum", trait: "kit: kaus + rambut mengembang", kit: { base: "kaus", hair: "mengembang", hairColor: C.P00, acc: ["gelang"] } },
    ] },
  { id: "tin-basilisk", name: "Tin Basilisk", grade: "rare", theme: "Rock", arch: "LP", genre: "heavy metal", era: "80-an", brand: "Rustline",
    palette: [["P00", "warna utama (aksen pedestal)"], ["P03", "perak"], ["P12", "aksen"], ["P15", "terang"]],
    lore: ["Lore: Band metal yang panggungnya dibuat dari", "  kaleng daur ulang."],
    motif: "fang", motifName: "dua taring + garis perak", check: "bersih (Tin Hat: nama lain)",
    inst: (b) => [...recolor(b, { [C.P07]: C.P00, [C.P06]: C.P03 }), prism("Aksen: taring", C.P12, [[-0.3, 0.98], [-0.18, 0.98], [-0.24, 0.66]], 0.11, 0.116), prism("Aksen: taring", C.P12, [[0.18, 0.9], [0.3, 0.9], [0.24, 0.6]], 0.11, 0.116)],
    instNotes: ["LP-style hitam + top perak.", "Aksen: 2 taring merah bata di top.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P00", part: "badan" }, { id: "P03", part: "top" }, { id: "P12", part: "taring" }],
    members: [
      { name: "Vex", role: "vokal", trait: "kit: cutbray + rambut panjang + gelang", kit: { base: "cutbray", hair: "panjang", hairColor: C.P00, acc: ["gelang"] } },
      { name: "Bram", role: "gitar", trait: "kit: kaus + jaket + sabuk", kit: { base: "kaus", outer: "jaket", hair: "mengembang", hairColor: C.P07, acc: ["sabuk"] } },
      { name: "Ash", role: "bass", trait: "kit: kemeja + rompi", kit: { base: "kemeja", outer: "rompi", hair: "kuncir", hairColor: C.P00 } },
      { name: "Thane", role: "drum", trait: "kit: kaus + kupluk", kit: { base: "kaus", hair: "pendek", hairColor: C.P05, hat: "kupluk" } },
    ] },
  { id: "brine-fins", name: "Brine Fins", grade: "rare", theme: "Rock", arch: "S", genre: "surf rock", era: "60-an", brand: "Bluefret",
    palette: [["P11", "warna utama (aksen pedestal)"], ["P15", "terang"], ["P05", "pasir"], ["P01", "gelap"]],
    lore: ["Lore: Band pantai yang berlatih di gudang", "  papan selancar."],
    motif: "wave", motifName: "dua ombak", check: "bersih (Brine, The Fins: nama lain)",
    inst: (b) => [...recolor(b, { [C.P04]: C.P15 }), ...[[-0.32, 0.3], [-0.15, 0.4], [0.02, 0.3], [0.19, 0.4], [0.33, 0.3]].slice(1).map((q, i, arr) => { const pts = [[-0.32, 0.3], ...arr]; return beam("Aksen: garis ombak", C.P05, [pts[i][0], pts[i][1] + 0.3, 0.084], [q[0], q[1] + 0.3, 0.084], 0.03); })],
    instNotes: ["S-style teal + pickguard putih.", "Aksen: garis ombak pasir di pickguard.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P11", part: "badan" }, { id: "P15", part: "pickguard, pickup" }, { id: "P05", part: "garis ombak" }],
    members: [
      { name: "Kai", role: "gitar", trait: "kit: kemeja + pet", kit: { base: "kemeja", hair: "pendek", hairColor: C.P05, hat: "pet" } },
      { name: "Mina", role: "gitar", trait: "kit: atasan + rok + kuncir", kit: { base: "gaun", hair: "kuncir", hairColor: C.P00 } },
      { name: "Cal", role: "bass", trait: "kit: kaus + syal", kit: { base: "kaus", hair: "mengembang", hairColor: C.P05, acc: ["syal"] } },
      { name: "Rip", role: "drum", trait: "kit: kaus + bucket", kit: { base: "kaus", hair: "pendek", hairColor: C.P07, hat: "bucket" } },
    ] },
  { id: "saffron-quay", name: "Saffron Quay", grade: "rare", theme: "Jazz", arch: "AMP", genre: "blues", era: "50-an", brand: "Kettle Audio",
    palette: [["P08", "warna utama (aksen pedestal)"], ["P07", "kayu"], ["P00", "gelap"], ["P04", "krem"]],
    lore: ["Lore: Pemain blues dermaga yang amplinya", "  selalu basah garam."],
    motif: "sun", motifName: "matahari terbenam di dermaga", check: "bersih (Saffron, Dusk Saffron: nama lain)",
    inst: (b) => [...recolorParts(b, { "Badan (tolex)": C.P07, "Kain grill": C.P08 }), ...[-0.5, 0, 0.5].map((x) => box("Aksen: garis grill", C.P00, [x - 0.04, 0.17, 0.516], [x + 0.04, 1.21, 0.522]))],
    instNotes: ["Amp tolex walnut + grill amber.", "Aksen: 3 garis vertikal gelap di grill.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P07", part: "badan" }, { id: "P08", part: "grill" }, { id: "P00", part: "garis, kenop" }, { id: "P04", part: "faceplate" }],
    members: [
      { name: "Odell", role: "vokal & gitar", trait: "kit: kemeja + baret", kit: { base: "kemeja", hair: "pendek", hairColor: C.P00, hat: "baret" } },
      { name: "Junie", role: "harmonika", trait: "kit: gaun + syal", kit: { base: "gaun", hair: "sanggul", hairColor: C.P07, acc: ["syal"] } },
      { name: "Otis", role: "bass", trait: "kit: kemeja + rompi", kit: { base: "kemeja", outer: "rompi", hair: "pendek", hairColor: C.P15 } },
    ] },
  { id: "cobalt-tea-room", name: "Cobalt Tea Room", grade: "rare", theme: "Jazz", arch: "AC", genre: "gypsy jazz", era: "30-an", brand: "Bluefret",
    palette: [["P14", "warna utama (aksen pedestal)"], ["P05", "pasir"], ["P04", "krem"], ["P03", "logam"]],
    lore: ["Lore: Trio senar yang bermain di kedai teh", "  sempit, tiap lagu satu teko."],
    motif: "cup", motifName: "cangkir teh mengepul", check: "bersih (Cobalt, Tea Rooom: nama lain)",
    inst: (b) => recolorParts(recolor(b, { [C.P07]: C.P14, [C.P05]: C.P04 }), { Rosette: C.P14 }),
    instNotes: ["Akustik sisi kobalt + top krem.", "Aksen: rosette kobalt.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P14", part: "sisi, punggung, rosette" }, { id: "P04", part: "top" }, { id: "P06", part: "leher" }],
    members: [
      { name: "Zoltan", role: "gitar", trait: "kit: kemeja + rompi + baret", kit: { base: "kemeja", outer: "rompi", hair: "pendek", hairColor: C.P00, hat: "baret" } },
      { name: "Mira", role: "biola (vokal)", trait: "kit: gaun + sanggul", kit: { base: "gaun", hair: "sanggul", hairColor: C.P07 } },
      { name: "Fenn", role: "bass", trait: "kit: kaus + jaket", kit: { base: "kaus", outer: "jaket", hair: "mengembang", hairColor: C.P05 } },
    ] },
  { id: "vault-daybreak", name: "Vault Daybreak", grade: "rare", theme: "Elektronik", arch: "MIX", genre: "house", era: "90-an", brand: "Ohmwerk",
    palette: [["P11", "warna utama (aksen pedestal)"], ["P00", "gelap"], ["P10", "aksen"], ["P15", "terang"]],
    lore: ["Lore: DJ bawah tanah yang pestanya selalu", "  selesai saat subuh."],
    motif: "aurora", motifName: "tiga busur aurora", check: "bersih (Vault, Daybreak: nama lain)",
    inst: (b) => recolorParts(b, { "Pipi kayu": C.P11, "Panel atas": C.P00, "Panel master": C.P10 }),
    instNotes: ["Mixer 4ch panel gelap + panel master kuning.", "Aksen: pipi kayu diganti teal.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P11", part: "pipi" }, { id: "P00", part: "panel atas" }, { id: "P10", part: "panel master" }],
    members: [
      { name: "Zev", role: "DJ", trait: "kit: hoodie + headphone", kit: { base: "kaus", outer: "hoodie", hair: "pendek", hairColor: C.P00, acc: ["headphone"] } },
      { name: "Sol", role: "DJ", trait: "kit: kaus + pet + gelang", kit: { base: "kaus", hair: "kuncir", hairColor: C.P08, hat: "pet", acc: ["gelang"] } },
    ] },
  { id: "gumdrop-signal", name: "Gumdrop Signal", grade: "rare", theme: "Pop", arch: "MIC", genre: "bubblegum", era: "60-an", brand: "Kettle Audio",
    palette: [["P09", "warna utama (aksen pedestal)"], ["P15", "terang"], ["P11", "kedua"], ["P10", "aksen"]],
    lore: ["Lore: Grup vokal yang lagunya diputar di", "  toko permen."],
    motif: "drop", motifName: "permen gumdrop", check: "bersih (Gumdrop Conspiracy: nama lain)",
    inst: (b) => [...recolorParts(b, { "Gagang (meruncing)": C.P15, "Cincin aksen": C.P09 }), ...[0.15, 0.27, 0.39].map((y, i) => wrap(cyl("Aksen: cincin permen", i % 2 ? C.P11 : C.P09, { base: [0, y, 0], len: 0.04, r0: 0.11 + y * 0.07, seg: 8 })))],
    instNotes: ["Mic dinamis gagang putih.", "Aksen: 3 cincin permen di gagang.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P15", part: "gagang" }, { id: "P09", part: "cincin" }, { id: "P11", part: "cincin" }, { id: "P03", part: "grill" }],
    members: [
      { name: "Cleo", role: "vokal", trait: "kit: gaun + rambut mengembang", kit: { base: "gaun", hair: "mengembang", hairColor: C.P08 } },
      { name: "Patty", role: "vokal", trait: "kit: gaun + kuncir + syal", kit: { base: "gaun", hair: "kuncir", hairColor: C.P00, acc: ["syal"] } },
      { name: "Rae", role: "vokal", trait: "kit: cutbray + sanggul", kit: { base: "cutbray", hair: "sanggul", hairColor: C.P07 } },
    ] },
  { id: "willow-bench", name: "Willow Bench", grade: "rare", theme: "Akustik", cityLabel: "semua kota (akustik)", arch: "AC", genre: "singer-songwriter", era: "70-an", brand: "Rustline",
    palette: [["P06", "warna utama (aksen pedestal)"], ["P11", "daun"], ["P15", "terang"], ["P05", "pasir"]],
    lore: ["Lore: Penyanyi taman yang selalu duduk di", "  bangku yang sama, ditemani satu teman."],
    motif: "willow", motifName: "dahan dedalu menjuntai", check: "bersih (Under The Willow: nama lain)",
    inst: (b) => recolorParts(recolor(b, { [C.P07]: C.P06 }), { Rosette: C.P11 }),
    instNotes: ["Akustik sisi oak + top pasir.", "Aksen: rosette hijau dedalu.", "Tanpa glow (Rare)."],
    instSwatches: [{ id: "P06", part: "sisi, punggung, leher" }, { id: "P05", part: "top" }, { id: "P11", part: "rosette" }],
    members: [
      { name: "Hollis", role: "vokal & gitar", trait: "kit: cutbray + rambut panjang", kit: { base: "cutbray", hair: "panjang", hairColor: C.P05, acc: ["syal"] } },
      { name: "Bea", role: "harmoni", trait: "kit: gaun + bucket", kit: { base: "gaun", hair: "pendek", hairColor: C.P07, hat: "bucket" } },
    ] },
].map(makeSpecial);

// ================================================================ peta: denah satu plot (MAP.md §2, §6.1, D21) — Gate G1
// Koordinat stud: x = lebar plot (kiri→kanan), z = kedalaman dari tepi jalan (0) ke belakang. Grid 4 stud.
const WALK = 16; // WalkSpeed bawaan Humanoid (stud/dtk), dicek ulang di greybox
const PLOT = { W: 112, D: 116 };
const PZ = {
  sidewalk: { name: "Trotoar publik", x: 0, z: -6, w: 112, d: 6, fill: C.P13 },
  display: { name: "Area pajangan (6 pedestal)", x: 4, z: 3, w: 44, d: 16, fill: "#E9E2D6", pub: true, ly: 6 },
  mythic: { name: "Slot Mythical", x: 64, z: 3, w: 16, d: 16, fill: "#EFE0E7", pub: true, ly: 5.5 },
  path: { name: "Masuk", x: 52, z: 0, w: 8, d: 24, fill: C.P15, pub: true, ly: 2.5 },
  spawn: { name: "Spawn", x: 88, z: 6, w: 8, d: 8, fill: "#DCEFEA", ly: 8.5 },
  sign: { name: "Papan nama + harga studio", x: 84, z: 18, w: 20, d: 3, fill: C.P05 },
  facade: { name: "Fasad", x: 4, z: 22, w: 104, d: 2, fill: C.P07 },
  lobby: { name: "Lobi / resepsionis", x: 44, z: 24, w: 24, d: 16, fill: C.P04 },
  shop: { name: "Toko alat", x: 32, z: 24, w: 12, d: 12, fill: "#F2E2C4" },
  corridor: { name: "Koridor", x: 52, z: 40, w: 8, d: 46, fill: C.P15, ly: 82 },
  s1: { name: "S1 Garage Booth", x: 36, z: 42, w: 16, d: 16, fill: "#E7D8C2", stage: 1 },
  s2: { name: "S2 Practice Room", x: 60, z: 42, w: 20, d: 16, fill: "#E7D8C2", stage: 2 },
  s3: { name: "S3 Band Room", x: 28, z: 60, w: 24, d: 20, fill: "#E7D8C2", stage: 3 },
  s4: { name: "S4 Recording Studio", x: 60, z: 60, w: 28, d: 24, fill: "#E7D8C2", stage: 4 },
  s5: { name: "S5 Pro Studio", x: 40, z: 86, w: 32, d: 28, fill: "#E7D8C2", stage: 5 },
};
// pintu: [x0, z0, x1, z1] pada garis dinding (lebar 8 = avatar ±4 + klien NPC ±4)
const PDOORS = [
  ["Pintu masuk klien", 52, 22, 60, 24], ["Pintu toko", 44, 26, 44, 34], ["Lobi → koridor", 52, 40, 60, 40],
  ["S1", 52, 46, 52, 54], ["S2", 60, 46, 60, 54], ["S3", 52, 66, 52, 74], ["S4", 60, 66, 60, 74], ["S5", 52, 86, 60, 86],
];
// harga dari GDD 7.3 (nilai awal); S4/S5 dari config
const STAGE_PRICE = { 3: "6.000 Cash", 4: "harga config", 5: "harga config" };
const ROUTES = {
  owner: { name: "Pemilik: spawn → studio terjauh (S5)", col: "#2563EB", pts: [[92, 10], [92, 20], [56, 20], [56, 32], [56, 84], [56, 100]] },
  client: { name: "Klien NPC: jalan → lobi (antre) → studio → pulang", col: C.P09, pts: [[56, -4], [56, 30], [48, 30], [48, 36], [56, 36], [56, 50], [44, 50]] },
};
const plen = (pts) => pts.slice(1).reduce((s, q, i) => s + Math.hypot(q[0] - pts[i][0], q[1] - pts[i][1]), 0);
function plotPlanSvg(ox, oy, S, { compact = false } = {}) {
  const X = (x) => f1(ox + x * S), Y = (z) => f1(oy + z * S);
  let s = "";
  if (!compact) {
  // grid 4 stud
  for (let x = 0; x <= PLOT.W; x += 4) s += `<line x1="${X(x)}" y1="${Y(-6)}" x2="${X(x)}" y2="${Y(PLOT.D)}" stroke="#E8E2D8" stroke-width="${x % 16 ? 0.5 : 1}"/>`;
  for (let z = -4; z <= PLOT.D; z += 4) s += `<line x1="${X(0)}" y1="${Y(z)}" x2="${X(PLOT.W)}" y2="${Y(z)}" stroke="#E8E2D8" stroke-width="${z % 16 ? 0.5 : 1}"/>`;
  // jalan (di luar plot)
  s += `<rect x="${X(0)}" y="${Y(-22)}" width="${f1(PLOT.W * S)}" height="${f1(16 * S)}" fill="${C.P02}"/><text x="${X(PLOT.W / 2)}" y="${Y(-12)}" text-anchor="middle" font-size="${compact ? 9 : 13}" font-weight="700" fill="${C.P15}" ${FONT}>JALAN BERSAMA (server)</text>`;
  }
  // batas plot
  s += `<rect x="${X(0)}" y="${Y(0)}" width="${f1(PLOT.W * S)}" height="${f1(PLOT.D * S)}" fill="none" stroke="${INK}" stroke-width="2" stroke-dasharray="8 5"/>`;
  for (const [k, z] of Object.entries(PZ)) {
    const locked = z.stage >= 3;
    s += `<rect x="${X(z.x)}" y="${Y(z.z)}" width="${f1(z.w * S)}" height="${f1(z.d * S)}" fill="${locked ? "#F6F2EC" : z.fill}" stroke="${locked ? MUTED : INK}" stroke-width="${locked ? 1.5 : 1.2}" ${locked ? 'stroke-dasharray="6 4"' : ""}/>`;
    if (!compact) {
      const ly = z.ly !== undefined ? oy + z.ly * S : oy + (z.z + z.d / 2) * S - (locked ? 8 : 0);
      s += `<text x="${f1(ox + (z.x + z.w / 2) * S)}" y="${f1(ly)}" text-anchor="middle" font-size="${compact ? 8 : 11}" font-weight="700" fill="${INK}" ${FONT}>${esc(z.name)}</text>`;
      if (!compact && z.d * S > 30) s += `<text x="${f1(ox + (z.x + z.w / 2) * S)}" y="${f1(ly + 14)}" text-anchor="middle" font-size="10" fill="${MUTED}" ${FONT}>${z.w} × ${z.d}</text>`;
    }
    if (locked && !compact) {
      // pagar + papan harga
      s += `<rect x="${f1(ox + (z.x + z.w / 2) * S - 52)}" y="${f1(oy + (z.z + z.d / 2) * S + 14)}" width="104" height="22" rx="4" fill="${C.P08}" stroke="${INK}" stroke-width="0.8"/><text x="${f1(ox + (z.x + z.w / 2) * S)}" y="${f1(oy + (z.z + z.d / 2) * S + 29)}" text-anchor="middle" font-size="10" font-weight="700" fill="${INK}" ${FONT}>DIJUAL · ${STAGE_PRICE[z.stage]}</text>`;
    }
  }
  // pedestal di area pajangan (Ø 2,8) + kolam Mythical (Ø 3,5 + lengkung)
  for (let i = 0; i < 6; i++) { const cx = 8 + i * 7.2, cz = 11; s += `<circle cx="${X(cx)}" cy="${Y(cz)}" r="${f1(1.4 * S)}" fill="${C.P00}"/><circle cx="${X(cx)}" cy="${Y(cz)}" r="${f1(0.9 * S)}" fill="${C.P08}"/>`; }
  s += `<circle cx="${X(72)}" cy="${Y(11)}" r="${f1(1.75 * S)}" fill="${C.P11}" stroke="${GRADES[3].hex}" stroke-width="2"/><rect x="${X(70.5)}" y="${Y(13.6)}" width="${f1(3 * S)}" height="${f1(0.6 * S)}" fill="${C.P05}"/>`;
  // dinding (garis tebal) + pintu (celah)
  const wall = (x0, z0, x1, z1) => `<line x1="${X(x0)}" y1="${Y(z0)}" x2="${X(x1)}" y2="${Y(z1)}" stroke="${INK}" stroke-width="${compact ? 2 : 3}"/>`;
  for (const k of ["lobby", "shop", "s1", "s2"]) { const z = PZ[k]; s += wall(z.x, z.z, z.x + z.w, z.z) + wall(z.x + z.w, z.z, z.x + z.w, z.z + z.d) + wall(z.x + z.w, z.z + z.d, z.x, z.z + z.d) + wall(z.x, z.z + z.d, z.x, z.z); }
  for (const [n, x0, z0, x1, z1] of PDOORS) {
    const vertical = x0 === x1;
    s += `<line x1="${X(x0)}" y1="${Y(z0)}" x2="${X(x1)}" y2="${Y(z1)}" stroke="${n.startsWith("S") && ["S3", "S4", "S5"].includes(n) ? "#F6F2EC" : PZ.corridor.fill}" stroke-width="${compact ? 4 : 6}"/>`;
    if (!compact) s += `<text x="${f1((+X(x0) + +X(x1)) / 2 + (vertical ? 4 : 0))}" y="${f1((+Y(z0) + +Y(z1)) / 2 - (vertical ? 0 : 4))}" font-size="9" fill="${C.P11}" ${FONT}>⇆ ${vertical ? Math.abs(z1 - z0) : Math.abs(x1 - x0)}</text>`;
  }
  // jalur jalan kaki
  if (!compact) for (const r of Object.values(ROUTES)) s += `<polyline points="${r.pts.map(([x, z]) => `${X(x)},${Y(z)}`).join(" ")}" fill="none" stroke="${r.col}" stroke-width="${compact ? 2 : 3}" stroke-dasharray="7 5" stroke-linecap="round"/>` + `<circle cx="${X(r.pts.at(-1)[0])}" cy="${Y(r.pts.at(-1)[1])}" r="${compact ? 3 : 5}" fill="${r.col}"/>`;
  // arah kamera default: dari depan-kanan atas menghadap ke belakang-kiri
  if (!compact) {
    const cx0 = X(124), cz0 = Y(-4), cx1 = X(108), cz1 = Y(14);
    s += `<defs><marker id="arr" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="${INK}"/></marker></defs>`;
    s += `<line x1="${cx0}" y1="${cz0}" x2="${cx1}" y2="${cz1}" stroke="${INK}" stroke-width="2.5" marker-end="url(#arr)"/><text x="${f1(+cx0 + 6)}" y="${f1(+cz0 + 4)}" font-size="11" font-weight="700" fill="${INK}" ${FONT}>Kamera default</text>`;
  }
  return s;
}
function plotPlanSheet() {
  const N = "Peta — denah satu plot (G1)";
  titlePart(N, "MAP.md §2, §6.1, D21 · top-down, grid 4 stud (garis tebal tiap 16) · plot 112 × 116 stud · S1–S2 sudah dibuka, S3–S5 contoh belum dibeli (lahan berpagar + harga)");
  const S = 7;
  const W1 = 24 + (PLOT.W + 24) * S + 40;
  let s = `<rect width="${W1}" height="1010" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>DENAH PLOT (atas = jalan, bawah = belakang) · 1 stud = ${S} px</text>`;
  s += plotPlanSvg(40, 40 + 22 * S, S);
  part(N, "Denah", 24, 96, W1, 1010, s);
  const x2 = 24 + W1 + 12, w2 = 1920 - x2 - 24;
  // legenda + cek
  const ow = plen(ROUTES.owner.pts), cl = plen(ROUTES.client.pts);
  let lg = `<rect width="${w2}" height="500" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>LEGENDA &amp; CEK (MAP.md §2)</text>`;
  const items = [
    [`<line x1="14" y1="50" x2="54" y2="50" stroke="${ROUTES.owner.col}" stroke-width="3" stroke-dasharray="7 5"/>`, `Jalur pemilik spawn → S5: ±${ow.toFixed(0)} stud ≈ ${(ow / WALK).toFixed(1)} dtk @ ${WALK} stud/dtk (target < 10 dtk ✓)`],
    [`<line x1="14" y1="76" x2="54" y2="76" stroke="${ROUTES.client.col}" stroke-width="3" stroke-dasharray="7 5"/>`, `Jalur klien NPC: jalan → antre di lobi → koridor → S1: ±${cl.toFixed(0)} stud`],
    [`<line x1="14" y1="102" x2="54" y2="102" stroke="${INK}" stroke-width="3"/>`, "Dinding studio aktif (S3–S5 belum dibangun = pagar)"],
    [`<line x1="14" y1="128" x2="54" y2="128" stroke="${PZ.corridor.fill}" stroke-width="6"/><line x1="14" y1="128" x2="54" y2="128" stroke="${INK}" stroke-width="0.5"/>`, "Pintu: semua 8 stud (avatar ±4 + klien NPC ±4 berpapasan)"],
    [`<rect x="14" y="144" width="40" height="18" fill="#F6F2EC" stroke="${MUTED}" stroke-dasharray="6 4"/>`, "Studio belum dibeli: lahan kosong berpagar + papan harga"],
    [`<circle cx="24" cy="180" r="8" fill="${C.P00}"/><circle cx="24" cy="180" r="5" fill="${C.P08}"/>`, "SM_Display_Pedestal (Ø 2,8) × 6, menghadap jalan (D14)"],
    [`<circle cx="24" cy="206" r="9" fill="${C.P11}" stroke="${GRADES[3].hex}" stroke-width="2"/>`, "Slot Mythical: Kolam Pasang Ø 3,5 + lengkung (D18)"],
  ];
  items.forEach(([icon, t], i) => (lg += icon + `<text x="66" y="${54 + i * 26}" font-size="12" fill="${INK}" ${FONT}>${esc(t)}</text>`));
  [
    "Cek lain:",
    "• Koridor 8 stud: avatar + klien berjalan berdampingan.",
    "• Kamera HP: arah depan-kanan atas; dinding studio yang menghadap",
    "  kamera memudar saat kamera masuk; atap studio dilepas (tanpa atap",
    "  di mode bangun). Satu studio S5 (32 × 28) muat di layar HP (cek greybox).",
    "• Area publik (trotoar, pajangan, jalan masuk, fasad) bisa dilihat",
    "  pemain lain; interior hanya milik pemilik (D21).",
    "• Modul pintu ruangan D10 lebar 2 stud kemungkinan terlalu sempit",
    "  untuk avatar R15 + klien: usul ganti 8 stud (dicek di greybox).",
  ].forEach((l, i) => (lg += `<text x="14" y="${260 + i * 20}" font-size="12" fill="${l.startsWith("Cek") ? INK : INK}" font-weight="${i ? 400 : 700}" ${FONT}>${esc(l)}</text>`));
  part(N, "Legenda", x2, 96, w2, 500, lg);
  // tabel ukuran
  let tb = `<rect width="${w2}" height="498" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>UKURAN ZONA (stud) — nilai awal untuk config greybox</text>`;
  const rows = Object.values(PZ).filter((z) => z.name !== "Trotoar publik");
  tb += `<text x="14" y="48" font-size="11" font-weight="700" fill="${MUTED}" ${FONT}>Zona</text><text x="${w2 - 220}" y="48" font-size="11" font-weight="700" fill="${MUTED}" ${FONT}>Ukuran</text><text x="${w2 - 120}" y="48" font-size="11" font-weight="700" fill="${MUTED}" ${FONT}>Posisi (x, z)</text>`;
  rows.forEach((z, i) => {
    tb += `<text x="14" y="${70 + i * 24}" font-size="12" fill="${INK}" ${FONT}>${esc(z.name)}</text><text x="${w2 - 220}" y="${70 + i * 24}" font-size="12" fill="${INK}" ${FONT}>${z.w} × ${z.d}</text><text x="${w2 - 120}" y="${70 + i * 24}" font-size="12" fill="${MUTED}" ${FONT}>${z.x}, ${z.z}</text>`;
  });
  tb += `<text x="14" y="${70 + rows.length * 24 + 6}" font-size="11" fill="${MUTED}" ${FONT}>Plot ${PLOT.W} × ${PLOT.D}. Pintu 8, koridor 8. Perubahan dari MAP.md: plot ±120×100 → 112×116 (S5 di ujung koridor).</text>`;
  part(N, "Tabel ukuran", x2, 96 + 500 + 10, w2, 498, tb);
  return N;
}

// ================================================================ peta: denah server + alur (MAP.md §1, §3, §6.2, §6.4) — Gate G2
// Koordinat server (stud): x sepanjang jalan, z melintang. Plot utara menghadap selatan (depan di z = 116), plot selatan menghadap utara (depan di z = 140).
const SRV = { W: 512, D: 256, streetZ0: 116, streetZ1: 140, plotX0: 64, gap: 8 };
const plotX = (i) => SRV.plotX0 + i * (PLOT.W + SRV.gap);
const SHARED = [
  { id: "plaza", name: "Plaza spawn server", x: 0, z: 76, w: 60, d: 104, fill: "#E6E0D4", ms: "M1", note: "titik masuk server + papan petunjuk ke plot", ly: 98 },
  { id: "board", name: "Papan leaderboard", x: 8, z: 80, w: 44, d: 6, fill: C.P14, ms: "M5", note: "pendapatan mingguan + koleksi valuasi tertinggi (GDD 16.4)" },
  { id: "haltW", name: "Halte klien (barat)", x: 40, z: 142, w: 16, d: 6, fill: C.P08, ms: "M1", note: "klien NPC muncul & pulang" },
  { id: "stage", name: "Panggung kedatangan band", x: 424, z: 56, w: 56, d: 40, fill: "#EAD9E2", ms: "M3", note: "efek per grade (D17); lahan disediakan sekarang" },
  { id: "van", name: "Parkir van band", x: 424, z: 100, w: 56, d: 14, fill: C.P13, ms: "M3", note: "van berhenti, band turun ke panggung" },
  { id: "trade", name: "Pos trading", x: 424, z: 152, w: 64, d: 48, fill: "#DCE6EF", ms: "M5", note: "tempat bertemu trading (GDD 16.3); lahan disediakan sekarang" },
  { id: "haltE", name: "Halte klien (timur)", x: 488, z: 142, w: 16, d: 6, fill: C.P08, ms: "M1", note: "klien NPC muncul & pulang" },
];
function serverPlanSheet() {
  const N = "Peta — denah server: 6 plot + area bersama (G2)";
  titlePart(N, "MAP.md §1, §3, §6.2, D21 · 6 plot pribadi berdampingan di jalan bersama · server 512 × 256 stud · grid 16 stud · plot = denah G1 (disederhanakan)");
  const S = 2.85, ox = 40, oy = 84;
  const X = (x) => f1(ox + x * S), Y = (z) => f1(oy + z * S);
  const W1 = Math.round(80 + SRV.W * S), H1 = Math.round(oy + SRV.D * S + 40);
  let s = `<rect width="${W1}" height="${H1}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>DENAH SERVER (top-down) · 1 stud = ${S} px · utara di atas</text>`;
  for (let x = 0; x <= SRV.W; x += 16) s += `<line x1="${X(x)}" y1="${Y(0)}" x2="${X(x)}" y2="${Y(SRV.D)}" stroke="#EEE9E1" stroke-width="0.6"/>`;
  for (let z = 0; z <= SRV.D; z += 16) s += `<line x1="${X(0)}" y1="${Y(z)}" x2="${X(SRV.W)}" y2="${Y(z)}" stroke="#EEE9E1" stroke-width="0.6"/>`;
  // jalan: trotoar 4 + badan jalan 16 + trotoar 4
  s += `<rect x="${X(0)}" y="${Y(SRV.streetZ0)}" width="${f1(SRV.W * S)}" height="${f1(24 * S)}" fill="${C.P13}"/><rect x="${X(0)}" y="${Y(SRV.streetZ0 + 4)}" width="${f1(SRV.W * S)}" height="${f1(16 * S)}" fill="${C.P02}"/>`;
  for (let x = 4; x < SRV.W; x += 16) s += `<rect x="${X(x)}" y="${Y(127.6)}" width="${f1(8 * S)}" height="${f1(0.8 * S)}" fill="${C.P15}"/>`;
  s += `<text x="${X(250)}" y="${Y(131)}" text-anchor="middle" font-size="11" font-weight="700" fill="${C.P15}" ${FONT}>JALAN UTAMA (24 stud: trotoar 4 + jalan 16 + trotoar 4)</text>`;
  // plot: utara (dibalik vertikal), selatan (sesuai denah G1)
  for (let i = 0; i < 6; i++) {
    const north = i < 3, px = plotX(i % 3);
    const inner = plotPlanSvg(0, 0, S, { compact: true });
    const tx = ox + px * S, ty = north ? oy + SRV.streetZ0 * S : oy + SRV.streetZ1 * S;
    s += `<g transform="translate(${f1(tx)} ${f1(ty)})${north ? " scale(1 -1)" : ""}">${inner}</g>`;
    const ly = north ? oy + 50 * S : oy + 200 * S;
    s += `<rect x="${f1(tx + PLOT.W * S / 2 - 34)}" y="${f1(ly - 16)}" width="68" height="24" rx="12" fill="${INK}"/><text x="${f1(tx + PLOT.W * S / 2)}" y="${f1(ly + 1)}" text-anchor="middle" font-size="12" font-weight="700" fill="#FFFFFF" ${FONT}>PLOT ${i + 1}</text>`;
  }
  // area bersama
  for (const a of SHARED) {
    s += `<rect x="${X(a.x)}" y="${Y(a.z)}" width="${f1(a.w * S)}" height="${f1(a.d * S)}" fill="${a.fill}" stroke="${INK}" stroke-width="1"/>`;
    const dark = [C.P14].includes(a.fill);
    if (a.w * S > 50) s += `<text x="${f1(ox + (a.x + a.w / 2) * S)}" y="${f1(oy + (a.ly ?? a.z + a.d / 2) * S + 4)}" text-anchor="middle" font-size="10" font-weight="700" fill="${dark ? C.P15 : INK}" ${FONT}>${esc(a.name)}</text>`;
  }
  s += `<circle cx="${X(30)}" cy="${Y(128)}" r="${f1(14 * S)}" fill="${C.P04}" stroke="${INK}"/><text x="${X(30)}" y="${Y(129)}" text-anchor="middle" font-size="10" font-weight="700" fill="${INK}" ${FONT}>SPAWN</text>`;
  // jalur: klien NPC (dari halte ke pintu plot), band istimewa (van → panggung → plot), pemain (plaza → plot)
  const ent = (i) => { const north = i < 3, px = plotX(i % 3) + 56; return [px, north ? SRV.streetZ0 - 2 : SRV.streetZ1 + 2]; };
  const routes = [
    ["Klien NPC (halte barat → plot 3)", C.P09, [[48, 142], [48, 137], [plotX(2) + 56, 137], ent(2)]],
    ["Klien NPC (halte timur → plot 4)", C.P09, [[496, 142], [496, 139], [plotX(0) + 56, 139], ent(3)]],
    ["Band istimewa: van → panggung → plot 2", GRADES[3].hex, [[452, 107], [452, 96], [452, 118], [plotX(1) + 56, 118], ent(1)]],
    ["Pemain: plaza spawn → plot 6 (sekali saat masuk)", "#2563EB", [[44, 128], [plotX(2) + 56, 128], ent(5)]],
  ];
  for (const [, col, pts] of routes) s += `<polyline points="${pts.map(([x, z]) => `${X(x)},${Y(z)}`).join(" ")}" fill="none" stroke="${col}" stroke-width="2.5" stroke-dasharray="7 5" stroke-linecap="round"/><circle cx="${X(pts.at(-1)[0])}" cy="${Y(pts.at(-1)[1])}" r="4" fill="${col}"/>`;
  part(N, "Denah server", 24, 96, W1, H1, s);
  // legenda + tabel area bersama + cek
  const x2 = 24 + W1 + 12, w2 = 1920 - x2 - 24;
  let lg = `<rect width="${w2}" height="${H1}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>JALUR &amp; AREA BERSAMA</text>`;
  routes.forEach(([n, col, pts], i) => {
    const L = plen(pts);
    lg += `<line x1="14" y1="${48 + i * 34}" x2="44" y2="${48 + i * 34}" stroke="${col}" stroke-width="3" stroke-dasharray="7 5"/><text x="52" y="${46 + i * 34}" font-size="11" fill="${INK}" ${FONT}>${esc(n)}</text><text x="52" y="${60 + i * 34}" font-size="10" fill="${MUTED}" ${FONT}>±${L.toFixed(0)} stud ≈ ${(L / WALK).toFixed(0)} dtk @ ${WALK}</text>`;
  });
  let y = 48 + routes.length * 34 + 10;
  lg += `<text x="14" y="${y}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>Area bersama (stud) · milestone</text>`;
  y += 18;
  for (const a of SHARED) { lg += `<rect x="14" y="${y - 10}" width="14" height="12" fill="${a.fill}" stroke="${INK}" stroke-width="0.6"/><text x="34" y="${y}" font-size="11" font-weight="700" fill="${INK}" ${FONT}>${esc(a.name)} · ${a.w} × ${a.d} · ${a.ms}</text><text x="34" y="${y + 13}" font-size="10" fill="${MUTED}" ${FONT}>${esc(a.note)}</text>`; y += 30; }
  y += 4;
  ["Catatan:",
    "• Pemain langsung spawn di plotnya (G1); plaza hanya",
    "  saat masuk server & tujuan UI 'ke plaza'.",
    "• Plaza/pos trading jauh dari plot ujung (±20 dtk):",
    "  sediakan tombol teleport UI (cek di greybox).",
    "• Band istimewa: van berhenti di panggung (momen +",
    "  pengumuman server), lalu menyetir ke plot tujuan;",
    "  band tidak berjalan 300+ stud.",
    "• Streaming: plot tetangga jauh tampil sederhana.",
    "• Server 512 × 256: 6 plot 112 × 116, celah 8.",
  ].forEach((l, i) => (lg += `<text x="14" y="${y + i * 17}" font-size="11" font-weight="${i ? 400 : 700}" fill="${INK}" ${FONT}>${esc(l)}</text>`));
  part(N, "Legenda", x2, 96, w2, H1, lg);
  return { N, H: 96 + H1 + 24 };
}
function flowsSheet() {
  const N = "Peta — diagram alur (G2)";
  titlePart(N, "MAP.md §6.4 · urutan langkah pemain, klien NPC, dan band istimewa · kotak = tempat, panah = perpindahan, teks kecil = yang terjadi");
  const flows = [
    ["PEMAIN", "#2563EB", [["Masuk server", "plaza spawn, plot kosong pertama dipinjamkan (D21)"], ["Spawn di plot", "titik spawn depan plot (G1)"], ["Lewat fasad & pajangan", "melihat alat istimewa milik sendiri"], ["Lobi", "papan kebutuhan klien, antrean"], ["Koridor → studio", "≤ 8 dtk ke S5 (G1)"], ["Studio", "pasang alat, sambung kabel"]]],
    ["KLIEN NPC", C.P09, [["Halte", "muncul di halte barat/timur"], ["Jalan bersama", "trotoar ke plot tujuan"], ["Pintu masuk", "lebar 8, bisa berpapasan"], ["Lobi (antre)", "papan kebutuhan; pemain terima/tolak"], ["Studio", "sesi rekaman; skor sinyal"], ["Pulang", "kembali ke halte; bayaran + reputasi"]]],
    ["BAND ISTIMEWA", GRADES[3].hex, [["Van tiba", "jalan utama dari timur"], ["Panggung kedatangan", "efek per grade (D17) + pengumuman server"], ["Van ke plot", "menyetir ke depan plot tujuan"], ["Lobi", "toko alat band terbuka (GDD 16.2)"], ["Studio", "sesi biasa, bayaran lebih tinggi"], ["Pergi", "kembali ke van; toko alat tutup"]]],
  ];
  const bw = 250, bh = 96, gx = 26, x0 = 190, rowH = 170;
  flows.forEach(([title, col, steps], r) => {
    const y0 = 96 + r * (rowH + 12);
    let s = `<rect width="1872" height="${rowH}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><rect x="14" y="${rowH / 2 - 20}" width="150" height="40" rx="20" fill="${col}"/><text x="89" y="${rowH / 2 + 5}" text-anchor="middle" font-size="13" font-weight="700" fill="#FFFFFF" ${FONT}>${title}</text>`;
    steps.forEach(([t, d], i) => {
      const bx = x0 + i * (bw + gx), by = (rowH - bh) / 2;
      s += `<rect x="${bx}" y="${by}" width="${bw}" height="${bh}" rx="8" fill="#FBF9F5" stroke="${col}" stroke-width="2"/><text x="${bx + 12}" y="${by + 28}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${i + 1}. ${esc(t)}</text>`;
      wrapText(d, 34).forEach((l, k) => (s += `<text x="${bx + 12}" y="${by + 50 + k * 16}" font-size="11" fill="${MUTED}" ${FONT}>${esc(l.trim())}</text>`));
      if (i < steps.length - 1) s += `<line x1="${bx + bw + 4}" y1="${rowH / 2}" x2="${bx + bw + gx - 6}" y2="${rowH / 2}" stroke="${col}" stroke-width="3"/><path d="M ${bx + bw + gx - 8} ${rowH / 2 - 6} L ${bx + bw + gx - 1} ${rowH / 2} L ${bx + bw + gx - 8} ${rowH / 2 + 6} Z" fill="${col}"/>`;
    });
    part(N, `Alur ${title}`, 24, y0, 1872, rowH, s);
  });
  return N;
}

// ================================================================ peta: fasad plot T1/T5 + moodboard kota (MAP.md §4, §6.3, §6.5) — Gate G3
// Koordinat 3D: x = posisi plot − 56 (tengah), z = −(kedalaman dari jalan); kamera depan melihat dari jalan.
const pxz = (x, z) => [x - 56, -z];
function facadePrims(tier) {
  const T5 = tier === 5;
  const wall = T5 ? C.P00 : C.P12, trim = T5 ? C.P03 : C.P13, top = T5 ? C.P01 : C.P15;
  const zf = -22, H = 12;
  const p = [
    box("Lantai area depan", T5 ? C.P01 : C.P13, [-56, -0.2, -22], [56, 0, 0]),
    box("Fasad kiri", wall, [-52, 0, zf - 2], [-4, H, zf]),
    box("Fasad kanan", wall, [4, 0, zf - 2], [52, H, zf]),
    box("Fasad atas pintu", wall, [-4, 8, zf - 2], [4, H, zf]),
    box("Plint", trim, [-52, 0, zf], [52, 0.6, zf + 0.1]),
    box("Lis atas", top, [-52, H - 0.6, zf], [52, H, zf + 0.15]),
    box("Kusen pintu", trim, [-4.4, 0, zf], [-4, 8.4, zf + 0.2]), box("Kusen pintu", trim, [4, 0, zf], [4.4, 8.4, zf + 0.2]), box("Kusen pintu", trim, [-4.4, 8, zf], [4.4, 8.4, zf + 0.2]),
    box("Papan nama studio", T5 ? C.P14 : C.P05, [-12, 8.8, zf], [12, 11.2, zf + 0.3]),
    box("Interior (gelap)", C.P00, [-4, 0, zf - 2.5], [4, 8, zf - 2]),
    box("Papan nama + harga (papan)", C.P05, [31, 1.6, -19.6], [43, 4.2, -19.3]),
    box("Tiang papan", C.P01, [32, 0, -19.55], [32.4, 1.6, -19.35]), box("Tiang papan", C.P01, [41.6, 0, -19.55], [42, 1.6, -19.35]),
  ];
  // jendela
  for (const x of [-44, -32, -20, 12, 24, 36]) p.push(box("Jendela", T5 ? C.P11 : C.P03, [x, 3, zf], [x + 8, 7, zf + 0.15]));
  if (!T5) {
    p.push(box("Rolling door garasi", C.P02, [-50, 0.6, zf], [-46, 7, zf + 0.12]));
    for (let y = 1.2; y < 7; y += 0.8) p.push(box("Garis rolling door", C.P13, [-50, y, zf + 0.12], [-46, y + 0.1, zf + 0.16]));
    p.push(box("Lakban papan", C.P13, [-11, 9.8, zf + 0.3], [-7, 10.2, zf + 0.35]));
  } else {
    p.push(glowBeam("Strip neon atap (_Glow)", G.G01, [-52, H - 0.9, zf + 0.25], [52, H - 0.9, zf + 0.25], 0.25));
    for (const x of [-52, -28, 28, 52]) p.push(glowBeam("Pilaster neon (_Glow2)", G.G02, [x, 0.6, zf + 0.25], [x, H - 1, zf + 0.25], 0.25));
    p.push(...gBeamPath("Bingkai papan nama (_Glow3)", G.G00, [[-12, 8.8], [12, 8.8], [12, 11.2], [-12, 11.2], [-12, 8.8]], zf + 0.35, 0.18));
    p.push(prismX("Kanopi pintu", C.P03, [[zf, 8.6], [zf + 3, 8.4], [zf + 3, 8.7], [zf, 9]], -6, 6));
  }
  return p;
}
function displayRow(filled) {
  const p = [];
  const items = filled
    ? [pedestalWith(howlGuitar(), C.P08), LANTERN.display(), NEON_ABACUS.display(), STARLING.display(), SPECIALS[0].display(), SPECIALS[6].display()]
    : Array.from({ length: 6 }, () => [cyl("Penanda slot kosong", C.P15, { base: [0, 0, 0], len: 0.05, r0: 1.4, seg: 8 }), cyl("Tanda +", C.P13, { base: [0, 0.05, 0], len: 0.02, r0: 0.5, seg: 4 })]);
  items.forEach((it, i) => { const [x, z] = pxz(8 + i * 7.2, 11); p.push(...translate(it, [x, 0, z])); });
  const [mx, mz] = pxz(72, 11);
  if (filled) p.push(...translate(tideDisplayMythic(tidebellLyre(), false), [mx, 0, mz]));
  else p.push(...translate([cyl("Penanda slot Mythical", GRADES[3].hex, { base: [0, 0, 0], len: 0.05, r0: 2.2, seg: 12 }), cyl("Lantai slot", C.P15, { base: [0, 0.05, 0], len: 0.02, r0: 1.9, seg: 12 })], [mx, 0, mz]));
  return p;
}
function facadesSheet() {
  const N = "Peta — tampak depan fasad plot: T1 & T5, pajangan kosong & terisi (G3)";
  titlePart(N, "MAP.md §6.3 · fasad mengikuti tahap studio tertinggi · pajangan 6 pedestal (D14) + slot Mythical Kolam Pasang (D18) · terisi: Legendary ×4, Epic ×1, Rare ×1, Mythical ×1");
  const cw = 930, ch = 330, g = 12, x = (i) => 24 + i * (cw + g);
  const cells = [
    ["T1 GARAGE · pajangan kosong", facadePrims(1), false, 0, 0],
    ["T5 PRO · pajangan kosong", facadePrims(5), false, 1, 0],
    ["T1 GARAGE · pajangan terisi", facadePrims(1), true, 0, 1],
    ["T5 PRO · pajangan terisi", facadePrims(5), true, 1, 1],
  ];
  for (const [t, fac, filled, c, r] of cells) part(N, t, x(c), 96 + r * (ch + g), cw, ch, fitCell([...fac, ...displayRow(filled)], "front", 0, 0, cw, ch, { title: t, gridStep: 4, dimsOn: true, dark: false }));
  const r3 = 96 + 2 * (ch + g);
  part(N, "T1 3/4", x(0), r3, cw, 420, fitCell([...facadePrims(1), ...displayRow(true)], "q34", 0, 0, cw, 420, { title: "T1 · 3/4 · terisi" }));
  part(N, "T5 3/4", x(1), r3, cw, 420, fitCell([...facadePrims(5), ...displayRow(true)], "q34", 0, 0, cw, 420, { title: "T5 · 3/4 · terisi (efek nyala: neon fasad G01/G02/G00)", dark: true }));
  return N;
}
// moodboard kota: tata letak sama, yang berubah skybox, jalan, fasad bersama, dekorasi, band Legendary kota
const CITY = [
  { name: "KOTA ROCK", sky: ["#F2A33A", "#3D3A5A"], street: C.P02, walk: C.P13, facade: C.P12, trim: C.P00, decor: "rock", band: () => pedestalWith(howlGuitar(), C.P08), bandName: "Copper Howl", notes: ["Langit senja jingga → ungu.", "Jalan aspal, trotoar beton, fasad bata.", "Dekor: tiang lampu + speaker corong, poster.", "Legendary kota: Copper Howl."] },
  { name: "KOTA JAZZ", sky: ["#3D3A5A", "#1B1A24"], street: C.P13, walk: C.P05, facade: C.P14, trim: C.P04, decor: "jazz", band: () => LANTERN.display(), bandName: "Lantern Quarter", notes: ["Malam biru tua, lampu hangat.", "Jalan batu, trotoar pasir, fasad indigo.", "Dekor: lampu lentera, kanopi garis.", "Legendary kota: Lantern Quarter."] },
  { name: "KOTA ELEKTRONIK", sky: ["#2E8C86", "#1B1A24"], street: C.P00, walk: C.P01, facade: C.P01, trim: C.P11, decor: "elek", band: () => NEON_ABACUS.display(), bandName: "Neon Abacus", notes: ["Malam teal → hitam.", "Jalan gelap, fasad grafit.", "Dekor: tiang neon G01, bingkai billboard.", "Legendary kota: Neon Abacus."] },
  { name: "KOTA POP", sky: ["#FFE3B0", "#FAF6EF"], street: C.P05, walk: C.P15, facade: C.P15, trim: C.P09, decor: "pop", band: () => STARLING.display(), bandName: "Starling Avenue", notes: ["Siang pastel krem.", "Jalan pasir, trotoar putih, fasad putih.", "Dekor: bendera segitiga, papan bintang.", "Legendary kota: Starling Avenue."] },
];
function citySlice(c) {
  const p = [
    box("Jalan", c.street, [-14, -0.2, 0], [14, 0, 16]),
    box("Trotoar", c.walk, [-14, 0, -4], [14, 0.25, 0]),
    box("Fasad bersama", c.facade, [-14, 0, -6], [14, 10, -4]),
    box("Lis fasad", c.trim, [-14, 9.4, -4], [14, 10, -3.8]),
    box("Pintu", c.trim, [-2, 0, -4], [2, 6, -3.9]),
    ...[-10, 6].map((x) => box("Jendela", c.trim, [x, 3, -4], [x + 4, 6, -3.9])),
  ];
  const post = (x, top) => [cyl("Tiang", C.P00, { base: [x, 0.25, -1], len: 6, r0: 0.12, seg: 6 }), ...top(x)];
  if (c.decor === "rock") for (const x of [-11, 11]) p.push(...post(x, (x0) => [cyl("Speaker corong", C.P02, { axis: "z", base: [x0, 5.6, -1], len: 0.6, r0: 0.25, r1: 0.6, seg: 8 })]), box("Poster", C.P08, [x - 1.5 * Math.sign(x) - 0.8, 2, -3.85], [x - 1.5 * Math.sign(x) + 0.8, 4.4, -3.8]));
  if (c.decor === "jazz") { for (const x of [-11, 11]) p.push(...post(x, (x0) => [cyl("Lentera", C.P08, { base: [x0, 6.25, -1], len: 0.7, r0: 0.3, r1: 0.22, seg: 8 })])); p.push(prismX("Kanopi", C.P04, [[-4, 7], [-1.5, 6.4], [-1.5, 6.6], [-4, 7.3]], -6, 6)); }
  if (c.decor === "elek") for (const x of [-11, 11]) p.push(...post(x, (x0) => [glowBeam("Tiang neon (_Glow)", G.G01, [x0, 0.4, -0.85], [x0, 6.2, -0.85], 0.12)]), ...gBeamPath("Bingkai billboard (_Glow)", G.G03, [[-6, 7], [6, 7], [6, 9], [-6, 9], [-6, 7]], -3.7, 0.15));
  if (c.decor === "pop") { for (const x of [-11, 11]) p.push(...post(x, (x0) => [glow(prism("Papan bintang", C.P10, star4(x0, 6.6, 0.6), -1.05, -0.95))].map((q) => ({ ...q, glow: false })))); [-9, -6, -3, 0, 3, 6, 9].forEach((x, i) => p.push(prism("Bendera segitiga", [C.P09, C.P10, C.P11][i % 3], [[x - 1, 8.6], [x + 1, 8.6], [x, 7.6]], -3.7, -3.6))); }
  p.push(...translate(c.band(), [0, 0.25, -2]).map((q) => q));
  return p;
}
function cityMoodboard() {
  const N = "Peta — moodboard 4 kota: tata letak sama, tema berbeda (G3)";
  titlePart(N, "MAP.md §4, GDD 6 · denah plot & jalan identik di semua kota · berubah: skybox, warna jalan, fasad bersama, dekorasi, band Legendary kota · potongan jalan 28 stud · warna palet T_Palette_512, glow G00–G03");
  const cw = 456, ch = 640, g = 12, x = (i) => 24 + i * (cw + g);
  CITY.forEach((c, i) => {
    const gid = `sky${i}`;
    let s = `<defs><linearGradient id="${gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${c.sky[1]}"/><stop offset="1" stop-color="${c.sky[0]}"/></linearGradient></defs>`;
    s += `<rect width="${cw}" height="${ch}" rx="10" fill="url(#${gid})" stroke="#DDD6CC"/>`;
    const dark = relLum(c.sky[1]) < 0.3;
    s += fitCell(citySlice(c), "q34", 0, 30, cw, 430, { title: "" }).replace(/<rect[^>]*\/>/, "");
    s += `<text x="16" y="30" font-size="16" font-weight="700" fill="${dark ? C.P15 : INK}" ${FONT}>${c.name}</text>`;
    let y = 486;
    s += `<rect x="12" y="${y - 22}" width="${cw - 24}" height="${ch - y + 12}" rx="8" fill="#FFFFFF" opacity="0.92"/>`;
    [["Langit", c.sky[0]], ["Langit atas", c.sky[1]], ["Jalan", c.street], ["Trotoar", c.walk], ["Fasad", c.facade], ["Aksen", c.trim]].forEach(([t, hx], k) => {
      s += `<rect x="${24 + (k % 3) * 140}" y="${y - 10 + Math.floor(k / 3) * 28}" width="22" height="18" rx="3" fill="${hx}" stroke="${INK}" stroke-width="0.6"/><text x="${52 + (k % 3) * 140}" y="${y + 4 + Math.floor(k / 3) * 28}" font-size="10.5" fill="${INK}" ${FONT}>${t} ${hx}</text>`;
    });
    c.notes.forEach((l, k) => (s += `<text x="24" y="${y + 62 + k * 17}" font-size="11.5" fill="${INK}" ${FONT}>${esc(l)}</text>`));
    part(N, c.name, x(i), 96, cw, ch, s);
  });
  textCell(N, "Catatan", 24, 96 + ch + g, 1872, 120, "CATATAN", [
    "Denah plot (G1) dan server (G2) sama persis di 4 kota; kode memilih set tema (skybox, material jalan, modul fasad bersama, set dekor) dari config kota.",
    "Fasad plot pemain tetap mengikuti tier studio (T1–T5), bukan tema kota; tema hanya mengubah bangunan & dekor bersama di sepanjang jalan.",
    "Skybox = aset gambar terpisah (bukan T_Palette_512); hex di atas sebagai arah warna. Tiang neon & billboard Elektronik memakai mesh _Glow (G01/G03).",
  ]);
  return N;
}

// ================================================================ gedung studio 5 lantai (MAP.md §7, D23) — P1 konsep visual
// x = lebar (tengah 0), y = tinggi, z = kedalaman (fasad depan di z = 0, menghadap jalan +z). Satuan stud.
// Warna port (kuning, hijau, biru tua, merah, arang) tidak dipakai; P09/P10 dihindari karena dekat merah/kuning port.
const BLD = { W: 56, D: 48, FH: [16, 16, 16, 16, 24], yard: 16 };
const floorY = (i) => BLD.FH.slice(0, i).reduce((a, b) => a + b, 0);
const FLOOR_INFO = [
  { name: "L1 Garage Booth", tier: "T1", mat: "bata garasi + pintu gulung; etalase pajangan + lobi kaca", sw: [["P12", "bata"], ["P02", "pintu gulung"], ["P00", "bingkai etalase"], ["P03", "kaca/mullion"]], glow: "— (etalase: lampu sorot pedestal G00)" },
  { name: "L2 Practice Room", tier: "T2", mat: "plester dicat krem + lis teal", sw: [["P04", "plester"], ["P11", "lis"], ["P15", "kusen"], ["P03", "kaca"]], glow: "— (jendela sesi aktif G00)" },
  { name: "L3 Band Room", tier: "T3", mat: "panel logam + strip krom + jendela pita", sw: [["P02", "panel logam"], ["P03", "strip krom"], ["P00", "kaca gelap"]], glow: "LED indikator G00 di sudut" },
  { name: "L4 Recording Studio", tier: "T4", mat: "dinding kaca + mullion + strip LED", sw: [["P14", "kaca"], ["P03", "mullion"], ["P01", "pelat lantai"]], glow: "strip LED tepi lantai G01" },
  { name: "L5 Pro Studio", tier: "T5", mat: "kaca penuh + bingkai neon + papan nama menyala; teras atap", sw: [["P14", "kaca"], ["P00", "bingkai"], ["P15", "papan nama"]], glow: "bingkai neon G02, papan nama G00, papan atap G03, antena G03" },
];
const W2 = BLD.W / 2;
function floorPrims(i, { night = false, active = false } = {}) {
  const y0 = floorY(i), h = BLD.FH[i], y1 = y0 + h, p = [];
  const win = (x0, x1, a, b, col = C.P03, frame = C.P15) => {
    p.push(box("Kusen jendela", frame, [x0 - 0.4, y0 + a - 0.4, 0], [x1 + 0.4, y0 + b + 0.4, 0.15]));
    if (night && active) p.push(glow(box("Jendela sesi aktif (_Glow)", G.G00, [x0, y0 + a, 0.15], [x1, y0 + b, 0.25])));
    else p.push(box("Kaca jendela", col, [x0, y0 + a, 0.15], [x1, y0 + b, 0.22]));
  };
  // pelat lantai menonjol (lapisan antar lantai)
  p.push(box("Pelat lantai", C.P01, [-W2 - 0.6, y0, -BLD.D - 0.6], [W2 + 0.6, y0 + 0.8, 0.6]));
  if (i === 0) {
    // L1: blok kanan penuh, kiri = ceruk etalase (kaca tak digambar, hanya mullion)
    p.push(box("Dinding bata (blok kanan)", C.P12, [8, 0.8, -BLD.D], [W2, h, 0]));
    p.push(box("Dinding bata (blok belakang)", C.P12, [-W2, 0.8, -BLD.D], [8, h, -10]));
    p.push(box("Balok atas etalase", C.P12, [-W2, 12, -10], [8, h, 0]));
    p.push(box("Dinding samping kiri", C.P12, [-W2, 0.8, -10], [-W2 + 1, 12, 0]));
    p.push(box("Dinding lobi (dalam)", C.P04, [-W2 + 1, 0.8, -10.2], [8, 12, -10]));
    p.push(box("Lantai etalase", C.P13, [-W2 + 1, 0.8, -10], [8, 1, 0]));
    p.push(box("Bingkai etalase", C.P00, [-W2, 11.4, 0], [8, 12, 0.3]), box("Bingkai etalase", C.P00, [-W2, 0.8, 0], [8, 1.3, 0.3]));
    for (let x = -W2 + 6; x < 8; x += 6) p.push(box("Mullion kaca", C.P03, [x - 0.15, 1.3, 0], [x + 0.15, 11.4, 0.2]));
    // pajangan di balik kaca: 6 pedestal + Kolam Pasang
    const items = [pedestalWith(howlGuitar(), C.P08), LANTERN.display(), NEON_ABACUS.display(), STARLING.display(), SPECIALS[0].display(), SPECIALS[6].display()];
    items.forEach((it, k) => p.push(...translate(it, [-24 + k * 4.4, 1, -5])));
    p.push(...translate(tideDisplayMythic(tidebellLyre(), false).map((q) => q), [4, 1, -5.5]));
    // pintu masuk kaca + pintu gulung
    p.push(box("Kusen pintu masuk", C.P00, [10, 0.8, 0], [18, 9, 0.3]), box("Pintu kaca", C.P03, [10.5, 0.8, 0.3], [17.5, 8.5, 0.35]));
    p.push(box("Kanopi pintu", C.P00, [9, 9, 0], [19, 9.5, 3]));
    p.push(box("Pintu gulung", C.P02, [19.5, 0.8, 0], [27, 9, 0.2]));
    for (let y = 1.6; y < 9; y += 1) p.push(box("Garis pintu gulung", C.P13, [19.5, y, 0.2], [27, y + 0.15, 0.25]));
    for (const z of [-40, -28, -16]) p.push(box("Jendela samping", C.P03, [W2, 4, z], [W2 + 0.2, 10, z + 8]));
  } else if (i === 1) {
    p.push(box("Plester dicat", C.P04, [-W2, y0 + 0.8, -BLD.D], [W2, y1, 0]));
    p.push(box("Lis teal", C.P11, [-W2, y1 - 2, 0], [W2, y1 - 1.2, 0.2]));
    for (const x of [-24, -12, 0, 12]) win(x, x + 8, 4, 12, C.P03, C.P15);
  } else if (i === 2) {
    p.push(box("Panel logam", C.P02, [-W2, y0 + 0.8, -BLD.D], [W2, y1, 0]));
    for (let x = -W2 + 4; x < W2; x += 7) p.push(box("Strip krom", C.P03, [x - 0.3, y0 + 0.8, 0], [x + 0.3, y1, 0.25]));
    win(-24, 24, 5, 11, C.P00, C.P03);
    if (night) p.push(glow(cyl("LED indikator (_Glow)", G.G00, { axis: "z", base: [24.5, y0 + 13.5, 0.25], len: 0.1, r0: 0.4, seg: 6 })));
  } else if (i === 3) {
    p.push(box("Dinding kaca", C.P14, [-W2, y0 + 0.8, -BLD.D], [W2, y1, 0]));
    for (let x = -W2 + 7; x < W2; x += 7) p.push(box("Mullion", C.P03, [x - 0.25, y0 + 0.8, 0], [x + 0.25, y1, 0.2]));
    p.push(box("Mullion", C.P03, [-W2, y0 + 8.2, 0], [W2, y0 + 8.6, 0.2]));
    if (night && active) for (const x of [-21, -7, 7]) p.push(glow(box("Jendela sesi aktif (_Glow)", G.G00, [x + 0.4, y0 + 2, 0.2], [x + 6.6, y0 + 8, 0.28])));
    const led = night ? (q) => glow(q) : (q) => q;
    p.push(led(box("Strip LED (_Glow)", night ? G.G01 : C.P03, [-W2 - 0.6, y0 + 0.8, 0.6], [W2 + 0.6, y0 + 1.2, 0.9])));
  } else {
    p.push(box("Kaca penuh", C.P14, [-W2, y0 + 0.8, -BLD.D], [W2, y1, 0]));
    for (let x = -W2 + 8; x < W2; x += 8) p.push(box("Mullion", C.P00, [x - 0.3, y0 + 0.8, 0], [x + 0.3, y1 - 4, 0.2]));
    p.push(box("Papan nama L5", C.P00, [-16, y1 - 4, 0], [16, y1 - 0.4, 0.4]), box("Muka papan nama", C.P15, [-15, y1 - 3.4, 0.4], [15, y1 - 1, 0.5]));
    if (night) {
      p.push(...gBeamPath("Bingkai neon L5 (_Glow2)", G.G02, [[-W2, y0 + 1], [W2, y0 + 1], [W2, y1 - 0.2], [-W2, y1 - 0.2], [-W2, y0 + 1]], 0.4, 0.3));
      p.push(...gBeamPath("Papan nama menyala (_Glow3)", G.G00, [[-15, y1 - 3.4], [15, y1 - 3.4], [15, y1 - 1], [-15, y1 - 1], [-15, y1 - 3.4]], 0.55, 0.22));
      if (active) for (const x of [-24, -8, 8]) p.push(glow(box("Jendela sesi aktif (_Glow)", G.G00, [x + 0.6, y0 + 3, 0.2], [x + 7.4, y0 + 16, 0.28])));
    }
  }
  return p;
}
function roofPrims(top, { night = false } = {}) {
  const y = top, p = [
    box("Pelat atap", C.P01, [-W2 - 0.6, y, -BLD.D - 0.6], [W2 + 0.6, y + 0.8, 0.6]),
    box("Parapet depan", C.P00, [-W2, y + 0.8, -0.4], [W2, y + 2, 0]), box("Parapet belakang", C.P00, [-W2, y + 0.8, -BLD.D], [W2, y + 2, -BLD.D + 0.4]),
    box("Parapet kiri", C.P00, [-W2, y + 0.8, -BLD.D], [-W2 + 0.4, y + 2, 0]), box("Parapet kanan", C.P00, [W2 - 0.4, y + 0.8, -BLD.D], [W2, y + 2, 0]),
    // papan nama atap besar
    box("Tiang papan atap", C.P02, [-14, y + 0.8, -6], [-13, y + 6, -5]), box("Tiang papan atap", C.P02, [13, y + 0.8, -6], [14, y + 6, -5]),
    box("Papan nama atap", C.P00, [-20, y + 6, -6], [20, y + 13, -5]), box("Muka papan atap", C.P15, [-19, y + 6.8, -5], [19, y + 12.2, -4.8]),
    // teras atap: rangka lampu panggung + antena siaran
    beam("Rangka lampu panggung", C.P02, [-22, y + 0.8, -30], [-22, y + 7, -30], 0.4), beam("Rangka lampu panggung", C.P02, [-8, y + 0.8, -30], [-8, y + 7, -30], 0.4), beam("Rangka lampu panggung", C.P02, [-22, y + 7, -30], [-8, y + 7, -30], 0.4),
    cyl("Antena siaran", C.P03, { base: [20, y + 0.8, -32], len: 16, r0: 0.35, r1: 0.15, seg: 6 }),
    ...[0.4, 0.65, 0.9].map((t) => beam("Lengan antena", C.P03, [18.6, y + 0.8 + 16 * t, -32], [21.4, y + 0.8 + 16 * t, -32], 0.2)),
  ];
  for (const x of [-19, -15, -11]) p.push(night ? glow(cyl("Lampu panggung (_Glow)", G.G00, { base: [x, y + 6.2, -30], len: 0.8, r0: 0.6, r1: 0.4, seg: 6 })) : cyl("Lampu panggung", C.P00, { base: [x, y + 6.2, -30], len: 0.8, r0: 0.6, r1: 0.4, seg: 6 }));
  if (night) {
    p.push(...gBeamPath("Papan atap menyala (_Glow2)", G.G03, [[-20, y + 6], [20, y + 6], [20, y + 13], [-20, y + 13], [-20, y + 6]], -4.7, 0.35));
    p.push(glow(ball("Lampu antena (_Glow2)", G.G03, { center: [20, y + 17.2, -32], r: 0.5, seg: 6, rings: 3 })));
  }
  return p;
}
// lift kaca di luar (sisi kanan), kabin di lantai aktif
function elevatorPrims(top, activeFloor, { night = false } = {}) {
  const x0 = W2 + 0.6, x1 = W2 + 9, z0 = -16, z1 = -6, p = [];
  for (const [x, z] of [[x0, z0], [x1, z0], [x0, z1], [x1, z1]]) p.push(box("Tiang lift", C.P03, [x - 0.3, 0, z - 0.3], [x + 0.3, top + 4, z + 0.3]));
  for (let i = 0; i <= BLD.FH.length; i++) { const yy = Math.min(floorY(i), top); if (yy > top) break; p.push(box("Cincin lantai lift", C.P03, [x0, yy, z0], [x1, yy + 0.4, z1])); if (yy >= top) break; }
  p.push(box("Atap lift", C.P00, [x0 - 0.4, top + 4, z0 - 0.4], [x1 + 0.4, top + 4.8, z1 + 0.4]));
  const cy = floorY(activeFloor) + 1;
  p.push(box("Kabin lift", C.P15, [x0 + 0.6, cy, z0 + 0.6], [x1 - 0.6, cy + 8, z1 - 0.6]));
  if (night) p.push(glow(box("Lampu kabin (_Glow)", G.G00, [x0 + 0.8, cy + 7.6, z0 + 0.8], [x1 - 0.8, cy + 7.9, z1 - 0.8])));
  return p;
}
function scaffoldPrims(y0, floorNo, price) {
  const h = 16, p = [];
  for (const x of [-W2, -W2 / 2, 0, W2 / 2, W2]) for (const z of [0.5, -BLD.D]) p.push(beam("Pipa perancah", C.P02, [x, y0, z], [x, y0 + h, z], 0.35));
  for (const yy of [y0 + 5, y0 + 10, y0 + h]) { p.push(beam("Pipa datar", C.P02, [-W2, yy, 0.5], [W2, yy, 0.5], 0.3)); p.push(box("Papan pijakan", C.P05, [-W2, yy - 0.2, 0.5], [W2, yy, 2])); }
  p.push(box("Spanduk harga", C.P15, [-14, y0 + 6, 0.8], [14, y0 + 11, 1.0]), box("Pita spanduk", C.P14, [-14, y0 + 10.2, 1.0], [14, y0 + 11, 1.05]));
  return p;
}
function buildingPrims(floors, { night = false, activeFloors = [1, 3], liftAt = 1, price = "" } = {}) {
  const top = floorY(floors);
  const p = [box("Halaman depan", C.P13, [-W2 - 10, -0.2, 0], [W2 + 10, 0, BLD.yard])];
  for (let i = 0; i < floors; i++) p.push(...floorPrims(i, { night, active: activeFloors.includes(i) }));
  if (floors >= 5) p.push(...roofPrims(top, { night }));
  else { p.push(box("Atap sementara", C.P01, [-W2, top, -BLD.D], [W2, top + 0.8, 0])); p.push(...scaffoldPrims(top + 0.8, floors + 1, price)); }
  p.push(...elevatorPrims(floors >= 5 ? top : top, Math.min(liftAt, floors - 1), { night }));
  return p;
}
function buildingConceptSheet() {
  const N = "Gedung studio — 5 lantai penuh: tampak depan & 3/4, siang & malam (P1)";
  titlePart(N, "MAP.md §7, D23 · satu lantai = satu studio (L1 Garage → L5 Pro) · fasad berlapis tier dari bawah ke atas · lift kaca luar · papan nama atap + teras · malam: sesi aktif di L2 & L4 (jendela G00), lift di L2");
  const cw = 930, ch = 560, g = 12, x = (i) => 24 + i * (cw + g);
  const day = buildingPrims(5, { night: false }), night = buildingPrims(5, { night: true });
  part(N, "Depan siang", x(0), 96, cw, ch, fitCell(day, "front", 0, 0, cw, ch, { title: "TAMPAK DEPAN · SIANG", gridStep: 8, dimsOn: true }));
  part(N, "Depan malam", x(1), 96, cw, ch, fitCell(night, "front", 0, 0, cw, ch, { title: "TAMPAK DEPAN · MALAM (neon)", dark: true }));
  part(N, "3/4 siang", x(0), 96 + ch + g, cw, ch, fitCell(day, "q34", 0, 0, cw, ch, { title: "3/4 · SIANG" }));
  part(N, "3/4 malam", x(1), 96 + ch + g, cw, ch, fitCell(night, "q34", 0, 0, cw, ch, { title: "3/4 · MALAM (neon)", dark: true }));
  return N;
}
function floorFacadeSheet() {
  const N = "Gedung studio — lembar fasad per lantai (P1)";
  titlePart(N, "Bahan, aksen, dan glow per tier (ART.md §2.1, D8) · palet T_Palette_512 + glow G00–G03 · tanpa warna port (P09/P10 juga dihindari karena dekat merah/kuning port)");
  const cw = 364, ch = 360, g = 12, x = (i) => 24 + i * (cw + g);
  FLOOR_INFO.forEach((f, i) => {
    const prims = translate(floorPrims(i, { night: false }), [0, -floorY(i), 0]);
    const primsN = translate(floorPrims(i, { night: true, active: true }), [0, -floorY(i), 0]);
    part(N, `${f.name} · siang`, x(i), 96, cw, ch, fitCell(prims, "q34", 0, 0, cw, ch, { title: `${f.name} · ${f.tier} · siang` }));
    part(N, `${f.name} · malam`, x(i), 96 + ch + g, cw, ch, fitCell(primsN, "front", 0, 0, cw, ch, { title: "malam · sesi aktif", dark: true }));
    let s = `<rect width="${cw}" height="250" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="12" y="22" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(f.name)} (${f.tier}) · tinggi ${BLD.FH[i]}</text>`;
    wrapText(`Bahan: ${f.mat}`, 46).forEach((l, k) => (s += `<text x="12" y="${44 + k * 16}" font-size="11" fill="${INK}" ${FONT}>${esc(l.trim())}</text>`));
    f.sw.forEach(([id, use], k) => { s += `<rect x="12" y="${92 + k * 24}" width="22" height="16" rx="3" fill="${C[id]}" stroke="${INK}" stroke-width="0.6"/><text x="42" y="${104 + k * 24}" font-size="11" fill="${INK}" ${FONT}>${id} ${PALETTE.find((q) => q.id === id).name} — ${esc(use)}</text>`; });
    wrapText(`Glow: ${f.glow}`, 46).forEach((l, k) => (s += `<text x="12" y="${200 + k * 16}" font-size="11" fill="${MUTED}" ${FONT}>${esc(l.trim())}</text>`));
    part(N, `${f.name} · bahan`, x(i), 96 + 2 * (ch + g), cw, 250, s);
  });
  return N;
}

// ================================================================ plot melebar per tahap, satu lantai (D24) — R1
// Revisi pemilik atas D23: tanpa lantai bertingkat. Plot melebar ke samping setiap kali studio baru dibeli.
// Koordinat plot (stud): x = lebar (0 = kiri dilihat dari jalan), z = kedalaman dari tepi jalan (0) ke belakang. Grid 4.
// Lahan dicadangkan penuh di server sejak awal (plot tidak pernah tumpang tindih); yang berubah hanya lahan yang dimiliki.
const XP = { W: 260, D: 88, yard: 20, promZ: 44, wallH: 9, lowH: 3 };
const XC = 130; // tengah plot untuk model 3D
const XPAR = [
  { stage: 1, x: 96, w: 80, name: "Lahan awal" },
  { stage: 2, x: 176, w: 36, name: "Lahan 2 (kanan)" },
  { stage: 3, x: 56, w: 40, name: "Lahan 3 (kiri)" },
  { stage: 4, x: 212, w: 48, name: "Lahan 4 (kanan)" },
  { stage: 5, x: 0, w: 56, name: "Lahan 5 (kiri)" },
];
const XST = [
  { stage: 1, name: "S1 Garage Booth", x: 100, w: 24, d: 24, wall: C.P12, floor: C.P13, trim: C.P02 },
  { stage: 2, name: "S2 Practice Room", x: 180, w: 28, d: 24, wall: C.P04, floor: C.P06, trim: C.P11 },
  { stage: 3, name: "S3 Band Room", x: 60, w: 32, d: 28, wall: C.P02, floor: C.P01, trim: C.P03 },
  { stage: 4, name: "S4 Recording Studio", x: 216, w: 40, d: 32, wall: C.P14, floor: C.P01, trim: C.P03 },
  { stage: 5, name: "S5 Pro Studio", x: 4, w: 48, d: 36, wall: C.P00, floor: C.P01, trim: C.P03 },
];
const XZ = {
  lobby: { name: "Lobi / resepsionis", x: 132, z: 44, w: 28, d: 20 },
  shop: { name: "Toko alat", x: 160, z: 44, w: 12, d: 12 },
  spawn: { name: "Spawn", x: 128, z: 28, w: 8, d: 8 },
  myth: { name: "Slot Mythical", x: 130, z: 4, w: 12, d: 12 },
  pathL: { name: "Jalan masuk", x: 122, z: 0, w: 8, d: 20 },
  pathR: { name: "Jalan masuk", x: 142, z: 0, w: 8, d: 20 },
};
const XPED = [102, 109.2, 116.4, 155.6, 162.8, 170]; // pusat pedestal, z = 10
const XPYLON = [[118, 121], [151, 154]]; // pilon gerbang (x0, x1), z 16..19, tanpa palang atas
const XDOOR = (st) => [st.x + st.w / 2 - 4, st.x + st.w / 2 + 4];
const XPRICE = { 2: "harga config", 3: "6.000 Cash", 4: "harga config", 5: "harga config" };
const XROUTES = {
  s5: { name: "Pemilik: spawn → S5 (terjauh, kiri)", col: "#2563EB", pts: [[132, 32], [28, 32], [28, 52]] },
  s4: { name: "Pemilik: spawn → S4 (terjauh, kanan)", col: "#2563EB", pts: [[132, 32], [236, 32], [236, 52]] },
  client: { name: "Klien NPC: jalan → lobi (antre)", col: C.P09, pts: [[126, -4], [126, 24], [144, 24], [144, 52]] },
};
const xOwnedW = (stage) => XPAR.filter((p) => p.stage <= stage).reduce((a, p) => a + p.w, 0);

// ---------- denah 2D
let xPatN = 0;
function xPlanSvg(ox, oy, S, stage, { compact = false, mini = false } = {}) {
  if (mini) compact = true;
  const pid = `xh${++xPatN}`;
  const X = (x) => f1(ox + x * S), Y = (z) => f1(oy + z * S), L = (v) => f1(v * S);
  const rect = (x, z, w, d, attrs) => `<rect x="${X(x)}" y="${Y(z)}" width="${L(w)}" height="${L(d)}" ${attrs}/>`;
  const line = (x0, z0, x1, z1, attrs) => `<line x1="${X(x0)}" y1="${Y(z0)}" x2="${X(x1)}" y2="${Y(z1)}" ${attrs}/>`;
  const txt = (x, z, t, size, attrs = "") => `<text x="${X(x)}" y="${Y(z)}" text-anchor="middle" font-size="${size}" ${FONT} ${attrs}>${esc(t)}</text>`;
  const fs = compact ? 0 : 1;
  let s = `<defs><pattern id="${pid}" width="8" height="8" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line x1="0" y1="0" x2="0" y2="8" stroke="#D2C3A6" stroke-width="2"/></pattern></defs>`;
  // jalan bersama + trotoar
  if (!mini) s += rect(0, -22, XP.W, 16, `fill="${C.P02}"`) + rect(0, -6, XP.W, 6, `fill="${C.P13}"`);
  if (!compact) s += txt(XP.W / 2, -12, "JALAN BERSAMA (server)", 13, `font-weight="700" fill="${C.P15}"`);
  // lahan
  for (const p of XPAR) {
    const own = p.stage <= stage, next = p.stage === stage + 1;
    if (own) {
      s += rect(p.x, 0, p.w, XP.yard, `fill="#E9E2D6"`) + rect(p.x, XP.yard, p.w, XP.promZ - XP.yard, `fill="#F7F3EC"`) + rect(p.x, XP.promZ, p.w, XP.D - XP.promZ, `fill="#EDE6DA"`);
    } else {
      s += rect(p.x, 0, p.w, XP.D, `fill="#EFE4CE"`) + (next ? "" : rect(p.x, 0, p.w, XP.D, `fill="url(#${pid})"`));
      s += rect(p.x, 0, p.w, XP.D, `fill="none" stroke="${next ? C.P08 : MUTED}" stroke-width="${next ? 2 : 1}" stroke-dasharray="6 4"`);
      const cx = p.x + p.w / 2;
      if (next && mini) s += rect(cx - 8, 6, 16, 8, `fill="${C.P08}" stroke="${INK}" stroke-width="0.6"`);
      else if (next) {
        const bw = compact ? Math.min(p.w * S - 6, 92) : 120, bh = compact ? 30 : 40;
        s += `<rect x="${f1(ox + cx * S - bw / 2)}" y="${Y(10)}" width="${f1(bw)}" height="${bh}" rx="4" fill="${C.P08}" stroke="${INK}" stroke-width="0.8"/>`;
        s += `<text x="${X(cx)}" y="${f1(oy + 10 * S + (compact ? 13 : 17))}" text-anchor="middle" font-size="${compact ? 9 : 11}" font-weight="700" fill="${INK}" ${FONT}>DIJUAL</text><text x="${X(cx)}" y="${f1(oy + 10 * S + (compact ? 25 : 33))}" text-anchor="middle" font-size="${compact ? 8.5 : 10}" fill="${INK}" ${FONT}>${esc(XPRICE[p.stage])}</text>`;
      } else if (!compact) s += txt(cx, 30, `Lahan cadangan`, 10, `fill="${MUTED}"`) + txt(cx, 34, `(tahap ${p.stage})`, 10, `fill="${MUTED}"`);
    }
  }
  // sambungan antar lahan (garis tumbuh)
  for (const p of XPAR) for (const x of [p.x, p.x + p.w]) if (x > 0 && x < XP.W) s += line(x, 0, x, XP.D, `stroke="#CFC5B5" stroke-width="1" stroke-dasharray="3 3"`);
  if (!compact) {
    for (let x = 0; x <= XP.W; x += 4) s += line(x, 0, x, XP.D, `stroke="#000" stroke-opacity="${x % 16 ? 0.035 : 0.08}" stroke-width="1"`);
    for (let z = 0; z <= XP.D; z += 4) s += line(0, z, XP.W, z, `stroke="#000" stroke-opacity="${z % 16 ? 0.035 : 0.08}" stroke-width="1"`);
    s += txt(200, XP.yard + 6.5, "PROMENADE (halaman dalam) · lebar 24 · ruang kamera orang ketiga", 12, `font-weight="700" fill="${MUTED}"`);
  }
  // batas plot
  s += rect(0, 0, XP.W, XP.D, `fill="none" stroke="${INK}" stroke-width="${compact ? 1.2 : 2}" stroke-dasharray="8 5"`);
  // studio
  const wallW = compact ? 1.6 : 3;
  for (const st of XST) {
    const own = st.stage <= stage, next = st.stage === stage + 1, z0 = XP.promZ, z1 = z0 + st.d, [d0, d1] = XDOOR(st);
    if (own) {
      s += rect(st.x, z0, st.w, st.d, `fill="#E7D8C2"`);
      s += `<polyline points="${X(st.x)},${Y(z0)} ${X(st.x)},${Y(z1)} ${X(st.x + st.w)},${Y(z1)} ${X(st.x + st.w)},${Y(z0)}" fill="none" stroke="${INK}" stroke-width="${wallW}"/>`;
      s += line(st.x, z0, d0, z0, `stroke="${MUTED}" stroke-width="${wallW * 0.7}"`) + line(d1, z0, st.x + st.w, z0, `stroke="${MUTED}" stroke-width="${wallW * 0.7}"`);
      s += `<rect x="${X(st.x)}" y="${f1(oy + z0 * S - (compact ? 1 : 4))}" width="${L(st.w)}" height="${compact ? 1 : 3}" fill="#9CC9D6" opacity="0.9"/>`;
      s += line(d0, z0, d1, z0, `stroke="#F7F3EC" stroke-width="${wallW + 2}"`);
    } else if (next) {
      s += rect(st.x, z0, st.w, st.d, `fill="none" stroke="${G.G01}" stroke-width="${compact ? 1.4 : 2.2}" stroke-dasharray="4 3"`);
    }
    if (!compact && (own || next)) {
      s += txt(st.x + st.w / 2, z0 + st.d / 2 - 1, st.name, 11, `font-weight="700" fill="${INK}"`) + txt(st.x + st.w / 2, z0 + st.d / 2 + 3, `${st.w} × ${st.d}`, 10, `fill="${MUTED}"`);
      if (own) s += txt((d0 + d1) / 2, z0 - 1.2, "⇆ 8", 9, `fill="${C.P11}"`);
    }
  }
  // lobi + toko (lahan awal)
  for (const k of ["lobby", "shop"]) {
    const z = XZ[k];
    s += rect(z.x, z.z, z.w, z.d, `fill="${k === "lobby" ? C.P04 : "#F2E2C4"}"`);
    s += `<polyline points="${X(z.x)},${Y(z.z)} ${X(z.x)},${Y(z.z + z.d)} ${X(z.x + z.w)},${Y(z.z + z.d)} ${X(z.x + z.w)},${Y(z.z)}" fill="none" stroke="${INK}" stroke-width="${wallW}"/>`;
    if (!compact) s += txt(z.x + z.w / 2, z.z + z.d / 2 + (k === "lobby" ? 1 : 0), z.name, k === "lobby" ? 11 : 10, `font-weight="700" fill="${INK}"`) + txt(z.x + z.w / 2, z.z + z.d / 2 + (k === "lobby" ? 5 : 4), `${z.w} × ${z.d}`, 10, `fill="${MUTED}"`);
  }
  s += line(140, XP.promZ, 148, XP.promZ, `stroke="${MUTED}" stroke-width="${wallW * 0.6}" stroke-dasharray="2 2"`);
  // halaman depan: jalan masuk, pedestal, slot Mythical, pilon gerbang, spawn
  for (const k of ["pathL", "pathR"]) { const z = XZ[k]; s += rect(z.x, z.z, z.w, z.d, `fill="${C.P15}" stroke="#CFC5B5" stroke-width="0.8"`); }
  for (const x of XPED) s += `<circle cx="${X(x)}" cy="${Y(10)}" r="${f1(Math.max(1.4 * S, 1.6))}" fill="${C.P00}"/><circle cx="${X(x)}" cy="${Y(10)}" r="${f1(Math.max(0.9 * S, 1))}" fill="${C.P08}"/>`;
  { const m = XZ.myth; s += rect(m.x, m.z, m.w, m.d, `fill="#EFE0E7" stroke="${GRADES[3].hex}" stroke-width="${compact ? 1 : 2}" rx="${f1(2 * S)}"`) + `<circle cx="${X(136)}" cy="${Y(10)}" r="${f1(1.75 * S)}" fill="${C.P11}"/>`; }
  for (const [a, b] of XPYLON) s += rect(a, 16, b - a, 3, `fill="${C.P00}"`);
  { const z = XZ.spawn; s += rect(z.x, z.z, z.w, z.d, `fill="#DCEFEA" stroke="${C.P11}" stroke-width="${compact ? 0.8 : 1.5}" rx="${f1(S)}"`); if (!compact) s += txt(z.x + z.w / 2, z.z + z.d / 2 + 1, "SPAWN", 9, `font-weight="700" fill="${C.P11}"`); }
  if (!compact) {
    s += txt(109, 15.5, "Pajangan × 3", 10, `fill="${MUTED}"`) + txt(163, 15.5, "Pajangan × 3", 10, `fill="${MUTED}"`) + txt(136, 18.6, "Kolam Pasang", 9.5, `font-weight="700" fill="${GRADES[3].hex}"`);
    s += txt(119.5, 22.2, "pilon", 9, `fill="${MUTED}"`) + txt(152.5, 22.2, "pilon", 9, `fill="${MUTED}"`);
  }
  // jalur jalan kaki
  if (!compact) for (const r of Object.values(XROUTES)) s += `<polyline points="${r.pts.map(([x, z]) => `${X(x)},${Y(z)}`).join(" ")}" fill="none" stroke="${r.col}" stroke-width="3" stroke-dasharray="7 5" stroke-linecap="round"/><circle cx="${X(r.pts.at(-1)[0])}" cy="${Y(r.pts.at(-1)[1])}" r="5" fill="${r.col}"/>`;
  // kamera default
  if (!compact) {
    const cx0 = X(XP.W + 6), cz0 = Y(-12), cx1 = X(XP.W - 10), cz1 = Y(6);
    s += `<defs><marker id="xarr" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="${INK}"/></marker></defs>`;
    s += `<line x1="${cx0}" y1="${cz0}" x2="${cx1}" y2="${cz1}" stroke="${INK}" stroke-width="2.5" marker-end="url(#xarr)"/><text x="${f1(+cx0 - 4)}" y="${f1(+cz0 - 6)}" text-anchor="end" font-size="11" font-weight="700" fill="${INK}" ${FONT}>Kamera default (bebas diputar)</text>`;
  }
  return s;
}

// ---------- model 3D (low-poly, untuk tampak 3/4)
const X3 = (x) => x - XC, Z3 = (z) => -z;
// kotak dalam koordinat plot: z0 < z1 (z = kedalaman dari jalan)
const xBox = (name, col, x0, y0, z0, x1, y1, z1) => box(name, col, [X3(x0), y0, Z3(z1)], [X3(x1), y1, Z3(z0)]);
function xProps(st) {
  const cx = st.x + st.w / 2, z0 = XP.promZ, zb = z0 + st.d, p = [];
  const amp = (x, z) => p.push(xBox("Amp", C.P00, x - 1.4, 0.3, z - 0.9, x + 1.4, 3, z + 0.9), xBox("Grill amp", C.P07, x - 1.1, 0.8, z - 1.0, x + 1.1, 2.6, z - 0.9));
  const mic = (x, z) => p.push(cyl("Stand mic", C.P02, { base: [X3(x), 0.3, Z3(z)], len: 4.2, r0: 0.1, seg: 6 }), ball("Mic", C.P03, { center: [X3(x), 4.7, Z3(z)], r: 0.35, seg: 6, rings: 3 }));
  const desk = (x, z, w, col = C.P06) => p.push(xBox("Meja", col, x - w / 2, 0.3, z - 1.2, x + w / 2, 2.7, z + 1.2), xBox("Mixer", C.P00, x - Math.min(w / 2 - 0.4, 2.4), 2.7, z - 0.9, x + Math.min(w / 2 - 0.4, 2.4), 3.1, z + 0.5));
  const drum = (x, z) => p.push(cyl("Bass drum", C.P14, { axis: "z", base: [X3(x), 1.5, Z3(z) - 0.6], len: 1.2, r0: 1.2, seg: 10 }), cyl("Snare", C.P03, { base: [X3(x - 1.8), 0.3, Z3(z - 1)], len: 2.4, r0: 0.6, seg: 8 }), cyl("Tom", C.P03, { base: [X3(x + 1.8), 0.3, Z3(z - 1)], len: 2.2, r0: 0.7, seg: 8 }), cyl("Simbal", C.P08, { base: [X3(x + 2.4), 3.4, Z3(z + 0.6)], len: 0.08, r0: 0.9, seg: 10 }));
  const sofa = (x, z, w) => p.push(xBox("Sofa", C.P07, x - w / 2, 0.3, z - 1.2, x + w / 2, 1.6, z + 1.2), xBox("Sandaran sofa", C.P07, x - w / 2, 1.6, z + 0.6, x + w / 2, 3, z + 1.2));
  const panels = (n) => { for (let i = 0; i < n; i++) { const x = st.x + (st.w / (n + 1)) * (i + 1); p.push(xBox("Panel akustik", C.P14, x - 1.5, 3, zb - 0.9, x + 1.5, 6, zb - 0.6)); } };
  const rug = (x, z, w, d, col) => p.push(xBox("Karpet", col, x - w / 2, 0.3, z - d / 2, x + w / 2, 0.36, z + d / 2));
  if (st.stage === 1) { rug(cx, z0 + 14, 12, 10, C.P07); mic(cx - 2, z0 + 12); amp(cx + 5, z0 + 17); desk(cx - 6, z0 + 19, 6); panels(2); }
  if (st.stage === 2) { rug(cx, z0 + 13, 16, 12, C.P11); mic(cx - 4, z0 + 10); mic(cx + 3, z0 + 10); amp(cx + 9, z0 + 16); drum(cx - 2, z0 + 18); sofa(cx - 9, z0 + 20, 6); panels(3); }
  if (st.stage === 3) { rug(cx, z0 + 14, 20, 14, C.P14); mic(cx - 6, z0 + 10); mic(cx, z0 + 10); amp(cx + 9, z0 + 18); amp(cx - 10, z0 + 18); drum(cx, z0 + 21); desk(cx + 8, z0 + 8, 8); panels(4); }
  if (st.stage === 4) {
    // ruang rekam (depan) + ruang kontrol (belakang), dipisah dinding kaca rendah
    rug(cx - 6, z0 + 11, 18, 12, C.P14); mic(cx - 10, z0 + 10); mic(cx - 4, z0 + 9); drum(cx - 6, z0 + 15); amp(cx + 6, z0 + 12);
    p.push(xBox("Partisi ruang kontrol", st.wall, st.x + 0.6, 0, zb - 11, st.x + st.w - 0.6, 3, zb - 10.6));
    for (let x = st.x + 4; x < st.x + st.w - 1; x += 4) p.push(xBox("Mullion partisi", C.P03, x - 0.12, 3, zb - 11, x + 0.12, 7, zb - 10.7));
    desk(cx, zb - 6, 16, C.P00); sofa(cx, zb - 2, 10); panels(4);
  }
  if (st.stage === 5) {
    rug(cx - 4, z0 + 12, 26, 16, C.P14); mic(cx - 12, z0 + 10); mic(cx - 6, z0 + 9); mic(cx, z0 + 10); drum(cx - 6, z0 + 17); amp(cx + 8, z0 + 12); amp(cx + 13, z0 + 16);
    p.push(cyl("Piano (badan)", C.P00, { base: [X3(cx + 14), 0.3, Z3(z0 + 6)], len: 2.6, r0: 2.4, seg: 10 }));
    p.push(xBox("Partisi ruang kontrol", st.wall, st.x + 0.6, 0, zb - 13, st.x + st.w - 0.6, 3, zb - 12.6));
    for (let x = st.x + 4; x < st.x + st.w - 1; x += 4) p.push(xBox("Mullion partisi", C.P03, x - 0.12, 3, zb - 13, x + 0.12, 7, zb - 12.7));
    desk(cx, zb - 7, 22, C.P00); p.push(xBox("Rak alat", C.P01, st.x + 2, 0.3, zb - 4, st.x + 6, 5, zb - 1)); sofa(cx + 6, zb - 2.4, 12); panels(5);
  }
  return p;
}
function xPod(st, { night = false, active = false } = {}) {
  const H = XP.wallH, lo = XP.lowH, t = 0.6, z0 = XP.promZ, z1 = z0 + st.d, x0 = st.x, x1 = st.x + st.w, [d0, d1] = XDOOR(st);
  const p = [
    xBox(`Lantai ${st.name}`, st.floor, x0, 0, z0, x1, 0.3, z1),
    xBox("Dinding belakang", st.wall, x0, 0, z1 - t, x1, H, z1),
    xBox("Dinding kiri", st.wall, x0, 0, z0, x0 + t, H, z1 - t),
    xBox("Dinding kanan", st.wall, x1 - t, 0, z0, x1, H, z1 - t),
    xBox("Dinding rendah depan", st.wall, x0 + t, 0, z0, d0, lo, z0 + t),
    xBox("Dinding rendah depan", st.wall, d1, 0, z0, x1 - t, lo, z0 + t),
    xBox("Lis dinding belakang", st.trim, x0, H, z1 - t - 0.2, x1, H + 0.3, z1),
    xBox("Lis dinding kiri", st.trim, x0, H, z0, x0 + t + 0.2, H + 0.3, z1 - t - 0.2),
    xBox("Lis dinding kanan", st.trim, x1 - t - 0.2, H, z0, x1, H + 0.3, z1 - t - 0.2),
    xBox("Lis dinding rendah", st.trim, x0 + t, lo, z0 - 0.1, d0, lo + 0.25, z0 + t + 0.1),
    xBox("Lis dinding rendah", st.trim, d1, lo, z0 - 0.1, x1 - t, lo + 0.25, z0 + t + 0.1),
    xBox("Rel atas kaca", st.trim, x0 + t, H - 0.4, z0 + 0.1, d0, H, z0 + 0.5),
    xBox("Rel atas kaca", st.trim, d1, H - 0.4, z0 + 0.1, x1 - t, H, z0 + 0.5),
    xBox("Kusen pintu", st.trim, d0 - 0.4, 0, z0, d0, H, z0 + t), xBox("Kusen pintu", st.trim, d1, 0, z0, d1 + 0.4, H, z0 + t),
    xBox("Papan nama studio", C.P15, (d0 + d1) / 2 - 5, lo + 0.6, z0 - 0.3, (d0 + d1) / 2 - 4.2, lo + 0.62, z0 - 0.28),
  ];
  // kaca tidak digambar (biar isi terlihat), hanya mullion
  for (let x = x0 + 4; x < x1 - 1; x += 4) if (x < d0 - 0.6 || x > d1 + 0.6) p.push(xBox("Mullion kaca", st.trim, x - 0.15, lo, z0 + 0.15, x + 0.15, H - 0.4, z0 + 0.45));
  // aksen tier (siang: warna; malam: glow)
  if (st.stage === 1) for (let y = 1; y < lo; y += 0.7) p.push(xBox("Garis bata", C.P07, x0 + t, y, z0 - 0.05, d0, y + 0.08, z0));
  if (night && active) for (const [a, b] of [[x0 + t, d0], [d1, x1 - t]]) p.push(glow(xBox("Lampu sesi aktif (_Glow)", G.G00, a, lo + 0.25, z0 - 0.15, b, lo + 0.5, z0 + 0.1)));
  if (st.stage === 4) p.push((night ? glow : (q) => q)(xBox("Strip LED (_Glow)", night ? G.G01 : C.P03, x0, H + 0.3, z0 - 0.1, x1, H + 0.6, z0 + 0.3)));
  if (st.stage === 5) {
    p.push(glowBeam("Strip neon atas (_Glow2)", G.G02, [X3(x0), H + 0.5, Z3(z0)], [X3(x1), H + 0.5, Z3(z0)], 0.22));
    p.push(glowBeam("Strip neon atas (_Glow2)", G.G02, [X3(x0), H + 0.5, Z3(z0)], [X3(x0), H + 0.5, Z3(z1)], 0.22));
  }
  return [...p, ...xProps(st)];
}
function xHologram(st) {
  const z0 = XP.promZ, z1 = z0 + st.d, x0 = st.x, x1 = st.x + st.w, H = XP.wallH, g = (a, b) => glowBeam("Hologram rencana studio (_Glow)", G.G01, a, b, 0.18);
  const c = [[x0, z0], [x1, z0], [x1, z1], [x0, z1]].map(([x, z]) => [X3(x), Z3(z)]);
  const p = [];
  for (let i = 0; i < 4; i++) { const [a, b] = [c[i], c[(i + 1) % 4]]; p.push(g([a[0], 0.3, a[1]], [b[0], 0.3, b[1]]), g([a[0], H, a[1]], [b[0], H, b[1]]), g([a[0], 0.3, a[1]], [a[0], H, a[1]])); }
  return p;
}
function xLobby() {
  const L = XZ.lobby, Sh = XZ.shop, H = XP.wallH, t = 0.6, p = [];
  p.push(xBox("Lantai lobi", C.P15, L.x, 0, L.z, L.x + L.w, 0.3, L.z + L.d));
  p.push(xBox("Dinding lobi belakang", C.P04, L.x, 0, L.z + L.d - t, L.x + L.w, H, L.z + L.d), xBox("Dinding lobi kiri", C.P04, L.x, 0, L.z, L.x + t, H, L.z + L.d - t));
  p.push(xBox("Dinding rendah lobi", C.P04, L.x + t, 0, L.z, 140, XP.lowH, L.z + t), xBox("Dinding rendah lobi", C.P04, 148, 0, L.z, L.x + L.w, XP.lowH, L.z + t));
  p.push(xBox("Lis lobi", C.P11, L.x, H, L.z + L.d - t - 0.2, L.x + L.w, H + 0.3, L.z + L.d));
  p.push(xBox("Meja resepsionis", C.P06, 138, 0.3, 56, 152, 3, 58), xBox("Papan kebutuhan klien", C.P15, 140, 3.4, L.z + L.d - 0.9, 152, 7.4, L.z + L.d - 0.6), xBox("Bingkai papan", C.P11, 139.6, 3, L.z + L.d - 0.95, 152.4, 7.8, L.z + L.d - 0.9));
  for (const x of [141, 147]) for (const z of [47, 51]) p.push(cyl("Tiang antrean", C.P02, { base: [X3(x), 0.3, Z3(z)], len: 3, r0: 0.15, seg: 6 }));
  p.push(xBox("Pita antrean", C.P11, 141, 2.9, 46.9, 147, 3.1, 47.1), xBox("Pita antrean", C.P11, 141, 2.9, 50.9, 147, 3.1, 51.1));
  // toko alat
  p.push(xBox("Lantai toko", C.P05, Sh.x, 0, Sh.z, Sh.x + Sh.w, 0.3, Sh.z + Sh.d));
  p.push(xBox("Dinding toko belakang", C.P06, Sh.x, 0, Sh.z + Sh.d - t, Sh.x + Sh.w, H, Sh.z + Sh.d), xBox("Dinding toko kanan", C.P06, Sh.x + Sh.w - t, 0, Sh.z, Sh.x + Sh.w, H, Sh.z + Sh.d - t));
  p.push(xBox("Dinding lobi kanan / toko", C.P04, Sh.x, 0, Sh.z + Sh.d, Sh.x + t, H, L.z + L.d - t), xBox("Dinding lobi belakang kanan", C.P04, Sh.x, 0, L.z + L.d - t, Sh.x + t, H, L.z + L.d));
  for (const z of [Sh.z + 4, Sh.z + 8]) p.push(xBox("Rak toko", C.P06, Sh.x + 2, 0.3, z - 0.6, Sh.x + 10, 4.6, z + 0.6), xBox("Barang", C.P08, Sh.x + 3, 4.6, z - 0.4, Sh.x + 5, 5.4, z + 0.4), xBox("Barang", C.P11, Sh.x + 6.5, 4.6, z - 0.4, Sh.x + 8.5, 5.6, z + 0.4));
  p.push(xBox("Meja kasir", C.P05, Sh.x + 1, 0.3, Sh.z + 0.8, Sh.x + 9, 2.8, Sh.z + 2.2));
  return p;
}
function xFrontYard(stage, { night = false } = {}) {
  const p = [];
  for (const k of ["pathL", "pathR"]) { const z = XZ[k]; p.push(xBox("Jalan masuk", C.P15, z.x, 0, z.z, z.x + z.w, 0.15, z.z + z.d)); }
  const items = [pedestalWith(howlGuitar(), C.P08), LANTERN.display(), NEON_ABACUS.display(), STARLING.display(), SPECIALS[0].display(), SPECIALS[6].display()];
  items.forEach((it, i) => p.push(...translate(it, [X3(XPED[i]), 0, Z3(10)])));
  p.push(xBox("Pulau Kolam Pasang", C.P15, XZ.myth.x + 1, 0, XZ.myth.z + 1, XZ.myth.x + XZ.myth.w - 1, 0.4, XZ.myth.z + XZ.myth.d - 1));
  p.push(...translate(tideDisplayMythic(tidebellLyre(), false), [X3(136), 0.4, Z3(10)]));
  // pilon gerbang: tanpa palang atas; papan tier di puncak
  const signCol = stage >= 5 ? C.P00 : stage >= 4 ? C.P14 : stage >= 3 ? C.P02 : C.P06;
  for (const [a, b] of XPYLON) {
    p.push(xBox("Pilon gerbang", stage >= 3 ? C.P00 : C.P07, a, 0, 16, b, 12, 19));
    p.push(xBox("Papan nama gerbang", signCol, a - 1.5, 12, 15.6, b + 1.5, 16, 19.4), xBox("Muka papan nama", C.P15, a - 1, 12.5, 15.4, b + 1, 15.5, 15.6));
    if (stage >= 5) p.push(...gBeamPath("Bingkai papan menyala (_Glow3)", G.G00, [[X3(a - 1.5), 12], [X3(b + 1.5), 12], [X3(b + 1.5), 16], [X3(a - 1.5), 16], [X3(a - 1.5), 12]], Z3(15.5), 0.2));
  }
  // spawn
  p.push(cyl("Cincin spawn", C.P11, { base: [X3(132), 0, Z3(32)], len: 0.12, r0: 4, seg: 12 }), cyl("Spawn", C.P15, { base: [X3(132), 0.12, Z3(32)], len: 0.1, r0: 3.4, seg: 12 }));
  return p;
}
function xParcelGround(p, stage, { night = false } = {}) {
  const own = p.stage <= stage, r = [];
  if (own) {
    r.push(xBox("Halaman depan", C.P13, p.x, -0.4, 0, p.x + p.w, 0, XP.yard), xBox("Promenade", C.P15, p.x, -0.4, XP.yard, p.x + p.w, 0, XP.promZ), xBox("Halaman belakang", C.P13, p.x, -0.4, XP.promZ, p.x + p.w, 0, XP.D));
    r.push(xBox("Pagar belakang", C.P07, p.x, 0, XP.D - 0.6, p.x + p.w, 3, XP.D));
    // tepi jalan rendah, terbuka di jalan masuk
    const segs = p.stage === 1 ? [[p.x, 122], [130, 142], [150, p.x + p.w]] : [[p.x, p.x + p.w]];
    for (const [a, b] of segs) r.push(xBox("Tepi plot (rendah)", C.P03, a, 0, 0, b, 0.6, 0.6));
    // dekor halaman depan lahan samping: pot tanaman + lampu taman
    for (const x of [p.x + 2, p.x + p.w - 2]) {
      r.push(cyl("Tiang lampu taman", C.P01, { base: [X3(x), 0, Z3(2)], len: 7, r0: 0.15, seg: 6 }));
      const bulb = ball("Lampu taman (_Glow)", night ? G.G00 : C.P15, { center: [X3(x), 7.3, Z3(2)], r: 0.5, seg: 6, rings: 3 });
      r.push(night ? glow(bulb) : bulb);
    }
    if (p.stage > 1) for (const x of [p.x + 6, p.x + p.w - 6]) r.push(xBox("Pot tanaman", C.P06, x - 1.5, 0, 6, x + 1.5, 1.4, 9), ball("Tanaman", C.P11, { center: [X3(x), 2.4, Z3(7.5)], r: 1.4, seg: 6, rings: 3 }));
  } else {
    r.push(xBox("Lahan kosong", C.P05, p.x, -0.4, 0, p.x + p.w, 0, XP.D));
    for (let x = p.x + 2; x <= p.x + p.w - 2; x += 8) r.push(xBox("Tiang pagar", C.P06, x - 0.25, 0, 0.6, x + 0.25, 2.2, 1.1));
    r.push(xBox("Palang pagar", C.P06, p.x + 2, 1.5, 0.7, p.x + p.w - 2, 1.8, 1.0));
    if (p.stage === stage + 1) {
      const cx = p.x + p.w / 2;
      r.push(xBox("Tiang papan DIJUAL", C.P02, cx - 5, 0, 9, cx - 4.6, 4, 9.4), xBox("Tiang papan DIJUAL", C.P02, cx + 4.6, 0, 9, cx + 5, 4, 9.4));
      r.push(xBox("Papan DIJUAL + harga", C.P15, cx - 6, 4, 8.6, cx + 6, 8, 9), xBox("Pita DIJUAL", C.P08, cx - 6, 7, 8.5, cx + 6, 8, 8.6));
    }
  }
  return r;
}
function xPlotPrims(stage, { night = false, active = [] } = {}) {
  const p = [];
  for (const par of XPAR) p.push(...xParcelGround(par, stage, { night }));
  p.push(...xLobby(), ...xFrontYard(stage, { night }));
  for (const st of XST) {
    if (st.stage <= stage) p.push(...xPod(st, { night, active: active.includes(st.stage) }));
    else if (st.stage === stage + 1) p.push(...xHologram(st));
  }
  return p;
}

// ---------- lembar R1: denah final + tahap pertumbuhan + kamera/POV
function xExpandPlanSheet() {
  const N = "Plot melebar — denah plot penuh (tahap 5), satu lantai (R1)";
  titlePart(N, "D24 (revisi D23): tanpa lantai bertingkat · plot tumbuh ke samping tiap beli studio · semua studio menghadap promenade lebar 24 · tanpa atap · grid 4 stud (garis tebal tiap 16)");
  const S = 5, W1 = 1360, H1 = 680, ox = 30, oy = 50 + 22 * S;
  let s = `<rect width="${W1}" height="${H1}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>DENAH PLOT PENUH ${XP.W} × ${XP.D} (atas = jalan) · 1 stud = ${S} px</text>`;
  s += xPlanSvg(ox, oy, S, 5);
  // label lahan + lebar
  for (const p of XPAR) s += `<text x="${f1(ox + (p.x + p.w / 2) * S)}" y="${f1(oy + XP.D * S + 22)}" text-anchor="middle" font-size="11" font-weight="700" fill="${INK}" ${FONT}>${esc(p.name)} · ${p.w}</text><text x="${f1(ox + (p.x + p.w / 2) * S)}" y="${f1(oy + XP.D * S + 38)}" text-anchor="middle" font-size="10" fill="${MUTED}" ${FONT}>dibuka di tahap ${p.stage}</text>`;
  part(N, "Denah", 24, 96, W1, H1, s);
  const x2 = 24 + W1 + 12, w2 = 1920 - x2 - 24;
  let lg = `<rect width="${w2}" height="330" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>LEGENDA &amp; CEK JARAK</text>`;
  const ln = (r) => plen(r.pts);
  const items = [
    [`<line x1="14" y1="50" x2="50" y2="50" stroke="#2563EB" stroke-width="3" stroke-dasharray="7 5"/>`, `Spawn → S5: ±${ln(XROUTES.s5).toFixed(0)} stud ≈ ${(ln(XROUTES.s5) / WALK).toFixed(1)} dtk @ ${WALK}`],
    [`<line x1="14" y1="74" x2="50" y2="74" stroke="#2563EB" stroke-width="3" stroke-dasharray="7 5"/>`, `Spawn → S4: ±${ln(XROUTES.s4).toFixed(0)} stud ≈ ${(ln(XROUTES.s4) / WALK).toFixed(1)} dtk (target < 10 ✓)`],
    [`<line x1="14" y1="98" x2="50" y2="98" stroke="${C.P09}" stroke-width="3" stroke-dasharray="7 5"/>`, `Klien NPC: jalan → lobi: ±${ln(XROUTES.client).toFixed(0)} stud`],
    [`<line x1="14" y1="122" x2="50" y2="122" stroke="${INK}" stroke-width="3"/>`, "Dinding 9 (modul D10): belakang + samping"],
    [`<line x1="14" y1="146" x2="50" y2="146" stroke="${MUTED}" stroke-width="2"/><rect x="14" y="140" width="36" height="3" fill="#9CC9D6"/>`, "Sisi promenade: dinding rendah 3 + kaca"],
    [`<rect x="14" y="160" width="36" height="16" fill="#EFE4CE" stroke="${C.P08}" stroke-dasharray="6 4"/>`, "Lahan berikutnya: DIJUAL + harga"],
    [`<rect x="14" y="184" width="36" height="16" fill="none" stroke="${G.G01}" stroke-width="2" stroke-dasharray="4 3"/>`, "Hologram studio yang akan dibangun"],
  ];
  items.forEach(([icon, t], i) => (lg += icon + `<text x="60" y="${54 + i * 24}" font-size="12" fill="${INK}" ${FONT}>${esc(t)}</text>`));
  ["Urutan lahan selang-seling kanan/kiri supaya spawn tetap di tengah:",
    "studio terjauh (S4 kanan, S5 kiri) sama-sama ±124 stud.",
    "Plot dicadangkan penuh 260 × 88 di server sejak awal; pemain",
    "hanya membuka lahan. Plot tetangga tidak pernah tumpang tindih.",
  ].forEach((l, i) => (lg += `<text x="14" y="${236 + i * 18}" font-size="11.5" fill="${MUTED}" ${FONT}>${esc(l)}</text>`));
  part(N, "Legenda", x2, 96, w2, 330, lg);
  let tb = `<rect width="${w2}" height="338" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>UKURAN (stud) — usulan, belum dicatat</text>`;
  const rows = [
    ...XST.map((st) => [st.name, `${st.w} × ${st.d}`, `${st.x}, ${XP.promZ}`]),
    [XZ.lobby.name, `${XZ.lobby.w} × ${XZ.lobby.d}`, `${XZ.lobby.x}, ${XZ.lobby.z}`],
    [XZ.shop.name, `${XZ.shop.w} × ${XZ.shop.d}`, `${XZ.shop.x}, ${XZ.shop.z}`],
    ["Halaman depan (publik)", `${XP.W} × ${XP.yard}`, "0, 0"],
    ["Promenade", `${XP.W} × ${XP.promZ - XP.yard}`, `0, ${XP.yard}`],
    ["Slot Mythical (pulau)", `${XZ.myth.w} × ${XZ.myth.d}`, `${XZ.myth.x}, ${XZ.myth.z}`],
    ["Spawn pemilik", `${XZ.spawn.w} × ${XZ.spawn.d}`, `${XZ.spawn.x}, ${XZ.spawn.z}`],
  ];
  tb += `<text x="14" y="46" font-size="11" font-weight="700" fill="${MUTED}" ${FONT}>Zona</text><text x="${w2 - 200}" y="46" font-size="11" font-weight="700" fill="${MUTED}" ${FONT}>Ukuran</text><text x="${w2 - 100}" y="46" font-size="11" font-weight="700" fill="${MUTED}" ${FONT}>Posisi x, z</text>`;
  rows.forEach(([a, b, c], i) => (tb += `<text x="14" y="${66 + i * 21}" font-size="11.5" fill="${INK}" ${FONT}>${esc(a)}</text><text x="${w2 - 200}" y="${66 + i * 21}" font-size="11.5" fill="${INK}" ${FONT}>${b}</text><text x="${w2 - 100}" y="${66 + i * 21}" font-size="11.5" fill="${MUTED}" ${FONT}>${c}</text>`));
  tb += `<text x="14" y="${66 + rows.length * 21 + 4}" font-size="11" fill="${MUTED}" ${FONT}>Lahan dimiliki per tahap: ${[1, 2, 3, 4, 5].map((k) => xOwnedW(k)).join(" → ")} × ${XP.D}.</text>`;
  part(N, "Tabel ukuran", x2, 96 + 330 + 12, w2, 338, tb);
  return N;
}
function xExpandStagesSheet() {
  const N = "Plot melebar — 5 tahap pertumbuhan + tampak 3/4 (R1)";
  titlePart(N, "Atas: denah tiap tahap (lahan dimiliki, lahan DIJUAL berikutnya + hologram studio, lahan cadangan) · bawah: tampak 3/4 tinggi tahap 1, 3, 5 (siang) · kaca depan studio tidak digambar supaya isi terlihat");
  const cw = 364, ch = 250, g = 12;
  const S = (cw - 24) / XP.W;
  for (let k = 1; k <= 5; k++) {
    const x = 24 + (k - 1) * (cw + g);
    let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="12" y="22" font-size="13" font-weight="700" fill="${INK}" ${FONT}>TAHAP ${k} · ${esc(XST[k - 1].name)}</text>`;
    s += xPlanSvg(12, 40 + 22 * S, S, k, { compact: true });
    s += `<text x="12" y="${f1(40 + (22 + XP.D) * S + 22)}" font-size="11.5" fill="${INK}" ${FONT}>Lahan dimiliki: ${xOwnedW(k)} × ${XP.D} stud</text>`;
    s += `<text x="12" y="${f1(40 + (22 + XP.D) * S + 40)}" font-size="11" fill="${MUTED}" ${FONT}>${k < 5 ? `Berikutnya: ${esc(XST[k].name)} (${XPRICE[k + 1]})` : "Plot penuh: 5 studio, 260 × 88"}</text>`;
    part(N, `Tahap ${k}`, x, 96, cw, ch, s);
  }
  const rw = 1872, rh = 500, y2 = 96 + ch + g;
  [1, 3, 5].forEach((k, i) => part(N, `3/4 tahap ${k}`, 24, y2 + i * (rh + g), rw, rh, fitCell(xPlotPrims(k), "q34hi", 0, 0, rw, rh, { title: `TAHAP ${k} · ${esc(XST[k - 1].name)} · 3/4 tinggi dari depan-kanan (lahan dimiliki ${xOwnedW(k)} × ${XP.D})`, pad: 24 })));
  return { N, H: y2 + 3 * (rh + g) + 12 };
}
function xPovSheet() {
  const N = "Plot melebar — kamera & POV: orang ketiga, zoom jauh, orang pertama, HP (R1)";
  titlePart(N, "Potongan samping melalui jalan masuk kiri dan S3 (x ≈ 76) · tinggi dalam stud · avatar ±5 · nilai kamera adalah contoh, angka bawaan Roblox dicek di greybox");
  const cw = 930, ch = 430, g = 12, S = 8;
  const section = (kind) => {
    const ox = 30, gy = ch - 70, X = (z) => ox + (z + 10) * S, Y = (y) => gy - y * S;
    const R = (z0, y0, z1, y1, attrs) => `<rect x="${f1(X(z0))}" y="${f1(Y(y1))}" width="${f1((z1 - z0) * S)}" height="${f1((y1 - y0) * S)}" ${attrs}/>`;
    const Ln = (z0, y0, z1, y1, attrs) => `<line x1="${f1(X(z0))}" y1="${f1(Y(y0))}" x2="${f1(X(z1))}" y2="${f1(Y(y1))}" ${attrs}/>`;
    const T = (z, y, t, attrs = "", size = 11) => `<text x="${f1(X(z))}" y="${f1(Y(y))}" font-size="${size}" ${FONT} ${attrs}>${esc(t)}</text>`;
    let s = `<defs><marker id="pa${kind}" markerWidth="8" markerHeight="8" refX="7" refY="4" orient="auto"><path d="M0,0 L8,4 L0,8 z" fill="${INK}"/></marker></defs>`;
    s += `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
    s += `<text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${kind === "A" ? "A · PEMAIN DI PROMENADE: orang ketiga + zoom jauh" : "B · PEMAIN DI DALAM STUDIO: orang pertama + menghadap keluar"}</text>`;
    // langit-ruang tinggi: garis tinggi tiap 4
    for (let y = 4; y <= 36; y += 4) s += Ln(-10, y, 92, y, `stroke="#000" stroke-opacity="${y % 16 ? 0.04 : 0.09}"`) + `<text x="${f1(X(92) + 4)}" y="${f1(Y(y) + 4)}" font-size="9" fill="${MUTED}" ${FONT}>${y}</text>`;
    // tanah
    s += R(-10, -1.2, 0, 0, `fill="${C.P02}"`) + R(0, -1.2, 20, 0, `fill="${C.P13}"`) + R(20, -1.2, 44, 0, `fill="#E5DCCB"`) + R(44, -1.2, 72, 0, `fill="${C.P01}"`) + R(72, -1.2, 92, 0, `fill="${C.P13}"`);
    [[-10, 0, "jalan"], [0, 20, "halaman depan 20"], [20, 44, "promenade 24"], [44, 72, "S3 Band Room 28"], [72, 88, "belakang"]].forEach(([a, b, t]) => (s += `<text x="${f1((X(a) + X(b)) / 2)}" y="${f1(gy + 26)}" text-anchor="middle" font-size="10.5" fill="${INK}" ${FONT}>${esc(t)}</text>` + Ln(a, -1.6, a, -3.5, `stroke="${MUTED}"`)));
    // benda
    s += R(0, 0, 0.6, 0.6, `fill="${C.P03}"`);
    s += R(8.6, 0, 11.4, 2.2, `fill="${C.P00}"`) + R(9.4, 2.2, 10.6, 4, `fill="${C.P08}"`) + T(6, 5, "pedestal", `fill="${MUTED}"`, 9.5);
    s += R(16, 0, 19, 16, `fill="none" stroke="${MUTED}" stroke-dasharray="4 3"`) + T(13.5, 17.2, "pilon 16 (di samping jalur)", `fill="${MUTED}"`, 9.5);
    s += R(44, 0, 44.6, 3, `fill="${C.P02}"`) + R(44.1, 3, 44.5, 9, `fill="#9CC9D6" opacity="0.7"`) + T(41.6, 10, "kaca 3–9", `fill="${MUTED}"`, 9.5) + T(45.2, 1.4, "3", `fill="${INK}" font-weight="700"`, 9.5);
    s += R(71.4, 0, 72, 9, `fill="${C.P02}"`) + T(72.8, 6, "dinding 9 (D10)", `fill="${INK}"`, 9.5);
    s += R(87.4, 0, 88, 3, `fill="${C.P07}"`) + T(78.5, 3.8, "pagar 3", `fill="${MUTED}"`, 9.5);
    const avatar = (z, col = INK) => R(z - 0.8, 0, z + 0.8, 3.8, `rx="3" fill="${col}"`) + `<circle cx="${f1(X(z))}" cy="${f1(Y(4.4))}" r="${f1(0.6 * S)}" fill="${col}"/>`;
    const cam = (z, y, col, tag) => `<rect x="${f1(X(z) - 9)}" y="${f1(Y(y) - 6)}" width="14" height="12" rx="2" fill="${col}"/><path d="M ${f1(X(z) + 5)} ${f1(Y(y) - 4)} L ${f1(X(z) + 11)} ${f1(Y(y) - 7)} L ${f1(X(z) + 11)} ${f1(Y(y) + 7)} L ${f1(X(z) + 5)} ${f1(Y(y) + 4)} Z" fill="${col}"/>` + `<circle cx="${f1(X(z) - 16)}" cy="${f1(Y(y) - 12)}" r="9" fill="${col}"/><text x="${f1(X(z) - 16)}" y="${f1(Y(y) - 8)}" text-anchor="middle" font-size="11" font-weight="700" fill="#FFFFFF" ${FONT}>${tag}</text>`;
    const ray = (z0, y0, z1, y1, col, dash = "") => Ln(z0, y0, z1, y1, `stroke="${col}" stroke-width="2" ${dash ? `stroke-dasharray="${dash}"` : ""}`);
    const at = (z0, y0, z1, y1, z) => y0 + (y1 - y0) * ((z - z0) / (z1 - z0));
    const ok = "#1F8A4C", bad = "#C0392B", blue = "#2563EB";
    const notes = (z, y, rows) => rows.map(([t, col, bold], i) => T(z, y - i * 2.1, t, `fill="${col}" ${bold ? 'font-weight="700"' : ""}`, 11)).join("");
    if (kind === "A") {
      s += avatar(34);
      const c1 = [22, 10], c2 = [-6, 34];
      s += ray(c1[0], c1[1], 34, 4.4, ok) + ray(c1[0], c1[1], 66, 0, ok, "6 4");
      const y44 = at(c1[0], c1[1], 66, 0, 44);
      s += `<circle cx="${f1(X(44))}" cy="${f1(Y(y44))}" r="4" fill="none" stroke="${ok}" stroke-width="2"/>`;
      s += ray(c2[0], c2[1], 71.4, 0, blue) + ray(c2[0], c2[1], 44, 0, blue, "6 4");
      const y44b = at(c2[0], c2[1], 71.4, 0, 44);
      s += `<circle cx="${f1(X(44))}" cy="${f1(Y(y44b))}" r="4" fill="none" stroke="${blue}" stroke-width="2"/>`;
      s += cam(c1[0], c1[1], ok, "1") + cam(c2[0], c2[1], blue, "2");
      s += notes(40, 35, [
        ["1 · Orang ketiga (contoh: kamera 12 di belakang, +5 di atas kepala)", ok, true],
        [`   Garis pandang di z 44 setinggi ${y44.toFixed(1).replace(".", ",")} > dinding rendah 3 ✓`, ok],
        ["2 · Zoom jauh / mode bangun", blue, true],
        [`   Di z 44 setinggi ${y44b.toFixed(1).replace(".", ",")} > dinding 9 ✓: seluruh lantai studio terlihat`, blue],
        ["Tanpa atap dan plafon: tidak ada yang menutup dari atas.", C.P11, true],
      ]);
    } else {
      s += avatar(52) + avatar(66, C.P11);
      s += ray(52, 4.3, 28, 4.3, ok, "6 4");
      s += `<circle cx="${f1(X(50))}" cy="${f1(Y(7))}" r="9" fill="${ok}"/><text x="${f1(X(50))}" y="${f1(Y(7) + 4)}" text-anchor="middle" font-size="11" font-weight="700" fill="#FFFFFF" ${FONT}>3</text>`;
      // pemain menghadap jalan; posisi kamera ideal ada di balik dinding belakang
      s += ray(66, 4.4, 84, 14, bad, "5 4") + `<text x="${f1(X(84) - 6)}" y="${f1(Y(14) + 6)}" font-size="16" font-weight="700" fill="${bad}" ${FONT}>✕</text>`;
      s += cam(69.5, 7.2, ok, "4");
      s += notes(-8, 35, [
        ["3 · Orang pertama: mata ±4,5 melihat ke luar lewat kaca (dinding rendah 3); langit terbuka; pintu 8.", ok, true],
        ["4 · Pemain di studio menghadap keluar: posisi kamera ideal (✕) ada di balik dinding belakang.", bad, true],
        ["   Kamera maju ke depan dinding (bawaan Roblox) atau dinding memudar (D22 §4).", ok],
        ["   Kedalaman studio 24 (S1) sampai 36 (S5): kamera tetap punya ruang di dalam studio.", INK],
        ["Hijau (pemain kedua) = pemain menghadap jalan.", C.P11],
      ]);
    }
    return s;
  };
  part(N, "Potongan A", 24, 96, cw, ch, section("A"));
  part(N, "Potongan B", 24 + cw + g, 96, cw, ch, section("B"));
  // pembingkaian HP: kamera tegak, FOV vertikal 70 (bawaan Roblox, dicek), layar mendatar 16:9
  const y2 = 96 + ch + g, hw = 400, hh = 380;
  const tv = Math.tan(rad(35)), th = tv * 16 / 9;
  [XST[0], XST[2], XST[4]].forEach((st, i) => {
    const mw = st.w + 8, md = st.d + 8, dist = Math.max(mw / 2 / th, md / 2 / tv), vw = 2 * dist * th, vh = 2 * dist * tv;
    const sc = Math.min((hw - 40) / vw, (hh - 130) / vh), fw = vw * sc, fh = vh * sc, fx = (hw - fw) / 2, fy = 44;
    let s = `<rect width="${hw}" height="${hh}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>HP · ${esc(st.name)} (${st.w} × ${st.d})</text>`;
    s += `<rect x="${f1(fx - 8)}" y="${f1(fy - 8)}" width="${f1(fw + 16)}" height="${f1(fh + 16)}" rx="14" fill="${C.P00}"/><rect x="${f1(fx)}" y="${f1(fy)}" width="${f1(fw)}" height="${f1(fh)}" fill="#F7F3EC"/>`;
    const rx = fx + (fw - st.w * sc) / 2, ry = fy + (fh - st.d * sc) / 2;
    s += `<rect x="${f1(rx)}" y="${f1(ry)}" width="${f1(st.w * sc)}" height="${f1(st.d * sc)}" fill="#E7D8C2" stroke="${INK}" stroke-width="2"/>`;
    s += `<rect x="${f1(rx)}" y="${f1(ry + st.d * sc - 3)}" width="${f1(st.w * sc)}" height="3" fill="#9CC9D6"/>`;
    s += `<text x="${hw / 2}" y="${f1(ry + st.d * sc / 2 + 4)}" text-anchor="middle" font-size="11" font-weight="700" fill="${INK}" ${FONT}>${esc(st.name.split(" ")[0])} + tepi 4</text>`;
    [`Kamera tegak di atas pusat studio: ±${dist.toFixed(0)} stud`, `(FOV vertikal 70°, layar mendatar 16:9;`, `perkiraan, dicek di greybox). Tanpa atap,`, `jadi tidak ada yang menghalangi dari atas.`].forEach((l, k) => (s += `<text x="14" y="${f1(fy + fh + 34 + k * 17)}" font-size="11.5" fill="${k ? MUTED : INK}" ${FONT}>${esc(l)}</text>`));
    part(N, `HP ${st.name}`, 24 + i * (hw + g), y2, hw, hh, s);
  });
  const rx0 = 24 + 3 * (hw + g);
  textCell(N, "Aturan POV", rx0, y2, 1920 - 24 - rx0, hh, "ATURAN POV (berlaku untuk greybox & kit modular)", [
    "1. Satu lantai: semua permukaan jalan di ketinggian 0; tanpa tangga, lift, atau lantai atas.",
    "2. Tanpa atap/plafon di studio, lobi, dan toko. Tidak ada balok atau papan",
    "   di atas jalur jalan (gerbang = 2 pilon tanpa palang atas).",
    "3. Dinding studio 9 (modul D10) di belakang dan samping. Sisi yang menghadap",
    "   promenade: dinding rendah 3 + kaca sampai 9 (isi terlihat dari luar).",
    "4. Promenade lebar 24 di sepanjang plot; semua studio menghadap ke sana.",
    "5. Pintu 8 (D22); gang antar studio dan tepi lahan minimal 4.",
    "6. Studio terkecil 24 × 24, terbesar S5 48 × 36 (lebih lega dari D22).",
    "7. Benda tinggi (pilon 16, lampu) hanya di halaman depan, di luar jalur.",
    "8. Dinding yang menghalangi kamera memudar di klien (D22 §4). Kaca tidak",
    "   boleh membuat kamera tersentak; jika iya, ganti bingkai terbuka.",
    "9. Spawn di tengah: studio terjauh ±124 stud ≈ 7,8 dtk jalan kaki.",
    "10. Diuji di greybox (M1): orang ketiga, orang pertama, zoom jauh, HP.",
  ]);
  return { N, H: y2 + hh + 24 };
}

// ---------- R2: denah server baru, tampak malam, fasad studio per tier, tabel ukuran
const XSRV = { W: 984, D: 200, streetZ0: 88, streetZ1: 112, plotX0: 72, gap: 16 };
const xPlotX = (i) => XSRV.plotX0 + i * (XP.W + XSRV.gap);
const XSRV_STAGE = [5, 3, 1, 4, 2, 5]; // contoh tahap tiap plot (menunjukkan plot berbeda lebar)
const XSHARED = [
  { name: "Plaza spawn server", x: 0, z: 40, w: 64, d: 120, fill: "#E6E0D4", ms: "M1", note: "titik masuk server + papan petunjuk + teleport UI" },
  { name: "Papan leaderboard", x: 10, z: 44, w: 44, d: 6, fill: C.P14, ms: "M5", note: "pendapatan mingguan + koleksi valuasi tertinggi (GDD 16.4)" },
  { name: "Halte klien (barat)", x: 46, z: 114, w: 16, d: 6, fill: C.P08, ms: "M1", note: "klien NPC muncul & pulang" },
  { name: "Panggung kedatangan band", x: 916, z: 24, w: 56, d: 40, fill: "#EAD9E2", ms: "M3", note: "efek per grade (D17); lahan disediakan sekarang" },
  { name: "Parkir van band", x: 916, z: 70, w: 56, d: 14, fill: C.P13, ms: "M3", note: "van berhenti, band turun ke panggung" },
  { name: "Pos trading", x: 904, z: 128, w: 64, d: 48, fill: "#DCE6EF", ms: "M5", note: "tempat bertemu trading (GDD 16.3)" },
  { name: "Halte klien (timur)", x: 952, z: 114, w: 16, d: 6, fill: C.P08, ms: "M1", note: "klien NPC muncul & pulang" },
];
const xEnt = (i) => [xPlotX(i % 3) + 126, i < 3 ? XSRV.streetZ0 - 2 : XSRV.streetZ1 + 2];
const XSRV_ROUTES = [
  ["Klien NPC: halte barat → plot 3", C.P09, [[54, 114], [54, 110], [xPlotX(2) + 126, 110], xEnt(2)]],
  ["Klien NPC: halte timur → plot 4", C.P09, [[960, 114], [960, 110], [xPlotX(0) + 126, 110], xEnt(3)]],
  ["Band istimewa: van → panggung → plot 2", GRADES[3].hex, [[944, 77], [944, 66], [944, 92], [xPlotX(1) + 126, 92], xEnt(1)]],
  ["Pemain: plaza → plot 6 (sekali saat masuk)", "#2563EB", [[32, 95], [xPlotX(2) + 126, 95], xEnt(5)]],
];
function xServerSheet() {
  const N = "Plot melebar — denah server baru: 6 plot 260 × 88 + area bersama (R2)";
  titlePart(N, "D21, D24 · server 984 × 200 stud · 3 plot utara + 3 selatan menghadap jalan 24 · celah antarplot 16 · tiap plot dicadangkan penuh; contoh tahap berbeda per plot · grid 16 stud");
  const S = 1.85, ox = 26, oy = 50, W1 = 1872, H1 = Math.round(oy + XSRV.D * S + 34);
  const X = (x) => f1(ox + x * S), Y = (z) => f1(oy + z * S);
  let s = `<rect width="${W1}" height="${H1}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>DENAH SERVER (top-down) · 1 stud = ${S} px · utara di atas</text>`;
  for (let x = 0; x <= XSRV.W; x += 16) s += `<line x1="${X(x)}" y1="${Y(0)}" x2="${X(x)}" y2="${Y(XSRV.D)}" stroke="#EEE9E1" stroke-width="0.6"/>`;
  for (let z = 0; z <= XSRV.D; z += 16) s += `<line x1="${X(0)}" y1="${Y(z)}" x2="${X(XSRV.W)}" y2="${Y(z)}" stroke="#EEE9E1" stroke-width="0.6"/>`;
  s += `<rect x="${X(0)}" y="${Y(0)}" width="${f1(XSRV.W * S)}" height="${f1(XSRV.D * S)}" fill="none" stroke="${MUTED}" stroke-width="1"/>`;
  s += `<rect x="${X(0)}" y="${Y(XSRV.streetZ0)}" width="${f1(XSRV.W * S)}" height="${f1(24 * S)}" fill="${C.P13}"/><rect x="${X(0)}" y="${Y(XSRV.streetZ0 + 4)}" width="${f1(XSRV.W * S)}" height="${f1(16 * S)}" fill="${C.P02}"/>`;
  for (let x = 4; x < XSRV.W; x += 16) s += `<rect x="${X(x)}" y="${Y(99.6)}" width="${f1(8 * S)}" height="${f1(0.8 * S)}" fill="${C.P15}"/>`;
  for (const a of XSHARED) s += `<rect x="${X(a.x)}" y="${Y(a.z)}" width="${f1(a.w * S)}" height="${f1(a.d * S)}" fill="${a.fill}" stroke="${INK}" stroke-width="1"/>`;
  for (let i = 0; i < 6; i++) {
    const north = i < 3, tx = ox + xPlotX(i % 3) * S, ty = oy + (north ? XSRV.streetZ0 : XSRV.streetZ1) * S;
    s += `<g transform="translate(${f1(tx)} ${f1(ty)})${north ? " scale(1 -1)" : ""}">${xPlanSvg(0, 0, S, XSRV_STAGE[i], { mini: true })}</g>`;
    const ly = north ? oy + 14 * S : oy + 186 * S, lx = tx + XP.W * S / 2;
    s += `<rect x="${f1(lx - 78)}" y="${f1(ly - 13)}" width="156" height="20" rx="10" fill="${INK}"/><text x="${f1(lx)}" y="${f1(ly + 1)}" text-anchor="middle" font-size="11" font-weight="700" fill="#FFFFFF" ${FONT}>PLOT ${i + 1} · tahap ${XSRV_STAGE[i]} (${xOwnedW(XSRV_STAGE[i])} lebar)</text>`;
  }
  for (const a of XSHARED) if (a.w * S > 60 && !a.name.startsWith("Plaza")) s += `<text x="${f1(ox + (a.x + a.w / 2) * S)}" y="${f1(oy + (a.z + a.d / 2) * S + 4)}" text-anchor="middle" font-size="10" font-weight="700" fill="${a.fill === C.P14 ? C.P15 : INK}" ${FONT}>${esc(a.name)}</text>`;
  s += `<text x="${X(32)}" y="${Y(64)}" text-anchor="middle" font-size="10" font-weight="700" fill="${INK}" ${FONT}>Plaza spawn</text>`;
  s += `<circle cx="${X(32)}" cy="${Y(100)}" r="${f1(11 * S)}" fill="${C.P04}" stroke="${INK}"/><text x="${X(32)}" y="${Y(101.5)}" text-anchor="middle" font-size="9" font-weight="700" fill="${INK}" ${FONT}>SPAWN</text>`;
  s += `<text x="${X(835)}" y="${Y(103)}" text-anchor="middle" font-size="11" font-weight="700" fill="${C.P15}" ${FONT}>JALAN UTAMA 24 (trotoar 4 + jalan 16 + trotoar 4)</text>`;
  for (const [, col, pts] of XSRV_ROUTES) s += `<polyline points="${pts.map(([x, z]) => `${X(x)},${Y(z)}`).join(" ")}" fill="none" stroke="${col}" stroke-width="2.5" stroke-dasharray="7 5" stroke-linecap="round"/><circle cx="${X(pts.at(-1)[0])}" cy="${Y(pts.at(-1)[1])}" r="4" fill="${col}"/>`;
  part(N, "Denah server", 24, 96, W1, H1, s);
  // baris bawah: jalur, area bersama, ringkasan
  const y2 = 96 + H1 + 12, h2 = 330, w2 = (1872 - 24) / 3;
  let r = `<rect width="${w2}" height="${h2}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>JALUR (jalan kaki @ ${WALK} stud/dtk)</text>`;
  XSRV_ROUTES.forEach(([n, col, pts], i) => { const L = plen(pts); r += `<line x1="14" y1="${52 + i * 38}" x2="44" y2="${52 + i * 38}" stroke="${col}" stroke-width="3" stroke-dasharray="7 5"/><text x="54" y="${50 + i * 38}" font-size="12" fill="${INK}" ${FONT}>${esc(n)}</text><text x="54" y="${65 + i * 38}" font-size="11" fill="${MUTED}" ${FONT}>±${L.toFixed(0)} stud ≈ ${(L / WALK).toFixed(0)} dtk</text>`; });
  ["Pemain langsung spawn di plotnya; plaza hanya saat masuk server.", "Plaza dan pos trading jauh dari plot ujung (±45 dtk):", "tombol teleport UI wajib (bukan lagi opsional seperti D22).", "Band istimewa naik van; tidak berjalan ratusan stud."]
    .forEach((l, i) => (r += `<text x="14" y="${222 + i * 18}" font-size="11.5" fill="${i ? MUTED : INK}" ${FONT}>${esc(l)}</text>`));
  part(N, "Jalur", 24, y2, w2, h2, r);
  let a = `<rect width="${w2}" height="${h2}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>AREA BERSAMA (ukuran tetap dari D22)</text>`;
  XSHARED.forEach((q, i) => (a += `<rect x="14" y="${40 + i * 40}" width="14" height="12" fill="${q.fill}" stroke="${INK}" stroke-width="0.6"/><text x="36" y="${50 + i * 40}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(q.name)} · ${q.w} × ${q.d} · ${q.ms}</text><text x="36" y="${65 + i * 40}" font-size="11" fill="${MUTED}" ${FONT}>${esc(q.note)} · posisi ${q.x}, ${q.z}</text>`));
  part(N, "Area bersama", 24 + w2 + 12, y2, w2, h2, a);
  let c = `<rect width="${w2}" height="${h2}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>SERVER (stud)</text>`;
  [["Server", `${XSRV.W} × ${XSRV.D}`], ["Plot (dicadangkan penuh)", `${XP.W} × ${XP.D} × 6`], ["Celah antarplot", `${XSRV.gap}`], ["Plot pertama mulai di x", `${XSRV.plotX0} (sesudah plaza 64 + 8)`], ["Area timur (panggung, van, trading)", "x 900–984"], ["Jalan utama", "24 (z 88–112)"], ["Plot utara: depan di z", "88, menghadap selatan"], ["Plot selatan: depan di z", "112, menghadap utara"]]
    .forEach(([k, v], i) => (c += `<text x="14" y="${52 + i * 24}" font-size="12" fill="${INK}" ${FONT}>${esc(k)}</text><text x="${w2 - 14}" y="${52 + i * 24}" text-anchor="end" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(v)}</text>`));
  ["Dibanding D22 (512 × 256): server lebih lebar, lebih dangkal.", "Plot tetangga jauh tampil sederhana (StreamingEnabled, cek greybox)."].forEach((l, i) => (c += `<text x="14" y="${262 + i * 18}" font-size="11.5" fill="${MUTED}" ${FONT}>${esc(l)}</text>`));
  part(N, "Ringkasan server", 24 + 2 * (w2 + 12), y2, w2, h2, c);
  return { N, H: y2 + h2 + 24 };
}
const XMAT = {
  1: { tier: "T1", mat: "bata garasi, lantai beton, lis slate; garis nat bata", sw: [["P12", "dinding bata"], ["P13", "lantai beton"], ["P02", "lis, kusen, mullion"], ["P07", "nat bata"]], glow: "sesi aktif: lampu G00 di atas dinding rendah" },
  2: { tier: "T2", mat: "plester krem, lantai papan kayu, lis teal (D10)", sw: [["P04", "dinding plester"], ["P06", "lantai kayu"], ["P11", "lis, kusen, mullion"]], glow: "sesi aktif: lampu G00 di atas dinding rendah" },
  3: { tier: "T3", mat: "panel logam, lantai grafit, aksen krom", sw: [["P02", "panel logam"], ["P01", "lantai"], ["P03", "lis krom, mullion"]], glow: "sesi aktif: lampu G00 di atas dinding rendah" },
  4: { tier: "T4", mat: "panel akustik gelap, partisi kaca ruang kontrol, strip LED", sw: [["P14", "dinding akustik"], ["P01", "lantai"], ["P03", "lis, mullion"]], glow: "strip LED atas G01 (malam); sesi aktif G00" },
  5: { tier: "T5", mat: "dinding arang, ruang kontrol + rak alat, neon tepi", sw: [["P00", "dinding"], ["P01", "lantai"], ["P03", "lis, mullion"]], glow: "neon tepi G02; papan gerbang G00; sesi aktif G00" },
};
function xNightFacadeSheet() {
  const N = "Plot melebar — tampak malam + fasad studio per tier (R2)";
  titlePart(N, "Malam: sesi aktif di S2 & S4 (lampu G00 di atas dinding rendah), LED S4 G01, neon S5 G02, papan gerbang G00, lampu taman G00 · tiap studio: tampak depan siang (dari promenade) + 3/4 malam aktif + bahan · tanpa warna port; P09/P10 dihindari");
  const rh = 520;
  part(N, "3/4 malam tahap 5", 24, 96, 1872, rh, fitCell(xPlotPrims(5, { night: true, active: [2, 4] }), "q34hi", 0, 0, 1872, rh, { title: "TAHAP 5 · MALAM · sesi aktif di S2 & S4", dark: true, pad: 24 }));
  const cw = 364, g = 12, x = (i) => 24 + i * (cw + g), y1 = 96 + rh + g, ch = 300;
  XST.forEach((st, i) => {
    const m = XMAT[st.stage];
    part(N, `${st.name} · depan siang`, x(i), y1, cw, ch, fitCell(xPod(st), "front", 0, 0, cw, ch, { title: `${st.name} · ${m.tier} · depan`, gridStep: 4, dimsOn: true }));
    part(N, `${st.name} · 3/4 malam`, x(i), y1 + ch + g, cw, ch, fitCell(xPod(st, { night: true, active: true }), "q34", 0, 0, cw, ch, { title: "3/4 · malam · sesi aktif", dark: true }));
    let s = `<rect width="${cw}" height="230" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="12" y="22" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(st.name)} · ${st.w} × ${st.d} · dinding 9 / rendah 3</text>`;
    wrapText(`Bahan: ${m.mat}`, 46).forEach((l, k) => (s += `<text x="12" y="${44 + k * 16}" font-size="11" fill="${INK}" ${FONT}>${esc(l.trim())}</text>`));
    m.sw.forEach(([id, use], k) => { s += `<rect x="12" y="${84 + k * 24}" width="22" height="16" rx="3" fill="${C[id]}" stroke="${INK}" stroke-width="0.6"/><text x="42" y="${96 + k * 24}" font-size="11" fill="${INK}" ${FONT}>${id} ${PALETTE.find((q) => q.id === id).name} — ${esc(use)}</text>`; });
    wrapText(`Glow: ${m.glow}`, 46).forEach((l, k) => (s += `<text x="12" y="${190 + k * 16}" font-size="11" fill="${MUTED}" ${FONT}>${esc(l.trim())}</text>`));
    part(N, `${st.name} · bahan`, x(i), y1 + 2 * (ch + g), cw, 230, s);
  });
  return { N, H: y1 + 2 * (ch + g) + 230 + 24 };
}

// ================================================================ Music Store (HANDOFF_MUSIC_STORE.md) — S1: denah + satu tampak luar
// Koordinat lahan (stud), konvensi sama dengan plot (MAP.md §7): x = kiri → kanan dilihat dari jalan, z = kedalaman dari tepi jalan.
const STORE = { W: 64, D: 64, street: [20, 44], yard: 16, x0: 4, x1: 60, z0: 16, z1: 60, wallH: 12, roofY: 16, frontH: 20, frontT: 2, t: 1, door: [26, 38], pad: [28, 2, 8, 8] };
// Posisi lahan di denah server D25: x 0..64, z 68..132 (di tengah jalan utama, z 100).
const STORE_D25 = { x: 0, z: 68 };
// zona = area lantai berwarna; f = perabot [x, z, w, d]; tinggi h. walk = boleh diinjak (panggung rendah)
const STORE_SEC = [
  { n: 1, name: "Guitars", zone: [5, 20, 8, 24], f: [5, 20, 3, 24], h: 9, acc: "P06", now: ["Acoustic Guitar", "Electric Guitar"], soon: ["Bass"] },
  { n: 2, name: "Microphones", zone: [51, 20, 8, 12], f: [56, 20, 3, 12], h: 4, acc: "P11", now: ["Dynamic Mic"], soon: ["Condenser Mic"] },
  { n: 3, name: "Mixers & Amps", zone: [16, 48, 32, 11], f: [16, 56, 32, 3], h: 3, acc: "P14", now: ["2-Ch Mixer", "4-Ch Mixer", "Guitar Amp"], soon: ["8-Ch Mixer"] },
  { n: 4, name: "Speakers", zone: [51, 32, 8, 12], f: [56, 32, 3, 12], h: 6, acc: "P05", now: ["Small Speaker"], soon: ["Studio Monitor"] },
  { n: 5, name: "Cables & Power", zone: [24, 32, 16, 8], f: [26, 34, 12, 4], h: 3, acc: "P02", now: ["Power Strip", "XLR Cable", "Instr. Cable"], soon: [], island: true },
  { n: 6, name: "Decor", zone: [5, 44, 11, 15], f: [5, 44, 11, 15], h: 0.4, acc: "P12", now: ["Poster", "Round Rug", "Floor Lamp"], soon: [], walk: true },
  { n: 7, name: "Coming soon", zone: [48, 44, 11, 15], f: [48, 44, 11, 15], h: 0.4, acc: "P13", now: [], soon: ["Drums", "Keys"], walk: true },
];
const STORE_EXTRA = [
  { name: "Kasir", f: [16, 22, 8, 3], h: 3, col: "P06" },
  { name: "Pajangan jendela", f: [40, 19, 8, 3], h: 1.6, col: "P05" },
];
// titik barang di denah: [section, x, z, terjual sekarang]
const STORE_DOTS = STORE_SEC.flatMap((s) => {
  const all = [...s.now.map((n) => [n, true]), ...s.soon.map((n) => [n, false])], [fx, fz, fw, fd] = s.f;
  return all.map(([n, on], i) => {
    const t = (i + 0.5) / all.length;
    if (s.walk) return { s, n, on, x: fx + fw / 2 + (s.n === 6 ? [-3.4, 0.6, 3.4][i] : [0, 0][i]), z: fz + fd * (s.n === 6 ? [0.3, 0.55, 0.85][i] : [0.33, 0.72][i]) };
    return fw > fd ? { s, n, on, x: fx + fw * t, z: fz + fd / 2 } : { s, n, on, x: fx + fw / 2, z: fz + fd * t };
  });
});
const STORE_ROUTE = [[32, 10.4], [32, 28], [12, 28], [12, 46], [22, 52], [44, 52], [51, 46], [51, 26], [42, 28], [33, 28], [33, 11.2]];
// lorong: jarak antar perabot yang berhadapan, dan perabot ke dinding depan
function storeAisles() {
  const list = [...STORE_SEC.map((s) => ({ name: s.name, f: s.f })), ...STORE_EXTRA.map((e) => ({ name: e.name, f: e.f }))], out = [];
  for (let i = 0; i < list.length; i++) for (let j = i + 1; j < list.length; j++) {
    const [ax, az, aw, ad] = list[i].f, [bx, bz, bw, bd] = list[j].f;
    const gx = Math.max(bx - (ax + aw), ax - (bx + bw)), gz = Math.max(bz - (az + ad), az - (bz + bd));
    if (gx <= 0 && gz <= 0) { if (gx < 0 && gz < 0) throw new Error(`Perabot bertumpuk: ${list[i].name} / ${list[j].name}`); continue; } // menempel
    out.push({ a: list[i].name, b: list[j].name, gap: Math.hypot(Math.max(gx, 0), Math.max(gz, 0)) });
  }
  return out.sort((p, q) => p.gap - q.gap);
}

// ---------- model 3D
const SX = (x) => x - STORE.W / 2;
const sBox = (name, col, x0, y0, z0, x1, y1, z1) => box(name, col, [SX(x0), y0, -z1], [SX(x1), y1, -z0]);
const plain = (p) => ({ ...p, noLine: true });
// huruf papan nama: garis tunggal tebal (balok), jadi bisa dimodelkan sebagai mesh SM_Store_SignLetters
const STORE_LETTERS = {
  M: [3, [[[0, 0], [0, 3], [1.5, 1.3], [3, 3], [3, 0]]]],
  u: [1.7, [[[0, 2], [0, 0.5], [0.45, 0], [1.25, 0], [1.7, 0.5]], [[1.7, 2], [1.7, 0]]]],
  s: [1.6, [[[1.6, 1.75], [1.2, 2], [0.4, 2], [0, 1.6], [0.35, 1.1], [1.25, 0.9], [1.6, 0.45], [1.2, 0], [0.4, 0], [0, 0.25]]]],
  i: [0, [[[0, 0], [0, 2]], [[0, 2.7], [0, 3.1]]]],
  c: [1.6, [[[1.6, 1.6], [1.15, 2], [0.45, 2], [0, 1.5], [0, 0.5], [0.45, 0], [1.15, 0], [1.6, 0.4]]]],
  S: [2.1, [[[2.1, 2.6], [1.6, 3], [0.5, 3], [0, 2.5], [0, 2], [0.5, 1.6], [1.6, 1.4], [2.1, 1], [2.1, 0.5], [1.6, 0], [0.5, 0], [0, 0.4]]]],
  t: [1.1, [[[0.35, 2.8], [0.35, 0.4], [0.75, 0], [1.1, 0]], [[0, 2], [1.1, 2]]]],
  o: [1.7, [[[0.45, 0], [0, 0.5], [0, 1.5], [0.45, 2], [1.25, 2], [1.7, 1.5], [1.7, 0.5], [1.25, 0], [0.45, 0]]]],
  r: [1.1, [[[0, 0], [0, 2]], [[0, 1.3], [0.55, 2], [1.1, 2]]]],
  e: [1.7, [[[0, 1.05], [1.7, 1.05], [1.7, 1.5], [1.25, 2], [0.45, 2], [0, 1.5], [0, 0.5], [0.45, 0], [1.3, 0], [1.7, 0.3]]]],
};
function storeLetters(text, cx, y, z, k, col, t = 0.5) {
  const gap = 1.15, width = [...text].reduce((w, ch) => w + (ch === " " ? 1.3 : STORE_LETTERS[ch][0] + gap), -gap) * k;
  let x = cx - width / 2;
  const out = [];
  for (const ch of text) {
    if (ch === " ") { x += 1.3 * k; continue; }
    const [w, strokes] = STORE_LETTERS[ch];
    for (const s of strokes) {
      const q = s.map(([a, b]) => [SX(x + a * k), y + b * k]);
      for (let i = 1; i < q.length; i++) {
        const [a, b] = [q[i - 1], q[i]], L = Math.hypot(b[0] - a[0], b[1] - a[1]), nx = -(b[1] - a[1]) / L * t / 2, ny = (b[0] - a[0]) / L * t / 2;
        out.push(plain(prism("Huruf papan nama", col, [[a[0] + nx, a[1] + ny], [a[0] - nx, a[1] - ny], [b[0] - nx, b[1] - ny], [b[0] + nx, b[1] + ny]], -z, -z + 0.25)));
      }
      for (const [a, b] of q) out.push(plain(cyl("Huruf papan nama (sambungan)", col, { axis: "z", base: [a, b, -z], len: 0.25, r0: t / 2, seg: 8 })));
    }
    x += (w + gap) * k;
  }
  return { prims: out, width };
}
function storeAvatar(x, z, top, bottom) {
  return [
    sBox("Kaki avatar", bottom, x - 1, 0, z - 0.5, x + 1, 2, z + 0.5), sBox("Badan avatar", top, x - 1, 2, z - 0.5, x + 1, 4, z + 0.5),
    sBox("Lengan avatar", C.P05, x - 1.9, 2.1, z - 0.4, x - 1.05, 4, z + 0.4), sBox("Lengan avatar", C.P05, x + 1.05, 2.1, z - 0.4, x + 1.9, 4, z + 0.4),
    sBox("Kepala avatar", C.P05, x - 0.6, 4, z - 0.6, x + 0.6, 5.2, z + 0.6), sBox("Rambut avatar", C.P07, x - 0.65, 4.7, z - 0.65, x + 0.65, 5.4, z + 0.65),
  ];
}
// ---------- denah
function storePlanSheet() {
  const N = "Music Store — denah lahan dan toko";
  titlePart(N, "Lahan 64 × 64 di ujung barat jalan utama (D25) · grid 4 stud (garis tebal tiap 16) · x = kiri → kanan dilihat dari jalan, z = kedalaman dari tepi jalan · angka di sisi = koordinat stud");
  const S = 15, ox = 78, oy = 60 + 12 * S, W1 = 64 * S + 78 + 70, H1 = oy + 64 * S + 54;
  const X = (x) => f1(ox + x * S), Y = (z) => f1(oy + z * S), L = (v) => f1(v * S);
  const R = (x, z, w, d, a) => `<rect x="${X(x)}" y="${Y(z)}" width="${L(w)}" height="${L(d)}" ${a}/>`;
  const ln = (a, b, c, d, at) => `<line x1="${X(a)}" y1="${Y(b)}" x2="${X(c)}" y2="${Y(d)}" ${at}/>`;
  const T = (x, z, t, size, a = "", anchor = "middle") => `<text x="${X(x)}" y="${Y(z)}" text-anchor="${anchor}" font-size="${size}" ${FONT} ${a}>${esc(t)}</text>`;
  const B = `font-weight="700" fill="${INK}"`, M = `fill="${MUTED}"`;
  let s = "";
  s += `<rect width="${W1}" height="${H1}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>DENAH (atas = jalan, bawah = belakang) · 1 stud = ${S} px</text>`;
  // jalan
  s += R(20, -12, 24, 12, `fill="${C.P02}"`) + R(20, -12, 4, 12, `fill="${C.P13}"`) + R(40, -12, 4, 12, `fill="${C.P13}"`);
  for (const z of [-11.4, -4.6]) s += R(31.7, z, 0.6, 3, `fill="${C.P15}"`);
  s += T(32, -6, "JALAN UTAMA · 24", 13, `font-weight="700" fill="${C.P15}"`);
  s += T(9, -5, "ke semua plot ↑", 12, M);
  // lahan
  s += R(0, 0, 64, 64, `fill="#ECE7DF"`) + R(26, 0, 12, 16, `fill="${C.P12}" fill-opacity="0.35"`);
  s += R(5, 18, 54, 41, `fill="#F6EFE1"`) + R(26, 16, 12, 2, `fill="#E3D3BC"`);
  for (const q of STORE_SEC) s += R(...q.zone, `fill="${C[q.acc]}" fill-opacity="0.2"`);
  for (let v = 0; v <= 64; v += 4) s += ln(v, 0, v, 64, `stroke="#000" stroke-opacity="${v % 16 ? 0.07 : 0.18}"`) + ln(0, v, 64, v, `stroke="#000" stroke-opacity="${v % 16 ? 0.07 : 0.18}"`);
  for (let v = 0; v <= 64; v += 8) s += T(v, 66, `${v}`, 11, M) + T(-0.8, v + 0.3, `${v}`, 11, M, "end");
  s += R(0, 0, 64, 64, `fill="none" stroke="${INK}" stroke-width="2" stroke-dasharray="8 5"`);
  // halaman
  s += R(...STORE.pad, `fill="${C.P00}" stroke="${C.P08}" stroke-width="4"`) + T(32, 5.2, "TELEPORT", 12, `font-weight="700" fill="${C.P15}"`) + T(32, 6.6, "8 × 8", 11, `fill="${C.P15}"`);
  s += `<path d="M ${X(31)} ${Y(8)} L ${X(33)} ${Y(8)} L ${X(32)} ${Y(9.3)} Z" fill="${C.P08}"/>`;
  s += T(12, 5, "HALAMAN DEPAN", 13, B) + T(12, 6.6, "64 × 16", 11, M);
  for (const a of [9, 47]) s += R(a, 11.6, 8, 2.4, `fill="${C.P11}" fill-opacity="0.55" stroke="${INK}" stroke-width="0.8"`) + T(a + 4, 13.2, "pot tanaman", 10, `fill="${INK}"`);
  for (const a of [16, 48]) s += `<circle cx="${X(a)}" cy="${Y(3)}" r="6" fill="${C.P08}" stroke="${INK}"/>`;
  s += T(49, 3.3, "lampu", 10, M, "start");
  // dinding
  s += R(4, 18, 1, 42, `fill="${INK}"`) + R(59, 18, 1, 42, `fill="${INK}"`) + R(5, 59, 54, 1, `fill="${INK}"`);
  for (const [a, b] of [[4, 8], [24, 26], [38, 40], [56, 60]]) s += R(a, 16, b - a, 2, `fill="${INK}"`);
  for (const a of [8, 40]) s += R(a, 16, 16, 2, `fill="#CDE6EC" stroke="${INK}" stroke-width="1.5"`) + T(a + 8, 17.3, "jendela pajang 16", 10.5, `fill="${INK}"`);
  s += T(28.8, 17.3, "PINTU 12", 12, B);
  // perabot
  for (const q of STORE_SEC) s += R(...q.f, `fill="${C[q.acc]}" fill-opacity="${q.walk ? 0.3 : 0.85}" stroke="${INK}" stroke-width="1.5" ${q.n === 7 ? 'stroke-dasharray="6 4"' : ""}`);
  for (const e of STORE_EXTRA) s += R(...e.f, `fill="${C[e.col]}" stroke="${INK}" stroke-width="1.5"`) + T(e.f[0] + e.f[2] / 2, e.f[1] + 1.8, e.name, 11, B);
  // rute contoh
  s += `<polyline points="${STORE_ROUTE.map(([x, z]) => `${X(x)},${Y(z)}`).join(" ")}" fill="none" stroke="#2563EB" stroke-width="2.5" stroke-dasharray="7 5" stroke-linejoin="round"/><path d="M ${X(32.4)} ${Y(11.4)} L ${X(33.6)} ${Y(11.4)} L ${X(33)} ${Y(10.3)} Z" fill="#2563EB"/>`;
  // titik barang + nama section
  for (const d of STORE_DOTS) s += `<circle cx="${X(d.x)}" cy="${Y(d.z)}" r="7" fill="${d.on ? "#FFFFFF" : "none"}" stroke="${d.on ? INK : "#FFFFFF"}" stroke-width="2" ${d.on ? "" : 'stroke-dasharray="3 2"'}/>`;
  const label = { 1: [13.6, 32, "start"], 2: [50.4, 24.4, "end"], 3: [32, 50.4, "middle"], 4: [50.4, 38, "end"], 5: [32, 42, "middle"], 6: [9, 57.6, "middle"], 7: [53.5, 57.6, "middle"] };
  for (const q of STORE_SEC) {
    const [lx, lz, an] = label[q.n], wd = q.name.length * 8 + 34, x = an === "start" ? ox + lx * S : an === "end" ? ox + lx * S - wd : ox + lx * S - wd / 2;
    s += `<rect x="${f1(x)}" y="${f1(oy + lz * S - 13)}" width="${f1(wd)}" height="26" rx="13" fill="#FFFFFF" stroke="${C[q.acc]}" stroke-width="3"/><circle cx="${f1(x + 14)}" cy="${f1(oy + lz * S)}" r="8" fill="${INK}"/><text x="${f1(x + 14)}" y="${f1(oy + lz * S + 4)}" text-anchor="middle" font-size="11" font-weight="700" fill="#FFFFFF" ${FONT}>${q.n}</text><text x="${f1(x + 27)}" y="${f1(oy + lz * S + 4.5)}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${esc(q.name)}</text>`;
  }
  // ukuran lorong
  const tag = (x, z, t) => `<rect x="${f1(ox + x * S - 11)}" y="${f1(oy + z * S - 9)}" width="22" height="18" rx="4" fill="#FFFFFF" stroke="${INK}" stroke-width="1"/><text x="${X(x)}" y="${f1(oy + z * S + 4)}" text-anchor="middle" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${t}</text>`;
  const gap = (a, z, b, t) => ln(a, z, b, z, `stroke="${INK}" stroke-width="1.2"`) + ln(a, z - 0.4, a, z + 0.4, `stroke="${INK}"`) + ln(b, z - 0.4, b, z + 0.4, `stroke="${INK}"`) + tag((a + b) / 2, z, t);
  s += gap(8, 23.5, 16, "8") + gap(48, 21.2, 56, "8") + gap(8, 36, 26, "18") + gap(38, 36, 56, "18");
  s += ln(22, 38, 22, 56, `stroke="${INK}" stroke-width="1.2"`) + tag(22, 46, "18");
  // ukuran luar
  s += dimV(ox + 64 * S + 20, oy, oy + 16 * S, "") + dimV(ox + 64 * S + 20, oy + 16 * S, oy + 60 * S, "") + dimV(ox + 64 * S + 20, oy + 60 * S, oy + 64 * S, "");
  s += T(66.6, 8.3, "16", 12, B, "middle") + T(66.6, 38.3, "44", 12, B, "middle") + T(66.6, 62.3, "4", 12, B, "middle");
  s += T(32, 62.3, "bangunan 56 × 44 (x 4–60, z 16–60) · sisa 4 stud di kiri, kanan, belakang", 11.5, `fill="${INK}"`);
  part(N, "Denah", 24, 96, W1, H1, s);

  // kolom kanan
  const x2 = 24 + W1 + 12, w2 = 1920 - 24 - x2;
  // 1. letak di server
  const mS = (w2 - 40) / 356, mh = 60 + 200 * mS + 78, mx = 20, my = 44, MX = (x) => f1(mx + x * mS), MY = (z) => f1(my + z * mS), mr = (x, z, w, d, a) => `<rect x="${MX(x)}" y="${MY(z)}" width="${f1(w * mS)}" height="${f1(d * mS)}" ${a}/>`;
  const mt = (x, z, t, size, a = "") => `<text x="${MX(x)}" y="${MY(z)}" text-anchor="middle" font-size="${size}" ${FONT} ${a}>${esc(t)}</text>`;
  let m = `<rect width="${w2}" height="${f1(mh)}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>LETAK DI SERVER (ujung barat, koordinat D25)</text>`;
  m += mr(0, 0, 356, 200, `fill="#F6F2EC"`) + mr(64, 88, 292, 24, `fill="${C.P02}"`);
  m += mr(0, 40, 64, 120, `fill="none" stroke="${MUTED}" stroke-dasharray="4 3"`) + mt(32, 56, "sisa plaza", 10, M) + mt(32, 149, "sisa plaza", 10, M);
  m += mr(10, 44, 44, 6, `fill="${C.P14}"`) + mt(32, 36, "leaderboard", 10, M);
  m += mr(72, 0, 260, 88, `fill="#EDE6DA" stroke="${INK}"`) + mt(202, 46, "PLOT 1", 13, B) + mr(72, 112, 260, 88, `fill="#EDE6DA" stroke="${INK}"`) + mt(202, 160, "PLOT 4", 13, B);
  m += mr(0, 68, 64, 64, `fill="${C.P12}" fill-opacity="0.18" stroke="${INK}" stroke-width="2"`) + mr(4, 72, 44, 56, `fill="${C.P12}"`) + mr(46, 94, 2, 12, `fill="${C.P15}"`) + mr(54, 96, 8, 8, `fill="${C.P00}" stroke="${C.P08}" stroke-width="2"`);
  m += `<text x="${MX(26)}" y="${MY(101)}" text-anchor="middle" font-size="12" font-weight="700" fill="#FFFFFF" ${FONT}>MUSIC STORE</text>`;
  m += mr(46, 114, 16, 6, `fill="none" stroke="#C0392B" stroke-width="2" stroke-dasharray="4 2"`) + mr(46, 136, 16, 6, `fill="${C.P08}" stroke="${INK}"`);
  m += `<polyline points="${MX(198)},${MY(110)} ${MX(198)},${MY(100)} ${MX(64)},${MY(100)}" fill="none" stroke="#2563EB" stroke-width="2.5" stroke-dasharray="7 5"/>`;
  const walk = [0, 1, 2].map((i) => xPlotX(i) + 126 - (STORE_D25.x + 64 - 6) + 12);
  m += `<text x="14" y="${f1(my + 200 * mS + 24)}" font-size="12" fill="${INK}" ${FONT}>${esc(`Jalan kaki gerbang plot → titik teleport: plot 1 dan 4 ±${(walk[0] / WALK).toFixed(0)} dtk, plot 2 dan 5 ±${(walk[1] / WALK).toFixed(0)} dtk, plot 3 dan 6 ±${(walk[2] / WALK).toFixed(0)} dtk.`)}</text>`;
  m += `<text x="14" y="${f1(my + 200 * mS + 43)}" font-size="12" fill="#C0392B" ${FONT}>Kotak merah: letak lama halte klien barat (D25). Kotak Amber: letak baru, di sisa plaza.</text>`;
  m += `<text x="14" y="${f1(my + 200 * mS + 62)}" font-size="12" fill="${MUTED}" ${FONT}>Leaderboard dan plot tidak tersentuh. Badan jalan berhenti di tepi lahan (x 64).</text>`;
  part(N, "Letak di server", x2, 96, w2, Math.round(mh), m);
  // 2. tabel section
  const y3 = 96 + Math.round(mh) + 12, th = 62 + STORE_SEC.length * 40 + 2 * 24 + 6;
  let t = `<rect width="${w2}" height="${th}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>SECTION (stud)</text>`;
  const cx = [14, 190, 300, 400];
  ["Section", "Zona x × z", "Posisi x, z", "Isi"].forEach((h, i) => (t += `<text x="${cx[i]}" y="46" font-size="11" font-weight="700" fill="${MUTED}" ${FONT}>${h}</text>`));
  STORE_SEC.forEach((q, i) => {
    const y = 68 + i * 40, [zx, zz, zw, zd] = q.zone;
    t += `<rect x="14" y="${y - 12}" width="16" height="16" rx="3" fill="${C[q.acc]}" stroke="${INK}" stroke-width="0.6"/><text x="38" y="${y + 1}" font-size="12.5" font-weight="700" fill="${INK}" ${FONT}>${q.n} · ${esc(q.name)}</text><text x="${cx[1]}" y="${y + 1}" font-size="12" fill="${INK}" ${FONT}>${zw} × ${zd}</text><text x="${cx[2]}" y="${y + 1}" font-size="12" fill="${INK}" ${FONT}>${zx}, ${zz}</text>`;
    t += `<text x="${cx[3]}" y="${y - 5}" font-size="12" fill="${INK}" ${FONT}>${esc(q.now.join(", ") || "—")}</text>` + (q.soon.length ? `<text x="${cx[3]}" y="${y + 11}" font-size="11.5" fill="${MUTED}" ${FONT}>${esc(`Coming soon: ${q.soon.join(", ")}`)}</text>` : "");
  });
  STORE_EXTRA.forEach((e, i) => { const y = 68 + STORE_SEC.length * 40 + i * 24; t += `<text x="38" y="${y}" font-size="12" fill="${INK}" ${FONT}>${esc(e.name)}</text><text x="${cx[1]}" y="${y}" font-size="12" fill="${INK}" ${FONT}>${e.f[2]} × ${e.f[3]}</text><text x="${cx[2]}" y="${y}" font-size="12" fill="${INK}" ${FONT}>${e.f[0]}, ${e.f[1]}</text>`; });
  part(N, "Tabel section", x2, y3, w2, th, t);
  // 3. cek
  const ai = storeAisles(), y4 = y3 + th + 12, h4 = 96 + H1 - y4, rl = plen(STORE_ROUTE);
  const passable = ai.filter((q) => !((q.a === "Mixers & Amps" || q.b === "Mixers & Amps") && q.gap === 0));
  let k = `<rect width="${w2}" height="${h4}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>CEK</text>`;
  [
    `Lorong tersempit ${passable[0].gap.toFixed(0)} stud (${passable[0].a} ↔ ${passable[0].b}); minimal 8 ✓`,
    "Lorong utama 18 stud: ruang kamera orang ketiga dan 6 pemain.",
    "Pintu 12 (minimal 10) ✓ · halaman 16 (minimal 12) ✓",
    `Garis biru: contoh keliling semua section, ±${rl.toFixed(0)} stud ≈ ${(rl / WALK).toFixed(0)} dtk.`,
    "Perabot tengah (Cables & Power) tinggi 3: section belakang terlihat dari pintu.",
    "Lingkaran penuh = dijual sekarang, putus-putus = Coming soon.",
    "DIPUTUSKAN PEMILIK (24 Des 2026)",
    "1. Halte klien barat pindah ke sisa plaza selatan toko (nilai awal 46, 136).",
    "2. Toko kecil 12 × 12 di lobi plot (D25, D35) dihapus.",
  ].forEach((l, i) => { const h = l.startsWith("DIPUTUSKAN"), y = 48 + i * 20 + (i >= 6 ? 14 : 0) + (i > 6 ? 4 : 0); k += `<text x="14" y="${y}" font-size="${h ? 13 : 12}" font-weight="${h ? 700 : 400}" fill="${INK}" ${FONT}>${esc(l)}</text>`; });
  part(N, "Cek", x2, y4, w2, h4, k);
  console.log(`  [store] lorong: ${ai.slice(0, 4).map((q) => `${q.a}/${q.b}=${q.gap.toFixed(1)}`).join(", ")}; h4=${h4}`);
  for (const q of STORE_SEC) { const near = PORT_REF.slice(0, 5).map(([n, v]) => [n, deltaE(C[q.acc], v)]).sort((a, b) => a[1] - b[1])[0]; console.log(`  [store] aksen ${q.name} ${q.acc} ΔE port terdekat ${near[0]}=${near[1].toFixed(0)}`); }
  return { N, H: 96 + H1 + 24 };
}

// ---------------------------------------------------------------- Music Store: penggambar adegan (perspektif + ortografik, siang/malam)
const f2 = (v) => (Math.round(v * 10) / 10).toString();
const vCache = new WeakMap();
const vertsOf = (p) => { let v = vCache.get(p); if (!v) vCache.set(p, (v = p.faces.flatMap((f) => f.pts))); return v; };
// kamera perspektif: eye/target dalam koordinat dunia [x, y, z]; fov vertikal
function perspCam(eye, target, fov, w, h) {
  const f = norm(sub(target, eye)), r = norm(cross(f, [0, 1, 0])), u = cross(r, f), F = h / 2 / Math.tan(rad(fov) / 2);
  return { eye, w, h, side: (n, d0) => dot(n, eye) - d0, depth: (c) => -Math.hypot(...sub(c, eye)),
    z: (p) => dot(sub(p, eye), f), at: (p) => { const d = sub(p, eye), z = dot(d, f); return [w / 2 + (F * dot(d, r)) / z, h / 2 - (F * dot(d, u)) / z]; }, scale: (p) => F / dot(sub(p, eye), f) };
}
function orthoCam(view, prims, w, h, { pad = 24, top = 34, bottom = 16 } = {}) {
  const c = camera(view), b = bounds(prims, c), S = Math.min((w - 2 * pad) / (b.x1 - b.x0), (h - top - bottom) / (b.y1 - b.y0));
  const ox = w / 2 - ((b.x0 + b.x1) / 2) * S, oy = top + (h - top - bottom) / 2 - ((b.y0 + b.y1) / 2) * S;
  return { w, h, side: (n) => dot(n, c.t), depth: (q) => dot(q, c.t), z: () => 1, at: (p) => { const [x, y] = project(c, p); return [ox + x * S, oy + y * S]; }, scale: () => S };
}
function sepSide(A, B, side) {
  let pos = false, neg = false;
  const test = (P, Q, sign) => {
    const qv = vertsOf(Q);
    for (const f of P.sepFaces ?? P.faces) {
      const d0 = dot(f.n, f.pts[0]), e = side(f.n, d0);
      if (Math.abs(e) < 1e-6) continue;
      let out = true;
      for (const v of qv) if (dot(f.n, v) - d0 < -1e-6) { out = false; break; }
      if (out) { if (e > 0 === sign > 0) pos = true; else neg = true; if (pos && neg) return; }
    }
  };
  test(A, B, 1);
  if (!(pos && neg)) test(B, A, -1);
  return pos === neg ? 0 : pos ? 1 : -1;
}
const mixHex = (a, b, t) => { const p = hexToRgb(a), q = hexToRgb(b); return "#" + p.map((v, i) => Math.round(v + (q[i] - v) * t).toString(16).padStart(2, "0")).join(""); };
const NEAR = 0.4;
function clipPoly(pts, cam) {
  const out = [];
  for (let i = 0; i < pts.length; i++) {
    const a = pts[i], b = pts[(i + 1) % pts.length], za = cam.z(a), zb = cam.z(b);
    if (za >= NEAR) out.push(a);
    if (za >= NEAR !== zb >= NEAR) out.push(add(a, mul(sub(b, a), (NEAR - za) / (zb - za))));
  }
  return out;
}
// night: lampu luar redup; prim.lit = kena lampu toko; prim.dayColor/nightColor lewat glow
function renderScene(prims, cam, { night = false, line = 0.9 } = {}) {
  const ordered = orderPrims(prims, null, (A, B) => sepSide(A, B, cam.side), prims.map((p) => cam.depth(p.c)));
  let s = "";
  const inView = (q) => { const xs = q.map((p) => p[0]), ys = q.map((p) => p[1]); return Math.max(...xs) >= 0 && Math.min(...xs) <= cam.w && Math.max(...ys) >= 0 && Math.min(...ys) <= cam.h; };
  for (const p of ordered) {
    let halo = "";
    const faces = p.faces.map((f) => ({ f, e: cam.side(f.n, dot(f.n, f.pts[0])), d: cam.depth(avg(f.pts)) })).filter((q) => q.e > 1e-6).sort((a, b) => a.d - b.d);
    for (const { f } of faces) {
      const cl = clipPoly(f.pts, cam);
      if (cl.length < 3) continue;
      const q = cl.map(cam.at);
      if (!inView(q)) continue;
      const k = 0.66 + 0.34 * Math.max(0, dot(f.n, LIGHT)), pts = q.map(([x, y]) => `${f2(x)},${f2(y)}`).join(" ");
      let fill = p.color;
      if (!p.glow) fill = !night ? shadeHex(p.color, k) : p.lit ? shadeHex(mixHex(p.color, "#FFD9A0", 0.1), k * 0.94) : mixHex(shadeHex(p.color, k * 0.62), "#1B1A2E", 0.42);
      s += `<polygon points="${pts}" fill="${fill}"${p.alpha ? ` fill-opacity="${p.alpha}" stroke="none"` : p.noLine || p.glow ? ` stroke="${fill}"` : ""}/>`;
      if (p.glow && night) halo += `<polygon points="${pts}" fill="none" stroke="${p.color}"/>`;
    }
    if (halo) s += `<g stroke-width="${f2(Math.min(14, 0.5 * cam.scale(p.c)))}" stroke-opacity="0.3">${halo}</g>`;
    for (const d of p.decal ?? []) {
      if (cam.side(d.n, dot(d.n, d.lines[0][0])) <= 1e-6) continue;
      for (const l of d.lines) {
        let run = [], w = 0;
        const flush = () => { if (run.length > 1 && inView(run)) s += `<polyline points="${run.map(([x, y]) => `${f2(x)},${f2(y)}`).join(" ")}" fill="none" stroke="${night && !p.lit && !p.glow ? mixHex(d.color, "#1B1A2E", 0.5) : d.color}" stroke-width="${f2(Math.max(0.6, w))}"${d.op ? ` stroke-opacity="${d.op}"` : ""} stroke-linecap="round"/>`; run = []; };
        for (let i = 0; i < l.length; i++) {
          if (cam.z(l[i]) < NEAR) { if (run.length && i) { const a = l[i - 1], b = l[i]; run.push(cam.at(add(a, mul(sub(b, a), (NEAR * 1.01 - cam.z(a)) / (cam.z(b) - cam.z(a)))))); } flush(); continue; }
          if (!run.length && i && cam.z(l[i - 1]) < NEAR) { const a = l[i - 1], b = l[i]; run.push(cam.at(add(a, mul(sub(b, a), (NEAR * 1.01 - cam.z(a)) / (cam.z(b) - cam.z(a)))))); }
          run.push(cam.at(l[i])); w = Math.max(w, Math.min(40, d.w * cam.scale(l[i])));
        }
        flush();
      }
    }
  }
  return `<g stroke="${INK}" stroke-width="${line}" stroke-linejoin="round">${s}</g>`;
}
// putar terhadap sumbu Y (derajat; 90 = muka +Z menjadi +X) lalu geser; decal ikut
function placeP(prims, [ox, oy, oz], deg = 0) {
  const c = Math.cos(rad(deg)), s = Math.sin(rad(deg)), rv = (v) => [v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c], tr = (v) => { const q = rv(v); return [q[0] + ox, q[1] + oy, q[2] + oz]; };
  return prims.map((p) => {
    const faces = p.faces.map((f) => ({ n: rv(f.n), pts: f.pts.map(tr) }));
    return { ...p, c: tr(p.c), faces, sepFaces: p.sepFaces ? p.sepFaces.map((sf) => faces[p.faces.indexOf(sf)]) : undefined, decal: p.decal?.map((d) => ({ ...d, n: rv(d.n), lines: d.lines.map((l) => l.map(tr)) })) };
  });
}
const lit = (prims) => prims.map((p) => ({ ...p, lit: true }));
const triCount = (prims) => prims.reduce((a, p) => a + p.faces.reduce((b, f) => b + f.pts.length - 2, 0), 0);

// ---------- huruf garis (untuk papan section) dan ikon 24 × 24 (dipakai papan dan UI)
const o_ = [[0.45, 0], [0, 0.5], [0, 1.5], [0.45, 2], [1.25, 2], [1.7, 1.5], [1.7, 0.5], [1.25, 0], [0.45, 0]];
const GLYPH = { ...STORE_LETTERS,
  G: [2.3, [[[2.2, 2.4], [1.7, 3], [0.6, 3], [0, 2.4], [0, 0.6], [0.6, 0], [1.7, 0], [2.3, 0.6], [2.3, 1.4], [1.3, 1.4]]]],
  A: [2.4, [[[0, 0], [1.2, 3], [2.4, 0]], [[0.45, 1], [1.95, 1]]]],
  C: [2.2, [[[2.2, 2.4], [1.6, 3], [0.6, 3], [0, 2.4], [0, 0.6], [0.6, 0], [1.6, 0], [2.2, 0.6]]]],
  D: [2.2, [[[0, 0], [0, 3], [1.3, 3], [2.2, 2.2], [2.2, 0.8], [1.3, 0], [0, 0]]]],
  P: [2, [[[0, 0], [0, 3], [1.4, 3], [2, 2.5], [2, 1.8], [1.4, 1.3], [0, 1.3]]]],
  "&": [2.2, [[[2.2, 0], [0.4, 2], [0.4, 2.6], [0.8, 3], [1.2, 3], [1.5, 2.6], [1.4, 2.1], [0.2, 1.1], [0, 0.6], [0.5, 0], [1.2, 0], [2.1, 1.1]]]],
  a: [1.6, [[[1.6, 0], [1.6, 1.5], [1.2, 2], [0.4, 2], [0.1, 1.7]], [[1.6, 1.1], [0.5, 1.1], [0, 0.7], [0, 0.4], [0.4, 0], [1.1, 0], [1.6, 0.4]]]],
  b: [1.7, [[[0, 3], [0, 0]], o_]], d: [1.7, [[[1.7, 3], [1.7, 0]], o_]], p: [1.7, [[[0, 2], [0, -0.9]], o_]], g: [1.7, [o_, [[1.7, 2], [1.7, -0.4], [1.2, -0.9], [0.3, -0.9]]]],
  h: [1.6, [[[0, 3], [0, 0]], [[0, 1.4], [0.6, 2], [1.2, 2], [1.6, 1.5], [1.6, 0]]]], n: [1.6, [[[0, 2], [0, 0]], [[0, 1.4], [0.6, 2], [1.2, 2], [1.6, 1.5], [1.6, 0]]]],
  m: [2.6, [[[0, 2], [0, 0]], [[0, 1.4], [0.5, 2], [0.9, 2], [1.3, 1.5], [1.3, 0]], [[1.3, 1.5], [1.8, 2], [2.2, 2], [2.6, 1.5], [2.6, 0]]]],
  k: [1.5, [[[0, 3], [0, 0]], [[1.4, 2], [0, 0.8]], [[0.5, 1.2], [1.5, 0]]]], l: [0, [[[0, 3], [0, 0]]]], w: [2.4, [[[0, 2], [0.6, 0], [1.2, 1.6], [1.8, 0], [2.4, 2]]]], x: [1.6, [[[0, 0], [1.6, 2]], [[0, 2], [1.6, 0]]]],
};
const strokeWidth = (t) => [...t].reduce((w, ch) => w + (ch === " " ? 1.3 : GLYPH[ch][0] + 1), -1);
function strokeText(t, cx, y, z, k) {
  let x = cx - (strokeWidth(t) * k) / 2;
  const out = [];
  for (const ch of t) { if (ch === " ") { x += 1.3 * k; continue; } for (const l of GLYPH[ch][1]) out.push(l.map(([a, b]) => [x + a * k, y + b * k, z])); x += (GLYPH[ch][0] + 1) * k; }
  return out;
}
const oct = (cx, cy, r, n = 12) => Array.from({ length: n + 1 }, (_, i) => [cx + r * Math.cos((i / n) * 2 * Math.PI), cy + r * Math.sin((i / n) * 2 * Math.PI)]);
const ICO = {
  guitar: [[[18, 3], [21, 6]], [[19.5, 4.5], [13.5, 10.5]], [[13.5, 10.5], [11.5, 9], [9.5, 9.5], [8.5, 11.5], [6, 12], [3.2, 14.5], [3.2, 18.5], [5.5, 20.8], [9.5, 20.8], [12, 18], [12.5, 15.5], [14.5, 14.5], [15, 12.5], [13.5, 10.5]], oct(8.2, 15.8, 1.6, 8)],
  mic: [[[9, 6], [9.8, 3.6], [12, 2.5], [14.2, 3.6], [15, 6], [15, 11], [14.2, 13.4], [12, 14.5], [9.8, 13.4], [9, 11], [9, 6]], [[5, 11], [6, 15], [9, 17.6], [12, 18.2], [15, 17.6], [18, 15], [19, 11]], [[12, 18.2], [12, 22]], [[8, 22], [16, 22]]],
  mixer: [[[5, 3], [5, 21]], [[12, 3], [12, 21]], [[19, 3], [19, 21]], [[2.5, 8], [7.5, 8]], [[9.5, 15.5], [14.5, 15.5]], [[16.5, 10], [21.5, 10]]],
  speaker: [[[5, 2.5], [19, 2.5], [19, 21.5], [5, 21.5], [5, 2.5]], oct(12, 15, 3.8), oct(12, 7, 1.4, 8)],
  cable: [[[9, 2.5], [9, 8]], [[15, 2.5], [15, 8]], [[6, 8], [18, 8], [18, 11.5], [15.5, 15.5], [8.5, 15.5], [6, 11.5], [6, 8]], [[12, 15.5], [12, 22]]],
  lamp: [[[8.5, 3], [15.5, 3], [19, 11], [5, 11], [8.5, 3]], [[12, 11], [12, 21.5]], [[8, 21.5], [16, 21.5]]],
  clock: [oct(12, 12, 9.2, 16), [[12, 6.5], [12, 12], [15.8, 14.2]]],
  lock: [[[5, 11], [19, 11], [19, 21.5], [5, 21.5], [5, 11]], [[7.5, 11], [7.5, 7], [9, 3.9], [12, 2.6], [15, 3.9], [16.5, 7], [16.5, 11]]],
  check: [[[20, 6], [9, 17], [4, 12]]], close: [[[6, 6], [18, 18]], [[18, 6], [6, 18]]],
  spin: [[[20.5, 9], [17.5, 5], [12, 3.2], [6.5, 5], [3.4, 9.6], [3.2, 13]], [[20.8, 3.8], [20.5, 9], [15.4, 8.6]], [[3.5, 15], [6.5, 19], [12, 20.8], [17.5, 19], [20.6, 14.4]]],
  alert: [oct(12, 12, 9.2, 16), [[12, 7], [12, 13]], [[12, 16.6], [12, 16.8]]],
  amp: [[[2.5, 5], [21.5, 5], [21.5, 20.5], [2.5, 20.5], [2.5, 5]], [[2.5, 9.5], [21.5, 9.5]], [[8, 5], [9, 2.8], [15, 2.8], [16, 5]], [[6, 13], [18, 13]], [[6, 16.8], [18, 16.8]], [[6, 7.2], [6.2, 7.2]], [[10, 7.2], [10.2, 7.2]], [[14, 7.2], [14.2, 7.2]]],
  store: [[[3, 9], [5, 3], [19, 3], [21, 9], [3, 9]], [[4.5, 9], [4.5, 21], [19.5, 21], [19.5, 9]], [[9.5, 21], [9.5, 14], [14.5, 14], [14.5, 21]]],
  home: [[[3, 11.5], [12, 3], [21, 11.5]], [[5.5, 9.5], [5.5, 21], [18.5, 21], [18.5, 9.5]], [[10, 21], [10, 14.5], [14, 14.5], [14, 21]]],
};
const SEC_ICON = { 1: "guitar", 2: "mic", 3: "mixer", 4: "speaker", 5: "cable", 6: "lamp", 7: "clock" };
// papan section: papan krem, blok aksen berisi ikon, teks. Muka +Z, asal = tengah papan.
const SIGN_AT = { // k = ukuran huruf; at = pusat papan [x, y, z]; deg = putar
  1: { k: 0.42, at: [5.2, 10.4, 37.5], deg: 90 }, 2: { k: 0.33, at: [58.8, 9, 25.3], deg: -90 }, 3: { k: 0.4, at: [32, 9, 58.8], deg: 0 }, 4: { k: 0.33, at: [58.8, 9, 37.8], deg: -90 },
  5: { k: 0.235, at: [32, 1.2, 34.05], deg: 0 }, 6: { k: 0.4, at: [10.5, 9, 58.8], deg: 0 }, 7: { k: 0.36, at: [51.6, 9, 58.8], deg: 0 },
};
function sectionSign(q, k = SIGN_AT[q.n].k) {
  const H = 1.9, tw = strokeWidth(q.name) * k, W = Math.ceil((tw + 2.2 + 1.4) * 2) / 2, x0 = -W / 2, ic = 1.3, z = 0.2;
  const icon = ICO[SEC_ICON[q.n]].map((l) => l.map(([a, b]) => [x0 + 1.05 - ic / 2 + (a / 24) * ic, ic / 2 - (b / 24) * ic, z + 0.02]));
  return { W, prims: [
    box("Bingkai papan section", C.P00, [x0 - 0.15, -H / 2 - 0.15, -0.15], [W / 2 + 0.15, H / 2 + 0.15, 0]),
    { ...box("Muka papan section", C.P04, [x0 + 2.1, -H / 2, 0], [W / 2, H / 2, z]), decal: [{ n: [0, 0, 1], color: C.P00, w: 0.16, lines: strokeText(q.name, x0 + 2.1 + (W - 2.1) / 2, -0.6 * (k / 0.42), z + 0.02, k) }] },
    { ...box("Blok ikon section", C[q.acc], [x0, -H / 2, 0], [x0 + 2.1, H / 2, z]), decal: [{ n: [0, 0, 1], color: q.acc === "P05" || q.acc === "P13" ? C.P00 : C.P15, w: 0.12, lines: icon }] },
  ] };
}

// ---------- barang yang dipajang (model T2 yang sudah ada)
const coil = (tie) => [
  ...Array.from({ length: 10 }, (_, i) => { const a = (i / 10) * 2 * Math.PI, b = ((i + 1) / 10) * 2 * Math.PI, r = 0.62; return plain(beam("Gulungan kabel", C.P01, [r * Math.cos(a), 0.12, r * Math.sin(a)], [r * Math.cos(b), 0.12, r * Math.sin(b)], 0.2)); }),
  box("Pengikat kabel", tie, [-0.14, 0.02, 0.48], [0.14, 0.26, 0.78]),
];
const premiumCable = (plug) => [...coil(C.P08), ...translate(plug, [0, 0, 0])];
const flightCase = () => [
  box("Rangka koper", C.P03, [-1.3, 0, -0.8], [1.3, 0.16, 0.8]), box("Koper", C.P00, [-1.25, 0.16, -0.75], [1.25, 1.1, 0.75]), box("Rangka koper", C.P03, [-1.3, 1.1, -0.8], [1.3, 1.24, 0.8]), box("Tutup koper", C.P00, [-1.25, 1.24, -0.75], [1.25, 1.75, 0.75]), box("Rangka koper", C.P03, [-1.3, 1.75, -0.8], [1.3, 1.9, 0.8]),
  box("Kunci koper", C.P08, [-0.8, 0.95, 0.8], [-0.5, 1.4, 0.9]), box("Kunci koper", C.P08, [0.5, 0.95, 0.8], [0.8, 1.4, 0.9]),
];
const storeDrumShape = (c) => [cyl("Bass drum", c, { axis: "z", base: [0, 1.3, -0.7], len: 1.4, r0: 1.25, seg: 12 }), cyl("Tom", c, { base: [-0.8, 2.7, -0.2], len: 0.8, r0: 0.6, seg: 10 }), cyl("Tom", c, { base: [0.8, 2.7, -0.2], len: 0.8, r0: 0.6, seg: 10 }), cyl("Snare", c, { base: [-1.9, 1.3, 0.3], len: 0.6, r0: 0.7, seg: 10 }), cyl("Floor tom", c, { base: [2, 0.3, 0.1], len: 1.6, r0: 0.8, seg: 10 }),
  cyl("Tiang simbal", c, { base: [-2.3, 0, -0.8], len: 4, r0: 0.07, seg: 5 }), cyl("Simbal", c, { base: [-2.3, 4, -0.8], len: 0.1, r0: 1, seg: 12 }), cyl("Tiang simbal", c, { base: [2.4, 0, -1.1], len: 4.3, r0: 0.07, seg: 5 }), cyl("Simbal", c, { base: [2.4, 4.3, -1.1], len: 0.1, r0: 1, seg: 12 })];
const keysRig = (c) => [beam("Kaki keyboard", c, [-1.4, 0, 0], [1.4, 2.5, 0], 0.16), beam("Kaki keyboard", c, [1.4, 0, 0.18], [-1.4, 2.5, 0.18], 0.16), box("Keyboard", c, [-2.2, 2.55, -0.6], [2.2, 2.95, 0.7])];
const ITEMS = [
  { id: "guitar_acoustic", sec: 1, name: "Acoustic Guitar", use: "Plugs straight into a mixer. No amp needed.", price: 100, rep: 0, mesh: "SM_Guitar_Acoustic", m: () => acousticTier(2) },
  { id: "guitar_basic", sec: 1, name: "Electric Guitar", use: "Plays through a guitar amp.", price: 150, rep: 8, mesh: "SM_Guitar_SStyle", m: () => guitarTier("SStyle", 2) },
  { id: "bass", sec: 1, name: "Bass", soon: true }, { id: "mic_dynamic", sec: 2, name: "Dynamic Mic", use: "Sends a voice to your mixer.", price: 50, rep: 0, mesh: "SM_Mic_Dynamic", m: () => micTier(2) },
  { id: "mic_condenser", sec: 2, name: "Condenser Mic", soon: true }, { id: "mixer_2ch", sec: 3, name: "2-Channel Mixer", use: "Mixes 2 sources into one speaker feed.", price: 80, rep: 0, mesh: "SM_Mixer_2ch", m: () => mixer2Tier(2) },
  { id: "mixer_4ch", sec: 3, name: "4-Channel Mixer", use: "Mixes up to 4 sources at once.", price: 400, rep: 8, mesh: "SM_Mixer_4ch", m: () => mixerTier(2) },
  { id: "amp_basic", sec: 3, name: "Guitar Amp", use: "Brings an electric guitar to your mixer.", price: 120, rep: 8, mesh: "SM_Amp_Basic", m: () => ampTier(2) },
  { id: "mixer_8ch", sec: 3, name: "8-Channel Mixer", soon: true }, { id: "speaker_small", sec: 4, name: "Small Active Speaker", use: "Plays your mix in the room.", price: 90, rep: 0, mesh: "SM_Speaker_Small", m: () => speakerTier(2) },
  { id: "monitor", sec: 4, name: "Studio Monitor", soon: true }, { id: "power_strip_4", sec: 5, name: "Power Strip", use: "Powers up to 4 devices.", price: 40, rep: 0, mesh: "SM_PowerStrip_4", m: () => powerTier(2) },
  { id: "xlr_premium", sec: 5, name: "Premium XLR Cable", use: "Less noise on every mic cable. Buy once.", price: 80, rep: 3, once: true, mesh: "SM_Plug_XLR", m: () => premiumCable(plugXLR()) },
  { id: "ts_premium", sec: 5, name: "Premium Instrument Cable", use: "Less noise on every guitar cable. Buy once.", price: 70, rep: 3, once: true, mesh: "SM_Plug_TS", m: () => premiumCable(plugJack("TS_QUARTER", [0.05])) },
  { id: "poster_band", sec: 6, name: "Band Poster", use: "Adds 1 comfort to a studio.", price: 30, rep: 0, mesh: "SM_Decor_Poster", m: posterDecor },
  { id: "rug_round", sec: 6, name: "Round Rug", use: "Adds 2 comfort to a studio.", price: 60, rep: 2, mesh: "SM_Decor_Rug", m: rugDecor },
  { id: "lamp_floor", sec: 6, name: "Floor Lamp", use: "Adds 1 comfort to a studio.", price: 45, rep: 2, mesh: "SM_Decor_FloorLamp", m: lampDecor },
  { id: "drums", sec: 7, name: "Drums", soon: true, m: () => storeDrumShape(C.P01) }, { id: "keys", sec: 7, name: "Keys", soon: true, m: () => keysRig(C.P01) },
];
const itemOf = (id) => ITEMS.find((q) => q.id === id);
const itemModel = (q) => (q.m ?? flightCase)();

// ---------- perabot (asal: tengah bawah, muka +Z). dims = lebar × tinggi × dalam
const slat = (w, y0, y1, z, col, frame) => [box("Bingkai panel", frame, [-w / 2, y0, z - 0.3], [w / 2, y1, z]), { ...box("Panel pajang", col, [-w / 2 + 0.3, y0 + 0.3, z], [w / 2 - 0.3, y1 - 0.3, z + 0.12]), decal: [{ n: [0, 0, 1], color: "#000000", op: 0.28, w: 0.06, lines: Array.from({ length: Math.floor(y1 - y0 - 1) }, (_, i) => [[-w / 2 + 0.3, y0 + 1 + i, z + 0.13], [w / 2 - 0.3, y0 + 1 + i, z + 0.13]]) }] }];
const plinth = (w, h, d, z = 0) => [box("Alas", C.P00, [-w / 2, 0, z - d / 2], [w / 2, h - 0.15, z + d / 2]), box("Lis alas", C.P08, [-w / 2 - 0.05, h - 0.15, z - d / 2 - 0.05], [w / 2 + 0.05, h, z + d / 2 + 0.05])];
const FURN = [
  { mesh: "SM_Store_GuitarBay", name: "Gantungan gitar", dims: [8, 9, 3], n: 3, tris: 300, use: "panel slat 8 × 9, 2 gantungan, alas untuk gitar utama",
    build: () => [...slat(8, 0, 9, -1.2, C.P01, C.P06), ...[-2.6, 2.6].map((x) => box("Gantungan", C.P03, [x - 0.25, 6.5, -1.08], [x + 0.25, 6.7, -0.55])), ...plinth(3.4, 1, 2.2, 0.35)], hero: [0, 1, 0.35], stock: [[-2.6, 4, -0.75], [2.6, 4, -0.75]] },
  { mesh: "SM_Store_MicCounter", name: "Dudukan mic", dims: [6, 7, 3], n: 2, tris: 260, use: "meja 3, tiang pendek, panel aksen di belakang",
    build: () => [...slat(5.6, 3.6, 7, -1.2, C.P11, C.P00), box("Badan meja", C.P00, [-2.7, 0, -1.4], [2.7, 2.7, 1.2]), box("Papan meja", C.P06, [-3, 2.7, -1.5], [3, 3, 1.5]), cyl("Alas mic", C.P03, { base: [0, 3, 0.2], len: 0.12, r0: 0.55, seg: 10 }), cyl("Tiang mic", C.P02, { base: [0, 3.12, 0.2], len: 0.6, r0: 0.09, seg: 6 })], hero: [0, 3.72, 0.2], soonHero: [0, 3, 0.2], stock: [] },
  { mesh: "SM_Store_MixerTable", name: "Meja mixer dan amp", dims: [8, 7, 3], n: 4, tris: 220, use: "meja 2,8, panel aksen di belakang; amp di meja yang sama",
    build: () => [...slat(7.6, 3.4, 7, -1.2, C.P14, C.P00), box("Badan meja", C.P00, [-3.4, 0, -1.4], [3.4, 2.5, 1.2]), { ...box("Kisi depan meja", C.P07, [-3, 0.4, 1.2], [3, 2.1, 1.3]) }, box("Papan meja", C.P06, [-3.9, 2.5, -1.5], [3.9, 2.8, 1.5])], hero: [0, 2.8, 0.1], stock: [] },
  { mesh: "SM_Store_SpeakerRack", name: "Rak speaker", dims: [6, 6, 3], n: 2, tris: 260, use: "3 papan: stok di bawah, barang utama setinggi mata",
    build: () => [box("Sisi rak", C.P00, [-3, 0, -1.4], [-2.7, 6, 1.4]), box("Sisi rak", C.P00, [2.7, 0, -1.4], [3, 6, 1.4]), box("Punggung rak", C.P05, [-2.7, 0.3, -1.4], [2.7, 6, -1.2]), box("Papan rak", C.P06, [-2.7, 0, -1.4], [2.7, 0.3, 1.4]), box("Papan rak", C.P06, [-2.7, 2.7, -1.2], [2.7, 3, 1.4]), box("Papan rak", C.P06, [-2.7, 5.75, -1.2], [2.7, 6, 1.4])], hero: [0, 3, 0.1], stock: [[-1.3, 0.3, 0.1], [1.3, 0.3, 0.1]] },
  { mesh: "SM_Store_CableIsland", name: "Panel kabel (meja tengah)", dims: [12, 2.7, 4], n: 1, tris: 260, use: "3 titik pajang; papan section menempel di muka depan, jadi tidak menutupi section belakang",
    build: () => [box("Badan meja", C.P00, [-5.7, 0, -1.7], [5.7, 2.3, 1.7]), box("Kisi depan meja", C.P07, [-5.3, 0.4, 1.7], [5.3, 1.9, 1.8]), box("Papan meja", C.P06, [-6, 2.3, -2], [6, 2.6, 2]), ...[-4, 0, 4].map((x) => box("Alas barang", C.P02, [x - 1.1, 2.6, 0], [x + 1.1, 2.72, 1.7]))], hero: [0, 2.72, 0.85], stock: [] },
  { mesh: "SM_Store_DecorStage", name: "Area dekorasi", dims: [11, 0.4, 15], n: 1, tris: 240, use: "panggung rendah 0,4, bisa diinjak; karpet dan lampu berdiri di atasnya", foot: true,
    build: () => [box("Panggung", C.P06, [-5.5, 0, -7.5], [5.5, 0.3, 7.5]), box("Lis panggung", C.P08, [-5.5, 0.3, 7.3], [5.5, 0.4, 7.5]), box("Lis panggung", C.P08, [5.3, 0.3, -7.5], [5.5, 0.4, 7.3])], hero: [0, 0.4, 0], stock: [] },
  { mesh: "SM_Store_PosterBoard", name: "Papan poster", dims: [4.6, 4.8, 0.3], n: 1, tris: 30, use: "di dinding belakang area dekorasi, y 1,8", build: () => [box("Bingkai papan poster", C.P00, [-2.3, 0, -0.15], [2.3, 4.8, 0.05]), box("Papan poster", C.P04, [-2, 0.3, 0.05], [2, 4.5, 0.15])], hero: null, stock: [], y: 1.8 },
  { mesh: "SM_Store_SoonStage", name: "Panggung Coming soon", dims: [11, 2.6, 15], n: 1, tris: 320, use: "panggung + tali pembatas; isi berupa siluet Drums dan Keys", foot: true,
    build: () => [box("Panggung", C.P02, [-5.5, 0, -7.5], [5.5, 0.4, 7.5]), ...[[-5.2, 7.2], [0, 7.2], [5.2, 7.2]].map(([x, z]) => cyl("Tiang tali", C.P03, { base: [x, 0.4, z], len: 2.2, r0: 0.12, seg: 6 })), cyl("Tiang tali", C.P03, { base: [-5.2, 0.4, 0], len: 2.2, r0: 0.12, seg: 6 }), cyl("Tiang tali", C.P03, { base: [-5.2, 0.4, -7.2], len: 2.2, r0: 0.12, seg: 6 }), beam("Tali", C.P08, [-5, 2.2, 7.2], [-0.2, 2.2, 7.2], 0.14), beam("Tali", C.P08, [0.2, 2.2, 7.2], [5, 2.2, 7.2], 0.14), beam("Tali", C.P08, [-5.2, 2.2, 7], [-5.2, 2.2, 0.2], 0.14), beam("Tali", C.P08, [-5.2, 2.2, -0.2], [-5.2, 2.2, -7], 0.14)], hero: [0, 0.4, 0], stock: [] },
  { mesh: "SM_Store_SoonCase", name: "Koper Coming soon", dims: [2.6, 1.9, 1.6], n: 4, tris: 150, use: "menggantikan barang yang belum dijual (Bass, Condenser, 8-Ch, Monitor)", build: flightCase, hero: null, stock: [] },
  { mesh: "SM_Store_Checkout", name: "Kasir", dims: [8, 5, 3], n: 1, tris: 260, use: "hiasan; pembelian lewat kartu barang, bukan di kasir",
    build: () => [box("Badan kasir", C.P00, [-3.7, 0, -1.2], [3.7, 3, 1.2]), box("Bingkai kisi", C.P08, [-3.3, 0.4, 1.2], [3.3, 2.6, 1.3]), box("Kisi kasir", C.P07, [-3.1, 0.6, 1.3], [3.1, 2.4, 1.4]), box("Papan kasir", C.P06, [-4, 3, -1.5], [4, 3.3, 1.5]), box("Mesin kasir", C.P01, [1.2, 3.3, -0.7], [3.2, 4.1, 0.7]), box("Layar kasir", C.P04, [1.4, 4.1, -0.3], [3, 5, -0.1])], hero: null, stock: [] },
  { mesh: "SM_Store_SectionSign", name: "Papan section", dims: [10.5, 2.2, 0.35], n: 7, tris: 650, use: "7 varian, lebar menurut nama (lihat tabel); huruf dan ikon = garis tebal datar", build: () => sectionSign(STORE_SEC[0]).prims.map((p) => p), hero: null, stock: [], lift: 1.1 },
  { mesh: "SM_Store_PanelIcon", name: "Ikon panel", dims: [2.3, 2.3, 0.1], n: 6, tris: 220, use: "4 varian: mic, mixer, amp, jam; menempel di panel belakang meja, warna P04", build: () => [{ ...box("Contoh panel", C.P14, [-1.7, 0, -0.1], [1.7, 3, 0]), decal: [{ n: [0, 0, 1], color: C.P04, w: 0.17, lines: ICO.amp.map((l) => l.map(([a, b]) => [(a / 24 - 0.5) * 2.3, 1.5 + (0.5 - b / 24) * 2.3, 0.01])) }] }], hero: null, stock: [] },
  { mesh: "SM_Store_WindowPlinth", name: "Alas pajangan jendela", dims: [8, 1.6, 3], n: 1, tris: 60, use: "contoh barang yang sedang dijual, terlihat dari halaman", build: () => plinth(8, 1.6, 3), hero: null, stock: [] },
];
// ikon besar di panel belakang meja: barang kecil tetap dikenali dari jauh
const panelIcon = (panel, icon, cy, k = 2.3) => { panel.decal = [...(panel.decal ?? []), { n: [0, 0, 1], color: C.P04, w: 0.17, lines: ICO[icon].map((l) => l.map(([a, b]) => [(a / 24 - 0.5) * k, cy + (0.5 - b / 24) * k, -1.06])) }]; return panel; };
const furn = (mesh) => FURN.find((q) => q.mesh === mesh);
// penempatan: [mesh, x, z, putar, barang]
const STORE_PLACE = [
  ...["guitar_acoustic", "guitar_basic", "bass"].map((id, i) => ["SM_Store_GuitarBay", 6.5, 24 + i * 8, 90, id]),
  ...["mic_dynamic", "mic_condenser"].map((id, i) => ["SM_Store_MicCounter", 57.5, 23 + i * 6, -90, id]),
  ...["mixer_2ch", "mixer_4ch", "amp_basic", "mixer_8ch"].map((id, i) => ["SM_Store_MixerTable", 20 + i * 8, 57.5, 0, id]),
  ...["speaker_small", "monitor"].map((id, i) => ["SM_Store_SpeakerRack", 57.5, 35 + i * 6, -90, id]),
  ["SM_Store_CableIsland", 32, 36, 0, null], ["SM_Store_DecorStage", 10.5, 51.5, 0, null], ["SM_Store_SoonStage", 53.5, 51.5, 0, null], ["SM_Store_PosterBoard", 8, 58.85, 0, null],
  ["SM_Store_Checkout", 20, 23.5, 180, null], ["SM_Store_WindowPlinth", 44, 20.5, 180, null],
];
const wpos = (x, y, z) => [SX(x), y, -z];
const STORE_LABEL = []; // [itemId, titik dunia di atas barang]
function storeInterior() {
  const p = [];
  STORE_LABEL.length = 0;
  const add1 = (id, prims, at, deg = 0) => { p.push(...placeP(prims, at, deg)); };
  for (const [mesh, x, z, deg, id] of STORE_PLACE) {
    const F = furn(mesh), at = wpos(x, F.y ?? 0.1, z), body = F.build();
    if (id && (mesh === "SM_Store_MicCounter" || mesh === "SM_Store_MixerTable")) panelIcon(body.find((r) => r.part === "Panel pajang"), itemOf(id).soon ? "clock" : id === "amp_basic" ? "amp" : SEC_ICON[itemOf(id).sec], 5.25);
    p.push(...placeP(body, at, deg));
    if (!id) continue;
    const q = itemOf(id), local = q.soon ? flightCase() : q.m(), h = Math.max(...local.flatMap((r) => vertsOf(r).map((v) => v[1])));
    const hero = q.soon && F.soonHero ? F.soonHero : F.hero;
    p.push(...placeP(translate(local, hero), at, deg));
    if (!q.soon) for (const s of F.stock) p.push(...placeP(translate(q.m(), s), at, deg));
    const c = Math.cos(rad(deg)), s = Math.sin(rad(deg)), [hx, hy, hz] = hero;
    STORE_LABEL.push([id, [at[0] + hx * c + hz * s, at[1] + hy + h + 0.55, at[2] - hx * s + hz * c]]);
  }
  // meja tengah
  ["power_strip_4", "xlr_premium", "ts_premium"].forEach((id, i) => { const at = wpos(28 + i * 4, 2.82, 35.15); add1(id, itemOf(id).m(), at); STORE_LABEL.push([id, [at[0], at[1] + (i ? 1.5 : 0.9), at[2]]]); });
  // dekorasi
  const D = [["poster_band", wpos(8, 3.3, 58.68)], ["rug_round", wpos(11, 0.5, 50)], ["lamp_floor", wpos(14, 0.5, 57.4)]];
  for (const [id, at] of D) { add1(id, itemOf(id).m(), at); STORE_LABEL.push([id, [at[0], at[1] + { poster_band: 2.6, rug_round: 0.8, lamp_floor: 4 }[id], at[2]]]); }
  add1("drums", storeDrumShape(C.P01), wpos(53.2, 0.5, 54.5)); add1("keys", keysRig(C.P01), wpos(53.8, 0.5, 48.4));
  STORE_LABEL.push(["drums", wpos(53.2, 5.9, 54.5)], ["keys", wpos(53.8, 4.2, 48.4)]);
  // pajangan jendela menghadap jalan
  add1("w", acousticTier(2), wpos(42, 1.7, 20.2)); add1("w", ampTier(2), wpos(45.6, 1.7, 20.4));
  // papan section
  for (const q of STORE_SEC) { const { at, deg } = SIGN_AT[q.n]; p.push(...placeP(sectionSign(q).prims, wpos(...at), deg)); }
  return lit(p);
}
// ---------- bangunan. Warna "band": arang + bata + piping Amber, panel krem
function storeShell({ night = false, facade = true, yard = true, floorOnly = false } = {}) {
  const { x0, x1, z0, z1, wallH: H, roofY: Y, frontH: F, door: [d0, d1] } = STORE, zf = z0 + STORE.frontT, body = C.P00, side = C.P12, pipe = C.P08, trim = C.P03, p = [], bulb = (q) => (night ? glow({ ...q, color: G.G00 }) : q);
  if (yard) {
    p.push(sBox("Halaman lahan", C.P13, 0, -0.4, 0, 64, 0, 64), sBox("Jalan utama", C.P02, 20, -0.4, -16, 44, -0.02, 0), sBox("Tanah tepi jalan", C.P05, 0, -0.4, -16, 20, -0.02, 0), sBox("Tanah tepi jalan", C.P05, 44, -0.4, -16, 64, -0.02, 0));
    for (const z of [-14, -8]) p.push(sBox("Marka jalan", C.P15, 31.6, -0.02, z, 32.4, 0.02, z + 4));
    p.push(sBox("Jalan masuk", C.P12, d0, 0, 0, d1, 0.1, z0), sBox("Titik teleport", C.P00, 28, 0.1, 2, 36, 0.25, 10));
    for (const [a, b, c, d] of [[28.4, 2.4, 35.6, 3], [28.4, 9, 35.6, 9.6], [28.4, 3, 29, 9], [35, 3, 35.6, 9]]) p.push(bulb(sBox("Garis titik teleport", pipe, a, 0.25, b, c, 0.32, d)));
    for (const a of [9, 47]) { p.push(sBox("Pot tanaman", C.P07, a, 0, 11.6, a + 8, 1.6, 14)); for (const k of [1.4, 4, 6.6]) p.push(ball("Tanaman", C.P11, { center: [SX(a + k), 2.4, -12.8], r: 1.25, seg: 6, rings: 3 })); }
    for (const a of [16, 48]) p.push(cyl("Tiang lampu", C.P00, { base: [SX(a), 0, -3], len: 9, r0: 0.25, seg: 6 }), bulb(ball("Lampu (_Glow malam)", C.P15, { center: [SX(a), 9.6, -3], r: 0.9, seg: 8, rings: 4 })));
  }
  const lines = [];
  for (let x = 8; x < 60; x += 4) lines.push([wpos(x, 0.11, zf), wpos(x, 0.11, z1 - 1)]);
  p.push(...lit([{ ...sBox("Lantai toko", C.P06, x0 + 1, 0, zf, x1 - 1, 0.1, z1 - 1), decal: [{ n: [0, 1, 0], color: C.P07, op: 0.45, w: 0.05, lines }] }]));
  for (const q of STORE_SEC) if (!q.walk) { const [x, z, w, d] = q.zone; p.push(...lit([sBox("Karpet zona", C.P01, x, 0.1, z, x + w, 0.13, z + d)])); }
  // dinding: luar bata, dalam bata dengan garis nat
  const brick = (ax, a, b, fix, n) => ({ n, color: C.P07, op: 0.55, w: 0.07, lines: [...[1.5, 3, 4.5, 6, 7.5, 9, 10.5, 12, 13.5, 15].map((y) => [ax ? [a, y, fix] : [fix, y, a], ax ? [b, y, fix] : [fix, y, b]])] });
  const wall = (name, dec, ...b) => ({ ...sBox(name, side, ...b), decal: [dec] });
  p.push(wall("Dinding kiri", brick(false, -zf, -z1, SX(x0) - 0.01, [-1, 0, 0]), x0, 0, zf, x0 + 0.5, Y, z1), wall("Dinding kanan", brick(false, -zf, -z1, SX(x1) + 0.01, [1, 0, 0]), x1 - 0.5, 0, zf, x1, Y, z1), wall("Dinding belakang", brick(true, SX(x0), SX(x1), -z1 - 0.01, [0, 0, -1]), x0 + 0.5, 0, z1 - 0.5, x1 - 0.5, Y, z1));
  p.push(...lit([wall("Dinding kiri (dalam)", brick(false, -zf, -z1 + 1, SX(x0 + 1) + 0.01, [1, 0, 0]), x0 + 0.5, 0, zf, x0 + 1, Y, z1 - 1), wall("Dinding kanan (dalam)", brick(false, -zf, -z1 + 1, SX(x1 - 1) - 0.01, [-1, 0, 0]), x1 - 1, 0, zf, x1 - 0.5, Y, z1 - 1), wall("Dinding belakang (dalam)", brick(true, SX(x0 + 1), SX(x1 - 1), -z1 + 1.01, [0, 0, 1]), x0 + 1, 0, z1 - 1, x1 - 1, Y, z1 - 0.5)]));
  // atap: tepi padat selebar 4 (hanya di atas perabot), tengah atap kaca pelana 48 × 36. Tidak ada balok di atas lorong.
  const dk = Y + 0.6, rx0 = x0 + 4, rx1 = x1 - 4, gz0 = z0 + 4, gz1 = z1 - 4, mid = (gz0 + gz1) / 2, ridge = dk + 3;
  p.push(sBox("Tepi atap", body, x0, Y, gz0, rx0, dk, z1), sBox("Tepi atap", body, rx1, Y, gz0, x1, dk, z1), sBox("Tepi atap", body, rx0, Y, gz1, rx1, dk, z1), sBox("Tepi atap depan", body, x0, Y, zf, x1, dk, gz0));
  p.push(...[[rx0, gz0, rx0 + 0.25, gz1], [rx1 - 0.25, gz0, rx1, gz1], [rx0 + 0.25, gz1 - 0.25, rx1 - 0.25, gz1], [rx0 + 0.25, gz0, rx1 - 0.25, gz0 + 0.25]].map(([a, b, c, d]) => bulb(sBox("Lampu tepi atap (_Glow malam)", pipe, a, Y + 0.05, b, c, Y + 0.5, d))));
  for (const [za, zb] of [[gz0, mid], [gz1, mid]]) {
    const q = (x, z, y) => [SX(x), y, -z], T = 0.15, A = [q(rx0, za, dk), q(rx1, za, dk), q(rx1, zb, ridge), q(rx0, zb, ridge)], B = A.map((v) => [v[0], v[1] + T, v[2]]);
    const pane = convex("Atap kaca", night ? "#FFE3B0" : "#A9D3DC", [A, B, ...[0, 1, 2, 3].map((k) => [A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k]])]);
    const seams = (dy) => [...Array.from({ length: 11 }, (_, k) => rx0 + 4 * (k + 1)).map((x) => [q(x, za, dk + dy), q(x, zb, ridge + dy)]), [q(rx0, (za + zb) / 2, dk + 1.5 + dy), q(rx1, (za + zb) / 2, dk + 1.5 + dy)]];
    const up = pane.faces.find((f) => f.n[1] > 0.9), dn = pane.faces.find((f) => f.n[1] < -0.9);
    p.push(...lit([{ ...pane, alpha: night ? 0.14 : 0.4, decal: [{ n: up.n, color: body, w: 0.14, lines: seams(T + 0.01) }, { n: dn.n, color: body, w: 0.14, lines: seams(-0.01) }] }]));
  }
  for (const x of [rx0, rx1 - 0.3]) p.push({ ...prismX("Dinding pelana atap", body, [[-gz0, dk], [-mid, ridge], [-gz1, dk]], SX(x), SX(x + 0.3)), sepFaces: undefined });
  p.push(sBox("Lis puncak atap", body, rx0, ridge + 0.05, mid - 0.25, rx1, ridge + 0.4, mid + 0.25));
  p.push(sBox("Plint", body, x1 + 0.02, 0, zf, x1 + 0.35, 1.2, z1), sBox("Plint", body, x0 - 0.35, 0, zf, x0 - 0.02, 1.2, z1));
  if (!facade) return p;
  p.push(sBox("Ambang pintu", C.P07, d0, 0, z0, d1, 0.12, zf));
  const pil = (a, b) => p.push(sBox("Tiang fasad", body, a, 0, z0, b, H, zf));
  pil(x0, 8); pil(24, d0); pil(d1, 40); pil(56, x1);
  for (const a of [8, 40]) {
    p.push(sBox("Bawah jendela", side, a, 0, z0, a + 16, 2, zf), sBox("Ambang jendela", pipe, a - 0.3, 2, z0 - 0.4, a + 16.3, 2.4, zf), sBox("Tiang tengah jendela", body, a + 7.8, 2.4, z0 + 0.4, a + 8.2, H, z0 + 0.8));
    p.push({ ...sBox("Kaca jendela", night ? "#FFE3B0" : "#BFE3EA", a, 2.4, z0 + 0.5, a + 16, H, z0 + 0.6), alpha: night ? 0.12 : 0.2, noLine: true, lit: true });
  }
  for (const x of [d0 - 0.35, d1]) p.push(bulb(sBox("Piping pintu", pipe, x, 0, z0 - 0.15, x + 0.35, H, z0)));
  p.push(sBox("Kepala fasad", body, x0, H, z0, x1, F, zf), bulb(sBox("Piping kepala", pipe, x0, H, z0 - 0.3, x1, H + 0.4, z0)));
  p.push(bulb(sBox("Bingkai panel nama", pipe, 7.6, 13.4, z0 - 0.2, 56.4, 19, z0)), ...lit([sBox("Panel nama krem", C.P04, 8, 13.8, z0 - 0.4, 56, 18.6, z0 - 0.2)]));
  for (const x of [11.4, 15.4, 48.6]) p.push(...lit([cyl("Kenop", C.P00, { axis: "z", base: [SX(x), 16.2, -z0 + 0.4], len: 0.9, r0: 1.35, r1: 1.1, seg: 12 }), plain(wrap(beam("Penunjuk kenop", C.P04, [SX(x), 16.2, -z0 + 1.32], [SX(x) + (x % 4 < 2 ? 0.6 : -0.55), 17.1, -z0 + 1.32], 0.24)))]));
  p.push(bulb(cyl("Lampu indikator (_Glow malam)", pipe, { axis: "z", base: [SX(52.8), 16.2, -z0 + 0.4], len: 0.6, r0: 0.95, r1: 0.55, seg: 8 })), ...lit(storeLetters("Music Store", 32, 14.8, z0 - 0.4, 0.95, C.P00, 0.5).prims));
  for (const left of [true, false]) {
    const a = left ? x0 : x1 - 2.4, b = left ? x0 + 2.4 : x1, sa = left ? x0 - 0.3 : x1, sb = left ? x0 : x1 + 0.3;
    for (const [y0, y1] of [[F - 2.4, F], [0, 2]]) p.push(sBox("Pelindung sudut", trim, left ? a - 0.3 : a, y0, z0 - 0.6, left ? b : b + 0.3, y1, z0 - 0.3), sBox("Pelindung sudut", trim, sa, y0, z0 - 0.3, sb, y1, zf));
    p.push(sBox("Pelindung sudut", trim, left ? a - 0.3 : a, F, z0 - 0.6, left ? b : b + 0.3, F + 0.3, zf));
  }
  for (const a of [22, 40]) p.push(sBox("Dudukan pegangan", trim, a, F, z0 + 0.3, a + 2, F + 1, zf - 0.3));
  p.push(beam("Pegangan", C.P07, [SX(23), F + 1, -z0 - 1], [SX(25.5), F + 2.6, -z0 - 1], 0.9), beam("Pegangan", C.P07, [SX(25.5), F + 2.6, -z0 - 1], [SX(38.5), F + 2.6, -z0 - 1], 0.9), beam("Pegangan", C.P07, [SX(38.5), F + 2.6, -z0 - 1], [SX(41), F + 1, -z0 - 1], 0.9));
  return p;
}
const avatarAt = (x, z, deg, top, bottom) => placeP(storeAvatar(32, 0, top, bottom), wpos(x, 0.1, z), deg);
const storeFull = (night) => [...storeShell({ night }), ...storeInterior(), ...avatarAt(32, 6, 0, C.P14, C.P01), ...avatarAt(21, 5, 0, C.P12, C.P02)];
const INTERIOR = (front = false) => [...storeShell({ facade: front, yard: false }).filter((p) => !/Huruf|Kenop|Penunjuk|Pegangan|pegangan|Pelindung|Lampu indikator/.test(p.part)), ...storeInterior()];

// ---------- label harga di dunia (BillboardGui, ukuran piksel tetap)
const UIF = `font-family="Titillium Web, Inter, Arial, sans-serif"`;
const U = { panel: "#2B2A2E", raised: "#3A383E", well: "#1F1E21", line: "#4C4A52", face: "#F3E7D1", faceShade: "#E3D3B6", tape: "#E8DCC0", text: "#FAF6EF", muted: "#C4BEB6", ink: "#2B2A2E", inkMuted: "#64594B", accent: "#F2A33A", lip: "#C87A1C", good: "#7FCB8B", goodInk: "#2F6B3D", bad: "#F58A6E", badInk: "#A83A24", warn: "#E9C24A" };
const tw = (t, s) => String(t).length * s * 0.485;
const ut = (x, y, t, s, col, { b = false, a = "start" } = {}) => `<text x="${f2(x)}" y="${f2(y)}" text-anchor="${a}" font-size="${s}" font-weight="${b ? 700 : 600}" fill="${col}" ${UIF}>${esc(t)}</text>`;
const uico = (n, x, y, s, col, w = 2) => `<g transform="translate(${f2(x)} ${f2(y)}) scale(${(s / 24).toFixed(3)})" fill="none" stroke="${col}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round">${ICO[n].map((l) => `<polyline points="${l.map((q) => q.map(f2).join(",")).join(" ")}"/>`).join("")}</g>`;
const upick = (x, y, s, col = U.accent) => `<path transform="translate(${f2(x)} ${f2(y)}) scale(${(s / 24).toFixed(3)})" d="M12 22 C9.5 22 3 11 3 6.5 C3 3.5 7 2.5 12 2.5 C17 2.5 21 3.5 21 6.5 C21 11 14.5 22 12 22 Z" fill="${col}"/>`;
const ustar = (x, y, s, col = U.warn) => `<path transform="translate(${f2(x)} ${f2(y)}) scale(${(s / 24).toFixed(3)})" d="M12 2 L15 8.6 L22 9.4 L16.8 14.2 L18.2 21.2 L12 17.7 L5.8 21.2 L7.2 14.2 L2 9.4 L9 8.6 Z" fill="${col}"/>`;
const cash = (n) => n.toLocaleString("en-US");
// me = {rep, owned:Set}; label dua baris: nama, lalu harga / gembok / jam
function worldTag(id, x, y, { rep = 0, owned = [], k = 1, near = true } = {}) {
  const q = itemOf(id), S = 12 * k, locked = !q.soon && q.rep > rep, own = q.once && owned.includes(id), t2 = q.soon ? "Coming soon" : own ? "Owned" : locked ? `Rep ${q.rep}` : cash(q.price);
  const w = Math.max(tw(q.name, S), tw(t2, S) + S + 5) + 16 * k, h = 38 * k, x0 = x - w / 2, y0 = y - h - 5 * k, w2 = tw(t2, S) + S + 4 * k, xi = x - w2 / 2, yb = y0 + 30.5 * k;
  const ic = q.soon ? uico("clock", xi, yb - S * 0.9, S, U.muted, 2.6) : own ? uico("check", xi, yb - S * 0.9, S, U.good, 3) : locked ? uico("lock", xi, yb - S * 0.9, S, U.warn, 2.8) : upick(xi, yb - S * 0.9, S);
  return `<g${near ? "" : ' opacity="0.75"'}><path d="M ${f2(x - 5 * k)} ${f2(y - 5.5 * k)} L ${f2(x + 5 * k)} ${f2(y - 5.5 * k)} L ${f2(x)} ${f2(y)} Z" fill="${U.panel}"/><rect x="${f2(x0)}" y="${f2(y0)}" width="${f2(w)}" height="${f2(h)}" rx="${7 * k}" fill="${U.panel}" stroke="${U.line}" stroke-width="1"/>${ut(x, y0 + 15 * k, q.name, S, U.text, { b: true, a: "middle" })}${ic}${ut(xi + S + 4 * k, yb, t2, S, q.soon ? U.muted : own ? U.good : locked ? U.warn : U.text, { b: true })}</g>`;
}
function tagsFor(cam, ids, opt) {
  return STORE_LABEL.filter(([id]) => ids.includes(id)).map(([id, p]) => { const [x, y] = cam.at(p); return worldTag(id, x, y, opt); }).join("");
}

// ---------------------------------------------------------------- lembar: tampak luar, interior, perabot, tabel mesh
let clipN = 0;
function sceneCell(sheetName, name, x, y, w, h, inner, { dark = false, title = "" } = {}) {
  const id = `stc${++clipN}`;
  return part(sheetName, name, x, y, w, h, `<defs><clipPath id="${id}"><rect width="${w}" height="${h}" rx="10"/></clipPath></defs><g clip-path="url(#${id})"><rect width="${w}" height="${h}" fill="${dark ? "#15141C" : "#DCE7EA"}"/>${inner}</g><rect width="${w}" height="${h}" rx="10" fill="none" stroke="#DDD6CC"/>` + (title ? `<rect x="12" y="12" width="${f1(title.length * 7.4 + 22)}" height="26" rx="6" fill="#FFFFFF"/><text x="23" y="30" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${esc(title)}</text>` : ""));
}
function storeExteriorSheet() {
  const N = "Music Store — tampak luar 3/4 siang";
  titlePart(N, "Disetujui pemilik · arang + bata + piping Amber, panel nama krem · bangunan 56 × 44, fasad 20, dinding 16, atap kaca · avatar ±5 stud");
  const prims = storeFull(false), cam = orthoCam("q34store", prims, 1872, 960);
  sceneCell(N, "3/4 siang", 24, 96, 1872, 960, renderScene(prims, cam), { title: "3/4 dari jalan utama · siang" });
  const w = (1872 - 24) / 3, y = 96 + 960 + 12;
  textCell(N, "Bentuk", 24, y, w, 170, "BENTUK", ["Kepala ampli raksasa; atap kaca pelana di belakangnya.", "Panel nama 48 × 4,8 di tinggi 13,8–18,6. Huruf = mesh balok.", "Pintu tanpa daun, lebar 12, tinggi bersih 12.", "Dua jendela pajang 16 × 9,6.", "Tidak ada merek atau logo."]);
  textCell(N, "Bahan", 24 + w + 12, y, w, 170, "BAHAN (T_Palette_512)", ["Fasad, tepi atap, plint: P00 Charcoal · dinding: P12 Brick", "Piping, bingkai, lampu: P08 Amber · panel nama: P04 Cream", "Pelindung sudut: P03 Silver · pegangan, pot, ambang: P07 Walnut", "Lantai: P06 Oak · karpet zona: P01 Graphite", "P09, P10, dan warna konektor (ART.md §4) tidak dipakai."]);
  textCell(N, "Kamera", 24 + 2 * (w + 12), y, w, 170, "KAMERA & BATAS", ["Dinding 16. Tepi atap padat hanya di atas perabot (lebar 4).", "Tengahnya kaca 48 × 36 setinggi 16,6–19,6: ruangan tetap terang.", "Tidak ada balok di atas lorong; sambungan kaca hanya garis tipis.", "Yang melintang di jalur masuk: fasad di atas pintu,", "tebal 2, mulai tinggi 12 (cek di greybox)."]);
  return { N, H: y + 170 + 24 };
}
function storeViewsSheet() {
  const N = "Music Store — tampak depan, samping, dan malam";
  titlePart(N, "Ortografik, skala sama antar gambar sejajar · malam: piping, lampu tepi, lampu halaman, dan garis teleport menyala G00 (mesh _Glow); atap kaca meneruskan cahaya dari dalam");
  const cw = 930, ch = 430, day = storeFull(false), night = storeFull(true);
  const cell = (prims, view, x, y, w, h, title, nightOn, name, dims) => {
    const cam = orthoCam(view, prims, w, h, { pad: dims ? 60 : 24, top: 56, bottom: dims ? 70 : 20 });
    let o = renderScene(prims, cam, { night: nightOn });
    if (dims) { const a = (p) => cam.at(p); const [xa, yb] = a(wpos(4, 0, 0)), [xb] = a(wpos(60, 0, 0)), [, y20] = a(wpos(4, 20, 0)), [, y12] = a(wpos(4, 12, 0)), [, y16] = a(wpos(4, 16, 0)); if (view === "front") { const [d0] = a(wpos(26, 0, 0)), [d1] = a(wpos(38, 0, 0)); o += dimH(xa, xb, yb + 40, "56") + dimV(xa - 22, y20, yb, "20") + dimV(xb + 30, y16, yb, "16") + dimH(d0, d1, yb + 10, "pintu 12 × 12"); } else { const [za] = a(wpos(60, 0, 16)), [zb] = a(wpos(60, 0, 60)); o += dimH(Math.min(za, zb), Math.max(za, zb), yb + 24, "44") + dimV(Math.max(za, zb) + 26, y16, yb, "16"); } }
    sceneCell(N, name, x, y, w, h, o, { dark: nightOn, title });
  };
  cell(day, "front", 24, 96, cw, ch, "Depan · siang", false, "Depan siang", true); cell(night, "front", 24 + cw + 12, 96, cw, ch, "Depan · malam", true, "Depan malam", false);
  cell(day, "right", 24, 96 + ch + 12, cw, ch, "Samping kanan · siang", false, "Samping siang", true); cell(night, "right", 24 + cw + 12, 96 + ch + 12, cw, ch, "Samping kanan · malam", true, "Samping malam", false);
  cell(night, "q34store", 24, 96 + 2 * (ch + 12), 1872, 940, "3/4 dari jalan utama · malam", true, "3/4 malam", false);
  return { N, H: 96 + 2 * (ch + 12) + 940 + 24 };
}
const SEC_CAM = { 1: [[23.5, 7.5, 32], [5, 4.6, 32], 58], 2: [[45, 6.6, 27], [59, 5, 26], 58], 3: [[32, 7.6, 40], [32, 4.6, 59], 62], 4: [[45, 6.6, 39], [59, 5, 38], 58], 5: [[32, 6.8, 26.5], [32, 2.4, 36], 54], 6: [[21.5, 7.2, 41], [9.5, 3.6, 55], 62], 7: [[42.5, 7.2, 41], [54.5, 3.6, 55], 62] };
const secCam = (n, w, h) => { const [e, t, f] = SEC_CAM[n]; return perspCam(wpos(...e), wpos(...t), f, w, h); };
function storeInteriorSheet() {
  const N = "Music Store — interior dari pintu dan tiap section";
  titlePart(N, "Perspektif setinggi kamera orang ketiga · dari pintu terlihat 5 papan sekaligus; Guitars dan Microphones terlihat saat kamera menoleh sedikit · label harga = BillboardGui berukuran piksel tetap · contoh pemain: Reputation 3, kabel XLR premium sudah dimiliki");
  const door = [...INTERIOR(), ...avatarAt(30, 27, 0, C.P14, C.P01), ...avatarAt(14, 33, 90, C.P11, C.P02), ...avatarAt(48, 31, -90, C.P12, C.P14)], me = { rep: 3, owned: ["xlr_premium"] };
  const cd = perspCam(wpos(30, 10.6, 15.5), wpos(32.4, 2.6, 42), 66, 1872, 960);
  sceneCell(N, "Dari pintu", 24, 96, 1872, 960, renderScene(door, cd), { title: "Dari pintu" });
  const base = INTERIOR(true), cw = 930, ch = 500, g = 12;
  for (const [i, n, e, t] of [[0, "Dari pintu, menoleh ke kiri", [38, 10.6, 17], [13, 3.4, 41]], [1, "Dari pintu, menoleh ke kanan", [26, 10.6, 17], [51, 3.4, 37]]]) sceneCell(N, n, 24 + i * (cw + g), 96 + 960 + g, cw, ch, renderScene(door, perspCam(wpos(...e), wpos(...t), 66, cw, ch)), { title: n });
  STORE_SEC.forEach((q, i) => {
    const cam = secCam(q.n, cw, ch), ids = ITEMS.filter((r) => r.sec === q.n).map((r) => r.id);
    const man = { 1: avatarAt(10.4, 28, 90, C.P14, C.P01), 2: avatarAt(54, 26, -90, C.P11, C.P14), 3: avatarAt(32, 53, 0, C.P11, C.P02), 4: avatarAt(54, 38, -90, C.P14, C.P02), 5: avatarAt(39.6, 33.4, 0, C.P11, C.P01), 6: avatarAt(7.4, 47, 0, C.P14, C.P02), 7: avatarAt(45.4, 52.5, 0, C.P11, C.P01) }[q.n];
    sceneCell(N, `${q.n} ${q.name}`, 24 + (i % 2) * (cw + g), 96 + 960 + g + (1 + Math.floor(i / 2)) * (ch + g), cw, ch, renderScene([...base, ...man], cam) + tagsFor(cam, ids, me), { title: `${q.n} · ${q.name}` });
  });
  textCell(N, "Label harga", 24 + cw + g, 96 + 960 + g + 4 * (ch + g), cw, ch, "LABEL HARGA DI DUNIA", [
    "Dua baris: nama barang, lalu harga dengan ikon Cash.",
    "Terkunci: gembok dan Reputation yang dibutuhkan. Kabel premium yang sudah dibeli: centang dan Owned.",
    "Belum dijual: jam dan Coming soon. Setiap keadaan punya ikon dan teks, jadi tidak bergantung pada warna.",
    "",
    "Pakai BillboardGui dengan ukuran piksel tetap (teks 12 piksel desain), supaya terbaca dari 12 stud",
    "sama baiknya dengan dari dekat. Label memudar di atas 24 stud supaya toko tidak penuh tulisan.",
    "",
    "Hanya label section terdekat yang tampil penuh; dari pintu yang dibaca adalah papan section.",
  ]);
  return { N, H: 96 + 960 + g + 5 * (ch + g) + 12 };
}
function storeFurnitureSheet() {
  const N = "Music Store — lembar perabot";
  titlePart(N, "Ukuran = lebar × tinggi × dalam (stud) · pivot tengah bawah, muka depan +Z · 1 material per mesh (MAT_Palette) · target segitiga = batas atas, sudah dicek terhadap bentuk ini · barang abu-abu bukan bagian mesh");
  const cw = 459, ch = 440, g = 12;
  FURN.forEach((F, i) => {
    const x = 24 + (i % 4) * (cw + g), y = 96 + Math.floor(i / 4) * (ch + g), base = F.lift ? translate(F.build(), [0, F.lift, 0]).map((p, k) => ({ ...p, decal: F.build()[k].decal?.map((d) => ({ ...d, lines: d.lines.map((l) => l.map((v) => [v[0], v[1] + F.lift, v[2]])) })) })) : F.build();
    const first = STORE_PLACE.find((p) => p[0] === F.mesh && p[4]), extra = first && F.hero ? [...translate(itemOf(first[4]).m(), F.hero), ...F.stock.flatMap((s) => translate(itemOf(first[4]).m(), s))].map((p) => ({ ...p, color: C.P13, glow: false })) : [];
    const cam = orthoCam("q34", base, cw, 300, { pad: 40, top: 44, bottom: 14 }), t = triCount(base) + 6 * Math.max(...(F.mesh === "SM_Store_SectionSign" ? STORE_SEC.map((q) => sectionSign(q).prims) : F.mesh === "SM_Store_PanelIcon" ? [base] : [[]]).map((ps) => ps.reduce((a, p) => a + (p.decal ?? []).reduce((b, d) => b + d.lines.reduce((c, l) => c + l.length - 1, 0), 0), 0)));
    if (t > F.tris) throw new Error(`${F.mesh}: ${t} segitiga > target ${F.tris}`);
    let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="26" font-size="14" font-weight="700" fill="${INK}" ${FONT}>${esc(F.name)}</text>` + renderScene([...base, ...extra], cam);
    s += `<text x="14" y="322" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${F.mesh}</text><text x="14" y="344" font-size="12.5" fill="${INK}" ${FONT}>${F.dims.map((v) => String(v).replace(".", ",")).join(" × ")} stud · target ${F.tris} segitiga · dipakai ${F.n}×</text>`;
    wrapText(F.use, 62).forEach((l, k) => (s += `<text x="14" y="${368 + k * 17}" font-size="12" fill="${MUTED}" ${FONT}>${esc(l.trim())}</text>`));
    part(N, F.name, x, y, cw, ch, s);
  });
  const r = Math.ceil(FURN.length / 4), last = FURN.length % 4;
  if (last) textCell(N, "Aturan", 24 + last * (cw + g), 96 + (r - 1) * (ch + g), cw, ch, "ATURAN PERABOT", ["Barang dijual memakai mesh T2 yang sudah ada,", "jadi tidak dihitung di target perabot.", "Satu barang utama per titik; stok gantung hanya", "pengulangan mesh yang sama (hemat memori).", "Depan setiap perabot minimal 8 stud kosong.", "Kaki perabot tidak menonjol ke lorong.", "Kolisi: kotak sederhana, bukan bentuk mesh."]);
  return { N, H: 96 + r * (ch + g) + 12 };
}
const STORE_MESH = (() => {
  const b = [
    ["SM_Store_Floor", "4 × 0,1 × 4", "154", "mulai 6, 18 tiap 4", "papan Oak, dengan garis nat"], ["SM_Store_Wall", "4 × 16 × 1", "36", "kiri x 4,5 · kanan x 59,5 · belakang z 59,5", "bata; sudut bertumpuk 1 stud"],
    ["SM_Store_RoofEdge", "4 × 0,6 × 4", "32", "kiri x 6 · kanan x 58 · belakang z 58 (y 16)", "tepi atap padat, di atas perabot"], ["SM_Store_RoofFront", "56 × 0,6 × 2", "1", "32, 19 (y 16)", "tepi atap di balik fasad"],
    ["SM_Store_RoofEdge_Glow", "4 × 0,45 × 0,25", "42", "sisi dalam tepi atap, y 16,05", "malam G00"], ["SM_Store_RoofGable", "36 × 3 × 0,3", "2", "8,15 dan 55,85, 38 (y 16,6)", "segitiga penutup sisi atap"], ["SM_Store_RoofRidge", "48 × 0,35 × 0,5", "1", "32, 38 (y 19,65)", "lis puncak"],
    ["SM_Store_Pillar_L", "4 × 12 × 2", "2", "6, 17 dan 58, 17", "tiang ujung fasad"], ["SM_Store_Pillar_S", "2 × 12 × 2", "2", "25, 17 dan 39, 17", "tiang pintu + piping"],
    ["SM_Store_Window", "16 × 12 × 2", "2", "16, 17 dan 48, 17", "ambang, tiang tengah; kaca = Part"], ["SM_Store_FacadeHead", "56 × 8 × 2", "1", "32, 17 (y 12)", "badan ampli + bingkai panel"],
    ["SM_Store_SignPanel", "48 × 4,8 × 0,2", "1", "32, 15,7 (y 13,8)", "panel krem"], ["SM_Store_SignLetters", "26 × 3 × 0,25", "1", "32, 15,5 (y 14,8)", "\"Music Store\"; huruf menyatu, tanpa sisi dalam"],
    ["SM_Store_Knob", "2,7 × 2,7 × 0,9", "3", "11,4 / 15,4 / 48,6, 15,2 (y 14,85)", "kenop"], ["SM_Store_SignLamp_Glow", "1,9 × 1,9 × 0,6", "1", "52,8, 15,3 (y 15,25)", "lampu indikator"],
    ["SM_Store_Handle", "20 × 3 × 1,4", "1", "32, 17 (y 20)", "pegangan + dudukan"], ["SM_Store_Corner", "2,7 × 2,7 × 2,6", "4", "4 dan 60, 16 (y 0 dan 17,6)", "pelindung sudut"],
    ["SM_Store_TeleportPad", "8 × 0,3 × 8", "1", "32, 6", "garis tepi menyala malam"], ["SM_Store_Planter", "8 × 3,7 × 2,4", "2", "13 dan 51, 12,8", "pot"], ["SM_Store_LampPost", "1,8 × 10,5 × 1,8", "2", "16 dan 48, 3", "lampu halaman"],
  ];
  return b;
})();
for (const [axis, ids, lo, hi] of [[0, [6, 3, 7], 5, 59], [2, [2, 4], 18, 59], [2, [1], 18, 59], [0, [5], 26, 38]]) {
  let at = lo;
  for (const n of ids) { const W = sectionSign(STORE_SEC[n - 1]).W + 0.3, c = SIGN_AT[n].at[axis]; if (c - W / 2 < at - 1e-6 || c + W / 2 > hi + 1e-6) throw new Error(`Papan ${STORE_SEC[n - 1].name} tidak muat: ${c - W / 2}..${c + W / 2} batas ${at}..${hi}`); at = c + W / 2; }
}
function storeMeshSheet() {
  const N = "Music Store — tabel mesh untuk pembuatan";
  titlePart(N, "Pivot semua mesh: tengah bawah · x = kiri → kanan dilihat dari jalan, z = kedalaman dari tepi jalan, asal di sudut kiri depan lahan 64 × 64 · y ditulis kalau bukan 0 · putar 0° = muka ke jalan");
  const cols = [14, 300, 480, 560, 650, 1040, 1180], head = ["Mesh", "Ukuran l × t × d", "Jumlah", "Segitiga", "Posisi x, z", "Putar", "Catatan"];
  const by = (mesh) => STORE_PLACE.filter((p) => p[0] === mesh), nf = (v) => String(v).replace(".", ",");
  const signPos = "7 posisi, lihat catatan";
  const rows = [["BANGUNAN DAN HALAMAN"], ...STORE_MESH.map(([m, d, n, pos, note]) => [m, d, n, { SM_Store_Floor: "12", SM_Store_Wall: "12", SM_Store_SignLetters: "≤ 1.400", SM_Store_Knob: "≤ 60", SM_Store_FacadeHead: "≤ 80", SM_Store_Window: "≤ 60", SM_Store_Handle: "≤ 80", SM_Store_TeleportPad: "≤ 80", SM_Store_Planter: "≤ 100", SM_Store_LampPost: "≤ 120" }[m] ?? "≤ 40", pos, m === "SM_Store_Wall" || m.startsWith("SM_Store_RoofEdge") ? "90 / −90 / 0°" : m === "SM_Store_RoofGable" ? "90°" : "0°", note]), ["PERABOT"],
    ...FURN.map((F) => { const p = by(F.mesh); return [F.mesh, F.dims.map(nf).join(" × "), String(F.n), `≤ ${F.tris}`, F.mesh === "SM_Store_SectionSign" ? signPos : F.mesh === "SM_Store_SoonCase" ? "di perabot Bass, Condenser, 8-Ch, Monitor" : F.mesh === "SM_Store_PanelIcon" ? "panel mic (2) dan mixer (4), y 4,1" : p.map((q) => `${nf(q[1])}, ${nf(q[2])}`).join(" · ") + (F.y ? ` (y ${nf(F.y)})` : ""), p.length ? `${p[0][3]}°` : "—", F.name]; })];
  const rh = 27, H = 64 + rows.length * rh + 16;
  let s = `<rect width="1872" height="${H}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
  head.forEach((h, i) => (s += `<text x="${cols[i]}" y="34" font-size="12" font-weight="700" fill="${MUTED}" ${FONT}>${h}</text>`));
  rows.forEach((r, i) => { const y = 60 + i * rh; if (r.length === 1) { s += `<text x="14" y="${y}" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${r[0]}</text>`; return; } if (i % 2) s += `<rect x="6" y="${y - 18}" width="1860" height="${rh}" fill="#F8F5F0"/>`; r.forEach((c, k) => (s += `<text x="${cols[k]}" y="${y}" font-size="12.5" ${k ? "" : 'font-weight="700"'} fill="${INK}" ${FONT}>${esc(c)}</text>`)); });
  part(N, "Tabel mesh", 24, 96, 1872, H, s);
  const signs = STORE_SEC.map((q) => { const { at, deg } = SIGN_AT[q.n], W = sectionSign(q).W; return `${q.name}: lebar ${nf(W)}, pusat ${at.map(nf).join(" / ")}, ${deg}°`; });
  const y = 96 + H + 12, furnTris = FURN.reduce((a, F) => a + F.tris * F.n, 0);
  textCell(N, "Catatan", 24, y, 1872, 176, "CATATAN", [
    `Papan section (x / y / z pusat): ${signs.slice(0, 4).join(" · ")}`,
    signs.slice(4).join(" · ") + ". Tinggi papan 2,2.",
    `Perabot seluruh toko paling banyak ${furnTris.toLocaleString("id-ID")} segitiga, belum termasuk barang yang dipajang.`,
    "Bagian yang menyala malam dipisah menjadi mesh _Glow (Neon, G00): tepi atap, piping pintu dan kepala, bingkai panel, garis teleport, bola lampu.",
    "Atap kaca = 24 Part 4 × 0,15 × 18,3 (12 per sisi, miring 9,5°, y 16,6 ke 19,6), tembus pandang dan tidak menghalangi kamera. Kaca jendela, karpet zona, dan jalan masuk juga Part biasa. Letak lahan di dunia: ujung barat jalan utama, D25 x 0–64, z 68–132; badan jalan berhenti di x 64.",
    "Putar: 0° = muka ke jalan · 90° = ke kanan · −90° = ke kiri · 180° = ke belakang toko.",
  ]);
  return { N, H: y + 176 + 24 };
}

// ---------------------------------------------------------------- Music Store: UI (D32: panel arang, muka krem, Amber, Titillium Web)
// Semua ukuran dalam piksel desain HP (844 × 390); desktop 1366 × 768 = skala 1,2 (sama seperti HUD).
let K = 1;
const at2 = (v) => f2(v * K);
const uR = (x, y, w, h, col, r = 0, extra = "") => `<rect x="${at2(x)}" y="${at2(y)}" width="${at2(w)}" height="${at2(h)}" rx="${at2(r)}" fill="${col}" ${extra}/>`;
const uT = (x, y, t, s, col, o) => ut(x * K, y * K, t, +(s * K).toFixed(1), col, o);
const uI = (n, x, y, s, col, w) => uico(n, x * K, y * K, s * K, col, w);
const uP = (x, y, s, col) => upick(x * K, y * K, s * K, col);
const uS = (x, y, s, col) => ustar(x * K, y * K, s * K, col);
const uPanel = (x, y, w, h, r = 12) => uR(x, y + 3, w, h, "#000000", r, 'fill-opacity="0.28"') + uR(x, y, w, h, U.panel, r, `stroke="${U.line}" stroke-width="1"`);
const uTape = (cx, cy, t, s) => { const w = String(t).length * s * 0.62 + 18, h = s * 1.55; return `<g transform="rotate(-2 ${at2(cx)} ${at2(cy)})">${uR(cx - w / 2, cy - h / 2, w, h, U.tape, 2)}<text x="${at2(cx)}" y="${at2(cy + s * 0.36)}" text-anchor="middle" font-size="${at2(s)}" fill="${U.ink}" font-family="Permanent Marker, Comic Sans MS, cursive">${esc(t)}</text></g>`; };
// tombol gaya perangkat: muka di atas bibir 3 px
function uKey(x, y, w, h, label, { kind = "accent", icon = null, price = null, size = 15, sub = null } = {}) {
  const st = { accent: [U.accent, U.lip, U.ink], dark: [U.raised, U.well, U.text], off: [U.well, U.well, U.muted], good: ["#2F4A36", "#243A2A", U.good] }[kind], wl = tw(label, size), wp = price !== null ? 8 + 15 + 3 + tw(price, size) : 0, wi = icon ? 18 + 6 : 0;
  let s = uR(x, y, w, h, st[1], 8) + uR(x, y, w, h - (kind === "off" ? 0 : 3), st[0], 8, kind === "off" ? `stroke="${U.line}" stroke-width="1"` : ""), cx = x + (w - wl - wp - wi) / 2;
  const by = y + (h - 3) / 2 + size * 0.36 - (sub ? 6 : 0);
  if (icon) { s += uI(icon, cx, y + (h - 3) / 2 - 9 - (sub ? 6 : 0), 18, st[2], 2.4); cx += wi; }
  s += uT(cx, by, label, size, st[2], { b: true });
  if (price !== null) s += uP(cx + wl + 8, by - size * 0.82, 15, kind === "accent" ? U.ink : kind === "off" ? U.muted : U.accent) + uT(cx + wl + 26, by, price, size, st[2], { b: true });
  if (sub) s += uT(x + w / 2, by + 13, sub, 11, st[2] === U.ink ? U.ink : U.muted, { a: "middle" });
  return s;
}
// gambar barang di atas sumur krem; meja putar menandakan model berputar pelan
function uPic(id, x, y, w, h, { spin = false, r = 8 } = {}) {
  const q = itemOf(id), prims = itemModel(q), pw = w * K, ph = h * K, view = id === "rug_round" ? "q34hi" : id === "poster_band" ? "q34store" : "q34";
  const cam = orthoCam(view, prims, pw, ph, { pad: 12 * K, top: (spin ? 14 : 7) * K, bottom: (spin ? 24 : 8) * K });
  let s = uR(x, y, w, h, q.soon ? U.faceShade : U.face, r);
  if (spin) s += `<ellipse cx="${at2(x + w / 2)}" cy="${at2(y + h - 17)}" rx="${at2(Math.min(w * 0.36, 78))}" ry="${at2(8)}" fill="${U.faceShade}" stroke="#C9B48F" stroke-width="1"/>`;
  s += `<g transform="translate(${at2(x)} ${at2(y)})">${renderScene(prims, cam, { line: 0.6 })}</g>`;
  if (spin) s += uI("spin", x + w - 24, y + h - 24, 16, U.inkMuted, 2);
  return s;
}
// keadaan: buy, needed, short, locked, owned, bought, soon
function stateOf(id, me) {
  const q = itemOf(id), n = me.owned?.[id] ?? 0;
  if (q.soon) return "soon";
  if (me.bought === id) return "bought";
  if (q.once && n) return "owned";
  if (q.rep > me.rep) return "locked";
  if (priceOf(id, me) > me.cash) return "short";
  return me.needed?.includes(id) ? "needed" : "buy";
}
const GROWTH = { mixer_2ch: 1.3, mixer_4ch: 1.3, speaker_small: 1.3, power_strip_4: 1.3, xlr_premium: 1, ts_premium: 1, poster_band: 1.2, rug_round: 1.2, lamp_floor: 1.2 };
const priceOf = (id, me) => me.price?.[id] ?? Math.floor(itemOf(id).price * (GROWTH[id] ?? 1.25) ** (me.owned?.[id] ?? 0) + 0.5);
function uBadge(x, y, st) {
  const B = { needed: ["alert", "Needed", U.accent, U.ink], locked: ["lock", "Locked", U.panel, U.warn], owned: ["check", "Owned", "#2F4A36", U.good], bought: ["check", "Bought", "#2F4A36", U.good], soon: ["clock", "Coming soon", U.panel, U.muted] }[st];
  if (!B) return "";
  const w = tw(B[1], 11) + 27;
  return uR(x, y, w, 19, B[2], 9.5) + uI(B[0], x + 5, y + 3.5, 12, B[3], 2.8) + uT(x + 20, y + 13.4, B[1], 11, B[3], { b: true });
}
function uAction(x, y, w, h, id, st, me) {
  const q = itemOf(id), p = priceOf(id, me);
  if (st === "short") return uKey(x, y, w, h, `Need ${cash(p - me.cash)} more`, { kind: "off", icon: "alert", size: 13 });
  if (st === "locked") return uKey(x, y, w, h, `Reputation ${me.rep}/${q.rep}`, { kind: "off", icon: "lock", size: 13 });
  if (st === "owned") return uKey(x, y, w, h, "Owned", { kind: "good", icon: "check", size: 14 });
  if (st === "bought") return uKey(x, y, w, h, "Bought", { kind: "good", icon: "check", size: 14 });
  if (st === "soon") return uKey(x, y, w, h, "Coming soon", { kind: "off", icon: "clock", size: 13 });
  return uKey(x, y, w, h, "Buy", { price: cash(p) });
}
const subOf = (id, st, me) => { const n = me.owned?.[id] ?? 0, q = itemOf(id); return st === "needed" ? "For your first client" : st === "short" ? `Price ${cash(priceOf(id, me))}` : st === "locked" ? `Price ${cash(priceOf(id, me))}` : st === "soon" ? "In a later update" : st === "owned" ? "Used on every cable" : st === "bought" ? (q.once ? "Used on every cable" : `You own ${n}`) : `You own ${n}`; };
const subCol = (st) => (st === "needed" ? U.accent : st === "short" ? U.bad : st === "bought" ? U.good : U.muted);
const fitName = (t, w, s) => { let v = s; while (tw(t, v) > w && v > 10) v -= 0.5; return v; };
// kartu kisi
function gridCard(x, y, w, h, id, me, stIn) {
  const st = stIn ?? stateOf(id, me), q = itemOf(id), big = h > 200, ih = big ? h - 158 : h - 95;
  let s = uR(x, y, w, h, U.raised, 10, st === "needed" ? `stroke="${U.accent}" stroke-width="2"` : "") + uPic(id, x + 6, y + 6, w - 12, ih, { spin: big, r: 7 }) + uBadge(x + 10, y + 10, st);
  let ty = y + ih + 6 + 16;
  s += uT(x + 8, ty, q.name, fitName(q.name, w - 16, 13.5), U.text, { b: true });
  if (big) { wrapText(q.use ?? "Not for sale yet.", Math.floor((w - 16) / 5.6)).slice(0, 2).forEach((l, i) => (s += uT(x + 8, ty + 17 + i * 14, l.trim(), 11.5, U.muted))); ty += 17 + 14 + 6; }
  s += uT(x + 8, ty + 14.5, subOf(id, st, me), 11.5, subCol(st));
  return s + uAction(x + 6, y + h - 50, w - 12, 44, id, st, me);
}
const uClose = (x, y) => uR(x, y, 44, 44, U.raised, 8) + uI("close", x + 12, y + 12, 20, U.text, 2.4);
// kartu barang besar: mendatar di HP, tegak di desktop
function itemCard(x, y, id, me, { tall = false, st: stIn } = {}) {
  const st = stIn ?? stateOf(id, me), q = itemOf(id);
  if (!tall) {
    const w = 456, h = 136;
    let s = uPanel(x, y, w, h) + uPic(id, x + 8, y + 8, 138, h - 16, { spin: true }) + uBadge(x + 13, y + 13, st) + uT(x + 158, y + 27, q.name, fitName(q.name, 236, 18), U.text, { b: true });
    wrapText(q.use ?? "Not for sale yet.", 40).slice(0, 2).forEach((l, i) => (s += uT(x + 158, y + 46 + i * 16, l.trim(), 13, U.muted)));
    s += uT(x + 158, y + h - 26, subOf(id, st, me), 13, subCol(st));
    return s + uClose(x + w - 50, y + 6) + uAction(x + w - 158, y + h - 52, 150, 44, id, st, me);
  }
  const w = 264, h = 376;
  let s = uPanel(x, y, w, h) + uPic(id, x + 10, y + 10, w - 20, 186, { spin: true }) + uBadge(x + 16, y + 16, st) + uClose(x + w - 58, y + 14) + uT(x + 14, y + 222, q.name, fitName(q.name, w - 28, 19), U.text, { b: true });
  wrapText(q.use ?? "Not for sale yet.", 42).slice(0, 2).forEach((l, i) => (s += uT(x + 14, y + 243 + i * 17, l.trim(), 13, U.muted)));
  s += uT(x + 14, y + 302, subOf(id, st, me), 13, subCol(st));
  return s + uAction(x + 10, y + h - 56, w - 20, 46, id, st, me);
}
// panel section dengan tab
// desktop: tab mendatar dengan nama
function secPanel(x, y, w, secN, me, { desk = true } = {}) {
  const items = ITEMS.filter((q) => q.sec === secN), cols = desk ? 4 : 3, gap = 8, pad = 8, cw = (w - 2 * pad - gap * (cols - 1)) / cols, chh = desk ? 262 : 151, rows = desk ? 1 : 2, h = pad + 44 + pad + rows * chh + (rows - 1) * gap + pad;
  let s = uPanel(x, y, w, h), tx = x + pad;
  for (const q of STORE_SEC) {
    const on = q.n === secN, label = on || desk, ww = label ? tw(q.name, desk ? 12 : 13) + (desk ? 37 : 36) : 41;
    s += uR(tx, y + pad, ww, 44, on ? U.face : U.well, 8) + (on ? uR(tx + 8, y + pad + 39, ww - 16, 3, C[q.acc], 1.5) : "") + uI(SEC_ICON[q.n], tx + (label ? 7 : 11), y + pad + 12.5, 19, on ? U.ink : U.muted, 2);
    if (label) s += uT(tx + (desk ? 28 : 30), y + pad + 27, q.name, desk ? 12 : 13, on ? U.ink : U.muted, { b: true });
    tx += ww + (desk ? 4 : 3);
  }
  s += uClose(x + w - pad - 44, y + pad);
  items.forEach((q, i) => (s += gridCard(x + pad + (i % cols) * (cw + gap), y + pad + 44 + pad + Math.floor(i / cols) * (chh + gap), cw, chh, q.id, me)));
  return { s, h, tabsEnd: tx };
}
function secPanelPhone(x, y, secN, me) {
  const items = ITEMS.filter((q) => q.sec === secN), w = 482, h = 370, gx = x + 60, cw = (w - 60 - 8 - 12) / 3, chh = 150, sec = STORE_SEC[secN - 1];
  let s = uPanel(x, y, w, h);
  const th = 48, t0 = y + (h - 7 * th - 6 * 2) / 2;
  STORE_SEC.forEach((q, i) => { const on = q.n === secN, ty = t0 + i * (th + 2); s += uR(x + 8, ty, 44, th, on ? U.face : U.well, 8) + (on ? uR(x + 8, ty + 8, 4, th - 16, C[q.acc], 2) : "") + uI(SEC_ICON[q.n], x + 19.5, ty + 13, 22, on ? U.ink : U.muted, 2); });
  s += uT(gx + 2, y + 35, sec.name, 18, U.text, { b: true });
  const c = cash(me.cash), r = String(me.rep), wp = tw(c, 15) * 1.08 + tw(r, 15) * 1.08 + 74, px = x + w - 60 - wp;
  s += uR(px, y + 8, wp, 44, U.well, 8) + uP(px + 9, y + 21, 17) + uT(px + 31, y + 35.5, c, 15, U.text, { b: true }) + uS(px + 31 + tw(c, 15) * 1.08 + 10, y + 21, 16) + uT(px + 31 + tw(c, 15) * 1.08 + 30, y + 35.5, r, 15, U.text, { b: true });
  s += uClose(x + w - 52, y + 8);
  items.forEach((q, i) => (s += gridCard(gx + (i % 3) * (cw + 6), y + 58 + Math.floor(i / 3) * (chh + 6), cw, chh, q.id, me)));
  return { s, w, h };
}
// HUD tetap: ikon Roblox, dompet, tombol kanan
const thumbStore = () => storeShell({}).concat([]);
let THUMB = null;
function uTile(x, y, w, label, kind, { hot = false } = {}) {
  const h = 78;
  let s = uR(x, y, w, h, U.well, 10) + uR(x, y, w, h - 3, U.panel, 10, `stroke="${hot ? U.accent : U.line}" stroke-width="${hot ? 2.5 : 1}"`) + uR(x + 7, y + 7, w - 14, 44, kind === "store" ? "#BFD3D8" : U.faceShade, 6);
  const pw = (w - 14) * K, ph = 44 * K;
  if (kind === "store") { THUMB ??= storeShell({}).filter((p) => !/Jalan|Tanah|Halaman|Marka|teleport|Tiang lampu|Lampu \(|Pot|Tanaman/.test(p.part)); s += `<g transform="translate(${at2(x + 7)} ${at2(y + 7)})">${renderScene(THUMB, orthoCam("q34store", THUMB, pw, ph, { pad: 5 * K, top: 3 * K, bottom: 2 * K }), { line: 0.4 })}</g>`; }
  if (kind === "home") s += uI("home", x + w / 2 - 15, y + 13, 31, U.ink, 2);
  if (kind === "clients") { const m = storeAvatar(32, 0, C.P11, C.P02).filter((p) => !/Kaki/.test(p.part)); s += `<g transform="translate(${at2(x + 7)} ${at2(y + 7)})">${renderScene(m, orthoCam("q34", m, pw, ph, { pad: 4 * K, top: 5 * K, bottom: 2 * K }), { line: 0.5 })}</g>`; }
  return s + uT(x + w / 2, y + 66, label, fitName(label, w - 8, 13), U.text, { b: true, a: "middle" });
}
function hud(W, phone, me, { mode = "studio", hot = false, wallet = true } = {}) {
  const L = phone ? 58 : 16, Rr = W - (phone ? 47 : 16), y = 14;
  let s = `<circle cx="${at2(L + 22)}" cy="${at2(y + 22)}" r="${at2(22)}" fill="#000000" fill-opacity="0.6"/><rect x="${at2(L + 14)}" y="${at2(y + 14)}" width="${at2(16)}" height="${at2(16)}" rx="${at2(3)}" fill="#FFFFFF" transform="rotate(14 ${at2(L + 22)} ${at2(y + 22)})"/>` + uR(L + 52, y, 92, 44, "#000000", 22, 'fill-opacity="0.6"');
  for (const d of [-6, 0, 6]) s += uR(L + 65, y + 21 + d, 20, 2.4, "#FFFFFF", 1);
  s += `<path d="M ${at2(L + 109)} ${at2(y + 13)} h ${at2(20)} v ${at2(14)} h ${at2(-7)} l ${at2(-4)} ${at2(5)} l ${at2(-4)} ${at2(-5)} h ${at2(-5)} Z" fill="none" stroke="#FFFFFF" stroke-width="${at2(2)}" stroke-linejoin="round"/>`;
  const c = cash(me.cash), r = String(me.rep), wc = tw(c, 18) * 1.08, wr = tw(r, 18) * 1.08, ww = 14 + 20 + 7 + wc + 13 + 1 + 12 + 20 + 6 + wr + 14, x = Rr - ww;
  if (wallet) s += uPanel(x, y, ww, 44) + uP(x + 13, y + 12, 20) + uT(x + 41, y + 28.5, c, 18, U.text, { b: true }) + uR(x + 41 + wc + 12, y + 12, 1, 20, U.line) + uS(x + 41 + wc + 24, y + 12, 19) + uT(x + 41 + wc + 50, y + 28.5, r, 18, U.text, { b: true });
  const tx = Rr - 84;
  if (mode === "studio") s += uTile(tx, 70, 84, "Clients", "clients") + uTile(tx, 156, 84, "Music Store", "store", { hot }) + uKey(tx, 242, 84, 44, "Wire", { kind: "dark", icon: "cable" });
  if (mode === "store") s += uTile(tx, 70, 84, "Clients", "clients") + uTile(tx, 156, 84, "Back to studio", "home", { hot });
  if (phone) s += `<g fill="#FFFFFF"><circle cx="132" cy="312" r="54" fill-opacity="0.12" stroke="#FFFFFF" stroke-opacity="0.4" stroke-width="1.5"/><circle cx="132" cy="312" r="23" fill-opacity="0.75"/><circle cx="736" cy="336" r="36" fill-opacity="0.14" stroke="#FFFFFF" stroke-opacity="0.4" stroke-width="1.5"/></g><polyline points="727,337 736,328 745,337" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>`;
  return s;
}
// latar 3D
function studioPrims(gear) {
  const p = [box("Lantai studio", C.P13, [-14, -0.2, -12], [14, 0, 14]), box("Dinding studio", C.P12, [-14, 0, -12.5], [14, 9, -12]), box("Dinding studio", C.P12, [-14.5, 0, -12], [-14, 9, 14]), box("Dinding studio", C.P12, [14, 0, -12], [14.5, 9, 14]), box("Plint studio", C.P15, [-14, 0, -12], [14, 0.6, -11.9])];
  p[0].decal = [{ n: [0, 1, 0], color: C.P02, op: 0.5, w: 0.05, lines: [...[-10, -6, -2, 2, 6, 10].map((x) => [[x, 0.01, -12], [x, 0.01, 14]]), ...[-8, -4, 0, 4, 8, 12].map((z) => [[-14, 0.01, z], [14, 0.01, z]])] }];
  for (const x of [-9, -3, 3, 9]) p.push(box("Panel akustik", C.P14, [x - 1.6, 4, -12], [x + 1.6, 7.4, -11.7]));
  for (const x of [-4, 5]) p.push(box("Papan meja studio", C.P05, [x - 2.2, 2.7, -9.6], [x + 2.2, 2.95, -7.4]), ...[[-2, -9.4], [2, -9.4], [-2, -7.6], [2, -7.6]].map(([a, z]) => box("Kaki meja studio", C.P01, [x + a - 0.12, 0, z - 0.12], [x + a + 0.12, 2.7, z + 0.12])));
  if (gear) p.push(...placeP(mixer2Tier(1), [-4, 2.95, -8.5]), ...placeP(speakerTier(1), [10, 0, -8]), ...placeP(acousticTier(1), [2.2, 0, -5]), ...placeP(powerTier(1), [0.4, 0, -7.6]), ...placeP(standTier(1), [-3.4, 0, -4.6]), ...placeP(micTier(1), [-3.4, 2.75, -4.6]));
  p.push(...placeP(storeAvatar(32, 0, C.P14, C.P01), [-6.6, 0, 1.6]));
  return p;
}
const BG = {};
function bg(kind, w, h) {
  const key = `${kind}/${w}`; if (BG[key]) return BG[key];
  let prims, cam, tags = null;
  if (kind.startsWith("studio")) { prims = studioPrims(kind === "studio+"); cam = perspCam([-0.6, 8.2, 14], [0.4, 3, -7], 58, w, h); }
  else if (kind === "front") { prims = storeFull(false).filter((p) => !/avatar/.test(p.part)).concat(avatarAt(32, 6, 0, C.P14, C.P01)); cam = perspCam(wpos(32, 9.6, -9.5), wpos(32, 9.4, 14), 66, w, h); }
  else { const n = +kind, me = n === 1 ? avatarAt(16.6, 29, 90, C.P14, C.P01) : avatarAt(32, 50.5, 0, C.P14, C.P01); prims = [...INTERIOR(true), ...me]; cam = n === 1 ? perspCam(wpos(29.6, 8, 30.4), wpos(5, 5.1, 31.6), 56, w, h) : perspCam(wpos(32, 8, 38), wpos(32, 4.6, 59), 58, w, h); storeInterior(); tags = (opt) => tagsFor(cam, ITEMS.filter((q) => q.sec === n).map((q) => q.id), opt); }
  return (BG[key] = { svg: `<rect width="${w}" height="${h}" fill="#CFE0E5"/>` + renderScene(prims, cam, { line: 0.7 }), tags });
}
const UI_SIZES = [["phone", 844, 390, 1], ["desktop", 1366, 768, 1.2]];
function uiScreens(size, w, h, k) {
  const phone = size === "phone", W = w / k, H = h / k, out = {}, dim = (o) => `<rect width="${w}" height="${h}" fill="#141318" fill-opacity="${o}"/>`;
  const start = { cash: 400, rep: 0, owned: {}, needed: ["guitar_acoustic", "mic_dynamic", "mixer_2ch", "speaker_small", "power_strip_4"] };
  const after = { ...start, cash: 300, owned: { guitar_acoustic: 1 }, needed: start.needed.slice(1), bought: "guitar_acoustic" };
  const wt = { rep: 0, k };
  K = k;
  const cx = W / 2, cardX = phone ? 200 : W - 16 - 84 - 12 - 264, cardY = phone ? H - 136 - 10 : 118;
  const note = (t, s) => { const ww = tw(t, 13.5) + 44; return uPanel(cx - ww / 2, phone ? 66 : 18, ww, 40, 10) + uI("check", cx - ww / 2 + 13, (phone ? 66 : 18) + 11, 18, U.good, 3) + uT(cx - ww / 2 + 37, (phone ? 66 : 18) + 25, t, 13.5, U.text, { b: true }); };
  out["1 Tombol Music Store"] = bg("studio", w, h).svg + hud(W, phone, start, { hot: true });
  out["2 Transisi pindah"] = `<rect width="${w}" height="${h}" fill="${U.panel}"/>` + uR(0, H / 2 - 54, W, 3, U.accent) + uR(0, H / 2 + 51, W, 3, U.accent) + uTape(cx, H / 2 - 8, "Music Store", 34) + [0, 1, 2, 3, 4, 5, 6].map((i) => uR(cx - 45 + i * 14, H / 2 + 36 - [5, 9, 14, 10, 6, 4, 3][i], 6, [5, 9, 14, 10, 6, 4, 3][i], i < 4 ? U.accent : U.line, 2)).join("");
  out["3 Tiba di depan toko"] = bg("front", w, h).svg + hud(W, phone, start, { mode: "store" });
  const b1 = bg("1", w, h);
  out["4 Menjelajah section"] = b1.svg + b1.tags(wt) + hud(W, phone, start, { mode: "store" }) + uKey(cx - 86, H - 58, 172, 46, "Browse Guitars", { kind: "dark", icon: "guitar" });
  out["5 Kartu barang"] = b1.svg + dim(0.18) + hud(W, phone, start, { mode: "store" }) + itemCard(cardX, cardY, "guitar_acoustic", start, { tall: !phone });
  if (phone) {
    const P = secPanelPhone(206, (H - 370) / 2, 3, start);
    if (206 + P.w > 700 || P.h + 8 > H) throw new Error(`Panel HP keluar batas: ${206 + P.w} ${P.h}`);
    out["6 Panel section"] = bg("3", w, h).svg + dim(0.42) + hud(W, phone, start, { mode: "store", wallet: false }) + P.s;
  } else {
    const probe = secPanel(0, 0, 760, 3, start);
    if (probe.tabsEnd > 760 - 8 - 44) throw new Error(`Tab panel desktop tidak muat: ${probe.tabsEnd}`);
    out["6 Panel section"] = bg("3", w, h).svg + dim(0.42) + hud(W, phone, start, { mode: "store" }) + secPanel((W - 116 - 760) / 2 + 8, (H - probe.h) / 2 + 20, 760, 3, start).s;
  }
  out["7 Berhasil dibeli"] = b1.svg + dim(0.18) + hud(W, phone, after, { mode: "store" }) + note("Acoustic Guitar bought. Place it in your studio.") + itemCard(cardX, cardY, "guitar_acoustic", after, { tall: !phone });
  const done = { cash: 40, rep: 0, owned: Object.fromEntries(start.needed.map((id) => [id, 1])) };
  out["8 Kembali ke studio"] = bg("studio+", w, h).svg + hud(W, phone, done);
  K = 1;
  return out;
}
const slug = (t) => t.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
const STATE_LIST = [["buy", "Bisa dibeli", "poster_band", {}], ["needed", "Dibutuhkan klien pertama", "guitar_acoustic", { needed: ["guitar_acoustic"] }], ["short", "Cash kurang", "speaker_small", { cash: 55 }], ["locked", "Terkunci Reputation", "guitar_basic", {}], ["owned", "Sudah dimiliki (kabel premium)", "xlr_premium", { owned: { xlr_premium: 1 }, rep: 5 }], ["bought", "Berhasil dibeli", "mic_dynamic", { owned: { mic_dynamic: 1 } }], ["soon", "Coming soon", "drums", {}]];
function storeStatesSheet() {
  const N = "Music Store — UI: keadaan kartu, label, dan tombol";
  titlePart(N, "Setiap keadaan dibedakan dengan ikon + teks, bukan warna saja · teks UI bahasa Inggris · gambar barang = ViewportFrame berisi model T2 yang berputar pelan");
  const me0 = { cash: 400, rep: 3, owned: {} };
  K = 1.2;
  let s = `<rect width="1872" height="410" rx="10" fill="#E3D3B6"/><text x="16" y="28" font-size="14" font-weight="700" fill="${INK}" ${FONT}>KARTU KISI · desktop 1366 × 768</text>`;
  STATE_LIST.forEach(([st, lab, id, ex], i) => { const x = 16 + i * 264; s += `<text x="${x}" y="58" font-size="13" fill="${INK}" ${FONT}>${esc(lab)}</text>` + gridCard(x / K, 70 / K, 206, 262, id, { ...me0, ...ex }, st); });
  part(N, "Kartu kisi desktop", 24, 96, 1872, 410, s);
  K = 1;
  s = `<rect width="1872" height="240" rx="10" fill="#E3D3B6"/><text x="16" y="28" font-size="14" font-weight="700" fill="${INK}" ${FONT}>KARTU KISI · HP 844 × 390 (ukuran asli)</text>`;
  STATE_LIST.forEach(([st, lab, id, ex], i) => { const x = 16 + i * 264; s += `<text x="${x}" y="56" font-size="13" fill="${INK}" ${FONT}>${esc(lab)}</text>` + gridCard(x, 68, 149, 151, id, { ...me0, ...ex }, st); });
  part(N, "Kartu kisi HP", 24, 518, 1872, 240, s);
  s = `<rect width="1872" height="660" rx="10" fill="#E3D3B6"/><text x="16" y="28" font-size="14" font-weight="700" fill="${INK}" ${FONT}>KARTU BARANG · HP (ukuran asli)</text>`;
  STATE_LIST.forEach(([st, lab, id, ex], i) => { const x = 16 + (i % 2) * 480, y = 66 + Math.floor(i / 2) * 150; void lab; s += itemCard(x, y, id, { ...me0, ...ex }, { st }); });
  s += itemCard(496, 66 + 3 * 150, "mixer_4ch", { cash: 612400, rep: 24, owned: { mixer_4ch: 28 }, price: { mixer_4ch: 620320 } });
  s += `<text x="16" y="52" font-size="12.5" fill="${INK}" ${FONT}>Kanan bawah: contoh harga 6 digit.</text>`;
  K = 1.2;
  s += `<text x="1000" y="28" font-size="14" font-weight="700" fill="${INK}" ${FONT}>KARTU BARANG · desktop</text>`;
  s += itemCard(1000 / K, 52 / K, "guitar_acoustic", { ...me0, needed: ["guitar_acoustic"] }, { tall: true }) + itemCard(1340 / K, 52 / K, "amp_basic", me0, { tall: true });
  K = 1;
  ["Tegak di desktop, mendatar di HP supaya", "joystick dan tombol lompat tetap bebas.", "", "Muncul saat pemain ≤ 6 stud dari pajangan", "atau mengetuk barangnya."].forEach((l, i) => (s += `<text x="1000" y="${550 + i * 19}" font-size="13" fill="${INK}" ${FONT}>${esc(l)}</text>`));
  part(N, "Kartu barang", 24, 770, 1872, 660, s);
  s = `<rect width="1872" height="250" rx="10" fill="#C9B48F"/><text x="16" y="28" font-size="14" font-weight="700" fill="${INK}" ${FONT}>LABEL HARGA DI DUNIA 3D (BillboardGui)</text>`;
  [["guitar_acoustic", {}, "Bisa dibeli"], ["guitar_basic", {}, "Terkunci"], ["xlr_premium", { owned: ["xlr_premium"], rep: 5 }, "Sudah dimiliki"], ["bass", {}, "Belum dijual"]].forEach(([id, o, lab], i) => (s += worldTag(id, 100 + i * 170, 120, { rep: 3, ...o, k: 1.2 }) + `<text x="${100 + i * 170}" y="146" text-anchor="middle" font-size="12.5" fill="${INK}" ${FONT}>${lab}</text>`));
  ["Ukuran piksel tetap, jadi teksnya sama besar dari 2 sampai 12 stud (12 px di HP, 14 px di desktop).", "Memudar di 12–24 stud, hilang di atas 24. Sembunyi saat kartu atau panel terbuka."].forEach((l, i) => (s += `<text x="16" y="${190 + i * 20}" font-size="13" fill="${INK}" ${FONT}>${l}</text>`));
  s += `<text x="800" y="28" font-size="14" font-weight="700" fill="${INK}" ${FONT}>TOMBOL TELEPORT DI HUD (menggantikan tombol Shop)</text>`;
  K = 1.4;
  [["Music Store", "store", false, "Di studio"], ["Music Store", "store", true, "Tahap tutorial: beli alat"], ["Back to studio", "home", false, "Di toko"]].forEach(([l, kd, hot, lab], i) => (s += uTile((820 + i * 190) / K, 52 / K, 84, l, kd, { hot }) + `<text x="${820 + i * 190 + 59}" y="184" text-anchor="middle" font-size="12.5" fill="${INK}" ${FONT}>${lab}</text>`));
  K = 1;
  s += `<text x="1400" y="28" font-size="14" font-weight="700" fill="${INK}" ${FONT}>TOMBOL</text>` + uKey(1400, 52, 170, 46, "Browse Guitars", { kind: "dark", icon: "guitar" }) + uKey(1590, 52, 130, 44, "Buy", { price: "100" }) + uKey(1400, 116, 170, 44, "Need 35 more", { kind: "off", icon: "alert", size: 13 }) + uKey(1590, 116, 150, 44, "Reputation 3/8", { kind: "off", icon: "lock", size: 13 });
  s += `<text x="1400" y="190" font-size="13" fill="${INK}" ${FONT}>Semua tombol setinggi 44 px atau lebih di HP.</text><text x="1400" y="210" font-size="13" fill="${INK}" ${FONT}>Browse muncul saat pemain berada di zona section.</text>`;
  part(N, "Label dan tombol", 24, 1442, 1872, 250, s);
  return { N, H: 1442 + 250 + 24 };
}
function storeFlowSheet(phone) {
  const N = "Music Store — alur belanja";
  titlePart(N, "Tekan teleport → tiba di depan toko → pilih section → beli → Back to studio · contoh pemain baru dengan 400 Cash");
  const S = 0.72, w = 844 * S, h = 390 * S, g = 24, cap = 78, uid = (svg, k) => svg.replace(/(id="|url\(#)([a-z0-9]+)/g, `$1f${k}$2`);
  const steps = [["1 Tombol Music Store", "Di studio, tekan \"Music Store\"", "Berjalan kaki juga bisa: 10 sampai 44 detik."], ["2 Transisi pindah", "Transisi 0,5 detik", "Tutup 0,2 dtk, pindah, buka 0,3 dtk. Input dikunci selama itu."], ["3 Tiba di depan toko", "Tiba di titik teleport", "Menghadap pintu. Tombol berubah menjadi \"Back to studio\"."], ["4 Menjelajah section", "Masuk ke sebuah section", "Label harga muncul. \"Browse Guitars\" membuka panel."], ["6 Panel section", "Pilih lewat panel", "Tab untuk pindah section tanpa berjalan."], ["5 Kartu barang", "atau dekati satu barang", "Kartu besar dengan gambar, kegunaan, harga, dan Buy."], ["7 Berhasil dibeli", "Beli", "Server yang memutuskan. Kartu, dompet, dan pesan diperbarui."], ["8 Kembali ke studio", "\"Back to studio\"", "Kelima alat terbeli (sisa 40 Cash) dan sudah dipasang."]];
  steps.forEach(([key, t, d], i) => {
    const c = i % 3, r = Math.floor(i / 3), x = 24 + c * (w + g), y = 96 + r * (h + cap + 14), id = `flw${i}`;
    let s = `<defs><clipPath id="${id}"><rect width="${f2(w)}" height="${f2(h)}" rx="10"/></clipPath></defs><g clip-path="url(#${id})"><g transform="scale(${S})">${uid(phone[key], i)}</g></g><rect width="${f2(w)}" height="${f2(h)}" rx="10" fill="none" stroke="${INK}" stroke-width="1.5"/>`;
    s += `<circle cx="16" cy="${f2(h + 26)}" r="14" fill="${INK}"/><text x="16" y="${f2(h + 31)}" text-anchor="middle" font-size="14" font-weight="700" fill="#FFFFFF" ${FONT}>${i + 1}</text><text x="40" y="${f2(h + 31)}" font-size="16" font-weight="700" fill="${INK}" ${FONT}>${esc(t)}</text><text x="40" y="${f2(h + 53)}" font-size="13" fill="${MUTED}" ${FONT}>${esc(d)}</text>`;
    part(N, `${i + 1} ${t}`, x, y, Math.round(w), Math.round(h + cap), s);
  });
  const y = 96 + 2 * (h + cap + 14);
  textCell(N, "Aturan alur", 24 + 2 * (w + g), Math.round(y), Math.round(w), Math.round(h), "ATURAN", ["Contoh: langkah 7 baru satu alat; langkah 8 setelah kelimanya.", "Teleport ditolak saat pemain memegang kabel: pesan \"Finish or drop the cable first.\"", "Klien yang sedang bermain tidak terganggu. Banner lagu tetap tampil di toko.", "Setelah beli, kartu menulis Bought 1,5 detik, lalu kembali ke Buy dengan harga berikutnya.", "Saat 5 alat pertama lengkap, tombol \"Back to studio\" diberi garis Amber.", "Harga, syarat, dan jumlah selalu dihitung server; layar hanya menampilkan.", "Bila pemain menjauh lebih dari 10 stud, kartu barang menutup sendiri."]);
  return { N, H: Math.round(y + h + cap + 24) };
}
function storeUiWrite() {
  let phone;
  for (const [size, w, h, k] of UI_SIZES) {
    const scr = uiScreens(size, w, h, k);
    if (size === "phone") phone = scr;
    for (const [n, s] of Object.entries(scr)) write(`music-store/ui/${size}_${slug(n)}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${s}</svg>`);
  }
  for (const [f, r] of [["store_ui_states", storeStatesSheet()], ["store_flow", storeFlowSheet(phone)]]) write(`music-store/${f}.svg`, composeSheet(r.N, 1920, r.H));
}

// ================================================================ M2 — Band Room (HANDOFF_ART2D_M2.md, gelombang B). Gerbang 1: SM_DrumKit dan SM_Bass
// Tier alat M2 mulai dari T3 (D11). Lembar orthografik memakai T3. Titik port sama di semua tier.
const rotXAt = (prims, deg, o) => {
  const c = Math.cos(rad(deg)), s = Math.sin(rad(deg)), rv = (v) => [v[0], v[1] * c - v[2] * s, v[1] * s + v[2] * c], tr = (v) => add(rv(sub(v, o)), o);
  return prims.map((p) => { const faces = p.faces.map((f) => ({ n: rv(f.n), pts: f.pts.map(tr) })); return { ...p, c: tr(p.c), faces, sepFaces: p.sepFaces ? p.sepFaces.map((sf) => faces[p.faces.indexOf(sf)]) : undefined }; });
};
// ---------------------------------------------------------------- drum kit
// Muka depan (+Z) = sisi penonton. Pemain duduk di belakang (−Z) menghadap +Z, jadi hi-hat ada di +X dan floor tom di −X.
const DK_Z = 0.52; // geser supaya pivot tepat di tengah tapak
const DRUM_PORTS = [
  { id: "kick", connector: "XLR", signal: "MIC", p: [0.44, 0.42, 1.2 + DK_Z], n: [0, 0, 1] },
  { id: "snare", connector: "XLR", signal: "MIC", p: [1.5, 1.7, -0.36 + DK_Z], n: [1, 0, 0] },
  { id: "overhead", connector: "XLR", signal: "MIC", p: [-0.3, 3.56, -0.35 + DK_Z], n: [0, 1, 0] },
];
function drumKit(t = 3) {
  const T5 = t === 5, seg = T5 ? 6 : 12, sh = T5 ? C.P00 : C.P14, hoop = C.P03, head = T5 ? C.P01 : C.P15, cym = T5 ? C.P03 : C.P08, metal = T5 ? C.P03 : C.P02, p = [], ph = T5 ? 0 : 0.5;
  const drum = (name, [x, y, z], r, h) => [
    cyl(`${name}: ring bawah`, hoop, { base: [x, y, z], len: 0.07, r0: r + 0.035, seg, phase: ph }), cyl(`${name}: tabung`, sh, { base: [x, y + 0.07, z], len: h - 0.14, r0: r, seg, phase: ph }),
    cyl(`${name}: ring atas`, hoop, { base: [x, y + h - 0.07, z], len: 0.07, r0: r + 0.035, seg, phase: ph }), cyl(`${name}: kulit`, head, { base: [x, y + h, z], len: 0.02, r0: r - 0.03, seg, phase: ph }),
  ];
  const band2 = (name, [x, y, z], r, g) => Array.from({ length: seg }, (_, i) => { const q = (k) => { const a = ((k + ph) / seg) * 2 * Math.PI; return [x + (r + 0.05) * Math.cos(a), y, z + (r + 0.05) * Math.sin(a)]; }; return glowBeam(name, g, q(i), q(i + 1), 0.045); });
  const stand = (name, [x, z], top, spread = 0.42, turn = 90) => [
    cyl(`${name}: tiang`, metal, { base: [x, 0.36, z], len: top - 0.36, r0: 0.04, seg: 6 }),
    ...[0, 120, 240].map((d) => beam(`${name}: kaki`, metal, [x, 0.42, z], [x + spread * Math.cos(rad(d + turn)), 0.02, z + spread * Math.sin(rad(d + turn))], 0.05)),
  ];
  const cymbal = (name, [x, y, z], r) => [cyl(name, cym, { base: [x, y, z], len: 0.06, r0: r, r1: r * 0.3, seg: T5 ? 8 : 14 }), cyl(`${name}: bel`, cym, { base: [x, y + 0.06, z], len: 0.05, r0: r * 0.22, r1: r * 0.12, seg: 6 })];
  const mic = (name, tail, tip, arm) => [beam(`Mic ${name}: badan`, C.P01, tail, add(tail, mul(sub(tip, tail), 0.62)), 0.1), beam(`Mic ${name}: kepala`, C.P03, add(tail, mul(sub(tip, tail), 0.62)), tip, 0.13), beam(`Mic ${name}: lengan`, metal, arm[0], arm[1], 0.04)];

  // bass drum
  p.push(cyl("Bass drum: ring belakang", hoop, { axis: "z", base: [0, 0.9, -0.2], len: 0.09, r0: 0.9, seg, phase: ph }), cyl("Bass drum: tabung", sh, { axis: "z", base: [0, 0.9, -0.11], len: 0.88, r0: 0.85, seg, phase: ph }), cyl("Bass drum: ring depan", hoop, { axis: "z", base: [0, 0.9, 0.77], len: 0.09, r0: 0.9, seg, phase: ph }), cyl("Bass drum: kulit depan", head, { axis: "z", base: [0, 0.9, 0.86], len: 0.02, r0: 0.8, seg, phase: ph }));
  if (!T5) p.push(cyl("Bass drum: lingkaran aksen", sh, { axis: "z", base: [0, 0.9, 0.88], len: 0.012, r0: 0.34, seg: 12 }), cyl("Bass drum: lingkaran dalam", head, { axis: "z", base: [0, 0.9, 0.892], len: 0.012, r0: 0.25, seg: 12 }));
  for (const s of [-1, 1]) p.push(beam("Bass drum: kaki", metal, [s * 0.66, 0.42, 0.55], [s * 1.0, 0.02, 0.82], 0.06));
  p.push(box("Pedal kick", metal, [-0.16, 0, -0.72], [0.16, 0.07, -0.24]), beam("Tiang pedal", metal, [0, 0.07, -0.28], [0, 0.5, -0.28], 0.07));
  // tom kecil di atas bass drum, miring ke pemain
  p.push(beam("Dudukan tom", metal, [0.36, 1.72, 0.2], [0.36, 2.02, 0.12], 0.1), ...rotXAt(drum("Tom", [0.36, 1.94, 0.08], 0.44, 0.46), -20, [0.36, 1.94, 0.08]));
  // floor tom
  const F = [-1.3, 0.34, -0.55];
  p.push(...drum("Floor tom", F, 0.56, 0.92), ...[30, 150, 270].map((d) => beam("Kaki floor tom", metal, [F[0] + 0.62 * Math.cos(rad(d)), 0.0, F[2] + 0.62 * Math.sin(rad(d))], [F[0] + 0.62 * Math.cos(rad(d)), 0.8, F[2] + 0.62 * Math.sin(rad(d))], 0.05)));
  // snare
  p.push(...stand("Stand snare", [0.86, -0.72], 1.14, 0.38, 30), ...drum("Snare", [0.86, 1.14, -0.72], 0.48, 0.3));
  // hi-hat
  p.push(...stand("Stand hi-hat", [1.72, -0.42], 2.1, 0.4, 0), cyl("Hi-hat bawah", cym, { base: [1.72, 1.76, -0.42], len: 0.05, r0: 0.16, r1: 0.5, seg: T5 ? 8 : 14 }), ...cymbal("Hi-hat atas", [1.72, 1.86, -0.42], 0.5));
  // crash
  p.push(...stand("Stand crash", [-1.42, 0.42], 2.82, 0.42, 60), ...rotXAt(cymbal("Crash", [-1.42, 2.8, 0.42], 0.74), -14, [-1.42, 2.8, 0.42]), cyl("Tiang mic atas", metal, { base: [-1.42, 2.95, 0.4], len: 0.42, r0: 0.03, seg: 6 }));
  // bangku
  p.push(...stand("Bangku", [0, -1.72], 1.16, 0.44, 90), cyl("Dudukan bangku", T5 ? C.P14 : C.P07, { base: [0, 1.16, -1.72], len: 0.2, r0: 0.46, r1: 0.42, seg: T5 ? 6 : 10 }));
  // mic menempel di kit
  p.push(...mic("kick", [0.44, 0.42, 1.2], [0.44, 0.42, 0.92], [[0.62, 0.24, 0.84], [0.44, 0.38, 1.1]]), ...mic("snare", [1.5, 1.7, -0.36], [1.22, 1.55, -0.52], [[1.34, 1.4, -0.52], [1.4, 1.62, -0.42]]), ...mic("overhead", [-0.3, 3.56, -0.35], [-0.3, 3.2, -0.35], [[-1.42, 3.36, 0.4], [-0.3, 3.5, -0.35]]));
  // efek per tier
  const led = (at, n = [0, 0, 1]) => glow(n[2] ? cyl("LED indikator (_Glow)", G.G00, { axis: "z", base: at, len: 0.02, r0: 0.045, seg: 6 }) : cyl("LED indikator (_Glow)", G.G00, { base: at, len: 0.02, r0: 0.045, seg: 6 }));
  if (t < 5) p.push(led([0, 1.6, 0.88]), led([-1.3, 0.8, 0.0]), led([0.86, 1.29, -0.24]));
  if (t === 4) p.push(...ringGlow("Cincin LED bass drum (_Glow2)", G.G01, [0, 0.9, 0.905], 0.74, 12, 0.045), ...band2("Cincin LED floor tom (_Glow2)", [F[0], 0.8, F[2]], 0.56, G.G01), ...band2("Cincin LED snare (_Glow2)", [0.86, 1.2, -0.72], 0.48, G.G01));
  if (T5) {
    // bentuk berubah: tabung segi enam, muka bass drum bilah krom, sirip samping, simbal krom bertepi neon
    for (const d of [90, 210, 330]) p.push(beam("Bilah krom bass drum", C.P03, [0.19 * Math.cos(rad(d)), 0.9 + 0.19 * Math.sin(rad(d)), 0.93], [0.6 * Math.cos(rad(d)), 0.9 + 0.6 * Math.sin(rad(d)), 0.93], 0.07));
    for (const s of [-1, 1]) p.push({ ...prism("Sirip krom", C.P03, [[s * 0.8, 1.3], [s * 1.12, 1.62], [s * 0.86, 0.86]], 0.28, 0.4), sepFaces: undefined });
    p.push(glow(cyl("Inti neon bass drum (_Glow)", G.G01, { axis: "z", base: [0, 0.9, 0.88], len: 0.03, r0: 0.17, seg: 6, phase: 0 })), ...ringGlow("Cincin neon bass drum (_Glow2)", G.G02, [0, 0.9, 0.895], 0.76, 6, 0.05));
    p.push(...band2("Cincin neon floor tom (_Glow2)", [F[0], 0.78, F[2]], 0.56, G.G02), ...band2("Cincin neon snare (_Glow2)", [0.86, 1.27, -0.72], 0.48, G.G02), ...rotXAt(band2("Cincin neon tom (_Glow2)", [0.36, 2.15, 0.08], 0.44, G.G02), -20, [0.36, 1.94, 0.08]));
    p.push(...rotXAt([glow(cyl("Tepi neon crash (_Glow)", G.G01, { base: [-1.42, 2.765, 0.42], len: 0.035, r0: 0.77, seg: 8 }))], -14, [-1.42, 2.8, 0.42]), glow(cyl("Tepi neon hi-hat (_Glow)", G.G01, { base: [1.72, 1.82, -0.42], len: 0.035, r0: 0.53, seg: 8 })), glow(cyl("Cincin neon bangku (_Glow)", G.G01, { base: [0, 1.12, -1.72], len: 0.035, r0: 0.48, seg: 6 })));
  }
  return translate(p, [0, 0, DK_Z]);
}
// ---------------------------------------------------------------- bass
// Siluet sendiri: badan lebih besar dengan tanduk atas panjang, leher lebih panjang, headstock bertangga dengan 4 pasak besar di satu sisi.
const BASS_PORTS = [{ id: "out", connector: "TS_QUARTER", signal: "INSTRUMENT", p: [0.05, 0, 0], n: [0, -1, 0] }];
const BASS_BODY = [[-0.16, 0], [0.22, 0.02], [0.5, 0.13], [0.66, 0.38], [0.63, 0.66], [0.5, 0.86], [0.46, 1.02], [0.55, 1.2], [0.52, 1.36], [0.4, 1.38], [0.27, 1.24], [0.13, 1.14],
  [-0.13, 1.16], [-0.21, 1.34], [-0.31, 1.62], [-0.45, 1.78], [-0.58, 1.7], [-0.6, 1.42], [-0.5, 1.12], [-0.52, 0.9], [-0.66, 0.64], [-0.68, 0.34], [-0.5, 0.1]];
const BASS_HEAD = [[-0.08, 3.16], [0.09, 3.16], [0.14, 3.32], [0.1, 3.88], [-0.01, 3.96], [-0.08, 3.88], [-0.08, 3.74], [-0.125, 3.72], [-0.125, 3.58], [-0.17, 3.56], [-0.17, 3.42], [-0.215, 3.4], [-0.215, 3.27], [-0.13, 3.22]];
const BASS_PEGS = [[-0.215, 3.335], [-0.17, 3.49], [-0.125, 3.65], [-0.08, 3.81]];
function bassGuitar(t = 3) {
  const T5 = t === 5, zf = 0.085, body = T5 ? C.P00 : C.P12, neck = T5 ? C.P14 : C.P05, metal = C.P03;
  const guard = [[-0.5, 0.52], [-0.1, 0.44], [0.2, 0.24], [0.46, 0.3], [0.5, 0.6], [0.36, 0.86], [0.12, 1.08], [-0.12, 1.1], [-0.36, 0.98], [-0.42, 0.78]];
  const p = [
    prism("Badan", body, BASS_BODY, -0.085, zf), prism("Pickguard", T5 ? C.P01 : C.P04, guard, zf, zf + 0.012),
    ...[0.84, 0.56].map((y) => box("Pickup bar", T5 ? C.P03 : C.P00, [-0.17, y - 0.065, zf + 0.012], [0.17, y + 0.065, zf + 0.045])),
    box("Bridge", metal, [-0.18, 0.2, zf + 0.012], [0.18, 0.38, zf + 0.05]), ...[-0.12, -0.04, 0.04, 0.12].map((x) => box("Sadel", T5 ? C.P01 : C.P02, [x - 0.025, 0.24, zf + 0.05], [x + 0.025, 0.34, zf + 0.07])),
    ...[[0.34, 0.74], [0.42, 0.56], [0.4, 0.38]].map(([x, y]) => cyl("Kenop", metal, { axis: "z", base: [x, y, zf + 0.012], len: 0.045, r0: 0.05, seg: 8 })),
    prism("Leher", neck, [[-0.105, 1.08], [0.105, 1.08], [0.085, 3.18], [-0.085, 3.18]], -0.03, zf), prism("Fretboard", C.P07, [[-0.1, 1.16], [0.1, 1.16], [0.08, 3.13], [-0.08, 3.13]], zf, zf + 0.022),
    prism("Nut", metal, [[-0.085, 3.12], [0.085, 3.12], [0.085, 3.16], [-0.085, 3.16]], zf, zf + 0.034), prism("Headstock", T5 ? C.P00 : body, BASS_HEAD, -0.03, 0.045),
    ...(T5 ? [] : [1.55, 1.9, 2.22, 2.52, 2.8].map((y) => box("Inlay", C.P15, [-0.03, y - 0.022, zf + 0.022], [0.03, y + 0.022, zf + 0.028]))),
    // 4 pasak besar di satu sisi: batang + telinga lebar, terbaca di siluet
    ...BASS_PEGS.flatMap(([x, y]) => [box("Pasak: batang", metal, [x - 0.07, y - 0.018, -0.005], [x, y + 0.018, 0.025]), box("Pasak: telinga", metal, [x - 0.17, y - 0.055, -0.012], [x - 0.07, y + 0.055, 0.032]), cyl("Pasak: poros", metal, { axis: "z", base: [x + 0.075, y, 0.045], len: 0.045, r0: 0.032, seg: 6 })]),
  ];
  if (t < 5) p.push(glow(cyl("LED indikator (_Glow)", G.G00, { axis: "z", base: [0.42, 0.2, zf], len: 0.014, r0: 0.026, seg: 6 })));
  if (t === 4) p.push(...outlineTrim(BASS_BODY, zf + 0.011, G.G01, "Trim LED badan (_Glow2)", 0.022));
  if (T5) {
    const fin = (pts) => ({ ...prism("Sirip krom", C.P03, pts, -0.055, 0.055), sepFaces: undefined });
    p.push(fin([[0.56, 0.14], [0.82, 0.02], [0.68, 0.42]]), fin([[-0.58, 0.14], [-0.84, 0.02], [-0.7, 0.42]]), fin([[-0.4, 1.72], [-0.64, 2.02], [-0.57, 1.56]]));
    p.push(...outlineTrim(BASS_BODY, zf + 0.011, G.G02, "Garis neon badan (_Glow)", 0.024), glowBeam("Inlay neon fretboard (_Glow2)", G.G01, [0, 1.24, zf + 0.026], [0, 3.06, zf + 0.026], 0.034), glowBeam("Garis neon headstock (_Glow2)", G.G01, [0.05, 3.28, 0.055], [0.03, 3.8, 0.055], 0.026));
  }
  return p;
}
const M2_TRI = { SM_DrumKit: 2500, SM_Bass: 1200 };
const M2_TIER = { 3: ["T3 BAND ROOM", "aksen krom + LED indikator G00"], 4: ["T4 RECORDING", "trim LED G01 + glow lembut"], 5: ["T5 PRO", "bentuk berubah, neon penuh, partikel (kode)"] };
function m2Tris(mesh, fn) {
  return [3, 4, 5].map((t) => { const n = triCount(fn(t)); console.log(`  [m2] ${mesh}_T${t}: ${n} segitiga (batas ${M2_TRI[mesh]})`); if (n > M2_TRI[mesh]) throw new Error(`${mesh}_T${t} melewati batas segitiga: ${n}`); return n; });
}
function drumSheet() {
  const b = bounds(drumKit(3), camera("top")), f = bounds(drumKit(3), camera("front")), n = m2Tris("SM_DrumKit", drumKit);
  if (Math.abs(b.x0 + b.x1) > 0.1 || Math.abs(b.y0 + b.y1) > 0.1) throw new Error(`Pivot drum kit tidak di tengah: ${[b.x0, b.x1, b.y0, b.y1].map((v) => v.toFixed(2))}`);
  return sheet({ name: "SM_DrumKit — lembar orthografik (T3)", subtitle: "Kelas besar · batas 2.500 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 56 px, grid 0,5 stud", prims: drumKit(3), ports: DRUM_PORTS, S: 56, gridStep: 0.5, scaleS: 40,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "drum kit", prims: drumKit(3) }],
    notes: ["Bass drum, snare, tom, floor tom, hi-hat, crash, bangku.", "\"2 tom\" = 1 tom gantung + 1 floor tom, supaya beda tinggi", "  dan terbaca dari depan-atas.", "Depan (+Z) = sisi penonton; pemain duduk di belakang.", "3 mic kecil menempel di kit, tanpa stand sendiri.", `Ukuran ${(b.x1 - b.x0).toFixed(2)} × ${(f.y1 - f.y0).toFixed(2)} × ${(b.y1 - b.y0).toFixed(2)} stud (l × t × d).`, `Segitiga T3 / T4 / T5: ${n.join(" / ")}.`, PORT_NOTE],
    swatches: [{ id: "P14", part: "tabung drum" }, { id: "P03", part: "ring krom, kepala mic" }, { id: "P15", part: "kulit drum" }, { id: "P08", part: "simbal" }, { id: "P02", part: "stand, kaki, pedal" }, { id: "P01", part: "badan mic" }, { id: "P07", part: "dudukan bangku" }] });
}
function bassSheet() {
  const f = bounds(bassGuitar(3), camera("front")), n = m2Tris("SM_Bass", bassGuitar);
  return sheet({ name: "SM_Bass — lembar orthografik (T3)", subtitle: "Kelas sedang · target 400–1.200 segitiga · pivot tengah bawah · 1 stud = 28 cm · gambar: 1 stud = 90 px, grid 0,25 stud", prims: bassGuitar(3), ports: BASS_PORTS, S: 90, gridStep: 0.25, scaleS: 44,
    scaleItems: [{ label: "avatar", prims: avatar() }, { label: "bass", prims: bassGuitar(3) }, { label: "gitar S", prims: guitarTier("SStyle", 3) }],
    notes: ["Badan besar, tanduk atas panjang, pinggang bergeser.", "Leher 2,1 stud (gitar 1,5). Tinggi total " + (f.y1 - f.y0).toFixed(2) + " (gitar 2,88).", "Headstock bertangga, 4 pasak besar di satu sisi:", "  desain sendiri, tanpa logo atau teks.", "2 pickup bar, bridge lebar dengan 4 sadel, 3 kenop.", "PORT_out di ujung bawah badan, sama seperti gitar.", `Segitiga T3 / T4 / T5: ${n.join(" / ")}.`, "Senar tidak dimodelkan.", PORT_NOTE],
    swatches: [{ id: "P12", part: "badan, headstock" }, { id: "P04", part: "pickguard" }, { id: "P05", part: "leher" }, { id: "P07", part: "fretboard" }, { id: "P03", part: "bridge, pasak, kenop, nut" }, { id: "P00", part: "pickup" }, { id: "P15", part: "inlay" }] });
}
function m2TierSheet(mesh, fn, second, notes) {
  const N = `${mesh} — tier T3–T5`;
  titlePart(N, "Tier mulai dari tahap studio tempat alat pertama muncul (D11) · port di posisi sama pada semua tier · denyut, cahaya, dan partikel diatur kode");
  const cw = 616, g = 12, h1 = 520, h2 = second.h;
  [3, 4, 5].forEach((t, i) => {
    const x = 24 + i * (cw + g), prims = fn(t), y3 = 96 + h1 + h2 + 2 * g;
    part(N, `T${t} · 3/4`, x, 96, cw, h1, fitCell(prims, "q34", 0, 0, cw, h1, { title: M2_TIER[t][0], sub: M2_TIER[t][1], dark: t >= 4 }));
    part(N, `T${t} · ${second.title}`, x, 96 + h1 + g, cw, h2, fitCell(prims, second.view, 0, 0, cw, h2, { title: second.title, dark: t >= 4 }));
    let s = `<rect width="${cw}" height="170" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>Mesh glow (Neon) dan perubahan</text>`;
    glowMeshes(mesh, t, prims).forEach((l, k) => { const id = l.slice(-3); s += `<rect x="14" y="${36 + k * 22}" width="20" height="14" rx="3" fill="${G[id]}" stroke="${INK}" stroke-width="0.6"/><text x="42" y="${47 + k * 22}" font-size="12.5" fill="${INK}" ${FONT}>${esc(l)}</text>`; });
    notes[t].forEach((l, k) => (s += `<text x="14" y="${100 + k * 19}" font-size="12.5" fill="${MUTED}" ${FONT}>${esc(l)}</text>`));
    part(N, `T${t} · glow`, x, y3, cw, 170, s);
  });
  return { N, H: 96 + h1 + h2 + 2 * g + 170 + 24 };
}
const drumTierSheet = () => m2TierSheet("SM_DrumKit", drumKit, { view: "q34hi", title: "DEPAN-ATAS (arah kamera game)", h: 460 }, {
  3: ["Tabung indigo, ring krom, simbal amber.", "LED di bass drum, floor tom, dan snare."], 4: ["Sama dengan T3 + cincin LED di bass drum,", "floor tom, dan snare."], 5: ["Tabung segi enam arang, simbal krom bertepi neon.", "Muka bass drum: bilah krom + inti neon. Sirip krom di samping.", "Susunan alat tidak berubah, jadi tetap dikenali."] });
const bassTierSheet = () => m2TierSheet("SM_Bass", bassGuitar, { view: "front", title: "DEPAN", h: 560 }, {
  3: ["Badan bata, pickguard krem, leher sand.", "LED di sudut bawah badan."], 4: ["Sama dengan T3 + garis LED di tepi badan."], 5: ["Badan arang, garis neon di tepi badan dan fretboard.", "Sirip krom di pinggul (sama dengan gitar T5)", "dan di ujung tanduk atas (khas bass)."] });
function m2SilhouetteSheet() {
  const N = "Uji siluet — bass dan drum kit";
  titlePart(N, "Hitam polos (ART.md §6) · bass berdampingan dengan tiga gitar listrik; semua pada skala model yang sama · T5 dengan efek mati");
  const off = (prims) => prims.filter((p) => !p.glow), gt = (k, t) => (t === 5 ? off(guitarTier(k, 5)) : guitarTier(k, 3));
  const set = (t) => [["Bass", off(bassGuitar(t))], ["Gitar S", gt("SStyle", t)], ["Gitar T", gt("TStyle", t)], ["Gitar LP", gt("LPStyle", t)]], drums = (t) => [["Drum kit", off(drumKit(t))]];
  const strip = (name, items, view, S, x, y, w, h) => {
    const cam = camera(view); let s = `<rect width="${w}" height="${h}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>${esc(name)}</text>`;
    const wd = items.map(([, p]) => { const b = bounds(p, cam); return (b.x1 - b.x0) * S; }), gap = (w - wd.reduce((a, b) => a + b, 0)) / (items.length + 1);
    let cx = gap;
    items.forEach(([lab, p], i) => { const b = bounds(p, cam); s += drawModel(p, cam, { S, ox: cx - b.x0 * S, oy: h - 40 - b.y1 * S }, { silhouette: true }) + `<text x="${f1(cx + wd[i] / 2)}" y="${h - 16}" text-anchor="middle" font-size="12" fill="${MUTED}" ${FONT}>${lab}</text>`; cx += wd[i] + gap; });
    part(N, name, x, y, w, h, s);
  };
  const A = 1150, B = 710, g = 12, xb = 24 + A + g;
  strip("Bass vs gitar · T3 · diperbesar", set(3), "front", 78, 24, 96, A, 400); strip("Drum kit · T3 · depan", drums(3), "front", 78, xb, 96, B, 400);
  strip("Bass vs gitar · T5 efek mati", set(5), "front", 78, 24, 508, A, 400); strip("Drum kit · T5 efek mati · depan", drums(5), "front", 78, xb, 508, B, 400);
  strip("Ukuran HP (1 stud = 14 px) · 3/4 · T3", [...set(3), ...drums(3)], "q34", 14, 24, 920, A, 170); strip("Ukuran HP · depan-atas · T3 dan T5", [["T3", off(drumKit(3))], ["T5", off(drumKit(5))]], "q34hi", 14, xb, 920, B, 170);
  return { N, H: 920 + 170 + 24 };
}
function m2Write() {
  ORDER_BY_SCREEN = true;
  write("SM_DrumKit/SM_DrumKit_sheet.svg", drumSheet());
  write("SM_Bass/SM_Bass_sheet.svg", bassSheet());
  for (const [f, r] of [["SM_DrumKit/SM_DrumKit_tiers", drumTierSheet()], ["SM_Bass/SM_Bass_tiers", bassTierSheet()], ["silhouette/silhouette_m2", m2SilhouetteSheet()]]) write(`${f}.svg`, composeSheet(r.N, 1920, r.H));
  ORDER_BY_SCREEN = false;
}

function paletteParts(svg) {
  const inner = svg.slice(svg.indexOf(">") + 1, svg.lastIndexOf("</svg>"));
  part("Palet usulan — T_Palette_512", "Lembar palet", 0, 0, 1920, 760, inner);
  return svg;
}

// ================================================================ NPC Common (40 karakter, chance muncul tinggi)
// Klien biasa: TANPA label grade (D28). #968E84 hanya warna kartu UI (WCAG AA >= 4.5:1, CIE76 deltaE >= 30 ke port & glow).
// Figur R15, warna kulit netral alami + wajah sederhana orisinal (D28), warna palet T_Palette_512 saja, tanpa glow & tanpa alat koleksi.
export const CLIENT_CARD = {
  id: "client_card", name: "Klien biasa (tanpa grade)",
  hex: "#968E84", ink: "#1E1D22", word: "abu batu hangat",
};

const COMMON_KIT_BASE = {
  ...KIT_BASE,
  celana_pendek: {
    name: "Kaus + celana pendek",
    build: (s) => [
      ...r15({ shirt: s.a, forearm: SKIN, pants: SKIN, shoes: s.c }),
      box("Celana pendek (pinggang)", s.b, [-1.02, 2.0, -0.53], [1.02, 2.36, 0.53]),
      box("Celana pendek (kiri)", s.b, [-1.01, 1.15, -0.53], [-0.01, 2.02, 0.53]),
      box("Celana pendek (kanan)", s.b, [0.01, 1.15, -0.53], [1.01, 2.02, 0.53]),
      box("Kaus kaki (kiri)", C.P15, [-0.99, 0.25, -0.51], [-0.01, 0.50, 0.51]),
      box("Kaus kaki (kanan)", C.P15, [0.01, 0.25, -0.51], [0.99, 0.50, 0.51]),
    ],
  },
  overall: {
    name: "Kaus + overall",
    build: (s) => [
      ...r15({ shirt: s.a, forearm: SKIN, pants: s.b, shoes: s.c }),
      box("Overall (dada)", s.b, [-0.68, 2.38, 0.50], [0.68, 3.42, 0.54]),
      box("Overall (punggung)", s.b, [-0.68, 2.38, -0.54], [0.68, 3.25, -0.50]),
      box("Tali overall (kiri)", s.b, [-0.62, 3.40, 0.50], [-0.42, 4.02, 0.54]),
      box("Tali overall (kanan)", s.b, [0.42, 3.40, 0.50], [0.62, 4.02, 0.54]),
      box("Tali overall belakang (kiri)", s.b, [-0.62, 3.23, -0.54], [-0.42, 4.02, -0.50]),
      box("Tali overall belakang (kanan)", s.b, [0.42, 3.23, -0.54], [0.62, 4.02, -0.50]),
      box("Tali overall bahu (kiri)", s.b, [-0.62, 3.98, -0.54], [-0.42, 4.03, 0.54]),
      box("Tali overall bahu (kanan)", s.b, [0.42, 3.98, -0.54], [0.62, 4.03, 0.54]),
      box("Kancing overall", s.c, [-0.57, 3.30, 0.54], [-0.47, 3.40, 0.56]),
      box("Kancing overall", s.c, [0.47, 3.30, 0.54], [0.57, 3.40, 0.56]),
    ],
  },
};

const COMMON_KIT_HAIR = {
  ...KIT_HAIR,
  bob: {
    name: "Bob sebahu",
    build: (h) => [
      cyl("Rambut atas", h, { base: [0, 4.65, 0], len: 0.36, r0: 0.65, r1: 0.50, seg: 10 }),
      box("Rambut bob belakang", h, [-0.64, 3.95, -0.66], [0.64, 4.85, -0.25]),
      box("Rambut bob kiri", h, [-0.68, 4.02, -0.45], [-0.46, 4.82, 0.22]),
      box("Rambut bob kanan", h, [0.46, 4.02, -0.45], [0.68, 4.82, 0.22]),
    ],
  },
  belah: {
    name: "Belah tengah",
    build: (h) => [
      cyl("Rambut atas", h, { base: [0, 4.72, 0], len: 0.30, r0: 0.64, r1: 0.48, seg: 10 }),
      box("Belah tengah kiri", h, [-0.65, 4.55, 0.12], [-0.08, 4.95, 0.63]),
      box("Belah tengah kanan", h, [0.08, 4.55, 0.12], [0.65, 4.95, 0.63]),
    ],
  },
};

const COMMON_KIT_HAT = {
  ...KIT_HAT,
  pet_balik: {
    name: "Topi pet dibalik",
    build: (s) => [
      cyl("Topi pet dibalik", s.c, { base: [0, 4.75, 0], len: 0.32, r0: 0.66, r1: 0.50, seg: 10 }),
      box("Lidah topi belakang", s.c, [-0.45, 4.75, -1.0], [0.45, 4.81, -0.3]),
    ],
  },
  bandana: {
    name: "Ikat kepala",
    build: (s) => [
      wrap(cyl("Ikat kepala", s.c, { base: [0, 4.62, 0], len: 0.18, r0: 0.65, seg: 10 })),
      box("Simpul ikat", s.c, [-0.26, 4.25, -0.74], [-0.06, 4.68, -0.64]),
      box("Simpul ikat", s.c, [0.06, 4.32, -0.74], [0.26, 4.68, -0.64]),
    ],
  },
};

const COMMON_KIT_OUTER = {
  ...KIT_OUTER,
  kardigan: {
    name: "Kardigan rajut",
    build: (s) => [
      box("Kardigan kiri", s.b, [-1.05, 2.05, -0.55], [-0.24, 3.96, 0.55]),
      box("Kardigan kanan", s.b, [0.24, 2.05, -0.55], [1.05, 3.96, 0.55]),
      box("Kardigan belakang", s.b, [-1.05, 2.05, -0.57], [1.05, 3.96, -0.50]),
      box("Lengan kardigan", s.b, [-2.05, 2.22, -0.51], [-0.99, 4.02, 0.51]),
      box("Lengan kardigan", s.b, [0.99, 2.22, -0.51], [2.05, 4.02, 0.51]),
      box("Saku kardigan", s.c, [-0.85, 2.20, 0.55], [-0.40, 2.62, 0.58]),
      box("Saku kardigan", s.c, [0.40, 2.20, 0.55], [0.85, 2.62, 0.58]),
    ],
  },
  flanel: {
    name: "Flanel terbuka",
    build: (s) => [
      box("Flanel kiri", s.b, [-1.06, 2.25, -0.55], [-0.26, 4.02, 0.55]),
      box("Flanel kanan", s.b, [0.26, 2.25, -0.55], [1.06, 4.02, 0.55]),
      box("Flanel belakang", s.b, [-1.06, 2.25, -0.57], [1.06, 4.02, -0.50]),
      box("Lengan flanel", s.b, [-2.06, 2.95, -0.51], [-0.99, 4.04, 0.51]),
      box("Lengan flanel", s.b, [0.99, 2.95, -0.51], [2.06, 4.04, 0.51]),
      box("Garis flanel (depan)", s.c, [-1.06, 3.12, 0.55], [-0.26, 3.26, 0.57]),
      box("Garis flanel (depan)", s.c, [0.26, 3.12, 0.55], [1.06, 3.26, 0.57]),
      box("Garis flanel (belakang)", s.c, [-1.06, 3.12, -0.59], [1.06, 3.26, -0.57]),
    ],
  },
};

const COMMON_KIT_ACC = {
  ...KIT_ACC,
  tas_selempang: {
    name: "Tas selempang",
    build: (s) => [
      beam("Tali selempang depan", C.P00, [-0.78, 3.96, 0.57], [0.72, 2.32, 0.58], 0.12),
      beam("Tali selempang belakang", C.P00, [-0.78, 3.96, -0.57], [0.72, 2.32, -0.57], 0.12),
      wrap(box("Tali selempang bahu", C.P00, [-0.84, 3.94, -0.58], [-0.70, 4.06, 0.58])),
      box("Kantong selempang", s.c, [0.42, 1.72, 0.52], [1.00, 2.32, 0.82]),
    ],
  },
  ransel: {
    name: "Ransel",
    build: (s) => [
      box("Badan ransel", s.c, [-0.72, 2.38, -1.06], [0.72, 3.85, -0.56]),
      box("Saku ransel", s.b, [-0.58, 2.48, -1.16], [0.58, 3.05, -1.06]),
      box("Pegangan ransel", C.P00, [-0.18, 3.85, -0.84], [0.18, 3.98, -0.74]),
    ],
  },
  dasi: {
    name: "Dasi tipis",
    build: (s) => [
      box("Simpul dasi", s.c, [-0.10, 3.74, 0.51], [0.10, 3.94, 0.57]),
      box("Dasi tipis", s.c, [-0.08, 2.75, 0.51], [0.08, 3.74, 0.56]),
    ],
  },
};

function commonKitMember({ base, hair, hairColor, hat, outer, acc = [] }, s) {
  return [
    ...COMMON_KIT_BASE[base].build(s),
    ...(outer ? COMMON_KIT_OUTER[outer].build(s) : []),
    ...(hair ? COMMON_KIT_HAIR[hair].build(hairColor) : []),
    ...(hat ? COMMON_KIT_HAT[hat].build(s) : []),
    ...acc.flatMap((a) => COMMON_KIT_ACC[a].build(s)),
  ];
}

const ARCH_ORDER = [
  ["Solo Acoustic", "M1", 5],
  ["Podcast Duo", "M1", 5],
  ["Garage Duo", "M1", 5],
  ["Punk Trio", "M2", 5],
  ["Cover Band", "M2", 5],
  ["Synth Duo", "M2", 5],
  ["Jazz Quartet", "M2", 4],
  ["Metal Four-piece", "M2", 3],
  ["Pop Group", "M2", 3],
];

export const COMMON_NPCS = [
  // #01–#10: Solo Acoustic (5) & Podcast Duo (5)
  { num: 1, id: "c01", name: "Ava", arch: "Solo Acoustic", ms: "M1", role: "Penulis lagu", base: "kaus", outer: "kardigan", hair: "bob", hairColor: "P07", hat: null, acc: ["tas_selempang"], pal: ["P15", "P06", "P12"], trait: "kardigan oak + bob + tas selempang bata" },
  { num: 2, id: "c02", name: "Milo", arch: "Solo Acoustic", ms: "M1", role: "Gitaris folk", base: "kemeja", outer: "rompi", hair: "belah", hairColor: "P00", hat: null, acc: ["sabuk"], pal: ["P04", "P07", "P08"], trait: "kemeja krem + rompi walnut + sabuk amber" },
  { num: 3, id: "c03", name: "Nora", arch: "Solo Acoustic", ms: "M1", role: "Vokalis akustik", base: "gaun", outer: "kardigan", hair: "panjang", hairColor: "P01", hat: "baret", acc: ["syal"], pal: ["P05", "P11", "P09"], trait: "rok teal + baret & syal tomat" },
  { num: 4, id: "c04", name: "Felix", arch: "Solo Acoustic", ms: "M1", role: "Pengamen kafe", base: "kaus", outer: "flanel", hair: "pendek", hairColor: "P07", hat: "kupluk", acc: ["ransel"], pal: ["P04", "P01", "P10"], trait: "flanel grafit + kupluk & ransel mustard" },
  { num: 5, id: "c05", name: "Clara", arch: "Solo Acoustic", ms: "M1", role: "Gitaris klasik", base: "kemeja", outer: null, hair: "sanggul", hairColor: "P00", hat: null, acc: ["tas_selempang", "gelang"], pal: ["P15", "P14", "P05"], trait: "kemeja kapur + sanggul rapi + tas pasir" },
  { num: 6, id: "c06", name: "Owen", arch: "Podcast Duo", ms: "M1", role: "Pembawa acara", base: "kemeja", outer: "rompi", hair: "pendek", hairColor: "P01", hat: null, acc: ["headphone"], pal: ["P15", "P02", "P11"], trait: "rompi sabak + headphone teal di leher" },
  { num: 7, id: "c07", name: "Maya", arch: "Podcast Duo", ms: "M1", role: "Produser acara", base: "kaus", outer: "hoodie", hair: "kuncir", hairColor: "P00", hat: null, acc: ["headphone", "ransel"], pal: ["P04", "P14", "P08"], trait: "hoodie indigo + headphone & ransel amber" },
  { num: 8, id: "c08", name: "Hugo", arch: "Podcast Duo", ms: "M1", role: "Narasumber", base: "kaus", outer: "kardigan", hair: "belah", hairColor: "P05", hat: "pet", acc: ["tas_selempang"], pal: ["P05", "P00", "P12"], trait: "kardigan arang + topi pet bata" },
  { num: 9, id: "c09", name: "Lucy", arch: "Podcast Duo", ms: "M1", role: "Penyiar komedi", base: "celana_pendek", outer: "jaket", hair: "bob", hairColor: "P08", hat: "bucket", acc: ["gelang"], pal: ["P10", "P01", "P09"], trait: "celana pendek + topi bucket tomat" },
  { num: 10, id: "c10", name: "Omar", arch: "Podcast Duo", ms: "M1", role: "Teknisi audio", base: "overall", outer: null, hair: "pendek", hairColor: "P07", hat: "pet_balik", acc: ["headphone"], pal: ["P03", "P02", "P08"], trait: "overall sabak + pet dibalik amber" },

  // #11–#20: Garage Duo (5) & Punk Trio (5)
  { num: 11, id: "c11", name: "Eli", arch: "Garage Duo", ms: "M1", role: "Gitaris garasi", base: "kaus", outer: "flanel", hair: "poni", hairColor: "P00", hat: null, acc: ["sabuk"], pal: ["P15", "P12", "P00"], trait: "flanel bata terbuka + poni miring" },
  { num: 12, id: "c12", name: "Sofia", arch: "Garage Duo", ms: "M1", role: "Drummer garasi", base: "celana_pendek", outer: null, hair: "kuncir", hairColor: "P07", hat: "bandana", acc: ["gelang"], pal: ["P09", "P01", "P04"], trait: "kaus tomat + ikat kepala krem + kuncir" },
  { num: 13, id: "c13", name: "Jonah", arch: "Garage Duo", ms: "M1", role: "Vokalis malam", base: "kaus", outer: "hoodie", hair: "pendek", hairColor: "P01", hat: "kupluk", acc: ["ransel"], pal: ["P02", "P00", "P08"], trait: "hoodie arang + kupluk amber + ransel" },
  { num: 14, id: "c14", name: "Ines", arch: "Garage Duo", ms: "M1", role: "Bassis pemula", base: "overall", outer: null, hair: "bob", hairColor: "P05", hat: "pet", acc: ["tas_selempang"], pal: ["P11", "P06", "P15"], trait: "overall oak + kaus teal + topi kapur" },
  { num: 15, id: "c15", name: "Mateo", arch: "Garage Duo", ms: "M1", role: "Gitaris ritme", base: "cutbray", outer: "jaket", hair: "belah", hairColor: "P00", hat: null, acc: ["sabuk", "gelang"], pal: ["P05", "P07", "P09"], trait: "cutbray walnut + jaket & aksen tomat" },
  { num: 16, id: "c16", name: "Arlo", arch: "Punk Trio", ms: "M2", role: "Vokalis punk", base: "kaus", outer: "rompi", hair: "poni", hairColor: "P08", hat: "bandana", acc: ["sabuk"], pal: ["P00", "P09", "P15"], trait: "rompi tomat + poni amber + ikat kepala" },
  { num: 17, id: "c17", name: "Zoe", arch: "Punk Trio", ms: "M2", role: "Gitaris punk", base: "kaus", outer: "jaket", hair: "mengembang", hairColor: "P00", hat: null, acc: ["gelang", "sabuk"], pal: ["P12", "P00", "P10"], trait: "jaket arang + rambut mengembang + mustard" },
  { num: 18, id: "c18", name: "Dev", arch: "Punk Trio", ms: "M2", role: "Drummer cepat", base: "celana_pendek", outer: "rompi", hair: "pendek", hairColor: "P07", hat: "pet_balik", acc: ["gelang"], pal: ["P15", "P00", "P09"], trait: "rompi arang + celana pendek + pet balik" },
  { num: 19, id: "c19", name: "Hana", arch: "Punk Trio", ms: "M2", role: "Bassis punk", base: "cutbray", outer: "flanel", hair: "kuncir", hairColor: "P01", hat: "kupluk", acc: ["tas_selempang"], pal: ["P00", "P14", "P10"], trait: "flanel indigo + kupluk & tas mustard" },
  { num: 20, id: "c20", name: "Sam", arch: "Punk Trio", ms: "M2", role: "Penulis lirik", base: "kaus", outer: "hoodie", hair: "poni", hairColor: "P05", hat: "bandana", acc: ["ransel"], pal: ["P09", "P01", "P03"], trait: "hoodie grafit + ikat kepala & ransel perak" },

  // #21–#30: Cover Band (5) & Synth Duo (5)
  { num: 21, id: "c21", name: "Marco", arch: "Cover Band", ms: "M2", role: "Vokalis kafe", base: "kemeja", outer: "jaket", hair: "pendek", hairColor: "P00", hat: null, acc: ["dasi"], pal: ["P15", "P11", "P08"], trait: "jaket teal + kemeja kapur + dasi amber" },
  { num: 22, id: "c22", name: "Elena", arch: "Cover Band", ms: "M2", role: "Keyboardis acara", base: "gaun", outer: null, hair: "panjang", hairColor: "P07", hat: "baret", acc: ["syal"], pal: ["P08", "P14", "P04"], trait: "rok panjang indigo + baret & syal krem" },
  { num: 23, id: "c23", name: "Ben", arch: "Cover Band", ms: "M2", role: "Gitaris pesta", base: "kemeja", outer: "rompi", hair: "belah", hairColor: "P01", hat: "pet", acc: ["sabuk"], pal: ["P04", "P06", "P09"], trait: "rompi oak + topi pet tomat + belah tengah" },
  { num: 24, id: "c24", name: "Priya", arch: "Cover Band", ms: "M2", role: "Penyanyi latar", base: "cutbray", outer: "kardigan", hair: "sanggul", hairColor: "P00", hat: null, acc: ["gelang"], pal: ["P09", "P05", "P15"], trait: "kardigan pasir + atasan tomat + sanggul" },
  { num: 25, id: "c25", name: "Tomas", arch: "Cover Band", ms: "M2", role: "Bassis reguler", base: "kaus", outer: "flanel", hair: "pendek", hairColor: "P07", hat: "bucket", acc: ["tas_selempang"], pal: ["P03", "P11", "P00"], trait: "flanel teal + topi bucket & tas arang" },
  { num: 26, id: "c26", name: "Yuki", arch: "Synth Duo", ms: "M2", role: "Pemain synth", base: "kaus", outer: "mantel", hair: "bob", hairColor: "P15", hat: null, acc: ["headphone"], pal: ["P14", "P11", "P08"], trait: "mantel teal + bob kapur + headphone amber" },
  { num: 27, id: "c27", name: "Ravi", arch: "Synth Duo", ms: "M2", role: "Programmer beat", base: "kaus", outer: "hoodie", hair: "pendek", hairColor: "P00", hat: "bucket", acc: ["headphone", "ransel"], pal: ["P01", "P14", "P11"], trait: "hoodie indigo + bucket & headphone teal" },
  { num: 28, id: "c28", name: "Lena", arch: "Synth Duo", ms: "M2", role: "Vokalis elektro", base: "gaun", outer: "jaket", hair: "kuncir", hairColor: "P08", hat: null, acc: ["gelang"], pal: ["P11", "P00", "P10"], trait: "jaket arang + gaun teal + gelang mustard" },
  { num: 29, id: "c29", name: "Victor", arch: "Synth Duo", ms: "M2", role: "Perancang suara", base: "kemeja", outer: "mantel", hair: "poni", hairColor: "P01", hat: "kupluk", acc: ["tas_selempang"], pal: ["P02", "P00", "P11"], trait: "mantel arang + kupluk & tas teal" },
  { num: 30, id: "c30", name: "Ada", arch: "Synth Duo", ms: "M2", role: "Pemain pad drum", base: "celana_pendek", outer: "hoodie", hair: "belah", hairColor: "P00", hat: "pet_balik", acc: ["headphone"], pal: ["P14", "P03", "P09"], trait: "hoodie perak + belah tengah + pet balik" },

  // #31–#40: Jazz Quartet (4), Metal Four-piece (3), Pop Group (3)
  { num: 31, id: "c31", name: "Malik", arch: "Jazz Quartet", ms: "M2", role: "Pemain saksofon", base: "kemeja", outer: "mantel", hair: "pendek", hairColor: "P01", hat: "baret", acc: ["dasi"], pal: ["P04", "P07", "P08"], trait: "mantel walnut + baret & dasi amber" },
  { num: 32, id: "c32", name: "Grace", arch: "Jazz Quartet", ms: "M2", role: "Vokalis lounge", base: "gaun", outer: "kardigan", hair: "sanggul", hairColor: "P00", hat: null, acc: ["syal"], pal: ["P12", "P05", "P04"], trait: "atasan bata + rok & kardigan pasir + syal" },
  { num: 33, id: "c33", name: "Ivan", arch: "Jazz Quartet", ms: "M2", role: "Bassis akustik", base: "kemeja", outer: "rompi", hair: "belah", hairColor: "P05", hat: "baret", acc: ["dasi", "sabuk"], pal: ["P05", "P00", "P06"], trait: "rompi arang + baret & dasi oak" },
  { num: 34, id: "c34", name: "Rosa", arch: "Jazz Quartet", ms: "M2", role: "Pianis jazz", base: "cutbray", outer: "kardigan", hair: "bob", hairColor: "P07", hat: null, acc: ["syal", "tas_selempang"], pal: ["P15", "P14", "P05"], trait: "kardigan indigo + syal & tas pasir" },
  { num: 35, id: "c35", name: "Axel", arch: "Metal Four-piece", ms: "M2", role: "Gitaris melodi", base: "kaus", outer: "jaket", hair: "panjang", hairColor: "P00", hat: null, acc: ["sabuk", "gelang"], pal: ["P01", "P00", "P03"], trait: "jaket arang + rambut panjang + gesper perak" },
  { num: 36, id: "c36", name: "Dante", arch: "Metal Four-piece", ms: "M2", role: "Drummer ganda", base: "kaus", outer: "rompi", hair: "panjang", hairColor: "P07", hat: "bandana", acc: ["gelang"], pal: ["P00", "P02", "P12"], trait: "rompi sabak + rambut walnut + bandana bata" },
  { num: 37, id: "c37", name: "Bruno", arch: "Metal Four-piece", ms: "M2", role: "Vokalis metal", base: "cutbray", outer: "mantel", hair: "mengembang", hairColor: "P00", hat: null, acc: ["sabuk"], pal: ["P00", "P01", "P09"], trait: "mantel grafit + rambut mengembang + gesper" },
  { num: 38, id: "c38", name: "Chloe", arch: "Pop Group", ms: "M2", role: "Vokalis pop", base: "gaun", outer: "jaket", hair: "kuncir", hairColor: "P05", hat: "baret", acc: ["gelang"], pal: ["P10", "P15", "P09"], trait: "jaket kapur + atasan mustard + baret tomat" },
  { num: 39, id: "c39", name: "Luca", arch: "Pop Group", ms: "M2", role: "Penari & vokal", base: "kaus", outer: "hoodie", hair: "poni", hairColor: "P07", hat: "pet", acc: ["ransel"], pal: ["P15", "P10", "P11"], trait: "hoodie mustard + topi pet & ransel teal" },
  { num: 40, id: "c40", name: "Nina", arch: "Pop Group", ms: "M2", role: "Gitaris pop", base: "celana_pendek", outer: "kardigan", hair: "panjang", hairColor: "P08", hat: "bucket", acc: ["tas_selempang"], pal: ["P04", "P11", "P10"], trait: "kardigan teal + rambut amber + bucket" },
];

// D28: common NPCs get natural, neutral skin tones and a simple original face (band members
// keep the grey, faceless look of D14+). Skin is a Roblox body colour, not part of T_Palette_512.
export const COMMON_SKIN_TONES = [
  { id: "S1", hex: "#F1D3BD", name: "light" },
  { id: "S2", hex: "#E2B796", name: "light warm" },
  { id: "S3", hex: "#C99872", name: "medium" },
  { id: "S4", hex: "#A87752", name: "medium deep" },
  { id: "S5", hex: "#7E573B", name: "deep" },
  { id: "S6", hex: "#5B3D2A", name: "deep rich" },
];
// Face = a decal on the head in Roblox (original art, no real person). Drawn here as thin boxes
// placed fully outside the head cylinder (r = 0.6) so they never z-fight with it.
export const COMMON_FACES = ["smile", "calm", "open"];
// Near-black ink + a cream catchlight in each eye, so the face reads on every skin tone
// (checked on the deepest tone S6, where plain dark ink alone was too faint).
const FACE_INK = "#140F11";
const FACE_LIGHT = "#F6F2EC";
function npcFace(expr) {
  const z0 = 0.605, z1 = 0.635, z2 = 0.645;
  const p = [
    box("Mata kiri", FACE_INK, [-0.27, 4.44, z0], [-0.15, 4.58, z1]),
    box("Mata kanan", FACE_INK, [0.15, 4.44, z0], [0.27, 4.58, z1]),
    box("Kilau mata kiri", FACE_LIGHT, [-0.20, 4.52, z1], [-0.16, 4.56, z2]),
    box("Kilau mata kanan", FACE_LIGHT, [0.22, 4.52, z1], [0.26, 4.56, z2]),
  ];
  if (expr === "smile") {
    p.push(box("Mulut", FACE_INK, [-0.16, 4.22, z0], [0.16, 4.27, z1]));
    p.push(box("Sudut mulut", FACE_INK, [-0.21, 4.26, z0], [-0.15, 4.31, z1]));
    p.push(box("Sudut mulut", FACE_INK, [0.15, 4.26, z0], [0.21, 4.31, z1]));
  } else if (expr === "open") {
    p.push(box("Mulut", FACE_INK, [-0.08, 4.18, z0], [0.08, 4.30, z1]));
  } else {
    p.push(box("Mulut", FACE_INK, [-0.11, 4.23, z0], [0.11, 4.27, z1]));
  }
  return p;
}
export const npcSkin = (npc) => COMMON_SKIN_TONES[(npc.num - 1) % COMMON_SKIN_TONES.length];
export const npcFaceOf = (npc) => COMMON_FACES[(npc.num - 1) % COMMON_FACES.length];

const npcSlots = (npc) => ({ a: C[npc.pal[0]], b: C[npc.pal[1]], c: C[npc.pal[2]] });
const buildCommonNpc = (npc) => {
  const skin = npcSkin(npc).hex;
  const body = commonKitMember({
    base: npc.base,
    outer: npc.outer,
    hair: npc.hair,
    hairColor: C[npc.hairColor],
    hat: npc.hat,
    acc: npc.acc,
  }, npcSlots(npc));
  // The shared kit paints bare skin with the grey reference colour; recolour it per NPC.
  return [...body.map((p) => (p.color === AVATAR_GREY ? { ...p, color: skin } : p)), ...npcFace(npcFaceOf(npc))];
};

function commonGradeKitSheet() {
  const N = "Klien Biasa & Kit Harian — 40 NPC (R15)";
  titlePart(N, "NPC klien biasa (tanpa label grade, D28) · warna kartu UI #968E84 · kit kostum R15 bersama + 11 bagian harian · palet T_Palette_512 saja, tanpa glow · kulit netral (6 nada) + wajah sederhana");
  const g = 12;
  // Baris 1: warna kartu klien biasa (bukan grade), grade band istimewa sebagai pembanding, distribusi arketipe
  const nearPort = PORT_REF.map(([k, v]) => [k, deltaE(CLIENT_CARD.hex, v)]).sort((a, b) => a[1] - b[1]);
  const nearGrade = GRADES.map((gr) => [gr.name, deltaE(CLIENT_CARD.hex, gr.hex)]).sort((a, b) => a[1] - b[1]);
  let c1 = `<rect width="460" height="300" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
  c1 += `<text x="14" y="34" font-size="15" font-weight="700" fill="${INK}" ${FONT}>Kartu klien biasa</text>`;
  c1 += `<rect x="356" y="14" width="90" height="56" rx="6" fill="${CLIENT_CARD.hex}" stroke="${INK}" stroke-width="0.6"/>`;
  [
    [`${CLIENT_CARD.hex} · ${CLIENT_CARD.word}`, 700],
    [`Teks di atasnya: ${CLIENT_CARD.ink} · kontras ${contrast(CLIENT_CARD.hex, CLIENT_CARD.ink).toFixed(2)}:1 (AA >= 4,5)`, 400],
    [`ΔE terdekat (port/glow): ${nearPort[0][0]} ${nearPort[0][1].toFixed(1)}, ${nearPort[1][0]} ${nearPort[1][1].toFixed(1)} (min ≥ 30)`, 400],
    [`ΔE ke grade: ${nearGrade[0][0]} ${nearGrade[0][1].toFixed(1)}, ${nearGrade[1][0]} ${nearGrade[1][1].toFixed(1)}`, 400],
    ["Bukan grade: klien biasa tidak memakai label grade (D28)", 700],
    ["Peran: klien harian · alat koleksi / pajangan: TIDAK ADA", 400],
    ["Kostum: R15 kit bersama (0 glow, ≤ 1.500 tris, 1 MAT_Palette)", 400],
  ].forEach(([t, w], k) => (c1 += `<text x="14" y="${92 + k * 27}" font-size="11.5" font-weight="${w}" fill="${INK}" ${FONT}>${esc(t)}</text>`));
  part(N, "Kartu klien biasa", 24, 96, 460, 300, c1);

  let c2 = `<rect width="740" height="300" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>GRADE HANYA UNTUK BAND ISTIMEWA (D16–D17) · klien biasa tanpa grade</text>`;
  const allGrades = [
    [GRADES[0], "25 band", "Pasokan 5.000", "Alat arketipe + 1 aksen · 0 glow"],
    [GRADES[1], "10 band", "Pasokan 1.500", "1 detail unik · 1 _Glow · semi-unik"],
    [GRADES[2], "4 band", "Pasokan 500", "Bentuk khas · 1–2 _Glow · anggota unik"],
    [GRADES[3], "1 band", "Pasokan 50", "Bentuk unik · ≥3 _Glow · pajangan khusus"],
  ];
  allGrades.forEach(([gr, cnt, sup, desc], i) => {
    const y = 44 + i * 48;
    c2 += gradeChip(gr, 14, y + 4, 130, 30).replace(/font-size="15"/, 'font-size="11.5"');
    c2 += `<text x="158" y="${y + 18}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(cnt)} · ${esc(sup)}</text>`;
    c2 += `<text x="158" y="${y + 34}" font-size="11" fill="${MUTED}" ${FONT}>${esc(desc)}</text>`;
  });
  part(N, "Spektrum grade", 24 + 460 + g, 96, 740, 300, c2);

  let c3 = `<rect width="648" height="300" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>DISTRIBUSI 40 NPC LINTAS 9 ARKETIPE (GDD §4.1)</text>`;
  ARCH_ORDER.forEach(([a, ms, cnt], i) => {
    const col = i < 5 ? 0 : 1, row = i < 5 ? i : i - 5;
    const bx = 14 + col * 316, by = 44 + row * 46;
    c3 += `<rect x="${bx}" y="${by}" width="302" height="38" rx="6" fill="#F8F5F0" stroke="#DDD6CC"/>`;
    c3 += `<text x="${bx + 10}" y="${by + 23}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(a)}</text>`;
    c3 += `<text x="${bx + 292}" y="${by + 23}" text-anchor="end" font-size="11.5" fill="${MUTED}" ${FONT}>${ms} · ${cnt} NPC</text>`;
  });
  c3 += `<text x="14" y="286" font-size="11" fill="${MUTED}" ${FONT}>100% memakai R15 + kit bersama + T_Palette_512 (ganti warna via UV/Color di Roblox).</text>`;
  part(N, "Distribusi arketipe", 24 + 460 + g + 740 + g, 96, 648, 300, c3);

  // Baris 2 & 3: 11 bagian kit harian baru + 1 kartu ringkasan anggaran
  const mannequin = r15({ shirt: "#E4E0DA", pants: "#D2CDC6", shoes: "#BDB8B1" });
  const S = KIT_DEMO_SLOTS;
  const newParts = [
    ["Dasar · Celana pendek", "id: celana_pendek", COMMON_KIT_BASE.celana_pendek.build(S), "front"],
    ["Dasar · Overall", "id: overall", COMMON_KIT_BASE.overall.build(S), "front"],
    ["Rambut · Bob sebahu", "id: bob", [...mannequin, ...COMMON_KIT_HAIR.bob.build(C.P07)], "q34"],
    ["Rambut · Belah tengah", "id: belah", [...mannequin, ...COMMON_KIT_HAIR.belah.build(C.P00)], "front"],
    ["Topi · Pet dibalik", "id: pet_balik", [...mannequin, ...COMMON_KIT_HAIR.pendek.build(C.P00), ...COMMON_KIT_HAT.pet_balik.build(S)], "back"],
    ["Topi · Ikat kepala", "id: bandana", [...mannequin, ...COMMON_KIT_HAIR.pendek.build(C.P00), ...COMMON_KIT_HAT.bandana.build(S)], "back"],
    ["Luaran · Kardigan", "id: kardigan", [...mannequin, ...COMMON_KIT_OUTER.kardigan.build(S)], "front"],
    ["Luaran · Flanel", "id: flanel", [...mannequin, ...COMMON_KIT_OUTER.flanel.build(S)], "q34"],
    ["Aksesori · Tas selempang", "id: tas_selempang", [...mannequin, ...COMMON_KIT_ACC.tas_selempang.build(S)], "front"],
    ["Aksesori · Ransel", "id: ransel", [...mannequin, ...COMMON_KIT_ACC.ransel.build(S)], "back"],
    ["Aksesori · Dasi tipis", "id: dasi", [...COMMON_KIT_BASE.kemeja.build(S), ...COMMON_KIT_ACC.dasi.build(S)], "front"],
  ];
  const kw = 304, kh = 420, kg = 10;
  newParts.forEach(([title, sub, prims, view], i) => {
    const r = Math.floor(i / 6), col = i % 6;
    const px = 24 + col * (kw + kg), py = 408 + r * (kh + 12);
    part(N, title, px, py, kw, kh, fitCell(prims, view, 0, 0, kw, kh, { title: title.toUpperCase(), sub, pad: 24 }));
  });
  let bud = `<rect width="${kw}" height="${kh}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/><text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>TOTAL KIT TERSEDIA</text>`;
  [
    ["Dasar", "6 jenis (4 Rare + 2 baru)", "kaus, kemeja, cutbray, gaun, celana_pendek, overall"],
    ["Rambut", "8 gaya (6 Rare + 2 baru)", "pendek, panjang, sanggul, kuncir, mengembang, poni, bob, belah"],
    ["Topi", "6 gaya (4 Rare + 2 baru)", "kupluk, pet, bucket, baret, pet_balik, bandana"],
    ["Luaran", "6 jenis (4 Rare + 2 baru)", "jaket, rompi, mantel, hoodie, kardigan, flanel"],
    ["Aksesori", "7 jenis (4 Rare + 3 baru)", "syal, sabuk, gelang, headphone, tas_selempang, ransel, dasi"],
  ].forEach(([h1, h2, h3], idx) => {
    const by = 48 + idx * 66;
    bud += `<text x="14" y="${by}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(h1)} · ${esc(h2)}</text>`;
    wrapText(h3, 36).forEach((l, k) => (bud += `<text x="14" y="${by + 16 + k * 14}" font-size="10.5" fill="${MUTED}" ${FONT}>${esc(l.trim())}</text>`));
  });
  bud += `<text x="14" y="${kh - 20}" font-size="11" font-weight="700" fill="${INK}" ${FONT}>Target mesh: ≤ 1.500 tris/NPC · 0 glow</text>`;
  part(N, "Ringkasan kit", 24 + 5 * (kw + kg), 408 + kh + 12, kw, kh, bud);

  // Baris 4: 8 sampel NPC Common lintas arketipe (3/4 sejajar, dibagi 2 part agar SVG ringan)
  const samples = [0, 5, 11, 16, 20, 25, 30, 38].map((idx) => COMMON_NPCS[idx]);
  const cam34 = camera("q34"), S34 = 34;
  [0, 1].forEach((half) => {
    const sub = samples.slice(half * 4, half * 4 + 4);
    let r4 = `<rect width="930" height="264" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
    if (half === 0) r4 += `<text x="14" y="24" font-size="13" font-weight="700" fill="${INK}" ${FONT}>CONTOH RAKITAN 3/4 (8 SAMPEL LINTAS ARKETIPE)</text>`;
    else r4 += `<text x="14" y="24" font-size="11" fill="${MUTED}" ${FONT}>Skala dan gaya R15 seragam · warna dari T_Palette_512 · 0 glow</text>`;
    sub.forEach((npc, i) => {
      const prims = buildCommonNpc(npc), b = bounds(prims, cam34);
      const cx = 116 + i * 232;
      r4 += drawModel(prims, cam34, { S: S34, ox: cx - ((b.x0 + b.x1) / 2) * S34, oy: 222 - b.y1 * S34 });
      r4 += `<text x="${cx}" y="240" text-anchor="middle" font-size="11.5" font-weight="700" fill="${INK}" ${FONT}>#${String(npc.num).padStart(2, "0")} ${esc(npc.name)}</text>`;
      r4 += `<text x="${cx}" y="255" text-anchor="middle" font-size="10" fill="${MUTED}" ${FONT}>${esc(npc.arch)}</text>`;
    });
    part(N, `Sampel rakitan ${half + 1}`, 24 + half * 942, 1272, 930, 264, r4);
  });
  return N;
}

function commonNpcCard(npc, cw = 364, ch = 466) {
  const numStr = `#${String(npc.num).padStart(2, "0")}`;
  let s = `<rect width="${cw}" height="${ch}" rx="10" fill="#FFFFFF" stroke="#DDD6CC"/>`;
  s += `<text x="14" y="24" font-size="15" font-weight="700" fill="${INK}" ${FONT}>${numStr} ${esc(npc.name)}</text>`;
  s += `<text x="14" y="42" font-size="11" fill="${MUTED}" ${FONT}>${esc(npc.arch)} (${npc.ms}) · ${esc(npc.role)}</text>`;
  s += `<line x1="14" y1="50" x2="${cw - 14}" y2="50" stroke="#EFEAE2"/>`;

  const prims = buildCommonNpc(npc);
  const camF = camera("front"), bF = bounds(prims, camF);
  const Sf = Math.min(48, 175 / (bF.x1 - bF.x0), 285 / (bF.y1 - bF.y0));
  const groundY = 352;
  s += drawModel(prims, camF, { S: Sf, ox: 112 - ((bF.x0 + bF.x1) / 2) * Sf, oy: groundY - bF.y1 * Sf });
  s += `<text x="112" y="366" text-anchor="middle" font-size="9.5" fill="${MUTED}" ${FONT}>depan</text>`;

  const camB = camera("back"), bB = bounds(prims, camB);
  const Sb = Math.min(36, 125 / (bB.x1 - bB.x0), 230 / (bB.y1 - bB.y0));
  s += drawModel(prims, camB, { S: Sb, ox: 282 - ((bB.x0 + bB.x1) / 2) * Sb, oy: groundY - bB.y1 * Sb });
  s += `<text x="282" y="366" text-anchor="middle" font-size="9.5" fill="${MUTED}" ${FONT}>belakang</text>`;

  s += `<line x1="14" y1="376" x2="${cw - 14}" y2="376" stroke="#EFEAE2"/>`;
  [...npc.pal, npc.hairColor].forEach((pid, k) => {
    const sx = 14 + k * 28;
    s += `<rect x="${sx}" y="384" width="22" height="14" rx="3" fill="${C[pid]}" stroke="${INK}" stroke-width="0.6"/>`;
  });
  const skin = npcSkin(npc);
  s += `<circle cx="133" cy="391" r="7" fill="${skin.hex}" stroke="${INK}" stroke-width="0.6"/>`;
  s += `<text x="146" y="395" font-size="10.5" fill="${INK}" ${FONT}>${npc.pal.join("/")} · R:${npc.hairColor} · ${skin.id} · ${npcFaceOf(npc)}</text>`;
  const recipe = [npc.base, npc.outer, npc.hair, npc.hat, ...npc.acc].filter(Boolean).join(" + ");
  s += `<text x="14" y="418" font-size="10.5" font-weight="700" fill="${INK}" ${FONT}>${esc(recipe.length > 48 ? recipe.slice(0, 47) + "…" : recipe)}</text>`;
  s += `<text x="14" y="438" font-size="10.5" fill="${MUTED}" ${FONT}>${esc(npc.trait.length > 50 ? npc.trait.slice(0, 49) + "…" : npc.trait)}</text>`;
  return s;
}

function commonNpcBatchSheet(rangeLabel, subTitle, npcs) {
  const N = `NPC Common ${rangeLabel} — ${subTitle}`;
  titlePart(N, `Klien biasa (tanpa grade, D28) · R15 kit bersama + 11 bagian harian · tampilan depan (kiri) & belakang (kanan) · palet T_Palette_512 saja, tanpa glow`);
  const cw = 364, ch = 466, g = 12;
  npcs.forEach((npc, i) => {
    const col = i % 5, row = Math.floor(i / 5);
    const x = 24 + col * (cw + g), y = 96 + row * (ch + g);
    part(N, `#${String(npc.num).padStart(2, "0")} ${npc.name}`, x, y, cw, ch, commonNpcCard(npc, cw, ch));
  });
  return N;
}

function commonRosterSheet() {
  const N = "Roster 40 NPC Common — tabel lengkap";
  titlePart(N, "40 NPC klien reguler berpeluang muncul tinggi · 9 arketipe GDD §4.1 · kombinasi R15 kit + palet T_Palette_512 · kulit netral + wajah sederhana (D28), tanpa glow");
  const rowH = 30, y0 = 96;
  const cols = [
    ["#", 36], ["ID", 46], ["Nama", 78], ["Arketipe", 128], ["MS", 36],
    ["Peran", 136], ["Palet (a/b/c · R)", 150], ["Dasar + Luaran", 210],
    ["Kepala (Rambut / Topi)", 215], ["Aksesori", 170], ["Ciri visual", 670],
  ];
  let x = 24;
  const xs = cols.map(([, w]) => { const v = x; x += w; return v; });
  const slices = [[0, 14], [14, 27], [27, 40]];
  let curY = y0;
  slices.forEach(([a, b], idx) => {
    const chunk = COMMON_NPCS.slice(a, b);
    const hdr = idx === 0 ? 30 : 0;
    const h = hdr + chunk.length * rowH + (idx === 2 ? 18 : 0);
    let s = `<rect width="1920" height="${h}" fill="#FFFFFF"/>`;
    if (idx === 0) cols.forEach(([t], i) => (s += `<text x="${xs[i] + 4}" y="20" font-size="11.5" font-weight="700" fill="${INK}" ${FONT}>${esc(t)}</text>`));
    chunk.forEach((n, r) => {
      const y = hdr + r * rowH;
      if ((a + r) % 2) s += `<rect x="20" y="${y}" width="1880" height="${rowH}" fill="#F8F5F0"/>`;
      s += `<text x="${xs[0] + 4}" y="${y + 20}" font-size="11" fill="${MUTED}" ${FONT}>${String(n.num).padStart(2, "0")}</text>`;
      s += `<text x="${xs[1] + 4}" y="${y + 20}" font-size="11" fill="${MUTED}" ${FONT}>${n.id}</text>`;
      s += `<text x="${xs[2] + 4}" y="${y + 20}" font-size="12" font-weight="700" fill="${INK}" ${FONT}>${esc(n.name)}</text>`;
      s += `<text x="${xs[3] + 4}" y="${y + 20}" font-size="11" fill="${INK}" ${FONT}>${esc(n.arch)}</text>`;
      s += `<text x="${xs[4] + 4}" y="${y + 20}" font-size="11" fill="${MUTED}" ${FONT}>${n.ms}</text>`;
      s += `<text x="${xs[5] + 4}" y="${y + 20}" font-size="11" fill="${INK}" ${FONT}>${esc(n.role)}</text>`;
      [...n.pal, n.hairColor].forEach((pid, k) => (s += `<rect x="${xs[6] + 4 + k * 20}" y="${y + 7}" width="16" height="16" rx="3" fill="${C[pid]}" stroke="${INK}" stroke-width="0.5"/>`));
      s += `<text x="${xs[6] + 88}" y="${y + 19}" font-size="10" fill="${MUTED}" ${FONT}>${n.pal.join("/")}</text>`;
      s += `<text x="${xs[7] + 4}" y="${y + 20}" font-size="11" fill="${INK}" ${FONT}>${esc([n.base, n.outer].filter(Boolean).join(" + "))}</text>`;
      s += `<text x="${xs[8] + 4}" y="${y + 20}" font-size="11" fill="${INK}" ${FONT}>${esc([`${n.hair}(${n.hairColor})`, n.hat].filter(Boolean).join(" + "))}</text>`;
      s += `<text x="${xs[9] + 4}" y="${y + 20}" font-size="11" fill="${INK}" ${FONT}>${esc(n.acc.join(", ") || "—")}</text>`;
      s += `<text x="${xs[10] + 4}" y="${y + 20}" font-size="11" fill="${MUTED}" ${FONT}>${esc(n.trait)}</text>`;
    });
    part(N, `Tabel roster ${idx + 1}`, 0, curY, 1920, h, s);
    curY += h;
  });
  return { N, H: curY + 12 };
}

function commonSilhouetteSheet() {
  const N = "Uji siluet & skala — NPC Common (lintas arketipe)";
  titlePart(N, "Hitam polos · baris 1: 12 sampel ukuran HP (1 stud = 14 px) + mic stand & amp studio · baris 2: 9 wakil arketipe diperbesar (1 stud = 36 px) vs Rook (Legendary)");
  const camF = camera("front"), camQ = camera("q34");

  const mobileItems = [
    ...[0, 3, 5, 9, 11, 13, 16, 21, 25, 30, 34, 38].map((i) => [`#${String(COMMON_NPCS[i].num).padStart(2, "0")} ${COMMON_NPCS[i].name}`, buildCommonNpc(COMMON_NPCS[i]), camF]),
    ["Mic + stand", [...standTier(1), ...translate(micTier(1), [0, MIC_ON_STAND_Y, 0])], camF],
    ["Amp T1", ampTier(1), camQ],
  ];
  let r1 = `<rect width="1920" height="250" fill="#FFFFFF"/><text x="24" y="24" font-size="14" font-weight="700" fill="${INK}" ${FONT}>Ukuran HP · 1 stud = 14 px (12 NPC Common + alat studio)</text>`;
  let cur = 36;
  for (const [lbl, prims, cam] of mobileItems) {
    const b = bounds(prims, cam), S = 14;
    r1 += drawModel(prims, cam, { S, ox: cur - b.x0 * S, oy: 206 - b.y1 * S }, { silhouette: true });
    const wpx = (b.x1 - b.x0) * S;
    r1 += `<text x="${f1(cur + wpx / 2)}" y="226" text-anchor="middle" font-size="10.5" fill="${MUTED}" ${FONT}>${esc(lbl)}</text>`;
    cur += Math.max(wpx, 84) + 38;
  }
  part(N, "Siluet ukuran HP", 0, 96, 1920, 250, r1);

  const archReps = [0, 9, 13, 16, 20, 25, 30, 34, 37].map((i) => [`${COMMON_NPCS[i].name} (${COMMON_NPCS[i].arch.split(" ")[0]})`, buildCommonNpc(COMMON_NPCS[i])]);
  archReps.push(["Rook (Legendary)", HOWL_MEMBERS[0].build()]);
  let r2 = `<rect width="1920" height="560" fill="#FFFFFF"/><text x="24" y="24" font-size="14" font-weight="700" fill="${INK}" ${FONT}>Diperbesar · depan · 1 stud = 36 px (9 wakil arketipe Common vs 1 Legendary)</text>`;
  cur = 36;
  for (const [lbl, prims] of archReps) {
    const b = bounds(prims, camF), S = 36;
    r2 += drawModel(prims, camF, { S, ox: cur - b.x0 * S, oy: 510 - b.y1 * S }, { silhouette: true });
    const wpx = (b.x1 - b.x0) * S;
    r2 += `<text x="${f1(cur + wpx / 2)}" y="534" text-anchor="middle" font-size="11.5" fill="${MUTED}" ${FONT}>${esc(lbl)}</text>`;
    cur += Math.max(wpx, 145) + 36;
  }
  part(N, "Siluet diperbesar", 0, 358, 1920, 560, r2);
  return N;
}

// ---------------------------------------------------------------- tulis
function write(rel, content) {
  const p = path.join(OUT, rel);
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, content);
  console.log(`${rel}  ${(content.length / 1024).toFixed(1)} KB`);
}

write("palette/palette_sheet.svg", paletteParts(paletteSheet()));
write("palette/T_Palette_512.svg", paletteTexture());
write("SM_Mic_Dynamic/SM_Mic_Dynamic_sheet.svg", micSheet());
write("SM_Amp_Basic/SM_Amp_Basic_sheet.svg", ampSheet());
write("silhouette/silhouette_styletile.svg", silhouetteSheet());
write("SM_Mic_Dynamic/SM_Mic_Dynamic_tiers.svg", micTierSheet());
write("SM_Amp_Basic/SM_Amp_Basic_tiers.svg", ampTierSheet());
write("palette/glow_palette.svg", glowPaletteSheet());
write("SM_MicStand/SM_MicStand_sheet.svg", micStandSheet());
write("SM_PowerStrip_4/SM_PowerStrip_4_sheet.svg", powerStripSheet());
for (const [k, svg] of guitarSheets()) write(`SM_Guitar_${k}/SM_Guitar_${k}_sheet.svg`, svg);
write("SM_Mixer_4ch/SM_Mixer_4ch_sheet.svg", mixerSheet());
// Lembar yang dibuat dari bagian (FIGMA_PARTS) saja: susun jadi satu SVG untuk repo.
function composeSheet(name, W, H) {
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><rect width="${W}" height="${H}" fill="#F6F2EC"/>`;
  for (const p of FIGMA_PARTS[name]) s += `<g transform="translate(${p.x} ${p.y})">${p.svg.replace(/^<svg[^>]*>/, "").replace(/<\/svg>$/, "")}</g>`;
  return s + "</svg>";
}
write("SM_Plug/SM_Plug_sheet.svg", composeSheet(plugsSheet(), 1920, 1070));
write("Room_GarageBooth/Room_GarageBooth_sheet.svg", composeSheet(roomSheet(), 1920, 1590));
for (const n of tierSheets()) write(`tiers/${n.split(" ")[0]}_tiers.svg`, composeSheet(n, 1920, 650));
write("silhouette/silhouette_final.svg", composeSheet(silhouetteFinal(), 1920, 920));
// aset M1 tambahan (ART.md §7.2, D11)
write("SM_Mixer_2ch/SM_Mixer_2ch_sheet.svg", mixer2Sheet());
write("SM_Speaker_Small/SM_Speaker_Small_sheet.svg", speakerSheet());
write("SM_Guitar_Acoustic/SM_Guitar_Acoustic_sheet.svg", acousticSheet());
write("SM_Rack_Slot/SM_Rack_Slot_sheet.svg", rackSheet());
write("Room_PracticeRoom/Room_PracticeRoom_sheet.svg", composeSheet(practiceRoomSheet(), 1920, 1590));
write("Decor_Basic/Decor_Basic_sheet.svg", composeSheet(decorSheet(), 1920, 1000));
write("silhouette/silhouette_m1.svg", composeSheet(silhouetteM1(), 1920, 920));
// band legendaris (GDD 16, D13) — tile Rock
write(`${LEG_DIR}/copper-howl_identity.svg`, composeSheet(howlIdentity(), 1920, 1000));
write(`${LEG_DIR}/copper-howl_members.svg`, composeSheet(howlMembers(), 1920, 1000));
write(`${LEG_DIR}/${HOWL_MESH}_sheet.svg`, howlGuitarSheet());
write(`${LEG_DIR}/${HOWL_MESH}_legendary.svg`, composeSheet(howlLegendarySheet(), 1920, 540));
write("legendary/SM_Display_Pedestal_sheet.svg", composeSheet(pedestalSheet(), 1920, 1000));
write(`${LEG_DIR}/copper-howl_silhouette.svg`, composeSheet(howlSilhouette(), 1920, 780));
for (const B of BANDS) writeBand(B);
// band istimewa per grade (GDD 16.0, D16) — Gate 1 & 2
write("special/grade-system/grade_system.svg", composeSheet(gradeSystemSheet(), 1920, 1600));
write("special/grade-system/rare_costume_kit.svg", composeSheet(costumeKitSheet(), 1920, 1470));
write("special/mythic/mythic_options.svg", composeSheet(mythicOptionsSheet(), 1920, 1460));
for (const B of SPECIALS) writeSpecial(B);
write("map/plot_plan.svg", composeSheet(plotPlanSheet(), 1920, 1130));
{ const sp = serverPlanSheet(); write("map/server_plan.svg", composeSheet(sp.N, 1920, sp.H)); }
write("map/flows.svg", composeSheet(flowsSheet(), 1920, 96 + 3 * 182 + 12));
write("map/building/building_5f_concept.svg", composeSheet(buildingConceptSheet(), 1920, 96 + 2 * 572 + 24));
write("map/building/building_floor_facades.svg", composeSheet(floorFacadeSheet(), 1920, 96 + 2 * 372 + 250 + 24));
// plot melebar satu lantai (D24) — R1
write("map/expand/plot_expand_plan.svg", composeSheet(xExpandPlanSheet(), 1920, 96 + 680 + 24));
{ const r = xExpandStagesSheet(); write("map/expand/plot_expand_stages.svg", composeSheet(r.N, 1920, r.H)); }
{ const r = xPovSheet(); write("map/expand/plot_expand_pov.svg", composeSheet(r.N, 1920, r.H)); }
{ const r = xServerSheet(); write("map/expand/server_plan_expand.svg", composeSheet(r.N, 1920, r.H)); }
{ const r = xNightFacadeSheet(); write("map/expand/plot_expand_night_facades.svg", composeSheet(r.N, 1920, r.H)); }
// Music Store: tulis
for (const [f, fn] of [["store_plan", storePlanSheet], ["store_exterior", storeExteriorSheet], ["store_views", storeViewsSheet], ["store_interior", storeInteriorSheet], ["store_furniture", storeFurnitureSheet], ["store_mesh_table", storeMeshSheet]]) { const r = fn(); write(`music-store/${f}.svg`, composeSheet(r.N, 1920, r.H)); }
storeUiWrite();
// M2 — Band Room
m2Write();
write("map/facades.svg", composeSheet(facadesSheet(), 1920, 96 + 2 * 342 + 420 + 24));
write("map/city_moodboard.svg", composeSheet(cityMoodboard(), 1920, 96 + 640 + 12 + 120 + 24));
write("special/roster/roster_35.svg", composeSheet(rosterSheet(), 1920, 96 + 30 * (ROSTER.length + 1) + 60));
write("special/roster/ROSTER.md", [
  "# Roster band istimewa — Rare 25 + Epic 10 (D16 Gate 4)",
  "",
  "Dibuat otomatis dari `ROSTER` di `_tools/gen.mjs` (jangan edit tangan). Cek nama: `legendary/NAME_CHECK.md`.",
  "★ = usulan gelombang M3 (Epic 4 + Rare 8). ¹ = arketipe dasar alat baru dirancang di M2 (ART.md §7.3).",
  "",
  "| ★ | id | Nama | Grade | Tema | Genre / era | Palet | Alat | Detail grade | Lore | Cek nama |",
  "|---|---|---|---|---|---|---|---|---|---|---|",
  ...ROSTER.map(([id, name, grade, theme, genre, pal, inst, detail, lore, check, hasBase]) =>
    `| ${M3_PICK.includes(id) ? "★" : ""} | \`${id}\` | ${name} | ${GRADES.find((g) => g.id === grade).name} | ${theme} | ${genre} | ${pal.join(", ")} | ${inst}${hasBase ? "" : " ¹"} | ${detail} | ${lore} | ${check} |`),
  "",
].join("\n"));
console.log(`  [roster] ${ROSTER.length} band: epic ${ROSTER.filter((r) => r[2] === "epic").length}, rare ${ROSTER.filter((r) => r[2] === "rare").length}; M3 pick ${M3_PICK.length}`);
{
  const dir = "special/mythic/tidebell";
  write(`${dir}/tidebell_identity.svg`, composeSheet(bandIdentity(TIDEBELL), 1920, 1000));
  write(`${dir}/tidebell_members.svg`, composeSheet(bandMembers(TIDEBELL), 1920, 1000));
  write(`${dir}/${TB_MESH}_sheet.svg`, tidebellSheet());
  write(`${dir}/${TB_MESH}_storyboard.svg`, composeSheet(tidebellStoryboard(), 1920, 916));
  write(`${dir}/SM_Display_Mythic_Tidebell_sheet.svg`, composeSheet(tidebellDisplaySheet(), 1920, 1000));
  write(`${dir}/tidebell_silhouette.svg`, composeSheet(bandSilhouette(TIDEBELL), 1920, 780));
}
// NPC Common (40 karakter, chance muncul tinggi)
{
  write("common/common_kit.svg", composeSheet(commonGradeKitSheet(), 1920, 1560));
  write("common/common_npcs_01_10.svg", composeSheet(commonNpcBatchSheet("#01–#10", "Solo Acoustic & Podcast Duo", COMMON_NPCS.slice(0, 10)), 1920, 1060));
  write("common/common_npcs_11_20.svg", composeSheet(commonNpcBatchSheet("#11–#20", "Garage Duo & Punk Trio", COMMON_NPCS.slice(10, 20)), 1920, 1060));
  write("common/common_npcs_21_30.svg", composeSheet(commonNpcBatchSheet("#21–#30", "Cover Band & Synth Duo", COMMON_NPCS.slice(20, 30)), 1920, 1060));
  write("common/common_npcs_31_40.svg", composeSheet(commonNpcBatchSheet("#31–#40", "Jazz, Metal & Pop", COMMON_NPCS.slice(30, 40)), 1920, 1060));
  const cr = commonRosterSheet();
  write("common/common_roster_40.svg", composeSheet(cr.N, 1920, cr.H));
  write("common/common_silhouette_scale.svg", composeSheet(commonSilhouetteSheet(), 1920, 940));
  write("common/ROSTER_COMMON.md", [
    "# Roster 40 NPC Common — klien reguler studio (R15)",
    "",
    "Dibuat otomatis dari `COMMON_NPCS` di `_tools/gen.mjs` (jangan edit tangan).",
    `Klien biasa **tanpa label grade** (D28). Warna kartu UI: \`${CLIENT_CARD.hex}\` (${CLIENT_CARD.word}, kontras teks ${contrast(CLIENT_CARD.hex, CLIENT_CARD.ink).toFixed(2)}:1).`,
    "Figur R15, warna kulit netral (6 nada, `COMMON_SKIN_TONES`) dan wajah sederhana orisinal (3 ekspresi, `COMMON_FACES`) — D28, warna palet `T_Palette_512` saja, tanpa glow, tanpa alat koleksi.",
    "",
    "| # | ID | Nama | Arketipe | MS | Peran | Palet (a/b/c) | Kulit | Wajah | Rambut | Dasar + Luaran | Topi | Aksesori | Ciri Visual |",
    "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|",
    ...COMMON_NPCS.map((n) =>
      `| ${String(n.num).padStart(2, "0")} | \`${n.id}\` | ${n.name} | ${n.arch} | ${n.ms} | ${n.role} | ${n.pal.join(", ")} | ${npcSkin(n).id} (${npcSkin(n).hex}) | ${npcFaceOf(n)} | ${n.hair} (${n.hairColor}) | ${[n.base, n.outer].filter(Boolean).join(" + ")} | ${n.hat || "—"} | ${n.acc.join(", ") || "—"} | ${n.trait} |`),
    "",
  ].join("\n"));
  const nearPort = PORT_REF.map(([, v]) => deltaE(CLIENT_CARD.hex, v)).reduce((a, b) => Math.min(a, b));
  const nearGr = GRADES.map((gr) => deltaE(CLIENT_CARD.hex, gr.hex)).reduce((a, b) => Math.min(a, b));
  console.log(`  [client-card] ${CLIENT_CARD.hex} minΔE=${nearPort.toFixed(1)} minGradeΔE=${nearGr.toFixed(1)} kontras=${contrast(CLIENT_CARD.hex, CLIENT_CARD.ink).toFixed(2)}`);
  console.log(`  [common] ${COMMON_NPCS.length} NPCs across ${ARCH_ORDER.length} archetypes`);
}
for (const gr of GRADES) {
  const near = PORT_REF.map(([k, v]) => deltaE(gr.hex, v)).reduce((a, b) => Math.min(a, b));
  console.log(`  [grade] ${gr.name} ${gr.hex} minΔE=${near.toFixed(1)} kontras=${contrast(gr.hex, gr.ink).toFixed(2)}`);
}

// Bagian Figma (bukan untuk git): art/concept/_tools/build/figma_parts.json
const build = path.join(HERE, "build");
fs.mkdirSync(build, { recursive: true });
fs.writeFileSync(path.join(build, "figma_parts.json"), JSON.stringify(FIGMA_PARTS));
for (const [k, v] of Object.entries(FIGMA_PARTS))
  console.log(`  [figma] ${k}: ${v.map((p) => `${p.name}=${(p.svg.length / 1024).toFixed(1)}KB`).join(", ")}`);

fs.writeFileSync(path.join(build, "port_overlays.json"), JSON.stringify(PORT_OVERLAYS));
for (const [k, v] of Object.entries(PORT_OVERLAYS)) console.log(`  [ports] ${k}: ${v.map((p) => `${p.name}=${p.svg.length}`).join(", ")}`);
