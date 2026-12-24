// Ported from Apex Recharged for the Arenas ability variants.
global function Arenas_MpWeaponMountedTurretPlaceable_Init

global function Arenas_OnWeaponOwnerChanged_weapon_mounted_turret_placeable
global function Arenas_OnWeaponAttemptOffhandSwitch_weapon_mounted_turret_placeable
global function Arenas_OnWeaponPrimaryAttack_weapon_mounted_turret_placeable
global function Arenas_OnWeaponActivate_weapon_mounted_turret_placeable
global function Arenas_OnWeaponDeactivate_weapon_mounted_turret_placeable

global function Arenas_MountedTurretPlaceable_SetEligibleForRefund

#if DEVELOPER
global function Arenas_DebugSheila
#endif

#if CLIENT
global function Arenas_ServerCallback_PlayTurretDestroyFX
global function Arenas_ServerCallback_SetMountedTurretView
global function Arenas_ServerCallback_ClearMountedTurretView
#endif

#if SERVER
global function Arenas_GetMountedTurret
global function Arenas_MountedTurretPlaceable_IsUsingMountedTurret
global function Arenas_MountedTurretPlaceable_Disable
global function Arenas_MountedTurretPlaceable_GetLastAmmoCount
global function Arenas_MountedTurretPlaceable_SetLastAmmoCount
global function Arenas_MountedTurretPlaceable_ForceDestroy
global function Arenas_MountedTurretPlaceable_ClearDriver_ForTurretUseDone
global function Arenas_MountedTurretPlaceable_ClearDriver_ForTurretDestroyed
global function Arenas_MountedTurretPlaceable_ClearDriver_ForTurretDisabled
global function Arenas_MountedTurretPlaceable_ClearDriver_ForDeployThreadIsFinished
global function Arenas_MountedTurretPlaceable_ClearDriver_ForOtherReason
global function Arenas_MountedTurretPlaceable_GetAllTurretsInPlay

global function Arenas_MountedTurretPlaceable_Deploy
global function Arenas_ClearPlacedTurrets
#endif //SERVER

//$"mdl/barriers/sandbags_large_01.rmdl"
//$"mdl/barriers/sandbags_curved_01.rmdl"

global enum Arenas_eTurretClearUserReason
{
	TURRET_USE_FINISHED,
	TURRET_DESTROYED,
	TURRET_DISABLED,
	DEPLOYTHREADFINISHED,
	OTHERREASON,

	_count
}


const asset MOUNTED_TURRET_PLACEABLE_MODEL = $"mdl/props/rampart_turret/rampart_turret.rmdl"
const asset MOUNTED_TURRET_PLACEABLE_SHIELD_COL_MODEL = $"mdl/fx/sentry_turret_shield.rmdl"
const asset MOUNTED_TURRET_PLACEABLE_SHIELD_FX = $"P_anti_titan_shield_3P"
global const asset Arenas_COLLISION_CYLINDER_MODEL = $"mdl/props/rampart_cover_wall_replacement/rampart_cover_wall_invisible_collision_40x15_phys.rmdl"
const asset MOUNTED_TURRET_VEHICLE_COLLISION_MODEL = $"mdl/props/rampart_turret_vehicle_clip/rampart_turret_vehicle_clip_static.rmdl"
const string MOUNTED_TURRET_CONFIRM_ACTIVITY = "ACT_VM_PRIMARYATTACK"
const string MOUNTED_TURRET_DEPLOY_ANIM = "animseq/props/rampart_turret/rampart_turret/prop_rampart_turret_deploy.rseq"
const string MOUNTED_TURRET_PROP_ANIM_PATH = "animseq/props/rampart_turret/rampart_turret/prop_rampart_turret_"
const string MOUNTED_TURRET_REF = "REF"
const asset MOUNTED_TURRET_CAMERA_MODEL = $"mdl/arenas/sheila_camera_offset.rmdl"
const asset MOUNTED_TURRET_STOCK_RAMPART_PROXY = $"mdl/Weapons/arms/pov_pilot_medium_rampart.rmdl"
const asset MOUNTED_TURRET_OPERATOR_PROXY = $"mdl/arenas/sheila_operator/rampart.rmdl"
const string MOUNTED_TURRET_OPERATOR_ANIM_PATH = "animseq/arenas/sheila_operator/"
#if CLIENT
const string MOUNTED_TURRET_STATIC_EYES = "STATIC_EYES"
const string MOUNTED_TURRET_CAMERA_IDLE = "animseq/arenas/sheila_camera_offset/idle.rseq"
#endif
const string MOUNTED_TURRET_USE_PROMPT = "#WPN_MOUNTED_TURRET_PLACEABLE_DYNAMIC"
const float MOUNTED_TURRET_LEGACY_SEAT_DISTANCE = 39.0
const array<string> MOUNTED_TURRET_MOUNT_DIRECTIONS = [ "80", "113", "146", "180", "213", "246", "280" ]
const array<float> MOUNTED_TURRET_MOUNT_YAW_THRESHOLDS = [ -83.0, -50.0, -17.0, 17.0, 50.0, 83.0 ]

global const string Arenas_MOUNTED_TURRET_PLACEABLE_WEAPON_NAME = "mp_weapon_arenas_turret_placeable"
global const string Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME = "arenas_mounted_turret_placeable"
const string MOUNTED_TURRET_PLACEABLE_ENT_NAME = "rampart_turret"

const int MOUNTED_TURRET_PLACEABLE_MAX_TURRETS = 3

const float MOUNTED_TURRET_PLACEABLE_NO_SPAWN_RADIUS = 256.0
const float MOUNTED_TURRET_PLACEABLE_ICON_HEIGHT = 48.0
const int MOUNTED_TURRET_PLACEABLE_MAX_HEALTH = 350

const float TURRET_AMMO_REFUND_ON_PICKUP_FRAC = 0.5

const float EMP_DISABLE_DURATION = 15

//TURRET PLACEMENT VARS
const float MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX = 92
const float MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MIN = 32
const vector MOUNTED_TURRET_PLACEABLE_BOUND_MINS = <-8,-8,-8>
const vector MOUNTED_TURRET_PLACEABLE_BOMB_BOUND_MAXS = <8,8,8>
const vector MOUNTED_TURRET_PLACEABLE_PLACEMENT_TRACE_OFFSET = <0,0,128>
const float MOUNTED_TURRET_PLACEABLE_ANGLE_LIMIT = 0.55
const float MOUNTED_TURRET_PLACEABLE_PLACEMENT_MAX_HEIGHT_DELTA = 32.0


const bool MOUNTED_TURRET_PLACEABLE_DEBUG_DRAW_PLACEMENT = false


// FX
const FX_EMP_TURRET					= $"P_emp_body_human"
const TURRET_BASE_DESTROYED_FX		= $"P_rampart_turret_base_dest"
const TURRET_GUN_DESTROYED_FX		= $"P_rampart_turret_dest"
const TURRET_DESTROYED_GUN_ATTACH	= "__illumPosition"
const TURRET_DAMAGE_FX_3P			= $"P_rampart_turret_dmg"
const TURRET_PLACEABLE_RANGE_FX 	= $"P_Rampart_Turret_Range_AR"

// AUDIO
const TURRET_DAMAGED_3P 			= "Turret_Ignite_Burn"
const MOUNT_TURRET_1P 				= "weapon_sheilaturret_mount_1p"
const MOUNT_TURRET_3P				= "weapon_sheilaturret_mount_3p"
const DISMOUNT_TURRET_3P 			= "weapon_sheilaturret_dismount_3p"


// DIALOGUE
const float TURRET_DESTROYED_CALLOUT_MIN_DIST = 1024

struct MountedTurretPlaceablePlacementInfo
{
	vector origin
	vector angles
	entity parentTo
	bool success = false
}

struct MountedTurretPlaceablePlayerPlacementData
{
	vector viewOrigin	//The player's view origin when they placed the trap.
	vector viewForward	//The player's view forward when they placed the trap.
	vector playerOrigin //The player's world origin when they placed the trap.
	vector playerForward //The player's world forward when they placed the trap.
}

#if SERVER
struct ArenasSheilaOperatorAnimState
{
	entity proxy = null
	string sequence = ""
	bool ownsView = false
}
#endif

struct
{
	#if SERVER
		table<entity, bool> requestedDismount
		table<entity, entity> turretByPlayer
		table<entity, entity> playerByTurret
		table<entity, array<entity> > turretsByOwner
		table< entity, bool > isTurretEnabled
		table< entity, int > turretToLastAmmoCount
		array < entity > placedTurrets
	#endif

	table< entity, bool > turretEligibleForRefund
	int maxNumTurretsDeployed
} file

void function Arenas_MpWeaponMountedTurretPlaceable_Init()
{
	MountedTurretPlaceable_Precache()

	file.maxNumTurretsDeployed = GetCurrentPlaylistVarInt( "rampart_max_turrets_deployed", MOUNTED_TURRET_PLACEABLE_MAX_TURRETS )

	RegisterSignal( "EnterMountedTurret" )
	RegisterSignal( "Arenas_ClearMountedTurretView" )
	#if DEVELOPER
		RegisterSignal( "Arenas_StopSheilaDebug" )
	#endif
	Remote_RegisterClientFunction( "Arenas_ServerCallback_SetMountedTurretView", "entity" )
	Remote_RegisterClientFunction( "Arenas_ServerCallback_ClearMountedTurretView" )

	#if SERVER
		AddClientCommandCallback( "Arenas_ClientCallback_TryPickupMountedTurret", ClientCommand_TryPickupMountedTurret )
		AddCallback_OnClientDisconnected( MountedTurretPlaceable_OnPlayerDisconnected )
		Bleedout_AddCallback_CleanupUtilitySlot( MountedTurretPlaceable_CleanupUtilitySlot )
	#endif // SERVER

	#if CLIENT
		// health FX
		ModelFX_BeginData( "turretDamage", MOUNTED_TURRET_PLACEABLE_MODEL, "all", true )
		ModelFX_AddTagHealthFX( 0.50, "__illumPosition", TURRET_DAMAGE_FX_3P, false )
		ModelFX_EndData()

		RegisterConCommandTriggeredCallback( "+scriptCommand5", OnCharacterButtonPressed )

		// The stock prop_script minimap package is initialized after the mod callback.
		AddCallback_OnClientScriptInit( void function( entity player ) : ()
		{
			if ( !IsArenaMode() )
				return
			RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.FW_BUILDSITE_TURRET, MINIMAP_OBJECT_RUI, MinimapPackage_RampartGun, FULLMAP_OBJECT_RUI, MinimapPackage_RampartGun )
		} )
	#endif // CLIENT
}

#if DEVELOPER
void function Arenas_DebugSheila( int playerIndex = 1, float duration = 3.0 )
{
	if ( !IsArenaMode() )
		return

	entity player = null
	#if CLIENT
		player = GetLocalViewPlayer()
	#else
		foreach ( entity candidate in GetPlayerArray() )
		{
			if ( IsValid( candidate ) && candidate.GetEntIndex() == playerIndex )
			{
				player = candidate
				break
			}
		}
	#endif
	if ( !IsValid( player ) || !player.IsPlayer() || !IsAlive( player ) )
		return

	player.Signal( "Arenas_StopSheilaDebug" )
	thread Arenas_DebugSheilaThread( player, duration )
}

void function Arenas_DebugSheilaThread( entity player, float duration )
{
	player.EndSignal( "Arenas_StopSheilaDebug", "OnDestroy", "OnDeath" )
	int sampleCount = ( clamp( duration, 0.0, 6.0 ) * 8.0 ).tointeger() + 1
	for ( int sample = 0; sample < sampleCount; sample++ )
	{
		entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		string weaponClass = IsValid( weapon ) ? weapon.GetWeaponClassName() : "none"
		printt( "[Sheila] sample", sample, "player", player.GetEntIndex(), "weapon", weaponClass,
			"eye", player.EyePosition(), "angles", player.EyeAngles(), "zoom", player.GetZoomFrac() )
		if ( weaponClass == ARENAS_MOBILE_HMG || weaponClass == Arenas_MOUNTED_TURRET_WEAPON_NAME || weaponClass == Arenas_MOUNTED_TURRET_PLACEABLE_WEAPON_NAME )
		{
			printt( "[Sheila] weapon", weapon.GetEntIndex(), "activity", weapon.GetWeaponActivity(),
				"custom", weapon.IsInCustomActivity(), "clip", weapon.GetWeaponPrimaryClipCount(), "mods", weapon.GetMods().join( " " ) )
			#if CLIENT
				printt( "[Sheila] camera", player.CameraAngles(), "position", player.CameraPosition() )
				entity vm = weapon.GetWeaponViewmodel()
				if ( IsValid( vm ) )
				{
					printt( "[Sheila] viewmodel", vm.GetModelName(), vm.GetCurrentSequenceName(), "cycle", vm.GetCycle(),
						"origin", vm.GetOrigin(), "angles", vm.GetAngles(), "thirdPerson", player.IsThirdPersonShoulderModeOn() )
					int muzzle = vm.LookupAttachment( "muzzle_flash" )
					if ( muzzle > 0 )
						printt( "[Sheila] viewmodel muzzle", vm.GetAttachmentOrigin( muzzle ), vm.GetAttachmentAngles( muzzle ) )
				}
			#endif
		}

		entity turret = player.GetParent()
		if ( IsValid( turret ) && turret.GetScriptName() != Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )
			turret = null
		#if SERVER
			entity mountedTurret = Arenas_GetMountedTurret( player )
			if ( IsValid( mountedTurret ) )
				turret = mountedTurret
		#endif
		if ( !IsValid( turret ) )
		{
			float nearest = 256.0 * 256.0
			foreach ( entity candidate in GetEntArrayByScriptName( Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME ) )
			{
				if ( !IsValid( candidate ) || candidate.GetOwner() != player )
					continue
				float distance = DistanceSqr( candidate.GetOrigin(), player.GetOrigin() )
				if ( distance < nearest )
				{
					turret = candidate
					nearest = distance
				}
			}
		}
		if ( IsValid( turret ) )
		{
			printt( "[Sheila] world turret", turret.GetEntIndex(), "parented", player.GetParent() == turret,
				"origin", turret.GetOrigin(), "angles", turret.GetAngles(), "sequence", turret.GetCurrentSequenceName(), "cycle", turret.GetCycle(),
				"operator origin", player.GetOrigin(), "operator sequence", player.GetCurrentSequenceName() )
			foreach ( string name in [ MOUNTED_TURRET_REF, "STATIC_EYES", "turret_player_use", "muzzle_flash" ] )
			{
				int attachment = turret.LookupAttachment( name )
				if ( attachment > 0 )
					printt( "[Sheila] mount attachment", name, turret.GetAttachmentOrigin( attachment ), turret.GetAttachmentAngles( attachment ) )
			}
			#if SERVER
				foreach ( string name in [ "aim_yaw", "aim_pitch" ] )
				{
					int pose = turret.LookupPoseParameterIndex( name )
					if ( pose >= 0 )
						printt( "[Sheila] mount pose", name, turret.GetPoseParameter( pose ) )
				}
			#endif
		}
		if ( sample + 1 < sampleCount )
			wait 0.125
	}
}
#endif

void function MountedTurretPlaceable_Precache()
{
	RegisterSignal( "MountedTurretPlaceable_PickedUp" )
	RegisterSignal( "MountedTurretPlaceable_Active" )
	RegisterSignal( "MountedTurretPlaceable_PlayerLeave" )

	PrecacheModel( MOUNTED_TURRET_PLACEABLE_MODEL )
	PrecacheModel( MOUNTED_TURRET_PLACEABLE_SHIELD_COL_MODEL )
	PrecacheModel( Arenas_COLLISION_CYLINDER_MODEL )
	PrecacheModel( MOUNTED_TURRET_VEHICLE_COLLISION_MODEL )
	PrecacheModel( MOUNTED_TURRET_CAMERA_MODEL )
	PrecacheModel( MOUNTED_TURRET_OPERATOR_PROXY )

	PrecacheParticleSystem( MOUNTED_TURRET_PLACEABLE_SHIELD_FX )
	PrecacheParticleSystem( TURRET_DAMAGE_FX_3P )
	PrecacheParticleSystem( TURRET_BASE_DESTROYED_FX )
	PrecacheParticleSystem( TURRET_GUN_DESTROYED_FX )
	PrecacheParticleSystem( TURRET_PLACEABLE_RANGE_FX )

	#if SERVER
		BleedoutState_AddCallback_OnPlayerBleedoutStateChanged( MountedTurretPlaceable_OnPlayerBleedoutStateChanged )
	#endif

	#if CLIENT
		RegisterSignal( "MountedTurretPlaceable_StopPlacementProxy" )

		AddCreateCallback( "script_mover", MountedTurretPlaceable_OnTurretCreated )
		AddCreateCallback( "script_mover_lightweight", MountedTurretPlaceable_OnTurretCreated )
	#endif
}

void function Arenas_OnWeaponOwnerChanged_weapon_mounted_turret_placeable( entity weapon, WeaponOwnerChangedParams changeParams )
{
	entity weaponOwner = weapon.GetWeaponOwner()

	if ( !IsValid( weaponOwner ) )
		return

	if ( !weaponOwner.IsPlayer() )
		return
}

#if CLIENT
void function Arenas_ServerCallback_SetMountedTurretView( entity turret )
{
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) || !IsValid( turret ) )
		return

	player.Signal( "Arenas_ClearMountedTurretView" )
	thread MountedTurretPlaceable_UpdateOperatorView( player, turret )
}

void function Arenas_ServerCallback_ClearMountedTurretView()
{
	entity player = GetLocalClientPlayer()
	if ( IsValid( player ) )
		player.Signal( "Arenas_ClearMountedTurretView" )
}

void function MountedTurretPlaceable_UpdateOperatorView( entity player, entity turret )
{
	player.EndSignal( "Arenas_ClearMountedTurretView", "OnDeath", "OnDestroy" )
	turret.EndSignal( "OnDestroy" )
	int turretIndex = turret.GetEntIndex()
	int turretHandle = turret.GetEncodedEHandle()
	int eyesAttachment = turret.LookupAttachment( MOUNTED_TURRET_STATIC_EYES )
	array<bool> ownsHide = [ false ]
	array<entity> camera = [ null ]
	OnThreadEnd( function() : ( turret, turretIndex, turretHandle, ownsHide, camera )
	{
		if ( IsValid( camera[0] ) )
			camera[0].Destroy()
		if ( ownsHide[0] && IsValid( turret ) )
			SetEntityLocalRenderHidden( turretIndex, turretHandle, 0, false )
	} )

	bool hasStandingEyeOffset = false
	vector standingEyeOffset = <0, 0, 0>
	bool hidden = false
	while ( true )
	{
		bool hide = GetLocalViewPlayer() == player && player.GetParent() == turret
			&& !player.IsThirdPersonShoulderModeOn() && !IsWatchingReplay()
		if ( hide != hidden )
		{
			if ( hide )
			{
				ownsHide[0] = SetEntityLocalRenderHidden( turretIndex, turretHandle, 0, true )
				if ( eyesAttachment > 0 )
				{
					if ( !hasStandingEyeOffset )
					{
						// EyePosition includes an installed view offset. Sample it before creating the provider.
						standingEyeOffset = player.EyePosition() - player.GetOrigin()
						hasStandingEyeOffset = true
					}
					camera[0] = CreateClientSidePropDynamic( player.GetOrigin(), <0, 0, 0>, MOUNTED_TURRET_CAMERA_MODEL )
					if ( IsValid( camera[0] ) )
					{
						camera[0].DisableDraw()
						if ( camera[0].Anim_HasSequence( MOUNTED_TURRET_CAMERA_IDLE ) )
						{
							camera[0].Anim_Play( MOUNTED_TURRET_CAMERA_IDLE )
							player.ViewOffsetEntity_SetEntity( camera[0] )
							player.ViewOffsetEntity_SetLerpInTime( 0.2 )
						}
						else
							camera[0].Destroy()
					}
				}
			}
			else
			{
				if ( IsValid( camera[0] ) )
					camera[0].Destroy()
				if ( ownsHide[0] )
				{
					SetEntityLocalRenderHidden( turretIndex, turretHandle, 0, false )
					ownsHide[0] = false
				}
			}
			hidden = hide
		}
		if ( IsValid( camera[0] ) )
		{
			// The native camera composes CAMERA_BASE to CAMERA in the current view basis.
			vector offset = turret.GetAttachmentOrigin( eyesAttachment ) - player.GetOrigin() - standingEyeOffset
			vector viewAngles = player.EyeAngles()
			camera[0].SetPoseParameter( "offset_forward", DotProduct( offset, AnglesToForward( viewAngles ) ) )
			camera[0].SetPoseParameter( "offset_left", -DotProduct( offset, AnglesToRight( viewAngles ) ) )
			camera[0].SetPoseParameter( "offset_up", DotProduct( offset, AnglesToUp( viewAngles ) ) )
		}
		WaitFrame()
	}
}

void function Arenas_ShowTurretPlacement( entity owner, entity weapon )
{
	owner.EndSignal( "MountedTurretPlaceable_StopPlacementProxy", "OnDeath", "OnDestroy" )
	weapon.EndSignal( "OnDestroy" )
	entity model = CreateClientSidePropDynamic( owner.GetOrigin(), <0, 0, 0>, MOUNTED_TURRET_PLACEABLE_MODEL )
	model.EnableRenderAlways()
	model.Show()
	int rangeFx = StartParticleEffectOnEntity( model, GetParticleSystemIndex( TURRET_PLACEABLE_RANGE_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	EffectSetControlPointVector( rangeFx, 1, <50, 0, 0> )
	var placementRui = CreateCockpitRui( $"ui/s25/generic_trap_placement.rpak" )
	RuiSetBool( placementRui, "staticPosition", true )
	RuiSetInt( placementRui, "trapLimit", MOUNTED_TURRET_PLACEABLE_MAX_TURRETS )
	RuiTrackFloat3( placementRui, "mainTrapPos", model, RUI_TRACK_ABSORIGIN_FOLLOW )
	OnThreadEnd( void function() : ( model, placementRui, rangeFx ) {
		if ( EffectDoesExist( rangeFx ) )
			EffectStop( rangeFx, true, true )
		if ( IsValid( model ) )
			model.Destroy()
		RuiDestroyIfAlive( placementRui )
	} )

	while ( true )
	{
		MountedTurretPlaceablePlacementInfo location = Arenas_GetTurretPlacement( owner, model )
		model.SetOrigin( location.origin )
		model.SetAngles( location.angles )
		if ( location.success )
			DeployableModelHighlight( model )
		else
			DeployableModelInvalidHighlight( model )
		RuiSetBool( placementRui, "success", location.success )
		int turretCount = 0
		foreach ( entity turret in GetEntArrayByScriptName( Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME ) )
		{
			if ( IsValid( turret ) && turret.GetOwner() == owner )
				turretCount++
		}
		RuiSetInt( placementRui, "trapCount", turretCount )
		WaitFrame()
	}
}

void function Arenas_ServerCallback_PlayTurretDestroyFX( vector baseOrigin, vector baseAngles, vector gunOrigin, vector gunAngles )
{
	int baseFxID = GetParticleSystemIndex( TURRET_BASE_DESTROYED_FX )
	int gunFxID = GetParticleSystemIndex( TURRET_GUN_DESTROYED_FX )

	StartParticleEffectInWorld( baseFxID, baseOrigin, baseAngles )
	StartParticleEffectInWorld( gunFxID, gunOrigin, gunAngles )
}
#endif // CLIENT

void function Arenas_OnWeaponActivate_weapon_mounted_turret_placeable( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	weapon.w.startChargeTime = Time()

	Assert( ownerPlayer.IsPlayer() )
	#if CLIENT
		if ( ownerPlayer != GetLocalViewPlayer() )
			return

		ownerPlayer.Signal( "MountedTurretPlaceable_StopPlacementProxy" )
		thread Arenas_ShowTurretPlacement( ownerPlayer, weapon )

		if ( !InPrediction() ) //Stopgap fix for Bug 146443
			return
	#endif

	#if SERVER
		AddButtonPressedPlayerInputCallback( ownerPlayer, IN_OFFHAND1, MountedTurretPlaceable_CancelPlacement )
		weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
	#endif
}


void function Arenas_OnWeaponDeactivate_weapon_mounted_turret_placeable( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )
	#if CLIENT
		if ( ownerPlayer != GetLocalViewPlayer() )
			return

		ownerPlayer.Signal( "MountedTurretPlaceable_StopPlacementProxy" )

		if ( !InPrediction() ) //Stopgap fix for Bug 146443
			return
	#endif

	#if SERVER
		RemoveButtonPressedPlayerInputCallback( ownerPlayer, IN_OFFHAND1, MountedTurretPlaceable_CancelPlacement )
	#endif
}

var function Arenas_OnWeaponPrimaryAttack_weapon_mounted_turret_placeable( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	if ( !Arenas_OnWeaponAttemptOffhandSwitch_weapon_mounted_turret_placeable( weapon ) )
		return 0

	MountedTurretPlaceablePlacementInfo location = Arenas_GetTurretPlacement( ownerPlayer, null )
	if ( !location.success )
		return 0

	// The held rig assigns its placement sequence to this native activity.
	#if CLIENT
		if ( InPrediction() && weapon.Anim_HasActivity( MOUNTED_TURRET_CONFIRM_ACTIVITY ) )
			weapon.StartCustomActivity( MOUNTED_TURRET_CONFIRM_ACTIVITY, 0 )
	#endif
	#if SERVER
		if ( weapon.Anim_HasActivity( MOUNTED_TURRET_CONFIRM_ACTIVITY ) )
			weapon.StartCustomActivity( MOUNTED_TURRET_CONFIRM_ACTIVITY, 0 )
		thread Arenas_MountedTurretPlaceable_Deploy( weapon, ownerPlayer, location.origin, location.angles, location.parentTo )
	#endif

	PlayerUsedOffhand( ownerPlayer, weapon )
	return weapon.GetAmmoPerShot()
}

MountedTurretPlaceablePlacementInfo function Arenas_GetTurretPlacement( entity player, entity preview )
{
	MountedTurretPlaceablePlacementInfo result
	result.angles = <0, VectorToAngles( player.GetViewVector() ).y, 0>
	vector forward = AnglesToForward( result.angles )
	vector eye = player.EyePosition()
	array<entity> ignore = [player]
	if ( IsValid( preview ) )
		ignore.append( preview )

	TraceResults ahead = TraceHull( eye, eye + forward * MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX,
		<-20,-20,-4>, <20,20,4>, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )
	TraceResults ground = TraceLine( ahead.endPos, ahead.endPos - MOUNTED_TURRET_PLACEABLE_PLACEMENT_TRACE_OFFSET,
		ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )
	result.origin = ground.fraction < 1.0 ? ground.endPos : player.GetOrigin() + forward * MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX
	if ( !player.IsOnGround() || ahead.startSolid || ground.startSolid || ground.fraction >= 1.0
		|| Distance2D( eye, ahead.endPos ) < MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MIN
		|| ground.surfaceNormal.z < 0.85 )
		return result

	entity surface = ground.hitEnt
	if ( IsValid( surface ) && !surface.IsWorld() )
	{
		if ( surface.GetNetworkedClassName() != "func_brush" && surface.GetNetworkedClassName() != "script_mover" )
			return result
		result.parentTo = surface
	}

	vector base = result.origin + <0,0,2>
	TraceResults clearance = TraceHull( base, base, <-24,-24,0>, <24,24,55>,
		ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )
	result.success = !clearance.startSolid && !clearance.allSolid
	return result
}

bool function Arenas_OnWeaponAttemptOffhandSwitch_weapon_mounted_turret_placeable( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( GetGameState() != eGameState.Playing || !IsValid( player ) || !IsAlive( player ) )
		return false

	entity mobile = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
	entity active = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	return IsValid( mobile ) && mobile.GetWeaponClassName() == ARENAS_MOBILE_HMG
		&& player.GetOffhandWeapon( OFFHAND_RIGHT ) == weapon && ( active == weapon || active == mobile )
}

#if SERVER
void function Arenas_ClearPlacedTurrets( entity owner = null )
{
	foreach ( entity player in GetPlayerArray() )
		if ( !IsValid( owner ) || player == owner )
			Arenas_ClearMobileHMGPlacement( player )

	foreach ( entity turret in GetEntArrayByScriptName( Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME ) )
	{
		if ( IsValid( turret ) && (!IsValid( owner ) || turret.GetOwner() == owner) )
			turret.Destroy()
	}
}

void function MountedTurretPlaceable_CancelPlacement( entity player )
{

	if ( player.IsUsingOffhandWeapon( eActiveInventorySlot.mainHand ) )
	{
		entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )

		if ( !IsValid( activeWeapon ) )
			return

		if ( activeWeapon.GetWeaponClassName() != "mp_weapon_arenas_turret_placeable" )
			return

		if ( activeWeapon.w.startChargeTime + 0.1 > Time() )
			return
	}
	else
	{
		return
	}


	MountedTurretPlaceable_RestoreHand( player )
}

void function MountedTurretPlaceable_RestoreHand( entity player )
{
	if ( !SwapToLastEquippedPrimary( player ) && IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 ) ) )
		player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_2 )
}

void function MountedTurret_CreateVehicleCollision( entity turret, vector origin, vector angles )
{
	entity vehicleCollisionEnt = CreateEntity( "prop_dynamic" )
	vehicleCollisionEnt.SetValueForModelKey( MOUNTED_TURRET_VEHICLE_COLLISION_MODEL )
	vehicleCollisionEnt.kv.solid = SOLID_VPHYSICS
	vehicleCollisionEnt.kv.contents = CONTENTS_TITANCLIP
	vehicleCollisionEnt.SetOrigin( origin )
	vehicleCollisionEnt.SetAngles( angles )
	vehicleCollisionEnt.SetBlocksRadiusDamage( false )
	vehicleCollisionEnt.SetBlocksLOS( false )
	DispatchSpawn( vehicleCollisionEnt )
	CopyRealmsFromTo( turret, vehicleCollisionEnt )
	vehicleCollisionEnt.Hide()
	vehicleCollisionEnt.SetParent( turret )
}

void function FinishSheilaPlacement( entity owner, entity weapon )
{
	owner.EndSignal( "OnDestroy" )
	weapon.EndSignal( "OnDestroy" )
	// The attack callback runs before native primary-fire animation starts.
	wait weapon.GetWeaponSettingFloat( eWeaponVar.fire_duration )
	if ( owner.GetOffhandWeapon( OFFHAND_RIGHT ) != weapon )
		return

	if ( IsAlive( owner ) && owner.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon )
		MountedTurretPlaceable_RestoreHand( owner )
	Arenas_ClearMobileHMGPlacement( owner )
}

void function Arenas_MountedTurretPlaceable_Deploy( entity weapon, entity owner, vector origin, vector angles, entity parentTo )
{
	if ( !IsValid( owner ) )
		return

	entity mountedTurr = CreateArenasMover( Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME, origin, angles, MOUNTED_TURRET_PLACEABLE_MODEL )

	if ( IsValid( parentTo ) )
		mountedTurr.SetParent( parentTo )

	//owner.EndSignal( "OnDestroy" )
	//owner.EndSignal( "SquadEliminated" )

	int team           = owner.GetTeam()
	//turretProxy.kv.VisibilityFlags = (ENTITY_VISIBLE_TO_FRIENDLY | ENTITY_VISIBLE_TO_ENEMY)	// everyone but owner
	//canisterProxy.kv.collisionGroup = TRACE_COLLISION_GROUP_BLOCK_WEAPONS
	mountedTurr.DisableHibernation()
	mountedTurr.SetMaxHealth( MOUNTED_TURRET_PLACEABLE_MAX_HEALTH )
	mountedTurr.SetHealth( MOUNTED_TURRET_PLACEABLE_MAX_HEALTH )
	mountedTurr.SetDamageNotifications( false )
	mountedTurr.SetDeathNotifications( false )
	//mountedTurr.SetArmorType( ARMOR_TYPE_HEAVY )
	mountedTurr.SetBlocksRadiusDamage( false )
	mountedTurr.SetTitle( "#WPN_MOUNTED_TURRET_PLACEABLE" )
	mountedTurr.SetUsePrompts( MOUNTED_TURRET_USE_PROMPT, MOUNTED_TURRET_USE_PROMPT )
	SetTargetName( mountedTurr, Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )
	mountedTurr.EndSignal( "OnDestroy" )
	mountedTurr.SetOwner( owner )
	mountedTurr.e.noOwnerFriendlyFire = false
	mountedTurr.RemoveFromAllRealms()
	mountedTurr.AddToOtherEntitysRealms( owner )
	SetTeam( mountedTurr, team )
	mountedTurr.EnableAttackableByAI( AI_PRIORITY_NO_THREAT, 0, AI_AP_FLAG_NONE )

	/*entity minimapObj = CreatePropScript( $"mdl/dev/empty_model.rmdl", mountedTurr.GetOrigin() )
	minimapObj.Minimap_SetCustomState( eMinimapObject_prop_script.FW_BUILDSITE_TURRET )
	minimapObj.Minimap_SetObjectScale( 1 )
	minimapObj.Minimap_SetAlignUpright( true )
	minimapObj.Minimap_SetClampToEdge( false )

	foreach( int enemyTeam in GetAllValidPlayerTeams() )
	{
		if ( enemyTeam == team )
			continue

		minimapObj.Minimap_Hide( enemyTeam, null )
	}

	minimapObj.Minimap_AlwaysShow( team, null )

	// If we are in a mode where we allow communication between players near each other that are on the same team (but not the same squad); show the icon to nearby teammates
	//AllianceProximity_SetMinimapAlwaysShow_ForAlliance( team, minimapObj, owner )

	minimapObj.SetParent( mountedTurr )
	minimapObj.Minimap_SetZOrder( MINIMAP_Z_OBJECT - 1 )*/

	mountedTurr.Solid()
	mountedTurr.AllowMantle()
	mountedTurr.SetForceVisibleInPhaseShift( true )

	file.isTurretEnabled[ mountedTurr ] <- true

	file.placedTurrets.append(mountedTurr)

	entity primaryUltWeapon = owner.GetOffhandWeapon( OFFHAND_ULTIMATE )
	if( IsValid( primaryUltWeapon ) )
	{
		file.turretEligibleForRefund[ mountedTurr ] <- false
		primaryUltWeapon.SetWeaponPrimaryClipCount( 0 )
		if ( primaryUltWeapon.GetWeaponClassName() == ARENAS_MOBILE_HMG )
			thread FinishSheilaPlacement( owner, weapon )
	}

	//EmitSoundOnEntityOnlyToPlayer( mountedTurr, owner, "weapon_sentryfragdrone_pinpull_1p" )
	//EmitSoundOnEntityExceptToPlayer( mountedTurr, owner, "weapon_sentryfragdrone_pinpull_3p" )

	string noSpawnIdx = CreateNoSpawnArea( TEAM_INVALID, team, origin, -1.0, MOUNTED_TURRET_PLACEABLE_NO_SPAWN_RADIUS )
	mountedTurr.SetCanBeMeleed( true )
	SetVisibleEntitiesInConeQueriableEnabled( mountedTurr, false )
	thread TrapDestroyOnRoundEnd( owner, mountedTurr )

	AddSonarDetectionForPropScript( mountedTurr )
	Highlight_SetOwnedHighlight( mountedTurr, "sp_friendly_hero" )
	Highlight_SetFriendlyHighlight( mountedTurr, "sp_friendly_hero" )
	mountedTurr.Highlight_Enable()
	AddEMPDisableDevice( mountedTurr, Arenas_MountedTurretPlaceable_Disable )

	entity cylinder = CreatePropScript( Arenas_COLLISION_CYLINDER_MODEL, origin, angles, SOLID_CAPSULE )
	InitCollisionCylinder( cylinder, owner, mountedTurr )

	MountedTurret_CreateVehicleCollision( mountedTurr, origin, angles )

	PIN_Interact( owner, "rampart_turret_deployed", origin )

	OnThreadEnd(
	function() : ( owner, mountedTurr, noSpawnIdx )
		{
			DeleteNoSpawnArea( noSpawnIdx )

			if ( mountedTurr != null )
			{
				Arenas_MountedTurretPlaceable_ClearDriver_ForDeployThreadIsFinished( mountedTurr )
				StopSoundOnEntity( mountedTurr, TURRET_DAMAGED_3P )
			}

			if ( owner in file.turretsByOwner )
			{
				for ( int i=file.turretsByOwner[ owner ].len()-1; i>=0 ; i-- )
				{
					if ( file.turretsByOwner[ owner ][i] == mountedTurr )
					{
						file.turretsByOwner[ owner ].remove( i )
					}
				}
			}

			if(file.placedTurrets.contains(mountedTurr))
			{
				file.placedTurrets.fastremovebyvalue(mountedTurr)
			}
			if ( mountedTurr in file.turretToLastAmmoCount )
				delete file.turretToLastAmmoCount[ mountedTurr ]

			if ( IsValid( mountedTurr ) )
			{
				mountedTurr.Destroy()
			}

		}
	)

	mountedTurr.EndSignal( "OnDestroy" )
	mountedTurr.EndSignal( "MountedTurretPlaceable_PickedUp" )

	mountedTurr.SetTakeDamageType( DAMAGE_YES )
	AddEntityCallback_OnDamaged( mountedTurr, MountedTurretPlaceable_OnDamaged )
	AddEntityCallback_OnPostDamaged( mountedTurr, MountedTurretPlaceable_OnPostDamaged )

	thread Turret_CheckForGeoIntersection( mountedTurr )





	if ( !(owner in file.turretsByOwner) )
		file.turretsByOwner[ owner ] <- []
	file.turretsByOwner[ owner ].insert( 0, mountedTurr )

	while ( file.turretsByOwner[ owner ].len() > file.maxNumTurretsDeployed )
	{
		entity entToDelete = file.turretsByOwner[ owner ].pop()
		if ( IsValid( entToDelete ) )
		{
			entToDelete.TakeDamage( MOUNTED_TURRET_PLACEABLE_MAX_HEALTH + 10, owner, owner, { scriptType = DF_NO_HITBEEP } )
			entToDelete.Destroy()
		}
	}

	PlayBattleChatterLineToSpeakerAndTeam( owner, "bc_super" )
	Arenas_MountedTurretWeapon_SetPlayerLastSaidTurretChatterTime( owner, Time() )

	if ( mountedTurr.Anim_HasSequence( MOUNTED_TURRET_DEPLOY_ANIM ) )
		waitthread PlayAnim( mountedTurr, MOUNTED_TURRET_DEPLOY_ANIM )
	#if DEVELOPER
		else
			Warning( "Arenas Sheila is missing its deploy sequence." )
	#endif

	thread MountedTurretPlaceable_WaitForUse( mountedTurr )
	WaitForever()
}

array <entity> function Arenas_MountedTurretPlaceable_GetAllTurretsInPlay()
{
	ArrayRemoveInvalid(file.placedTurrets)
	return file.placedTurrets
}

void function Turret_CheckForGeoIntersection( entity turretProxy )
{
	Assert ( IsNewThread(), "Must be threaded off." )
	turretProxy.EndSignal( "OnDestroy" )

	float startTime = Time()

	float turretDepth = 16 // from middle origin to forward edge
	float turretWidth = 16 // from middle origin to side edge
	float turretHeight = 58 // from bottom origin to top
	float heightOffGround = 25

	while ( true )
	{
		array<entity> ignoreEnts = GetPlayerArray_Alive()
		ignoreEnts.append( turretProxy )

		vector up = turretProxy.GetUpVector()

		vector startPos = turretProxy.GetOrigin() + up * heightOffGround
		vector endPos   = startPos + up // traces one unit upwards

		TraceResults results = TraceHull( startPos, endPos, <-turretWidth, -turretDepth, 0>, <turretWidth, turretDepth, turretHeight - heightOffGround>, ignoreEnts, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		//DebugDrawBox( results.endPos, <-turretWidth,-turretDepth,0>, <turretWidth,turretDepth,turretHeight - heightOffGround>, <0, 255, 0>, 1, 1.0 ) //Forward Hull Cast Bounding Box
		//PrintTraceResults( results )
		if ( results.startSolid )
		{
			entity hitEnt = results.hitEnt
			if ( IsValid( hitEnt ) )
			{
				string hitEntClassname = hitEnt.GetClassName()

				if ( hitEntClassname == "worldspawn" || hitEntClassname == "phys_bone_follower" || hitEntClassname == "func_brush" || hitEntClassname == "script_mover" || hitEntClassname == "func_brush_lightweight" || hitEntClassname == "prop_dynamic" )
				{
					entity driver = turretProxy.GetOwner()

					if ( IsValid( driver ) && driver.IsPlayer() && IsAlive( driver ) )
						Arenas_MountedTurretPlaceable_ClearDriver_ForTurretDestroyed( turretProxy )

					DestroyTurretFX( turretProxy, null )
					turretProxy.Destroy()
				}
			}
		}

		wait 0.25
	}
}

void function InitCollisionCylinder( entity cylinder, entity owner, entity turret )
{
	cylinder.kv.collisionGroup = TRACE_COLLISION_GROUP_PLAYER
	cylinder.DisableHibernation()
	cylinder.RemoveFromAllRealms()
	cylinder.AddToOtherEntitysRealms( owner )
	cylinder.SetTakeDamageType( DAMAGE_NO )
	cylinder.Solid()
	cylinder.SetParent( turret )
	cylinder.SetBlocksLOS( false )
}

void function MountedTurretPlaceable_WaitForUse( entity turretProxy )
{
	Assert( IsNewThread(), "Must be threaded off." )
	turretProxy.EndSignal( "OnDestroy" )
	turretProxy.EndSignal( "MountedTurretPlaceable_PickedUp" )
	turretProxy.EndSignal( "MountedTurretPlaceable_Active" )

	OnThreadEnd(
		function() : ( turretProxy )
		{
			if ( IsValid( turretProxy ) )
			{
				turretProxy.UnsetUsable()
			}
		}
	)

	SetCallback_CanUseEntityCallback( turretProxy, MountedTurretPlaceable_CanUse )

	while( true )
	{

		turretProxy.SetUsable()
		turretProxy.SetUsablePriority( USABLE_PRIORITY_HIGH )
		turretProxy.SetUsableByGroup( "pilot" )

		entity player = expect entity( turretProxy.WaitSignal( "OnPlayerUse" ).player )

		if ( !IsValid( player ) )
			continue

		//Titans cannot interact with turret.
		if ( player.IsTitan() )
			continue

		if ( !IsTurretEnabled( turretProxy ) )
			continue

		if ( player.ContextAction_IsActive() )
			continue

		if ( player.IsPhaseShiftedOrPending() )
			continue

		if ( !MountedTurretPlaceable_CanUse( player, turretProxy ) || IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_3 ) ) )
			continue

		waitthread MountedTurretPlaceable_UseGun( player, turretProxy )
		wait 1.0 //Afford player enough time to get off gun before making turret useable again.
	}
}

string function MountedTurretPlaceable_GetMountDirection( entity player, vector refOrigin, vector refAngles )
{
	float approachYaw = VectorToAngles( player.GetOrigin() - refOrigin ).y
	float rearYaw = AngleDiff( approachYaw, refAngles.y + 180.0 )
	foreach ( int i, float threshold in MOUNTED_TURRET_MOUNT_YAW_THRESHOLDS )
	{
		if ( rearYaw < threshold )
			return MOUNTED_TURRET_MOUNT_DIRECTIONS[i]
	}
	return MOUNTED_TURRET_MOUNT_DIRECTIONS.top()
}

string function MountedTurretPlaceable_FindPilotAnim( entity player, string suffix )
{
	string fileName = "pilot_rampart_turret_" + suffix + ".rseq"
	foreach ( string rigPath in [
		"medium/pilot_medium_rampart",
		"medium/mp_pilot_medium_core",
		"light/mp_pilot_light_core",
	] )
	{
		string path = "animseq/humans/class/" + rigPath + "/" + fileName
		if ( player.Anim_HasSequence( path ) )
			return path
	}
	return ""
}

void function MountedTurretPlaceable_PlayPropAnim( entity turret, string suffix )
{
	string path = MOUNTED_TURRET_PROP_ANIM_PATH + suffix + ".rseq"
	if ( turret.Anim_HasSequence( path ) )
		PlayAnimNoWait( turret, path )
}

// The private model preserves the installed default Rampart model and skin
// table. Other cosmetic models keep the existing third-person-only fallback.
void function MountedTurretPlaceable_RestoreOperatorProxy( entity player, ArenasSheilaOperatorAnimState state )
{
	entity proxy = state.proxy
	if ( IsValid( proxy ) && proxy.GetModelName() == MOUNTED_TURRET_OPERATOR_PROXY )
	{
		if ( state.ownsView && IsValid( player ) && player.GetFirstPersonProxy() == proxy
			&& proxy.GetCurrentSequenceName() == state.sequence )
		{
			// Also terminate any sequence still waiting after an emergency exit.
			player.Signal( "ScriptAnimStop" )
			ClearPlayerAnimViewEntity( player, 0.0 )
		}
		int skin = proxy.GetSkin()
		int camo = proxy.GetCamo()
		proxy.SetModel( MOUNTED_TURRET_STOCK_RAMPART_PROXY )
		proxy.SetSkin( skin )
		proxy.SetCamo( camo )
	}
	state.proxy = null
	state.sequence = ""
	state.ownsView = false
}

bool function MountedTurretPlaceable_BeginOperatorProxy( entity player, string suffix, ArenasSheilaOperatorAnimState state )
{
	entity proxy = player.GetFirstPersonProxy()
	if ( !IsValid( proxy ) || proxy.GetModelName() != MOUNTED_TURRET_STOCK_RAMPART_PROXY )
		return false

	int skin = proxy.GetSkin()
	int camo = proxy.GetCamo()
	state.proxy = proxy
	state.sequence = MOUNTED_TURRET_OPERATOR_ANIM_PATH + suffix + ".rseq"
	proxy.SetModel( MOUNTED_TURRET_OPERATOR_PROXY )
	proxy.SetSkin( skin )
	proxy.SetCamo( camo )
	if ( !proxy.Anim_HasSequence( state.sequence ) )
	{
		MountedTurretPlaceable_RestoreOperatorProxy( player, state )
		return false
	}

	return true
}

void function MountedTurretPlaceable_PlayOperatorSequence( entity player, entity turretProxy,
	string pilotAnim, ArenasSheilaOperatorAnimState state )
{
	FirstPersonSequenceStruct sequence
	sequence.firstPersonAnim = state.sequence
	sequence.thirdPersonAnim = pilotAnim
	sequence.attachment = MOUNTED_TURRET_REF
	sequence.noParent = true
	sequence.snapPlayerFeetToEyes = false
	sequence.blendTime = 0.0
	state.ownsView = true
	waitthread FirstPersonSequence( sequence, player, turretProxy )
	MountedTurretPlaceable_RestoreOperatorProxy( player, state )
}

void function MountedTurretPlaceable_UseGun( entity player, entity turretProxy )
{
	if ( !IsAlive( player ) )
		return

	// The shipped turret uses REF for both the mounted driver and the approach animation.
	int refAttachment = turretProxy.LookupAttachment( MOUNTED_TURRET_REF )
	if ( refAttachment <= 0 )
		return
	vector refOrigin = turretProxy.GetAttachmentOrigin( refAttachment )
	vector refAngles = turretProxy.GetAttachmentAngles( refAttachment )
	string mountSuffix = "mount_" + MountedTurretPlaceable_GetMountDirection( player, refOrigin, refAngles )
	string mountAnim = MountedTurretPlaceable_FindPilotAnim( player, mountSuffix )
	string activeAnim = MountedTurretPlaceable_FindPilotAnim( player, "active" )
	string dismountAnim = MountedTurretPlaceable_FindPilotAnim( player, "dismount" )
	bool hasPilotAnims = mountAnim != "" && activeAnim != ""
	vector viewAngles = <0, refAngles.y, 0>
	vector mountAngles = viewAngles
	vector forward = AnglesToForward( viewAngles )
	vector mountOrigin = turretProxy.GetOrigin() - forward * MOUNTED_TURRET_LEGACY_SEAT_DISTANCE
	AnimRefPoint activeStart
	if ( hasPilotAnims )
	{
		AnimRefPoint mountStart = player.Anim_GetStartForRefPoint( mountAnim, refOrigin, refAngles )
		mountOrigin = mountStart.origin
		mountAngles = mountStart.angles
		activeStart = player.Anim_GetStartForRefPoint( activeAnim, refOrigin, refAngles )
	}
	else
	{
		int useAttachment = turretProxy.LookupAttachment( "turret_player_use" )
		if ( useAttachment > 0 )
		{
			vector attachmentOffset = turretProxy.GetAttachmentOrigin( useAttachment ) - turretProxy.GetOrigin()
			float attachmentDepth = DotProduct( attachmentOffset, forward )
			if ( attachmentDepth <= -24 && attachmentDepth >= -65 )
				mountOrigin = turretProxy.GetOrigin() + forward * attachmentDepth
		}
	}

	array<entity> ignore = [ player, turretProxy ]
	TraceResults floor = TraceLine( mountOrigin + <0,0,24>, mountOrigin - <0,0,32>,
		ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( floor.startSolid || floor.fraction >= 1.0 )
		return
	if ( !hasPilotAnims )
		mountOrigin = floor.endPos
	vector feet = mountOrigin + <0,0,1>
	TraceResults clearance = TraceHull( feet, feet, <-16,-16,0>, <16,16,72>,
		ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( clearance.startSolid || clearance.allSolid )
		return
	if ( hasPilotAnims )
	{
		vector mountedFeet = activeStart.origin + <0,0,1>
		TraceResults mountedClearance = TraceHull( mountedFeet, mountedFeet, <-16,-16,0>, <16,16,72>,
			ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( mountedClearance.startSolid || mountedClearance.allSolid )
			return
	}

	player.EndSignal( "OnDeath", "OnDestroy", "BleedOut_OnStartDying", "CleanUpPlayerAbilities", SIGNAL_TELEPORTED )
	turretProxy.EndSignal( "MountedTurretPlaceable_PlayerLeave", "OnDestroy" )
	entity previousWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	entity turretWeapon = player.GiveWeapon( Arenas_MOUNTED_TURRET_WEAPON_NAME, WEAPON_INVENTORY_SLOT_PRIMARY_3, [] )
	if ( !IsValid( turretWeapon ) )
		return
	if ( turretProxy in file.turretToLastAmmoCount )
		turretWeapon.SetWeaponPrimaryClipCount( Arenas_MountedTurretPlaceable_GetLastAmmoCount( turretProxy ) )

	vector startOrigin = player.GetOrigin()
	player.ForceStand()
	player.SetOrigin( mountOrigin )
	player.SetAngles( mountAngles )
	player.SetParent( turretProxy, MOUNTED_TURRET_REF, true )
	player.SetVelocity( <0, 0, 0> )
	player.SnapEyeAngles( viewAngles )
	player.PlayerCone_SetSpecific( forward )
	player.PlayerCone_SetMinYaw( -90 )
	player.PlayerCone_SetMaxYaw( 90 )
	player.PlayerCone_SetMinPitch( -45 )
	player.PlayerCone_SetMaxPitch( 35 )

	turretProxy.UnsetUsable()
	GradeFlagsSet( turretProxy, eGradeFlags.IS_BUSY )
	player.Signal( "EnterMountedTurret" )
	file.turretByPlayer[ player ] <- turretProxy
	file.playerByTurret[ turretProxy ] <- player
	file.requestedDismount[ player ] <- false

	EmitSoundOnEntityExceptToPlayer( player, player, MOUNT_TURRET_3P )
	EmitSoundOnEntityOnlyToPlayer( player, player, MOUNT_TURRET_1P )

	AddButtonPressedPlayerInputCallback( player, IN_WEAPON_CYCLE, MountedTurretPlaceable_PlayerLeaveTurret )
	AddButtonPressedPlayerInputCallback( player, IN_DUCK, MountedTurretPlaceable_PlayerLeaveTurret )
	AddButtonPressedPlayerInputCallback( player, IN_DUCKTOGGLE, MountedTurretPlaceable_PlayerLeaveTurret )
	AddButtonPressedPlayerInputCallback( player, IN_JUMP, MountedTurretPlaceable_PlayerLeaveTurret )

	player.ContextAction_SetBusy()

	int yawPose = turretProxy.LookupPoseParameterIndex( "aim_yaw" )
	int pitchPose = turretProxy.LookupPoseParameterIndex( "aim_pitch" )
	array<bool> ownsWeaponControls = [ false ]
	array<vector> exitViewAngles = [ viewAngles ]
	ArenasSheilaOperatorAnimState operatorAnim
	OnThreadEnd(
		function() : ( player, turretProxy, turretWeapon, startOrigin, previousWeapon, mountAnim, activeAnim, dismountAnim, yawPose, pitchPose, ownsWeaponControls, exitViewAngles, operatorAnim )
		{
			MountedTurretPlaceable_RestoreOperatorProxy( player, operatorAnim )
			if ( player in file.requestedDismount )
				delete file.requestedDismount[ player ]
			if ( IsValid( player ) )
			{
				if ( !IsDisconnected( player ) )
					Remote_CallFunction_Replay( player, "Arenas_ServerCallback_ClearMountedTurretView" )
				string currentAnim = player.GetCurrentSequenceName()
				if ( player.Anim_IsActive() && currentAnim != "" && ( currentAnim == mountAnim || currentAnim == activeAnim || currentAnim == dismountAnim ) )
					player.Anim_Stop()
				if ( IsValid( turretProxy ) && IsValid( turretWeapon ) )
					Arenas_MountedTurretPlaceable_SetLastAmmoCount( turretProxy, turretWeapon.GetWeaponPrimaryClipCount() )
				if ( ownsWeaponControls[0] )
				{
					player.UnlockWeaponChange()
					EnableOffhandWeapons( player )
				}
				if ( IsValid( turretWeapon ) && player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_3 ) == turretWeapon )
					player.TakeNormalWeaponByIndexNow( WEAPON_INVENTORY_SLOT_PRIMARY_3 )
				bool nearTurret = IsValid( turretProxy ) && player.GetParent() == turretProxy
					&& Distance( player.GetOrigin(), turretProxy.GetOrigin() ) < MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX
				player.ClearParent()
				player.UnforceStand()
				ViewCone360( player )
				if ( IsAlive( player ) && !Bleedout_IsBleedingOut( player ) )
				{
					if ( nearTurret )
					{
						int exitAttachment = turretProxy.LookupAttachment( "turret_player_use" )
						vector currentOrigin = player.GetOrigin()
						vector exitOrigin = currentOrigin
						if ( ownsWeaponControls[0] && exitAttachment > 0 )
							exitOrigin = turretProxy.GetAttachmentOrigin( exitAttachment )
						else if ( Distance( currentOrigin, startOrigin ) < MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX )
							exitOrigin = startOrigin
						PutEntityInSafeSpot( player, null, null, exitOrigin, currentOrigin )
						// Unparenting and the operator clip can restore the seat's
						// local heading. Leave facing the last world-space aim.
						if ( ownsWeaponControls[0] )
						{
							player.SetAbsAngles( <0, exitViewAngles[0].y, 0> )
							player.SnapEyeAngles( exitViewAngles[0] )
						}
					}
					if ( IsValid( previousWeapon ) )
						player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, previousWeapon.GetInventoryIndex() )
					else
						MountedTurretPlaceable_RestoreHand( player )
				}
				RemoveButtonPressedPlayerInputCallback( player, IN_USE_LONG, MountedTurretPlaceable_PlayerLeaveTurret )
				RemoveButtonPressedPlayerInputCallback( player, IN_WEAPON_CYCLE, MountedTurretPlaceable_PlayerLeaveTurret )
				RemoveButtonPressedPlayerInputCallback( player, IN_DUCK, MountedTurretPlaceable_PlayerLeaveTurret )
				RemoveButtonPressedPlayerInputCallback( player, IN_DUCKTOGGLE, MountedTurretPlaceable_PlayerLeaveTurret )
				RemoveButtonPressedPlayerInputCallback( player, IN_JUMP, MountedTurretPlaceable_PlayerLeaveTurret )
				if( player.IsInputCommandHeld( IN_USE_LONG ) )
					AddButtonReleasedPlayerInputCallback( player, IN_USE_LONG, MountedTurretPlaceable_ClearBusy )
				else
					player.ContextAction_ClearBusy()

				StopSoundOnEntity( player, MOUNT_TURRET_3P )
				StopSoundOnEntity( player, MOUNT_TURRET_1P )
			}
			if ( IsValid( turretProxy ) )
			{
				GradeFlagsClear( turretProxy, eGradeFlags.IS_BUSY )
				if ( yawPose >= 0 )
					turretProxy.SetPoseParameter( yawPose, 0.0 )
				if ( pitchPose >= 0 )
					turretProxy.SetPoseParameter( pitchPose, 0.0 )
				MountedTurretPlaceable_PlayPropAnim( turretProxy, "dormant" )
				if ( IsValid( player ) )
					EmitSoundOnEntityExceptToPlayer( turretProxy, player, DISMOUNT_TURRET_3P )
			}
			if ( player in file.turretByPlayer )
				delete file.turretByPlayer[ player ]
			if ( turretProxy in file.playerByTurret )
				delete file.playerByTurret[ turretProxy ]
		}
	)

	if ( hasPilotAnims )
	{
		MountedTurretPlaceable_PlayPropAnim( turretProxy, mountSuffix )
		if ( MountedTurretPlaceable_BeginOperatorProxy( player, mountSuffix, operatorAnim ) )
			waitthread MountedTurretPlaceable_PlayOperatorSequence( player, turretProxy, mountAnim, operatorAnim )
		else
		{
			PlayAnimNoWait( player, mountAnim, turretProxy, MOUNTED_TURRET_REF, 0.0 )
			wait player.GetSequenceDuration( mountAnim )
		}
		refOrigin = turretProxy.GetAttachmentOrigin( refAttachment )
		refAngles = turretProxy.GetAttachmentAngles( refAttachment )
		activeStart = player.Anim_GetStartForRefPoint( activeAnim, refOrigin, refAngles )
		player.SetAbsOrigin( activeStart.origin )
		player.SetAbsAngles( activeStart.angles )
		PlayAnimNoWait( player, activeAnim, turretProxy, MOUNTED_TURRET_REF, 0.0 )
		player.Anim_DisableUpdatePosition()
	}
	#if DEVELOPER
	else
		Warning( "Arenas Sheila is missing a mounted operator sequence for " + player.GetModelName() )
	#endif

	MountedTurretPlaceable_PlayPropAnim( turretProxy, "active" )
	player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_3 )
	float selectDeadline = Time() + 1.0
	while ( IsValid( turretWeapon ) && player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != turretWeapon && Time() < selectDeadline )
		WaitFrame()
	if ( !IsValid( turretWeapon ) || player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != turretWeapon )
		return
	player.LockWeaponChange()
	DisableOffhandWeapons( player )
	ownsWeaponControls[0] = true
	Remote_CallFunction_Replay( player, "Arenas_ServerCallback_SetMountedTurretView", turretProxy )

	float dismountReadyAt = Time() + 0.15
	bool dismountReady = false
	bool wasReloading = false
	// Interact sends both short and long inputs. A hold that mounted the gun
	// must finish before the same control can request a dismount.
	while ( IsValid( turretWeapon ) && player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == turretWeapon
		&& !file.requestedDismount[ player ] )
	{
		// The weapon plays its first-person reload. The placed gun is a separate
		// prop, so it needs its own matching reload and return to active.
		bool isReloading = turretWeapon.IsReloading()
		if ( isReloading != wasReloading )
		{
			MountedTurretPlaceable_PlayPropAnim( turretProxy, isReloading ? "reload" : "active" )
			wasReloading = isReloading
		}
		vector aim = VectorToAngles( player.GetViewForward() )
		exitViewAngles[0] = aim
		if ( yawPose >= 0 )
			turretProxy.SetPoseParameter( yawPose, AngleDiff( aim.y, turretProxy.GetAttachmentAngles( refAttachment ).y ) )
		if ( pitchPose >= 0 )
			turretProxy.SetPoseParameter( pitchPose, AngleDiff( aim.x, 0.0 ) )
		if ( !dismountReady && Time() >= dismountReadyAt && !player.IsInputCommandHeld( IN_USE_LONG ) )
		{
			AddButtonPressedPlayerInputCallback( player, IN_USE_LONG, MountedTurretPlaceable_PlayerLeaveTurret )
			dismountReady = true
		}
		WaitFrame()
	}

	// Forced destruction, death, teleport and round cleanup retain their
	// immediate EndSignal path. Only an ordinary input request waits for this.
	if ( file.requestedDismount[ player ] && IsAlive( player ) && !Bleedout_IsBleedingOut( player )
		&& player.GetParent() == turretProxy && dismountAnim != "" )
	{
		Remote_CallFunction_Replay( player, "Arenas_ServerCallback_ClearMountedTurretView" )
		MountedTurretPlaceable_PlayPropAnim( turretProxy, "dismount" )
		if ( MountedTurretPlaceable_BeginOperatorProxy( player, "dismount", operatorAnim ) )
			waitthread MountedTurretPlaceable_PlayOperatorSequence( player, turretProxy, dismountAnim, operatorAnim )
		else
		{
			PlayAnimNoWait( player, dismountAnim, turretProxy, MOUNTED_TURRET_REF, 0.0 )
			wait player.GetSequenceDuration( dismountAnim )
		}
	}
}

void function MountedTurretPlaceable_ClearBusy( entity player )
{
	if( IsValid( player ) && player.ContextAction_IsBusy() )
		player.ContextAction_ClearBusy()
	RemoveButtonReleasedPlayerInputCallback( player, IN_USE_LONG, MountedTurretPlaceable_ClearBusy )
}

void function Arenas_MountedTurretPlaceable_Disable( entity turretProxy )
{
	if ( IsValid( turretProxy ) )
		thread DisableTurretForDuration( turretProxy )
}

void function DisableTurretForDuration( entity turretProxy )
{
	EndSignal( turretProxy, "OnDestroy" )

	thread EMP_FX( FX_EMP_TURRET, turretProxy, "muzzle_flash", EMP_DISABLE_DURATION )

	file.isTurretEnabled[ turretProxy ] <- false

	OnThreadEnd( function() : ( turretProxy )
	{
		if ( IsValid( turretProxy ) )
			file.isTurretEnabled[ turretProxy ] = true
	} )
	Arenas_MountedTurretPlaceable_ClearDriver_ForTurretDisabled( turretProxy )

	wait EMP_DISABLE_DURATION
}


void function MountedTurretPlaceable_PlayerLeaveTurret( entity player )
{
	entity turretProxy = Arenas_GetMountedTurret( player )
	if ( !IsValid( turretProxy ) )
		return
	if ( IsAlive( player ) && !Bleedout_IsBleedingOut( player ) && player in file.requestedDismount )
		file.requestedDismount[ player ] = true
	else
		turretProxy.Signal( "MountedTurretPlaceable_PlayerLeave" )
}

void function MountedTurretPlaceable_ClearDriver_( entity turret, int turretClearUserReason )
{
	if ( !IsValid( turret ) )
		return
	if ( turret.GetScriptName() != Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )
		return

	if ( turret in file.playerByTurret )
		turret.Signal( "MountedTurretPlaceable_PlayerLeave" )
}

void function Arenas_MountedTurretPlaceable_ClearDriver_ForTurretUseDone( entity turret )
{
	MountedTurretPlaceable_ClearDriver_( turret, Arenas_eTurretClearUserReason.TURRET_USE_FINISHED )
}
void function Arenas_MountedTurretPlaceable_ClearDriver_ForTurretDestroyed( entity turret )
{
	MountedTurretPlaceable_ClearDriver_( turret, Arenas_eTurretClearUserReason.TURRET_DESTROYED )
}
void function Arenas_MountedTurretPlaceable_ClearDriver_ForTurretDisabled( entity turret )
{
	MountedTurretPlaceable_ClearDriver_( turret, Arenas_eTurretClearUserReason.TURRET_DISABLED )
}
void function Arenas_MountedTurretPlaceable_ClearDriver_ForDeployThreadIsFinished( entity turret )
{
	MountedTurretPlaceable_ClearDriver_( turret, Arenas_eTurretClearUserReason.DEPLOYTHREADFINISHED )
}
void function Arenas_MountedTurretPlaceable_ClearDriver_ForOtherReason( entity turret )
{
	MountedTurretPlaceable_ClearDriver_( turret, Arenas_eTurretClearUserReason.OTHERREASON )
}

int function Arenas_MountedTurretPlaceable_GetLastAmmoCount( entity turret )
{
	if ( turret in file.turretToLastAmmoCount )
		return file.turretToLastAmmoCount[ turret ]

	return 0
}

void function Arenas_MountedTurretPlaceable_SetLastAmmoCount( entity turret, int ammoCount )
{
	file.turretToLastAmmoCount[ turret ] <- ammoCount
}

bool function Arenas_MountedTurretPlaceable_IsUsingMountedTurret( entity player )
{
	return IsValid( Arenas_GetMountedTurret( player ) )
}

void function MountedTurretPlaceable_OnPlayerDisconnected( entity player )
{
	if ( IsValid_ThisFrame( player ) && player.IsPlayer() && IsValid( Arenas_GetMountedTurret( player ) ) )
	{
		Arenas_MountedTurretPlaceable_ClearDriver_ForOtherReason( Arenas_GetMountedTurret( player ) )
	}
}

void function MountedTurretPlaceable_OnPlayerBleedoutStateChanged( entity player, int newState )
{
	if ( newState == BS_ENTERING_BLEEDOUT && Arenas_MountedTurretPlaceable_IsUsingMountedTurret( player ) )
	{
		//Vehicle_KickPlayer_ForBleedout( player )
		MountedTurretPlaceable_PlayerLeaveTurret( player )
	}
}

void function MountedTurretPlaceable_CleanupUtilitySlot( entity player )
{
	entity turret = Arenas_GetMountedTurret( player )
	if ( IsValid( turret ) )
	{
		Arenas_MountedTurretPlaceable_ClearDriver_ForOtherReason( turret )
	}
}

void function Arenas_MountedTurretPlaceable_ForceDestroy( entity turretProxy )
{
	turretProxy.TakeDamage( MOUNTED_TURRET_PLACEABLE_MAX_HEALTH + 10, turretProxy, turretProxy, null )
}

void function MountedTurretPlaceable_OnDamaged( entity turretProxy, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )

	if ( !IsValid( turretProxy ) )
		return

	if ( !IsValid( attacker ) )
		return

	if ( IsWorldSpawn( attacker ) )
		return

	int damageFlags = DamageInfo_GetCustomDamageType( damageInfo )

	//Two melees will destroy the turret
	if ( IsBitFlagSet( damageFlags, DF_EXPLOSION ) || IsBitFlagSet( damageFlags, DF_MELEE ) )
	{
		if ( IsBitFlagSet( damageFlags, DF_EXPLOSION ) )
		{
			int damageSourceIdentifier = DamageInfo_GetDamageSourceIdentifier( damageInfo )

			switch ( damageSourceIdentifier )
			{


				case eDamageSourceId.melee_shadowroyale_hands:
				case eDamageSourceId.melee_shadowsquad_hands:
				case eDamageSourceId.mp_weapon_shadow_squad_hands_primary:
					DamageInfo_SetDamage( damageInfo, MOUNTED_TURRET_PLACEABLE_MAX_HEALTH / 2 )
					DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )
					break

				default:
					DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )
			}
		}

		if ( IsBitFlagSet( damageFlags, DF_MELEE ) )
		{
			DamageInfo_SetDamage( damageInfo, MOUNTED_TURRET_PLACEABLE_MAX_HEALTH / 2 )
			DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )
		}
	}
}

void function MountedTurretPlaceable_OnPostDamaged( entity turretProxy, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )

	if ( !IsValid( turretProxy ) )
		return

	if ( !IsValid( attacker ) )
		return

	if ( IsWorldSpawn( attacker ) )
		return

	int damageFlags = DamageInfo_GetCustomDamageType( damageInfo )

	float damage = DamageInfo_GetDamage( damageInfo )
	if ( damage <= 0 )
		return

	if ( damage >= turretProxy.GetHealth() )
	{
		Arenas_MountedTurretPlaceable_ClearDriver_ForTurretDestroyed( turretProxy )
		DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )
	}
	else
	{
		DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )
	}

	if ( attacker.IsPlayer() && ( !IsBitFlagSet( damageFlags, DF_MELEE ) && !IsBitFlagSet( damageFlags, DF_NO_HITBEEP ) ) )
	{
		attacker.NotifyDidDamage( turretProxy, 0, DamageInfo_GetDamagePosition( damageInfo ), DamageInfo_GetCustomDamageType( damageInfo ),
			damage, DamageInfo_GetDamageFlags( damageInfo ) | DF_NO_HITBEEP,
			DamageInfo_GetHitGroup( damageInfo ), DamageInfo_GetWeapon( damageInfo ), DamageInfo_GetDistFromAttackOrigin( damageInfo ) )
	}

	if ( turretProxy.GetHealth() - DamageInfo_GetDamage( damageInfo ) <= turretProxy.GetMaxHealth() / 2.0 )
	{
		if ( turretProxy.GetHealth() > turretProxy.GetMaxHealth()/2 )
		{
			EmitSoundOnEntity( turretProxy, TURRET_DAMAGED_3P )

			if ( turretProxy in file.playerByTurret && IsValid( file.playerByTurret[ turretProxy ] ) )
			{
				entity turretWeapon = file.playerByTurret[ turretProxy ].GetActiveWeapon( eActiveInventorySlot.mainHand )

				if ( IsValid( turretWeapon ) && turretWeapon.GetWeaponClassName() == Arenas_MOUNTED_TURRET_WEAPON_NAME )
					Arenas_MountedTurretWeapon_Play1pDamageFX( turretWeapon )
			}
		}
	}

	if ( turretProxy.GetHealth() - DamageInfo_GetDamage( damageInfo ) <= 0 )
	{
		DestroyTurretFX( turretProxy, attacker )

		if ( IsValid( turretProxy.GetOwner() ) )
			PIN_Interact( turretProxy.GetOwner(), "rampart_turret_destroyed", turretProxy.GetOrigin() )
	}
}

void function DestroyTurretFX( entity turretProxy, entity attacker )
{
	vector baseOrigin = turretProxy.GetOrigin()
		vector baseAngles = turretProxy.GetAngles()

		int gunAttachIdx = turretProxy.LookupAttachment( TURRET_DESTROYED_GUN_ATTACH )
		vector gunOrigin = turretProxy.GetAttachmentOrigin( gunAttachIdx )
		vector gunAngles = turretProxy.GetAttachmentAngles( gunAttachIdx )

		foreach ( entity player in GetPlayerArray() )
		{
			if ( !IsValid( player ) )
				continue

			Remote_CallFunction_Replay( player, "Arenas_ServerCallback_PlayTurretDestroyFX", baseOrigin, baseAngles, gunOrigin, gunAngles )
		}

		EmitSoundAtPosition( TEAM_UNASSIGNED, turretProxy.GetOrigin(), "Turret_Explode", turretProxy )

		entity owner = turretProxy.GetOwner()
		if ( IsValid( owner )
			&& attacker != owner
			&& Distance( owner.GetOrigin(), turretProxy.GetOrigin() ) < TURRET_DESTROYED_CALLOUT_MIN_DIST
			&& GetPlayerVoice( owner ) == "rampart" )
		{
			PlayBattleChatterLineWithDebounce( owner, "bc_rampart_turretDestroyed", 5.0, 5.0 )
		}
}

bool function ClientCommand_TryPickupMountedTurret( entity player, array<string> args )
{
	if ( !SURVIVAL_PlayerAllowedToPickup( player ) )
		return false

	if ( args.len() != 1 || args[0].len() > 5 || !Arenas_IsIntegerArgument( args[0] ) )
		return false

	int entNum = args[0].tointeger()
	if ( entNum >= 65536 )
		return false
	entity device = GetEntByIndex( entNum )

	if ( !IsValid( device ) || device.GetScriptName() != Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )
		return false

	if ( device != player.GetUseEntity() )
		return false

	if ( GradeFlagsHas( device, eGradeFlags.IS_BUSY ) )
		return false

	entity owner = device.GetOwner()

	if ( player != owner )
		return false

	entity ultWeapon = player.GetOffhandWeapon( OFFHAND_ULTIMATE )

	if ( !IsValid( ultWeapon ) || ultWeapon.GetWeaponClassName() != Arenas_MOUNTED_TURRET_PLACEABLE_WEAPON_NAME )
		return false

	GradeFlagsSet( device, eGradeFlags.IS_BUSY )
	device.NotSolid()

	if ( IsValid( device.GetOwner() ) )
		PIN_Interact( device.GetOwner(), "rampart_turret_picked_up", device.GetOrigin() )

	thread (void function() : ( player, device ) {
		OnThreadEnd( void function() : ( player, device ) {
			if ( IsValid( device ) )
			{
				device.Dissolve( ENTITY_DISSOLVE_CORE, <0,0,0>, 1000 )
			}
		} )


		if ( IsValid( player ) && CanReclaimTurret( device ) )
		{
			entity weapon = player.GetOffhandWeapon( OFFHAND_ULTIMATE )

			string className = weapon.GetWeaponClassName()
			if ( className == Arenas_MOUNTED_TURRET_PLACEABLE_WEAPON_NAME )
			{
				int maxAmmo     = weapon.GetWeaponPrimaryClipCountMax()
				int curAmmo     = weapon.GetWeaponPrimaryClipCount()
				int newAmmo     = minint( curAmmo + int( maxAmmo * TURRET_AMMO_REFUND_ON_PICKUP_FRAC ), maxAmmo )

				weapon.SetWeaponPrimaryClipCount( newAmmo )
			}
		}

		if ( IsValid( player ) && GetPlayerVoice( player ) == "rampart" )
			PlayBattleChatterLineWithDebounce( player, "bc_rampart_turretPackedUp", 5.0, 5.0 )

		waitthread PlayAnim( device, "prop_rampart_turret_collapse" )
	})()

	return true
}

#endif // SERVER

bool function MountedTurretPlaceable_CanUse( entity player, entity ent )
{
	if ( ! SURVIVAL_PlayerAllowedToPickup( player ) )
		return false

	if ( !IsTurretEnabled( ent ) )
		return false

	if ( GradeFlagsHas( ent, eGradeFlags.IS_BUSY ) )
		return false


	int maxAngleToAxisAllowedDegrees = 100

	vector playerEyePos = player.EyePosition()
	int attachmentIndex = ent.LookupAttachment( "turret_player_use" )

	if ( attachmentIndex == 0 )
		return false
	vector attachmentAngles   = ent.GetAttachmentAngles( attachmentIndex )
	vector attachmentAnglesToForward  = AnglesToForward( attachmentAngles )
	vector attachmentPos = ent.GetAttachmentOrigin( attachmentIndex ) + <0,0,48> + attachmentAnglesToForward*40

	vector attachmentToPlayerEyes = Normalize( playerEyePos - attachmentPos )

	bool playerEyesInPermittedZone = DotProduct( attachmentToPlayerEyes, attachmentAnglesToForward * -1 ) > deg_cos( maxAngleToAxisAllowedDegrees )
	bool playerLookingTowardsTurretEnough = DotProduct( player.GetViewForward(), -1 * attachmentToPlayerEyes ) > deg_cos( maxAngleToAxisAllowedDegrees / 2 )

	// 36 is half the height of large rigs, so this should be midway (or just below) for all of our characters
	TraceResults pathTraceResults = TraceLine( playerEyePos - <0,0,36>, attachmentPos, [player, ent], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	bool pathToTurretUnobstructed = pathTraceResults.fraction < 1.0 ? false : true

	return playerEyesInPermittedZone && playerLookingTowardsTurretEnough && pathToTurretUnobstructed

}

void function Arenas_MountedTurretPlaceable_SetEligibleForRefund( entity turretProxy, bool eligible )
{
	file.turretEligibleForRefund[ turretProxy ] <- eligible
}

//TODO OT:  Remove this function
bool function CanReclaimTurret( entity turret )
{
	return false
}

#if CLIENT
	void function MountedTurretPlaceable_OnTurretCreated( entity ent )
	{
		if ( ent.GetScriptName() != Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )
			return

		SetCallback_CanUseEntityCallback( ent, MountedTurretPlaceable_CanUse )
		file.turretEligibleForRefund[ ent ] <- true
	}

	void function OnCharacterButtonPressed( entity player )
	{
		entity useEnt = player.GetUsePromptEntity()
		if ( !IsValid( useEnt ) || useEnt.GetScriptName() != Arenas_MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )
			return

		if ( useEnt.GetOwner() != player )
			return

		player.ClientCommand( "Arenas_ClientCallback_TryPickupMountedTurret " + useEnt.GetEntIndex() )
	}

	void function MountedTurretPlaceable_CreateHUDMarker( entity turret )
	{
		entity localClientPlayer = GetLocalClientPlayer()

		turret.EndSignal( "OnDestroy" )

		if ( !MountedTurretPlaceable_ShouldShowIcon( localClientPlayer, turret ) )
			return

		vector pos = turret.GetOrigin() + <0,0,MOUNTED_TURRET_PLACEABLE_ICON_HEIGHT>
		var rui = CreateCockpitRui( $"ui/arenas_cover_wall_marker_icons.rpak", RuiCalculateDistanceSortKey( localClientPlayer.EyePosition(), pos ) )
		RuiTrackFloat( rui, "healthFrac", turret, RUI_TRACK_HEALTH )
		RuiTrackFloat3( rui, "pos", turret, RUI_TRACK_OVERHEAD_FOLLOW )
		RuiKeepSortKeyUpdated( rui, true, "pos" )

		OnThreadEnd(
		function() : ( rui )
		{
			RuiDestroy( rui )
		}
		)

		WaitForever()
	}

	bool function MountedTurretPlaceable_ShouldShowIcon( entity localPlayer, entity wall )
	{
		if ( !GamePlayingOrSuddenDeath() )
			return false

		//if ( IsWatchingReplay() )
		//	return false
		entity owner = wall.GetOwner()
		if ( !IsValid( owner ) )
			return false

		if ( localPlayer.GetTeam() != owner.GetTeam() )
			return false

		return true
	}
#endif //CLIENT

bool function IsTurretEnabled( entity turret )
{
	#if SERVER
		if ( turret in file.isTurretEnabled )
			return file.isTurretEnabled[ turret ]
		else
			Assert( false, "turret not in enabled list in mp_weapon_mounted_turret_placeable!" )
			return false
	#endif

	#if CLIENT
		return true
	#endif
}

#if 0		// old prototype
entity function MountedTurretPlaceable_CreateProxyModel( asset modelName )
{
	#if SERVER
		entity proxy = CreatePropDynamic( modelName, <0,0,0>, <0,0,0> )
	#else
		entity proxy = CreateClientSidePropDynamic( <0,0,0>, <0,0,0>, modelName )
	#endif
	proxy.kv.renderamt = 255
	proxy.kv.rendermode = 3
	proxy.kv.rendercolor = "255 255 255 255"
	proxy.Hide()

	return proxy
}

MountedTurretPlaceablePlacementInfo function MountedTurretPlaceable_GetPlacementInfo( entity player, entity turretModel )
{
	vector eyePos = player.EyePosition()
	vector viewVec = player.GetViewVector()
	vector angles = < 0, VectorToAngles( viewVec ).y, 0 >
	viewVec = AnglesToForward( angles )

	float maxRange = MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX

	TraceResults viewTraceResults = TraceLine( eyePos, eyePos + player.GetViewVector() * (MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX * 2), [player, turretModel], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	if ( viewTraceResults.fraction < 1.0 )
	{
		//printt( viewTraceResults.hitEnt.GetScriptName() )
		float slope = fabs( viewTraceResults.surfaceNormal.x ) + fabs( viewTraceResults.surfaceNormal.y )
		if ( slope < 0.707 )
			maxRange = min( Distance2D( eyePos, viewTraceResults.endPos ), MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX )
	}

	vector idealPos = player.GetOrigin() + (viewVec * MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MAX)

	MountedTurretPlaceablePlacementInfo placementInfo

	vector fwdStart = eyePos + viewVec * min( MOUNTED_TURRET_PLACEABLE_PLACEMENT_RANGE_MIN, maxRange )
	TraceResults fwdResults = TraceHull( fwdStart, eyePos + viewVec * maxRange, MOUNTED_TURRET_PLACEABLE_BOUND_MINS, <30,30,1>, [player, turretModel], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )

	if ( MOUNTED_TURRET_PLACEABLE_DEBUG_DRAW_PLACEMENT )
	{
		//DebugDrawLine( fwdStart, fwdResults.endPos, <255, 0, 0>, true, 0.05 )
		//DebugDrawLine( fwdStart, fwdResults.endPos, <255, 0, 0>, true, 0.05 )
		//DebugDrawSphere( fwdResults.endPos, 16, <255, 0, 0>, true, 0.05 )
		//DebugDrawLine( fwdResults.endPos, fwdResults.endPos - MOUNTED_TURRET_PLACEABLE_PLACEMENT_TRACE_OFFSET, <255, 0, 0>, true, 0.05 )
	}


	TraceResults downResults = TraceHull( fwdResults.endPos, fwdResults.endPos - MOUNTED_TURRET_PLACEABLE_PLACEMENT_TRACE_OFFSET, MOUNTED_TURRET_PLACEABLE_BOUND_MINS, MOUNTED_TURRET_PLACEABLE_BOMB_BOUND_MAXS, [player, turretModel], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )

	bool isScriptedPlaceable = false
	if ( IsValid( downResults.hitEnt ) )
	{
		var hitEntClassname = downResults.hitEnt.GetNetworkedClassName()

		if ( hitEntClassname == "func_brush" || hitEntClassname == "script_mover" )
		{
			isScriptedPlaceable = true
		}
	}

	bool success = !downResults.startSolid && downResults.fraction < 1.0 && ( downResults.hitEnt.IsWorld() || downResults.hitEnt.GetNetworkedClassName() == "func_brush" || isScriptedPlaceable )

	entity parentTo
	if ( IsValid( downResults.hitEnt ) && ( downResults.hitEnt.GetNetworkedClassName() == "func_brush" || downResults.hitEnt.GetNetworkedClassName() == "script_mover" ) )
	{
		parentTo = downResults.hitEnt
	}

	if ( downResults.startSolid && downResults.fraction < 1.0 && ( downResults.hitEnt.IsWorld() || isScriptedPlaceable ) )
	{
		TraceResults upResults = TraceHull( downResults.endPos, downResults.endPos, MOUNTED_TURRET_PLACEABLE_BOUND_MINS, MOUNTED_TURRET_PLACEABLE_BOMB_BOUND_MAXS, [player, turretModel], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
		if ( !upResults.startSolid )
			success = true
	}

	//angles = AnglesCompose( angles, <0,90,0> ) //rotating walls sideways
	vector surfaceAngles = viewVec
	if ( downResults.fraction < 1.0 )
	{
		surfaceAngles 	= AnglesOnSurface( downResults.surfaceNormal, viewVec )
		vector newUpDir = AnglesToUp( surfaceAngles )
		vector oldUpDir = AnglesToUp( angles )

		if ( DotProduct( newUpDir, oldUpDir ) < MOUNTED_TURRET_PLACEABLE_ANGLE_LIMIT )
		{
			surfaceAngles = viewVec
			success = false
		}
	}

	if ( success )
	{
		turretModel.SetOrigin( downResults.endPos )
		turretModel.SetAngles( surfaceAngles )
	}

	if ( !player.IsOnGround() )
		success = false

	//EVEN GROUND CHECK AND SURFACE ANGLE CHECK
	if ( success && downResults.fraction < 1.0 )
	{
		vector right = turretModel.GetRightVector()
		vector forward = turretModel.GetForwardVector()
		vector up = turretModel.GetUpVector()

		float length = Length( MOUNTED_TURRET_PLACEABLE_BOUND_MINS )

		array< vector > groundTestOffsets = [
			( <0,0,0> ),
			( right * 20 ) + ( forward * 12 ),
			( -right * 20 ) + ( forward * 12 ),
			( -forward * 28 )
		]

		foreach ( vector testOffset in groundTestOffsets )
		{
			vector testPos = turretModel.GetOrigin() + testOffset
			TraceResults traceResult = TraceLine( testPos + ( up * MOUNTED_TURRET_PLACEABLE_PLACEMENT_MAX_HEIGHT_DELTA ), testPos + ( up * -MOUNTED_TURRET_PLACEABLE_PLACEMENT_MAX_HEIGHT_DELTA ), [player, turretModel], TRACE_MASK_SOLID | TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )

			if ( MOUNTED_TURRET_PLACEABLE_DEBUG_DRAW_PLACEMENT )
			{
				//DebugDrawLine( testPos, traceResult.endPos, <255, 0, 0>, true, 0.05 )
			}

			if ( traceResult.fraction == 1.0 )
			{
				success = false
				break
			}
		}
	}

	//PrintTraceResults( viewTraceResults )

	//printt( isScriptedPlaceable )

	//if ( success && viewTraceResults.hitEnt != null && ( !viewTraceResults.hitEnt.IsWorld() && !isScriptedTurretPlaceable ) )
	//	success = false
	if ( success && downResults.hitEnt != null && ( !downResults.hitEnt.IsWorld() && !isScriptedPlaceable ) )
		success = false

	//BOOL SHOULD BE TRUE - This is causing issues with the sight blocker effect of smoke, so it's temporarily disabled. This results in the bug mentioned below.
	if ( success && !PlayerCanSeePos( player, downResults.endPos, true, 90 ) ) //Just to stop players from putting turrets through thin walls
		success = false

	vector org = success ? downResults.endPos - <0,0,MOUNTED_TURRET_PLACEABLE_BOMB_BOUND_MAXS.x> : idealPos // for some reason this trace isn't perfectly flush with the ground
	vector ang = success ? surfaceAngles : angles
	placementInfo.success = success
	placementInfo.origin = org
	placementInfo.angles = ang//angles
	placementInfo.parentTo = parentTo

	return placementInfo
}
#endif // #if 0

#if CLIENT
void function MinimapPackage_RampartGun( entity ent, var rui )
{
	RuiSetImage( rui, "defaultIcon", $"rui/arenas/abilities/rampart_turret_map_icon" )
	RuiSetImage( rui, "clampedDefaultIcon", $"rui/arenas/abilities/rampart_turret_map_icon" )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )
}
#endif

#if SERVER
entity function Arenas_GetMountedTurret( entity player )
{
	return player in file.turretByPlayer ? file.turretByPlayer[ player ] : null
}
#endif
