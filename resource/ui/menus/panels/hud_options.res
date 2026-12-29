"resource/ui/menus/panels/hud_options.res"
{
    PanelFrame
    {
		ControlName				Label
		xpos					0
		ypos					0
		wide					%100
		tall					%100
		labelText				""
		visible				    0
        bgcolor_override        "0 255 0 32"
        paintbackground         1

        proportionalToParent    1
    }

    CombatHeader
    {
        ControlName             ImagePanel
        InheritProperties       SubheaderBackgroundWide
        ypos                    0
    }

    CombatHeaderText
    {
        ControlName             Label
        InheritProperties       SubheaderText
        pin_to_sibling          CombatHeader
        pin_corner_to_sibling   LEFT
        pin_to_sibling_corner   LEFT
        xpos                    -16
        labelText               "#MENU_COMBAT"
    }

    SwitchPilotDamageIndicators
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"damage_indicator_style_pilot"
        list
        {
            "#SETTING_INDICATOR_2D_ONLY"	0
            "#SETTING_INDICATOR_3D_ONLY"	2
            "#SETTING_INDICATOR_BOTH"	    1
        }

        childGroupAlways        MultiChoiceButtonAlways

        tabPosition             1
        pin_to_sibling          CombatHeader
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navDown                 SwitchDamageIndicatorStyle
    }

    SwitchDamageIndicatorStyle
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_damageIndicatorStyle"
        list
        {
            "#SETTING_OFF"	                0
            "#SETTING_CROSSHAIR"	        1
            "#SETTING_CROSSHAIR_SHEILDS"	2
        }

        childGroupAlways        MultiChoiceButtonAlways

        pin_to_sibling          SwitchPilotDamageIndicators
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchPilotDamageIndicators
        navDown                 SwitchDamageTextStyle
    }

    SwitchDamageTextStyle
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_damageTextStyle"
        list
        {
            "#SETTING_OFF"	    0
            "#SETTING_STACKING"	1
            "#SETTING_FLOATING"	2
            "#SETTING_BOTH"	    3
        }

        childGroupAlways        MultiChoiceButtonAlways

        pin_to_sibling          SwitchDamageIndicatorStyle
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchDamageIndicatorStyle
        navDown                 BtnAimColorMenu
    }

    BtnAimColorMenu
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        childGroupAlways        ChoiceButtonAlways
        list
        {
            "#SETTING_DEFAULT"      0
            "#SETTING_CUSTOMIZE"    1
        }

        pin_to_sibling          SwitchDamageTextStyle
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchDamageTextStyle
        navDown                 BtnLaserColorMenu
    }

    BtnLaserColorMenu
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        childGroupAlways        ChoiceButtonAlways
        list
        {
            "#SETTING_DEFAULT"      0
            "#SETTING_CUSTOMIZE"    1
        }

        pin_to_sibling          BtnAimColorMenu
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   BtnAimColorMenu
        navDown                 SwitchWeaponAutoCycle
    }

    SwitchWeaponAutoCycle
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"weapon_setting_autocycle_on_empty"
        list
        {
            "#SETTING_OFF"	0
            "#SETTING_ON"	1
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          BtnLaserColorMenu
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   BtnLaserColorMenu
        navDown                 SwitchDamageClosesMenu
    }

    SwitchDamageClosesMenu
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"player_setting_damage_closes_deathbox_menu"

		list
        {
            "#SETTING_OFF"	0
            "#SETTING_ON"	1
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwitchWeaponAutoCycle
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchWeaponAutoCycle
        navDown                 SwitchChainHeal
    }

    SwitchChainHeal
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_chainHeal"
        list
        {
            "#SETTING_OFF"                  0
            "#SETTING_CHAIN_HEAL_SINGLE"    1
            "#SETTING_CHAIN_HEAL_AUTO"      2
        }

        childGroupAlways        MultiChoiceButtonAlways

        pin_to_sibling          SwitchDamageClosesMenu
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchDamageClosesMenu
        navDown                 SwitchAutoSprint
    }

    MovementHeader
    {
        ControlName             ImagePanel
        InheritProperties       SubheaderBackgroundWide
        ypos                    6
        pin_to_sibling          SwitchChainHeal
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    MovementHeaderText
    {
        ControlName             Label
        InheritProperties       SubheaderText
        pin_to_sibling          MovementHeader
        pin_corner_to_sibling   LEFT
        pin_to_sibling_corner   LEFT
        xpos                    -16
        labelText               "#MENU_MOVEMENT"
    }

    SwitchAutoSprint
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"player_setting_autosprint"
        list
        {
            "#SETTING_OFF"	0
            "#SETTING_ON"	1
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          MovementHeader
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchChainHeal
        navDown                 SwitchLootPromptStyle
    }

    HudHeader
    {
        ControlName             ImagePanel
        InheritProperties       SubheaderBackgroundWide
        ypos                    6
        pin_to_sibling          SwitchAutoSprint
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    HudHeaderText
    {
        ControlName             Label
        InheritProperties       SubheaderText
        pin_to_sibling          HudHeader
        pin_corner_to_sibling   LEFT
        pin_to_sibling_corner   LEFT
        xpos                    -16
        labelText               "#MENU_HUD_UI"
    }

    SwitchLootPromptStyle
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_showMedals"
        list
        {
            "#SETTING_COMPACT"	0
            "#SETTING_DEFAULT"	1
        }

        childGroupAlways        ChoiceButtonAlways

        ypos                    0
        pin_to_sibling          HudHeader
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchAutoSprint
        navDown                 SwitchShotButtonHints
    }

    SwitchShotButtonHints
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_showButtonHints"
        list
        {
            "#SETTING_OFF"	0
            "#SETTING_ON"	1
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwitchLootPromptStyle
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchLootPromptStyle
        navDown                 SwitchShowObituary
    }

    SwitchShowObituary
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_showObituary"
        list
        {
            "#SETTING_OFF"	0
            "#SETTING_ON"	1
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwitchShotButtonHints
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchShotButtonHints
        navDown                 SwitchRotateMinimap
    }

    SwitchRotateMinimap
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_minimapRotate"
        list
        {
            "#SETTING_OFF"	0
            "#SETTING_ON"	1
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwitchShowObituary
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchShowObituary
        navDown                 SwitchPingOpacity
    }

    SwitchPingOpacity
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_pingAlpha"
        list
        {
            "#SETTING_DEFAULT"	1.0
            "#SETTING_FADED"	0.5
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwitchRotateMinimap
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchRotateMinimap
        navDown                 SwchColorBlindMode
    }

    AccessibilityHeader
    {
        ControlName             ImagePanel
        InheritProperties       SubheaderBackgroundWide
        ypos                    6
        pin_to_sibling          SwitchPingOpacity
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    AccessibilityHeaderText
    {
        ControlName             Label
        InheritProperties       SubheaderText
        pin_to_sibling          AccessibilityHeader
        pin_corner_to_sibling   LEFT
        pin_to_sibling_corner   LEFT
        xpos                    -16
        labelText               "#MENU_ACCESSIBILITY"
    }

    SwchColorBlindMode
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        classname				"AdvancedVideoButtonClass"
        style					DialogListButton

        childGroupAlways        MultiChoiceButtonAlways

        ConVar                  "colorblind_mode"
        list
        {
            "#SETTING_OFF"                  0
            "#SETTING_PROTANOPIA"           1
            "#SETTING_DEUTERANOPIA"         2
            "#SETTING_TRITANOPIA"           3
        }

        pin_to_sibling          AccessibilityHeader
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchPingOpacity
        navDown                 SwchSubtitles
    }

    SwchSubtitles
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton

        ConVar                  "closecaption"
        list
        {
            // If we enable hearing impaired captions, rather than use "cc_subtitles", "closecaption" should support a 3rd value
            "#SETTING_OFF"  0
            "#SETTING_ON"   1
        }

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwchColorBlindMode
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwchColorBlindMode
        navDown                 SwchSubtitlesSize
    }

    SwchSubtitlesSize
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        classname				"AdvancedVideoButtonClass"
        style					DialogListButton
        childGroupAlways        MultiChoiceButtonAlways

        ConVar                  "cc_text_size"
        list
        {
            "#SETTING_SUBTITLES_NORMAL"      0
            "#SETTING_SUBTITLES_LARGE"       1
            "#SETTING_SUBTITLES_HUGE"        2
        }

        pin_to_sibling          SwchSubtitles
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwchSubtitles
        navDown                 SwchAccessibility [$ENGLISH]
        navDown                 SwitchStreamerMode [!$ENGLISH]
    }

    SwchAccessibility
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton

        visible                 1 [$ENGLISH]
        visible                 0 [!$ENGLISH]

        ConVar                  "hud_setting_accessibleChat"
        list
        {
            "#SETTING_OFF"              0
            "#SETTING_VISUAL"           1
            "#SETTING_AUDIO"            2
            "#SETTING_VISUAL_AUDIO"     3
        }

        childGroupAlways        MultiChoiceButtonAlways

        pin_to_sibling          SwchSubtitlesSize
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwchSubtitlesSize
        navDown                 SwchChatSpeechToText
    }

    SwchChatSpeechToText
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton

        visible                 1 [$ENGLISH]
        visible                 0 [!$ENGLISH]

        ConVar                  "speechtotext_enabled"
        list
        {
            "#SETTING_OFF"  0
            "#SETTING_ON"   1
        }

        ruiArgs
        {
            buttonText      "#MENU_CHAT_SPEECH_TO_TEXT"
        }
        clipRui                 1
        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwchAccessibility
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwchAccessibility
        navDown                 SwitchChatMessages [!$GAMECONSOLE]
        navDown                 SwitchStreamerMode [$GAMECONSOLE]
    }

    SwitchChatMessages [!$GAMECONSOLE]
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hudchat_play_text_to_speech"
        list
        {
            "#SETTING_OFF"	0
            "#SETTING_ON"	1
        }

        visible                 1 [$ENGLISH]
        visible                 0 [!$ENGLISH]

        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwchChatSpeechToText
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwchChatSpeechToText
        navDown                 SwitchStreamerMode
    }

    PrivacyHeader
    {
        ControlName             ImagePanel
        InheritProperties       SubheaderBackgroundWide
        ypos                    6
        pin_to_sibling          SwitchChatMessages [$ENGLISH && !$GAMECONSOLE]
        pin_to_sibling          SwchChatSpeechToText [$ENGLISH && $GAMECONSOLE]
        pin_to_sibling          SwchSubtitlesSize [!$ENGLISH]
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    PrivacyHeaderText
    {
        ControlName             Label
        InheritProperties       SubheaderText
        pin_to_sibling          PrivacyHeader
        pin_corner_to_sibling   LEFT
        pin_to_sibling_corner   LEFT
        xpos                    -16
        labelText               "#MENU_PRIVACY"
    }

    SwitchStreamerMode
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton
        ConVar					"hud_setting_streamerMode"
        visible                 1
        list
        {
            "#SETTING_OFF"	    0
            "#SETTING_KILLER"	1
            "#SETTING_ALL"	    2
        }

        childGroupAlways        MultiChoiceButtonAlways

        pin_to_sibling          PrivacyHeader
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchChatMessages [$ENGLISH && !$GAMECONSOLE]
        navUp                   SwchChatSpeechToText [$ENGLISH && $GAMECONSOLE]
        navUp                   SwchSubtitlesSize [!$ENGLISH]
        navDown                 SwitchAnalytics
    }

    SwitchAnalytics
    {
        ControlName				RuiButton
        InheritProperties		SwitchButton
        style					DialogListButton

        ConVar					"pin_opt_in"
        list
        {
            "#SETTING_DISABLED"	0
            "#SETTING_ENABLED"	1
        }
        clipRui             1
        childGroupAlways        ChoiceButtonAlways

        pin_to_sibling          SwitchStreamerMode
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        navUp                   SwitchStreamerMode
    }

    PanelBottom
    {
        ControlName             Label
        labelText               ""
        wide                    1
        tall                    1
        enabled                 0
        pin_to_sibling          SwitchAnalytics
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }
}
