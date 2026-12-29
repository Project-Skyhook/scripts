global function InitCharacterSkinsPanel

//global function PROTO_TogglePIPThumbnails

struct
{
	var               panel
	var               headerRui
	var               listPanel
	array<ItemFlavor> characterSkinList
	var blurbPanel
} file

void function InitCharacterSkinsPanel( var panel )
{
	file.panel = panel
	file.listPanel = Hud_GetChild( panel, "CharacterSkinList" )
	file.headerRui = Hud_GetRui( Hud_GetChild( panel, "Header" ) )
	file.blurbPanel = Hud_GetChild( panel, "SkinBlurb" )

	SetPanelTabTitle( panel, "#SKINS" )
	RuiSetString( file.headerRui, "title", Localize( "#OWNED" ).toupper() )

	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, CharacterSkinsPanel_OnShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, CharacterSkinsPanel_OnHide )
	AddPanelEventHandler_FocusChanged( panel, CharacterSkinsPanel_OnFocusChanged )

	AddPanelFooterOption( panel, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
	AddPanelFooterOption( panel, LEFT, BUTTON_A, false, "#A_BUTTON_SELECT", "", null, CustomizeMenus_IsFocusedItem )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_UNLOCK_LEGEND", "#X_BUTTON_UNLOCK_LEGEND", null, CustomizeMenus_IsFocusedItemParentItemLocked )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_EQUIP", "#X_BUTTON_EQUIP", null, CustomizeMenus_IsFocusedItemEquippable )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_UNLOCK", "#X_BUTTON_UNLOCK", null, CustomizeMenus_IsFocusedItemLocked )
	AddPanelFooterOption( panel, LEFT, BUTTON_STICK_LEFT, false, "#MENU_ZOOM_CONTROLS_GAMEPAD", "#MENU_ZOOM_CONTROLS" )
	//AddPanelFooterOption( panel, LEFT, BUTTON_DPAD_LEFT, false, "#TRIGGERS_CHANGE_LEGEND", "", CustomizeCharacterMenu_PrevButton_OnActivate )
	//AddPanelFooterOption( panel, LEFT, BUTTON_DPAD_RIGHT, false, "", "", CustomizeCharacterMenu_NextButton_OnActivate )
	//AddPanelFooterOption( panel, LEFT, BUTTON_TRIGGER_LEFT, false, "", "", CustomizeCharacterMenu_PrevButton_OnActivate )
	//AddPanelFooterOption( panel, LEFT, BUTTON_TRIGGER_RIGHT, false, "", "", CustomizeCharacterMenu_NextButton_OnActivate )

	//RegisterSignal( "PROTO_StopButtonThumbnailsThink" )
}


void function CharacterSkinsPanel_OnShow( var panel )
{
	UI_SetPresentationType( ePresentationType.CHARACTER_SKIN )

	AddCallback_OnTopLevelCustomizeContextChanged( panel, CharacterSkinsPanel_Update )
	RunClientScript( "EnableModelTurn" )
	thread TrackIsOverScrollBar( file.listPanel )
	CharacterSkinsPanel_Update( panel )
}


void function CharacterSkinsPanel_OnHide( var panel )
{
	RemoveCallback_OnTopLevelCustomizeContextChanged( panel, CharacterSkinsPanel_Update )
	Signal( uiGlobal.signalDummy, "TrackIsOverScrollBar" )
	RunClientScript( "EnableModelTurn" )
	CharacterSkinsPanel_Update( panel )

	//Signal( panel, "PROTO_StopButtonThumbnailsThink" )
}


void function CharacterSkinsPanel_Update( var panel )
{
	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )

	// cleanup
	foreach ( int flavIdx, ItemFlavor unused in file.characterSkinList )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + flavIdx )
		CustomizeButton_UnmarkForUpdating( button )
	}
	file.characterSkinList.clear()

	CustomizeMenus_SetActionButton( null )

	RunMenuClientFunction( "ClearAllCharacterPreview" )
	Hud_SetVisible( file.blurbPanel, false )

	// setup, but only if we're active
	if ( IsPanelActive( file.panel ) && IsTopLevelCustomizeContextValid() )
	{
		LoadoutEntry entry = Loadout_CharacterSkin( GetTopLevelCustomizeContext() )
		file.characterSkinList = GetLoadoutItemsSortedForMenu( entry, CharacterSkin_GetSortOrdinal )
		FilterCharacterSkinList( file.characterSkinList )

		Hud_InitGridButtons( file.listPanel, file.characterSkinList.len() )
		foreach ( int flavIdx, ItemFlavor flav in file.characterSkinList )
		{
			var button = Hud_GetChild( scrollPanel, "GridButton" + flavIdx )
			CustomizeButton_UpdateAndMarkForUpdating( button, [entry], flav, PreviewCharacterSkin, CanEquipCanBuyCharacterItemCheck )
		}

		CustomizeMenus_SetActionButton( Hud_GetChild( panel, "ActionButton" ) )

		RuiSetString( file.headerRui, "collected", CustomizeMenus_GetCollectedString( entry, file.characterSkinList , false ) )
	}
}


void function CharacterSkinsPanel_OnFocusChanged( var panel, var oldFocus, var newFocus )
{
	if ( !IsValid( panel ) ) // uiscript_reset
		return
	if ( GetParentMenu( panel ) != GetActiveMenu() )
		return

	UpdateFooterOptions()

	if ( IsControllerModeActive() )
		CustomizeMenus_UpdateActionContext( newFocus )
}


void function PreviewCharacterSkin( ItemFlavor flav )
{
	RunClientScript( "UIToClient_PreviewCharacterSkinFromCharacterSkinPanel", ItemFlavor_GetNetworkIndex_DEPRECATED( flav ), ItemFlavor_GetNetworkIndex_DEPRECATED( GetTopLevelCustomizeContext() ) )
	UpdateStoryBlurb( flav )
}


void function UpdateStoryBlurb( ItemFlavor skin )
{
	asset skinAsset = ItemFlavor_GetAsset( skin )
	bool showCredit = skinAsset == $"settings/itemflav/character_skin/revenant/system_failure.rpak"
		|| skinAsset == $"settings/itemflav/character_skin/revenant/crucible.rpak"
	bool hasStory = showCredit || CharacterSkin_HasStoryBlurb( skin )
	Hud_SetVisible( file.blurbPanel, hasStory )
	if ( !hasStory )
		return

	ItemFlavor character = CharacterSkin_GetCharacterFlavor( skin )
	CharacterHudUltimateColorData colorData = CharacterClass_GetHudUltimateColorData( character )

	var rui = Hud_GetRui( file.blurbPanel )
	string heading = showCredit ? Localize( "#SKIN_BLURB_STORY_CREDIT" ) : Localize( "#SKIN_BLURB_STORY_CHARACTER", Localize( ItemFlavor_GetShortName( character ) ) )
	RuiSetString( rui, "characterName", heading )
	RuiSetString( rui, "skinNameText", ItemFlavor_GetLongName( skin ) )
	RuiSetString( rui, "bodyText", showCredit ? "#character_skin_revenant_system_failure_CREDIT" : CharacterSkin_GetStoryBlurbBodyText( skin ) )
	RuiSetImage( rui, "portraitIcon", showCredit ? $"" : ItemFlavor_GetIcon( character ) )
	RuiSetFloat3( rui, "characterColor", SrgbToLinear( showCredit ? ItemFlavor_GetQualityColor( skin ) / 255.0 : colorData.ultimateColor ) )
	RuiSetGameTime( rui, "startTime", Time() )
}


//bool doPIPThumbnails = false
//bool isPanelShown = false
//void function PROTO_TogglePIPThumbnails()
//{
//	doPIPThumbnails = !doPIPThumbnails
//}
//
//void function PROTO_ButtonThumbnailsThink( var panel )
//{
//	EndSignal( panel, "PROTO_StopButtonThumbnailsThink" )
//
//	ItemFlavor customizeContext = GetCustomizeContext()
//
//	table<ItemFlavor, bool> activeFlavorSet = {}
//
//	OnThreadEnd( void function() : ( activeFlavorSet ) {
//		foreach( ItemFlavor flav, bool unused in activeFlavorSet )
//			RunClientScript( "UIToClient_PROTO_StopButtonThumbnail", ItemFlavor_GetRef( flav ) )
//	} )
//
//	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )
//
//	WaitFrame()
//
//	while ( true )
//	{
//		if ( customizeContext != GetCustomizeContext() )
//		{
//			customizeContext = GetCustomizeContext()
//			foreach( ItemFlavor flav, bool unused in activeFlavorSet )
//				RunClientScript( "UIToClient_PROTO_StopButtonThumbnail", ItemFlavor_GetRef( flav ) )
//			activeFlavorSet.clear()
//		}
//
//		for ( int buttonIndex = 0; buttonIndex < file.characterSkinList.len(); buttonIndex++ )
//		{
//			var button            = Hud_GetChild( scrollPanel, "GridButton" + buttonIndex )
//			ItemFlavor itemFlavor = file.characterSkinList[buttonIndex]
//			bool isActive         = (itemFlavor in activeFlavorSet)
//			bool shouldBeActive   = doPIPThumbnails && Hud_IsVisible( button )
//
//			if ( shouldBeActive )
//			{
//				if ( !isActive )
//				{
//					activeFlavorSet[itemFlavor] <- true
//					RunClientScript( "UIToClient_PROTO_StartButtonThumbnail", button, ItemFlavor_GetRef( itemFlavor ) )
//				}
//			}
//			else if ( isActive )
//			{
//				delete activeFlavorSet[itemFlavor]
//				RunClientScript( "UIToClient_PROTO_StopButtonThumbnail", ItemFlavor_GetRef( itemFlavor ) )
//			}
//		}
//
//		WaitFrame()
//	}
//}

void function FilterCharacterSkinList( array<ItemFlavor> characterSkinList )
{
	for ( int i = characterSkinList.len() - 1; i >= 0; i-- )
	{
		if ( !ShouldDisplayCharacterSkin( characterSkinList[i] ) )
			characterSkinList.remove( i )
	}
}

bool function ShouldDisplayCharacterSkin( ItemFlavor characterSkin )
{
	asset skin = ItemFlavor_GetAsset( characterSkin )
	if ( skin == $"settings/itemflav/character_skin/revenant/epicp_v23_outurbanb.rpak"
		|| skin == $"settings/itemflav/character_skin/revenant/epicp_v23_voidsinister.rpak" )
		return false

	if ( GladiatorCardCharacterSkin_ShouldHideIfLocked( characterSkin ) )
	{
		if ( !IsItemFlavorUnlockedForLoadoutSlot( LocalClientEHI(), Loadout_CharacterClass(), characterSkin ) )
			return false
	}

	return true
}