global function InitR5RPlaylistPanel
global function RefreshUIPlaylists

struct
{
	var menu
	var listPanel
	table<var, string> playlist_button_table
} file

void function InitR5RPlaylistPanel( var panel )
{
	file.menu = GetPanel( "CreatePanel" )
	file.listPanel = Hud_GetChild( panel, "PlaylistList" )
}

void function RefreshUIPlaylists()
{
	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )

	array<string> playlists = GetVisiblePlaylists()
	Hud_InitGridButtons( file.listPanel, playlists.len() )

	foreach ( int id, string playlist in playlists )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + id )
		var rui = Hud_GetRui( button )
		RuiSetString( rui, "buttonText", GetUIPlaylistName( playlist ) )
		RuiSetInt( rui, "modeColorType", CreatePanel_GetModeColor( playlist ) )
		RuiSetBool( rui, "isSelected", playlist == ServerSettings.svPlaylist )
		RuiSetBool( rui, "isFocused", false )

		if ( !( button in file.playlist_button_table ) )
		{
			Hud_AddEventHandler( button, UIE_CLICK, SelectServerPlaylist )
			Hud_AddEventHandler( button, UIE_GET_FOCUS, OnPlaylistHover )
			Hud_AddEventHandler( button, UIE_LOSE_FOCUS, OnPlaylistUnHover )
		}

		file.playlist_button_table[ button ] <- playlist
	}
}

array<string> function GetVisiblePlaylists()
{
	array<string> visiblePlaylists
	foreach ( string playlist in GetAvailablePlaylists() )
	{
		if ( GetPlaylistVarBool( playlist, "visible", false ) )
			visiblePlaylists.append( playlist )
	}

	return visiblePlaylists
}

void function SelectServerPlaylist( var button )
{
	EmitUISound( "menu_accept" )
	SetSelectedServerPlaylist( file.playlist_button_table[ button ] )
}

void function OnPlaylistHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
	ShowPlaylistPreview( file.playlist_button_table[ button ] )
}

void function OnPlaylistUnHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
	ShowPlaylistPreview( ServerSettings.svPlaylist )
}

void function ShowPlaylistPreview( string playlist )
{
	var rui = Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) )
	RuiSetString( rui, "playlistName", GetUIPlaylistName( playlist ).toupper() )
	RuiSetInt( rui, "modeColorType", CreatePanel_GetModeColor( playlist ) )
}
