"""Copies the files friends must receive from the Blatant instance into files/ and rewrites manifest.json.
Run it, then commit and push: friends get the change at their next launch.
OptiFine is never published (its licence forbids redistribution); friends install it by hand."""
import hashlib, json, shutil
from pathlib import Path

HERE = Path(__file__).parent
MC = HERE.parent / "BlackClient/instances/Black Client/.minecraft"
SYNCED = ["mods/*.jar", "config/blatant.json", "config/splash.properties", "resources/**/*", "CustomSkinLoader/LocalSkin/capes/*", "CustomSkinLoader/CustomSkinLoader.json"]

out = HERE / "files"
shutil.rmtree(out, ignore_errors=True)
manifest = {}
for pattern in SYNCED:
    for src in sorted(MC.glob(pattern)):
        if not src.is_file() or "optifine" in src.name.lower():
            continue
        rel = src.relative_to(MC).as_posix()
        (out / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, out / rel)
        manifest[rel] = hashlib.sha256(src.read_bytes()).hexdigest()
assert len([r for r in manifest if r.startswith("mods/")]) >= 10, "mods folder looks empty, not publishing"
(HERE / "manifest.json").write_text(json.dumps({"files": manifest}, indent=1) + "\n", encoding="utf8")
print(len(manifest), "files")
