// Engine/src/Modules/BF_UI/Systems.odin
//
// DAG wiring:
//
//   BF_UI.Input  .PreUpdate  - drain BF_GPU.UIInput and run CalcUI's dispatcher
//   BF_UI.Frame  .PreRender - tick, build the retained frame and submit the
//                             draw list to BF_GPU through BF_GPU.UI
//
// .PreRender is deliberate: BF_GPU extracts, uploads and records at later
// stages, so it sees the current UI frame.
package BF_UI

import Core "../../Core"

system_input :: proc(_raw: rawptr) {
	if len(MODULE_STATE_VALUE.contexts) == 0 do return

	// Drain once, then fan the events out to every context. One context is
	// the normal case; multiple windows share the same OS event stream until
	// BF_GPU exposes per-window pumps.
	events: [64]Core.UI_Input_Event
	count := 0
	if source := MODULE_STATE_VALUE.ui_input; source != nil && source.poll_event != nil {
		for count < len(events) {
			if !source.poll_event(source.instance, &events[count]) do break
			count += 1
		}
	}

	// If any context claims input focus, only focused contexts receive the
	// event stream. Without an explicit owner, every matching context does.
	focused_any := false
	for ctx in MODULE_STATE_VALUE.contexts {
		if ctx != nil && ctx.initialized && ctx.input_focus do focused_any = true
	}

	wants_pointer := false
	wants_keyboard := false
	for ctx in MODULE_STATE_VALUE.contexts {
		if ctx == nil || !ctx.initialized do continue
		if focused_any && !ctx.input_focus do continue
		// Mouse edges live for one input frame; the editor reads them at the
		// later .PostUpdate stage on the same frame.
		ctx.right_pressed = false
		ctx.right_released = false
		ctx.wheel = 0
		for i in 0 ..< count {
			ev := events[i]
			if ev.window_id != 0 && ctx.window_id != 0 && ev.window_id != ctx.window_id {
				// Torn-out panels are windows of their own; their events still
				// belong to the context that created them.
				if !bf_ui_context_owns_window(ctx, ev.window_id) do continue
			}
			bf_ui_context_fire_shortcut(ctx, ev)
			bf_ui_context_push_event(ctx, ev)
		}
		bf_ui_context_process_input(ctx)
		wants_pointer  = wants_pointer  || bf_ui_context_wants_pointer(ctx)
		wants_keyboard = wants_keyboard || bf_ui_context_wants_keyboard(ctx)
	}

	// Publish the capture state so BF_GPU withholds game input while the UI
	// owns the pointer / keyboard. This lags the pump by one bank of events.
	if source := MODULE_STATE_VALUE.ui_input; source != nil && source.set_capture != nil {
		source.set_capture(source.instance, wants_pointer, wants_keyboard)
	}
}

// bf_ui_context_fire_shortcut runs a registered shortcut on a key-down edge.
// Text fields win: when one has focus, CalcUI's own Ctrl+Z/Y handling applies.
@(private)
bf_ui_context_fire_shortcut :: proc(ctx: ^BF_UI_Context, ev: Core.UI_Input_Event) {
	if ev.kind != .Key_Down || ev.repeat do return
	if len(ctx.shortcuts) == 0 || ctx.gui == nil do return
	if bf_ui_context_wants_keyboard(ctx) do return

	mods := ev.mods & 7
	for s in ctx.shortcuts {
		if s.key == ev.key && s.mods == mods {
			s.callback(s.user, 0)
			return
		}
	}
}

system_frame :: proc(_raw: rawptr) {
	for ctx in MODULE_STATE_VALUE.contexts {
		if ctx == nil || !ctx.initialized do continue
		bf_ui_context_frame(ctx)
	}
}
