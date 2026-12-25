global function InitR5RVisPanel
global function RefreshUIVisibility

struct
{
	var menu
	var panel
	var listPanel

	table<var, int> vis_button_table
} file

array<int> visibility = [
	eServerVisibility.OFFLINE,
	eServerVisibility.HIDDEN,
	eServerVisibility.PUBLIC
]

void function InitR5RVisPanel( var panel )
{
	file.panel = panel
	file.menu = GetPanel( "R5RPrivateMatchPanel" )
	file.listPanel = Hud_GetChild( panel, "VisList" )

	var scrollPanel = Hud_GetChild( file.listPanel, "ScrollPanel" )
	Hud_InitGridButtons( file.listPanel, visibility.len() )

	foreach ( int id, int vis in visibility )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + id )
		var rui = Hud_GetRui( button )
		RuiSetString( rui, "buttonText", GetUIVisibilityName( vis ) )
		RuiSetBool( rui, "isSelected", vis == ServerSettings.svVisibility )
		RuiSetBool( rui, "isFocused", false )

		Hud_AddEventHandler( button, UIE_CLICK, SelectServerVis )
		Hud_AddEventHandler( button, UIE_GET_FOCUS, OnVisHover )
		Hud_AddEventHandler( button, UIE_LOSE_FOCUS, OnVisUnHover )

		file.vis_button_table[button] <- vis
	}
}

void function RefreshUIVisibility()
{
	foreach ( var button, int vis in file.vis_button_table )
	{
		RuiSetBool( Hud_GetRui( button ), "isSelected", vis == ServerSettings.svVisibility )
		RuiSetBool( Hud_GetRui( button ), "isFocused", false )
	}
}

void function SelectServerVis( var button )
{
	EmitUISound( "menu_accept" )
	SetSelectedServerVis( file.vis_button_table[button] )
}

void function OnVisHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
	RuiSetString( Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) ), "visibilityName", GetUIVisibilityName( file.vis_button_table[button] ) )
}

void function OnVisUnHover( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
	RuiSetString( Hud_GetRui( Hud_GetChild( file.menu, "ServerMapImg" ) ), "visibilityName", GetUIVisibilityName( ServerSettings.svVisibility ) )
}
