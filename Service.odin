// Engine/src/Modules/BF_UI/Service.odin
//
// "BF_UI.Service" vtable: a thin lifecycle wrapper around a CalcUI GUI. Only
// fixed-width structs and function pointers cross the DLL boundary; see
// Core/Library_Interface.odin for the ABI rules. The vtable type lives in
// Core/ui_service.odin so consumers do not import this package.
package BF_UI

import "core:log"
import "core:mem"
import Core "../../Core"

BF_UI_Service_Block :: struct {
	vtable: BF_UI_Service,
}

bf_ui_service_new :: proc(allocator: mem.Allocator) -> ^BF_UI_Service_Block {
	block := new(BF_UI_Service_Block, allocator)
	if block == nil {
		log.error("[BF_UI] bf_ui_service_new: out of memory")
		return nil
	}
	block.vtable = BF_UI_Service {
		instance        = cast(rawptr)block,
		destroy         = bf_ui_service_destroy_vtable,
		context_create  = bf_ui_service_context_create,
		context_destroy = bf_ui_service_context_destroy,
		context_resize  = bf_ui_service_context_resize,
		context_set_window = bf_ui_service_context_set_window,
		context_set_input_focus = bf_ui_service_context_set_input_focus,
		push_event      = bf_ui_service_push_event,
		frame_begin     = bf_ui_service_frame_begin,
		frame_end       = bf_ui_service_frame_end,
		get_stats       = bf_ui_service_get_stats,
		get_gui         = bf_ui_service_get_gui,
		wants_keyboard  = bf_ui_service_wants_keyboard,
		api_version     = BF_UI_SERVICE_VERSION,
	}
	return block
}

bf_ui_service_context_create :: proc(instance: rawptr, settings: BF_UI_Context_Settings) -> rawptr {
	_ = instance
	return cast(rawptr)bf_ui_context_create(settings)
}

bf_ui_service_context_destroy :: proc(instance: rawptr, ctx_raw: rawptr) {
	_ = instance
	bf_ui_context_destroy(cast(^BF_UI_Context)ctx_raw)
}

bf_ui_service_context_resize :: proc(instance, ctx_raw: rawptr, width, height: i32) {
	_ = instance
	bf_ui_context_resize(cast(^BF_UI_Context)ctx_raw, width, height)
}

bf_ui_service_context_set_window :: proc(instance, ctx_raw: rawptr, window_id: u64) {
	_ = instance
	bf_ui_context_set_window(cast(^BF_UI_Context)ctx_raw, window_id)
}

bf_ui_service_context_set_input_focus :: proc(instance, ctx_raw: rawptr, focused: bool) {
	_ = instance
	bf_ui_context_set_input_focus(cast(^BF_UI_Context)ctx_raw, focused)
}

bf_ui_service_push_event :: proc(instance, ctx_raw: rawptr, event: Core.UI_Input_Event) {
	_ = instance
	bf_ui_context_push_event(cast(^BF_UI_Context)ctx_raw, event)
}

bf_ui_service_frame_begin :: proc(instance, ctx_raw: rawptr) -> u32 {
	_ = instance
	ctx := cast(^BF_UI_Context)ctx_raw
	if ctx == nil do return 0
	return ctx.generation
}

bf_ui_service_frame_end :: proc(instance, ctx_raw: rawptr) {
	_ = instance
	bf_ui_context_frame(cast(^BF_UI_Context)ctx_raw)
}

bf_ui_service_get_stats :: proc(instance, ctx_raw: rawptr) -> BF_UI_Stats {
	_ = instance
	return bf_ui_context_get_stats(cast(^BF_UI_Context)ctx_raw)
}

// bf_ui_service_get_gui hands the context's protocol GUI back as an opaque
// pointer. Consumers that build widgets cast it with their own CalcUI import.
bf_ui_service_get_gui :: proc(instance, ctx_raw: rawptr) -> rawptr {
	_ = instance
	ctx := cast(^BF_UI_Context)ctx_raw
	if ctx == nil do return nil
	return cast(rawptr)ctx.gui
}

// bf_ui_service_wants_keyboard asks every live context; the editor and its
// extensions share one, but popups and tool windows may add more.
bf_ui_service_wants_keyboard :: proc(instance: rawptr) -> bool {
	_ = instance
	for ctx in MODULE_STATE_VALUE.contexts {
		if bf_ui_context_wants_keyboard(ctx) do return true
	}
	return false
}

@(private)
BF_UI_SERVICE_VTABLE_OFFSET :: offset_of(BF_UI_Service_Block, vtable)

// The registry's `destroy` callback and the vtable entry are both handed the
// vtable address, which is the block's base because vtable is its first field.
bf_ui_service_destroy_vtable :: proc(instance: rawptr) {
	if instance == nil do return
	block := cast(^BF_UI_Service_Block)(uintptr(instance) - BF_UI_SERVICE_VTABLE_OFFSET)
	bf_ui_service_destroy(block, context.allocator)
}

bf_ui_service_destroy :: proc(block: ^BF_UI_Service_Block, allocator: mem.Allocator) {
	if block == nil do return
	block.vtable = BF_UI_Service{}
	free(block, allocator)
	log.info("[BF_UI] service block freed")
}
UI_SERVICE_NAME :: Core.UI_SERVICE_NAME

BF_UI_SERVICE_VERSION :: Core.UI_SERVICE_VERSION

// Parameters passed across the DLL boundary; fixed-width fields only.
BF_UI_Context_Settings :: Core.UI_Context_Settings

BF_UI_DEFAULT_CONTEXT_SETTINGS := BF_UI_Context_Settings {
	width     = 1280,
	height    = 720,
	scale     = 1,
	font_size = 16,
}

BF_UI_Stats :: Core.UI_Stats
BF_UI_Service :: Core.UI_Service

// Re-exported so module-local code can name the Core ABI type.
UI_Input_Event :: Core.UI_Input_Event
