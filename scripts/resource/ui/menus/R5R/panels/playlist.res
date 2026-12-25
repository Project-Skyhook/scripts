"scripts/resource/ui/menus/R5R/panels/playlist.res"
{
	"PickerFrame"
	{
		"ControlName"			"RuiPanel"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"1"
		"wide"					"440"
		"tall"					"494"
		"visible"				"1"
		"rui"					"ui/cm_picker_frame.rpak"

		ruiArgs
		{
			titleText			"SELECT GAMEMODE"
			subtitleText		"CHOOSE PLAYLIST AND RULESET  //  ESC TO CLOSE"
		}
	}

	"PlaylistList"
	{
		"ControlName"				"GridButtonListPanel"
		"xpos"						"-12"
		"ypos"						"-64"
		"zpos"						"5"
		"columns"					"1"
		"rows"						"8"
		"buttonSpacing"				"6"
		"scrollbarSpacing"			"6"
		"scrollbarOnLeft"			"0"
		"setUnusedScrollbarInvisible" "1"
		"visible"					"1"
		"tabPosition"				"1"
		"selectOnDpadNav"			"1"

		ButtonSettings
		{
			rui						"ui/cm_picker_item.rpak"
			clipRui					1
			wide					402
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
