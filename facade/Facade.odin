// Compile-time facade over CalcUI's GUI API for consumers that are separate
// DLLs (BF_Editor, its extensions). It reflects the GUI surface those consumers
// use so CalcUI GUI imports live only under BF_UI. CalcUI's NodeGraph package is
// deliberately not reflected here: graph tools import it directly.
package bf_ui_facade

import CGUI "../CalcUI/src/GUI"

GUI :: CGUI.GUI
Widget_ID :: CGUI.Widget_ID
Vec2 :: CGUI.Vec2
Vec3 :: CGUI.Vec3
RGBA :: CGUI.RGBA
Colour :: CGUI.Colour
Style :: CGUI.Style
Text_Style :: CGUI.Text_Style
Base_Opts :: CGUI.Base_Opts
Box_Opts :: CGUI.Box_Opts
Label_Opts :: CGUI.Label_Opts
Button_Opts :: CGUI.Button_Opts
Check_Box_Opts :: CGUI.Check_Box_Opts

Make_HBox :: CGUI.Make_HBox
Make_VBox :: CGUI.Make_VBox
Make_Label :: CGUI.Make_Label
Make_Button :: CGUI.Make_Button
Make_Check_Box :: CGUI.Make_Check_Box
Widget_Get :: CGUI.Widget_Get
Widget_Set_Enabled :: CGUI.Widget_Set_Enabled
check_box_set :: CGUI.check_box_set
check_box_is_on :: CGUI.check_box_is_on
