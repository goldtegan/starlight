#!/usr/bin/env python3
"""Build both packages into dist/ and write dist/latest.txt.
Mudlet's `starlight update` reads dist/latest.txt on GitHub and downloads
the matching package from dist/."""
import os, re, shutil, subprocess, sys

version = re.search(r'"STARLIGHT_VERSION", "([\d.]+)"', open("build.py").read()).group(1)
os.makedirs("dist", exist_ok=True)
for screen, name in (("", "Starlight"), ("laptop", "Starlight-MacBook")):
    env = dict(os.environ, STARLIGHT_SCREEN=screen)
    subprocess.run([sys.executable, "build.py"], check=True, env=env)
    shutil.move(f"{name}.mpackage", f"dist/{name}.mpackage")
open("dist/latest.txt", "w").write(version + "\n")
print("dist ready:", version)
