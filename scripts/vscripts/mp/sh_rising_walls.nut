//=========================================================
//	mp/sh_rising_walls.nut
//	World's Edge MU2+ Blast Walls (Countdown, Staging, Launch Site)
//	Backported from real Season 21 Respawn server/client logic for Skyhook
//=========================================================

global function ShRisingWalls_Init

#if CLIENT
global function ServerToClient_SetRisingWallAmbientGenericState
#endif

global const string RISABLE_WALL_BRUSH_SCRIPTNAME = "risable_wall_brush"

const string RISABLE_WALL_HELPER_SCRIPTNAME      = "rising_wall_helper"
const string RISABLE_WALL_PANEL_SCRIPTNAME       = "risable_wall_top_panel"
const string RISABLE_WALL_MOVER_TOP_SCRIPTNAME   = "risable_wall_top_mover"
const string RISABLE_WALL_MOVER_BASE_SCRIPTNAME  = "risable_wall_base_mover"
const string RISABLE_WALL_MOVER_FLAP_SCRIPTNAME  = "risable_wall_flap_mover"
const string RISABLE_WALL_FLOOR_MODEL_SCRIPTNAME = "rising_wall_floor_model"
const string RISABLE_WALL_FX_TRANSITION          = "FX_wall_transition"
const string RISABLE_WALL_FX_COMPLETE            = "FX_wall_complete"

const float WALL_RAISE_SEQ_DURATION      = 20.0
const float DISPERSE_STICKY_LOOT_DURATION = 14.0

#if SERVER
const asset RISABLE_WALL_PISTON_MDL = $"mdl/props/raisable_wall_hydraulic_arms/hydraulic_arm.rmdl"
const asset FX_WALL_TRANSITION      = $"P_blastWall_steam_base"
const asset FX_WALL_COMPLETE        = $"P_blastWall_impact"

const array< string > PISTON_ATTACHMENTS =
[
	"arm_point1",
	"arm_point2",
	"arm_point3",
	"arm_point4",
]

const string PISTON_ANIM_START_IDLE = "arm_idle2"
const string PISTON_ANIM_RISE       = "arm_raise2"
const string PISTON_ANIM_END_IDLE   = "arm_raise_idle2"

const vector WALL_TOP_END_ANGLE_OFFSET  = < -90, 0, 0 >
const vector WALL_FLAP_END_ANGLE_OFFSET = < -70, 0, 0 >
const vector WALL_BASE_END_ANGLE_OFFSET = < 90, 0, 0 >

const string PANEL_ACTIVATE_SFX = "Desertlands_Fortress_Interactive_Panel"
#endif // SERVER

#if CLIENT
const string AMBIENT_GENERIC_SCRIPTNAME = "rising_wall_ambient_generic"
const float  DIST_AMB_GEN_TO_HELPER_SQR = 1300000.0
#endif // CLIENT

struct RisableWallData
{
	array< entity > panels
	entity          moverTop
	entity          moverFlap
	entity          moverBase
	entity          baseWallBrush
	entity          topWallBrush
	entity          flapWallBrush

	bool hasStartedRising = false

	#if SERVER
		array< Point >  FXTransition
		array< Point >  FXComplete
		array< entity > fxEnts
		array< entity > pistons
	#endif
}

struct
{
	table< entity, RisableWallData > risableWallDataGroups
} file

bool function DoRisableWallEntsExist()
{
	if ( !GetCurrentPlaylistVarBool( "risable_walls_enabled", true ) )
		return false

	string mapName = GetMapName()
	return mapName.find( "desertlands_mu2" ) != -1 || mapName.find( "desertlands_hu" ) != -1
}

void function ShRisingWalls_Init()
{
	Remote_RegisterClientFunction( "ServerToClient_SetRisingWallAmbientGenericState", "entity", "bool" )

	if ( !DoRisableWallEntsExist() )
		return

	#if SERVER
		PrecacheModel( RISABLE_WALL_PISTON_MDL )
		PrecacheParticleSystem( FX_WALL_TRANSITION )
		PrecacheParticleSystem( FX_WALL_COMPLETE )

		AddCallback_EntitiesDidLoad( RisingWalls_EntitiesDidLoad )
	#endif
}

#if SERVER
void function RisingWalls_EntitiesDidLoad()
{
	foreach ( entity helper in GetEntArrayByScriptName( RISABLE_WALL_HELPER_SCRIPTNAME ) )
		OnRisableWallHelperSpawned( helper )
}

void function OnRisableWallHelperSpawned( entity helper )
{
	if ( !IsValid( helper ) )
		return

	if ( helper in file.risableWallDataGroups )
		return

	RisableWallData data

	foreach ( entity linkEnt in helper.GetLinkEntArray() )
	{
		if ( !IsValid( linkEnt ) )
			continue

		string scriptName = linkEnt.GetScriptName()

		if ( scriptName == RISABLE_WALL_PANEL_SCRIPTNAME )
		{
			data.panels.append( linkEnt )

			// Discover extra console panels placed outside the wall instance (e.g. Countdown elevated panels)
			string instanceName = ""
			if ( linkEnt.HasKey( "instance_name" ) )
				instanceName = linkEnt.GetValueForKey( "instance_name" )
			if ( instanceName == "" )
			{
				string targetName = linkEnt.GetTargetName()
				int dashIdx = targetName.find( "-" )
				if ( dashIdx > 0 )
					instanceName = targetName.slice( 0, dashIdx )
			}
			if ( instanceName != "" )
			{
				foreach ( entity extraPanel in GetEntArrayByScriptName( format( "%s_extra_panel", instanceName ) ) )
				{
					if ( IsValid( extraPanel ) && !data.panels.contains( extraPanel ) )
						data.panels.append( extraPanel )
				}
			}
		}
		else if ( scriptName == RISABLE_WALL_MOVER_BASE_SCRIPTNAME )
		{
			data.moverBase = linkEnt
			thread SetupRisingWallMover( data.moverBase )
			data.baseWallBrush = RisingWalls_SetupWallBrushes( data.moverBase )
		}
		else if ( scriptName == RISABLE_WALL_MOVER_TOP_SCRIPTNAME )
		{
			data.moverTop = linkEnt
			thread SetupRisingWallMover( data.moverTop )
			data.topWallBrush = RisingWalls_SetupWallBrushes( data.moverTop )
		}
		else if ( scriptName == RISABLE_WALL_MOVER_FLAP_SCRIPTNAME )
		{
			data.moverFlap = linkEnt
			thread SetupRisingWallMover( data.moverFlap )
			data.flapWallBrush = RisingWalls_SetupWallBrushes( data.moverFlap )
		}
		else if ( scriptName == RISABLE_WALL_FLOOR_MODEL_SCRIPTNAME )
		{
			RisingWalls_SetupPistons( linkEnt, data )
		}
		else if ( scriptName == RISABLE_WALL_FX_TRANSITION )
		{
			Point pointFXTrans
			pointFXTrans.origin = linkEnt.GetOrigin()
			pointFXTrans.angles = linkEnt.GetAngles()
			data.FXTransition.append( pointFXTrans )
			linkEnt.Destroy()
		}
		else if ( scriptName == RISABLE_WALL_FX_COMPLETE )
		{
			Point pointFXComplete
			pointFXComplete.origin = linkEnt.GetOrigin()
			pointFXComplete.angles = linkEnt.GetAngles()
			data.FXComplete.append( pointFXComplete )
			linkEnt.Destroy()
		}
	}

	foreach ( entity wallPanel in data.panels )
	{
		if ( !IsValid( wallPanel ) )
			continue

		wallPanel.AllowMantle()
		wallPanel.SetForceVisibleInPhaseShift( true )
		wallPanel.SetUsable()
		wallPanel.SetUsableByGroup( "pilot" )
		wallPanel.SetUsableValue( USABLE_CUSTOM_HINTS | USABLE_BY_OWNER | USABLE_BY_PILOTS | USABLE_BY_ENEMIES )
		wallPanel.SetUsablePriority( USABLE_PRIORITY_LOW )
		wallPanel.SetSkin( 1 )
		wallPanel.SetUsePrompts( "Press %use% to Raise Blast Wall", "Press %use% to Raise Blast Wall" )
		AddCallback_OnUseEntity( wallPanel, CreateRisableWallPanelFunc( data, helper ) )
	}

	// Parent hierarchy: panel[0] -> moverTop, moverFlap -> moverTop, moverTop -> moverBase
	if ( data.panels.len() > 0 && IsValid( data.panels[ 0 ] ) && IsValid( data.moverTop ) )
		data.panels[ 0 ].SetParent( data.moverTop )
	if ( IsValid( data.moverFlap ) && IsValid( data.moverTop ) )
		data.moverFlap.SetParent( data.moverTop )
	if ( IsValid( data.moverTop ) && IsValid( data.moverBase ) )
		data.moverTop.SetParent( data.moverBase )

	file.risableWallDataGroups[ helper ] <- data
}

entity function RisingWalls_SetupWallBrushes( entity mover )
{
	if ( !IsValid( mover ) )
		return null

	entity childEnt = mover.FirstMoveChild()
	while ( IsValid( childEnt ) )
	{
		if ( childEnt.GetClassName() == "func_brush" )
		{
			childEnt.SetScriptName( RISABLE_WALL_BRUSH_SCRIPTNAME )
			return childEnt
		}

		childEnt = childEnt.NextMovePeer()
	}

	return null
}

void function RisingWalls_SetupPistons( entity floorModel, RisableWallData data )
{
	if ( !IsValid( floorModel ) )
		return

	foreach ( string attachment in PISTON_ATTACHMENTS )
	{
		int pistonAttachId = floorModel.LookupAttachment( attachment )
		if ( pistonAttachId <= 0 )
			continue

		vector origin = floorModel.GetAttachmentOrigin( pistonAttachId )
		vector angles = floorModel.GetAttachmentAngles( pistonAttachId )

		entity piston = CreatePropDynamic( RISABLE_WALL_PISTON_MDL, origin, angles, SOLID_VPHYSICS )
		if ( IsValid( piston ) )
		{
			thread PlayAnim( piston, PISTON_ANIM_START_IDLE )
			data.pistons.append( piston )
		}
	}

	floorModel.Destroy()
}

void function SetupRisingWallMover( entity mover )
{
	if ( !IsValid( mover ) )
		return

	mover.EndSignal( "OnDestroy" )
	FlagWait( "EntitiesDidLoad" )

	if ( IsValid( mover ) )
	{
		mover.AllowZiplines()
		mover.AllowMantle()
	}
}

void functionref( entity, entity, int ) function CreateRisableWallPanelFunc( RisableWallData data, entity helper )
{
	return void function( entity panel, entity player, int useInputFlags ) : ( data, helper )
	{
		thread OnRisableWallPanelActivate( data, helper, panel, player )
	}
}

void function OnRisableWallPanelActivate( RisableWallData data, entity helper, entity activePanel, entity playerUser )
{
	if ( data.hasStartedRising )
		return

	data.hasStartedRising = true

	foreach ( entity panel in data.panels )
	{
		if ( IsValid( panel ) )
		{
			panel.SetSkin( 2 )
			panel.UnsetUsable()
		}
	}

	array< entity > movers
	if ( IsValid( data.moverBase ) )
		movers.append( data.moverBase )
	if ( IsValid( data.moverTop ) )
		movers.append( data.moverTop )
	if ( IsValid( data.moverFlap ) )
		movers.append( data.moverFlap )

	foreach ( entity mover in movers )
		mover.SetPusher( true )

	OnThreadEnd(
		function() : ( data )
		{
			StopWallFx( data )
		}
	)

	if ( IsValid( activePanel ) )
		EmitSoundOnEntity( activePanel, PANEL_ACTIVATE_SFX )

	if ( IsValid( data.moverBase ) )
		RisingWalls_RotateMover( data.moverBase, WALL_BASE_END_ANGLE_OFFSET )
	if ( IsValid( data.moverTop ) )
		RisingWalls_RotateMover( data.moverTop, WALL_TOP_END_ANGLE_OFFSET )
	if ( IsValid( data.moverFlap ) )
		RisingWalls_RotateMover( data.moverFlap, WALL_FLAP_END_ANGLE_OFFSET )

	if ( IsValid( helper ) )
	{
		foreach ( entity player in GetPlayerArray() )
		{
			if ( IsValid( player ) )
				Remote_CallFunction_NonReplay( player, "ServerToClient_SetRisingWallAmbientGenericState", helper, true )
		}
	}

	foreach ( Point point in data.FXTransition )
	{
		entity fx = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( FX_WALL_TRANSITION ), point.origin, point.angles )
		if ( IsValid( fx ) )
			data.fxEnts.append( fx )
	}

	foreach ( entity piston in data.pistons )
	{
		if ( IsValid( piston ) )
			thread AnimatePiston( piston )
	}

	wait DISPERSE_STICKY_LOOT_DURATION

	// Disperse any loot resting on the rising wall flap
	if ( IsValid( data.moverFlap ) && IsValid( data.flapWallBrush ) )
	{
		vector throwLootVelocity = data.moverFlap.GetUpVector() * 275.0
		array< entity > stickyLoot
		entity child = data.flapWallBrush.FirstMoveChild()
		while ( IsValid( child ) )
		{
			entity nextChild = child.NextMovePeer()
			if ( child.GetClassName() == "prop_survival" )
				stickyLoot.append( child )
			child = nextChild
		}
		foreach ( entity loot in stickyLoot )
		{
			if ( IsValid( loot ) )
			{
				loot.ClearParent()
				thread FakePhysicsThrow( null, loot, throwLootVelocity )
			}
		}
	}

	wait WALL_RAISE_SEQ_DURATION - DISPERSE_STICKY_LOOT_DURATION

	foreach ( Point point in data.FXComplete )
		StartParticleEffectInWorld( GetParticleSystemIndex( FX_WALL_COMPLETE ), point.origin, point.angles )

	foreach ( entity mover in movers )
	{
		if ( IsValid( mover ) )
			mover.AllowZiplines()
	}

	if ( IsValid( helper ) )
	{
		foreach ( entity player in GetPlayerArray() )
		{
			if ( IsValid( player ) )
				Remote_CallFunction_NonReplay( player, "ServerToClient_SetRisingWallAmbientGenericState", helper, false )
		}
	}
}

void function RisingWalls_RotateMover( entity mover, vector angleOffset )
{
	mover.NonPhysicsSetRotateModeLocal( true )
	mover.NonPhysicsRotateTo( mover.GetLocalAngles() + angleOffset, WALL_RAISE_SEQ_DURATION, 0.0, 0.0 )
}

void function StopWallFx( RisableWallData data )
{
	foreach ( entity fx in data.fxEnts )
	{
		if ( IsValid( fx ) )
			EffectStop( fx )
	}
	data.fxEnts.clear()
}

void function AnimatePiston( entity piston )
{
	if ( !IsValid( piston ) )
		return

	piston.EndSignal( "OnDestroy" )
	PlayAnim( piston, PISTON_ANIM_RISE )
	if ( IsValid( piston ) )
		PlayAnim( piston, PISTON_ANIM_END_IDLE )
}
#endif // SERVER

#if CLIENT
void function ServerToClient_SetRisingWallAmbientGenericState( entity helper, bool shouldEnable )
{
	if ( !IsValid( helper ) )
		return

	foreach ( entity ambientGeneric in GetEntArrayByScriptName( AMBIENT_GENERIC_SCRIPTNAME ) )
	{
		if ( IsValid( ambientGeneric ) && DistanceSqr( ambientGeneric.GetOrigin(), helper.GetOrigin() ) < DIST_AMB_GEN_TO_HELPER_SQR )
		{
			if ( !shouldEnable )
				ambientGeneric.Destroy()
			else
				ambientGeneric.SetEnabled( true )
		}
	}
}
#endif // CLIENT
