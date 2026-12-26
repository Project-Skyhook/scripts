global function InitErrorDialog
global function OpenErrorDialogThread

struct
{
	var menu
	var contentRui
	asset contextImage
	string headerText
	string messageText
} file

void function InitErrorDialog( var newMenuArg )
{
	var menu = GetMenu( "ErrorDialog" )
	file.menu = menu

	SetDialog( menu, true )
	SetGamepadCursorEnabled( menu, false )

	file.contentRui = Hud_GetRui( Hud_GetChild( file.menu, "ContentRui" ) )

	AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, ErrorDialog_OnOpen )
	AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, ErrorDialog_OnClose )
	AddMenuEventHandler( menu, eUIEvent.MENU_NAVIGATE_BACK, ErrorDialog_OnNavigateBack )

	AddMenuFooterOption( menu, LEFT, BUTTON_A, true, "#A_BUTTON_CONTINUE", "#CONTINUE", Continue )
}

void function Continue( var button )
{
	if ( GetActiveMenu() == file.menu )
		CloseActiveMenu()
}

void function ErrorDialog_OnOpen()
{
	RuiSetAsset( file.contentRui, "contextImage", file.contextImage )
	RuiSetString( file.contentRui, "headerText", file.headerText )
	RuiSetString( file.contentRui, "messageText", file.messageText )
}

void function ErrorDialog_OnClose()
{
}

void function ErrorDialog_OnNavigateBack()
{
	CloseActiveMenu()
}

void function OpenErrorDialogThread( string errorMessage )
{
	string pendingMissingMap = GetConVarString( "cl_pending_missing_map" )
	if ( pendingMissingMap != "" )
	{
		SetConVarString( "cl_pending_missing_map", "" )

		string mapDisplay = GetUIMapName( pendingMissingMap )
		file.contextImage = $"ui/menu/common/dialog_notice"
		file.headerText = "MISSING MAP"
		file.messageText = "The server switched to " + mapDisplay + " (" + pendingMissingMap + "), which is not installed.\n\nEnable it in the Skyhook Launcher under Settings > Game Files > Optional Maps to play this map."

		// Wait for disconnect / menu settle first
		float waitStart = Time()
		while ( GetActiveMenu() != GetMenu( "R5RMainMenu" ) && GetActiveMenu() != GetMenu( "LobbyMenu" ) && ( Time() - waitStart ) < 8.0 )
			WaitFrame()

		// If Host_Error returned us to the main menu, gracefully boot straight back into mp_lobby
		if ( GetActiveMenu() != GetMenu( "LobbyMenu" ) )
		{
			while ( IsConnected() && ( Time() - waitStart ) < 10.0 )
				WaitFrame()

			WaitFrame()
			WaitFrame()

			SetMainMenuBlackScreenVisible( true )
			g_isAtMainMenu = false
			CreateServer( "Lobby VM", "", "mp_lobby", "menufall", eServerVisibility.OFFLINE )
			ServerBrowser_RefreshServerListing()
			g_isAtMainMenu = false

			float lobbyWaitStart = Time()
			while ( GetActiveMenu() != GetMenu( "LobbyMenu" ) && ( Time() - lobbyWaitStart ) < 12.0 )
				WaitFrame()
		}

		wait 0.15
		if ( GetActiveMenu() != file.menu )
			AdvanceMenu( file.menu )
		return
	}

	bool isIdleDisconnect = errorMessage.find( Localize( "#DISCONNECT_IDLE" ) ) == 0

	file.contextImage = isIdleDisconnect ? $"ui/menu/common/dialog_notice" : $"ui/menu/common/dialog_error"
	file.headerText = ( isIdleDisconnect ? Localize( "#DISCONNECTED_HEADER" ) : Localize( "#ERROR" ) ).toupper()
	file.messageText = errorMessage

	while ( GetActiveMenu() != GetMenu( "R5RMainMenu" ) && GetActiveMenu() != GetMenu( "LobbyMenu" ) )
		WaitSignal( uiGlobal.signalDummy, "OpenErrorDialog", "ActiveMenuChanged" )

	AdvanceMenu( file.menu )
}