"""A page to listen to the cut sounds and choose from them.

python audition.py <cut> <page folder> <old openings> <new openings> [name ..]
                                    the three best tries of each sound, as mp3 in sounds.json beside index.html, and some openings

The key at the bottom copies what was chosen, one line per sound, for picks.json.
"""
import base64
import html
import json
import os
import subprocess
import sys

import imageio_ffmpeg

from sheet import picked

GROUPS = [
    ("Bangun", {"rise": "Gedung dirakit", "land": "Gedung mendarat", "place": "Alat diletakkan", "lift": "Alat diangkat", "leave": "Gedung dibongkar"}),
    ("Uang", {"buy": "Membeli", "paid": "Klien membayar", "sell": "Menjual", "reward": "Hadiah", "upgrade": "Peningkatan", "hire": "Staf direkrut", "rare": "Alat langka", "robux": "Pembelian Robux"}),
    ("Kabel", {"grab": "Kabel diambil", "plug": "Kabel dicolok", "unplug": "Kabel dicabut", "ready": "Semua tersambung"}),
    ("Klien", {"arrive": "Klien datang", "band": "Band istimewa datang", "accept": "Klien diterima", "session": "Sesi dimulai"}),
    ("Layar", {"click": "Tombol", "toggle": "Sakelar", "wrong": "Tidak bisa", "warn": "Peringatan", "good": "Berhasil", "step": "Langkah tutorial"}),
    ("Lainnya", {"teleport": "Teleport", "ask": "Ajakan trading", "deal": "Trading berhasil"}),
    ("Bahan untuk buka kotak", {"case_boom": "Dentuman besar", "case_thud": "Pintu berat", "case_lock": "Gembok", "case_tick": "Roda gigi", "case_whoosh": "Hembusan", "case_riser": "Ketegangan naik", "case_shatter": "Kaca pecah", "case_crackle": "Percikan listrik", "case_rumble": "Gemuruh", "case_crash": "Simbal", "case_thunder": "Petir", "case_fire": "Api", "case_crowd": "Penonton", "case_shine": "Kilau"}),
]
PAGE = """<!DOCTYPE html>
<html lang="id"><head><meta charset="utf-8"><title>Contoh suara game</title>
<meta name="claude:search" content="Halaman untuk mendengar contoh efek suara sebuah game studio musik, tiga pilihan per suara, memilih yang terbaik, lalu menyalin pilihannya. Tampil seperti panel pad drum mesin.">
<meta name="viewport" content="width=device-width,initial-scale=1">
<link href="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@112,600;112,800&family=Archivo:wght@400;600&display=swap" rel="stylesheet">
<style>
:root{color-scheme:light dark;--bg:light-dark(#e4572e,#2a120b);--ink:light-dark(#1d0f0a,#ffe9dd);--panel:light-dark(#f7efe6,#1a0d09);--pad:light-dark(#dccfc1,#3a241b);--on:light-dark(#1d0f0a,#ffb59a);--onink:light-dark(#fff,#1d0f0a)}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 Archivo,system-ui,sans-serif;overflow-x:clip}
header,main{max-width:1100px;margin:auto;padding:28px 18px}
h1{font:800 clamp(34px,7vw,52px)/1.05 Archivo,sans-serif;font-stretch:112%;margin:0 0 10px}
header p{max-width:60ch;margin:0;font-weight:600}
main{padding-top:0}
section{background:var(--panel);border-radius:14px;padding:18px;margin-bottom:16px}
h2{font:800 22px/1.2 Archivo,sans-serif;font-stretch:112%;margin:0 0 10px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,300px),1fr));gap:16px 22px}
h3{font-size:16px;font-weight:600;margin:0 0 6px}
.pads{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}
button{font:600 17px Archivo,sans-serif;min-height:60px;border:0;border-radius:9px;background:var(--pad);color:var(--ink);cursor:pointer;box-shadow:inset 0 -4px 0 #0003}
button:active{box-shadow:none}
button[aria-pressed=true]{background:var(--on);color:var(--onink)}
button:focus-visible{outline:3px solid var(--bg);outline-offset:2px}
footer{position:sticky;bottom:0;background:var(--ink);color:var(--bg);padding:12px 18px;display:flex;gap:14px;align-items:center;justify-content:center;flex-wrap:wrap}
footer button{min-height:46px;padding:0 20px}
footer textarea{display:none;width:100%;max-width:700px;height:90px;font-size:16px}
footer span{font-weight:600;color:light-dark(#fff,#1d0f0a)}
</style></head><body>
<header><h1>Contoh suara game</h1>
<p>Ketuk 1, 2, atau 3 untuk mendengar. Yang terakhir diketuk menjadi pilihan Anda. Yang tidak Anda sentuh memakai nomor 1. Kalau ketiganya jelek, ketuk "Buat lagi".</p></header>
<main>__SECTIONS__</main>
<footer><span id="n">Memuat suara</span><button id="copy">Salin pilihan</button><textarea id="out" readonly aria-label="Pilihan Anda"></textarea></footer>
<script>{
const picks={},cache={};let now=null,sounds=null;
const say=document.getElementById('n');
(async()=>{
  try{
    const r=await fetch('sounds.json'),reader=r.body.getReader(),parts=[];let got=0;
    for(;;){
      const {done,value}=await reader.read();
      if(done)break;
      parts.push(value);got+=value.length;
      if(!Object.keys(picks).length)say.textContent='Memuat suara, '+(got/1e6).toFixed(1)+' dari __MB__ MB';
    }
    sounds=JSON.parse(await new Blob(parts).text());
    if(!Object.keys(picks).length)say.textContent='Siap, silakan ketuk';
  }catch{say.textContent='Suara gagal dimuat. Muat ulang halaman ini.'}
})();
const player=key=>cache[key]??=new Audio(URL.createObjectURL(new Blob([Uint8Array.from(atob(sounds[key]),c=>c.charCodeAt(0))],{type:'audio/mpeg'})));
const pads=[...document.querySelectorAll('[data-cue]')];
const show=()=>{
  for(const o of pads)o.setAttribute('aria-pressed',picks[o.dataset.cue]===o.dataset.take);
  const n=Object.keys(picks).length;
  if(n)document.getElementById('n').textContent=n+' dari __COUNT__ dipilih';
};
try{Object.assign(picks,JSON.parse(localStorage.getItem('picks')||'{}'))}catch{}
show();
for(const b of pads)b.addEventListener('click',()=>{
  const {cue,take,src}=b.dataset;
  if(now){now.pause();now.currentTime=0}
  if(src&&!sounds)return;
  if(src){now=player(src);now.play().catch(()=>{})}
  picks[cue]=take;
  try{localStorage.setItem('picks',JSON.stringify(picks))}catch{}
  show();
});
document.getElementById('copy').addEventListener('click',async()=>{
  const text='Pilihan suara: '+Object.entries(picks).map(([k,v])=>k+'='+v).join(', ');
  const b=document.getElementById('copy');
  try{await navigator.clipboard.writeText(text);b.textContent='Sudah disalin'}
  catch{const o=document.getElementById('out');o.style.display='block';o.value=text;o.select();b.textContent='Salin teks di bawah'}
  setTimeout(()=>b.textContent='Salin pilihan',2500);
});
}</script></body></html>
"""


FILMS = {"forgefire": "Forgefire (gitar)", "stormsplit": "Stormsplit (gitar)", "stonequake": "Stonequake (drum)", "thornrose": "Thornrose (biola)", "eclipse": "Eclipse (mikrofon)"}


def mp3(wav, out):
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-v", "error", "-i", wav, "-map_metadata", "-1", "-b:a", "192k", out], check=True, stdin=subprocess.DEVNULL)


def tries(cut, name):
    """What is picked already, then the best of the others."""
    mine = picked(cut, name, 3)
    table = json.load(open(f"{cut}/table.json"))
    others = sorted((k for k in table if k.rsplit("_", 1)[0] == name and k not in mine and table[k]["bad"] < 90), key=lambda k: table[k]["bad"])
    odd = [k for k in others if len(mine) == 1 and (int(k[-2:]) - int(mine[0][-2:])) % 2]  # asked for in the other way
    return (mine + odd[:1] + [k for k in others if k not in odd[:1]])[:3]


def main(cut, page, before, after, *names):
    os.makedirs(f"{page}/audio", exist_ok=True)
    table = json.load(open(f"{cut}/table.json"))
    have = {k.rsplit("_", 1)[0] for k in table}
    sections, count, files = "", 0, []
    for title, cues in GROUPS:
        cards = ""
        for name, label in cues.items():
            if name not in have or names and name not in names:
                continue
            count += 1
            pads = ""
            for i, key in enumerate(tries(cut, name), 1):
                files.append(key)
                pads += f'<button data-cue="{name}" data-take="{key[-2:]}" data-src="{key}" aria-pressed="false" aria-label="{html.escape(label)}, pilihan {i}">{i}</button>'
            pads += f'<button data-cue="{name}" data-take="lagi" data-src="" aria-pressed="false" style="grid-column:1/-1;min-height:44px;font-size:15px">Buat lagi</button>'
            cards += f"<div><h3>{html.escape(label)}</h3><div class=pads>{pads}</div></div>"
        if cards:
            sections += f"<section><h2>{title}</h2><div class=grid>{cards}</div></section>"
    for key in files:
        mp3(f"{cut}/{key}.wav", f"{page}/audio/{key}.mp3")
    cards = ""
    for item, label in FILMS.items():
        mp3(f"{before}/{item}.wav", f"{page}/audio/{item}_lama.mp3")
        mp3(f"{after}/{item}.wav", f"{page}/audio/{item}_baru.mp3")
        pads = "".join(f'<button data-cue="{item}" data-take="{k}" data-src="{item}_{k}" aria-pressed="false" aria-label="{label}, {t}">{t}</button>' for k, t in (("lama", "Lama"), ("baru", "Baru")))
        cards += f"<div><h3>{label}</h3><div class=pads style='grid-template-columns:repeat(2,minmax(0,1fr))'>{pads}</div></div>"
    count += len(FILMS)
    sections = f"<section><h2>Animasi buka kotak, trek utuh</h2><div class=grid>{cards}</div></section>" + sections
    packed = {f[:-4]: base64.b64encode(open(f"{page}/audio/{f}", "rb").read()).decode() for f in sorted(os.listdir(f"{page}/audio"))}
    with open(f"{page}/sounds.json", "w") as f:
        json.dump(packed, f, indent=0)
    mb = f"{os.path.getsize(f'{page}/sounds.json') / 1e6:.1f}"
    with open(f"{page}/index.html", "w", encoding="utf-8") as f:
        f.write(PAGE.replace("__SECTIONS__", sections).replace("__COUNT__", str(count)).replace("__MB__", mb))
    print(count, "sounds,", len(files), "files")


if __name__ == "__main__":
    main(*sys.argv[1:])
