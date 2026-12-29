"resource/ui/menus/panels/audio.res"
{
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
    SldMasterVolume
    {
        ControlName             SliderControl
        InheritProperties       SliderControl
        tabPosition             1
        navDown                 SwchAudioLanguage
        conCommand              "sound_volume"
        minValue                0.0
        maxValue                1.0
        stepSize                0.05
        inverseFill             0
        showLabel               3
        ypos                    0
    }

    SwchSpeakerConfig
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        ConVar                  "miles_channels"
        visible                 1
        enabled                 0
        list
        {
            "#SETTING_ONE_CHANNEL"      1
            "#SETTING_TWO_CHANNEL"      2
            "#SETTING_FOUR_CHANNEL"     4
            "#SETTING_SIX_CHANNEL"      6
            "#SETTING_SEVEN_CHANNEL"    7
            "#SETTING_EIGHT_CHANNEL"    8
            "#SETTING_NINE_CHANNEL"     9
        }

        pin_to_sibling          SldMasterVolume
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }
    SwchAudioLanguage
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        navUp                   SldMasterVolume
        navDown                 BtnOpenAudioTweak
        ConVar                  "miles_language"
        list
        {
            "#SETTING_DEFAULT"          ""
            "#GAMEUI_LANGUAGE_ENGLISH"  "english"
        }

        pin_to_sibling          SwchSpeakerConfig
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT

        visible                 1

        childGroupAlways        ChoiceButtonAlways
    }

    BtnOpenAudioTweak
    {
        ControlName             RuiButton
        InheritProperties       SettingBasicButton
        navUp                   SwchAudioLanguage
        navDown                 SwchPushToTalk
        pin_to_sibling          SwchAudioLanguage
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    VoiceChatHeader
    {
        ControlName				ImagePanel
        InheritProperties		SubheaderBackgroundWide
        xpos					0
        ypos					6
        pin_to_sibling          BtnOpenAudioTweak
        pin_corner_to_sibling	TOP_LEFT
        pin_to_sibling_corner	BOTTOM_LEFT
    }
    VoiceChatHeaderText
    {
        ControlName				Label
        InheritProperties		SubheaderText
        pin_to_sibling			VoiceChatHeader
        pin_corner_to_sibling	LEFT
        pin_to_sibling_corner	LEFT
        labelText				"#MENU_VOICE_CHAT"
    }

    SwchPushToTalk
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        navUp                   BtnOpenAudioTweak
        navDown                 SldOpenMicSensitivity
        ConVar                  "TalkIsStream"
        list
        {
            "#SETTING_PTT"      0
            "#SETTING_OPENMIC"  1
        }

        pin_to_sibling          VoiceChatHeader
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT

        childGroupAlways        ChoiceButtonAlways
    }
    SldOpenMicSensitivity
    {
        ControlName             SliderControl
        InheritProperties       SliderControl
        navUp                   SwchPushToTalk
        navDown                 SldVoiceChatVolume
        conCommand              "speex_quiet_threshold"
        minValue                0
        maxValue                10000
        stepSize                50
        inverseFill             0
        showLabel               1

        pin_to_sibling          SwchPushToTalk
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT

        PrgValue
        {
            ControlName				RuiPanel
            fieldName				PrgValue
            zpos					5
            wide					280
            tall					60
            visible					1
            enabled					1
            tabPosition				0
            rui                     "ui/settings_voice_slider.rpak"
        }
    }
    SldVoiceChatVolume
    {
        ControlName             SliderControl
        InheritProperties       SliderControl
        navUp                   SldOpenMicSensitivity
        navDown                 SwchChatTextToSpeech [$ENGLISH]
        conCommand              "sound_volume_voice"
        minValue                0.0
        maxValue                1.0
        stepSize                0.05
        inverseFill             0
        showLabel               3

        pin_to_sibling          SldOpenMicSensitivity
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT
    }

    SwchChatTextToSpeech
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        navUp                   SldVoiceChatVolume
        navDown                 SwchChatSpeechToText

        pin_to_sibling          SldVoiceChatVolume
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT

        ConVar                  "hudchat_play_text_to_speech"
        list
        {
            "#SETTING_OFF"  0
            "#SETTING_ON"   1
        }

        visible                 1 [$ENGLISH]
        visible                 0 [!$ENGLISH]

        ruiArgs
        {
            buttonText      "#MENU_CHAT_TEXT_TO_SPEECH"
        }
        clipRui                 1
        childGroupAlways        ChoiceButtonAlways
    }

    SwchChatSpeechToText
    {
        ControlName             RuiButton
        InheritProperties       SwitchButton
        style                   DialogListButton
        navUp                   SwchChatTextToSpeech

        pin_to_sibling          SwchChatTextToSpeech
        pin_corner_to_sibling   TOP_LEFT
        pin_to_sibling_corner   BOTTOM_LEFT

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
    }
}
