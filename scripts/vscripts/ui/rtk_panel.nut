untyped

global function RTK_PlacePanel
global function RTK_BindImage
global function RTK_GetText
global function RTK_RenderItemList

// The host controls keep VGUI focus, input and clipping. RTK bounds are relative
// to a full screen canvas, whereas a lobby tab starts below the tab strip.
void function RTK_PlacePanel( var parent, var control, var node, bool resize = true, var group = null )
{
	float scale = float( GetScreenSize().height ) / 1080.0
	float offsetX = (Hud_GetWidth( parent ) - 1920.0 * scale) * 0.5
	float x = node.layoutX
	float y = node.layoutY
	// A single visible action occupies the bottom slot of a fitted stack.
	if ( group != null && "VerticalContainer.alignment" in group && group["VerticalContainer.alignment"] == "BOTTOM_RIGHT" )
	{
		x = group.layoutX - node.layoutWidth
		y = group.layoutY - node.layoutHeight
	}
	Hud_SetPos( control, int( offsetX + x * scale ), int( y * scale - Hud_GetAbsY( parent ) ) )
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

string function RTK_GetText( var node, table model )
{
	string text = RTK_Property( node, "Label.text", model, "" )
	if ( "Label.allCaps" in node && node["Label.allCaps"] == "true" )
		text = text.toupper()
	return text
}

bool function RTK_BindImage( var control, var node, table model )
{
	string path = RTK_Property( node, "Image.assetPath", model, "" )
	bool visible = RTK_Property( node, "visible", model, true ).tostring() == "true"
	if ( !visible || path.len() <= 14 || path.slice( 0, 9 ) != "ui_image/" || path.slice( path.len() - 5 ) != ".rpak" )
	{
		Hud_Hide( control )
		return false
	}

	var rui = Hud_GetRui( control )
	RuiSetImage( rui, "assetPath", GetAssetFromString( path.slice( 9, path.len() - 5 ) ) )
	RuiSetColorAlpha( rui, "imageColor", <1, 1, 1>, float( RTK_Property( node, "Image.alpha", model, 1.0 ) ) )
	Hud_Show( control )
	return true
}

// A flat loadout is one category. Resolve the nested row template once per
// list, then reuse the native cosmetic buttons for highlight and equip state.
void function RTK_RenderItemList( var parent, var list, var node, table model )
{
	if ( !("ListBinder.prefab" in node) || !("ListBinder.bindingPath" in node) || !(node["ListBinder.bindingPath"] in model) )
		return

	RTK_PlacePanel( parent, list, node, false )
	table shell = RTK_Layout( node["ListBinder.prefab"], int( node.layoutWidth ), 1080 )
	if ( !("Category" in shell) || !("Content" in shell) || !("ListBinder.prefab" in shell.Content) )
		return

	table row = RTK_Layout( shell.Content["ListBinder.prefab"], int( shell.Category.layoutWidth ), int( shell.Category.layoutHeight ) )
	if ( !("" in row) || !("bind.text" in row[""]) )
		return

	var entries = model[node["ListBinder.bindingPath"]]
	var scrollPanel = Hud_GetChild( list, "ScrollPanel" )
	float scale = float( GetScreenSize().height ) / 1080.0
	foreach ( int i, var data in entries )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + i )
		Hud_SetSize( button, int( row[""].layoutWidth * scale ), int( row[""].layoutHeight * scale ) )
		RuiSetString( Hud_GetRui( button ), "buttonText", RTK_Property( row[""], "text", data, "" ) )
	}
}
