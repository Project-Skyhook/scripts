global function InitCreatePanel
global function CreatePanel_ClosePopups
global function CreatePanel_GetModeColor

global function SetSelectedServerMap
global function SetSelectedServerPlaylist

struct
{
	var menu
	var panel
	var mapPanel
	var playlistPanel
	bool syncingText = false
} file

global struct ServerStruct
{
	string svServerName
	string svServerDesc
	string svMapName
	string svPlaylist
	int svVisibility
}

global ServerStruct ServerSettings
global bool pmatch_MenuOpen = false

void function InitCreatePanel( var panel )
{
	SetPanelTabTitle( panel, "CREATE" )
	file.panel = panel
	file.menu = GetParentMenu( panel )
	file.mapPanel = Hud_GetChild( panel, "R5RMapPanel" )
	file.playlistPanel = Hud_GetChild( panel, "R5RPlaylistPanel" )

	AddButtonEventHandler( Hud_GetChild( panel, "InputServerName" ), UIE_CHANGE, OnServerNameChanged )
	AddButtonEventHandler( Hud_GetChild( panel, "InputServerDesc" ), UIE_CHANGE, OnServerDescChanged )

	Hud_AddEventHandler( Hud_GetChild( panel, "ServerMapImg" ), UIE_CLICK, ToggleMapPicker )
	Hud_AddEventHandler( Hud_GetChild( panel, "BtnPlaylist" ), UIE_CLICK, TogglePlaylistPicker )
	Hud_AddEventHandler( Hud_GetChild( panel, "BtnStartGame" ), UIE_CLICK, StartNewGame )
	Hud_AddEventHandler( Hud_GetChild( panel, "BtnInviteSteam" ), UIE_CLICK, InviteSteamFriends )

	foreach ( string name in [ "BtnVisPublic", "BtnVisFriends", "BtnVisOffline" ] )
		Hud_AddEventHandler( Hud_GetChild( panel, name ), UIE_CLICK, OnVisibilityClicked )

	foreach ( string name in [ "ServerMapImg", "BtnPlaylist", "BtnStartGame", "BtnInviteSteam", "BtnVisPublic", "BtnVisFriends", "BtnVisOffline" ] )
	{
		var button = Hud_GetChild( panel, name )
		Hud_AddEventHandler( button, UIE_GET_FOCUS, OnButtonGetFocus )
		Hud_AddEventHandler( button, UIE_LOSE_FOCUS, OnButtonLoseFocus )
	}

	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, CreatePanel_OnShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, CreatePanel_OnHide )
	AddPanelEventHandler( panel, eUIEvent.PANEL_NAVBACK, CreatePanel_OnNavBack )

	ServerSettings.svServerName = "A Skyhook Server"
	ServerSettings.svServerDesc = "A Skyhook server"
	ServerSettings.svMapName = "mp_rr_canyonlands_64k_x_64k"
	ServerSettings.svPlaylist = "survival_dev"
	ServerSettings.svVisibility = eServerVisibility.OFFLINE
}

void function CreatePanel_OnShow( var panel )
{
	UI_SetPresentationType( ePresentationType.CHARACTER_SELECT )

	// The page has its own buttons along the bottom of the screen.
	Hud_SetVisible( Hud_GetChild( file.menu, "FooterButtons" ), false )

	CreatePanel_ClosePopups()

	file.syncingText = true
	Hud_SetText( Hud_GetChild( file.panel, "InputServerName" ), ServerSettings.svServerName )
	Hud_SetText( Hud_GetChild( file.panel, "InputServerDesc" ), ServerSettings.svServerDesc )
	file.syncingText = false

	UpdateServerNameText()
	SetServerVisibility( ServerSettings.svVisibility )
	SetSelectedServerMap( ServerSettings.svMapName )
	SetSelectedServerPlaylist( ServerSettings.svPlaylist )
	RefreshUIPlaylists()
}

void function CreatePanel_OnHide( var panel )
{
	CreatePanel_ClosePopups()
	Hud_SetVisible( Hud_GetChild( file.menu, "FooterButtons" ), true )
}

void function CreatePanel_OnNavBack( var panel )
{
	CreatePanel_ClosePopups()
}

void function CreatePanel_ClosePopups()
{
	ShowPicker( null )
}

// Shows one of the two pickers, or none of them.
void function ShowPicker( var picker )
{
	pmatch_MenuOpen = picker != null

	Hud_SetVisible( file.mapPanel, picker == file.mapPanel )
	Hud_SetVisible( file.playlistPanel, picker == file.playlistPanel )

	RuiSetBool( GetElementRui( "ServerMapImg" ), "isActive", picker == file.mapPanel )
	RuiSetBool( GetElementRui( "BtnPlaylist" ), "isActive", picker == file.playlistPanel )
}

var function GetElementRui( string name )
{
	return Hud_GetRui( Hud_GetChild( file.panel, name ) )
}

int function CreatePanel_GetModeColor( string playlist )
{
	string name = playlist.tolower()
	if ( name.find( "firing" ) >= 0 || name.find( "staging" ) >= 0 )
		return 3 // Teal
	if ( name.find( "tdm" ) >= 0 || name.find( "arena" ) >= 0 || name.find( "freedm" ) >= 0 )
		return 2 // Steel blue
	if ( name.find( "shadow" ) >= 0 || name.find( "fall" ) >= 0 )
		return 4 // Violet
	if ( name.find( "armed" ) >= 0 || name.find( "solo" ) >= 0 || name.find( "iron" ) >= 0 || name.find( "hardcore" ) >= 0 || name.find( "ltm" ) >= 0 )
		return 5 // Burnt orange
	return 0 // Survival crimson
}

void function OnButtonGetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}

void function OnButtonLoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

void function OnServerNameChanged( var button )
{
	if ( file.syncingText )
		return

	ServerSettings.svServerName = Hud_GetUTF8Text( Hud_GetChild( file.panel, "InputServerName" ) )
	UpdateServerNameText()
}

void function OnServerDescChanged( var button )
{
	if ( file.syncingText )
		return

	ServerSettings.svServerDesc = Hud_GetUTF8Text( Hud_GetChild( file.panel, "InputServerDesc" ) )
}

void function UpdateServerNameText()
{
	RuiSetString( GetElementRui( "ServerMapImg" ), "serverName", ServerSettings.svServerName != "" ? ServerSettings.svServerName : "Unnamed Server" )
}

void function ToggleMapPicker( var button )
{
	EmitUISound( "menu_accept" )
	RefreshUIMaps()
	ShowPicker( Hud_IsVisible( file.mapPanel ) ? null : file.mapPanel )
}

void function TogglePlaylistPicker( var button )
{
	EmitUISound( "menu_accept" )
	RefreshUIPlaylists()
	ShowPicker( Hud_IsVisible( file.playlistPanel ) ? null : file.playlistPanel )
}

void function OnVisibilityClicked( var button )
{
	EmitUISound( "menu_accept" )
	SetServerVisibility( int( Hud_GetScriptID( button ) ) )
}

void function InviteSteamFriends( var button )
{
	EmitUISound( "menu_accept" )
	OpenSteamLobbyInviteDialog()
}

void function StartNewGame( var button )
{
	CreatePanel_ClosePopups()

	if ( !GetLobbyMapList( ServerSettings.svPlaylist ).contains( ServerSettings.svMapName ) )
		return

	#if LISTEN_SERVER
	CreateServer( ServerSettings.svServerName, ServerSettings.svServerDesc, ServerSettings.svMapName, ServerSettings.svPlaylist, ServerSettings.svVisibility )
	#endif // LISTEN_SERVER
}

void function SetSelectedServerMap( string map )
{
	ServerSettings.svMapName = map

	var rui = GetElementRui( "ServerMapImg" )
	RuiSetString( rui, "mapName", GetUIMapName( map ) )
	RuiSetImage( rui, "loadscreenImage", GetUIMapAsset( map ) )

	CreatePanel_ClosePopups()
}

void function SetSelectedServerPlaylist( string playlist )
{
	ServerSettings.svPlaylist = playlist

	string name = GetUIPlaylistName( playlist )
	int color = CreatePanel_GetModeColor( playlist )

	var row = GetElementRui( "BtnPlaylist" )
	RuiSetString( row, "valueText", name )
	RuiSetInt( row, "modeColorType", color )

	var preview = GetElementRui( "ServerMapImg" )
	RuiSetString( preview, "playlistName", name.toupper() )
	RuiSetInt( preview, "modeColorType", color )

	// Keep the map if the new playlist has it too.
	array<string> maps = GetLobbyMapList( playlist )
	if ( maps.len() == 0 )
		SetSelectedServerMap( "" )
	else if ( !maps.contains( ServerSettings.svMapName ) )
		SetSelectedServerMap( maps[0] )

	RefreshUIMaps()
	CreatePanel_ClosePopups()
}

void function SetServerVisibility( int visibility )
{
	ServerSettings.svVisibility = visibility

	RuiSetBool( GetElementRui( "BtnVisPublic" ), "isSelected", visibility == eServerVisibility.PUBLIC )
	RuiSetBool( GetElementRui( "BtnVisFriends" ), "isSelected", visibility == eServerVisibility.HIDDEN )
	RuiSetBool( GetElementRui( "BtnVisOffline" ), "isSelected", visibility == eServerVisibility.OFFLINE )

	string hint = "Only you can play. Nobody else can see or join the match."
	if ( visibility == eServerVisibility.PUBLIC )
		hint = "Listed in the public server browser for everyone."
	else if ( visibility == eServerVisibility.HIDDEN )
		hint = "Hidden from the public list. Steam friends can join or be invited."

	RuiSetString( GetElementRui( "CreateMatchFrame" ), "visHintText", hint )

	var preview = GetElementRui( "ServerMapImg" )
	RuiSetString( preview, "visibilityName", GetUIVisibilityName( visibility ).toupper() )
	RuiSetInt( preview, "visMode", visibility )
}
