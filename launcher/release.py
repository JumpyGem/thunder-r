"""Puts a release together: release.py <version> <tag> <engine.exe> <ThunderR.pck> <launcher.exe> <out folder>"""
import gzip, hashlib, json, os, shutil, sys

WEBRTC = "libwebrtc_native.windows.template_release.x86_64.dll"  # join codes; the game looks for it next to itself
version, tag, engine, pck, launcher, out = sys.argv[1:]
os.makedirs(out, exist_ok=True)

def add(src, name, asset):
    data = open(src, "rb").read()
    dst = os.path.join(out, asset)
    if asset.endswith(".gz"):
        with open(dst, "wb") as f:
            f.write(gzip.compress(data, 9, mtime=0))
    else:
        shutil.copyfile(src, dst)
    return {"name": name, "asset": asset, "size": len(data), "download": os.path.getsize(dst), "sha256": hashlib.sha256(data).hexdigest()}

m = {"version": version, "tag": tag,
     "files": [add(engine, "ThunderR.exe", "ThunderR.exe.gz"), add(pck, "ThunderR.pck", "ThunderR.pck"), add("HOW TO PLAY.txt", "HOW TO PLAY.txt", "HOW-TO-PLAY.txt"),
               add("addons/webrtc_native/lib/" + WEBRTC, WEBRTC, WEBRTC + ".gz")],
     "launcher": add(launcher, "ThunderR-Launcher.exe", "ThunderR-Launcher.exe")}
json.dump(m, open(os.path.join(out, "manifest.json"), "w"), indent=1)
print("version", version, [(f["name"], f["download"]) for f in m["files"]])
