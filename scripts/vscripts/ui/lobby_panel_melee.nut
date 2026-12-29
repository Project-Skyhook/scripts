global function InitMeleePanel

struct
{
	var list
	var fistsImage
	table layout = {}
	array<var> buttons
} file

void function InitMeleePanel( var panel )
{
	file.list = Hud_GetChild( panel, "MeleeList" )
	file.fistsImage = Hud_GetChild( panel, "FistsImage" )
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
	UI_SetPresentationType( ePresentationType.COLLECTION_EVENT )
	LoadoutEntry entry = Loadout_MeleeSkin()
	array<ItemFlavor> items = GetValidItemFlavorsForLoadoutSlot( LocalClientEHI(), entry )
	var headerPanel = Hud_GetChild( panel, "Header" )
	var header = Hud_GetRui( headerPanel )
	string title = Localize( "#MELEE" )
	// A group with one skin exposes its row directly, without a dropdown.
	array<table> rows = []
	foreach ( ItemFlavor item in items )
		rows.append( { meleeSkins = [ { name = Localize( ItemFlavor_GetLongName( item ) ) } ] } )
	file.layout = RTK_BindLayout( "ui_rtk/menus/melee/legend_melee_panel.rpak", 1920, 1080,
		{ listHeader = title, meleeSkins = rows, equippedToLegendIcons = [] } )
	if ( "Screen/Title" in file.layout )
	{
		var label = file.layout["Screen/Title"]
		RTK_PlacePanel( panel, headerPanel, label )
		title = RTK_GetText( label )
	}
	if ( "Screen/FistsImage" in file.layout )
		RTK_PlacePanel( panel, file.fistsImage, file.layout["Screen/FistsImage"] )
	RuiSetString( header, "title", title )
	RuiSetString( header, "collected", CustomizeMenus_GetCollectedString( entry, items, false ) )

	Hud_InitGridButtons( file.list, items.len() )
	var scrollPanel = Hud_GetChild( file.list, "ScrollPanel" )
	foreach ( int index, ItemFlavor item in items )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + index )
		file.buttons.append( button )
		CustomizeButton_UpdateAndMarkForUpdating( button, [entry], item, PreviewMelee, MeleeEquipStatus )
	}

	var list = RTK_GetControl( file.layout, "LegendMeleeScreen.itemList" )
	if ( list != null )
		RTK_RenderItemList( panel, file.list, file.layout, list, items.len() )

	var action = Hud_GetChild( panel, "ActionButton" )
	var equip = RTK_GetControl( file.layout, "LegendMeleeScreen.equipButton" )
	if ( equip != null )
		RTK_PlacePanel( panel, action, equip )
	CustomizeMenus_SetActionButton( action )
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
	Hud_Hide( file.fistsImage )
	file.layout.clear()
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
	bool isDefault = item == Loadout_MeleeSkin().defaultItemFlavor
	bool hasImage = "Screen/FistsImage" in file.layout && RTK_BindImage( file.fistsImage, file.layout["Screen/FistsImage"], { ["*.isDefault"] = isDefault } )
	if ( hasImage )
	{
		RunClientScript( "ClearBattlePassItem" )
		RunMenuClientFunction( "ClearAllCharacterPreview" )
		UI_SetPresentationType( ePresentationType.COLLECTION_EVENT )
	}
	else if ( isDefault )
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
		UI_SetPresentationType( ePresentationType.WEAPON_CATEGORY )
		float scale = MeleeSkin_GetMainWeaponClassname( item ) == "mp_weapon_baseball_bat_primary" ? 0.62 : 1.5
		RunClientScript( "UIToClient_ItemPresentation", ItemFlavor_GetGUID( item ), -1, scale, false, null, false, "customize_weapon_ref" )
	}
}
