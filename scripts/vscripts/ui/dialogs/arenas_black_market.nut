global function InitArenasBlackMarket
global function UI_BlackMarketPage
global function Arenas_UI_BlackMarketItem
global function UI_BlackMarketUser
global function UI_BlackMarketTaken
global function UI_CloseBlackMarket

struct
{
	var menu
	var list
	var quota
	var backer
	array<int> lootIndices
	array<int> counts
	array<int> displayRows
	array<int> categories
	array<string> categoryTitles
	int page
	int remaining
	bool swapWeapons
} file

void function InitArenasBlackMarket( var menu )
{
	file.menu = menu
	Survival_RegisterInventoryMenu( menu )
	Survival_AddPassthroughCommandsToMenu( menu )
	file.list = Hud_GetChild( menu, "ListPanel" )
	file.quota = Hud_GetRui( Hud_GetChild( menu, "Quota" ) )
	file.backer = Hud_GetRui( Hud_GetChild( menu, "MarketPanel" ) )
	RuiSetString( file.backer, "headerMainText", Localize( "#ARENAS_BLACK_MARKET_TITLE" ) )
	RuiSetString( file.backer, "headerOwnerText", "" )
	RuiSetString( file.backer, "headerRightText", Localize( "#NEARBY_ITEMS" ) )
	RuiSetAsset( file.backer, "headerImage", $"" )
	RuiSetAsset( file.backer, "headerBackgroundImage", $"" )
	RuiSetBool( file.backer, "isBlackMarket", true )
	RuiSetInt( file.backer, "blackMarketStage", 0 )
	RuiSetColorAlpha( Hud_GetRui( Hud_GetChild( menu, "ScrollBar" ) ), "scrollBarColor", <1.0, 1.0, 1.0>, 1.0 )
	ListPanel_InitPanel( file.list, BlackMarket_BindItem, BlackMarket_ListDefinition, Survival_CommonButtonInit, true )
	ListPanel_SetExclusiveSelection( file.list, true )
	ListPanel_InitScrollBar( file.list, Hud_GetChild( menu, "ScrollBar" ) )
	ListPanel_SetButtonHandler( file.list, UIE_CLICK, BlackMarket_OnTake )
	ListPanel_SetItemWidthCallback( file.list, BlackMarket_ItemWidth )
	ListPanel_SetItemHeightCallback( file.list, BlackMarket_ItemHeight )
	ListPanel_SetItemHeaderCheckCallback( file.list, BlackMarket_IsHeader )
	foreach ( string name in ["PreviousPage", "NextPage"] )
	{
		var button = Hud_GetChild( menu, name )
		RuiSetString( Hud_GetRui( button ), "buttonText", name == "PreviousPage" ? "#ARENAS_BLACK_MARKET_PREVIOUS" : "#ARENAS_BLACK_MARKET_NEXT" )
		AddButtonEventHandler( button, UIE_CLICK, BlackMarket_OnPage )
	}
	AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, BlackMarket_OnOpen )
	AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, BlackMarket_OnClose )
	AddMenuEventHandler( menu, eUIEvent.MENU_NAVIGATE_BACK, UI_CloseBlackMarket )
	AddMenuEventHandler( menu, eUIEvent.MENU_INPUT_MODE_CHANGED, BlackMarket_UpdateInput )
	AddMenuFooterOption( menu, LEFT, BUTTON_B, true, "#B_BUTTON_CLOSE", "#CLOSE" )
	AddMenuFooterOption( menu, LEFT, KEY_TAB, true, "", "", BlackMarket_OnCloseInput, PROTO_ShouldInventoryFooterHack )
	// These map-time menus are created after InitFooterOptions has bound its
	// existing controls. Bind this menu's close footer when it is created.
	array<var> footerButtons = GetElementsByClassname( menu, "LeftRuiFooterButtonClass" )
	footerButtons.extend( GetElementsByClassname( menu, "RightRuiFooterButtonClass" ) )
	foreach ( var button in footerButtons )
		Hud_AddEventHandler( button, UIE_CLICK, BlackMarket_OnCloseInput )
}

ListPanelListDef function BlackMarket_ListDefinition( var panel )
{
	ListPanelListDef definition
	definition.itemCount = file.displayRows.len()
	return definition
}

float function BlackMarket_ItemWidth( var panel, int index )
{
	if ( index < 0 || index >= file.displayRows.len() )
		return 1.0
	int row = file.displayRows[index]
	if ( row < 0 )
		return 1.0
	LootData item = SURVIVAL_Loot_GetLootDataByIndex( file.lootIndices[row] )
	if ( item.lootType == eLootType.MAINWEAPON )
		return 0.5
	if ( item.lootType == eLootType.AMMO )
		return 0.2
	return 1.0
}

float function BlackMarket_ItemHeight( var panel, int index )
{
	if ( index < 0 || index >= file.displayRows.len() )
		return 1.0
	if ( file.displayRows[index] < 0 )
		return 30.0 / 68.0
	LootData item = SURVIVAL_Loot_GetLootDataByIndex( file.lootIndices[file.displayRows[index]] )
	return item.lootType == eLootType.MAINWEAPON || item.lootType == eLootType.AMMO ? 100.0 / 68.0 : 1.0
}

bool function BlackMarket_IsHeader( var panel, int index )
{
	return index >= 0 && index < file.displayRows.len() && file.displayRows[index] < 0
}

void function UI_BlackMarketPage( int page, int remaining, int limit, bool hasNext, bool hasItems, bool ownTeam, string name, asset portrait, asset background, bool swapWeapons )
{
	ArenasUI_EnsureMenusInitialized()
	if ( !IsFullyConnected() )
		return
	// Clear the old selection while its rows still exist, and request focus
	// before refreshing. The new page may be empty or contain only one item.
	Signal( uiGlobal.signalDummy, "StartGroundItemExtendedUse" )
	ListPanel_ClearSelection( file.list )
	ListPanel_FocusFirstItem( file.list, true )
	file.page = page
	file.remaining = remaining
	file.swapWeapons = swapWeapons
	RuiSetInt( file.backer, "blackMarketStage", remaining <= 0 ? 2 : remaining == 1 ? 1 : 0 )
	file.lootIndices.clear()
	file.counts.clear()
	file.displayRows.clear()
	file.categories.clear()
	file.categoryTitles.clear()
	ListPanel_Refresh( file.list )
	RuiSetInt( file.quota, "useCountMax", limit )
	RuiSetBool( file.quota, "isMyTeamsBlackMarket", ownTeam )
	Hud_SetVisible( Hud_GetChild( file.menu, "Empty" ), !hasItems )
	Hud_SetVisible( Hud_GetChild( file.menu, "PreviousPage" ), page > 0 )
	Hud_SetVisible( Hud_GetChild( file.menu, "NextPage" ), hasNext )
	if ( !IsMenuInMenuStack( file.menu ) )
		AdvanceMenu( file.menu )
}

void function Arenas_UI_BlackMarketItem( int index, int lootIndex, int count, int category, string categoryTitle )
{
	if ( !IsFullyConnected() || file.menu == null || !IsMenuInMenuStack( file.menu ) )
		return
	if ( index < 0 || index >= 128 || !SURVIVAL_Loot_IsLootIndexValid( lootIndex ) )
		return
	// Reliable item RPCs arrive in list order, after the page reset.
	if ( index > file.lootIndices.len() )
		return
	bool initialItem = index == 0 && file.lootIndices.len() == 0
	if ( index == file.lootIndices.len() )
	{
		if ( file.categories.len() == 0 || file.categories.top() != category )
		{
			file.displayRows.append( -1 )
			file.categories.append( category )
			file.categoryTitles.append( categoryTitle )
		}
		file.displayRows.append( index )
		file.categories.append( category )
		file.categoryTitles.append( "" )
		file.lootIndices.append( lootIndex )
		file.counts.append( count )
	}
	else
	{
		file.lootIndices[index] = lootIndex
		file.counts[index] = count
	}
	if ( initialItem )
		ListPanel_FocusFirstItem( file.list, true )
	ListPanel_Refresh( file.list )
}

// Imported market RUIs reserve zero for invalid loot. The local enum starts
// at main weapon, so pass the explicit layout codes for both market views.
int function BlackMarket_ItemLayout( LootData item )
{
	if ( item.lootType == eLootType.MAINWEAPON )
		return 1
	if ( item.lootType == eLootType.AMMO )
		return 2
	return 0
}

asset function BlackMarket_AmmoIcon( LootData item )
{
	if ( item.lootType == eLootType.MAINWEAPON && SURVIVAL_Loot_IsRefValid( item.ammoType ) )
		return SURVIVAL_Loot_GetLootDataByRef( item.ammoType ).hudIcon
	return $""
}

void function BlackMarket_BindItem( var panel, var button, int index )
{
	if ( index < 0 || index >= file.displayRows.len() )
		return
	int row = file.displayRows[index]
	var rui = Hud_GetRui( button )
	Hud_ClearToolTipData( button )
	if ( row < 0 )
	{
		RuiSetString( rui, "label", Localize( file.categoryTitles[index] ) )
		RuiSetBool( rui, "isBlackMarket", true )
		RuiSetColorAlpha( rui, "categoryHeaderTextCol", <1.0, 1.0, 1.0>, 1.0 )
		UISize screenSize = GetScreenSize()
		float scale = float( screenSize.height ) / 1080.0
		float y = float( Hud_GetY( button ) ) / scale
		RuiSetFloat2( rui, "categoryPos", <0.0, y, 0.0> )
		// Match the list's scaled integer cell widths and gaps, including
		// the next category's actual origin. Float-only estimates can wrap
		// the five ammo cells differently from the rendered grid.
		int panelWidth = Hud_GetWidth( panel )
		int baseHeight = ListPanel_GetBaseButtonHeight( panel )
		int paddingHoriz = ContentScaledXAsInt( 8 )
		int paddingVert = ContentScaledYAsInt( 8 ) - (2 * screenSize.height / 1080)
		int x = 0
		int rowY = 0
		int rowHeight = 0
		int categoryEnd = 0
		for ( int next = index; next < file.displayRows.len(); ++next )
		{
			float fraction = clamp( BlackMarket_ItemWidth( panel, next ), 0.001, 1.0 )
			int width = maxint( 1, int( fraction * (panelWidth + paddingHoriz) ) - paddingHoriz )
			int height = int( BlackMarket_ItemHeight( panel, next ) * baseHeight )
			bool header = BlackMarket_IsHeader( panel, next )
			if ( x > 0 && (header || x + width > panelWidth) )
			{
				rowY += rowHeight + paddingVert
				x = 0
				rowHeight = 0
			}
			if ( next > index && header )
			{
				categoryEnd = rowY
				break
			}
			rowHeight = maxint( rowHeight, height )
			x += width + paddingHoriz
			categoryEnd = rowY + rowHeight
		}
		RuiSetFloat( rui, "categoryHeightRemaining", max( 0.0, y + float( categoryEnd ) / scale ) )
		Hud_SetLocked( button, false )
		Hud_SetEnabled( button, false )
		return
	}
	LootData item = SURVIVAL_Loot_GetLootDataByIndex( file.lootIndices[row] )
	bool weapon = item.lootType == eLootType.MAINWEAPON
	string title = item.lootType == eLootType.AMMO ? format( "%d", file.counts[row] ) : item.pickupString
	if ( weapon && file.counts[row] > 1 )
		title = format( "%s   x%d", Localize( title ), file.counts[row] )
	RuiSetString( rui, "buttonText", title )
	RuiSetImage( rui, "iconImage", item.hudIcon )
	RuiSetInt( rui, "lootTier", item.tier )
	RuiSetInt( rui, "lootType", BlackMarket_ItemLayout( item ) )
	RuiSetInt( rui, "count", weapon ? 1 : file.counts[row] )
	RuiSetBool( rui, "isPinged", false )
	RuiSetBool( rui, "isUpgrade", false )
	RuiSetBool( rui, "isRelevant", true )
	RuiSetBool( rui, "isUsable", true )
	RuiSetBool( rui, "isClickable", true )
	RuiSetBool( rui, "isBlocked", false )
	RuiSetBool( rui, "isDimmed", false )
	RuiSetBool( rui, "isSpecialItem", false )
	RuiSetAsset( rui, "dibsAvatar", $"" )
	Hud_SetEnabled( button, true )
	RuiSetAsset( rui, "ammoTypeImage", BlackMarket_AmmoIcon( item ) )
	Hud_SetLocked( button, file.remaining <= 0 && item.lootType != eLootType.AMMO )
	ToolTipData tooltip
	tooltip.titleText = item.pickupString
	tooltip.descText = item.desc
	if ( weapon && file.swapWeapons && file.remaining > 0 )
		tooltip.descText = Localize( "#LOOT_ACTION_HOLD", "%[A_BUTTON|MOUSE1]%", Localize( "#LOOT_ACTION_SWAP" ) ) + "\n" + Localize( item.desc )
	Hud_SetToolTipData( button, tooltip )
}

void function UI_BlackMarketUser( int slot, string name, int used, float lastUse, asset portrait, asset background )
{
	ArenasUI_EnsureMenusInitialized()
	if ( slot < 0 || slot >= 3 )
		return
	string prefix = "player" + slot
	RuiSetString( file.quota, prefix + "Name", name )
	RuiSetInt( file.quota, prefix + "UseCount", used )
	RuiSetFloat( file.quota, prefix + "LastPickupTime", lastUse )
	RuiSetAsset( file.quota, prefix + "CharImage", portrait )
	RuiSetAsset( file.quota, prefix + "CharBGImage", background )
}

void function UI_BlackMarketTaken( int playerSlot, int itemSlot, int lootIndex, int count )
{
	if ( playerSlot < 0 || playerSlot >= 3 || itemSlot < 0 || itemSlot >= 3 )
		return
	var panel = Hud_GetChild( file.menu, "Taken" + playerSlot + "_" + itemSlot )
	bool valid = SURVIVAL_Loot_IsLootIndexValid( lootIndex )
	Hud_SetVisible( panel, valid )
	if ( !valid )
		return
	LootData item = SURVIVAL_Loot_GetLootDataByIndex( lootIndex )
	var rui = Hud_GetRui( panel )
	RuiSetImage( rui, "iconImage", item.hudIcon )
	RuiSetImage( rui, "ammoTypeImage", BlackMarket_AmmoIcon( item ) )
	RuiSetInt( rui, "count", count )
	RuiSetInt( rui, "lootTier", item.tier )
	RuiSetInt( rui, "lootType", BlackMarket_ItemLayout( item ) )
	RuiSetBool( rui, "isFocused", false )
	RuiSetBool( rui, "isFullyKitted", item.lootType == eLootType.MAINWEAPON && item.tier == 4 )
}

void function BlackMarket_OnTake( var panel, var button, int index )
{
	if ( !IsFullyConnected() || GetActiveMenu() != file.menu )
		return
	if ( index < 0 || index >= file.displayRows.len() )
		return
	int row = file.displayRows[index]
	if ( row < 0 || Hud_IsLocked( button ) )
		return

	int lootIndex = file.lootIndices[row]
	string command = "ArenasBlackMarketTake " + row + " " + file.page + " " + lootIndex
	if ( file.swapWeapons && SURVIVAL_Loot_GetLootDataByIndex( lootIndex ).lootType == eLootType.MAINWEAPON )
		thread BlackMarket_HoldSwap( panel, button, index, command )
	else
		ClientCommand( command )
}

void function BlackMarket_HoldSwap( var panel, var button, int index, string command )
{
	if ( Survival_HoldListItem( panel, Hud_GetChild( file.menu, "HoldToUseElem" ), button, index, 0.4 ) )
		ClientCommand( command + " swap" )
}

void function BlackMarket_OnPage( var button )
{
	Signal( uiGlobal.signalDummy, "StartGroundItemExtendedUse" )
	ClientCommand( "ArenasBlackMarketPage " + (file.page + int( Hud_GetScriptID( button ) )) )
}

void function BlackMarket_OnOpen()
{
	RunClientScript( "Arenas_SetWeaponHudMarketOpen", true )
	RegisterButtonPressedCallback( KEY_ESCAPE, BlackMarket_OnCloseInput )
	RegisterButtonPressedCallback( KEY_TAB, BlackMarket_OnCloseInput )
	ListPanel_SetActive( file.list, true )
	BlackMarket_UpdateInput()
	SetBlurEnabled( false )
}

void function BlackMarket_OnCloseInput( var button )
{
	UI_CloseBlackMarket()
}

void function BlackMarket_UpdateInput()
{
	// This private menu handles its own close keys. The native inventory
	// command context belongs to the stock menus and consumes those keys.
	SetMenuReceivesCommands( file.menu, false )
}

void function UI_CloseBlackMarket()
{
	if ( file.menu != null && GetActiveMenu() == file.menu )
		CloseActiveMenu()
}

void function BlackMarket_OnClose()
{
	Signal( uiGlobal.signalDummy, "StartGroundItemExtendedUse" )
	DeregisterButtonPressedCallback( KEY_ESCAPE, BlackMarket_OnCloseInput )
	DeregisterButtonPressedCallback( KEY_TAB, BlackMarket_OnCloseInput )
	ListPanel_SetActive( file.list, false )
	ListPanel_ClearSelection( file.list )
	SetBlurEnabled( false )
	if ( IsFullyConnected() )
	{
		RunClientScript( "Arenas_SetWeaponHudMarketOpen", false )
		RunClientScript( "CloseMarketUI" )
		ClientCommand( "ClientCallback_CloseBlackMarket" )
	}
}

