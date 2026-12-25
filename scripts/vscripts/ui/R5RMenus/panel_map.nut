global function InitR5RMapPanel
global function RefreshUIMaps

struct
{
	var menu
	var panel
	var listPanel

	table<var, string> map_button_table
} file

void function InitR5RMapPanel( var panel )
{
	file.panel = panel
	file.menu = GetPanel( "R5RPrivateMatchPanel" )
	file.listPanel = Hud_GetChild( panel, "MapList" )
}

void function RefreshUIMaps()
{
	array<string> m_vMaps = GetPlaylistMaps( ServerSettings.svPlaylist )
	int m_vMaps_count = m_vMaps.len()
	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )

	Hud_InitGridButtons( file.listPanel, m_vMaps_count )

	foreach ( int id, string map in m_vMaps )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + id )
		var rui = Hud_GetRui( button )
		RuiSetString( rui, "mapName", GetUIMapName( map ) )
		RuiSetImage( rui, "loadscreenImage", GetUIMapAsset( map ) )
		RuiSetBool( rui, "isSelected", map == ServerSettings.svMapName )
		RuiSetBool( rui, "isFocused", false )

		if ( button in file.map_button_table )
		{
			Hud_RemoveEventHandler( button, UIE_CLICK, SelectServerMap )
			Hud_RemoveEventHandler( button, UIE_GET_FOCUS, OnMapHover )
			Hud_RemoveEventHandler( button, UIE_LOSE_FOCUS, OnMapUnHover )
			delete file.map_button_table[button]
		}

		Hud_AddEventHandler( button, UIE_CLICK, SelectServerMap )
		Hud_AddEventHandler( button, UIE_GET_FOCUS, OnMapHover )
		Hud_AddEventHandler( button, UIE_LOSE_FOCUS, OnMapUnHover )

		file.map_button_table[button] <- map
	}
}

void function SelectServerMap( var button )
{
	EmitUISound( "menu_accept" )
	SetSelectedServerMap( file.map_button_table[button] )
}

void function OnMapHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
	string m = file.map_button_table[button]
	var rui = Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) )
	RuiSetImage( rui, "loadscreenImage", GetUIMapAsset( m ) )
	RuiSetString( rui, "mapName", GetUIMapName( m ) )
}

void function OnMapUnHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
	var rui = Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) )
	RuiSetImage( rui, "loadscreenImage", GetUIMapAsset( ServerSettings.svMapName ) )
	RuiSetString( rui, "mapName", GetUIMapName( ServerSettings.svMapName ) )
}
