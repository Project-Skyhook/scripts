"resource/ui/menus/panels/credits.res"
{
	SkyHookAccent
	{
		ControlName             Label
		xpos                    108
		ypos                    45
		wide                    5
		tall                    34
		labelText               ""
		mouseEnabled            0
		paintbackground         1
		bgcolor_override        "191 139 255 255"
	}

	SkyHookHeader
	{
		ControlName             Label
		xpos                    128
		ypos                    40
		wide                    500
		tall                    44
		zpos                    2
		mouseEnabled            0
		font                    TitleBoldFont
		fontHeight              34
		allcaps                 0
		wrap                    0
		textAlignment           west
		fgcolor_override        "255 255 255 255"
		labelText               "SkyHook"
	}

	SkyHookList
	{
		ControlName             GridButtonListPanel
		xpos                    108
		ypos                    96
		columns                 1
		rows                    3
		buttonSpacing           3
		scrollbarSpacing        6
		scrollbarOnLeft         0
		visible                 1
		tabPosition             1
		selectOnDpadNav         1

		ButtonSettings
		{
			rui                     "ui/generic_popup_button.rpak"
			clipRui                 1
			wide                    520
			tall                    40
			cursorVelocityModifier  0.7
			sound_focus             "UI_Menu_Focus_Small"
			sound_accept            "UI_Menu_ApexTab_Select"
		}
	}

	ReloadedAccent
	{
		ControlName             Label
		xpos                    108
		ypos                    245
		wide                    5
		tall                    34
		labelText               ""
		mouseEnabled            0
		paintbackground         1
		bgcolor_override        "255 100 66 255"
	}

	ReloadedHeader
	{
		ControlName             Label
		xpos                    128
		ypos                    240
		wide                    500
		tall                    44
		zpos                    2
		mouseEnabled            0
		font                    TitleBoldFont
		fontHeight              34
		allcaps                 0
		wrap                    0
		textAlignment           west
		fgcolor_override        "255 255 255 255"
		labelText               "R5Reloaded"
	}

	ReloadedList
	{
		ControlName             GridButtonListPanel
		xpos                    108
		ypos                    296
		columns                 1
		rows                    13
		buttonSpacing           3
		scrollbarSpacing        6
		scrollbarOnLeft         0
		visible                 1
		tabPosition             2
		selectOnDpadNav         1

		ButtonSettings
		{
			rui                     "ui/generic_popup_button.rpak"
			clipRui                 1
			wide                    520
			tall                    40
			cursorVelocityModifier  0.7
			sound_focus             "UI_Menu_Focus_Small"
			sound_accept            "UI_Menu_ApexTab_Select"
		}
	}

	ProfileBackground
	{
		ControlName             Label
		xpos                    668
		ypos                    40
		wide                    1048
		tall                    812
		labelText               ""
		mouseEnabled            0
		paintbackground         1
		bgcolor_override        "11 12 21 212"
	}

	ProfileRule
	{
		ControlName             Label
		xpos                    714
		ypos                    215
		wide                    956
		tall                    2
		labelText               ""
		mouseEnabled            0
		paintbackground         1
		bgcolor_override        "255 255 255 72"
	}

	ProfileName
	{
		ControlName             Label
		xpos                    714
		ypos                    68
		wide                    956
		tall                    58
		zpos                    2
		mouseEnabled            0
		font                    TitleBoldFont
		fontHeight              44
		allcaps                 0
		wrap                    0
		textAlignment           west
		fgcolor_override        "255 255 255 255"
		labelText               ""
	}

	ProfileRole
	{
		ControlName             Label
		xpos                    714
		ypos                    128
		wide                    956
		tall                    36
		zpos                    2
		mouseEnabled            0
		font                    DefaultRegularFont
		fontHeight              26
		allcaps                 0
		wrap                    0
		textAlignment           west
		fgcolor_override        "228 216 255 255"
		labelText               ""
	}

	ProfileLinks
	{
		ControlName             Label
		xpos                    714
		ypos                    166
		wide                    956
		tall                    32
		zpos                    2
		mouseEnabled            0
		font                    DefaultRegularFont
		fontHeight              22
		allcaps                 0
		wrap                    0
		textAlignment           west
		fgcolor_override        "192 195 207 255"
		labelText               ""
	}

	ProfileDescription
	{
		ControlName             RichText
		xpos                    714
		ypos                    241
		wide                    956
		tall                    574
		zpos                    2
		font                    DefaultRegularFont
		fontHeight              23
		fgcolor_override        "246 246 250 255"
		bgcolor_override        "0 0 0 0"
		paintbackground         0
		maxchars                -1
		tabPosition             3
		text                    ""
		visible                 0
	}

	Emblem
	{
		ControlName             RuiPanel
		xpos                    1012
		ypos                    354
		wide                    360
		tall                    360
		zpos                    1
		mouseEnabled            0
		rui                     "ui/basic_image.rpak"
		scaleImage              1
		visible                 0

		ruiArgs
		{
			basicImage              "rui/menu/season/emblem"
		}
	}
}
