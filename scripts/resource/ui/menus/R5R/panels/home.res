"scripts/resource/ui/menus/R5R/panels/home.res"
{
	"DarkenBackground"
	{
		"ControlName"			"Label"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"0"
		"wide"					"%100"
		"tall"					"%100"
		"labelText"				""
		"bgcolor_override"		"0 0 0 0"
		"visible"				"1"
		"paintbackground"		"0"
	}

	"HomeBackground"
	{
		"ControlName"			"RuiPanel"
		"wide"					"500"
		"tall"					"860"
		"xpos"					"-48"
		"ypos"					"-24"
		"zpos"					"1"
		"visible"				"1"
		"rui"					"ui/home_panel.rpak"

		ruiArgs
		{
			titleText			"SKYHOOK"
			subtitleText		"APEX LEGENDS SEASON 3 MODDED CLIENT"
			welcomeHeader		"WELCOME TO SKYHOOK"
			infoBody			"Host custom matches, browse community servers, and run custom mods, scripts, maps, weapons, and gamemodes on Season 3 Apex Legends."
			playerName			"Operator"
			versionText			"SKYHOOK"
		}

		"pin_to_sibling"		"DarkenBackground"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	"BtnHomeBrowse"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"452"
		"tall"						"70"
		"xpos"						"-24"
		"ypos"						"-540"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_start_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"BROWSE SERVERS"
			isFocused				0
		}

		"pin_to_sibling"			"HomeBackground"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnHomeCreate"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"452"
		"tall"						"48"
		"xpos"						"-24"
		"ypos"						"-624"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"CREATE MATCH"
			isAccent				1
			isFocused				0
		}

		"pin_to_sibling"			"HomeBackground"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnHomeSettings"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"452"
		"tall"						"48"
		"xpos"						"-24"
		"ypos"						"-684"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"SETTINGS"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"HomeBackground"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"InPlayersLobby"
	{
		"ControlName"			"RuiPanel"
		"wide"					"360"
		"tall"					"56"
		"xpos"					"-48"
		"ypos"					"-24"
		"zpos"					"5"
		"visible"				"0"
		"rui"					"ui/home_lobby_badge.rpak"

		ruiArgs
		{
			lobbyText			"IN HOST'S LOBBY"
		}

		"pin_to_sibling"		"DarkenBackground"
		"pin_corner_to_sibling"	"TOP_RIGHT"
		"pin_to_sibling_corner"	"TOP_RIGHT"
	}

	SelfButton
	{
		ControlName				RuiButton
		wide					340
		tall					88
		xpos					0
		ypos					-70
		rui						"ui/lobby_friend_button.rpak"
		labelText				""
		visible					1
		cursorVelocityModifier	0.7
		scriptID				-1
		rightClickEvents		0
		tabPosition				1

		proportionalToParent	1

		ruiArgs
		{
			canViewStats 0
			isLeader 1
		}

		pin_to_sibling			DarkenBackground
		pin_corner_to_sibling	TOP
		pin_to_sibling_corner	TOP
	}

	// Hidden compatibility stubs
	"VersionNumber"      { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"InPlayersLobbyText" { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
}
