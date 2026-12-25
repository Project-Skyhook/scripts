global function InitR5RHomePanel
global function SetUIVersion

struct
{
	var menu
	var panel
	var homeRui
} file

void function Home_OnBtnGetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}

void function Home_OnBtnLoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

void function Home_OnBrowseClick( var button )
{
	EmitUISound( "menu_accept" )
	R5RLobby_OpenBrowseTab()
}

void function Home_OnCreateClick( var button )
{
	EmitUISound( "menu_accept" )
	R5RLobby_OpenCreateTab()
}

void function Home_OnSettingsClick( var button )
{
	EmitUISound( "menu_accept" )
	AdvanceMenu( GetMenu( "MiscMenu" ) )
}

void function InitR5RHomePanel( var panel )
{
	file.panel = panel
	file.menu = GetParentMenu( file.panel )
	file.homeRui = Hud_GetRui( Hud_GetChild( file.panel, "HomeBackground" ) )

	// Custom Skyhook Season 3 World's Edge hero banner packed into ui_skyhook.rpak
	RuiSetImage( file.homeRui, "bannerImage", $"rui/menu/skyhook_home/banner" )

	var btnBrowse   = Hud_GetChild( file.panel, "BtnHomeBrowse" )
	var btnCreate   = Hud_GetChild( file.panel, "BtnHomeCreate" )
	var btnSettings = Hud_GetChild( file.panel, "BtnHomeSettings" )

	Hud_AddEventHandler( btnBrowse, UIE_CLICK, Home_OnBrowseClick )
	Hud_AddEventHandler( btnCreate, UIE_CLICK, Home_OnCreateClick )
	Hud_AddEventHandler( btnSettings, UIE_CLICK, Home_OnSettingsClick )

	foreach ( btn in [ btnBrowse, btnCreate, btnSettings ] )
	{
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, Home_OnBtnGetFocus )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, Home_OnBtnLoseFocus )
	}
}

void function SetUIVersion()
{
	string playerName = GetPlayerName()
	string buildVer = Localize( "#BETA_BUILD_WATERMARK" )
	if ( buildVer == "" || buildVer == "#BETA_BUILD_WATERMARK" )
		buildVer = "SKYHOOK"

	RuiSetString( file.homeRui, "playerName", playerName )
	RuiSetString( file.homeRui, "versionText", buildVer )

	RuiSetString( Hud_GetRui( Hud_GetChild( file.panel, "SelfButton" ) ), "playerName", playerName )
	RuiSetString( Hud_GetRui( Hud_GetChild( file.panel, "SelfButton" ) ), "accountLevel", GetAccountDisplayLevel( 100 ) )
	RuiSetImage( Hud_GetRui( Hud_GetChild( file.panel, "SelfButton" ) ), "accountBadge", $"rui/hud/custom_badges/r5r_badge" )
	RuiSetFloat( Hud_GetRui( Hud_GetChild( file.panel, "SelfButton" ) ), "accountXPFrac", 1.0 )
}
