global function LeaveMatch
global function LeaveParty
global function LeaveMatchAndParty

global function IsSendOpenInviteTrue
global function SendOpenInvite

struct
{
	bool sendOpenInvite = false
} file

void function LeaveMatch()
{
	// IMPORTANT: It's very important to always leave the party view if you back out
	// otherwise you risk trashing the party view for remaining players and pointing
	// it back to your private lobby.
#if DURANGO_PROG
	Durango_LeaveParty()
#endif // #if DURANGO_PROG

	CancelMatchmaking()
	SkyhookMigration_NotifyUserLeaveMatch()
	ClientCommand( "LeaveMatch" )

	//load new lobbyvm
	//ty amos for the idea of loading it on leave match
	thread LoadLobbyAfterLeave()
}

void function LoadLobbyAfterLeave()
{
	// Set the main menus blackscreen visibility to true
	SetMainMenuBlackScreenVisible( true )

	// Reset lobby state before disconnecting so we ALWAYS wait for full server shutdown
	g_isAtMainMenu = false
	QuickMatch_Cancel()
	SetConVarBool( "party_readyToSearch", false )

	// Give remote servers ~150ms (3 server ticks) to process ClientCommand("LeaveMatch") before disconnecting/teardown
	wait 0.15

	// Just in case the player leaving is the host of the game, shut down the active match cleanly
	DestroyServer()

	// Wait until fully disconnected and returned to main menu (ensures server snapshot worker threads are stopped)
	while ( !g_isAtMainMenu || IsConnected() )
	{
		WaitFrame()
	}

	// Give the host state machine a couple frames to finish tearing down server memory
	WaitFrame()
	WaitFrame()

	// Create local offline lobby server
	CreateServer( "Lobby VM", "", "mp_lobby", "menufall", eServerVisibility.OFFLINE )

	// Refresh Server Browser
	ServerBrowser_RefreshServerListing()

	// No longer at main menu
	g_isAtMainMenu = false
}

void function LeaveParty()
{
	QuickMatch_Cancel()
	SetConVarBool( "party_readyToSearch", false )
	SteamParty_Leave()
	Signal( uiGlobal.signalDummy, "LeaveParty" )
}

void function LeaveMatchAndParty()
{
	LeaveParty()
	LeaveMatchWithDialog()
}

void function SendOpenInvite( bool state )
{
	file.sendOpenInvite = state
}

bool function IsSendOpenInviteTrue()
{
	return file.sendOpenInvite
}
