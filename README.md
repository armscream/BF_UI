# BF_UI

Engine adapter for [CalcUI](https://github.com/armscream/CalcUI), a
renderer-agnostic retained-mode GUI toolkit.

CalcUI is vendored as a submodule at `CalcUI/` on the `v0.2.0` branch.
Initialise it after cloning the engine:

```
git submodule update --init --recursive
```

## What lives here

| File | Purpose |
| --- | --- |
| `Mod.odin` | Module lifecycle, `BF_UI.Service` / `BF_UI.Widgets` registration, DAG systems |
| `Service.odin` | ABI vtable: context lifecycle, event injection, stats, `get_gui` |
| `Context.odin` | One `^GUI.GUI` per context, font setup, event translation, capture/cursor/clipboard/scale |
| `Backend.odin` | CalcUI backend that packs the draw list (plus floats) and calls `BF_GPU.UI` |
| `Widgets.odin` | Implementation of the `Core.UI_Widget_Service` facade (panels, labels, buttons, text boxes) |
| `Systems.odin` | `BF_UI.Input` (.PreUpdate) and `BF_UI.Frame` (.PreRender) |
| `Types.odin` | Aliases for the Core ABI types |

## Frame flow

```
BF_UI.Input   .PreUpdate   GUI.Handle_Events
BF_UI.Frame   .PreRender   GUI.Frame + pack draw list + BF_GPU.UI.submit
BF_GPU        .Render_*    consumes the retained UI frame
```

The `.PreRender` stage is intentionally before BF_GPU's
`Render_Extract` / `Render_Upload` / `Render_Submit` stages, so both sides see
the same frame.

## Integration status

- The draw list and atlas textures are copied into
  `Engine/src/Modules/BF_GPU/UI_Draw.odin`, and the Vulkan overlay pass
  (`UI_Render.odin`) draws them over the composited scene.
- Texture uploads are queued and drained by the renderer before recording: on a
  dedicated transfer queue the whole batch is one transfer submission, and
  there is no permanent CPU copy of any atlas page.
- The overlay is folded into the post chain's composite pass whenever that pass
  writes the swapchain directly; only the LDR / FXAA path records the separate
  overlay pass, and it is skipped entirely when the UI has nothing to draw.
- A retained offscreen layer keeps the packed UI from being replayed on idle
  frames; it composites with one quad over the UI's content rect.
  `BF_UI_LAYER=0` forces direct drawing. Frames that contain backdrop glass
  always draw directly, because glass samples the live scene.
- `supports_backdrop_blur` is true: the renderer captures a mip-chained,
  half-resolution copy of the composited scene on glass frames and `ui.frag`
  implements CalcUI's frosted-shape branch against it.
- Floating panels (`gui.floats`) are composited into the main overlay by
  `bf_ui_backend_submit_composite`; detached OS windows are still unsupported.
- Idle frames are skipped: `GUI_Needs_Frame` gates `GUI.Frame`, and the
  packed vertex/index buffers are reused while the draw revision is unchanged.
- The UI publishes pointer/keyboard capture through `BF_GPU.UIInput`, so
  BF_Input can withhold game keyboard input while a text box or control has
  focus.
- The window pump forwards key repeats, handles focus-lost / mouse-leave, and
  captures the mouse during drags.
- Cursor, clipboard, DPI/scale, IME candidate placement, `open_url`, and the
  window handle are wired through the same UIInput service (`set_cursor`,
  `get_clipboard`/`set_clipboard`, `display_scale`, `window_size`,
  `set_text_input_area`, `open_url`, `window_handle`).
- CalcUI's accessibility bridge is registered at module load and installed per
  context; `Access_Apply_Actions` runs after each event dispatch.
- Key repeats and IME composition are forwarded; `Insert` and `F1`–`F12` are
  mapped on top of CalcUI's base key set.
- The service vtable lives in `Engine/src/Core/ui_service.odin`;
  `BF_Editor` consumes it without importing this package, and builds its whole
  panel through `Core.UI_Widget_Service` (`Engine/src/Core/ui_widgets.odin`).
- Every input event carries the originating `window_id`, and a context can be
  scoped to one window and handed keyboard focus
  (`bf_ui_context_set_window`, `bf_ui_context_set_input_focus`).
- The host creates a context with `bf_ui_context_create(...)` and feeds input
  through `BF_UI_Service.push_event` / `bf_ui_context_push_event` using
  `Core.UI_Input_Event`.

## CalcUI note

CalcUI's internal `Core` package is renamed `CalcUI_Core` on the `v0.2.0`
branch. Odin requires package names to be unique across a build, and the
engine already has its own `Core` package. The public import alias (`Core`)
inside CalcUI is unchanged.
