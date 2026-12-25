"scripts/resource/ui/menus/R5R/privatematch.res"
{
	"DarkenBackground"
	{
		"ControlName"			"Label"
		"xpos"					"0"
		"ypos"					"0"
		"wide"					"%100"
		"tall"					"%100"
		"labelText"				""
		"bgcolor_override"		"0 0 0 0"
		"visible"				"1"
		"paintbackground"		"0"
	}

	"CreateMatchFrame"
	{
		"ControlName"			"RuiPanel"
		"wide"					"1920"
		"tall"					"997"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"1"
		"visible"				"1"
		"rui"					"ui/cm_frame.rpak"

		ruiArgs
		{
			isHost				1
			visHintText			"Listed in the public server browser for everyone."
			statusText			"CONFIGURE MATCH SETTINGS  //  CLICK MAP OR GAMEMODE TO CUSTOMIZE"
		}

		"pin_to_sibling"		"DarkenBackground"
		"pin_corner_to_sibling"	"TOP"
		"pin_to_sibling_corner"	"TOP"
	}

	// ---- Top-Left Interactive Hero Map Card (x=120..620, y=42..258 — clicks toggle 2-col Map Grid!) ----
	"ServerMapImg"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"CreateServerUI"
		"wide"						"500"
		"tall"						"216"
		"xpos"						"-120"
		"ypos"						"-42"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_map_preview.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				"Skyhook Season 3 Server"
			mapName					"Worlds Edge"
			playlistName			"SURVIVAL"
			modeColorType			0
			visibilityName			"PUBLIC"
			visMode					2
			isFocused				0
			isActive				0
		}

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// ---- Inline Server Name TextEntry (inside recessed box x=140..600, y=350..390) ----
	"InputServerName"
	{
		"ControlName"			"TextEntry"
		"classname"				"CreateServerUI"
		"wide"					"438"
		"tall"					"30"
		"xpos"					"-152"
		"ypos"					"-355"
		"zpos"					"70"
		"allowRightClickMenu"	"0"
		"allowSpecialCharacters" "0"
		"unicode"				"0"
		"visible"				"1"
		"enabled"				"1"
		"textHidden"			"0"
		"editable"				"1"
		"maxchars"				"64"
		"textAlignment"			"west"
		"ruiFont"				"TitleRegularFont"
		"ruiFontHeight"			"18"
		"ruiMinFontHeight"		"14"
		"bgcolor_override"		"0 0 0 0"
		"fgcolor_override"		"244 246 248 255"

		"pin_to_sibling"		"CreateMatchFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	// ---- Inline Server Description TextEntry (inside recessed box x=140..600, y=426..466) ----
	"InputServerDesc"
	{
		"ControlName"			"TextEntry"
		"classname"				"CreateServerUI"
		"wide"					"438"
		"tall"					"30"
		"xpos"					"-152"
		"ypos"					"-431"
		"zpos"					"70"
		"allowRightClickMenu"	"0"
		"allowSpecialCharacters" "0"
		"unicode"				"0"
		"visible"				"1"
		"enabled"				"1"
		"textHidden"			"0"
		"editable"				"1"
		"maxchars"				"128"
		"textAlignment"			"west"
		"ruiFont"				"TitleRegularFont"
		"ruiFontHeight"			"17"
		"ruiMinFontHeight"		"14"
		"bgcolor_override"		"0 0 0 0"
		"fgcolor_override"		"218 222 228 255"

		"pin_to_sibling"		"CreateMatchFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	// ---- Gamemode / Playlist Selector Row (x=140..600, y=484..546) ----
	"BtnPlaylist"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"CreateServerUI"
		"wide"						"460"
		"tall"						"62"
		"xpos"						"-140"
		"ypos"						"-484"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_setting_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			labelText				"GAMEMODE / PLAYLIST"
			valueText				"Survival"
			modeColorType			0
			isFocused				0
			isActive				0
		}

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// ---- 1-Click Inline Visibility Pills (3 x 148x38 across x=140..600, y=582) ----
	"BtnVisPublic"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"CreateServerUI"
		"scriptID"					"2"
		"wide"						"148"
		"tall"						"38"
		"xpos"						"-140"
		"ypos"						"-582"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_vis_pill.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"PUBLIC"
			dotType					2
			isSelected				1
			isFocused				0
		}

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnVisFriends"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"CreateServerUI"
		"scriptID"					"1"
		"wide"						"148"
		"tall"						"38"
		"xpos"						"-296"
		"ypos"						"-582"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_vis_pill.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"FRIENDS"
			dotType					1
			isSelected				0
			isFocused				0
		}

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnVisOffline"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"CreateServerUI"
		"scriptID"					"0"
		"wide"						"148"
		"tall"						"38"
		"xpos"						"-452"
		"ypos"						"-582"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_vis_pill.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"OFFLINE"
			dotType					0
			isSelected				0
			isFocused				0
		}

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// ---- Bottom-Left Launch Row: START MATCH (356x72) + STEAM INVITE (132x72) ----
	"BtnStartGame"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"CreateServerUI"
		"wide"						"356"
		"tall"						"72"
		"xpos"						"-120"
		"ypos"						"-696"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_start_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"START MATCH"
			isFocused				0
		}

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnInviteSteam"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"CreateServerUI"
		"wide"						"132"
		"tall"						"72"
		"xpos"						"-488"
		"ypos"						"-696"
		"zpos"						"10"
		"visible"					"1"
		"enabled"					"1"
		"rui"						"ui/cm_invite_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"+ INVITE"
			isFocused				0
		}

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// ---- Visual 2-Column Map Art Grid Drawer (x=640..1128, y=42..768 — clear of Wraith!) ----
	"R5RMapPanel"
	{
		"ControlName"				"CNestedPanel"
		"xpos"						"-640"
		"ypos"						"-42"
		"wide"						"488"
		"tall"						"726"
		"visible"					"0"
		"controlSettingsFile"		"scripts/resource/ui/menus/R5R/panels/map.res"
		"zpos"						"35"

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// ---- Color-Coded Gamemode / Playlist Drawer (x=640..1080, y=274..768) ----
	"R5RPlaylistPanel"
	{
		"ControlName"				"CNestedPanel"
		"xpos"						"-640"
		"ypos"						"-274"
		"wide"						"440"
		"tall"						"494"
		"visible"					"0"
		"controlSettingsFile"		"scripts/resource/ui/menus/R5R/panels/playlist.res"
		"zpos"						"35"

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// Hidden legacy panels/stubs kept for menu_lobby.nut compatibility
	"R5RVisPanel"
	{
		"ControlName"				"CNestedPanel"
		"xpos"						"-640"
		"ypos"						"-274"
		"wide"						"440"
		"tall"						"248"
		"visible"					"0"
		"controlSettingsFile"		"scripts/resource/ui/menus/R5R/panels/visibility.res"
		"zpos"						"35"

		"pin_to_sibling"			"CreateMatchFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"PlayerList"                 { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"HostSettingUpGamePanel"     { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"HostSettingUpGamePanelText" { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"PlayersListTop"             { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"CurrentPlayersText"         { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"MapServerNameInfoEdit"      { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"PlaylistInfoEdit"           { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
	"VisInfoEdit"                { "ControlName" "Label" "visible" "0" "wide" "1" "tall" "1" "labelText" "" }
}
