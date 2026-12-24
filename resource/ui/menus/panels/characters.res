"resource/ui/menus/panels/characters.res"
{
    PanelFrame
    {
        ControlName				Label
        xpos					0
        ypos					0
        wide					%100
        tall					%100
        labelText				""
        visible				    1
        bgcolor_override        "0 0 0 0"
        paintbackground         1

        proportionalToParent    1
    }

    LegendInfo
    {
        ControlName		        RuiPanel
        xpos                    0
        ypos                    0
        wide                    1920
        tall                    %100
        visible			        1
        rui                     "ui/arenas/select/lobby_character_screen_name_plate.rpak"

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	TOP
        pin_to_sibling_corner	TOP
    }

    ActionLabel
    {
        ControlName				Label
        auto_wide_tocontents 	1
        auto_tall_tocontents 	1
        visible					0
        labelText				"This is a Label"
        fgcolor_override		"220 220 220 255"
        fontHeight              30
        xpos                    0
        ypos                    -50

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	BOTTOM
    }

    TopRowAnchor
    {
        ControlName             Label
        labelText               ""
        xpos                    0
        ypos                    -282
        wide                    1
        tall                    1
        visible                 0

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	BOTTOM
    }

    BottomRowAnchor
    {
        ControlName             Label
        labelText               ""
        xpos                    0
        ypos                    -143
        wide                    1
        tall                    1
        visible                 0

        pin_to_sibling			PanelFrame
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	BOTTOM
    }

    ClassShelf0
    {
        ControlName             RuiPanel
        xpos                    0
        ypos                    6
        wide                    1920
        tall                    %100
        visible                 0
        enabled                 0
        zpos                    -1
        rui                     "ui/arenas/select/character_button_shelf.rpak"

        pin_to_sibling			TopRowAnchor
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	CENTER
    }

    ClassShelf1
    {
        ControlName             RuiPanel
        xpos                    0
        ypos                    6
        wide                    1920
        tall                    %100
        visible                 0
        enabled                 0
        zpos                    -1
        rui                     "ui/arenas/select/character_button_shelf.rpak"

        pin_to_sibling			TopRowAnchor
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	CENTER
    }

    ClassShelf2
    {
        ControlName             RuiPanel
        xpos                    0
        ypos                    6
        wide                    1920
        tall                    %100
        visible                 0
        enabled                 0
        zpos                    -1
        rui                     "ui/arenas/select/character_button_shelf.rpak"

        pin_to_sibling			BottomRowAnchor
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	CENTER
    }

    ClassShelf3
    {
        ControlName             RuiPanel
        xpos                    0
        ypos                    6
        wide                    1920
        tall                    %100
        visible                 0
        enabled                 0
        zpos                    -1
        rui                     "ui/arenas/select/character_button_shelf.rpak"

        pin_to_sibling			BottomRowAnchor
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	CENTER
    }

    ClassShelf4
    {
        ControlName             RuiPanel
        xpos                    0
        ypos                    6
        wide                    1920
        tall                    %100
        visible                 0
        enabled                 0
        zpos                    -1
        rui                     "ui/arenas/select/character_button_shelf.rpak"

        pin_to_sibling			BottomRowAnchor
        pin_corner_to_sibling	CENTER
        pin_to_sibling_corner	CENTER
    }

    CharacterButton0
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
        tabPosition             1
    }

    CharacterButton1
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton2
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton3
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton4
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton5
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton6
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton7
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton8
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton9
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton10
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton11
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton12
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton13
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton14
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton15
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton16
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton17
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton18
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton19
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton20
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton21
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton22
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton23
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton24
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton25
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton26
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton27
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton28
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }

    CharacterButton29
    {
        ControlName             RuiButton
        InheritProperties       LobbyCharacterButton
    }
}
