// Engine/src/Modules/BF_UI/Context.odin
//
// One CalcUI GUI per BF_UI context. The context owns the retained tree, the
// backend adapter state and the event queue the host pushes into.
package BF_UI

import "core:log"
import "core:mem"
import "core:strings"
import "core:time"
import Core "../../Core"
import GUI "CalcUI/src/GUI"

// The engine ships no UI font: CalcUI's Roboto is compiled into the module and
// Twemoji is the family fallback, so symbol glyphs (arrows, rotation) Roboto
// omits still draw.
BF_UI_DEFAULT_FONT_DATA :: #load("CalcUI/assets/fonts/Roboto-Regular.ttf")
BF_UI_DEFAULT_FONT_NAME :: "Roboto"
BF_UI_SYMBOL_FONT_DATA  :: #load("CalcUI/assets/fonts/Twemoji-Mozilla.ttf")
BF_UI_SYMBOL_FONT_NAME  :: "Twemoji"

// One torn-out panel: the CalcUI float widget and the OS window the host
// created for it. `window_id` is the SDL id that routes that window's input
// back to this context.
BF_UI_Popup :: struct {
	widget:    GUI.Widget_ID,
	window:    rawptr,
	window_id: u64,
	pos:       GUI.Vec2,
	size:      GUI.Vec2,
}

// An editor shortcut: fired on a key-down edge when no text widget has focus.
// The callback runs during the UI input stage, so consumers that mutate game
// state should only record the request there.
BF_UI_Shortcut :: struct {
	key:      u32,
	mods:     u32,
	callback: Core.UI_Widget_Pressed,
	user:     rawptr,
}

BF_UI_Context :: struct {
	allocator: mem.Allocator,
	settings:  BF_UI_Context_Settings,

	gui:     ^GUI.GUI,
	backend: BF_UI_Backend,

	generation:       u32,
	initialized:      bool,
	last_tick:        time.Tick,
	input_processed:  int,
	submit_count:     int,
	submit_ok_last:   bool,

	last_pointer:        GUI.Vec2,
	last_global_pointer: GUI.Vec2,
	mouse_down_mask:     u32,
	// Right-button edges, held until the next input frame so the editor can read
	// them after the events are dispatched (input runs at .PreUpdate, the editor
	// steps read at .PostUpdate).
	right_pressed:       bool,
	right_released:      bool,
	// Wheel delta accumulated for the input frame; cleared when the next frame
	// starts.
	wheel:               f32,
	last_cursor:     GUI.Cursor,
	cursor_set:      bool,

	// IME candidate area; only changes are sent to the platform.
	last_ime_rect:    GUI.Rect,
	last_ime_enabled: bool,
	last_ime_set:     bool,

	// submitted_once keeps the retained frame alive while the UI is idle:
	// BF_GPU redraws the last submitted frame until a new one arrives.
	submitted_once:  bool,

	// auto_scale is true unless the caller pinned a scale.
	auto_scale:      bool,

	// The window this context listens to (0 = any). When any context claims
	// input_focus, only focused contexts receive events.
	window_id:       u64,
	input_focus:     bool,

	// Torn-out panels that live in OS windows of their own. CalcUI owns the
	// float rect; BF_GPU owns the window and its swapchain.
	popups:          [dynamic]BF_UI_Popup,

	// Widget-facade ownership: text is cloned here and button callbacks are
	// dispatched through a shared trampoline.
	widget_text:      map[GUI.Widget_ID]string,
	widget_tooltips:  map[GUI.Widget_ID]string,
	widget_items:     map[GUI.Widget_ID][]string,
	button_callbacks: map[GUI.Widget_ID]Button_Callback,
	gizmo3d_callbacks: map[GUI.Widget_ID]Gizmo3D_Callback,
	widget_names:     [dynamic]string,
	// Widgets made with the `blank` style. Applying a theme turns `use_theme`
	// on for the whole tree, so the apply has to put these back off.
	blank_widgets: map[GUI.Widget_ID]struct{},

	// Shortcuts registered through the widget facade.
	shortcuts: [dynamic]BF_UI_Shortcut,
}

// bf_ui_context_create allocates a context and its CalcUI GUI. The backend
// service is resolved from the module registry, so module_register must run
// first.
bf_ui_context_create :: proc(settings: BF_UI_Context_Settings = BF_UI_DEFAULT_CONTEXT_SETTINGS) -> ^BF_UI_Context {
	heap := context.allocator
	ctx := new(BF_UI_Context, heap)
	if ctx == nil {
		log.error("[BF_UI] bf_ui_context_create: out of memory")
		return nil
	}

	ctx.allocator = heap
	ctx.settings  = settings
	ctx.auto_scale = !(ctx.settings.scale > 0)
	if ctx.settings.width  <= 0 { ctx.settings.width  = BF_UI_DEFAULT_CONTEXT_SETTINGS.width }
	if ctx.settings.height <= 0 { ctx.settings.height = BF_UI_DEFAULT_CONTEXT_SETTINGS.height }
	if ctx.auto_scale { ctx.settings.scale = 1 }
	if !(ctx.settings.font_size > 0) { ctx.settings.font_size = BF_UI_DEFAULT_CONTEXT_SETTINGS.font_size }

	// Prefer the real window size and DPI over the caller's request. The
	// window belongs to BF_GPU, which publishes both through UIInput.
	if src := MODULE_STATE_VALUE.ui_input; src != nil {
		if src.window_size != nil {
			w, h: i32
			if src.window_size(src.instance, &w, &h) && w > 0 && h > 0 {
				ctx.settings.width  = w
				ctx.settings.height = h
			}
		}
		if src.display_scale != nil && ctx.auto_scale {
			s := src.display_scale(src.instance)
			if s > 0 { ctx.settings.scale = s }
		}
		if src.window_id != nil {
			ctx.window_id = src.window_id(src.instance)
		}
	}

	backend := bf_ui_backend_make(&ctx.backend, heap)
	ctx.backend.scale = ctx.settings.scale

	window: rawptr
	if src := MODULE_STATE_VALUE.ui_input; src != nil && src.window_handle != nil {
		window = src.window_handle(src.instance)
	}

	if !GUI.Backend_Create(
		backend,
		window,
		i32(f32(ctx.settings.width) * ctx.settings.scale),
		i32(f32(ctx.settings.height) * ctx.settings.scale),
	) {
		log.error("[BF_UI] CalcUI backend create failed")
		bf_ui_backend_destroy_state(&ctx.backend)
		free(ctx, heap)
		return nil
	}

	// Resolve the BF_GPU receiver once; the service is stable for the
	// module's lifetime.
	if reg := MODULE_STATE_VALUE.service_reg; reg != nil {
		if handle, found := Core.service_find(reg, Core.UI_DRAW_SERVICE_NAME); found {
			raw := Core.service_get(reg, handle)
			if raw != nil {
				bf_ui_backend_bind(&ctx.backend, cast(^Core.UI_Draw_Service_ABI)raw)
			}
		}
	}
	if ctx.backend.service == nil {
		log.warn("[BF_UI] BF_GPU.UI service not found; UI frames will only be converted, not submitted")
	}

	g, err := GUI.Init_GUI_Checked(ctx.settings.width, ctx.settings.height, backend)
	if g == nil {
		log.errorf("[BF_UI] CalcUI init failed: %v", err)
		bf_ui_backend_destroy_state(&ctx.backend)
		free(ctx, heap)
		return nil
	}
	ctx.gui = g
	g.window_rect = GUI.Rect{x = 0, y = 0, w = f32(ctx.settings.width), h = f32(ctx.settings.height)}
	ctx.widget_text      = make(map[GUI.Widget_ID]string, heap)
	ctx.widget_tooltips  = make(map[GUI.Widget_ID]string, heap)
	ctx.widget_items     = make(map[GUI.Widget_ID][]string, heap)
	ctx.button_callbacks = make(map[GUI.Widget_ID]Button_Callback, heap)
	ctx.gizmo3d_callbacks = make(map[GUI.Widget_ID]Gizmo3D_Callback, heap)
	ctx.widget_names     = make([dynamic]string, 0, 8, heap)
	ctx.popups           = make([dynamic]BF_UI_Popup, 0, 4, heap)
	bf_ui_widgets_bind_gui(g, ctx)

	GUI.GUI_Set_Scale(g, ctx.settings.scale)
	g.default_font_size = ctx.settings.font_size

	// The editor and tools get the platform accessibility tree. The game
	// overlay can leave it off by not exposing a window handle.
	if window != nil {
		if !GUI.Access_Install(g, window) {
			log.warn("[BF_UI] accessibility bridge not installed")
		}
	}

	family := GUI.Font_Family_Add(g, BF_UI_DEFAULT_FONT_NAME, BF_UI_DEFAULT_FONT_DATA)
	if family == GUI.INVALID_FONT_FAMILY_ID {
		log.error("[BF_UI] the default font could not be loaded")
	} else {
		GUI.Font_Warmup(g, GUI.Font_At(g, family, ctx.settings.font_size))
		// Symbol fallback for glyphs Roboto does not carry (arrows, rotation).
		symbols := GUI.Font_Family_Add(g, BF_UI_SYMBOL_FONT_NAME, BF_UI_SYMBOL_FONT_DATA)
		if symbols == GUI.INVALID_FONT_FAMILY_ID {
			log.warn("[BF_UI] the symbol font could not be loaded")
		} else if !GUI.Font_Family_Set_Fallback(g, family, symbols) {
			log.warn("[BF_UI] the symbol font could not be installed as a fallback")
		}
	}

	// Install the editor default; the apply strips the root panel itself.
	bf_ui_theme_apply(g, "Dark")

	ctx.last_tick   = time.tick_now()
	ctx.generation  = 1
	ctx.initialized = true
	bf_ui_register_context(ctx)

	log.infof(
		"[BF_UI] context created (%dx%d, scale %.2f)",
		ctx.settings.width,
		ctx.settings.height,
		ctx.settings.scale,
	)
	return ctx
}

bf_ui_context_destroy :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil do return
	if ctx.initialized do bf_ui_unregister_context(ctx)

	// Torn-out panels own OS windows and swapchains; tear them down first.
	if src := MODULE_STATE_VALUE.ui_input; src != nil && src.window_destroy != nil {
		for popup in ctx.popups {
			src.window_destroy(src.instance, popup.window)
		}
	}
	delete(ctx.popups)
	ctx.popups = nil

	if ctx.gui != nil {
		bf_ui_widgets_unbind_gui(ctx.gui)
		for _, text in ctx.widget_text do delete(text, ctx.allocator)
		delete(ctx.widget_text)
		for _, text in ctx.widget_tooltips do delete(text, ctx.allocator)
		delete(ctx.widget_tooltips)
		for _, items in ctx.widget_items {
			for text in items do delete(text, ctx.allocator)
			delete(items, ctx.allocator)
		}
		delete(ctx.widget_items)
		delete(ctx.button_callbacks)
		delete(ctx.gizmo3d_callbacks)
		delete(ctx.blank_widgets)
		for name in ctx.widget_names do delete(name, ctx.allocator)
		delete(ctx.widget_names)
		delete(ctx.shortcuts)
		GUI.Shutdown_GUI(ctx.gui)
		ctx.gui = nil
	}
	bf_ui_backend_destroy_state(&ctx.backend)
	heap := ctx.allocator
	ctx^ = {}
	free(ctx, heap)
}

// bf_ui_context_push_event feeds one host event into the CalcUI queue, drained
// by bf_ui_context_process_input at the next .PreUpdate.
bf_ui_context_push_event :: proc(ctx: ^BF_UI_Context, ev: Core.UI_Input_Event) {
	if ctx == nil || !ctx.initialized || ctx.gui == nil do return

	switch ev.kind {
	case .Mouse_Move:
		ctx.last_pointer = {ev.x, ev.y}
		ctx.last_global_pointer = {ev.global_x, ev.global_y}
		append(&ctx.gui.events, GUI.Mouse_Move_Event {
			pos = {ev.x, ev.y},
			global = {ev.global_x, ev.global_y},
		})
	case .Mouse_Down:
		ctx.last_pointer = {ev.x, ev.y}
		ctx.last_global_pointer = {ev.global_x, ev.global_y}
		ctx.mouse_down_mask |= u32(1) << (ev.button & 31)
		if (ev.button & 31) == 2 do ctx.right_pressed = true
		append(&ctx.gui.events, GUI.Mouse_Down_Event {
			pos = {ev.x, ev.y},
			global = {ev.global_x, ev.global_y},
			button = bf_ui_mouse_button(ev.button),
			clicks = int(ev.clicks),
		})
	case .Mouse_Up:
		ctx.last_pointer = {ev.x, ev.y}
		ctx.last_global_pointer = {ev.global_x, ev.global_y}
		ctx.mouse_down_mask &~= u32(1) << (ev.button & 31)
		if (ev.button & 31) == 2 do ctx.right_released = true
		append(&ctx.gui.events, GUI.Mouse_Up_Event {
			pos = {ev.x, ev.y},
			global = {ev.global_x, ev.global_y},
			button = bf_ui_mouse_button(ev.button),
		})
	case .Wheel:
		ctx.wheel += ev.wheel
		append(&ctx.gui.events, GUI.Wheel_Event{amount = ev.wheel})
	case .Key_Down:
		append(&ctx.gui.events, GUI.Key_Down_Event {
			key    = bf_ui_key(ev.key),
			mods   = bf_ui_mods(ev.mods),
			repeat = ev.repeat,
		})
	case .Key_Up:
		append(&ctx.gui.events, GUI.Key_Up_Event {
			key  = bf_ui_key(ev.key),
			mods = bf_ui_mods(ev.mods),
		})
	case .Text_Input:
		if ev.text_len == 0 do return
		n := min(int(ev.text_len), len(ev.text))
		raw_text := ev.text
		text := strings.clone(string(raw_text[:n]))
		append(&ctx.gui.events, GUI.Text_Input_Event{text = text})
	case .Ime_Editing:
		if ev.text_len == 0 do return
		n := min(int(ev.text_len), len(ev.text))
		raw_text := ev.text
		text := strings.clone(string(raw_text[:n]))
		append(&ctx.gui.events, GUI.Ime_Editing_Event {
			text   = text,
			start  = int(ev.ime_start),
			length = int(ev.ime_length),
		})
	case .Resized:
		ctx.gui.window_rect = GUI.Rect{x = 0, y = 0, w = ev.width, h = ev.height}
		append(&ctx.gui.events, GUI.Resized_Event{size = {ev.width, ev.height}})
	case .Exposed:
		append(&ctx.gui.events, GUI.Exposed_Event{})
	case .Quit:
		append(&ctx.gui.events, GUI.Quit_Event{})
	case .Mouse_Leave:
		// CalcUI has no leave event: move the pointer far outside so hover
		// clears. A held button means SDL has the mouse captured, so the
		// drag must keep going.
		if ctx.mouse_down_mask == 0 {
			append(&ctx.gui.events, GUI.Mouse_Move_Event {
				pos    = {-1.0e6, -1.0e6},
				global = {-1.0e6, -1.0e6},
			})
		}
	case .Focus_Lost:
		bf_ui_release_pointer(ctx)
		// A Key_Up with no modifiers clears CalcUI's held-modifier state.
		append(&ctx.gui.events, GUI.Key_Up_Event{key = .None, mods = {}})
	}
}

// bf_ui_release_pointer ends any button the UI thinks is held, for when the
// matching mouse-up may never arrive (focus loss).
bf_ui_release_pointer :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil || ctx.gui == nil do return
	for button in 0 ..< 3 {
		if ctx.mouse_down_mask & (u32(1) << (u32(button) & 31)) == 0 do continue
		append(&ctx.gui.events, GUI.Mouse_Up_Event {
			pos    = ctx.last_pointer,
			global = ctx.last_global_pointer,
			button = bf_ui_mouse_button(u32(button)),
		})
	}
	ctx.mouse_down_mask = 0
	append(&ctx.gui.events, GUI.Mouse_Move_Event {
		pos    = {-1.0e6, -1.0e6},
		global = {-1.0e6, -1.0e6},
	})
}

bf_ui_context_resize :: proc(ctx: ^BF_UI_Context, width, height: i32) {
	if ctx == nil || !ctx.initialized || ctx.gui == nil do return
	if width <= 0 || height <= 0 do return
	ctx.settings.width  = width
	ctx.settings.height = height
	bf_ui_context_push_event(ctx, Core.UI_Input_Event {
		kind   = .Resized,
		width  = f32(width),
		height = f32(height),
	})
}

// bf_ui_context_set_window ties the context to a window id (0 = any).
bf_ui_context_set_window :: proc(ctx: ^BF_UI_Context, window_id: u64) {
	if ctx == nil do return
	ctx.window_id = window_id
}

// bf_ui_context_set_input_focus makes this context the input owner. When any
// context claims focus, events go only to the focused contexts.
bf_ui_context_set_input_focus :: proc(ctx: ^BF_UI_Context, focused: bool) {
	if ctx == nil do return
	ctx.input_focus = focused
}

// bf_ui_context_process_input drains the queued events through CalcUI's
// dispatcher. Runs at the .PreUpdate DAG stage.
bf_ui_context_process_input :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil || !ctx.initialized || ctx.gui == nil do return

	// Follow a DPI change before the events are handled, so a Resized event
	// pushed here is processed in the same dispatcher pass.
	bf_ui_sync_scale(ctx)

	// Poll the system clipboard only when a key could be a paste. Reading
	// it on every mouse move would hit the OS clipboard far too often.
	need_clipboard := false
	for event in ctx.gui.events {
		#partial switch _ in event {
		case GUI.Key_Down_Event:
			need_clipboard = true
		}
	}
	if need_clipboard {
		bf_ui_clipboard_pull(ctx)
	}

	ctx.input_processed = len(ctx.gui.events)
	GUI.Handle_Events(ctx.gui)

	// Screen-reader actions queued while the tree changed.
	GUI.Access_Apply_Actions(ctx.gui)

	// Push a copy made through the GUI (Ctrl+C/X) to the OS clipboard.
	bf_ui_clipboard_push(ctx)
}

// bf_ui_context_owns_window is true when `window_id` belongs to one of this
// context's torn-out panels, so its input is routed here too.
bf_ui_context_owns_window :: proc(ctx: ^BF_UI_Context, window_id: u64) -> bool {
	if ctx == nil || window_id == 0 do return false
	for popup in ctx.popups {
		if popup.window_id == window_id do return true
	}
	return false
}

@(private)
bf_ui_popup_find :: proc(ctx: ^BF_UI_Context, widget: GUI.Widget_ID) -> ^BF_UI_Popup {
	for &popup in ctx.popups {
		if popup.widget == widget do return &popup
	}
	return nil
}

// bf_ui_sync_popups mirrors CalcUI's float list into OS windows created by
// BF_GPU: each float is positioned at its rect in main-window client space and
// its draw list is submitted to that window's swapchain. Floats that went away
// take their window with them.
bf_ui_sync_popups :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil || ctx.gui == nil do return
	src := MODULE_STATE_VALUE.ui_input
	if src == nil || src.window_create == nil || src.window_set_rect == nil || src.window_destroy == nil {
		return
	}
	g := ctx.gui

	// Reap windows whose float disappeared.
	i := 0
	for i < len(ctx.popups) {
		popup := &ctx.popups[i]
		if GUI.float_of(g, popup.widget) == GUI.FLOAT_NONE {
			src.window_destroy(src.instance, popup.window)
			ordered_remove(&ctx.popups, i)
			continue
		}
		i += 1
	}

	for &f in g.floats {
		popup := bf_ui_popup_find(ctx, f.widget)
		if popup == nil {
			title := f.title
			handle := src.window_create(
				src.instance,
				raw_data(title),
				u32(len(title)),
				f.pos.x, f.pos.y, f.size.x, f.size.y,
			)
			if handle == nil do continue
			window_id: u64
			if src.window_id_of != nil do window_id = src.window_id_of(src.instance, handle)
			append(&ctx.popups, BF_UI_Popup {
				widget    = f.widget,
				window    = handle,
				window_id = window_id,
			})
			popup = &ctx.popups[len(ctx.popups) - 1]
		} else {
			src.window_set_rect(
				src.instance, popup.window,
				f.pos.x, f.pos.y, f.size.x, f.size.y, f.raise,
			)
		}

		popup.pos  = f.pos
		popup.size = f.size
		f.raise = false

		// The window is created by the platform pump, so its id is unknown on the
		// create frame; refresh it until the pump has made the window.
		if src.window_id_of != nil {
			if id := src.window_id_of(src.instance, popup.window); id != 0 {
				popup.window_id = id
			}
		}

		// The float lives in main-client logical points. Its own window may sit
		// on a monitor with a different scale factor, so its pixel extent and
		// vertex scale come from that window's density.
		density := g.scale
		if src.window_pixel_density != nil {
			d := src.window_pixel_density(src.instance, popup.window)
			if d > 0 do density = d
		}
		content_scale := f32(1)
		if g.scale > 0 do content_scale = density / g.scale

		w := i32(f.size.x * density + 0.5)
		h := i32(f.size.y * density + 0.5)
		_ = bf_ui_backend_submit_target_draw(
			&ctx.backend, &f.draw, popup.window, w, h, content_scale,
		)
	}
}

// bf_ui_sync_scale follows the window's pixel density: CalcUI works in logical
// points, so a change re-lays the UI and re-sends the size to the backend.
bf_ui_sync_scale :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil || !ctx.auto_scale do return
	src := MODULE_STATE_VALUE.ui_input
	if src == nil || src.display_scale == nil do return

	scale := src.display_scale(src.instance)
	if !(scale > 0) || scale == ctx.settings.scale do return

	ctx.settings.scale = scale
	GUI.GUI_Set_Scale(ctx.gui, scale)

	w := ctx.settings.width
	h := ctx.settings.height
	if src.window_size != nil {
		sw, sh: i32
		if src.window_size(src.instance, &sw, &sh) && sw > 0 && sh > 0 {
			w = sw
			h = sh
			ctx.settings.width  = sw
			ctx.settings.height = sh
		}
	}
	append(&ctx.gui.events, GUI.Resized_Event{size = {f32(w), f32(h)}})
}

// bf_ui_clipboard_pull takes a system clipboard change into the GUI unless
// the GUI has an unsent change of its own.
bf_ui_clipboard_pull :: proc(ctx: ^BF_UI_Context) {
	src := MODULE_STATE_VALUE.ui_input
	if ctx == nil || ctx.gui == nil || src == nil || src.get_clipboard == nil do return
	if ctx.gui.clipboard.dirty do return

	buf: [16384]u8
	needed := src.get_clipboard(src.instance, raw_data(buf[:]), u32(len(buf)))
	if needed == 0 || needed > u32(len(buf)) do return

	text := string(buf[:needed])
	if text == GUI.Clipboard_Get(ctx.gui) do return
	GUI.Clipboard_Pulled(ctx.gui, text)
}

// bf_ui_clipboard_push sends a GUI copy to the system clipboard.
bf_ui_clipboard_push :: proc(ctx: ^BF_UI_Context) {
	src := MODULE_STATE_VALUE.ui_input
	if ctx == nil || ctx.gui == nil || src == nil || src.set_clipboard == nil do return
	if !ctx.gui.clipboard.dirty do return

	text := GUI.Clipboard_Get(ctx.gui)
	src.set_clipboard(src.instance, raw_data(text), u32(len(text)))
	ctx.gui.clipboard.dirty = false
}

// bf_ui_sync_cursor applies the cursor CalcUI asked for after a frame.
bf_ui_sync_cursor :: proc(ctx: ^BF_UI_Context) {
	src := MODULE_STATE_VALUE.ui_input
	if ctx == nil || ctx.gui == nil || src == nil || src.set_cursor == nil do return
	if ctx.cursor_set && ctx.last_cursor == ctx.gui.cursor do return

	ctx.last_cursor = ctx.gui.cursor
	ctx.cursor_set  = true
	src.set_cursor(src.instance, u32(ctx.gui.cursor))
}

// bf_ui_context_wants_pointer is true when the UI is using the pointer: a
// widget is hot, something is active, or a drag/resize is in flight.
bf_ui_context_wants_pointer :: proc(ctx: ^BF_UI_Context) -> bool {
	if ctx == nil || ctx.gui == nil do return false
	g := ctx.gui
	if g.active != GUI.INVALID_WIDGET_ID || g.slider_active != GUI.INVALID_WIDGET_ID do return true
	if g.drag.active || g.resize.active do return true
	if g.hot != GUI.INVALID_WIDGET_ID && g.hot != g.root do return true
	return false
}

// bf_ui_is_text_entry is true for widgets that accept typed text and therefore
// need keyboard capture and an IME candidate area.
bf_ui_is_text_entry :: proc(w: ^GUI.Widget) -> bool {
	if w == nil do return false
	#partial switch w.type {
	case .TextBox, .SearchField, .NumberInput, .SpinBox, .ComboBox,
	     .DatePicker, .TimePicker, .ColorPicker, .EmojiPicker,
	     .RichTextEditor, .ChatInput, .CommandPalette:
		return true
	}
	return false
}

// bf_ui_widget_global_rect is the widget rect in main-window coordinates. A
// widget inside a floating panel is offset by the panel position.
bf_ui_widget_global_rect :: proc(g: ^GUI.GUI, id: GUI.Widget_ID) -> GUI.Rect {
	w := GUI.Widget_Get(g, id)
	if w == nil do return {}

	rect := w.rect
	for anc := id; anc != GUI.INVALID_WIDGET_ID; {
		for f in g.floats {
			if f.widget == anc {
				rect.x += f.pos.x
				rect.y += f.pos.y
				return rect
			}
		}
		parent := GUI.Widget_Get(g, anc)
		if parent == nil do break
		anc = parent.parent
	}
	return rect
}

// bf_ui_sync_text_input_area moves the IME candidate window under the focused
// text field, and clears it when nothing accepts text.
bf_ui_sync_text_input_area :: proc(ctx: ^BF_UI_Context) {
	src := MODULE_STATE_VALUE.ui_input
	if ctx == nil || ctx.gui == nil || src == nil || src.set_text_input_area == nil do return

	g := ctx.gui
	enabled := false
	rect: GUI.Rect
	if g.focused != GUI.INVALID_WIDGET_ID {
		w := GUI.Widget_Get(g, g.focused)
		if bf_ui_is_text_entry(w) {
			enabled = true
			rect = bf_ui_widget_global_rect(g, g.focused)
		}
	}

	if ctx.last_ime_set && ctx.last_ime_enabled == enabled && ctx.last_ime_rect == rect do return
	ctx.last_ime_set     = true
	ctx.last_ime_enabled = enabled
	ctx.last_ime_rect    = rect
	src.set_text_input_area(src.instance, rect.x, rect.y, rect.w, rect.h, enabled)
}

// bf_ui_context_wants_keyboard is true when a text-entry widget holds keyboard
// focus. Buttons keep focus too, but capturing the keyboard for those would
// steal WASD from the game after a click.
bf_ui_context_wants_keyboard :: proc(ctx: ^BF_UI_Context) -> bool {
	if ctx == nil || ctx.gui == nil do return false
	if ctx.gui.focused == GUI.INVALID_WIDGET_ID do return false
	return bf_ui_is_text_entry(GUI.Widget_Get(ctx.gui, ctx.gui.focused))
}

// bf_ui_context_frame builds the CalcUI frame and submits the draw list to
// BF_GPU at .PreRender, before Render_Extract / Upload / Submit.
//
// An unchanged retained tree skips the frame entirely: BF_GPU keeps drawing
// the last one. Time still advances so wake timers and animations can fire.
bf_ui_context_frame :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil || !ctx.initialized || ctx.gui == nil do return

	now := time.tick_now()
	dt := f32(time.duration_seconds(time.tick_since(ctx.last_tick)))
	ctx.last_tick = now
	if dt < 0 do dt = 0
	if dt > 0.25 do dt = 0.25

	GUI.GUI_Tick(ctx.gui, dt)

	// A clipboard change is not a draw change, so flush it before the idle
	// skip; otherwise a background copy would wait for the next event.
	bf_ui_clipboard_push(ctx)

	if ctx.submitted_once && !GUI.GUI_Needs_Frame(ctx.gui) do return

	GUI.Frame(ctx.gui)
	bf_ui_sync_cursor(ctx)
	bf_ui_sync_text_input_area(ctx)

	ctx.backend.scale = ctx.gui.scale
	bf_ui_backend_submit_composite(&ctx.backend, &ctx.gui.draw, nil)
	bf_ui_sync_popups(ctx)
	ctx.submit_count   = ctx.backend.submit_count
	ctx.submit_ok_last = ctx.backend.submit_ok_last
	ctx.submitted_once = true
	ctx.generation    += 1
}

// bf_ui_context_get_stats returns a snapshot for the editor / diagnostics.
bf_ui_context_get_stats :: proc(ctx: ^BF_UI_Context) -> BF_UI_Stats {
	if ctx == nil || ctx.gui == nil do return {}
	g := ctx.gui

	alive := 0
	for w in g.widgets {
		if w != nil do alive += 1
	}

	return BF_UI_Stats {
		widgets_alive          = alive,
		draw_calls_last        = len(g.draw.commands),
		vertices_last          = len(g.draw.vertices),
		input_events_processed = ctx.input_processed,
		submit_count           = ctx.submit_count,
		submit_ok_last         = ctx.submit_ok_last,
		texture_uploads        = ctx.backend.texture_uploads,
		texture_upload_fails   = ctx.backend.texture_upload_fails,
	}
}

bf_ui_mouse_button :: proc(button: u32) -> GUI.Mouse_Button {
	switch button {
	case 0: return .Left
	case 1: return .Middle
	case 2: return .Right
	case:  return .Left
	}
}

bf_ui_mods :: proc(mods: u32) -> GUI.Mods {
	result: GUI.Mods
	if mods & 1 != 0 do result += {.Shift}
	if mods & 2 != 0 do result += {.Ctrl}
	if mods & 4 != 0 do result += {.Alt}
	return result
}

// bf_ui_key maps SDL scancodes (the values Core.Input_Key uses) to CalcUI's
// key enum; unknown keys map to .None.
bf_ui_key :: proc(scancode: u32) -> GUI.Key {
	if scancode >= 4 && scancode <= 29 {
		return GUI.Key(int(GUI.Key.A) + int(scancode - 4))
	}
	if scancode >= 30 && scancode <= 39 {
		digit := scancode == 39 ? 0 : scancode - 29
		return GUI.Key(int(GUI.Key.Digit0) + int(digit))
	}
	switch scancode {
	case 40: return .Enter
	case 41: return .Escape
	case 42: return .Backspace
	case 43: return .Tab
	case 44: return .Space
	case 73: return .Insert
	case 58: return .F1
	case 59: return .F2
	case 60: return .F3
	case 61: return .F4
	case 62: return .F5
	case 63: return .F6
	case 64: return .F7
	case 65: return .F8
	case 66: return .F9
	case 67: return .F10
	case 68: return .F11
	case 69: return .F12
	case 74: return .Home
	case 75: return .Page_Up
	case 76: return .Delete
	case 77: return .End
	case 78: return .Page_Down
	case 79: return .Right
	case 80: return .Left
	case 81: return .Down
	case 82: return .Up
	}
	return .None
}
