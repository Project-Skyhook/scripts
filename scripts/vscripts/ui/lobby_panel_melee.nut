global function InitMeleePanel

struct
{
	var list
	array<var> buttons
} file

void function InitMeleePanel( var panel )
{
	file.list = Hud_GetChild( panel, "MeleeList" )
	SetPanelTabTitle( panel, "#MELEE" )
	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, MeleePanel_OnShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, MeleePanel_OnHide )
	AddPanelEventHandler_FocusChanged( panel, MeleePanel_OnFocusChanged )

	AddPanelFooterOption( panel, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
	AddPanelFooterOption( panel, LEFT, BUTTON_A, false, "#A_BUTTON_SELECT", "", null, CustomizeMenus_IsFocusedItem )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_EQUIP", "#X_BUTTON_EQUIP", null, CustomizeMenus_IsFocusedItemEquippable )
}

void function MeleePanel_OnShow( var panel )
{
	LoadoutEntry entry = Loadout_MeleeSkin()
	array<ItemFlavor> items = GetValidItemFlavorsForLoadoutSlot( LocalClientEHI(), entry )
	var header = Hud_GetRui( Hud_GetChild( panel, "Header" ) )
	RuiSetString( header, "title", Localize( "#MELEE" ).toupper() )
	RuiSetString( header, "collected", CustomizeMenus_GetCollectedString( entry, items, false ) )

	Hud_InitGridButtons( file.list, items.len() )
	var scrollPanel = Hud_GetChild( file.list, "ScrollPanel" )
	foreach ( int index, ItemFlavor item in items )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + index )
		file.buttons.append( button )
		CustomizeButton_UpdateAndMarkForUpdating( button, [entry], item, PreviewMelee, MeleeEquipStatus )
	}

	CustomizeMenus_SetActionButton( Hud_GetChild( panel, "ActionButton" ) )
	RunClientScript( "EnableModelTurn" )
	thread TrackIsOverScrollBar( file.list )
}

void function MeleePanel_OnHide( var panel )
{
	Signal( uiGlobal.signalDummy, "TrackIsOverScrollBar" )
	RunClientScript( "EnableModelTurn" )
	foreach ( button in file.buttons )
		CustomizeButton_UnmarkForUpdating( button )
	file.buttons.clear()
	CustomizeMenus_SetActionButton( null )
	CustomizeMenus_UpdateActionContext( null )
	RunClientScript( "ClearBattlePassItem" )
	RunMenuClientFunction( "ClearAllCharacterPreview" )
}

void function MeleePanel_OnFocusChanged( var panel, var oldFocus, var newFocus )
{
	if ( !IsValid( panel ) || GetParentMenu( panel ) != GetActiveMenu() )
		return

	if ( IsControllerModeActive() )
		CustomizeMenus_UpdateActionContext( newFocus )
	UpdateFooterOptions()
}

int function MeleeEquipStatus( ItemFlavor item )
{
	return eItemCanEquipCanBuyStatus.CAN_EQUIP_CANNOT_BUY
}

void function PreviewMelee( ItemFlavor item )
{
	// Fists use an empty weapon model. Show the hands on the equipped legend.
	if ( item == Loadout_MeleeSkin().defaultItemFlavor )
	{
		RunClientScript( "ClearBattlePassItem" )
		UI_SetPresentationType( ePresentationType.CHARACTER_SKIN )
		ItemFlavor legend = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterClass() )
		ItemFlavor skin = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterSkin( legend ) )
		RunClientScript( "UIToClient_PreviewCharacterSkin", ItemFlavor_GetNetworkIndex_DEPRECATED( skin ), ItemFlavor_GetNetworkIndex_DEPRECATED( legend ) )
	}
	else
	{
		RunMenuClientFunction( "ClearAllCharacterPreview" )
		UI_SetPresentationType( ePresentationType.BATTLE_PASS )
		RunClientScript( "UIToClient_ItemPresentation", ItemFlavor_GetGUID( item ), -1, 1.0, false, null, false, "battlepass_right_ref" )
	}
}
