// Engine/src/Modules/BF_UI/Mod.odin
//
// Bifrost UI module. Owns per-window BF_UI_Contexts, each wrapping a CalcUI
// GUI, and exposes "BF_UI.Service" plus the two DAG systems that drive them.
package BF_UI

import "core:log"
import "core:mem"
import Core "../../Core"
import GUI "CalcUI/src/GUI"

// === MODULE_IDENTITY (parsed by rbs) ===
IDENTITY :: Core.Lib_Descriptor {
	api_version      = Core.LIB_API_VERSION,
	name             = "BF_UI",
	version          = Core.Version{0, 2, 0},
	author           = "armscream",
	description      = "BF_UI — CalcUI-backed retained-mode UI module. Widgets, layout, style, text and draw lists come from CalcUI; draws are submitted to BF_GPU through the DAG.",
	component_kind   = .Module,
	type             = .UI,
	flags            = {.Runtime, .Provides_Service},
	capabilities     = {.UI},
	dependencies     = {
		{name = "BF_DAG",   min_version = Core.Version{0, 0, 1}, max_version = Core.Version{9, 9, 9}, has_min_version = true, has_max_version = true, optional = false},
		{name = "BF_GPU",   min_version = Core.Version{0, 0, 1}, max_version = Core.Version{9, 9, 9}, has_min_version = true, has_max_version = true, optional = false},
		{name = "BF_Input", min_version = Core.Version{0, 0, 1}, max_version = Core.Version{9, 9, 9}, has_min_version = true, has_max_version = true, optional = true},
	},
	dependency_count = 3,
}
// === END MODULE_IDENTITY ===

MODULE_API := Core.LIB_API {
	descriptor = IDENTITY,
	load       = module_load,
	register   = module_register,
	activate   = module_activate,
	deactivate = module_deactivate,
	unload     = module_unload,
}

when #config(BUILDING_BF_UI_DLL, false) {
	@(export)
	bifrost_lib_get_api :: proc() -> ^Core.LIB_API {
		return &MODULE_API
	}
}

@(private)
MODULE_STATE :: struct {
	allocator:    mem.Allocator,
	lib_ctx:      ^Core.Lib_Context,
	service_reg:  ^Core.Service_Registry,
	service:      ^BF_UI_Service,
	widgets:      ^BF_UI_Widgets_Block,
	ui_input:     ^Core.UI_Input_Source_ABI,
	registered:   bool,
	activated:    bool,
	contexts:     [dynamic]^BF_UI_Context,
}

@(private)
MODULE_STATE_VALUE := MODULE_STATE{}

module_load :: proc(ctx: ^Core.Lib_Context) -> bool {
	_ = ctx
	context.logger = log.create_console_logger()
	log.info("[BF_UI] loaded (CalcUI backend)")
	return true
}

module_register :: proc(ctx: ^Core.Lib_Context) -> bool {
	MODULE_STATE_VALUE.allocator   = context.allocator
	MODULE_STATE_VALUE.lib_ctx     = ctx
	MODULE_STATE_VALUE.service_reg = core_service_registry(ctx)

	// Register CalcUI's native accessibility bridge once. Access_Install is
	// per context and needs the window handle from BF_GPU.UIInput.
	GUI.Access_Register()

	// BF_GPU owns the SDL window and publishes the UI-specific event ring.
	// It is resolved once; the service lives for the module's lifetime.
	if reg := MODULE_STATE_VALUE.service_reg; reg != nil {
		if handle, found := Core.service_find(reg, Core.UI_INPUT_SOURCE_SERVICE_NAME); found {
			if raw := Core.service_get(reg, handle); raw != nil {
				source := cast(^Core.UI_Input_Source_ABI)raw
				// The extended vtable (capture/cursor/clipboard/scale) is v2.
				if source.api_version < Core.UI_INPUT_SOURCE_SERVICE_VERSION {
					log.warnf(
						"[BF_UI] BF_GPU.UIInput is v%d (need v%d); capture and platform services disabled",
						source.api_version,
						Core.UI_INPUT_SOURCE_SERVICE_VERSION,
					)
				} else {
					MODULE_STATE_VALUE.ui_input = source
				}
			}
		}
	}
	if MODULE_STATE_VALUE.ui_input == nil {
		log.warn("[BF_UI] BF_GPU.UIInput service not found; host input must be pushed manually")
	}

	if !bf_ui_register_service(ctx) {
		log.error("[BF_UI] failed to register BF_UI.Service")
		return false
	}
	if !bf_ui_register_widgets(ctx) {
		log.error("[BF_UI] failed to register BF_UI.Widgets")
		return false
	}
	if !bf_ui_register_systems(ctx) {
		log.error("[BF_UI] failed to register DAG systems")
		return false
	}

	MODULE_STATE_VALUE.registered = true
	log.info("[BF_UI] registered (BF_UI.Service + 2 DAG systems)")
	return true
}

module_activate :: proc(ctx: ^Core.Lib_Context) -> bool {
	_ = ctx
	MODULE_STATE_VALUE.activated = true
	log.info("[BF_UI] activated — create a BF_UI_Context with bf_ui_context_create() to begin.")
	return true
}

module_deactivate :: proc(ctx: ^Core.Lib_Context) {
	_ = ctx
	MODULE_STATE_VALUE.activated = false
}

module_unload :: proc(ctx: ^Core.Lib_Context) {
	_ = ctx
	MODULE_STATE_VALUE.service     = nil
	MODULE_STATE_VALUE.widgets     = nil
	MODULE_STATE_VALUE.ui_input    = nil
	MODULE_STATE_VALUE.service_reg = nil
	MODULE_STATE_VALUE.lib_ctx     = nil
	MODULE_STATE_VALUE.registered  = false

	// Contexts must be destroyed by their owner before unload; reclaim the
	// registry slice so the module leaves no process-lifetime state.
	delete(MODULE_STATE_VALUE.contexts)
	MODULE_STATE_VALUE.contexts = nil

	log.info("[BF_UI] unloaded")
}

@(private = "file")
core_service_registry :: proc(ctx: ^Core.Lib_Context) -> ^Core.Service_Registry {
	if ctx == nil do return nil
	raw := Core.lib_context_query(
		ctx,
		Core.CORE_LIB_INTERFACE_SERVICE_REGISTRY,
		Core.SERVICE_REGISTRY_API_VERSION,
	)
	if raw == nil do return nil
	return cast(^Core.Service_Registry)raw
}

@(private = "file")
component_registration_api :: proc(ctx: ^Core.Lib_Context) -> ^Core.Component_Registration_API {
	raw := Core.lib_context_query(
		ctx,
		Core.CORE_LIB_INTERFACE_COMPONENT_REGISTRATION,
		Core.COMPONENT_REGISTRATION_API_VERSION,
	)
	if raw == nil do return nil
	return cast(^Core.Component_Registration_API)raw
}

@(private)
bf_ui_register_context :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil do return
	append(&MODULE_STATE_VALUE.contexts, ctx)
}

@(private)
bf_ui_unregister_context :: proc(ctx: ^BF_UI_Context) {
	if ctx == nil do return
	for i := 0; i < len(MODULE_STATE_VALUE.contexts); i += 1 {
		if MODULE_STATE_VALUE.contexts[i] == ctx {
			ordered_remove(&MODULE_STATE_VALUE.contexts, i)
			return
		}
	}
}

@(private)
bf_ui_register_service :: proc(ctx: ^Core.Lib_Context) -> bool {
	api := component_registration_api(ctx)
	if api == nil {
		log.warn("[BF_UI] component_registration interface unavailable; service not registered")
		return true
	}

	block := bf_ui_service_new(MODULE_STATE_VALUE.allocator)
	if block == nil {
		log.error("[BF_UI] failed to allocate BF_UI_Service block")
		return false
	}
	MODULE_STATE_VALUE.service = &block.vtable

	sreg := Core.Service_Registration {
		name     = UI_SERVICE_NAME,
		instance = cast(rawptr)MODULE_STATE_VALUE.service,
		destroy  = bf_ui_service_destroy_vtable,
	}
	if !api.add_service(ctx, sreg) {
		log.error("[BF_UI] add_service rejected BF_UI.Service")
		bf_ui_service_destroy(block, MODULE_STATE_VALUE.allocator)
		MODULE_STATE_VALUE.service = nil
		return false
	}
	return true
}

// Frees the widget service block. The registry hands back the block itself.
@(private)
bf_ui_widgets_destroy_from_registry :: proc(instance: rawptr) {
	if instance == nil do return
	bf_ui_widgets_destroy(cast(^BF_UI_Widgets_Block)instance, context.allocator)
}

@(private)
bf_ui_register_widgets :: proc(ctx: ^Core.Lib_Context) -> bool {
	api := component_registration_api(ctx)
	if api == nil {
		log.warn("[BF_UI] component_registration interface unavailable; widget service not registered")
		return true
	}

	block := bf_ui_widgets_new(MODULE_STATE_VALUE.allocator)
	if block == nil {
		log.error("[BF_UI] failed to allocate BF_UI.Widgets block")
		return false
	}
	MODULE_STATE_VALUE.widgets = block

	sreg := Core.Service_Registration {
		name     = Core.UI_WIDGET_SERVICE_NAME,
		instance = cast(rawptr)block,
		destroy  = bf_ui_widgets_destroy_from_registry,
	}
	if !api.add_service(ctx, sreg) {
		log.error("[BF_UI] add_service rejected BF_UI.Widgets")
		bf_ui_widgets_destroy(block, MODULE_STATE_VALUE.allocator)
		MODULE_STATE_VALUE.widgets = nil
		return false
	}
	return true
}

@(private)
bf_ui_register_systems :: proc(ctx: ^Core.Lib_Context) -> bool {
	if ctx == nil do return false

	api := component_registration_api(ctx)
	if api == nil {
		log.error("[BF_UI] component_registration interface unavailable")
		return false
	}

	registrations := []Core.System_Registration {
		{
			name    = "BF_UI.Input",
			execute = system_input,
			info    = Core.System_Info{stage = .PreUpdate},
		},
		{
			name    = "BF_UI.Frame",
			execute = system_frame,
			info    = Core.System_Info{stage = .PreRender},
		},
	}

	for registration in registrations {
		if !api.add_system(ctx, registration) {
			log.errorf("[BF_UI] failed to register %s", registration.name)
			return false
		}
	}
	return true
}
