//=========================================================
//	mp/levels/mp_rr_desertlands_mu2.nut
//	World's Edge Season 6 (MU2) Server Map Init
//	Includes Countdown Silo hatch & rising loot platform (S21 backport)
//=========================================================

global function CodeCallback_MapInit

const string SILO_PANEL_SCRIPTNAME            = "silo_doors_panel"
const asset  SILO_PANEL_MDL                   = $"mdl/beacon/crane_room_monitor_console.rmdl"
const string SILO_MOVER_SCRIPTNAME            = "silo_platform_mover"
const string SILO_PATH_SCRIPTNAME             = "silo_platform_mover_path_end"
const string SILO_DOOR_FLAG_END               = "drillsite_bunker_1_complete"
const string SILO_DOOR_LEFT_SCRIPTNAME        = "silo_door_left"
const string SILO_DOOR_LEFT_MOVER_SCRIPTNAME  = "silo_door_left_mover"
const string SILO_DOOR_RIGHT_SCRIPTNAME       = "silo_door_right"
const string SILO_DOOR_RIGHT_MOVER_SCRIPTNAME = "silo_door_right_mover"

const string SILO_PANEL_ACTIVATE_SFX = "Desertlands_MU2_Silo_Open"
const string SILO_DOORS_OPEN_SFX     = "Desertlands_Fortress_Interactive_Panel"
const string SILO_ELEVATOR_LOOP_SFX  = "Desertlands_MU2_Silo_Ascend_LP"
const string SILO_ELEVATOR_STOP_SFX  = "Desertlands_MU2_Silo_Ascend_End"

struct
{
	bool siloDoorHasBeenActivated = false
} file

void function CodeCallback_MapInit()
{
	Desertlands_SetTrainEnabled( false )
	Desertlands_MapInit_Common()

	PrecacheModel( SILO_PANEL_MDL )
	AddCallback_EntitiesDidLoad( DesertlandsMU2_EntitiesDidLoad )
}

void function DesertlandsMU2_EntitiesDidLoad()
{
	SetupSiloPanels()
}

void function SetupSiloPanels()
{
	array<string> flagsToSet
	array<entity> newPanels

	foreach ( entity oldPanel in GetEntArrayByScriptName( SILO_PANEL_SCRIPTNAME ) )
	{
		if ( !IsValid( oldPanel ) )
			continue

		entity panel = CreatePropDynamic( SILO_PANEL_MDL, oldPanel.GetOrigin(), oldPanel.GetAngles(), SOLID_VPHYSICS )
		if ( IsValid( panel ) )
			newPanels.append( panel )

		if ( oldPanel.HasKey( "scr_flagToggle" ) )
		{
			string flagRequired = expect string( oldPanel.kv.scr_flagToggle )
			if ( flagRequired != "" && !flagsToSet.contains( flagRequired ) )
				flagsToSet.append( flagRequired )
		}

		oldPanel.Destroy()
	}

	foreach ( string flagToSet in flagsToSet )
	{
		if ( !FlagExists( flagToSet ) )
			FlagInit( flagToSet )
	}

	if ( !FlagExists( SILO_DOOR_FLAG_END ) )
		FlagInit( SILO_DOOR_FLAG_END )

	foreach ( entity panel in newPanels )
	{
		panel.AllowMantle()
		panel.SetForceVisibleInPhaseShift( true )
		panel.SetUsable()
		panel.SetUsableByGroup( "pilot" )
		panel.SetUsableValue( USABLE_CUSTOM_HINTS | USABLE_BY_OWNER | USABLE_BY_PILOTS | USABLE_BY_ENEMIES )
		panel.SetUsablePriority( USABLE_PRIORITY_LOW )
		panel.SetSkin( 1 )
		panel.SetUsePrompts( "Press %use% to Open Silo", "Press %use% to Open Silo" )
		AddCallback_OnUseEntity( panel, CreateSiloPanelFunc( flagsToSet, newPanels ) )
	}

	if ( newPanels.len() > 0 )
	{
		foreach ( entity mover in GetEntArrayByScriptName( SILO_DOOR_LEFT_MOVER_SCRIPTNAME ) )
			mover.AllowZiplines()
		foreach ( entity mover in GetEntArrayByScriptName( SILO_DOOR_RIGHT_MOVER_SCRIPTNAME ) )
			mover.AllowZiplines()
	}
}

void functionref( entity, entity, int ) function CreateSiloPanelFunc( array<string> flagsToSet, array<entity> allPanels )
{
	return void function( entity activePanel, entity player, int useInputFlags ) : ( flagsToSet, allPanels )
	{
		thread OnSiloPanelActivate( activePanel, allPanels, flagsToSet )
	}
}

void function OnSiloPanelActivate( entity activePanel, array<entity> allPanels, array<string> flagsToSet )
{
	if ( file.siloDoorHasBeenActivated )
		return

	file.siloDoorHasBeenActivated = true

	array<entity> platformMovers = GetEntArrayByScriptName( SILO_MOVER_SCRIPTNAME )
	array<entity> pathEnds       = GetEntArrayByScriptName( SILO_PATH_SCRIPTNAME )
	array<entity> leftMovers     = GetEntArrayByScriptName( SILO_DOOR_LEFT_MOVER_SCRIPTNAME )
	array<entity> rightMovers    = GetEntArrayByScriptName( SILO_DOOR_RIGHT_MOVER_SCRIPTNAME )

	entity platformMover = platformMovers.len() > 0 ? platformMovers[ 0 ] : null
	entity pathEnd       = pathEnds.len() > 0 ? pathEnds[ 0 ] : null
	entity leftMover     = leftMovers.len() > 0 ? leftMovers[ 0 ] : null
	entity rightMover    = rightMovers.len() > 0 ? rightMovers[ 0 ] : null

	foreach ( entity panel in allPanels )
	{
		if ( IsValid( panel ) )
		{
			panel.UnsetUsable()
			panel.SetSkin( 2 )
		}
	}

	if ( IsValid( platformMover ) )
		platformMover.SetPusher( true )
	if ( IsValid( leftMover ) )
		leftMover.SetPusher( true )
	if ( IsValid( rightMover ) )
		rightMover.SetPusher( true )

	foreach ( string flagToSet in flagsToSet )
		FlagSet( flagToSet )

	if ( IsValid( activePanel ) )
		EmitSoundAtPosition( TEAM_ANY, activePanel.GetOrigin(), SILO_PANEL_ACTIVATE_SFX, activePanel )
	if ( IsValid( pathEnd ) )
		EmitSoundAtPosition( TEAM_ANY, pathEnd.GetOrigin(), SILO_DOORS_OPEN_SFX, pathEnd )
	if ( IsValid( platformMover ) )
		EmitSoundOnEntity( platformMover, SILO_ELEVATOR_LOOP_SFX )

	FlagWait( SILO_DOOR_FLAG_END )

	if ( IsValid( platformMover ) )
	{
		StopSoundOnEntity( platformMover, SILO_ELEVATOR_LOOP_SFX )
		EmitSoundOnEntity( platformMover, SILO_ELEVATOR_STOP_SFX )
		platformMover.AllowZiplines()
	}
}
