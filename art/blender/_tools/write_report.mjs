// Merges build/report/*.json (written by build_assets.py) into art/blender/REPORT.md and
// art/export/ports.json. Fails if an asset is missing, over budget, open, or above Roblox's limit.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const dir = path.join(HERE, "build", "report");
const data = JSON.parse(fs.readFileSync(path.join(HERE, "build", "geometry.json"), "utf8"));
const EXPORT = path.resolve(HERE, "../../export");
const LIMIT = 20000; // triangles per mesh (ART.md section 1)

const problems = [], ports = {}, rows = [];
let assets = 0, fbx = 0;
for (const entry of data.files) {
  const file = path.join(dir, entry.file + ".json");
  if (!fs.existsSync(file)) { problems.push(`${entry.file}: not built`); continue; }
  const r = JSON.parse(fs.readFileSync(file, "utf8"));
  if (r.assets.length !== entry.assets.length) problems.push(`${entry.file}: ${r.assets.length} of ${entry.assets.length} assets`);
  if (r.max_mesh > LIMIT && entry.group !== "scenes") problems.push(`${entry.file}: a mesh has ${r.max_mesh} triangles`);
  Object.assign(ports, r.ports);
  for (const a of r.assets) {
    assets++;
    if (a.budget && a.tris > a.budget) problems.push(`${a.name}: ${a.tris} triangles, budget ${a.budget}`);
    if (a.open) problems.push(`${a.name}: ${a.open} open edges`);
    if (entry.group !== "scenes") {
      const out = path.join(EXPORT, entry.group, a.name + ".fbx");
      if (fs.existsSync(out)) fbx++;
      else problems.push(`${a.name}: no FBX`);
    }
  }
  const tris = r.assets.map((a) => a.tris);
  const span = Math.min(...tris) === Math.max(...tris) ? `${tris[0]}` : `${Math.min(...tris)}–${Math.max(...tris)}`;
  rows.push(`| [${entry.file}](${entry.group}/${entry.file}.blend) | ${entry.group} | ${r.assets.length} | ${span} | ${entry.budget || "—"} | [lihat](preview/${entry.file}.jpg) |`);
}
fs.writeFileSync(path.join(EXPORT, "ports.json"), JSON.stringify(ports, null, 1) + "\n");
fs.writeFileSync(path.resolve(HERE, "../REPORT.md"), [
  "# Laporan aset 3D", "",
  "Dibuat otomatis oleh `_tools/write_report.mjs` (jangan edit tangan).", "",
  `${data.files.length} file .blend, ${assets} aset, ${fbx} FBX. ${problems.length ? `**${problems.length} masalah.**` : "Tidak ada masalah: semua mesh tertutup dan di bawah batas segitiga."}`, "",
  ...problems.map((p) => `- ${p}`), problems.length ? "" : null,
  "| File | Kelompok | Aset | Segitiga per aset | Batas | Preview |", "|---|---|---|---|---|---|", ...rows, "",
].filter((l) => l !== null).join("\n"));
console.log(`${assets} assets, ${fbx} FBX, ${problems.length} problems`);
problems.slice(0, 40).forEach((p) => console.log("  " + p));
process.exit(problems.length ? 1 : 0);
