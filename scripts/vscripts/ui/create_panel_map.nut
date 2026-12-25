global function InitR5RMapPanel
global function RefreshUIMaps

struct
{
	var menu
	var listPanel
	table<var, string> map_button_table
} file

void function InitR5RMapPanel( var panel )
{
	file.menu = GetPanel( "CreatePanel" )
	file.listPanel = Hud_GetChild( panel, "MapList" )
}

void function RefreshUIMaps()
{
	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )

	array<string> maps = GetLobbyMapList( ServerSettings.svPlaylist )
	Hud_InitGridButtons( file.listPanel, maps.len() )

	foreach ( int id, string map in maps )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + id )
		var rui = Hud_GetRui( button )
		RuiSetString( rui, "mapName", GetUIMapName( map ) )
		RuiSetImage( rui, "loadscreenImage", GetUIMapAsset( map ) )
		RuiSetBool( rui, "isSelected", map == ServerSettings.svMapName )
		RuiSetBool( rui, "isFocused", false )

		if ( !( button in file.map_button_table ) )
		{
			Hud_AddEventHandler( button, UIE_CLICK, SelectServerMap )
			Hud_AddEventHandler( button, UIE_GET_FOCUS, OnMapHover )
			Hud_AddEventHandler( button, UIE_LOSE_FOCUS, OnMapUnHover )
		}

		// The same button shows another map after the playlist changes.
		file.map_button_table[ button ] <- map
	}
}

void function SelectServerMap( var button )
{
	EmitUISound( "menu_accept" )
	SetSelectedServerMap( file.map_button_table[ button ] )
}

void function OnMapHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
	ShowMapPreview( file.map_button_table[ button ] )
}

void function OnMapUnHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
	ShowMapPreview( ServerSettings.svMapName )
}

void function ShowMapPreview( string map )
{
	var rui = Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) )
	RuiSetString( rui, "mapName", GetUIMapName( map ) )
	RuiSetImage( rui, "loadscreenImage", GetUIMapAsset( map ) )
}
