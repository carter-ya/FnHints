# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Settings loaded by dmgbuild. No Finder scripting or active GUI session required.
from pathlib import Path

import resvg_py

for suffix, zoom in [("", 1.0), ("@2x", 2.0)]:
    Path(f"build/dmg-background{suffix}.png").write_bytes(
        resvg_py.svg_to_bytes(svg_path="Packaging/background.svg", zoom=zoom)
    )

files = ["build/universal/RightCtrlHints.app"]
symlinks = {"Applications": "/Applications"}
format = "UDZO"
icon = "Resources/AppIcon.icns"
background = "build/dmg-background.png"
window_rect = ((180, 140), (640, 360))
icon_size = 112
text_size = 14
icon_locations = {"RightCtrlHints.app": (156, 168), "Applications": (484, 168)}
