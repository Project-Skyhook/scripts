"resource/ui/menus/panels/melee.res"
{
    Header
    {
        ControlName             RuiPanel
        xpos                    194
        ypos                    50
        wide                    550
        tall                    33
        rui                     "ui/character_items_header.rpak"
    }

    MeleeList
    {
        ControlName             GridButtonListPanel
        xpos                    194
        ypos                    96
        columns                 1
        rows                    12
        buttonSpacing           10
        scrollbarSpacing        6
        scrollbarOnLeft         0
        visible                 1
        tabPosition             1
        selectOnDpadNav         1

        ButtonSettings
        {
            rui                     "ui/generic_item_button.rpak"
            clipRui                 1
            wide                    350
            tall                    50
            cursorVelocityModifier  0.7
            rightClickEvents        1
            doubleClickEvents       1
            sound_focus             "UI_Menu_Focus_Small"
            sound_accept            ""
            sound_deny              ""
        }
    }

    FistsImage
    {
        ControlName             RuiPanel
        xpos                    0
        ypos                    0
        wide                    960
        tall                    540
        visible                 0
        enabled                 0
        rui                     "ui/rtk_image.rpak"
    }

    ModelRotateMouseCapture
    {
        ControlName             CMouseMovementCapturePanel
        xpos                    675
        ypos                    0
        wide                    1149
        tall                    %100
    }

    ActionButton
    {
        ControlName             RuiButton
        classname               MenuButton
        xpos                    1516
        ypos                    769
        zpos                    2
        wide                    280
        tall                    110
        rui                     "ui/generic_loot_button.rpak"
        labelText               ""
        cursorVelocityModifier  0.7
        visible                 0
    }
}
