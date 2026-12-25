scripts/resource/ui/menus/R5R/panels/serverbrowser.res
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

	"ScreenBlur"
	{
		"ControlName"			"RuiPanel"
		"wide"					"%100"
		"tall"					"%100"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"0"
		"visible"				"1"
		"rui"					"ui/screen_blur.rpak"
	}

	"BrowserFrame"
	{
		"ControlName"			"RuiPanel"
		"wide"					"1920"
		"tall"					"997"
		"xpos"					"0"
		"ypos"					"0"
		"zpos"					"1"
		"visible"				"1"
		"rui"					"ui/sb_browser_frame.rpak"

		ruiArgs
		{
			statusSummary		"0 SERVERS  ·  0 PLAYERS"
			selectedServerName	""
			currentPage			0
			totalPages			0
			noServers			0
			emptyTitle			"NO SERVERS FOUND"
			emptySubtitle		"Clear your search or filters, or click Refresh to check again."
		}

		"pin_to_sibling"		"DarkenBackground"
		"pin_corner_to_sibling"	"TOP"
		"pin_to_sibling_corner"	"TOP"
	}

	// =========================================================================
	// Top Category Sub-Tabs (Uniform 128x34 matching sb_tab_button 136x36 ratio)
	// =========================================================================
	"TabAll"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBTabs"
		"scriptID"					"0"
		"wide"						"128"
		"tall"						"34"
		"xpos"						"-140"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_tab_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"ALL SERVERS"
			isSelected				1
			isFocused				0
			hasIndicator			0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"TabBR"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBTabs"
		"scriptID"					"1"
		"wide"						"128"
		"tall"						"34"
		"xpos"						"-274"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_tab_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"BATTLE ROYALE"
			isSelected				0
			isFocused				0
			hasIndicator			0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"TabTDM"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBTabs"
		"scriptID"					"2"
		"wide"						"128"
		"tall"						"34"
		"xpos"						"-408"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_tab_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"TDM / ARENAS"
			isSelected				0
			isFocused				0
			hasIndicator			0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"TabRanked"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBTabs"
		"scriptID"					"3"
		"wide"						"128"
		"tall"						"34"
		"xpos"						"-542"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_tab_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"RANKED"
			isSelected				0
			isFocused				0
			hasIndicator			0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"TabLTM"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBTabs"
		"scriptID"					"4"
		"wide"						"128"
		"tall"						"34"
		"xpos"						"-676"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_tab_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"LTM"
			isSelected				0
			isFocused				0
			hasIndicator			0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"TabFav"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBTabs"
		"scriptID"					"5"
		"wide"						"128"
		"tall"						"34"
		"xpos"						"-810"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_tab_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"FAVORITES (0)"
			isSelected				0
			isFocused				0
			hasIndicator			0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"TabFriends"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBTabs"
		"scriptID"					"6"
		"wide"						"128"
		"tall"						"34"
		"xpos"						"-944"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_tab_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"FRIENDS (0)"
			isSelected				0
			isFocused				0
			hasIndicator			0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// =========================================================================
	// Top-Right Search + Refresh + Collapsible Filters Toggle
	// =========================================================================
	"BtnFilterServers"
	{
		"ControlName"			"TextEntry"
		"wide"					"310"
		"tall"					"28"
		"xpos"					"-1172"
		"ypos"					"-32"
		"zpos"					"70"
		"allowRightClickMenu"	"0"
		"allowSpecialCharacters" "0"
		"unicode"				"0"
		"visible"				"1"
		"enabled"				"1"
		"textHidden"			"0"
		"editable"				"1"
		"maxchars"				"100"
		"textAlignment"			"west"
		"ruiFont"				"TitleRegularFont"
		"ruiFontHeight"			"18"
		"ruiMinFontHeight"		"14"
		"bgcolor_override"		"0 0 0 0"
		"fgcolor_override"		"240 242 245 255"

		"pin_to_sibling"		"BrowserFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	"RefreshServers"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"136"
		"tall"						"34"
		"xpos"						"-1498"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"REFRESH"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnToggleFilters"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"136"
		"tall"						"34"
		"xpos"						"-1644"
		"ypos"						"-29"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"FILTERS  v"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// =========================================================================
	// Collapsible Browse Filter Strip (y=84..130, uniform 144x36 4:1 buttons)
	// =========================================================================
	"FilterBarPanel"
	{
		"ControlName"			"RuiPanel"
		"wide"					"1640"
		"tall"					"46"
		"xpos"					"-140"
		"ypos"					"-84"
		"zpos"					"8"
		"visible"				"0"
		"rui"					"ui/sb_filter_bar.rpak"

		ruiArgs
		{
			matchingText		"0 MATCHING"
		}

		"pin_to_sibling"		"BrowserFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	"BtnFilterMap"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBBrowseFilterCtrl"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-16"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"MAP: ALL MAPS"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"FilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnFilterPing"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBBrowseFilterCtrl"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-170"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"PING: ANY"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"FilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnFilterNotFull"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBBrowseFilterCtrl"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-324"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"[ ] NOT FULL"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"FilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnFilterHasPlayers"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBBrowseFilterCtrl"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-478"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"[ ] HAS PLAYERS"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"FilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnFilterWithFriends"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBBrowseFilterCtrl"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-632"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"[ ] WITH FRIENDS"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"FilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnFilterClear"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBBrowseFilterCtrl"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-1480"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"CLEAR FILTERS"
			isAccent				1
			isFocused				0
		}

		"pin_to_sibling"			"FilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// =========================================================================
	// Friends Tab Sub-Filter Strip (y=84..130, uniform 144x36 4:1 buttons)
	// =========================================================================
	"FriendsFilterBarPanel"
	{
		"ControlName"			"RuiPanel"
		"wide"					"1640"
		"tall"					"46"
		"xpos"					"-140"
		"ypos"					"-84"
		"zpos"					"8"
		"visible"				"0"
		"rui"					"ui/sb_filter_bar.rpak"

		ruiArgs
		{
			matchingText		"0 FRIENDS ONLINE"
		}

		"pin_to_sibling"		"BrowserFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	"BtnFriendFilterAll"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBFriendFilterCtrl"
		"scriptID"					"0"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-16"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"ALL (0)"
			isAccent				1
			isFocused				0
		}

		"pin_to_sibling"			"FriendsFilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnFriendFilterMatch"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBFriendFilterCtrl"
		"scriptID"					"1"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-170"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"IN MATCH (0)"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"FriendsFilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnFriendFilterLobby"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"SBFriendFilterCtrl"
		"scriptID"					"2"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-324"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"IN LOBBY (0)"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"FriendsFilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnInviteFriends"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-1480"
		"ypos"						"-5"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"14"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"+ INVITE LOBBY"
			isAccent				1
			isFocused				0
		}

		"pin_to_sibling"			"FriendsFilterBarPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// =========================================================================
	// Floating Column Header (dynamically shifted by Squirrel)
	// =========================================================================
	"ColHeaderPanel"
	{
		"ControlName"			"RuiPanel"
		"wide"					"1640"
		"tall"					"30"
		"xpos"					"-140"
		"ypos"					"-84"
		"zpos"					"6"
		"visible"				"1"
		"rui"					"ui/sb_col_header.rpak"

		ruiArgs
		{
			isFriendsMode		0
		}

		"pin_to_sibling"		"BrowserFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	// =========================================================================
	// Inline Accordion Expanded Drawer + Favorite Button
	// =========================================================================
	"ServerExpandedPanel"
	{
		"ControlName"			"RuiPanel"
		"wide"					"1640"
		"tall"					"176"
		"xpos"					"-140"
		"ypos"					"-164"
		"zpos"					"9"
		"visible"				"0"
		"rui"					"ui/sb_server_expanded.rpak"

		ruiArgs
		{
			description			""
			telemetryText		""
			playlist			""
			mapName				""
			currentPlayers		0
			maxPlayers			60
			friendCount			0
			friendNames			""
		}

		"pin_to_sibling"		"BrowserFrame"
		"pin_corner_to_sibling"	"TOP_LEFT"
		"pin_to_sibling_corner"	"TOP_LEFT"
	}

	"BtnExpandedFav"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-716"
		"ypos"						"-122"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"16"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"+ FAVORITE"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"ServerExpandedPanel"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// =========================================================================
	// 10 Full-Width Accordion Server Rows (1640 x 46)
	// =========================================================================
	"ServerButton0"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"0"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-118"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton1"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"1"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-168"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton2"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"2"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-218"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton3"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"3"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-268"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton4"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"4"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-318"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton5"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"5"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-368"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton6"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"6"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-418"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton7"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"7"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-468"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton8"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"8"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-518"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ServerButton9"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"ServBtn"
		"scriptID"					"9"
		"wide"						"1640"
		"tall"						"46"
		"xpos"						"-140"
		"ypos"						"-568"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_server_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			serverName				""
			playlist				""
			modeColorType			0
			descSnippet				""
			mapName					""
			regionTag				""
			pingMs					-1
			pingText				"--"
			currentPlayers			0
			maxPlayers				60
			friendCount				0
			isExpanded				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// =========================================================================
	// 12 Full-Width Steam Friends Rows (1640 x 50, visible on FRIENDS tab)
	// =========================================================================
	"FriendButton0"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"0"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-174"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton1"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"1"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-228"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton2"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"2"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-282"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton3"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"3"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-336"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton4"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"4"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-390"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton5"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"5"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-444"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton6"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"6"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-498"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton7"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"7"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-552"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton8"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"8"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-606"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton9"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"9"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-660"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton10"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"10"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-714"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				1
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"FriendButton11"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"classname"					"FriendBtn"
		"scriptID"					"11"
		"wide"						"1640"
		"tall"						"50"
		"xpos"						"-140"
		"ypos"						"-768"
		"visible"					"0"
		"enabled"					"1"
		"zpos"						"10"
		"rui"						"ui/sb_friend_row.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			friendName				""
			statusText				""
			serverName				""
			playlist				""
			mapName					""
			actionText				""
			inServer				0
			canJoin					0
			isSelected				0
			isEvenRow				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	// =========================================================================
	// Full-Width Bottom Action Bar Controls (y=921..997)
	// =========================================================================
	"BtnServerListLeftArrow"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-444"
		"ypos"						"-941"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"<  PREV"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"BtnServerListRightArrow"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"144"
		"tall"						"36"
		"xpos"						"-714"
		"ypos"						"-941"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_nav_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"NEXT  >"
			isAccent				0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}

	"ConnectButton"
	{
		"ControlName"				"RuiButton"
		"style"						"RuiButton"
		"wide"						"256"
		"tall"						"50"
		"xpos"						"-1524"
		"ypos"						"-934"
		"visible"					"1"
		"enabled"					"1"
		"zpos"						"12"
		"rui"						"ui/sb_connect_button.rpak"
		"cursorVelocityModifier"	"0.7"

		ruiArgs
		{
			buttonText				"SELECT SERVER"
			hasSelection			0
			isFocused				0
		}

		"pin_to_sibling"			"BrowserFrame"
		"pin_corner_to_sibling"		"TOP_LEFT"
		"pin_to_sibling_corner"		"TOP_LEFT"
	}
}
