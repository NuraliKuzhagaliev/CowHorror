"""One HTML page with new sounds inside it, for the owner's ears: play, "good", "bad", "too loud", and a button that copies the
answers as text. Works on a phone without a network.

    python -I tools/audio/make_sound_review.py LIST.json OUT.html

LIST.json: {"title": "...", "note": "...", "groups": [{"name": "...", "when": "...", "files": ["res path", ...], "db": -9.0}]}
`db` is the volume the game plays the sound with: the page plays it with the same differences, the loudest group at full level.
Needs ffmpeg (found on PATH or in the WinGet folder).
"""

from __future__ import annotations

import base64
import glob
import html
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

PAGE = """<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>__TITLE__</title><style>
:root{color-scheme:dark}*{box-sizing:border-box}
body{margin:0;background:#14130f;color:#ece5d3;font:17px/1.5 system-ui,sans-serif}
main{max-width:720px;margin:0 auto;padding:20px 16px 120px}h1{font-size:24px;line-height:1.25;margin:0 0 8px;text-wrap:balance}
p{margin:0 0 14px;color:#bdb49c}section{border-top:1px solid #38342a;padding:16px 0}h2{font-size:18px;margin:0}
.when{margin:2px 0 10px;font-size:15px}.row{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:10px}
button{font:inherit;color:inherit;background:#2a261d;border:1px solid #57503f;border-radius:8px;min-height:44px;padding:8px 14px;cursor:pointer}
button:focus-visible,textarea:focus-visible{outline:2px solid #e3b341;outline-offset:2px}
.play{background:#e3b341;border-color:#e3b341;color:#14130f;font-weight:600}.play.on{background:#fff0c0}
[aria-pressed=true][data-v=good]{background:#2f6b3a;border-color:#64b873}[aria-pressed=true][data-v=bad]{background:#8a2f27;border-color:#e08277}
[aria-pressed=true][data-v=loud]{background:#7a5312;border-color:#e3b341}
textarea{width:100%;font:inherit;color:inherit;background:#1d1b15;border:1px solid #57503f;border-radius:8px;padding:10px;min-height:46px}
footer{position:fixed;inset:auto 0 0 0;background:#1d1b15;border-top:1px solid #57503f;padding:12px 16px}
footer div{max-width:720px;margin:0 auto;display:flex;gap:12px;align-items:center;justify-content:space-between}
</style><main><h1>__TITLE__</h1><p>__NOTE__</p><div id="list"></div></main>
<footer><div><span id="count" aria-live="polite"></span><button class="play" id="copy">Скопировать ответ</button></div></footer>
<script>
const DATA=__DATA__,KEY="sounds:"+DATA.title,WORDS={good:"хорошо",bad:"плохо",loud:"громко"};
let state={};try{state=JSON.parse(localStorage.getItem(KEY)||"{}")}catch(e){}
let now=null;const list=document.getElementById("list"),count=document.getElementById("count");
function save(){try{localStorage.setItem(KEY,JSON.stringify(state))}catch(e){}
count.textContent="Оценено "+DATA.groups.filter(g=>state[g.name]&&state[g.name].v).length+" из "+DATA.groups.length}
DATA.groups.forEach(g=>{const s=state[g.name]=state[g.name]||{},box=document.createElement("section");
const h=document.createElement("h2");h.textContent=g.name;const w=document.createElement("p");w.className="when";w.textContent=g.when;box.append(h,w);
const plays=document.createElement("div");plays.className="row";g.audio.forEach((src,i)=>{const b=document.createElement("button");b.className="play";
b.textContent=g.audio.length>1?"▶ "+(i+1):"▶ Слушать";b.setAttribute("aria-label",g.name+", запись "+(i+1));const a=new Audio(src);a.volume=g.volume;
b.onclick=()=>{if(now){now.a.pause();now.b.classList.remove("on")}a.currentTime=0;a.play();b.classList.add("on");now={a,b}};a.onended=()=>b.classList.remove("on");plays.append(b)});
const marks=document.createElement("div");marks.className="row";Object.keys(WORDS).forEach(v=>{const b=document.createElement("button");b.dataset.v=v;b.textContent=WORDS[v];
b.setAttribute("aria-pressed",s.v===v);b.onclick=()=>{s.v=s.v===v?"":v;marks.querySelectorAll("button").forEach(x=>x.setAttribute("aria-pressed",x.dataset.v===s.v));save()};marks.append(b)});
const t=document.createElement("textarea");t.placeholder="Что не так (можно не писать)";t.setAttribute("aria-label","Замечание: "+g.name);t.value=s.t||"";t.oninput=()=>{s.t=t.value;save()};
box.append(plays,marks,t);list.append(box)});save();
document.getElementById("copy").onclick=async e=>{const text=DATA.title+"\\n"+DATA.groups.map(g=>{const s=state[g.name];return "- "+g.name+": "+(WORDS[s.v]||"не оценено")+(s.t?" ("+s.t+")":"")}).join("\\n");
let ok=true;try{await navigator.clipboard.writeText(text)}catch(x){const t=document.createElement("textarea");t.value=text;document.body.append(t);t.select();ok=document.execCommand("copy");t.remove()}
e.target.textContent=ok?"Скопировано":"Не вышло, выделите вручную";setTimeout(()=>e.target.textContent="Скопировать ответ",2500)};
</script></html>"""


def ffmpeg() -> str:
    found = shutil.which("ffmpeg")
    if found:
        return found
    places = glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg_*\*\bin\ffmpeg.exe"))
    if not places:
        sys.exit("ffmpeg not found")
    return places[0]


def packed(program: str, file: str) -> str:
    """The sound as an mp3 inside the page."""
    path = ROOT / file.removeprefix("res://")
    raw = subprocess.run([program, "-v", "error", "-i", str(path), "-ac", "1", "-ar", "44100", "-b:a", "96k", "-f", "mp3", "-"],
                         check=True, capture_output=True).stdout
    return "data:audio/mpeg;base64," + base64.b64encode(raw).decode()


def main(arguments: list[str]) -> None:
    if len(arguments) != 2:
        sys.exit(__doc__)
    wanted = json.loads(Path(arguments[0]).read_text(encoding="utf-8"))
    program = ffmpeg()
    loudest = max(group["db"] for group in wanted["groups"])
    groups = [{"name": group["name"], "when": group["when"], "volume": round(10 ** ((group["db"] - loudest) / 20), 3),
               "audio": [packed(program, file) for file in group["files"]]} for group in wanted["groups"]]
    data = json.dumps({"title": wanted["title"], "groups": groups}, ensure_ascii=False).replace("</", "<\\/")
    page = PAGE.replace("__TITLE__", html.escape(wanted["title"])).replace("__NOTE__", html.escape(wanted["note"])).replace("__DATA__", data)
    target = Path(arguments[1])
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(page, encoding="utf-8")
    print(f"{target}: {len(groups)} groups, {len(page) // 1024} KB")


if __name__ == "__main__":
    main(sys.argv[1:])
