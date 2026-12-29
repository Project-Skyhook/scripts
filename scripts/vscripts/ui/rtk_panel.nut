untyped

global function RTK_PlacePanel
global function RTK_BindImage
global function RTK_GetText
global function RTK_GetControl
global function RTK_RenderItemList

// The host controls keep VGUI focus, input and clipping. RTK bounds are relative
// to a full screen canvas, whereas a lobby tab starts below the tab strip.
void function RTK_PlacePanel( var parentPanel, var control, var node, bool resize = true )
{
	float scale = float( GetScreenSize().height ) / 1080.0
	float offsetX = (Hud_GetWidth( parentPanel ) - 1920.0 * scale) * 0.5
	Hud_SetPos( control, int( offsetX + node.layoutX * scale ), int( node.layoutY * scale - Hud_GetAbsY( parentPanel ) ) )
	if ( resize )
		Hud_SetSize( control, int( node.layoutWidth * scale ), int( node.layoutHeight * scale ) )
}

var function RTK_Property( var node, string name, table model, var fallback )
{
	string binding = "bind." + name
	if ( binding in node && node[binding] in model )
		return model[node[binding]]
	if ( name in node )
		return node[name]
	return fallback
}

var function RTK_GetControl( table layout, string property )
{
	if ( !("" in layout) || !(property in layout[""]) )
		return null
	string target = expect string( layout[""][property] )
	if ( target.len() <= 7 || target.slice( 0, 7 ) != "@panel/" )
		return null
	string path = split( target.slice( 7 ), ":" )[0]
	return path in layout ? layout[path] : null
}

string function RTK_GetText( var node )
{
	string text = expect string( node["Label.text"] )
	if ( "Label.allCaps" in node && node["Label.allCaps"] == "true" )
		text = text.toupper()
	return text
}

bool function RTK_BindImage( var control, var node, table model )
{
	string path = expect string( RTK_Property( node, "Image.assetPath", model, "" ) )
	bool visible = RTK_Property( node, "visible", model, true ).tostring() == "true"
	if ( !visible || path.len() <= 14 || path.slice( 0, 9 ) != "ui_image/" || path.slice( path.len() - 5 ) != ".rpak" )
	{
		Hud_Hide( control )
		return false
	}

	var rui = Hud_GetRui( control )
	RuiSetImage( rui, "assetPath", GetAssetFromString( path.slice( 9, path.len() - 5 ) ) )
	RuiSetColorAlpha( rui, "imageColor", <1, 1, 1>, expect float( RTK_Property( node, "Image.alpha", model, 1.0 ).tofloat() ) )
	Hud_Show( control )
	return true
}

void function RTK_CollectButtons( table layout, var node, array<var> buttons )
{
	if ( "visible" in node && node.visible == "false" )
		return
	if ( "Button" in node && "text" in node )
		buttons.append( node )
	else
		foreach ( child in node.layoutChildren )
			RTK_CollectButtons( layout, layout[child], buttons )
}

// Keep focus and clipping on the existing grid. Only replace its presentation
// when the visible RTK buttons correspond one-to-one with the loadout.
void function RTK_RenderItemList( var parentPanel, var list, table layout, var node, int count )
{
	array<var> buttons = []
	RTK_CollectButtons( layout, node, buttons )
	if ( buttons.len() != count )
		return

	RTK_PlacePanel( parentPanel, list, node, false )
	var scrollPanel = Hud_GetChild( list, "ScrollPanel" )
	float scale = float( GetScreenSize().height ) / 1080.0
	foreach ( int i, var data in buttons )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + i )
		Hud_SetSize( button, int( data.layoutWidth * scale ), int( data.layoutHeight * scale ) )
		RuiSetString( Hud_GetRui( button ), "buttonText", expect string( data.text ) )
	}
}
