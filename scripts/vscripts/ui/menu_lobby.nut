global function InitLobbyMenu

global function GetUIPlaylistName
global function GetUIMapName
global function GetUIMapAsset
global function GetUIVisibilityName
global function UpdateServerAndPlayerCountButtons

struct
{
	var  menu
	bool updatingLobbyUI = false
	bool inputsRegistered = false
	bool tabsInitialized = false
	bool newnessInitialized = false
	bool autoOpenedPostGame = false

	var postGameButton
	var gameMenuButton
	var datacenterButton

	var serversButton
	var socialButton
	var playersButton
} file

// do not change this enum without modifying it in code at gameui/IBrowser.h
global enum eServerVisibility
{
	OFFLINE,
	HIDDEN,
	PUBLIC
}

global int CurrentPresentationType = ePresentationType.PLAY

//Map to readable name
global table<string, string> MapNames = {
	[ "mp_rr_canyonlands_staging" ] = "Firing Range",
	[ "mp_rr_aqueduct" ] = "Overflow",
	[ "mp_rr_aqueduct_night" ] = "Overflow After Dark",
	[ "mp_rr_ashs_redemption" ] = "Ash's Redemption",
	[ "mp_rr_canyonlands_64k_x_64k" ] = "Kings Canyon S1",
	[ "mp_rr_canyonlands_mu1" ] = "Kings Canyon S2",
	[ "mp_rr_canyonlands_mu1_night" ] = "Kings Canyon S2 After Dark",
	[ "mp_rr_desertlands_64k_x_64k" ] = "Worlds Edge",
	[ "mp_rr_desertlands_64k_x_64k_nx" ] = "Worlds Edge After Dark",
	[ "mp_rr_desertlands_64k_x_64k_tt" ] = "Worlds Edge Mirage Voyage",
	[ "mp_rr_arena_composite" ] = "Drop Off",
	[ "mp_rr_arena_skygarden" ] = "Encore",
	[ "mp_rr_party_crasher" ] = "Party Crasher",
	[ "mp_rr_arena_phase_runner" ] = "Phase Runner",
	[ "mp_rr_arena_habitat" ] = "Habitat 4",
	[ "mp_rr_canyonlands_mu2" ] = "Kings Canyon S5",
	[ "mp_rr_canyonlands_mu2_tt" ] = "Kings Canyon S5 Town Takeover",
	[ "mp_rr_desertlands_64k_x_64k_mv" ] = "Worlds Edge Mirage Voyage S3",
	[ "mp_rr_desertlands_holiday" ] = "Worlds Edge Holiday",
	[ "mp_rr_desertlands_mu1" ] = "Worlds Edge S4",
	[ "mp_rr_desertlands_mu1_tt" ] = "Worlds Edge S4 Town Takeover",
	[ "mp_rr_desertlands_mu2" ] = "Worlds Edge S6",
	[ "mp_rr_olympus" ] = "Olympus",
	[ "mp_rr_olympus_tt" ] = "Olympus Town Takeover",
	[ "mp_rr_tropic_island" ] = "Storm Point",
	[ "mp_rr_tropic_island_mu2" ] = "Storm Point (MU2)",
	[ "mp_lobby" ] = "Lobby"
}

//Vis to readable name
global table<int, string> VisibilityNames = {
	[ eServerVisibility.OFFLINE ] = "Offline",
	[ eServerVisibility.HIDDEN ] = "Friends",
	[ eServerVisibility.PUBLIC ] = "Public"
}

void function InitLobbyMenu( var newMenuArg )
{
	var menu = GetMenu( "LobbyMenu" )
	file.menu = menu

	RegisterSignal( "LobbyMenuUpdate" )

	SetTabBanner( file.menu, "", $"rui/menu/season/emblem" )

	AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, OnLobbyMenu_Open )
	AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, OnLobbyMenu_Close )

	AddMenuEventHandler( menu, eUIEvent.MENU_SHOW, OnLobbyMenu_Show )
	AddMenuEventHandler( menu, eUIEvent.MENU_HIDE, OnLobbyMenu_Hide )

	AddMenuEventHandler( menu, eUIEvent.MENU_GET_TOP_LEVEL, OnLobbyMenu_GetTopLevel )
	AddMenuEventHandler( menu, eUIEvent.MENU_NAVIGATE_BACK, OnLobbyMenu_NavigateBack )

	AddMenuVarChangeHandler( "isFullyConnected", UpdateFooterOptions )
	AddMenuVarChangeHandler( "isPartyLeader", UpdateFooterOptions )
	#if DURANGO_PROG
		AddMenuVarChangeHandler( "DURANGO_canInviteFriends", UpdateFooterOptions )
		AddMenuVarChangeHandler( "DURANGO_isJoinable", UpdateFooterOptions )
	#elseif PS4_PROG
		AddMenuVarChangeHandler( "PS4_canInviteFriends", UpdateFooterOptions )
	#elseif PC_PROG
		AddMenuVarChangeHandler( "ORIGIN_isEnabled", UpdateFooterOptions )
		AddMenuVarChangeHandler( "ORIGIN_isJoinable", UpdateFooterOptions )
	#endif

	var postGameButton = Hud_GetChild( menu, "PostGameButton" )
	file.postGameButton = postGameButton
	ToolTipData postGameToolTip
	postGameToolTip.descText = "#MATCH_SUMMARY"
	Hud_SetToolTipData( postGameButton, postGameToolTip )
	HudElem_SetRuiArg( postGameButton, "icon", $"rui/menu/lobby/postgame_icon" )
	HudElem_SetRuiArg( postGameButton, "shortcutText", "%[BACK|TAB]%" )
	Hud_AddEventHandler( postGameButton, UIE_CLICK, PostGameButton_OnActivate )

	var socialButton = Hud_GetChild( menu, "SocialButton" )
	file.socialButton = socialButton
	ToolTipData socialToolTip
	socialToolTip.descText = "#MENU_TITLE_FRIENDS"
	Hud_SetToolTipData( socialButton, socialToolTip )
	HudElem_SetRuiArg( socialButton, "icon", $"rui/menu/lobby/friends_icon" )
	HudElem_SetRuiArg( socialButton, "shortcutText", "%[STICK2|]%" )
	Hud_AddEventHandler( socialButton, UIE_CLICK, SocialButton_OnActivate )

	var playersButton = Hud_GetChild( menu, "PlayersButton" )
	file.playersButton = playersButton
	ToolTipData playersToolTip
	playersToolTip.descText = "Total Player Count"
	Hud_SetToolTipData( playersButton, playersToolTip )
	HudElem_SetRuiArg( playersButton, "icon", $"rui/menu/lobby/friends_icon" )

	var serversButton = Hud_GetChild( menu, "ServersButton" )
	file.serversButton = serversButton
	ToolTipData serversToolTip
	serversToolTip.descText = "Total Server Count"
	Hud_SetToolTipData( serversButton, serversToolTip )
	HudElem_SetRuiArg( serversButton, "icon", $"rui/hud/gamestate/net_latency" )

	var gameMenuButton = Hud_GetChild( menu, "GameMenuButton" )
	file.gameMenuButton = gameMenuButton
	ToolTipData gameMenuToolTip
	gameMenuToolTip.descText = "#GAME_MENU"
	Hud_SetToolTipData( gameMenuButton, gameMenuToolTip )
	HudElem_SetRuiArg( gameMenuButton, "icon", $"rui/menu/lobby/settings_icon" )
	HudElem_SetRuiArg( gameMenuButton, "shortcutText", "%[START|ESCAPE]%" )
	Hud_AddEventHandler( gameMenuButton, UIE_CLICK, GameMenuButton_OnActivate )

	var datacenterButton = Hud_GetChild( menu, "DatacenterButton" )
	file.datacenterButton = datacenterButton
	ToolTipData datacenterTooltip
	datacenterTooltip.descText = "#LOWPOP_DATACENTER_BUTTON"
	Hud_SetToolTipData( datacenterButton, datacenterTooltip )
	HudElem_SetRuiArg( datacenterButton, "icon", $"rui/hud/gamestate/net_latency" )
	Hud_AddEventHandler( datacenterButton, UIE_CLICK, OpenLowPopDialogFromButton )
}


void function OnLobbyMenu_Open()
{
	g_isAtMainMenu = false
	thread ServerBrowser_RefreshServerListing()

	//ClientCommand( "gameCursor_ModeActive 1" )
	file.autoOpenedPostGame = false
	SetConVarBool( "party_readyToSearch", false )

	TabData tabData = GetTabDataForPanel( file.menu )
	if ( !file.tabsInitialized )
	{
		tabData.centerTabs = true
		array<var> panels = GetAllMenuPanels( file.menu )
		foreach ( panel in panels )
		{
			// The "connecting to server" overlay, not a tab
			if ( Hud_GetHudName( panel ) == "ConnectingPanel" )
				continue
			AddTab( file.menu, panel, GetPanelTabTitle( panel ) )
		}

		file.tabsInitialized = true
	}

	if ( uiGlobal.lastMenuNavDirection == MENU_NAV_FORWARD )
	{
		ActivateTab( tabData, 0 )
	}
	else
	{
		ActivateTab( tabData, tabData.activeTabIdx )
	}

	UpdateNewnessCallbacks()

	thread UpdateLobbyUI()

	Lobby_UpdatePlayPanelPlaylists()

	AddCallbackAndCallNow_OnGRXOffersRefreshed( OnGRXStateChanged )
	AddCallbackAndCallNow_OnGRXInventoryStateChanged( OnGRXStateChanged )
}


void function OnLobbyMenu_Show()
{
	thread LobbyMenuUpdate()
	RegisterInputs()

	Chroma_Lobby()
}


void function OnLobbyMenu_GetTopLevel()
{
	thread TryRunDialogFlowThread()
}


void function OnLobbyMenu_Hide()
{
	Signal( uiGlobal.signalDummy, "LobbyMenuUpdate" )
	DeregisterInputs()
}


void function OnLobbyMenu_Close()
{
	ClearNewnessCallbacks()
	DeregisterInputs()

	RemoveCallback_OnGRXOffersRefreshed( OnGRXStateChanged )
	RemoveCallback_OnGRXInventoryStateChanged( OnGRXStateChanged )
}


void function OnGRXStateChanged()
{
	array<var> alwaysEnabled = [
		GetPanel( "CharactersPanel" ),
		GetPanel( "ArmoryPanel" ),
		GetPanel( "MeleePanel" ),
		GetPanel( "ServerBrowserPanel" ),
		GetPanel( "CreditsPanel" ),
	]

	foreach ( var panel in alwaysEnabled )
	{
		if ( panel != null )
			SetPanelTabEnabled( panel, true )
	}
}


void function UpdateNewnessCallbacks()
{
	ClearNewnessCallbacks()

	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.GladiatorTab, OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CharactersPanel" ) )
	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.ArmoryTab, OnNewnessQueryChangedUpdatePanelTab, GetPanel( "ArmoryPanel" ) )
	file.newnessInitialized = true
}


void function ClearNewnessCallbacks()
{
	if ( !file.newnessInitialized )
		return

	Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.GladiatorTab, OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CharactersPanel" ) )
	Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.ArmoryTab, OnNewnessQueryChangedUpdatePanelTab, GetPanel( "ArmoryPanel" ) )
	file.newnessInitialized = false
}


void function UpdateLobbyUI()
{
	if ( file.updatingLobbyUI )
		return

	file.updatingLobbyUI = true

	thread UpdateMatchmakingStatus()

	WaitSignal( uiGlobal.signalDummy, "CleanupInGameMenus" )
	file.updatingLobbyUI = false
}


void function LobbyMenuUpdate()
{
	Signal( uiGlobal.signalDummy, "LobbyMenuUpdate" )
	EndSignal( uiGlobal.signalDummy, "LobbyMenuUpdate" )
	EndSignal( uiGlobal.signalDummy, "CleanupInGameMenus" )

	while ( true )
	{
		if ( !file.autoOpenedPostGame && GetActiveMenu() == file.menu && IsFullyConnected() && IsPersistenceAvailable() )
		{
			if ( GetPersistentVarAsInt( "showGameSummary" ) != 0 && IsPostGameMenuValid( true ) )
			{
				file.autoOpenedPostGame = true
				thread PostGameFlow()
			}
		}

		PlayPanelUpdate()
		UpdateCornerButtons()
		UpdateTabs()
		WaitFrame()
	}
}

void function UpdateServerAndPlayerCountButtons()
{
	HudElem_SetRuiArg( file.playersButton, "buttonText", "" + MS_GetPlayerCount() )
	Hud_SetWidth( file.playersButton, Hud_GetBaseWidth( file.playersButton ) * 2 )

	HudElem_SetRuiArg( file.serversButton, "buttonText", "" + MS_GetServerCount() )
	Hud_SetWidth( file.serversButton, Hud_GetBaseWidth( file.serversButton ) * 2 )
}

void function UpdateCornerButtons()
{
	var playPanel = GetPanel( "PlayPanel" )
	bool isPlayPanelActive  = IsTabPanelActive( playPanel )
	var postGameButton      = Hud_GetChild( file.menu, "PostGameButton" )
	bool showPostGameButton = isPlayPanelActive && IsPostGameMenuValid()
	Hud_SetVisible( postGameButton, showPostGameButton )
	if ( showPostGameButton )
		Hud_SetX( postGameButton, Hud_GetBaseX( postGameButton ) )
	else
		Hud_SetX( postGameButton, Hud_GetBaseX( postGameButton ) - Hud_GetWidth( postGameButton ) - Hud_GetBaseX( postGameButton ) )

	Hud_SetVisible( file.socialButton, isPlayPanelActive )
	Hud_SetVisible( file.playersButton, isPlayPanelActive )
	Hud_SetVisible( file.serversButton, isPlayPanelActive )
	Hud_SetVisible( file.gameMenuButton, isPlayPanelActive )

	var accessibilityHint = Hud_GetChild( playPanel, "AccessibilityHint" )
	Hud_SetVisible( accessibilityHint, isPlayPanelActive && IsAccessibilityChatHintEnabled() )

	Hud_SetEnabled( file.gameMenuButton, !IsDialog( GetActiveMenu() ) )

	int count = GetFriendCount()
	if ( count > 0 )
	{
		HudElem_SetRuiArg( file.socialButton, "buttonText", "" + count )
		Hud_SetWidth( file.socialButton, Hud_GetBaseWidth( file.socialButton ) * 2 )
		InitButtonRCP( file.socialButton )
	}
	else
	{
		HudElem_SetRuiArg( file.socialButton, "buttonText", "" )
		Hud_ReturnToBaseSize( file.socialButton )
		InitButtonRCP( file.socialButton )
	}

	Hud_SetVisible( file.datacenterButton, false )

	// Update native MatchmakingStatus RUI from live Steam Quick Match status
	var mmStatusPanel = Hud_GetChild( file.menu, "MatchmakingStatus" )
	if ( mmStatusPanel != null )
	{
		var mmRui = Hud_GetRui( mmStatusPanel )
		bool qmActive = QuickMatch_IsActive()
		MMStatusRui_SetSearchVisible( mmRui, qmActive )
		if ( qmActive )
			MMStatusRui_SetSearchText( mmRui, QuickMatch_GetStatus(), "", "", "", "" )
		else
			MMStatusRui_SetSearchText( mmRui, "", "", "", "", "" )
	}
}


void function UpdateTabs()
{
	if ( IsFullyConnected() )
	{
		//
	} // todo(dw)
}


void function RegisterInputs()
{
	if ( file.inputsRegistered )
		return

	RegisterButtonPressedCallback( BUTTON_STICK_RIGHT, SocialButton_OnActivate )
	RegisterButtonPressedCallback( BUTTON_START, GameMenuButton_OnActivate )
	RegisterButtonPressedCallback( BUTTON_BACK, PostGameButton_OnActivate )
	RegisterButtonPressedCallback( KEY_TAB, PostGameButton_OnActivate )
	RegisterButtonPressedCallback( KEY_ENTER, OnLobbyMenu_FocusChat )
	file.inputsRegistered = true
}


void function DeregisterInputs()
{
	if ( !file.inputsRegistered )
		return

	DeregisterButtonPressedCallback( BUTTON_STICK_RIGHT, SocialButton_OnActivate )
	DeregisterButtonPressedCallback( BUTTON_START, GameMenuButton_OnActivate )
	DeregisterButtonPressedCallback( BUTTON_BACK, PostGameButton_OnActivate )
	DeregisterButtonPressedCallback( KEY_TAB, PostGameButton_OnActivate )
	DeregisterButtonPressedCallback( KEY_ENTER, OnLobbyMenu_FocusChat )
	file.inputsRegistered = false
}


void function SocialButton_OnActivate( var button )
{
	if ( IsDialog( GetActiveMenu() ) )
		return

	if ( !IsTabPanelActive( GetPanel( "PlayPanel" ) ) )
		return

	AdvanceMenu( GetMenu( "SocialMenu" ) )
}


void function GameMenuButton_OnActivate( var button )
{
	if ( InputIsButtonDown( BUTTON_STICK_LEFT ) ) // Avoid bug report shortcut
		return

	if ( IsDialog( GetActiveMenu() ) )
		return

	AdvanceMenu( GetMenu( "SystemMenu" ) )
}


void function PostGameButton_OnActivate( var button )
{
	if ( IsDialog( GetActiveMenu() ) )
		return

	if ( !IsTabPanelActive( GetPanel( "PlayPanel" ) ) )
		return

	thread OnLobbyMenu_PostGameOrChat( button )
}


void function OnLobbyMenu_NavigateBack()
{
	if ( GetMenuActiveTabIndex( file.menu ) == 0 )
	{
		if ( !IsControllerModeActive() )
			AdvanceMenu( GetMenu( "SystemMenu" ) )
	}
	else
	{
		if ( pmatch_MenuOpen )
		{
			CreatePanel_ClosePopups()
			return
		}

		TabData tabData = GetTabDataForPanel( file.menu )
		ActivateTab( tabData, 0 )
	}
}


void function OnLobbyMenu_PostGameOrChat( var button )
{
	var savedMenu = GetActiveMenu()

	#if CONSOLE_PROG
		const float HOLD_FOR_CHAT_DELAY = 1.0
		float startTime = Time()
		while ( InputIsButtonDown( BUTTON_BACK ) || InputIsButtonDown( KEY_TAB ) && GetConVarInt( "hud_setting_accessibleChat" ) != 0 )
		{
			if ( Time() - startTime > HOLD_FOR_CHAT_DELAY )
			{
				if ( SteamParty_GetMemberCount() > 1 )
				{
					printt( "starting message mode", Hud_IsEnabled( GetLobbyChatBox() ) )
					Hud_StartMessageMode( GetLobbyChatBox() )
				}
				else
				{
					ConfirmDialogData dialogData
					dialogData.headerText = "#ACCESSIBILITY_NO_CHAT_HEADER"
					dialogData.messageText = "#ACCESSIBILITY_NO_CHAT_MESSAGE"
					dialogData.contextImage = $"ui/menu/common/dialog_notice"

					OpenOKDialogFromData( dialogData )
				}
				return
			}

			WaitFrame()
		}
	#endif

	if ( IsPostGameMenuValid() && savedMenu == GetActiveMenu() )
	{
		{
			thread PostGameFlow()
		}
	}
}


void function PostGameFlow()
{
	bool showRankedSummary = GetPersistentVarAsInt( "showRankedSummary" ) != 0
	bool isFirstTime       = GetPersistentVarAsInt( "showGameSummary" ) != 0

	OpenPostGameMenu( null )

	if ( GetActiveBattlePass() != null )
	{
		OpenPostGameBattlePassMenu( isFirstTime )
	}

	if ( showRankedSummary )
		OpenRankedSummary( isFirstTime )
}


void function OnLobbyMenu_FocusChat( var panel )
{
	#if PC_PROG
		if ( IsDialog( GetActiveMenu() ) )
			return

		if ( !IsTabPanelActive( GetPanel( "PlayPanel" ) ) )
			return

		if ( SteamParty_GetMemberCount() > 1 )
		{
			var playPanel = Hud_GetChild( file.menu, "PlayPanel" )
			var textChat  = Hud_GetChild( playPanel, "ChatRoomTextChat" )
			Hud_SetFocused( Hud_GetChild( textChat, "ChatInputLine" ) )
		}
	#endif
}

string function GetUIPlaylistName(string playlist)
{
	if(!IsLobby() || !IsConnected())
		return ""

	return Localize( GetPlaylistVarString( playlist, "name", playlist ) )
}

string function GetUIMapName(string map)
{
	string customName = GetCustomMapDisplayName( map )
	if ( customName != "" )
		return customName
	if(map in MapNames)
		return MapNames[map]

	return map
}

string function GetUIVisibilityName(int vis)
{
	if(vis in VisibilityNames)
		return VisibilityNames[vis]

	return ""
}

// Artwork in any loaded UI pack works without registering it.
asset function GetUIMapAsset( string map, bool square = false )
{
	asset customImage = GetCustomMapImage( map, square )
	if ( customImage != $"" )
		return customImage

	array<string> suffixes = square ? [ "_square_icon", "_big_icon", "" ] : [ "_big_icon", "_square_icon", "" ]
	foreach ( string suffix in suffixes )
	{
		string image = "rui/menu/maps/" + map + suffix
		if ( map != "" && RuiImageExists( image ) )
			return GetAssetFromString( image )
	}

	return square ? $"rui/menu/maps/map_not_found_square_icon" : $"rui/menu/maps/map_not_found_big_icon"
}
