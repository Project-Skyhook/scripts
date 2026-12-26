global function InitSocialMenu
global function InitInspectMenu
global function InspectFriend

global function InitSeasonSelectPopUp

const UPDATE_RATE = 1.0

enum ePageButtonType
{
	PAGE_INDEX
	PAGE_NEXT
	PAGE_PREV
}

struct PageButtonDef
{
	var button

	int pageButtonType
	int pageIndex
}

struct
{
	var                menu
	array<Friend>      friends
	table<var, Friend> buttonToFriend

	var myGridButton

	var leavePartyButton
	var addFriendButton
	var partyPrivacyButton
	var lastSquadInvitePrivacyButton
	var steamButton
	var gridSpinner

	FriendsData& friendsData
	Friend&      actionFriend
	var          actionButton

	int panePageIndex = 0
	int pagerPageIndex = 0

	int cachedMatchPreferenceFlags = 0

	var friendGrid
	var decorationRui
	var menuHeaderRui

	array<var> pageButtons

	array<PageButtonDef> pageButtonDefs

	float nextFriendsListUpdate

	table<var, float> nextInviteTimes
} s_socialFile

struct
{
	var menu
	var combinedCard

	var                      statsSummaryRui
	var                      statsSeasonButton
	var                      statsSeasonCloseButton
	var                      statsSeasonPopUpMenu
	var                      statsSeasonPopUp
	var                      statsSeasonList
	table< var, ItemFlavor > buttonToSeason
	string                   selectedSeasonName
	string                   selectedSeasonGUID

	var  statTabsPanel
	var  statsSummaryPanel
	var  statsPerformancePanel
	var  careerStatsCard
	var  seasonStatsCard
	var  topLegendsStatsCard
	var  topWeaponsStatsCard
	var  graphStatsCard
	bool tabsInitialized = false

	var decorationRui
	var menuHeaderRui
} s_inspectFile

const int FRIEND_GRID_ROWS = 7
const int FRIEND_GRID_COLUMNS = 3

void function InitSocialMenu( var newMenuArg ) //
{
	RegisterSignal( "HaltPreviewFriendCosmetics" )

	var menu = GetMenu( "SocialMenu" )
	s_socialFile.menu = menu

	s_socialFile.myGridButton = Hud_GetChild( menu, "MyGridButton" )
	Hud_AddKeyPressHandler( s_socialFile.myGridButton, MyFriendButton_OnKeyPress )

	AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, SocialMenu_OnOpen )
	AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, SocialMenu_OnClose )

	AddMenuEventHandler( menu, eUIEvent.MENU_SHOW, SocialMenu_OnShow )

	AddMenuThinkFunc( menu, SocialMenuThink )

	s_socialFile.gridSpinner = Hud_GetChild( menu, "FriendGridBackground" )

	s_socialFile.leavePartyButton = Hud_GetChild( menu, "LeavePartyButton" )
	HudElem_SetRuiArg( s_socialFile.leavePartyButton, "buttonText", "#LEAVE_PARTY" )
	HudElem_SetRuiArg( s_socialFile.leavePartyButton, "icon", $"rui/menu/common/leave_party" )
	Hud_AddEventHandler( s_socialFile.leavePartyButton, UIE_CLICK, OnLeavePartyButton_Activate )

	s_socialFile.addFriendButton = Hud_GetChild( menu, "AddFriendButton" )
	HudElem_SetRuiArg( s_socialFile.addFriendButton, "buttonText", "#ADD_FRIEND" )
	HudElem_SetRuiArg( s_socialFile.addFriendButton, "icon", $"rui/menu/common/add_friend" )
	Hud_SetEnabled( s_socialFile.addFriendButton, false )

	s_socialFile.partyPrivacyButton = Hud_GetChild( menu, "PartyPrivacyButton" )
	HudElem_SetRuiArg( s_socialFile.partyPrivacyButton, "icon", $"rui/menu/common/party_privacy" )
	Hud_AddEventHandler( s_socialFile.partyPrivacyButton, UIE_CLICK, OnPartyPrivacyButton_Activate )

	s_socialFile.lastSquadInvitePrivacyButton = Hud_GetChild( menu, "LastSquadInvitePrivacyButton" )
	HudElem_SetRuiArg( s_socialFile.lastSquadInvitePrivacyButton, "icon", $"rui/menu/common/last_squad" )
	Hud_AddEventHandler( s_socialFile.lastSquadInvitePrivacyButton, UIE_CLICK, OnLastSquadInvitePrivacyButton_Activate )
	ToolTipData toolTipData
	toolTipData.descText = "#LAST_SQUAD_TOOLTIP"
	Hud_SetToolTipData( s_socialFile.lastSquadInvitePrivacyButton, toolTipData )

	AddMenuFooterOption( menu, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )

	#if PC_PROG
		s_socialFile.steamButton = Hud_GetChild( s_socialFile.menu, "SteamLink" )
		HudElem_SetRuiArg( s_socialFile.steamButton, "icon", $"rui/menu/common/steam_link" )
		Hud_AddEventHandler( s_socialFile.steamButton, UIE_CLICK, OnSteamLinkButton_Activate )
	#endif
	s_socialFile.menuHeaderRui = Hud_GetRui( Hud_GetChild( s_socialFile.menu, "MenuHeader" ) )
	s_socialFile.decorationRui = Hud_GetRui( Hud_GetChild( s_socialFile.menu, "Decoration" ) )
	s_socialFile.friendGrid = Hud_GetChild( menu, "FriendGrid" )
	GridPanel_Init( s_socialFile.friendGrid, FRIEND_GRID_ROWS, FRIEND_GRID_COLUMNS, OnBindFriendGridFriend, GetSocialGridFriendCount, FriendButtonInit )

	var buttonSizer = Hud_GetChild( s_socialFile.friendGrid, "GridButton0x0" )
	int baseWidth   = Hud_GetBaseWidth( buttonSizer )
	GridPanel_InitStatic( s_socialFile.friendGrid, baseWidth, int( baseWidth * 0.2 ) ) //

	GridPanel_SetButtonHandler( s_socialFile.friendGrid, UIE_CLICK, FriendButton_OnActivate )
	GridPanel_SetButtonHandler( s_socialFile.friendGrid, UIE_CLICKRIGHT, FriendButton_OnJoin )
	GridPanel_SetKeyPressHandler( s_socialFile.friendGrid, FriendButton_OnKeyPress )
	//GridPanel_SetButtonHandler( s_socialFile.friendGrid, UIE_CLICKRIGHT, FriendButton_OnInspect )
	GridPanel_SetButtonHandler( s_socialFile.friendGrid, UIE_GET_FOCUS, FriendButton_OnGetFocus )

	Hud_SetNavLeft( Hud_GetChild( s_socialFile.friendGrid, "GridButton0x0" ), s_socialFile.myGridButton )
	Hud_SetNavLeft( Hud_GetChild( s_socialFile.friendGrid, "GridButton1x0" ), s_socialFile.partyPrivacyButton )
	Hud_SetNavLeft( Hud_GetChild( s_socialFile.friendGrid, "GridButton2x0" ), s_socialFile.leavePartyButton )
	Hud_SetNavLeft( Hud_GetChild( s_socialFile.friendGrid, "GridButton3x0" ), s_socialFile.lastSquadInvitePrivacyButton )

	#if(PC_PROG)
		Hud_SetNavLeft( Hud_GetChild( s_socialFile.friendGrid, "GridButton5x0" ), s_socialFile.steamButton )
	#endif

	RuiSetString( s_socialFile.menuHeaderRui, "menuName", "#MENU_TITLE_FRIENDS" )

	s_socialFile.pageButtons = GetPanelElementsByClassname( menu, "PaginationButton" )
	s_socialFile.pageButtons.sort( SortByScriptId )
	foreach ( pageButton in s_socialFile.pageButtons )
	{
		Hud_SetVisible( pageButton, false )
		Hud_AddEventHandler( pageButton, UIE_CLICK, OnPageButton_Activate )

		PageButtonDef pageButtonDef
		pageButtonDef.button = pageButton
		s_socialFile.pageButtonDefs.append( pageButtonDef )
	}
}


void function SocialMenuThink( var menu )
{
	UpdateFriendsList()
	UpdateMyFriendButton()

	if ( Time() > s_socialFile.nextFriendsListUpdate )
	{
		SocialMenu_Update()
		s_socialFile.nextFriendsListUpdate = Time() + 1.0
	}

	#if PC_PROG
		UpdateSteamButton()
	#endif

	if ( GetConVarString( "party_privacy" ) == "open" )
		HudElem_SetRuiArg( s_socialFile.partyPrivacyButton, "buttonText", Localize( "#PARTY_PRIVACY_N", Localize( "#SETTING_OPEN" ) ) )
	else
		HudElem_SetRuiArg( s_socialFile.partyPrivacyButton, "buttonText", Localize( "#PARTY_PRIVACY_N", Localize( "#SETTING_INVITE" ) ) )

	Hud_SetVisible( s_socialFile.leavePartyButton, SteamParty_IsInParty() )

	if ( s_socialFile.cachedMatchPreferenceFlags & eMatchPreferenceFlags.LAST_SQUAD_INVITE_OPT_OUT )
		HudElem_SetRuiArg( s_socialFile.lastSquadInvitePrivacyButton, "buttonText", Localize( "#LAST_SQUAD_N", Localize( "#SETTING_OPT_OUT" ) ) )
	else
		HudElem_SetRuiArg( s_socialFile.lastSquadInvitePrivacyButton, "buttonText", Localize( "#LAST_SQUAD_N", Localize( "#SETTING_ALLOW_INVITES" ) ) )
}


bool function CurrentlyInParty()
{
	return SteamParty_IsInParty()
}


void function OnBindFriendGridFriend( var panel, var button, int index )
{
	int friendOffset = s_socialFile.panePageIndex * FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS
	FriendButton_Init( button, s_socialFile.friends[friendOffset + index] )
}


int function GetSocialGridFriendCount( var panel )
{
	if ( !s_socialFile.friendsData.isValid )
		return 0

	int totalFriends = s_socialFile.friends.len()
	if ( totalFriends <= FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS )
		return totalFriends

	if ( (s_socialFile.panePageIndex + 1) * (FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS) > totalFriends )
		return minint( s_socialFile.friends.len() % (FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS), FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS )
	else
		return (FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS)

	unreachable
}


void function UpdateMyFriendButton()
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
	friend.inparty = SteamParty_IsInParty()

	FriendButton_Init( s_socialFile.myGridButton, friend )
}


void function UpdateDpadNav()
{
	if ( CurrentlyInParty() )
	{
		Hud_SetNavDown( s_socialFile.partyPrivacyButton, s_socialFile.leavePartyButton )
		Hud_SetNavUp( s_socialFile.leavePartyButton, s_socialFile.partyPrivacyButton )
		Hud_SetNavDown( s_socialFile.leavePartyButton, s_socialFile.lastSquadInvitePrivacyButton )
	}
	else
	{
		Hud_SetNavDown( s_socialFile.partyPrivacyButton, s_socialFile.lastSquadInvitePrivacyButton )
		Hud_SetNavUp( s_socialFile.lastSquadInvitePrivacyButton, s_socialFile.partyPrivacyButton )
	}

	#if(PC_PROG)
		Hud_SetNavUp( s_socialFile.steamButton, s_socialFile.lastSquadInvitePrivacyButton )
		Hud_SetNavDown( s_socialFile.lastSquadInvitePrivacyButton, s_socialFile.steamButton )
	#endif
}


void function FriendButtonInit( var button )
{
}


void function SocialMenu_OnOpen()
{
	RuiSetGameTime( s_socialFile.decorationRui, "initTime", Time() )
	AddCallback_OnPartyUpdated( UpdateDpadNav )
	UpdateDpadNav()

	InitCachedMatchPreferenceFlags( SkyhookStats_GetLoadoutJson() )

	if ( !_IsMenuThinkActive() )
	{
		//
		thread UpdateActiveMenuThink()
	}
}


void function InitCachedMatchPreferenceFlags( string loadoutJson )
{
	// SkyHook stores the flags in the loadout. The S3 player definition has no matchPreferences field.
	array<string> flags = RegexpFindSimple( loadoutJson, "\"pref\\.mpref\"\\s*:\\s*\"(\\d+)\"" )
	if ( flags.len() > 0 )
		s_socialFile.cachedMatchPreferenceFlags = flags[0].tointeger()
}


void function SocialMenu_OnShow()
{
	UI_SetPresentationType( ePresentationType.WEAPON_CATEGORY )
}


void function SocialMenu_Update()
{
	s_socialFile.friends.clear()

	int steamCount = RefreshFriends()
	for ( int i = 0; i < steamCount; i++ )
	{
		Friend f
		string friendSteamId = GetFriendSteamID( i )
		f.id = friendSteamId != "" ? friendSteamId : string( i )
		f.name = GetFriendName( i )
		f.hardware = "STEAM"
		f.status = eFriendStatus.ONLINE_INGAME
		f.ingame = GetFriendInServer( i ) || GetFriendInParty( i )
		f.inparty = (Skyhook_FindSteamPartyMemberIndexByUID( f.id ) >= 0)
		f.presence = GetFriendStatus( i )
		s_socialFile.friends.append( f )
	}

	s_socialFile.friendsData.isValid = true

	if ( s_socialFile.friends.len() > 0 )
		Hud_Hide( s_socialFile.gridSpinner )
	else
		Hud_Show( s_socialFile.gridSpinner )

	RuiSetArg( s_socialFile.menuHeaderRui, "ingameCount", steamCount )
	RuiSetArg( s_socialFile.menuHeaderRui, "onlineCount", steamCount )
	RuiSetArg( s_socialFile.menuHeaderRui, "totalCount", steamCount )

	BindPageButtons( GetNumPanePages(), s_socialFile.pagerPageIndex )
	GridPanel_Refresh( s_socialFile.friendGrid )
}


int function GetNumPanePages()
{
	int numFriends = s_socialFile.friends.len()
	int numPages   = int( ceil( numFriends / float(FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS) ) )

	return numPages
}


void function OnPageButton_Activate( var button )
{
	int buttonIndex             = int( Hud_GetScriptID( button ) )
	PageButtonDef pageButtonDef = s_socialFile.pageButtonDefs[buttonIndex]

	switch ( pageButtonDef.pageButtonType )
	{
		case ePageButtonType.PAGE_INDEX:
			printt( "index", pageButtonDef.pageIndex )
			s_socialFile.panePageIndex = pageButtonDef.pageIndex
			break

		case ePageButtonType.PAGE_PREV:
			s_socialFile.pagerPageIndex = maxint( 0, s_socialFile.pagerPageIndex - 1 )
			break

		case ePageButtonType.PAGE_NEXT:
			s_socialFile.pagerPageIndex = minint( GetNumPanePages() - 1, s_socialFile.pagerPageIndex + 1 )
			break
	}

	BindPageButtons( GetNumPanePages(), s_socialFile.pagerPageIndex )
	GridPanel_Refresh( s_socialFile.friendGrid )
}


void function BindPageButtons( int numItems, int currentPageIdx )
{
	int numButtons = s_socialFile.pageButtons.len()

	int numItemsForRegularPage = numButtons - 2
	// -2 buttons because most pages have the first and last button taken by arrows

	//numItems = 3 * numItemsForRegularPage + 2

	int pageCount = int(ceil( float(numItems - 1 - 1) / float(numItemsForRegularPage) ))
	// -1 item for first page being able to have an extra
	// -1 item for last page being able to have an extra

	int firstNonArrowButtonIdx
	int firstItemIdx
	int lastItemIdx
	if ( currentPageIdx == 0 )
	{
		firstNonArrowButtonIdx = 0
		firstItemIdx = currentPageIdx * numItemsForRegularPage
		lastItemIdx = firstItemIdx + numItemsForRegularPage + 1  //
	}
	else if ( currentPageIdx == pageCount - 1 )
	{
		firstNonArrowButtonIdx = 1
		lastItemIdx = (numItems - 1)
		firstItemIdx = lastItemIdx - (numItemsForRegularPage)
	}
	else
	{
		firstNonArrowButtonIdx = 1
		firstItemIdx = currentPageIdx * numItemsForRegularPage + 1 //
		lastItemIdx = firstItemIdx + numItemsForRegularPage
	}

	int lastNonArrowButtonIdx = firstNonArrowButtonIdx + (lastItemIdx - firstItemIdx - 1)
	if ( currentPageIdx == pageCount - 1 )
		lastNonArrowButtonIdx += 1

	int buttonOffset = maxint( 0, lastItemIdx - (numItems - 1) )

	firstNonArrowButtonIdx += buttonOffset
	lastNonArrowButtonIdx += buttonOffset

	if ( s_socialFile.panePageIndex < firstItemIdx )
		s_socialFile.panePageIndex = firstItemIdx
	else if ( s_socialFile.panePageIndex > lastItemIdx - 1 )
		s_socialFile.panePageIndex = lastItemIdx - 1

	for ( int buttonIdx = 0; buttonIdx < numButtons; buttonIdx++ )
	{
		PageButtonDef pageButtonDef = s_socialFile.pageButtonDefs[buttonIdx]
		var pageButton              = pageButtonDef.button
		Assert( pageButton == s_socialFile.pageButtons[buttonIdx] )

		Hud_SetSelected( pageButton, false )
		if ( buttonIdx < firstNonArrowButtonIdx - (currentPageIdx == 0 ? 0 : 1) )
		{
			Hud_SetVisible( pageButton, false )
		}
		else if ( buttonIdx < firstNonArrowButtonIdx )
		{
			pageButtonDef.pageButtonType = ePageButtonType.PAGE_PREV
			Hud_SetVisible( pageButton, true )
			HudElem_SetRuiArg( pageButton, "buttonText", "<" )
		}
		else if ( buttonIdx > lastNonArrowButtonIdx )
		{
			pageButtonDef.pageButtonType = ePageButtonType.PAGE_NEXT
			Hud_SetVisible( pageButton, true )
			HudElem_SetRuiArg( pageButton, "buttonText", ">" )
		}
		else
		{
			int buttonItemIdx = firstItemIdx + buttonIdx - firstNonArrowButtonIdx

			if ( buttonItemIdx < numItems )
			{
				pageButtonDef.pageButtonType = ePageButtonType.PAGE_INDEX
				pageButtonDef.pageIndex = buttonItemIdx

				if ( buttonItemIdx == s_socialFile.panePageIndex )
					Hud_SetSelected( pageButton, true )

				Hud_SetVisible( pageButton, GetNumPanePages() > 1 )
				HudElem_SetRuiArg( pageButton, "buttonText", "" + (buttonItemIdx + 1) )
			}
			else
			{
				Hud_SetVisible( pageButton, false )
			}
		}
	}
}


void function SocialMenu_OnClose()
{
	RunMenuClientFunction( "ClearAllCharacterPreview" )
	RemoveCallback_OnPartyUpdated( UpdateDpadNav )
}


void function FriendButton_Init( var button, Friend friend )
{
	var rui = Hud_GetRui( button )
	RuiSetString( rui, "buttonText", friend.name )

	switch ( friend.status )
	{
		case eFriendStatus.ONLINE_INGAME:
			RuiSetString( rui, "statusText", "#PRESENSE_PLAYING" )
			break

		case eFriendStatus.ONLINE:
			RuiSetString( rui, "statusText", "#PRESENSE_ONLINE" )
			break

		case eFriendStatus.ONLINE_AWAY:
			RuiSetString( rui, "statusText", "#PRESENSE_AWAY" )
			break

		case eFriendStatus.OFFLINE:
			RuiSetString( rui, "statusText", "#PRESENSE_OFFLINE" )
			break
	}

	RuiSetString( rui, "presenseText", friend.presence )
	RuiSetBool( rui, "isInGame", friend.ingame )
	RuiSetBool( rui, "isPartyMember", friend.inparty )
	RuiSetInt( rui, "status", friend.status )

	bool isOffline = friend.status == eFriendStatus.OFFLINE
	Hud_SetLocked( button, !isOffline )

	ToolTipData toolTipData
	toolTipData.tooltipStyle = eTooltipStyle.BUTTON_PROMPT
	toolTipData.actionHint1 = "#Y_BUTTON_INSPECT"

	bool gotUserInfo = false
	if ( !isOffline )
	{
		bool canInvite = !friend.inparty && SteamParty_GetMemberCount() < 3

		toolTipData.actionHint2 = canInvite ? "#A_BUTTON_INVITE" : ""

		if ( friend.hardware == "STEAM" && !friend.inparty )
		{
			int count = GetFriendCount()
			for ( int i = 0; i < count; i++ )
			{
				if ( GetFriendSteamID( i ) == friend.id )
				{
					bool canJoin = GetFriendCanJoin( i ) || GetFriendCanJoinParty( i )
					toolTipData.actionHint3 = canJoin ? "#X_BUTTON_JOIN" : ""
					gotUserInfo = true
					RuiSetBool( rui, "partyInMatch", GetFriendInServer( i ) )
					RuiSetBool( rui, "partyIsFull", false )
					RuiSetString( rui, "privacy", canJoin ? "open" : "invite" )
					RuiSetInt( rui, "timeInMatch", 0 )
					break
				}
			}
		}
		else if ( friend.ingame && friend.hardware != "" && !friend.inparty )
		{
			CommunityUserInfo ornull userInfo = GetUserInfo( friend.hardware, friend.id )
			if ( userInfo != null )
			{
				expect CommunityUserInfo( userInfo )
				toolTipData.actionHint3 = userInfo.isJoinable ? "X_BUTTON_JOIN" : ""

				gotUserInfo = true
				RuiSetBool( rui, "partyInMatch", userInfo.partyInMatch )
				RuiSetBool( rui, "partyIsFull", userInfo.partyFull )
				RuiSetString( rui, "privacy", userInfo.privacySetting )
				RuiSetInt( rui, "timeInMatch", int( Time() - userInfo.lastServerChangeTime ) )
			}
		}
	}

	if ( !gotUserInfo )
	{
		RuiSetBool( rui, "partyInMatch", false )
		RuiSetBool( rui, "partyIsFull", false )
		RuiSetString( rui, "privacy", "invite" )
		RuiSetInt( rui, "timeInMatch", 0 )
	}

	Hud_SetToolTipData( button, toolTipData )
}


void function FriendButton_OnActivate( var panel, var button, int index )
{
	int friendOffset = s_socialFile.panePageIndex * FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS
	int friendIdx = friendOffset + index
	if ( friendIdx < 0 || friendIdx >= s_socialFile.friends.len() )
		return

	Friend friend = s_socialFile.friends[friendIdx]
	s_socialFile.actionFriend = friend
	s_socialFile.actionButton = button

	if ( !CanPlayerInviteDebounce( button ) )
		return

	if ( SteamParty_InviteFriend( friendIdx ) )
	{
		HudElem_SetRuiArg( button, "actionSendTime", Time(), eRuiArgType.GAMETIME )
		HudElem_SetRuiArg( button, "actionString", "#INVITE_SENT" )
		EmitUISound( "menu_accept" )
	}
}


bool function CanPlayerInviteDebounce( var button )
{
	if ( !(button in s_socialFile.nextInviteTimes) )
		s_socialFile.nextInviteTimes[button] <- 0.0

	float lastInviteTime = s_socialFile.nextInviteTimes[button]

	if ( Time() - lastInviteTime < 2.0 )
	{
		s_socialFile.nextInviteTimes[button] = Time() - 1.0;
		return false
	}

	s_socialFile.nextInviteTimes[button] = Time();
	return true
}


bool function MyFriendButton_OnKeyPress( var button, int keyId, bool isDown )
{
	if ( !isDown )
		return false

	if ( keyId != KEY_F && keyId != BUTTON_Y )
		return false

	Friend friend
	friend.status = eFriendStatus.ONLINE_INGAME
	friend.name = GetPlayerName()
	friend.hardware = "STEAM"
	friend.ingame = true
	string localSteamId = GetLocalSteamID()
	friend.id = localSteamId != "" ? localSteamId : GetPlayerUID()

	int partyCount = SteamParty_GetMemberCount()
	friend.presence = Localize( "#PARTY_N_N", partyCount > 0 ? partyCount : 1, 3 )
	friend.inparty = SteamParty_IsInParty()

	InspectFriend( friend )

	return true
}


bool function FriendButton_OnKeyPress( var panel, var button, int index, int keyId, bool isDown )
{
	if ( !isDown )
		return false

	if ( keyId != KEY_F && keyId != BUTTON_Y )
		return false

	int friendOffset = s_socialFile.panePageIndex * FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS
	Friend friend    = s_socialFile.friends[friendOffset + index]

	s_socialFile.actionButton = button
	InspectFriend( friend )
	return true
}


void function InspectFriend( Friend friend )
{
	s_socialFile.actionFriend = friend

	printt( "Inspect", friend.name, friend.id, friend.hardware )
	EmitUISound( "UI_Menu_FriendInspect" )
	AdvanceMenu( GetMenu( "InspectMenu" ) )
}


void function FriendButton_OnJoin( var panel, var button, int index )
{
	int friendOffset = s_socialFile.panePageIndex * FRIEND_GRID_ROWS * FRIEND_GRID_COLUMNS
	int friendIdx = friendOffset + index
	if ( friendIdx < 0 || friendIdx >= s_socialFile.friends.len() )
		return

	if ( GetFriendCanJoin( friendIdx ) || GetFriendCanJoinParty( friendIdx ) )
	{
		EmitUISound( "menu_accept" )
		ConnectToFriend( friendIdx )
		CloseActiveMenuNoParms()
	}
}


bool function TryConnectToSteamFriendByUID( string uid )
{
	if ( uid == "" )
		return false

	int count = GetFriendCount()
	for ( int i = 0; i < count; i++ )
	{
		if ( GetFriendSteamID( i ) == uid && (GetFriendCanJoin( i ) || GetFriendCanJoinParty( i )) )
		{
			ConnectToFriend( i )
			return true
		}
	}
	return false
}

void function OnJoinUserDialogResult( int result )
{
	switch ( result )
	{
		case eDialogResult.YES:
			if ( TryConnectToSteamFriendByUID( s_socialFile.actionFriend.id ) )
			{
				HudElem_SetRuiArg( s_socialFile.actionButton, "actionString", "#JOIN_SUCCESS" )
				CloseActiveMenuNoParms()
			}
			else
			{
				HudElem_SetRuiArg( s_socialFile.actionButton, "actionString", "#JOIN_FAIL" )
			}
	}
}


void function OnLeavePartyDialogResult( int result )
{
	switch ( result )
	{
		case eDialogResult.YES:
		{
			if ( IsInParty( s_socialFile.actionFriend.id ) )
				return

			SteamParty_Leave()
			HudElem_SetRuiArg( s_socialFile.actionButton, "actionSendTime", Time(), eRuiArgType.GAMETIME )
			if ( TryConnectToSteamFriendByUID( s_socialFile.actionFriend.id ) )
			{
				HudElem_SetRuiArg( s_socialFile.actionButton, "actionString", "#JOIN_SUCCESS" )
				CloseActiveMenuNoParms()
			}
			else
			{
				HudElem_SetRuiArg( s_socialFile.actionButton, "actionString", "#JOIN_FAIL" )
			}

			break
		}
	}
}


void function OnBringPartyDialogResult( int result )
{
	switch ( result )
	{
		case eDialogResult.YES:
			if ( IsInParty( s_socialFile.actionFriend.id ) )
				return

			HudElem_SetRuiArg( s_socialFile.actionButton, "actionSendTime", Time(), eRuiArgType.GAMETIME )
			if ( TryConnectToSteamFriendByUID( s_socialFile.actionFriend.id ) )
			{
				HudElem_SetRuiArg( s_socialFile.actionButton, "actionString", "#JOIN_SUCCESS" )
				CloseActiveMenuNoParms()
			}
			else
			{
				HudElem_SetRuiArg( s_socialFile.actionButton, "actionString", "#JOIN_FAIL" )
			}
			break

		case eDialogResult.NO:
			ConfirmDialogData data
			data.headerText = "#LEAVE_PARTY"
			data.messageText = "#LEAVE_PARTY_TO_JOIN"
			data.resultCallback = OnLeavePartyDialogResult

			OpenConfirmDialogFromData( data )
			AdvanceMenu( GetMenu( "ConfirmDialog" ) )
			break
	}
}


void function FriendButton_OnInspect( var panel, var button, int index )
{
	s_socialFile.actionFriend = s_socialFile.friends[index]
	AdvanceMenu( GetMenu( "InspectMenu" ) )
}


void function FriendButton_OnGetFocus( var panel, var button, int index )
{
	Friend friend = s_socialFile.friends[index]
	if ( friend.hardware != "" && friend.hardware != "STEAM" && friend.id != "" )
		CommunityUserInfo ornull userInfo = GetUserInfo( friend.hardware, friend.id )
}


void function OnLeavePartyButton_Activate( var button )
{
	SteamParty_Leave()
	EmitUISound( "menu_back" )
}


void function OnPartyPrivacyButton_Activate( var button )
{
	if ( Hud_IsLocked( button ) )
		return

	if ( GetConVarString( "party_privacy" ) == "open" )
	{
		SetConVarString( "party_privacy", "invite" )
		SteamParty_SetPrivacy( true )
	}
	else
	{
		SetConVarString( "party_privacy", "open" )
		SteamParty_SetPrivacy( false )
	}
}


void function OnLastSquadInvitePrivacyButton_Activate( var button )
{
	if ( Hud_IsLocked( button ) )
		return


	if ( s_socialFile.cachedMatchPreferenceFlags & eMatchPreferenceFlags.LAST_SQUAD_INVITE_OPT_OUT )
	{
		ClientCommand( "ClearMatchPreferencesFlag " + string( eMatchPreferenceFlags.LAST_SQUAD_INVITE_OPT_OUT ) )
		s_socialFile.cachedMatchPreferenceFlags = s_socialFile.cachedMatchPreferenceFlags & ~eMatchPreferenceFlags.LAST_SQUAD_INVITE_OPT_OUT
	}
	else
	{
		ClientCommand( "SetMatchPreferencesFlag " + string( eMatchPreferenceFlags.LAST_SQUAD_INVITE_OPT_OUT ) )
		s_socialFile.cachedMatchPreferenceFlags = s_socialFile.cachedMatchPreferenceFlags | eMatchPreferenceFlags.LAST_SQUAD_INVITE_OPT_OUT
	}
}

#if PC_PROG
void function UpdateSteamButton()
{
	var button = s_socialFile.steamButton
	if ( IsSteamReady() )
	{
		Hud_SetLocked( button, false )
		Hud_Show( button )
		HudElem_SetRuiArg( s_socialFile.steamButton, "buttonText", "INVITE STEAM FRIENDS" )
	}
	else
	{
		Hud_SetLocked( button, true )
		Hud_Hide( button )
		HudElem_SetRuiArg( s_socialFile.steamButton, "buttonText", "" )
	}
}
#endif

#if PC_PROG
void function OnSteamLinkButton_Activate( var button )
{
	if ( IsSteamReady() )
	{
		SteamParty_OpenInviteDialog()
	}
}

void function OnUnlinkSteamAccountResult( int result )
{
	// Legacy Origin-Steam unlinking removed; Steam is the primary platform.
}

#endif

void function PreviewFriendCosmetics( bool isForLocalPlayer, CommunityUserInfo ornull userInfoOrNull )
{
	Signal( uiGlobal.signalDummy, "HaltPreviewFriendCosmetics" )
	EndSignal( uiGlobal.signalDummy, "HaltPreviewFriendCosmetics" )

	SetupMenuGladCard( s_inspectFile.combinedCard, "card", isForLocalPlayer )

	string introQuipSoundEventName = ""

	if ( isForLocalPlayer )
	{
		if ( LoadoutSlot_IsReady( LocalClientEHI(), Loadout_CharacterClass() ) )
		{
			ItemFlavor character = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterClass() )
			if ( LoadoutSlot_IsReady( LocalClientEHI(), Loadout_CharacterIntroQuip( character ) ) )
			{
				ItemFlavor introQuip = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterIntroQuip( character ) )
				introQuipSoundEventName = CharacterIntroQuip_GetVoiceSoundEvent( introQuip )
			}
		}

		entity player      = GetUIPlayer()
		Ranked_SetupMenuGladCard( player )
	}
	else
	{
		CommunityUserInfo userInfo = expect CommunityUserInfo(userInfoOrNull)
		#if DEVELOPER
			DEV_PrintUserInfo( userInfo )
		#endif

		SendMenuGladCardPreviewString( eGladCardPreviewCommandType.NAME, 0, userInfo.name )

		ItemFlavor character = GetItemFlavorForCommunityUserInfo( userInfo, ePlayerStryderCharDataArraySlots.CHARACTER, eItemType.character )
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.CHARACTER, 0, character )

		ItemFlavor skin = GetItemFlavorForCommunityUserInfo( userInfo, ePlayerStryderCharDataArraySlots.CHARACTER_SKIN, eItemType.character_skin )
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.SKIN, 0, skin )

		RunClientScript( "UIToClient_PreviewCharacterSkin", ItemFlavor_GetNetworkIndex_DEPRECATED( skin ), ItemFlavor_GetNetworkIndex_DEPRECATED( character ) )

		ItemFlavor frame = GetItemFlavorForCommunityUserInfo( userInfo, ePlayerStryderCharDataArraySlots.BANNER_FRAME, eItemType.gladiator_card_frame )
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.FRAME, 0, frame )

		ItemFlavor stance = GetItemFlavorForCommunityUserInfo( userInfo, ePlayerStryderCharDataArraySlots.BANNER_STANCE, eItemType.gladiator_card_stance )
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.STANCE, 0, stance )

		for ( int badgeIndex = 0; badgeIndex < GLADIATOR_CARDS_NUM_BADGES; badgeIndex++ )
		{
			ItemFlavor badge = GetBadgeItemFlavorForCommunityUserInfo( userInfo, character, badgeIndex )
			int dataInteger  = GetBadgeDataIntegerFromCommunityUserInfo( userInfo, badgeIndex )
			SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.BADGE, badgeIndex, badge, dataInteger )
		}

		for ( int trackerIndex = 0; trackerIndex < GLADIATOR_CARDS_NUM_TRACKERS; trackerIndex++ )
		{
			ItemFlavor tracker = GetTrackerItemFlavorForCommunityUserInfo( userInfo, character, trackerIndex )
			int dataInteger    = GetTrackerDataIntegerFromCommunityUserInfo( userInfo, trackerIndex )
			SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.TRACKER, trackerIndex, tracker, dataInteger )
		}

		ItemFlavor introQuip = GetItemFlavorForCommunityUserInfo( userInfo, ePlayerStryderCharDataArraySlots.CHARACTER_INTRO_QUIP, eItemType.gladiator_card_intro_quip )
		introQuipSoundEventName = CharacterIntroQuip_GetVoiceSoundEvent( introQuip )

		int rankShouldShow = IsRankedPlaylist( Lobby_GetSelectedPlaylist() ) ? 1 : 0
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.RANKED_SHOULD_SHOW, rankShouldShow, null )
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.RANKED_DATA, userInfo.rankedLadderPos, null, userInfo.rankScore )
	}

	OnThreadEnd( void function() : ( introQuipSoundEventName ) {
		SetupMenuGladCard( null, "", false )

		if ( introQuipSoundEventName != "" )
			StopUISoundByName( introQuipSoundEventName )
	} )


	if ( introQuipSoundEventName != "" )
	{
		wait 0.7
		EmitUISound( introQuipSoundEventName )
	}

	WaitForever()
}


void function InviteFriend( Friend friend )
{
	if ( friend.id == "" )
		return

	printt( "InviteFriend (Steam) id:", friend.id )
	SteamParty_InviteSteamID( friend.id )
}


void function InitInspectMenu( var newMenuArg )
{
	var menu = GetMenu( "InspectMenu" )

	s_inspectFile.menu = menu
	s_inspectFile.combinedCard = Hud_GetChild( menu, "CombinedCard" )

	var statTabs           = Hud_GetChild( menu, "TabsCommon" )
	var summaryPanel       = Hud_GetChild( menu, "StatsSummaryPanel" )
	var seasonSelectButton = Hud_GetChild( menu, "SelectSeasonButton" )

	ShPlayerStatCards_Init()

	s_inspectFile.statTabsPanel = statTabs

	s_inspectFile.statsSummaryPanel = summaryPanel

	s_inspectFile.statsSummaryRui = Hud_GetChild( summaryPanel, "LifetimeAndSeasonalStats" )
	s_inspectFile.statsSeasonButton = seasonSelectButton
	Hud_AddEventHandler( s_inspectFile.statsSeasonButton, UIE_CLICK, SelectSeasonButton_OnActivate )

	ToolTipData buttonToolTipData
	buttonToolTipData.descText = "#STATS_TOOLTIP_SELECT_SEASON"
	Hud_SetToolTipData( s_inspectFile.statsSeasonButton, buttonToolTipData )

	s_inspectFile.menuHeaderRui = Hud_GetRui( Hud_GetChild( menu, "MenuHeader" ) )
	s_inspectFile.decorationRui = Hud_GetRui( Hud_GetChild( menu, "Decoration" ) )

	AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, InspectMenu_OnOpen )
	AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, InspectMenu_OnClose )

	AddMenuFooterOption( menu, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
	AddMenuFooterOption( menu, LEFT, BUTTON_Y, true, "#Y_BUTTON_VIEW_PROFILE", "#VIEW_PROFILE", OnViewProfile )
}


void function InspectMenu_OnOpen()
{
	UI_SetPresentationType( ePresentationType.WEAPON_CATEGORY )

	RuiSetString( s_inspectFile.menuHeaderRui, "menuName", s_socialFile.actionFriend.name )
	RuiSetGameTime( s_inspectFile.decorationRui, "initTime", Time() )

	AddCallbackAndCallNow_UserInfoUpdated( OnUserInfoUpdated )

	EmitUISound( "ui_menu_friendinspect" )
}


int function Skyhook_FindSteamPartyMemberIndexByUID( string uid )
{
	if ( uid == "" )
		return -1

	int count = SteamParty_GetMemberCount()
	for ( int i = 0; i < count; i++ )
	{
		if ( SteamParty_GetMemberSteamID( i ) == uid )
			return i
	}
	return -1
}

ItemFlavor ornull function Skyhook_ResolveUIFlavorOrNull( string refOrGuid, int expectedType )
{
	if ( refOrGuid == "" )
		return null

	int guid = ConvertItemFlavorGUIDStringToGUID( refOrGuid )
	if ( IsValidItemFlavorGUID( guid ) )
	{
		ItemFlavor flav = GetItemFlavorByGUID( guid )
		if ( ItemFlavor_GetType( flav ) == expectedType )
			return flav
	}

	if ( IsValidItemFlavorHumanReadableRef( refOrGuid ) )
	{
		ItemFlavor flav = GetItemFlavorByHumanReadableRef( refOrGuid )
		if ( ItemFlavor_GetType( flav ) == expectedType )
			return flav
	}

	return null
}

void function PreviewSteamPartyFriendCosmetics( int partyIdx )
{
	Signal( uiGlobal.signalDummy, "HaltPreviewFriendCosmetics" )
	EndSignal( uiGlobal.signalDummy, "HaltPreviewFriendCosmetics" )

	SetupMenuGladCard( s_inspectFile.combinedCard, "card", false )

	string memberName = SteamParty_GetMemberName( partyIdx )
	string legendRef  = SteamParty_GetMemberLegend( partyIdx )
	string skinRef    = SteamParty_GetMemberSkin( partyIdx )

	SendMenuGladCardPreviewString( eGladCardPreviewCommandType.NAME, 0, memberName )

	ItemFlavor ornull charOrNull = Skyhook_ResolveUIFlavorOrNull( legendRef, eItemType.character )
	if ( charOrNull == null )
		charOrNull = GetItemFlavorByHumanReadableRef( "character_lifeline" )
	ItemFlavor character = expect ItemFlavor( charOrNull )
	SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.CHARACTER, 0, character )

	ItemFlavor ornull skinOrNull = Skyhook_ResolveUIFlavorOrNull( skinRef, eItemType.character_skin )
	if ( skinOrNull != null && CharacterSkin_GetCharacterFlavor( expect ItemFlavor( skinOrNull ) ) != character )
		skinOrNull = null
	if ( skinOrNull == null )
		skinOrNull = GetDefaultItemFlavorForLoadoutSlot( EHI_null, Loadout_CharacterSkin( character ) )
	ItemFlavor skin = expect ItemFlavor( skinOrNull )
	SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.SKIN, 0, skin )

	RunClientScript( "UIToClient_PreviewCharacterSkin", ItemFlavor_GetNetworkIndex_DEPRECATED( skin ), ItemFlavor_GetNetworkIndex_DEPRECATED( character ) )

	ItemFlavor frame = GetDefaultItemFlavorForLoadoutSlot( EHI_null, Loadout_GladiatorCardFrame( character ) )
	SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.FRAME, 0, frame )

	ItemFlavor stance = GetDefaultItemFlavorForLoadoutSlot( EHI_null, Loadout_GladiatorCardStance( character ) )
	SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.STANCE, 0, stance )

	for ( int badgeIndex = 0; badgeIndex < GLADIATOR_CARDS_NUM_BADGES; badgeIndex++ )
	{
		ItemFlavor badge = GetDefaultItemFlavorForLoadoutSlot( EHI_null, Loadout_GladiatorCardBadge( character, badgeIndex ) )
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.BADGE, badgeIndex, badge, 0 )
	}

	for ( int trackerIndex = 0; trackerIndex < GLADIATOR_CARDS_NUM_TRACKERS; trackerIndex++ )
	{
		ItemFlavor tracker = GetDefaultItemFlavorForLoadoutSlot( EHI_null, Loadout_GladiatorCardStatTracker( character, trackerIndex ) )
		int val = (trackerIndex == 0) ? SteamParty_GetMemberKills( partyIdx ) : 0
		SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.TRACKER, trackerIndex, tracker, val )
	}

	SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.RANKED_SHOULD_SHOW, 0, null )

	OnThreadEnd( void function() {
		SetupMenuGladCard( null, "", false )
	} )

	WaitForever()
}

void function OnUserInfoUpdated( string hardware, string id )
{
	string localSteamId = GetLocalSteamID()
	bool isForLocalPlayer = (s_socialFile.actionFriend.id == GetPlayerUID()) || (localSteamId != "" && s_socialFile.actionFriend.id == localSteamId)

	if ( s_socialFile.actionFriend.id == "" )
	{
		Hud_SetVisible( s_inspectFile.statsSummaryPanel, false )
		Hud_SetVisible( s_inspectFile.statsSeasonButton, false )
		return
	}

	if ( !isForLocalPlayer )
	{
		int steamIdx = Skyhook_FindSteamPartyMemberIndexByUID( s_socialFile.actionFriend.id )
		if ( steamIdx >= 0 )
		{
			thread PreviewSteamPartyFriendCosmetics( steamIdx )

			Hud_SetVisible( s_inspectFile.statsSummaryPanel, true )
			Hud_SetVisible( s_inspectFile.statsSeasonButton, false )
			StatCard_UpdateAndDisplayRemoteStats(
				s_inspectFile.statsSummaryRui,
				SteamParty_GetMemberLevel( steamIdx ),
				SteamParty_GetMemberXP( steamIdx ),
				SteamParty_GetMemberKills( steamIdx ),
				SteamParty_GetMemberDeaths( steamIdx ),
				SteamParty_GetMemberWins( steamIdx ),
				SteamParty_GetMemberDamage( steamIdx ),
				SteamParty_GetMemberMatches( steamIdx )
			)
			return
		}

		if ( s_socialFile.actionFriend.hardware == "" )
		{
			Hud_SetVisible( s_inspectFile.statsSummaryPanel, false )
			Hud_SetVisible( s_inspectFile.statsSeasonButton, false )
			return
		}
	}

	CommunityUserInfo ornull userInfoOrNull
	if ( !isForLocalPlayer )
	{
		userInfoOrNull = GetUserInfo( s_socialFile.actionFriend.hardware, s_socialFile.actionFriend.id )
		if ( userInfoOrNull == null )
		{
			Hud_SetVisible( s_inspectFile.statsSummaryPanel, false )
			Hud_SetVisible( s_inspectFile.statsSeasonButton, false )
			return
		}
	}

	thread PreviewFriendCosmetics( isForLocalPlayer, userInfoOrNull )

	Hud_SetVisible( s_inspectFile.statsSummaryPanel, isForLocalPlayer )

	array<ItemFlavor> revealedSeasons = StatCard_GetAvailableSeasons()
	Hud_SetVisible( s_inspectFile.statsSeasonButton, isForLocalPlayer )

	if ( !isForLocalPlayer )
		return

	if ( revealedSeasons.len() > 0 )
	{
		s_inspectFile.selectedSeasonGUID = ItemFlavor_GetGUIDString( revealedSeasons[ revealedSeasons.len() - 1 ] )
		s_inspectFile.selectedSeasonName = ItemFlavor_GetLongName( revealedSeasons[ revealedSeasons.len() - 1 ] )
		HudElem_SetRuiArg( s_inspectFile.statsSeasonButton, "buttonText", s_inspectFile.selectedSeasonName )
	}

	UpdatePlayerStatsDisplay( GetUIPlayer() )
}


void function InspectMenu_OnClose()
{
	Signal( uiGlobal.signalDummy, "HaltPreviewFriendCosmetics" )

	RunMenuClientFunction( "ClearAllCharacterPreview" )

	RemoveCallback_UserInfoUpdated( OnUserInfoUpdated )
}


void function OnViewProfile( var button )
{
	#if PC_PROG
		if ( !Steam_IsOverlayAvailable() )
		{
			ConfirmDialogData dialogData
			dialogData.headerText = "Steam Overlay Unavailable"
			dialogData.messageText = "Enable the Steam Overlay in Steam settings to view player profiles."
			dialogData.contextImage = $"ui/menu/common/dialog_notice"

			OpenOKDialogFromData( dialogData )
			return
		}
		Steam_OpenUserProfileOverlay( s_socialFile.actionFriend.id )
		return
	#endif

	ShowPlayerProfileCardForUID( s_socialFile.actionFriend.id )
}

void function SelectSeasonButton_OnActivate( var button )
{
	AdvanceMenu( s_inspectFile.statsSeasonPopUpMenu )
	Hud_SetSelected( s_inspectFile.statsSeasonButton, true )
}

void function InitSeasonSelectPopUp( var newMenuArg ) //
{
	var selectSeasonPopUpMenu = GetMenu( "StatsSeasonSelectPopUp" )
	s_inspectFile.statsSeasonPopUpMenu = selectSeasonPopUpMenu

	SetPopup( selectSeasonPopUpMenu, true )

	s_inspectFile.statsSeasonPopUp = Hud_GetChild( selectSeasonPopUpMenu, "SelectSeasonPopup" )
	AddMenuEventHandler( selectSeasonPopUpMenu, eUIEvent.MENU_OPEN, OnOpenSeasonSelectDialog )
	AddMenuEventHandler( selectSeasonPopUpMenu, eUIEvent.MENU_CLOSE, OnCloseSeasonSelectDialog )

	s_inspectFile.statsSeasonList = Hud_GetChild( s_inspectFile.statsSeasonPopUp, "SelectSeasonList" )

	s_inspectFile.statsSeasonCloseButton = Hud_GetChild( selectSeasonPopUpMenu, "CloseButton" )
	Hud_AddEventHandler( s_inspectFile.statsSeasonCloseButton, UIE_CLICK, OnSeasonCloseButton_Activate )
}

void function OnSeasonCloseButton_Activate( var button )
{
	CloseAllToTargetMenu( s_inspectFile.menu )
	Hud_SetSelected( s_inspectFile.statsSeasonButton, false )
}

void function OnOpenSeasonSelectDialog()
{
	foreach ( button, season in s_inspectFile.buttonToSeason )
	{
		Hud_RemoveEventHandler( button, UIE_CLICK, OnSeasonButton_Activate )
	}
	s_inspectFile.buttonToSeason.clear()


	var ownerButton = s_inspectFile.statsSeasonButton

	UIPos ownerPos   = REPLACEHud_GetAbsPos( ownerButton )
	UISize ownerSize = REPLACEHud_GetSize( ownerButton )

	array<ItemFlavor> seasonsAndRankedPeriods = []
	seasonsAndRankedPeriods.extend( StatCard_GetAvailableSeasonsAndRankedPeriods() )

	foreach ( ItemFlavor seasonOrRankedPeriod in seasonsAndRankedPeriods )
	{
		string guid = ItemFlavor_GetGUIDString( seasonOrRankedPeriod )
		if ( guid == "SAID01769158912" )
			seasonsAndRankedPeriods.removebyvalue( seasonOrRankedPeriod )
	}

	if ( seasonsAndRankedPeriods.len() == 0 )
		return

	Hud_Show( s_inspectFile.statsSeasonButton )

	Hud_InitGridButtons( s_inspectFile.statsSeasonList, seasonsAndRankedPeriods.len() )
	var scrollPanel = Hud_GetChild( s_inspectFile.statsSeasonList, "ScrollPanel" )
	for ( int i = 0; i < seasonsAndRankedPeriods.len(); i++ )
	{
		var button = Hud_GetChild( scrollPanel, ("GridButton" + i) )
		if ( i == 0 )
		{
			int popupHeight = (Hud_GetHeight( button ) * seasonsAndRankedPeriods.len())
			Hud_SetPos( s_inspectFile.statsSeasonPopUp, ownerPos.x, ownerPos.y/**/ )
			Hud_SetSize( s_inspectFile.statsSeasonPopUp, ownerSize.width, popupHeight )
			Hud_SetSize( s_inspectFile.statsSeasonList, ownerSize.width, popupHeight )

			if ( GetDpadNavigationActive() )
			{
				Hud_SetFocused( button )
				Hud_SetSelected( button, true )
			}
		}

		SeasonButton_Init( button, seasonsAndRankedPeriods[i] )
	}
}

void function OnCloseSeasonSelectDialog()
{
	Hud_SetSelected( s_inspectFile.statsSeasonButton, false )

	if ( GetDpadNavigationActive() )
		Hud_SetFocused( s_inspectFile.statsSeasonButton )
}

void function SeasonButton_Init( var button, ItemFlavor season )
{
	Assert( Hud_GetWidth( s_inspectFile.statsSeasonButton ) == Hud_GetWidth( button ), "Stats UI Assertion: " + Hud_GetWidth( s_inspectFile.statsSeasonButton ) + " != " + Hud_GetWidth( button ) )

	InitButtonRCP( button )
	var rui = Hud_GetRui( button )

	RuiSetString( rui, "buttonText", Localize( ItemFlavor_GetLongName( season ) ) )

	Hud_AddEventHandler( button, UIE_CLICK, OnSeasonButton_Activate )
	s_inspectFile.buttonToSeason[ button ] <- season
}

void function OnSeasonButton_Activate( var button )
{
	ItemFlavor selectedSeason = s_inspectFile.buttonToSeason[ button ]

	s_inspectFile.selectedSeasonName = ItemFlavor_GetLongName( selectedSeason )
	s_inspectFile.selectedSeasonGUID = ItemFlavor_GetGUIDString( selectedSeason )
	HudElem_SetRuiArg( s_inspectFile.statsSeasonButton, "buttonText", Localize( s_inspectFile.selectedSeasonName ) )
	Hud_SetSelected( s_inspectFile.statsSeasonButton, false )

	UpdatePlayerStatsDisplay()

	CloseAllToTargetMenu( s_inspectFile.menu )
}

void function UpdatePlayerStatsDisplay( entity player = null )
{
	if ( player == null )
	{
		player = GetUIPlayer()
	}

	UpdatePlayerAccountProgressBar( player )

	int refGUID                = ConvertItemFlavorGUIDStringToGUID( s_inspectFile.selectedSeasonGUID )
	ItemFlavor refFlavor       = GetItemFlavorByGUID( refGUID )
	bool isSelectedGUIDASeason = IsSeasonFlavor( refFlavor )

	if ( isSelectedGUIDASeason )
		UpdatePlayerSeasonBattlePassBadge( player, s_inspectFile.selectedSeasonGUID )
	else
		UpdatePlayerRankedBadge( player, s_inspectFile.selectedSeasonGUID )

	if ( s_inspectFile.selectedSeasonGUID == "" )
	{
		string ornull currentSeasonRefOrNull = GetCurrentStatSeasonRefOrNull()

		ItemFlavor mostRecentSeason = GetLatestSeason( GetUnixTimestamp() )
		string mostRecentSeasonRef  = ItemFlavor_GetGUIDString( mostRecentSeason )

		if ( currentSeasonRefOrNull != null )
			s_inspectFile.selectedSeasonGUID = expect string( currentSeasonRefOrNull )
		else if ( mostRecentSeasonRef != "" )
			s_inspectFile.selectedSeasonGUID = mostRecentSeasonRef
	}

	if ( s_inspectFile.selectedSeasonGUID == "" )
		StatCard_UpdateAndDisplayStats( s_inspectFile.statsSummaryRui, player )
	else
		StatCard_UpdateAndDisplayStats( s_inspectFile.statsSummaryRui, player, s_inspectFile.selectedSeasonGUID )
}

void function UpdatePlayerAccountProgressBar( entity player )
{
	int xpProgress            = GetPlayerAccountXPProgress( ToEHI( player ) )
	int accountLevel          = GetAccountLevelForXP( xpProgress )
	int xpForAccountLevel     = GetTotalXPToCompleteAccountLevel( accountLevel - 1 )
	int xpForNextAccountLevel = GetTotalXPToCompleteAccountLevel( accountLevel )
	float accountFrac         = GraphCapped( xpProgress, xpForAccountLevel, xpForNextAccountLevel, 0.0, 1.0 )

	StatCard_ConstructAccountProgressBar( s_inspectFile.statsSummaryRui, accountLevel, accountFrac )
}

void function UpdatePlayerSeasonBattlePassBadge( entity player, string seasonRef = "" )
{
	Assert( seasonRef != "", "Stat Card UI: Cannot update season battle pass badge without a season ref" )

	SettingsAssetGUID seasonGUID = ConvertItemFlavorGUIDStringToGUID( seasonRef )
	ItemFlavor season            = GetItemFlavorByGUID( seasonGUID )
	ItemFlavor battlePass        = Season_GetBattlePass( season )

	int battlePassXP = GetPlayerBattlePassXPProgress( ToEHI( player ), battlePass, true )

	int battlePassLevel = GetBattlePassLevelForXP( battlePass, battlePassXP )

	StatCard_ConstructBattlePassLevelBadge( s_inspectFile.statsSummaryRui, player, battlePassLevel, seasonRef )
}

void function UpdatePlayerRankedBadge( entity player, string rankedPeriodRef = "" )
{
	Assert( rankedPeriodRef != "", "Stat Card UI: Cannot update ranked badge without a ranked period GUID" )

	StatCard_ConstructRankedBadge( s_inspectFile.statsSummaryRui, player, rankedPeriodRef )
}