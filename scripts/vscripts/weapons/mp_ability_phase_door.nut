global function MpAbilityPhaseDoor_Init
global function PhaseDoor_HasTeleportBackend
global function OnWeaponAttemptOffhandSwitch_ability_phase_door
global function OnWeaponActivate_ability_phase_door
global function OnWeaponReadyToFire_ability_phase_door
global function OnWeaponDeactivate_ability_phase_door
global function OnWeaponPrimaryAttack_ability_phase_door
global function OnProjectileCollision_ability_phase_door
global function PhaseDoor_CheckInvalidEnt
global function PhaseDoor_DebugPlacement
global function PhaseDoor_DebugPlacementSweep
#if SERVER
global function PhaseDoor_DebugRoute
#endif

#if CLIENT
global function OnClientAnimEvent_ability_phase_door
global function ServerCallback_PhaseDoorPlacement
global function ServerCallback_PhaseDoorVision
global function ServerCallback_PhaseDoorSound
#endif

const string PHASE_DOOR_WEAPON_NAME = "mp_ability_phase_door"
global const string PHASE_DOOR_ROOT_ENT_SCRIPTNAME = "phase_door_root_ent"
global const string PHASE_DOOR_WARMUP_ENT_SCRIPTNAME = "phase_door_warmup_ent"

const asset PHASE_DOOR_EMPTY_MODEL = $"mdl/dev/empty_model.rmdl"
const asset PHASE_DOOR_FX = $"P_alter_tac_portal"
const asset PHASE_DOOR_SPAWN_FX = $"P_alter_tac_portal_warmup"
const asset PHASE_DOOR_ROPE_FX = $"P_alter_tac_portal_rope"
const asset PHASE_DOOR_ROPE_TRAVEL_FX = $"P_alter_tac_portal_warp_rope"
const asset PHASE_DOOR_EXIT_FX = $"P_alter_tac_portal_warp"

const float PHASE_DOOR_PLACEMENT_DISTANCE_MAX = 1750.0
const float PHASE_DOOR_WALL_THICKNESS_MAX = 30.0 * METERS_TO_INCHES
const float PHASE_DOOR_SOLID_SAMPLE_STEP = 42.0
const float PHASE_DOOR_LONG_TRACE = 5905.5146
const float PHASE_DOOR_SURFACE_OFFSET = 1.0
const float PHASE_DOOR_WARMUP_TIME = 0.7
const float PHASE_DOOR_LIFETIME = 15.0
const float PHASE_DOOR_TELEPORT_TIME = 1.0
const float PHASE_DOOR_TELEPORT_DEBOUNCE = 1.35
const float PHASE_DOOR_EXIT_SPEED_MIN = 50.0
const float PHASE_DOOR_EXIT_SPEED_MAX = 300.0
const float PHASE_DOOR_TRIGGER_RADIUS = 20.0
const float PHASE_DOOR_TRIGGER_HALF_HEIGHT = 20.0

const string PHASE_DOOR_STOP_PLACEMENT_RUI_SIGNAL = "PhaseDoor_StopPlacementRui"
const string PHASE_DOOR_AUDIO_UNTIL = "arenas_alter_phase_audio_until"
enum PhaseDoorSound
{
	ENTER_1P,
	ENTER_3P,
	EXIT_3P,
	LIFT_1P,
	LIFT_3P,
	COUNT
}
const array<string> PHASE_DOOR_SOUNDS = [ "Alter_Tac_Portal_Enter_1p", "Alter_Tac_Portal_Enter_3p", "Alter_Tac_Portal_Exit_3p", "Alter_Tac_Portal_Lift_Enter_1p", "Alter_Tac_Portal_Lift_Enter_3p" ]
const array<string> PHASE_DOOR_FAILURES = [ "", "TOO FAR", "INVALID SURFACE", "TOO DEEP", "INVALID EXIT", "ENTRANCE BLOCKED", "EXIT BLOCKED", "UNSAFE EXIT" ]

const vector PHASE_DOOR_FX_COLOUR_FRIENDLY = <123, 159, 242>
const vector PHASE_DOOR_FX_COLOUR_ENEMY = <185, 52, 52>

struct PhaseDoorPlacementInfo
{
	bool success = false
	string failure = "TOO FAR"
	entity entranceParent
	entity exitParent
	vector entranceParentOrigin
	vector exitParentOrigin
	vector entranceParentAngles
	vector exitParentAngles
	vector entranceOrigin
	vector entranceNormal
	vector exitOrigin
	vector exitNormal
	vector entrancePlayerOrigin
	vector exitPlayerOrigin
	float wallDepth = 0.0
}

struct PhaseDoorRopeInfo
{
	bool valid = false
	vector start
	vector end
}

struct PhaseDoorTriggerData
{
	entity extension
	entity extensionFX

	entity pairedTrigger
	entity root

	vector destinationPortalOrigin
	vector destinationOrigin
	vector destinationNormal
}

struct
{
	bool initialized = false
	table<string, bool> invalidEntityScriptNames
	string lastExitFailure

	#if SERVER
		table<entity, PhaseDoorTriggerData> triggerData
		table<entity, entity> ropeUsers
		table<entity, entity> lastEntrance
		table<entity, entity> lastExit
		table<entity, bool> teleporting
		table<entity, float> lastTeleportTime
	#endif

	#if CLIENT
		var placementDepthRui
		entity placementDepthRuiWeapon
		entity checkedWeapon
		float checkedTime = -1.0
		int checkedFailure = 7
		float checkedDepth
		vector checkedSurface
		vector checkedNormal
		bool checkedRope
	#endif
} file

void function MpAbilityPhaseDoor_Init()
{
	if ( file.initialized )
		return
	file.initialized = true
	RegisterSignal( "CleanUpPlayerAbilities" )
	// Bounds are [0,8): all eight production failure statuses must fit.
	if ( !IsLobby() )
	{
		RegisterSignal( "PhaseDoorVision" )
		Remote_RegisterClientFunction( "ServerCallback_PhaseDoorVision" )
		Remote_RegisterClientFunction( "ServerCallback_PhaseDoorPlacement", "entity", "int", 0, 8,
			"float", 0.0, 10000.0, 32, "vector", -65536.0, 65536.0, 32, "vector", -1.0, 1.0, 32, "bool" )
		Remote_RegisterClientFunction( "ServerCallback_PhaseDoorSound", "int", 0, PhaseDoorSound.COUNT, "vector", -MAX_WORLD_COORD, MAX_WORLD_COORD, 32 )
		RegisterNetworkedVariableSafe( PHASE_DOOR_AUDIO_UNTIL, SNDC_PLAYER_GLOBAL, SNVT_TIME, -1.0 )
		AddCallback_PhaseShiftAudioOverride( PhaseDoor_OwnsPhaseAudio )
	}
	PrecacheWeapon( PHASE_DOOR_WEAPON_NAME )
	PrecacheModel( PHASE_DOOR_EMPTY_MODEL )
	PrecacheParticleSystem( PHASE_DOOR_FX )
	PrecacheParticleSystem( PHASE_DOOR_ROPE_FX )
	PrecacheParticleSystem( PHASE_DOOR_ROPE_TRAVEL_FX )
	PrecacheParticleSystem( PHASE_DOOR_SPAWN_FX )
	PrecacheParticleSystem( PHASE_DOOR_EXIT_FX )
	#if CLIENT
		PrecacheParticleSystem( $"P_alter_tac_portal_preview" )
		PrecacheParticleSystem( $"P_alter_tac_portal_preview_exit" )
		PrecacheParticleSystem( $"P_arenas_laser_sight" )
	#endif
	PrecacheParticleSystem( $"P_alter_tac_muzzleflash" )
	PrecacheParticleSystem( $"P_alter_tac_muzzleflash_3P" )
	PrecacheParticleSystem( $"P_alter_tac_muzzle_idle" )
	PrecacheParticleSystem( $"P_alter_tac_projectile" )
	PrecacheParticleSystem( $"P_alter_tac_projectile_impact" )

	PhaseDoor_SetupInvalidScriptNames()
	RegisterSignal( PHASE_DOOR_STOP_PLACEMENT_RUI_SIGNAL )

	#if CLIENT
		AddCreateCallback( "prop_script", PhaseDoor_OnPropCreated )
	#endif
}

bool function PhaseDoor_OwnsPhaseAudio( entity player )
{
	return IsValid( player ) && player.IsPlayer() && player.GetPlayerNetTime( PHASE_DOOR_AUDIO_UNTIL ) > Time()
}

#if SERVER
void function PhaseDoor_PlaySound( entity player, int cue, vector origin, bool ownerOnly )
{
	foreach ( entity listener in GetPlayerArray() )
	{
		if ( !player.DoesShareRealms( listener ) || (listener == player) != ownerOnly ) continue
		if ( !ownerOnly && DistanceSqr( listener.GetOrigin(), origin ) > 6000.0 * 6000.0 ) continue
		Remote_CallFunction_NonReplay( listener, "ServerCallback_PhaseDoorSound", cue, origin )
	}
}
#endif

#if CLIENT
void function ServerCallback_PhaseDoorSound( int cue, vector origin )
{
	if ( cue == PhaseDoorSound.ENTER_1P || cue == PhaseDoorSound.LIFT_1P )
	{
		entity player = GetLocalViewPlayer()
		if ( IsValid( player ) ) EmitSoundOnEntity( player, PHASE_DOOR_SOUNDS[cue] )
	}
	else
		EmitSoundAtPosition( TEAM_ANY, origin, PHASE_DOOR_SOUNDS[cue] )
}
#endif


bool function PhaseDoor_CanActivate( entity player )
{
    return (!IsArenaMode() || Arenas_AreAbilitiesEnabled()) && IsValid( player ) && player.IsPlayer() && IsAlive( player ) &&
        !Bleedout_IsBleedingOut( player ) && !player.IsPhaseShiftedOrPending() &&
        StatusEffect_GetSeverity( player, eStatusEffect.silenced ) <= 0.0 && PhaseDoor_HasTeleportBackend()
}

bool function PhaseDoor_HasTeleportBackend()
{
	return AbilityNativeAvailable()
}

#if SERVER
int function PhaseDoor_MarkTeleportNoInterp( entity player )
{
	if ( !IsValid( player ) || !player.IsPlayer() || !PhaseDoor_HasTeleportBackend() )
		return -1
	return AbilityNativeMarkTeleport( player.GetEntIndex(), player.GetEncodedEHandle() )
}
#endif

void function PhaseDoor_SetupInvalidScriptNames()
{
	file.invalidEntityScriptNames[ "jump_tower" ] <- true
	file.invalidEntityScriptNames[ "survival_door_plain" ] <- true
	file.invalidEntityScriptNames[ "GRAVITY_CANNON" ] <- true
	file.invalidEntityScriptNames[ "gravity_cannon" ] <- true
	file.invalidEntityScriptNames[ "care_package" ] <- true
	file.invalidEntityScriptNames[ "harvester" ] <- true
	file.invalidEntityScriptNames[ "workbench" ] <- true
	file.invalidEntityScriptNames[ "loot_bin" ] <- true
}

bool function PhaseDoor_CheckInvalidEnt( entity ent )
{
	// S3 BSP/world traces generally have a valid surface hit but no hit entity.
	// Only inspect the deny-list when the trace actually hit an entity.
	if ( !IsValid( ent ) )
		return false

	if ( ent.IsPlayer() || ent.IsNPC() || ent.IsProjectile() )
		return true

	if ( ent.GetScriptName() in file.invalidEntityScriptNames )
		return true

	entity parentEnt = ent.GetParent()
	if ( IsValid( parentEnt ) && parentEnt.GetScriptName() in file.invalidEntityScriptNames )
		return true

	return false
}

bool function OnWeaponAttemptOffhandSwitch_ability_phase_door( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	if ( !PhaseDoor_CanActivate( owner ) )
		return false

	return PhaseDoor_HasTeleportBackend() && weapon.GetWeaponPrimaryClipCount() >= weapon.GetAmmoPerShot()
}

void function OnWeaponActivate_ability_phase_door( entity weapon )
{
	OnWeaponReadyToFire_ability_phase_door( weapon )
	#if SERVER
		Signal( weapon, PHASE_DOOR_STOP_PLACEMENT_RUI_SIGNAL )
		thread PhaseDoor_SendPlacementResults( weapon )
	#endif
	#if CLIENT
		entity owner = weapon.GetWeaponOwner()
		if ( !IsValid( owner ) || owner != GetLocalViewPlayer() )
			return

		if ( file.placementDepthRui == null )
			thread PhaseDoor_ManagePlacementDepthRui( weapon, owner )
	#endif
}

void function OnWeaponReadyToFire_ability_phase_door( entity weapon )
{
	// The native toss callback owns the loop; converted script windows
	// are not guaranteed to execute in the S3 viewmodel event dispatcher.
	weapon.StopWeaponEffect( $"P_alter_tac_muzzle_idle", $"" )
	weapon.PlayWeaponEffect( $"P_alter_tac_muzzle_idle", $"", "muzzle_flash" )
}

void function OnWeaponDeactivate_ability_phase_door( entity weapon )
{
	weapon.StopWeaponEffect( $"P_alter_tac_muzzle_idle", $"" )
	Signal( weapon, PHASE_DOOR_STOP_PLACEMENT_RUI_SIGNAL )
	#if CLIENT
		PhaseDoor_DestroyPlacementDepthRui( weapon )
	#endif
}

#if CLIENT
void function OnClientAnimEvent_ability_phase_door( entity weapon, string name )
{
	GlobalClientEventHandler( weapon, name )
	// The converted fire sequence emits this event at the tail's release frame.
	if ( name == "muzzle_flash" )
	{
		if ( GetConVarInt( "developer" ) > 0 )
			printt( "ALTER_TAC_MUZZLE_FLASH", weapon )
		weapon.PlayWeaponEffect( $"P_alter_tac_muzzleflash", $"P_alter_tac_muzzleflash_3P", "muzzle_flash" )
	}
}
#endif

var function OnWeaponPrimaryAttack_ability_phase_door( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()
	if ( !PhaseDoor_CanActivate( owner ) )
		return 0

	PhaseDoorPlacementInfo placement = PhaseDoor_GetPlacementInfo( owner )
	if ( !placement.success )
	{
		weapon.StartCustomActivity( "ACT_VM_MISSCENTER", WCAF_PLAYRAISEONCOMPLETE )
		if ( GetConVarInt( "developer" ) > 0 )
			printt( "ALTER_PLACEMENT_REJECTED", placement.failure, weapon.GetWeaponActivity() )
		#if CLIENT
			if ( owner == GetLocalViewPlayer() )
				EmitSoundOnEntity( owner, "Survival_UI_Ability_NotReady" )
		#endif
		return 0
	}

	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )

	// The projectile supplies the trail and impact; the animation event above
	// plays the muzzle flash at the tail's release frame.
	vector velocity = Normalize( placement.entranceOrigin - attackParams.pos ) * 3000.0
	entity projectile = Grenade_Launch( weapon, attackParams.pos, velocity, PROJECTILE_PREDICTED, PROJECTILE_LAG_COMPENSATED )
	PlayerUsedOffhand( owner, weapon, true, projectile )
	weapon.StopWeaponEffect( $"P_alter_tac_muzzle_idle", $"" )

	#if SERVER
		thread PhaseDoor_CreatePortalPair( owner, placement )
	#endif

	return weapon.GetAmmoPerShot()
}

void function OnProjectileCollision_ability_phase_door( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical )
{
	if ( !IsValid( projectile ) )
		return
	projectile.SetDoesExplode( false )
	#if SERVER
		StartParticleEffectInWorld( GetParticleSystemIndex( $"P_alter_tac_projectile_impact" ), pos, VectorToAngles( normal ) )
		projectile.Destroy()
	#endif
}

void function PhaseDoor_DebugPlacement( entity owner )
{
	PhaseDoorPlacementInfo p = PhaseDoor_GetPlacementInfo( owner )
	printt( "ALTER_PLACEMENT", p.success, p.wallDepth, p.entranceOrigin, p.exitOrigin, p.entranceNormal, p.exitNormal, p.exitPlayerOrigin, p.failure )
}

void function PhaseDoor_DebugPlacementSweep( entity owner, vector feet, string label )
{
	if ( GetConVarInt( "developer" ) == 0 ) return
	table<string,int> counts
	for ( int pitch = -75; pitch <= 75; pitch += 15 )
	{
		for ( int yaw = 0; yaw < 360; yaw += 15 )
		{
			PhaseDoorPlacementInfo p = PhaseDoor_GetPlacementForRay( owner, feet + <0,0,64>, AnglesToForward( <pitch,yaw,0> ) )
			string result = p.success ? "VALID" : p.failure
			if ( p.failure == "UNSAFE EXIT" ) result += ":" + file.lastExitFailure
			if ( !(result in counts) ) counts[result] <- 0
			counts[result]++
			if ( counts[result] <= 2 && p.failure != "TOO FAR" && !p.success )
				printt( "ALTER_SWEEP_SAMPLE", label, result, pitch, yaw, p.entranceOrigin, p.exitOrigin, p.exitNormal )
		}
	}
	foreach ( string result, int count in counts ) printt( "ALTER_SWEEP", label, result, count )
}

// Keep this query shared by preview and the authoritative shot. The original
// native walks along the eye direction, not perpendicular to the wall.
PhaseDoorPlacementInfo function PhaseDoor_GetPlacementInfo( entity owner )
{
	vector start = owner.EyePosition()
	vector forward = Normalize( owner.GetViewVector() )
	return PhaseDoor_GetPlacementForRay( owner, start, forward )
}

PhaseDoorPlacementInfo function PhaseDoor_GetPlacementForRay( entity owner, vector start, vector forward )
{
	PhaseDoorPlacementInfo placement
	TraceResults entrance = TraceLine( start, start + forward * PHASE_DOOR_LONG_TRACE, owner, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( entrance.fraction == 1.0 || entrance.startSolid || entrance.allSolid || entrance.hitSky )
		return placement
	placement.entranceOrigin = entrance.endPos
	placement.entranceNormal = Normalize( entrance.surfaceNormal )
	if ( Distance( start, entrance.endPos ) > PHASE_DOOR_PLACEMENT_DISTANCE_MAX )
		return placement
	placement.failure = "INVALID SURFACE"
	if ( PhaseDoor_CheckInvalidEnt( entrance.hitEnt ) )
		return placement
	if ( LengthSqr( placement.entranceNormal ) < 0.99 )
		return placement

	// The 32-unit eye pullback must itself be unobstructed at close range.
	if ( Distance( start, entrance.endPos ) < 32.0 )
	{
		TraceResults clearance = TraceLine( entrance.endPos + placement.entranceNormal, entrance.endPos - forward * 32.0, owner, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( clearance.startSolid || clearance.allSolid || clearance.fraction < 1.0 )
			return placement
	}
	placement.entranceParent = entrance.hitEnt
	if ( IsValid( placement.entranceParent ) )
	{
		placement.entranceParentOrigin = placement.entranceParent.GetOrigin()
		placement.entranceParentAngles = placement.entranceParent.GetAngles()
	}

	// Forward/back trace pairs locate the far face, and require 42 units of
	// open space beyond it. This avoids accepting an empty pocket inside a wall.
	// A hollow prop can contain a clear, walkable pocket. Start the reverse
	// search beyond that prop's full bounds so its near shell cannot become
	// the exit. BSP walls still use the ordinary surface search.
	float propExit = PhaseDoor_GetPropExitDistance( entrance.hitEnt, entrance.endPos, forward )
	if ( propExit > PHASE_DOOR_WALL_THICKNESS_MAX )
	{
		placement.failure = "TOO DEEP"
		return placement
	}
	float reach = PHASE_DOOR_WALL_THICKNESS_MAX + PHASE_DOOR_SOLID_SAMPLE_STEP
	bool found = false
	placement.failure = "TOO DEEP"
	// Probe one step at a time. Reversing from a distant trace endpoint
	// can select a second wall instead of the first usable opening.
	float probe = propExit
	float skippedDepth = 0.0
	#if CLIENT
		// Only the server can check navigation. Replay its search on this face
		// so the exit preview uses the same surface as the authoritative shot.
		if ( IsValid( file.checkedWeapon ) && file.checkedWeapon == file.placementDepthRuiWeapon && Time() - file.checkedTime < 0.25 &&
			DistanceSqr( entrance.endPos, file.checkedSurface ) < 64.0 && DotProduct( placement.entranceNormal, file.checkedNormal ) > 0.99 )
			skippedDepth = file.checkedDepth - 4.0
	#endif
	while ( probe < reach )
	{
		probe = min( probe + PHASE_DOOR_SOLID_SAMPLE_STEP, reach )
		vector cursor = entrance.endPos + forward * probe
		TraceResults outward = TraceLine( cursor, cursor + forward * PHASE_DOOR_SOLID_SAMPLE_STEP, owner, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( outward.startSolid || outward.allSolid )
			continue
		TraceResults back = TraceLine( cursor, entrance.endPos - forward, owner, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( back.fraction < 1.0 && !back.startSolid && !back.allSolid && !back.hitSky )
		{
			float depth = Distance( entrance.endPos, back.endPos )
			vector normal = Normalize( back.surfaceNormal )
			if ( depth > 1.0 && DotProduct( normal, forward ) > 0.0 && Distance( back.endPos, outward.endPos ) >= PHASE_DOOR_SOLID_SAMPLE_STEP )
			{
				if ( depth <= skippedDepth )
					continue
				placement.wallDepth = depth
				if ( depth > PHASE_DOOR_WALL_THICKNESS_MAX )
					return placement
				placement.failure = "INVALID EXIT"
				if ( PhaseDoor_CheckInvalidEnt( back.hitEnt ) || DotProduct( normal, placement.entranceNormal ) > 0.70710677 )
					return placement
				// Check the actual exit after sliding along the face. The initial
				// point can be solid even when the correction is in a hollow brush.
				vector ornull exitPoint = PhaseDoor_GetClearPortalOrigin( owner, back.endPos, normal, back.hitEnt )
				if ( exitPoint == null )
				{
					placement.failure = "EXIT BLOCKED"
					return placement
				}
				expect vector( exitPoint )
				vector candidate = PhaseDoor_GetPlayerExitOrigin( owner, exitPoint, normal )
				if ( !PhaseDoor_IsPlayableExit( owner, candidate ) )
				{
					placement.failure = "UNSAFE EXIT"
					if ( file.lastExitFailure != "SEALED_LANDING" )
						return placement
					skippedDepth = depth + 0.5
					continue
				}
				placement.exitOrigin = exitPoint
				placement.exitPlayerOrigin = candidate
				placement.exitNormal = normal
				placement.exitParent = back.hitEnt
				if ( IsValid( placement.exitParent ) )
				{
					placement.exitParentOrigin = placement.exitParent.GetOrigin()
					placement.exitParentAngles = placement.exitParent.GetAngles()
				}
				found = true
				break
			}
		}
	}
	if ( !found )
		return placement

	vector ornull entrancePoint = PhaseDoor_GetClearPortalOrigin( owner, placement.entranceOrigin, placement.entranceNormal, placement.entranceParent )
	if ( entrancePoint == null )
	{
		placement.failure = "ENTRANCE BLOCKED"
		return placement
	}
	expect vector( entrancePoint )
	placement.entranceOrigin = entrancePoint
	placement.entrancePlayerOrigin = PhaseDoor_GetPlayerExitOrigin( owner, entrancePoint, placement.entranceNormal )
	if ( Distance( placement.entranceOrigin, placement.exitOrigin ) > PHASE_DOOR_WALL_THICKNESS_MAX + 2.0 * PHASE_DOOR_SURFACE_OFFSET )
	{
		placement.failure = "TOO DEEP"
		return placement
	}
	placement.failure = "UNSAFE EXIT"
	if ( !PhaseDoor_IsPlayableExit( owner, placement.entrancePlayerOrigin ) )
		return placement
	placement.success = true
	placement.failure = ""
	return placement
}

float function PhaseDoor_GetPropExitDistance( entity surface, vector start, vector forward )
{
	if ( !IsValid( surface ) )
		return 0.0
	#if SERVER
		string classname = surface.GetClassName()
	#else
		string ornull networkClass = surface.GetNetworkedClassName()
		if ( networkClass == null ) return 0.0
		expect string( networkClass )
		string classname = networkClass
	#endif
	if ( classname.find( "prop_" ) != 0 ) return 0.0
	vector angles = surface.GetAngles()
	vector offset = start - surface.GetOrigin()
	vector axisX = AnglesToForward( angles )
	vector axisY = -AnglesToRight( angles )
	vector axisZ = AnglesToUp( angles )
	array<float> point = [ DotProduct(offset,axisX), DotProduct(offset,axisY), DotProduct(offset,axisZ) ]
	array<float> direction = [ DotProduct(forward,axisX), DotProduct(forward,axisY), DotProduct(forward,axisZ) ]
	float scale = fabs( surface.GetModelScale() )
	vector mins = surface.GetBoundingMins() * scale
	vector maxs = surface.GetBoundingMaxs() * scale
	array<float> lower = [ mins.x, mins.y, mins.z ]
	array<float> upper = [ maxs.x, maxs.y, maxs.z ]
	float exitDistance = 1000000.0
	for ( int axis = 0; axis < 3; axis++ )
	{
		if ( fabs( direction[axis] ) < 0.00001 )
		{
			if ( point[axis] < lower[axis] - 0.5 || point[axis] > upper[axis] + 0.5 ) return 0.0
			continue
		}
		float boundary = direction[axis] > 0.0 ? upper[axis] : lower[axis]
		exitDistance = min( exitDistance, (boundary - point[axis]) / direction[axis] )
	}
	return max( 0.0, exitDistance )
}

vector ornull function PhaseDoor_GetClearPortalOrigin( entity player, vector hit, vector normal, entity surface )
{
	vector origin = hit + normal * PHASE_DOOR_SURFACE_OFFSET
	if ( PhaseDoor_IsPlayerExitClear( player, PhaseDoor_GetPlayerExitOrigin( player, origin, normal ), origin ) )
		return origin

	// Slide along this face only. A clear hull on the far side of a
	// corner is not a usable correction for this portal.
	vector angles = VectorToAngles( normal )
	vector up = AnglesToUp( angles )
	vector right = AnglesToRight( angles )
	foreach ( float distance in [ 16.0, 32.0, 48.0 ] )
	{
		foreach ( vector axis in [ up, -up, right, -right ] )
		{
			vector probe = origin + axis * distance
			TraceResults side = TraceLine( origin, probe, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
			if ( side.startSolid || side.allSolid || side.fraction < 1.0 )
				continue
			TraceResults face = TraceLine( probe, probe - normal * 3.0, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
			if ( face.startSolid || face.allSolid || face.fraction == 1.0 || face.hitSky || face.hitEnt != surface || DotProduct( face.surfaceNormal, normal ) < 0.99 )
				continue
			vector corrected = face.endPos + normal * PHASE_DOOR_SURFACE_OFFSET
			vector target = PhaseDoor_GetPlayerExitOrigin( player, corrected, normal )
			if ( PhaseDoor_IsPlayerExitClear( player, target, corrected ) && PhaseDoor_IsPlayerBeyondSurface( player, target, corrected, normal ) )
				return corrected
		}
	}
	return null
}

// The trigger is 15 units off the surface. offsets from that trigger
// by 10 units (wall/floor), or 82 units (ceiling), and lowers wall exits by 32.
vector function PhaseDoor_GetPlayerExitOrigin( entity player, vector portalOrigin, vector normal )
{
	bool ceiling = normal.z < -0.70610678
	bool wall = fabs( normal.z ) <= 0.70610678
	vector offset = wall ? <0,0,-32> : ZERO_VECTOR
	// The fixed 25-unit clearance leaves a corner of the hull on the
	// entrance side of sloping faces. Use the same plane as teleportation.
	float extent = 1.0 - PhaseDoor_HullDistance( player, offset, normal )
	return portalOrigin + normal * max( ceiling ? 97.0 : 25.0, extent ) + offset
}

bool function PhaseDoor_IsPlayerExitClear( entity player, vector origin, vector ornull portal = null )
{
	vector mins = player.GetBoundingMins()
	vector maxs = player.GetBoundingMaxs()
	if ( portal != null )
	{
		expect vector( portal )
		// An oblique shot can clear a corner while the normal offset puts
		// the entire hull across a second wall. Keep it on this face.
		TraceResults path = TraceLine( portal, origin + (mins + maxs) * 0.5, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( path.startSolid || path.allSolid || path.fraction < 1.0 )
			return false
	}

	TraceResults hullTrace = TraceHull(
		origin,
		origin + <0, 0, 0.25>,
		mins,
		maxs,
		player,
		TRACE_MASK_PLAYERSOLID,
		TRACE_COLLISION_GROUP_PLAYER )

	return !hullTrace.startSolid && !hullTrace.allSolid && hullTrace.fraction >= 0.99
}

bool function PhaseDoor_IsPlayerBeyondSurface( entity player, vector origin, vector surface, vector normal )
{
	return PhaseDoor_HullDistance( player, origin - surface, normal ) >= 0.5
}

float function PhaseDoor_HullDistance( entity player, vector offset, vector normal )
{
	vector mins = player.GetBoundingMins()
	vector maxs = player.GetBoundingMaxs()
	// The entire hull must be on the destination side, including oblique exits.
	vector support = mins
	if ( normal.x < 0.0 ) support.x = maxs.x
	if ( normal.y < 0.0 ) support.y = maxs.y
	if ( normal.z < 0.0 ) support.z = maxs.z
	return DotProduct( offset + support, normal )
}

#if SERVER
bool function PhaseDoor_IsWorldBlocked( TraceResults path )
{
	// BSP collision can have no hit entity. A movable obstacle is not a sealed wall.
	return (path.startSolid || path.allSolid || path.fraction < 1.0) && (!IsValid( path.hitEnt ) || path.hitEnt.IsWorld())
}

bool function PhaseDoor_IsSealedLanding( entity player, vector feet )
{
	// Look on this storey only and allow a step up.
	vector ornull walkable = NavMesh_ClampPointForHullWithExtents( feet, HULL_HUMAN, <256,256,24> )
	vector mins = player.GetBoundingMins()
	vector maxs = player.GetBoundingMaxs()
	float height = maxs.z - mins.z
	mins.z += 18.0
	if ( walkable != null )
	{
		expect vector( walkable )
		if ( DistanceSqr( feet, walkable ) < 16.0 )
			return false

		return PhaseDoor_IsWorldBlocked( TraceHull( feet, walkable, mins, maxs, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER ) )
	}

	// Without navigation, check for room to walk or climb out. Only
	// probe above the player if every way out at ground level is shut.
	if ( PhaseDoor_CanMoveFromLanding( player, feet, mins, maxs ) )
		return false
	TraceResults up = TraceHull( feet, feet + <0,0,1> * (2.0 * height), mins, maxs, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( !PhaseDoor_IsWorldBlocked( up ) )
		return false
	if ( up.endPos.z - feet.z <= 18.0 )
		return true
	return !PhaseDoor_CanMoveFromLanding( player, up.endPos - <0,0,1>, mins, maxs )
}

bool function PhaseDoor_CanMoveFromLanding( entity player, vector origin, vector mins, vector maxs )
{
	float width = maxs.x - mins.x
	foreach ( vector dir in [ <1,0,0>, <-1,0,0>, <0,1,0>, <0,-1,0>, <1,1,0>, <1,-1,0>, <-1,1,0>, <-1,-1,0> ] )
	{
		vector end = origin + Normalize( dir ) * width
		if ( !PhaseDoor_IsWorldBlocked( TraceHull( origin, end, mins, maxs, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER ) ) )
			return true
	}
	return false
}
#endif

bool function PhaseDoor_IsPlayableExit( entity player, vector origin )
{
	// An open point in a hollow terrain mesh is not a playable destination.
	// Require a clear fall to walkable support, with a player-sized landing.
	TraceResults floor = TraceHull( origin, origin - <0,0,6000>, player.GetBoundingMins(), player.GetBoundingMaxs(), player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( floor.startSolid || floor.allSolid || floor.fraction == 1.0 || floor.hitSky || floor.surfaceNormal.z < 0.6 )
		return PhaseDoor_RejectExit( floor.startSolid || floor.allSolid ? "FLOOR_START_SOLID" : (floor.fraction == 1.0 ? "NO_FLOOR" : "SLOPED_FLOOR") )
	if ( !PhaseDoor_IsPlayerExitClear( player, floor.endPos + <0,0,1> ) )
		return PhaseDoor_RejectExit( "LANDING_HULL" )
	#if SERVER
		if ( PhaseDoor_IsSealedLanding( player, floor.endPos ) )
			return PhaseDoor_RejectExit( "SEALED_LANDING" )
		// Check the exit and fall segment against authored gameplay blockers.
		// TraceLine ignores triggers, so collision clearance alone misses these.
		// Keep the quarter points on short drops. On long falls, also sample
		// between them so the feet and torso checks stay within 35 units.
		int fallSteps = 4 * maxint( 1, int( ceil( (origin.z - floor.endPos.z) / 256.0 ) ) )
		array<string> blockedClasses = [ "trigger_hurt", "trigger_out_of_bounds", "trigger_networked_out_of_bounds", "trigger_no_object_placement", "trigger_no_object_placement_special", "trigger_networked_block_all_op" ]
		foreach ( string classname in blockedClasses )
		{
			foreach ( entity blocker in GetEntArrayByClass_Expensive( classname ) )
			{
				if ( !IsValid( blocker ) )
					continue
				int steps = fallSteps
				if ( steps > 4 && LengthSqr( blocker.GetAngles() ) == 0.0 )
				{
					// Only the vertical column below this exit can intersect the fall.
					vector basePos = blocker.GetOrigin()
					vector low = basePos + blocker.GetBoundingMins()
					vector high = basePos + blocker.GetBoundingMaxs()
					if ( origin.x < low.x || origin.x > high.x || origin.y < low.y || origin.y > high.y || origin.z + 36.0 < low.z || floor.endPos.z + 1.0 > high.z )
						steps = 4
				}
				for ( int i = 0; i <= steps; i++ )
				{
					vector point = origin + (floor.endPos - origin) * (float(i) / float(steps))
					if ( blocker.ContainsPoint( point + <0,0,1> ) || blocker.ContainsPoint( point + <0,0,36> ) )
						return PhaseDoor_RejectExit( classname )
				}
			}
		}
	#endif
	return true
}

bool function PhaseDoor_RejectExit( string reason )
{
	file.lastExitFailure = reason
	return false
}

PhaseDoorRopeInfo function PhaseDoor_GetRopeInfo( entity player, vector origin, vector normal )
{
	PhaseDoorRopeInfo rope
	// uses a 60-degree orientation threshold for extensions (the exit
	// stance classifier uses a different, 45-degree threshold).
	if ( normal.z < -0.5 )
	{
		TraceResults ground = TraceLine( origin, origin - <0,0,3000>, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		float drop = origin.z - ground.endPos.z
		if ( ground.startSolid || ground.allSolid || ground.fraction == 1.0 || drop >= 45.0 * METERS_TO_INCHES || drop < 72.0 )
			return rope
		rope.start = origin
		rope.end = ground.endPos + <0,0,5>
		rope.valid = true
	}
	else if ( normal.z <= 0.5 )
	{
		vector flat = Normalize( <normal.x,normal.y,0> )
		rope.start = origin + flat * 32.0
		float height = 20.0 * METERS_TO_INCHES
		vector end = rope.start - <0,0,height + 5.0> + flat * 45.0
		bool found = false
		for ( int i = 0; i < 4; i++ )
		{
			TraceResults ground = TraceLine( rope.start, end + flat * height * tan( float(i) * 10.0 * DEG_TO_RAD ), player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
			if ( !ground.startSolid && !ground.allSolid && ground.fraction < 0.99 )
			{
				if ( !found || rope.end.z - ground.endPos.z > 2.0 * METERS_TO_INCHES )
					rope.end = ground.endPos
				found = true
			}
		}
		rope.valid = found && Distance( rope.start, rope.end ) >= 4.5 * METERS_TO_INCHES
	}
	return rope
}

#if SERVER
void function PhaseDoor_DebugRoute( entity owner, vector feet, vector angles, bool ride )
{
	if ( GetConVarInt( "developer" ) == 0 || !PhaseDoor_HasTeleportBackend() ) return
	owner.EndSignal( "OnDestroy", "OnDeath" )
	vector saved = owner.GetOrigin()
	vector savedEyes = owner.EyeAngles()
	OnThreadEnd( function() : (owner,saved,savedEyes) {
		if ( IsValid( owner ) )
		{
			owner.ClearParent()
			PhaseDoor_MarkTeleportNoInterp( owner )
			owner.SetAbsOrigin( saved )
			owner.SetVelocity( ZERO_VECTOR )
			owner.SnapEyeAngles( savedEyes )
			owner.UnfreezeControlsOnServer()
		}
	} )
	PhaseDoorPlacementInfo p = PhaseDoor_GetPlacementForRay( owner, feet + <0,0,64>, AnglesToForward( angles ) )
	if ( !p.success ) { printt( "ALTER_ROUTE_REJECTED", p.failure ); return }
	owner.FreezeControlsOnServer()
	PhaseDoor_MarkTeleportNoInterp( owner )
	owner.SetAbsOrigin( feet )
	thread PhaseDoor_CreatePortalPair( owner, p )
	wait 1.0
	entity entrance = null
	foreach ( entity trigger, PhaseDoorTriggerData data in file.triggerData )
		if ( IsValid( trigger ) && DistanceSqr( data.destinationOrigin, p.exitPlayerOrigin ) < 1.0 ) entrance = trigger
	if ( !IsValid( entrance ) ) { printt( "ALTER_ROUTE_NO_TRIGGER" ); return }
	if ( ride )
	{
		entity extension = file.triggerData[entrance].extension
		if ( !IsValid( extension ) ) { printt( "ALTER_ROUTE_NO_ROPE" ); return }
		waitthread PhaseDoor_RideRope( owner, extension )
	}
	else
		waitthread PhaseDoor_TeleportPlayer( entrance, owner )
	printt( "ALTER_ROUTE_RESULT", ride, owner.GetOrigin(), p.exitPlayerOrigin, owner.GetVelocity(), owner.IsPhaseShifted() )
	float phaseDeadline = Time() + 2.0
	while ( owner.IsPhaseShiftedOrPending() && Time() < phaseDeadline ) WaitFrame()
	printt( "ALTER_ROUTE_CLEAR", owner.GetOrigin(), !owner.IsPhaseShiftedOrPending(), PhaseDoor_IsPlayerExitClear( owner, owner.GetOrigin() ), PhaseDoor_IsPlayerBeyondSurface( owner, owner.GetOrigin(), p.exitOrigin, p.exitNormal ) )
	wait 0.1
}

void function PhaseDoor_SendPlacementResults( entity weapon )
{
	weapon.EndSignal( "OnDestroy", PHASE_DOOR_STOP_PLACEMENT_RUI_SIGNAL )
	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) ) return
	owner.EndSignal( "OnDeath", "OnDestroy" )
	while ( IsValid( weapon ) && weapon.GetWeaponOwner() == owner )
	{
		PhaseDoorPlacementInfo p = PhaseDoor_GetPlacementInfo( owner )
		int failure = p.success ? 0 : PHASE_DOOR_FAILURES.find( p.failure )
		if ( failure < 0 ) failure = 7
		bool rope = p.success && (PhaseDoor_GetRopeInfo( owner, p.entranceOrigin, p.entranceNormal ).valid || PhaseDoor_GetRopeInfo( owner, p.exitOrigin, p.exitNormal ).valid)
		Remote_CallFunction_NonReplay( owner, "ServerCallback_PhaseDoorPlacement", weapon, failure, p.wallDepth, p.entranceOrigin, p.entranceNormal, rope )
		wait 0.033
	}
}

void function PhaseDoor_CreatePortalPair( entity owner, PhaseDoorPlacementInfo placement )
{
	owner.EndSignal( "OnDestroy", "OnDeath", "CleanUpPlayerAbilities" )
	array<entity> ownedRoots
	array<entity> ownedTriggers
	OnThreadEnd( function() : (ownedRoots, ownedTriggers) {
		foreach ( entity trigger in ownedTriggers )
			PhaseDoor_DestroyTrigger( trigger )
		foreach ( entity root in ownedRoots )
			if ( IsValid( root ) ) root.Destroy()
	} )
	entity entranceWarmup = PhaseDoor_CreateVisualRoot( owner, placement.entranceOrigin, placement.entranceNormal, PHASE_DOOR_WARMUP_ENT_SCRIPTNAME )
	entity exitWarmup = PhaseDoor_CreateVisualRoot( owner, placement.exitOrigin, placement.exitNormal, PHASE_DOOR_WARMUP_ENT_SCRIPTNAME )
	ownedRoots.append( entranceWarmup )
	ownedRoots.append( exitWarmup )

	entity entranceRoot = null
	entity exitRoot = null
	entity entranceTrigger = null
	entity exitTrigger = null

	wait PHASE_DOOR_WARMUP_TIME

	if ( IsValid( entranceWarmup ) )
		entranceWarmup.Destroy()
	if ( IsValid( exitWarmup ) )
		exitWarmup.Destroy()

	if ( !PhaseDoor_CanActivate( owner ) || !PhaseDoor_SurfaceStillAtPlacement( placement.entranceParent, placement.entranceParentOrigin, placement.entranceParentAngles ) || !PhaseDoor_SurfaceStillAtPlacement( placement.exitParent, placement.exitParentOrigin, placement.exitParentAngles ) )
		return

	entranceRoot = PhaseDoor_CreateVisualRoot( owner, placement.entranceOrigin, placement.entranceNormal, PHASE_DOOR_ROOT_ENT_SCRIPTNAME )
	exitRoot = PhaseDoor_CreateVisualRoot( owner, placement.exitOrigin, placement.exitNormal, PHASE_DOOR_ROOT_ENT_SCRIPTNAME )
	ownedRoots.append( entranceRoot )
	ownedRoots.append( exitRoot )

	entranceTrigger = PhaseDoor_CreateTrigger(
		owner, placement.entranceOrigin,
		placement.entranceNormal,
		placement.exitOrigin,
		placement.exitPlayerOrigin,
		placement.exitNormal )

	exitTrigger = PhaseDoor_CreateTrigger(
		owner, placement.exitOrigin,
		placement.exitNormal,
		placement.entranceOrigin,
		placement.entrancePlayerOrigin,
		placement.entranceNormal )

	ownedTriggers.append( entranceTrigger )
	ownedTriggers.append( exitTrigger )
	file.triggerData[entranceTrigger].pairedTrigger = exitTrigger
	file.triggerData[exitTrigger].pairedTrigger = entranceTrigger
	file.triggerData[entranceTrigger].root = entranceRoot
	file.triggerData[exitTrigger].root = exitRoot
	entranceTrigger.SetParent( entranceRoot )
	exitTrigger.SetParent( exitRoot )
	PhaseDoor_CreateRope( owner, entranceTrigger, placement.entranceOrigin, placement.entranceNormal )
	PhaseDoor_CreateRope( owner, exitTrigger, placement.exitOrigin, placement.exitNormal )
	entranceTrigger.SearchForNewTouchingEntity()
	exitTrigger.SearchForNewTouchingEntity()
	// pulls the owner and nearby living teammates in when the door opens.
	foreach ( entity player in GetPlayerArrayOfTeam_Alive( owner.GetTeam() ) )
	{
		if ( Distance( player.GetCenter(), entranceTrigger.GetCenter() ) <= PHASE_DOOR_TRIGGER_RADIUS * 2.0 )
			PhaseDoor_OnTriggerEnter( entranceTrigger, player )
	}

	float expires = Time() + PHASE_DOOR_LIFETIME
	while ( Time() < expires || PhaseDoor_HasRopeUser( entranceTrigger, exitTrigger ) )
	{
		if ( IsArenaMode() && !Arenas_AreAbilitiesEnabled() )
			return
		if ( !PhaseDoor_SurfaceStillAtPlacement( placement.entranceParent, placement.entranceParentOrigin, placement.entranceParentAngles ) || !PhaseDoor_SurfaceStillAtPlacement( placement.exitParent, placement.exitParentOrigin, placement.exitParentAngles ) )
			return
		WaitFrame()
	}
	// Natural expiry only; reset/map cleanup does not start an orphaned closing cue.
	if ( IsValid( entranceRoot ) )
		EmitSoundAtPosition( TEAM_UNASSIGNED, entranceRoot.GetOrigin(), "Alter_Tac_Portal_Ending_3p" )
	if ( IsValid( exitRoot ) )
		EmitSoundAtPosition( TEAM_UNASSIGNED, exitRoot.GetOrigin(), "Alter_Tac_Portal_Ending_3p" )
}

bool function PhaseDoor_HasRopeUser( entity entrance, entity exit )
{
	foreach ( entity player, entity trigger in file.ropeUsers )
		if ( trigger == entrance || trigger == exit )
			return true
	return false
}

bool function PhaseDoor_SurfaceStillAtPlacement( entity surface, vector origin, vector angles )
{
	// A null hit entity denotes BSP world in S3.
	if ( surface == null )
		return true
	return IsValid( surface ) && DistanceSqr( surface.GetOrigin(), origin ) < 0.01 && surface.GetAngles() == angles
}

entity function PhaseDoor_CreateVisualRoot( entity owner, vector origin, vector normal, string scriptName )
{
	vector portalAngles = VectorToAngles( normal )
	portalAngles = RotateAnglesAboutAxis( portalAngles, AnglesToUp( portalAngles ), 90.0 )
	entity root = CreatePropScript( PHASE_DOOR_EMPTY_MODEL, origin, portalAngles )
	root.SetScriptName( scriptName )
	root.SetOwner( owner )
	root.RemoveFromAllRealms()
	root.AddToOtherEntitysRealms( owner )
	SetTeam( root, owner.GetTeam() )
	root.NotSolid()
	root.DisableHibernation()
	return root
}

entity function PhaseDoor_CreateTrigger( entity owner, vector portalOrigin, vector portalNormal, vector destinationPortalOrigin, vector destinationOrigin, vector destinationNormal )
{
	entity trigger = CreateEntity( "trigger_cylinder" )
	trigger.SetRadius( PHASE_DOOR_TRIGGER_RADIUS )
	trigger.SetAboveHeight( PHASE_DOOR_TRIGGER_HALF_HEIGHT )
	trigger.SetBelowHeight( PHASE_DOOR_TRIGGER_HALF_HEIGHT )
	trigger.SetOrigin( portalOrigin + portalNormal * 15.0 )
	trigger.kv.triggerFilterNonCharacter = "1"
	trigger.kv.triggerFilterPhaseShift = "nonphaseshift"
	DispatchSpawn( trigger )

	PhaseDoorTriggerData triggerData
	triggerData.destinationPortalOrigin = destinationPortalOrigin
	triggerData.destinationOrigin = destinationOrigin
	triggerData.destinationNormal = destinationNormal
	file.triggerData[ trigger ] <- triggerData
	trigger.RemoveFromAllRealms()
	trigger.AddToOtherEntitysRealms( owner )
	trigger.SetEnterCallback( PhaseDoor_OnTriggerEnter )
	return trigger
}

void function PhaseDoor_DestroyTrigger( entity trigger )
{
	if ( !IsValid( trigger ) )
		return

	if ( trigger in file.triggerData )
	{
		if ( IsValid( file.triggerData[trigger].extension ) )
			file.triggerData[trigger].extension.Destroy()
		if ( IsValid( file.triggerData[trigger].extensionFX ) )
			file.triggerData[trigger].extensionFX.Destroy()
		delete file.triggerData[ trigger ]
	}

	trigger.Destroy()
}

void function PhaseDoor_CreateRope( entity player, entity trigger, vector origin, vector normal )
{
	PhaseDoorRopeInfo rope = PhaseDoor_GetRopeInfo( player, origin, normal )
	if ( !rope.valid )
		return
	entity root = file.triggerData[trigger].root
	vector diff = rope.end - rope.start
	float halfLength = Length( diff ) / 2.0
	vector angles = VectorToAngles( Normalize( diff ) ) + <90,0,0>
	entity extension = CreatePropDynamic( PHASE_DOOR_EMPTY_MODEL, (rope.start + rope.end) * 0.5, angles )
	extension.SetScriptName( "alter_tac_portal_extension" )
	extension.SetParent( root )
	extension.SetOwner( trigger )
	extension.RemoveFromAllRealms()
	extension.AddToOtherEntitysRealms( player )
	extension.SetSize( <-2,-2,-halfLength>, <2,2,halfLength> )
	extension.SetUsable()
	extension.SetUsableByGroup( "pilot" )
	extension.AddUsableValue( USABLE_USE_DISTANCE_OVERRIDE | USABLE_NO_FOV_REQUIREMENTS )
	extension.SetUsableDistanceOverride( 64 )
	extension.SetUsePrompts( "Ride Void Passage", "Ride Void Passage" )
	SetCallback_CanUseEntityCallback( extension, PhaseDoor_CanUseRope )
	AddCallback_OnUseEntity( extension, PhaseDoor_OnUseRope )
	entity fx = StartParticleEffectOnEntity_ReturnEntity( root, GetParticleSystemIndex( PHASE_DOOR_ROPE_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	fx.RemoveFromAllRealms()
	fx.AddToOtherEntitysRealms( player )
	EffectSetControlPointVector( fx, 1, rope.end )
	EffectSetControlPointVector( fx, 2, rope.end )
	EffectSetControlPointVector( fx, 3, rope.end )
	file.triggerData[trigger].extension = extension
	file.triggerData[trigger].extensionFX = fx
	if ( GetConVarInt( "developer" ) > 0 )
		printt( "ALTER_ROPE", rope.start, rope.end )
}

bool function PhaseDoor_CanUseRope( entity player, entity extension )
{
	if ( !IsValid( player ) || !IsAlive( player ) || !IsValid( extension ) )
		return false
	if ( player in file.ropeUsers || player in file.teleporting || player.IsPhaseShiftedOrPending() || player.ContextAction_IsActive() || player.ContextAction_IsBusy() )
		return false
	entity trigger = extension.GetOwner()
	if ( !IsValid( trigger ) || !(trigger in file.triggerData) )
		return false
	if ( (IsArenaMode() && !Arenas_AreAbilitiesEnabled()) || !player.DoesShareRealms( trigger ) )
		return false
	return !(player in file.lastTeleportTime) || Time() - file.lastTeleportTime[player] > PHASE_DOOR_TELEPORT_DEBOUNCE
}

void function PhaseDoor_OnUseRope( entity extension, entity player, int useInputFlags )
{
	if ( PhaseDoor_CanUseRope( player, extension ) )
		thread PhaseDoor_RideRope( player, extension )
}

void function PhaseDoor_RideRope( entity player, entity extension )
{
	player.EndSignal( "OnDeath", "OnDestroy", "CleanUpPlayerAbilities" )
	extension.EndSignal( "OnDestroy" )
	entity trigger = extension.GetOwner()
	PhaseDoorTriggerData data = file.triggerData[trigger]
	PhaseDoorTriggerData other = file.triggerData[data.pairedTrigger]
	vector end = PhaseDoor_GetPlayerExitOrigin( player, other.destinationPortalOrigin, other.destinationNormal )
	vector oldOrigin = player.GetOrigin()
	// The pull stays outside collision. Only the final portal crossing snaps.
	TraceResults path = TraceHull( oldOrigin + <0,0,1>, end, player.GetBoundingMins(), player.GetBoundingMaxs(), player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( path.startSolid || path.allSolid || path.fraction < 1.0 )
		return
	float travelTime = max( Distance( oldOrigin, end ) / 400.0, 0.1 )
	player.SetPlayerNetTime( PHASE_DOOR_AUDIO_UNTIL, Time() + travelTime + PHASE_DOOR_TELEPORT_TIME + 0.25 )
	if ( PhaseShift( player, 0, travelTime + PHASE_DOOR_TELEPORT_TIME, eShiftStyle.Tunnel ) == 0 )
	{
		player.SetPlayerNetTime( PHASE_DOOR_AUDIO_UNTIL, -1.0 )
		return
	}
	PhaseDoor_PlaySound( player, PhaseDoorSound.LIFT_1P, oldOrigin, true )
	PhaseDoor_PlaySound( player, PhaseDoorSound.LIFT_3P, oldOrigin, false )
	file.ropeUsers[player] <- trigger
	HolsterAndDisableWeapons( player )
	entity mover = CreateScriptMover( oldOrigin, player.GetAngles() )
	mover.SetScriptName( "alter_tac_portal_extension_mover" )
	mover.RemoveFromAllRealms()
	mover.AddToOtherEntitysRealms( player )
	entity fx = StartParticleEffectOnEntity_ReturnEntity( player, GetParticleSystemIndex( PHASE_DOOR_ROPE_TRAVEL_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	OnThreadEnd( function() : (player, mover, fx) {
		if ( IsValid( player ) )
		{
			if ( player.GetParent() == mover )
				player.ClearParent()
			DeployAndEnableWeapons( player )
			CancelPhaseShift( player )
		}
		if ( IsValid( mover ) ) mover.Destroy()
		if ( IsValid( fx ) ) fx.Destroy()
		if ( player in file.ropeUsers ) delete file.ropeUsers[player]
	} )
	vector eyes = player.EyeAngles()
	vector bodyAngles = player.GetAngles()
	player.SetParent( mover, "REF", false )
	player.SetAbsAngles( bodyAngles )
	player.SnapEyeAngles( eyes )
	mover.NonPhysicsMoveTo( end, travelTime, min( max(travelTime - 0.1, 0.1), 1.0 ), 0 )
	wait travelTime
	eyes = player.EyeAngles()
	player.ClearParent()
	player.SnapEyeAngles( eyes )
	mover.Destroy()
	// Parenting does not retain mover velocity on this engine. Preserve the
	// 400-unit pull so the 50..300 exit clamp produces a proper pop-out.
	player.SetVelocity( data.destinationNormal * 400.0 )
	waitthread PhaseDoor_TeleportPlayer( trigger, player, true )
}

void function PhaseDoor_OnTriggerEnter( entity trigger, entity player )
{
	if ( !IsValid( trigger ) || !(trigger in file.triggerData) )
		return
	if ( !IsValid( player ) || !player.IsPlayer() || !IsAlive( player ) )
		return
	if ( (IsArenaMode() && !Arenas_AreAbilitiesEnabled()) || !player.DoesShareRealms( trigger ) )
		return
	if ( player.ContextAction_IsActive() || player.ContextAction_IsBusy() || player.Anim_IsActive() || player.ContextAction_IsInVehicle() )
		return
	if ( player.e.isInPhaseTunnel || player.IsPhaseShiftedOrPending() || player in file.teleporting || player in file.ropeUsers )
		return
	if ( player in file.lastTeleportTime && (file.lastEntrance[player] == trigger || file.lastExit[player] == trigger) && Time() - file.lastTeleportTime[player] <= PHASE_DOOR_TELEPORT_DEBOUNCE )
		return
	thread PhaseDoor_TeleportPlayer( trigger, player )
}

void function PhaseDoor_TeleportPlayer( entity trigger, entity player, bool fromRope = false )
{
	player.EndSignal( "OnDestroy", "OnDeath", "CleanUpPlayerAbilities" )
	if ( !IsValid( trigger ) || !(trigger in file.triggerData) )
		return
	PhaseDoorTriggerData data = file.triggerData[trigger]
	if ( !IsValid( data.pairedTrigger ) )
		return
	vector target = PhaseDoor_GetPlayerExitOrigin( player, data.destinationPortalOrigin, data.destinationNormal )
	if ( !PhaseDoor_IsPlayerExitClear( player, target, data.destinationPortalOrigin ) || !PhaseDoor_IsPlayableExit( player, target ) )
		return

	vector oldOrigin = player.GetOrigin()
	vector oldVelocity = player.GetVelocity()
	file.teleporting[player] <- true
	OnThreadEnd( function() : (player) { if ( player in file.teleporting ) delete file.teleporting[player] } )
	if ( player.ContextAction_IsZipline() )
		player.Zipline_Stop()

	// Let the engine resolve the landing, then verify its actual result before
	// phasing. A solver failure must not strand the player inside the wall.
	int teleportParity = PhaseDoor_MarkTeleportNoInterp( player )
	if ( teleportParity < 0 )
		return
	bool moved = PutPlayerInSafeSpot( player, null, null, target, target )
	vector actual = player.GetOrigin()
	bool onExitSide = PhaseDoor_IsPlayerBeyondSurface( player, actual, data.destinationPortalOrigin, data.destinationNormal )
	if ( !moved || !onExitSide || Distance( actual, target ) > 32.0 || !PhaseDoor_IsPlayerExitClear( player, actual, data.destinationPortalOrigin ) || !PhaseDoor_IsPlayableExit( player, actual ) )
	{
		player.SetAbsOrigin( oldOrigin )
		player.SetVelocity( oldVelocity )
		return
	}
	player.SetPlayerNetTime( PHASE_DOOR_AUDIO_UNTIL, Time() + PHASE_DOOR_TELEPORT_TIME + 0.25 )
	if ( !player.IsPhaseShifted() && PhaseShift( player, 0.0, PHASE_DOOR_TELEPORT_TIME, eShiftStyle.Tunnel ) == 0 )
	{
		player.SetPlayerNetTime( PHASE_DOOR_AUDIO_UNTIL, -1.0 )
		player.SetAbsOrigin( oldOrigin )
		player.SetVelocity( oldVelocity )
		return
	}
	file.lastTeleportTime[player] <- Time()
	file.lastEntrance[player] <- trigger
	file.lastExit[player] <- data.pairedTrigger
	if ( PlayerHasPassive( player, ePassives.PAS_ALTER_UPGRADE_TAC_SCAN ) )
		Remote_CallFunction_NonReplay( player, "ServerCallback_PhaseDoorVision" )

	vector direction = data.destinationNormal
	if ( direction.z > 0.70610678 )
		direction = <0,0,1>
	else if ( direction.z < -0.70610678 )
		direction = <0,0,-1>
	float speed = clamp( DotProduct( oldVelocity, direction ), PHASE_DOOR_EXIT_SPEED_MIN, PHASE_DOOR_EXIT_SPEED_MAX )
	player.SetVelocity( direction * speed )
	// The donor has one first-person transit cue. Its two third-person cues
	// belong to the old and new positions, and exclude the traveller.
	PhaseDoor_PlaySound( player, PhaseDoorSound.ENTER_1P, oldOrigin, true )
	PhaseDoor_PlaySound( player, PhaseDoorSound.ENTER_3P, oldOrigin, false )
	PhaseDoor_PlaySound( player, PhaseDoorSound.EXIT_3P, actual, false )
	vector warpAngles = VectorToAngles( data.destinationNormal )
	warpAngles = RotateAnglesAboutAxis( warpAngles, AnglesToUp( warpAngles ), 90.0 )
	StartParticleEffectInWorld( GetParticleSystemIndex( PHASE_DOOR_EXIT_FX ), data.destinationPortalOrigin + data.destinationNormal * 3.0, warpAngles + <0,0,90> )
	if ( GetConVarInt( "developer" ) > 0 )
		printt( "ALTER_TELEPORT", oldOrigin, actual, direction * speed, "snap", teleportParity )
	if ( !fromRope )
	{
		HolsterAndDisableWeapons( player )
		OnThreadEnd( function() : (player) { if ( IsValid( player ) ) DeployAndEnableWeapons( player ) } )
	}
	wait PHASE_DOOR_TELEPORT_TIME
}

#endif

#if CLIENT
void function ServerCallback_PhaseDoorVision()
{
	thread PhaseDoor_Vision( GetLocalClientPlayer() )
}

void function PhaseDoor_Vision( entity player )
{
	player.Signal( "PhaseDoorVision" )
	player.EndSignal( "PhaseDoorVision", "OnDeath", "OnDestroy", "CleanUpPlayerAbilities" )
	array<entity> marked
	OnThreadEnd( function() : (marked)
	{
		foreach ( target in marked )
			ClHighlight_SetVoidVision( target, false )
	} )

	float radius = GetCurrentPlaylistVarFloat( "alter_void_vision_maxDistFromPlayerForHighlight", 25.0 ) / INCHES_TO_METERS
	float until = Time() + PHASE_DOOR_TELEPORT_TIME + GetCurrentPlaylistVarFloat( "alter_void_vision_postPhaseVisionTime", 2.0 )
	while ( Time() < until && player == GetLocalViewPlayer() && IsAlive( player ) && PlayerHasPassive( player, ePassives.PAS_ALTER_UPGRADE_TAC_SCAN ) )
	{
		array<entity> targets = GetPlayerArrayOfEnemies_Alive( player.GetTeam() )
		targets.extend( GetPlayerDecoyArray() )
		array<entity> visible
		foreach ( target in targets )
		{
			if ( !IsValid( target ) || !IsEnemyTeam( player.GetTeam(), target.GetTeam() ) || !player.DoesShareRealms( target ) )
				continue
			if ( target.IsPlayer() && target.IsPhaseShiftedOrPending() )
				continue
			if ( DistanceSqr( player.EyePosition(), target.EyePosition() ) >= radius * radius )
				continue
			TraceResults trace = TraceLine( player.EyePosition(), target.EyePosition(), [player, target], TRACE_MASK_VISIBLE, TRACE_COLLISION_GROUP_NONE )
			if ( trace.fraction < 1.0 )
				continue
			visible.append( target )
			if ( !marked.contains( target ) )
			{
				marked.append( target )
				ClHighlight_SetVoidVision( target, true )
			}
			ReconScan_ShowHealthbar( player, target, min( 0.15, until - Time() ) )
		}
		foreach ( target in clone marked )
		{
			if ( !visible.contains( target ) )
			{
				ClHighlight_SetVoidVision( target, false )
				marked.removebyvalue( target )
			}
		}
		wait 0.1
	}
}

struct PhaseDoorPreview
{
	int entrance = -1
	int exit = -1
	int beam = -1
	entity viewmodel
}

void function PhaseDoor_StopPreview( int handle )
{
	if ( handle != -1 && EffectDoesExist( handle ) )
		EffectStop( handle, true, false )
}

int function PhaseDoor_MovePreview( int handle, asset effect, vector origin, vector normal, vector color )
{
	vector angles = VectorToAngles( normal )
	angles = RotateAnglesAboutAxis( angles, AnglesToUp( angles ), 90.0 ) + <0,0,90>
	if ( handle == -1 || !EffectDoesExist( handle ) )
		handle = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( effect ), origin, angles )
	if ( handle != -1 && EffectDoesExist( handle ) )
	{
		EffectSetControlPointVector( handle, 0, origin )
		EffectSetControlPointAngles( handle, 0, angles )
		EffectSetControlPointVector( handle, 3, color )
	}
	return handle
}

void function PhaseDoor_UpdatePreview( PhaseDoorPreview preview, entity weapon, entity owner, PhaseDoorPlacementInfo placement, vector color )
{
	bool inRange = placement.failure != "TOO FAR" && LengthSqr( placement.entranceNormal ) > 0.99
	if ( inRange )
		preview.entrance = PhaseDoor_MovePreview( preview.entrance, $"P_alter_tac_portal_preview", placement.entranceOrigin, placement.entranceNormal, color )
	else
	{
		PhaseDoor_StopPreview( preview.entrance )
		preview.entrance = -1
	}
	if ( placement.success )
		preview.exit = PhaseDoor_MovePreview( preview.exit, $"P_alter_tac_portal_preview_exit", placement.exitOrigin, placement.exitNormal, color )
	else
	{
		PhaseDoor_StopPreview( preview.exit )
		preview.exit = -1
	}

	entity viewmodel = weapon.GetWeaponViewmodel()
	int attachment = IsValid( viewmodel ) ? viewmodel.LookupAttachment( "muzzle_flash" ) : -1
	if ( !inRange || viewmodel != preview.viewmodel || attachment <= 0 )
	{
		PhaseDoor_StopPreview( preview.beam )
		preview.beam = -1
		preview.viewmodel = viewmodel
	}
	if ( inRange && attachment > 0 )
	{
		if ( preview.beam == -1 || !EffectDoesExist( preview.beam ) )
			preview.beam = StartParticleEffectOnEntity( viewmodel, GetParticleSystemIndex( $"P_arenas_laser_sight" ), FX_PATTACH_POINT_FOLLOW, attachment )
		if ( preview.beam != -1 && EffectDoesExist( preview.beam ) )
		{
			vector hit = WorldToViewModelPosition( owner.GetEntIndex(), placement.entranceOrigin )
			EffectSetControlPointVector( preview.beam, 1, hit )
			EffectSetControlPointVector( preview.beam, 2, hit )
			EffectSetControlPointVector( preview.beam, 7, color )
			EffectSetControlPointVector( preview.beam, 11, <Distance( hit, viewmodel.GetAttachmentOrigin( attachment ) ),0,0> )
		}
	}
}

void function PhaseDoor_ManagePlacementDepthRui( entity weapon, entity owner )
{
	weapon.EndSignal( "OnDestroy", PHASE_DOOR_STOP_PLACEMENT_RUI_SIGNAL )
	owner.EndSignal( "OnDestroy", "OnDeath" )

	var rui = CreateFullscreenRui( $"ui/alter_depth_meter.rpak" )
	PhaseDoorPreview preview
	file.placementDepthRui = rui
	file.placementDepthRuiWeapon = weapon

	OnThreadEnd(
		function() : ( weapon, rui, preview )
		{
			PhaseDoor_StopPreview( preview.entrance )
			PhaseDoor_StopPreview( preview.exit )
			PhaseDoor_StopPreview( preview.beam )
			RuiDestroyIfAlive( rui )
			if ( file.placementDepthRui == rui )
			{
				file.placementDepthRui = null
				file.placementDepthRuiWeapon = null
			}
		}
	)

	while ( IsValid( weapon ) && IsValid( owner ) && owner == GetLocalViewPlayer() )
	{
		PhaseDoor_UpdatePlacementDepthRui( rui, owner, weapon, preview )
		WaitFrame()
	}
}

void function ServerCallback_PhaseDoorPlacement( entity weapon, int failure, float depth, vector surface, vector normal, bool rope )
{
	file.checkedWeapon = weapon
	file.checkedTime = Time()
	file.checkedFailure = failure
	file.checkedDepth = depth
	file.checkedSurface = surface
	file.checkedNormal = normal
	file.checkedRope = rope
}

void function PhaseDoor_UpdatePlacementDepthRui( var rui, entity owner, entity weapon, PhaseDoorPreview preview )
{
	const vector COLOR_DEPTH_INVALID = <252, 60, 45>

	PhaseDoorPlacementInfo placement = PhaseDoor_GetPlacementInfo( owner )
	bool current = file.checkedWeapon == file.placementDepthRuiWeapon && Time() - file.checkedTime < 0.25 && DistanceSqr( placement.entranceOrigin, file.checkedSurface ) < 64.0 && DotProduct( placement.entranceNormal, file.checkedNormal ) > 0.99 && fabs( placement.wallDepth - file.checkedDepth ) < 4.0
	if ( current )
	{
		placement.success = file.checkedFailure == 0
		placement.failure = PHASE_DOOR_FAILURES[file.checkedFailure]
		placement.wallDepth = file.checkedDepth
	}
	else if ( placement.success )
	{
		placement.success = false
		placement.failure = "CHECKING EXIT"
	}
	float depth = placement.wallDepth
	vector color = COLOR_DEPTH_INVALID

	if ( placement.success )
	{
		depth = min( depth, PHASE_DOOR_WALL_THICKNESS_MAX )
		color = PhaseDoor_GetPlacementDepthColor( depth / PHASE_DOOR_WALL_THICKNESS_MAX )
	}
	else if ( placement.failure == "CHECKING EXIT" )
		color = <160,160,160>
	// A measured wall with a blocked player exit keeps its real thickness;
	// red already indicates invalid placement.
	PhaseDoor_UpdatePreview( preview, weapon, owner, placement, color )

	RuiSetFloat( rui, "depth", depth )
	RuiSetFloat3( rui, "infoTextColorRGB", color / 255.0 )
	// User preference: always show measured depth; validity uses color only.
	RuiSetBool( rui, "hasTextOverride", false )
	RuiSetBool( rui, "hasRope", placement.success && current && file.checkedRope )
}

vector function PhaseDoor_GetPlacementDepthColor( float fraction )
{
	const vector COLOR_DEPTH_START = <255, 122, 0>
	const vector COLOR_DEPTH_MID = <255, 210, 73>
	const vector COLOR_DEPTH_END = <255, 255, 255>

	fraction = clamp( fraction, 0.0, 1.0 )
	if ( fraction <= 0.30 )
		return COLOR_DEPTH_END + (COLOR_DEPTH_MID - COLOR_DEPTH_END) * (fraction / 0.30)
	if ( fraction <= 0.60 )
		return COLOR_DEPTH_MID + (COLOR_DEPTH_START - COLOR_DEPTH_MID) * ((fraction - 0.30) / 0.30)

	return COLOR_DEPTH_START
}

void function PhaseDoor_DestroyPlacementDepthRui( entity weapon )
{
	if ( file.placementDepthRui == null || file.placementDepthRuiWeapon != weapon )
		return

	RuiDestroyIfAlive( file.placementDepthRui )
	file.placementDepthRui = null
	file.placementDepthRuiWeapon = null
}

void function PhaseDoor_OnPropCreated( entity ent )
{
	string scriptName = ent.GetScriptName()
	if ( scriptName == PHASE_DOOR_WARMUP_ENT_SCRIPTNAME )
	{
		thread PhaseDoor_ManagePortalFX( ent, PHASE_DOOR_SPAWN_FX, true )
	}
	else if ( scriptName == PHASE_DOOR_ROOT_ENT_SCRIPTNAME )
	{
		// This callback runs while the native entity still identifies its sound
		// emitter. The FX thread's OnDestroy signal can arrive after invalidation.
		AddEntityDestroyedCallback( ent, PhaseDoor_OnPortalDestroyed )
		thread PhaseDoor_ManagePortalFX( ent, PHASE_DOOR_FX, false )
	}
}

void function PhaseDoor_OnPortalDestroyed( entity portalEnt )
{
	StopSoundOnEntity( portalEnt, "Alter_Tac_Portal_Active_3p" )
}

void function PhaseDoor_ManagePortalFX( entity portalEnt, asset effectAsset, bool isWarmup )
{
	portalEnt.EndSignal( "OnDestroy" )

	// plays the opening sound at each warmup portal. Let it finish after the warmup prop is removed.
	if ( isWarmup )
		EmitSoundAtPosition( TEAM_UNASSIGNED, portalEnt.GetOrigin(), "Alter_Tac_Portal_Activate_3p" )

	if ( !isWarmup )
		EmitSoundOnEntity( portalEnt, "Alter_Tac_Portal_Active_3p" )
	OnThreadEnd( function() : (portalEnt) {
		if ( IsValid( portalEnt ) )
			StopSoundOnEntity( portalEnt, "Alter_Tac_Portal_Active_3p" )
	} )

	vector fxOrigin = portalEnt.GetOrigin() + portalEnt.GetRightVector() * 3.0
	int fxHandle = StartParticleEffectInWorldWithHandle(
		GetParticleSystemIndex( effectAsset ),
		fxOrigin,
		portalEnt.GetAngles() + <0, 0, 90> )

	entity localPlayer = GetLocalViewPlayer()
	bool friendly = IsValid( localPlayer ) && IsFriendlyTeam( localPlayer.GetTeam(), portalEnt.GetTeam() )
	EffectSetControlPointVector( fxHandle, 2, friendly ? PHASE_DOOR_FX_COLOUR_FRIENDLY : PHASE_DOOR_FX_COLOUR_ENEMY )
	EffectSetControlPointVector( fxHandle, 3, isWarmup ? <0, 0, 0> : <0.2, 0, 0> )

	OnThreadEnd(
		function() : ( fxHandle )
		{
			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, false, true )
		}
	)

	WaitForever()
}
#endif
