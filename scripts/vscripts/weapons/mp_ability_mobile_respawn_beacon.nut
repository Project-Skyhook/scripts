// Mobile respawn beacon: calls down a respawn beacon that works once.

global function MobileRespawnBeacon_Init
global function OnWeaponActivate_mobile_respawn
global function OnWeaponDeactivate_mobile_respawn
global function OnWeaponPrimaryAttack_mobile_respawn
global function OnWeaponPrimaryAttackAnimEvent_mobile_respawn

#if SERVER
global function RespawnBeacon_SpawnMobileBeacon
global function MobileRespawnBeacon_OnStartUse
global function MobileRespawnBeacon_OnStopUse
global function MobileRespawnBeacon_PlayDestruction
#endif

global const string MOBILE_RESPAWN_BEACON_WEAPON_REF = "mp_ability_mobile_respawn_beacon"
global const string MOBILE_RESPAWN_BEACON_TARGETNAME = "respawn_chamber_mobile"
global const asset MOBILE_RESPAWN_BEACON_ICON = $"rui/hud/gametype_icons/survival/mobile_respawn_beacon_icon"
global const float MOBILE_RESPAWN_BEACON_USE_TIME = 7.0

const asset MOBILE_RESPAWN_BEACON_MODEL = $"mdl/props/mobile_respawn_beacon/mobile_respawn_beacon_animated.rmdl"

const asset MOBILE_RESPAWN_BEACON_HOLO_FX = $"P_mrb_holo"
const asset MOBILE_RESPAWN_BEACON_AR_DROP_POINT_FX = $"P_mrb_ar_drop_point"
const asset MOBILE_RESPAWN_BEACON_AB_FX = $"P_mrb_afterburner"
const asset MOBILE_RESPAWN_BEACON_AB_LIGHTS_FX = $"P_mrb_ab_lights"
const asset MOBILE_RESPAWN_BEACON_COUNTDOWN_PULSE_FX = $"P_mrb_countdown_pulse"
const asset MOBILE_RESPAWN_BEACON_SMOKE_TRAIL_FX = $"P_mrb_trail_smoke_linger"

const string MOBILE_RESPAWN_BEACON_IMPACT_TABLE = "droppod_impact"
const string MOBILE_RESPAWN_BEACON_DUST_TABLE = "dropship_dust"

const float MOBILE_RESPAWN_BEACON_TIME_TO_LAND = 16.0
const float MOBILE_RESPAWN_BEACON_COLLISION_TIME = 2.1 // Before the end of the landing animation
const float MOBILE_RESPAWN_BEACON_CRUSH_RADIUS = 25.0
const float MOBILE_RESPAWN_BEACON_PUSH_RADIUS = 100.0
const int MOBILE_RESPAWN_BEACON_BAD_AIRSPACE_RADIUS = 150
const float MOBILE_RESPAWN_BEACON_SLOPE_LIMIT = 0.3 // Steeper ground gets the landing for slopes

struct
{
	#if SERVER
		table<entity, vector> savedSlopeNormal
		table<entity, entity> countdownPulseFX
	#endif
} file


void function MobileRespawnBeacon_Init()
{
	if ( !GadgetSlot_IsEnabled() )
		return

	SURVIVAL_Loot_RegisterConditionalCheck( MOBILE_RESPAWN_BEACON_WEAPON_REF, MobileRespawn_ConditionalCheck )

	PrecacheModel( MOBILE_RESPAWN_BEACON_MODEL )

	PrecacheParticleSystem( MOBILE_RESPAWN_BEACON_HOLO_FX )
	PrecacheParticleSystem( MOBILE_RESPAWN_BEACON_AR_DROP_POINT_FX )
	PrecacheParticleSystem( MOBILE_RESPAWN_BEACON_AB_FX )
	PrecacheParticleSystem( MOBILE_RESPAWN_BEACON_AB_LIGHTS_FX )
	PrecacheParticleSystem( MOBILE_RESPAWN_BEACON_COUNTDOWN_PULSE_FX )
	PrecacheParticleSystem( MOBILE_RESPAWN_BEACON_SMOKE_TRAIL_FX )
	PrecacheImpactEffectTable( MOBILE_RESPAWN_BEACON_IMPACT_TABLE )
	PrecacheImpactEffectTable( MOBILE_RESPAWN_BEACON_DUST_TABLE )

	RegisterSignal( "MobileBeaconLanded" )
	#if CLIENT
		RegisterSignal( "MobileRespawnPlacement" )
	#endif
}


bool function MobileRespawn_ConditionalCheck( string ref, entity player )
{
	return false
}


void function OnWeaponActivate_mobile_respawn( entity weapon )
{
	#if CLIENT
		entity player = weapon.GetWeaponOwner()
		if ( player != GetLocalViewPlayer() )
			return

		RunUIScript( "CloseSurvivalInventoryMenu" )
		thread MobileRespawnPlacement( weapon, player )
	#endif
}


void function OnWeaponDeactivate_mobile_respawn( entity weapon )
{
	#if CLIENT
		entity player = weapon.GetWeaponOwner()
		if ( player == GetLocalViewPlayer() )
			player.Signal( "MobileRespawnPlacement" )
	#endif
}


var function OnWeaponPrimaryAttack_mobile_respawn( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	CarePackagePlacementInfo placementInfo = GetCarePackagePlacementInfo( player )

	if ( placementInfo.failed )
		return 0

	#if SERVER
		thread RespawnBeacon_SpawnMobileBeacon( placementInfo.origin, placementInfo.angles, placementInfo.surfaceNormal, player )
		PlayerUsedOffhand( player, weapon, false, null, { pos = placementInfo.origin } )
		TryPlayWeaponBattleChatterLine( player, weapon )
	#else
		PlayerUsedOffhand( player, weapon )
		if ( player == GetLocalViewPlayer() )
			player.Signal( "MobileRespawnPlacement" )
	#endif

	return weapon.GetAmmoPerShot()
}


// The fire animation has an attack event. The call above did the work already, so this one uses no ammo.
var function OnWeaponPrimaryAttackAnimEvent_mobile_respawn( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return 0
}


#if CLIENT
void function MobileRespawnPlacement( entity weapon, entity player )
{
	player.Signal( "MobileRespawnPlacement" )
	weapon.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "MobileRespawnPlacement" )

	entity proxy = CreateClientSidePropDynamic( <0, 0, 0>, <0, 0, 0>, MOBILE_RESPAWN_BEACON_MODEL )
	proxy.kv.renderamt = 255
	proxy.kv.rendermode = 3
	proxy.kv.rendercolor = "255 255 255 255"
	proxy.Anim_Play( "mobile_respawn_beacon_idle" ) // The model is not drawn without an animation
	proxy.EnableRenderAlways()

	OnThreadEnd(
		function() : ( proxy )
		{
			if ( IsValid( proxy ) )
				proxy.Destroy()

			HidePlayerHint( "#MOBILE_RESPAWN_HINT" )
		}
	)

	AddPlayerHint( 3.0, 0.25, $"", "#MOBILE_RESPAWN_HINT" )

	while ( true )
	{
		CarePackagePlacementInfo placementInfo = GetCarePackagePlacementInfo( player )

		proxy.SetOrigin( placementInfo.origin )
		proxy.SetAngles( placementInfo.angles )

		if ( placementInfo.failed )
			DeployableModelInvalidHighlight( proxy )
		else
			DeployableModelHighlight( proxy )

		if ( placementInfo.hide )
			proxy.Hide()
		else
			proxy.Show()

		WaitFrame()
	}
}
#endif


#if SERVER
entity function CreateMobileBeacon( vector origin, vector angles, string targetName )
{
	entity beacon = CreatePropScript_NoDispatchSpawn( MOBILE_RESPAWN_BEACON_MODEL, origin, angles, 6 )
	SetTargetName( beacon, targetName )
	beacon.SetCanBeMeleed( false )
	DispatchSpawn( beacon )

	return beacon
}


void function RespawnBeacon_SpawnMobileBeacon( vector origin, vector angles, vector surfaceNormal, entity owner )
{
	int team        = owner.GetTeam()
	bool isOnSlope  = fabs( surfaceNormal.x ) + fabs( surfaceNormal.y ) > MOBILE_RESPAWN_BEACON_SLOPE_LIMIT
	string landAnim = isOnSlope ? "mobile_respawn_beacon_slope_land" : "mobile_respawn_beacon_land"
	string idleAnim = isOnSlope ? "mobile_respawn_beacon_slope_idle" : "mobile_respawn_beacon_idle"

	// The beacon that falls is only for show, players get to use the one that is created after the landing.
	entity falling = CreatePropDynamic( MOBILE_RESPAWN_BEACON_MODEL, origin + <0, 0, 20000>, angles, 6 )
	entity mover   = CreateScriptMover( falling.GetOrigin(), angles )
	falling.SetParent( mover )
	falling.Anim_PlayOnly( "mobile_respawn_beacon_closed" )
	falling.SetCollisionAllowed( false )
	falling.DisableHibernation()
	SetTeam( falling, team )

	entity marker = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( MOBILE_RESPAWN_BEACON_AR_DROP_POINT_FX ), origin, angles )

	EmitSoundAtPosition( TEAM_UNASSIGNED, origin, "Survival_mobilerespawnbeacon_Marker", falling )
	EmitSoundOnEntity( mover, "Survival_mobilerespawnbeacon_Launch" )
	EmitSoundOnEntity( mover, "Survival_mobilerespawnbeacon_Incoming" )

	CreateAirdropBadPlace( falling, origin, MOBILE_RESPAWN_BEACON_BAD_AIRSPACE_RADIUS, MOBILE_RESPAWN_BEACON_TIME_TO_LAND )

	float landDuration = falling.GetSequenceDuration( landAnim )
	float fallTime     = MOBILE_RESPAWN_BEACON_TIME_TO_LAND - landDuration

	mover.NonPhysicsMoveTo( origin, fallTime, 0.0, 0.0 )
	thread MobileBeacon_FallFX_Thread( falling, origin, fallTime )
	wait fallTime

	thread MobileBeacon_PushAway_Thread( falling, origin )
	thread MobileBeacon_LandFX_Thread( falling, origin, landDuration )
	falling.Anim_Play( landAnim )
	StopSoundOnEntity( mover, "Survival_mobilerespawnbeacon_Incoming" )
	EmitSoundOnEntity( mover, "Survival_mobilerespawnbeacon_Burst" )

	wait landDuration - MOBILE_RESPAWN_BEACON_COLLISION_TIME

	MobileBeacon_CrushPlayers( falling, owner, origin )
	falling.SetCollisionAllowed( true )
	falling.Signal( "MobileBeaconLanded" )
	StopSoundAtPosition( origin, "Survival_mobilerespawnbeacon_Marker" )
	if ( IsValid( marker ) )
	{
		EffectStop( marker )
		marker.Destroy()
	}

	wait MOBILE_RESPAWN_BEACON_COLLISION_TIME

	entity beacon = CreateMobileBeacon( origin, angles, MOBILE_RESPAWN_BEACON_TARGETNAME )
	SetTeam( beacon, team )
	beacon.Anim_PlayOnly( idleAnim )
	if ( isOnSlope )
		file.savedSlopeNormal[beacon] <- surfaceNormal

	StartParticleEffectOnEntityWithPos_ReturnEntity( beacon, GetParticleSystemIndex( MOBILE_RESPAWN_BEACON_HOLO_FX ), FX_PATTACH_POINT_FOLLOW_NOROTATE, beacon.LookupAttachment( "HOLO" ), <0, 0, 0>, <-90, 0, 0> )
	EmitSoundOnEntity( beacon, "Survival_mobilerespawnbeacon_Startup" )

	falling.Destroy()
	mover.Destroy()
}


void function MobileBeacon_FallFX_Thread( entity beacon, vector origin, float fallTime )
{
	beacon.EndSignal( "OnDestroy" )

	wait 0.2

	entity smoke = StartParticleEffectOnEntityWithPos_ReturnEntity( beacon, GetParticleSystemIndex( MOBILE_RESPAWN_BEACON_SMOKE_TRAIL_FX ), FX_PATTACH_POINT_FOLLOW_NOROTATE, beacon.LookupAttachment( "BASE" ), <0, 0, 0>, <0, 0, 0> )

	wait fallTime - 0.6

	PlayImpactFXTable( origin, beacon, MOBILE_RESPAWN_BEACON_DUST_TABLE )
	EmitSoundOnEntity( beacon, "Survival_mobilerespawnbeacon_Jetwash" )

	wait 0.2

	array<entity> thrusters
	for ( int i = 1; i <= 4; i++ )
		thrusters.append( StartParticleEffectOnEntityWithPos_ReturnEntity( beacon, GetParticleSystemIndex( MOBILE_RESPAWN_BEACON_AB_FX ), FX_PATTACH_POINT_FOLLOW_NOROTATE, beacon.LookupAttachment( "THRUSTER_" + i ), <0, 0, 0>, <90, 0, 0> ) )

	thrusters.append( StartParticleEffectOnEntityWithPos_ReturnEntity( beacon, GetParticleSystemIndex( MOBILE_RESPAWN_BEACON_AB_LIGHTS_FX ), FX_PATTACH_POINT_FOLLOW_NOROTATE, beacon.LookupAttachment( "BASE" ), <0, 0, 0>, <90, 0, 0> ) )
	EffectStop( smoke )

	wait 1.5

	foreach ( fx in thrusters )
	{
		if ( IsValid( fx ) )
			EffectStop( fx )
	}
}


void function MobileBeacon_LandFX_Thread( entity beacon, vector origin, float landDuration )
{
	beacon.EndSignal( "OnDestroy" )

	wait landDuration - 2.2

	PlayImpactFXTable( origin, beacon, MOBILE_RESPAWN_BEACON_IMPACT_TABLE )
	EmitSoundAtPosition( TEAM_UNASSIGNED, origin, "Survival_mobilerespawnbeacon_Impact_Default", beacon )
	CreateAirShake( origin, 8, 150, 1.0, 4000 )
}


void function MobileBeacon_PushAway_Thread( entity beacon, vector origin )
{
	beacon.EndSignal( "OnDestroy" )
	beacon.EndSignal( "MobileBeaconLanded" )

	while ( true )
	{
		foreach ( player in GetPlayerArray_Alive() )
		{
			vector toPlayer = player.GetOrigin() - origin
			if ( toPlayer.z < -16 || toPlayer.z > 256 || Length2D( toPlayer ) > MOBILE_RESPAWN_BEACON_PUSH_RADIUS )
				continue

			vector pushDir = Normalize( <toPlayer.x, toPlayer.y, 0> )
			if ( Length( pushDir ) < 0.5 )
				pushDir = <1, 0, 0>

			player.SetVelocity( pushDir * 200 )
		}

		WaitFrame()
	}
}


void function MobileBeacon_CrushPlayers( entity beacon, entity owner, vector origin )
{
	foreach ( player in GetPlayerArray_Alive() )
	{
		vector toPlayer = player.GetOrigin() - origin
		if ( toPlayer.z < -16 || toPlayer.z > 128 || Length2D( toPlayer ) > MOBILE_RESPAWN_BEACON_CRUSH_RADIUS )
			continue

		player.Die( IsValid( owner ) ? owner : beacon, beacon, { damageSourceId = eDamageSourceId.crushed, scriptType = DF_BYPASS_SHIELD | DF_SKIPS_DOOMED_STATE, damageType = DMG_CRUSH } )
	}
}


void function MobileRespawnBeacon_OnStartUse( entity beacon )
{
	file.countdownPulseFX[beacon] <- StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( MOBILE_RESPAWN_BEACON_COUNTDOWN_PULSE_FX ), beacon.GetOrigin(), <-90, 0, 0> )
	EmitSoundOnEntity( beacon, "Survival_mobilerespawnbeacon_Linking_Loop" )
}


void function MobileRespawnBeacon_OnStopUse( entity beacon )
{
	if ( !( beacon in file.countdownPulseFX ) )
		return

	entity fx = file.countdownPulseFX[beacon]
	if ( IsValid( fx ) )
	{
		EffectStop( fx )
		fx.Destroy()
	}
	delete file.countdownPulseFX[beacon]

	if ( IsValid( beacon ) )
		StopSoundOnEntity( beacon, "Survival_mobilerespawnbeacon_Linking_Loop" )
}


// The beacon works once. Puts a prop in its place that plays the end animation, the caller destroys the beacon.
void function MobileRespawnBeacon_PlayDestruction( entity beacon )
{
	bool isOnSlope = beacon in file.savedSlopeNormal
	string anim    = isOnSlope ? "mobile_respawn_beacon_slope_destruction" : "mobile_respawn_beacon_destruction"
	entity wreck   = CreateMobileBeacon( beacon.GetOrigin(), beacon.GetAngles(), "" )
	entity mover

	if ( isOnSlope )
	{
		vector surfaceNormal = file.savedSlopeNormal[beacon]
		delete file.savedSlopeNormal[beacon]

		mover = CreateScriptMover( beacon.GetOrigin(), beacon.GetAngles() )
		wreck.SetParent( mover )
		mover.NonPhysicsRotateTo( AnglesOnSurface( surfaceNormal, Normalize( surfaceNormal - <0, 0, 1> ) ), 0.25, 0, 0 )
	}

	thread MobileBeacon_Destruction_Thread( wreck, mover, anim )
}


void function MobileBeacon_Destruction_Thread( entity wreck, entity mover, string anim )
{
	wreck.EndSignal( "OnDestroy" )

	OnThreadEnd(
		function() : ( mover )
		{
			if ( IsValid( mover ) )
				mover.Destroy()
		}
	)

	wreck.Anim_PlayOnly( anim )
	wait wreck.GetSequenceDuration( anim )

	wreck.ClearParent()
	wreck.Dissolve( ENTITY_DISSOLVE_CORE, <0, 0, 0>, 200 )
}
#endif
