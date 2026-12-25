// The "pick one of two" upgrade menu that opens over the HUD.

global function UpgradeSelectionMenu_Init

#if UI || CLIENT
global function UpgradeSelectionMenu_IsActive
#endif

#if UI
global function ClientToUi_SetUpgradeSelectionOpen
#endif

#if CLIENT
global function UpgradeSelectionMenu_Open
global function UpgradeSelectionMenu_HandleKeyInput
global function UpgradeSelectionMenu_MockSelection
global function UpgradeSelectionMenu_UpdateChoices
#endif

#if UI
struct
{
	bool isOpen
} file
#endif

#if CLIENT
const string WHEEL_SOUND_ON_FOCUS = "menu_focus"
const string WHEEL_SOUND_ON_CLOSE = "menu_back"
const float MOCK_UPGRADE_SELECTION_WAIT_TIME = 0.5
const float MOUSE_PAD_RADIUS = 200.0
const float MOUSE_PAD_DEADZONE = 25.0

struct
{
	var    rui
	int    currentChoice = -1
	float  openTime = -1000.0
	vector mousePad = <0, 0, 0>
} file
#endif


void function UpgradeSelectionMenu_Init()
{
	#if CLIENT
		RegisterSignal( "UpgradeSelectionMenuClose" )
		AddOnSpectatorTargetChangedCallback( UpgradeSelectionMenu_OnSpectatorChanged )
	#endif

	#if UI
		file.isOpen = false
	#endif
}


#if UI
void function ClientToUi_SetUpgradeSelectionOpen( bool open )
{
	file.isOpen = open
}
#endif


#if UI || CLIENT
bool function UpgradeSelectionMenu_IsActive()
{
	#if CLIENT
		return file.rui != null
	#endif

	#if UI
		return file.isOpen
	#endif
}
#endif


#if CLIENT
void function UpgradeSelectionMenu_Open()
{
	entity player = GetLocalViewPlayer()
	if ( UpgradeSelectionMenu_IsActive() || !IsValid( player ) || !IsAlive( player ) )
		return

	if ( player.ContextAction_IsMeleeExecution() || player.ContextAction_IsMeleeExecutionTarget() )
		return

	RunUIScript( "ClientToUi_SetUpgradeSelectionOpen", true )

	file.rui = CreateCockpitPostFXRui( $"ui/upgrade_core_selection_menu.rpak", RUI_SORT_SCREENFADE + 2 )
	file.openTime = Time()
	file.mousePad = <0, 0, 0>
	UpgradeSelectionMenu_SetChoice( -1 )

	HudInputContext inputContext
	inputContext.keyInputCallback = UpgradeSelectionMenu_HandleKeyInput
	inputContext.viewInputCallback = UpgradeSelectionMenu_HandleViewInput
	inputContext.hudInputFlags = (HIF_BLOCK_WAYPOINT_FOCUS)
	HudInput_PushContext( inputContext )

	thread UpgradeSelectionMenu_CloseOnDamage( player )
	UpgradeSelectionMenu_UpdateChoices( player )
}


void function UpgradeSelectionMenu_Close()
{
	if ( !UpgradeSelectionMenu_IsActive() )
		return

	RuiDestroyIfAlive( file.rui )
	file.rui = null
	HudInput_PopContext()
	RunUIScript( "ClientToUi_SetUpgradeSelectionOpen", false )

	entity player = GetLocalViewPlayer()
	if ( IsValid( player ) )
	{
		UpgradeCore_UpdateMeterRuiVisibility( player )
		player.Signal( "UpgradeSelectionMenuClose" )
	}
}


void function UpgradeSelectionMenu_UpdateChoices( entity player )
{
	if ( !UpgradeSelectionMenu_IsActive() || !IsValid( player ) || player != GetLocalViewPlayer() )
		return

	array<UpgradeCoreChoice> upgrades = UpgradeCore_GetUpgradesForPlayer( player )
	array<int> choices = UpgradeCore_GetCurrentLevelChoices( player )
	array<string> prefixes = [ "first", "second" ]
	foreach ( i, index in choices )
	{
		RuiSetString( file.rui, prefixes[i] + "ChoiceTitle", Localize( upgrades[ index ].title ) )
		RuiSetString( file.rui, prefixes[i] + "ChoiceDesc", Localize( upgrades[ index ].shortDesc ) )
		RuiSetImage( file.rui, prefixes[i] + "ChoiceImage", upgrades[ index ].icon )
	}

	if ( choices.len() > 0 )
		RuiSetInt( file.rui, "upgradeTier", UpgradeCore_GetArmorTierForLevel( choices[0] / UPGRADE_CORE_UPGRADES_PER_LEVEL + 1 ) )

	UpgradeCore_UpdateMeterRuiVisibility( player )
}


void function UpgradeSelectionMenu_CloseOnDamage( entity player )
{
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "UpgradeSelectionMenuClose" )

	OnThreadEnd(
		function() : ()
		{
			UpgradeSelectionMenu_Close()
		}
	)

	int health = player.GetHealth()
	int shields = player.GetShieldHealth()
	while ( player.GetHealth() >= health && player.GetShieldHealth() >= shields )
	{
		health = player.GetHealth()
		shields = player.GetShieldHealth()
		wait 0.05
	}
}


bool function UpgradeSelectionMenu_HandleKeyInput( int key )
{
	if ( !UpgradeSelectionMenu_IsActive() || GetLocalClientPlayer() != GetLocalViewPlayer() )
		return false

	switch ( key )
	{
		case KEY_1:
		case KEY_2:
			UpgradeSelectionMenu_Pick( key == KEY_1 ? 0 : 1 )
			UpgradeSelectionMenu_CloseWithSound()
			return true

		case BUTTON_A:
		case MOUSE_LEFT:
			if ( file.currentChoice >= 0 )
				UpgradeSelectionMenu_Pick( file.currentChoice )
			UpgradeSelectionMenu_CloseWithSound()
			return true

		case BUTTON_B:
		case KEY_ESCAPE:
		case MOUSE_RIGHT:
			UpgradeSelectionMenu_CloseWithSound()
			return true
	}

	if ( ButtonIsBoundToPing( key ) )
	{
		UpgradeSelectionMenu_CloseWithSound()
		return true
	}

	// These close the menu but still do what they normally do.
	foreach ( action in [ "+melee", "+weaponcycle", "+offhand1", "+offhand4", "+use" ] )
	{
		if ( ButtonIsBoundToAction( key, action ) )
		{
			UpgradeSelectionMenu_CloseWithSound()
			break
		}
	}

	return false
}


void function UpgradeSelectionMenu_CloseWithSound()
{
	UpgradeSelectionMenu_Close()
	if ( IsValid( GetLocalViewPlayer() ) )
		EmitSoundOnEntity( GetLocalViewPlayer(), WHEEL_SOUND_ON_CLOSE )
}


void function UpgradeSelectionMenu_Pick( int choice )
{
	array<int> choices = UpgradeCore_GetCurrentLevelChoices( GetLocalViewPlayer() )
	if ( choice < choices.len() )
		UpgradeCore_SelectOption( choices[ choice ] )
}


// Plays back the pick of the player being spectated.
void function UpgradeSelectionMenu_MockSelection( int upgradeIndex )
{
	entity player = GetLocalViewPlayer()
	UpgradeSelectionMenu_Open()
	if ( !UpgradeSelectionMenu_IsActive() )
		return

	player.EndSignal( "OnDestroy" )
	player.EndSignal( "UpgradeSelectionMenuClose" )

	wait MOCK_UPGRADE_SELECTION_WAIT_TIME
	UpgradeSelectionMenu_SetChoice( upgradeIndex % UPGRADE_CORE_UPGRADES_PER_LEVEL )
	EmitSoundOnEntity( player, WHEEL_SOUND_ON_FOCUS )

	wait MOCK_UPGRADE_SELECTION_WAIT_TIME
	EmitSoundOnEntity( player, UPGRADE_SELECTED_SOUND )
	UpgradeSelectionMenu_Close()
}


void function UpgradeSelectionMenu_OnSpectatorChanged( entity spectatingPlayer, entity oldSpectatorTarget, entity newSpectatorTarget )
{
	UpgradeSelectionMenu_Close()
}


vector function UpgradeSelectionMenu_ProcessMouse( float deltaX, float deltaY )
{
	file.mousePad = <file.mousePad.x + deltaX, file.mousePad.y + deltaY, 0.0>

	float distance = Length( file.mousePad )
	if ( distance > MOUSE_PAD_RADIUS )
		file.mousePad = file.mousePad / distance * MOUSE_PAD_RADIUS

	return distance < MOUSE_PAD_DEADZONE ? <0, 0, 0> : Normalize( file.mousePad )
}


bool function UpgradeSelectionMenu_HandleViewInput( float x, float y )
{
	if ( !UpgradeSelectionMenu_IsActive() || GetLocalClientPlayer() != GetLocalViewPlayer() )
		return false

	bool isController = IsControllerModeActive()
	if ( !isController && Time() - file.openTime < 0.01 )
		return false

	vector inputVec = isController ? <x, y, 0.0> : UpgradeSelectionMenu_ProcessMouse( x, y )
	bool isPointing = Length( inputVec ) > ( file.currentChoice < 0 ? 0.8 : 0.4 )
	RuiSetFloat2( file.rui, "inputVec", isPointing ? Normalize( inputVec ) : <0, 0, 0> )

	// Left is the first upgrade and right is the second.
	if ( isPointing && inputVec.x != 0.0 )
	{
		int choice = inputVec.x < 0.0 ? 0 : 1
		if ( choice != file.currentChoice )
		{
			EmitSoundOnEntity( GetLocalViewPlayer(), WHEEL_SOUND_ON_FOCUS )
			UpgradeSelectionMenu_SetChoice( choice )
		}
	}

	return true
}


void function UpgradeSelectionMenu_SetChoice( int choice )
{
	file.currentChoice = choice
	RuiSetInt( file.rui, "highlightedChoice", choice )
}
#endif
