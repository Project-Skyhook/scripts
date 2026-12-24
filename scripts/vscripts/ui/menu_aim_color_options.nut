global function InitAimColorOptionsMenu

struct
{
	var menu
	bool updatingControls = false

	var currentRGB
	var currentSwatch
	var previousSwatch
	var defaultSwatch

	array<var> sliders
	array<var> reticlePreview
	array<var> paletteButtons
	array<var> paletteSwatches

	array<vector> paletteColors = [
		<235, 243, 0>,
		<7, 55, 255>,
		<255, 0, 194>,
		<0, 237, 187>
	]

	string previousColor = ""
} file


void function InitAimColorOptionsMenu( var newMenuArg )
{
	file.menu = GetMenu( "AimColorOptionsMenu" )

	AddMenuEventHandler( file.menu, eUIEvent.MENU_OPEN, OnAimColorOptionsMenu_Open )
	AddMenuEventHandler( file.menu, eUIEvent.MENU_CLOSE, OnAimColorOptionsMenu_Close )
	AddMenuEventHandler( file.menu, eUIEvent.MENU_NAVIGATE_BACK, OnAimColorOptionsMenu_NavigateBack )

	file.currentRGB = Hud_GetChild( file.menu, "CurrentRGB" )
	file.currentSwatch = Hud_GetChild( file.menu, "CurrentSwatch" )
	file.previousSwatch = Hud_GetChild( file.menu, "PreviousSwatch" )
	file.defaultSwatch = Hud_GetChild( file.menu, "PaletteDefaultSwatch" )

	file.sliders = [
		Hud_GetChild( file.menu, "ReticleRedSlider" ),
		Hud_GetChild( file.menu, "ReticleGreenSlider" ),
		Hud_GetChild( file.menu, "ReticleBlueSlider" )
	]

	file.reticlePreview = [
		Hud_GetChild( file.menu, "ReticleLeftTop" ),
		Hud_GetChild( file.menu, "ReticleLeftBottom" ),
		Hud_GetChild( file.menu, "ReticleLeftStem" ),
		Hud_GetChild( file.menu, "ReticleCenterTop" ),
		Hud_GetChild( file.menu, "ReticleCenterBottom" ),
		Hud_GetChild( file.menu, "ReticleCenterStem" ),
		Hud_GetChild( file.menu, "ReticleRightTop" ),
		Hud_GetChild( file.menu, "ReticleRightBottom" ),
		Hud_GetChild( file.menu, "ReticleRightStem" )
	]

	for ( int index = 0; index < file.paletteColors.len(); index++ )
	{
		var button = Hud_GetChild( file.menu, format( "PaletteButton%i", index ) )
		file.paletteButtons.append( button )
		file.paletteSwatches.append( Hud_GetChild( file.menu, format( "PaletteSwatch%i", index ) ) )
		AddButtonEventHandler( button, UIE_CLICK, OnPaletteButtonClicked )
		SetElementColor( file.paletteSwatches[index], file.paletteColors[index] )
	}

	SetButtonRuiText( Hud_GetChild( file.menu, "DefaultButton" ), "USE GAME DEFAULT" )
	SetButtonRuiText( Hud_GetChild( file.menu, "PreviousButton" ), "RESTORE PREVIOUS" )
	SetButtonRuiText( file.paletteButtons[0], "YELLOW" )
	SetButtonRuiText( file.paletteButtons[1], "BLUE" )
	SetButtonRuiText( file.paletteButtons[2], "PINK" )
	SetButtonRuiText( file.paletteButtons[3], "TEAL" )

	AddButtonEventHandler( Hud_GetChild( file.menu, "DefaultButton" ), UIE_CLICK, OnDefaultButtonClicked )
	AddButtonEventHandler( Hud_GetChild( file.menu, "PreviousButton" ), UIE_CLICK, OnPreviousButtonClicked )

	foreach ( slider in file.sliders )
		Hud_AddEventHandler( slider, UIE_CHANGE, OnColorSliderChanged )

	SetButtonRuiText( Hud_GetChild( file.sliders[0], "BtnDropButton" ), "RED" )
	SetButtonRuiText( Hud_GetChild( file.sliders[1], "BtnDropButton" ), "GREEN" )
	SetButtonRuiText( Hud_GetChild( file.sliders[2], "BtnDropButton" ), "BLUE" )

	AddMenuFooterOption( file.menu, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
}


void function OnAimColorOptionsMenu_Open()
{
	file.previousColor = strip( GetConVarString( "reticle_color" ) )

	vector color = GetCurrentColor()
	SetComponentConVars( color )
	UpdateEditorControls( color )
}


void function OnAimColorOptionsMenu_Close()
{
	SavePlayerSettings()
}


void function OnAimColorOptionsMenu_NavigateBack()
{
	CloseActiveMenu()
}


vector function GetDefaultColor()
{
	return <255, 45, 13>
}


vector function ParseSavedColor( string savedColor, vector fallback )
{
	array<string> channels = split( strip( savedColor ), " " )
	if ( channels.len() != 3 )
		return fallback

	return <
		ClampInt( channels[0].tointeger(), 0, 255 ),
		ClampInt( channels[1].tointeger(), 0, 255 ),
		ClampInt( channels[2].tointeger(), 0, 255 )
	>
}


vector function GetCurrentColor()
{
	string savedColor = strip( GetConVarString( "reticle_color" ) )
	if ( savedColor == "" )
		return GetDefaultColor()

	return ParseSavedColor( savedColor, GetDefaultColor() )
}


void function SetComponentConVars( vector color )
{
	SetConVarInt( "reticle_color_r", ClampInt( int( color.x ), 0, 255 ) )
	SetConVarInt( "reticle_color_g", ClampInt( int( color.y ), 0, 255 ) )
	SetConVarInt( "reticle_color_b", ClampInt( int( color.z ), 0, 255 ) )
}


vector function GetComponentColor()
{
	return <
		ClampInt( GetConVarInt( "reticle_color_r" ), 0, 255 ),
		ClampInt( GetConVarInt( "reticle_color_g" ), 0, 255 ),
		ClampInt( GetConVarInt( "reticle_color_b" ), 0, 255 )
	>
}


void function WriteColor( vector color )
{
	color = <
		ClampInt( int( color.x ), 0, 255 ),
		ClampInt( int( color.y ), 0, 255 ),
		ClampInt( int( color.z ), 0, 255 )
	>

	SetComponentConVars( color )
	SetConVarInt( "reticle_color_mode", 1 )
	SetConVarString( "reticle_color", format( "%i %i %i", int( color.x ), int( color.y ), int( color.z ) ) )
	UpdateEditorControls( color )
}


void function UpdateEditorControls( vector color )
{
	file.updatingControls = true

	foreach ( element in file.reticlePreview )
		SetElementColor( element, color )

	SetElementColor( file.currentSwatch, color )
	SetElementColor( file.previousSwatch, ParseSavedColor( file.previousColor, GetDefaultColor() ) )
	SetElementColor( file.defaultSwatch, GetDefaultColor() )

	bool usesDefault = strip( GetConVarString( "reticle_color" ) ) == ""
	Hud_SetText( file.currentRGB, usesDefault
		? format( "CURRENT  GAME DEFAULT  (%i  %i  %i)", int( color.x ), int( color.y ), int( color.z ) )
		: format( "CURRENT  %i  %i  %i", int( color.x ), int( color.y ), int( color.z ) ) )

	file.updatingControls = false
}


void function SetElementColor( var element, vector color )
{
	Hud_SetColor( element,
		ClampInt( int( color.x ), 0, 255 ),
		ClampInt( int( color.y ), 0, 255 ),
		ClampInt( int( color.z ), 0, 255 ),
		255 )
}


void function OnColorSliderChanged( var slider )
{
	if ( file.updatingControls )
		return

	WriteColor( GetComponentColor() )
}


void function OnPaletteButtonClicked( var button )
{
	for ( int index = 0; index < file.paletteButtons.len(); index++ )
	{
		if ( file.paletteButtons[index] != button )
			continue

		WriteColor( file.paletteColors[index] )
		return
	}
}


void function OnDefaultButtonClicked( var button )
{
	SetConVarString( "reticle_color", "" )
	SetConVarInt( "reticle_color_mode", 0 )
	vector defaultColor = GetDefaultColor()
	SetComponentConVars( defaultColor )
	UpdateEditorControls( defaultColor )
}


void function OnPreviousButtonClicked( var button )
{
	SetConVarString( "reticle_color", file.previousColor )
	SetConVarInt( "reticle_color_mode", file.previousColor == "" ? 0 : 1 )
	vector previousColor = ParseSavedColor( file.previousColor, GetDefaultColor() )
	SetComponentConVars( previousColor )
	UpdateEditorControls( previousColor )
}
