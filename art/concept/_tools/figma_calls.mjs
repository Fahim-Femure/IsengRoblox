// Membuat skrip use_figma dari build/figma_parts.json (setiap skrip <= ~44 KB).
// Jalankan setelah gen.mjs: node art/concept/_tools/figma_calls.mjs
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const build = path.join(HERE, "build");
const parts = JSON.parse(fs.readFileSync(path.join(build, "figma_parts.json"), "utf8"));

// Posisi lembar di kanvas (y) dan ukurannya.
const LAYOUT = [
  { key: "Palet usulan — T_Palette_512", y: 0, w: 1920, h: 760, bg: "#F6F2EC" },
  { key: "SM_Mic_Dynamic — lembar orthografik (style tile)", y: 860, w: 1920, h: 1060, bg: "#F6F2EC" },
  { key: "SM_Amp_Basic — lembar orthografik (style tile)", y: 2020, w: 1920, h: 1060, bg: "#F6F2EC" },
  { key: "Uji siluet — style tile", y: 3180, w: 1920, h: 980, bg: "#FFFFFF" },
  { key: "SM_Mic_Dynamic — tier T1 vs T5 (style tile)", y: 4260, w: 1920, h: 560, bg: "#F6F2EC" },
  { key: "SM_Amp_Basic — tier T1 vs T5 (style tile)", y: 4920, w: 1920, h: 560, bg: "#F6F2EC" },
  { key: "SM_MicStand — lembar orthografik", x: 2020, y: 400, w: 1920, h: 1060, bg: "#F6F2EC" },
  { key: "SM_PowerStrip_4 — lembar orthografik", x: 2020, y: 1560, w: 1920, h: 1060, bg: "#F6F2EC" },
  { key: "SM_Guitar_SStyle — lembar orthografik", x: 2020, y: 2720, w: 1920, h: 1060, bg: "#F6F2EC" },
  { key: "SM_Guitar_TStyle — lembar orthografik", x: 2020, y: 3880, w: 1920, h: 1060, bg: "#F6F2EC" },
  { key: "SM_Guitar_LPStyle — lembar orthografik", x: 2020, y: 5040, w: 1920, h: 1060, bg: "#F6F2EC" },
];

const LIMIT = 40 * 1024;
const calls = [];
for (const L of LAYOUT) {
  let batch = [];
  let size = 0;
  const flush = () => {
    if (batch.length) calls.push({ sheet: L, parts: batch });
    batch = [];
    size = 0;
  };
  for (const p of parts[L.key]) {
    const sz = JSON.stringify(p).length;
    if (size + sz > LIMIT) flush();
    batch.push(p);
    size += sz;
  }
  flush();
}

const hex = (h) => {
  const n = (i) => parseInt(h.slice(i, i + 2), 16) / 255;
  return `{r:${n(1)},g:${n(3)},b:${n(5)}}`;
};

calls.forEach((c, i) => {
  const code = `const SHEET=${JSON.stringify(c.sheet.key)};
const PARTS=${JSON.stringify(c.parts.map(({ name, x, y, svg }) => ({ name, x, y, svg })))};
let sheet=figma.currentPage.findChild(n=>n.type==="FRAME"&&n.name===SHEET);
const created=[];
if(!sheet){sheet=figma.createFrame();sheet.name=SHEET;sheet.resize(${c.sheet.w},${c.sheet.h});sheet.x=${c.sheet.x ?? 0};sheet.y=${c.sheet.y};sheet.fills=[{type:"SOLID",color:${hex(c.sheet.bg)}}];sheet.clipsContent=true;created.push(sheet.id);}
for(const p of PARTS){
  const old=sheet.findChild(n=>n.name===p.name); if(old) old.remove();
  const node=figma.createNodeFromSvg(p.svg); node.name=p.name; node.fills=[]; sheet.appendChild(node); node.x=p.x; node.y=p.y; created.push(node.id);
}
return {sheetId:sheet.id, created, count:PARTS.length};`;
  const f = path.join(build, `call_${i + 1}.js`);
  fs.writeFileSync(f, code);
  console.log(`call_${i + 1}.js  ${(code.length / 1024).toFixed(1)} KB  ${c.sheet.key}  [${c.parts.map((p) => p.name).join(", ")}]`);
});
