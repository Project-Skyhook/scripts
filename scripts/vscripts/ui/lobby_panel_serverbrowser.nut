global function InitServerBrowserPanel
global function InitConnectingPanel

global function ServerBrowser_RefreshServerListing
global function UICodeCallback_OnServerListRequestCompleted

global function MS_GetPlayerCount
global function MS_GetServerCount
global function Servers_GetActivePlaylists
global function Servers_GetCurrentServerListing

// 10 server rows per page guarantees all 10 rows + 176px expanded drawer fit cleanly
// above the bottom bar (y=921) even when the collapsible filter strip is open!
const SB_MAX_SERVER_PER_PAGE = 10
const SB_MAX_FRIENDS_PER_PAGE = 12

// Category tab IDs (matching scriptID on SBTabs in serverbrowser.res)
const SB_TAB_ALL     = 0
const SB_TAB_BR      = 1
const SB_TAB_TDM     = 2
const SB_TAB_RANKED  = 3
const SB_TAB_LTM     = 4
const SB_TAB_FAV     = 5
const SB_TAB_FRIENDS = 6

// Friends sub-filter modes
const SB_FFLT_ALL   = 0
const SB_FFLT_MATCH = 1
const SB_FFLT_LOBBY = 2

// Layout Y coordinates (1920x997 design space, scaled dynamically via ContentScaledYAsInt)
const SB_COLHDR_Y_COMPACT   = 84
const SB_COLHDR_Y_FILTERED  = 140
const SB_LIST_Y_COMPACT     = 118
const SB_LIST_Y_FILTERED    = 174
const SB_ROW_HEIGHT         = 46
const SB_ROW_GAP            = 4
const SB_EXPANDED_HEIGHT    = 176
const SB_EXPANDED_GAP       = 8
const SB_FRIEND_ROW_STRIDE  = 54

struct FriendListing
{
	int friendIdx
	string name
	bool inServer
	bool canJoin
	string serverName
	string mapName
	string playlist
	string statusText
}

global struct ServerListing
{
	int svServerID
	string svListKey
	string svServerName
	string svMapName
	string svPlaylist
	string svDescription
	int svMaxPlayers
	int svCurrentPlayers
	int svPing
	string svRegion
	int svTickRate
	string svTransport
	int svFriendCount
	string svFriendNames
}

struct
{
	var menu
	var panel
	var connectingpanel

	var browserFrameRui
	var colHeaderPanel
	var colHeaderRui
	var filterBarPanel
	var filterBarRui
	var friendsFilterBarPanel
	var friendsFilterBarRui
	var expandedPanel
	var expandedRui
	var btnExpandedFav
	var btnToggleFilters
	var btnInviteFriends
	var connectBtnRui
	var connectingRui

	array<var> tabButtons
	array<var> browseFilterCtrls
	array<var> friendFilterCtrls
	array<var> serverButtons
	array<var> friendButtons

	int activeTab = SB_TAB_ALL
	bool showFilters = false

	// Browse filter state
	string searchQuery = ""
	array<string> availableMaps
	int mapFilterIdx = 0        // 0 = ALL MAPS
	int pingFilterIdx = 0       // 0=ANY, 1=<50, 2=<100, 3=<150
	bool filterNotFull = false
	bool filterHasPlayers = false
	bool filterWithFriends = false

	// Friends sub-filter state
	int friendFilterMode = SB_FFLT_ALL
	int selectedFriendIdx = -1

	// Expanded & selected server state
	int expandedServerID = -1
	int selectedServerID = -1

	// Favorites keyed by unique listing key (serverId or name)
	table<string, bool> favorites

	// Wheel input registration flag
	bool wheelRegistered = false
} file

struct
{
	int pAmount
	int pCurrent
	int pOffset
	int pStart
	int pEnd
} m_vPages

array<ServerListing> m_vServerList
array<ServerListing> m_vFilteredServerList
array<FriendListing> m_vFriendList
array<FriendListing> m_vFilteredFriendList
int m_vAllPlayers = 0

global array<ServerListing> global_m_vServerList
global bool ServerListFetching = false

void function InitConnectingPanel( var panel )
{
	file.connectingpanel = panel
	file.connectingRui = Hud_GetRui( Hud_GetChild( file.connectingpanel, "ConnectingOverlay" ) )
	RuiSetString( file.connectingRui, "statusText", "CONNECTING TO SERVER" )
	RuiSetString( file.connectingRui, "serverName", "" )
}

void function InitServerBrowserPanel( var panel )
{
	SetPanelTabTitle( panel, "SERVERS" )
	file.panel = panel
	file.menu = GetParentMenu( file.panel )

	file.browserFrameRui = Hud_GetRui( Hud_GetChild( file.panel, "BrowserFrame" ) )
	file.colHeaderPanel = Hud_GetChild( file.panel, "ColHeaderPanel" )
	file.colHeaderRui = Hud_GetRui( file.colHeaderPanel )
	file.filterBarPanel = Hud_GetChild( file.panel, "FilterBarPanel" )
	file.filterBarRui = Hud_GetRui( file.filterBarPanel )
	file.friendsFilterBarPanel = Hud_GetChild( file.panel, "FriendsFilterBarPanel" )
	file.friendsFilterBarRui = Hud_GetRui( file.friendsFilterBarPanel )
	file.expandedPanel = Hud_GetChild( file.panel, "ServerExpandedPanel" )
	file.expandedRui = Hud_GetRui( file.expandedPanel )
	file.btnExpandedFav = Hud_GetChild( file.panel, "BtnExpandedFav" )
	file.btnToggleFilters = Hud_GetChild( file.panel, "BtnToggleFilters" )
	file.btnInviteFriends = Hud_GetChild( file.panel, "BtnInviteFriends" )
	file.connectBtnRui = Hud_GetRui( Hud_GetChild( file.panel, "ConnectButton" ) )

	// Panel lifecycle handlers (mouse wheel + auto friends refresh on show)
	AddPanelEventHandler( file.panel, eUIEvent.PANEL_SHOW, ServerBrowser_OnPanelShow )
	AddPanelEventHandler( file.panel, eUIEvent.PANEL_HIDE, ServerBrowser_OnPanelHide )

	// Category Tabs
	file.tabButtons = [
		Hud_GetChild( file.panel, "TabAll" ),
		Hud_GetChild( file.panel, "TabBR" ),
		Hud_GetChild( file.panel, "TabTDM" ),
		Hud_GetChild( file.panel, "TabRanked" ),
		Hud_GetChild( file.panel, "TabLTM" ),
		Hud_GetChild( file.panel, "TabFav" ),
		Hud_GetChild( file.panel, "TabFriends" )
	]
	foreach ( var tabBtn in file.tabButtons )
	{
		Hud_AddEventHandler( tabBtn, UIE_CLICK, ServerBrowser_TabClicked )
		Hud_AddEventHandler( tabBtn, UIE_GET_FOCUS, ServerBrowser_OnButtonGetFocus )
		Hud_AddEventHandler( tabBtn, UIE_LOSE_FOCUS, ServerBrowser_OnButtonLoseFocus )
	}

	// Top-Right & Bottom Action Buttons
	var btnRight = Hud_GetChild( file.panel, "BtnServerListRightArrow" )
	var btnLeft = Hud_GetChild( file.panel, "BtnServerListLeftArrow" )
	var btnConnect = Hud_GetChild( file.panel, "ConnectButton" )
	var btnRefresh = Hud_GetChild( file.panel, "RefreshServers" )

	Hud_AddEventHandler( btnRight, UIE_CLICK, ServerBrowser_NextPage )
	Hud_AddEventHandler( btnLeft, UIE_CLICK, ServerBrowser_PrevPage )
	Hud_AddEventHandler( btnConnect, UIE_CLICK, ServerBrowser_ConnectBtnClicked )
	Hud_AddEventHandler( btnRefresh, UIE_CLICK, ServerBrowser_RefreshBtnClicked )
	Hud_AddEventHandler( file.btnToggleFilters, UIE_CLICK, ServerBrowser_ToggleFiltersClicked )
	Hud_AddEventHandler( file.btnExpandedFav, UIE_CLICK, ServerBrowser_ToggleFavoriteClicked )
	Hud_AddEventHandler( file.btnInviteFriends, UIE_CLICK, ServerBrowser_InviteFriendsClicked )

	// Browse Filter Strip Buttons
	var btnFltMap = Hud_GetChild( file.panel, "BtnFilterMap" )
	var btnFltPing = Hud_GetChild( file.panel, "BtnFilterPing" )
	var btnFltNotFull = Hud_GetChild( file.panel, "BtnFilterNotFull" )
	var btnFltHasPly = Hud_GetChild( file.panel, "BtnFilterHasPlayers" )
	var btnFltWithFrd = Hud_GetChild( file.panel, "BtnFilterWithFriends" )
	var btnFltClear = Hud_GetChild( file.panel, "BtnFilterClear" )

	file.browseFilterCtrls = [ btnFltMap, btnFltPing, btnFltNotFull, btnFltHasPly, btnFltWithFrd, btnFltClear ]
	Hud_AddEventHandler( btnFltMap, UIE_CLICK, ServerBrowser_CycleMapFilter )
	Hud_AddEventHandler( btnFltPing, UIE_CLICK, ServerBrowser_CyclePingFilter )
	Hud_AddEventHandler( btnFltNotFull, UIE_CLICK, ServerBrowser_ToggleNotFull )
	Hud_AddEventHandler( btnFltHasPly, UIE_CLICK, ServerBrowser_ToggleHasPlayers )
	Hud_AddEventHandler( btnFltWithFrd, UIE_CLICK, ServerBrowser_ToggleWithFriends )
	Hud_AddEventHandler( btnFltClear, UIE_CLICK, ServerBrowser_ClearAllFilters )

	// Friends Sub-Filter Buttons
	var btnFAll = Hud_GetChild( file.panel, "BtnFriendFilterAll" )
	var btnFMatch = Hud_GetChild( file.panel, "BtnFriendFilterMatch" )
	var btnFLobby = Hud_GetChild( file.panel, "BtnFriendFilterLobby" )
	file.friendFilterCtrls = [ btnFAll, btnFMatch, btnFLobby ]
	foreach ( var fBtn in file.friendFilterCtrls )
	{
		Hud_AddEventHandler( fBtn, UIE_CLICK, ServerBrowser_FriendFilterClicked )
	}

	// Hover focus handlers for all nav/action buttons
	array<var> focusBtns = [
		btnRight, btnLeft, btnConnect, btnRefresh, file.btnToggleFilters, file.btnExpandedFav, file.btnInviteFriends,
		btnFltMap, btnFltPing, btnFltNotFull, btnFltHasPly, btnFltWithFrd, btnFltClear,
		btnFAll, btnFMatch, btnFLobby
	]
	foreach ( var btn in focusBtns )
	{
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, ServerBrowser_OnButtonGetFocus )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, ServerBrowser_OnButtonLoseFocus )
	}

	// Search Box
	AddButtonEventHandler( Hud_GetChild( file.panel, "BtnFilterServers" ), UIE_CHANGE, ServerBrowser_FilterTextChanged )

	// 10 Accordion Server Rows
	file.serverButtons.clear()
	for ( int i = 0; i < SB_MAX_SERVER_PER_PAGE; i++ )
	{
		var elem = Hud_GetChild( file.panel, "ServerButton" + i )
		file.serverButtons.append( elem )
		Hud_AddEventHandler( elem, UIE_CLICK, ServerBrowser_ServerBtnClicked )
		Hud_AddEventHandler( elem, UIE_GET_FOCUS, ServerBrowser_OnButtonGetFocus )
		Hud_AddEventHandler( elem, UIE_LOSE_FOCUS, ServerBrowser_OnButtonLoseFocus )
	}

	// 12 Steam Friends Rows
	file.friendButtons.clear()
	for ( int i = 0; i < SB_MAX_FRIENDS_PER_PAGE; i++ )
	{
		var elem = Hud_GetChild( file.panel, "FriendButton" + i )
		file.friendButtons.append( elem )
		Hud_AddEventHandler( elem, UIE_CLICK, ServerBrowser_FriendBtnClicked )
		Hud_AddEventHandler( elem, UIE_GET_FOCUS, ServerBrowser_OnButtonGetFocus )
		Hud_AddEventHandler( elem, UIE_LOSE_FOCUS, ServerBrowser_OnButtonLoseFocus )
	}

	ServerBrowser_UpdateTabVisuals()
	ServerBrowser_UpdateFilterBarVisibility()
	ServerBrowser_ResetRows()
	ServerBrowser_ClearSelection()
	ServerBrowser_UpdateFrameFooter( "0 SERVERS  ·  0 PLAYERS", 0, 0 )
}

////////////////////////////////////
//
//		Panel Show / Hide & Wheel
//
////////////////////////////////////

void function ServerBrowser_OnPanelShow( var panel )
{
	UI_SetPresentationType( ePresentationType.COLLECTION_EVENT )

	// The browser has its own buttons along the bottom of the screen.
	Hud_SetVisible( Hud_GetChild( file.menu, "FooterButtons" ), false )

	if ( !file.wheelRegistered )
	{
		RegisterButtonPressedCallback( MOUSE_WHEEL_DOWN, ServerBrowser_OnMouseWheelDown )
		RegisterButtonPressedCallback( MOUSE_WHEEL_UP, ServerBrowser_OnMouseWheelUp )
		file.wheelRegistered = true
	}

	ServerBrowser_ReloadFriends()
	ServerBrowser_UpdateTabVisuals()
	ServerBrowser_UpdateFilterBarVisibility()
	ServerBrowser_ApplyFiltersAndRender( false )
	RequestServerList()
}

void function ServerBrowser_OnPanelHide( var panel )
{
	Hud_SetVisible( Hud_GetChild( file.menu, "FooterButtons" ), true )

	if ( file.wheelRegistered )
	{
		DeregisterButtonPressedCallback( MOUSE_WHEEL_DOWN, ServerBrowser_OnMouseWheelDown )
		DeregisterButtonPressedCallback( MOUSE_WHEEL_UP, ServerBrowser_OnMouseWheelUp )
		file.wheelRegistered = false
	}
}

void function ServerBrowser_OnMouseWheelDown( var button )
{
	ServerBrowser_NextPage( button )
}

void function ServerBrowser_OnMouseWheelUp( var button )
{
	ServerBrowser_PrevPage( button )
}

////////////////////////////////////
//
//		Hover & Button Handlers
//
////////////////////////////////////

void function ServerBrowser_OnButtonGetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}

void function ServerBrowser_OnButtonLoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

void function ServerBrowser_RefreshBtnClicked( var button )
{
	ServerBrowser_ReloadFriends()
	if ( file.activeTab == SB_TAB_FRIENDS )
	{
		ServerBrowser_ApplyFiltersAndRender( true )
		return
	}
	thread ServerBrowser_RefreshServerListing()
}

void function ServerBrowser_InviteFriendsClicked( var button )
{
	if ( !SteamParty_OpenInviteDialog() )
		OpenSteamLobbyInviteDialog()
}

void function ServerBrowser_TabClicked( var button )
{
	int newTab = Hud_GetScriptID( button ).tointeger()
	if ( newTab == file.activeTab )
		return

	file.activeTab = newTab
	file.expandedServerID = -1
	file.selectedServerID = -1
	file.selectedFriendIdx = -1

	if ( file.activeTab == SB_TAB_FRIENDS )
		ServerBrowser_ReloadFriends()

	ServerBrowser_UpdateTabVisuals()
	ServerBrowser_UpdateFilterBarVisibility()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_ToggleFiltersClicked( var button )
{
	if ( file.activeTab == SB_TAB_FRIENDS )
		return

	file.showFilters = !file.showFilters
	ServerBrowser_UpdateFilterBarVisibility()
	ServerBrowser_LayoutRows()
}

void function ServerBrowser_FilterTextChanged( var button )
{
	file.searchQuery = Hud_GetUTF8Text( Hud_GetChild( file.panel, "BtnFilterServers" ) )
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_CycleMapFilter( var button )
{
	int count = file.availableMaps.len()
	if ( count <= 0 )
	{
		file.mapFilterIdx = 0
	}
	else
	{
		file.mapFilterIdx = (file.mapFilterIdx + 1) % (count + 1)
	}
	ServerBrowser_UpdateFilterControlLabels()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_CyclePingFilter( var button )
{
	file.pingFilterIdx = (file.pingFilterIdx + 1) % 4
	ServerBrowser_UpdateFilterControlLabels()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_ToggleNotFull( var button )
{
	file.filterNotFull = !file.filterNotFull
	ServerBrowser_UpdateFilterControlLabels()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_ToggleHasPlayers( var button )
{
	file.filterHasPlayers = !file.filterHasPlayers
	ServerBrowser_UpdateFilterControlLabels()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_ToggleWithFriends( var button )
{
	file.filterWithFriends = !file.filterWithFriends
	ServerBrowser_UpdateFilterControlLabels()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_ClearAllFilters( var button )
{
	file.searchQuery = ""
	Hud_SetText( Hud_GetChild( file.panel, "BtnFilterServers" ), "" )
	file.mapFilterIdx = 0
	file.pingFilterIdx = 0
	file.filterNotFull = false
	file.filterHasPlayers = false
	file.filterWithFriends = false
	if ( file.activeTab != SB_TAB_ALL && file.activeTab != SB_TAB_FRIENDS )
		file.activeTab = SB_TAB_ALL

	ServerBrowser_UpdateTabVisuals()
	ServerBrowser_UpdateFilterControlLabels()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_FriendFilterClicked( var button )
{
	file.friendFilterMode = Hud_GetScriptID( button ).tointeger()
	ServerBrowser_UpdateFriendFilterLabels()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_ToggleFavoriteClicked( var button )
{
	ServerListing ornull sel = ServerBrowser_FindServerByID( file.selectedServerID )
	if ( sel == null )
		return

	expect ServerListing( sel )
	bool nowFav = !(sel.svListKey in file.favorites && file.favorites[sel.svListKey])
	SetServerFavorite( sel.svServerID, nowFav )

	if ( nowFav )
		file.favorites[sel.svListKey] <- true
	else if ( sel.svListKey in file.favorites )
		delete file.favorites[sel.svListKey]

	ServerBrowser_UpdateFavoriteButtonVisual( sel.svListKey )
	ServerBrowser_UpdateTabVisuals()

	if ( file.activeTab == SB_TAB_FAV )
		ServerBrowser_ApplyFiltersAndRender( true )
}

bool function ServerBrowser_IsMapInstalled( string mapName )
{
	if ( mapName == "" || mapName.tolower() == "mp_lobby" )
		return true

	string lowerTarget = mapName.tolower()
	array<string> installed = GetAvailableMaps()
	foreach ( string m in installed )
	{
		if ( m.tolower() == lowerTarget )
			return true
	}
	return false
}

void function ServerBrowser_ShowMissingMapDialog( string mapName )
{
	ConfirmDialogData data
	data.headerText = "MISSING MAP"
	data.messageText = "You do not have " + GetUIMapName( mapName ) + " (" + mapName + ") installed.\n\nEnable it in the Skyhook Launcher under Settings > Game Files > Optional Maps to join this server."
	data.contextImage = $"ui/menu/common/dialog_notice"
	OpenOKDialogFromData( data )
}

void function ServerBrowser_ConnectBtnClicked( var button )
{
	if ( file.activeTab == SB_TAB_FRIENDS )
	{
		if ( file.selectedFriendIdx < 0 )
			return
		ServerBrowser_StartFriendConnection( file.selectedFriendIdx )
		return
	}

	if ( file.selectedServerID == -1 )
		return

	ServerListing ornull sel = ServerBrowser_FindServerByID( file.selectedServerID )
	if ( sel != null )
	{
		expect ServerListing( sel )
		if ( !ServerBrowser_IsMapInstalled( sel.svMapName ) )
		{
			ServerBrowser_ShowMissingMapDialog( sel.svMapName )
			return
		}
		printf( "Connecting to server: (ID: " + sel.svServerID + " | Name: " + sel.svServerName + " | Map: " + sel.svMapName + " | Playlist: " + sel.svPlaylist + ")" )
	}
	thread ServerBrowser_StartConnection( file.selectedServerID )
}

void function ServerBrowser_ServerBtnClicked( var button )
{
	int id = Hud_GetScriptID( button ).tointeger() + m_vPages.pOffset
	if ( id < 0 || id >= m_vFilteredServerList.len() )
		return

	ServerListing sv = m_vFilteredServerList[id]

	// Accordion toggle: clicking the already-expanded row collapses it (keeps it selected? collapse cleanly)
	if ( file.expandedServerID == sv.svServerID )
	{
		file.expandedServerID = -1
		file.selectedServerID = -1
		ServerBrowser_ClearSelection()
	}
	else
	{
		file.expandedServerID = sv.svServerID
		file.selectedServerID = sv.svServerID
		ServerBrowser_PopulateExpandedDrawer( sv )
	}

	ServerBrowser_UpdateRowExpandedVisuals()
	ServerBrowser_LayoutRows()
}

void function ServerBrowser_FriendBtnClicked( var button )
{
	int idx = Hud_GetScriptID( button ).tointeger() + m_vPages.pOffset
	if ( idx < 0 || idx >= m_vFilteredFriendList.len() )
		return

	FriendListing fl = m_vFilteredFriendList[idx]
	file.selectedFriendIdx = fl.friendIdx

	// 1-click Join whenever the friend is in a joinable match OR joinable Steam Party!
	if ( fl.canJoin || GetFriendCanJoinParty( fl.friendIdx ) )
	{
		if ( fl.inServer )
		{
			ServerBrowser_StartFriendConnection( fl.friendIdx )
		}
		else
		{
			ConnectToFriend( fl.friendIdx )
		}
		return
	}

	// Otherwise select row & update bottom bar state
	RuiSetString( file.browserFrameRui, "selectedServerName", fl.name + "  (" + fl.statusText + ")" )
	RuiSetString( file.connectBtnRui, "buttonText", "IN LOBBY" )
	RuiSetBool( file.connectBtnRui, "hasSelection", false )
	ServerBrowser_UpdateFriendSelectionVisuals()
}

////////////////////////////////////
//
//		Categorization & Helpers
//
////////////////////////////////////

int function ServerBrowser_GetModeCategory( string playlist )
{
	string p = playlist.tolower()
	if ( p.find( "rank" ) >= 0 || p.find( "elite" ) >= 0 )
		return SB_TAB_RANKED
	if ( p.find( "tdm" ) >= 0 || p.find( "arena" ) >= 0 || p.find( "firing" ) >= 0 || p.find( "staging" ) >= 0 || p.find( "freedm" ) >= 0 )
		return SB_TAB_TDM
	if ( p.find( "fall" ) >= 0 || p.find( "shadow" ) >= 0 || p.find( "armed" ) >= 0 || p.find( "solo" ) >= 0 || p.find( "iron" ) >= 0 || p.find( "wead" ) >= 0 || p.find( "hardcore" ) >= 0 || p.find( "ltm" ) >= 0 || p.find( "strike" ) >= 0 || p.find( "heat" ) >= 0 )
		return SB_TAB_LTM
	return SB_TAB_BR
}

int function ServerBrowser_GetModeColorType( string playlist )
{
	string p = playlist.tolower()
	if ( p.find( "rank" ) >= 0 || p.find( "elite" ) >= 0 )
		return 1 // Gold
	if ( p.find( "firing" ) >= 0 || p.find( "staging" ) >= 0 )
		return 3 // Teal
	if ( p.find( "tdm" ) >= 0 || p.find( "arena" ) >= 0 || p.find( "freedm" ) >= 0 )
		return 2 // Steel Blue
	if ( p.find( "shadow" ) >= 0 || p.find( "fall" ) >= 0 )
		return 4 // Violet
	if ( p.find( "armed" ) >= 0 || p.find( "solo" ) >= 0 || p.find( "iron" ) >= 0 || p.find( "wead" ) >= 0 || p.find( "hardcore" ) >= 0 || p.find( "ltm" ) >= 0 )
		return 5 // Burnt Orange
	return 0 // Survival Crimson
}

int function ServerBrowser_GetMaxPingThreshold()
{
	if ( file.pingFilterIdx == 1 ) return 50
	if ( file.pingFilterIdx == 2 ) return 100
	if ( file.pingFilterIdx == 3 ) return 150
	return 0
}

string function ServerBrowser_FormatPingText( int pingMs )
{
	if ( pingMs < 0 )
		return "--"
	return pingMs + " ms"
}

string function ServerBrowser_Truncate( string s, int maxLen )
{
	if ( s.len() <= maxLen )
		return s
	return s.slice( 0, maxLen - 3 ) + "..."
}

ServerListing ornull function ServerBrowser_FindServerByID( int serverID )
{
	if ( serverID < 0 )
		return null
	foreach ( ServerListing sv in m_vServerList )
	{
		if ( sv.svServerID == serverID )
			return sv
	}
	return null
}

int function ServerBrowser_CountFavorites()
{
	int count = 0
	foreach ( string k, bool v in file.favorites )
	{
		if ( v )
			count++
	}
	return count
}

void function ServerBrowser_RebuildAvailableMaps()
{
	file.availableMaps.clear()
	table<string, bool> seen = {}
	foreach ( ServerListing sv in m_vServerList )
	{
		string displayMap = GetUIMapName( sv.svMapName )
		if ( !(displayMap in seen) )
		{
			seen[displayMap] <- true
			file.availableMaps.append( displayMap )
		}
	}
	if ( file.mapFilterIdx > file.availableMaps.len() )
		file.mapFilterIdx = 0
}

////////////////////////////////////
//
//		Visual State Sync
//
////////////////////////////////////

void function ServerBrowser_UpdateTabVisuals()
{
	int favCount = ServerBrowser_CountFavorites()
	int friendCount = m_vFriendList.len()

	for ( int i = 0; i < file.tabButtons.len(); i++ )
	{
		var rui = Hud_GetRui( file.tabButtons[i] )
		RuiSetBool( rui, "isSelected", i == file.activeTab )
		if ( i == SB_TAB_FAV )
		{
			RuiSetString( rui, "buttonText", "FAVORITES (" + favCount + ")" )
		}
		else if ( i == SB_TAB_FRIENDS )
		{
			RuiSetString( rui, "buttonText", "FRIENDS (" + friendCount + ")" )
			RuiSetBool( rui, "hasIndicator", friendCount > 0 )
		}
	}
}

void function ServerBrowser_UpdateFilterControlLabels()
{
	string mapTxt = "MAP: ALL MAPS"
	if ( file.mapFilterIdx > 0 && file.mapFilterIdx <= file.availableMaps.len() )
		mapTxt = "MAP: " + ServerBrowser_Truncate( file.availableMaps[file.mapFilterIdx - 1].toupper(), 11 )
	RuiSetString( Hud_GetRui( Hud_GetChild( file.panel, "BtnFilterMap" ) ), "buttonText", mapTxt )
	RuiSetBool( Hud_GetRui( Hud_GetChild( file.panel, "BtnFilterMap" ) ), "isAccent", file.mapFilterIdx > 0 )

	string pingTxt = "PING: ANY"
	int thresh = ServerBrowser_GetMaxPingThreshold()
	if ( thresh > 0 )
		pingTxt = "PING: < " + thresh + " MS"
	RuiSetString( Hud_GetRui( Hud_GetChild( file.panel, "BtnFilterPing" ) ), "buttonText", pingTxt )
	RuiSetBool( Hud_GetRui( Hud_GetChild( file.panel, "BtnFilterPing" ) ), "isAccent", thresh > 0 )

	var btnNF = Hud_GetChild( file.panel, "BtnFilterNotFull" )
	RuiSetString( Hud_GetRui( btnNF ), "buttonText", file.filterNotFull ? "[X] NOT FULL" : "[ ] NOT FULL" )
	RuiSetBool( Hud_GetRui( btnNF ), "isAccent", file.filterNotFull )

	var btnHP = Hud_GetChild( file.panel, "BtnFilterHasPlayers" )
	RuiSetString( Hud_GetRui( btnHP ), "buttonText", file.filterHasPlayers ? "[X] HAS PLAYERS" : "[ ] HAS PLAYERS" )
	RuiSetBool( Hud_GetRui( btnHP ), "isAccent", file.filterHasPlayers )

	var btnWF = Hud_GetChild( file.panel, "BtnFilterWithFriends" )
	RuiSetString( Hud_GetRui( btnWF ), "buttonText", file.filterWithFriends ? "[X] WITH FRIENDS" : "[ ] WITH FRIENDS" )
	RuiSetBool( Hud_GetRui( btnWF ), "isAccent", file.filterWithFriends )
}

void function ServerBrowser_UpdateFriendFilterLabels()
{
	int total = m_vFriendList.len()
	int inMatch = 0
	int inLobby = 0
	foreach ( FriendListing fl in m_vFriendList )
	{
		if ( fl.inServer ) inMatch++
		else inLobby++
	}

	var bAll = Hud_GetChild( file.panel, "BtnFriendFilterAll" )
	var bMatch = Hud_GetChild( file.panel, "BtnFriendFilterMatch" )
	var bLobby = Hud_GetChild( file.panel, "BtnFriendFilterLobby" )

	RuiSetString( Hud_GetRui( bAll ), "buttonText", "ALL (" + total + ")" )
	RuiSetBool( Hud_GetRui( bAll ), "isAccent", file.friendFilterMode == SB_FFLT_ALL )

	RuiSetString( Hud_GetRui( bMatch ), "buttonText", "IN MATCH (" + inMatch + ")" )
	RuiSetBool( Hud_GetRui( bMatch ), "isAccent", file.friendFilterMode == SB_FFLT_MATCH )

	RuiSetString( Hud_GetRui( bLobby ), "buttonText", "IN LOBBY (" + inLobby + ")" )
	RuiSetBool( Hud_GetRui( bLobby ), "isAccent", file.friendFilterMode == SB_FFLT_LOBBY )
}

void function ServerBrowser_UpdateFilterBarVisibility()
{
	bool isFriends = (file.activeTab == SB_TAB_FRIENDS)
	bool showBrowseBar = (!isFriends && file.showFilters)

	Hud_SetVisible( file.filterBarPanel, showBrowseBar )
	foreach ( var ctrl in file.browseFilterCtrls )
		Hud_SetVisible( ctrl, showBrowseBar )

	Hud_SetVisible( file.friendsFilterBarPanel, isFriends )
	foreach ( var ctrl in file.friendFilterCtrls )
		Hud_SetVisible( ctrl, isFriends )

	bool canInvite = (isFriends && IsSteamReady())
	Hud_SetVisible( file.btnInviteFriends, canInvite )

	// Update top-right FILTERS toggle visual
	Hud_SetVisible( file.btnToggleFilters, !isFriends )
	var fltRui = Hud_GetRui( file.btnToggleFilters )
	RuiSetString( fltRui, "buttonText", file.showFilters ? "FILTERS  ^" : "FILTERS  v" )
	RuiSetBool( fltRui, "isAccent", file.showFilters )

	RuiSetBool( file.colHeaderRui, "isFriendsMode", isFriends )

	if ( isFriends )
		ServerBrowser_UpdateFriendFilterLabels()
	else
		ServerBrowser_UpdateFilterControlLabels()
}

void function ServerBrowser_UpdateFavoriteButtonVisual( string listKey )
{
	bool isFav = (listKey in file.favorites && file.favorites[listKey])
	var rui = Hud_GetRui( file.btnExpandedFav )
	RuiSetString( rui, "buttonText", isFav ? "* FAVORITED" : "+ FAVORITE" )
	RuiSetBool( rui, "isAccent", isFav )
}

void function ServerBrowser_PopulateExpandedDrawer( ServerListing sv )
{
	string mapDisp = GetUIMapName( sv.svMapName )
	string modeDisp = GetUIPlaylistName( sv.svPlaylist )
	string reg = sv.svRegion != "" ? sv.svRegion : "GLOBAL"
	string tick = sv.svTickRate > 0 ? (sv.svTickRate + " HZ") : "20 HZ"
	string xport = sv.svTransport == "udp" ? "DIRECT UDP" : "STEAM SDR"
	string pingStr = sv.svPing >= 0 ? (sv.svPing + " MS") : "-- MS"

	RuiSetString( file.expandedRui, "description", sv.svDescription != "" ? sv.svDescription : "No server description provided." )
	RuiSetString( file.expandedRui, "telemetryText", reg + "  ·  " + tick + "  ·  " + xport + "  ·  " + pingStr )
	RuiSetString( file.expandedRui, "playlist", modeDisp + "  //  " + mapDisp )
	bool hasMap = ServerBrowser_IsMapInstalled( sv.svMapName )
	RuiSetString( file.expandedRui, "mapName", hasMap ? mapDisp : ( mapDisp + "  [NOT INSTALLED]" ) )
	RuiSetInt( file.expandedRui, "currentPlayers", sv.svCurrentPlayers )
	RuiSetInt( file.expandedRui, "maxPlayers", sv.svMaxPlayers > 0 ? sv.svMaxPlayers : 60 )
	RuiSetInt( file.expandedRui, "friendCount", sv.svFriendCount )
	RuiSetString( file.expandedRui, "friendNames", sv.svFriendNames )
	RuiSetImage( file.expandedRui, "loadscreenImage", GetUIMapAsset( sv.svMapName ) )

	ServerBrowser_UpdateFavoriteButtonVisual( sv.svListKey )

	RuiSetString( file.browserFrameRui, "selectedServerName", ServerBrowser_Truncate( sv.svServerName, 44 ) )
	RuiSetString( file.connectBtnRui, "buttonText", hasMap ? "CONNECT" : "MISSING MAP" )
	RuiSetBool( file.connectBtnRui, "hasSelection", true )
}

void function ServerBrowser_ClearSelection()
{
	file.expandedServerID = -1
	file.selectedServerID = -1
	file.selectedFriendIdx = -1

	Hud_SetVisible( file.expandedPanel, false )
	Hud_SetVisible( file.btnExpandedFav, false )

	RuiSetString( file.browserFrameRui, "selectedServerName", "" )
	RuiSetString( file.connectBtnRui, "buttonText", file.activeTab == SB_TAB_FRIENDS ? "SELECT FRIEND" : "SELECT SERVER" )
	RuiSetBool( file.connectBtnRui, "hasSelection", false )
}

void function ServerBrowser_UpdateFrameFooter( string summary, int currentPage, int totalPages )
{
	RuiSetString( file.browserFrameRui, "statusSummary", summary )
	RuiSetInt( file.browserFrameRui, "currentPage", currentPage )
	RuiSetInt( file.browserFrameRui, "totalPages", totalPages )
}

void function ServerBrowser_NoServers( bool show, string title = "NO SERVERS FOUND", string sub = "Clear your search or filters, or click Refresh to check again." )
{
	if ( show && GetConVarInt( "eula_version" ) > GetConVarInt( "eula_version_accepted" ) )
	{
		title = "NO SERVERS FOUND"
		sub = "Accept the EULA to see the server list."
	}

	RuiSetBool( file.browserFrameRui, "noServers", show )
	RuiSetString( file.browserFrameRui, "emptyTitle", title )
	RuiSetString( file.browserFrameRui, "emptySubtitle", sub )
}

void function ServerBrowser_ResetRows()
{
	foreach ( var elem in file.serverButtons )
	{
		Hud_SetVisible( elem, false )
		RuiSetBool( Hud_GetRui( elem ), "isExpanded", false )
	}
	foreach ( var elem in file.friendButtons )
	{
		Hud_SetVisible( elem, false )
		RuiSetBool( Hud_GetRui( elem ), "isSelected", false )
	}
	Hud_SetVisible( file.expandedPanel, false )
	Hud_SetVisible( file.btnExpandedFav, false )
}

////////////////////////////////////
//
//		Dynamic Accordion Layout
//
////////////////////////////////////

void function ServerBrowser_LayoutRows()
{
	bool isFriends = (file.activeTab == SB_TAB_FRIENDS)
	bool hasTopBar = (isFriends || file.showFilters)

	int colHdrY = hasTopBar ? SB_COLHDR_Y_FILTERED : SB_COLHDR_Y_COMPACT
	int startY = hasTopBar ? SB_LIST_Y_FILTERED : SB_LIST_Y_COMPACT

	Hud_SetY( file.colHeaderPanel, ContentScaledYAsInt( -colHdrY ) )

	if ( isFriends )
	{
		Hud_SetVisible( file.expandedPanel, false )
		Hud_SetVisible( file.btnExpandedFav, false )

		int curY = startY
		int visCount = m_vPages.pEnd - m_vPages.pStart
		for ( int i = 0; i < SB_MAX_FRIENDS_PER_PAGE; i++ )
		{
			if ( i < visCount )
			{
				Hud_SetY( file.friendButtons[i], ContentScaledYAsInt( -curY ) )
				Hud_SetVisible( file.friendButtons[i], true )
				curY += SB_FRIEND_ROW_STRIDE
			}
			else
			{
				Hud_SetVisible( file.friendButtons[i], false )
			}
		}
		return
	}

	// Browse Accordion Layout: position each visible server row & insert expanded drawer in-place!
	bool expandedVisibleOnPage = false
	int curY = startY
	int rowIdx = 0

	for ( int i = m_vPages.pStart; i < m_vPages.pEnd && rowIdx < SB_MAX_SERVER_PER_PAGE; i++ )
	{
		ServerListing sv = m_vFilteredServerList[i]
		var btn = file.serverButtons[rowIdx]

		Hud_SetY( btn, ContentScaledYAsInt( -curY ) )
		Hud_SetVisible( btn, true )

		if ( sv.svServerID == file.expandedServerID )
		{
			int expY = curY + SB_ROW_HEIGHT
			Hud_SetY( file.expandedPanel, ContentScaledYAsInt( -expY ) )
			Hud_SetVisible( file.expandedPanel, true )
			Hud_SetVisible( file.btnExpandedFav, true )
			expandedVisibleOnPage = true

			curY += SB_ROW_HEIGHT + SB_EXPANDED_HEIGHT + SB_EXPANDED_GAP
		}
		else
		{
			curY += SB_ROW_HEIGHT + SB_ROW_GAP
		}

		rowIdx++
	}

	for ( int j = rowIdx; j < SB_MAX_SERVER_PER_PAGE; j++ )
		Hud_SetVisible( file.serverButtons[j], false )

	if ( !expandedVisibleOnPage )
	{
		Hud_SetVisible( file.expandedPanel, false )
		Hud_SetVisible( file.btnExpandedFav, false )
	}
}

void function ServerBrowser_UpdateRowExpandedVisuals()
{
	int rowIdx = 0
	for ( int i = m_vPages.pStart; i < m_vPages.pEnd && rowIdx < SB_MAX_SERVER_PER_PAGE; i++ )
	{
		var rui = Hud_GetRui( file.serverButtons[rowIdx] )
		RuiSetBool( rui, "isExpanded", m_vFilteredServerList[i].svServerID == file.expandedServerID )
		rowIdx++
	}
}

void function ServerBrowser_UpdateFriendSelectionVisuals()
{
	int rowIdx = 0
	for ( int i = m_vPages.pStart; i < m_vPages.pEnd && rowIdx < SB_MAX_FRIENDS_PER_PAGE; i++ )
	{
		var rui = Hud_GetRui( file.friendButtons[rowIdx] )
		RuiSetBool( rui, "isSelected", m_vFilteredFriendList[i].friendIdx == file.selectedFriendIdx )
		rowIdx++
	}
}

////////////////////////////////////
//
//		Filtering & Rendering
//
////////////////////////////////////

void function ServerBrowser_RecalculatePages( int itemCount, int perPage )
{
	m_vPages.pCurrent = 0
	m_vPages.pOffset = 0
	m_vPages.pStart = 0
	m_vPages.pEnd = 0

	if ( itemCount <= 0 )
	{
		m_vPages.pAmount = 0
		return
	}

	m_vPages.pAmount = (itemCount - 1) / perPage
}

void function ServerBrowser_ApplyFiltersAndRender( bool resetPage )
{
	if ( file.activeTab == SB_TAB_FRIENDS )
	{
		ServerBrowser_FilterFriendsList( resetPage )
		return
	}

	m_vFilteredServerList.clear()
	string q = file.searchQuery.tolower()
	string selectedMap = (file.mapFilterIdx > 0 && file.mapFilterIdx <= file.availableMaps.len()) ? file.availableMaps[file.mapFilterIdx - 1] : ""
	int maxPing = ServerBrowser_GetMaxPingThreshold()

	foreach ( ServerListing sv in m_vServerList )
	{
		// Category tab filter
		if ( file.activeTab == SB_TAB_FAV )
		{
			if ( !(sv.svListKey in file.favorites) || !file.favorites[sv.svListKey] )
				continue
		}
		else if ( file.activeTab != SB_TAB_ALL )
		{
			if ( ServerBrowser_GetModeCategory( sv.svPlaylist ) != file.activeTab )
				continue
		}

		// Map filter
		if ( selectedMap != "" && GetUIMapName( sv.svMapName ) != selectedMap )
			continue

		// Max Ping filter
		if ( maxPing > 0 && (sv.svPing < 0 || sv.svPing > maxPing) )
			continue

		// Not Full / Has Players / With Friends
		if ( file.filterNotFull && sv.svMaxPlayers > 0 && sv.svCurrentPlayers >= sv.svMaxPlayers )
			continue
		if ( file.filterHasPlayers && sv.svCurrentPlayers <= 0 )
			continue
		if ( file.filterWithFriends && sv.svFriendCount <= 0 )
			continue

		// Search query (matches server name, map, playlist, description, region, AND friend names!)
		if ( q != "" )
		{
			bool match = (
				sv.svServerName.tolower().find( q ) >= 0 ||
				GetUIMapName( sv.svMapName ).tolower().find( q ) >= 0 ||
				GetUIPlaylistName( sv.svPlaylist ).tolower().find( q ) >= 0 ||
				sv.svDescription.tolower().find( q ) >= 0 ||
				sv.svRegion.tolower().find( q ) >= 0 ||
				sv.svFriendNames.tolower().find( q ) >= 0
			)
			if ( !match )
				continue
		}

		m_vFilteredServerList.append( sv )
	}

	RuiSetString( file.filterBarRui, "matchingText", m_vFilteredServerList.len() + " MATCHING" )

	int prevPage = m_vPages.pCurrent
	ServerBrowser_RecalculatePages( m_vFilteredServerList.len(), SB_MAX_SERVER_PER_PAGE )
	if ( !resetPage && prevPage <= m_vPages.pAmount )
		m_vPages.pCurrent = prevPage

	if ( m_vFilteredServerList.len() == 0 )
	{
		ServerBrowser_ResetRows()
		ServerBrowser_ClearSelection()
		string emptyTitle = file.activeTab == SB_TAB_FAV ? "NO FAVORITE SERVERS" : "NO SERVERS FOUND"
		string emptySub = file.activeTab == SB_TAB_FAV
			? "Expand any server row and click + FAVORITE to pin servers here."
			: "Clear your search or filters, or click Refresh to check again."
		ServerBrowser_NoServers( true, emptyTitle, emptySub )
		ServerBrowser_UpdateFrameFooter( m_vServerList.len() + " SERVERS  ·  " + m_vAllPlayers + " PLAYERS", 0, 0 )
		ServerBrowser_LayoutRows()
		return
	}

	// Keep existing expanded server if still in filtered list; otherwise auto-expand first row for instant inspection!
	bool foundExisting = false
	foreach ( ServerListing sv in m_vFilteredServerList )
	{
		if ( sv.svServerID == file.expandedServerID )
		{
			foundExisting = true
			ServerBrowser_PopulateExpandedDrawer( sv )
			break
		}
	}
	if ( !foundExisting )
	{
		ServerListing first = m_vFilteredServerList[0]
		file.expandedServerID = first.svServerID
		file.selectedServerID = first.svServerID
		ServerBrowser_PopulateExpandedDrawer( first )
	}

	ServerBrowser_RenderCurrentPage()
}

void function ServerBrowser_FilterFriendsList( bool resetPage )
{
	m_vFilteredFriendList.clear()
	string q = file.searchQuery.tolower()

	foreach ( FriendListing fl in m_vFriendList )
	{
		if ( file.friendFilterMode == SB_FFLT_MATCH && !fl.inServer )
			continue
		if ( file.friendFilterMode == SB_FFLT_LOBBY && fl.inServer )
			continue

		if ( q != "" )
		{
			bool match = (
				fl.name.tolower().find( q ) >= 0 ||
				fl.serverName.tolower().find( q ) >= 0 ||
				GetUIMapName( fl.mapName ).tolower().find( q ) >= 0 ||
				GetUIPlaylistName( fl.playlist ).tolower().find( q ) >= 0
			)
			if ( !match )
				continue
		}

		m_vFilteredFriendList.append( fl )
	}

	RuiSetString( file.friendsFilterBarRui, "matchingText", m_vFilteredFriendList.len() + " FRIENDS SHOWN" )
	ServerBrowser_UpdateFriendFilterLabels()

	int prevPage = m_vPages.pCurrent
	ServerBrowser_RecalculatePages( m_vFilteredFriendList.len(), SB_MAX_FRIENDS_PER_PAGE )
	if ( !resetPage && prevPage <= m_vPages.pAmount )
		m_vPages.pCurrent = prevPage

	ServerBrowser_RenderCurrentPage()
}

void function ServerBrowser_RenderCurrentPage()
{
	ServerBrowser_ResetRows()

	if ( file.activeTab == SB_TAB_FRIENDS )
	{
		int totalFriends = m_vFilteredFriendList.len()
		int inMatchTotal = 0
		foreach ( FriendListing fl in m_vFriendList )
		{
			if ( fl.inServer ) inMatchTotal++
		}
		string fSummary = m_vFriendList.len() + " FRIENDS ONLINE  ·  " + inMatchTotal + " IN MATCH"

		if ( totalFriends == 0 )
		{
			ServerBrowser_ClearSelection()
			ServerBrowser_NoServers( true, "NO STEAM FRIENDS ONLINE", "Online Steam friends playing SkyHook will appear here with 1-click Join." )
			ServerBrowser_UpdateFrameFooter( fSummary, 0, 0 )
			ServerBrowser_LayoutRows()
			return
		}

		ServerBrowser_NoServers( false )

		m_vPages.pStart = m_vPages.pCurrent * SB_MAX_FRIENDS_PER_PAGE
		m_vPages.pOffset = m_vPages.pStart
		m_vPages.pEnd = m_vPages.pStart + SB_MAX_FRIENDS_PER_PAGE
		if ( m_vPages.pEnd > totalFriends )
			m_vPages.pEnd = totalFriends

		int rowIdx = 0
		for ( int i = m_vPages.pStart; i < m_vPages.pEnd; i++ )
		{
			FriendListing fl = m_vFilteredFriendList[i]
			var btn = file.friendButtons[rowIdx]
			var rui = Hud_GetRui( btn )

			RuiSetString( rui, "friendName", fl.name )
			RuiSetString( rui, "statusText", fl.inServer ? "IN MATCH" : "IN LOBBY" )
			RuiSetString( rui, "serverName", fl.inServer ? (fl.serverName != "" ? ServerBrowser_Truncate( fl.serverName, 44 ) : "Active Match") : "Main Menu / Lobby" )
			RuiSetString( rui, "playlist", fl.inServer && fl.playlist != "" ? GetUIPlaylistName( fl.playlist ) : "-" )
			RuiSetString( rui, "mapName", fl.inServer && fl.mapName != "" ? GetUIMapName( fl.mapName ) : "Lobby" )
			RuiSetString( rui, "actionText", fl.canJoin ? "JOIN MATCH >" : (fl.inServer ? "PRIVATE" : "IN LOBBY") )
			RuiSetBool( rui, "inServer", fl.inServer )
			RuiSetBool( rui, "canJoin", fl.canJoin )
			RuiSetBool( rui, "isSelected", fl.friendIdx == file.selectedFriendIdx )
			RuiSetBool( rui, "isEvenRow", (rowIdx % 2) == 0 )
			if ( fl.inServer && fl.mapName != "" )
				RuiSetImage( rui, "mapBannerImage", GetUIMapAsset( fl.mapName ) )

			rowIdx++
		}

		RuiSetString( file.connectBtnRui, "buttonText", "CLICK TO JOIN" )
		RuiSetBool( file.connectBtnRui, "hasSelection", false )
		ServerBrowser_UpdateFrameFooter( fSummary, m_vPages.pCurrent + 1, m_vPages.pAmount + 1 )
		ServerBrowser_LayoutRows()
		return
	}

	// Browse Mode Render
	int totalItems = m_vFilteredServerList.len()
	string summary = m_vFilteredServerList.len() + " SERVERS  ·  " + m_vAllPlayers + " PLAYERS"

	if ( totalItems == 0 )
	{
		ServerBrowser_NoServers( true )
		ServerBrowser_ClearSelection()
		ServerBrowser_UpdateFrameFooter( summary, 0, 0 )
		ServerBrowser_LayoutRows()
		return
	}

	ServerBrowser_NoServers( false )

	m_vPages.pStart = m_vPages.pCurrent * SB_MAX_SERVER_PER_PAGE
	m_vPages.pOffset = m_vPages.pStart
	m_vPages.pEnd = m_vPages.pStart + SB_MAX_SERVER_PER_PAGE
	if ( m_vPages.pEnd > totalItems )
		m_vPages.pEnd = totalItems

	int rowIdx = 0
	for ( int i = m_vPages.pStart; i < m_vPages.pEnd; i++ )
	{
		ServerListing sv = m_vFilteredServerList[i]
		var btn = file.serverButtons[rowIdx]
		var rui = Hud_GetRui( btn )

		RuiSetString( rui, "serverName", ServerBrowser_Truncate( sv.svServerName, 44 ) )
		RuiSetString( rui, "playlist", ServerBrowser_Truncate( GetUIPlaylistName( sv.svPlaylist ).toupper(), 18 ) )
		RuiSetInt( rui, "modeColorType", ServerBrowser_GetModeColorType( sv.svPlaylist ) )
		RuiSetString( rui, "descSnippet", ServerBrowser_Truncate( sv.svDescription != "" ? sv.svDescription : "Community Server", 50 ) )
		RuiSetString( rui, "mapName", ServerBrowser_Truncate( GetUIMapName( sv.svMapName ), 20 ) )
		RuiSetString( rui, "regionTag", sv.svRegion != "" ? sv.svRegion : "GLOBAL" )
		RuiSetInt( rui, "pingMs", sv.svPing )
		RuiSetString( rui, "pingText", ServerBrowser_FormatPingText( sv.svPing ) )
		RuiSetInt( rui, "currentPlayers", sv.svCurrentPlayers )
		RuiSetInt( rui, "maxPlayers", sv.svMaxPlayers > 0 ? sv.svMaxPlayers : 60 )
		RuiSetInt( rui, "friendCount", sv.svFriendCount )
		RuiSetBool( rui, "isExpanded", sv.svServerID == file.expandedServerID )
		RuiSetBool( rui, "isEvenRow", (rowIdx % 2) == 0 )
		RuiSetImage( rui, "mapBannerImage", GetUIMapAsset( sv.svMapName ) )

		rowIdx++
	}

	ServerBrowser_UpdateFrameFooter( summary, m_vPages.pCurrent + 1, m_vPages.pAmount + 1 )
	ServerBrowser_LayoutRows()
}

////////////////////////////////////
//
//		Data Loading & Callbacks
//
////////////////////////////////////

void function ServerBrowser_ReloadFriends()
{
	m_vFriendList.clear()
	int count = RefreshFriends()
	for ( int i = 0; i < count; i++ )
	{
		FriendListing fl
		fl.friendIdx = i
		fl.name = GetFriendName( i )
		fl.inServer = GetFriendInServer( i )
		fl.canJoin = GetFriendCanJoin( i )
		fl.serverName = GetFriendServerName( i )
		fl.mapName = GetFriendMap( i )
		fl.playlist = GetFriendPlaylist( i )
		fl.statusText = GetFriendStatus( i )
		m_vFriendList.append( fl )
	}
}

void function UICodeCallback_OnServerListRequestCompleted( bool success, string errorMsg, int serverCount )
{
	ServerListFetching = false

	if ( !success )
		printf( "Server list request failed: " + errorMsg )

	ServerBrowser_ReadServerListing( success ? serverCount : 0 )
	thread UpdateServerAndPlayerCountButtons()
}

// Waits until UICodeCallback_OnServerListRequestCompleted has the new list.
void function ServerBrowser_RefreshServerListing()
{
	RequestServerList()
	ServerListFetching = true

	while ( ServerListFetching )
		WaitFrame()
}

void function ServerBrowser_ReadServerListing( int svServerCount )
{
	ServerBrowser_ReloadFriends()
	m_vAllPlayers = 0
	m_vServerList.clear()
	file.favorites.clear()

	for ( int i = 0; i < svServerCount; i++ )
	{
		ServerListing sv
		sv.svServerID = i
		sv.svListKey = GetServerListID( i )
		sv.svServerName = GetServerName( i )
		if ( sv.svListKey == "" )
			sv.svListKey = sv.svServerName
		sv.svPlaylist = GetServerPlaylist( i )
		sv.svMapName = GetServerMap( i )
		sv.svDescription = GetServerDescription( i )
		sv.svMaxPlayers = GetServerMaxPlayers( i )
		sv.svCurrentPlayers = GetServerCurrentPlayers( i )
		sv.svPing = GetServerPing( i )
		sv.svRegion = GetServerRegion( i )
		sv.svTickRate = GetServerTickRate( i )
		sv.svTransport = GetServerTransport( i )
		sv.svFriendCount = GetServerFriendCount( i )
		sv.svFriendNames = GetServerFriendNames( i )

		if ( IsServerFavorite( i ) )
			file.favorites[sv.svListKey] <- true

		m_vAllPlayers += sv.svCurrentPlayers
		m_vServerList.append( sv )
	}

	ServerBrowser_RebuildAvailableMaps()
	ServerBrowser_UpdateTabVisuals()
	ServerBrowser_UpdateFilterBarVisibility()
	ServerBrowser_ApplyFiltersAndRender( true )
}

void function ServerBrowser_NextPage( var button )
{
	if ( m_vPages.pAmount == 0 || m_vPages.pCurrent >= m_vPages.pAmount )
		return

	m_vPages.pCurrent++
	if ( m_vPages.pCurrent > m_vPages.pAmount )
		m_vPages.pCurrent = m_vPages.pAmount

	ServerBrowser_RenderCurrentPage()
}

void function ServerBrowser_PrevPage( var button )
{
	if ( m_vPages.pAmount == 0 || m_vPages.pCurrent <= 0 )
		return

	m_vPages.pCurrent--
	if ( m_vPages.pCurrent < 0 )
		m_vPages.pCurrent = 0

	ServerBrowser_RenderCurrentPage()
}

void function ServerBrowser_StartConnection( int id )
{
	if ( id < 0 || id >= m_vServerList.len() )
		return

	if ( !ServerBrowser_IsMapInstalled( m_vServerList[id].svMapName ) )
	{
		ServerBrowser_ShowMissingMapDialog( m_vServerList[id].svMapName )
		return
	}

	var connPanel = Hud_GetChild( file.menu, "ConnectingPanel" )
	Hud_SetVisible( connPanel, true )

	if ( file.connectingRui != null )
	{
		RuiSetString( file.connectingRui, "statusText", "CONNECTING TO SERVER" )
		RuiSetString( file.connectingRui, "serverName", m_vServerList[id].svServerName )
	}

	wait 2

	Hud_SetVisible( connPanel, false )

	ConnectToListedServer( id )
}

void function ServerBrowser_StartFriendConnection( int friendIdx )
{
	thread ServerBrowser_ConnectToFriendThread( friendIdx )
}

void function ServerBrowser_ConnectToFriendThread( int friendIdx )
{
	if ( friendIdx < 0 || friendIdx >= m_vFriendList.len() )
		return

	FriendListing fl = m_vFriendList[friendIdx]
	if ( !fl.inServer || !fl.canJoin )
		return

	if ( !ServerBrowser_IsMapInstalled( fl.mapName ) )
	{
		ServerBrowser_ShowMissingMapDialog( fl.mapName )
		return
	}

	var connPanel = Hud_GetChild( file.menu, "ConnectingPanel" )
	Hud_SetVisible( connPanel, true )

	if ( file.connectingRui != null )
	{
		RuiSetString( file.connectingRui, "statusText", "JOINING " + fl.name.toupper() )
		RuiSetString( file.connectingRui, "serverName", fl.serverName != "" ? fl.serverName : GetUIMapName( fl.mapName ) )
	}

	wait 2

	Hud_SetVisible( connPanel, false )

	ConnectToFriend( friendIdx )
}

int function MS_GetPlayerCount()
{
	return m_vAllPlayers
}

int function MS_GetServerCount()
{
	return m_vServerList.len()
}

array<string> function Servers_GetActivePlaylists()
{
	if ( m_vServerList.len() == 0 )
		waitthread ServerBrowser_RefreshServerListing()

	array<string> playlists
	foreach ( ServerListing sv in m_vServerList )
	{
		if ( !playlists.contains( sv.svPlaylist ) )
			playlists.append( sv.svPlaylist )
	}

	return playlists
}

void function Servers_GetCurrentServerListing()
{
	if ( m_vServerList.len() == 0 )
		waitthread ServerBrowser_RefreshServerListing()

	global_m_vServerList = m_vServerList
}
