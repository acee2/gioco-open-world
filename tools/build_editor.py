"""Crea tools/editor/index.html (editor di mappe) con una regione già caricata.

Uso:  python3 tools/build_editor.py [IlCartografo/Resources/Regions/region1.json]
Poi apri tools/editor/index.html in un browser.
"""
import json, os, sys
here = os.path.dirname(__file__)
src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "IlCartografo", "Resources", "Regions", "region1.json")
r = json.load(open(src, encoding="utf-8"))
data = json.dumps(r, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
t = open(os.path.join(here, "editor", "template.html"), encoding="utf-8").read()
out = os.path.join(here, "editor", "index.html")
r2path = os.path.join(here, "..", "IlCartografo", "Resources", "Regions", "region2.json")
data2 = json.dumps(json.load(open(r2path, encoding="utf-8")), ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/") if os.path.exists(r2path) else "null"
r3path = os.path.join(here, "..", "IlCartografo", "Resources", "Regions", "region3.json")
data3 = json.dumps(json.load(open(r3path, encoding="utf-8")), ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/") if os.path.exists(r3path) else "null"
open(out, "w", encoding="utf-8").write(t.replace("__REGION3__", data3).replace("__REGION2__", data2).replace("__REGION__", data))
print("scritto", os.path.normpath(out))
