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

"""Build the emissive typography atlas. Runtime only requires signs.png."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
FONTS = HERE.parent / "fonts"
SIGNS = [
    ("CATHEDRAL", "01   /   PILGRIM QUARTER"),
    ("FOUNDRY", "02   /   EAST DISTRICT"),
    ("LOWTOWN", "03   /   LOWER LEVEL"),
    ("PORT ZERO", "04   /   FREIGHT TERMINAL"),
    ("NEXUS", "CENTRAL TRANSIT   /   OPEN 24H"),
    ("BLACK ICE", "NEURAL IMPLANTS"),
    ("ORACLE", "SYNTHETIC MEMORY"),
    ("DEAD AIR", "FM   /   96.6"),
    ("KINETIC", "POWER SYSTEMS   /   06"),
    ("REDLINE", "ACCESS BAY   /   13"),
    ("VAULT", "NIGHT MARKET   /   09"),
    ("SEALED", "ACCESS   /   DENIED"),
    ("NORTH", "CATHEDRAL   /   FOUNDRY"),
    ("SOUTH", "LOWTOWN   /   PORT ZERO"),
    ("OVERDRIVE", "INDUSTRIAL   /   MK IV"),
    ("HELIX", "LOGISTICS   /   YARD 07"),
]

def fit(draw, word, x, y, maximum, size, font, color=255):
    while True:
        face = ImageFont.truetype(str(font), size)
        if draw.textlength(word, font=face) <= maximum:
            break
        size -= 1
    draw.text((x, y), word, font=face, anchor="lm", fill=color)


def main():
    atlas = Image.new("L", (768, 192 * len(SIGNS)))
    draw = ImageDraw.Draw(atlas)
    title = next(FONTS.glob("chakra*.ttf"))
    caption = next(FONTS.glob("barlow*.ttf"))
    for i, (headline, subtitle) in enumerate(SIGNS):
        y = i * 192
        fit(draw, headline, 167, y+80, 580, 110, title)
        fit(draw, "  ".join(subtitle), 175, y+151, 556, 21, caption, 184)
        draw.line((30,y+19,724,y+19), 116, 2)
        draw.line((30,y+173,724,y+173), 116, 2)
        for j in range(3):
            offset = j*15
            if i%4 == 0:
                draw.line([(24+offset, y+137-offset), (85, y+44+offset), (146-offset, y+137-offset)], 255, 8)
            elif i%4 == 1:
                draw.line([(28, y+58+offset*2), (82,y+33+offset*2), (138, y+58+offset*2)], 255, 13)
            elif i%4 == 2:
                draw.polygon([(64+j*27,y+44),(82+j*27,y+44),(43+j*27,y+143),(25+j*27,y+143)],255)
            else:
                draw.arc((27+offset,y+38+offset,141-offset,y+152-offset),-30+j*70,270+j*70,255,9)
    atlas.save(HERE / "signs.png")

if __name__ == "__main__":
    main()
