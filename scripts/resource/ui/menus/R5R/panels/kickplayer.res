"scripts/resource/ui/menus/R5R/panels/kickplayer.res"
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
			titleText			"PLAYER MODERATION"
			subtitleText		"Choose an action for this player."
		}
	}

	"SetPlayerKickMessage"
	{
		"ControlName"			"Label"
		"visible"				"0"
		"wide"					"1"
		"tall"					"1"
		"labelText"				""
	}

	"BtnKick"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"scriptID"					"0"
		"wide"						"220"
		"tall"						"48"
		"xpos"						"-610"
		"ypos"						"-590"
		"zpos"						"72"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"KICK PLAYER"
			isAccent				1
			isFocused				0
		}

		"pin_to_sibling"			"ModalFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnBan"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"scriptID"					"1"
		"wide"						"220"
		"tall"						"48"
		"xpos"						"-850"
		"ypos"						"-590"
		"zpos"						"72"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"BAN PLAYER"
			isAccent				1
			isFocused				0
		}

		"pin_to_sibling"			"ModalFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnCancel"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"220"
		"tall"						"48"
		"xpos"						"-1090"
		"ypos"						"-590"
		"zpos"						"72"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"CANCEL"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"ModalFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}
}
