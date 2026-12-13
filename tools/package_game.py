# Copyright (c) 2026 Blaine Bouvier
# SPDX-License-Identifier: CPAL-1.0
#
# The contents of this file are subject to the Common Public Attribution License Version 1.0
# (the "License"); you may not use this file except in compliance with the License. You may
# obtain a copy of the License at https://opensource.org/license/CPAL-1.0. The License is
# based on the Mozilla Public License Version 1.1 but Sections 14 and 15 have been added to
# cover use of software over a computer network and provide for limited attribution for the
# Original Developer. In addition, Exhibit A has been modified to be consistent with Exhibit
# B.
# Software distributed under the License is distributed on an "AS IS" basis, WITHOUT WARRANTY
# OF ANY KIND, either express or implied. See the License for the specific language governing
# rights and limitations under the License.
# The Original Code is Riftfall.
# The Original Developer is the Initial Developer.
# The Initial Developer of the Original Code is Blaine Bouvier. All portions of the code
# written by Blaine Bouvier are Copyright (c) 2026 Blaine Bouvier. All Rights Reserved.

"""Package the selected Godot desktop exports with the matching editable source."""
import hashlib
import plistlib
import shutil
import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
ARCHIVES = {
    "Linux": "Riftfall-Linux-x86_64.zip",
    "Windows": "Riftfall-Windows-x86_64.zip",
    "macOS": "Riftfall-macOS-universal.zip",
}
DOCS = {"README.md", "ART.md", "NOTICE.txt", "LICENSE"}
LAUNCHER = Path("Riftfall-touchpad.sh")


def source_files():
    folders = (
        "actors", "art", "audio", "docs/screenshots", "fonts", "stage", "traffic",
        "ui", "world", "tools", "notices", ".github/workflows",
    )
    for folder in folders:
        for item in sorted((ROOT / folder).rglob("*")):
            if item.is_file() and "__pycache__" not in item.parts and not item.name.endswith(".tmp"):
                yield item.relative_to(ROOT)
    for item in (
        *sorted(DOCS), ".gitignore", LAUNCHER, "project.godot", "export_presets.cfg",
        "main.tscn", "main.gd", "main.gd.uid", "game.gd", "game.gd.uid",
    ):
        yield Path(item)


def runtime_files(platform):
    if platform == "Linux":
        yield BUILD / "Riftfall.x86_64"
        yield BUILD / LAUNCHER
    elif platform == "Windows":
        # The PCK is embedded in the EXE. Some Godot template sets also
        # export the Windows accessibility runtime.
        yield BUILD / "Riftfall.exe"
        if (BUILD / "accesskit.dll").exists():
            yield BUILD / "accesskit.dll"
    else:
        app = BUILD / "Riftfall.app"
        contents = app / "Contents"
        info = plistlib.loads((contents / "Info.plist").read_bytes())
        binary = contents / "MacOS" / info["CFBundleExecutable"]
        if not binary.stat().st_mode & 0o111:
            raise ValueError("macOS executable is missing execute permission")
        for path in ("Resources/Riftfall.pck", "_CodeSignature/CodeResources"):
            if not (contents / path).is_file():
                raise ValueError("Incomplete macOS app. Missing " + path)
        # Keep the signed bundle intact and preserve Unix execute permissions.
        yield from (file for file in sorted(app.rglob("*")) if file.is_file())


def package(platforms):
    sources = list(source_files())
    docs = [f for f in sources if f.name in DOCS or f.suffix == ".txt" or f.parts[0] == "docs"]
    for file in docs + ([LAUNCHER] if "Linux" in platforms else []):
        (BUILD / file).parent.mkdir(exist_ok=True, parents=True)
        shutil.copy(ROOT / file, BUILD / file)

    archives = [BUILD / "Riftfall-source.zip"]
    with ZipFile(archives[0], "w", ZIP_DEFLATED, compresslevel=6) as bundle:
        for file in sources:
            bundle.write(ROOT / file, "Riftfall/" + file.as_posix())

    for platform in platforms:
        runtime = list(runtime_files(platform))
        archives.append(BUILD / ARCHIVES[platform])
        with ZipFile(archives[-1], "w", ZIP_DEFLATED, compresslevel=6) as bundle:
            for file in runtime:
                bundle.write(file, "Riftfall/" + file.relative_to(BUILD).as_posix())
            for file in docs:
                bundle.write(ROOT / file, "Riftfall/" + file.as_posix())
            for file in sources:
                bundle.write(ROOT / file, "Riftfall/source/" + file.as_posix())

    with (BUILD / "SHA256SUMS").open("w") as manifest:
        for file in archives:
            digest = hashlib.sha256(file.read_bytes()).hexdigest()
            print(f"{digest}  {file.name}", file=manifest)


if __name__ == "__main__":
    package(sys.argv[1:] or ["Linux"])
