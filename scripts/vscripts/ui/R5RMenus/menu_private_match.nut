global function InitR5RPrivateMatchMenu
global function InitR5RNamePanel
global function InitR5RDescPanel
global function InitR5RKickPanel
global function InitR5RStartingPanel

global function SetSelectedServerMap
global function SetSelectedServerPlaylist
global function SetSelectedServerVis

global function UpdatePlayersList
global function AddPlayerToUIArray
global function ClearPlayerUIArray
global function EnableCreateMatchUI
global function UI_SetServerInfo
global function UpdateHostName
global function ShowMatchStartingScreen
global function PrivateMatchMenuOpened

struct
{
	var menu
	var listPanel
	var frameRui
	var mapPreviewBtn
	var mapPreviewRui
	var playlistBtn
	var playlistBtnRui
	var inputName
	var inputDesc
	var btnVisPublic
	var btnVisFriends
	var btnVisOffline
	var btnStart
	var btnInvite

	var namepanel
	var descpanel
	var kickpanel
	var startingpanel

	array<var> panels

	string tempservername
	string tempserverdesc
	string tempplayertokick

	bool inputsRegistered = false
	bool startingmatch = false
	bool syncingTextFields = false

	var realMenu
} file

global struct privatematchmenusopen
{
	bool maps_open = false
	bool playlists_open = false
	bool vis_open = false
	bool name_open = false
	bool desc_open = false
	bool kick_open = false
}

struct PM_PlayerData
{
	string name
}

array<PM_PlayerData> playerdata

global struct ServerStruct
{
	string svServerName
	string svServerDesc
	string svMapName
	string svPlaylist
	int svVisibility
}

global ServerStruct ServerSettings
global privatematchmenusopen PMMenusOpen

global string server_host_name = ""

int function CM_GetModeColorType( string playlist )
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

string function CM_GetVisHint( int vis )
{
	if ( vis == 2 )
		return "Listed in the public server browser for everyone."
	if ( vis == 1 )
		return "Hidden from public list; Steam friends can join or be invited."
	return "Local solo session; not advertised on Steam or masterserver."
}

string function CM_GetVisLabel( int vis )
{
	if ( vis == 2 ) return "PUBLIC"
	if ( vis == 1 ) return "FRIENDS"
	return "OFFLINE"
}

void function CM_OnBtnGetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}

void function CM_OnBtnLoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

void function CM_UpdateDrawerActiveHighlights()
{
	RuiSetBool( file.mapPreviewRui, "isActive", PMMenusOpen.maps_open )
	RuiSetBool( file.playlistBtnRui, "isActive", PMMenusOpen.playlists_open )
}

void function CM_UpdateVisPillVisuals( int vis )
{
	RuiSetBool( Hud_GetRui( file.btnVisPublic ),  "isSelected", vis == 2 )
	RuiSetBool( Hud_GetRui( file.btnVisFriends ), "isSelected", vis == 1 )
	RuiSetBool( Hud_GetRui( file.btnVisOffline ), "isSelected", vis == 0 )

	RuiSetString( file.frameRui, "visHintText", CM_GetVisHint( vis ) )
	RuiSetString( file.mapPreviewRui, "visibilityName", CM_GetVisLabel( vis ) )
	RuiSetInt( file.mapPreviewRui, "visMode", vis )
}

void function CM_CloseAllDrawers()
{
	foreach ( var p in file.panels )
		Hud_SetVisible( p, false )

	PMMenusOpen.maps_open = false
	PMMenusOpen.playlists_open = false
	PMMenusOpen.vis_open = false
	PMMenusOpen.name_open = false
	PMMenusOpen.desc_open = false
	CM_UpdateDrawerActiveHighlights()
}

// =========================================================================
// Legacy modal init functions preserved for lobbymenu.res compatibility
// =========================================================================
void function InitR5RNamePanel( var panel )
{
	file.namepanel = panel

	var saveBtn = Hud_GetChild( panel, "BtnSaveName" )
	AddButtonEventHandler( saveBtn, UIE_CLICK, UpdateServerName )
	Hud_AddEventHandler( saveBtn, UIE_GET_FOCUS, CM_OnBtnGetFocus )
	Hud_AddEventHandler( saveBtn, UIE_LOSE_FOCUS, CM_OnBtnLoseFocus )
	AddButtonEventHandler( Hud_GetChild( panel, "BtnServerName" ), UIE_CHANGE, TempSaveNameChanges )
}

void function UpdateServerName( var button )
{
	ServerSettings.svServerName = file.tempservername
	RunClientScript( "UICodeCallback_UpdateServerInfo", 0, file.tempservername )

	string display = file.tempservername != "" ? file.tempservername : "Unnamed Server"
	RuiSetString( file.mapPreviewRui, "serverName", display )
	if ( file.inputName != null )
	{
		file.syncingTextFields = true
		Hud_SetText( file.inputName, ServerSettings.svServerName )
		file.syncingTextFields = false
	}

	Hud_SetVisible( file.namepanel, false )
	PMMenusOpen.name_open = false
}

void function TempSaveNameChanges( var button )
{
	file.tempservername = Hud_GetUTF8Text( Hud_GetChild( file.namepanel, "BtnServerName" ) )
}

void function InitR5RDescPanel( var panel )
{
	file.descpanel = panel

	var saveBtn = Hud_GetChild( panel, "BtnSaveDesc" )
	AddButtonEventHandler( saveBtn, UIE_CLICK, UpdateServerDesc )
	Hud_AddEventHandler( saveBtn, UIE_GET_FOCUS, CM_OnBtnGetFocus )
	Hud_AddEventHandler( saveBtn, UIE_LOSE_FOCUS, CM_OnBtnLoseFocus )
	AddButtonEventHandler( Hud_GetChild( panel, "BtnServerDesc" ), UIE_CHANGE, TempSaveDescChanges )
}

void function UpdateServerDesc( var button )
{
	ServerSettings.svServerDesc = file.tempserverdesc
	if ( file.inputDesc != null )
	{
		file.syncingTextFields = true
		Hud_SetText( file.inputDesc, ServerSettings.svServerDesc )
		file.syncingTextFields = false
	}

	Hud_SetVisible( file.descpanel, false )
	PMMenusOpen.desc_open = false
}

void function TempSaveDescChanges( var button )
{
	file.tempserverdesc = Hud_GetUTF8Text( Hud_GetChild( file.descpanel, "BtnServerDesc" ) )
}

void function InitR5RKickPanel( var panel )
{
	file.kickpanel = panel

	array<var> btns = [
		Hud_GetChild( panel, "BtnKick" ),
		Hud_GetChild( panel, "BtnBan" ),
		Hud_GetChild( panel, "BtnCancel" )
	]
	AddButtonEventHandler( btns[0], UIE_CLICK, KickOrBanPlayer )
	AddButtonEventHandler( btns[1], UIE_CLICK, KickOrBanPlayer )
	AddButtonEventHandler( btns[2], UIE_CLICK, DontKickOrBanPlayer )
	foreach ( var b in btns )
	{
		Hud_AddEventHandler( b, UIE_GET_FOCUS, CM_OnBtnGetFocus )
		Hud_AddEventHandler( b, UIE_LOSE_FOCUS, CM_OnBtnLoseFocus )
	}
}

void function KickOrBanPlayer( var button )
{
	RunClientScript( "UICodeCallback_KickOrBanPlayer", Hud_GetScriptID( button ).tointeger(), file.tempplayertokick )

	Hud_SetVisible( file.kickpanel, false )
	PMMenusOpen.kick_open = false
	file.tempplayertokick = ""
}

void function InitR5RStartingPanel( var panel )
{
	file.startingpanel = panel
}

void function DontKickOrBanPlayer( var button )
{
	Hud_SetVisible( file.kickpanel, false )
	PMMenusOpen.kick_open = false
	file.tempplayertokick = ""
}

// =========================================================================
// Main Create Match Panel Initialization (Variant 1 — Left Command Deck)
// =========================================================================
void function InitR5RPrivateMatchMenu( var panel )
{
	var menu = panel
	file.menu = panel
	file.realMenu = GetParentMenu( menu )
	file.listPanel = Hud_GetChild( menu, "PlayerList" )
	file.frameRui = Hud_GetRui( Hud_GetChild( menu, "CreateMatchFrame" ) )

	file.mapPreviewBtn = Hud_GetChild( menu, "ServerMapImg" )
	file.mapPreviewRui = Hud_GetRui( file.mapPreviewBtn )
	RuiSetImage( file.mapPreviewRui, "loadscreenImage", $"rui/menu/skyhook_maps/mp_rr_desertlands_64k_x_64k" )

	file.playlistBtn = Hud_GetChild( menu, "BtnPlaylist" )
	file.playlistBtnRui = Hud_GetRui( file.playlistBtn )

	file.inputName = Hud_GetChild( menu, "InputServerName" )
	file.inputDesc = Hud_GetChild( menu, "InputServerDesc" )

	file.btnVisPublic = Hud_GetChild( menu, "BtnVisPublic" )
	file.btnVisFriends = Hud_GetChild( menu, "BtnVisFriends" )
	file.btnVisOffline = Hud_GetChild( menu, "BtnVisOffline" )

	file.btnStart = Hud_GetChild( menu, "BtnStartGame" )
	file.btnInvite = Hud_GetChild( menu, "BtnInviteSteam" )

	// Inline TextEntry live handlers (no popup modal needed!)
	AddButtonEventHandler( file.inputName, UIE_CHANGE, CM_OnInlineNameChanged )
	AddButtonEventHandler( file.inputDesc, UIE_CHANGE, CM_OnInlineDescChanged )

	// Map Hero Card & Gamemode Row toggle their visual drawers
	Hud_AddEventHandler( file.mapPreviewBtn, UIE_CLICK, CM_ToggleMapDrawer )
	Hud_AddEventHandler( file.playlistBtn, UIE_CLICK, CM_TogglePlaylistDrawer )

	// 1-Click Inline Visibility Pills
	Hud_AddEventHandler( file.btnVisPublic,  UIE_CLICK, CM_OnVisPillClicked )
	Hud_AddEventHandler( file.btnVisFriends, UIE_CLICK, CM_OnVisPillClicked )
	Hud_AddEventHandler( file.btnVisOffline, UIE_CLICK, CM_OnVisPillClicked )

	// Start Match + Steam Invite buttons
	Hud_AddEventHandler( file.btnStart,  UIE_CLICK, StartNewGame )
	Hud_AddEventHandler( file.btnInvite, UIE_CLICK, CM_OnInviteSteamClicked )

	array<var> hoverBtns = [
		file.mapPreviewBtn, file.playlistBtn,
		file.btnVisPublic, file.btnVisFriends, file.btnVisOffline,
		file.btnStart, file.btnInvite
	]
	foreach ( var btn in hoverBtns )
	{
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, CM_OnBtnGetFocus )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, CM_OnBtnLoseFocus )
	}

	file.panels.clear()
	file.panels.append( Hud_GetChild( menu, "R5RMapPanel" ) )
	file.panels.append( Hud_GetChild( menu, "R5RPlaylistPanel" ) )
	file.panels.append( Hud_GetChild( menu, "R5RVisPanel" ) )

	CM_UpdateVisPillVisuals( 2 )
}

void function CM_OnInlineNameChanged( var button )
{
	if ( file.syncingTextFields )
		return

	string val = Hud_GetUTF8Text( file.inputName )
	ServerSettings.svServerName = val
	RunClientScript( "UICodeCallback_UpdateServerInfo", 0, val )
	RuiSetString( file.mapPreviewRui, "serverName", val != "" ? val : "Unnamed Server" )
}

void function CM_OnInlineDescChanged( var button )
{
	if ( file.syncingTextFields )
		return

	ServerSettings.svServerDesc = Hud_GetUTF8Text( file.inputDesc )
}

void function CM_ToggleMapDrawer( var button )
{
	EmitUISound( "menu_accept" )
	bool wasOpen = PMMenusOpen.maps_open
	CM_CloseAllDrawers()
	if ( !wasOpen )
	{
		RefreshUIMaps()
		Hud_SetVisible( file.panels[0], true )
		PMMenusOpen.maps_open = true
		CM_UpdateDrawerActiveHighlights()
	}
}

void function CM_TogglePlaylistDrawer( var button )
{
	EmitUISound( "menu_accept" )
	bool wasOpen = PMMenusOpen.playlists_open
	CM_CloseAllDrawers()
	if ( !wasOpen )
	{
		RefreshUIPlaylists()
		Hud_SetVisible( file.panels[1], true )
		PMMenusOpen.playlists_open = true
		CM_UpdateDrawerActiveHighlights()
	}
}

void function CM_OnVisPillClicked( var button )
{
	EmitUISound( "menu_accept" )
	int vis = Hud_GetScriptID( button ).tointeger()
	SetSelectedServerVis( vis )
}

void function CM_OnInviteSteamClicked( var button )
{
	EmitUISound( "menu_accept" )
	OpenSteamLobbyInviteDialog()
}

void function StartNewGame( var button )
{
	CM_CloseAllDrawers()
	RunClientScript( "UICallback_StartMatch" )
}

void function SetSelectedServerMap( string map )
{
	ServerSettings.svMapName = map
	RunClientScript( "UICodeCallback_UpdateServerInfo", 1, map )

	RuiSetString( file.mapPreviewRui, "mapName", GetUIMapName( map ) )
	RuiSetImage( file.mapPreviewRui, "loadscreenImage", GetUIMapAsset( map ) )

	Hud_SetVisible( file.panels[0], false )
	PMMenusOpen.maps_open = false
	CM_UpdateDrawerActiveHighlights()
}

void function SetSelectedServerPlaylist( string playlist )
{
	ServerSettings.svPlaylist = playlist
	RunClientScript( "UICodeCallback_UpdateServerInfo", 2, playlist )

	string plName = GetUIPlaylistName( playlist )
	int colorType = CM_GetModeColorType( playlist )
	RuiSetString( file.playlistBtnRui, "valueText", plName )
	RuiSetInt( file.playlistBtnRui, "modeColorType", colorType )
	RuiSetString( file.mapPreviewRui, "playlistName", plName.toupper() )
	RuiSetInt( file.mapPreviewRui, "modeColorType", colorType )

	array<string> playlist_maps = GetPlaylistMaps( ServerSettings.svPlaylist )
	if ( playlist_maps.len() == 0 )
	{
		SetSelectedServerMap( "mp_rr_canyonlands_64k_x_64k" )
		RefreshUIMaps()
		return
	}

	if ( !playlist_maps.contains( ServerSettings.svMapName ) )
		SetSelectedServerMap( playlist_maps[0] )

	RefreshUIMaps()
	Hud_SetVisible( file.panels[1], false )
	PMMenusOpen.playlists_open = false
	CM_UpdateDrawerActiveHighlights()
}

void function SetSelectedServerVis( int vis )
{
	ServerSettings.svVisibility = vis
	RunClientScript( "UICodeCallback_UpdateServerInfo", 3, vis.tostring() )

	CM_UpdateVisPillVisuals( vis )
	Hud_SetVisible( file.panels[2], false )
	PMMenusOpen.vis_open = false
}

void function PrivateMatchMenuOpened()
{
	CM_CloseAllDrawers()

	array<var> privatematchui = GetElementsByClassname( file.realMenu, "CreateServerUI" )
	foreach ( var elem in privatematchui )
		Hud_SetVisible( elem, false )

	RuiSetBool( file.frameRui, "isHost", false )
	Hud_SetVisible( file.startingpanel, false )

	if ( !file.startingmatch )
		RunClientScript( "ServerCallback_LobbyVM_UpdateUI" )
	else
		UpdatePlayersList()

	g_isAtMainMenu = false
}

/////////////////////////////////////////////////////
//   Client to UI
/////////////////////////////////////////////////////

void function EnableCreateMatchUI()
{
	array<var> privatematchui = GetElementsByClassname( file.realMenu, "CreateServerUI" )
	foreach ( var elem in privatematchui )
		Hud_SetVisible( elem, true )

	RuiSetBool( file.frameRui, "isHost", true )

	file.syncingTextFields = true
	Hud_SetText( file.inputName, ServerSettings.svServerName )
	Hud_SetText( file.inputDesc, ServerSettings.svServerDesc )
	file.syncingTextFields = false
}

void function AddPlayerToUIArray( string name )
{
	PM_PlayerData p
	p.name = name
	playerdata.append( p )
}

table<var, void functionref(var)> WORKAROUND_PlayerButtonToClickHandlerMap = {}
void function ClearPlayerUIArray()
{
	playerdata.clear()
}

void function UpdateHostName( string name )
{
	server_host_name = name
}

void function UpdatePlayersList()
{
	if ( !file.startingmatch )
		RunClientScript( "UICallback_CheckForHost" )
}

void function UI_SetServerInfo( int type, string text )
{
	switch ( type )
	{
		case 0:
			ServerSettings.svServerName = text
			RuiSetString( file.mapPreviewRui, "serverName", text != "" ? text : "Unnamed Server" )
			file.syncingTextFields = true
			Hud_SetText( file.inputName, text )
			file.syncingTextFields = false
			break
		case 1:
			ServerSettings.svMapName = text
			RuiSetString( file.mapPreviewRui, "mapName", GetUIMapName( text ) )
			RuiSetImage( file.mapPreviewRui, "loadscreenImage", GetUIMapAsset( text ) )
			break
		case 2:
			ServerSettings.svPlaylist = text
			string plName = GetUIPlaylistName( text )
			int colorType = CM_GetModeColorType( text )
			RuiSetString( file.playlistBtnRui, "valueText", plName )
			RuiSetInt( file.playlistBtnRui, "modeColorType", colorType )
			RuiSetString( file.mapPreviewRui, "playlistName", plName.toupper() )
			RuiSetInt( file.mapPreviewRui, "modeColorType", colorType )
			break
		case 3:
			int vis = text.tointeger()
			ServerSettings.svVisibility = vis
			CM_UpdateVisPillVisuals( vis )
			break
	}
}

void function ShowMatchStartingScreen()
{
	file.startingmatch = true
	thread StartMatch()
}

void function StartMatch()
{
	Hud_SetVisible( file.startingpanel, true )
	var modalRui = Hud_GetRui( Hud_GetChild( file.startingpanel, "ModalFrame" ) )
	string subtitle = GetUIPlaylistName( ServerSettings.svPlaylist ) + "  //  " + GetUIMapName( ServerSettings.svMapName )

	int timer = 5
	while ( timer > -1 )
	{
		EmitUISound( "menu_accept" )
		RuiSetString( modalRui, "titleText", "MATCH STARTING IN " + timer.tostring() )
		RuiSetString( modalRui, "subtitleText", subtitle )
		timer--
		wait 1
	}

	Hud_SetVisible( file.startingpanel, false )
	file.startingmatch = false

	if ( GetPlayerName() == server_host_name )
		CreateServer( ServerSettings.svServerName, ServerSettings.svServerDesc, ServerSettings.svMapName, ServerSettings.svPlaylist, ServerSettings.svVisibility )
}
