// Evac tower: a balloon with a zipline. Riding it to the top starts a skydive.

global function RedeployBalloon_Init
global function OnWeaponActivate_redeploy_balloon
global function OnWeaponDeactivate_redeploy_balloon
global function OnWeaponPrimaryAttack_redeploy_balloon
global function OnWeaponPrimaryAttackAnimEvent_redeploy_balloon

#if SERVER
global function RedeployBalloon_Deploy
#endif

#if CLIENT
global function ServerToClient_OnRedeployBalloonZiplineStart
global function ServerToClient_OnRedeployBalloonZiplineStop
#endif

global const string REDEPLOY_BALLOON_WEAPON_REF = "mp_ability_redeploy_balloon"

const int REDEPLOY_BALLOON_CLACKER_SKIN = 1
global const string REDEPLOY_BALLOON_INFLATABLE_SCRIPTNAME = "redeploy_balloon_inflatable"
global const string REDEPLOY_BALLOON_PING_NAME = "redeploy_balloon_tower"

const asset REDEPLOY_BALLOON_INFLATABLE_MODEL = $"mdl/props/evac_tower_balloon/evac_tower_balloon.rmdl"
const asset REDEPLOY_BALLOON_ROCKET_MODEL = $"mdl/props/evac_tower_rocket/evac_tower_rocket.rmdl"
const asset REDEPLOY_BALLOON_WEIGHT_MODEL = $"mdl/props/evac_tower_weight/evac_tower_weight.rmdl"

const asset REDEPLOY_BALLOON_LAUNCH_TRAIL_FX = $"P_evacB_launch"
const asset REDEPLOY_BALLOON_LAUNCH_FX = $"P_evacB_launch_engage"
const asset REDEPLOY_BALLOON_INFLATE_FX = $"P_evacB_airburst"
const asset REDEPLOY_BALLOON_DESTROYED_FX = $"P_evacB_destroy"
const asset REDEPLOY_BALLOON_WEIGHT_DESTROYED_FX = $"P_evacB_sys_exp"
const asset REDEPLOY_BALLOON_AR_DROP_FX = $"P_ar_evacB_point"
const string REDEPLOY_BALLOON_IMPACT_TABLE = "droppod_impact"

// Season 3 has no sounds for the evac tower. These are the closest ones it has.
const string REDEPLOY_BALLOON_SOUND_MARKER = "Survival_mobilerespawnbeacon_Marker"
const string REDEPLOY_BALLOON_SOUND_LAUNCH = "Survival_mobilerespawnbeacon_Launch"
const string REDEPLOY_BALLOON_SOUND_INFLATE = "Survival_mobilerespawnbeacon_Burst"
const string REDEPLOY_BALLOON_SOUND_LAND = "Survival_mobilerespawnbeacon_Impact_Default"
const string REDEPLOY_BALLOON_SOUND_DESTROYED = "Survival_mobilerespawnbeacon_Destruct_Final"

const asset REDEPLOY_BALLOON_ICON_MINIMAP = $"rui/hud/evac_tower/evac_tower_minimap"

const float REDEPLOY_BALLOON_HEIGHT = 3700.0
const int REDEPLOY_BALLOON_HEALTH = 1800
const float REDEPLOY_BALLOON_LIFETIME = 25.0
const float REDEPLOY_BALLOON_DAMAGE_TICK = 1.0
const int REDEPLOY_BALLOON_NO_AIRDROP_RADIUS = 500

const float REDEPLOY_BALLOON_THROW_VELOCITY = 1280.0
const float REDEPLOY_BALLOON_THROW_TRACE_TIME = 1.6

const float REDEPLOY_BALLOON_RISE_TIME = 3.85
const float REDEPLOY_BALLOON_RISE_ACCEL = 0.75
const float REDEPLOY_BALLOON_RISE_DECEL = 2.25
const float REDEPLOY_BALLOON_ZIPLINE_DROP_TIME = 1.15
const float REDEPLOY_BALLOON_ZIPLINE_SPEED_SCALE = 1.4
const int REDEPLOY_BALLOON_ZIPLINE_FADE_DISTANCE = 24000
const vector REDEPLOY_BALLOON_WEIGHT_BURY = <0, 0, -21>

const float REDEPLOY_BALLOON_SKYDIVE_RADIUS = 32.0
const float REDEPLOY_BALLOON_SKYDIVE_HALF_HEIGHT = 80.0

// The health meter shows at the bottom from close by, and at the top from far away when aiming.
const float REDEPLOY_BALLOON_METER_MIN_DISTANCE_SQR = 120.0 * 120.0
const float REDEPLOY_BALLOON_METER_MAX_DISTANCE_SQR = 4000.0 * 4000.0
const float REDEPLOY_BALLOON_METER_LONG_DISTANCE_SQR = 25000.0 * 25000.0

struct RedeployBalloonPlacementInfo
{
	vector origin
	vector angles
	bool   failed
	bool   hide
}

#if SERVER
struct RedeployBalloonData
{
	entity inflatable
	entity weight
	entity waypoint
	int    ridingCount
}
#endif

struct
{
	#if SERVER
		table<entity, RedeployBalloonData> balloonFromZipline
		table<entity, RedeployBalloonData> balloonFromInflatable
		table<entity, entity>              ridingZipline // By player
	#endif
} file


void function RedeployBalloon_Init()
{
	if ( !GadgetSlot_IsEnabled() )
		return

	SURVIVAL_Loot_RegisterConditionalCheck( REDEPLOY_BALLOON_WEAPON_REF, RedeployBalloon_ConditionalCheck )

	PrecacheModel( REDEPLOY_BALLOON_INFLATABLE_MODEL )
	PrecacheModel( REDEPLOY_BALLOON_ROCKET_MODEL )
	PrecacheModel( REDEPLOY_BALLOON_WEIGHT_MODEL )

	PrecacheParticleSystem( REDEPLOY_BALLOON_LAUNCH_TRAIL_FX )
	PrecacheParticleSystem( REDEPLOY_BALLOON_LAUNCH_FX )
	PrecacheParticleSystem( REDEPLOY_BALLOON_INFLATE_FX )
	PrecacheParticleSystem( REDEPLOY_BALLOON_DESTROYED_FX )
	PrecacheParticleSystem( REDEPLOY_BALLOON_WEIGHT_DESTROYED_FX )
	PrecacheParticleSystem( REDEPLOY_BALLOON_AR_DROP_FX )
	PrecacheImpactEffectTable( REDEPLOY_BALLOON_IMPACT_TABLE )

	#if CLIENT
		RegisterSignal( "RedeployBalloon_StopPlacement" )
		RegisterSignal( "RedeployBalloon_StopZipline" )

		AddCreateCallback( PLAYER_WAYPOINT_CLASSNAME, OnRedeployBalloonWaypointCreated )
		AddCallback_OnClientScriptInit( RedeployBalloon_RegisterMinimapPackage )
	#endif

	#if SERVER
		RegisterSignal( "RedeployBalloon_StopRiding" )

		AddCallback_ZiplineStart( RedeployBalloon_OnZiplineStart )
		AddCallback_ZiplineStop( RedeployBalloon_OnZiplineStop )
	#endif
}


bool function RedeployBalloon_ConditionalCheck( string ref, entity player )
{
	return false
}


void function OnWeaponActivate_redeploy_balloon( entity weapon )
{
	weapon.SetWeaponSkin( REDEPLOY_BALLOON_CLACKER_SKIN )

	#if CLIENT
		entity player = weapon.GetWeaponOwner()
		if ( player != GetLocalViewPlayer() )
			return

		RunUIScript( "CloseSurvivalInventoryMenu" )
		thread RedeployBalloon_Placement_Thread( weapon, player )
	#endif
}


void function OnWeaponDeactivate_redeploy_balloon( entity weapon )
{
	#if CLIENT
		entity player = weapon.GetWeaponOwner()
		if ( player == GetLocalViewPlayer() )
			player.Signal( "RedeployBalloon_StopPlacement" )
	#endif
}


var function OnWeaponPrimaryAttack_redeploy_balloon( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	RedeployBalloonPlacementInfo placementInfo = RedeployBalloon_GetPlacementInfo( player )

	if ( placementInfo.failed )
		return 0

	#if SERVER
		thread RedeployBalloon_Deploy( player, placementInfo.origin, placementInfo.angles )
		PlayerUsedOffhand( player, weapon, false, null, { pos = placementInfo.origin } )
		TryPlayWeaponBattleChatterLine( player, weapon )
	#else
		PlayerUsedOffhand( player, weapon )
		if ( player == GetLocalViewPlayer() )
			player.Signal( "RedeployBalloon_StopPlacement" )
	#endif

	return weapon.GetAmmoPerShot()
}


// The fire animation has an attack event. The call above did the work already, so this one uses no ammo.
var function OnWeaponPrimaryAttackAnimEvent_redeploy_balloon( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return 0
}


RedeployBalloonPlacementInfo function RedeployBalloon_GetPlacementInfo( entity player )
{
	const float MAX_UP_ANGLE = -20.0
	const float MAX_DOWN_ANGLE = 75.0
	const float MIN_DIST_SQR = 5184.0 // 72 units
	const vector BALLOON_MINS = <-230, -230, 100>
	const vector BALLOON_MAXS = <230, 230, 585>

	RedeployBalloonPlacementInfo info
	info.angles = ClampAngles( VectorToAngles( FlattenVector( player.GetViewVector() ) ) + <0, 180, 0> )

	vector eyeAngles = player.EyeAngles()
	float pitch      = CarePackage_PlacementEasing( GraphCapped( eyeAngles.x, MAX_UP_ANGLE, MAX_DOWN_ANGLE, 0, 1 ) )
	pitch = GraphCapped( pitch, 0, 1, MAX_UP_ANGLE, MAX_DOWN_ANGLE )

	vector throwVelocity     = AnglesToForward( <pitch, eyeAngles.y, eyeAngles.z> ) * REDEPLOY_BALLOON_THROW_VELOCITY
	GravityLandData landData = GetGravityLandData( player.EyePosition(), <0, 0, 0>, throwVelocity, REDEPLOY_BALLOON_THROW_TRACE_TIME, false )

	info.origin = landData.traceResults.endPos
	if ( !IsValid( landData.traceResults.hitEnt ) )
	{
		info.origin = landData.points.top()
		info.failed = true
	}

	if ( DistanceSqr( player.GetOrigin(), info.origin ) < MIN_DIST_SQR )
	{
		info.failed = true
		info.hide = true
	}

	// The balloon needs room at the top
	if ( !info.failed )
	{
		vector top              = info.origin + <0, 0, REDEPLOY_BALLOON_HEIGHT>
		TraceResults airResults = TraceHull( top, top + <0, 0, 1>, BALLOON_MINS, BALLOON_MAXS, [], TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		info.failed = airResults.startSolid || airResults.fraction < 1.0
	}

	if ( !info.failed && !VerifyAirdropPoint( info.origin, info.angles.y, true, player ) )
		info.failed = true

	return info
}


#if SERVER
void function RedeployBalloon_Deploy( entity owner, vector origin, vector angles )
{
	Assert( IsNewThread(), "Must be threaded off" )

	int team      = owner.GetTeam()
	vector topPos = origin + <0, 0, REDEPLOY_BALLOON_HEIGHT>

	// Keeps other things from the sky away
	entity traceBlocker = CreateTraceBlockerVolume( origin, REDEPLOY_BALLOON_NO_AIRDROP_RADIUS, false, CONTENTS_NOAIRDROP, TEAM_MILITIA, "redeploy_balloon_trace_blocker" )
	entity marker       = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( REDEPLOY_BALLOON_AR_DROP_FX ), origin, angles )
	EmitSoundAtPosition( TEAM_UNASSIGNED, origin, REDEPLOY_BALLOON_SOUND_MARKER, traceBlocker )

	OnThreadEnd(
		function() : ( traceBlocker, marker, origin )
		{
			if ( IsValid( traceBlocker ) )
				traceBlocker.Destroy()

			if ( IsValid( marker ) )
				marker.Destroy()

			StopSoundAtPosition( origin, REDEPLOY_BALLOON_SOUND_MARKER )
		}
	)

	waitthread RedeployBalloon_Rise( origin, topPos, angles )

	RedeployBalloonData balloon
	balloon.inflatable = CreateRedeployBalloonInflatable( IsValid( owner ) ? owner : null, team, topPos, angles )

	waitthread RedeployBalloon_Active( balloon, team, origin, topPos, marker )
}


void function RedeployBalloon_Rise( vector origin, vector topPos, vector angles )
{
	entity rocket = CreatePropDynamic( REDEPLOY_BALLOON_ROCKET_MODEL, origin, angles, SOLID_VPHYSICS, 10000 )
	rocket.Anim_Play( "evac_tower_idle" )
	entity mover  = CreateScriptMover( origin, angles )
	rocket.DisallowZiplines()
	rocket.DisableGrappleAttachment()
	rocket.DisableHibernation()
	rocket.SetParent( mover )

	EmitSoundOnEntity( rocket, REDEPLOY_BALLOON_SOUND_LAUNCH )
	CreateAirShake( origin, 12, 400, 0.75, 800 )

	entity trail = StartParticleEffectOnEntity_ReturnEntity( rocket, GetParticleSystemIndex( REDEPLOY_BALLOON_LAUNCH_TRAIL_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	trail.DisableHibernation()
	StartParticleEffectInWorld( GetParticleSystemIndex( REDEPLOY_BALLOON_LAUNCH_FX ), origin, angles )

	mover.NonPhysicsMoveTo( topPos, REDEPLOY_BALLOON_RISE_TIME, REDEPLOY_BALLOON_RISE_ACCEL, REDEPLOY_BALLOON_RISE_DECEL )
	wait REDEPLOY_BALLOON_RISE_TIME

	if ( IsValid( rocket ) )
	{
		StopSoundOnEntity( rocket, REDEPLOY_BALLOON_SOUND_LAUNCH )
		rocket.Destroy()
	}

	if ( IsValid( mover ) )
		mover.Destroy()
}


entity function CreateRedeployBalloonInflatable( entity owner, int team, vector origin, vector angles )
{
	entity inflatable = CreatePropScript( REDEPLOY_BALLOON_INFLATABLE_MODEL, origin, angles, SOLID_VPHYSICS )
	inflatable.SetScriptName( REDEPLOY_BALLOON_INFLATABLE_SCRIPTNAME )
	inflatable.DisableHibernation()
	inflatable.DisallowZiplines()
	inflatable.DisableGrappleAttachment()
	if ( owner != null )
		inflatable.SetOwner( owner )

	inflatable.SetMaxHealth( REDEPLOY_BALLOON_HEALTH )
	inflatable.SetHealth( REDEPLOY_BALLOON_HEALTH )
	inflatable.SetDamageNotifications( true )
	inflatable.SetDeathNotifications( true )
	inflatable.SetArmorType( ARMOR_TYPE_HEAVY )
	inflatable.SetTakeDamageType( DAMAGE_YES )
	inflatable.SetCanBeMeleed( true )
	inflatable.e.noOwnerFriendlyFire = false
	SetVisibleEntitiesInConeQueriableEnabled( inflatable, false )
	AddEntityCallback_OnPostDamaged( inflatable, RedeployBalloon_OnPostDamaged )

	StartParticleEffectInWorld( GetParticleSystemIndex( REDEPLOY_BALLOON_INFLATE_FX ), origin, angles )
	EmitSoundAtPosition( TEAM_UNASSIGNED, origin, REDEPLOY_BALLOON_SOUND_INFLATE, inflatable )
	CreateAirShake( origin, 12, 400, 0.5, 800 )
	inflatable.Anim_Play( "evac_balloon_deploy" )

	return inflatable
}


entity function CreateRedeployBalloonSkydiveTrigger( vector topPos )
{
	entity trigger = CreateEntity( "trigger_cylinder" )
	trigger.SetRadius( REDEPLOY_BALLOON_SKYDIVE_RADIUS )
	trigger.SetAboveHeight( REDEPLOY_BALLOON_SKYDIVE_HALF_HEIGHT )
	trigger.SetBelowHeight( REDEPLOY_BALLOON_SKYDIVE_HALF_HEIGHT )
	trigger.kv.triggerFilterNpc = "none"
	trigger.kv.triggerFilterPlayer = "all"
	trigger.kv.triggerFilterNonCharacter = 0
	trigger.SetOrigin( topPos - <0, 0, REDEPLOY_BALLOON_SKYDIVE_HALF_HEIGHT> )
	DispatchSpawn( trigger )
	ForcedSkydiveTriggerThink( trigger )

	return trigger
}


void function RedeployBalloon_Active( RedeployBalloonData balloon, int team, vector groundPos, vector topPos, entity marker )
{
	entity inflatable = balloon.inflatable
	inflatable.EndSignal( "OnDeath" )
	inflatable.EndSignal( "OnDestroy" )

	entity trigger = CreateRedeployBalloonSkydiveTrigger( topPos )

	// The end of the zipline falls down with the weight
	entity mover  = CreateScriptMover( topPos )
	entity weight = CreatePropDynamic( REDEPLOY_BALLOON_WEIGHT_MODEL, topPos, <0, 0, 0>, SOLID_VPHYSICS, 10000 )
	weight.SetScriptName( REDEPLOY_BALLOON_PING_NAME )
	weight.Anim_Play( "evac_tower_idle" )
	weight.DisallowZiplines()
	weight.DisableGrappleAttachment()
	weight.DisableHibernation()
	weight.SetParent( mover )
	balloon.weight = weight

	entity ziplineStart = CreateEntity( "zipline" )
	ziplineStart.SetScriptName( REDEPLOY_BALLOON_PING_NAME )
	ziplineStart.kv.Material = "cable/zipline.vmt"
	ziplineStart.kv.ZiplineAutoDetachDistance = "0"
	ziplineStart.kv._zipline_rest_point_0 = topPos.x + " " + topPos.y + " " + topPos.z
	ziplineStart.kv._zipline_rest_point_1 = groundPos.x + " " + groundPos.y + " " + groundPos.z
	ziplineStart.kv.ZiplineVertical = true
	ziplineStart.kv.ZiplinePreserveVelocity = true
	ziplineStart.kv.ZiplinePushOffInDirectionX = false
	ziplineStart.kv.ZiplineSpeedScale = REDEPLOY_BALLOON_ZIPLINE_SPEED_SCALE
	ziplineStart.kv.ZiplineFadeDistance = REDEPLOY_BALLOON_ZIPLINE_FADE_DISTANCE
	ziplineStart.kv.ZiplineVersion = "3"
	ziplineStart.SetOrigin( topPos )
	ziplineStart.Zipline_DisableResting()

	entity ziplineEnd = CreateEntity( "zipline_end" )
	ziplineEnd.SetScriptName( REDEPLOY_BALLOON_PING_NAME )
	ziplineEnd.kv.ZiplineAutoDetachDistance = "0"
	ziplineEnd.kv.ZiplineFadeDistance = REDEPLOY_BALLOON_ZIPLINE_FADE_DISTANCE
	ziplineEnd.SetOrigin( topPos - <0, 0, 0.1> ) // The game crashes when both ends are at the same place
	ziplineStart.LinkToEnt( ziplineEnd )

	DispatchSpawn( ziplineStart )
	DispatchSpawn( ziplineEnd )
	ziplineStart.Zipline_Disable()
	ziplineEnd.SetOrigin( topPos + <0, 0, 60> )
	ziplineEnd.SetParent( mover )

	entity waypoint = CreatePlayerWaypoint( eWaypoint.REDEPLOY_BALLOON_LIFE )
	waypoint.SetOrigin( topPos + <0, 0, 35> )
	waypoint.SetWaypointFloat( 0, float( REDEPLOY_BALLOON_HEALTH ) )
	waypoint.SetWaypointFloat( 1, float( REDEPLOY_BALLOON_HEALTH ) )
	waypoint.SetWaypointInt( 0, 0 )
	waypoint.SetParent( inflatable )
	SetTeam( waypoint, team )
	balloon.waypoint = waypoint

	entity minimapObj = CreatePropScript( $"mdl/dev/empty_model.rmdl", topPos )
	SetTeam( minimapObj, team )
	minimapObj.DisableHibernation()
	minimapObj.Minimap_SetCustomState( eMinimapObject_prop_script.REDEPLOY_BALLOON )
	minimapObj.Minimap_SetAlignUpright( true )
	minimapObj.Minimap_SetZOrder( MINIMAP_Z_OBJECT )
	minimapObj.Minimap_AlwaysShow( team, null )

	file.balloonFromZipline[ziplineStart] <- balloon
	file.balloonFromInflatable[inflatable] <- balloon
	RedeployBalloon_UpdateColor( balloon )

	OnThreadEnd(
		function() : ( balloon, inflatable, trigger, mover, weight, ziplineStart, ziplineEnd, waypoint, minimapObj, topPos, groundPos )
		{
			StartParticleEffectInWorld( GetParticleSystemIndex( REDEPLOY_BALLOON_DESTROYED_FX ), topPos, <0, 0, 0> )
			EmitSoundAtPosition( TEAM_UNASSIGNED, topPos, REDEPLOY_BALLOON_SOUND_DESTROYED, waypoint )
			StartParticleEffectInWorld( GetParticleSystemIndex( REDEPLOY_BALLOON_WEIGHT_DESTROYED_FX ), groundPos, <0, 0, 0> )

			delete file.balloonFromZipline[ziplineStart]
			delete file.balloonFromInflatable[inflatable]

			foreach ( entity ent in [ trigger, ziplineStart, ziplineEnd, weight, mover, waypoint, minimapObj, inflatable ] )
			{
				if ( IsValid( ent ) )
					ent.Destroy()
			}
		}
	)

	mover.NonPhysicsMoveTo( groundPos + REDEPLOY_BALLOON_WEIGHT_BURY, REDEPLOY_BALLOON_ZIPLINE_DROP_TIME, 0.0, 0.0 )
	wait REDEPLOY_BALLOON_ZIPLINE_DROP_TIME

	PlayImpactFXTable( groundPos, weight, REDEPLOY_BALLOON_IMPACT_TABLE )
	EmitSoundAtPosition( TEAM_UNASSIGNED, groundPos, REDEPLOY_BALLOON_SOUND_LAND, weight )
	CreateAirShake( groundPos, 8, 50, 0.5, 800 )
	RedeployBalloon_PushPlayersFromWeight( groundPos )
	if ( IsValid( marker ) )
		marker.Destroy()

	wait 0.1

	waypoint.SetWaypointInt( 0, 1 )
	ziplineStart.Zipline_Enable()
	ziplineEnd.ClearParent()
	weight.ClearParent()
	weight.SetOrigin( groundPos + REDEPLOY_BALLOON_WEIGHT_BURY )
	mover.Destroy()

	int damagePerTick = int( ceil( REDEPLOY_BALLOON_HEALTH * REDEPLOY_BALLOON_DAMAGE_TICK / REDEPLOY_BALLOON_LIFETIME ) )
	while ( true )
	{
		wait REDEPLOY_BALLOON_DAMAGE_TICK

		int health = inflatable.GetHealth() - damagePerTick
		if ( health <= 0 )
			break

		inflatable.SetHealth( health )
		RedeployBalloon_UpdateHealth( balloon, health )
	}

	// Time is up, but let everybody who is on the way up finish the ride.
	inflatable.SetHealth( 1 )
	RedeployBalloon_UpdateHealth( balloon, 1 )
	while ( balloon.ridingCount > 0 )
		WaitFrame()
}


void function RedeployBalloon_PushPlayersFromWeight( vector origin )
{
	foreach ( player in GetPlayerArray_Alive() )
	{
		vector toPlayer = player.GetOrigin() - origin
		if ( toPlayer.z < -32 || toPlayer.z > 128 || Length2D( toPlayer ) > 40 )
			continue

		vector pushDir = Normalize( <toPlayer.x, toPlayer.y, 0> )
		if ( Length( pushDir ) < 0.5 )
			pushDir = <1, 0, 0>

		player.SetVelocity( pushDir * 180 + <0, 0, 100> )
	}
}


void function RedeployBalloon_UpdateHealth( RedeployBalloonData balloon, int health )
{
	if ( IsValid( balloon.waypoint ) )
		balloon.waypoint.SetWaypointFloat( 0, float( health ) )

	RedeployBalloon_UpdateColor( balloon )
}


void function RedeployBalloon_UpdateColor( RedeployBalloonData balloon )
{
	if ( !IsValid( balloon.inflatable ) || !IsValid( balloon.weight ) )
		return

	float healthFrac = float( balloon.inflatable.GetHealth() ) / float( REDEPLOY_BALLOON_HEALTH )
	string color     = "55 196 228"
	if ( healthFrac <= 0.33 )
		color = "250 28 31"
	else if ( healthFrac < 0.66 )
		color = "255 163 31"

	balloon.inflatable.kv.rendercolor = color
	balloon.weight.kv.rendercolor = color
}


void function RedeployBalloon_OnPostDamaged( entity inflatable, var damageInfo )
{
	if ( !( inflatable in file.balloonFromInflatable ) )
		return

	RedeployBalloonData balloon = file.balloonFromInflatable[inflatable]
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	int healthLeft  = maxint( 0, int( inflatable.GetHealth() - DamageInfo_GetDamage( damageInfo ) ) )

	if ( IsValid( attacker ) && attacker.IsPlayer() )
	{
		attacker.NotifyDidDamage( inflatable, 0,
			DamageInfo_GetDamagePosition( damageInfo ),
			DamageInfo_GetCustomDamageType( damageInfo ),
			DamageInfo_GetDamage( damageInfo ),
			DamageInfo_GetDamageFlags( damageInfo ) | DAMAGEFLAG_VICTIM_HAS_VORTEX,
			DamageInfo_GetHitGroup( damageInfo ),
			DamageInfo_GetWeapon( damageInfo ),
			DamageInfo_GetDistFromAttackOrigin( damageInfo ) )
	}

	if ( IsValid( balloon.waypoint ) )
		balloon.waypoint.SetWaypointGametime( 3, Time() )

	RedeployBalloon_UpdateHealth( balloon, healthLeft )
}


void function RedeployBalloon_OnZiplineStart( entity player, entity zipline )
{
	if ( !( zipline in file.balloonFromZipline ) || player in file.ridingZipline )
		return

	RedeployBalloonData balloon = file.balloonFromZipline[zipline]
	balloon.ridingCount++
	file.ridingZipline[player] <- zipline
	thread RedeployBalloon_TrackRider_Thread( player, balloon )

	Remote_CallFunction_Replay( player, "ServerToClient_OnRedeployBalloonZiplineStart", balloon.waypoint )
}


void function RedeployBalloon_OnZiplineStop( entity player )
{
	if ( player in file.ridingZipline )
		player.Signal( "RedeployBalloon_StopRiding" )
}


void function RedeployBalloon_TrackRider_Thread( entity player, RedeployBalloonData balloon )
{
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )

	OnThreadEnd(
		function() : ( player, balloon )
		{
			balloon.ridingCount--
			delete file.ridingZipline[player]

			if ( IsValid( player ) )
				Remote_CallFunction_Replay( player, "ServerToClient_OnRedeployBalloonZiplineStop" )
		}
	)

	player.WaitSignal( "RedeployBalloon_StopRiding" )
}
#endif


#if CLIENT
void function RedeployBalloon_Placement_Thread( entity weapon, entity player )
{
	player.Signal( "RedeployBalloon_StopPlacement" )
	weapon.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "RedeployBalloon_StopPlacement" )

	entity proxy = CreateClientSidePropDynamic( <0, 0, 0>, <0, 0, 0>, REDEPLOY_BALLOON_ROCKET_MODEL )
	proxy.Anim_Play( "evac_tower_idle" )
	proxy.kv.renderamt = 255
	proxy.kv.rendermode = 3
	proxy.kv.rendercolor = "255 255 255 255"
	proxy.EnableRenderAlways()

	string[1] shownHint = [""]

	OnThreadEnd(
		function() : ( proxy, shownHint )
		{
			if ( IsValid( proxy ) )
				proxy.Destroy()

			if ( shownHint[0] != "" )
				HidePlayerHint( shownHint[0] )
		}
	)

	while ( true )
	{
		RedeployBalloonPlacementInfo info = RedeployBalloon_GetPlacementInfo( player )

		proxy.SetOrigin( info.origin )
		proxy.SetAngles( info.angles )

		if ( info.failed )
			DeployableModelInvalidHighlight( proxy )
		else
			DeployableModelHighlight( proxy )

		if ( info.hide )
			proxy.Hide()
		else
			proxy.Show()

		string hint = info.failed ? "#REDEPLOY_BALLOON_INVALID_PLACEMENT" : "#REDEPLOY_BALLOON_USE_PROMPT"
		if ( hint != shownHint[0] )
		{
			if ( shownHint[0] != "" )
				HidePlayerHint( shownHint[0] )

			AddPlayerHint( 60.0, 0, $"", hint )
			shownHint[0] = hint
		}

		WaitFrame()
	}
}


void function OnRedeployBalloonWaypointCreated( entity wp )
{
	if ( wp.GetWaypointType() == eWaypoint.REDEPLOY_BALLOON_LIFE )
		thread RedeployBalloon_Meters_Thread( wp )
}


var function CreateRedeployBalloonMeter( entity wp, entity player, vector offset )
{
	var rui = CreateCockpitPostFXRui( $"ui/redeploy_balloon_hp_meter_cockpit.rpak", 1 )
	RuiTrackFloat3( rui, "playerAngles", player, RUI_TRACK_EYEANGLES_FOLLOW )
	RuiTrackFloat3( rui, "worldPos", wp, RUI_TRACK_ABSORIGIN_FOLLOW )
	RuiSetFloat3( rui, "offset", offset )
	RuiTrackFloat( rui, "curHP", wp, RUI_TRACK_WAYPOINT_FLOAT, 0 )
	RuiTrackFloat( rui, "maxHP", wp, RUI_TRACK_WAYPOINT_FLOAT, 1 )
	RuiTrackGameTime( rui, "playerDamage", wp, RUI_TRACK_WAYPOINT_GAMETIME, 3 )
	RuiSetBool( rui, "isVisible", false )

	return rui
}


bool function CanSeeRedeployBalloonPoint( entity player, entity wp, vector point )
{
	TraceResults results = TraceLine( player.EyePosition(), point, [ player, wp.GetParent() ], TRACE_MASK_VISIBLE, TRACE_COLLISION_GROUP_NONE )
	return results.fraction > 0.95
}


void function RedeployBalloon_Meters_Thread( entity wp )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	wp.SetDoDestroyCallback( true )
	wp.EndSignal( "OnDestroy" )

	var bottomRui = CreateRedeployBalloonMeter( wp, player, <0, 0, -REDEPLOY_BALLOON_HEIGHT> )
	var topRui    = CreateRedeployBalloonMeter( wp, player, <0, 0, 200> )
	RuiSetBool( topRui, "hideIcon", true )
	RuiSetBool( topRui, "useTight", true )

	OnThreadEnd(
		function() : ( bottomRui, topRui )
		{
			RuiDestroy( bottomRui )
			RuiDestroy( topRui )
		}
	)

	while ( true )
	{
		bool showBottom = false
		bool showTop    = false

		player = GetLocalViewPlayer()
		if ( IsValid( player ) && IsValid( wp.GetParent() ) )
		{
			float distSqr = Distance2DSqr( player.EyePosition(), wp.GetOrigin() )
			bool isNear   = distSqr > REDEPLOY_BALLOON_METER_MIN_DISTANCE_SQR && distSqr < REDEPLOY_BALLOON_METER_MAX_DISTANCE_SQR

			// Enemies only see the bottom one when nothing is in the way
			if ( isNear && wp.GetWaypointInt( 0 ) == 1 )
				showBottom = IsFriendlyTeam( wp.GetTeam(), player.GetTeam() ) || CanSeeRedeployBalloonPoint( player, wp, wp.GetOrigin() - <0, 0, REDEPLOY_BALLOON_HEIGHT> )

			if ( isNear || ( distSqr < REDEPLOY_BALLOON_METER_LONG_DISTANCE_SQR && PlayerIsInADS( player ) ) )
				showTop = CanSeeRedeployBalloonPoint( player, wp, wp.GetOrigin() )
		}

		RuiSetBool( bottomRui, "isVisible", showBottom )
		RuiSetBool( topRui, "isVisible", showTop )

		WaitFrame()
	}
}


void function ServerToClient_OnRedeployBalloonZiplineStart( entity waypoint )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( waypoint ) || player != GetLocalClientPlayer() )
		return

	thread RedeployBalloon_ZiplineHud_Thread( player, waypoint )
}


void function ServerToClient_OnRedeployBalloonZiplineStop()
{
	if ( IsValid( GetLocalClientPlayer() ) )
		GetLocalClientPlayer().Signal( "RedeployBalloon_StopZipline" )
}


void function RedeployBalloon_ZiplineHud_Thread( entity player, entity waypoint )
{
	player.Signal( "RedeployBalloon_StopZipline" )
	player.EndSignal( "RedeployBalloon_StopZipline" )
	player.EndSignal( "OnDestroy" )
	waypoint.EndSignal( "OnDestroy" )

	var rui = CreateCockpitPostFXRui( $"ui/redeploy_balloon_hp_status.rpak", HUD_Z_BASE )
	RuiTrackFloat( rui, "curHP", waypoint, RUI_TRACK_WAYPOINT_FLOAT, 0 )
	RuiTrackFloat( rui, "maxHP", waypoint, RUI_TRACK_WAYPOINT_FLOAT, 1 )
	RuiTrackGameTime( rui, "playerDamage", waypoint, RUI_TRACK_WAYPOINT_GAMETIME, 3 )

	OnThreadEnd(
		function() : ( rui )
		{
			RuiDestroyIfAlive( rui )
		}
	)

	WaitForever()
}


void function RedeployBalloon_RegisterMinimapPackage( entity player )
{
	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.REDEPLOY_BALLOON, MINIMAP_OBJECT_RUI, MinimapPackage_RedeployBalloon, FULLMAP_OBJECT_RUI, MinimapPackage_RedeployBalloon )
}


void function MinimapPackage_RedeployBalloon( entity ent, var rui )
{
	RuiSetImage( rui, "defaultIcon", REDEPLOY_BALLOON_ICON_MINIMAP )
	RuiSetImage( rui, "clampedDefaultIcon", REDEPLOY_BALLOON_ICON_MINIMAP )
	RuiSetBool( rui, "useTeamColor", false )
}
#endif
