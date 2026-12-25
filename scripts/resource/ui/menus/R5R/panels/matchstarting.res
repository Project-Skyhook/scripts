"scripts/resource/ui/menus/R5R/panels/matchstarting.res"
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
			titleText			"MATCH STARTING IN 5"
			subtitleText		"Preparing server..."
		}
	}

	"MapAndGamemode" { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"Timer"          { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
}
