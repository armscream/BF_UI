// Engine/src/Modules/BF_UI/Backend.odin
//
// CalcUI backend adapter. CalcUI knows nothing about SDL, Vulkan or the
// engine; it hands a finished draw list to whatever Backend it was created
// with. This adapter converts that list into the ABI structs in
// Core/ui_draw.odin and calls "BF_GPU.UI". BF_GPU owns recording the overlay
// pass, so the UI follows the same DAG path as the rest of the frame.
package BF_UI

import "core:log"
import "core:mem"
import Core "../../Core"
import GUI "CalcUI/src/GUI"

// The conversion below copies the packed vertex array as bytes: a CalcUI
// layout change must fail the build, not corrupt the overlay silently.
#assert(size_of(GUI.Packed_Vertex) == size_of(Core.UI_Draw_Vertex), "CalcUI vertex layout changed")
#assert(align_of(GUI.Packed_Vertex) == align_of(Core.UI_Draw_Vertex), "CalcUI vertex alignment changed")

BF_UI_Backend :: struct {
	service: ^Core.UI_Draw_Service_ABI,

	width:  i32,
	height: i32,
	scale:  f32,

	vertices:  [dynamic]Core.UI_Draw_Vertex,
	indices:   [dynamic]u32,
	commands:  [dynamic]Core.UI_Draw_Command,
	regions:   [dynamic]Core.UI_Texture_Region,

	// Scratch for one torn-out panel's draw list, separate from the main
	// buffers so packing a target cannot disturb the main revision cache.
	target_vertices: [dynamic]Core.UI_Draw_Vertex,
	target_indices:  [dynamic]u32,
	target_commands: [dynamic]Core.UI_Draw_Command,

	submit_count:         int,
	submit_ok_last:       bool,
	texture_uploads:      int,
	texture_upload_fails: int,

	// The packed buffers are reused while the draw list is unchanged: `dl`
	// revision rises on every rebuild and the size/scale are compared too.
	last_revision:    u64,
	last_width:       i32,
	last_height:      i32,
	last_scale:       f32,
	last_float_count: int,
	has_last:         bool,
}

bf_ui_backend_make :: proc(state: ^BF_UI_Backend, allocator: mem.Allocator) -> GUI.Backend {
	state.vertices = make([dynamic]Core.UI_Draw_Vertex, 0, 4096, allocator)
	state.indices  = make([dynamic]u32, 0, 8192, allocator)
	state.commands = make([dynamic]Core.UI_Draw_Command, 0, 256, allocator)
	state.regions  = make([dynamic]Core.UI_Texture_Region, 0, 8, allocator)
	state.target_vertices = make([dynamic]Core.UI_Draw_Vertex, 0, 512, allocator)
	state.target_indices  = make([dynamic]u32, 0, 1024, allocator)
	state.target_commands = make([dynamic]Core.UI_Draw_Command, 0, 64, allocator)

	return GUI.Backend {
		ctx                    = cast(rawptr)state,
		create                 = bf_ui_backend_create,
		destroy                = bf_ui_backend_destroy,
		resize                 = bf_ui_backend_resize,
		upload_texture         = bf_ui_backend_upload_texture,
		upload_texture_regions = bf_ui_backend_upload_regions,
		destroy_texture        = bf_ui_backend_destroy_texture,
		submit                 = bf_ui_backend_submit,
		submit_target          = bf_ui_backend_submit_target,
		invalidate             = nil,
		memory_stats           = bf_ui_backend_memory_stats,
		// The CalcUI SDF shader is available, and BF_GPU captures a blurred
		// copy of the composited framebuffer for backdrop glass.
		supports_shapes        = true,
		supports_backdrop_blur = true,
		open_url               = bf_ui_backend_open_url,
	}
}

bf_ui_backend_destroy_state :: proc(state: ^BF_UI_Backend) {
	if state == nil do return
	delete(state.vertices)
	delete(state.indices)
	delete(state.commands)
	delete(state.regions)
	delete(state.target_vertices)
	delete(state.target_indices)
	delete(state.target_commands)
	state^ = {}
}

bf_ui_backend_bind :: proc(state: ^BF_UI_Backend, service: ^Core.UI_Draw_Service_ABI) {
	if state == nil do return
	state.service = service
}

bf_ui_backend_create :: proc(ctx, window: rawptr, w, h: i32) -> bool {
	_ = window
	return bf_ui_backend_resize(ctx, w, h)
}

bf_ui_backend_destroy :: proc(ctx: rawptr) {
	_ = ctx
}

bf_ui_backend_resize :: proc(ctx: rawptr, w, h: i32) -> bool {
	state := cast(^BF_UI_Backend)ctx
	if state == nil do return false
	state.width  = w
	state.height = h
	return true
}

bf_ui_backend_upload_texture :: proc(ctx: rawptr, id: GUI.Texture_ID, pixels: []u8, w, h: i32) -> bool {
	state := cast(^BF_UI_Backend)ctx
	if state == nil do return false
	state.texture_uploads += 1

	if state.service == nil || state.service.texture_create == nil || len(pixels) == 0 {
		state.texture_upload_fails += 1
		return false
	}
	ok := state.service.texture_create(state.service.instance, u32(id), raw_data(pixels), w, h)
	if !ok do state.texture_upload_fails += 1
	return ok
}

bf_ui_backend_upload_regions :: proc(ctx: rawptr, id: GUI.Texture_ID, uploads: []GUI.Texture_Upload) -> bool {
	state := cast(^BF_UI_Backend)ctx
	if state == nil do return false
	if state.service == nil || state.service.texture_update == nil {
		state.texture_upload_fails += 1
		return false
	}

	resize(&state.regions, len(uploads))
	for upload, i in uploads {
		state.regions[i] = Core.UI_Texture_Region {
			pixels = raw_data(upload.pixels),
			width  = upload.w,
			height = upload.h,
			x      = upload.x,
			y      = upload.y,
		}
	}

	ok := state.service.texture_update(
		state.service.instance,
		u32(id),
		raw_data(state.regions),
		u32(len(state.regions)),
	)
	if !ok do state.texture_upload_fails += 1
	return ok
}

bf_ui_backend_destroy_texture :: proc(ctx: rawptr, id: GUI.Texture_ID) {
	state := cast(^BF_UI_Backend)ctx
	if state == nil || state.service == nil || state.service.texture_destroy == nil do return
	state.service.texture_destroy(state.service.instance, u32(id))
}

// bf_ui_backend_open_url hands a Link_Button target to the OS browser through
// the window module.
bf_ui_backend_open_url :: proc(ctx: rawptr, url: string) -> bool {
	state := cast(^BF_UI_Backend)ctx
	if state == nil do return false
	src := MODULE_STATE_VALUE.ui_input
	if src == nil || src.open_url == nil do return false
	src.open_url(src.instance, raw_data(url), u32(len(url)))
	return true
}

// bf_ui_draw_command converts one CalcUI command. `index_base` rebases the
// index offset, and the bounds are scaled and offset like their vertices.
@(private)
bf_ui_draw_command :: proc(
	cmd: GUI.Draw_Command,
	index_base: u32,
	offset: GUI.Vec2,
	scale: f32 = 1,
) -> Core.UI_Draw_Command {
	return Core.UI_Draw_Command {
		texture      = u32(cmd.texture),
		index_count  = cmd.idx_count,
		index_offset = cmd.idx_offset + index_base,
		glass        = cmd.glass,
		bounds       = {
			cmd.bounds.x * scale + offset.x,
			cmd.bounds.y * scale + offset.y,
			cmd.bounds.w * scale,
			cmd.bounds.h * scale,
		},
		blur         = cmd.blur,
	}
}

// bf_ui_backend_submit is the CalcUI callback form; the module's frame path
// calls bf_ui_backend_submit_composite with the floating panels as well.
bf_ui_backend_submit :: proc(ctx: rawptr, dl: ^GUI.Draw_List) {
	state := cast(^BF_UI_Backend)ctx
	bf_ui_backend_submit_composite(state, dl, nil)
}

// bf_ui_backend_submit_composite packs the main draw list followed by every
// floating panel. Each float is built in its own local space, so its vertices
// are offset by the panel position and its index offsets rebased onto the
// combined index buffer.
bf_ui_backend_submit_composite :: proc(
	state: ^BF_UI_Backend,
	dl: ^GUI.Draw_List,
	floats: []GUI.Float_Panel,
) {
	if state == nil do return
	if dl == nil {
		state.submit_ok_last = false
		return
	}

	unchanged :=
		state.has_last &&
		state.last_revision == dl.revision &&
		state.last_width == state.width &&
		state.last_height == state.height &&
		state.last_scale == state.scale &&
		state.last_float_count == len(floats)

	if !unchanged {
		vcount := len(dl.vertices)
		icount := len(dl.indices)
		ccount := len(dl.commands)
		for f in floats {
			vcount += len(f.draw.vertices)
			icount += len(f.draw.indices)
			ccount += len(f.draw.commands)
		}

		resize(&state.vertices, vcount)
		resize(&state.indices, icount)
		resize(&state.commands, ccount)

		vi := 0
		ii := 0
		ci := 0

		// The main frame.
		for vertex in dl.vertices {
			packed := GUI.pack_vertex(vertex)
			mem.copy_non_overlapping(&state.vertices[vi], &packed, size_of(Core.UI_Draw_Vertex))
			vi += 1
		}
		if len(dl.indices) > 0 {
			copy(state.indices[:len(dl.indices)], dl.indices[:])
		}
		ii = len(dl.indices)
		for cmd in dl.commands {
			state.commands[ci] = bf_ui_draw_command(cmd, 0, {})
			ci += 1
		}

		// The floating panels, on top of the main frame.
		for f in floats {
			vbase := vi
			ibase := ii
			off := GUI.Vec2{f.pos.x * state.scale, f.pos.y * state.scale}

			for vertex in f.draw.vertices {
				packed := GUI.pack_vertex(vertex)
				dst := &state.vertices[vi]
				mem.copy_non_overlapping(dst, &packed, size_of(Core.UI_Draw_Vertex))
				dst.pos[0] += off.x
				dst.pos[1] += off.y
				vi += 1
			}
			for index in f.draw.indices {
				state.indices[ii] = index + u32(vbase)
				ii += 1
			}
			for cmd in f.draw.commands {
				state.commands[ci] = bf_ui_draw_command(cmd, u32(ibase), off)
				ci += 1
			}
		}

		state.last_revision    = dl.revision
		state.last_width       = state.width
		state.last_height      = state.height
		state.last_scale       = state.scale
		state.last_float_count = len(floats)
		state.has_last         = true
	}

	state.submit_count += 1
	if state.service == nil || state.service.submit == nil {
		state.submit_ok_last = false
		return
	}

	frame := Core.UI_Draw_Frame {
		viewport_width  = state.width,
		viewport_height = state.height,
		scale           = state.scale,
		revision        = dl.revision,
		vertices        = len(state.vertices) > 0 ? raw_data(state.vertices) : nil,
		vertex_count    = u32(len(state.vertices)),
		indices         = len(state.indices) > 0 ? raw_data(state.indices) : nil,
		index_count     = u32(len(state.indices)),
		commands        = len(state.commands) > 0 ? raw_data(state.commands) : nil,
		command_count   = u32(len(state.commands)),
		// A dirty-rect repaint is only safe for the single main list; a float
		// can move, so partial is disabled when any float is composited.
		partial         = dl.partial && len(floats) == 0,
		dirty_rect      = {dl.dirty_rect.x, dl.dirty_rect.y, dl.dirty_rect.w, dl.dirty_rect.h},
	}

	state.submit_ok_last = state.service.submit(state.service.instance, &frame)
	if !state.submit_ok_last {
		log.warn("[BF_UI] BF_GPU.UI rejected the UI frame")
	}
}

bf_ui_backend_submit_target :: proc(ctx: rawptr, dl: ^GUI.Draw_List, window: rawptr) {
	// The CalcUI callback form; the frame path calls
	// bf_ui_backend_submit_target_draw with the panel's exact size.
	state := cast(^BF_UI_Backend)ctx
	if state == nil do return
	_ = bf_ui_backend_submit_target_draw(state, dl, window, state.width, state.height, 1)
}

// bf_ui_backend_submit_target_draw packs one torn-out panel's draw list and
// hands it to BF_GPU, which owns that window's swapchain. The list is in
// panel-local pixels at the main GUI scale; `content_scale` rescales it to the
// popup window's display density. The rect is copied without an offset.
bf_ui_backend_submit_target_draw :: proc(
	state: ^BF_UI_Backend,
	dl: ^GUI.Draw_List,
	window: rawptr,
	width, height: i32,
	content_scale: f32 = 1,
) -> bool {
	if state == nil || dl == nil || window == nil do return false
	if state.service == nil || state.service.target_submit == nil do return false
	scale := content_scale
	if !(scale > 0) do scale = 1

	resize(&state.target_vertices, len(dl.vertices))
	resize(&state.target_indices, len(dl.indices))
	resize(&state.target_commands, len(dl.commands))

	for vertex, i in dl.vertices {
		packed := GUI.pack_vertex(vertex)
		if scale != 1 {
			packed.pos[0] *= scale
			packed.pos[1] *= scale
		}
		mem.copy_non_overlapping(&state.target_vertices[i], &packed, size_of(Core.UI_Draw_Vertex))
	}
	if len(dl.indices) > 0 {
		copy(state.target_indices[:], dl.indices[:])
	}
	for cmd, i in dl.commands {
		state.target_commands[i] = bf_ui_draw_command(cmd, 0, {}, scale)
	}

	frame := Core.UI_Draw_Frame {
		viewport_width  = width,
		viewport_height = height,
		scale           = 1,
		revision        = dl.revision,
		vertices        = len(state.target_vertices) > 0 ? raw_data(state.target_vertices) : nil,
		vertex_count    = u32(len(state.target_vertices)),
		indices         = len(state.target_indices) > 0 ? raw_data(state.target_indices) : nil,
		index_count     = u32(len(state.target_indices)),
		commands        = len(state.target_commands) > 0 ? raw_data(state.target_commands) : nil,
		command_count   = u32(len(state.target_commands)),
	}
	return state.service.target_submit(state.service.instance, window, &frame)
}

bf_ui_backend_memory_stats :: proc(ctx: rawptr) -> GUI.GPU_Memory_Stats {
	state := cast(^BF_UI_Backend)ctx
	if state == nil do return {}
	return GUI.GPU_Memory_Stats {
		vertex_bytes = len(state.vertices) * size_of(Core.UI_Draw_Vertex),
		index_bytes  = len(state.indices) * size_of(u32),
	}
}
