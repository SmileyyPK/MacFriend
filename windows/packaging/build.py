"""Buduje MacFriend-Windows.exe (jeden plik, bez instalacji).

Użycie (na Windowsie, z katalogu windows/):
    pip install -r requirements.txt pyinstaller
    python packaging/build.py

Wynik: windows/dist/upload/MacFriend-Windows.exe. Na GitHubie robi to workflow
.github/workflows/release.yml po wypchnięciu tagu wersji, np. `git tag v1.1.0 && git push --tags`.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # windows/
DIST = ROOT / "dist"
UPLOAD = DIST / "upload"
ASSETS = ROOT / "macfriend" / "assets"

# Moduły Qt, których smoczek nie używa – bez nich plik jest dużo mniejszy.
EXCLUDES = ["PySide6.QtNetwork", "PySide6.QtQml", "PySide6.QtQuick", "PySide6.QtSql", "PySide6.QtTest",
            "PySide6.QtOpenGL", "PySide6.QtOpenGLWidgets", "PySide6.QtXml", "PySide6.QtConcurrent",
            "PySide6.QtDBus", "PySide6.QtPrintSupport", "PySide6.QtSvg", "tkinter"]


def version() -> str:
    ref = os.environ.get("GITHUB_REF_NAME", "")
    return ref[1:] if ref.startswith("v") else "1.2.0"


def run(cmd, **kwargs) -> None:
    print("+", " ".join(map(str, cmd)), flush=True)
    subprocess.run([str(c) for c in cmd], check=True, cwd=ROOT, **kwargs)


def main() -> None:
    if sys.platform != "win32":
        sys.exit("Wersję .exe buduje się na Windowsie (wersja na Maca to projekt Xcode w głównym folderze).")
    shutil.rmtree(DIST, ignore_errors=True)
    shutil.rmtree(ROOT / "build", ignore_errors=True)
    UPLOAD.mkdir(parents=True)
    (ROOT / "macfriend" / "_build_version.py").write_text(f'VERSION = "{version()}"\n', encoding="utf-8")

    args = [sys.executable, "-m", "PyInstaller", "--noconfirm", "--clean", "--onefile", "--windowed",
            "--name", "MacFriend", "--icon", ASSETS / "icon.ico", "--specpath", ROOT / "build",
            "--add-data", f"{ASSETS}{os.pathsep}macfriend/assets"]
    for module in EXCLUDES:
        args += ["--exclude-module", module]
    run(args + [ROOT / "packaging" / "entry.py"])

    exe = DIST / "MacFriend.exe"
    run([exe], env=dict(os.environ, SMOKE_TEST="1"), timeout=180)
    print("Test spakowanego programu: OK", flush=True)
    out = UPLOAD / "MacFriend-Windows.exe"
    shutil.copy2(exe, out)
    print(f"\nGotowe: {out}  ({out.stat().st_size / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
