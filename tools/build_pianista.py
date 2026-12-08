#!/usr/bin/env python3
"""Каталог режима «Pianista · записи»: pianista/tracks.json + автокарты pianista/charts/*.json.
Использование: python3 -I tools/build_pianista.py <папка import_pack> [--no-charts]
Из пака читаются только meta/Music.json, Composer.json, Locale.json и (для карт) audio/*.ogg.
В репозиторий попадают лишь названия произведений, длительности и карты нот; сами записи (.ogg) — нет.
"""
import json, os, re, subprocess, sys

RU = {"DVORAK": "Антонин Дворжак", "ELGAR": "Эдуард Элгар", "GLINKA": "Михаил Глинка",
      "SAINT-SAENS": "Камиль Сен-Санс"}


def main():
    pack = sys.argv[1]
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    meta = os.path.join(pack, "meta")
    comp = {x["c"]: x for x in json.load(open(os.path.join(meta, "Composer.json"), encoding="utf-8"))}
    loc = {x["c"]: x.get("tx") for x in json.load(open(os.path.join(meta, "Locale.json"), encoding="utf-8"))}
    music = json.load(open(os.path.join(meta, "Music.json"), encoding="utf-8"))
    core = open(os.path.join(root, "godot", "core.gd"), encoding="utf-8").read()
    portrait = dict(re.findall(r'"([^"]+)": "([a-z]+)"', core.split("const PORTRAIT")[1].split("}")[0]))
    by_id = {v: k for k, v in portrait.items()}

    tracks = []
    for m in music:
        cm = comp.get(m["cps"], {})
        key = (loc.get(cm.get("nm")) or "").upper()
        ru = RU.get(key) or by_id.get(key.lower()) or loc.get(cm.get("fnm")) or "Разное"
        tracks.append({"id": m["c"], "title": loc.get(m["tt"]) or str(m["c"]),
                       "title_long": loc.get(m["ltt"]) or "", "composer": ru,
                       "length_ms": int(m["pbt"]), "hidden": bool(m.get("h", False))})
    out = os.path.join(root, "pianista")
    os.makedirs(os.path.join(out, "charts"), exist_ok=True)
    with open(os.path.join(out, "tracks.json"), "w", encoding="utf-8") as f:
        json.dump(tracks, f, ensure_ascii=False, indent=1)
    print("tracks.json:", len(tracks))
    if "--no-charts" not in sys.argv:
        subprocess.run([sys.executable, "-I", os.path.join(root, "tools", "pianista_autocharts.py"),
                        pack, os.path.join(out, "charts"), "--all"], check=True)


main()
