// Engine/src/Modules/BF_UI/Themes.odin
//
// Theme presets, ported from CalcUI's theming example (05_theming): same
// palette numbers, shapes, states and variations, minus the animated wallpaper.
package BF_UI

import GUI "CalcUI/src/GUI"
import Core "../../Core"

BF_UI_Theme :: enum {
	Dark,
	Light,
	Ocean,
	Liquid_Glass,
	Neumorphism,
	Material_3,
	Fluent,
}

BF_UI_THEME_COUNT :: 7

// BF_UI_THEME_NAMES mirrors Core.UI_THEME_NAMES: the shared ordered list the
// editor's theme menu uses and bf_ui_theme_from_name resolves.
BF_UI_THEME_NAMES := Core.UI_THEME_NAMES

bf_ui_theme_from_name :: proc(name: string) -> (BF_UI_Theme, bool) {
	for theme in BF_UI_Theme {
		if name == BF_UI_THEME_NAMES[int(theme)] do return theme, true
	}
	return .Dark, false
}

// BF_UI_Palette is the palette of the theming demo, field for field.
BF_UI_Palette :: struct {
	window:         GUI.Colour,
	surface:        GUI.Colour,
	field:          GUI.Colour,
	button:         GUI.Colour,
	hover:          GUI.Colour,
	pressed:        GUI.Colour,
	border:         GUI.Colour,
	text:           GUI.Colour,
	dim:            GUI.Colour,
	accent:         GUI.Colour,
	accent2:        GUI.Colour,
	// heading is the colour of a panel title. Zero means the mode uses the
	// accent.
	heading:        GUI.Colour,
	// accent_soft is the fill of a checked box or a selected segment. Zero
	// means the mode uses the accent and white ink.
	accent_soft:    GUI.Colour,
	on_accent:      GUI.Colour,
	popup:          GUI.Colour,
	danger:         GUI.Colour,
	danger_hi:      GUI.Colour,
	success:        GUI.Colour,
	success_hi:     GUI.Colour,
	// How the shape of a mode is made. A mode that is not raised draws a
	// one-colour border on every side.
	panel_radius:   f32,
	control_radius: f32,
	field_radius:   f32,
	border_width:   f32,
	shadow:         GUI.Colour,
	shadow_size:    f32,
	shadow_offset:  GUI.Vec2,
	filled_button:  bool,
	base_light:     bool,
	raised:         bool,
	light_border:   GUI.Colour,
	dark_border:    GUI.Colour,
}

bf_ui_palette :: proc(mode: BF_UI_Theme) -> BF_UI_Palette {
	p := BF_UI_Palette {
		panel_radius   = 10,
		control_radius = 8,
		field_radius   = 6,
		border_width   = 1,
		on_accent      = GUI.RGBA(1, 1, 1, 1),
	}
	switch mode {
	case .Dark:
		p.window = GUI.RGBA(0.025, 0.030, 0.045, 1)
		p.surface = GUI.RGBA(0.050, 0.058, 0.080, 1)
		p.field = GUI.RGBA(0.075, 0.088, 0.115, 1)
		p.button = GUI.RGBA(0.100, 0.118, 0.155, 1)
		p.hover = GUI.RGBA(0.165, 0.195, 0.255, 1)
		p.pressed = GUI.RGBA(0.062, 0.072, 0.095, 1)
		p.border = GUI.RGBA(0.165, 0.195, 0.255, 1)
		p.text = GUI.RGBA(0.88, 0.91, 0.96, 1)
		p.dim = GUI.RGBA(0.52, 0.56, 0.64, 1)
		p.accent = GUI.RGBA(0.30, 0.62, 1.00, 1)
		p.accent2 = GUI.RGBA(0.72, 0.42, 0.98, 1)
		p.popup = GUI.RGBA(0.09, 0.11, 0.15, 1)
		p.danger = GUI.RGBA(0.58, 0.17, 0.20, 1)
		p.danger_hi = GUI.RGBA(0.74, 0.24, 0.28, 1)
		p.success = GUI.RGBA(0.15, 0.50, 0.30, 1)
		p.success_hi = GUI.RGBA(0.22, 0.66, 0.40, 1)
		p.shadow = GUI.RGBA(0, 0, 0, 0.35)
		p.shadow_size = 18
		p.shadow_offset = {0, 6}
	case .Light:
		p.window = GUI.RGBA(0.90, 0.92, 0.96, 1)
		p.surface = GUI.RGBA(0.97, 0.98, 1.00, 1)
		p.field = GUI.RGBA(0.92, 0.94, 0.98, 1)
		p.button = GUI.RGBA(0.86, 0.89, 0.94, 1)
		p.hover = GUI.RGBA(0.78, 0.83, 0.92, 1)
		p.pressed = GUI.RGBA(0.72, 0.78, 0.88, 1)
		p.border = GUI.RGBA(0.74, 0.78, 0.85, 1)
		p.text = GUI.RGBA(0.12, 0.14, 0.18, 1)
		p.dim = GUI.RGBA(0.42, 0.45, 0.52, 1)
		p.accent = GUI.RGBA(0.16, 0.44, 0.86, 1)
		p.accent2 = GUI.RGBA(0.55, 0.25, 0.80, 1)
		p.accent_soft = GUI.RGBA(0.82, 0.88, 0.97, 1)
		p.popup = GUI.RGBA(0.99, 0.99, 1.00, 1)
		p.danger = GUI.RGBA(0.78, 0.22, 0.24, 1)
		p.danger_hi = GUI.RGBA(0.88, 0.30, 0.32, 1)
		p.success = GUI.RGBA(0.16, 0.58, 0.33, 1)
		p.success_hi = GUI.RGBA(0.22, 0.70, 0.42, 1)
		p.shadow = GUI.RGBA(0.10, 0.15, 0.25, 0.18)
		p.shadow_size = 16
		p.shadow_offset = {0, 4}
		p.base_light = true
	case .Ocean:
		p.window = GUI.RGBA(0.04, 0.09, 0.11, 1)
		p.surface = GUI.RGBA(0.07, 0.14, 0.17, 1)
		p.field = GUI.RGBA(0.09, 0.17, 0.21, 1)
		p.button = GUI.RGBA(0.11, 0.21, 0.25, 1)
		p.hover = GUI.RGBA(0.15, 0.29, 0.34, 1)
		p.pressed = GUI.RGBA(0.08, 0.16, 0.20, 1)
		p.border = GUI.RGBA(0.18, 0.35, 0.40, 1)
		p.text = GUI.RGBA(0.82, 0.95, 0.96, 1)
		p.dim = GUI.RGBA(0.45, 0.66, 0.70, 1)
		p.accent = GUI.RGBA(0.12, 0.72, 0.68, 1)
		p.accent2 = GUI.RGBA(0.12, 0.48, 0.85, 1)
		p.popup = GUI.RGBA(0.05, 0.11, 0.13, 1)
		p.danger = GUI.RGBA(0.72, 0.24, 0.26, 1)
		p.danger_hi = GUI.RGBA(0.86, 0.32, 0.34, 1)
		p.success = GUI.RGBA(0.14, 0.56, 0.42, 1)
		p.success_hi = GUI.RGBA(0.22, 0.72, 0.56, 1)
		p.shadow = GUI.RGBA(0, 0, 0, 0.35)
		p.shadow_size = 18
		p.shadow_offset = {0, 6}
	case .Liquid_Glass:
		p.window = GUI.RGBA(0.06, 0.08, 0.16, 1)
		p.surface = GUI.RGBA(1, 1, 1, 0.13)
		p.field = GUI.RGBA(0, 0, 0, 0.16)
		p.button = GUI.RGBA(1, 1, 1, 0.16)
		p.hover = GUI.RGBA(1, 1, 1, 0.26)
		p.pressed = GUI.RGBA(1, 1, 1, 0.09)
		p.border = GUI.RGBA(1, 1, 1, 0.40)
		p.text = GUI.RGBA(1, 1, 1, 0.97)
		p.dim = GUI.RGBA(1, 1, 1, 0.62)
		p.accent = GUI.RGBA(0.62, 0.82, 1.00, 1)
		p.accent2 = GUI.RGBA(0.72, 0.36, 1.00, 1)
		p.heading = GUI.RGBA(1, 1, 1, 0.95)
		p.accent_soft = GUI.RGBA(0.18, 0.36, 0.72, 1)
		p.popup = GUI.RGBA(0.10, 0.12, 0.22, 0.96)
		p.danger = GUI.RGBA(1.00, 0.32, 0.36, 0.72)
		p.danger_hi = GUI.RGBA(1.00, 0.42, 0.46, 0.88)
		p.success = GUI.RGBA(0.20, 0.85, 0.52, 0.72)
		p.success_hi = GUI.RGBA(0.28, 0.95, 0.62, 0.88)
		p.field_radius = 10
		p.panel_radius = 24
		p.control_radius = 13
		p.shadow = GUI.RGBA(0, 0, 0, 0.42)
		p.shadow_size = 26
		p.shadow_offset = {0, 10}
	case .Neumorphism:
		p.window = GUI.RGBA(0.878, 0.898, 0.925, 1)
		p.surface = GUI.RGBA(0.878, 0.898, 0.925, 1)
		p.field = GUI.RGBA(0.878, 0.898, 0.925, 1)
		p.button = GUI.RGBA(0.878, 0.898, 0.925, 1)
		p.hover = GUI.RGBA(0.912, 0.929, 0.949, 1)
		p.pressed = GUI.RGBA(0.835, 0.855, 0.886, 1)
		p.border = GUI.RGBA(0.68, 0.72, 0.79, 1)
		p.light_border = GUI.RGBA(1, 1, 1, 0.95)
		p.dark_border = GUI.RGBA(0.64, 0.69, 0.77, 0.85)
		// Near-black ink keeps menu rows and labels readable on the very light
		// neumorphic surface.
		p.text = GUI.RGBA(0.06, 0.07, 0.10, 1)
		p.dim = GUI.RGBA(0.26, 0.29, 0.35, 1)
		p.accent = GUI.RGBA(0.29, 0.45, 0.68, 1)
		p.accent2 = GUI.RGBA(0.42, 0.34, 0.72, 1)
		p.accent_soft = GUI.RGBA(0.73, 0.81, 0.93, 1)
		p.popup = GUI.RGBA(0.878, 0.898, 0.925, 1)
		p.danger = GUI.RGBA(0.66, 0.28, 0.30, 1)
		p.danger_hi = GUI.RGBA(0.76, 0.34, 0.36, 1)
		p.success = GUI.RGBA(0.28, 0.52, 0.40, 1)
		p.success_hi = GUI.RGBA(0.34, 0.61, 0.47, 1)
		p.panel_radius = 20
		p.control_radius = 14
		p.field_radius = 12
		p.border_width = 2
		// A dark soft shadow, not a light one: a light shadow offset down-right
		// painted a white halo over the viewport and the console.
		p.shadow = GUI.RGBA(0.16, 0.19, 0.26, 0.55)
		p.shadow_size = 12
		p.shadow_offset = {5, 5}
		p.raised = true
		p.base_light = true
	case .Material_3:
		p.window = GUI.RGBA(0.996, 0.969, 1.000, 1)
		p.surface = GUI.RGBA(0.953, 0.929, 0.969, 1)
		p.field = GUI.RGBA(0.902, 0.878, 0.914, 1)
		p.button = GUI.RGBA(0.902, 0.878, 0.914, 1)
		p.hover = GUI.RGBA(0.55, 0.44, 0.79, 1)
		p.pressed = GUI.RGBA(0.35, 0.27, 0.56, 1)
		p.border = GUI.RGBA(0.792, 0.769, 0.816, 1)
		p.text = GUI.RGBA(0.114, 0.106, 0.125, 1)
		p.dim = GUI.RGBA(0.286, 0.271, 0.310, 1)
		p.accent = GUI.RGBA(0.404, 0.314, 0.643, 1)
		p.accent2 = GUI.RGBA(0.49, 0.32, 0.38, 1)
		p.accent_soft = GUI.RGBA(0.918, 0.867, 1.000, 1)
		p.popup = GUI.RGBA(0.965, 0.945, 0.980, 1)
		p.danger = GUI.RGBA(0.702, 0.149, 0.118, 1)
		p.danger_hi = GUI.RGBA(0.80, 0.24, 0.20, 1)
		p.success = GUI.RGBA(0.22, 0.42, 0.13, 1)
		p.success_hi = GUI.RGBA(0.30, 0.53, 0.18, 1)
		p.panel_radius = 26
		p.control_radius = 20
		p.field_radius = 16
		p.shadow = GUI.RGBA(0, 0, 0, 0.15)
		p.shadow_size = 18
		p.shadow_offset = {0, 6}
		p.filled_button = true
		p.base_light = true
	case .Fluent:
		p.window = GUI.RGBA(0.085, 0.090, 0.100, 1)
		p.surface = GUI.RGBA(0.115, 0.125, 0.140, 0.85)
		p.field = GUI.RGBA(1, 1, 1, 0.038)
		p.button = GUI.RGBA(1, 1, 1, 0.052)
		p.hover = GUI.RGBA(1, 1, 1, 0.090)
		p.pressed = GUI.RGBA(1, 1, 1, 0.028)
		p.border = GUI.RGBA(1, 1, 1, 0.10)
		p.text = GUI.RGBA(1, 1, 1, 0.96)
		p.dim = GUI.RGBA(1, 1, 1, 0.60)
		p.accent = GUI.RGBA(0.38, 0.80, 1.00, 1)
		p.accent2 = GUI.RGBA(0.72, 0.63, 1.00, 1)
		p.accent_soft = GUI.RGBA(0.06, 0.42, 0.74, 1)
		p.popup = GUI.RGBA(0.14, 0.15, 0.17, 0.96)
		p.danger = GUI.RGBA(0.42, 0.10, 0.09, 0.85)
		p.danger_hi = GUI.RGBA(0.62, 0.17, 0.15, 0.90)
		p.success = GUI.RGBA(0.12, 0.38, 0.14, 0.85)
		p.success_hi = GUI.RGBA(0.18, 0.50, 0.20, 0.90)
		p.panel_radius = 8
		p.control_radius = 5
		p.field_radius = 5
		p.shadow = GUI.RGBA(0, 0, 0, 0.36)
		p.shadow_size = 16
		p.shadow_offset = {0, 6}
	}
	return p
}

bf_ui_mode_box :: proc(bg: GUI.Colour, border: [4]GUI.Colour, width, radius: f32) -> GUI.StyleBox {
	return GUI.StyleBox {
		bg_color      = bg,
		border_color  = border,
		border_width  = {width, width, width, width},
		corner_radius = {radius, radius, radius, radius},
	}
}

@(private)
bf_ui_edges :: proc(c: GUI.Colour) -> [4]GUI.Colour {
	return {c, c, c, c}
}

// BF_UI_FLAT_BOX_FIELDS makes a variation replace the whole box, including the
// theme's shadow and blur, so a control on a dark or overlay surface cannot
// leak a light halo from the raised preset style.
@(private)
BF_UI_FLAT_BOX_FIELDS :: bit_set[GUI.Style_Field] {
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
	// The text is part of the flatten too: without it the variation's ink
	// (the terminal's light ink, an overlay's preset ink) is dropped and the
	// base button colour shows through.
	.Text,
}

// bf_ui_opaque flattens a translucent surface onto an opaque base. Editor
// panels are docked, so they must not sample the viewport through backdrop
// glass; the window colour is the base they sit on.
@(private)
bf_ui_opaque :: proc(c, under: GUI.Colour) -> GUI.Colour {
	a := clamp(c.a, 0, 1)
	if a >= 1 do return c
	return GUI.RGBA(
		c.r * a + under.r * (1 - a),
		c.g * a + under.g * (1 - a),
		c.b * a + under.b * (1 - a),
		1,
	)
}

@(private)
bf_ui_field_box :: proc(p: BF_UI_Palette, border: [4]GUI.Colour, margin: [4]f32) -> GUI.StyleBox {
	soft_shadow := p.shadow
	soft_shadow.a *= 0.35
	return GUI.StyleBox {
		bg_color       = p.field,
		border_color   = border,
		border_width   = {p.border_width, p.border_width, p.border_width, p.border_width},
		corner_radius  = {p.field_radius, p.field_radius, p.field_radius, p.field_radius},
		content_margin = margin,
		shadow_color   = p.raised ? soft_shadow : (GUI.Colour{}),
		shadow_size    = p.raised ? p.shadow_size * 0.3 : 0,
		shadow_spread  = p.raised ? 1 : 0,
		shadow_inset   = p.raised,
	}
}

@(private)
bf_ui_button_box :: proc(p: BF_UI_Palette, bg: GUI.Colour, border: [4]GUI.Colour) -> GUI.StyleBox {
	shadow_scale: f32 = p.raised ? 0.7 : 0.25
	offset_scale: f32 = p.raised ? 0.6 : 0.25
	return GUI.StyleBox {
		bg_color       = bg,
		border_color   = border,
		border_width   = {p.border_width, p.border_width, p.border_width, p.border_width},
		corner_radius  = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
		content_margin = {12, 7, 12, 7},
		shadow_color   = p.shadow,
		shadow_size    = p.shadow_size * shadow_scale,
		shadow_offset  = {p.shadow_offset.x * offset_scale, p.shadow_offset.y * offset_scale},
	}
}

@(private)
bf_ui_field_style :: proc(
	theme: ^GUI.Theme,
	kind: GUI.Widget_Type,
	p: BF_UI_Palette,
	border: [4]GUI.Colour,
	margin: [4]f32,
	wrap: bool = false,
) {
	text := GUI.Text_Style{colour = p.text, disabled_colour = p.dim, focus_colour = p.accent}
	if wrap {
		text.wrap = .Word
	} else {
		text.valign = .Center
	}
	GUI.Theme_Set_Type(theme, kind, GUI.Style {
		box        = bf_ui_field_box(p, border, margin),
		text       = text,
		transition = GUI.Style_Transition{duration = 0.15, easing = .Out_Cubic},
	})
}

// bf_ui_button_variation registers a filled Button colour variant with its
// hovered state.
@(private)
bf_ui_button_variation :: proc(
	theme: ^GUI.Theme,
	name: string,
	p: BF_UI_Palette,
	bg, hi, ink: GUI.Colour,
) {
	GUI.Theme_Add_Variation(theme, name, .Button, GUI.Style {
		box  = bf_ui_button_box(p, bg, bf_ui_edges(hi)),
		text = GUI.Text_Style{colour = ink},
	})
	GUI.Theme_Set_Variation_State(
		theme,
		name,
		.Button,
		.Hovered,
		GUI.Style{box = GUI.StyleBox{bg_color = hi}},
	)
}

// bf_ui_root_make_invisible keeps the window root out of the picture. The root
// is a .Panel and the theme applies to the whole tree, so leaving it themed
// paints a panel surface, border, shadow and backdrop blur across the window.
// Children still take the theme; only the root is stripped.
@(private)
bf_ui_root_make_invisible :: proc(g: ^GUI.GUI, ink: GUI.Colour) {
	root := GUI.Widget_Get(g, g.root)
	if root == nil do return

	GUI.Widget_Set_Use_Theme(g, g.root, false)
	style := root.style
	style.box = GUI.StyleBox{bg_color = GUI.RGBA(0, 0, 0, 0)}
	// The field mask has to be explicit: style_fields_of() infers fields from
	// non-zero values, so a zeroed box would fall back to the class style.
	style.set += bit_set[GUI.Style_Field] {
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
	style.text.colour = ink
	GUI.Widget_Set_Style(g, g.root, style)
}

// bf_ui_theme_apply installs the named preset. It starts from CalcUI's complete
// default theme (so no widget type is left unstyled) and overlays the preset,
// exactly as the demo's apply_mode does.
bf_ui_theme_apply :: proc(g: ^GUI.GUI, name: string) -> bool {
	if g == nil do return false
	mode, ok := bf_ui_theme_from_name(name)
	if !ok do return false
	p := bf_ui_palette(mode)

	GUI.Default_Theme_Use(g, !p.base_light)
	theme := g.theme
	if theme != nil {
		GUI.Theme_Set_Size(theme, 15)

		border := bf_ui_edges(p.border)
		panel_border := border
		button_border := border
		field_border := border
		if p.raised {
			panel_border = {p.light_border, p.light_border, p.dark_border, p.dark_border}
			button_border = panel_border
			field_border = {p.dark_border, p.dark_border, p.light_border, p.light_border}
		}

		button_bg := p.button
		button_ink := p.text
		if p.filled_button {
			button_bg = p.accent
			button_ink = p.on_accent
		}
		focus_ink := p.filled_button ? button_ink : p.accent

		seg_fill := p.accent
		if p.accent_soft.a > 0 do seg_fill = p.accent_soft
		seg_ink := GUI.RGBA(1, 1, 1, 1)
		if p.accent_soft.a > 0 && p.base_light do seg_ink = p.text

		soft_shadow := p.shadow
		soft_shadow.a *= 0.35

		GUI.Theme_Set_Type(theme, .Label, GUI.Style{text = GUI.Text_Style{colour = p.text}})
		GUI.Theme_Add_Variation(theme, "dim", .Label, GUI.Style{text = GUI.Text_Style{colour = p.dim}})
		GUI.Theme_Add_Variation(
			theme,
			"accent_label",
			.Label,
			GUI.Style{text = GUI.Text_Style{colour = p.heading.a > 0 ? p.heading : p.accent}},
		)

		// Editor panels are flat and opaque: a docked panel that samples the
		// viewport through backdrop glass reads as a floating card, so the
		// surface is flattened onto the window colour instead.
		panel_style := GUI.Style {
			box = GUI.StyleBox {
				bg_color       = bf_ui_opaque(p.surface, p.window),
				border_color   = panel_border,
				border_width   = {p.border_width, p.border_width, p.border_width, p.border_width},
				corner_radius  = {p.panel_radius, p.panel_radius, p.panel_radius, p.panel_radius},
				content_margin = {12, 12, 12, 12},
			},
			text       = GUI.Text_Style{colour = p.text},
			transition = GUI.Style_Transition{duration = 0.18, easing = .Out_Cubic},
		}
		GUI.Theme_Set_Type(theme, .Panel, panel_style)
		GUI.Theme_Set_Type(theme, .PanelContainer, panel_style)

		// The graph canvas is dark whatever the theme is, so it keeps the
		// built-in light ink instead of following a light preset's text.
		node_ink := GUI.RGBA(0.92, 0.94, 0.98, 1)
		GUI.Theme_Set_Type(theme, .NodeGraph, GUI.Style {
			box = GUI.StyleBox {
				bg_color       = GUI.RGBA(0, 0, 0, 1),
				corner_radius  = {4, 4, 4, 4},
				content_margin = {4, 4, 4, 4},
				anti_aliasing  = true,
			},
			text = GUI.Text_Style{colour = node_ink},
		})
		GUI.Theme_Set_Color(theme, .NodeGraph, "text", node_ink)

		// Context menus and the command palette paint their own dark plate; a
		// light preset's dark ink would vanish on it.
		popup_ink := p.base_light ? GUI.RGBA(0.90, 0.92, 0.96, 1) : p.text
		GUI.Theme_Set_Type(theme, .ContextMenu, GUI.Style{text = GUI.Text_Style{colour = popup_ink}})
		GUI.Theme_Set_Type(theme, .CommandPalette, GUI.Style{text = GUI.Text_Style{colour = popup_ink}})

		// Popup menus (combo-box dropdowns and friends) follow the preset
		// instead of the toolkit's fixed dark kind style.
		GUI.Theme_Set_Type(theme, .PopupMenu, GUI.Style {
			box = GUI.StyleBox {
				bg_color       = bf_ui_opaque(p.popup, p.window),
				border_color   = bf_ui_edges(p.border),
				border_width   = {p.border_width, p.border_width, p.border_width, p.border_width},
				corner_radius  = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
				content_margin = {4, 4, 4, 4},
			},
			text = GUI.Text_Style{colour = p.text},
		})

		// Tabs: the strip and the tab rows read these colours (Core's tab draw
		// used to be fixed dark grey, so tabs ignored every preset).
		tab_panel := bf_ui_opaque(p.surface, p.window)
		for kind in ([]GUI.Widget_Type{.Tabs, .TabContainer, .TabBar}) {
			GUI.Theme_Set_Type(theme, kind, GUI.Style {
				box = GUI.StyleBox {
					bg_color       = tab_panel,
					border_color   = bf_ui_edges(p.border),
					border_width   = {p.border_width, p.border_width, p.border_width, p.border_width},
					corner_radius  = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
					content_margin = {4, 4, 4, 4},
				},
				text = GUI.Text_Style{colour = p.text},
			})
			GUI.Theme_Set_Color(theme, kind, "tab_bar", GUI.Scale_Colour(tab_panel, 0.85))
			GUI.Theme_Set_Color(theme, kind, "tab_idle", GUI.Scale_Colour(tab_panel, 0.92))
			GUI.Theme_Set_Color(theme, kind, "tab_active", tab_panel)
			GUI.Theme_Set_Color(theme, kind, "tab_text_idle", p.dim)
			GUI.Theme_Set_Color(theme, kind, "tab_text_active", p.text)
			GUI.Theme_Set_Color(theme, kind, "tab_border", p.border)
		}

		// The terminal keeps a near-black console look with a hint of the
		// preset's accent, so it stays readable on a light theme too.
		terminal_ink := GUI.RGBA(0.90, 0.92, 0.96, 1)
		terminal_bg := GUI.RGBA(
			0.015 + p.accent.r * 0.03,
			0.015 + p.accent.g * 0.03,
			0.020 + p.accent.b * 0.03,
			1,
		)
		terminal_border := bf_ui_edges(GUI.RGBA(p.accent.r, p.accent.g, p.accent.b, 0.35))
		terminal_control := GUI.RGBA(
			min(terminal_bg.r + 0.035, 1),
			min(terminal_bg.g + 0.035, 1),
			min(terminal_bg.b + 0.035, 1),
			1,
		)
		GUI.Theme_Add_Variation(theme, "terminal", .Panel, GUI.Style {
			box = GUI.StyleBox {
				bg_color     = terminal_bg,
				border_color = terminal_border,
				border_width = {1, 1, 1, 1},
			},
			set = BF_UI_FLAT_BOX_FIELDS,
		})
		GUI.Theme_Add_Variation(theme, "terminal_text", .Label, GUI.Style {
			text = GUI.Text_Style{colour = terminal_ink},
		})
		GUI.Theme_Add_Variation(theme, "terminal_button", .Button, GUI.Style {
			box = GUI.StyleBox {
				bg_color      = terminal_control,
				border_color  = terminal_border,
				border_width  = {1, 1, 1, 1},
				corner_radius = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
			},
			text = GUI.Text_Style{colour = terminal_ink, disabled_colour = GUI.RGBA(0.55, 0.60, 0.70, 1)},
			set  = BF_UI_FLAT_BOX_FIELDS,
		})
		GUI.Theme_Add_Variation(theme, "terminal_field", .SearchField, GUI.Style {
			box = GUI.StyleBox {
				bg_color       = terminal_control,
				border_color   = terminal_border,
				border_width   = {1, 1, 1, 1},
				corner_radius  = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
				content_margin = {8, 4, 8, 4},
			},
			text = GUI.Text_Style{colour = terminal_ink, focus_colour = GUI.RGBA(0.75, 0.90, 1.0, 1)},
			set  = BF_UI_FLAT_BOX_FIELDS,
		})

		// Controls pinned over the viewport use a flat surface: a raised
		// preset's drop shadow would otherwise paint a light halo on the scene.
		overlay_box := GUI.StyleBox {
			bg_color      = bf_ui_opaque(p.popup, p.window),
			border_color  = bf_ui_edges(p.border),
			border_width  = {p.border_width, p.border_width, p.border_width, p.border_width},
			corner_radius = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
		}
		GUI.Theme_Add_Variation(theme, "overlay_button", .SplitButton, GUI.Style {
			box  = overlay_box,
			text = GUI.Text_Style{colour = p.text},
			set  = BF_UI_FLAT_BOX_FIELDS,
		})
		GUI.Theme_Add_Variation(theme, "overlay_combo", .ComboBox, GUI.Style {
			box  = overlay_box,
			text = GUI.Text_Style{colour = p.text},
			set  = BF_UI_FLAT_BOX_FIELDS,
		})

		// Toolbar dropdowns: an opaque plate and the preset's ink, so the rows
		// never sit on a transparent plate or inherit a raised button look.
		//* A bar dropdown is short, so keep its corners small; a large preset
		//* radius would turn a one-row menu into a pill and clip its row.
		menu_radius := min(p.control_radius, 6)
		GUI.Theme_Add_Variation(theme, "menu_panel", .Panel, GUI.Style {
			box = GUI.StyleBox {
				bg_color      = bf_ui_opaque(p.popup, p.window),
				border_color  = bf_ui_edges(p.border),
				border_width  = {p.border_width, p.border_width, p.border_width, p.border_width},
				corner_radius = {menu_radius, menu_radius, menu_radius, menu_radius},
			},
			text = GUI.Text_Style{colour = p.text},
			set  = BF_UI_FLAT_BOX_FIELDS,
		})
		GUI.Theme_Add_Variation(theme, "menu_item", .Button, GUI.Style {
			box = GUI.StyleBox {
				bg_color       = bf_ui_opaque(p.popup, p.window),
				border_color   = {},
				border_width   = {0, 0, 0, 0},
				corner_radius  = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
				content_margin = {8, 2, 8, 2},
			},
			text = GUI.Text_Style {
				colour          = p.text,
				hover_colour    = p.text,
				pressed_colour  = p.text,
				disabled_colour = p.dim,
				focus_colour    = p.text,
				align           = .Center,
				valign          = .Center,
			},
			set = BF_UI_FLAT_BOX_FIELDS,
		})
		GUI.Theme_Set_Variation_State(
			theme, "menu_item", .Button, .Hovered,
			GUI.Style{box = GUI.StyleBox{bg_color = p.hover}},
		)
		GUI.Theme_Set_Variation_State(
			theme, "menu_item", .Button, .Pressed,
			GUI.Style{box = GUI.StyleBox{bg_color = p.pressed}},
		)
		GUI.Theme_Set_Variation_State(
			theme, "menu_item", .Button, .Disabled,
			GUI.Style{box = GUI.StyleBox{bg_color = bf_ui_opaque(p.popup, p.window)}},
		)

		button_text := GUI.Text_Style {
			colour          = button_ink,
			hover_colour    = button_ink,
			pressed_colour  = button_ink,
			disabled_colour = p.dim,
			focus_colour    = focus_ink,
			align           = .Center,
			valign          = .Center,
		}
		button_style := GUI.Style {
			box        = bf_ui_button_box(p, button_bg, button_border),
			text       = button_text,
			transition = GUI.Style_Transition{duration = 0.15, easing = .Out_Cubic},
		}
		GUI.Theme_Set_Type(theme, .Button, button_style)
		// The split button shares the button look; its own kind draws the seam.
		GUI.Theme_Set_Type(theme, .SplitButton, button_style)
		GUI.Theme_Set_State(theme, .Button, .Hovered, GUI.Style{box = GUI.StyleBox{bg_color = p.hover}})
		GUI.Theme_Set_State(theme, .SplitButton, .Hovered, GUI.Style{box = GUI.StyleBox{bg_color = p.hover}})
		pressed_box := GUI.StyleBox{bg_color = p.pressed}
		if p.raised {
			pressed_box.border_color = field_border
			pressed_box.shadow_color = soft_shadow
			pressed_box.shadow_size = p.shadow_size * 0.3
			pressed_box.shadow_spread = 1
			pressed_box.shadow_inset = true
		}
		GUI.Theme_Set_State(theme, .Button, .Pressed, GUI.Style{box = pressed_box})
		GUI.Theme_Set_State(theme, .SplitButton, .Pressed, GUI.Style{box = pressed_box})
		GUI.Theme_Set_State(theme, .Button, .Disabled, GUI.Style{box = GUI.StyleBox{bg_color = p.field}})
		GUI.Theme_Set_State(theme, .SplitButton, .Disabled, GUI.Style{box = GUI.StyleBox{bg_color = p.field}})
		focus_style := GUI.Style {
			box  = GUI.StyleBox{border_color = bf_ui_edges(p.accent)},
			text = GUI.Text_Style{colour = focus_ink},
		}
		GUI.Theme_Set_State(theme, .Button, .Focused, focus_style)
		GUI.Theme_Set_State(theme, .SplitButton, .Focused, focus_style)
		bf_ui_field_style(theme, .TextBox, p, field_border, {8, 2, 8, 2}, true)
		GUI.Theme_Set_State(theme, .TextBox, .Focused, GUI.Style{box = GUI.StyleBox{border_color = bf_ui_edges(p.accent)}})

		field_margin := [4]f32{8, 3, 8, 3}
		for kind in ([]GUI.Widget_Type{.ComboBox, .SearchField, .NumberInput, .DatePicker, .TimePicker}) {
			bf_ui_field_style(theme, kind, p, field_border, field_margin)
		}

		GUI.Theme_Set_Type(
			theme,
			.Segmented,
			GUI.Style {
				box = GUI.StyleBox {
					bg_color = p.field,
					border_color = field_border,
					border_width = {p.border_width, p.border_width, p.border_width, p.border_width},
					corner_radius = {p.control_radius, p.control_radius, p.control_radius, p.control_radius},
					content_margin = {4, 4, 4, 4},
				},
				text = GUI.Text_Style{colour = p.text, valign = .Center},
				transition = GUI.Style_Transition{duration = 0.15, easing = .Out_Cubic},
			},
		)
		GUI.Theme_Set_Type(theme, .Rating, GUI.Style{text = GUI.Text_Style{colour = p.text}})
		GUI.Theme_Set_Type(theme, .ToggleSwitch, GUI.Style{text = GUI.Text_Style{colour = p.text, valign = .Center}})
		on_border := bf_ui_edges(p.accent)
		on_hover_border := bf_ui_edges(p.accent2)
		GUI.Theme_Set_Stylebox(theme, .CheckBox, "box", bf_ui_mode_box(p.field, field_border, p.border_width, 5))
		GUI.Theme_Set_Stylebox(theme, .CheckBox, "box_hover", bf_ui_mode_box(p.hover, field_border, p.border_width, 5))
		GUI.Theme_Set_Stylebox(theme, .CheckBox, "box_on", bf_ui_mode_box(seg_fill, on_border, p.border_width, 5))
		GUI.Theme_Set_Stylebox(theme, .CheckBox, "box_on_hover", bf_ui_mode_box(seg_fill, on_hover_border, p.border_width, 5))

		for kind in ([]GUI.Widget_Type{.HSlider, .ProgressBar}) {
			GUI.Theme_Set_Type(theme, kind, GUI.Style{text = GUI.Text_Style{colour = p.text}})
			GUI.Theme_Set_Color(theme, kind, "track_color", p.field)
			GUI.Theme_Set_Color(theme, kind, "fill_color", p.accent)
		}
		GUI.Theme_Set_Color(theme, .ToggleSwitch, "fill_color", seg_fill)
		GUI.Theme_Set_Color(theme, .ToggleSwitch, "thumb_color", GUI.RGBA(1, 1, 1, 0.97))
		GUI.Theme_Set_Color(theme, .Segmented, "fill_color", seg_fill)
		GUI.Theme_Set_Color(theme, .Segmented, "on_fill_color", seg_ink)
		GUI.Theme_Set_Color(theme, .Rating, "fill_color", p.accent)
		GUI.Theme_Set_Color(theme, .Rating, "track_color", p.dim)
		GUI.Theme_Set_Color(theme, .ComboBox, "panel_color", p.popup)
		for kind in ([]GUI.Widget_Type{.ComboBox, .DatePicker, .TimePicker}) {
			GUI.Theme_Set_Color(theme, kind, "fill_color", seg_fill)
			GUI.Theme_Set_Color(theme, kind, "on_fill_color", seg_ink)
		}

		bf_ui_button_variation(theme, "danger", p, p.danger, p.danger_hi, GUI.RGBA(1, 0.95, 0.95, 1))
		bf_ui_button_variation(theme, "success", p, p.success, p.success_hi, GUI.RGBA(0.94, 1, 0.95, 1))
	}

	bf_ui_root_make_invisible(g, p.text)
	return true
}
