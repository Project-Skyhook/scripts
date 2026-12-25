"scripts/resource/ui/menus/R5R/panels/map.res"
{
	"PickerFrame"
	{
		"ControlName"			"RuiPanel"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"1"
		"wide"					"488"
		"tall"					"726"
		"visible"				"1"
		"rui"					"ui/cm_map_picker_frame.rpak"

		ruiArgs
		{
			titleText			"SELECT MAP"
			subtitleText		"CHOOSE ARENA FOR THIS MATCH  //  ESC TO CLOSE"
		}
	}

	"MapList"
	{
		"ControlName"				"GridButtonListPanel"
		"xpos"						"-12"
		"ypos"						"-64"
		"zpos"						"5"
		"columns"					"2"
		"rows"						"5"
		"buttonSpacing"				"10"
		"scrollbarSpacing"			"6"
		"scrollbarOnLeft"			"0"
		"setUnusedScrollbarInvisible" "1"
		"visible"					"1"
		"tabPosition"				"1"
		"selectOnDpadNav"			"1"

		ButtonSettings
		{
			rui						"ui/cm_map_card.rpak"
			clipRui					1
			wide					220
			tall					122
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
