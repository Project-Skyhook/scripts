"scripts/resource/ui/menus/R5R/panels/serverdesc.res"
{
	"ScreenBlur"
	{
		"ControlName"			"RuiPanel"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"48"
		"wide"					"%100"
		"tall"					"%100"
		"visible"				"1"
		"rui"					"ui/screen_blur.rpak"
	}

	"ModalFrame"
	{
		"ControlName"			"RuiPanel"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"50"
		"wide"					"1920"
		"tall"					"1080"
		"visible"				"1"
		"rui"					"ui/cm_modal_frame.rpak"

		ruiArgs
		{
			titleText			"SET SERVER DESCRIPTION"
			subtitleText		"Describe rules, region, or Discord info for joining players."
		}
	}

	"BtnServerDesc"
	{
		"ControlName"			"TextEntry"
		"wide"					"800"
		"tall"					"48"
		"xpos"					"-560"
		"ypos"					"-500"
		"zpos"					"70"
		"allowRightClickMenu"	"0"
		"allowSpecialCharacters" "0"
		"unicode"				"0"
		"visible"				"1"
		"enabled"				"1"
		"textHidden"			"0"
		"editable"				"1"
		"maxchars"				"140"
		"textAlignment"			"west"
		"ruiFont"				"TitleRegularFont"
		"ruiFontHeight"			"20"
		"ruiMinFontHeight"		"16"
		"bgcolor_override"		"28 30 33 235"
		"fgcolor_override"		"245 247 250 255"

		"pin_to_sibling"		"ModalFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	"BtnSaveDesc"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"240"
		"tall"						"48"
		"xpos"						"-840"
		"ypos"						"-610"
		"zpos"						"72"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"SAVE DESCRIPTION"
			isAccent				1
			isFocused				0
		}

		"pin_to_sibling"			"ModalFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}
}
