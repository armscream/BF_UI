// Engine/src/Modules/BF_UI/Widgets.odin
//
// "BF_UI.Widgets": the facade ordinary consumers use instead of importing
// CalcUI. It owns the text clones the retained tree keeps and dispatches
// callbacks through one shared trampoline per kind.
package BF_UI

import "core:math"
import "core:mem"
import "core:strings"
import Core "../../Core"
import GUI "CalcUI/src/GUI"
import CUI "CalcUI/src/GUI/Core"

Button_Callback :: struct {
	callback: Core.UI_Widget_Pressed,
	user:     rawptr,
}

Gizmo3D_Callback :: struct {
	changed: Core.UI_Widget_Gizmo3D,
	begin:   Core.UI_Widget_Gizmo3D,
	end:     Core.UI_Widget_Gizmo3D,
	user:    rawptr,
}

BF_UI_Widgets_Block :: struct {
	vtable: Core.UI_Widget_Service,
}

@(private)
GUI_TO_CONTEXT: map[^GUI.GUI]^BF_UI_Context

bf_ui_widgets_new :: proc(allocator: mem.Allocator) -> ^BF_UI_Widgets_Block {
	block := new(BF_UI_Widgets_Block, allocator)
	if block == nil do return nil
	block.vtable = Core.UI_Widget_Service {
		instance        = cast(rawptr)block,
		destroy         = bf_ui_widgets_destroy_vtable,
		root            = bf_ui_widgets_root,
		make_panel      = bf_ui_widgets_make_panel,
		make_label      = bf_ui_widgets_make_label,
		make_button     = bf_ui_widgets_make_button,
		make_check_box  = bf_ui_widgets_make_check_box,
		make_text_box   = bf_ui_widgets_make_text_box,
		make_search_field = bf_ui_widgets_make_search_field,
		make_combo_box  = bf_ui_widgets_make_combo_box,
		make_slider     = bf_ui_widgets_make_slider,
		set_text        = bf_ui_widgets_set_text,
		get_text        = bf_ui_widgets_get_text,
		set_offsets     = bf_ui_widgets_set_offsets,
		set_enabled     = bf_ui_widgets_set_enabled,
		set_visible     = bf_ui_widgets_set_visible,
		get_visible     = bf_ui_widgets_get_visible,
		get_checked     = bf_ui_widgets_get_checked,
		set_checked     = bf_ui_widgets_set_checked,
		get_selected    = bf_ui_widgets_get_selected,
		set_selected    = bf_ui_widgets_set_selected,
		set_combo_items = bf_ui_widgets_set_combo_items,
		get_slider      = bf_ui_widgets_get_slider,
		set_slider      = bf_ui_widgets_set_slider,
		pointer_state   = bf_ui_widgets_pointer_state,
		measure_text    = bf_ui_widgets_measure_text,
		set_theme       = bf_ui_widgets_set_theme,
		make_vbox       = bf_ui_widgets_make_vbox,
		make_hbox       = bf_ui_widgets_make_hbox,
		make_split      = bf_ui_widgets_make_split,
		make_tab_container = bf_ui_widgets_make_tab_container,
		insert          = bf_ui_widgets_insert,
		detach          = bf_ui_widgets_detach,
		dock            = bf_ui_widgets_dock,
		set_weight      = bf_ui_widgets_set_weight,
		set_min_size    = bf_ui_widgets_set_min_size,
		set_manual_size = bf_ui_widgets_set_manual_size,
		set_size_flags  = bf_ui_widgets_set_size_flags,
		get_parent      = bf_ui_widgets_get_parent,
		get_rect        = bf_ui_widgets_get_rect,
		set_tab_active  = bf_ui_widgets_set_tab_active,
		get_tab_active  = bf_ui_widgets_get_tab_active,
		set_tab_closable = bf_ui_widgets_set_tab_closable,
		tab_take_close  = bf_ui_widgets_tab_take_close,
		rect_contains   = bf_ui_widgets_rect_contains,
		float_panel     = bf_ui_widgets_float_panel,
		unfloat         = bf_ui_widgets_unfloat,
		is_floating     = bf_ui_widgets_is_floating,
		float_rect      = bf_ui_widgets_float_rect,
		api_version     = Core.UI_WIDGET_SERVICE_VERSION,
		combo_box_open  = bf_ui_widgets_combo_box_open,
		make_color_rect = bf_ui_widgets_make_color_rect,
		add_shortcut    = bf_ui_widgets_add_shortcut,
		clear_shortcuts = bf_ui_widgets_clear_shortcuts,
		focused_widget  = bf_ui_widgets_focused,
		make_gizmo_3d   = bf_ui_widgets_make_gizmo_3d,
		set_gizmo_3d_state = bf_ui_widgets_set_gizmo_3d_state,
		get_gizmo_3d_state = bf_ui_widgets_get_gizmo_3d_state,
		make_asset_grid = bf_ui_widgets_make_asset_grid,
		asset_grid_clear = bf_ui_widgets_asset_grid_clear,
		asset_grid_add = bf_ui_widgets_asset_grid_add,
		asset_grid_set_selected = bf_ui_widgets_asset_grid_set_selected,
		asset_grid_selected = bf_ui_widgets_asset_grid_selected,
		asset_grid_hit = bf_ui_widgets_asset_grid_hit,
		asset_grid_scroll_to = bf_ui_widgets_asset_grid_scroll_to,
		make_tree = bf_ui_widgets_make_tree,
		tree_clear = bf_ui_widgets_tree_clear,
		tree_add = bf_ui_widgets_tree_add,
		tree_set_expanded = bf_ui_widgets_tree_set_expanded,
		tree_set_selected = bf_ui_widgets_tree_set_selected,
		tree_selected = bf_ui_widgets_tree_selected,
		make_scroll = bf_ui_widgets_make_scroll,
		scroll_offset = bf_ui_widgets_scroll_offset,
		scroll_set_offset = bf_ui_widgets_scroll_set_offset,
		scroll_max = bf_ui_widgets_scroll_max,
		make_split_button = bf_ui_widgets_make_split_button,
		split_button_selected = bf_ui_widgets_split_button_selected,
		split_button_select = bf_ui_widgets_split_button_select,
		split_button_open = bf_ui_widgets_split_button_open,
		set_tooltip = bf_ui_widgets_set_tooltip,
	}
	return block
}

bf_ui_widgets_destroy :: proc(block: ^BF_UI_Widgets_Block, allocator: mem.Allocator) {
	if block == nil do return
	block.vtable = {}
	free(block, allocator)
}

bf_ui_widgets_destroy_vtable :: proc(instance: rawptr) {
	if instance == nil do return
	block := cast(^BF_UI_Widgets_Block)instance
	bf_ui_widgets_destroy(block, context.allocator)
}

// bf_ui_widgets_bind_gui lets the trampolines find the context from the
// `^GUI.GUI` CalcUI passes to a callback.
bf_ui_widgets_bind_gui :: proc(g: ^GUI.GUI, ctx: ^BF_UI_Context) {
	if g == nil || ctx == nil do return
	if GUI_TO_CONTEXT == nil do GUI_TO_CONTEXT = make(map[^GUI.GUI]^BF_UI_Context)
	GUI_TO_CONTEXT[g] = ctx
}

bf_ui_widgets_unbind_gui :: proc(g: ^GUI.GUI) {
	if g == nil || GUI_TO_CONTEXT == nil do return
	delete_key(&GUI_TO_CONTEXT, g)
}

// bf_ui_widgets_ctx resolves the context for a vtable call, or nil when the
// context has no GUI yet.
@(private)
bf_ui_widgets_ctx :: proc(instance, ctx_raw: rawptr) -> ^BF_UI_Context {
	_ = instance
	ctx := cast(^BF_UI_Context)ctx_raw
	if ctx == nil || ctx.gui == nil do return nil
	return ctx
}

bf_ui_widgets_pack :: proc(id: GUI.Widget_ID) -> u64 {
	return u64(id.index) | (u64(id.generation) << 32)
}

bf_ui_widgets_unpack :: proc(value: u64) -> GUI.Widget_ID {
	return GUI.Widget_ID{index = u32(value & 0xFFFF_FFFF), generation = u32(value >> 32)}
}

@(private)
bf_ui_widgets_str :: proc(ptr: [^]u8, length: u32) -> string {
	if ptr == nil || length == 0 do return ""
	return string(ptr[:length])
}

@(private)
bf_ui_widgets_own_name :: proc(ctx: ^BF_UI_Context, ptr: [^]u8, length: u32) -> string {
	text := strings.clone(bf_ui_widgets_str(ptr, length), ctx.allocator)
	append(&ctx.widget_names, text)
	return text
}

@(private)
bf_ui_widgets_own_text :: proc(ctx: ^BF_UI_Context, id: GUI.Widget_ID, text: string) {
	owned := strings.clone(text, ctx.allocator)
	if old, ok := ctx.widget_text[id]; ok do delete(old, ctx.allocator)
	ctx.widget_text[id] = owned
}

// bf_ui_widgets_finish records a `blank`-styled widget so the next theme apply
// can leave its `use_theme` off (the theme's hover/pressed states would paint
// over the blank box), then returns the packed handle.
@(private)
bf_ui_widgets_finish :: proc(ctx: ^BF_UI_Context, id: GUI.Widget_ID, style: ^Core.UI_Widget_Style) -> u64 {
	if style != nil && style.blank do ctx.blank_widgets[id] = {}
	return bf_ui_widgets_pack(id)
}

@(private)
bf_ui_widgets_offsets :: proc(offsets: [4]f32) -> GUI.Offset {
	return GUI.Offset {
		left   = offsets[0],
		top    = offsets[1],
		right  = offsets[2],
		bottom = offsets[3],
	}
}

@(private)
bf_ui_widgets_text_align :: proc(value: u32) -> GUI.Text_Align {
	switch value {
	case 1: return .Center
	case 2: return .Right
	}
	return .Left
}

@(private)
bf_ui_widgets_v_align :: proc(value: u32) -> GUI.V_Align {
	switch value {
	case 1: return .Center
	case 2: return .Bottom
	}
	return .Top
}

@(private)
bf_ui_widgets_max_size :: proc(style: ^Core.UI_Widget_Style) -> GUI.Vec2 {
	if style == nil do return {}
	return GUI.Vec2{style.max_size[0], style.max_size[1]}
}

@(private)
bf_ui_size_flags :: proc(bits: u32) -> GUI.Size_Flags {
	flags: GUI.Size_Flags
	if bits & Core.UI_SIZE_FILL != 0 do flags += {.Fill}
	if bits & Core.UI_SIZE_EXPAND != 0 do flags += {.Expand}
	if bits & Core.UI_SIZE_SHRINK_CENTER != 0 do flags += {.Shrink_Center}
	return flags
}

// bf_ui_widgets_base builds the shared Base_Opts for every widget the facade
// creates. Fill anchors use offsets as signed insets; has_anchors switches to
// explicit anchors so callers can place fixed-size widgets without a box layout.
@(private)
bf_ui_widgets_base :: proc(
	ctx: ^BF_UI_Context,
	style: ^Core.UI_Widget_Style,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
) -> GUI.Base_Opts {
	base := GUI.Base_Opts {
		name      = bf_ui_widgets_own_name(ctx, name, name_len),
		preset    = .Fill,
		offsets   = bf_ui_widgets_offsets(offsets),
		max_size  = bf_ui_widgets_max_size(style),
		style     = bf_ui_widgets_style(style),
		use_theme = true,
	}
	if style != nil {
		base.draggable = style.draggable
		base.min_size = GUI.Vec2{style.min_size[0], style.min_size[1]}
		base.weight = style.weight
		base.size_flags_h = bf_ui_size_flags(style.size_flags_h)
		base.size_flags_v = bf_ui_size_flags(style.size_flags_v)
		base.z_index = int(style.z_index)
		base.variation = style.variation
		if style.blank do base.use_theme = false
		if style.clip do base.clip_contents = .On
	}
	if style != nil && style.has_anchors {
		base.preset = .Custom
		base.anchors = GUI.Anchor {
			left   = style.anchors[0],
			top    = style.anchors[1],
			right  = style.anchors[2],
			bottom = style.anchors[3],
		}

		// An axis pinned on both edges is an exact rect: cap it so content
		// cannot widen the widget into its neighbour. A spanning axis fills.
		if card(base.size_flags_h) == 0 && style.anchors[2] > style.anchors[0] {
			base.size_flags_h = GUI.Size_Flags{.Fill}
		}
		if card(base.size_flags_v) == 0 && style.anchors[3] > style.anchors[1] {
			base.size_flags_v = GUI.Size_Flags{.Fill}
		}
		if base.max_size.x <= 0 && style.anchors[0] == style.anchors[2] {
			if width := offsets[2] - offsets[0]; width > 0 {
				base.max_size.x = width
			}
		}
		if base.max_size.y <= 0 && style.anchors[1] == style.anchors[3] {
			if height := offsets[3] - offsets[1]; height > 0 {
				base.max_size.y = height
			}
		}
	}
	return base
}

@(private)
bf_ui_widgets_style :: proc(style: ^Core.UI_Widget_Style) -> GUI.Style {
	result: GUI.Style
	if style == nil do return result

	if style.has_box {
		b := style.border
		result.box = GUI.StyleBox {
			bg_color       = GUI.RGBA(style.bg[0], style.bg[1], style.bg[2], style.bg[3]),
			border_color   = {
				GUI.RGBA(b[0], b[1], b[2], b[3]),
				GUI.RGBA(b[0], b[1], b[2], b[3]),
				GUI.RGBA(b[0], b[1], b[2], b[3]),
				GUI.RGBA(b[0], b[1], b[2], b[3]),
			},
			border_width   = {style.border_width, style.border_width, style.border_width, style.border_width},
			corner_radius  = {style.corner_radius, style.corner_radius, style.corner_radius, style.corner_radius},
			content_margin = {style.content_margin, style.content_margin, style.content_margin, style.content_margin},
			shadow_color   = GUI.RGBA(style.shadow_colour[0], style.shadow_colour[1], style.shadow_colour[2], style.shadow_colour[3]),
			shadow_size    = style.shadow_size,
			shadow_spread  = style.shadow_spread,
			shadow_offset  = {style.shadow_offset[0], style.shadow_offset[1]},
			backdrop_blur  = style.backdrop_blur,
		}
		// An explicit box owns every box field, so a theme's border, shadow or
		// backdrop blur cannot leak into a widget that asked for its own box.
		result.set += bit_set[GUI.Style_Field] {
			.BG,
			.Border,
			.Border_Width,
			.Padding,
			.Corner_Radius,
			.Shadow,
			.Shadow_Spread,
			.Shadow_Inset,
			.Backdrop_Blur,
			.Optics_Refraction,
			.Optics_Dispersion,
			.Optics_Fresnel,
			.Optics_Saturation,
		}
	}

	t := style.text
	if t.colour[3] > 0 || t.size > 0 || t.align != 0 || t.valign != 0 || t.clip || t.overrun != 0 {
		overrun := GUI.Text_Overrun.None
		if t.overrun == 1 do overrun = .Ellipsis
		result.text = GUI.Text_Style {
			colour = GUI.RGBA(t.colour[0], t.colour[1], t.colour[2], t.colour[3]),
			size   = t.size,
			align  = bf_ui_widgets_text_align(t.align),
			valign = bf_ui_widgets_v_align(t.valign),
			overrun = overrun,
			clip    = t.clip,
		}
		// A set mask makes style_fields_of prefer explicit values, so .Text has
		// to be spelled out or size/align would fall back to the theme; size 0
		// keeps the theme's size (Font_Resolve defaults).
		result.set += bit_set[GUI.Style_Field]{.Text}
	}

	// Forcing only the padding leaves every other box field to the theme.
	if style.no_margin {
		result.set += bit_set[GUI.Style_Field]{.Padding}
		result.box.content_margin = 0
	}
	if style.has_margin {
		m := style.margin
		result.set += bit_set[GUI.Style_Field]{.Padding}
		result.box.content_margin = {m[0], m[1], m[2], m[3]}
	}
	if style.square {
		result.set += bit_set[GUI.Style_Field]{.Corner_Radius}
		result.box.corner_radius = 0
	}
	if style.blank {
		// An explicit empty box. Without the mask, style_fields_of() would
		// infer nothing from the zeros and the class/theme style would show.
		result.box = GUI.StyleBox{}
		result.set += bit_set[GUI.Style_Field] {
			.BG,
			.Border,
			.Border_Width,
			.Padding,
			.Corner_Radius,
			.Shadow,
			.Shadow_Spread,
			.Shadow_Inset,
			.Backdrop_Blur,
			.Optics_Refraction,
			.Optics_Dispersion,
			.Optics_Fresnel,
			.Optics_Saturation,
		}
	}
	return result
}

// bf_ui_widget_button_trampoline forwards a button press to the C callback the
// facade stored for the widget.
@(private)
bf_ui_widget_button_trampoline :: proc(g: ^GUI.GUI, id: GUI.Widget_ID) {
	if GUI_TO_CONTEXT == nil do return
	ctx, ok := GUI_TO_CONTEXT[g]
	if !ok || ctx == nil do return
	binding, found := ctx.button_callbacks[id]
	if !found || binding.callback == nil do return
	binding.callback(binding.user, bf_ui_widgets_pack(id))
}

// bf_ui_widget_submitted_trampoline forwards the search field's Enter to the
// callback table the buttons use; the submitted text is ignored.
@(private)
bf_ui_widget_submitted_trampoline :: proc(g: ^GUI.GUI, id: GUI.Widget_ID, text: string) {
	_ = text
	bf_ui_widget_button_trampoline(g, id)
}

bf_ui_widgets_root :: proc(instance, ctx_raw: rawptr) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	return bf_ui_widgets_pack(ctx.gui.root)
}

bf_ui_widgets_make_panel :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	id := GUI.Make_Panel(g, bf_ui_widgets_unpack(parent), GUI.Panel_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_label :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	text: [^]u8, text_len: u32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	text_str := bf_ui_widgets_str(text, text_len)
	id := GUI.Make_Label(g, bf_ui_widgets_unpack(parent), GUI.Label_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		text = text_str,
	})
	bf_ui_widgets_own_text(ctx, id, text_str)
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_button :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	text: [^]u8, text_len: u32,
	style: ^Core.UI_Widget_Style,
	on_pressed: Core.UI_Widget_Pressed,
	user: rawptr,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	text_str := bf_ui_widgets_str(text, text_len)
	handler: proc(g: ^GUI.GUI, id: GUI.Widget_ID) = nil
	if on_pressed != nil do handler = bf_ui_widget_button_trampoline
	base := bf_ui_widgets_base(ctx, style, name, name_len, offsets)
	id := GUI.Make_Button(g, bf_ui_widgets_unpack(parent), GUI.Button_Opts {
		Base_Opts  = base,
		text       = text_str,
		on_pressed = handler,
	})
	bf_ui_widgets_own_text(ctx, id, text_str)
	if on_pressed != nil {
		ctx.button_callbacks[id] = Button_Callback{callback = on_pressed, user = user}
	}
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_check_box :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	text: [^]u8, text_len: u32,
	style: ^Core.UI_Widget_Style,
	on: bool,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	text_str := bf_ui_widgets_str(text, text_len)
	id := GUI.Make_Check_Box(g, bf_ui_widgets_unpack(parent), GUI.Check_Box_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		text = text_str,
		on   = on,
	})
	bf_ui_widgets_own_text(ctx, id, text_str)
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_text_box :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	text: [^]u8, text_len: u32,
	style: ^Core.UI_Widget_Style,
	max_length: i32,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	id := GUI.Make_Text_Box(g, bf_ui_widgets_unpack(parent), GUI.Text_Box_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		text        = bf_ui_widgets_str(text, text_len),
		rules       = GUI.Text_Rules{max_length = max(int(max_length), 0)},
		shown_chars = -1,
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_search_field :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	text: [^]u8, text_len: u32,
	placeholder: [^]u8, placeholder_len: u32,
	style: ^Core.UI_Widget_Style,
	max_width: f32,
	on_submitted: Core.UI_Widget_Pressed,
	user: rawptr,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	handler: proc(g: ^GUI.GUI, id: GUI.Widget_ID, text: string) = nil
	if on_submitted != nil do handler = bf_ui_widget_submitted_trampoline
	id := GUI.Make_Search_Field(g, bf_ui_widgets_unpack(parent), GUI.Search_Field_Opts {
		Base_Opts    = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		text         = bf_ui_widgets_str(text, text_len),
		placeholder  = bf_ui_widgets_str(placeholder, placeholder_len),
		max_width    = max_width,
		on_submitted = handler,
	})
	if on_submitted != nil {
		ctx.button_callbacks[id] = Button_Callback{callback = on_submitted, user = user}
	}
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_set_text :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	text: [^]u8, text_len: u32,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	g := ctx.gui
	id := bf_ui_widgets_unpack(widget)
	if id == GUI.INVALID_WIDGET_ID do return

	text_str := bf_ui_widgets_str(text, text_len)
	w := GUI.Widget_Get(g, id)
	if w == nil do return

	#partial switch d in w.data {
	case GUI.Text_Box_Data, GUI.Search_Field_Data:
		// The box clones its text; no facade ownership needed.
		GUI.Widget_Set_Text(g, id, text_str)
	case:
		owned := strings.clone(text_str, ctx.allocator)
		GUI.Widget_Set_Text(g, id, owned)
		if old, ok := ctx.widget_text[id]; ok do delete(old, ctx.allocator)
		ctx.widget_text[id] = owned
	}
}

// bf_ui_widgets_set_tooltip keeps an owned copy of the text because CalcUI
// borrows the tooltip string. Passing an empty string clears the tooltip.
bf_ui_widgets_set_tooltip :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	text: [^]u8,
	text_len: u32,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	g := ctx.gui
	id := bf_ui_widgets_unpack(widget)
	if id == GUI.INVALID_WIDGET_ID do return
	if GUI.Widget_Get(g, id) == nil do return

	text_str := bf_ui_widgets_str(text, text_len)
	if len(text_str) == 0 {
		if old, ok := ctx.widget_tooltips[id]; ok {
			delete(old, ctx.allocator)
			delete_key(&ctx.widget_tooltips, id)
		}
		GUI.Widget_Set_Tooltip(g, id, "")
		return
	}

	owned := strings.clone(text_str, ctx.allocator)
	if old, ok := ctx.widget_tooltips[id]; ok do delete(old, ctx.allocator)
	ctx.widget_tooltips[id] = owned
	GUI.Widget_Set_Tooltip(g, id, owned)
}

bf_ui_widgets_get_text :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	out: [^]u8,
	capacity: u32,
) -> u32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	id := bf_ui_widgets_unpack(widget)
	w := GUI.Widget_Get(g, id)
	if w == nil do return 0

	text := ""
	#partial switch d in w.data {
	case GUI.Text_Box_Data:
		text = d.text
	case GUI.Search_Field_Data:
		text = d.text
	case GUI.Label_Data:
		text = d.text
	case GUI.Button_Data:
		text = d.text
	case GUI.Check_Box_Data:
		text = d.text
	}

	length := u32(len(text))
	if out != nil && capacity > 0 && length > 0 {
		n := min(length, capacity)
		copy(out[:n], raw_data(text)[:n])
	}
	return length
}

bf_ui_widgets_set_offsets :: proc(instance, ctx_raw: rawptr, widget: u64, offsets: [4]f32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	id := bf_ui_widgets_unpack(widget)
	w := GUI.Widget_Get(ctx.gui, id)
	old := GUI.Offset{}
	if w != nil do old = w.offsets
	GUI.Widget_Set_Offsets(ctx.gui, id, bf_ui_widgets_offsets(offsets))
	if w == nil do return

	// bf_ui_widgets_base caps a pinned axis to the span the widget was created
	// with so content cannot widen it; the cap has to follow the offsets.
	new_max := w.custom_max_size
	if w.anchors.left == w.anchors.right {
		if span := old.right - old.left; span > 0 && w.custom_max_size.x == span {
			new_max.x = max(offsets[2] - offsets[0], 0)
		}
	}
	if w.anchors.top == w.anchors.bottom {
		if span := old.bottom - old.top; span > 0 && w.custom_max_size.y == span {
			new_max.y = max(offsets[3] - offsets[1], 0)
		}
	}
	if new_max != w.custom_max_size {
		GUI.Widget_Set_Max_Size(ctx.gui, id, new_max)
	}
}

bf_ui_widgets_set_enabled :: proc(instance, ctx_raw: rawptr, widget: u64, enabled: bool) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Set_Enabled(ctx.gui, bf_ui_widgets_unpack(widget), enabled)
}

bf_ui_widgets_set_visible :: proc(instance, ctx_raw: rawptr, widget: u64, visible: bool) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Set_Visible(ctx.gui, bf_ui_widgets_unpack(widget), visible)
}

bf_ui_widgets_get_visible :: proc(instance, ctx_raw: rawptr, widget: u64) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	w := GUI.Widget_Get(ctx.gui, bf_ui_widgets_unpack(widget))
	if w == nil do return false
	return GUI.Widget_State_Flag.Visible in w.state
}

bf_ui_widgets_make_vbox :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	id := GUI.Make_VBox(ctx.gui, bf_ui_widgets_unpack(parent), GUI.Box_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, {0, 0, 0, 0}),
	})
	if style != nil && style.has_separation {
		GUI.Widget_Set_Separation(ctx.gui, id, style.separation)
	}
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_hbox :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	id := GUI.Make_HBox(ctx.gui, bf_ui_widgets_unpack(parent), GUI.Box_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, {0, 0, 0, 0}),
	})
	if style != nil && style.has_separation {
		GUI.Widget_Set_Separation(ctx.gui, id, style.separation)
	}
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_split :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	vertical: bool,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	id := GUI.Make_Split(ctx.gui, bf_ui_widgets_unpack(parent), GUI.Split_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, {0, 0, 0, 0}),
		direction = vertical ? .Vertical : .Horizontal,
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_tab_container :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	id := GUI.Make_Tab_Container(ctx.gui, bf_ui_widgets_unpack(parent), GUI.Tab_Container_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, {0, 0, 0, 0}),
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_insert :: proc(instance, ctx_raw: rawptr, parent: u64, child: u64, index: i32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Insert_At(
		ctx.gui,
		bf_ui_widgets_unpack(parent),
		bf_ui_widgets_unpack(child),
		int(index),
	)
}

bf_ui_widgets_detach :: proc(instance, ctx_raw: rawptr, child: u64) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Detach(ctx.gui, bf_ui_widgets_unpack(child))
}

bf_ui_widgets_dock :: proc(instance, ctx_raw: rawptr, panel, container: u64, zone: u32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Dock(
		ctx.gui,
		bf_ui_widgets_unpack(panel),
		bf_ui_widgets_unpack(container),
		GUI.Dock_Zone(zone),
	)
}

bf_ui_widgets_set_weight :: proc(instance, ctx_raw: rawptr, widget: u64, weight: f32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Set_Weight(ctx.gui, bf_ui_widgets_unpack(widget), weight)
}

bf_ui_widgets_set_min_size :: proc(instance, ctx_raw: rawptr, widget: u64, w, h: f32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Set_Min_Size(ctx.gui, bf_ui_widgets_unpack(widget), {w, h})
}

bf_ui_widgets_set_manual_size :: proc(instance, ctx_raw: rawptr, widget: u64, w, h: f32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Set_Manual_Size(ctx.gui, bf_ui_widgets_unpack(widget), {w, h})
}

bf_ui_widgets_set_size_flags :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	horizontal, vertical: u32,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Widget_Set_Size_Flags(
		ctx.gui,
		bf_ui_widgets_unpack(widget),
		bf_ui_size_flags(horizontal),
		bf_ui_size_flags(vertical),
	)
}

bf_ui_widgets_get_parent :: proc(instance, ctx_raw: rawptr, widget: u64) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	w := GUI.Widget_Get(ctx.gui, bf_ui_widgets_unpack(widget))
	if w == nil do return 0
	return bf_ui_widgets_pack(w.parent)
}

bf_ui_widgets_rect_contains :: proc(instance: rawptr, rect: [^]f32, x, y: f32) -> bool {
	_ = instance
	if rect == nil do return false
	return CUI.rect_contains(GUI.Rect{x = rect[0], y = rect[1], w = rect[2], h = rect[3]}, x, y)
}

bf_ui_widgets_get_rect :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	out: [^]f32,
) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || out == nil do return false
	w := GUI.Widget_Get(ctx.gui, bf_ui_widgets_unpack(widget))
	if w == nil do return false
	out[0] = w.rect.x
	out[1] = w.rect.y
	out[2] = w.rect.w
	out[3] = w.rect.h
	return true
}

bf_ui_widgets_set_tab_active :: proc(instance, ctx_raw: rawptr, container: u64, index: i32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	host := GUI.Widget_Get(ctx.gui, bf_ui_widgets_unpack(container))
	if host == nil do return
	GUI.set_tab_active(ctx.gui, host, int(index))
}

bf_ui_widgets_get_tab_active :: proc(instance, ctx_raw: rawptr, container: u64) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	host := GUI.Widget_Get(ctx.gui, bf_ui_widgets_unpack(container))
	if host == nil do return -1
	return i32(GUI.tabs_active(host))
}

bf_ui_widgets_set_tab_closable :: proc(instance, ctx_raw: rawptr, widget: u64, closable: bool) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.tab_set_closable(ctx.gui, bf_ui_widgets_unpack(widget), closable)
}

bf_ui_widgets_tab_take_close :: proc(instance, ctx_raw: rawptr, container: u64) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	return i32(GUI.tab_container_take_close(ctx.gui, bf_ui_widgets_unpack(container)))
}

bf_ui_widgets_float_panel :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	x, y, w, h: f32,
) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	// A float may sit outside the main window: it is a window of its own.
	index := GUI.Make_Float_Panel(
		ctx.gui,
		bf_ui_widgets_unpack(widget),
		GUI.Vec2{x, y},
		GUI.Vec2{w, h},
	)
	return index != GUI.FLOAT_NONE
}

bf_ui_widgets_unfloat :: proc(instance, ctx_raw: rawptr, widget: u64) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	index := GUI.float_of(ctx.gui, bf_ui_widgets_unpack(widget))
	if index == GUI.FLOAT_NONE do return false
	GUI.unfloat_panel(ctx.gui, index)
	return true
}

bf_ui_widgets_is_floating :: proc(instance, ctx_raw: rawptr, widget: u64) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	return GUI.float_of(ctx.gui, bf_ui_widgets_unpack(widget)) != GUI.FLOAT_NONE
}

bf_ui_widgets_float_rect :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	out: [^]f32,
) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || out == nil do return false
	index := GUI.float_of(ctx.gui, bf_ui_widgets_unpack(widget))
	if index == GUI.FLOAT_NONE || index >= len(ctx.gui.floats) do return false
	f := ctx.gui.floats[index]
	out[0] = f.pos.x
	out[1] = f.pos.y
	out[2] = f.size.x
	out[3] = f.size.y
	return true
}

bf_ui_widgets_get_checked :: proc(instance, ctx_raw: rawptr, widget: u64) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	w := GUI.Widget_Get(ctx.gui, bf_ui_widgets_unpack(widget))
	if w == nil do return false
	#partial switch d in w.data {
	case GUI.Check_Box_Data:
		return d.on
	}
	return false
}

bf_ui_widgets_set_checked :: proc(instance, ctx_raw: rawptr, widget: u64, on: bool) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.check_box_set(ctx.gui, bf_ui_widgets_unpack(widget), on)
}

bf_ui_widgets_make_combo_box :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
	items: [^]Core.UI_Widget_String, item_count: u32,
	selected: i32,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui

	// CalcUI keeps the item slices, so the context owns the clones.
	count := int(item_count)
	owned := make([]string, count, ctx.allocator)
	for i in 0 ..< count {
		owned[i] = strings.clone(bf_ui_widgets_str(items[i].ptr, items[i].len), ctx.allocator)
	}

	id := GUI.Make_Combo_Box(g, bf_ui_widgets_unpack(parent), GUI.Combo_Box_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		items     = owned,
	})

	if prev, ok := ctx.widget_items[id]; ok {
		for text in prev do delete(text, ctx.allocator)
		delete(prev, ctx.allocator)
	}
	ctx.widget_items[id] = owned

	if selected >= 0 do GUI.combo_box_select(g, id, int(selected))
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_split_button :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	text: [^]u8, text_len: u32,
	style: ^Core.UI_Widget_Style,
	items: [^]Core.UI_Widget_String, item_count: u32,
	disabled_mask: u32,
	selected: i32,
	on_pressed: Core.UI_Widget_Pressed,
	user: rawptr,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	// CalcUI keeps the label and the item slices, so the context owns clones.
	label := strings.clone(bf_ui_widgets_str(text, text_len), ctx.allocator)

	count := int(item_count)
	owned := make([]string, count, ctx.allocator)
	disabled := make([]bool, count, ctx.allocator)
	for i in 0 ..< count {
		owned[i] = strings.clone(bf_ui_widgets_str(items[i].ptr, items[i].len), ctx.allocator)
		disabled[i] = (disabled_mask & (1 << uint(i))) != 0
	}

	handler: proc(g: ^GUI.GUI, id: GUI.Widget_ID) = nil
	if on_pressed != nil do handler = bf_ui_widget_button_trampoline
	id := GUI.Make_Split_Button(g, bf_ui_widgets_unpack(parent), GUI.Split_Button_Opts {
		Base_Opts  = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		text       = label,
		items      = owned,
		disabled   = disabled,
		selected   = int(selected),
		on_pressed = handler,
	})

	if old, ok := ctx.widget_text[id]; ok do delete(old, ctx.allocator)
	ctx.widget_text[id] = label
	if prev, ok := ctx.widget_items[id]; ok {
		for text in prev do delete(text, ctx.allocator)
		delete(prev, ctx.allocator)
	}
	ctx.widget_items[id] = owned

	if on_pressed != nil {
		ctx.button_callbacks[id] = Button_Callback{callback = on_pressed, user = user}
	}
	if selected >= 0 do GUI.split_button_select(g, id, int(selected))
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_split_button_selected :: proc(instance, ctx_raw: rawptr, widget: u64) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	return i32(GUI.split_button_selected(ctx.gui, bf_ui_widgets_unpack(widget)))
}

bf_ui_widgets_split_button_select :: proc(
	instance, ctx_raw: rawptr, widget: u64, index: i32,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || index < 0 do return
	GUI.split_button_select(ctx.gui, bf_ui_widgets_unpack(widget), int(index))
}

bf_ui_widgets_split_button_open :: proc(instance, ctx_raw: rawptr, widget: u64) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	return GUI.split_button_is_open(ctx.gui, bf_ui_widgets_unpack(widget))
}

bf_ui_widgets_get_selected :: proc(instance, ctx_raw: rawptr, widget: u64) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	return i32(GUI.combo_box_selected(ctx.gui, bf_ui_widgets_unpack(widget)))
}

bf_ui_widgets_set_selected :: proc(instance, ctx_raw: rawptr, widget: u64, index: i32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || index < 0 do return
	GUI.combo_box_select(ctx.gui, bf_ui_widgets_unpack(widget), int(index))
}

// bf_ui_widgets_set_combo_items replaces a combo box's items. CalcUI borrows
// the strings, so the context owns the clones and frees the previous set.
bf_ui_widgets_set_combo_items :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	items: [^]Core.UI_Widget_String,
	item_count: u32,
) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || widget == 0 do return false
	id := bf_ui_widgets_unpack(widget)

	if prev, ok := ctx.widget_items[id]; ok {
		for text in prev do delete(text, ctx.allocator)
		delete(prev, ctx.allocator)
		delete_key(&ctx.widget_items, id)
	}

	count := int(item_count)
	owned := make([]string, count, ctx.allocator)
	for i in 0 ..< count {
		owned[i] = strings.clone(bf_ui_widgets_str(items[i].ptr, items[i].len), ctx.allocator)
	}
	ctx.widget_items[id] = owned
	GUI.combo_box_set_items(ctx.gui, id, owned)
	return true
}

bf_ui_widgets_combo_box_open :: proc(instance, ctx_raw: rawptr, widget: u64) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	return GUI.combo_box_is_open(ctx.gui, bf_ui_widgets_unpack(widget))
}

bf_ui_widgets_make_color_rect :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
	colour: [4]f32,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	id := GUI.Make_Color_Rect(g, bf_ui_widgets_unpack(parent), GUI.Color_Rect_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		colour    = GUI.RGBA(colour[0], colour[1], colour[2], colour[3]),
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_make_slider :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
	opts: ^Core.UI_Slider_Opts,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui

	range_opts: GUI.Slider_Opts
	if opts != nil {
		range_opts.value = opts.value
		range_opts.min   = opts.min
		range_opts.max   = opts.max
		range_opts.step  = opts.step
	}
	range_opts.Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets)

	id := GUI.Make_H_Slider(g, bf_ui_widgets_unpack(parent), range_opts)
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_get_slider :: proc(instance, ctx_raw: rawptr, widget: u64) -> f32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	return GUI.slider_value(ctx.gui, bf_ui_widgets_unpack(widget))
}

bf_ui_widgets_set_slider :: proc(instance, ctx_raw: rawptr, widget: u64, value: f32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.slider_set_value(ctx.gui, bf_ui_widgets_unpack(widget), value)
}

bf_ui_widgets_pointer_state :: proc(instance, ctx_raw: rawptr) -> Core.UI_Pointer_State {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return {}
	g := ctx.gui

	mods: u32
	if .Shift in g.mods do mods |= Core.UI_MOD_SHIFT
	if .Ctrl  in g.mods do mods |= Core.UI_MOD_CTRL
	if .Alt   in g.mods do mods |= Core.UI_MOD_ALT

	state := Core.UI_Pointer_State {
		x         = g.pointer.x,
		y         = g.pointer.y,
		width     = g.viewport.w,
		height    = g.viewport.h,
		known     = g.pointer_known,
		// CalcUI's lmb_down tracks any button; read the left button bit so the
		// pointer's `down` means left-held (SDL button 0).
		down      = (ctx.mouse_down_mask & (u32(1) << 0)) != 0,
		pressed   = g.lmb_pressed,
		released  = g.lmb_released,
		right_down     = (ctx.mouse_down_mask & (u32(1) << 2)) != 0,
		right_pressed  = ctx.right_pressed,
		right_released = ctx.right_released,
		mods           = mods,
		wheel          = ctx.wheel,
	}
	if w := GUI.Widget_Get(g, g.root); w != nil {
		state.width  = w.rect.w
		state.height = w.rect.h
	}
	return state
}

bf_ui_widgets_measure_text :: proc(
	instance, ctx_raw: rawptr,
	text: [^]u8, text_len: u32,
	size: f32,
) -> f32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	font_size := size
	if !(font_size > 0) {
		font_size = ctx.gui.theme.size
		if !(font_size > 0) do font_size = ctx.gui.default_font_size
	}
	return GUI.Measure_Text(
		ctx.gui,
		GUI.Text_Style{size = font_size},
		bf_ui_widgets_str(text, text_len),
	).x
}

bf_ui_widgets_set_theme :: proc(instance, ctx_raw: rawptr, name: [^]u8, name_len: u32) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return false
	ok := bf_ui_theme_apply(ctx.gui, bf_ui_widgets_str(name, name_len))
	if !ok do return false
	// The theme apply turns `use_theme` on for the whole tree; a widget made
	// blank asked for none of it.
	for id, _ in ctx.blank_widgets {
		if GUI.Widget_Get(ctx.gui, id) != nil do GUI.Widget_Set_Use_Theme(ctx.gui, id, false)
	}
	return true
}

// bf_ui_widgets_add_shortcut registers a shortcut checked in the UI input
// stage. Callbacks fire for key-down edges while no text widget has focus.
bf_ui_widgets_add_shortcut :: proc(
	instance, ctx_raw: rawptr,
	key: u32,
	mods: u32,
	on_pressed: Core.UI_Widget_Pressed,
	user: rawptr,
) -> bool {
	_ = instance
	ctx := cast(^BF_UI_Context)ctx_raw
	if ctx == nil || !ctx.initialized || on_pressed == nil do return false
	append(&ctx.shortcuts, BF_UI_Shortcut {
		key      = key,
		mods     = mods,
		callback = on_pressed,
		user     = user,
	})
	return true
}

// bf_ui_widgets_clear_shortcuts drops every registered shortcut so the editor
// can re-register the current hotkeys after a settings change.
bf_ui_widgets_clear_shortcuts :: proc(instance, ctx_raw: rawptr) {
	_ = instance
	ctx := cast(^BF_UI_Context)ctx_raw
	if ctx == nil || !ctx.initialized do return
	clear(&ctx.shortcuts)
}

bf_ui_widgets_focused :: proc(instance, ctx_raw: rawptr) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	if ctx.gui.focused == GUI.INVALID_WIDGET_ID do return 0
	return bf_ui_widgets_pack(ctx.gui.focused)
}

@(private)
bf_ui_gizmo3d_transform :: proc(state: ^Core.UI_Gizmo3D_State) -> GUI.Gizmo3D_Transform {
	return GUI.Gizmo3D_Transform{
		position = GUI.Vec3{state.position[0], state.position[1], state.position[2]},
		rotation = state.rotation,
		scale    = GUI.Vec3{state.scale[0], state.scale[1], state.scale[2]},
	}
}

@(private)
bf_ui_gizmo3d_state_from :: proc(d: ^GUI.Gizmo3D_Data) -> Core.UI_Gizmo3D_State {
	return Core.UI_Gizmo3D_State{
		position        = {d.transform.position.x, d.transform.position.y, d.transform.position.z},
		rotation        = d.transform.rotation,
		scale           = {d.transform.scale.x, d.transform.scale.y, d.transform.scale.z},
		mode            = Core.UI_Gizmo3D_Mode(d.mode),
		space           = Core.UI_Gizmo3D_Space(d.space),
		view_projection = d.view_projection,
		camera_position = {d.camera_position.x, d.camera_position.y, d.camera_position.z},
		snap_translate  = d.snap_translate,
		snap_rotate_deg = d.snap_rotate * 180 / f32(math.PI),
		snap_scale      = d.snap_scale,
	}
}

@(private)
Gizmo3D_Event :: enum {
	Changed,
	Begin,
	End,
}

@(private)
bf_ui_widget_gizmo3d_fire :: proc(g: ^GUI.GUI, id: GUI.Widget_ID, event: Gizmo3D_Event) {
	if GUI_TO_CONTEXT == nil do return
	ctx, ok := GUI_TO_CONTEXT[g]
	if !ok || ctx == nil do return
	binding, found := ctx.gizmo3d_callbacks[id]
	if !found do return
	callback := binding.changed
	switch event {
	case .Changed: callback = binding.changed
	case .Begin:   callback = binding.begin
	case .End:     callback = binding.end
	}
	if callback != nil do callback(binding.user, bf_ui_widgets_pack(id))
}

@(private)
bf_ui_widget_gizmo3d_changed_trampoline :: proc(
	g: ^GUI.GUI,
	id: GUI.Widget_ID,
	transform: GUI.Gizmo3D_Transform,
) {
	_ = transform
	bf_ui_widget_gizmo3d_fire(g, id, .Changed)
}

@(private)
bf_ui_widget_gizmo3d_begin_trampoline :: proc(
	g: ^GUI.GUI,
	id: GUI.Widget_ID,
	handle: GUI.Gizmo3D_Handle,
) {
	_ = handle
	bf_ui_widget_gizmo3d_fire(g, id, .Begin)
}

@(private)
bf_ui_widget_gizmo3d_end_trampoline :: proc(
	g: ^GUI.GUI,
	id: GUI.Widget_ID,
	handle: GUI.Gizmo3D_Handle,
) {
	_ = handle
	bf_ui_widget_gizmo3d_fire(g, id, .End)
}

bf_ui_widgets_make_gizmo_3d :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
	state: ^Core.UI_Gizmo3D_State,
	on_changed: Core.UI_Widget_Gizmo3D,
	on_begin: Core.UI_Widget_Gizmo3D,
	on_end: Core.UI_Widget_Gizmo3D,
	user: rawptr,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || state == nil do return 0
	g := ctx.gui

	changed: proc(g: ^GUI.GUI, id: GUI.Widget_ID, transform: GUI.Gizmo3D_Transform) = nil
	begin: proc(g: ^GUI.GUI, id: GUI.Widget_ID, handle: GUI.Gizmo3D_Handle) = nil
	end: proc(g: ^GUI.GUI, id: GUI.Widget_ID, handle: GUI.Gizmo3D_Handle) = nil
	if on_changed != nil do changed = bf_ui_widget_gizmo3d_changed_trampoline
	if on_begin != nil do begin = bf_ui_widget_gizmo3d_begin_trampoline
	if on_end != nil do end = bf_ui_widget_gizmo3d_end_trampoline

	id := GUI.Make_Gizmo3D(g, bf_ui_widgets_unpack(parent), GUI.Gizmo3D_Opts {
		Base_Opts       = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		transform       = bf_ui_gizmo3d_transform(state),
		mode            = GUI.Gizmo3D_Mode(state.mode),
		space           = GUI.Gizmo3D_Space(state.space),
		view_projection = state.view_projection,
		camera_position = GUI.Vec3{
			state.camera_position[0],
			state.camera_position[1],
			state.camera_position[2],
		},
		snap_translate  = state.snap_translate,
		snap_rotate     = state.snap_rotate_deg * f32(math.PI) / 180,
		snap_scale      = state.snap_scale,
		on_changed      = changed,
		on_begin        = begin,
		on_end          = end,
	})
	if id == GUI.INVALID_WIDGET_ID do return 0
	ctx.gizmo3d_callbacks[id] = Gizmo3D_Callback{
		changed = on_changed,
		begin   = on_begin,
		end     = on_end,
		user    = user,
	}
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_set_gizmo_3d_state :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	state: ^Core.UI_Gizmo3D_State,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || state == nil do return
	g := ctx.gui
	id := bf_ui_widgets_unpack(widget)
	if id == GUI.INVALID_WIDGET_ID do return

	GUI.gizmo3d_apply_transform(g, id, bf_ui_gizmo3d_transform(state))
	GUI.gizmo3d_set_view(
		g, id, state.view_projection,
		GUI.Vec3{state.camera_position[0], state.camera_position[1], state.camera_position[2]},
	)
	GUI.gizmo3d_set_mode(g, id, GUI.Gizmo3D_Mode(state.mode))
	GUI.gizmo3d_set_space(g, id, GUI.Gizmo3D_Space(state.space))
	if d := GUI.gizmo3d_data(g, id); d != nil {
		d.snap_translate = max(state.snap_translate, 0)
		d.snap_rotate    = max(state.snap_rotate_deg * f32(math.PI) / 180, 0)
		d.snap_scale     = max(state.snap_scale, 0)
	}
}

bf_ui_widgets_get_gizmo_3d_state :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	out: ^Core.UI_Gizmo3D_State,
) -> bool {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil || out == nil do return false
	id := bf_ui_widgets_unpack(widget)
	if id == GUI.INVALID_WIDGET_ID do return false
	d := GUI.gizmo3d_data(ctx.gui, id)
	if d == nil do return false
	out^ = bf_ui_gizmo3d_state_from(d)
	return true
}

bf_ui_widgets_make_asset_grid :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	id := GUI.Make_Asset_Grid(g, bf_ui_widgets_unpack(parent), GUI.Asset_Grid_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_asset_grid_clear :: proc(instance, ctx_raw: rawptr, widget: u64) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.asset_grid_clear(ctx.gui, bf_ui_widgets_unpack(widget))
}

bf_ui_widgets_asset_grid_add :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	text: [^]u8, text_len: u32,
	kind: Core.UI_Asset_Kind,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.asset_grid_add(
		ctx.gui,
		bf_ui_widgets_unpack(widget),
		bf_ui_widgets_str(text, text_len),
		GUI.Asset_Kind(kind),
	)
}

bf_ui_widgets_asset_grid_set_selected :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	index: i32,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.asset_grid_set_selected(ctx.gui, bf_ui_widgets_unpack(widget), int(index))
}

bf_ui_widgets_asset_grid_selected :: proc(instance, ctx_raw: rawptr, widget: u64) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	return i32(GUI.asset_grid_selected(ctx.gui, bf_ui_widgets_unpack(widget)))
}

bf_ui_widgets_asset_grid_hit :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	x, y: f32,
) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	return i32(GUI.asset_grid_hit(ctx.gui, bf_ui_widgets_unpack(widget), GUI.Vec2{x, y}))
}

bf_ui_widgets_asset_grid_scroll_to :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	index: i32,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.asset_grid_scroll_to(ctx.gui, bf_ui_widgets_unpack(widget), int(index))
}

bf_ui_widgets_make_tree :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	g := ctx.gui
	id := GUI.Make_Tree(g, bf_ui_widgets_unpack(parent), GUI.Tree_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_tree_clear :: proc(instance, ctx_raw: rawptr, widget: u64) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.tree_clear(ctx.gui, bf_ui_widgets_unpack(widget))
}

bf_ui_widgets_tree_add :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	text: [^]u8, text_len: u32,
	parent: i32,
) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	return i32(GUI.tree_add_item(
		ctx.gui,
		bf_ui_widgets_unpack(widget),
		bf_ui_widgets_str(text, text_len),
		int(parent),
	))
}

bf_ui_widgets_tree_set_expanded :: proc(
	instance, ctx_raw: rawptr,
	widget: u64,
	index: i32,
	expanded: bool,
) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.tree_set_expanded(ctx.gui, bf_ui_widgets_unpack(widget), int(index), expanded)
}

bf_ui_widgets_tree_set_selected :: proc(instance, ctx_raw: rawptr, widget: u64, index: i32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.tree_select_item(ctx.gui, bf_ui_widgets_unpack(widget), int(index))
}

bf_ui_widgets_tree_selected :: proc(instance, ctx_raw: rawptr, widget: u64) -> i32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return -1
	return i32(GUI.tree_selected(ctx.gui, bf_ui_widgets_unpack(widget)))
}

bf_ui_widgets_make_scroll :: proc(
	instance, ctx_raw: rawptr,
	parent: u64,
	name: [^]u8, name_len: u32,
	offsets: [4]f32,
	style: ^Core.UI_Widget_Style,
) -> u64 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	id := GUI.Make_Scroll_Container(ctx.gui, bf_ui_widgets_unpack(parent), GUI.Scroll_Container_Opts {
		Base_Opts = bf_ui_widgets_base(ctx, style, name, name_len, offsets),
		scroll_bar = .Right,
	})
	return bf_ui_widgets_finish(ctx, id, style)
}

bf_ui_widgets_scroll_offset :: proc(instance, ctx_raw: rawptr, widget: u64) -> f32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	return GUI.Scroll_Container_Get_Offset(ctx.gui, bf_ui_widgets_unpack(widget)).y
}

bf_ui_widgets_scroll_set_offset :: proc(instance, ctx_raw: rawptr, widget: u64, y: f32) {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return
	GUI.Scroll_Container_Set_Offset(ctx.gui, bf_ui_widgets_unpack(widget), {0, y})
}

bf_ui_widgets_scroll_max :: proc(instance, ctx_raw: rawptr, widget: u64) -> f32 {
	ctx := bf_ui_widgets_ctx(instance, ctx_raw)
	if ctx == nil do return 0
	id := bf_ui_widgets_unpack(widget)
	content := GUI.Scroll_Container_Content_Size(ctx.gui, id)
	viewport := GUI.Scroll_Container_Viewport_Size(ctx.gui, id)
	return max(content.y - viewport.y, 0)
}
