#base "HudWeapons.res"
#base "MPPrematch.res"
#base "HUDDev.res"
#base "HudDeathRecap.res"
#base "DebugOverlays.res"

Resource/UI/HudScripted_mp.res
{
	Screen
	{
		ControlName		ImagePanel
		wide			%100
		tall			%100
		visible			1
		scaleImage		1
		fillColor		"0 0 0 0"
		drawColor		"0 0 0 0"
	}

	SafeArea
	{
		ControlName		ImagePanel
		wide			%90
		tall			%70
		visible			1
		scaleImage		1
		fillColor		"0 0 0 0"
		drawColor		"0 0 0 0"

		pin_to_sibling				Screen
		pin_corner_to_sibling		CENTER
		pin_to_sibling_corner		CENTER
	}

	SafeAreaCenter
	{
		ControlName		ImagePanel
		wide			%90
		tall			%90
		visible			1
		scaleImage		1
		fillColor		"0 0 0 0"
		drawColor		"0 0 0 0"

		pin_to_sibling				Screen
		pin_corner_to_sibling		CENTER
		pin_to_sibling_corner		CENTER
	}

	Scoreboard
	{
		ControlName			CNestedPanel
		xpos				0
		ypos				0
		wide				%100
		tall				%100
		visible				0

		zpos				4000

		controlSettingsFile	"resource/UI/HudScoreboard.res"
	}

	OutOfBoundsWarning_Anchor
	{
		ControlName				Label
		xpos					c-2
		ypos					c-45
		wide					4
		tall					4
		visible					0
		enabled					1
		labelText				""
		textAlignment			center
		fgcolor_override 		"255 255 0 255"
		font					Default_34_ShadowGlow
	}

	OutOfBoundsWarning_Message
	{
		ControlName				Label
		xpos					0
		ypos					0
		wide					674
		tall					45
		visible					0
		enabled					1
		auto_wide_tocontents	1
		labelText				"#OUT_OF_BOUNDS_WARNING"
		textAlignment			center
		fgcolor_override 		"255 255 0 255"
		bgcolor_override 		"0 0 0 200"
		font					Default_34_ShadowGlow

		pin_to_sibling			OutOfBoundsWarning_Anchor
		pin_corner_to_sibling	TOP
		pin_to_sibling_corner	BOTTOM
	}

	OutOfBoundsWarning_Timer
	{
		ControlName				Label
		xpos					0
		ypos					0
		wide					674
		tall					45
		visible					0
		enabled					1
		auto_wide_tocontents	1
		labelText				":00"
		textAlignment			center
		fgcolor_override 		"255 255 0 255"
		bgcolor_override 		"0 0 0 200"
		font					Default_34_ShadowGlow

		pin_to_sibling			OutOfBoundsWarning_Message
		pin_corner_to_sibling	TOP
		pin_to_sibling_corner	BOTTOM
	}

	ShoutOutAnchor
	{
		ControlName		ImagePanel
		xpos			c-0
		ypos			c-405
		wide			0
		tall			0
		visible			1
		scaleImage		1

		zpos			5
	}

	EventNotification
	{
		ControlName				Label
		xpos					0
		ypos					150
		wide					899
		tall					67
		visible					0
		font					Default_27_ShadowGlow
		labelText				"Something is going on!"
		textAlignment			center
		auto_wide_tocontents	1
		fgcolor_override 		"255 255 255 255"
		allCaps					1

		zpos			1000

		pin_to_sibling				ShoutOutAnchor
		pin_corner_to_sibling		CENTER
		pin_to_sibling_corner		CENTER
	}

	IngameTextChat
	{
		ControlName				CBaseHudChat
		InheritProperties		ChatBox

		destination				"match"

		visible 				0

		pin_to_sibling			Screen
		pin_corner_to_sibling	TOP_LEFT
		pin_to_sibling_corner	TOP_LEFT
		xpos					-48 [$PC]
		xpos					%-5 [!$PC]
		ypos					-512
		zpos                    9999
	}

    AccessibilityHint
    {
        ControlName             RuiPanel
        classname               "MenuButton"
        ypos                    12
        wide                    300
        tall                    40
        visible                 0

        rui                     "ui/s25/accessibility_hint.rpak"

        ruiArgs
        {
            buttonText          "#INGAME_ACCESSIBILITY_CHAT_HINT" [!$PC]
            buttonText          "#INGAME_ACCESSIBILITY_CHAT_HINT_PC" [$PC] // controller chat option only on console
            buttonTextPC        "#INGAME_ACCESSIBILITY_CHAT_HINT_PC"
        }

        pin_to_sibling			IngameTextChat
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	BOTTOM_LEFT
    }

	HudCheaterMessage
	{
		ControlName			Label
		font				Default_34_ShadowGlow
		labelText			"#FAIRFIGHT_CHEATER"
		visible				0
		enabled				1
		fgcolor_override 	"255 255 255 205"
		zpos				10
		wide				450
		tall				58
		textAlignment		center

		pin_to_sibling				SafeArea
		pin_corner_to_sibling		TOP
		pin_to_sibling_corner		TOP
	}

	EMPScreenFX
	{
		ControlName		ImagePanel
		xpos 			0
		ypos 			0
		zpos			-1000
		wide			%100
		tall			%100
		visible			0
		scaleImage		1
		image			vgui/HUD/pilot_flashbang_overlay
		drawColor		"255 255 255 64"

		pin_to_sibling				Screen
		pin_corner_to_sibling		CENTER
		pin_to_sibling_corner		CENTER
	}

    NotificationBox
    {
        ControlName		RuiPanel
        wide			680
        tall			140
        visible			0
        enabled         0
        rui                     "ui/s25/notification_box.rpak"

		pin_to_sibling				Screen
		pin_corner_to_sibling		BOTTOM
		pin_to_sibling_corner		BOTTOM
    }

	// Arenas waiting for players banner
	WaitingForPlayers_GamemodeFrame
	{
		ControlName				RuiPanel
		wide					633
		tall					114
		ypos 					-30
		xpos 					0
		zpos 					1
		visible					0
		rui                     "ui/s25/basic_image.rpak"

		pin_to_sibling          Screen
		pin_corner_to_sibling   TOP_LEFT
		pin_to_sibling_corner   TOP_LEFT
	}

	WaitingForPlayers_GamemodeName
	{
			ControlName				Label
			auto_wide_tocontents    1
			labelText				""
			visible                 0
			zpos 					2
			tall					100
			wide 					300
			fontHeight				90
			font					TitleBoldFont
			fgcolor_override		"255 255 255 255"
			ypos                    0
			xpos					-125
			textAlignment			left
			allcaps					1
			pin_to_sibling          WaitingForPlayers_GamemodeFrame
			pin_corner_to_sibling   LEFT
			pin_to_sibling_corner   LEFT
	}

	WaitingForPlayers_MapFrame
	{
		ControlName				RuiPanel
		wide					386
		tall					36
		ypos 					-155
		xpos 					0
		zpos 					1
		visible					0
		rui                     "ui/s25/basic_image.rpak"

		pin_to_sibling          Screen
		pin_corner_to_sibling   TOP_LEFT
		pin_to_sibling_corner   TOP_LEFT
	}

	WaitingForPlayers_MapName
	{
			ControlName				Label
			auto_wide_tocontents    1
			labelText				""
			visible                 0
			zpos 					2
			tall					30
			wide 					300
			fontHeight				25
			font					TitleBoldFont
			fgcolor_override		"255 255 255 255"
			ypos                    0
			xpos					-125
			textAlignment			left
			allcaps					1
			pin_to_sibling          WaitingForPlayers_MapFrame
			pin_corner_to_sibling   LEFT
			pin_to_sibling_corner   LEFT
	}

	WaitingForPlayers_Credits
	{
			ControlName				Label
			auto_wide_tocontents    1
			labelText				""
			visible                 0
			zpos 					2
			tall					30
			wide 					300
			fontHeight				30
			font					"Default_34_ShadowGlow"
			fgcolor_override		"255 255 255 255"
			ypos                    -150
			xpos					-20
			textAlignment			left
			allcaps					0
			pin_to_sibling          Screen
			pin_corner_to_sibling   BOTTOM_LEFT
			pin_to_sibling_corner   BOTTOM_LEFT
	}
}