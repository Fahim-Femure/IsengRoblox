// Membuat skrip use_figma yang membawa generator sendiri: render terjadi di Figma,
// jadi yang dikirim hanya kode (±30 KB), bukan SVG hasil render.
// Pakai: node art/concept/_tools/bundle_figma.mjs "<ekspresi JS yang mengembalikan [[kunci, posisi], ...]>"
// Hasil: art/concept/_tools/build/bundle.js
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(HERE, "gen.mjs"), "utf8").replace(/\r\n/g, "\n");
const lines = src.split("\n");
const find = (re) => lines.findIndex((l) => re.test(l));

// Bagian yang dipakai untuk render: dari "palet" sampai sebelum "lembar" (mic/amp/...), lalu sheet helpers,
// lalu primitif prisma + model gitar. Bagian tulis-file tidak ikut.
const a = find(/^\/\/ -+ palet$/);
const b = find(/^const PORT_NOTE = /);
const c = find(/^\/\/ -+ power strip \(final/);
const d = find(/^\/\/ -+ tulis$/);
let picked = [...lines.slice(a, b), ...lines.slice(c, d)];

// Argumen ke-2 (opsional): nama deklarasi tingkat atas yang dibuang, dipisah koma (model yang tak dipakai).
const drop = new Set((process.argv[3] || "").split(",").filter(Boolean));
if (drop.size) {
  const startRe = /^(?:export )?(?:function|const|let|class) ([A-Za-z_$][\w$]*)/;
  let current = null;
  picked = picked.filter((l) => {
    const m = l.match(startRe);
    if (m) current = m[1];
    else if (/^\S/.test(l) && !/^[}\])]/.test(l) && !/^\/\//.test(l)) current = null;
    return !drop.has(current);
  });
}
let body = picked.join("\n");

// Rampingkan: buang baris komentar penuh, indentasi, dan kata kunci export.
body = body
  .split("\n")
  .filter((l) => !/^\s*\/\//.test(l))
  .map((l) => l.replace(/^\s+/, ""))
  .filter((l) => l.length)
  .join("\n")
  .replace(/^export /gm, "")
  // `??=` belum tentu didukung sandbox plugin Figma: tulis ulang ke bentuk lama.
  .replace(/\((\w+\[\w+\]) \?\?= \[\]\)/g, "($1 = $1 || [])");

const driver = process.argv[2];
const code = `${body}
const JOBS=(${driver});
const out=[];
for(const [sheetName,layout] of JOBS){
  const parts=FIGMA_PARTS[sheetName]; if(!parts){out.push({missing:sheetName});continue;}
  let sh=figma.currentPage.findChild(n=>n.type==="FRAME"&&n.name===sheetName);
  if(!sh){sh=figma.createFrame();sh.name=sheetName;sh.resize(layout.w,layout.h);sh.x=layout.x;sh.y=layout.y;sh.fills=[{type:"SOLID",color:{r:0.965,g:0.949,b:0.925}}];sh.clipsContent=true;}
  for(const p of parts){const old=sh.findChild(n=>n.name===p.name); if(old) old.remove(); const node=figma.createNodeFromSvg(p.svg); node.name=p.name; node.fills=[]; sh.appendChild(node); node.x=p.x; node.y=p.y;}
  out.push({sheet:sheetName,id:sh.id,parts:parts.length});
}
return out;`;
fs.mkdirSync(path.join(HERE, "build"), { recursive: true });
fs.writeFileSync(path.join(HERE, "build", "bundle.js"), code);
console.log(`bundle.js ${(code.length / 1024).toFixed(1)} KB`);
