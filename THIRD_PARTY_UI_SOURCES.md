# Third-Party UI Sources — Provenance

`BF_UI` no longer implements a UI toolkit. The widget tree, layout, style,
text, input dispatch and draw-list generation are provided by **CalcUI**,
which is vendored as a git submodule at `CalcUI/`.

## CalcUI

| Field | Value |
| --- | --- |
| Repository | https://github.com/armscream/CalcUI.git |
| Branch | `v0.2.0` |
| Path | `Engine/src/Modules/BF_UI/CalcUI/` |
| License | LGPL-3.0 (see `CalcUI/LICENSE`) |

BF_UI consumes the public `GUI` facade (`CalcUI/src/GUI`). The module adds:

- `Backend.odin` — a CalcUI backend that converts the draw list into the
  ABI structs in `Core/ui_draw.odin` and submits it to BF_GPU.
- `Context.odin` — per-window CalcUI lifetime, font setup and input
  translation.
- `Mod.odin`, `Service.odin`, `Systems.odin` — engine module plumbing and
  DAG registration.

None of the previous BF_UI UI implementation (widgets, layout, style, text,
software rasterizer, GPU batch builder, gizmos, console) remains in this
module.

## Runa

CalcUI uses Runa for text shaping. It is vendored inside CalcUI as its own
submodule at `CalcUI/src/GUI/dependencies/Runa/` (zlib/libpng-style license).
BF_UI does not import Runa directly.
