global function InitArenasS9BuyMenu

global function ClientToUI_Arenas_OpenBuyMenu
global function ClientToUI_Arenas_CloseBuyMenu
global function ClientToUI_Arenas_RefreshBuyMenu
global function ClientToUI_Arenas_UpdateAirdropPreview
global function ClientToUI_Arenas_SetRoundNumber
global function ClientToUI_Arenas_SetDevBrowserMode

const int ROWS = 4
const int COLS = 5

struct
{
	var menu
	var buyInfo
	var airdropPreview
	var playerLoadout
	var squadMateLoadout0
	var squadMateLoadout1
	var abilityLabel
	var roundLabel

	int tabIndex = 0
	int pendingRoundNum = 1
	int pendingAirdropContentID0 = -1
	int pendingAirdropContentID1 = -1
	int pendingAirdropContentID2 = -1
	bool playIntroTransition = false
	bool devBrowserMode = false
	bool hasAirdropPreview = false
	int devBrowserTabCount = 3

	array<var> weaponTabButtons
	array<var> weaponButtons
	array<var> buyButtons
	array<var> equipmentIcons
	array<var> devBrowserHiddenElements
} file

void function InitArenasS9BuyMenu( var newMenuArg ) //
{
	var menu = newMenuArg
	file.menu = menu

	SetMenuReceivesCommands( file.menu, true )
	Hud_SetCommandHandler( file.menu, OnCommandEvent )

	AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, OnArenasBuyMenu_Open )
	//
	AddMenuEventHandler( menu, eUIEvent.MENU_SHOW, OnArenasBuyMenu_Show )
	AddMenuEventHandler( menu, eUIEvent.MENU_HIDE, OnArenasBuyMenu_Hide )
	AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, OnArenasBuyMenu_Close )
	AddMenuEventHandler( menu, eUIEvent.MENU_NAVIGATE_BACK, OnArenasBuyMenu_NavBack )

	file.buyInfo 			= Hud_GetChild( file.menu, "ArenasTotalMaterials" )
	file.airdropPreview		= Hud_GetChild( file.menu, "AirdropPreview" )
	ClientToUI_Arenas_UpdateAirdropPreview( file.pendingAirdropContentID0, file.pendingAirdropContentID1, file.pendingAirdropContentID2 )
	file.abilityLabel		= Hud_GetChild( file.menu, "Ability_Label" )
	file.roundLabel			= Hud_GetChild( file.menu, "Round_Label" )
	ClientToUI_Arenas_SetRoundNumber( file.pendingRoundNum )
	file.playerLoadout		= Hud_GetChild( file.menu, "Player_Loadout" )
	file.squadMateLoadout0	= Hud_GetChild( file.menu, "SquadMate_Loadout_0" )
	file.squadMateLoadout1	= Hud_GetChild( file.menu, "SquadMate_Loadout_1" )

	file.weaponTabButtons = GetElementsByClassname( file.menu, "ArenasWeaponTab" )
	foreach ( button in file.weaponTabButtons )
		AddButtonEventHandler( button, UIE_CLICK, OnWeaponTabClick )

	file.weaponButtons = GetElementsByClassname( file.menu, "ArenasWeaponButton" )
	foreach ( button in file.weaponButtons )
	{
		AddButtonEventHandler( button, UIE_CLICK, OnBuyButtonClick )
		AddButtonEventHandler( button, UIE_CLICKRIGHT, OnBuyButtonRightClick )
		//
	}

	file.buyButtons = GetElementsByClassname( file.menu, "ArenasBuyButton" )
	foreach ( button in file.buyButtons )
	{
		AddButtonEventHandler( button, UIE_CLICK, OnBuyButtonClick )
		AddButtonEventHandler( button, UIE_CLICKRIGHT, OnBuyButtonRightClick )
	}

	file.equipmentIcons = GetElementsByClassname( file.menu, "ArenasEquipment" )

	file.devBrowserHiddenElements.append( file.buyInfo )
	file.devBrowserHiddenElements.append( file.playerLoadout )
	file.devBrowserHiddenElements.append( file.abilityLabel )
	file.devBrowserHiddenElements.append( file.roundLabel )
	file.devBrowserHiddenElements.append( Hud_GetChild( file.menu, "Consumables_Label" ) )
	file.devBrowserHiddenElements.append( Hud_GetChild( file.menu, "LeftFrame" ) )
	file.devBrowserHiddenElements.append( Hud_GetChild( file.menu, "RightFrame" ) )
	file.devBrowserHiddenElements.append( Hud_GetChild( file.menu, "TabLeftPrompt" ) )
	file.devBrowserHiddenElements.append( Hud_GetChild( file.menu, "TabRightPrompt" ) )
	foreach ( button in file.buyButtons )
		file.devBrowserHiddenElements.append( button )
	foreach ( equipment in file.equipmentIcons )
		file.devBrowserHiddenElements.append( equipment )

	AddMenuFooterOption( menu, LEFT, BUTTON_B, true, "#B_BUTTON_CLOSE", "#CLOSE", OnArenasClosePressed )
	AddMenuFooterOption( menu, LEFT, KEY_TAB, false, "", "", OnArenasClosePressed )
	AddMenuFooterOption( menu, LEFT, BUTTON_Y, false, "", "", OnButtonYPress )
	AddMenuFooterOption( menu, LEFT, BUTTON_SHOULDER_LEFT, true, "", "", OnPreviousTab )
	AddMenuFooterOption( menu, LEFT, BUTTON_SHOULDER_RIGHT, true, "", "", OnNextTab )

	#if(PC_PROG)
		// Arena menus are registered lazily after arenas_ui.rpak mounts, after
		// InitFooterOptions has attached mouse handlers to the startup menus.
		// Bind this menu's visible footer explicitly so clicking CLOSE invokes
		// the same path as BUTTON_B/Tab instead of only focusing the footer RUI.
		array<var> leftFooterButtons = GetElementsByClassname( menu, "LeftRuiFooterButtonClass" )
		if ( leftFooterButtons.len() > 0 )
			Hud_AddEventHandler( leftFooterButtons[0], UIE_CLICK, OnArenasClosePressed )
	#endif

	#if(PC_PROG)
		AddMenuFooterOption( menu, RIGHT, KEY_ENTER, true, "", "", UI_OnLoadoutButton_Enter )
	#endif

	AddMenuVarChangeHandler( "isGamepadActive", UpdateTabPrompts )
	UpdateTabPrompts()
}

void function ClientToUI_Arenas_OpenBuyMenu( bool playIntroTransition )
{
	ArenasUI_EnsureMenusInitialized()
	file.playIntroTransition = playIntroTransition
	CloseAllMenus()
	AdvanceMenu( file.menu )
}

void function ClientToUI_Arenas_SetDevBrowserMode( bool enabled, int tabCount = 0 )
{
	file.devBrowserMode = enabled
	if ( tabCount > 0 )
		file.devBrowserTabCount = tabCount
	if ( file.menu == null )
		return

	// Dev mode expands the entire weapon browser to 1080 units so all eight
	// category tabs remain in one readable row.
	int devTabWidth = file.devBrowserTabCount > 0 ? 1080 / file.devBrowserTabCount : 240
	foreach ( button in file.weaponTabButtons )
		Hud_SetWidth( button, enabled ? devTabWidth : Hud_GetBaseWidth( button ) )
	foreach ( button in file.weaponButtons )
		Hud_SetWidth( button, enabled ? 360 : Hud_GetBaseWidth( button ) )

	foreach ( element in file.devBrowserHiddenElements )
	{
		if ( element != null )
			Hud_SetVisible( element, !enabled )
	}
	// The squad panels draw an empty frame even when their RUI has no player.
	bool solo = GetCurrentPlaylistVarInt( "max_team_size", 3 ) == 1
	bool showSquad = !enabled && !solo
	Hud_SetX( file.playerLoadout, solo ? ContentScaledXAsInt( -451 ) : Hud_GetBaseX( file.playerLoadout ) )
	Hud_SetVisible( file.squadMateLoadout0, showSquad )
	Hud_SetVisible( file.squadMateLoadout1, showSquad )
	if ( file.airdropPreview != null )
		Hud_SetVisible( file.airdropPreview, !enabled && file.hasAirdropPreview )
}

void function OnArenasBuyMenu_Open()
{
	RunClientScript( "UIToClient_ArenasBuyMenuOpen" )

	if( file.playIntroTransition )
		thread _PlayIntroTransition()
}

void function OnArenasBuyMenu_Show()
{
	ClientToUI_Arenas_RefreshBuyMenu()
	ClientToUI_Arenas_SetDevBrowserMode( file.devBrowserMode )
	RunClientScript( "UIToClient_ArenasBuyMenuShow" )
	RegisterButtonPressedCallback( MOUSE_MIDDLE, OnMouseMiddlePress )
}

void function OnArenasBuyMenu_Hide()
{
	RunClientScript( "UIToClient_ArenasBuyMenuHide" )
	DeregisterButtonPressedCallback( MOUSE_MIDDLE, OnMouseMiddlePress )
}

void function OnArenasBuyMenu_Close()
{
	RunClientScript( "UIToClient_ArenasBuyMenuClose" )
	file.playIntroTransition = false
}

void function OnArenasBuyMenu_NavBack()
{
	ClientToUI_Arenas_CloseBuyMenu()
}

void function OnArenasClosePressed( var button )
{
	ClientToUI_Arenas_CloseBuyMenu()
}

void function OnCommandEvent( var element, string binding )
{
	if ( binding == "+use" )
	{
		ClientToUI_Arenas_CloseBuyMenu()
	}
}

void function ClientToUI_Arenas_CloseBuyMenu()
{
	if ( IsMenuInMenuStack( file.menu ) )
	{
		CloseAllMenus()
	}
}

void function ClientToUI_Arenas_RefreshBuyMenu()
{
	if ( file.menu == null )
		return

	if ( GetActiveMenu() != file.menu )
		return

	if ( IsLobby() )
		return


	if ( !file.devBrowserMode )
		Arenas_UpdateCash( file.buyInfo )

	foreach ( button in file.weaponTabButtons )
	{
		RunClientScript( "UICallback_Arenas_BindWeaponTab", button )
	}

	foreach ( button in file.weaponButtons )
	{
		RunClientScript( "UICallback_Arenas_BindWeaponButton", button )
	}

	if ( !file.devBrowserMode )
	{
		foreach ( button in file.buyButtons )
		{
			RunClientScript( "UICallback_Arenas_BindBuyButton", button )
		}

		foreach ( equipment in file.equipmentIcons )
		{
			RunClientScript( "UICallback_Arenas_BindEquipment", equipment )
		}

		ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( GetLocalClientPlayer() ), Loadout_CharacterClass() )
		if ( file.abilityLabel != null )
			RuiSetString( Hud_GetRui( file.abilityLabel ), "labelText", Localize( "#ARENAS_SHOP_LEGEND_ABILITIES", Localize( ItemFlavor_GetLongName( character ) ).toupper() ) )

		Arenas_UpdateMenuInfo( file.playerLoadout, file.squadMateLoadout0, file.squadMateLoadout1 )
	}

	ClientToUI_Arenas_SetDevBrowserMode( file.devBrowserMode )

	ForceVGUIFocusUpdate()
}

void function OnWeaponTabClick( var button )
{
	if ( GetActiveMenu() != file.menu )
		return

	if ( IsLobby() )
		return

	file.tabIndex = file.weaponTabButtons.find( button )
	RunClientScript( "UICallback_Arenas_OnWeaponTabClick", button )
}

void function OnBuyButtonClick( var button )
{
	if ( GetActiveMenu() != file.menu )
		return

	if ( IsLobby() )
		return

	RunClientScript( "UICallback_Arenas_OnBuyButtonClick", button )
}

void function OnBuyButtonRightClick( var button )
{
	if ( GetActiveMenu() != file.menu )
		return

	if ( IsLobby() )
		return

	RunClientScript( "UICallback_Arenas_OnBuyButtonRightClick", button )
}

void function OnBuyButtonMiddleClick( var button )
{
	if ( GetActiveMenu() != file.menu )
		return

	if ( IsLobby() )
		return

	RunClientScript( "UICallback_Arenas_OnBuyButtonMiddleClick", button )
}

void function OnButtonYPress( var menu )
{
	var focusButton = GetFocus()
	if( file.weaponButtons.contains( focusButton ) )
		OnBuyButtonMiddleClick( focusButton )
}

void function OnMouseMiddlePress( var menu )
{
	if ( GetActiveMenu() != file.menu )
		return

	foreach ( button in file.weaponButtons )
	{
		if ( Hud_IsVisible( button ) && TEMP_CursorInElementBounds( button ) )
		{
			OnBuyButtonMiddleClick( button )
			return
		}
	}
}

void function OnPreviousTab( var menu )
{
	int attempts = file.weaponTabButtons.len()
	while( attempts > 0 )
	{
		attempts -= 1
		file.tabIndex -= 1

		if( file.tabIndex < 0 )
			file.tabIndex = file.weaponTabButtons.len() - 1

		if( Hud_IsVisible( file.weaponTabButtons[ file.tabIndex ] ) )
		{
			RunClientScript( "UICallback_Arenas_OnWeaponTabClick", file.weaponTabButtons[ file.tabIndex ]  )
			break
		}
	}
}

void function OnNextTab( var menu )
{
	int attempts = file.weaponTabButtons.len()
	while( attempts > 0 )
	{
		attempts -= 1
		file.tabIndex = (file.tabIndex + 1) % file.weaponTabButtons.len()

		if( Hud_IsVisible( file.weaponTabButtons[ file.tabIndex ] ) )
		{
			RunClientScript( "UICallback_Arenas_OnWeaponTabClick", file.weaponTabButtons[ file.tabIndex ]  )
			break
		}
	}
}

void function UpdateTabPrompts( )
{
	var leftPrompt = Hud_GetChild( file.menu, "TabLeftPrompt" )
	var rightPrompt = Hud_GetChild( file.menu, "TabRightPrompt" )

	if( GetMenuVarBool( "isGamepadActive" ) )
	{
		RuiSetString( Hud_GetRui( leftPrompt ), "labelText", "#ARENAS_PREV_TAB" )
		RuiSetString( Hud_GetRui( rightPrompt ), "labelText", "#ARENAS_NEXT_TAB" )

		// NX_PROG handheld mode code removed - PC only
	}
	else
	{
		RuiSetString( Hud_GetRui( leftPrompt ), "labelText", "" )
		RuiSetString( Hud_GetRui( rightPrompt ), "labelText", "" )
	}
}

void function _PlayIntroTransition( )
{
	float startTime = Time()
	const float transitionTime = 0.5
	const float startYOffset = -1000

	var shopAnchor = Hud_GetChild( file.menu, "Shop_Anchor" )
	array<var> fadeRuis = GetElementsByClassname( file.menu, "FadeInOnTransition" )

	Hud_SetY( shopAnchor, startYOffset )
	Hud_ReturnToBasePosOverTime( shopAnchor, transitionTime, INTERPOLATOR_DEACCEL )

	float elapsedTime = Time() - startTime
	while( elapsedTime < transitionTime  )
	{
		float alpha = elapsedTime / transitionTime
		alpha = alpha * alpha * alpha //

		foreach( fadeRui in fadeRuis )
			RuiSetFloat( Hud_GetRui( fadeRui ), "baseAlpha", alpha )

		WaitFrame()
		elapsedTime = Time() - startTime
	}

	foreach( fadeRui in fadeRuis )
		RuiSetFloat( Hud_GetRui( fadeRui ), "baseAlpha", 1.0 )
}

void function Arenas_UpdateMenuInfo( var playerRui, var squadmateRui0, var squadmateRui1 )
{
	RunClientScript( "UICallback_Arenas_UpdateMenuInfo", playerRui, squadmateRui0, squadmateRui1 )
}

void function Arenas_UpdateCash( var rui )
{
	RunClientScript( "UICallback_Arenas_UpdateCash", rui )
}

void function ClientToUI_Arenas_SetRoundNumber( int roundNum )
{
	file.pendingRoundNum = roundNum
	// The client sends the round number immediately after asking UI to open
	// the menu. On this target AddMenu initializes the HUD on the next UI tick.
	if ( file.roundLabel == null )
		return

	RuiSetString( Hud_GetRui( file.roundLabel ), "labelText", Localize( "#ARENAS_ROUND_NUM", roundNum ) )
}

void function ClientToUI_Arenas_UpdateAirdropPreview( int contentsID0, int contentsID1, int contentsID2 )
{
	file.pendingAirdropContentID0 = contentsID0
	file.pendingAirdropContentID1 = contentsID1
	file.pendingAirdropContentID2 = contentsID2

	// The server sends preview data as the buy phase begins. On this target the
	// Season 9 menu is created lazily after its RPAK mounts, so retain the data
	// until InitArenasS9BuyMenu has resolved the AirdropPreview panel.
	if ( file.airdropPreview == null )
		return

	var rui = Hud_GetRui( file.airdropPreview )
	array<int> contentIDs = [ contentsID0, contentsID1, contentsID2 ]
	file.hasAirdropPreview = false
	for( int i = 0; i < contentIDs.len(); ++i )
	{
		if ( SURVIVAL_Loot_IsLootIndexValid( contentIDs[i] ) )
		{
			LootData data = SURVIVAL_Loot_GetLootDataByIndex( contentIDs[i] )
			RuiSetString( rui, "contentsName" + i, Localize( data.pickupString ) )
			RuiSetImage( rui, "contentsImage" + i, data.hudIcon )
			RuiSetInt( rui, "contentsTier" + i, data.tier )
			file.hasAirdropPreview = true
		}
		else
		{
			RuiSetString( rui, "contentsName" + i, "" )
			RuiSetImage( rui, "contentsImage" + i, $"" )
			RuiSetInt( rui, "contentsTier" + i, 0 )
		}
	}
	Hud_SetVisible( file.airdropPreview, !file.devBrowserMode && file.hasAirdropPreview )
}

void function UI_OnLoadoutButton_Enter( var button )
{
	var chatbox = Hud_GetChild( file.menu, "LobbyChatBox" )

	if ( !HudChat_HasAnyMessageModeStoppedRecently() )
		Hud_StartMessageMode( chatbox )

	Hud_SetVisible( chatbox, true )
}
