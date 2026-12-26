resource/ui/menus/panels/survival_upgrade_tree.res
{
    Background
    {
        ControlName             ImagePanel
        wide                    448
        tall                    488
        xpos                    10
        ypos                    0
        enabled                 0
        scaleImage              1
        image                   "vgui/HUD/white"
        drawColor               "0 0 0 153"
    }

    LeftBracket
    {
        ControlName             RuiPanel
        xpos                    0
        ypos                    0
        wide                    12
        tall                    488
        zpos                    1
        enabled                 0
        rui                     "ui/basic_image.rpak"
    }

    RightBracket
    {
        ControlName             RuiPanel
        xpos                    456
        ypos                    0
        wide                    12
        tall                    488
        zpos                    1
        enabled                 0
        rui                     "ui/basic_image.rpak"
    }

    Tier0
    {
        ControlName             CNestedPanel
        xpos                    26
        ypos                    4
        wide                    416
        tall                    120
        zpos                    2
        enabled                 0
        controlSettingsFile     "Resource/UI/menus/panels/survival_upgrade_tier.res"
    }

    Tier1
    {
        ControlName             CNestedPanel
        xpos                    26
        ypos                    124
        wide                    416
        tall                    120
        zpos                    2
        enabled                 0
        controlSettingsFile     "Resource/UI/menus/panels/survival_upgrade_tier.res"
    }

    Tier2
    {
        ControlName             CNestedPanel
        xpos                    26
        ypos                    244
        wide                    416
        tall                    120
        zpos                    2
        enabled                 0
        controlSettingsFile     "Resource/UI/menus/panels/survival_upgrade_tier.res"
    }

    Tier3
    {
        ControlName             CNestedPanel
        xpos                    26
        ypos                    364
        wide                    416
        tall                    120
        zpos                    2
        enabled                 0
        controlSettingsFile     "Resource/UI/menus/panels/survival_upgrade_tier.res"
    }

    UpgradeChoice0
    {
        ControlName             RuiButton
        scriptID                0
        xpos                    26
        ypos                    124
        wide                    160
        tall                    90
        zpos                    5
        rui                     "ui/basic_image.rpak"
        navLeft                 UpgradeChoice0
        navRight                UpgradeChoice1
        navDown                 UpgradeChoice2
        navUp                   UpgradeChoice0
    }

    UpgradeChoice1
    {
        ControlName             RuiButton
        scriptID                1
        xpos                    282
        ypos                    124
        wide                    160
        tall                    90
        zpos                    5
        rui                     "ui/basic_image.rpak"
        navLeft                 UpgradeChoice0
        navRight                UpgradeChoice1
        navDown                 UpgradeChoice3
        navUp                   UpgradeChoice1
    }

    UpgradeChoice2
    {
        ControlName             RuiButton
        scriptID                2
        xpos                    26
        ypos                    244
        wide                    160
        tall                    90
        zpos                    5
        rui                     "ui/basic_image.rpak"
        navLeft                 UpgradeChoice2
        navRight                UpgradeChoice3
        navDown                 UpgradeChoice2
        navUp                   UpgradeChoice0
    }

    UpgradeChoice3
    {
        ControlName             RuiButton
        scriptID                3
        xpos                    282
        ypos                    244
        wide                    160
        tall                    90
        zpos                    5
        rui                     "ui/basic_image.rpak"
        navLeft                 UpgradeChoice2
        navRight                UpgradeChoice3
        navDown                 UpgradeChoice3
        navUp                   UpgradeChoice1
    }
}
