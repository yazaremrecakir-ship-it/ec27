#!/usr/bin/env python3
"""Assemble the distributable folder  dist/EC27_Super_Version_1.0/  from this repository.

    python3 build/make_package.py [--python-runtime DIR] [--flmarkt-zip FILE]

--python-runtime  a Windows Python folder (python.exe, pythonw.exe, Lib ...), e.g. python-build-standalone
                  "install_only" for Windows x64. It is copied to runtime/python so the Studio needs no system Python.
--flmarkt-zip     FLMarkt.zip whose entries start with "FLMarkt/" (FLMarkt is a separate app and is not in this repo).
Both are optional; without them the installer still works (system Python / no FLMarkt)."""
import argparse, os, shutil, sys, zipfile
ap = argparse.ArgumentParser()
ap.add_argument("--python-runtime"); ap.add_argument("--flmarkt-zip")
a = ap.parse_args()
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(R, "dist", "EC27_Super_Version_1.0")
shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
cp = lambda s, d: (os.makedirs(os.path.dirname(d), exist_ok=True), shutil.copy2(s, d))
for f in ("INSTALL.bat", "EC27_Installer.ps1"): cp(os.path.join(R, "installer", f), os.path.join(out, f))
shutil.copytree(os.path.join(R, "installer", "ui"), os.path.join(out, "ui"))
shutil.copytree(os.path.join(R, "installer", "tools"), os.path.join(out, "tools"))
cp(os.path.join(R, "ec27.lua"), os.path.join(out, "payload", "ec27.lua"))
cp(os.path.join(R, "ec27_Profiles.ini"), os.path.join(out, "payload", "ec27_Profiles.ini"))
cp(os.path.join(R, "studio", "studio.py"), os.path.join(out, "studio", "studio.py"))
shutil.copytree(os.path.join(R, "studio", "web"), os.path.join(out, "studio", "web"))
cp(os.path.join(R, "README.md"), os.path.join(out, "README.md"))
if a.python_runtime: shutil.copytree(a.python_runtime, os.path.join(out, "runtime", "python"))
if a.flmarkt_zip: cp(a.flmarkt_zip, os.path.join(out, "flmarkt", "FLMarkt.zip"))
z = out + ".zip"
with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
    for r, _, fs in os.walk(out):
        for f in sorted(fs):
            p = os.path.join(r, f); zf.write(p, os.path.relpath(p, os.path.dirname(out)))
print("package:", z, os.path.getsize(z) // 1024 // 1024, "MB")
