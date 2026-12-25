global function InitR5RPlaylistPanel
global function RefreshUIPlaylists

struct
{
	var menu
	var panel
	var listPanel

	table<var, string> playlist_button_table
} file

int function CM_PlaylistColorType( string playlist )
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

void function InitR5RPlaylistPanel( var panel )
{
	file.panel = panel
	file.menu = GetPanel( "R5RPrivateMatchPanel" )
	file.listPanel = Hud_GetChild( panel, "PlaylistList" )
}

void function RefreshUIPlaylists()
{
	array<string> m_vPlaylists = GetPlaylists()
	int m_vPlaylists_count = m_vPlaylists.len()
	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )

	Hud_InitGridButtons( file.listPanel, m_vPlaylists_count )

	foreach ( int id, string playlist in m_vPlaylists )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + id )
		var rui = Hud_GetRui( button )
		RuiSetString( rui, "buttonText", GetUIPlaylistName( playlist ) )
		RuiSetInt( rui, "modeColorType", CM_PlaylistColorType( playlist ) )
		RuiSetBool( rui, "isSelected", playlist == ServerSettings.svPlaylist )
		RuiSetBool( rui, "isFocused", false )

		if ( button in file.playlist_button_table )
		{
			Hud_RemoveEventHandler( button, UIE_CLICK, SelectServerPlaylist )
			Hud_RemoveEventHandler( button, UIE_GET_FOCUS, OnPlaylistHover )
			Hud_RemoveEventHandler( button, UIE_LOSE_FOCUS, OnPlaylistUnHover )
			delete file.playlist_button_table[button]
		}

		Hud_AddEventHandler( button, UIE_CLICK, SelectServerPlaylist )
		Hud_AddEventHandler( button, UIE_GET_FOCUS, OnPlaylistHover )
		Hud_AddEventHandler( button, UIE_LOSE_FOCUS, OnPlaylistUnHover )

		file.playlist_button_table[button] <- playlist
	}
}

array<string> function GetPlaylists()
{
	array<string> m_vPlaylists
	foreach ( string playlist in GetAvailablePlaylists() )
	{
		if ( !GetPlaylistVarBool( playlist, "visible", false ) )
			continue
		m_vPlaylists.append( playlist )
	}
	return m_vPlaylists
}

void function SelectServerPlaylist( var button )
{
	EmitUISound( "menu_accept" )
	thread SetSelectedServerPlaylist( file.playlist_button_table[button] )
}

void function OnPlaylistHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
	string pl = file.playlist_button_table[button]
	var rui = Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) )
	RuiSetString( rui, "playlistName", GetUIPlaylistName( pl ).toupper() )
	RuiSetInt( rui, "modeColorType", CM_PlaylistColorType( pl ) )
}

void function OnPlaylistUnHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
	var rui = Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) )
	RuiSetString( rui, "playlistName", GetUIPlaylistName( ServerSettings.svPlaylist ).toupper() )
	RuiSetInt( rui, "modeColorType", CM_PlaylistColorType( ServerSettings.svPlaylist ) )
}
