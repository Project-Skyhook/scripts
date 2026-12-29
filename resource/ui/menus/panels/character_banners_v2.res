"resource/ui/menus/panels/character_banners_v2.res"
{
    PanelFrame
    {
		ControlName				Label
		wide					%100
		tall					%100
		labelText				""
        bgcolor_override        "0 0 0 0"
		visible				    0
        paintbackground         1
    }

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

    Header
    {
        ControlName             RuiPanel
        xpos                    163 //22
        ypos                    64
        zpos                    4
        wide                    550
        tall                    33
        rui                     "ui/character_items_header.rpak"
    }

    TabsBackground
    {
        ControlName				RuiPanel
        InheritProperties		TabsBackgroundShort
        zpos					5

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	TOP
        pin_to_sibling_corner	TOP
    }

    TabsCommon
    {
        ControlName				CNestedPanel
        classname				"TabsCommonClass"
        zpos					6
        wide					%100
        tall					44
        visible					1
        controlSettingsFile		"resource/ui/menus/panels/common_tabs_short.res"

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	TOP
        pin_to_sibling_corner	TOP
    }

    CardFramesPanel
    {
        ControlName				CNestedPanel
        classname				"TabPanelClass"
        xpos					399
        ypos					125
        wide					1408
        tall					840
        visible					0
        tabPosition             1
        controlSettingsFile		"resource/ui/menus/panels/card_frames.res"
    }

    CardPosesPanel
    {
        ControlName				CNestedPanel
        classname				"TabPanelClass"
        xpos					399
        ypos					125
        wide					1408
        tall					840
        visible					0
        tabPosition             1
        controlSettingsFile		"resource/ui/menus/panels/card_poses.res"
    }

    CardBadgesPanel
    {
        ControlName				CNestedPanel
        classname				"TabPanelClass"
        xpos					399
        ypos					125
        wide					1408
        tall					840
        visible					0
        tabPosition             1
        controlSettingsFile		"resource/ui/menus/panels/card_badges.res"
    }

    CardTrackersPanel
    {
        ControlName				CNestedPanel
        classname				"TabPanelClass"
        xpos					399
        ypos					125
        wide					1408
        tall					840
        visible					0
        tabPosition             1
        controlSettingsFile		"resource/ui/menus/panels/card_trackers.res"
    }

    IntroQuipsPanel
    {
        ControlName				CNestedPanel
        classname				"TabPanelClass"
        xpos					399
        ypos					125
        wide					1408
        tall					840
        visible					0
        tabPosition             1
        controlSettingsFile		"resource/ui/menus/panels/quips.res"
    }

    KillQuipsPanel
    {
        ControlName				CNestedPanel
        classname				"TabPanelClass"
        xpos					399
        ypos					125
        wide					1408
        tall					840
        visible					0
        tabPosition             1
        controlSettingsFile		"resource/ui/menus/panels/quips.res"
    }

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

//    DebugBG
//    {
//        ControlName				Label
//        wide					800
//        tall					800
//        labelText				""
//        bgcolor_override		"70 70 70 100"
//        visible					1
//        paintbackground			1
//
//        pin_to_sibling			CombinedCard
//        pin_corner_to_sibling	TOP_LEFT
//        pin_to_sibling_corner	TOP_LEFT
//    }
    CombinedCard
    {
        ControlName				RuiPanel
        xpos                    -820
        ypos                    -44
        wide					850 //800
        tall					850 //800
        rui                     "ui/combined_card.rpak"
        visible					1

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	TOP_LEFT
    }
}