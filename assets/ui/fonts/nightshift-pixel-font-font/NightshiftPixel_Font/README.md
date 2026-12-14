# Nightshift Pixel – free 5×7 pixel font

An original proportional pixel font with a 5×7 grid (cap height 7 px, x-height 5 px, descenders 2 px). 159 glyphs:
A–Z, a–z, 0–9, all ASCII punctuation, € £ ° « » ¿ ¡ · × … – ’, and the accents of French, Spanish, German, Portuguese and Italian, upper and lower case (é è ê ë à â ä á ã î ï í ì ô ö ó õ ò û ü ù ú ñ ç ÿ ß œ æ, É Ê Ë À Â Ä Á Ã Î Ï Í Ô Ö Ó Õ Û Ü Ù Ú Ñ Ç Œ Æ).

## Getting crisp pixels
The font is drawn on a grid of 100 units per pixel with 1000 units per em, so **one font pixel = one screen pixel at size 10**. Use sizes 10, 20, 30… and turn antialiasing off.

- **Godot 4**: drop `NightshiftPixel.ttf` in your project. In the Import dock set Antialiasing = None, Hinting = None, Subpixel Positioning = Disabled, then click Reimport. Use font size 10, 20, 30…
- **Unity**: import the TTF, set Rendering Mode to Hinted Raster and Font Size 10 (or 20, 30); for TextMeshPro, create the font asset with Render Mode RASTER_HINTED and Sampling Point Size 10.
- **GameMaker**: add the font at size 10 with Anti-aliasing off.
- **Web / CSS**: `font-size: 10px` (or 20/30) with `-webkit-font-smoothing: none`.

Line height: 12 px at size 10 is a good default.

## Want the matching UI?
**Ashen UI** is a complete Godot 4 theme built around this font: buttons, bars, slots, tabs, tooltips and a typewriter dialogue box with portraits and choices.

*Made by Nightshift Pixel. Glyphs designed pixel by pixel as text maps; the font file is built by a script written with AI coding assistance.*

## More Godot 4 tools
- **Cozy Farm Kit**: farming systems for Godot 4: till, water, plant, harvest, seasons, inventory, shop and saves. https://nightshiftpixel.itch.io/cozy-farm-kit
- **Pixel Shader Pack**: 20 pixel-perfect 2D shaders for Godot 4 with a one-line PixelFX helper. https://nightshiftpixel.itch.io/pixel-shader-pack
- **Pixel Transitions**: 12 scene transitions for Godot 4 in one line. https://nightshiftpixel.itch.io/pixel-transitions
- **Platformer Feel Kit**: a tight 2D platformer controller with a juicy camera for Godot 4. https://nightshiftpixel.itch.io/platformer-feel-kit
- The **Ashen Isle** pixel art series: https://nightshiftpixel.itch.io

## Updates
Every update is free: download the new zip from your itch.io library. What changed is in `CHANGELOG.md`.
Follow the page to be notified: https://nightshiftpixel.itch.io/nightshift-pixel-font

## Support & feedback
Found a bug, missing a sprite, stuck in Godot? Post in the comments of the page (https://nightshiftpixel.itch.io/nightshift-pixel-font) or write to nightshiftpixel@gmail.com. Requests shape the next updates.

## Enjoying it?
A rating on the page takes ten seconds and helps other developers find the pack: https://nightshiftpixel.itch.io/nightshift-pixel-font
If you ship a game with it, send us a link: we love to share them.

## License
Commercial use allowed, no credit required. Full text: `LICENSE.txt`.

## How it was made
The glyphs were designed pixel by pixel as text maps with an AI coding assistant, then reviewed; the font file is built by script. No image-generation model was used.
