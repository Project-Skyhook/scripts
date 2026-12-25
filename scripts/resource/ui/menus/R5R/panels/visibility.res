"scripts/resource/ui/menus/R5R/panels/visibility.res"
{
	"PickerFrame"
	{
		"ControlName"			"RuiPanel"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"1"
		"wide"					"440"
		"tall"					"248"
		"visible"				"1"
		"rui"					"ui/cm_vis_picker_frame.rpak"

		ruiArgs
		{
			titleText			"SELECT VISIBILITY"
			subtitleText		"WHO CAN DISCOVER AND JOIN YOUR SERVER"
		}
	}

	"VisList"
	{
		"ControlName"				"GridButtonListPanel"
		"xpos"						"-14"
		"ypos"						"-66"
		"zpos"						"5"
		"columns"					"1"
		"rows"						"3"
		"buttonSpacing"				"8"
		"scrollbarSpacing"			"0"
		"scrollbarOnLeft"			"0"
		"setUnusedScrollbarInvisible" "1"
		"visible"					"1"
		"tabPosition"				"1"
		"selectOnDpadNav"			"1"

		ButtonSettings
		{
			rui						"ui/cm_picker_item.rpak"
			clipRui					1
			wide					412
			tall					46
			cursorVelocityModifier	0.7
			rightClickEvents		0
			doubleClickEvents		0
			sound_focus				"UI_Menu_Focus_Small"
			sound_accept			""
			sound_deny				""
		}

		"pin_to_sibling"			"PickerFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}
}
