global function InitCreditsPanel

struct LobbyCredit
{
	string name
	string role
	string links
	string githubURL = ""
	string xURL = ""
	string description
}

struct
{
	var panel
	table<var, LobbyCredit> credits
	var selected
} file

void function InitCreditsPanel( var panel )
{
	file.panel = panel
	file.credits.clear()
	file.selected = null
	SetPanelTabTitle( panel, "CREDITS" )
	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, CreditsPanel_OnShow )
	AddPanelFooterOption( panel, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
	AddPanelFooterOption( panel, LEFT, BUTTON_A, false, "#A_BUTTON_SELECT", "" )
	AddPanelFooterOption( panel, LEFT, BUTTON_Y, true, "%[Y_BUTTON]% Open GitHub", "Open GitHub", OpenCreditGitHub, HasCreditLinks )
	AddPanelFooterOption( panel, LEFT, BUTTON_X, true, "%[X_BUTTON]% Open X", "Open X", OpenCreditX, HasCreditLinks )
}

string function ProfileLinks( string key )
{
	return Localize( "#" + key + "_github" ) + "    /    " + Localize( "#" + key + "_twitter" )
}

LobbyCredit function Credit( string name, string role = "", string links = "", string description = "" )
{
	LobbyCredit entry
	entry.name = name
	entry.role = role
	entry.links = links
	entry.description = description
	return entry
}

LobbyCredit function LinkedCredit( string name, string role, string githubURL, string xURL )
{
	string links = githubURL + "    /    " + xURL
	LobbyCredit entry = Credit( name, role, StringReplace( StringReplace( links, "https://", "" ), "http://", "" ) )
	entry.githubURL = githubURL
	entry.xURL = xURL
	return entry
}

bool function HasCreditLinks()
{
	return file.selected != null && file.credits[file.selected].githubURL != "" && file.credits[file.selected].xURL != ""
}

void function OpenCreditGitHub( var button )
{
	if ( HasCreditLinks() )
		LaunchExternalWebBrowser( file.credits[file.selected].githubURL, WEBBROWSER_FLAG_NONE )
}

void function OpenCreditX( var button )
{
	if ( HasCreditLinks() )
		LaunchExternalWebBrowser( file.credits[file.selected].xURL, WEBBROWSER_FLAG_NONE )
}

void function CreditsPanel_OnShow( var panel )
{
	UI_SetPresentationType( ePresentationType.NO_MODELS )

	if ( file.selected == null )
	{
		array<LobbyCredit> skyHook = [
			LinkedCredit( "Zee_x64", Localize( "#description_short_AyeZeeBB" ), "https://github.com/zeex64", "https://x.com/AyeZeeBB" ),
			LinkedCredit( "Glitch", Localize( "#description_short_ReGlitched" ), "http://github.com/reglitched", "https://x.com/ReGlitchedd" ),
			LinkedCredit( "WateryContinent", Localize( "#description_short_WateryContinent" ), "https://github.com/waterycontinent", "https://x.com/WateryContinent" )
		]
		array<LobbyCredit> reloaded = [
			Credit( "Kawe Mazidjatari", Localize( "#description_short_Mauler125" ),
				ProfileLinks( "Mauler125" ),
				Localize( "#description_Amos" ) ),
			Credit( "LorryLeKral", Localize( "#description_short_kralrindo" ),
				ProfileLinks( "kralrindo" ),
				Localize( "#description_kralrindo" ) + Localize( "#description2_kralrindo" ) ),
			Credit( "HumanSAS", Localize( "#description_short_Humansas" ),
				ProfileLinks( "Humansas" ),
				Localize( "#description_Humansas" ) ),
			Credit( "MackTheBoatMan", Localize( "#description_short_MackTheBoatMan" ),
				Localize( "#MackTheBoatMan_twitter" ),
				Localize( "#description_MackTheBoatMan" ) ),
			Credit( "IcePixel" ),
			Credit( "Rexx" ),
			Credit( "Sal" ),
			Credit( "Mostly Fireproof", "", Localize( "#mostlyfireproof_github" ) ),
			Credit( "Julefox", Localize( "#description_short_Julefox" ),
				ProfileLinks( "Julefox" ),
				Localize( "#description_Julefox" ) ),
			Credit( "Someoneatemylastsliceofpizza", "", "github.com/someoneatemylastsliceofpizza" ),
			Credit( "Mkos", Localize( "#description_short_Mkos" ),
				ProfileLinks( "Mkos" ),
				Localize( "#description_Mkos" ) ),
			Credit( "Robotic" ),
			Credit( "Neeflow", "", Localize( "#Neewflow_twitter" ) )
		]

		array<var> top = BindCreditsList( Hud_GetChild( panel, "SkyHookList" ), skyHook )
		array<var> bottom = BindCreditsList( Hud_GetChild( panel, "ReloadedList" ), reloaded )
		Hud_SetNavDown( top.top(), bottom[0] )
		Hud_SetNavUp( bottom[0], top.top() )
		file.selected = top[0]
		Hud_SetSelected( file.selected, true )
		UpdateFooterOptions()
	}

	ShowCredit( file.selected )
}

array<var> function BindCreditsList( var list, array<LobbyCredit> entries )
{
	Hud_InitGridButtons( list, entries.len() )
	var scrollPanel = Hud_GetChild( list, "ScrollPanel" )
	array<var> buttons
	foreach ( int index, LobbyCredit entry in entries )
	{
		var button = Hud_GetChild( scrollPanel, "GridButton" + index )
		buttons.append( button )
		file.credits[button] <- entry
		RuiSetString( Hud_GetRui( button ), "buttonText", entry.name )
		Hud_SetEnabled( button, true )
		if ( entry.description != "" )
			Hud_SetNavRight( button, Hud_GetChild( file.panel, "ProfileDescription" ) )
		Hud_AddEventHandler( button, UIE_GET_FOCUS, SelectCredit )
		Hud_AddEventHandler( button, UIE_CLICK, SelectCredit )
	}
	return buttons
}

void function ShowCredit( var button )
{
	LobbyCredit entry = file.credits[button]
	Hud_SetText( Hud_GetChild( file.panel, "ProfileName" ), entry.name )
	Hud_SetText( Hud_GetChild( file.panel, "ProfileRole" ), entry.role )
	Hud_SetText( Hud_GetChild( file.panel, "ProfileLinks" ), entry.links )

	var bio = Hud_GetChild( file.panel, "ProfileDescription" )
	if ( entry.description != "" )
	{
		Hud_SetText( bio, entry.description )
		Hud_SetNavLeft( bio, button )
	}
	Hud_SetVisible( bio, entry.description != "" )
	Hud_SetVisible( Hud_GetChild( file.panel, "Emblem" ), entry.description == "" )
}

void function SelectCredit( var button )
{
	if ( button == file.selected )
		return

	bool hadLinks = HasCreditLinks()
	if ( file.selected != null )
		Hud_SetSelected( file.selected, false )
	file.selected = button
	Hud_SetSelected( button, true )
	ShowCredit( button )

	if ( hadLinks != HasCreditLinks() )
		UpdateFooterOptions()
}
