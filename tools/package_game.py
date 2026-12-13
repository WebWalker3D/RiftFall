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

"""Create a self-contained Linux distribution with the matching source."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from hashlib import sha256
import shutil

root = Path(__file__).resolve().parent.parent
target = root / "build"
release = target / "Riftfall-Linux-x86_64.zip"
src_archive = target / "Riftfall-source.zip"
src = []
for part in ("actors","art","audio","docs/screenshots","fonts","stage","traffic","ui","world","tools","notices"):
    for f in sorted((root / part).rglob("*")):
        if f.is_file() and "__pycache__" not in f.parts and not f.name.endswith(".tmp"):
            src.append(f.relative_to(root))
for f in (".gitignore","ART.md","LICENSE","NOTICE.txt","README.md","Riftfall-touchpad.sh","project.godot",
          "export_presets.cfg","main.tscn","main.gd","main.gd.uid","game.gd","game.gd.uid"):
    src.append(Path(f))

with ZipFile(release, "w", ZIP_DEFLATED, compresslevel=6) as z, \
     ZipFile(src_archive, "w", ZIP_DEFLATED, compresslevel=6) as bundle:
    z.write(target / "Riftfall.x86_64", "Riftfall/Riftfall.x86_64")
    for f in src:
        z.write(root / f, "Riftfall/source/" + f.as_posix())
        bundle.write(root / f, "Riftfall/" + f.as_posix())
        # Both the release root and the source folder have a standalone README.
        if f.name in {"README.md","ART.md","NOTICE.txt","LICENSE","Riftfall-touchpad.sh"} or f.suffix in {".txt", ".webp"}:
            z.write(root / f, "Riftfall/" + f.as_posix())
            (target / f).parent.mkdir(exist_ok=True, parents=True)
            shutil.copy(root / f, target / f)
with (target / "SHA256SUMS").open("w") as manifest:
    for f in [target / "Riftfall.x86_64", target / "Riftfall-touchpad.sh", release, src_archive]:
        print(sha256(f.read_bytes()).hexdigest(), " " + f.name, file=manifest)
