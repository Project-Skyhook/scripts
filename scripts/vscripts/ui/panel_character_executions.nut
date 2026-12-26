global function InitCharacterExecutionsPanel

struct ExecutionPreview
{
	asset video
	string title
}

struct
{
	table<asset, ExecutionPreview> previews
	var                    panel
	var                    headerRui
	var                    listPanel
	array<ItemFlavor>      characterExecutionList

	var   videoRui
	int   videoChannel = -1
	asset currentVideo = $""
} file

void function InitCharacterExecutionsPanel( var panel )
{
	// Several legends share a gameplay execution. Their preview belongs to the selected character.
	AddExecutionPreview( $"settings/itemflav/character/alter.rpak", "#ALTER_EXECUTION_DEFAULT_PREVIEW", $"media/character_executions/alter_execution_default" )
	AddExecutionPreview( $"settings/itemflav/character/ash.rpak", "#ASH_EXECUTION_DEFAULT_PREVIEW", $"media/character_executions/ash_execution_default" )
	AddExecutionPreview( $"settings/itemflav/character/ballistic.rpak", "#BALLISTIC_EXECUTION_HOMINGKNOCKOUT_PREVIEW", $"media/character_executions/ballistic_execution_homingknockout" )
	AddExecutionPreview( $"settings/itemflav/character/catalyst.rpak", "#CATALYST_EXECUTION_CHOKING_PREVIEW", $"media/character_executions/catalyst_execution_choking" )
	AddExecutionPreview( $"settings/itemflav/character/conduit.rpak", "#CONDUIT_EXECUTION_DEFAULT_PREVIEW", $"media/character_executions/conduit_execution_default" )
	AddExecutionPreview( $"settings/itemflav/character/fuse.rpak", "#FINISHER_042", $"media/character_executions/Fuse_headbutt" )
	AddExecutionPreview( $"settings/itemflav/character/horizon.rpak", "#FINISHER_041", $"media/character_executions/horizon_execution_repulsorpush" )
	AddExecutionPreview( $"settings/itemflav/character/loba.rpak", "#LOBA_EXECUTION_STOMP_PREVIEW", $"media/character_executions/Loba_execution_stomp" )
	AddExecutionPreview( $"settings/itemflav/character/madmaggie.rpak", "#MADMAGGIE_EXECUTION_DEFAULT_PREVIEW", $"media/character_executions/madmaggie_execution_default" )
	AddExecutionPreview( $"settings/itemflav/character/newcastle.rpak", "#NEWCASTLE_EXECUTION_HERO_PREVIEW", $"media/character_executions/newcastle_execution_hero" )
	AddExecutionPreview( $"settings/itemflav/character/rampart.rpak", "#FINISHER_036", $"media/character_executions/rampart_execution_begging" )
	AddExecutionPreview( $"settings/itemflav/character/revenant.rpak", "#FINISHER_029", $"media/character_executions/revenant_execution_default" )
	AddExecutionPreview( $"settings/itemflav/character/seer.rpak", "#FINISHER_047", $"media/character_executions/Seer_roundhouse" )
	AddExecutionPreview( $"settings/itemflav/character/valkyrie.rpak", "#FINISHER_045", $"media/character_executions/valk_finisher_takeoff" )
	AddExecutionPreview( $"settings/itemflav/character/vantage.rpak", "#VANTAGE_EXECUTION_BOOST_PREVIEW", $"media/character_executions/vantage_execution_boost" )
	AddExecutionPreview( $"settings/itemflav/character_execution/mirage/hologram.rpak", "#FINISHER_023", $"media/character_executions/mirage_execution_joker" )
	AddExecutionPreview( $"settings/itemflav/character_execution/bangalore/prototype2.rpak", "#character_execution_bangalore_prototype1_NAME", $"media/character_executions/bangalore_execution_weapon_steal" )

	file.panel = panel
	file.listPanel = Hud_GetChild( panel, "CharacterExecutionList" )
	file.headerRui = Hud_GetRui( Hud_GetChild( panel, "Header" ) )
	file.videoRui = Hud_GetRui( Hud_GetChild( panel, "Video" ) )

	SetPanelTabTitle( panel, "#FINISHER" )
	RuiSetString( file.headerRui, "title", Localize( "#OWNED" ).toupper() )

	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, CharacterExecutionsPanel_OnShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, CharacterExecutionsPanel_OnHide )
	AddPanelEventHandler_FocusChanged( panel, CharacterExecutionsPanel_OnFocusChanged )

	AddPanelFooterOption( panel, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
	AddPanelFooterOption( panel, LEFT, BUTTON_A, false, "#A_BUTTON_SELECT", "", null, CustomizeMenus_IsFocusedItem )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_UNLOCK_LEGEND", "#X_BUTTON_UNLOCK_LEGEND", null, CustomizeMenus_IsFocusedItemParentItemLocked )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_EQUIP", "#X_BUTTON_EQUIP", null, CustomizeMenus_IsFocusedItemEquippable )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_UNLOCK", "#X_BUTTON_UNLOCK", null, CustomizeMenus_IsFocusedItemLocked )
	//AddPanelFooterOption( panel, LEFT, BUTTON_DPAD_LEFT, false, "#TRIGGERS_CHANGE_LEGEND", "", CustomizeCharacterMenu_PrevButton_OnActivate )
	//AddPanelFooterOption( panel, LEFT, BUTTON_DPAD_RIGHT, false, "", "", CustomizeCharacterMenu_NextButton_OnActivate )
	//AddPanelFooterOption( panel, LEFT, BUTTON_TRIGGER_LEFT, false, "", "", CustomizeCharacterMenu_PrevButton_OnActivate )
	//AddPanelFooterOption( panel, LEFT, BUTTON_TRIGGER_RIGHT, false, "", "", CustomizeCharacterMenu_NextButton_OnActivate )

	file.videoChannel = ReserveVideoChannel()
	RuiSetInt( file.videoRui, "channel", file.videoChannel )
}


void function CharacterExecutionsPanel_OnShow( var panel )
{
	AddCallback_OnTopLevelCustomizeContextChanged( panel, CharacterExecutionsPanel_Update )
	CharacterExecutionsPanel_Update( panel )

	UI_SetPresentationType( ePresentationType.CHARACTER_CARD )
}


void function CharacterExecutionsPanel_OnHide( var panel )
{
	RemoveCallback_OnTopLevelCustomizeContextChanged( panel, CharacterExecutionsPanel_Update )
	CharacterExecutionsPanel_Update( panel )
}


void function CharacterExecutionsPanel_Update( var panel )
{
	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )

	// cleanup
	foreach ( int flavIdx, ItemFlavor unused in file.characterExecutionList )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + flavIdx )
		CustomizeButton_UnmarkForUpdating( button )
	}
	file.characterExecutionList.clear()

	StopVideoOnChannel( file.videoChannel )
	file.currentVideo = $""

	// setup, but only if we're active
	if ( IsPanelActive( file.panel ) )
	{
		ItemFlavor character = GetTopLevelCustomizeContext()
		LoadoutEntry entry   = Loadout_CharacterExecution( character )
		file.characterExecutionList = GetLoadoutItemsSortedForMenu( entry, CharacterExecution_GetSortOrdinal )

		Hud_InitGridButtons( file.listPanel, file.characterExecutionList.len() )
		foreach ( int flavIdx, ItemFlavor flav in file.characterExecutionList )
		{
			var button = Hud_GetChild( scrollPanel, "GridButton" + flavIdx )
			CustomizeButton_UpdateAndMarkForUpdating( button, [entry], flav, PreviewCharacterExecution, CanEquipCanBuyCharacterItemCheck, false, UpdateExecutionPreviewButton )
		}

		RuiSetString( file.headerRui, "collected", CustomizeMenus_GetCollectedString( entry, file.characterExecutionList, false ) )
	}
}


void function CharacterExecutionsPanel_OnFocusChanged( var panel, var oldFocus, var newFocus )
{
	if ( !IsValid( panel ) ) // uiscript_reset
		return
	if ( GetParentMenu( panel ) != GetActiveMenu() )
		return

	UpdateFooterOptions()
}


void function AddExecutionPreview( asset key, string title, asset video )
{
	ExecutionPreview preview
	preview.title = title
	preview.video = video
	file.previews[key] <- preview
}


asset function ExecutionPreviewKey( ItemFlavor flav )
{
	asset key = ItemFlavor_GetAsset( flav )
	if ( key == $"settings/itemflav/character_execution/dummie/default.rpak" )
		return ItemFlavor_GetAsset( GetTopLevelCustomizeContext() )

	return key
}


void function UpdateExecutionPreviewButton( ItemFlavor flav, var rui )
{
	asset key = ExecutionPreviewKey( flav )
	if ( key in file.previews )
	{
		RuiSetString( rui, "buttonText", Localize( file.previews[key].title ) )
		if ( key != ItemFlavor_GetAsset( flav ) )
			RuiSetInt( rui, "quality", eQuality.COMMON )
	}
}


void function PreviewCharacterExecution( ItemFlavor flav )
{
	asset key = ExecutionPreviewKey( flav )
	asset desiredVideo = key in file.previews ? file.previews[key].video : CharacterExecution_GetExecutionVideo( flav )

	if ( file.currentVideo != desiredVideo ) // don't restart video if it is already playing
	{
		file.currentVideo = desiredVideo
		StartVideoOnChannel( file.videoChannel, desiredVideo, true, 0.0 )
	}
}


