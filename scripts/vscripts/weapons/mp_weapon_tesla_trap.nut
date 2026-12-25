untyped

global function MpWeaponTeslaTrap_Init
global function OnWeaponAttemptOffhandSwitch_weapon_tesla_trap
global function OnWeaponActivate_weapon_tesla_trap
global function OnWeaponDeactivate_weapon_tesla_trap
global function OnWeaponOwnerChanged_weapon_tesla_trap
global function OnWeaponPrimaryAttack_weapon_tesla_trap
global function CodeCallback_TeslaTrapCrossed

#if SERVER
global function AddTeslaTrapTriggeredCallback
global function TeslaTrap_MakeEntityRealTimeObstructor
global function TeslaTrap_CancelPlacement
global function TeslaTrap_AreTrapsLinked
#endif // SERVER

#if CLIENT
global function TeslaTrap_AreTrapsLinked
global function ClientCodeCallback_TeslaTrapLinked
global function ClientCodeCallback_TeslaTrapVisibilityChanged
global function RegisterTeslaTrapMinimapRui
global function TeslaTrap_OnPlayerTeamChanged
#endif //

global const string TESLA_TRAP_NAME = "tesla_trap"
global const string TESLA_TRAP_PROXY_NAME = "tesla_trap_proxy"
const string TESLA_TRAP_WEAPON_NAME = "mp_weapon_tesla_trap"
const int TESLA_TRAP_MAX_TRAPS = 12

const asset TESLA_TRAP_FX = $"P_wpn_arcTrap"
const asset TESLA_TRAP_IDLE_FX = $"P_arcTrap_light"
const asset TESLA_TRAP_START_FX = $"P_tesla_trap_start"
const asset TESLA_TRAP_ZAP_FX = $"P_tesla_trap_link_zap"
const asset TESLA_TRAP_LINK_FX = $"P_tesla_trap_link_CP"
const asset TESLA_TRAP_LINK_ENEMY_FX = $"P_tesla_trap_link_CP"
const asset TESLA_TRAP_DAMAGE_SPARK_FX = $"P_tesla_trap_dmg"
const asset TESLA_TRAP_DESTROY_FX = $"P_tesla_trap_exp"
const asset TESLA_TRAP_DESTROY_CLOSED_FX = $"P_tesla_trap_closed_exp"
const asset TESLA_TRAP_PLACE_FX = $"P_tesla_trap_place"

#if CLIENT
const asset TESLA_TRAP_PLACE_RANGE_FX = $"P_tesla_trap_ar_place"
#endif // CLIENT

const string TESLA_TRAP_PLACEMENT_SOUND = "wattson_tactical_c"

const string TESLA_TRAP_ACTIVATE_SOUND = "wattson_tactical_d"
const string TESLA_TRAP_POLE_RISE_SOUND = "wattson_tactical_e"

const string TESLA_TRAP_LINK_ACTIVE_SOUND = "wattson_tactical_f"
const string TESLA_TRAP_LINK_SEGMENT_SOUND = "wattson_tactical_g"
const string TESLA_TRAP_LINK_POST_SOUND = "wattson_tactical_j"
const string TESLA_TRAP_LINK_LOOP_SOUND = "wattson_tactical_k"

const string TESLA_TRAP_LINK_OBSTRUCT_SOUND = "wattson_tactical_h"
const string TESLA_TRAP_LINK_RECONNECT_POST_SOUND = "wattson_tactical_i"
const string TESLA_TRAP_LINK_RECONNECT_POST_ENEMY_SOUND = "wattson_tactical_i_enemy"
const string TESLA_TRAP_LINK_RECONNECT_SEGMENT_SOUND = "wattson_tactical_g"

const string TESLA_TRAP_DISSOLVE_SOUND = "wattson_tactical_l"

const string TESLA_TRAP_LINK_DAMAGE_1P_SOUND = "wattson_tactical_m_1p"
const string TESLA_TRAP_LINK_DAMAGE_3P_SOUND = "wattson_tactical_m_3p"

const string TESLA_TRAP_POST_COLLAPSE_SOUND = "wattson_tactical_o"

const string TESLA_TRAP_DESTROY_SOUND = "wattson_tactical_p"
const string TESLA_TRAP_DAMAGE_SPARK_SOUND = "wattson_tactical_q"

const asset TESLA_TRAP_MODEL = $"mdl/props/gibraltar_bubbleshield/gibraltar_bubbleshield.rmdl"
const asset TESLA_TRAP_PROXY_MODEL = $"mdl/props/wattson_electric_fence/wattson_electric_fence.rmdl"
const asset TESLA_TRAP_POLE_MODEL = $"mdl/props/pathfinder_zipline/pathfinder_zipline.rmdl"
const asset TESLA_TRAP_TRIGGER_RADIUS_MODEL = $"mdl/weapons_r5/weapon_tesla_trap/mp_weapon_tesla_trap_ar_trigger_radius.rmdl"

const string TESLA_TRAP_WARNING_SOUND = "weapon_vortex_gun_explosivewarningbeep"

const float TESLA_TRAP_CANCEL_DELAY = 0.1

const float TESLA_TRAP_PLACEMENT_RANGE_MAX = 198//
const float TESLA_TRAP_PLACEMENT_RANGE_MIN = 0
const float TESLA_TRAP_PLACEMENT_SPACING_MIN = 64
const float TESLA_TRAP_PLACEMENT_SPACING_MIN_SQR = TESLA_TRAP_PLACEMENT_SPACING_MIN * TESLA_TRAP_PLACEMENT_SPACING_MIN
const vector TESLA_TRAP_BOUND_MINS = <-8, -8, 0>
const vector TESLA_TRAP_BOUND_MAXS = <8, 8, 16>
const vector TESLA_TRAP_PLACEMENT_TRACE_OFFSET = <0, 0, 128>//
const float TESLA_TRAP_PLACEMENT_MAX_HEIGHT_DELTA = 8.0

const float TESLA_TRAP_HEALTH = 25
const float TESLA_TRAP_ANGLE_LIMIT = 0.55
const float TESLA_TRAP_RADIUS = 256.0
const float TESLA_TRAP_DEPLOY_DELAY = 1.0

const float TESLA_TRAP_RISE_DURATION = 0.5
const float TESLA_TRAP_RISE_HEIGHT = 40.0
const float TESLA_TRAP_DROP_DURATION = 0.5
const float TESLA_TRAP_DURATION = 0.6
const float TESLA_TRAP_COOLDOWN = 6.0
const float TESLA_TRAP_ACTIVATE_DELAY = 1.0
const float TESLA_TRAP_REACTIVATE_DELAY = 1.1
const float TESLA_TRAP_EMP_DURATION = 3.0
const float TESLA_TRAP_CONE_HEIGHT_OFFSET = 24.0

const float TESLA_TRAP_LINK_HEIGHT = 24.0
const float TESLA_TRAP_LINK_DIST = 768.0//
const float TESLA_TRAP_LINK_CANCEL_DIST = 1024.0
const float TESLA_TRAP_LINK_SNAP_DIST = 98.0
const float TESLA_TRAP_LINK_DIST_SQR = TESLA_TRAP_LINK_DIST * TESLA_TRAP_LINK_DIST
const int TESLA_TRAP_LINK_COUNT_MAX = 2
const int TESLA_TRAP_LINK_FX_COUNT = 4
const int TESLA_TRAP_LINK_FX_MIN = 3
const float TESLA_TRAP_LINK_MAX_DOT = 0.95
const float TESLA_TRAP_LINK_MIN_VIEW_RATING = 0.95
const float TESLA_TRAP_LINK_MAX_GROUND_DIST = 64.0
const float TESLA_TRAP_LINK_GROUND_CHECK_INTERVAL = 64.0
const int TESLA_TRAP_LINK_GROUND_CHECK_FAIL_COUNT = 2

const int TESLA_TRAP_LINK_DAMAGE_AMOUNT = 10
const int TESLA_TRAP_LINK_DAMAGE_AMOUNT_HEAVY_ARMOR = 250
const float TESLA_TRAP_LINK_DAMAGE_DIST_MIN = 16.0
const float TESLA_TRAP_LINK_DAMAGE_DIST_MIN_SQR = TESLA_TRAP_LINK_DAMAGE_DIST_MIN * TESLA_TRAP_LINK_DAMAGE_DIST_MIN
const float TESLA_TRAP_LINK_DAMAGE_DIST_MAX = 16.0
const float TESLA_TRAP_LINK_DAMAGE_DIST_MAX_SQR = TESLA_TRAP_LINK_DAMAGE_DIST_MAX * TESLA_TRAP_LINK_DAMAGE_DIST_MAX
const float TESLA_TRAP_LINK_DAMAGE_INTERVAL = 0.5

const float TESLA_TRAP_POSE_PARAMETER_HEIGHT_MAX = 5.0

const float TESLA_TRAP_LINK_PING_INTERVAL = 3.0

const float TESLA_TRAP_LINK_TRIGGER_RADIUS = 96.0

const float TESLA_TRAP_PING_VO_DBOUNCE = 6.0
const float TESLA_TRAP_LINK_VO_DBOUNCE = 3
const float TESLA_TRAP_PLACEMENT_END_VO_DBOUNCE = 15.0
const float TESLA_TRAP_CONSIDERED_FAR_DIST = 2953 //

const bool TESLA_TRAP_DEBUG_DRAW = false
const bool TESLA_TRAP_DEBUG_DRAW_PLACEMENT = false
const bool TESLA_TRAP_DEBUG_DRAW_GROUND_CLAMP_PLACEMENT = false
const bool TESLA_TRAP_DEBUG_DRAW_GROUND_CLEARANCE = false
const bool TESLA_TRAP_DEBUG_DRAW_POST_INTERSECTION = false

const int TESLA_TRAP_TRACE_MASK = TRACE_MASK_SHOT & ~TRACE_MASK_WATER

enum eDeployLinkFlags
{
	DLF_NONE 			= 0,
	DLF_FAIL			= 1,
	DLF_CAN_LINK		= 2,
}

#if CLIENT
const float TESLA_TRAP_ICON_HEIGHT = 16.0
const bool TESLA_TRAP_DEBUG_DRAW_CLIENT_TRAP_LINKING = false
#endif //

const asset TESLA_TRAP_ACTIVATED_ICON = $"rui/hud/tactical_icons/wattson_trap_enemy_collided"

struct TeslaTrapPlacementInfo
{
	entity 	connectionOwner
	vector 	origin
	vector 	angles
	entity 	parentTo
	entity 	snapTo
	entity 	forceLinkTo
	int 	beamCount = 0
	int 	deployLinkState = eDeployLinkFlags.DLF_NONE
	bool   	success = false
}

struct TeslaTrapPlayerPlacementData
{
	int    maxLinks
	vector viewOrigin
	vector viewForward
	vector playerOrigin
	vector playerForward

}

struct TeslaTrapSortingData
{
	entity trap
	float  sortingRating
	float  distSqr
}

struct FramePlacementInfo
{
	float 	frameTime
	TeslaTrapPlacementInfo& placementInfo
}

#if SERVER
struct TeslaTrapLinkTriggerData
{
	int mainTrapID
	int otherTrapID
}

struct TeslaTrapLinkFXData
{
	int              numFXLinks
	array<entity>    damageFXs
	entity           linkTrigger
	array<entity>    controlPoints
}

struct TeslaTrapData
{
	int                               id
	entity                            trap
	array< int >                      linkedTrapIDs
	table< int, TeslaTrapLinkFXData > linkFXData
	bool                              pickedUp = false
	int                               maxBeamCount
}

struct TeslaTrapTimes
{
	float nextDamageTime 	= 0.0
	float nextPingTime		= 0.0
	float nextVOTime		= 0.0
}
#endif // SERVER

#if CLIENT
struct TrapMinimapData
{
	array<var> ruiArray
	array<entity> triggerArray
}
#endif //

struct
{
	#if SERVER
		int                                        nextTrapId = 0
		array < void functionref( entity, var ) >  teslaTrapTriggerCallbacks = []
		table < int, TeslaTrapData >               trapData
		table < entity, int >                      activeTrapIds
		table < entity, array< entity > >          activePlayerTraps
		table < entity, TeslaTrapLinkTriggerData > linkTriggerData
		table < entity, float >                    weaponConfigured
		table < entity, bool >                     hasPlacedLinkedTrap
		table < entity, float >                    lastTacticalVOTime
		table < entity, float >                    lastTacticalStowedVOTime
		int                                        realTimeObstructorArrayIndex
		int                                        scriptManagedTrapArrayID
		table < entity, TeslaTrapTimes >           trapTimes
		table < entity, bool >                     playerPickupLocked
	#endif // SERVER

	table< entity, TeslaTrapSortingData > trapSortingData    //
	table< entity, entity >               focalTrap
	FramePlacementInfo&					  framePlacementInfo

	entity 								  proxyEnt

	#if CLIENT
		array<entity>                       allTraps
		table< int, array< int > >          linkFXs_client
		table< int, entity >                linkAGs_client
		int                                 currentFXID = 0
		entity                              recalTrap
		table< entity, var >				trapRui
		table< entity, TrapMinimapData >    trapMinimapData
		float 								proxyBaseOffset = -1.0
	#endif // CLIENT

	//
	array<string> parentToRoot = [
		"_hover_tank_interior"
	]

} file



function MpWeaponTeslaTrap_Init()
{
	PrecacheParticleSystem( TESLA_TRAP_FX )
	PrecacheParticleSystem( TESLA_TRAP_START_FX )
	PrecacheParticleSystem( TESLA_TRAP_IDLE_FX )
	PrecacheParticleSystem( TESLA_TRAP_ZAP_FX )
	PrecacheParticleSystem( TESLA_TRAP_LINK_FX )
	PrecacheParticleSystem( TESLA_TRAP_LINK_ENEMY_FX )
	PrecacheParticleSystem( TESLA_TRAP_DAMAGE_SPARK_FX )
	PrecacheParticleSystem( TESLA_TRAP_DESTROY_FX )
	PrecacheParticleSystem( TESLA_TRAP_DESTROY_CLOSED_FX )
	PrecacheParticleSystem( TESLA_TRAP_PLACE_FX )

	PrecacheModel( TESLA_TRAP_MODEL )
	PrecacheModel( TESLA_TRAP_PROXY_MODEL )
	PrecacheModel( TESLA_TRAP_POLE_MODEL )
	PrecacheModel( TESLA_TRAP_TRIGGER_RADIUS_MODEL )

	#if SERVER
		file.scriptManagedTrapArrayID = CreateScriptManagedEntArray()
		file.realTimeObstructorArrayIndex = CreateScriptManagedEntArray()

		AddDamageCallbackSourceID( eDamageSourceId.mp_weapon_tesla_trap, TeslaTrap_DamagedTarget )
		AddCallback_OnClientConnected( TeslaTrap_OnPlayerConnected )
		AddCallback_OnClientDisconnected( TeslaTrap_OnPlayerDisconnected )

		RegisterSignal( "TeslaTrap_Activate" )
		RegisterSignal( "TeslaTrap_Deploy" )
		RegisterSignal( "TeslaTrap_Linked" )
		RegisterSignal( "TeslaTrap_Unlinked" )
		RegisterSignal( "TeslaTrap_PickedUp" )
		RegisterSignal( "TeslaTrap_LinkObstructed" )
		RegisterSignal( "TeslaTrap_DamageFXStop" )

		AddSpawnCallback( "prop_script", TeslaTrap_OnPropScriptSpawned )
		AddCallback_GameStateEnter( eGameState.WinnerDetermined, TeslaTrap_OnWinnerDetermined )
	#endif // SERVER

	#if CLIENT
		PrecacheParticleSystem( TESLA_TRAP_PLACE_RANGE_FX )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.placing_tesla_trap, TeslaTrap_OnBeginPlacement )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.placing_tesla_trap, TeslaTrap_OnEndPlacement )
		AddCreateCallback( "prop_script", TeslaTrap_OnPropScriptCreated )
		AddDestroyCallback( "prop_script", TeslaTrap_OnPropScriptDestroyed )

		AddCreateCallback( "trigger_cylinder_heavy", TeslaTrap_OntriggerCreated )
		AddDestroyCallback( "trigger_cylinder_heavy", TeslaTrap_OntriggerDestroyed )

		RegisterSignal( "TeslaTrap_StopFocalTrapUpdate" )
		RegisterSignal( "TeslaTrap_StopFocalTrapCancelUpdate" )
		RegisterSignal( "TeslaTrap_StopPlacementProxy" )
		RegisterSignal( "TeslaTrap_StopHudIconUpdate" )

		RegisterNetworkedVariableChangeCallback_ent( "focalTrap", OnFocusTrapChanged )

		AddCallback_PlayerClassActuallyChanged( TeslaTrap_OnPlayerClassChanged )
		AddCallback_OnPlayerChangedTeam( TeslaTrap_OnPlayerTeamChanged )
	#endif // CLIENT
}

#if SERVER
void function TeslaTrap_MakeEntityRealTimeObstructor( entity ent )
{
	AddToScriptManagedEntArray( file.realTimeObstructorArrayIndex, ent )
}

void function TeslaTrap_OnPlayerConnected( entity player )
{
	file.hasPlacedLinkedTrap[ player ] <- false
	file.lastTacticalVOTime[ player ] <- -100.0
	file.lastTacticalStowedVOTime[ player ] <- -100.0
	file.activePlayerTraps[ player ] <- []
}

void function TeslaTrap_OnPlayerDisconnected( entity player )
{
	if ( player in file.trapTimes )
		delete file.trapTimes[ player ]
	if ( player in file.hasPlacedLinkedTrap )
		delete file.hasPlacedLinkedTrap[ player ]
	if ( player in file.lastTacticalVOTime )
		delete file.lastTacticalVOTime[ player ]
	if ( player in file.lastTacticalStowedVOTime )
		delete file.lastTacticalStowedVOTime[ player ]
	if ( player in file.activePlayerTraps )
		delete file.activePlayerTraps[ player ]
	if ( player in file.playerPickupLocked )
		delete file.playerPickupLocked[ player ]
}
#endif // SERVER

#if CLIENT
void function TeslaTrap_OnPlayerClassChanged( entity player )
{
	entity localViewPlayer = GetLocalViewPlayer()
	entity localClientPlayer = GetLocalClientPlayer()
	bool playerIsLocalViewPlayer = (player == localViewPlayer)

	if ( playerIsLocalViewPlayer )
	{
		player.Signal( "TeslaTrap_StopFocalTrapUpdate" )
		player.Signal( "TeslaTrap_StopHudIconUpdate" )
	}
}
#endif // CLIENT

void function OnWeaponActivate_weapon_tesla_trap( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )
	#if CLIENT
		ownerPlayer.Signal( "TeslaTrap_StopFocalTrapUpdate" )

		//
		thread TeslaTrap_MaxDistanceAutoCancelUpdate( ownerPlayer )

		if ( !InPrediction() ) //
			return
	#endif

	int statusEffect = eStatusEffect.placing_tesla_trap
	StatusEffect_AddEndless( ownerPlayer, statusEffect, 1.0 )

	#if SERVER
		if ( ownerPlayer in file.hasPlacedLinkedTrap )
			file.hasPlacedLinkedTrap[ ownerPlayer ] = false

		TeslaTrap_SetPlacementMaxLinksToDefault( weapon )
		file.weaponConfigured[ weapon ] <- Time() + TESLA_TRAP_CANCEL_DELAY

		AddButtonPressedPlayerInputCallback( ownerPlayer, IN_ZOOM, TeslaTrap_AttemptRemotePickup )
		AddButtonPressedPlayerInputCallback( ownerPlayer, IN_ZOOM_TOGGLE, TeslaTrap_AttemptRemotePickup )
		AddButtonReleasedPlayerInputCallback( ownerPlayer, IN_ZOOM, TeslaTrap_ReleasePickup )
		AddButtonReleasedPlayerInputCallback( ownerPlayer, IN_ZOOM_TOGGLE, TeslaTrap_ReleasePickup )
	#endif
}

void function OnWeaponDeactivate_weapon_tesla_trap( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )
	#if CLIENT
		thread TeslaTrap_TrackFocalTrapForPlayer( ownerPlayer )
		ownerPlayer.Signal( "TeslaTrap_StopFocalTrapCancelUpdate" )

		if ( !InPrediction() ) //
			return
	#endif //

	StatusEffect_StopAllOfType( ownerPlayer, eStatusEffect.placing_tesla_trap )

	#if SERVER
		if ( ownerPlayer in file.hasPlacedLinkedTrap )
		{
			if ( file.hasPlacedLinkedTrap[ ownerPlayer ] && IsAlive( ownerPlayer ) )
			{
				float lastStowVO = (ownerPlayer in file.lastTacticalStowedVOTime) ? file.lastTacticalStowedVOTime[ ownerPlayer ] : -100.0
				if ( lastStowVO + TESLA_TRAP_PLACEMENT_END_VO_DBOUNCE <= Time() )
				{
					file.lastTacticalStowedVOTime[ ownerPlayer ] <- Time()
					PlayBattleChatterLineToSpeakerAndTeam( ownerPlayer, "bc_tactical" )
				}
			}

			file.hasPlacedLinkedTrap[ ownerPlayer ] = false
		}

		TeslaTrap_ReleasePickup( ownerPlayer )

		TeslaTrap_SetPlacementMaxLinksToDefault( weapon )
		TeslaTrap_RemoveDoubleLinkMode( weapon )
		TeslaTrap_ClearFocalTrapForPlayer( ownerPlayer )
		RemoveButtonPressedPlayerInputCallback( ownerPlayer, IN_ZOOM, TeslaTrap_AttemptRemotePickup )
		RemoveButtonPressedPlayerInputCallback( ownerPlayer, IN_ZOOM_TOGGLE, TeslaTrap_AttemptRemotePickup )
		RemoveButtonReleasedPlayerInputCallback( ownerPlayer, IN_ZOOM, TeslaTrap_ReleasePickup )
		RemoveButtonReleasedPlayerInputCallback( ownerPlayer, IN_ZOOM_TOGGLE, TeslaTrap_ReleasePickup )
	#endif // SERVER
}

void function OnWeaponOwnerChanged_weapon_tesla_trap( entity weapon, WeaponOwnerChangedParams changeParams )
{
	if ( IsValid( changeParams.oldOwner ) && changeParams.oldOwner in file.focalTrap )
		delete file.focalTrap[ changeParams.oldOwner ]

	#if CLIENT
		if ( IsValid( changeParams.oldOwner ) && IsValid( changeParams.newOwner ) )
		{
			changeParams.oldOwner.Signal( "TeslaTrap_StopFocalTrapUpdate" )
			changeParams.oldOwner.Signal( "TeslaTrap_StopHudIconUpdate" )
		}

		if ( IsValid( changeParams.newOwner ) && changeParams.newOwner == GetLocalViewPlayer() )
		{
			thread TeslaTrap_TrackFocalTrapForPlayer( changeParams.newOwner )
			thread TeslaTrap_UpdateHudMarkers( changeParams.newOwner )
		}
	#endif // SERVER
}

bool function OnWeaponAttemptOffhandSwitch_weapon_tesla_trap( entity weapon )
{
	//
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	//
	if ( Bleedout_IsBleedingOut( ownerPlayer ) )
		return false

	entity player = weapon.GetWeaponOwner()
	if ( player.IsPhaseShifted() )
		return false

	//
	if ( player.IsZiplining() )
		return false

	asset model  = TESLA_TRAP_PROXY_MODEL
	entity proxy = TeslaTrap_CreateTrapPlacementProxy( model )

	TeslaTrap_UpdateFocalNodeForPlayer( ownerPlayer, proxy )

	if ( weapon == ownerPlayer.GetActiveWeapon( eActiveInventorySlot.mainHand ) )
		return true //

	//
	if ( !TeslaTrap_PlayerHasFocalTrap( ownerPlayer ) )
	{
		int ammoReq  = weapon.GetAmmoPerShot()
		int currAmmo = weapon.GetWeaponPrimaryClipCount()
		if ( currAmmo < ammoReq )
			return false
	}

#if SERVER
	if ( weapon in file.weaponConfigured )
	{
		if ( file.weaponConfigured[ weapon ] > Time() )
		{
			file.weaponConfigured[ weapon ] = Time() + TESLA_TRAP_CANCEL_DELAY
			return false
		}
		else
		{
			file.weaponConfigured[ weapon ] = Time() + TESLA_TRAP_CANCEL_DELAY
		}
	}
#endif // SERVER

	#if CLIENT
		ownerPlayer.Signal( "TeslaTrap_StopFocalTrapUpdate" )
	#endif // CLIENT

	return true
}

var function OnWeaponPrimaryAttack_weapon_tesla_trap( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	asset model = TESLA_TRAP_PROXY_MODEL

	entity proxy                         = TeslaTrap_CreateTrapPlacementProxy( model )
	TeslaTrapPlacementInfo placementInfo = TeslaTrap_GetPlacementInfo( ownerPlayer, proxy )

	if ( !placementInfo.success )
		return 0

	//
	int ammoReq  = weapon.GetAmmoPerShot()
	int currAmmo = weapon.GetWeaponPrimaryClipCount()
	if ( currAmmo < ammoReq && !IsValid( placementInfo.snapTo ) )
	{
		#if CLIENT
			printf( "mp_weapon_tesla_trap: No more ammo before placing trap. Switching out with 'invnext'." )
			ownerPlayer.ClientCommand( "invnext" )
		#endif //

		return 0
	}

	#if SERVER
		if ( ownerPlayer in file.playerPickupLocked )
			return 0

		if ( IsValid( placementInfo.snapTo ) && TeslaTrap_PlayerHasFocalTrap( ownerPlayer ) )
		{
			entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( ownerPlayer )
			if ( (focalTrap in file.activeTrapIds) && (placementInfo.snapTo in file.activeTrapIds) )
			{
				int id                  = file.activeTrapIds[ focalTrap ]
				int otherID             = file.activeTrapIds[ placementInfo.snapTo ]
				TeslaTrapData trapData  = file.trapData[ id ]
				TeslaTrapData otherData = file.trapData[ otherID ]

				if ( trapData.trap.GetTeam() == ownerPlayer.GetTeam() )
					TeslaTrap_AttemptTrapLink( trapData, otherData, placementInfo )
				else
					TeslaTrap_AttemptTrapLink( otherData, trapData, placementInfo )

				weapon.StartCustomActivity( "ACT_VM_SECONDARYATTACK", 0 )
			}
		}
		else
		{
			thread TeslaTrap_Deploy( ownerPlayer, placementInfo )
		}

		TeslaTrap_SetPlacementMaxLinksToExtend( weapon )
		TeslaTrap_RemoveDoubleLinkMode( weapon )
	#endif

	PlayerUsedOffhand( ownerPlayer, weapon, true, null, {pos = placementInfo.origin} )

	if ( IsValid( placementInfo.snapTo ) )
	{
		#if CLIENT
			if ( currAmmo < ammoReq )
			{
				printf( "mp_weapon_tesla_trap: No more ammo after placing trap. Switching out with 'invnext'." )
				ownerPlayer.ClientCommand( "invnext" )
			}
		#endif // CLIENT

		return 0
	}
	else
	{
		return weapon.GetAmmoPerShot()
	}
}

TeslaTrapPlacementInfo function TeslaTrap_GetPlacementInfo( entity player, entity proxy, bool ignorePlacedTraps = false, int maxFallbacks = 3 )
{
	if ( IsValid( file.framePlacementInfo ) )
	{
		if ( file.framePlacementInfo.frameTime == Time() )
			return file.framePlacementInfo.placementInfo
	}

	vector eyePos  = player.EyePosition()
	vector viewVec = player.GetViewVector()
	vector angles  = < 0, VectorToAngles( viewVec ).y, 0 >

	float maxRange = TESLA_TRAP_PLACEMENT_RANGE_MAX

	array<entity> ignoreEnts = TeslaTrap_GetAllDead()
	ignoreEnts.extend( GetFriendlySquadArrayForPlayer_AliveConnected( player ) )
	ignoreEnts.append( player )
	ignoreEnts.append( proxy )

	if ( ignorePlacedTraps )
		ignoreEnts.extend( TeslaTrap_GetAll() )

	TraceResults viewTraceResults = TraceLine( eyePos, eyePos + player.GetViewVector() * (TESLA_TRAP_PLACEMENT_RANGE_MAX * 2), ignoreEnts, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	if ( viewTraceResults.fraction < 1.0 )
	{
		float slope = fabs( viewTraceResults.surfaceNormal.x ) + fabs( viewTraceResults.surfaceNormal.y )
		if ( slope < TESLA_TRAP_ANGLE_LIMIT )
			maxRange = min( Distance( eyePos, viewTraceResults.endPos ), TESLA_TRAP_PLACEMENT_RANGE_MAX )
	}

	vector idealPos          = player.GetOrigin() + (AnglesToForward( angles ) * TESLA_TRAP_PLACEMENT_RANGE_MAX)
	TraceResults fwdResults  = TraceHull( eyePos + viewVec * min( TESLA_TRAP_PLACEMENT_RANGE_MIN, maxRange ), eyePos + viewVec * maxRange, TESLA_TRAP_BOUND_MINS, TESLA_TRAP_BOUND_MAXS, ignoreEnts, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	TraceResults downResults = TraceHull( fwdResults.endPos, fwdResults.endPos - TESLA_TRAP_PLACEMENT_TRACE_OFFSET, TESLA_TRAP_BOUND_MINS, TESLA_TRAP_BOUND_MAXS, ignoreEnts, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )

	if ( TESLA_TRAP_DEBUG_DRAW_PLACEMENT )
	{
		DebugDrawBox( fwdResults.endPos, TESLA_TRAP_BOUND_MINS, TESLA_TRAP_BOUND_MAXS, 0, 255, 0, 1, 1.0 ) //
		DebugDrawBox( downResults.endPos, TESLA_TRAP_BOUND_MINS, TESLA_TRAP_BOUND_MAXS, 0, 0, 255, 1, 1.0 ) //
		DebugDrawLine( eyePos + viewVec * min( TESLA_TRAP_PLACEMENT_RANGE_MIN, maxRange ), fwdResults.endPos, 0, 255, 0, true, 1.0 ) //
		DebugDrawLine( fwdResults.endPos, eyePos + viewVec * maxRange, 255, 0, 0, true, 1.0 ) //
		DebugDrawLine( fwdResults.endPos, downResults.endPos, 0, 0, 255, true, 1.0 ) //
		DebugDrawLine( player.GetOrigin(), player.GetOrigin() + (AnglesToForward( angles ) * TESLA_TRAP_PLACEMENT_RANGE_MAX), 0, 255, 0, true, 1.0 ) //
		DebugDrawLine( eyePos + <0, 0, 8>, eyePos + <0, 0, 8> + (viewVec * TESLA_TRAP_PLACEMENT_RANGE_MAX), 0, 255, 0, true, 1.0 ) //

		DebugDrawLine( eyePos + <0, 0, 4>, viewTraceResults.endPos + <0, 0, 4>, 0, 255, 0, true, 1.0 ) //
	}

	TeslaTrapPlacementInfo placementInfo = TeslaTrap_GetPlacementInfoFromTraceResults( player, proxy, downResults, viewTraceResults, ignoreEnts, idealPos )

	int attempts       = 0
	vector fallbackPos = fwdResults.endPos
	while ( !placementInfo.success && attempts < maxFallbacks )
	{
		fallbackPos = fallbackPos - (viewVec * (Length( TESLA_TRAP_BOUND_MINS )))
		TraceResults downFallbackResults = TraceHull( fallbackPos, fallbackPos - TESLA_TRAP_PLACEMENT_TRACE_OFFSET, TESLA_TRAP_BOUND_MINS, TESLA_TRAP_BOUND_MAXS, ignoreEnts, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )

		if ( TESLA_TRAP_DEBUG_DRAW_PLACEMENT )
		{
			DebugDrawBox( downFallbackResults.endPos, TESLA_TRAP_BOUND_MINS, TESLA_TRAP_BOUND_MAXS, 255, 0, 0, 1, 1.0 ) //
		}

		placementInfo = TeslaTrap_GetPlacementInfoFromTraceResults( player, proxy, downFallbackResults, viewTraceResults, ignoreEnts, idealPos )
		attempts++
	}

	if ( placementInfo.success && TeslaTrap_PlayerHasFocalTrap( player ) && !IsValid( placementInfo.snapTo ) )
	{
		entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( player )
		if ( !TeslaTrap_CanDeploy( proxy, placementInfo.origin, AnglesToUp( placementInfo.angles ), focalTrap, placementInfo ) )
			placementInfo.success = false
	}

	FramePlacementInfo framePlacementInfo
	framePlacementInfo.frameTime = Time()
	framePlacementInfo.placementInfo = placementInfo
	file.framePlacementInfo = framePlacementInfo

	return placementInfo
}

TeslaTrapPlacementInfo function TeslaTrap_GetPlacementInfoFromTraceResults( entity player, entity proxy, TraceResults hullTraceResults, TraceResults viewTraceResults, array<entity> ignoreEnts, vector idealPos )
{
	vector viewVec = player.GetViewVector()
	vector angles  = < 0, VectorToAngles( viewVec ).y, 0 >

	bool isScriptedPlaceable = false
	if ( IsValid( hullTraceResults.hitEnt ) )
	{
		var hitEntClassname = hullTraceResults.hitEnt.GetNetworkedClassName()
		if ( hitEntClassname == "func_brush" || hitEntClassname == "script_mover" || hitEntClassname == "func_brush_lightweight" )
		{
			isScriptedPlaceable = true
		}
		else if ( hitEntClassname == "prop_script" )
		{
			if ( hullTraceResults.hitEnt.GetScriptPropFlags() == PROP_IS_VALID_FOR_TURRET_PLACEMENT )
				isScriptedPlaceable = true
		}
	}


	bool success = !hullTraceResults.startSolid && hullTraceResults.fraction < 1.0 && (hullTraceResults.hitEnt.IsWorld() || isScriptedPlaceable)

	entity parentTo
	if ( IsValid( hullTraceResults.hitEnt ) && (hullTraceResults.hitEnt.GetNetworkedClassName() == "func_brush" || hullTraceResults.hitEnt.GetNetworkedClassName() == "script_mover" || hullTraceResults.hitEnt.GetNetworkedClassName() == "func_brush_lightweight") )
	{
		parentTo = hullTraceResults.hitEnt

		if ( file.parentToRoot.contains( parentTo.GetScriptName() ) )
		{
			entity parentAbove = parentTo.GetParent()
			while ( IsValid( parentAbove ) )
			{
				parentTo = parentAbove
				parentAbove = parentTo.GetParent()
			}
		}
	}

	vector surfaceAngles = angles
	vector proxyTestPos = <0, 0, 0>
	vector proxyTestAngles = <0, 0, 0>

	if ( success )
	{
		#if CLIENT
			proxy.SetOrigin( hullTraceResults.endPos )
			proxy.SetAngles( surfaceAngles )
		#endif

		proxyTestPos = hullTraceResults.endPos
		proxyTestAngles = surfaceAngles
	}

	if ( success && hullTraceResults.hitEnt != null && (!hullTraceResults.hitEnt.IsWorld() && !isScriptedPlaceable) )
	{
		surfaceAngles = angles
		success = false
	}

	if ( success && !TeslaTrap_PlayerReachPos( player, hullTraceResults.endPos, true, 90, ignoreEnts ) )
	{
		surfaceAngles = angles
		success = false
	}

	vector surfaceNormals = <0, 0, 0>
	if ( success && hullTraceResults.fraction < 1.0 )
	{
		vector up      	= hullTraceResults.surfaceNormal
		vector forward 	= CrossProduct( up, <1, 0, 0> )
		vector right 	= CrossProduct( forward, up )

		float length = Length( TESLA_TRAP_BOUND_MINS )

		array< vector > groundTestOffsets = [
			<0, 0, 0>,
			(-right * 6) + (forward * 6),
			(-right * 6) + (-forward * 6),
			(right * 6) + (forward * 6),
			(right * 6) + (-forward * 6),
		]

		surfaceAngles = <0, 0, 0>
		vector testNormal = <0, 0, 1>
		vector bestNormal = <0, 0, -1>
		float bestDot     = -1.0
		foreach ( int i, vector testOffset in groundTestOffsets )
		{
			vector testPos           = proxyTestPos + testOffset
			TraceResults traceResult = TraceLine( testPos + (up * TESLA_TRAP_PLACEMENT_MAX_HEIGHT_DELTA), testPos + (up * -TESLA_TRAP_PLACEMENT_MAX_HEIGHT_DELTA), ignoreEnts, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )

			if ( TESLA_TRAP_DEBUG_DRAW_GROUND_CLAMP_PLACEMENT )
			{
				DebugDrawLine( testPos, traceResult.endPos, 255, 0, 0, true, 0.05 )
			}

			float dot = DotProduct( testNormal, traceResult.surfaceNormal )

			if ( dot >= bestDot )
			{
				bestDot = dot
				bestNormal = traceResult.surfaceNormal

				if ( bestDot >= 0.8 )
					break
			}
		}

		surfaceNormals = bestNormal
		surfaceAngles = AnglesOnSurface( bestNormal, AnglesToRight( angles ) )
	}

	if ( hullTraceResults.fraction < 1.0 )
	{
		surfaceAngles = AnglesOnSurface( surfaceNormals, angles )
		vector newUpDir = AnglesToUp( surfaceAngles )
		vector oldUpDir = AnglesToUp( angles )

		if ( DotProduct( newUpDir, oldUpDir ) < TESLA_TRAP_ANGLE_LIMIT )
		{
			surfaceAngles = angles
			success = false
		}
	}

	if ( success )
	{
		#if CLIENT
			proxy.SetOrigin( hullTraceResults.endPos )
			proxy.SetAngles( surfaceAngles )
		#endif

		proxyTestPos = hullTraceResults.endPos
		proxyTestAngles = surfaceAngles

		TraceResults traceResult = TraceLine( proxyTestPos + (hullTraceResults.surfaceNormal * 2), proxyTestPos + (hullTraceResults.surfaceNormal * -2), ignoreEnts, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
		if ( traceResult.fraction == 1.0 )
		{
			surfaceAngles = angles
			success = false
		}
	}

	if ( success )
	{
		vector startPos = hullTraceResults.endPos + (surfaceNormals * TESLA_TRAP_LINK_HEIGHT * 0.5)
		vector endPos = hullTraceResults.endPos + (surfaceNormals * (TESLA_TRAP_LINK_HEIGHT * TESLA_TRAP_LINK_FX_COUNT))
		TraceResults clearanceTraceResults = TraceLineHighDetail( startPos, endPos, ignoreEnts, TESLA_TRAP_TRACE_MASK, TRACE_COLLISION_GROUP_NONE )

		float height = (TESLA_TRAP_LINK_HEIGHT * TESLA_TRAP_LINK_FX_COUNT) * clearanceTraceResults.fraction
		int linkCount = int( height / TESLA_TRAP_LINK_HEIGHT )
		success = success && linkCount >= TESLA_TRAP_LINK_FX_MIN

	}


	TeslaTrapPlacementInfo placementInfo
	placementInfo.connectionOwner = player
	placementInfo.success = success
	placementInfo.origin = hullTraceResults.endPos
	placementInfo.angles = surfaceAngles
	placementInfo.parentTo = parentTo

	bool canSnap = TelsaTrap_AttemptSnapToNeighbor( player, hullTraceResults.endPos, placementInfo )

	if ( success && TeslaTrap_PlayerHasFocalTrap( player ) && !canSnap )
	{
		entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( player )
		if ( !TeslaTrap_CanLink( proxy, placementInfo.origin, AnglesToUp( placementInfo.angles ), focalTrap, placementInfo ) )
		{
			placementInfo.success = false
			placementInfo.deployLinkState = eDeployLinkFlags.DLF_FAIL
		}
	}

	return placementInfo
}

bool function TeslaTrap_PlayerReachPos( entity player, vector pos, bool doTrace, float degrees, array<entity> ignoreEnts )
{
	float minDot = deg_cos( degrees )
	float dot    = DotProduct( Normalize( pos - player.EyePosition() ), player.GetViewVector() )
	if ( dot < minDot )
		return false

	if ( doTrace )
	{
		TraceResults trace = TraceLine( player.EyePosition(), pos, ignoreEnts, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
		if ( trace.fraction < 0.99 )
			return false
	}

	return true
}

bool function TeslaTrap_OriginTooCloseToNeighbor( vector origin )
{
	array<entity> traps = TeslaTrap_GetAll()
	foreach ( entity trap in traps )
	{
		float distSqr = DistanceSqr( origin, trap.GetOrigin() )
		if ( distSqr <= TESLA_TRAP_PLACEMENT_SPACING_MIN_SQR )
			return true
	}

	return false
}

bool function TelsaTrap_AttemptSnapToNeighbor( entity player, vector origin, TeslaTrapPlacementInfo placementInfo )
{
	if ( !TeslaTrap_PlayerHasFocalTrap( player ) )
		return false

	entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( player )

	entity closestTrap
	float closestDist = TESLA_TRAP_PLACEMENT_SPACING_MIN_SQR

	array<entity> traps = TeslaTrap_GetAllLinkable()
	foreach ( entity trap in traps )
	{
		if ( trap == focalTrap )
			continue

		float distSqr = DistanceSqr( origin, trap.GetOrigin() )
		if ( distSqr > closestDist )
			continue

		if ( IsValid( placementInfo.parentTo ) && focalTrap.GetParent() != placementInfo.parentTo )
			continue

		if ( TeslaTrap_AreTrapsLinked( focalTrap, trap ) )
			continue

		if ( !TeslaTrap_CanDeploy( focalTrap, focalTrap.GetOrigin(), focalTrap.GetUpVector(), trap, placementInfo ) )
		{
			continue
		}

		int team = player.GetTeam()
		if ( focalTrap.GetTeam() != team && trap.GetTeam() != team )
			continue

		if ( distSqr <= closestDist )
		{
			closestTrap = trap
			closestDist = distSqr
		}
	}

	if ( IsValid( closestTrap ) )
	{
		placementInfo.origin = closestTrap.GetOrigin()
		placementInfo.angles = closestTrap.GetAngles()
		placementInfo.snapTo = closestTrap
		placementInfo.success = true

		return true
	}

	return false
}

entity function TeslaTrap_CreateTrapPlacementProxy( asset modelName )
{
	if ( !IsValid( file.proxyEnt ) )
	{
		#if SERVER
			entity proxy = CreatePropDynamic( modelName, <0, 0, 0>, <0, 0, 0> )
		#else
			entity proxy = CreateClientSidePropDynamic( <0, 0, 0>, <0, 0, 0>, modelName )
		#endif
		proxy.kv.renderamt = 255
		proxy.kv.rendermode = 3
		proxy.kv.rendercolor = "255 255 255 255"
		proxy.Hide()

		file.proxyEnt = proxy
	}
	else
	{
		file.proxyEnt.SetOrigin( <0, 0, 0> )
		file.proxyEnt.SetAngles( <0, 0, 0> )
	}

	return file.proxyEnt
}

#if SERVER
void function TeslaTrap_CancelPlacement( entity player )
{
	if ( player.IsUsingOffhandWeapon( eActiveInventorySlot.mainHand ) )
	{
		entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( !IsValid( activeWeapon ) )
			return

		if ( activeWeapon.GetWeaponClassName() != TESLA_TRAP_WEAPON_NAME )
			return

		if ( (activeWeapon in file.weaponConfigured) && file.weaponConfigured[ activeWeapon ] > Time() )
			return

		file.weaponConfigured[ activeWeapon ] <- Time() + TESLA_TRAP_CANCEL_DELAY
		SwapToLastEquippedPrimary( player )
	}
}

void function TeslaTrap_SetPlacementMaxLinksToDefault( entity weapon )
{
	weapon.SetScriptFlags0( 0 )
}

void function TeslaTrap_SetPlacementMaxLinksToExtend( entity weapon )
{
	weapon.SetScriptFlags0( 1 )
}

void function TeslaTrap_RemoveDoubleLinkMode( entity weapon )
{
	if ( weapon.HasMod( "double_link_mod" ) )
		weapon.RemoveMod( "double_link_mod" )
}
#endif // SERVER

int function TeslaTrap_GetPlacementMaxLinks( entity player )
{
	if ( !IsValid( player ) )
		return -1

	entity weapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )

	if ( !IsValid( weapon ) )
		return -1

	string className = weapon.GetWeaponClassName()
	if ( className != "mp_weapon_tesla_trap" )
		return -1

	if ( weapon.GetScriptFlags0() > 0 )
	{
		array<string> mods = weapon.GetMods()
		foreach ( mod in mods )
		{
			if ( mod == "double_link_mod" )
				return TESLA_TRAP_LINK_COUNT_MAX
		}
	}

	return weapon.GetScriptFlags0()
}

#if CLIENT
void function TeslaTrap_OnBeginPlacement( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	asset model = TESLA_TRAP_PROXY_MODEL

	thread TeslaTrap_PlacementProxy( player, model )
}

void function TeslaTrap_OnEndPlacement( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	player.Signal( "TeslaTrap_StopPlacementProxy" )
}

void function TeslaTrap_PlacementProxy( entity player, asset model )
{
	player.EndSignal( "TeslaTrap_StopPlacementProxy" )

	entity proxy = TeslaTrap_CreateTrapPlacementProxy( model )
	proxy.EnableRenderAlways()
	proxy.Show()
	DeployableModelHighlight( proxy )

	var placementRui        = CreateCockpitPostFXRui( $"ui/tesla_trap_placement.rpak", RuiCalculateDistanceSortKey( player.EyePosition(), proxy.GetOrigin() ) )
	int placementAttachment = proxy.LookupAttachment( "BASE_POINT" )

	RuiSetInt( placementRui, "trapLimit", TESLA_TRAP_MAX_TRAPS )
	RuiTrackFloat3( placementRui, "mainTrapPos", proxy, RUI_TRACK_POINT_FOLLOW, placementAttachment )
	RuiKeepSortKeyUpdated( placementRui, true, "mainTrapPos" )

	int attachment = proxy.LookupAttachment( "BASE_POINT" )
	var linkRui    = CreateCockpitRui( $"ui/tesla_trap_link.rpak", 0 )
	RuiSetBool( linkRui, "showAll", false )
	RuiTrackFloat3( linkRui, "mainTrapPos", proxy, RUI_TRACK_POINT_FOLLOW, attachment )
	RuiSetFloat( linkRui, "maxDist", TESLA_TRAP_LINK_DIST )
	RuiKeepSortKeyUpdated( linkRui, true, "otherTrapPos" )

	int fxHandle = -1
	table<entity, int> proxyRangeTable
	proxyRangeTable[ proxy ] <- fxHandle

	OnThreadEnd(
		function() : ( proxy, proxyRangeTable, placementRui, linkRui )
		{
			RuiDestroy( placementRui )
			RuiDestroy( linkRui )

			int fxHandle = proxyRangeTable[ proxy ]
			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, true, false )

			if ( IsValid( proxy ) )
				proxy.Hide()

			file.recalTrap = null
		}
	)

	entity lastFocalTrap
	while ( true )
	{
		proxy.ClearParent()
		TeslaTrapPlacementInfo placementInfo = TeslaTrap_GetPlacementInfo( player, proxy )

		proxy.SetOrigin( placementInfo.origin )
		proxy.SetAngles( placementInfo.angles )

		if ( IsValid( placementInfo.parentTo ) )
			proxy.SetParent( placementInfo.parentTo )

		entity weapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
		int ammoReq   = weapon.GetAmmoPerShot()
		int currAmmo  = weapon.GetWeaponPrimaryClipCount()
		if ( currAmmo < ammoReq && !IsValid( placementInfo.snapTo ) )
			placementInfo.success = false

		array<entity> linkTraps
		bool canRecall = false
		file.recalTrap = null

		bool hasFocalTrap = TeslaTrap_PlayerHasFocalTrap( player )
		if ( hasFocalTrap )
		{
			entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( player )
			linkTraps = TeslaTrap_AttemptTrapLinkOnClient( proxy, focalTrap, placementInfo )

			RuiSetFloat3( linkRui, "otherTrapPos", focalTrap.GetOrigin() + <0, 0, 6> )

			float distSqr = DistanceSqr( placementInfo.origin, focalTrap.GetOrigin() )
			if ( distSqr <= (TESLA_TRAP_PLACEMENT_RANGE_MAX * TESLA_TRAP_PLACEMENT_RANGE_MAX) )
			{
				canRecall = true
				file.recalTrap = focalTrap
			}
		}

		if ( !placementInfo.success )
			DeployableModelInvalidHighlight( proxy )
		else if ( placementInfo.success )
			DeployableModelHighlight( proxy )

		TeslaTrapPlayerPlacementData placementData
		placementData.maxLinks = TeslaTrap_GetPlacementMaxLinks( player )
		placementData.viewOrigin = player.EyePosition()
		placementData.viewForward = player.GetViewForward()
		placementData.playerOrigin = player.GetOrigin()
		placementData.playerForward = FlattenVector( player.GetViewForward() )

		bool tacticalChargeActive = StatusEffect_GetSeverity( player, eStatusEffect.trophy_tactical_charge ) > 0
		RuiSetBool( placementRui, "boostActive", tacticalChargeActive )

		RuiSetBool( placementRui, "success", placementInfo.success )
		RuiSetBool( placementRui, "canRecall", canRecall )
		RuiSetInt( placementRui, "maxLinkCount", placementData.maxLinks )
		RuiSetInt( placementRui, "linkCount", linkTraps.len() )
		RuiSetInt( placementRui, "linkCountAvailable", linkTraps.len() )
		RuiSetInt( placementRui, "trapCount", TeslaTrap_GetOwnedLivingTrapCountOnClient( player ) )
		RuiSetBool( placementRui, "snapTo", IsValid( placementInfo.snapTo ) )

		RuiTrackFloat( placementRui, "chargeFrac", weapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )

		RuiSetBool( linkRui, "showAll", false )
		RuiSetBool( linkRui, "success", placementInfo.success )

		if ( hasFocalTrap )
		{
			entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( player )

			RuiSetBool( linkRui, "showAll", true )
			RuiSetBool( linkRui, "success", placementInfo.success )
			RuiSetFloat3( linkRui, "otherTrapPos", focalTrap.GetOrigin() + <0, 0, 6> )

			RuiSetBool( linkRui, "showDial", true )

			if ( TESLA_TRAP_DEBUG_DRAW_CLIENT_TRAP_LINKING )
			{
				DebugDrawLine( proxy.GetOrigin(), focalTrap.GetOrigin(), 0, 255, 0, true, 0.1 )
			}

			if ( lastFocalTrap != focalTrap )
			{
				fxHandle = proxyRangeTable[ proxy ]
				if ( EffectDoesExist( fxHandle ) )
				{
					EffectStop( fxHandle, true, false )
					proxyRangeTable[ proxy ] = -1
				}

				fxHandle = StartParticleEffectOnEntity( focalTrap, GetParticleSystemIndex( TESLA_TRAP_PLACE_RANGE_FX ), FX_PATTACH_POINT_FOLLOW, focalTrap.LookupAttachment( "REF" ) )
				proxyRangeTable[ proxy ] = fxHandle
			}

			lastFocalTrap = focalTrap
		}
		else
		{
			//
			if ( EffectDoesExist( fxHandle ) )
			{
				EffectStop( fxHandle, true, false )
				proxyRangeTable[ proxy ] = -1
			}
		}

		WaitFrame()
	}
}
#endif //

/*
███████╗██╗██╗  ██╗    ████████╗██╗  ██╗██╗███████╗       ███████╗███████╗███████╗     ██████╗ ██╗████████╗    ██████╗ ██╗███████╗███████╗
██╔════╝██║╚██╗██╔╝    ╚══██╔══╝██║  ██║██║██╔════╝       ██╔════╝██╔════╝██╔════╝    ██╔════╝ ██║╚══██╔══╝    ██╔══██╗██║██╔════╝██╔════╝
█████╗  ██║ ╚███╔╝        ██║   ███████║██║███████╗       ███████╗█████╗  █████╗      ██║  ███╗██║   ██║       ██║  ██║██║█████╗  █████╗
██╔══╝  ██║ ██╔██╗        ██║   ██╔══██║██║╚════██║       ╚════██║██╔══╝  ██╔══╝      ██║   ██║██║   ██║       ██║  ██║██║██╔══╝  ██╔══╝
██║     ██║██╔╝ ██╗       ██║   ██║  ██║██║███████║██╗    ███████║███████╗███████╗    ╚██████╔╝██║   ██║       ██████╔╝██║██║     ██║  ██╗
╚═╝     ╚═╝╚═╝  ╚═╝       ╚═╝   ╚═╝  ╚═╝╚═╝╚══════╝╚═╝    ╚══════╝╚══════╝╚══════╝     ╚═════╝ ╚═╝   ╚═╝       ╚═════╝ ╚═╝╚═╝     ╚═╝  ╚═╝
*/

#if SERVER
void function TeslaTrap_AddLimitedPlayerTrap( entity owner, entity trap )
{
	if ( !IsValid( owner ) )
		return

	if ( !(owner in file.activePlayerTraps) )
		file.activePlayerTraps[ owner ] <- []

	array<entity> traps = file.activePlayerTraps[ owner ]
	for ( int i = traps.len() - 1; i >= 0; i-- )
	{
		if ( !IsValid( traps[ i ] ) || traps[ i ].GetScriptName() != TESLA_TRAP_NAME )
			traps.remove( i )
	}

	traps.append( trap )

	while ( traps.len() > TESLA_TRAP_MAX_TRAPS )
	{
		entity oldest = traps[ 0 ]
		traps.remove( 0 )
		if ( IsValid( oldest ) && oldest != trap )
			oldest.Signal( "TeslaTrap_PickedUp" )
	}
}

void function TeslaTrap_RemoveLimitedPlayerTrap( entity owner, entity trap )
{
	if ( !IsValid( owner ) || !(owner in file.activePlayerTraps) )
		return

	file.activePlayerTraps[ owner ].removebyvalue( trap )
}

void function TeslaTrap_Deploy( entity owner, TeslaTrapPlacementInfo placementInfo )
{
	vector origin = placementInfo.origin
	vector angles = placementInfo.angles

	bool ownedTrap = IsValid( owner )
	int team       = ownedTrap ? owner.GetTeam() : TEAM_UNASSIGNED

	entity trap = CreatePropScript_NoDispatchSpawn( TESLA_TRAP_PROXY_MODEL, origin, angles, SOLID_VPHYSICS )
	trap.kv.collisionGroup = TRACE_COLLISION_GROUP_BLOCK_WEAPONS
	SetTeam( trap, team )
	trap.DisableHibernation()
	trap.SetMaxHealth( TESLA_TRAP_HEALTH )
	trap.SetHealth( TESLA_TRAP_HEALTH )
	trap.SetTakeDamageType( DAMAGE_YES )
	trap.SetDamageNotifications( false )
	trap.SetDeathNotifications( false )
	trap.SetScriptName( TESLA_TRAP_NAME )
	trap.SetIgnorePredictedTriggerTypes( TT_JUMP_PAD )
	SetTargetName( trap, TESLA_TRAP_NAME )
	trap.SetBlocksRadiusDamage( false )
	DispatchSpawn( trap )

	trap.SetOrigin( origin )
	trap.SetAngles( angles )

	if ( ownedTrap )
	{
		trap.SetOwner( owner )
		trap.SetBossPlayer( owner )
		trap.RemoveFromAllRealms()
		trap.AddToOtherEntitysRealms( owner )
	}

	trap.Minimap_SetCustomState( eMinimapObject_prop_script.ARC_TRAP )
	trap.Minimap_AlwaysShow( trap.GetTeam(), null )
	trap.Minimap_SetObjectScale( 0.02 )

	if ( IsValid( placementInfo.parentTo ) )
		trap.SetParent( placementInfo.parentTo )

	trap.SetCanBeMeleed( false )
	SetVisibleEntitiesInConeQueriableEnabled( trap, false )

	AddSonarDetectionForPropScript( trap )

	if ( ownedTrap )
		thread TrapDestroyOnRoundEnd( owner, trap )

	EndSignal( trap, "OnDestroy", "TeslaTrap_PickedUp" )

	thread TeslaTrap_WaitForPickup( trap )

	if ( ownedTrap )
		EmitSoundOnEntity( trap, TESLA_TRAP_PLACEMENT_SOUND )

	trap.SetBoundingBox( TESLA_TRAP_BOUND_MINS, TESLA_TRAP_BOUND_MAXS )
	trap.SetTouchTriggers( true )
	trap.EnableAttackableByAI( AI_PRIORITY_NO_THREAT, 0, 0 )

	trap.SetCanBeMeleed( true )
	SetVisibleEntitiesInConeQueriableEnabled( trap, false )

	AddEntityCallback_OnDamaged( trap, TeslaTrap_OnTrapDamaged )
	AddEntityCallback_OnPostDamaged( trap, TeslaTrap_OnTrapPostDamaged )

	trap.Anim_PlayOnly( "prop_fence_idle" )
	trap.Anim_DisableUpdatePosition()
	int proxyHeightIndex = trap.LookupPoseParameterIndex( "Height" )
	trap.SetPoseParameter( proxyHeightIndex, 0 )

	float height = TESLA_TRAP_LINK_HEIGHT * TESLA_TRAP_LINK_FX_COUNT
	int id       = file.nextTrapId

	TeslaTrapData data
	data.id = id
	data.trap = trap
	data.linkedTrapIDs = []
	data.maxBeamCount = int( height / TESLA_TRAP_LINK_HEIGHT )

	file.trapData[ file.nextTrapId ] <- data
	file.activeTrapIds[ trap ] <- file.nextTrapId
	file.nextTrapId++

	if ( ownedTrap && TeslaTrap_PlayerHasFocalTrap( owner ) )
	{
		entity otherTrap = TeslaTrap_GetFocalTrapForPlayer( owner )
		if ( IsValid( otherTrap ) && (otherTrap in file.activeTrapIds) )
		{
			int otherID             = file.activeTrapIds[ otherTrap ]
			TeslaTrapData otherData = file.trapData[ otherID ]
			TeslaTrap_AttemptTrapLink( data, otherData, placementInfo )
		}
	}
	else if ( IsValid( placementInfo.forceLinkTo ) && (placementInfo.forceLinkTo in file.activeTrapIds) )
	{
		entity otherTrap        = placementInfo.forceLinkTo
		int otherID             = file.activeTrapIds[ otherTrap ]
		TeslaTrapData otherData = file.trapData[ otherID ]
		TeslaTrap_AttemptTrapLink( data, otherData, placementInfo )
	}

	if ( ownedTrap )
	{
		TeslaTrap_SetFocalTrapForPlayer( owner, data.trap )
		TeslaTrap_AddLimitedPlayerTrap( owner, trap )
	}

	thread TeslaTrap_CheckForPostIntersection( data )

	OnThreadEnd(
		function() : ( owner, trap, id )
		{
			TeslaTrap_RemoveLimitedPlayerTrap( owner, trap )

			if ( IsValid( trap ) )
			{
				trap.NotSolid()
				if ( IsValid( owner ) && IsAlive( owner ) )
				{
					if ( trap in file.activeTrapIds )
					{
						int curId              = file.activeTrapIds[ trap ]
						TeslaTrapData trapData = file.trapData[ curId ]

						if ( trapData.pickedUp && trapData.linkedTrapIDs.len() == 1 )
						{
							int otherID = trapData.linkedTrapIDs[ 0 ]
							if ( otherID in file.trapData )
							{
								TeslaTrapData otherData = file.trapData[ otherID ]
								if ( IsValid( otherData.trap ) )
									TeslaTrap_SetFocalTrapForPlayer( owner, otherData.trap )
							}
						}
					}
				}

				trap.SetScriptName( "tesla_trap_dead" )
				trap.Dissolve( ENTITY_DISSOLVE_CORE, <0, 0, 0>, 500 )

				int mainHeightIndex = trap.LookupPoseParameterIndex( "Height" )
				trap.Anim_PlayOnly( "prop_fence_idle" )
				trap.Anim_DisableUpdatePosition()
				trap.SetPoseParameterOverTime( mainHeightIndex, 0, 1.0 )

				RemoveSonarDetectionForPropScript( trap )
			}

			TeslaTrap_UnlinkAllFromTraps( owner, id )
			if ( id in file.trapData )
				delete file.trapData[ id ]
			if ( trap in file.activeTrapIds )
				delete file.activeTrapIds[ trap ]
		}
	)

	WaitFrame()

	TeslaTrap_PlayTrapPlaceFX( trap )

	wait TESLA_TRAP_DEPLOY_DELAY

	while ( true )
	{
		trap.WaitSignal( "TeslaTrap_Unlinked" )
	}
}

void function AddTeslaTrapTriggeredCallback( void functionref( entity, var ) callback )
{
	file.teslaTrapTriggerCallbacks.append( callback )
}

entity function AutoPingForTrapDetection( entity playerOwner, entity targetEnt, entity trap, vector position )
{
	if ( playerOwner.IsPlayer() )
		EmitSoundOnEntityOnlyToPlayer( playerOwner, playerOwner, TESLA_TRAP_DAMAGE_SPARK_SOUND )

	entity wp = CreateWaypoint_BasicPos( position, "", TESLA_TRAP_ACTIVATED_ICON )
	wp.SetOwner( trap )
	wp.SetOnlyTransmitToSingleTeam( playerOwner.GetTeam() )

	thread DelayedDestroyWP( wp )
	return wp
}

void function DelayedDestroyWP( entity wp )
{
	wp.EndSignal( "OnDestroy" )

	wait 4.0

	wp.Destroy()
}

void function TeslaTrap_DamagedTarget( entity victim, var damageInfo )
{
	foreach ( callback in file.teslaTrapTriggerCallbacks )
	{
		callback( victim, damageInfo )
	}

	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( IsValid( attacker ) )
	{
		if ( IsFriendlyTeam( attacker.GetTeam(), victim.GetTeam() ) && attacker != victim )
			DamageInfo_ScaleDamage( damageInfo, 0 )
	}

	if ( IsValid( victim ) && victim.IsPlayer() )
	{
		StatusEffect_AddTimed( victim, eStatusEffect.emp, 1.0, TESLA_TRAP_EMP_DURATION, 1.0 )
		StatusEffect_AddTimed( victim, eStatusEffect.move_slow, 0.5, TESLA_TRAP_EMP_DURATION, 1.0 )
		StatusEffect_AddTimed( victim, eStatusEffect.turn_slow, 0.5, TESLA_TRAP_EMP_DURATION, 1.0 )
	}
}

void function TeslaTrap_OnTrapDamaged( entity trapProxy, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( !IsValid( attacker ) )
		return

	int trapTeam       = trapProxy.GetTeam()
	int attackerTeam   = attacker.GetTeam()
	int damageSourceID = DamageInfo_GetDamageSourceIdentifier( damageInfo )

	if ( IsFriendlyTeam( attackerTeam, trapTeam ) )
	{
		DamageInfo_ScaleDamage( damageInfo, 0.0 )
		return
	}

	entity inflictor = DamageInfo_GetInflictor( damageInfo )
	if ( !IsValid( inflictor ) )
		return

	int inflictorTeam = inflictor.GetTeam()
	if ( IsFriendlyTeam( inflictorTeam, trapTeam ) )
	{
		DamageInfo_ScaleDamage( damageInfo, 0.0 )
		return
	}

	if ( damageSourceID == eDamageSourceId.mp_weapon_tesla_trap )
	{
		DamageInfo_ScaleDamage( damageInfo, 0.0 )
		return
	}
}

void function TeslaTrap_OnTrapPostDamaged( entity trapProxy, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( !IsValid( attacker ) )
		return

	entity inflictor = DamageInfo_GetInflictor( damageInfo )
	if ( !IsValid( inflictor ) )
		return

	if ( !IsValid( trapProxy ) )
		return

	float damage = DamageInfo_GetDamage( damageInfo )
	if ( damage <= 0 )
		return

	DamageInfo_ScaleDamage( damageInfo, 0 )

	int maxHealth   = trapProxy.GetMaxHealth()
	int health      = trapProxy.GetHealth()
	float newHealth = max( health - damage, 0.0 )

	if ( newHealth <= 0 )
	{
		DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )

		TrackingVision_CreatePOI( eTrackingVisionNetworkedPOITypes.PLAYER_ABILITY_TESLA_TRAP, trapProxy, trapProxy.GetOrigin(), attacker.GetTeam(), attacker )

		TeslaTrap_PlayTrapDestroyFX( trapProxy )
		EmitSoundAtPosition( TEAM_UNASSIGNED, trapProxy.GetOrigin(), TESLA_TRAP_DESTROY_SOUND, trapProxy )
	}
	else
	{
		float healthFrac = newHealth / maxHealth
		if ( healthFrac <= 0.99 )
			TeslaTrap_PlayTrapDamagedFX( trapProxy )
	}

	if ( attacker.IsPlayer() )
	{
		attacker.NotifyDidDamage( trapProxy, DamageInfo_GetHitBox( damageInfo ), DamageInfo_GetDamagePosition( damageInfo ),
									DamageInfo_GetCustomDamageType( damageInfo ), damage, DamageInfo_GetDamageFlags( damageInfo ),
									DamageInfo_GetHitGroup( damageInfo ), DamageInfo_GetWeapon( damageInfo ), DamageInfo_GetDistFromAttackOrigin( damageInfo ) )
	}

	trapProxy.SetHealth( newHealth )
}

void function TeslaTrap_PlayTrapPlaceFX( entity trapProxy )
{
	int placeFXID       = GetParticleSystemIndex( TESLA_TRAP_PLACE_FX )
	int placeFXAttachID = trapProxy.LookupAttachment( "REF" )
	StartParticleEffectOnEntity_ReturnEntity( trapProxy, placeFXID, FX_PATTACH_POINT_FOLLOW, placeFXAttachID )
}

void function TeslaTrap_PlayTrapDestroyFX( entity trapProxy )
{
	if ( trapProxy.GetModelName() != TESLA_TRAP_PROXY_MODEL )
		return

	int poseIndex        = trapProxy.LookupPoseParameterIndex( "height" )
	float heightPose     = trapProxy.GetPoseParameter( poseIndex )
	int damageFXID       = heightPose > 0 ? GetParticleSystemIndex( TESLA_TRAP_DESTROY_FX ) : GetParticleSystemIndex( TESLA_TRAP_DESTROY_CLOSED_FX )
	int damageFXAttachID = trapProxy.LookupAttachment( "REF" )
	entity fx            = StartParticleEffectInWorld_ReturnEntity( damageFXID, trapProxy.GetAttachmentOrigin( damageFXAttachID ), trapProxy.GetUpVector() )
	fx.RemoveFromAllRealms()
	fx.AddToOtherEntitysRealms( trapProxy )
}

void function TeslaTrap_PlayTrapDamagedFX( entity trapProxy )
{
	int damageFXID = GetParticleSystemIndex( TESLA_TRAP_DAMAGE_SPARK_FX )

	if ( trapProxy.IsMarkedForDeletion() )
		return

	entity fx = StartParticleEffectOnEntityWithPos_ReturnEntity( trapProxy, damageFXID, FX_PATTACH_ABSORIGIN_FOLLOW, -1, trapProxy.GetUpVector() * 4, VectorToAngles( trapProxy.GetUpVector() ) )
	fx.RemoveFromAllRealms()
	fx.AddToOtherEntitysRealms( trapProxy )

	EmitSoundOnEntity( trapProxy, TESLA_TRAP_DAMAGE_SPARK_SOUND )
}

void function TeslaTrap_LinkTraps( int mainTrapID, int linkTrapID )
{
	Assert( mainTrapID != linkTrapID, "Tesla Trap is trying to link to itself." )

	TeslaTrapData mainData  = file.trapData[ mainTrapID ]
	TeslaTrapData otherData = file.trapData[ linkTrapID ]

	entity owner = mainData.trap.GetOwner()
	if ( IsValid( owner ) && IsAlive( owner ) )
	{
		if ( owner in file.hasPlacedLinkedTrap )
		{
			file.hasPlacedLinkedTrap[ owner ] = true
			float lastVO = (owner in file.lastTacticalVOTime) ? file.lastTacticalVOTime[ owner ] : -100.0
			if ( lastVO + TESLA_TRAP_LINK_VO_DBOUNCE <= Time() )
			{
				file.lastTacticalVOTime[ owner ] <- Time()
				PlayBattleChatterLineToSpeakerAndTeam( owner, "bc_tactical" )
			}
		}
	}

	TeslaTrap_CreateTrapLinkData( mainData, otherData )
	mainData.linkedTrapIDs.append( linkTrapID )
	mainData.trap.LinkToEnt( otherData.trap )

	otherData.linkedTrapIDs.append( mainTrapID )
	otherData.trap.LinkToEnt( mainData.trap )

	mainData.trap.Signal( "TeslaTrap_Linked" )
	otherData.trap.Signal( "TeslaTrap_Linked" )
}

void function TeslaTrap_UnlinkTraps( int mainTrapID, int unlinkTrapID )
{
	Assert( mainTrapID != unlinkTrapID, "Tesla Trap is trying to unlink from itself." )

	if ( !(mainTrapID in file.trapData) || !(unlinkTrapID in file.trapData) )
		return

	TeslaTrapData mainData  = file.trapData[ mainTrapID ]
	TeslaTrapData otherData = file.trapData[ unlinkTrapID ]

	TeslaTrap_DestroyTrapLinkBeamFX( mainData, otherData )

	int otherIndex = mainData.linkedTrapIDs.find( unlinkTrapID )
	if ( otherIndex >= 0 )
		mainData.linkedTrapIDs.fastremove( otherIndex )
	if ( IsValid( mainData.trap ) && IsValid( otherData.trap ) )
		mainData.trap.UnlinkFromEnt( otherData.trap )

	int mainIndex = otherData.linkedTrapIDs.find( mainTrapID )
	if ( mainIndex >= 0 )
		otherData.linkedTrapIDs.fastremove( mainIndex )
	if ( IsValid( otherData.trap ) && IsValid( mainData.trap ) )
		otherData.trap.UnlinkFromEnt( mainData.trap )

	if ( mainData.linkedTrapIDs.len() == 0 && IsValid( mainData.trap ) )
	{
		mainData.trap.Anim_PlayOnly( "prop_fence_idle" )
		mainData.trap.Anim_DisableUpdatePosition()
		int trapHeightIndex = mainData.trap.LookupPoseParameterIndex( "Height" )
		mainData.trap.SetPoseParameterOverTime( trapHeightIndex, 0, 1.0 )
		mainData.trap.Signal( "TeslaTrap_Unlinked" )
		EmitSoundAtPosition( TEAM_UNASSIGNED, mainData.trap.GetOrigin(), TESLA_TRAP_POST_COLLAPSE_SOUND, mainData.trap )
	}

	if ( otherData.linkedTrapIDs.len() == 0 && IsValid( otherData.trap ) )
	{
		otherData.trap.Anim_PlayOnly( "prop_fence_idle" )
		otherData.trap.Anim_DisableUpdatePosition()
		int trapHeightIndex = otherData.trap.LookupPoseParameterIndex( "Height" )
		otherData.trap.SetPoseParameterOverTime( trapHeightIndex, 0, 1.0 )
		otherData.trap.Signal( "TeslaTrap_Unlinked" )
		EmitSoundAtPosition( TEAM_UNASSIGNED, otherData.trap.GetOrigin(), TESLA_TRAP_POST_COLLAPSE_SOUND, otherData.trap )
	}
}

bool function TeslaTrap_AttemptTrapLink( TeslaTrapData trapData, TeslaTrapData otherData, TeslaTrapPlacementInfo placementInfo )
{
	if ( TeslaTrap_CanLink( trapData.trap, trapData.trap.GetOrigin(), trapData.trap.GetUpVector(), otherData.trap, placementInfo ) )
	{
		if ( IsValid( placementInfo.snapTo ) )
		{
			TeslaTrap_PlayTrapPlaceFX( otherData.trap )
			if ( IsValid( placementInfo.connectionOwner ) )
				EmitSoundOnEntityOnlyToPlayer( placementInfo.connectionOwner, placementInfo.connectionOwner, TESLA_TRAP_PLACEMENT_SOUND )
		}

		int linkID = otherData.id
		TeslaTrap_LinkTraps( trapData.id, linkID )

		if ( IsValid( placementInfo.connectionOwner ) )
		{
			switch ( otherData.linkFXData.len() )
			{
				case 1:
					TeslaTrap_SetFocalTrapForPlayer( placementInfo.connectionOwner, otherData.trap )
					break

				case TESLA_TRAP_LINK_COUNT_MAX:
					TeslaTrap_ClearFocalTrapForPlayer( placementInfo.connectionOwner )
					break
			}
		}

		return true
	}

	return false
}

void function TeslaTrap_UnlinkAllFromTraps( entity owner, int trapID )
{
	if ( !(trapID in file.trapData) )
		return

	TeslaTrapData trapData = file.trapData[ trapID ]
	array<int> unlinkIDs   = clone trapData.linkedTrapIDs

	foreach ( int unlinkID in unlinkIDs )
	{
		TeslaTrap_UnlinkTraps( trapID, unlinkID )
	}
}

void function TeslaTrap_CreateTrapLinkData( TeslaTrapData mainTrapData, TeslaTrapData otherTrapData )
{
	int beamCount      = TeslaTrap_GetLinkLOSBeamCount( mainTrapData.trap.GetOrigin(), mainTrapData.trap.GetUpVector(), otherTrapData.trap.GetOrigin(), otherTrapData.trap.GetUpVector() )
	int trapBeamCount  = minint( mainTrapData.maxBeamCount, otherTrapData.maxBeamCount )
	int finalBeamCount = minint( beamCount, trapBeamCount )

	array<entity> damageFXs
	array<entity> controlPoints
	for ( int i = 1; i <= finalBeamCount; i++ )
	{
		float heightOffset  = TESLA_TRAP_LINK_HEIGHT * i
		vector otherUp      = otherTrapData.trap.GetUpVector()
		entity controlPoint = CreateEntity( "info_placement_helper" )
		SetTargetName( controlPoint, UniqueString( "tesla_beam_cpEnd" ) )
		int attachID  = otherTrapData.trap.LookupAttachment( "BASE_POINT" )
		vector origin = otherTrapData.trap.GetAttachmentOrigin( attachID )
		controlPoint.SetOrigin( origin + (otherUp * heightOffset) )
		controlPoint.SetParent( otherTrapData.trap, "", true, 0.0 )
		DispatchSpawn( controlPoint )

		entity damageFX = TeslaTrap_CreateServerDamageBeamWithControlPoint( mainTrapData.trap, TESLA_TRAP_ZAP_FX, controlPoint, heightOffset )

		if ( IsValid( mainTrapData.trap ) )
		{
			damageFX.RemoveFromAllRealms()
			damageFX.AddToOtherEntitysRealms( mainTrapData.trap )
		}

		controlPoints.append( controlPoint )
		damageFXs.append( damageFX )
	}

	mainTrapData.trap.Anim_PlayOnly( "prop_fence_idle" )
	mainTrapData.trap.Anim_DisableUpdatePosition()
	otherTrapData.trap.Anim_PlayOnly( "prop_fence_idle" )
	otherTrapData.trap.Anim_DisableUpdatePosition()

	int mainHeightIndex  = mainTrapData.trap.LookupPoseParameterIndex( "Height" )
	int otherHeightIndex = otherTrapData.trap.LookupPoseParameterIndex( "Height" )

	if ( mainTrapData.trap.GetPoseParameter( mainHeightIndex ) < finalBeamCount / TESLA_TRAP_POSE_PARAMETER_HEIGHT_MAX )
	{
		mainTrapData.trap.SetPoseParameterOverTime( mainHeightIndex, finalBeamCount / TESLA_TRAP_POSE_PARAMETER_HEIGHT_MAX, 1.0 )
		EmitSoundOnEntity( mainTrapData.trap, TESLA_TRAP_POLE_RISE_SOUND )
		thread TeslaTrap_PlayPollRiseFXDefered( mainTrapData.trap )
	}

	if ( otherTrapData.trap.GetPoseParameter( otherHeightIndex ) < finalBeamCount / TESLA_TRAP_POSE_PARAMETER_HEIGHT_MAX )
	{
		otherTrapData.trap.SetPoseParameterOverTime( otherHeightIndex, finalBeamCount / TESLA_TRAP_POSE_PARAMETER_HEIGHT_MAX, 1.0 )
		EmitSoundOnEntity( otherTrapData.trap, TESLA_TRAP_POLE_RISE_SOUND )
		thread TeslaTrap_PlayPollRiseFXDefered( otherTrapData.trap )
	}

	TeslaTrap_CreateLinkTriggerCylinder( mainTrapData, otherTrapData, finalBeamCount, damageFXs, controlPoints )
}

void function TeslaTrap_PlayPollRiseFXDefered( entity trapProxy )
{
	Assert( IsNewThread(), "Must be threaded off." )
	trapProxy.EndSignal( "OnDestroy" )

	WaitFrame()

	int startAttachID = trapProxy.LookupAttachment( "BASE_POINT" )
	int startFxId     = GetParticleSystemIndex( TESLA_TRAP_START_FX )
	StartParticleEffectOnEntity( trapProxy, startFxId, FX_PATTACH_POINT_FOLLOW, startAttachID )
}

entity function TeslaTrap_CreateServerDamageBeamWithControlPoint( entity trapProxy, asset effect, entity controlPoint, float heightOffset )
{
	int attachID      = trapProxy.LookupAttachment( "BASE_POINT" )
	entity beamSystem = StartParticleEffectOnEntityWithPos_ReturnEntity( trapProxy, GetParticleSystemIndex( effect ), FX_PATTACH_POINT_FOLLOW_NOROTATE, attachID, <0, 0, heightOffset>, <0, 0, 0> )

	beamSystem.kv.VisibilityFlags = ENTITY_VISIBLE_TO_NOBODY
	beamSystem.kv.cpoint1 = controlPoint.GetTargetName()
	beamSystem.SetValueForEffectNameKey( effect )

	return beamSystem
}

vector function TeslaTrap_GetFenceMidpoint( TeslaTrapData mainTrapData, TeslaTrapData otherTrapData )
{
	TeslaTrapLinkFXData linkFXData = mainTrapData.linkFXData[ otherTrapData.id ]
	int beamCount                  = linkFXData.numFXLinks
	float halfCount                = float( beamCount / 2 ) + 1

	vector mainOffset  = (mainTrapData.trap.GetUpVector() * (halfCount * TESLA_TRAP_LINK_HEIGHT))
	vector otherOffset = (otherTrapData.trap.GetUpVector() * (halfCount * TESLA_TRAP_LINK_HEIGHT))
	vector midpoint    = ((mainTrapData.trap.GetOrigin() + mainOffset) + (otherTrapData.trap.GetOrigin() + otherOffset)) / 2

	return midpoint
}

void function TeslaTrap_HideTrapLinkBeamFX( TeslaTrapData mainTrapData, TeslaTrapData otherTrapData, bool wasObstructed )
{
	if ( wasObstructed )
		return

	if ( !(otherTrapData.id in mainTrapData.linkFXData) )
		return

	vector origin = TeslaTrap_GetFenceMidpoint( mainTrapData, otherTrapData )
	EmitSoundAtPosition( TEAM_UNASSIGNED, origin, TESLA_TRAP_LINK_OBSTRUCT_SOUND, mainTrapData.trap )
}

void function TeslaTrap_DestroyTrapLinkBeamFX( TeslaTrapData mainTrapData, TeslaTrapData otherTrapData )
{
	if ( !(otherTrapData.id in mainTrapData.linkFXData) )
		return

	if ( IsValid( mainTrapData.trap ) && IsValid( otherTrapData.trap ) )
	{
		vector origin = TeslaTrap_GetFenceMidpoint( mainTrapData, otherTrapData )
		EmitSoundAtPosition( TEAM_UNASSIGNED, origin, TESLA_TRAP_LINK_OBSTRUCT_SOUND, mainTrapData.trap )
	}

	TeslaTrapLinkFXData linkFXData = mainTrapData.linkFXData[ otherTrapData.id ]

	foreach ( entity fx in linkFXData.damageFXs )
	{
		if ( IsValid( fx ) )
			fx.Destroy()
	}

	if ( IsValid( linkFXData.linkTrigger ) )
	{
		if ( linkFXData.linkTrigger in file.linkTriggerData )
			delete file.linkTriggerData[ linkFXData.linkTrigger ]
		linkFXData.linkTrigger.Destroy()
	}

	foreach ( entity controlPoint in linkFXData.controlPoints )
	{
		if ( IsValid( controlPoint ) )
			controlPoint.Destroy()
	}

	delete mainTrapData.linkFXData[ otherTrapData.id ]
	if ( mainTrapData.id in otherTrapData.linkFXData )
		delete otherTrapData.linkFXData[ mainTrapData.id ]
}

entity function TeslaTrap_CreateLinkTriggerCylinder( TeslaTrapData mainTrapData, TeslaTrapData otherTrapData, int fxCount, array<entity> damageFXs, array<entity> controlPoints )
{
	vector mainOrigin  = mainTrapData.trap.GetOrigin() + (mainTrapData.trap.GetUpVector() * ((TESLA_TRAP_LINK_HEIGHT * TESLA_TRAP_LINK_FX_COUNT) * 0.5))
	vector otherOrigin = otherTrapData.trap.GetOrigin() + (otherTrapData.trap.GetUpVector() * ((TESLA_TRAP_LINK_HEIGHT * TESLA_TRAP_LINK_FX_COUNT) * 0.5))

	vector offset     = (otherOrigin - mainOrigin)
	vector halfOffset = offset / 2

	vector offsetDir  = Normalize( offset )
	vector trigOrigin = mainOrigin + halfOffset
	float trigLength  = Length( offset ) / 2
	trigLength += 32

	int attachID      = mainTrapData.trap.LookupAttachment( "BASE_POINT" )
	vector basePos    = mainTrapData.trap.GetAttachmentOrigin( attachID )
	vector toBasePos  = basePos - mainTrapData.trap.GetOrigin()
	float proxyOffset = DotProduct( mainTrapData.trap.GetUpVector(), toBasePos )

	entity trigger = CreateEntity( "trigger_cylinder_heavy" )
	SetTeam( trigger, mainTrapData.trap.GetTeam() )
	trigger.SetOrigin( trigOrigin )
	trigger.SetForwardVectorWithUp( CrossProduct( offsetDir, < 0, 0, 1 > ), offsetDir )
	trigger.SetRadius( TESLA_TRAP_LINK_TRIGGER_RADIUS )
	trigger.SetAboveHeight( trigLength )
	trigger.SetBelowHeight( trigLength )
	trigger.SetTriggerType( TT_TESLA_TRAP )
	trigger.SetTeslaLink( mainTrapData.trap, otherTrapData.trap, mainTrapData.trap.GetUpVector(), proxyOffset + TESLA_TRAP_LINK_HEIGHT )
	trigger.SetVertOverride( proxyOffset + (fxCount * TESLA_TRAP_LINK_HEIGHT) )
	trigger.kv.triggerFilterNpc = "all"
	trigger.kv.triggerFilterPlayer = "all"
	trigger.kv.triggerFilterNonCharacter = 0

	if ( IsValid( mainTrapData.trap ) )
	{
		trigger.RemoveFromAllRealms()
		trigger.AddToOtherEntitysRealms( mainTrapData.trap )
	}

	DispatchSpawn( trigger )

	TeslaTrapLinkTriggerData triggerData
	triggerData.mainTrapID = mainTrapData.id
	triggerData.otherTrapID = otherTrapData.id
	file.linkTriggerData[ trigger ] <- triggerData

	TeslaTrapLinkFXData linkFXData
	linkFXData.numFXLinks = fxCount
	linkFXData.damageFXs = damageFXs
	linkFXData.linkTrigger = trigger
	linkFXData.controlPoints = controlPoints

	mainTrapData.linkFXData[ otherTrapData.id ] <- linkFXData
	otherTrapData.linkFXData[ mainTrapData.id ]    <- linkFXData

	trigger.SetOrigin( trigOrigin )
	trigger.SetForwardVectorWithUp( CrossProduct( offsetDir, < 0, 0, 1 > ), offsetDir )
	trigger.SetParent( mainTrapData.trap )

	entity owner = mainTrapData.trap.GetOwner()
	if ( IsValid( owner ) && !(owner in file.trapTimes) )
	{
		TeslaTrapTimes initTimes
		initTimes.nextDamageTime = 0.0
		initTimes.nextPingTime = 0.0
		initTimes.nextVOTime = 0.0
		file.trapTimes[ owner ] <- initTimes
	}

	trigger.SetObstructedEndTime( Time() + TESLA_TRAP_DEPLOY_DELAY )

	thread TeslaTrap_CheckForRealTimeGeoObstructions( mainTrapData, otherTrapData, trigger )

	return trigger
}

void function TeslaTrap_CheckForRealTimeGeoObstructions( TeslaTrapData mainTrapData, TeslaTrapData otherTrapData, entity trigger )
{
	Assert( IsNewThread(), "Must be threaded off." )
	mainTrapData.trap.EndSignal( "OnDestroy" )
	otherTrapData.trap.EndSignal( "OnDestroy" )
	trigger.EndSignal( "OnDestroy" )

	float waittime = TESLA_TRAP_REACTIVATE_DELAY - 0.1

	while ( true )
	{
		if ( !(otherTrapData.id in mainTrapData.linkFXData) )
			return

		array<entity> ignoreEnts = GetPlayerArray_Alive()
		int count                = mainTrapData.linkFXData[ otherTrapData.id ].numFXLinks

		vector mins = TESLA_TRAP_BOUND_MINS
		vector maxs = TESLA_TRAP_BOUND_MAXS
		maxs.z = count * TESLA_TRAP_LINK_HEIGHT

		TraceResults hullResults = TraceHull( mainTrapData.trap.GetOrigin() + (mainTrapData.trap.GetUpVector() * TESLA_TRAP_LINK_HEIGHT * 0.5), otherTrapData.trap.GetOrigin() + (otherTrapData.trap.GetUpVector() * TESLA_TRAP_LINK_HEIGHT * 0.5), mins, maxs, ignoreEnts, TRACE_MASK_SOLID | CONTENTS_PLAYERCLIP, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
		if ( hullResults.fraction < 1.0 && IsValid( hullResults.hitEnt ) )
		{
			var hitClass = hullResults.hitEnt.GetNetworkedClassName()
			if ( hitClass == "func_brush" || hitClass == "script_mover" || hitClass == "func_brush_lightweight" || hullResults.hitEnt.GetScriptName() == "survival_door_plain" )
			{
				if ( file.parentToRoot.contains( hullResults.hitEnt.GetScriptName() ) )
				{
					float delay = TESLA_TRAP_REACTIVATE_DELAY
					thread TeslaTrap_SetLinkedTrapsObstructedForDuration( mainTrapData, otherTrapData, delay )
					wait( delay - 0.2 )
					continue
				}
				else if ( hullResults.hitEnt.GetScriptName() == "survival_door_plain" )
				{
					float doorObstructionTime = 0.5
					thread TeslaTrap_SetLinkedTrapsObstructedForDuration( mainTrapData, otherTrapData, doorObstructionTime )
					wait( doorObstructionTime )
					continue
				}
			}
		}

		for ( int i = 1; i <= count; i++ )
		{
			vector startOffset
			vector endOffset
			if ( (i % 2) == 0 )
			{
				startOffset = mainTrapData.trap.GetOrigin() + (mainTrapData.trap.GetUpVector() * (TESLA_TRAP_LINK_HEIGHT * i))
				endOffset   = otherTrapData.trap.GetOrigin() + (otherTrapData.trap.GetUpVector() * (TESLA_TRAP_LINK_HEIGHT * i))
			}
			else
			{
				startOffset = otherTrapData.trap.GetOrigin() + (otherTrapData.trap.GetUpVector() * (TESLA_TRAP_LINK_HEIGHT * i))
				endOffset   = mainTrapData.trap.GetOrigin() + (mainTrapData.trap.GetUpVector() * (TESLA_TRAP_LINK_HEIGHT * i))
			}

			TraceResults results = TraceLineHighDetail( startOffset, endOffset, ignoreEnts, TESLA_TRAP_TRACE_MASK, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )

			if ( results.fraction < 1.0 && IsValid( results.hitEnt ) )
			{
				entity hitEnt       = results.hitEnt
				float disruptionTime = 0.0

				if ( hitEnt.IsWorld() )
					disruptionTime = 1.1
				else if ( hitEnt.GetClassName() == "func_brush" )
					disruptionTime = 1.1
				else if ( (hitEnt.GetClassName() == "prop_door") && (trigger.GetObstructedEndTime() < Time()) )
					hitEnt.TakeDamage( hitEnt.GetMaxHealth(), mainTrapData.trap.GetOwner(), mainTrapData.trap, { origin = hitEnt.GetOrigin(), scriptType = DF_EXPLOSION } )
				else if ( hitEnt.GetClassName() == "phys_bone_follower" )
					disruptionTime = 1.1
				else if ( TeslaTrap_EntIsRealTimeObstruction( hitEnt ) )
					disruptionTime = 1.1

				if ( disruptionTime > 0.0001 )
					thread TeslaTrap_SetLinkedTrapsObstructedForDuration( mainTrapData, otherTrapData, disruptionTime )
			}
		}

		wait waittime
	}
}

void function TeslaTrap_CheckForPostIntersection( TeslaTrapData trapData )
{
	Assert( IsNewThread(), "Must be threaded off." )
	trapData.trap.EndSignal( "OnDestroy" )

	while ( true )
	{
		array<entity> ignoreEnts = GetPlayerArray_Alive()
		ignoreEnts.append( trapData.trap )
		int count = trapData.maxBeamCount

		int poseIndex    = trapData.trap.LookupPoseParameterIndex( "height" )
		float heightPose = trapData.trap.GetPoseParameter( poseIndex )

		if ( heightPose > 0 )
		{
			int attachID      = trapData.trap.LookupAttachment( "BASE_POINT" )
			vector basePos    = trapData.trap.GetAttachmentOrigin( attachID )
			vector startPos   = basePos
			vector endPos     = trapData.trap.GetOrigin() + (trapData.trap.GetUpVector() * (count * TESLA_TRAP_LINK_HEIGHT))
			TraceResults results = TraceLineHighDetail( startPos, endPos, ignoreEnts, TESLA_TRAP_TRACE_MASK, TRACE_COLLISION_GROUP_NONE )

			if ( results.fraction < 1.0 && IsValid( results.hitEnt ) )
			{
				string hitEntClassname = results.hitEnt.GetClassName()
				if ( hitEntClassname == "phys_bone_follower" || hitEntClassname == "func_brush" || hitEntClassname == "script_mover" || hitEntClassname == "func_brush_lightweight" )
				{
					TeslaTrap_PlayTrapDestroyFX( trapData.trap )
					trapData.trap.Destroy()
					return
				}
			}
		}

		wait 0.25
	}
}

bool function TeslaTrap_EntIsRealTimeObstruction( entity ent )
{
	array<entity> realTimeObstructors = GetScriptManagedEntArray( file.realTimeObstructorArrayIndex )
	return realTimeObstructors.contains( ent )
}

void function TeslaTrap_SetLinkedTrapsObstructedForDuration( TeslaTrapData mainTrapData, TeslaTrapData otherTrapData, float duration )
{
	Assert( IsNewThread(), "Must be threaded off." )
	if ( !(otherTrapData.id in mainTrapData.linkFXData) )
		return

	TeslaTrapLinkFXData linkFXData = mainTrapData.linkFXData[ otherTrapData.id ]
	if ( !IsValid( linkFXData.linkTrigger ) )
		return

	linkFXData.linkTrigger.Signal( "TeslaTrap_LinkObstructed" )
	linkFXData.linkTrigger.EndSignal( "TeslaTrap_LinkObstructed" )
	linkFXData.linkTrigger.EndSignal( "OnDestroy" )
	mainTrapData.trap.EndSignal( "OnDestroy" )
	otherTrapData.trap.EndSignal( "OnDestroy" )

	bool wasObstructed = linkFXData.linkTrigger.GetObstructedEndTime() > Time()
	linkFXData.linkTrigger.SetObstructedEndTime( Time() + duration )

	TeslaTrap_HideTrapLinkBeamFX( mainTrapData, otherTrapData, wasObstructed )
	wait duration
}
#endif // SERVER

entity function TeslaTrap_CalculateFocalTrap( entity player, entity trap )
{
	TeslaTrapPlayerPlacementData placementData
	placementData.maxLinks = TESLA_TRAP_LINK_COUNT_MAX
	placementData.viewOrigin = player.EyePosition()
	placementData.viewForward = player.GetViewForward()
	placementData.playerOrigin = player.GetOrigin()
	placementData.playerForward = FlattenVector( player.GetViewForward() )

	if ( placementData.maxLinks == 0 )
	{
		entity focalTrap
		return focalTrap
	}

	array<entity> filteredTraps

	int distanceExcluded = 0
	int viewExcluded = 0
	int linkExcluded = 0

	foreach ( entity otherTrap in TeslaTrap_GetAllLinkable() )
	{
		float distSqr = DistanceSqr( player.GetOrigin(), otherTrap.GetOrigin() )
		if ( distSqr > ( ( TESLA_TRAP_LINK_DIST + TESLA_TRAP_LINK_SNAP_DIST ) * ( TESLA_TRAP_LINK_DIST + TESLA_TRAP_LINK_SNAP_DIST ) ) )
		{
			distanceExcluded++
			continue
		}

		float viewRating = TeslaTrap_GetTrapViewRating( placementData, otherTrap )
		if ( viewRating < TESLA_TRAP_LINK_MIN_VIEW_RATING && distSqr > (TESLA_TRAP_LINK_SNAP_DIST * TESLA_TRAP_LINK_SNAP_DIST ) )
		{
			viewExcluded++
			continue
		}

		TeslaTrapSortingData sortingData = file.trapSortingData[ otherTrap ]
		sortingData.sortingRating = viewRating
		sortingData.distSqr = Distance2DSqr( placementData.playerOrigin, otherTrap.GetOrigin() )

		filteredTraps.append( otherTrap )
	}

	if ( !filteredTraps.len() )
	{
		entity focalTrap
		return focalTrap
	}

	filteredTraps.sort( TeslaTrap_LinkTrapSort )

	TeslaTrapPlacementInfo placementInfo = TeslaTrap_GetPlacementInfo( player, trap, true, 0 ) //

	entity focalTrap
	foreach ( entity otherTrap in filteredTraps )
	{
		if ( TeslaTrap_CanLink( trap, placementInfo.origin, AnglesToUp( placementInfo.angles ), otherTrap, placementInfo ) )
		{
			focalTrap = otherTrap
			break
		}
		else
		{
			linkExcluded++
		}
	}

	return focalTrap
}

#if CLIENT
void function TeslaTrap_TrackFocalTrapForPlayer( entity player )
{
	Assert ( IsNewThread(), "Must be threaded off." )

	if ( !IsValid( player ) )
		return

	if ( player != GetLocalViewPlayer() )
		return

	player.Signal( "TeslaTrap_StopFocalTrapUpdate" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "TeslaTrap_StopFocalTrapUpdate" )

	asset model  = TESLA_TRAP_PROXY_MODEL
	entity proxy = TeslaTrap_CreateTrapPlacementProxy( model )

	while ( true )
	{
		TeslaTrap_UpdateFocalNodeForPlayer( player, proxy )
		WaitFrame()
	}
}
#endif //

void function TeslaTrap_UpdateFocalNodeForPlayer( entity player, entity proxy )
{
	entity focalTrap = TeslaTrap_CalculateFocalTrap( player, proxy )

	if ( IsValid( focalTrap ) )
	{
		if ( TeslaTrap_GetAll().contains( focalTrap ) )
		{
			TeslaTrap_SetFocalTrapForPlayer( player, focalTrap )
		}
	}
	else
	{
		TeslaTrap_ClearFocalTrapForPlayer( player )
	}
}
#if CLIENT
void function TeslaTrap_OnPlayerTeamChanged( entity player, int oldTeam, int newTeam )
{
	foreach( array<int>fxIDs in file.linkFXs_client )
	{
		foreach( int fxID in fxIDs )
		{
			EffectWake( fxID )
		}
	}
}
#endif //

void function TeslaTrap_SetFocalTrapForPlayer( entity player, entity focalTrap )
{
	if ( player in file.focalTrap )
		file.focalTrap[ player ] = focalTrap
	else
		file.focalTrap[ player ] <- focalTrap

	#if SERVER
		player.SetPlayerNetEnt( "focalTrap", focalTrap )
	#endif // SERVER
}

void function TeslaTrap_ClearFocalTrapForPlayer( entity player )
{
	if ( player in file.focalTrap )
		delete file.focalTrap[ player ]

	#if SERVER
		player.SetPlayerNetEnt( "focalTrap", null )
	#endif // SERVER
}

bool function TeslaTrap_PlayerHasFocalTrap( entity player )
{
	if ( player in file.focalTrap )
	{
		entity focalTrap = file.focalTrap[ player ]
		if ( IsValid( focalTrap ) )
		{
			//
			if ( focalTrap.GetScriptName() == "tesla_trap" )
				return true
		}
	}

	return false
}

entity function TeslaTrap_GetFocalTrapForPlayer( entity player )
{
	entity focalTrap = null
	if ( player in file.focalTrap )
	{
		focalTrap = file.focalTrap[ player ]
	}

	return focalTrap
}

#if CLIENT
void function OnFocusTrapChanged( entity player, entity oldEnt, entity newEnt, bool actuallyChanged )
{
	entity localViewPlayer = GetLocalViewPlayer()
	if ( !IsValid( localViewPlayer ) )
		return

	if ( !IsValid( newEnt ) )
	{
		TeslaTrap_ClearFocalTrapForPlayer( localViewPlayer )
		return
	}

	TeslaTrap_SetFocalTrapForPlayer( localViewPlayer, newEnt )
}
#endif //


#if SERVER
bool function TeslaTrap_ShouldPingTarget( entity playerOwner, entity playerTarget )
{
	if ( !IsAlive( playerOwner ) )
		return false

	if ( IsFriendlyTeam( playerOwner.GetTeam(), playerTarget.GetTeam() ) )
		return false

	return true
}

void function TeslaTrap_WaitForPickup( entity trap )
{
	Assert( IsNewThread(), "Must be threaded off." )

	EndSignal( trap, "OnDestroy", "TeslaTrap_PickedUp" )

	trap.SetUsable()
	trap.AddUsableValue( USABLE_CUSTOM_HINTS | USABLE_BY_OWNER | USABLE_BY_PILOTS )
	trap.SetUsablePriority( USABLE_PRIORITY_LOW )
	trap.SetUsePrompts( "#WPN_TESLA_TRAP_PICKUP", "#WPN_TESLA_TRAP_PICKUP_PC" )
	SetCallback_CanUseEntityCallback( trap, TeslaTrap_CanUse )

	OnThreadEnd(
		function() : ( trap )
		{
			if ( IsValid( trap ) )
				trap.UnsetUsable()
		}
	)

	while ( true )
	{
		entity player = expect entity( trap.WaitSignal( "OnPlayerUse" ).player )

		if ( !(trap in file.activeTrapIds) )
			continue

		if ( !IsValid( player ) || player.IsTitan() )
			continue

		entity owner = trap.GetOwner()
		if ( player == owner )
		{
			TeslaTrap_TryPickup( owner, trap )
		}
	}
}

void function TeslaTrap_TryPickup( entity owner, entity trap )
{
	if ( TeslaTrap_PickUp( owner ) )
	{
		int id                 = file.activeTrapIds[ trap ]
		TeslaTrapData trapData = file.trapData[ id ]
		trapData.pickedUp = true
		EmitSoundAtPosition( TEAM_UNASSIGNED, trap.GetOrigin(), TESLA_TRAP_DISSOLVE_SOUND, trap )
		trap.Signal( "TeslaTrap_PickedUp" )
	}
}

bool function TeslaTrap_PickUp( entity player )
{
	entity weapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
	if ( !IsValid( weapon ) )
		return false

	string className = weapon.GetWeaponClassName()
	if ( className != TESLA_TRAP_WEAPON_NAME )
		return false

	int maxAmmo = weapon.GetWeaponPrimaryClipCountMax()
	int newAmmo = minint( weapon.GetWeaponPrimaryClipCount() + weapon.GetAmmoPerShot(), maxAmmo )
	weapon.SetWeaponPrimaryClipCount( newAmmo )
	weapon.StartCustomActivity( "ACT_VM_PICKUP", 1 )

	return true
}

void function TeslaTrap_ReleasePickup( entity player )
{
	if ( player in file.playerPickupLocked )
		delete file.playerPickupLocked[ player ]
}

void function TeslaTrap_AttemptRemotePickup( entity player )
{
	if ( !TeslaTrap_PlayerHasFocalTrap( player ) )
		return

	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( weapon ) )
		return

	if ( weapon.GetWeaponClassName() != TESLA_TRAP_WEAPON_NAME )
		return

	entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( player )
	if ( !IsValid( focalTrap ) )
		return

	if ( !(focalTrap in file.activeTrapIds) )
		return

	entity owner = focalTrap.GetOwner()
	if ( player == owner )
	{
		if ( player in file.playerPickupLocked )
			return

		entity proxy                         = TeslaTrap_CreateTrapPlacementProxy( TESLA_TRAP_PROXY_MODEL )
		TeslaTrapPlacementInfo placementInfo = TeslaTrap_GetPlacementInfo( player, proxy )

		float distSqr = DistanceSqr( placementInfo.origin, focalTrap.GetOrigin() )
		if ( distSqr > (TESLA_TRAP_PLACEMENT_RANGE_MAX * TESLA_TRAP_PLACEMENT_RANGE_MAX) )
			return

		if ( TeslaTrap_PickUp( player ) )
		{
			int id                 = file.activeTrapIds[ focalTrap ]
			TeslaTrapData trapData = file.trapData[ id ]
			trapData.pickedUp = true
			EmitSoundAtPosition( TEAM_UNASSIGNED, focalTrap.GetOrigin(), TESLA_TRAP_DISSOLVE_SOUND, focalTrap )
			focalTrap.Signal( "TeslaTrap_PickedUp" )

			file.playerPickupLocked[ player ] <- true
		}
	}
}

void function TeslaTrap_OnPropScriptSpawned( entity ent )
{
	switch ( ent.GetScriptName() )
	{
		case "tesla_trap":
			TeslaTrapSortingData sortingData
			file.trapSortingData[ ent ] <- sortingData

			AddEntityCallback_OnKilled( ent, TeslaTrap_OnKilled )
			AddToScriptManagedEntArray( file.scriptManagedTrapArrayID, ent )
			break
	}
}

void function TeslaTrap_OnKilled( entity ent, var damageInfo )
{
	if ( ent in file.trapSortingData )
		delete file.trapSortingData[ ent ]
}

void function TeslaTrap_OnWinnerDetermined()
{
	foreach ( entity trap, int i in clone file.activeTrapIds )
	{
		if ( !IsValid( trap ) )
			continue
		Signal( trap, "TeslaTrap_PickedUp" )
	}
}
#endif // SERVER

int function TeslaTrap_LinkTrapSort( entity trapA, entity trapB )
{
	TeslaTrapSortingData trapASort = file.trapSortingData[ trapA ]
	TeslaTrapSortingData trapBSort = file.trapSortingData[ trapB ]

	if ( trapASort.sortingRating < trapBSort.sortingRating )
		return 1
	else if ( trapASort.sortingRating > trapBSort.sortingRating )
		return -1
	return 0
}

int function TeslaTrap_LinkMultiTrapSort( entity trapA, entity trapB )
{
	TeslaTrapSortingData trapASort = file.trapSortingData[ trapA ]
	TeslaTrapSortingData trapBSort = file.trapSortingData[ trapB ]

	if ( trapASort.distSqr < trapBSort.distSqr )
		return 1
	else if ( trapASort.distSqr > trapBSort.distSqr )
		return -1
	return 0
}

float function TeslaTrap_GetTrapViewRating( TeslaTrapPlayerPlacementData mainPlacementData, entity otherTrap )
{
	vector otherOrigin   = otherTrap.GetOrigin()
	vector viewToOther   = Normalize( otherOrigin - mainPlacementData.viewOrigin )
	vector playerToOther = Normalize( otherOrigin - mainPlacementData.playerOrigin )

	float viewDot    = DotProduct( viewToOther, mainPlacementData.viewForward )
	float viewRating = GraphCapped( viewDot, -1.0, 1.0, 0.0, 1.0 )

	return viewDot

	float feetDot    = DotProduct2D( playerToOther, mainPlacementData.playerForward )
	float feetRating = GraphCapped( feetDot, -1.0, 1.0, 0.0, 1.0 )

	float weightDot  = DotProduct( <0, 0, -1>, mainPlacementData.viewForward )
	float feetWeight = GraphCapped( weightDot, 0.5, 0.85, 0.0, 1.0 )
	float viewWeight = 1.0 - feetWeight

	feetRating *= feetWeight
	viewRating *= viewWeight

	return (viewRating + feetRating)
}

bool function TeslaTrap_CanUse( entity player, entity ent )
{
	if ( Bleedout_IsBleedingOut( player ) )
		return false

	if ( player.IsPhaseShifted() )
		return false

	return true
}

array<entity> function TeslaTrap_GetAll()
{
	#if SERVER
		array<entity> allTraps = GetScriptManagedEntArray( file.scriptManagedTrapArrayID )
		return allTraps
	#elseif CLIENT
		array<entity> allTraps = file.allTraps
		return allTraps
	#endif
}

array<entity> function TeslaTrap_GetAllLinkable()
{
	#if SERVER
		array<entity> allTraps = GetScriptManagedEntArray( file.scriptManagedTrapArrayID )
		array<entity> linkableTraps
		foreach ( entity trap in allTraps )
		{
			if ( trap.GetScriptName() == "tesla_trap_dead" )
				continue

			if ( trap.GetLinkEntArray().len() < TESLA_TRAP_LINK_COUNT_MAX )
				linkableTraps.append( trap )
		}
		return linkableTraps
	#elseif CLIENT
		array<entity> allTraps = file.allTraps
		array<entity> linkableTraps
		foreach ( entity trap in allTraps )
		{
			if ( trap.GetLinkEntArray().len() < TESLA_TRAP_LINK_COUNT_MAX )
				linkableTraps.append( trap )
		}
		return linkableTraps
	#endif
}

array<entity> function TeslaTrap_GetAllDead()
{
	#if SERVER
		array<entity> allTraps = GetScriptManagedEntArray( file.scriptManagedTrapArrayID )
		array<entity> deadTraps
		foreach ( entity trap in allTraps )
		{
			if ( trap.GetScriptName() == "tesla_trap_dead" )
				deadTraps.append( trap )
		}
		return deadTraps
	#elseif CLIENT
		array<entity> allTraps = file.allTraps
		array<entity> deadTraps
		foreach ( entity trap in allTraps )
		{
			if ( trap.GetScriptName() == "tesla_trap_dead" )
				deadTraps.append( trap )
		}
		return deadTraps
	#endif
}

#if CLIENT
void function TeslaTrap_MaxDistanceAutoCancelUpdate( entity player )
{
	Assert ( IsNewThread(), "Must be threaded off." )
	player.Signal( "TeslaTrap_StopFocalTrapCancelUpdate" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "TeslaTrap_StopFocalTrapCancelUpdate" )

	asset model  = TESLA_TRAP_PROXY_MODEL
	entity proxy = TeslaTrap_CreateTrapPlacementProxy( model )

	while ( true )
	{
		if ( TeslaTrap_PlayerHasFocalTrap( player ) )
		{
			entity focalTrap                     = TeslaTrap_GetFocalTrapForPlayer( player )
			float playerDistSqr                    = DistanceSqr( focalTrap.GetOrigin(), player.GetOrigin() )
			if ( playerDistSqr >= (TESLA_TRAP_LINK_CANCEL_DIST * TESLA_TRAP_LINK_CANCEL_DIST) )
			{
				TeslaTrapPlacementInfo placementInfo = TeslaTrap_GetPlacementInfo( player, proxy, false, 0 )//
				float trapDistSqr                    = DistanceSqr( focalTrap.GetOrigin(), placementInfo.origin )
				if ( trapDistSqr >= (TESLA_TRAP_LINK_CANCEL_DIST * TESLA_TRAP_LINK_CANCEL_DIST) )
					player.ClientCommand( "invnext" )
			}
		}

		WaitFrame()
	}
}

void function TeslaTrap_OntriggerCreated( entity trigger )
{
	if ( trigger.GetTriggerType() != TT_TESLA_TRAP )
		return

	entity startTrap = trigger.GetTeslaTrapStart()
	entity endTrap = trigger.GetTeslaTrapEnd()

	CreateTrapMinimapData( startTrap )
	CreateTrapMinimapData( endTrap )

	//
	file.trapMinimapData[ startTrap ].triggerArray.append( trigger )
	Assert( file.trapMinimapData[ startTrap ].triggerArray.len() <= 2 )

	file.trapMinimapData[ endTrap ].triggerArray.append( trigger )
	Assert( file.trapMinimapData[ endTrap ].triggerArray.len() <= 2 )

	thread RefreshTrapTriggerMinimapConnection( startTrap )
	thread RefreshTrapTriggerMinimapConnection( endTrap )
}

void function TeslaTrap_OntriggerDestroyed( entity trigger )
{
	if ( trigger.GetTriggerType() != TT_TESLA_TRAP )
		return

	entity startTrap = trigger.GetTeslaTrapStart()
	entity endTrap = trigger.GetTeslaTrapEnd()

	if ( startTrap in file.trapMinimapData )
		file.trapMinimapData[ startTrap ].triggerArray.fastremovebyvalue( trigger )
	if ( endTrap in file.trapMinimapData )
		file.trapMinimapData[ endTrap ].triggerArray.fastremovebyvalue( trigger )

	thread RefreshTrapTriggerMinimapConnection( startTrap )
	thread RefreshTrapTriggerMinimapConnection( endTrap )
}

void function TeslaTrap_OnPropScriptCreated( entity ent )
{
	switch ( ent.GetScriptName() )
	{
		case "tesla_trap":

			TeslaTrapSortingData sortingData
			file.trapSortingData[ ent ] <- sortingData

			CreateTrapMinimapData( ent )

			file.allTraps.append( ent )
			thread TeslaTrap_CreateHUDMarker( ent )
			AddEntityCallback_GetUseEntOverrideText( ent, TeslaTrap_UseTextOverride )
			SetCallback_CanUseEntityCallback( ent, TeslaTrap_CanUse )
			break
	}
}

void function TeslaTrap_OnPropScriptDestroyed( entity ent )
{
	DestroyTrapMinimapData( ent )

	if ( file.allTraps.contains( ent ) )
		file.allTraps.fastremovebyvalue( ent )
	if ( ent in file.trapSortingData )
		delete file.trapSortingData[ ent ]
}

void function CreateTrapMinimapData( entity trap )
{
	if ( trap in file.trapMinimapData )
		return

	TrapMinimapData data
	file.trapMinimapData[ trap ] <- data
}

void function DestroyTrapMinimapData( entity trap )
{
	if ( !(trap in file.trapMinimapData) )
		return

	delete file.trapMinimapData[ trap ]
}

array<entity> function TeslaTrap_AttemptTrapLinkOnClient( entity trap, entity otherTrap, TeslaTrapPlacementInfo placementInfo )
{
	array<entity> linkTraps
	if ( TeslaTrap_CanLink( trap, trap.GetOrigin(), trap.GetUpVector(), otherTrap, placementInfo ) )
		linkTraps.append( otherTrap )

	return linkTraps
}

void function TeslaTrap_CreateHUDMarker( entity trap )
{
	entity localClientPlayer = GetLocalClientPlayer()

	trap.EndSignal( "OnDestroy" )
	localClientPlayer.EndSignal( "OnDestroy" )

	if ( !TeslaTrap_ShouldShowIcon( localClientPlayer, trap ) )
		return

	int attachment = trap.LookupAttachment( "muzzle_flash" )
	vector pos     = trap.GetOrigin() + (trap.GetUpVector() * TESLA_TRAP_ICON_HEIGHT)
	var rui        = CreateCockpitRui( $"ui/tesla_trap_marker_icons.rpak", 0 )
	RuiTrackFloat3( rui, "pos", trap, RUI_TRACK_POINT_FOLLOW, attachment )
	RuiSetBool( rui, "linkMode", false )
	RuiTrackInt( rui, "teamRelation", trap, RUI_TRACK_TEAM_RELATION_VIEWPLAYER )
	RuiKeepSortKeyUpdated( rui, true, "pos" )

	asset icon = $"rui/menu/boosts/boost_icon_tesla_trap"
	RuiSetImage( rui, "iconImage", icon )

	file.trapRui[ trap ] <- rui

	OnThreadEnd(
		function() : ( rui, trap )
		{
			if ( IsValid( trap ) )
				delete file.trapRui[ trap ]

			RuiDestroy( rui )
		}
	)

	WaitForever()
}

void function TeslaTrap_UpdateHudMarkers( entity localClientPlayer )
{

	localClientPlayer.Signal( "TeslaTrap_StopHudIconUpdate" )
	localClientPlayer.EndSignal( "OnDestroy" )
	localClientPlayer.EndSignal( "TeslaTrap_StopHudIconUpdate" )

	asset icon = $"rui/menu/boosts/boost_icon_tesla_trap"

	OnThreadEnd(
		function() : ()
		{
			foreach ( entity trap, var rui in file.trapRui )
			{
				if ( IsValid( trap ) )
				{
					RuiSetBool( rui, "shouldDraw", false )
					RuiSetBool( rui, "extendMode", false )
				}
			}
		}
	)

	while ( true )
	{
		entity localViewPlayer = GetLocalViewPlayer()
		array<entity> traps = TeslaTrap_GetAll()
		entity focalTrap = TeslaTrap_GetFocalTrapForPlayer( localViewPlayer )
		entity weapon = localViewPlayer.GetOffhandWeapon( OFFHAND_TACTICAL )

		foreach ( entity trap, var rui in file.trapRui )
		{
			if ( !IsValid( trap ) )
				continue

			if ( trap.GetTeam() != localViewPlayer.GetTeam() )
				continue

			if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != "mp_weapon_tesla_trap" || trap.GetLinkEntArray().len() >= TESLA_TRAP_LINK_COUNT_MAX )
			{
				RuiSetImage( rui, "iconImage", icon )
				RuiSetBool( rui, "shouldDraw", false )
				RuiSetBool( rui, "extendMode", false )
			}
			else if ( focalTrap == trap )
			{
				if ( Bleedout_IsBleedingOut( localViewPlayer ) )
				{
					RuiSetImage( rui, "iconImage", icon )
					RuiSetBool( rui, "shouldDraw", false )
					RuiSetBool( rui, "extendMode", false )
				}
				else if ( StatusEffect_GetSeverity( localClientPlayer, eStatusEffect.placing_tesla_trap ) )
				{
					RuiSetImage( rui, "iconImage", icon )
					RuiSetBool( rui, "shouldDraw", true )
					RuiSetBool( rui, "extendMode", false )
				}
				else
				{
					RuiSetImage( rui, "iconImage", icon )
					RuiSetBool( rui, "shouldDraw", true )
					RuiSetBool( rui, "extendMode", true )
				}
			}
			else
			{
				if ( Bleedout_IsBleedingOut( localViewPlayer ) )
				{
					RuiSetImage( rui, "iconImage", icon )
					RuiSetBool( rui, "shouldDraw", false )
					RuiSetBool( rui, "linkMode", false )
					RuiSetBool( rui, "extendMode", false )
				}
				else
				{
					RuiSetImage( rui, "iconImage", icon )
					RuiSetBool( rui, "shouldDraw", true )
					RuiSetBool( rui, "linkMode", false )
					RuiSetBool( rui, "extendMode", false )
				}
			}

			RuiSetBool( rui, "recalPossible", trap == file.recalTrap )
		}

		WaitFrame()
	}
}

bool function TeslaTrap_ShouldShowIcon( entity localPlayer, entity trapProxy )
{
	if ( !GamePlayingOrSuddenDeath() )
		return false
	if ( IsEnemyTeam( localPlayer.GetTeam(), trapProxy.GetTeam() ) )
		return false

	return true
}

string function TeslaTrap_UseTextOverride( entity ent )
{
	entity player = GetLocalViewPlayer()

	if ( player.IsTitan() )
		return "#WPN_DIRTY_BOMB_NO_INTERACTION"

	if ( player == ent.GetOwner() )
	{
		return ""
	}

	return "#WPN_DIRTY_BOMB_NO_INTERACTION"
}

int function TeslaTrap_GetOwnedLivingTrapCountOnClient( entity player )
{
	int count
	array<entity> traps = TeslaTrap_GetAll()
	foreach ( entity trap in traps )
	{
		if ( trap.GetScriptName() == "tesla_trap_dead" )
			continue

		if ( trap.GetOwner() == player )
			count++
	}

	return count
}

void function TeslaTrap_CreateClientEffects( entity trigger, entity start, entity end, int actualBeamCount )
{
	int triggerFXID = trigger.GetTeslaLinkFXIdx()

	int fxIDTeam = GetParticleSystemIndex( TESLA_TRAP_LINK_FX )
	int fxIDEnemy = GetParticleSystemIndex( TESLA_TRAP_LINK_ENEMY_FX )
	vector colorFriendly = GetKeyColor( COLORID_FRIENDLY )
	vector colorEnemy = GetKeyColor( COLORID_ENEMY )

	vector startUp = start.GetUpVector()
	vector endUp   = end.GetUpVector()

	for ( int i = 1; i <= actualBeamCount; i++ )
	{
		float heightOffset = TESLA_TRAP_LINK_HEIGHT * i

		int fxIdxTeam = StartParticleEffectOnEntityWithPos( start, fxIDTeam, FX_PATTACH_ABSORIGIN_FOLLOW, -1, (startUp * (heightOffset + file.proxyBaseOffset)), <0, 0, 0> )
		EffectSetPlayFriendlyOnly( fxIdxTeam )
		EffectSetDontKillForReplay( fxIdxTeam )
		EffectAddTrackingForControlPoint( fxIdxTeam, 1, end, FX_PATTACH_ABSORIGIN_FOLLOW, -1, (endUp * (heightOffset + file.proxyBaseOffset)) )
		EffectSetControlPointVector( fxIdxTeam, 2, colorFriendly )

		int fxIdxEnemy = StartParticleEffectOnEntityWithPos( start, fxIDEnemy, FX_PATTACH_ABSORIGIN_FOLLOW, -1, (startUp * (heightOffset + file.proxyBaseOffset)), <0, 0, 0> )
		EffectSetPlayEnemyOnly( fxIdxEnemy )
		EffectSetDontKillForReplay( fxIdxEnemy )
		EffectAddTrackingForControlPoint( fxIdxEnemy, 1, end, FX_PATTACH_ABSORIGIN_FOLLOW, -1, (endUp * (heightOffset + file.proxyBaseOffset)) )
		EffectSetControlPointVector( fxIdxEnemy, 2, colorEnemy )

		file.linkFXs_client[triggerFXID].append( fxIdxTeam )
		file.linkFXs_client[triggerFXID].append( fxIdxEnemy )
	}
}

void function ClientCodeCallback_TeslaTrapLinked( entity trigger, entity start, entity end )
{
	if ( !IsValid( trigger ) ) //
		return
	thread TeslaTrap_CreateClientTeslaTrapEffects( trigger, start, end )
}

void function TeslaTrap_CreateClientTeslaTrapEffects( entity trigger, entity start, entity end )
{
	int finalBeamCount = int( trigger.GetTeslaTrapHeight() / TESLA_TRAP_LINK_HEIGHT )

	if ( finalBeamCount == 0 )
		return

	WaitFrame()

	if ( file.proxyBaseOffset == -1.0 )
	{
		entity localViewPlayer 	= GetLocalViewPlayer()
		asset model           	= TESLA_TRAP_PROXY_MODEL
		entity proxy       		= TeslaTrap_CreateTrapPlacementProxy( model )

		int attachID      = proxy.LookupAttachment( "BASE_POINT" )
		vector basePos    = proxy.GetAttachmentOrigin( attachID )
		float proxyOffset = basePos.z - proxy.GetOrigin().z
		file.proxyBaseOffset = proxyOffset
	}

	int actualBeamCount = int( ceil( trigger.GetTeslaTrapHeight() - file.proxyBaseOffset ) / TESLA_TRAP_LINK_HEIGHT )

	int currentFXID = file.currentFXID++
	trigger.SetTeslaLinkFXIdx( currentFXID )

	if ( !(currentFXID in file.linkFXs_client) )
		file.linkFXs_client[currentFXID] <- []

	int halfCount   = finalBeamCount / 2
	entity clientAG = CreateClientSideAmbientGeneric( start.GetOrigin(), TESLA_TRAP_LINK_LOOP_SOUND, 0 )
	SetTeam( clientAG, trigger.GetTeam() )
	clientAG.SetSegmentEndpoints( start.GetOrigin() + (start.GetUpVector() * (halfCount * TESLA_TRAP_LINK_HEIGHT)), end.GetOrigin() + (end.GetUpVector() * (halfCount * TESLA_TRAP_LINK_HEIGHT)) )
	clientAG.SetEnabled( true )
	clientAG.RemoveFromAllRealms()
	clientAG.AddToOtherEntitysRealms( trigger )
	file.linkAGs_client[ currentFXID ] <- clientAG

	bool startObstructed = (trigger.GetObstructedEndTime() > Time())

	if ( startObstructed )
	{
		trigger.SetObstructedEndTime( trigger.GetObstructedEndTime() )
		clientAG.SetEnabled( false )
	}
	else
	{
		TeslaTrap_CreateClientEffects( trigger, start, end, actualBeamCount )
	}

	WaitFrame()
}

void function RegisterTeslaTrapMinimapRui( entity trapEnt, var rui )
{
	if ( trapEnt.GetScriptName() != "tesla_trap" )
		return

	Assert( trapEnt in file.trapMinimapData )
	file.trapMinimapData[ trapEnt ].ruiArray.append( rui )
}

void function RefreshTrapTriggerMinimapConnection( entity trap )
{
	AssertIsNewThread()

	if ( !IsValid( trap ) )
		return

	EndSignal( trap, "OnDestroy" )

	WaitFrame()

	int linkCount = file.trapMinimapData[ trap ].triggerArray.len()

	for ( int index = 0; index < 2; index++ )
	{
		entity _trigger
		if ( file.trapMinimapData[ trap ].triggerArray.len() > index )
			_trigger = file.trapMinimapData[ trap ].triggerArray[ index ]

		bool enabled = ( IsValid( _trigger ) && _trigger.GetTeslaTrapEnd() != trap )

		foreach( rui in file.trapMinimapData[ trap ].ruiArray )
		{
			if ( enabled )
				RuiTrackFloat3( rui, "link" + (index+1) + "EndPos", _trigger.GetTeslaTrapEnd(), RUI_TRACK_ABSORIGIN_FOLLOW )
			RuiSetBool( rui, "link" + (index+1) + "Enabled", enabled )
		}
	}

	foreach( rui in file.trapMinimapData[ trap ].ruiArray )
	{
		RuiSetInt( rui, "linkCount", linkCount )
	}
}

void function UpdateTrapTriggerMinimapConnection( entity trigger, bool isVisible )
{

	entity startTrap = trigger.GetTeslaTrapStart()

	if ( !( startTrap in file.trapMinimapData ) )
	{
		return
	}

	foreach ( index, _trigger in file.trapMinimapData[ startTrap ].triggerArray )
	{
		if ( trigger != _trigger )
			continue

		foreach( rui in file.trapMinimapData[ startTrap ].ruiArray )
		{
			RuiSetBool( rui, "link" + (index+1) + "Enabled", isVisible )
		}
	}
}

void function ClientCodeCallback_TeslaTrapVisibilityChanged( entity trigger, entity start, entity end, bool isVisible, int fxIdx )
{
	int triggerFXID = fxIdx
	if ( triggerFXID < 0 )
		return

	if ( !IsValid( start ) || !IsValid( end ) ) //
	{
		foreach( int fxID in file.linkFXs_client[triggerFXID] )
			EffectStop( fxID, false, true )
		delete file.linkFXs_client[triggerFXID]

		entity ambientGeneric = file.linkAGs_client[ triggerFXID ]

		if ( IsValid( ambientGeneric ) )
			ambientGeneric.Destroy()
		delete file.linkAGs_client[ triggerFXID ]
		return
	}

	if ( !IsValid( trigger ) )
		return

	Assert( trigger )
	UpdateTrapTriggerMinimapConnection( trigger, isVisible )

	if ( isVisible )
	{
		int actualBeamCount = int( ceil( trigger.GetTeslaTrapHeight() - file.proxyBaseOffset ) / TESLA_TRAP_LINK_HEIGHT )
		TeslaTrap_CreateClientEffects( trigger, start, end, actualBeamCount )

		if ( triggerFXID in file.linkAGs_client )
		{
			entity ambientGeneric = file.linkAGs_client[ triggerFXID ]
			if ( IsValid( ambientGeneric ) )
				ambientGeneric.SetEnabled( true )
		}

		vector origin = trigger.GetOrigin()
		EmitSoundAtPosition( TEAM_UNASSIGNED, origin, TESLA_TRAP_LINK_RECONNECT_SEGMENT_SOUND )

		entity localViewPlayer = GetLocalViewPlayer()

		if ( localViewPlayer.GetTeam() == start.GetTeam() )
			EmitSoundOnEntity( start, TESLA_TRAP_LINK_RECONNECT_POST_SOUND )
		else
			EmitSoundOnEntity( start, TESLA_TRAP_LINK_RECONNECT_POST_ENEMY_SOUND )

		if ( localViewPlayer.GetTeam() == end.GetTeam() )
			EmitSoundOnEntity( end, TESLA_TRAP_LINK_RECONNECT_POST_SOUND )
		else
			EmitSoundOnEntity( end, TESLA_TRAP_LINK_RECONNECT_POST_ENEMY_SOUND )
	}
	else
	{
		foreach( int fxID in file.linkFXs_client[triggerFXID] )
			EffectStop( fxID, false, true )

		file.linkFXs_client[triggerFXID] <- []

		if ( triggerFXID in file.linkAGs_client )
		{
			entity ambientGeneric = file.linkAGs_client[ triggerFXID ]
			if ( IsValid( ambientGeneric ) )
				ambientGeneric.SetEnabled( false )
		}
	}
}
#endif //

void function CodeCallback_TeslaTrapCrossed( entity trigger, entity start, entity end, entity crossingEnt )
{
	#if SERVER
		if ( !IsValid( trigger ) || !IsValid( start ) || !IsValid( end ) || !IsValid( crossingEnt ) )
			return

		entity owner = start.GetOwner()
		if ( IsFriendlyTeam( crossingEnt.GetTeam(), start.GetTeam() ) || crossingEnt == owner )
		{
			if ( trigger.GetObstructedEndTime() < Time() )
			{
				if ( crossingEnt.IsPlayer() )
					EmitSoundAtPositionExceptToPlayer( TEAM_UNASSIGNED, trigger.GetOrigin(), crossingEnt, TESLA_TRAP_LINK_OBSTRUCT_SOUND )
				else if ( crossingEnt.IsPlayerDecoy() )
					EmitSoundAtPosition( TEAM_UNASSIGNED, trigger.GetOrigin(), TESLA_TRAP_LINK_OBSTRUCT_SOUND, trigger )
			}

			if ( crossingEnt.IsPlayer() || crossingEnt.IsPlayerDecoy() )
			{
				trigger.SetObstructedEndTime( Time() + TESLA_TRAP_REACTIVATE_DELAY )
			}
			return
		}

		if ( trigger.GetObstructedEndTime() > Time() )
			return

		if ( !(crossingEnt in file.trapTimes) )
		{
			TeslaTrapTimes initTimes
			initTimes.nextDamageTime = 0.0
			initTimes.nextPingTime = 0.0
			initTimes.nextVOTime = 0.0
			file.trapTimes[ crossingEnt ] <- initTimes
		}

		if ( IsValid( owner ) && !(owner in file.trapTimes) )
		{
			TeslaTrapTimes ownerTimes
			ownerTimes.nextDamageTime = 0.0
			ownerTimes.nextPingTime = 0.0
			ownerTimes.nextVOTime = 0.0
			file.trapTimes[ owner ] <- ownerTimes
		}

		if ( IsValid( owner ) && file.trapTimes[ owner ].nextVOTime < Time() && (crossingEnt.IsPlayer() || crossingEnt.IsPlayerDecoy()) )
		{
			file.trapTimes[ owner ].nextVOTime = Time() + TESLA_TRAP_PING_VO_DBOUNCE
			PlayBattleChatterLineToSpeakerAndTeam( owner, "bc_tactical" )
		}

		if ( file.trapTimes[ crossingEnt ].nextDamageTime > Time() )
			return

		file.trapTimes[ crossingEnt ].nextDamageTime = Time() + TESLA_TRAP_LINK_DAMAGE_INTERVAL

		entity damageOwner    = IsValid( owner ) ? owner : svGlobal.worldspawn
		vector crossingEntPos = crossingEnt.GetWorldSpaceCenter()
		crossingEnt.TakeDamage( TESLA_TRAP_LINK_DAMAGE_AMOUNT, damageOwner, start, { origin = crossingEntPos, damageType = DF_ELECTRICAL, damageSourceId = eDamageSourceId.mp_weapon_tesla_trap } )

		if ( crossingEnt.IsPlayer() )
		{
			EmitSoundAtPositionOnlyToPlayer( TEAM_UNASSIGNED, crossingEntPos, crossingEnt, TESLA_TRAP_LINK_DAMAGE_1P_SOUND )
			EmitSoundAtPositionExceptToPlayer( TEAM_UNASSIGNED, crossingEntPos, crossingEnt, TESLA_TRAP_LINK_DAMAGE_3P_SOUND )
		}
		else
		{
			EmitSoundAtPosition( TEAM_UNASSIGNED, crossingEntPos, TESLA_TRAP_LINK_DAMAGE_3P_SOUND, crossingEnt )
		}

		if ( file.trapTimes[ crossingEnt ].nextPingTime > Time() )
			return

		file.trapTimes[ crossingEnt ].nextPingTime = Time() + TESLA_TRAP_LINK_PING_INTERVAL

		entity mainOwner     = start.GetOwner()
		entity mainTrapOwner = IsValid( mainOwner ) ? mainOwner : svGlobal.worldspawn

		if ( TeslaTrap_ShouldPingTarget( mainTrapOwner, crossingEnt ) )
		{
			ThreatDetection_CreateThreatZoneForPing( mainTrapOwner, crossingEntPos, mainTrapOwner.GetTeam() )
			AutoPingForTrapDetection( mainTrapOwner, crossingEnt, start, crossingEntPos )
			Minimap_RingPulseForTeam( mainTrapOwner.GetTeam(), crossingEntPos, TESLA_TRAP_RADIUS / 10, 2.0, 8, TEAM_COLOR_FRIENDLY / 255.0 )
		}
	#endif

	#if CLIENT
		if ( trigger.IsTeslaTrapObstructed() )
			return

		if ( start.GetTeam() != crossingEnt.GetTeam() )
			return

		trigger.SetObstructedEndTime( Time() + 1.0 )

		UpdateTrapTriggerMinimapConnection( trigger, false )

		EmitSoundAtPosition( TEAM_UNASSIGNED, trigger.GetOrigin(), TESLA_TRAP_LINK_OBSTRUCT_SOUND )

		int triggerFXID = trigger.GetTeslaLinkFXIdx()
		foreach( int fxID in file.linkFXs_client[triggerFXID] )
			EffectStop( fxID, false, true )

		file.linkFXs_client[triggerFXID] <- []

		entity ambientGeneric = file.linkAGs_client[ triggerFXID ]
		ambientGeneric.SetEnabled( false )
	#endif //
}

bool function TeslaTrap_AreTrapsLinked( entity mainTrap, entity otherTrap )
{
	array<entity> mainLinks  = mainTrap.GetLinkEntArray()
	array<entity> otherLinks = otherTrap.GetLinkEntArray()

	if ( mainLinks.contains( otherTrap ) && otherLinks.contains( mainTrap ) )
		return true

	return false
}

//
bool function TeslaTrap_CanLink( entity trap, vector trapPos, vector trapUp, entity otherTrap, TeslaTrapPlacementInfo placementInfo )
{
	if ( trap == otherTrap )
		return false

	if ( otherTrap.GetScriptName() == "tesla_trap_dead" )
		return false

	if ( otherTrap.GetLinkEntArray().len() >= TESLA_TRAP_LINK_COUNT_MAX )
		return false

	if ( trap.GetLinkEntArray().len() >= TESLA_TRAP_LINK_COUNT_MAX )
		return false

	if ( placementInfo.deployLinkState != eDeployLinkFlags.DLF_NONE )
		return placementInfo.deployLinkState == eDeployLinkFlags.DLF_CAN_LINK

	entity otherParent = otherTrap.GetParent()
	if ( IsValid( placementInfo.parentTo ) )
	{
		if ( IsValid( otherParent ) && otherParent != placementInfo.parentTo )
			return false
		else if ( !IsValid( otherParent ) )
			return false
	}
	else if ( IsValid( otherParent ) )
		return false

	vector otherOrigin = otherTrap.GetOrigin()
	float distSqr = DistanceSqr( trapPos, otherOrigin )

	if ( distSqr > TESLA_TRAP_LINK_DIST_SQR )
		return false

	int beamCount = TeslaTrap_GetLinkLOSBeamCount( trapPos, trapUp, otherOrigin, otherTrap.GetUpVector() )
	if ( beamCount < TESLA_TRAP_LINK_FX_MIN )
		return false

	placementInfo.beamCount = beamCount
	placementInfo.deployLinkState = eDeployLinkFlags.DLF_CAN_LINK

	return true
}

bool function TeslaTrap_CanDeploy( entity trap, vector testPos, vector testUp, entity otherTrap, TeslaTrapPlacementInfo placementInfo )
{
	if ( !TeslaTrap_CanLink( trap, testPos, testUp, otherTrap, placementInfo ) )
	{
		placementInfo.deployLinkState = eDeployLinkFlags.DLF_FAIL
		return false
	}

	if ( TeslaTrap_IsLinkAngleTooSteep( testPos, otherTrap ) )
	{
		return false
	}

	return true
}

int function TeslaTrap_GetLinkLOSBeamCount( vector mainOrigin, vector mainUp, vector otherOrigin, vector otherUp )
{
	if ( IsValid( file.framePlacementInfo ) )
	{
		if ( file.framePlacementInfo.frameTime == Time() && file.framePlacementInfo.placementInfo.deployLinkState != eDeployLinkFlags.DLF_NONE )
			return file.framePlacementInfo.placementInfo.beamCount
	}

	array<entity> ignoreEnts = GetPlayerArray_Alive()
	ignoreEnts.extend( GetAllPropDoors() )
	ignoreEnts.extend( GetAllDeathBoxes() )

	for ( int i = 1; i <= TESLA_TRAP_LINK_FX_COUNT; i++ )
	{
		vector startOffset   = mainOrigin + (mainUp * (TESLA_TRAP_LINK_HEIGHT * i))
		vector endOffset     = otherOrigin + (otherUp * (TESLA_TRAP_LINK_HEIGHT * i))
		TraceResults results = TraceLineHighDetail( startOffset, endOffset, ignoreEnts, TESLA_TRAP_TRACE_MASK, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )

		if ( TESLA_TRAP_DEBUG_DRAW )
		{
			DebugDrawLine( results.endPos, endOffset, 255, 0, 0, true, 20.0 )
			DebugDrawLine( startOffset, results.endPos, 0, 255, 0, true, 20.0 )
		}

		if ( results.fraction < 1.0 )
			return i - 1
	}

	return TESLA_TRAP_LINK_FX_COUNT
}

bool function TeslaTrap_IsLinkAngleTooSteep( vector proxyTestPos, entity otherTrap )
{
	vector otherToProxy = Normalize( proxyTestPos - otherTrap.GetOrigin() )
	array<entity> links = otherTrap.GetLinkEntArray()


	foreach ( entity trap in links )
	{
		vector otherToTrap = Normalize( trap.GetOrigin() - otherTrap.GetOrigin() )
		float dot = DotProduct2D( otherToProxy, otherToTrap )

		if ( dot > TESLA_TRAP_LINK_MAX_DOT )
		{
			return true
		}
	}

	return false
}
