"resource/ui/menus/panels/audio_tweak.res"
{
    AudioTweakHeader
    {
        ControlName             ImagePanel
        InheritProperties       SubheaderBackgroundWide
        ypos                    0
    }

    AudioTweakHeaderText
    {
        ControlName             Label
        InheritProperties       SubheaderText
        pin_to_sibling          AudioTweakHeader
        pin_corner_to_sibling   LEFT
        pin_to_sibling_corner   LEFT
        xpos                    -16
        labelText               "#MENU_AUDIOTWEAK_HEADER"
    }

    SldSFXVolume
    {
        ControlName             SliderControl
        InheritProperties       SliderControl
        tabPosition             1
        navDown                 SldDialogueVolume
        conCommand              "sound_volume_sfx"
        minValue                0.0
        maxValue                1.0
        stepSize                0.05
        inverseFill             0
        showLabel               3

        pin_to_sibling          AudioTweakHeader
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    SldDialogueVolume
    {
        ControlName             SliderControl
        InheritProperties       SliderControl
        navUp                   SldSFXVolume
        navDown                 SldMusicVolume
        conCommand              "sound_volume_dialogue"
        minValue                0.0
        maxValue                1.0
        stepSize                0.05
        inverseFill             0
        showLabel               3

        pin_to_sibling          SldSFXVolume
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    SldMusicVolume
    {
        ControlName             SliderControl
        InheritProperties       SliderControl
        navUp                   SldDialogueVolume
        navDown                 SldLobbyMusicVolume
        conCommand              "sound_volume_music_game"
        minValue                0.0
        maxValue                1.0
        stepSize                0.05
        inverseFill             0
        showLabel               3

        pin_to_sibling          SldDialogueVolume
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    SldLobbyMusicVolume
    {
        ControlName             SliderControl
        InheritProperties       SliderControl
        navUp                   SldMusicVolume
        navDown                 SwchSoundWithoutFocus
        conCommand              "sound_volume_music_lobby"
        minValue                0.0
        maxValue                1.0
        stepSize                0.05
        inverseFill             0
        showLabel               3

        pin_to_sibling          SldMusicVolume
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    SwchSoundWithoutFocus
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        navUp                   SldLobbyMusicVolume

        ConVar                  "sound_without_focus"
        list
        {
            "#SETTING_OFF"  0
            "#SETTING_ON"   1
        }

        pin_to_sibling          SldLobbyMusicVolume
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
        childGroupAlways        ChoiceButtonAlways
    }
}
