"""Build the local before/after viewer from two runs of visual_check.py --movie."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess
import struct

VIEWS = {
    "evening": "Ombak samping saat senja", "crest": "Badai malam", "morning": "Memancing pagi",
    "helm": "Hujan dari kemudi", "panel": "Panel saat senja", "daystorm": "Ombak ekstrem",
    "noon": "Tengah hari", "swell": "Tampak samping", "coast": "Pesisir dan satwa",
    "title": "Layar awal",
}
FLEET = ["Perahu motor", "Kapal nelayan", "Cabin cruiser", "Kapal ekspedisi", "Kapal lepas pantai", "Yacht"]
REGIONS = ["Laut Tropis", "Palung Biru", "Laut Kutub", "Sabuk Badai", "Laut Kabut", "Teluk Pendar", "Perairan Asing"]
EXTRA = {
    "wheel": "Kemudi portrait", "menu": "Instrumen", "folded": "Kaca terlipat",
    "upright": "Kaca tegak", "pier": "Senja di dermaga", "broadside": "Mendaki ombak",
    "lightning": "Kilat di laut lepas",
}

PAGE = """<!doctype html>
<html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Boat Wave · Catatan visual</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#071620;color:#f7efd9;font:16px/1.5 system-ui,sans-serif}
main{width:min(1160px,94%);margin:auto;padding:38px 0 70px}header,nav{display:flex;align-items:center;gap:16px;flex-wrap:wrap;justify-content:space-between}
h1,h2,p,figure{margin:0}h1,h2{font:normal clamp(32px,4vw,54px)/1.12 Georgia,serif;letter-spacing:-1px}
h2{margin:50px 0 12px;font-size:29px}small,figcaption,p{color:#acc6c8}small{letter-spacing:.12em;font-size:12px}
nav{padding:22px 0 12px}select{background:#153541;color:#fff2d9;border:1px solid #42636a;border-radius:5px;font:inherit;padding:8px 15px;max-width:100%}
.stage{position:relative;overflow:hidden;margin:auto;background:#091b25;--cut:45%}
.stage img{width:100%;display:block}.stage #old{position:absolute;inset:0;clip-path:inset(0 calc(100% - var(--cut)) 0 0)}
.stage i{position:absolute;top:0;bottom:0;left:var(--cut);border-left:2px solid #ffcf89;pointer-events:none}
.stage i:after{content:"↔";border-radius:50%;background:#ffcf89;color:#061b29;padding:2px 8px;position:absolute;top:49%;left:-17px;font-size:19px}
input{appearance:none;position:absolute;inset:0;margin:0;width:100%;height:100%;background:none;cursor:ew-resize;opacity:0}
.stage:focus-within{outline:2px solid #ffcf89}.labels{display:flex;justify-content:space-between;font-size:14px;color:#f1bf7d;margin:10px 0}
figure img,video{display:block;width:100%;background:#0a202a}a{color:#9de3d2}figcaption{padding:7px 0 16px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,320px),1fr));gap:16px}
.grid img{height:auto;max-height:460px;object-fit:contain}.film{display:grid;grid-template-columns:1fr 1fr;gap:14px}
@media(max-width:700px){.film{grid-template-columns:1fr}main{padding-top:18px}nav{gap:8px}small{font-size:10px}}
</style></head><body><main>
<header><h1>Boat Wave</h1><small>GODOT 4.8 &nbsp; / &nbsp; VULKAN MOBILE</small></header>
<nav><select id="scene" aria-label="Pilih tampilan">__OPTIONS__</select><p>Geser pembatas atau gunakan tombol panah.</p></nav>
<div class="stage" id="stage"><img id="new" alt="Tampilan baru"><img id="old" alt="Tampilan lama"><i></i>
<input id="slider" aria-label="Persentase gambar lama" type="range" value="45" min="0" max="100"></div>
<div class="labels"><a id="before">Lama · Buka PNG</a><a id="after">Baru · Buka PNG</a></div>
<p>Lintasan yang sama diulang pada kualitas Tinggi. Kamera dan bentuk perahu mengikuti versi masing-masing. Pilih gambar untuk melihat ukuran penuh.</p>
__MOVIES__
__SECTIONS__
<script>
const byID=id=>document.getElementById(id);
const stage=byID('stage'),scene=byID('scene'),slider=byID('slider');
function view(){
 let choice=scene.selectedOptions[0];
 stage.style.maxWidth=(Math.min(1160,innerHeight*.75*Number(choice.dataset.ratio)))+'px';
 for(const [id,path] of [['old','before'],['new','after']]){
  byID(id).src=byID(path).href=path+'/'+scene.value+'.png';
  byID(id).alt=choice.textContent+(id==='old'?' sebelum':' sesudah');
 }
}
slider.oninput=()=>stage.style.setProperty('--cut',slider.value+'%');
scene.onchange=view;window.addEventListener('resize',view);view();
</script></main></body></html>"""


def section(folder, name, entries):
    items = []
    for path, label in entries.items():
        src = f"after/{path}.png"
        if (folder/src).is_file():
            items.append(f'<figure><a href="{src}"><img src="{src}" loading="lazy" alt="{label}"></a>'
                         f'<figcaption>{label}</figcaption></figure>')
    return f'<h2>{name}</h2><div class="grid">{"".join(items)}</div>' if items else ""


def encode(video):
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        from imageio_ffmpeg import get_ffmpeg_exe
        ffmpeg = get_ffmpeg_exe()
    target = video.with_suffix(".mp4")
    subprocess.run([ffmpeg, "-nostdin", "-v", "error", "-y", "-i", str(video), "-c:v", "libx264",
                    "-crf", "17", "-preset", "fast", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a",
                    "160k", "-movflags", "+faststart", str(target)], check=True, timeout=300)


def main(folder):
    options = []
    for key, title in VIEWS.items():
        sizes, data = [], []
        for run in ("before", "after"):
            source = folder / run / (key + ".png")
            with source.open('rb') as handle:
                header = handle.read(24)
            if header[:8] != b'\x89PNG\r\n\x1a\n':
                raise ValueError(source)
            sizes.append(struct.unpack(">II", header[16:24]))
            log = source.with_suffix(".log").read_text(encoding="utf8")
            if key != "title":
                data.append(re.search(r"^VIEW .*", log, re.MULTILINE).group().strip())
        if sizes[0] != sizes[1] or len(set(data)) > 1:
            raise ValueError(f"Different render parameters for {key}: {sizes}, {data}")
        options.append(f'<option value="{key}" data-ratio="{sizes[0][0]/sizes[0][1]}">{title}</option>')
    sections = section(folder, "Dari kemudi ke dermaga", EXTRA)
    sections += section(folder, "Armada", {f"fleet-{i}": x for i, x in enumerate(FLEET)})
    sections += section(folder, "Cahaya dan warna air tiap bioma", {f"sea-{i}": x for i, x in enumerate(REGIONS)})
    films = []
    for run, clip, poster, label in [
        ("before", "passage", "crest", "Badai · Versi awal"),
        ("after", "passage", "crest", "Badai · Versi baru"),
        ("after", "glass", "helm", "Dari buritan ke kemudi · Kaca lipat dan sapuan wiper"),
        ("after", "inlet", "coast", "Mendekati dermaga · Senja dan pertemuan satwa"),
    ]:
        src = folder / run / (clip + ".avi")
        target = src.with_suffix(".mp4")
        if src.is_file() and (not target.exists() or target.stat().st_mtime < src.stat().st_mtime):
            encode(src)
        if target.is_file():
            films.append(f'<figure><video controls playsinline preload="metadata" poster="{run}/{poster}.png" '
                         f'src="{run}/{clip}.mp4" aria-label="{label}"></video><figcaption>{label}</figcaption></figure>')
    gallery = ('<h2>Pelayaran tanpa potongan</h2><p>Adegan badai memuat kilatan petir. '
               'Putar video untuk mendengar suara game.</p><div class="film">' + ''.join(films)
               + '</div>') if films else ''
    page = PAGE.replace('__OPTIONS__', ''.join(options)).replace('__MOVIES__', gallery).replace('__SECTIONS__', sections)
    (folder/"index.html").write_text(page, encoding="utf8")
    print(f"{len(options)} matched scenes, {len(films)} movies, {folder/'index.html'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    main(parser.parse_args().folder.resolve())
