global function InitCharacterCardsPanel
global function SetCardPropertyIndex
global function GetCardPropertyIndex
global function CharacterCardsPanel_CreateTabs

struct
{
	var panel
	var headerRui

	int               propertyIndex = 0
	var               combinedCard

	ItemFlavor ornull lastNewnessCharacter

} file

void function InitCharacterCardsPanel( var panel )
{
	file.panel = panel
	file.headerRui = Hud_GetRui( Hud_GetChild( panel, "Header" ) )

	SetPanelTabTitle( panel, "#BANNER" )
	RuiSetString( file.headerRui, "title", "" )
	RuiSetString( file.headerRui, "collected", "" )

	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, CharacterCardsPanel_OnShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, CharacterCardsPanel_OnHide )

	file.combinedCard = Hud_GetChild( panel, "CombinedCard" )

	AddCallback_OnTopLevelCustomizeContextChanged( panel, CharacterCardsPanel_OnCustomizeContextChanged )
}


void function CharacterCardsPanel_CreateTabs()
{
	AddCardTab( "CardFramesPanel", "#FRAME", 140 )
	if ( GLADIATOR_CARDS_POSES_ENABLED )
		AddCardTab( "CardPosesPanel", "#POSE", 130 )
	AddCardTab( "CardBadgesPanel", "#BADGES", 150 )
	AddCardTab( "CardTrackersPanel", "#TRACKERS", 180 )
	AddCardTab( "IntroQuipsPanel", "#INTRO_QUIP", 170 )
	AddCardTab( "KillQuipsPanel", "#KILL_QUIP", 170 )
}


void function AddCardTab( string panelName, string title, int width )
{
	SetTabBaseWidth( AddTab( file.panel, Hud_GetChild( file.panel, panelName ), Localize( title ).toupper() ), width )
}


void function CharacterCardsPanel_OnShow( var panel )
{
	UI_SetPresentationType( ePresentationType.CHARACTER_CARD )
	SetCardPropertyIndex( 0 )
	CharacterCardsPanel_Update()
	ActivateTab( GetTabDataForPanel( file.panel ), 0 )
}


void function CharacterCardsPanel_OnCustomizeContextChanged( var panel )
{
	if ( !IsPanelActive( file.panel ) )
		return

	CharacterCardsPanel_Update()
}


void function CharacterCardsPanel_Update()
{
	SetupMenuGladCard( file.combinedCard, "card", true )
	SendMenuGladCardPreviewCommand( eGladCardPreviewCommandType.CHARACTER, 0, GetTopLevelCustomizeContext() )

	UpdateNewnessCallbacks()
}


void function CharacterCardsPanel_OnHide( var panel )
{
	ClearNewnessCallbacks()
	HideVisibleTabBodies( GetTabDataForPanel( panel ) )

	SetupMenuGladCard( null, "", true )
}


void function SetCardPropertyIndex( int propertyIndex )
{
	file.propertyIndex = propertyIndex
}


int function GetCardPropertyIndex()
{
	return file.propertyIndex
}


void function UpdateNewnessCallbacks()
{
	if ( !IsTopLevelCustomizeContextValid() )
		return

	ClearNewnessCallbacks()

	ItemFlavor character = GetTopLevelCustomizeContext()
	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardFramesSectionButton[character], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardFramesPanel" ) )
	if ( GLADIATOR_CARDS_POSES_ENABLED )
		Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardStancesSectionButton[character], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardPosesPanel" ) )
	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardBadgesSectionButton[character], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardBadgesPanel" ) )
	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardTrackersSectionButton[character], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardTrackersPanel" ) )
	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.CharacterIntroQuipSectionButton[character], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "IntroQuipsPanel" ) )
	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.CharacterKillQuipSectionButton[character], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "KillQuipsPanel" ) )
	file.lastNewnessCharacter = character
}


void function ClearNewnessCallbacks()
{
	if ( file.lastNewnessCharacter == null )
		return

	Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardFramesSectionButton[expect ItemFlavor( file.lastNewnessCharacter )], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardFramesPanel" ) )
	if ( GLADIATOR_CARDS_POSES_ENABLED )
		Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardStancesSectionButton[expect ItemFlavor( file.lastNewnessCharacter )], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardPosesPanel" ) )
	Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardBadgesSectionButton[expect ItemFlavor( file.lastNewnessCharacter )], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardBadgesPanel" ) )
	Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.GCardTrackersSectionButton[expect ItemFlavor( file.lastNewnessCharacter )], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "CardTrackersPanel" ) )
	Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.CharacterIntroQuipSectionButton[expect ItemFlavor( file.lastNewnessCharacter )], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "IntroQuipsPanel" ) )
	Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.CharacterKillQuipSectionButton[expect ItemFlavor( file.lastNewnessCharacter )], OnNewnessQueryChangedUpdatePanelTab, GetPanel( "KillQuipsPanel" ) )
	file.lastNewnessCharacter = null
}