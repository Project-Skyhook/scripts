"resource/ui/menus/panels/character_skins.res"
{
	PanelFrame
	{
		ControlName				Label
		xpos					0
		ypos					0
		wide					%100
		tall					%100
		labelText				""
		bgcolor_override		"70 70 70 255"
		visible					0
		paintbackground			1
		proportionalToParent    1
	}

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

    Header
    {
        ControlName             RuiPanel
        xpos                    194
        ypos                    50
        zpos                    4
        wide                    550
        tall                    33
        rui                     "ui/character_items_header.rpak"
    }

    SkinBlurb
    {
        ControlName             RuiPanel
        xpos                    -96
        ypos                    -143
        zpos                    0
        wide                    308
        tall                    308
        rui                     "ui/character_skin_blurb.rpak"
        visible                 0

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	TOP_RIGHT
        pin_to_sibling_corner	TOP_RIGHT
    }

    SkinCreditBackground
    {
        ControlName             Label
        classname               SkinCredit
        xpos                    -96
        ypos                    -50
        zpos                    1
        wide                    308
        tall                    94
        visible                 0
        labelText               ""
        paintbackground         1
        bgcolor_override        "27 14 49 218"
        pin_to_sibling          PanelFrame
        pin_corner_to_sibling   TOP_RIGHT
        pin_to_sibling_corner   TOP_RIGHT
    }
    SkinCreditAccent
    {
        ControlName             Label
        classname               SkinCredit
        xpos                    -400
        ypos                    -50
        zpos                    2
        wide                    4
        tall                    94
        visible                 0
        labelText               ""
        paintbackground         1
        bgcolor_override        "181 108 255 255"
        pin_to_sibling          PanelFrame
        pin_corner_to_sibling   TOP_RIGHT
        pin_to_sibling_corner   TOP_RIGHT
    }
    SkinCreditTitle
    {
        ControlName             Label
        classname               SkinCredit
        xpos                    -108
        ypos                    -60
        zpos                    2
        wide                    278
        tall                    38
        visible                 0
        labelText               "#character_skin_revenant_system_failure_NAME"
        textAlignment           west
        font                    DefaultBold_30
        fgcolor_override        "202 155 255 255"
        pin_to_sibling          PanelFrame
        pin_corner_to_sibling   TOP_RIGHT
        pin_to_sibling_corner   TOP_RIGHT
    }
    SkinCreditAuthor
    {
        ControlName             Label
        classname               SkinCredit
        xpos                    -108
        ypos                    -100
        zpos                    2
        wide                    278
        tall                    30
        visible                 0
        labelText               "#character_skin_revenant_system_failure_CREDIT"
        textAlignment           west
        font                    Default_19
        fgcolor_override        "255 255 255 255"
        pin_to_sibling          PanelFrame
        pin_corner_to_sibling   TOP_RIGHT
        pin_to_sibling_corner   TOP_RIGHT
    }

    CharacterSkinList
    {
        ControlName				GridButtonListPanel
        xpos                    194
        ypos                    96
        columns                 1
        rows                    12
        buttonSpacing           6
        scrollbarSpacing        6
        scrollbarOnLeft         0
        visible					1
        tabPosition             1
        selectOnDpadNav         1

        ButtonSettings
        {
            rui                     "ui/generic_item_button.rpak"
            clipRui                 1
            wide					350
            tall					50
            cursorVelocityModifier  0.7
            rightClickEvents		1
			doubleClickEvents       1
            sound_focus             "UI_Menu_Focus_Small"
            sound_accept            ""
            sound_deny              ""
        }
    }

    ModelRotateMouseCapture
    {
        ControlName				CMouseMovementCapturePanel
        xpos                    700
        ypos                    0
        wide                    1340
        tall                    %100
    }

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

    ActionButton
    {
        ControlName				RuiButton
        classname               "MenuButton"
        wide					280
        tall					110
        xpos                    -28
        ypos                    -25
        rui                     "ui/generic_loot_button.rpak"
        labelText               ""
        visible					1
        cursorVelocityModifier  0.7

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	BOTTOM_RIGHT
        pin_to_sibling_corner	BOTTOM_RIGHT
    }
}