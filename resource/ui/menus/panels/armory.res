"resource/ui/menus/panels/armory.res"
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
        bgcolor_override        "0 0 0 0"
        paintbackground         1
    }

        MasteryArrows
        {
            ControlName           RuiPanel
            xpos                  c-300
            ypos                  45
            wide                  600
            tall                  68
            zpos                  0
            visible               1
            enabled               0
            rui                   "ui/mastery_arrows_bg.rpak"
        }

    MasteryButton
    {
        ControlName             RuiButton
        classname               MenuButton
        zpos                    1
        xpos                    c-300
        ypos                    45
        wide                    600
        tall                    68
        rui                     "ui/generic_bar_button.rpak"
        navDown                 WeaponCategoryButton1
    }

    WeaponCategoryButton0
    {
        ControlName				RuiButton
        InheritProperties		WeaponCategoryButton
        classname               WeaponCategoryButtonClass
        scriptID				0
        xpos                    c-565
        ypos                    137
        tabPosition             1
        cursorVelocityModifier  0.7

        navUp                   MasteryButton
        navDown                 WeaponCategoryButton3
        navRight                WeaponCategoryButton1
    }
    WeaponCategoryButton1
    {
        ControlName				RuiButton
        InheritProperties		WeaponCategoryButton
        classname               WeaponCategoryButtonClass
        scriptID				1
        xpos                    -121
        cursorVelocityModifier  0.7

        navUp                   MasteryButton
        navDown                 WeaponCategoryButton4
        navLeft                 WeaponCategoryButton0
        navRight                WeaponCategoryButton2

        pin_to_sibling			WeaponCategoryButton0
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	TOP_RIGHT
    }
    WeaponCategoryButton2
    {
        ControlName				RuiButton
        InheritProperties		WeaponCategoryButton
        classname               WeaponCategoryButtonClass
        scriptID				2
        xpos                    -121
        cursorVelocityModifier  0.7

        navUp                   MasteryButton
        navDown                 WeaponCategoryButton5
        navLeft                 WeaponCategoryButton1

        pin_to_sibling			WeaponCategoryButton1
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	TOP_RIGHT
    }
    WeaponCategoryButton3
    {
        ControlName				RuiButton
        InheritProperties		WeaponCategoryButton
        classname               WeaponCategoryButtonClass
        scriptID				3
        xpos                    -168
        ypos                    35
        cursorVelocityModifier  0.7
        ruiArgs
        {
            isNameAtTop         1
        }

        navUp                   WeaponCategoryButton0
        navRight                WeaponCategoryButton4

        pin_to_sibling			WeaponCategoryButton0
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	BOTTOM_LEFT
    }
    WeaponCategoryButton4
    {
        ControlName				RuiButton
        InheritProperties		WeaponCategoryButton
        classname               WeaponCategoryButtonClass
        scriptID				4
        xpos                    -121
        cursorVelocityModifier  0.7
        ruiArgs
        {
            isNameAtTop         1
        }

        navUp                   WeaponCategoryButton1
        navLeft                 WeaponCategoryButton3
        navRight                WeaponCategoryButton5
        navDown                 MiscCustomizeButton

        pin_to_sibling			WeaponCategoryButton3
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	TOP_RIGHT
    }
    WeaponCategoryButton5
    {
        ControlName				RuiButton
        InheritProperties		WeaponCategoryButton
        classname               WeaponCategoryButtonClass
        scriptID				5
        xpos                    -121
        cursorVelocityModifier  0.7
        ruiArgs
        {
            isNameAtTop         1
        }

        navUp                   WeaponCategoryButton2
        navLeft                 WeaponCategoryButton4
        navRight                WeaponCategoryButton6
        navDown                 MiscCustomizeButton

        pin_to_sibling			WeaponCategoryButton4
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	TOP_RIGHT
    }
	WeaponCategoryButton6
    {
        ControlName				RuiButton
        InheritProperties		WeaponCategoryButton
        classname               WeaponCategoryButtonClass
        scriptID				6
        xpos                    -121
        cursorVelocityModifier  0.7
        ruiArgs
        {
            isNameAtTop         1
        }

        navUp                   WeaponCategoryButton2
        navLeft                 WeaponCategoryButton5

        pin_to_sibling			WeaponCategoryButton5
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	TOP_RIGHT
    }
    MiscCustomizeButton
    {
        ControlName				RuiButton
        InheritProperties		MiscCustomizeButton
        classname               MiscCustomizeButtonClass
        scriptID				6
        xpos                    168
        ypos                    35
        visible                 0
        cursorVelocityModifier  0.7

        navUp                   WeaponCategoryButton4

        pin_to_sibling			WeaponCategoryButton4
        pin_corner_to_sibling	TOP
        pin_to_sibling_corner	BOTTOM
    }
}
