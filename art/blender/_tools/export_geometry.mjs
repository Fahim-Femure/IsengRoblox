// Reads the approved 2D concept generator (art/concept/_tools/gen.mjs) and writes the 3D geometry
// behind every sheet to build/geometry.json, for build_assets.py to turn into Blender meshes.
// The concept stays the single source: gen.mjs is not edited. Its model part (everything above the
// section that writes the SVG files) is loaded together with the catalogue below.
//
// Run: node art/blender/_tools/export_geometry.mjs
// Axes as in gen.mjs: X right, Y up, Z front. 1 unit = 1 stud.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const BUILD = path.join(HERE, "build");
const GEN = path.resolve(HERE, "../../concept/_tools/gen.mjs");

const CATALOGUE = `
const __files = [];
const __file = (file, group, budget, assets) => __files.push({ file, group, budget, assets });
const __one = (name, prims, ports = [], extra = {}) => ({ name, prims, ports, ...extra });

// ---- devices, five tiers each (ART.md 7.1, 7.2)
const __ports = {
  SM_Mic_Dynamic: MIC_PORTS, SM_MicStand: [], SM_Amp_Basic: AMP_PORTS, SM_PowerStrip_4: POWER_PORTS,
  SM_Guitar_SStyle: GUITAR_PORTS, SM_Guitar_TStyle: GUITAR_PORTS, SM_Guitar_LPStyle: GUITAR_PORTS,
  SM_Guitar_Acoustic: GUITAR_PORTS, SM_Mixer_4ch: MIXER_PORTS, SM_Mixer_2ch: MIXER2_PORTS,
  SM_Speaker_Small: SPK_PORTS, SM_Rack_Slot: [],
};
const __budget = {
  SM_Mic_Dynamic: 800, SM_MicStand: 1200, SM_Amp_Basic: 2000, SM_PowerStrip_4: 1200, SM_Guitar_SStyle: 1200,
  SM_Guitar_TStyle: 1200, SM_Guitar_LPStyle: 1200, SM_Guitar_Acoustic: 1200, SM_Mixer_4ch: 2000,
  SM_Mixer_2ch: 2000, SM_Speaker_Small: 2000, SM_Rack_Slot: 2000,
};
for (const [mesh, fn] of TIER_DEVICES)
  __file(mesh, "devices", __budget[mesh], [1, 2, 3, 4, 5].map((t) => __one(mesh + "_T" + t, fn(t), __ports[mesh])));
__file("SM_Plug", "plugs", 800, PLUGS.map(([mesh, , prims]) => __one(mesh, prims)));

// ---- rooms and decor
__file("SM_Room_Garage", "rooms", 600, [
  __one("SM_Wall_Garage", wallModule()), __one("SM_Door_Garage", doorModule()),
  __one("SM_Floor_Garage", floorTile()), __one("SM_AcousticPanel", acousticPanel()),
]);
__file("SM_Room_Practice", "rooms", 600, [
  __one("SM_Wall_Practice", wallPractice()), __one("SM_Door_Practice", doorPractice()), __one("SM_Floor_Practice", floorPractice()),
]);
__file("SM_Decor_Basic", "decor", 800, [
  __one("SM_Decor_Poster", posterDecor()), __one("SM_Decor_Rug", rugDecor()), __one("SM_Decor_FloorLamp", lampDecor()),
]);
__file("SCN_Garage_Booth", "scenes", 0, [__one("SCN_Garage_Booth", garageBooth(), [], { scene: true })]);
__file("SCN_Practice_Room", "scenes", 0, [__one("SCN_Practice_Room", practiceRoom(), [], { scene: true })]);

// ---- special bands: instrument (effects on), display, members
const __band = (id, group, mesh, legend, ports, display, members) => {
  const short = camel(id);
  __file(mesh, group, 2400, [__one(mesh, legend, ports), __one("SM_Display_" + short, display)]);
  __file("CH_" + short, group + "/members", 3000, members.map((m) => __one("CH_" + short + "_" + m.name.replace(/[^A-Za-z0-9]/g, ""), m.build(), [], { character: true })));
};
__band("copper-howl", "legendary", HOWL_MESH, howlLegendary(), GUITAR_PORTS, pedestalWith(howlGuitar(), C.P08), HOWL_MEMBERS);
const __legendPorts = { "lantern-quarter": MIC_PORTS, "neon-abacus": ABACUS_PORTS, "starling-avenue": GUITAR_PORTS };
for (const B of BANDS) __band(B.id, "legendary", B.mesh, B.legend(), __legendPorts[B.id], B.display(), B.members);
__file("SM_Display_Pedestal", "legendary", 800, [__one("SM_Display_Pedestal", displayPedestal())]);
for (const sp of SPECIALS) {
  const B = sp;
  __band(B.id, B.gradeName.toLowerCase(), B.mesh, B.legend(), B.A.ports, B.display(), B.members);
}
__band("tidebell", "mythic", TB_MESH, tidebellLyre("all"), TB_PORTS, TIDEBELL.display(), TIDEBELL.members);

// ---- common NPC clients (D28)
for (let i = 0; i < COMMON_NPCS.length; i += 10) {
  const part = COMMON_NPCS.slice(i, i + 10);
  __file("CH_Common_" + String(i + 1).padStart(2, "0") + "_" + String(i + part.length).padStart(2, "0"), "common", 3000,
    part.map((n) => __one("CH_" + n.id + "_" + n.name, buildCommonNpc(n), [], { character: true })));
}

// ---- the widening plot (D24, D25): one mesh set per studio shell plus shared zones
const __plot = (name, prims) => __one(name, prims, [], { map: true });
__file("SM_Plot_Studios", "map", 20000, XST.map((st) => __plot("SM_Studio_S" + st.stage, translate(xPod(st), [XC - (st.x + st.w / 2), 0, XP.promZ]))));
__file("SM_Plot_Zones", "map", 20000, [
  __plot("SM_Plot_Lobby", translate(xLobby(), [XC - 146, 0, XP.promZ])),
  ...XPAR.map((p) => __plot("SM_Parcel_" + p.stage + "_Owned", translate(xParcelGround(p, 5), [XC - (p.x + p.w / 2), 0, 0]))),
  ...XPAR.slice(1).map((p) => __plot("SM_Parcel_" + p.stage + "_ForSale", translate(xParcelGround(p, p.stage - 1), [XC - (p.x + p.w / 2), 0, 0]))),
]);
for (const stage of [1, 2, 3, 4, 5]) __file("SCN_Plot_Stage" + stage, "scenes", 0, [__one("SCN_Plot_Stage" + stage, xPlotPrims(stage), [], { scene: true })]);

export const __out = {
  palette: PALETTE.map(({ id, name, hex }) => ({ id, name, hex })),
  glow: GLOW.map(({ id, name, hex }) => ({ id, name, hex })),
  extra: [
    ...COMMON_SKIN_TONES.map(({ id, hex }) => ({ id, hex })),
    { id: "INK", hex: FACE_INK }, { id: "CATCH", hex: FACE_LIGHT }, { id: "GREY", hex: AVATAR_GREY },
  ],
  files: __files,
};
`;

const source = fs.readFileSync(GEN, "utf8");
const cut = source.search(/^\/\/ -+ tulis\r?$/m);
if (cut < 0) throw new Error("gen.mjs: the 'tulis' section marker was not found");

// ---- 3D corrections. The sheets draw parts in painter's order, so parts that sink into each other
// look right in 2D and wrong as solid meshes. These fixes change no silhouette and no proportions.
let model = source.slice(0, cut);
const replaceOnce = (from, to) => {
  if (model.split(from).length !== 2) throw new Error("gen.mjs changed, correction no longer applies: " + from);
  model = model.replace(from, () => to);
};
// The mixer bodies were steeper than the control panel lying on them, which buried its back half.
replaceOnce("[front, yF], [back + 0.06, yB], [back, yB]], -W, W)", "[front, yF], [back, yB]], -W, W)");
replaceOnce("[front, yF], [back + 0.05, yB], [back, yB]];", "[front, yF], [back, yB]];");

const fixes = { heads: 0, trims: 0, skirts: 0 };
const points = (p) => p.faces.flat();
const range = (p, axis) => { const v = points(p).map((q) => q[axis]); return [Math.min(...v), Math.max(...v)]; };
const mapPoints = (p, fn) => { p.faces = p.faces.map((f) => f.map(fn)); };
const radiusAt = (p, y) => Math.max(...points(p).filter((q) => Math.abs(q[1] - y) < 1e-3).map((q) => Math.hypot(q[0], q[2])));

function correct(asset) {
  if (asset.character) {
    // Tapered hair and hats sink into the full-width head: end the head where they begin.
    const head = asset.prims.find((p) => p.part.startsWith("Kepala"));
    const covers = asset.prims.filter((p) => {
      const [x0, x1] = range(p, 0), [y0, y1] = range(p, 1), [z0, z1] = range(p, 2);
      return p !== head && Math.abs(x0 + x1) < 0.02 && Math.abs(z0 + z1) < 0.02 && y0 >= 4.4 && y1 >= 4.9
        && points(p).length > 24 && radiusAt(p, y0) >= 0.6 && radiusAt(p, y1) < 0.62;
    });
    if (head && covers.length) {
      const top = range(head, 1)[1];
      const y = Math.min(...covers.map((p) => range(p, 1)[0])) + 0.01;
      mapPoints(head, (q) => (Math.abs(q[1] - top) < 1e-3 ? [q[0], y, q[2]] : q));
      fixes.heads++;
    }
    // A round waist is narrower than the square torso corners: widen the skirt's top ring.
    for (const p of asset.prims.filter((q) => /^rok/i.test(q.part) && points(q).length > 24)) {
      const y = range(p, 1)[1], r = radiusAt(p, y);
      if (r < 1.17) {
        mapPoints(p, (q) => (Math.abs(q[1] - y) < 1e-3 ? [(q[0] * 1.17) / r, q[1], (q[2] * 1.17) / r] : q));
        fixes.skirts++;
      }
    }
  }
  // Neon outlines were placed above the inset top of LP-shaped bodies, floating off the edge.
  const body = asset.prims.find((p) => p.part === "Badan");
  const trims = asset.prims.filter((p) => p.glow && /^(Trim LED badan|Garis neon badan|Trim lolong)/.test(p.part));
  if (body && trims.length) {
    const front = range(body, 2)[1];
    const gap = Math.min(...trims.map((p) => range(p, 2)[0])) - front;
    if (gap > 0.02) {
      for (const p of trims) mapPoints(p, (q) => [q[0], q[1], q[2] - gap - 0.003]);
      fixes.trims++;
    }
  }
}

fs.mkdirSync(BUILD, { recursive: true });
const temp = path.join(BUILD, "gen_model.mjs");
fs.writeFileSync(temp, model + CATALOGUE);
const { __out } = await import(pathToFileURL(temp).href);

const round = (v) => Math.round(v * 1e5) / 1e5;
for (const file of __out.files)
  for (const asset of file.assets)
    asset.prims = asset.prims.map((p) => ({
      part: p.part, color: p.color.toUpperCase(), glow: p.glow === true,
      faces: p.faces.map((f) => f.pts.map((q) => q.map(round))),
    }));
for (const file of __out.files) for (const asset of file.assets) correct(asset);
fs.writeFileSync(path.join(BUILD, "geometry.json"), JSON.stringify(__out));

const known = new Set([...__out.palette, ...__out.glow, ...__out.extra].map((c) => c.hex.toUpperCase()));
const odd = new Map();
for (const f of __out.files) for (const a of f.assets) for (const p of a.prims) if (!known.has(p.color)) odd.set(p.color, `${a.name}: ${p.part}`);
console.log(`corrected: ${JSON.stringify(fixes)}`);
console.log(`${__out.files.length} files, ${__out.files.reduce((n, f) => n + f.assets.length, 0)} assets`);
for (const [hex, where] of odd) console.log(`  colour outside the palettes: ${hex}  (${where})`);
