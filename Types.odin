// Engine/src/Modules/BF_UI/Types.odin
//
// ABI types shared by the BF_UI service and its consumers. BF_UI owns no
// widget, layout or draw code: CalcUI's retained tree is adapted and its draw
// list forwarded to BF_GPU. The service ABI itself lives in Core/ui_service.odin.
package BF_UI

import Core "../../Core"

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
