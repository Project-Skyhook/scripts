global function InitPlayPanel

global function IsPlayPanelCurrentlyTopLevel
global function PlayPanelUpdate
global function ClientToUI_PartyMemberJoinedOrLeft
global function GetModeSelectButton
global function GetLobbyChatBox

global function Lobby_GetPlaylists
global function Lobby_GetSelectedPlaylist
global function Lobby_IsPlaylistAvailable
global function Lobby_SetSelectedPlaylist
global function Lobby_OnGamemodeSelectV2Close
global function Lobby_UpdateLoadscreenFromPlaylist

global function Lobby_GetPlaylistState
global function Lobby_GetPlaylistStateString

global function Lobby_UpdatePlayPanelPlaylists

global function CanInvite

global function UpdateMiniPromoPinning
global function UpdateLootBoxButton
global function PartyHasEliteAccess
global function ForceElitePlaylist
global function ForceNonElitePlaylist

global function ShouldShowMatchmakingDelayDialog
global function ShowMatchmakingDelayDialog
global function ShouldShowLastGameRankedAbandonForgivenessDialog
global function ShowLastGameRankedAbandonForgivenessDialog
global function PulseModeButton
global function UICodeCallback_OnSteamPartyUpdated
global function UICodeCallback_OnStatsProfileUpdated

#if DEVELOPER
global function DEV_PrintPartyInfo
global function DEV_PrintUserInfo
global function Lobby_MovePopupMessage
global function Lobby_ShowBattlePassPopup
#endif

const string SOUND_BP_POPUP             = "UI_Menu_BattlePass_PopUp"

const string SOUND_START_MATCHMAKING_1P = "UI_Menu_ReadyUp_1P"
const string SOUND_STOP_MATCHMAKING_1P  = "UI_Menu_ReadyUp_Cancel_1P"
const string SOUND_START_MATCHMAKING_3P = "UI_Menu_ReadyUp_3P"
const string SOUND_STOP_MATCHMAKING_3P  = "UI_Menu_ReadyUp_Cancel_3P"

const float INVITE_LAST_TIMEOUT          = 15.0
const float INVITE_LAST_PANEL_EXPIRATION = 1 * MINUTES_PER_HOUR * SECONDS_PER_MINUTE
global enum ePlaylistState
{
	AVAILABLE,
	NO_PLAYLIST,
	TRAINING_REQUIRED,
	COMPLETED_TRAINING_REQUIRED,
	PARTY_SIZE_OVER,
	LOCKED,
	ELITE_ACCESS_REQUIRED,
	RANKED_LEVEL_REQUIRED,
	RANKED_MATCH_ABANDON_DELAY,
	_COUNT
}


const table< int, string > playlistStateMap = {
	[ ePlaylistState.NO_PLAYLIST ]                 = "#PLAYLIST_STATE_NO_PLAYLIST",
	[ ePlaylistState.TRAINING_REQUIRED ]           = "#PLAYLIST_STATE_TRAINING_REQUIRED",
	[ ePlaylistState.COMPLETED_TRAINING_REQUIRED ] = "#PLAYLIST_STATE_COMLETED_TRAINING_REQUIRED",
	[ ePlaylistState.AVAILABLE ]                   = "#PLAYLIST_STATE_AVAILABLE",
	[ ePlaylistState.PARTY_SIZE_OVER ]             = "#PLAYLIST_STATE_PARTY_SIZE_OVER",
	[ ePlaylistState.LOCKED ]                      = "#PLAYLIST_STATE_LOCKED",
	[ ePlaylistState.ELITE_ACCESS_REQUIRED ]       = "#PLAYLIST_STATE_ELITE_REQUIRED",
	[ ePlaylistState.RANKED_LEVEL_REQUIRED ]       = "#PLAYLIST_STATE_RANKED_LEVEL_REQUIRED",
	[ ePlaylistState.RANKED_MATCH_ABANDON_DELAY ]  = "#RANKED_ABANDON_PENALTY_PLAYLIST_STATE"
}

const string PLAYLIST_TRAINING = "survival_training"

struct
{
	var panel
	var chatBox
	var chatroomMenu
	var chatroomMenu_chatroomWidget

	var fillButton
	var modeButton
	var gamemodeSelectV2Button
	var readyButton
	var trainingButton
	var inviteFriendsButton0
	var inviteFriendsButton1
	var inviteLastPlayedHeader
	var inviteLastPlayedUnitFrame0
	var inviteLastPlayedUnitFrame1
	var friendButton0
	var friendButton1
	var selfButton
	var allChallengesButton

	var hdTextureProgress

	int lastExpireTime

	string lastVisiblePlaylistValue

	array<string> playlists
	string        selectedPlaylist

	bool personInLeftSpot = false
	bool personInRightSlot = false

	Friend& friendInLeftSpot
	Friend& friendInRightSpot

	string lastPlayedPlayerPlatformUid0 = ""
	string lastPlayedPlayerHardware0 = ""
	string lastPlayedPlayerPlatformUid1 = ""
	string lastPlayedPlayerHardware1 = ""
	int    lastPlayedPlayerPersistenceIndex0 = -1
	int    lastPlayedPlayerPersistenceIndex1 = -1
	float  lastPlayedPlayerInviteSentTimestamp0 = -1
	float  lastPlayedPlayerInviteSentTimestamp1 = -1


	bool leftWasReady = false
	bool rightWasReady = false

	bool fullInstallNotification = false

	bool wasReady = false
	bool wasQuickMatchActive = false

	bool  haveShownSelfMatchmakingDelay = false
	bool  haveShownPartyMemberMatchmakingDelay = false
	bool  haveShownLastGameRankedAbandonForgivenessDialog = false
	int   lobbyRankTier = -1
	bool  rankedInitialized = false
	float currentMaxMatchmakingDelayEndTime = -1

	string lastPlaylistDisplayed
} file

void function InitPlayPanel( var panel )
{
	file.panel = panel
	SetPanelTabTitle( panel, "#PLAY" )
	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, PlayPanel_OnShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, PlayPanel_OnHide )
	AddPanelEventHandler( panel, eUIEvent.PANEL_NAVBACK, PlayPanel_OnNavBack )

	SetPanelInputHandler( panel, BUTTON_Y, ReadyShortcut_OnActivate )

	file.fillButton = Hud_GetChild( panel, "FillButton" )
	Hud_AddEventHandler( file.fillButton, UIE_CLICK, FillButton_OnActivate )

	file.modeButton = Hud_GetChild( panel, "ModeButton" )
	Hud_AddEventHandler( file.modeButton, UIE_CLICK, ModeButton_OnActivate )

	file.gamemodeSelectV2Button = Hud_GetChild( panel, "GamemodeSelectV2Button" )
	Hud_AddEventHandler( file.gamemodeSelectV2Button, UIE_CLICK, GameModeSelectV2Button_OnActivate )
	Hud_AddEventHandler( file.gamemodeSelectV2Button, UIE_GET_FOCUS, GameModeSelectV2Button_OnGetFocus )
	Hud_AddEventHandler( file.gamemodeSelectV2Button, UIE_LOSE_FOCUS, GameModeSelectV2Button_OnLoseFocus )
	Hud_SetVisible( file.gamemodeSelectV2Button, false )

	file.readyButton = Hud_GetChild( panel, "ReadyButton" )
	Hud_AddEventHandler( file.readyButton, UIE_CLICK, ReadyButton_OnActivate )

	file.inviteFriendsButton0 = Hud_GetChild( panel, "InviteFriendsButton0" )
	Hud_AddEventHandler( file.inviteFriendsButton0, UIE_CLICK, InviteFriendsButton_OnActivate )

	file.inviteFriendsButton1 = Hud_GetChild( panel, "InviteFriendsButton1" )
	Hud_AddEventHandler( file.inviteFriendsButton1, UIE_CLICK, InviteFriendsButton_OnActivate )

	file.inviteLastPlayedHeader = Hud_GetChild( panel, "InviteLastSquadHeader" )
	Hud_Hide( file.inviteLastPlayedHeader )

	file.inviteLastPlayedUnitFrame0 = Hud_GetChild( panel, "InviteLastPlayedUnitframe0" )
	Hud_AddEventHandler( file.inviteLastPlayedUnitFrame0, UIE_CLICK, InviteLastPlayedButton_OnActivate )
	Hud_AddEventHandler( file.inviteLastPlayedUnitFrame0, UIE_CLICKRIGHT, InviteLastPlayedButton_OnRightClick )
	Hud_Hide( file.inviteLastPlayedUnitFrame0 )

	file.inviteLastPlayedUnitFrame1 = Hud_GetChild( panel, "InviteLastPlayedUnitframe1" )
	Hud_AddEventHandler( file.inviteLastPlayedUnitFrame1, UIE_CLICK, InviteLastPlayedButton_OnActivate )
	Hud_AddEventHandler( file.inviteLastPlayedUnitFrame1, UIE_CLICKRIGHT, InviteLastPlayedButton_OnRightClick )
	Hud_Hide( file.inviteLastPlayedUnitFrame1 )

	file.selfButton = Hud_GetChild( panel, "SelfButton" )
	Hud_AddEventHandler( file.selfButton, UIE_CLICK, FriendButton_OnActivate )

	file.friendButton0 = Hud_GetChild( panel, "FriendButton0" )
	Hud_AddEventHandler( file.friendButton0, UIE_CLICK, FriendButton_OnActivate )
	Hud_AddEventHandler( file.friendButton0, UIE_CLICKRIGHT, FriendButton_OnRightClick )

	file.friendButton1 = Hud_GetChild( panel, "FriendButton1" )
	Hud_AddEventHandler( file.friendButton1, UIE_CLICK, FriendButton_OnActivate )
	Hud_AddEventHandler( file.friendButton1, UIE_CLICKRIGHT, FriendButton_OnRightClick )

	file.allChallengesButton = Hud_GetChild( panel, "AllChallengesButton" )
	//Hud_SetVisible( file.allChallengesButton, true )
	//Hud_SetEnabled( file.allChallengesButton, true )
	HudElem_SetRuiArg( file.allChallengesButton, "buttonText", Localize( "#CHALLENGES_LOBBY_BUTTON" ) )
	Hud_AddEventHandler( file.allChallengesButton, UIE_CLICK, AllChallengesButton_OnActivate )

	Hud_AddEventHandler( Hud_GetChild( file.panel, "PopupMessage" ), UIE_CLICK, OnClickBPPopup )

	AddMenuVarChangeHandler( "isMatchmaking", UpdateLobbyButtons )

	file.chatBox = Hud_GetChild( panel, "ChatRoomTextChat" )
	file.hdTextureProgress = Hud_GetChild( panel, "HDTextureProgress" )

	var chatTextEntry = Hud_GetChild( Hud_GetChild( file.chatBox, "ChatInputLine" ), "ChatInputTextEntry" )
	Hud_SetNavUp( chatTextEntry, chatTextEntry )

	InitMiniPromo( Hud_GetChild( panel, "MiniPromo" ) )

	RegisterSignal( "UpdateFriendButtons" )
	RegisterSignal( "BP_PopupThink" )
	RegisterSignal( "Lobby_ShowBattlePassPopup" )

	var eliteBadge = Hud_GetChild( file.panel, "EliteBadge" )
	Hud_AddEventHandler( eliteBadge, UIE_CLICK, OpenEliteIntroMenuNonAnimated )

	var aboutButton = Hud_GetChild( file.panel, "AboutButton" )
	Hud_AddEventHandler( aboutButton, UIE_CLICK, OpenAboutGameModePage )

	var rankedBadge = Hud_GetChild( file.panel, "RankedBadge" )
	Hud_AddEventHandler( rankedBadge, UIE_CLICK, OpenRankedInfoPage )
	Hud_AddEventHandler( rankedBadge, UIE_GET_FOCUS, RankedBadge_OnGetFocus )
	Hud_AddEventHandler( rankedBadge, UIE_LOSE_FOCUS, RankedBadge_OnLoseFocus )
	AddUICallback_OnLevelInit( Ranked_OnLevelInit )
	AddCallback_OnPartyMemberAdded( TryShowMatchmakingDelayDialog )
	AddCallback_OnPartyMemberRemoved( UpdateCurrentMaxMatchmakingDelayEndTime )
}


bool function IsPlayPanelCurrentlyTopLevel()
{
	return GetActiveMenu() == GetMenu( "LobbyMenu" ) && IsPanelActive( file.panel )
}


void function UpdateLastPlayedPlayerInfo()
{
	array<string> curPartyMemberUids
	file.lastPlayedPlayerPlatformUid0 = ""
	file.lastPlayedPlayerHardware0 = ""
	file.lastPlayedPlayerPersistenceIndex0 = -1

	file.lastPlayedPlayerPlatformUid1 = ""
	file.lastPlayedPlayerHardware1 = ""
	file.lastPlayedPlayerPersistenceIndex1 = -1


	if ( !IsPersistenceAvailable() || !InviteLastPlayedPanelShouldBeVisible() )
	{
		return
	}

	int maxTrackedSquadMembers = PersistenceGetArrayCount( "lastGameSquadStats" )
	int steamCount = SteamParty_GetMemberCount()
	for ( int i = 0; i < steamCount; i++ )
	{
		string mUid = SteamParty_GetMemberSteamID( i )
		if ( mUid != "" )
			curPartyMemberUids.append( mUid )
	}

	for ( int i = 0; i < maxTrackedSquadMembers; i++ )
	{
		string lastPlayedPlayerUid      = expect string( GetPersistentVar( "lastGameSquadStats[" + i + "].platformUid" ) )
		string lastPlayedPlayerHardware = string( GetPersistentVarAsInt( "lastGameSquadStats[" + i + "].hardwareID" ) )

		if ( lastPlayedPlayerUid == "" || lastPlayedPlayerHardware == "" )
		{
			continue
		}

		if ( !curPartyMemberUids.contains( lastPlayedPlayerUid ) )
		{
			if ( file.lastPlayedPlayerPlatformUid0 == "" )
			{
				file.lastPlayedPlayerPlatformUid0 = lastPlayedPlayerUid
				file.lastPlayedPlayerHardware0 = lastPlayedPlayerHardware
				file.lastPlayedPlayerPersistenceIndex0 = i
			}
			else if ( file.lastPlayedPlayerPlatformUid1 == "" && lastPlayedPlayerUid != file.lastPlayedPlayerPlatformUid0 )
			{
				file.lastPlayedPlayerPlatformUid1 = lastPlayedPlayerUid
				file.lastPlayedPlayerHardware1 = lastPlayedPlayerHardware
				file.lastPlayedPlayerPersistenceIndex1 = i
			}
		}
	}
}


bool function InviteLastPlayedPanelShouldBeVisible()
{
	//if ( GetUnixTimestamp() - GetPersistentVarAsInt( "lastGameTime" ) > INVITE_LAST_PANEL_EXPIRATION )
	//	return false

	//if ( GetPersistentVarAsInt( "lastGamePlayers" ) == 0 && GetPersistentVarAsInt( "lastGameSquads" ) == 0 )
	//	return false

	return false
}


bool function PlayerIsInMatch( string playerPlatformUid, string playerHardware )
{
	CommunityUserInfo ornull userInfoOrNull = GetUserInfo( playerHardware, playerPlatformUid )
	if ( userInfoOrNull != null )
	{
		CommunityUserInfo userInfo = expect CommunityUserInfo(userInfoOrNull)
		return userInfo.charData[ePlayerStryderCharDataArraySlots.PLAYER_IN_MATCH] == 1
	}
	return false
}


var function GetModeSelectButton()
{
	return file.modeButton
}


var function GetLobbyChatBox()
{
	return file.chatBox
}


void function PlayPanel_OnShow( var panel )
{
	//UI_SetPresentationType( ePresentationType.PLAY )

	if ( IsFullyConnected() )
	{
		AccessibilityHint( eAccessibilityHint.LOBBY_CHAT )
		Lobby_UpdatePlayPanelPlaylists()
	}

	UpdateFillButtonVisibility()
	UpdateLobbyButtons()

	if ( file.chatroomMenu )
	{
		Hud_Hide( file.chatroomMenu )
		Hud_Hide( file.chatroomMenu_chatroomWidget )
	}
	AddCallbackAndCallNow_OnGRXInventoryStateChanged( UpdatePlayPanelGRXDependantElements )
	AddCallbackAndCallNow_OnGRXInventoryStateChanged( UpdateFriendButtons )
	AddCallbackAndCallNow_RemoteMatchInfoUpdated( OnRemoteMatchInfoUpdated )

	ClientCommand( "ViewingMainLobbyPage" )

	MiniPromo_Start()

	UI_SetPresentationType( ePresentationType.PLAY )

	thread TryPopupEliteMessage()

	bool newPlaylistSelect = GamemodeSelectV2_IsEnabled()
	if ( newPlaylistSelect )
	{
		Hud_SetNavUp( file.readyButton, file.gamemodeSelectV2Button )
	}
	else
	{
		Hud_SetNavUp( file.readyButton, file.modeButton )
	}

	thread TryRunDialogFlowThread()
	thread Lobby_ShowBattlePassPopup()
}



void function TryPopupEliteMessage()
{
}


void function UpdateLobbyButtons()
{
	if ( !IsConnected() )
		return

	UpdateFillButton()
	UpdateReadyButton()
	UpdateModeButton()
	UpdateFriendButtons()
	UpdateLastPlayedButtons()
	UpdatePlaylistBadges()
}


void function UpdateHDTextureProgress()
{
	// for some reason we can't do rui tracks in ui script?
	HudElem_SetRuiArg( file.hdTextureProgress, "hdTextureProgress", GetGameFullyInstalledProgress() )
	HudElem_SetRuiArg( file.hdTextureProgress, "hdTextureNeedsReboot", HasNonFullyInstalledAssetsLoaded() )

	if ( ShowDownloadCompleteDialog() )
	{
		ConfirmDialogData data
		data.headerText = "#TEXTURE_STREAM_REBOOT_HEADER"
		data.messageText = "#TEXTURE_STREAM_REBOOT_MESSAGE"
		data.yesText = ["#TEXTURE_STREAM_REBOOT", "#TEXTURE_STREAM_REBOOT_PC"]
		data.noText = ["#B_BUTTON_CANCEL", "#CANCEL"]

		data.resultCallback = void function ( int result ) : ()
		{
			if ( result == eDialogResult.YES )
			{
				// hd textured fully loaded, return to the main menu
				ClientCommand( "disconnect" )
			}

			return
		}

		OpenConfirmDialogFromData( data )
		file.fullInstallNotification = true
	}
}


void function UpdateFillButtonVisibility()
{
	string pl = Lobby_GetSelectedPlaylist()
	bool isPractice = ( pl == "survival_firingrange" || pl == "survival_training" )
	bool showBotFill = !isPractice

	if ( showBotFill )
	{
		bool showRanked = IsRankedPlaylist( pl )
		if ( showRanked )
			Hud_SetPinSibling( file.fillButton, "RankedBadge" )
		else if ( GamemodeSelectV2_IsEnabled() )
			Hud_SetPinSibling( file.fillButton, Hud_GetHudName( file.gamemodeSelectV2Button ) )
		else
			Hud_SetPinSibling( file.fillButton, Hud_GetHudName( file.modeButton ) )

		Hud_SetVisible( file.fillButton, true )
		var lowerBtn = GamemodeSelectV2_IsEnabled() ? file.gamemodeSelectV2Button : file.modeButton
		Hud_SetNavUp( lowerBtn, file.fillButton )
		Hud_SetNavDown( file.fillButton, lowerBtn )
		Hud_SetNavDown( file.inviteFriendsButton0, file.fillButton )
		Hud_SetNavLeft( file.inviteFriendsButton0, file.fillButton )
	}
	else
	{
		Hud_SetVisible( file.fillButton, false )
		Hud_SetNavUp( file.modeButton, file.inviteFriendsButton0 )

		var buttonToLink = file.modeButton
		if ( GamemodeSelectV2_IsEnabled() )
			buttonToLink = file.gamemodeSelectV2Button

		Hud_SetNavDown( file.inviteFriendsButton0, buttonToLink )
		Hud_SetNavLeft( file.inviteFriendsButton0, buttonToLink )
	}
}


void function UpdateLastSquadDpadNav()
{
	var buttonBeneathLastSquadPanel = file.modeButton

	if ( Hud_IsVisible( file.gamemodeSelectV2Button ) )
	{
		buttonBeneathLastSquadPanel = file.gamemodeSelectV2Button
	}

	if ( Hud_IsVisible( file.fillButton ) )
	{
		buttonBeneathLastSquadPanel = file.fillButton
	}

	bool isVisibleButton0 = Hud_IsVisible( file.inviteLastPlayedUnitFrame0 )
	bool isVisibleButton1 = Hud_IsVisible( file.inviteLastPlayedUnitFrame1 )

	if ( isVisibleButton0 )
	{
		Hud_SetNavDown( file.inviteLastPlayedUnitFrame0, buttonBeneathLastSquadPanel )
		Hud_SetNavUp( buttonBeneathLastSquadPanel, file.inviteLastPlayedUnitFrame0 )
		Hud_SetNavLeft( file.inviteFriendsButton0, file.inviteLastPlayedUnitFrame0 )
		Hud_SetNavRight( file.inviteLastPlayedUnitFrame0, file.inviteFriendsButton0 )

		if ( isVisibleButton1 )
		{
			Hud_SetNavDown( file.inviteLastPlayedUnitFrame1, buttonBeneathLastSquadPanel )
			Hud_SetNavUp( buttonBeneathLastSquadPanel, file.inviteLastPlayedUnitFrame1 )

			Hud_SetNavDown( file.inviteLastPlayedUnitFrame0, file.inviteLastPlayedUnitFrame1 )
		}
	}
	else
	{
		Hud_SetNavUp( buttonBeneathLastSquadPanel, file.inviteFriendsButton0 )
		Hud_SetNavDown( file.inviteFriendsButton0, buttonBeneathLastSquadPanel )
		Hud_SetNavLeft( file.inviteFriendsButton0, buttonBeneathLastSquadPanel )
		Hud_SetNavRight( buttonBeneathLastSquadPanel, file.inviteFriendsButton0 )
	}
}


bool function ShowDownloadCompleteDialog()
{
	if ( GetGameFullyInstalledProgress() != 1 )
		return false

	if ( !HasNonFullyInstalledAssetsLoaded() )
		return false

	if ( file.fullInstallNotification )
		return false

	if ( GetActiveMenu() != GetMenu( "LobbyMenu" ) )
		return false

	if ( GetPersistentVar( "showGameSummary" ) && IsPostGameMenuValid( true ) )
		return false

	return true
}


array<string> function Lobby_GetPlaylists()
{
	return file.playlists
}


string function Lobby_GetSelectedPlaylist()
{
	return GetSelectedPlaylist()
}


bool function Lobby_IsPlaylistAvailable( string playlistName )
{
	return Lobby_GetPlaylistState( playlistName ) == ePlaylistState.AVAILABLE
}


string function Skyhook_GetDefaultMapForPlaylist( string playlistName )
{
	return Skyhook_GetRotatedMapForPlaylist( playlistName )
}

void function UICodeCallback_OnSteamPartyUpdated()
{
	if ( file.panel != null )
		UpdateLobbyButtons()
}

void function UICodeCallback_OnStatsProfileUpdated()
{
	if ( IsLobby() && IsFullyConnected() )
		ClientCommand( "Skyhook_RefreshLobbyPersistence" )

	if ( file.panel != null )
		UpdateFriendButtons()
}

void function Lobby_SetSelectedPlaylist( string playlistName )
{
	printt( "Lobby_SetSelectedPlaylist " + playlistName )
	file.selectedPlaylist = playlistName
	UpdateLobbyButtons()
	Lobby_UpdateLoadscreenFromPlaylist()

	if ( playlistName.len() > 0 )
	{
		SetMatchmakingPlaylist( playlistName )
		SteamParty_SetPlaylist( playlistName, Skyhook_GetDefaultMapForPlaylist( playlistName ) )
	}
}


void function Lobby_UpdateLoadscreenFromPlaylist()
{
	if ( GetPlaylistVarBool( Lobby_GetSelectedPlaylist(), "force_level_loadscreen", false ) )
	{
		SetCustomLoadScreen( $"" )
	}
	else
	{
		thread Loadscreen_SetEquppedLoadscreenAsActive()
	}
}


void function PlayPanel_OnHide( var panel )
{
	Signal( uiGlobal.signalDummy, "UpdateFriendButtons" )
	RemoveCallback_OnGRXInventoryStateChanged( UpdatePlayPanelGRXDependantElements )
	RemoveCallback_OnGRXInventoryStateChanged( UpdateFriendButtons )
	RemoveCallback_RemoteMatchInfoUpdated( OnRemoteMatchInfoUpdated )

	MiniPromo_Stop()
}


void function UpdateFriendButton( var rui, PartyMember info, bool inMatch )
{
	Party party = GetParty()

	RuiSetString( rui, "playerName", info.name )
	RuiSetBool( rui, "isLeader", party.originatorUID == info.uid && GetPartySize() > 1 )
	RuiSetBool( rui, "isReady", info.ready )
	RuiSetBool( rui, "inMatch", inMatch )
	if ( inMatch )
	{
		RuiSetString( rui, "footerText", "#PROMPT_IN_MATCH" )
	}
	else
	{
		RuiSetString( rui, "footerText", "" )
	}

	thread KeepMicIconUpdated( info, rui )

	int rankScore      = 0
	int ladderPosition = 99999

	CommunityUserInfo ornull userInfo = GetUserInfo( info.hardware, info.uid )
	if ( userInfo == null )
	{
		RuiSetFloat( rui, "accountXPFrac", 0.0 )
		RuiSetString( rui, "accountLevel", "" )

		int accountLevel = 0
		if ( info.uid == GetPlayerUID() && IsPersistenceAvailable() )
			accountLevel = GetAccountLevelForXP( GetPersistentVarAsInt( "xp" ) )

		RuiSetString( rui, "accountLevel", GetAccountDisplayLevel( accountLevel ) )
		RuiSetImage( rui, "accountBadge", GetAccountDisplayBadge( accountLevel ) )

		if ( info.uid == GetPlayerUID() && IsPersistenceAvailable() )
			rankScore = GetPlayerRankScore( GetUIPlayer() )
	}
	else
	{
		expect CommunityUserInfo( userInfo )
		RuiSetFloat( rui, "accountXPFrac", userInfo.charData[ePlayerStryderCharDataArraySlots.ACCOUNT_PROGRESS_INT] / 100.0 )
		RuiSetString( rui, "accountLevel", GetAccountDisplayLevel( userInfo.charData[ePlayerStryderCharDataArraySlots.ACCOUNT_LEVEL] ) )
		RuiSetImage( rui, "accountBadge", GetAccountDisplayBadge( userInfo.charData[ePlayerStryderCharDataArraySlots.ACCOUNT_LEVEL] ) )

		rankScore = userInfo.rankScore
		ladderPosition = userInfo.rankedLadderPos
	}


	bool isRanked = IsRankedPlaylist( Lobby_GetSelectedPlaylist() )
	RuiSetBool( rui, "showRanked", isRanked )
	PopulateRuiWithRankedBadgeDetails( rui, rankScore, ladderPosition )
	if ( isRanked )
	{
		float frac = 0.0

		RankedDivisionData currentRank     = GetCurrentRankedDivisionFromScore( rankScore )
		RankedDivisionData ornull nextRank = GetNextRankedDivisionFromScore( rankScore )

		if ( nextRank != null )
		{
			expect RankedDivisionData( nextRank )
			if ( nextRank != currentRank )
			{
				frac = GraphCapped( float( rankScore ), currentRank.scoreMin, nextRank.scoreMin, 0.0, 1.0 )
			}
		}

		RuiSetFloat( rui, "accountXPFrac", frac )
	}
}


void function KeepMicIconUpdated( PartyMember info, var rui )
{
	EndSignal( uiGlobal.signalDummy, "UpdateFriendButtons" )

	while ( 1 )
	{
		RuiSetInt( rui, "micStatus", GetChatroomMicStatus( info.uid ) )
		WaitFrame()
	}
}


void function UpdateFriendButtons()
{
	Signal( uiGlobal.signalDummy, "UpdateFriendButtons" )

	// Sync Steam Party members (slots 0 & 1) alongside local player (SelfButton)
	string myUid = GetLocalSteamID()
	if ( myUid == "" )
		myUid = GetPlayerUID()

	int partyCount = SteamParty_GetMemberCount()
	bool hasLeft = false
	bool hasRight = false

	int friendCount = GetFriendCount()
	RuiSetInt( Hud_GetRui( file.inviteFriendsButton0 ), "onlineFriendCount", friendCount )
	RuiSetInt( Hud_GetRui( file.inviteFriendsButton1 ), "onlineFriendCount", friendCount )

	// Local player nameplate (with real Cloudflare D1 Level & XP!)
	{
		var selfRui = Hud_GetRui( file.selfButton )
		RuiSetBool( selfRui, "canViewStats", true )
		RuiSetString( selfRui, "playerName", GetPlayerName() )
		RuiSetBool( selfRui, "isLeader", partyCount > 1 && SteamParty_IsLeader() )
		RuiSetBool( selfRui, "isReady", QuickMatch_IsActive() || GetConVarBool( "party_readyToSearch" ) )
		RuiSetBool( selfRui, "inMatch", false )
		RuiSetString( selfRui, "footerText", "" )

		int myLevel = SkyhookStats_GetLevel()
		int myLevelIdx = maxint( 0, myLevel - 1 )
		int myXP = SkyhookStats_GetXP()
		float xpFrac = float( myXP % 18000 ) / 18000.0
		RuiSetString( selfRui, "accountLevel", GetAccountDisplayLevel( myLevelIdx ) )
		RuiSetImage( selfRui, "accountBadge", GetAccountDisplayBadge( myLevelIdx ) )
		RuiSetFloat( selfRui, "accountXPFrac", xpFrac )
		RuiSetBool( selfRui, "showRanked", false )
	}

	Hud_SetVisible( file.friendButton0, false )
	Hud_SetVisible( file.friendButton1, false )

	// Build map of remote Steam Party members (excluding local player)
	table<string, int> remoteUidToIdx = {}
	array<string> remoteUids = []
	for ( int i = 0; i < partyCount; i++ )
	{
		string mUid = SteamParty_GetMemberSteamID( i )
		if ( mUid == "" || mUid == myUid )
			continue
		if ( !(mUid in remoteUidToIdx) )
		{
			remoteUidToIdx[mUid] <- i
			remoteUids.append( mUid )
		}
	}

	// Preserve left/right pedestal slot alignment when members are already placed
	int leftIdx = -1
	int rightIdx = -1
	string leftUid = ""
	string rightUid = ""

	if ( file.friendInLeftSpot.id != "" && (file.friendInLeftSpot.id in remoteUidToIdx) )
	{
		leftUid = file.friendInLeftSpot.id
		leftIdx = remoteUidToIdx[leftUid]
	}
	if ( file.friendInRightSpot.id != "" && file.friendInRightSpot.id != leftUid && (file.friendInRightSpot.id in remoteUidToIdx) )
	{
		rightUid = file.friendInRightSpot.id
		rightIdx = remoteUidToIdx[rightUid]
	}

	// Assign any newly joined remote party members to the first free slot
	foreach ( string rUid in remoteUids )
	{
		if ( rUid == leftUid || rUid == rightUid )
			continue
		if ( leftIdx == -1 )
		{
			leftUid = rUid
			leftIdx = remoteUidToIdx[rUid]
		}
		else if ( rightIdx == -1 )
		{
			rightUid = rUid
			rightIdx = remoteUidToIdx[rUid]
		}
	}

	// Populate Left Teammate Slot (FriendButton0)
	if ( leftIdx >= 0 )
	{
		string mName = SteamParty_GetMemberName( leftIdx )
		bool mReady = SteamParty_GetMemberReady( leftIdx )
		bool mLeader = SteamParty_GetMemberIsLeader( leftIdx )
		bool mInMatch = SteamParty_GetMemberInMatch( leftIdx )
		int mLevel = SteamParty_GetMemberLevel( leftIdx )
		int mLevelIdx = maxint( 0, mLevel - 1 )
		int mXP = SteamParty_GetMemberXP( leftIdx )

		var rui = Hud_GetRui( file.friendButton0 )
		RuiSetBool( rui, "canViewStats", true )
		RuiSetString( rui, "playerName", mName )
		RuiSetBool( rui, "isLeader", mLeader )
		RuiSetBool( rui, "isReady", mReady )
		RuiSetBool( rui, "inMatch", mInMatch )
		RuiSetString( rui, "footerText", mInMatch ? "#PROMPT_IN_MATCH" : "" )
		RuiSetString( rui, "accountLevel", GetAccountDisplayLevel( mLevelIdx ) )
		RuiSetImage( rui, "accountBadge", GetAccountDisplayBadge( mLevelIdx ) )
		RuiSetFloat( rui, "accountXPFrac", float( mXP % 18000 ) / 18000.0 )
		RuiSetBool( rui, "showRanked", false )
		Hud_SetVisible( file.friendButton0, true )

		hasLeft = true
		file.friendInLeftSpot.id = leftUid
		file.friendInLeftSpot.hardware = "STEAM"
		file.friendInLeftSpot.name = mName
		file.friendInLeftSpot.ingame = mInMatch
		if ( file.leftWasReady != mReady )
			EmitUISound( mReady ? SOUND_START_MATCHMAKING_3P : SOUND_STOP_MATCHMAKING_3P )
		file.leftWasReady = mReady
	}
	else
	{
		file.friendInLeftSpot.id = ""
		file.friendInLeftSpot.hardware = ""
		file.friendInLeftSpot.name = ""
		file.friendInLeftSpot.ingame = false
		file.leftWasReady = false
	}

	// Populate Right Teammate Slot (FriendButton1)
	if ( rightIdx >= 0 )
	{
		string mName = SteamParty_GetMemberName( rightIdx )
		bool mReady = SteamParty_GetMemberReady( rightIdx )
		bool mLeader = SteamParty_GetMemberIsLeader( rightIdx )
		bool mInMatch = SteamParty_GetMemberInMatch( rightIdx )
		int mLevel = SteamParty_GetMemberLevel( rightIdx )
		int mLevelIdx = maxint( 0, mLevel - 1 )
		int mXP = SteamParty_GetMemberXP( rightIdx )

		var rui = Hud_GetRui( file.friendButton1 )
		RuiSetBool( rui, "canViewStats", true )
		RuiSetString( rui, "playerName", mName )
		RuiSetBool( rui, "isLeader", mLeader )
		RuiSetBool( rui, "isReady", mReady )
		RuiSetBool( rui, "inMatch", mInMatch )
		RuiSetString( rui, "footerText", mInMatch ? "#PROMPT_IN_MATCH" : "" )
		RuiSetString( rui, "accountLevel", GetAccountDisplayLevel( mLevelIdx ) )
		RuiSetImage( rui, "accountBadge", GetAccountDisplayBadge( mLevelIdx ) )
		RuiSetFloat( rui, "accountXPFrac", float( mXP % 18000 ) / 18000.0 )
		RuiSetBool( rui, "showRanked", false )
		Hud_SetVisible( file.friendButton1, true )

		hasRight = true
		file.friendInRightSpot.id = rightUid
		file.friendInRightSpot.hardware = "STEAM"
		file.friendInRightSpot.name = mName
		file.friendInRightSpot.ingame = mInMatch
		if ( file.rightWasReady != mReady )
			EmitUISound( mReady ? SOUND_START_MATCHMAKING_3P : SOUND_STOP_MATCHMAKING_3P )
		file.rightWasReady = mReady
	}
	else
	{
		file.friendInRightSpot.id = ""
		file.friendInRightSpot.hardware = ""
		file.friendInRightSpot.name = ""
		file.friendInRightSpot.ingame = false
		file.rightWasReady = false
	}

	file.personInLeftSpot = hasLeft
	file.personInRightSlot = hasRight
	Hud_SetVisible( file.inviteFriendsButton0, !hasLeft )
	Hud_SetVisible( file.inviteFriendsButton1, !hasRight )

	ToolTipData toolTipData
	toolTipData.titleText = "#INVITE"
	toolTipData.descText = IsSteamReady() ? "Invite Steam Friends to your Squad" : "Start Steam to invite friends"
	Hud_SetLocked( file.inviteFriendsButton0, !IsSteamReady() )
	Hud_SetLocked( file.inviteFriendsButton1, !IsSteamReady() )
	Hud_SetToolTipData( file.inviteFriendsButton0, toolTipData )
	Hud_SetToolTipData( file.inviteFriendsButton1, toolTipData )
}


void function UpdatePlaylistBadges()
{
	int currentStreak = 0

	bool newPlaylistSelect = GamemodeSelectV2_IsEnabled()

	bool showLTMAboutButton = GetPlaylistVarBool( Lobby_GetSelectedPlaylist(), "show_ltm_about_button", false )
	var aboutButton         = Hud_GetChild( file.panel, "AboutButton" )
	Hud_SetVisible( aboutButton, false )

	currentStreak = GetCurrentEliteStreak( GetUIPlayer() )
	bool shouldShowEliteBadge = IsElitePlaylist( Lobby_GetSelectedPlaylist() )

	bool shouldShowRankedBadge = IsRankedPlaylist( Lobby_GetSelectedPlaylist() )

	var rankedBadge = Hud_GetChild( file.panel, "RankedBadge" )
	Hud_SetVisible( rankedBadge, false )

	if ( newPlaylistSelect )
	{
		Hud_SetPinSibling( rankedBadge, Hud_GetHudName( file.gamemodeSelectV2Button ) )
		Hud_SetPinSibling( aboutButton, Hud_GetHudName( file.gamemodeSelectV2Button ) )
	}
	else
	{
		Hud_SetPinSibling( rankedBadge, Hud_GetHudName( file.modeButton ) )
		Hud_SetPinSibling( aboutButton, Hud_GetHudName( file.modeButton ) )
	}

	var eliteBadge = Hud_GetChild( file.panel, "EliteBadge" )
	Hud_SetVisible( eliteBadge, false )

	if ( newPlaylistSelect )
	{
		Hud_SetPinSibling( eliteBadge, Hud_GetHudName( file.gamemodeSelectV2Button ) )
	}
	else
	{
		Hud_SetPinSibling( eliteBadge, Hud_GetHudName( file.modeButton ) )
	}

	var msgLabel = Hud_GetChild( file.panel, "PlaylistNotificationMessage" )
	Hud_SetVisible( msgLabel, false )

	if ( newPlaylistSelect )
	{
		Hud_SetPinSibling( msgLabel, Hud_GetHudName( file.gamemodeSelectV2Button ) )
	}
	else
	{
		Hud_SetPinSibling( msgLabel, Hud_GetHudName( file.modeButton ) )
	}

	if ( shouldShowRankedBadge )
	{
		Hud_SetVisible( rankedBadge, shouldShowRankedBadge )

		var rui = Hud_GetRui( rankedBadge )

		int score               = GetPlayerRankScore( GetUIPlayer() )
		RankedDivisionData data = GetCurrentRankedDivisionFromScore( score )
		int tierIdx             = data.tier.index

		asset badgeAsset = $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_bronze"
		if ( tierIdx >= 5 )      badgeAsset = $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_apex"
		else if ( tierIdx == 4 ) badgeAsset = $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_diamond"
		else if ( tierIdx == 3 ) badgeAsset = $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_plat"
		else if ( tierIdx == 2 ) badgeAsset = $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_gold"
		else if ( tierIdx == 1 ) badgeAsset = $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_silver"

		string divLabel = Localize( data.divisionName ).toupper()
		string costStr  = data.tier.entryCost <= 0 ? "FREE" : format( "-%d RP", data.tier.entryCost )

		float frac = 1.0
		string rpStr = format( "%d RP", score )

		ToolTipData tooltip
		tooltip.titleText = data.divisionName

		RankedDivisionData ornull nextData = GetNextRankedDivisionFromScore( score )
		if ( nextData != null )
		{
			expect RankedDivisionData( nextData )
			tooltip.descText = Localize( "#RANKED_TOOLTIP_NEXT", Localize( nextData.divisionName ).toupper(), (nextData.scoreMin - score) )
			rpStr = format( "%d / %d RP", score, nextData.scoreMin )
			int span = maxint( 1, nextData.scoreMin - data.scoreMin )
			frac = clamp( float( score - data.scoreMin ) / float( span ), 0.0, 1.0 )
		}

		RuiSetImage( rui, "badgeImage", badgeAsset )
		RuiSetString( rui, "eyebrowText", "RANKED LEAGUES  ·  SERIES 2" )
		RuiSetString( rui, "rankName", divLabel )
		RuiSetString( rui, "rpText", rpStr )
		RuiSetString( rui, "entryCostText", costStr )
		RuiSetFloat( rui, "scoreFrac", frac )
		RuiSetInt( rui, "tierIndex", tierIdx )

		Hud_SetToolTipData( rankedBadge, tooltip )
		return
	}

	if ( shouldShowEliteBadge )
	{
		Hud_SetVisible( eliteBadge, shouldShowEliteBadge )

		var rui = Hud_GetRui( eliteBadge )

		RuiSetInt( rui, "streak", currentStreak )

		if ( IsFullyConnected() )
			RuiSetBool( rui, "eliteForgiveness", expect bool( GetPersistentVar( "hasEliteForgiveness" ) ) )

		int maxStreak = GetMaxEliteStreak( GetUIPlayer() )
		ToolTipData tooltip
		tooltip.titleText = Localize( "#ELITE_TOOLTIP_INFO", currentStreak )
		tooltip.descText = Localize( "#ELITE_TOOLTIP_INFO_2", maxStreak )
		Hud_SetToolTipData( eliteBadge, tooltip )
	}
	else if ( PartyHasEliteAccess() )
	{
		bool foundElitePlaylist = false

		foreach ( playlist in GetVisiblePlaylistNames() )
		{
			if ( IsElitePlaylist( playlist ) )
			{
				foundElitePlaylist = true
				break
			}
		}

		if ( foundElitePlaylist )
			Hud_SetVisible( msgLabel, true )
	}

	if ( showLTMAboutButton )
	{
		Hud_SetVisible( aboutButton, showLTMAboutButton )

		array<int> emblemColor = GetEmblemColor( GetSelectedPlaylist() )

		var rui = Hud_GetRui( aboutButton )
		RuiSetString( rui, "buttonText", "#ABOUT_GAMEMODE" )
		asset emblemImage = GetModeEmblemImage( GetSelectedPlaylist() )
		RuiSetImage( rui, "emblemImage", emblemImage )
		RuiSetColorAlpha( rui, "emblemColor", SrgbToLinear( <emblemColor[0], emblemColor[1], emblemColor[2]> / 255.0 ), emblemColor[3] / 255.0 )

		return
	}
}


void function UpdateLastPlayedButtons()
{
	UpdateLastPlayedPlayerInfo()

	bool isVisibleButton0 = file.lastPlayedPlayerPlatformUid0 != "" && !PlayerIsInMatch( file.lastPlayedPlayerHardware0, file.lastPlayedPlayerPlatformUid0 )
	bool isVisibleButton1 = file.lastPlayedPlayerPlatformUid1 != "" && !PlayerIsInMatch( file.lastPlayedPlayerHardware1, file.lastPlayedPlayerPlatformUid1 )

	bool shouldUpdateDpadNav = false

	if ( isVisibleButton0 != Hud_IsVisible( file.inviteLastPlayedUnitFrame0 ) || isVisibleButton1 != Hud_IsVisible( file.inviteLastPlayedUnitFrame1 ) )
	{
		shouldUpdateDpadNav = true
	}

	isVisibleButton0 = isVisibleButton0 && CanInvite()
	isVisibleButton1 = isVisibleButton1 && CanInvite()

	if ( isVisibleButton0 )
	{
		if ( file.lastPlayedPlayerPersistenceIndex0 == -1 )
			return

		string namePlayer0 = expect string( GetPersistentVar( "lastGameSquadStats[" + file.lastPlayedPlayerPersistenceIndex0 + "].playerName" ) )
		HudElem_SetRuiArg( file.inviteLastPlayedUnitFrame0, "name", namePlayer0 )

		string characterGUIDString = string( GetPersistentVar( "lastGameSquadStats[" + file.lastPlayedPlayerPersistenceIndex0 + "].character" ) )
		int characterGUID          = ConvertItemFlavorGUIDStringToGUID( characterGUIDString )
		if ( IsValidItemFlavorGUID( characterGUID ) )
		{
			ItemFlavor squadCharacterClass = GetItemFlavorByGUID( characterGUID )
			HudElem_SetRuiArg( file.inviteLastPlayedUnitFrame0, "icon", CharacterClass_GetGalleryPortrait( squadCharacterClass ), eRuiArgType.IMAGE )
		}

		if ( Time() - file.lastPlayedPlayerInviteSentTimestamp0 > INVITE_LAST_TIMEOUT )
		{
			HudElem_SetRuiArg( file.inviteLastPlayedUnitFrame0, "unitframeFooterText", "#INVITE_PLAYER_UNITFRAME" )
			Hud_SetLocked( file.inviteLastPlayedUnitFrame0, false )
		}
	}

	Hud_SetVisible( file.inviteLastPlayedUnitFrame0, isVisibleButton0 )


	if ( isVisibleButton1 )
	{
		if ( file.lastPlayedPlayerPersistenceIndex1 == -1 )
			return

		string namePlayer1 = expect string( GetPersistentVar( "lastGameSquadStats[" + file.lastPlayedPlayerPersistenceIndex1 + "].playerName" ) )
		HudElem_SetRuiArg( file.inviteLastPlayedUnitFrame1, "name", namePlayer1 )

		string characterGUIDString = string( GetPersistentVar( "lastGameSquadStats[" + file.lastPlayedPlayerPersistenceIndex1 + "].character" ) )
		int characterGUID          = ConvertItemFlavorGUIDStringToGUID( characterGUIDString )
		if ( IsValidItemFlavorGUID( characterGUID ) )
		{
			ItemFlavor squadCharacterClass = GetItemFlavorByGUID( characterGUID )
			HudElem_SetRuiArg( file.inviteLastPlayedUnitFrame1, "icon", CharacterClass_GetGalleryPortrait( squadCharacterClass ), eRuiArgType.IMAGE )
		}

		if ( Time() - file.lastPlayedPlayerInviteSentTimestamp1 > INVITE_LAST_TIMEOUT )
		{
			HudElem_SetRuiArg( file.inviteLastPlayedUnitFrame1, "unitframeFooterText", "#INVITE_PLAYER_UNITFRAME" )
			Hud_SetLocked( file.inviteLastPlayedUnitFrame1, false )
		}
	}

	Hud_SetVisible( file.inviteLastPlayedUnitFrame1, isVisibleButton1 )
	Hud_SetVisible( file.inviteLastPlayedHeader, isVisibleButton0 || isVisibleButton1 )

	if ( shouldUpdateDpadNav )
	{
		UpdateLastSquadDpadNav()
	}

	ToolTipData toolTipData0
	toolTipData0.tooltipStyle = eTooltipStyle.BUTTON_PROMPT

	ToolTipData toolTipData1
	toolTipData1.tooltipStyle = eTooltipStyle.BUTTON_PROMPT

	if ( Time() - file.lastPlayedPlayerInviteSentTimestamp0 > INVITE_LAST_TIMEOUT )
	{
		toolTipData0.actionHint1 = "#A_BUTTON_INVITE"
		toolTipData0.actionHint2 = "#X_BUTTON_INSPECT"
		Hud_SetToolTipData( file.inviteLastPlayedUnitFrame0, toolTipData0 )
	}
	else if ( Time() - file.lastPlayedPlayerInviteSentTimestamp0 <= INVITE_LAST_TIMEOUT )
	{
		toolTipData0.actionHint1 = "#X_BUTTON_INSPECT"
		Hud_SetToolTipData( file.inviteLastPlayedUnitFrame0, toolTipData0 )
	}

	if ( Time() - file.lastPlayedPlayerInviteSentTimestamp1 > INVITE_LAST_TIMEOUT )
	{
		toolTipData1.actionHint1 = "#A_BUTTON_INVITE"
		toolTipData1.actionHint2 = "#X_BUTTON_INSPECT"
		Hud_SetToolTipData( file.inviteLastPlayedUnitFrame1, toolTipData1 )
	}
	else if ( Time() - file.lastPlayedPlayerInviteSentTimestamp1 <= INVITE_LAST_TIMEOUT )
	{
		toolTipData1.actionHint1 = "#X_BUTTON_INSPECT"
		Hud_SetToolTipData( file.inviteLastPlayedUnitFrame1, toolTipData1 )
	}
}


void function ClientToUI_PartyMemberJoinedOrLeft( string leftSpotUID, string leftSpotHardware, string leftSpotName, bool leftSpotInMatch, string rightSpotUID, string rightSpotHardware, string rightSpotName, bool rightSpotInMatch )
{
	// Ignore empty wipes while an active Steam Party has teammates (e.g. during tab transitions)
	if ( leftSpotUID == "" && rightSpotUID == "" && SteamParty_GetMemberCount() > 1 )
	{
		UpdateLobbyButtons()
		return
	}

	bool personInLeftSpot  = leftSpotUID.len() > 0
	bool persinInRightSpot = rightSpotUID.len() > 0

	file.friendInLeftSpot.id = leftSpotUID
	file.friendInLeftSpot.hardware = leftSpotHardware
	file.friendInLeftSpot.name = leftSpotName
	file.friendInLeftSpot.ingame = leftSpotInMatch

	file.friendInRightSpot.id = rightSpotUID
	file.friendInRightSpot.hardware = rightSpotHardware
	file.friendInRightSpot.name = rightSpotName
	file.friendInRightSpot.ingame = rightSpotInMatch

	file.personInLeftSpot = personInLeftSpot
	file.personInRightSlot = persinInRightSpot

	file.leftWasReady = file.leftWasReady && personInLeftSpot
	file.rightWasReady = file.rightWasReady && persinInRightSpot

	UpdateLobbyButtons()
}


bool function CanActivateReadyButton()
{
	if ( IsConnectingToMatch() )
		return false

	if ( GetActiveMenu() == GetMenu( "ModeSelectDialog" ) )
		return false

	if ( QuickMatch_IsActive() )
		return true

	return GetSelectedPlaylist() != ""
}


string function GetSelectedPlaylist()
{
	if ( SteamParty_IsInParty() && !SteamParty_IsLeader() )
	{
		string partyPl = SteamParty_GetPlaylist()
		if ( partyPl != "" )
			return partyPl
	}
	return file.selectedPlaylist != "" ? file.selectedPlaylist : "survival"
}


int function Lobby_GetPlaylistState( string playlistName )
{
	if ( playlistName == "" )
		return ePlaylistState.NO_PLAYLIST

	return ePlaylistState.AVAILABLE
}


string function Lobby_GetPlaylistStateString( int playlistState )
{
	return playlistStateMap[playlistState]
}


void function UpdateReadyButton()
{
	bool qmActive = QuickMatch_IsActive()
	if ( file.wasQuickMatchActive && !qmActive && !IsConnectingToMatch() && QuickMatch_GetStage() == "idle" && GetConVarBool( "party_readyToSearch" ) )
	{
		SetConVarBool( "party_readyToSearch", false )
		SteamParty_SetLocalState( "", "", false )
	}
	file.wasQuickMatchActive = qmActive

	bool isLeader = SteamParty_IsLeader()
	bool isReady  = qmActive || GetConVarBool( "party_readyToSearch" )
	string buttonText = isReady ? "#CANCEL" : "#READY"
	string buttonDescText = qmActive ? QuickMatch_GetStatus() : ""
	float buttonDescFontHeight = qmActive ? 22.0 : 0.0

	HudElem_SetRuiArg( file.readyButton, "expireTime", RUI_BADGAMETIME, eRuiArgType.GAMETIME )
	HudElem_SetRuiArg( file.readyButton, "isLeader", isLeader )
	HudElem_SetRuiArg( file.readyButton, "isReady", isReady )
	HudElem_SetRuiArg( file.readyButton, "buttonText", Localize( buttonText ) )
	HudElem_SetRuiArg( file.readyButton, "buttonDescText", buttonDescText )
	HudElem_SetRuiArg( file.readyButton, "buttonDescFontHeight", buttonDescFontHeight )

	Hud_SetLocked( file.readyButton, !CanActivateReadyButton() )
	Hud_ClearToolTipData( file.readyButton )
}


bool function CanActivateModeButton()
{
	bool isReady  = QuickMatch_IsActive() || GetConVarBool( "party_readyToSearch" )
	bool isLeader = SteamParty_IsLeader()

	return !isReady && isLeader
}


void function UpdateModeButton()
{
	if ( !IsConnected() )
		return

	string visiblePlaylistValue = GetConVarString( "match_visiblePlaylists" )
	if ( visiblePlaylistValue != file.lastVisiblePlaylistValue )
	{
		Lobby_UpdatePlayPanelPlaylists()
		file.lastVisiblePlaylistValue = visiblePlaylistValue
	}

	Hud_SetLocked( file.modeButton, !CanActivateModeButton() )

	bool isReady = QuickMatch_IsActive() || GetConVarBool( "party_readyToSearch" )
	Hud_SetEnabled( file.modeButton, !isReady && CanActivateModeButton() )
	HudElem_SetRuiArg( file.modeButton, "isReady", isReady )
	HudElem_SetRuiArg( file.gamemodeSelectV2Button, "isReady", isReady )

	bool hasNewModes = false

//if ( IsFullyConnected() )
	//	hasNewModes = GetCurrentPlaylistVarInt( "gamemodeVersion", 0 ) > GetPersistentVarAsInt( "newModeVersion" )

	Hud_SetNew( file.gamemodeSelectV2Button, hasNewModes && (IsTrainingCompleted() || IsExemptFromTraining()) )

	if ( file.wasReady != isReady )
	{
		UISize screenSize = GetScreenSize()

		int maxDist = int( screenSize.height * 0.08 )

		int x = Hud_GetX( file.modeButton )
		int y = isReady ? Hud_GetBaseY( file.modeButton ) + maxDist : Hud_GetBaseY( file.modeButton )

		int currentY = Hud_GetY( file.modeButton )
		int diff     = abs( currentY - y )

		float duration = 0.15 * (float( diff ) / float( maxDist ))

		Hud_MoveOverTime( file.modeButton, x, y, 0.15 )

		file.wasReady = isReady
	}

	bool isLeader = SteamParty_IsLeader()

	string playlistName        = GetSelectedPlaylist()
	string invalidPlaylistText = isLeader ? "#SELECT_PLAYLIST" : "#PARTY_LEADER_CHOICE"

	string name = GetPlaylistVarString( playlistName, "name", invalidPlaylistText )
	HudElem_SetRuiArg( file.modeButton, "buttonText", Localize( name ) )

	bool useGamemodeSelectV2 = GamemodeSelectV2_IsEnabled() && !(ShouldDisplayOptInOptions() && uiGlobal.isOptInEnabled)
	Hud_SetVisible( file.modeButton, !useGamemodeSelectV2 )
	Hud_SetVisible( file.gamemodeSelectV2Button, useGamemodeSelectV2 )
	RuiSetBool( Hud_GetRui( file.readyButton ), "showReadyFrame", !useGamemodeSelectV2 )
	if ( useGamemodeSelectV2 )
	{
		GamemodeSelectV2_UpdateSelectButton( file.gamemodeSelectV2Button, playlistName )
		HudElem_SetRuiArg( file.gamemodeSelectV2Button, "isReady", isReady )
		Hud_SetLocked( file.gamemodeSelectV2Button, !CanActivateModeButton() )
	}

	if ( file.lastPlaylistDisplayed != playlistName )
	{
		Lobby_UpdateLoadscreenFromPlaylist()
	}

	file.lastPlaylistDisplayed = playlistName
}


void function UpdateFillButton()
{
	if ( !IsConnected() )
		return

	UpdateFillButtonVisibility()

	bool botFill = QuickMatch_GetBotFill()
	HudElem_SetRuiArg( file.fillButton, "buttonText", botFill ? "BOT FILL: ON" : "BOT FILL: OFF" )

	ToolTipData tooltip
	tooltip.titleText = "BOT FILL"
	tooltip.descText = botFill
		? "Fill open match slots with AI bots if there aren't enough players in queue. Real players can still join and replace bots."
		: "Humans only. Queue waits for real players and will not spawn AI bots."
	Hud_SetToolTipData( file.fillButton, tooltip )

	bool isBusy = QuickMatch_IsActive() || GetConVarBool( "party_readyToSearch" ) || AreWeMatchmaking()
	Hud_SetLocked( file.fillButton, !SteamParty_IsLeader() || isBusy )
}


void function FillButton_OnActivate( var button )
{
	if ( Hud_IsLocked( button ) )
		return

	QuickMatch_SetBotFill( !QuickMatch_GetBotFill() )
	EmitUISound( "UI_Menu_Accept" )
	UpdateFillButton()
}


void function ModeButton_OnActivate( var button )
{
	if ( Hud_IsLocked( button ) || !CanActivateModeButton() )
		return

	ClientCommand( "ViewedModes" )

	AdvanceMenu( GetMenu( "ModeSelectDialog" ) )
}


void function GameModeSelectV2Button_OnActivate( var button )
{
	if ( Hud_IsLocked( button ) || !CanActivateModeButton() )
		return

	Hud_SetVisible( file.gamemodeSelectV2Button, false )
	Hud_SetVisible( file.readyButton, false )
	Hud_SetVisible( file.fillButton, false )

	AdvanceMenu( GetMenu( "GamemodeSelectV2Dialog" ) )
}


void function GameModeSelectV2Button_OnGetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}


void function GameModeSelectV2Button_OnLoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}


void function RankedBadge_OnGetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}


void function RankedBadge_OnLoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}


void function Lobby_OnGamemodeSelectV2Close()
{
	Hud_SetVisible( file.gamemodeSelectV2Button, true )
	Hud_SetVisible( file.readyButton, true )
	UpdateFillButton()
}


void function PlayPanel_OnNavBack( var panel )
{
	if ( !IsControllerModeActive() )
		return

	bool isReady = GetConVarBool( "party_readyToSearch" )
	if ( !AreWeMatchmaking() && !isReady )
		return

	CancelMatchmaking()
	ClientCommand( "CancelMatchSearch" )
}


void function ReadyShortcut_OnActivate( var panel )
{
	if ( AreWeMatchmaking() )
		return

	ReadyButton_OnActivate( file.readyButton )
}


void function ReadyButton_OnActivate( var button )
{
	if ( Hud_IsLocked( file.readyButton ) || !CanActivateReadyButton() )
		return

	if ( QuickMatch_IsActive() || GetConVarBool( "party_readyToSearch" ) )
	{
		QuickMatch_Cancel()
		SetConVarBool( "party_readyToSearch", false )
		SteamParty_SetLocalState( "", "", false )
		EmitUISound( SOUND_STOP_MATCHMAKING_1P )
		UpdateReadyButton()
		return
	}

	ReadyButtonActivate()
}


void function ReadyButtonActivateForDataCenter( int datacenterIndex )
{
	LowPop_SetRankedDatacenter( datacenterIndex )
	ReadyButtonActivate()
}


void function ReadyButtonActivate()
{
	if ( Hud_IsLocked( file.readyButton ) || !CanActivateReadyButton() )
		return

	EmitUISound( SOUND_START_MATCHMAKING_1P )
	SetConVarBool( "party_readyToSearch", true )
	SteamParty_SetLocalState( "", "", true )

	if ( SteamParty_IsLeader() )
	{
		string playlist = GetSelectedPlaylist()
		string defaultMap = Skyhook_GetDefaultMapForPlaylist( playlist )
		bool practice = playlist == "survival_firingrange" || playlist == "survival_training"
		if ( !SteamParty_IsInParty() && GetLocalSteamID() == "" )
		{
			// Quick Match requires Steam. Keep the displayed rotation for local play.
			if ( defaultMap == "" || !GetAvailableMaps().contains( defaultMap ) )
			{
				array<string> maps = GetLobbyMapList( playlist )
				defaultMap = maps.len() > 0 ? maps[0] : ""
			}

			if ( defaultMap == "" )
				ReadyButtonFailed( "No maps available" )
			else
			{
				int fillTarget = practice || !QuickMatch_GetBotFill() ? 0 : GetPlaylistVarInt( playlist, "max_players", 0 )
				if ( playlist == "survival_straight_shot" && fillTarget == 60 )
					fillTarget = 30
				SetConVarInt( "bot_autofill", fillTarget )
				CreateServer( "Skyhook", "", defaultMap, playlist, eServerVisibility.OFFLINE )
			}
		}
		else if ( practice )
		{
			string hostTitle = GetPlayerName() + (playlist == "survival_training" ? "'s Training" : "'s Firing Range")
			int vis = (playlist == "survival_firingrange" || SteamParty_GetMemberCount() > 1) ? 1 : 0
			CreateServer( hostTitle, "SkyHook Practice", defaultMap, playlist, vis )
		}
		else if ( !QuickMatch_Start( playlist, defaultMap ) )
			ReadyButtonFailed( "#MATCHMAKING_SERVERERROR" )
	}

	UpdateReadyButton()
}


void function ReadyButtonFailed( string message )
{
	SetConVarBool( "party_readyToSearch", false )
	SteamParty_SetLocalState( "", "", false )

	ConfirmDialogData dialogData
	dialogData.headerText = "#ERROR"
	dialogData.messageText = message
	OpenOKDialogFromData( dialogData )
}


void function InviteFriendsButton_OnActivate( var button )
{
	if ( Hud_IsLocked( button ) )
		return

	// Selecting a friend creates the Steam party if needed.
	AdvanceMenu( GetMenu( "SocialMenu" ) )
}


void function InviteLastPlayedButton_OnActivate( var button )
{
	if ( Hud_IsLocked( button ) )
		return

	int scriptID = int( Hud_GetScriptID( button ) )

	if ( scriptID == 0 )
	{
		InvitePlayerByUID ( file.lastPlayedPlayerPlatformUid0 )
		file.lastPlayedPlayerInviteSentTimestamp0 = Time()
		HudElem_SetRuiArg( button, "unitframeFooterText", "#INVITE_PLAYER_INVITED" )
		Hud_SetLocked( button, true )
	}
	else if ( scriptID == 1 )
	{
		InvitePlayerByUID ( file.lastPlayedPlayerPlatformUid1 )
		file.lastPlayedPlayerInviteSentTimestamp1 = Time()
		HudElem_SetRuiArg( button, "unitframeFooterText", "#INVITE_PLAYER_INVITED" )
		Hud_SetLocked( button, true )
	}
}


void function InviteLastPlayedButton_OnRightClick( var button )
{
	int scriptID = int( Hud_GetScriptID( button ) )

	Friend friend

	if ( scriptID == 0 )
	{
		friend.name = expect string( GetPersistentVar( "lastGameSquadStats[" + file.lastPlayedPlayerPersistenceIndex0 + "].playerName" ) )
		friend.hardware = file.lastPlayedPlayerHardware0
		friend.id = file.lastPlayedPlayerPlatformUid0
	}

	if ( scriptID == 1 )
	{
		friend.name = expect string( GetPersistentVar( "lastGameSquadStats[" + file.lastPlayedPlayerPersistenceIndex1 + "].playerName" ) )
		friend.hardware = file.lastPlayedPlayerHardware1
		friend.id = file.lastPlayedPlayerPlatformUid1
	}

	if ( friend.id == "" )
		return

	InspectFriend( friend )
}


void function InvitePlayerByUID( string platformUID )
{
	if ( platformUID == "" )
		return

	printt( "InvitePlayerByUID (Steam):", platformUID )
	SteamParty_InviteSteamID( platformUID )
}


void function FriendButton_OnActivate( var button )
{
	int scriptID = int( Hud_GetScriptID( button ) )
	if ( scriptID == -1 )
	{
		Friend friend
		friend.status = eFriendStatus.ONLINE_INGAME
		friend.name = GetPlayerName()
		friend.hardware = "STEAM"
		friend.ingame = true
		string localSteamId = GetLocalSteamID()
		friend.id = localSteamId != "" ? localSteamId : GetPlayerUID()

		int partyCount = SteamParty_GetMemberCount()
		friend.presence = Localize( "#PARTY_N_N", partyCount > 0 ? partyCount : 1, 3 )
		friend.inparty = partyCount > 1

		InspectFriend( friend )
	}
	else
	{
		Friend target = scriptID == 0 ? file.friendInLeftSpot : file.friendInRightSpot
		if ( target.id == "" )
			return
		InspectFriend( target )
	}
}


void function FriendButton_OnRightClick( var button )
{
	int scriptID = int( Hud_GetScriptID( button ) )

	if ( scriptID == 0 )
		TogglePlayerVoiceMutedForUID( file.friendInLeftSpot.id )
	else
		TogglePlayerVoiceMutedForUID( file.friendInRightSpot.id )
}


void function CreatePartyAndInviteFriends()
{
	if ( CanInvite() )
	{
		if ( !SteamParty_OpenInviteDialog() )
			InviteFriends()
	}
	else
	{
		printt( "Not inviting friends - CanInvite() returned false" )
	}
}


void function InviteRoomButton_OnActivate( var button )
{
	if ( Hud_IsLocked( button ) )
		return

	entity player = GetUIPlayer()

	if ( !DoesCurrentCommunitySupportInvites() )
	{
		//OnBrowseNetworksButton_Activate( button )
		return
	}

	SendOpenInvite( true )
}


void function OpenLootBoxButton_OnActivate( var button )
{
	if ( Hud_IsLocked( button ) )
		return

	OnLobbyOpenLootBoxMenu_ButtonPress()
}


void function UpdatePlayPanelGRXDependantElements()
{
	if ( GRX_IsInventoryReady() )
		UpdateLobbyChallengeMenu()

	UpdateMiniPromoPinning()
}


void function UpdateMiniPromoPinning()
{
	var miniPromoButton = Hud_GetChild( file.panel, "MiniPromo" )

	array<var> pinCandidates
	pinCandidates.append( Hud_GetChild( file.panel, "AllChallengesButton" ) )
	array<var> challengeButtons = GetLobbyChallengeButtons()
	challengeButtons.reverse()
	pinCandidates.extend( challengeButtons )
	pinCandidates.append( Hud_GetChild( file.panel, "TopRightContentAnchor" ) )

	var anchor = Hud_GetChild( file.panel, "TopRightContentAnchor" )

	foreach ( pinCandidate in pinCandidates )
	{
		if ( !Hud_IsVisible( pinCandidate ) )
			continue

		printt( "Pinning to:", Hud_GetHudName( pinCandidate ) )
		Hud_SetPinSibling( miniPromoButton, Hud_GetHudName( pinCandidate ) )

		int vOffset = pinCandidate == anchor ? 0 : ContentScaledYAsInt( 24 )
		Hud_SetY( miniPromoButton, vOffset )
		break
	}
}


void function UpdateLootBoxButton( var button, array<ItemFlavor> specificPackFlavs = [] )
{
	ItemFlavor ornull packFlav
	int lootBoxCount    = 0
	string buttonText   = "#LOOT_BOXES"
	string descText     = "#UNAVAILABLE"
	int nextRarity      = -1
	asset rarityIcon    = $""
	vector themeCol     = <1, 1, 1>
	vector countTextCol = SrgbToLinear( <255, 78, 29> * 1.0 / 255.0 )

	if ( GRX_IsInventoryReady() )
	{
		if ( specificPackFlavs.len() > 0 )
		{
			foreach ( ItemFlavor specificPackFlav in specificPackFlavs )
			{
				int count = GRX_GetPackCount( ItemFlavor_GetGRXIndex( specificPackFlav ) )
				if ( packFlav == null || (lootBoxCount == 0 && count > 0) )
				{
					packFlav = specificPackFlav
					buttonText = ItemFlavor_GetShortName( specificPackFlav )
				}
				lootBoxCount += count
			}
			descText = (lootBoxCount == 1 ? "#EVENT_PACK" : "#EVENT_PACKS")
		}
		else
		{
			lootBoxCount = GRX_GetTotalPackCount()
			if ( lootBoxCount > 0 )
			{
				packFlav = GetNextLootBox()
				expect ItemFlavor( packFlav )
				nextRarity = ItemFlavor_GetQuality( packFlav )
			}

			buttonText = (lootBoxCount == 1 ? "#LOOT_BOX" : "#LOOT_BOXES")
			descText = "#LOOT_REMAINING"
		}
	}

	if ( packFlav != null )
	{
		expect ItemFlavor( packFlav )
		nextRarity = ItemFlavor_GetQuality( packFlav )
		rarityIcon = GRXPack_GetOpenButtonIcon( packFlav )

		vector ornull customCol0 = GRXPack_GetCustomColor( packFlav, 0 )
		if ( customCol0 != null )
			themeCol = SrgbToLinear( expect vector(customCol0) )
		else if ( nextRarity >= 2 )
			themeCol = SrgbToLinear( GetKeyColor( COLORID_TEXT_LOOT_TIER0, nextRarity + 1 ) / 255.0 )

		vector ornull customCountTextCol = GRXPack_GetCustomCountTextCol( packFlav )
		if ( customCountTextCol != null )
			countTextCol = SrgbToLinear( expect vector(customCountTextCol) )
	}

	HudElem_SetRuiArg( button, "bigText", string( lootBoxCount ) )
	HudElem_SetRuiArg( button, "buttonText", buttonText )
	HudElem_SetRuiArg( button, "descText", descText )
	HudElem_SetRuiArg( button, "descTextRarity", nextRarity )
	HudElem_SetRuiArg( button, "rarityIcon", rarityIcon, eRuiArgType.ASSET )
	RuiSetColorAlpha( Hud_GetRui( button ), "themeCol", themeCol, 1.0 )
	RuiSetColorAlpha( Hud_GetRui( button ), "countTextCol", countTextCol, 1.0 )

	Hud_SetLocked( button, lootBoxCount == 0 )

	Hud_SetEnabled( button, lootBoxCount > 0 )
}


void function PlayPanelUpdate()
{
	UpdateLobbyButtons()
	UpdateHDTextureProgress()
}


bool function ChatroomIsVisibleAndNotFocused()
{
	if ( !file.chatroomMenu )
		return false

	return Hud_IsVisible( file.chatroomMenu ) && !Hud_IsFocused( file.chatroomMenu_chatroomWidget )
}


bool function CanInvite()
{
	if ( !IsSteamReady() )
		return false

	return SteamParty_GetMemberCount() < 3
}


bool function IsExemptFromTraining()
{
	if ( !IsFullyConnected() || !IsPersistenceAvailable() )
		return false

	return GetAccountLevelForXP( GetPersistentVarAsInt( "xp" ) ) >= 14 //
}


bool function IsTrainingCompleted()
{
	if ( !IsFullyConnected() || !IsPersistenceAvailable() )
		return false

	if ( !GetVisiblePlaylistNames().contains( PLAYLIST_TRAINING ) )
		return true

	if ( GetCurrentPlaylistVarBool( "require_training", true ) )
		return GetPersistentVarAsInt( "trainingCompleted" ) > 0

	return true
}


void function OnRemoteMatchInfoUpdated()
{
	RemoteMatchInfo matchInfo = GetRemoteMatchInfo()
	if ( matchInfo.playlist == "" )
		return

	//Party party = GetParty()
	//foreach ( partyMember in party.members )
	//{
	//	var button = GetPartyMemberButton( partyMember.uid )
	//	if ( button == null )
	//		continue
	//
	//	bool memberInMatch = false
	//	foreach ( clientInfo in matchInfo.clients )
	//	{
	//		if ( clientInfo.name == partyMember.name ) // TODO: UID or something better... but that doesn't exist in the matchInfo data
	//			memberInMatch = true
	//	}
	//
	//	var rui = Hud_GetRui( button )
	//	RuiSetBool( rui, "inMatch", memberInMatch )
	//}
}


var function GetPartyMemberButton( string uid )
{
	string localSteamId = GetLocalSteamID()
	if ( uid == GetPlayerUID() || (localSteamId != "" && uid == localSteamId) )
		return file.selfButton
	else if ( uid == file.friendInLeftSpot.id )
		return file.friendButton0
	else if ( uid == file.friendInRightSpot.id )
		return file.friendButton1

	return null
}

#if DEVELOPER
void function DEV_PrintPartyInfo()
{
	int count = SteamParty_GetMemberCount()
	printt( "SteamParty.inParty", SteamParty_IsInParty() )
	printt( "SteamParty.isLeader", SteamParty_IsLeader() )
	printt( "SteamParty.playlist", SteamParty_GetPlaylist() )
	printt( "SteamParty.memberCount", count )

	for ( int i = 0; i < count; i++ )
	{
		printt( "\tmember.name", SteamParty_GetMemberName( i ) )
		printt( "\tmember.steamId", SteamParty_GetMemberSteamID( i ) )
		printt( "\tmember.legend", SteamParty_GetMemberLegend( i ) )
		printt( "\tmember.skin", SteamParty_GetMemberSkin( i ) )
		printt( "\tmember.ready", SteamParty_GetMemberReady( i ) )
		printt( "\tmember.level", SteamParty_GetMemberLevel( i ) )
		printt( "\tmember.isLeader", SteamParty_GetMemberIsLeader( i ) )
	}
}

void function DEV_PrintUserInfo( CommunityUserInfo userInfo, string prefix = "" )
{
	printt( prefix + "userInfo.hardware", userInfo.hardware )
	printt( prefix + "userInfo.uid", userInfo.uid )
	printt( prefix + "userInfo.name", userInfo.name )
	printt( prefix + "userInfo.kills", userInfo.kills )
	printt( prefix + "userInfo.wins", userInfo.wins )
	printt( prefix + "userInfo.matches", userInfo.matches )
	printt( prefix + "userInfo.banReason", userInfo.banReason, "(see MATCHBANREASON_)" )
	printt( prefix + "userInfo.banSeconds", userInfo.banSeconds )
	printt( prefix + "userInfo.eliteStreak", userInfo.eliteStreak )
	printt( prefix + "userInfo.rankScore", userInfo.rankScore )
	printt( prefix + "userInfo.lastCharIdx", userInfo.lastCharIdx )
	printt( prefix + "userInfo.isLivestreaming", userInfo.isLivestreaming )
	printt( prefix + "userInfo.isOnline", userInfo.isOnline )
	printt( prefix + "userInfo.isJoinable", userInfo.isJoinable )
	printt( prefix + "userInfo.privacySetting", userInfo.privacySetting )
	printt( prefix + "userInfo.partyFull", userInfo.partyFull )
	printt( prefix + "userInfo.partyInMatch", userInfo.partyInMatch )
	printt( prefix + "userInfo.lastServerChangeTime", userInfo.lastServerChangeTime )

	foreach ( int index, data in userInfo.charData )
	{
		printt( prefix + "\tuserInfo.charData[" + index + "]", data, "\t" + DEV_GetEnumStringSafe( "ePlayerStryderCharDataArraySlots", index ) )
	}
}
#endif


void function AllChallengesButton_OnActivate( var button )
{
	if ( IsDialog( GetActiveMenu() ) )
		return

	if ( !IsTabPanelActive( GetPanel( "PlayPanel" ) ) )
		return

	AdvanceMenu( GetMenu( "AllChallengesMenu" ) )
}


void function Lobby_UpdatePlayPanelPlaylists()
{
	file.playlists = GetVisiblePlaylistNames()
	if ( file.playlists.len() == 0 )
		file.playlists = [ "survival", "duos", "survival_solos", "custom_tdm", "survival_firingrange", "ranked" ]

	if ( !IsFullyConnected() )
		return

	if ( QuickMatch_IsActive() )
		return

	if ( file.selectedPlaylist == "" )
	{
		bool foundDefault = false
		foreach ( playlist in file.playlists )
		{
			if ( playlist == "survival" || GamemodeSelectV2_PlaylistIsDefaultSlot( playlist ) )
			{
				Lobby_SetSelectedPlaylist( playlist )
				foundDefault = true
				break
			}
		}

		if ( !foundDefault )
		{
			foreach ( playlist in file.playlists )
			{
				if ( playlist == PLAYLIST_TRAINING )
					continue

				Lobby_SetSelectedPlaylist( playlist )
				break
			}
		}
	}
}


void function ForceElitePlaylist()
{
	printt( "ForceElitePlaylist" )
	foreach ( playlist in file.playlists )
	{
		if ( !IsElitePlaylist( playlist ) )
			continue

		Lobby_SetSelectedPlaylist( playlist )
		break
	}
}


void function ForceNonElitePlaylist()
{
	printt( "ForceNonElitePlaylist" )
	foreach ( playlist in file.playlists )
	{
		if ( IsElitePlaylist( playlist ) )
			continue

		Lobby_SetSelectedPlaylist( playlist )
		break
	}
}


bool function HasEliteAccess()
{
	//if ( !IsFullyConnected() )
		return false

	//return GetPersistentVarAsInt( "hasEliteAccess" ) > 0
}


bool function PartyHasEliteAccess()
{
	if ( !IsFullyConnected() )
		return false

	if ( HasEliteAccess() )
		return true

	if ( GetCurrentPlaylistVarBool( "elite_dev_playtest", false ) )
		return true

	Party party = GetParty()
	foreach ( member in party.members )
	{
		CommunityUserInfo ornull userInfoOrNull = GetUserInfo( member.hardware, member.uid )

		if ( userInfoOrNull != null )
		{
			CommunityUserInfo userInfo = expect CommunityUserInfo(userInfoOrNull)

			if ( userInfo.eliteStreak > 0 )
				return true
		}
	}

	return false
}

bool function PartyHasRankedAccess()
{
	if ( !IsFullyConnected() )
		return false

	if ( GetCurrentPlaylistVarBool( "ranked_dev_playtest", false ) )
		return true

	int count = SteamParty_GetMemberCount()
	if ( count <= 0 )
	{
		if ( SkyhookStats_IsLoaded() )
			return SkyhookStats_GetLevel() >= RANKED_LEVEL_REQUIREMENT
		if ( IsPersistenceAvailable() )
			return GetAccountLevelForXP( GetPersistentVarAsInt( "xp" ) ) >= RANKED_LEVEL_REQUIREMENT
		return false
	}

	for ( int i = 0; i < count; i++ )
	{
		if ( SteamParty_GetMemberLevel( i ) < RANKED_LEVEL_REQUIREMENT )
			return false
	}

	return true
}


void function PulseModeButton()
{
	var rui = Hud_GetRui( file.modeButton )
	RuiSetGameTime( rui, "startPulseTime", Time() )
}


void function Ranked_OnPartyMemberAdded()
{
	file.haveShownPartyMemberMatchmakingDelay = false
	TryShowMatchmakingDelayDialog()
}


void function UpdateCurrentMaxMatchmakingDelayEndTime()
{
	file.currentMaxMatchmakingDelayEndTime = Ranked_GetMaxPartyMatchmakingDelay() + Time()
}


void function TryShowMatchmakingDelayDialog()
{
	if ( !ShouldShowMatchmakingDelayDialog() )
		return

	DialogFlow()
}


bool function ShouldShowMatchmakingDelayDialog()
{
	if ( !IsLobby() )
		return false

	if ( !IsFullyConnected() )
		return false

	if ( GetActiveMenu() != GetMenu( "LobbyMenu" ) )
		return false

	if ( !IsTabPanelActive( GetPanel( "PlayPanel" ) ) )
		return false

	bool amIbanned = false

	array< PartyMember > bannedPartyMembers
	foreach ( index, member in GetParty().members )
	{
		CommunityUserInfo ornull userInfoOrNull = GetUserInfo( member.hardware, member.uid )
		if ( userInfoOrNull != null )
		{
			CommunityUserInfo userInfo = expect CommunityUserInfo( userInfoOrNull )
			int matchMakingDelay       = Ranked_GetMatchmakingDelayFromCommunityUserInfo( userInfo )
			if ( matchMakingDelay > 0 )
			{
				bannedPartyMembers.append( member )

				if ( GetPlayerUID() == userInfo.uid )//
				{
					amIbanned = true
				}
			}
		}
	}

	if ( bannedPartyMembers.len() == 0 )
		return false

	if ( amIbanned && bannedPartyMembers.len() == 1 && file.haveShownSelfMatchmakingDelay )
		return false

	return !(file.haveShownPartyMemberMatchmakingDelay)
}


void function ShowMatchmakingDelayDialog()
{
	bool amIbanned = false

	array< PartyMember > bannedPartyMembers
	int maxDelayTime = -1
	foreach ( index, member in GetParty().members )
	{
		CommunityUserInfo ornull userInfoOrNull = GetUserInfo( member.hardware, member.uid )
		if ( userInfoOrNull != null )
		{
			CommunityUserInfo userInfo = expect CommunityUserInfo( userInfoOrNull )
			int matchMakingDelay       = Ranked_GetMatchmakingDelayFromCommunityUserInfo( userInfo )
			if ( matchMakingDelay > 0 )
			{
				bannedPartyMembers.append( member )

				if ( GetPlayerUID() == userInfo.uid )
				{
					amIbanned = true
				}

				if ( matchMakingDelay > maxDelayTime )
					maxDelayTime = matchMakingDelay
			}
		}
	}

	Assert( bannedPartyMembers.len() > 0 )
	ConfirmDialogData dialogData
	dialogData.resultCallback = void function ( int result )
	{
		DialogFlow()
	}

	if ( amIbanned && bannedPartyMembers.len() == 1 )
	{
		if ( !file.haveShownSelfMatchmakingDelay )
		{
			dialogData.headerText = "#RANKED_ABANDON_PENALTY_HEADER"
			dialogData.messageText = "#RANKED_ABANDON_PENALTY_MESSAGE"
			file.haveShownSelfMatchmakingDelay = true
		}
	}
	else
	{
		file.haveShownPartyMemberMatchmakingDelay = true
		switch( bannedPartyMembers.len() )
		{
			case 1:
				dialogData.headerText = "#RANKED_ONE_PARTY_MEMBER_ABANDON_PENALTY_HEADER"
				dialogData.messageText = Localize( "#RANKED_ONE_PARTY_MEMBER_ABANDON_PENALTY_MESSAGE", bannedPartyMembers[ 0 ].name )
				break

			case 2:
				dialogData.headerText = "#RANKED_TWO_PARTY_MEMBER_ABANDON_PENALTY_HEADER"
				dialogData.messageText = Localize( "#RANKED_TWO_PARTY_MEMBER_ABANDON_PENALTY_MESSAGE", bannedPartyMembers[ 0 ].name, bannedPartyMembers[ 1 ].name )
				break

			case 3:
				dialogData.headerText = "#RANKED_ALL_PARTY_MEMBERS_ABANDON_PENALTY_HEADER"
				dialogData.messageText = Localize( "#RANKED_ALL_PARTY_MEMBERS_ABANDON_PENALTY_MESSAGE", bannedPartyMembers[ 0 ].name, bannedPartyMembers[ 1 ].name, bannedPartyMembers[ 2 ].name )
				break

			default:
				unreachable
		}
	}

	dialogData.contextImage = $"ui/menu/common/dialog_notice"
	dialogData.timerEndTime = Time() + maxDelayTime

	OpenOKDialogFromData( dialogData )
}


bool function ShouldShowLastGameRankedAbandonForgivenessDialog()
{
	if ( !IsLobby() )
		return false

	if ( !IsFullyConnected() )
		return false

	if ( GetActiveMenu() != GetMenu( "LobbyMenu" ) )
		return false

	if ( !IsTabPanelActive( GetPanel( "PlayPanel" ) ) )
		return false

	if ( file.haveShownLastGameRankedAbandonForgivenessDialog )
		return false

	var lastGameAbandonForgiveness = GetRankedPersistenceData( GetUIPlayer(), "lastGameAbandonForgiveness" )

	if ( lastGameAbandonForgiveness == null )
		return false

	return expect bool ( lastGameAbandonForgiveness  )
}


void function ShowLastGameRankedAbandonForgivenessDialog()
{
	ConfirmDialogData dialogData
	dialogData.resultCallback = void function ( int result )
	{
		DialogFlow()
	}

	int numUsedForgivenessAbandons = expect int ( GetRankedPersistenceData( GetUIPlayer(), "numUsedForgivenessAbandons" ) )

	if ( numUsedForgivenessAbandons == GetCurrentPlaylistVarInt( "ranked_num_abandon_forgiveness_games", RANKED_NUM_ABANDON_FORGIVENESS_GAMES ) )
	{
		dialogData.headerText = "#RANKED_ABANDON_FORGIVENESS_LAST_CHANCE_HEADER"
		dialogData.messageText = "#RANKED_ABANDON_FORGIVENESS_LAST_CHANCE_MESSAGE"
	}
	else
	{
		dialogData.headerText = "#RANKED_ABANDON_FORGIVENESS_HEADER"
		dialogData.messageText = "#RANKED_ABANDON_FORGIVENESS_MESSAGE"
	}

	dialogData.contextImage = $"ui/menu/common/dialog_notice"

	file.haveShownLastGameRankedAbandonForgivenessDialog = true

	OpenOKDialogFromData( dialogData )
}


void function Ranked_OnLevelInit()
{
	if ( !IsLobby() )
		return

	file.haveShownSelfMatchmakingDelay = false
	file.haveShownLastGameRankedAbandonForgivenessDialog = false
	file.haveShownPartyMemberMatchmakingDelay = false
	file.currentMaxMatchmakingDelayEndTime = -1

	if ( !file.rankedInitialized )
	{
		AddCallbackAndCallNow_UserInfoUpdated( Ranked_OnUserInfoUpdated )
		file.rankedInitialized = true
	}

	TryShowMatchmakingDelayDialog()
}


void function Ranked_OnUserInfoUpdated( string hardware, string id )
{
	if ( !IsConnected() )
		return

	if ( !IsLobby() )
		return

	if ( hardware == "" && id == "" )
		return

	CommunityUserInfo ornull cui = GetUserInfo( hardware, id )

	if ( cui == null )
		return

	expect CommunityUserInfo( cui )

	bool foundPartyMember = false

	foreach ( index, member in GetParty().members )
	{
		if ( cui.hardware != member.hardware && cui.uid != member.uid )
			continue

		foundPartyMember = true
		break
	}

	if ( !foundPartyMember )
		return

	int matchMakingDelay = Ranked_GetMaxPartyMatchmakingDelay()

	if ( matchMakingDelay > 0 )
	{
		file.currentMaxMatchmakingDelayEndTime = matchMakingDelay + Time()
		TryShowMatchmakingDelayDialog()
	}
}

array<int> POPUP_LEVEL_MARKERS = [ 25, 53, 77, 100 ]

void function Lobby_ShowBattlePassPopup( bool forceShow = false )
{
	Signal( uiGlobal.signalDummy, "Lobby_ShowBattlePassPopup" )
	EndSignal( uiGlobal.signalDummy, "Lobby_ShowBattlePassPopup" )

	TabData lobbyTabData = GetTabDataForPanel( GetMenu( "LobbyMenu" ) )
	int idx = Tab_GetTabIndexByBodyName( lobbyTabData, "PassPanelV2" )

	while ( !GRX_IsInventoryReady() )
		WaitFrame()

	ItemFlavor ornull activeBattlePass = GetActiveBattlePass()

	if ( activeBattlePass == null )
		return

	expect ItemFlavor( activeBattlePass )

	entity player = GetUIPlayer()

	if ( DoesPlayerOwnBattlePass( player, activeBattlePass ) && !forceShow )
		return

	int currentXPProgress = GetPlayerBattlePassXPProgress( ToEHI( player ), activeBattlePass, false )
	int bpLevel = GetBattlePassLevelForXP( activeBattlePass, currentXPProgress )

	BattlePassReward ornull rewardToShow = null

	int markerLevel = 0

	foreach ( level in POPUP_LEVEL_MARKERS )
	{
		if ( level-1 <= bpLevel )
			markerLevel=level-1
	}

	if ( markerLevel <= 0 && !forceShow )
		return

	string bpString = ItemFlavor_GetGUIDString( activeBattlePass )

	if ( markerLevel <= player.GetPersistentVar( format( "battlePasses[%s].lastPopupLevel", bpString ) ) && !forceShow )
		return

	array<BattlePassReward> rewards = GetBattlePassLevelRewards( activeBattlePass, markerLevel )

	foreach ( reward in rewards )
	{
		if ( !reward.isPremium )
			continue

		rewardToShow = reward
		break
	}

	if ( rewardToShow == null )
		return

	expect BattlePassReward( rewardToShow )

	var popup = Hud_GetChild( file.panel, "PopupMessage" )
	Lobby_MovePopupMessage( idx )
	RuiSetImage( Hud_GetRui( popup ), "buttonImage", CustomizeMenu_GetRewardButtonImage( rewardToShow.flav ) )
	int rarity = ItemFlavor_HasQuality( rewardToShow.flav ) ? ItemFlavor_GetQuality( rewardToShow.flav ) : 0
	RuiSetInt( Hud_GetRui( popup ), "rarity", rarity )
	RuiSetInt( Hud_GetRui( popup ), "level", bpLevel+1 )
	BattlePass_SetTallButtonSettings( rewardToShow.flav, Hud_GetRui( popup ), null, false )
	BattlePass_SetUnlockedString( popup, bpLevel+1 )

	wait 0.2

	while ( GetActiveMenu() != GetMenu( "LobbyMenu" ) || !IsPanelActive( file.panel ) )
		WaitFrame()

	RuiSetGameTime( Hud_GetRui( popup ), "animStartTime", Time() )
	ClientCommand( "MarkBattlePassPopupAsSeen " + bpString + " " + markerLevel )
	EmitUISound( SOUND_BP_POPUP )
	thread BP_PopupThink( popup )
}

void function BP_PopupThink( var popup )
{
	Signal( uiGlobal.signalDummy, "BP_PopupThink" )
	EndSignal( uiGlobal.signalDummy, "BP_PopupThink" )

	OnThreadEnd(
		function() : ( popup )
		{
			Hud_Hide( popup )
		}
	)

	Hud_Show( popup )

	wait 10.0

	while ( GetFocus() == popup )
		wait 1.0
}

void function OnClickBPPopup( var button )
{
	TabData tabData = GetTabDataForPanel( Hud_GetParent( file.panel ) )
	AdvanceMenu( GetMenu( "PassPurchaseMenu" ) )
	Hud_Hide( button )
}

void function Lobby_MovePopupMessage( int tabIndex )
{
	var button = Hud_GetChild( file.panel, "PopupMessage" )

	var lobbyTabs = Hud_GetChild( GetMenu( "LobbyMenu" ), "TabsCommon" )

	var tabButton = Hud_GetChild( lobbyTabs, "Tab0" )

	int offset = 0
	if ( tabIndex==0 )
	{
		offset += Hud_GetX( tabButton )
	}
	else
	{
		for ( int i=0; i<tabIndex; i++ )
		{
			var bt = Hud_GetChild( lobbyTabs, "Tab"+i )
			offset += Hud_GetWidth( bt )
			offset += Hud_GetX( bt )
		}
	}

	Hud_SetX( button, offset )
}