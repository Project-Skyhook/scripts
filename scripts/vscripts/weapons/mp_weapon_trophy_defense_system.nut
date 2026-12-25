//=========================================================
//	mp_weapon_trophy_defense_system.nut
//=========================================================

untyped

global function MpWeaponTrophy_Init
global function OnWeaponAttemptOffhandSwitch_weapon_trophy_defense_system

global function OnWeaponActivate_weapon_trophy_defense_system
global function OnWeaponDeactivate_weapon_trophy_defense_system
global function OnWeaponPrimaryAttack_weapon_trophy_defense_system

#if CLIENT
global function SCB_WattsonRechargeHint
#endif

// FX
const asset TROPHY_START_FX = $"P_wpn_trophy_loop_st"
const asset TROPHY_ELECTRICITY_FX = $"P_wpn_trophy_loop_1"
const asset TROPHY_INTERCEPT_PROJECTILE_SMALL_FX = $"P_wpn_trophy_imp_sm"//
const asset TROPHY_INTERCEPT_PROJECTILE_LARGE_FX = $"P_wpn_trophy_imp_lg"
global const asset TROPHY_INTERCEPT_PROJECTILE_CLOSE_FX = $"P_wpn_trophy_imp_lite"
const asset TROPHY_DAMAGE_SPARK_FX = $"P_trophy_sys_dmg"
const asset TROPHY_DESTROY_FX = $"P_trophy_sys_exp"
const asset TROPHY_COIL_ON_FX = $"P_wpn_trophy_coil_spin"
const asset TROPHY_PLAYER_TACTICAL_CHARGE_FX = $"P_wat_menu_coil_loop"
const asset TROPHY_PLAYER_SHIELD_CHARGE_FX = $"P_armor_3P_loop_CP"
const asset TROPHY_RANGE_RADIUS_REMINDER_FX = $"P_wpn_trophy_ar_ring_flash"

#if SERVER || CLIENT
const asset TROPHY_PLACEMENT_RADIUS_FX 		= $"P_wpn_trophy_ar_ring"
#endif // SERVER || CLIENT

// FX Table
global const string TROPHY_SYSTEM_NAME = "trophy_system"
const TROPHY_TARGET_EXPLOSION_IMPACT_TABLE = "exp_medium"

// Model
const asset TROPHY_MODEL = $"mdl/props/wattson_trophy_system/wattson_trophy_system.rmdl"

// Sound
const string TROPHY_PLACEMENT_ACTIVATE_SOUND 	= "wattson_tactical_a"
const string TROPHY_PLACEMENT_DEACTIVATE_SOUND 	= "wattson_tactical_b"

const string TROPHY_EXPAND_SOUND		= "Wattson_Ultimate_E"
const string TROPHY_EXPAND_ENEMY_SOUND	= "Wattson_Ultimate_E_Enemy"
const string TROPHY_ELECTRIC_IDLE_SOUND = "Wattson_Ultimate_F"
const string TROPHY_TACTICAL_CHARGE_SOUND = "Wattson_Ultimate_G"

const string TROPHY_INTERCEPT_BEAM_SOUND 	= "Wattson_Ultimate_H"
const string TROPHY_INTERCEPT_LARGE			= "Wattson_Ultimate_I"
global const string TROPHY_INTERCEPT_SMALL			= "Wattson_Ultimate_J"
const string TROPHY_DESTROY_SOUND			= "Wattson_Ultimate_K"
const string TROPHY_SHIELD_REPAIR_START     = "Wattson_Ultimate_L"
const string TROPHY_SHIELD_REPAIR_END       = "Wattson_Ultimate_N"

// Placement
const float TROPHY_PLACEMENT_RANGE_MAX = 94
const float TROPHY_PLACEMENT_RANGE_MIN = 64
const float TROPHY_PLACEMENT_SPACING_MIN = 64
const float TROPHY_PLACEMENT_SPACING_MIN_SQR = TROPHY_PLACEMENT_SPACING_MIN * TROPHY_PLACEMENT_SPACING_MIN
const vector TROPHY_BOUND_MINS = <-32,-32,0>
const vector TROPHY_BOUND_MAXS = <32,32,72>
const vector TROPHY_PLACEMENT_TRACE_OFFSET = <0,0,94>
const float TROPHY_PLACEMENT_MAX_GROUND_DIST = 12.0
const int statusEffect = eStatusEffect.placing_trophy_system

// Intersection
const vector TROPHY_INTERSECTION_BOUND_MINS = <-16,-16,0>
const vector TROPHY_INTERSECTION_BOUND_MAXS = <16,16,32>

//
const float TROPHY_ANGLE_LIMIT = 0.74
const float TROPHY_DEPLOY_DELAY = 1.0

// Damage
const int TROPHY_HEALTH_AMOUNT = 150
const float TROPHY_DAMAGE_FX_INTERVAL = 0.25

// Projectile
global const float TROPHY_INTERCEPT_PROJECTILE_RANGE = 512.0
const float TROPHY_INTERCEPT_PROJECTILE_RANGE_MIN = 256.0 //
const float TROPHY_INTERCEPT_PROJECTILE_RANGE_MIN_SQR = TROPHY_INTERCEPT_PROJECTILE_RANGE_MIN * TROPHY_INTERCEPT_PROJECTILE_RANGE_MIN

//
const float TROPHY_ARC_SCREEN_EFFECT_RADIUS = TROPHY_INTERCEPT_PROJECTILE_RANGE
const float WATTSON_TROPHY_CHARGE_POPUP_COOLDOWN = 3.5

// Redeploy
const float TROPHY_SHIELD_REPAIR_INTERVAL = 0.5
const int 	TROPHY_SHIELD_REPAIR_AMOUNT	= 1
const float TROPHY_LOS_CHARGE_TIMEOUT = 1.0
const asset TACTICAL_CHARGE_FX = $"P_player_boost_screen"//

// Max
const int TROPHY_MAX_COUNT = 1
const int TROPHY_MAX_COUNT_UPGRADE = 2
const float TROPHY_ARC_STAR_COOLDOWN = 0.5
const float TROPHY_INTERCEPT_PROJECTILE_RANGE_SQR = TROPHY_INTERCEPT_PROJECTILE_RANGE * TROPHY_INTERCEPT_PROJECTILE_RANGE
const float TROPHY_AR_EFFECT_SIZE = 512.0
const float TROPHY_REMINDER_DURATION = 5.0
const vector TROPHY_RING_COLOR = <0, 140, 255>

// Trigger
const float TROPHY_REMINDER_TRIGGER_RADIUS = 300.0
const float TROPHY_REMINDER_TRIGGER_DBOUNCE = 30.0

// Animations
const string CLOSE = "prop_trophy_close"
const string EXPAND = "prop_trophy_expand"
const string IDLE_CLOSED = "prop_trophy_idle_closed"
const string IDLE_OPEN = "prop_trophy_idle_open"
const string SPIN = "prop_trophy_idle_open_spin"

// Debug
const bool TROPHY_DEBUG_DRAW = false
const bool TROPHY_DEBUG_DRAW_PLACEMENT = false
const bool TROPHY_DEBUG_DRAW_INTERSECTION = false


#if CLIENT
const float TROPHY_ICON_HEIGHT = 68.0
#endif //

struct TrophyPlacementInfo
{
	vector origin
	vector angles
	entity parentTo
	bool success = false
}

#if SERVER
struct TrophyVortexData
{
	entity trophy
}

struct TrophyProjTrackData
{
	vector firstContactPos
	vector savedDir
}

struct TrophyRepairState
{
	int shieldEffectHandle = -1
	entity shieldFX
	bool tacticalBoosted = false
	bool repairingShields = false
}
#endif // SERVER

struct
{
	#if SERVER
		table< entity, entity >                         trophyZapTag
		table< entity, float >                          lastDamageFxTime
		table< entity, float > nextArcStarTime
		table< entity, TrophyVortexData >               vortexData
		table< entity, table< entity, TrophyProjTrackData > > projTrackData
		table< entity, array< entity > >                trophyTriggerEntArray
		table< entity, int >                            playerBoostCount
		table< entity, int >                            playerBoostEffectHandle
		table< entity, float >                          playerLastRechargeHintTime
		table< entity, table< entity, float > >         playerReminderDBounces
		table< entity, entity >                         reminderTriggerTrophyPairing
	#else
		int tacticalChargeFXHandle
	#endif
} file


function MpWeaponTrophy_Init()
{
	PrecacheParticleSystem( TROPHY_START_FX )
	PrecacheParticleSystem( TROPHY_ELECTRICITY_FX )
	PrecacheParticleSystem( TROPHY_INTERCEPT_PROJECTILE_SMALL_FX )
	PrecacheParticleSystem( TROPHY_INTERCEPT_PROJECTILE_LARGE_FX )
	PrecacheParticleSystem( TROPHY_INTERCEPT_PROJECTILE_CLOSE_FX )
	PrecacheParticleSystem( TROPHY_DAMAGE_SPARK_FX )
	PrecacheParticleSystem( TROPHY_DESTROY_FX )
	PrecacheParticleSystem( TROPHY_COIL_ON_FX )
	PrecacheParticleSystem( TROPHY_PLAYER_TACTICAL_CHARGE_FX )
	PrecacheParticleSystem( TROPHY_PLAYER_SHIELD_CHARGE_FX )
	PrecacheParticleSystem( TROPHY_RANGE_RADIUS_REMINDER_FX )

	PrecacheModel( TROPHY_MODEL )

	//Needs to be registered on the server and client
	RegisterSignal( "EndTacticalShieldRepair" )
	RegisterSignal( "Trophy_StopPlacementProxy" )

	#if SERVER
		RegisterSignal( "Trophy_ZappedProjectile" )
		RegisterSignal( "Trophy_StopPlayerTacticalChargeFX" )
		AddCallback_OnClientDisconnected( Trophy_OnPlayerDisconnected )
	#endif // SERVER

	#if CLIENT
		PrecacheParticleSystem( TACTICAL_CHARGE_FX )
		PrecacheParticleSystem( TROPHY_PLACEMENT_RADIUS_FX )
		PrecacheParticleSystem( TROPHY_PLAYER_SHIELD_CHARGE_FX )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.placing_trophy_system, Trophy_OnBeginPlacement)
		StatusEffect_RegisterDisabledCallback( eStatusEffect.placing_trophy_system, Trophy_OnEndPlacement )
		AddCreateCallback( "prop_script", Trophy_OnPropScriptCreated )

		RegisterSignal( "Trophy_StopPlacementProxy" )
		RegisterSignal( "EndTacticalChargeRepair" )
		RegisterSignal( "UpdateShieldRepair" )

		AddCallback_OnWeaponStatusUpdate( Trophy_OnWeaponStatusUpdate )
	#endif // CLIENT

	thread MpWeaponTrophyLate_Init()
}

void function MpWeaponTrophyLate_Init()
{
	WaitEndFrame()

	#if CLIENT
		AddCallback_OnEquipSlotTrackingIntChanged( "armor", ArmorChanged )
	#endif // CLIENT
}

void function OnWeaponActivate_weapon_trophy_defense_system( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )
	#if CLIENT
		if ( !InPrediction() ) //
			return
	#endif

	StatusEffect_AddEndless( ownerPlayer, statusEffect, 1.0 )
}

void function OnWeaponDeactivate_weapon_trophy_defense_system( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	#if CLIENT
		if ( !InPrediction() ) //
			return
	#endif

	StatusEffect_StopAllOfType( ownerPlayer, statusEffect )
}

bool function OnWeaponAttemptOffhandSwitch_weapon_trophy_defense_system( entity weapon )
{
	int ammoReq = weapon.GetAmmoPerShot()
	int currAmmo = weapon.GetWeaponPrimaryClipCount()
	if ( currAmmo < ammoReq )
		return false

	entity player = weapon.GetWeaponOwner()
	if ( player.IsPhaseShifted() )
		return false

	if ( player.IsZiplining() )
		return false

	return true
}

var function OnWeaponPrimaryAttack_weapon_trophy_defense_system( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	asset model = TROPHY_MODEL

	entity proxy                      = Trophy_CreateTrapPlacementProxy( model )
	TrophyPlacementInfo placementInfo = Trophy_GetPlacementInfo( ownerPlayer, proxy )
	proxy.Destroy()

	if ( !placementInfo.success )
		return 0

	#if SERVER
		thread Trophy_Deploy( ownerPlayer, placementInfo )
	#endif

	StatusEffect_StopAllOfType( ownerPlayer, eStatusEffect.placing_trophy_system )
	PlayerUsedOffhand( ownerPlayer, weapon, true, null, {pos = placementInfo.origin} )

	int ammoReq = weapon.GetAmmoPerShot()
	return ammoReq
}

/*






*/

TrophyPlacementInfo function Trophy_GetPlacementInfo( entity player, entity proxy )
{
	vector eyePos  = player.EyePosition()
	vector viewVec = player.GetViewVector()
	vector angles  = < 0, VectorToAngles( viewVec ).y, 0 >

	float maxRange = TROPHY_PLACEMENT_RANGE_MAX

	TraceResults viewTraceResults = TraceLine( eyePos, eyePos + player.GetViewVector() * ( TROPHY_PLACEMENT_RANGE_MAX * 2), [player, proxy], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	if ( viewTraceResults.fraction < 1.0 )
	{
		float slope = fabs( viewTraceResults.surfaceNormal.x ) + fabs( viewTraceResults.surfaceNormal.y )
		if ( slope < TROPHY_ANGLE_LIMIT )
			maxRange = min( Distance( eyePos, viewTraceResults.endPos ), TROPHY_PLACEMENT_RANGE_MAX )
	}

	vector idealPos = player.GetOrigin() + ( AnglesToForward( angles ) * TROPHY_PLACEMENT_RANGE_MAX )
	TraceResults fwdResults = TraceHull( eyePos + viewVec * min( TROPHY_PLACEMENT_RANGE_MIN, maxRange ), eyePos + viewVec * maxRange, TROPHY_BOUND_MINS, TROPHY_BOUND_MAXS, [player, proxy], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	TraceResults downResults = TraceHull( fwdResults.endPos, fwdResults.endPos - TROPHY_PLACEMENT_TRACE_OFFSET, TROPHY_BOUND_MINS, TROPHY_BOUND_MAXS, [player, proxy], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )

	if ( TROPHY_DEBUG_DRAW_PLACEMENT )
	{
		DebugDrawBox( fwdResults.endPos, TROPHY_BOUND_MINS, TROPHY_BOUND_MAXS, 0, 255, 0, 1, 1.0 ) //
		DebugDrawBox( downResults.endPos, TROPHY_BOUND_MINS, TROPHY_BOUND_MAXS, 0, 0, 255, 1, 1.0 ) //
		DebugDrawLine( eyePos + viewVec * min( TROPHY_PLACEMENT_RANGE_MIN, maxRange ), fwdResults.endPos, 0, 255, 0, true, 1.0 ) //
		DebugDrawLine( fwdResults.endPos, eyePos + viewVec * maxRange, 255, 0, 0, true, 1.0 ) //
		DebugDrawLine( fwdResults.endPos, downResults.endPos, 0, 0, 255, true, 1.0 ) //
		DebugDrawLine( player.GetOrigin(), player.GetOrigin() + ( AnglesToForward( angles ) * TROPHY_PLACEMENT_RANGE_MAX ), 0, 255, 0, true, 1.0 ) //
		DebugDrawLine( eyePos + <0,0,8>, eyePos + <0,0,8> + ( viewVec * TROPHY_PLACEMENT_RANGE_MAX ), 0, 255, 0, true, 1.0 ) //
	}

	//
	bool isScriptedPlaceable = false
	if ( IsValid( downResults.hitEnt ) )
	{
		var hitEntClassname = downResults.hitEnt.GetNetworkedClassName()

		if ( hitEntClassname == "func_brush" || hitEntClassname == "script_mover" )
		{
			isScriptedPlaceable = true
		}
		else if ( hitEntClassname == "prop_script" )
		{
			if ( downResults.hitEnt.GetScriptPropFlags() == PROP_IS_VALID_FOR_TURRET_PLACEMENT )
				isScriptedPlaceable = true
		}
	}

	bool success = !downResults.startSolid && downResults.fraction < 1.0 && ( downResults.hitEnt.IsWorld() || isScriptedPlaceable )

	entity parentTo
	if ( IsValid( downResults.hitEnt ) && ( downResults.hitEnt.GetNetworkedClassName() == "func_brush" || downResults.hitEnt.GetNetworkedClassName() == "script_mover" ) )
	{
		parentTo = downResults.hitEnt
	}

	if ( downResults.startSolid && downResults.fraction < 1.0 && ( downResults.hitEnt.IsWorld() || isScriptedPlaceable ) )
	{
		TraceResults upResults = TraceHull( downResults.endPos, downResults.endPos, TROPHY_BOUND_MINS, TROPHY_BOUND_MAXS, [player, proxy], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
		if ( !upResults.startSolid )
		{
			success = true
		}
		else
		{
			//
		}
	}

	vector surfaceAngles = angles

	//
	//
	if ( success && !PlayerCanSeePos( player, downResults.endPos, true, 90 ) )
	{
		surfaceAngles = angles
		success = false
		//
	}

	//
	if ( success && viewTraceResults.hitEnt != null && ( !viewTraceResults.hitEnt.IsWorld() && !isScriptedPlaceable ) )
	{
		surfaceAngles = angles
		success = false
	//
	}

	//
	if ( success && downResults.fraction < 1.0 )
	{
		surfaceAngles 	= AnglesOnSurface( downResults.surfaceNormal, AnglesToForward( angles ) )
		vector newUpDir = AnglesToUp( surfaceAngles )
		vector oldUpDir = AnglesToUp( angles )

		//
		proxy.SetOrigin( downResults.endPos )
		proxy.SetAngles( surfaceAngles )

		vector right = proxy.GetRightVector()
		vector forward = proxy.GetForwardVector()

		float length = Length( TROPHY_BOUND_MINS )

		array< vector > groundTestOffsets = [
			Normalize( right * 2 + forward ) * length,
			Normalize( -right * 2 + forward ) * length,
			Normalize( right * 2 + -forward ) * length,
			Normalize( -right * 2 + -forward ) * length
		]

		if ( TROPHY_DEBUG_DRAW_PLACEMENT )
		{
			DebugDrawLine( proxy.GetOrigin(), proxy.GetOrigin() + ( right * 64 ), 0, 255, 0, true, 1.0 ) //
			DebugDrawLine( proxy.GetOrigin(), proxy.GetOrigin() + ( forward * 64 ), 0, 0, 255, true, 1.0 ) //
		}

		//
		foreach ( vector testOffset in groundTestOffsets )
		{
			vector testPos = proxy.GetOrigin() + testOffset
			TraceResults traceResult = TraceLine( testPos + ( proxy.GetUpVector() * TROPHY_PLACEMENT_MAX_GROUND_DIST ), testPos + ( proxy.GetUpVector() * -TROPHY_PLACEMENT_MAX_GROUND_DIST ), [player, proxy], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )

			if ( TROPHY_DEBUG_DRAW_PLACEMENT )
				DebugDrawLine( testPos + ( proxy.GetUpVector() * TROPHY_PLACEMENT_MAX_GROUND_DIST ), traceResult.endPos, 255, 0, 0, true, 1.0 ) //

			if ( traceResult.fraction == 1.0 )
			{
				surfaceAngles = angles
				success = false
				//
				break
			}
		}

		//
		if ( success && DotProduct( newUpDir, oldUpDir ) < TROPHY_ANGLE_LIMIT )
		{
			//
			success = false
			//
		}
	}

	TrophyPlacementInfo placementInfo
	placementInfo.success = success
	placementInfo.origin = downResults.endPos //
	placementInfo.angles = surfaceAngles
	placementInfo.parentTo = parentTo

	return placementInfo
}

entity function Trophy_CreateTrapPlacementProxy( asset modelName )
{
	#if SERVER
		entity proxy = CreatePropDynamic( modelName, <0,0,0>, <0,0,0> )
	#else
		entity proxy = CreateClientSidePropDynamic( <0,0,0>, <0,0,0>, modelName )
	#endif
	proxy.EnableRenderAlways()
	proxy.kv.rendermode = 3
	proxy.kv.renderamt = 1
	proxy.Anim_PlayOnly( IDLE_CLOSED )
	proxy.Hide()

	return proxy
}

#if CLIENT
void function Trophy_OnBeginPlacement( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	EmitSoundOnEntity( player, TROPHY_PLACEMENT_ACTIVATE_SOUND )

	asset model = TROPHY_MODEL

	thread Trophy_PlacementProxy( player, model )
}

void function Trophy_OnEndPlacement( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	EmitSoundOnEntity( player, TROPHY_PLACEMENT_DEACTIVATE_SOUND )

	player.Signal( "Trophy_StopPlacementProxy" )
}

void function Trophy_PlacementProxy( entity player, asset model )
{
	player.EndSignal( "Trophy_StopPlacementProxy" )

	entity proxy = Trophy_CreateTrapPlacementProxy( model )
	proxy.EnableRenderAlways()
	proxy.Show()
	DeployableModelHighlight( proxy )

	int fxHandle = StartParticleEffectOnEntity( proxy, GetParticleSystemIndex( TROPHY_PLACEMENT_RADIUS_FX ), FX_PATTACH_POINT_FOLLOW, proxy.LookupAttachment( "REF" ) )

	var placementRui        = CreateCockpitPostFXRui( $"ui/trophy_placement.rpak", RuiCalculateDistanceSortKey( player.EyePosition(), proxy.GetOrigin() ) )

	int placementAttachment = proxy.LookupAttachment( "REF" )
	RuiTrackFloat3( placementRui, "trophyPos", proxy, RUI_TRACK_POINT_FOLLOW, placementAttachment )

	OnThreadEnd(
		function() : ( proxy, fxHandle, placementRui )
		{

			RuiDestroy( placementRui )

			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, true, false )

			if ( IsValid( proxy ) )
				proxy.Destroy()

		}
	)

	while ( true )
	{
		proxy.ClearParent()

		TrophyPlacementInfo placementInfo = Trophy_GetPlacementInfo( player, proxy )

		RuiSetBool( placementRui, "success", placementInfo.success )

		if ( !placementInfo.success )
		{
			DeployableModelInvalidHighlight( proxy )
		}
		else if ( placementInfo.success )
		{
			DeployableModelHighlight( proxy )
		}

		proxy.SetOrigin( placementInfo.origin )
		proxy.SetAngles( placementInfo.angles )

		if ( IsValid( placementInfo.parentTo ) )
			proxy.SetParent( placementInfo.parentTo )

		WaitFrame()
	}
}

void function Trophy_UpdateRadiusVisibility( int fxHandle, bool success )
{
	if ( success )
	{
		EffectWake( fxHandle )
	}
	else
	{
		EffectSleep( fxHandle )
	}
}

void function SCB_WattsonRechargeHint()
{
	if ( !IsAlive( GetLocalClientPlayer() ) )
		return

	CreateTransientCockpitRui( $"ui/wattson_ult_charge_tactical.rpak", HUD_Z_BASE )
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
void function Trophy_OnPlayerDisconnected( entity player )
{
	if ( player in file.playerBoostCount )
		delete file.playerBoostCount[ player ]
	if ( player in file.playerBoostEffectHandle )
		delete file.playerBoostEffectHandle[ player ]
	if ( player in file.playerLastRechargeHintTime )
		delete file.playerLastRechargeHintTime[ player ]
}

void function Trophy_Deploy( entity owner, TrophyPlacementInfo placementInfo )
{
	const float RUI_RADIUS_SCALE = 16384.0

	PlayBattleChatterLineToSpeakerAndTeam( owner, "bc_super" )

	vector origin = placementInfo.origin
	vector angles = placementInfo.angles

	entity trophy = CreatePropScript( TROPHY_MODEL, origin, angles, SOLID_OBB, 320000 )
	trophy.kv.collisionGroup = TRACE_COLLISION_GROUP_NONE
	trophy.AllowMantle()
	trophy.SetOwner( owner )
	trophy.SetBossPlayer( owner )
	SetTeam( trophy, owner.GetTeam() )
	trophy.DisableHibernation()
	int trophyHealth = owner.HasPassive( ePassives.PAS_ULT_UPGRADE_TWO ) ? TROPHY_HEALTH_AMOUNT * 2 : TROPHY_HEALTH_AMOUNT
	trophy.SetMaxHealth( trophyHealth )
	trophy.SetHealth( trophyHealth )
	trophy.SetTakeDamageType( DAMAGE_YES )
	trophy.SetDamageNotifications( true )
	trophy.SetDeathNotifications( false )
	trophy.SetArmorType( ARMOR_TYPE_HEAVY )
	trophy.SetScriptName( TROPHY_SYSTEM_NAME )
	SetTargetName( trophy, TROPHY_SYSTEM_NAME )
	trophy.SetBlocksRadiusDamage( false )
	trophy.SetTouchTriggers( true )
	trophy.SetPhysics( MOVETYPE_FLY )
	trophy.SetIgnorePredictedTriggerTypes( TT_JUMP_PAD )

	trophy.SetCanBeMeleed( true )
	SetVisibleEntitiesInConeQueriableEnabled( trophy, false )
	thread TrapDestroyOnRoundEnd( owner, trophy )
	AddToUltimateRealm( owner, trophy )

	AddSonarDetectionForPropScript( trophy )
	TrackingVision_CreatePOI( eTrackingVisionNetworkedPOITypes.PLAYER_ABILITY_TROPHY_SYSTEM, owner, trophy.GetOrigin(), owner.GetTeam(), owner )

	trophy.EnableAttackableByAI( AI_PRIORITY_NO_THREAT, 0, 0 )

	trophy.Minimap_SetCustomState( eMinimapObject_prop_script.TROPHY_SYSTEM )
	trophy.Minimap_AlwaysShow( trophy.GetTeam(), null )
	trophy.Minimap_SetObjectScale( TROPHY_INTERCEPT_PROJECTILE_RANGE / RUI_RADIUS_SCALE )
	trophy.Minimap_SetAlignUpright( true )

	trophy.Anim_PlayOnly( IDLE_CLOSED )
	trophy.EndSignal( "OnDestroy" )

	AddEntityCallback_OnDamaged( trophy, Trophy_OnTrophyDamaged )
	AddEntityCallback_OnPostDamaged( trophy, Trophy_OnTrophyPostDamaged )

	int attachID    = trophy.LookupAttachment( "handle" )
	vector trOrigin = trophy.GetAttachmentOrigin( attachID )
	vector trAngles = trophy.GetAttachmentAngles( attachID )

	entity fakeTag = CreateExpensiveScriptMover( trOrigin, trAngles )
	fakeTag.SetParent( trophy, "fx_center" )
	SetTargetName( fakeTag, UniqueString( "trophyTag" ) )

	file.trophyZapTag[ trophy ] <- fakeTag
	file.lastDamageFxTime[ trophy ] <- Time()
	table< entity, TrophyProjTrackData > emptyProjTrack
	file.projTrackData[ trophy ] <- emptyProjTrack

	entity mover
	if ( IsValid( placementInfo.parentTo ) )
	{
		mover = CreateScriptMover( origin, angles )
		mover.SetParent( placementInfo.parentTo )
		trophy.SetParent( mover )
	}
	else
	{
		mover = trophy
	}

	OnThreadEnd(
		function() : ( owner, trophy, mover )
		{
			if ( IsValid( owner ) )
			{
				for ( int i = owner.e.activeUltimateTraps.len() - 1; i >= 0; i-- )
				{
					if ( owner.e.activeUltimateTraps[ i ] == trophy )
						owner.e.activeUltimateTraps.remove( i )
				}
			}

			if ( trophy in file.trophyZapTag )
			{
				if ( IsValid( file.trophyZapTag[ trophy ] ) )
					file.trophyZapTag[ trophy ].Destroy()
				delete file.trophyZapTag[ trophy ]
			}

			if ( trophy in file.lastDamageFxTime )
				delete file.lastDamageFxTime[ trophy ]

			if ( trophy in file.projTrackData )
				delete file.projTrackData[ trophy ]

			if ( IsValid( trophy ) )
			{
				RemoveSonarDetectionForPropScript( trophy )
				Trophy_DestroyExplosion( trophy )
				trophy.Destroy()
			}

			if ( IsValid( mover ) && mover != trophy )
				mover.Destroy()
		}
	)

	thread Trophy_CheckForGeoIntersection( trophy )

	EmitSoundOnEntity( trophy, "Wattson_Ultimate_C" )

	thread PlayAnim( trophy, EXPAND, mover )

	wait 0.66

	if ( !IsValid( owner ) )
		return

	EmitSoundOnEntityToTeam( trophy, TROPHY_EXPAND_SOUND, owner.GetTeam() )
	EmitSoundOnEntityToEnemies( trophy, TROPHY_EXPAND_ENEMY_SOUND, owner.GetTeam() )

	wait TROPHY_DEPLOY_DELAY - 0.66

	if ( !IsValid( owner ) )
		return

	thread PlayAnim( trophy, IDLE_OPEN, mover )

	entity trigger = CreateEntity( "trigger_cylinder" )
	trigger.SetOrigin( trophy.GetOrigin() )
	trigger.SetParent( trophy )
	trigger.SetOwner( trophy )
	trigger.SetRadius( TROPHY_INTERCEPT_PROJECTILE_RANGE )
	trigger.SetAboveHeight( 256 )
	trigger.SetBelowHeight( 256 )
	trigger.kv.triggerFilterPlayer = "all"
	DispatchSpawn( trigger )

	trigger.SetEnterCallback( Trophy_OnChargeTriggerEnter )
	trigger.SetPhaseShiftCanTouch( false )
	AddToUltimateRealm( owner, trigger )
	trigger.SearchForNewTouchingEntity()

	EmitSoundOnEntity( trophy, TROPHY_EXPAND_SOUND )

	int idleAttachID  = trophy.LookupAttachment( "fx_center_spin" )
	int idleFXID      = GetParticleSystemIndex( TROPHY_ELECTRICITY_FX )
	entity idleFX     = StartParticleEffectOnEntity_ReturnEntity( trophy, idleFXID, FX_PATTACH_POINT_FOLLOW, idleAttachID )

	int leftAttachID  = trophy.LookupAttachment( "L_POINT" )
	int rightAttachID = trophy.LookupAttachment( "R_POINT" )
	int coilFXID      = GetParticleSystemIndex( TROPHY_COIL_ON_FX )

	entity leftFX  = StartParticleEffectOnEntity_ReturnEntity( trophy, coilFXID, FX_PATTACH_POINT_FOLLOW, leftAttachID )
	entity rightFX = StartParticleEffectOnEntity_ReturnEntity( trophy, coilFXID, FX_PATTACH_POINT_FOLLOW, rightAttachID )

	entity loopAG = CreateEntity( "ambient_generic" )
	SetTeam( loopAG, trophy.GetTeam() )
	loopAG.SetOrigin( trophy.GetAttachmentOrigin( idleAttachID ) )
	loopAG.SetParent( trophy, "fx_center_spin" )
	loopAG.SetSoundName( TROPHY_ELECTRIC_IDLE_SOUND )
	loopAG.SetEnabled( true )

	entity reminderTrigger = CreateEntity( "trigger_cylinder" )
	SetTeam( reminderTrigger, owner.GetTeam() )
	reminderTrigger.SetOrigin( trophy.GetOrigin() )
	reminderTrigger.SetParent( trophy )
	reminderTrigger.SetOwner( trophy )
	reminderTrigger.SetRadius( TROPHY_REMINDER_TRIGGER_RADIUS )
	reminderTrigger.SetAboveHeight( TROPHY_REMINDER_TRIGGER_RADIUS )
	reminderTrigger.SetBelowHeight( TROPHY_REMINDER_TRIGGER_RADIUS )
	reminderTrigger.kv.triggerFilterPlayer = "all"
	reminderTrigger.SetPhaseShiftCanTouch( false )
	DispatchSpawn( reminderTrigger )

	table< entity, float > dbounceTable
	file.playerReminderDBounces[ reminderTrigger ] <- dbounceTable
	file.reminderTriggerTrophyPairing[ reminderTrigger ] <- trophy
	reminderTrigger.SetEnterCallback( Trophy_OnReminderTriggerEnter )
	reminderTrigger.SearchForNewTouchingEntity()
	AddToUltimateRealm( owner, reminderTrigger )

	OnThreadEnd(
		function() : ( trigger, reminderTrigger, idleFX, leftFX, rightFX, loopAG )
		{
			if ( IsValid( trigger ) )
			{
				if ( trigger in file.trophyTriggerEntArray )
					delete file.trophyTriggerEntArray[ trigger ]
				trigger.Destroy()
			}

			if ( IsValid( reminderTrigger ) )
			{
				if ( reminderTrigger in file.playerReminderDBounces )
					delete file.playerReminderDBounces[ reminderTrigger ]
				if ( reminderTrigger in file.reminderTriggerTrophyPairing )
					delete file.reminderTriggerTrophyPairing[ reminderTrigger ]
				reminderTrigger.Destroy()
			}

			if ( IsValid( idleFX ) )
				EffectStop( idleFX )

			if ( IsValid( leftFX ) )
				EffectStop( leftFX )

			if ( IsValid( rightFX ) )
				EffectStop( rightFX )

			if ( IsValid( loopAG ) )
				loopAG.Destroy()
		}
	)

	owner.e.activeUltimateTraps.insert( 0, trophy )
	int maxTrophies = owner.HasPassive( ePassives.PAS_ULT_UPGRADE_ONE ) ? TROPHY_MAX_COUNT_UPGRADE : TROPHY_MAX_COUNT
	while ( owner.e.activeUltimateTraps.len() > maxTrophies )
	{
		entity entToDelete = owner.e.activeUltimateTraps.pop()
		if ( IsValid( entToDelete ) && entToDelete != trophy )
			entToDelete.Destroy()
	}

	int startAttachID = trophy.LookupAttachment( "fx_center" )
	int startFxId     = GetParticleSystemIndex( TROPHY_START_FX )
	StartParticleEffectOnEntity( trophy, startFxId, FX_PATTACH_POINT_FOLLOW, startAttachID )

	thread Trophy_InterceptProjectiles( trophy )

	WaitForever()
}

void function Trophy_OnReminderTriggerEnter( entity trigger, entity ent )
{
	if ( !IsValid( ent ) || !ent.IsPlayer() )
		return

	if ( !trigger.DoesShareRealms( ent ) )
		return

	thread Trophy_OnReminderTriggerEnter_Internal( trigger, ent )
}

void function Trophy_OnReminderTriggerEnter_Internal( entity trigger, entity ent )
{
	trigger.EndSignal( "OnDestroy" )
	EndSignal( ent, "OnDeath", "OnDestroy" )

	if ( !(trigger in file.reminderTriggerTrophyPairing) )
		return

	entity trophy = file.reminderTriggerTrophyPairing[ trigger ]
	if ( !IsValid( trophy ) )
		return

	trophy.EndSignal( "OnDestroy" )

	while ( trigger.IsTouching( ent ) )
	{
		if ( Trophy_HasLOSToPlayer( trophy, ent ) )
		{
			bool shouldShow = !(ent in file.playerReminderDBounces[ trigger ]) || (file.playerReminderDBounces[ trigger ][ ent ] + TROPHY_REMINDER_TRIGGER_DBOUNCE <= Time())
			if ( shouldShow )
			{
				int startFxId = GetParticleSystemIndex( TROPHY_RANGE_RADIUS_REMINDER_FX )
				entity fx     = StartParticleEffectOnEntity_ReturnEntity( trophy, startFxId, FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
				EffectSetControlPointVector( fx, 1, <10.0, TROPHY_INTERCEPT_PROJECTILE_RANGE / TROPHY_AR_EFFECT_SIZE, 0> )
				EffectSetControlPointVector( fx, 2, TROPHY_RING_COLOR )
				fx.kv.VisibilityFlags = ENTITY_VISIBLE_TO_OWNER
				fx.SetOwner( ent )
				thread Trophy_DestroyFXAfterDelay( fx, TROPHY_REMINDER_DURATION )
			}

			file.playerReminderDBounces[ trigger ][ ent ] <- Time()
			return
		}

		wait 0.25
	}
}

void function Trophy_DestroyFXAfterDelay( entity fx, float delay )
{
	if ( !IsValid( fx ) )
		return
	fx.EndSignal( "OnDestroy" )
	wait delay
	fx.Destroy()
}

void function Trophy_OnChargeTriggerEnter( entity trigger, entity ent )
{
	if ( !IsValid( ent ) || !ent.IsPlayer() )
		return

	if ( !trigger.DoesShareRealms( ent ) )
		return

	if ( !(trigger in file.trophyTriggerEntArray) )
		file.trophyTriggerEntArray[ trigger ] <- []

	if ( file.trophyTriggerEntArray[ trigger ].contains( ent ) )
		return

	file.trophyTriggerEntArray[ trigger ].append( ent )
	thread Trophy_ChargeAndRepairThink( trigger, ent )
}

void function Trophy_AddTacticalSuperCharge( entity player )
{
	if ( !IsValid( player ) )
		return

	if ( !(player in file.playerBoostCount) )
		file.playerBoostCount[ player ] <- 0

	file.playerBoostCount[ player ]++

	if ( file.playerBoostCount[ player ] == 1 )
	{
		entity tacticalWeapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
		if ( IsValid( tacticalWeapon ) && tacticalWeapon.GetWeaponClassName() == "mp_weapon_tesla_trap" )
		{
			if ( !tacticalWeapon.HasMod( "interception_pylon_super_charge" ) )
				tacticalWeapon.AddMod( "interception_pylon_super_charge" )

			file.playerBoostEffectHandle[ player ] <- StatusEffect_AddEndless( player, eStatusEffect.trophy_tactical_charge, 1.0 )
			thread Trophy_PlayTacticalChargeFXOnPlayer( player )

			float lastHint = (player in file.playerLastRechargeHintTime) ? file.playerLastRechargeHintTime[ player ] : -100.0
			if ( lastHint + WATTSON_TROPHY_CHARGE_POPUP_COOLDOWN <= Time() )
			{
				file.playerLastRechargeHintTime[ player ] <- Time()
				Remote_CallFunction_NonReplay( player, "SCB_WattsonRechargeHint" )
			}
		}
	}
}

void function Trophy_RemoveTacticalSuperCharge( entity player )
{
	if ( !IsValid( player ) || !(player in file.playerBoostCount) )
		return

	file.playerBoostCount[ player ] = maxint( file.playerBoostCount[ player ] - 1, 0 )

	if ( file.playerBoostCount[ player ] == 0 )
	{
		entity tacticalWeapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
		if ( IsValid( tacticalWeapon ) && tacticalWeapon.GetWeaponClassName() == "mp_weapon_tesla_trap" )
		{
			if ( tacticalWeapon.HasMod( "interception_pylon_super_charge" ) )
				tacticalWeapon.RemoveMod( "interception_pylon_super_charge" )
		}

		if ( (player in file.playerBoostEffectHandle) && file.playerBoostEffectHandle[ player ] != -1 )
		{
			StatusEffect_Stop( player, file.playerBoostEffectHandle[ player ] )
			file.playerBoostEffectHandle[ player ] = -1
		}

		player.Signal( "Trophy_StopPlayerTacticalChargeFX" )
	}
}

void function Trophy_PlayTacticalChargeFXOnPlayer( entity player )
{
	Assert( IsNewThread(), "Must be threaded off." )
	EndSignal( player, "Trophy_StopPlayerTacticalChargeFX", "OnDeath", "OnDestroy" )

	int leftAttachID  = player.LookupAttachment( "fx_coil_left" )
	int rightAttachID = player.LookupAttachment( "fx_coil_right" )
	if ( leftAttachID == 0 || rightAttachID == 0 )
		return

	int coilFXID   = GetParticleSystemIndex( TROPHY_PLAYER_TACTICAL_CHARGE_FX )
	entity leftFX  = StartParticleEffectOnEntity_ReturnEntity( player, coilFXID, FX_PATTACH_POINT_FOLLOW, leftAttachID )
	leftFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_FRIENDLY | ENTITY_VISIBLE_TO_ENEMY
	leftFX.SetOwner( player )

	entity rightFX = StartParticleEffectOnEntity_ReturnEntity( player, coilFXID, FX_PATTACH_POINT_FOLLOW, rightAttachID )
	rightFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_FRIENDLY | ENTITY_VISIBLE_TO_ENEMY
	rightFX.SetOwner( player )

	OnThreadEnd(
		function() : ( leftFX, rightFX )
		{
			if ( IsValid( leftFX ) )
				leftFX.Destroy()
			if ( IsValid( rightFX ) )
				rightFX.Destroy()
		}
	)

	WaitForever()
}

void function Trophy_ChargeAndRepairThink( entity trigger, entity player )
{
	Assert( IsNewThread(), "Must be threaded off." )
	EndSignal( player, "OnDestroy", "OnDeath", "StartPhaseShift" )
	EndSignal( trigger, "OnDestroy" )

	entity trophy = trigger.GetOwner()
	if ( !IsValid( trophy ) )
		return

	trophy.EndSignal( "OnDestroy" )

	TrophyRepairState state

	OnThreadEnd(
		function() : ( trigger, player, state )
		{
			if ( trigger in file.trophyTriggerEntArray )
				file.trophyTriggerEntArray[ trigger ].fastremovebyvalue( player )

			if ( IsValid( player ) )
			{
				if ( state.tacticalBoosted )
					Trophy_RemoveTacticalSuperCharge( player )

				if ( state.shieldEffectHandle != -1 )
					StatusEffect_Stop( player, state.shieldEffectHandle )

				if ( state.repairingShields )
					EmitSoundOnEntityOnlyToPlayer( player, player, TROPHY_SHIELD_REPAIR_END )
			}

			if ( IsValid( state.shieldFX ) )
				state.shieldFX.Destroy()
		}
	)

	float losLastTime    = -100.0
	float nextRepairTime = 0.0
	int oldArmorTier     = -1

	while ( true )
	{
		if ( !trigger.IsTouching( player ) )
			return

		if ( Trophy_HasLOSToPlayer( trophy, player ) )
			losLastTime = Time()

		bool hasActiveLOS = (losLastTime + TROPHY_LOS_CHARGE_TIMEOUT > Time())

		// Wattson tactical super-charge boost
		if ( hasActiveLOS && !state.tacticalBoosted )
		{
			state.tacticalBoosted = true
			Trophy_AddTacticalSuperCharge( player )
		}
		else if ( !hasActiveLOS && state.tacticalBoosted )
		{
			state.tacticalBoosted = false
			Trophy_RemoveTacticalSuperCharge( player )
		}

		// Shield repair (team-agnostic, clamped to max shields)
		int curShield    = player.GetShieldHealth()
		int maxShield    = player.GetShieldHealthMax()
		bool needsRepair = hasActiveLOS && (maxShield > 0) && (curShield < maxShield)

		if ( needsRepair )
		{
			if ( !state.repairingShields )
			{
				state.repairingShields = true
				EmitSoundOnEntityOnlyToPlayer( player, player, TROPHY_SHIELD_REPAIR_START )
				state.shieldEffectHandle = StatusEffect_AddEndless( player, eStatusEffect.trophy_shield_repair, 1.0 )

				int attachID   = player.LookupAttachment( "CHESTFOCUS" )
				state.shieldFX = StartParticleEffectOnEntity_ReturnEntity( player, GetParticleSystemIndex( TROPHY_PLAYER_SHIELD_CHARGE_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, attachID )
				oldArmorTier   = -1
			}

			if ( IsValid( state.shieldFX ) )
			{
				int armorTier = EquipmentSlot_GetEquipmentTier( player, "armor" )
				if ( armorTier != oldArmorTier )
				{
					oldArmorTier = armorTier
					EffectSetControlPointVector( state.shieldFX, 2, GetFXRarityColorForTier( armorTier ) )
				}
			}

			if ( Time() >= nextRepairTime )
			{
				nextRepairTime = Time() + TROPHY_SHIELD_REPAIR_INTERVAL
				player.SetShieldHealth( minint( curShield + TROPHY_SHIELD_REPAIR_AMOUNT, maxShield ) )
			}
		}
		else if ( state.repairingShields )
		{
			state.repairingShields = false
			EmitSoundOnEntityOnlyToPlayer( player, player, TROPHY_SHIELD_REPAIR_END )

			if ( state.shieldEffectHandle != -1 )
			{
				StatusEffect_Stop( player, state.shieldEffectHandle )
				state.shieldEffectHandle = -1
			}

			if ( IsValid( state.shieldFX ) )
			{
				state.shieldFX.Destroy()
				state.shieldFX = null
			}
		}

		wait 0.1
	}
}

bool function Trophy_HasLOSToPlayer( entity trophy, entity player )
{
	int attachID       = trophy.LookupAttachment( "fx_center" )
	vector startOrigin = trophy.GetAttachmentOrigin( attachID )

	int traceMask            = TRACE_MASK_SOLID | CONTENTS_WINDOW_NOCOLLIDE
	array<entity> ignoreEnts = GetPlayerArray_AliveConnected()
	ignoreEnts.append( trophy )

	vector midPoint = (player.EyePosition() + player.GetWorldSpaceCenter()) * 0.5
	array<vector> testEndVectors = [
		player.EyePosition(),
		midPoint,
		player.GetWorldSpaceCenter()
	]

	foreach ( vector testVector in testEndVectors )
	{
		TraceResults traceResults = TraceLineHighDetail( startOrigin, testVector, ignoreEnts, traceMask, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
		if ( traceResults.fraction == 1.0 )
			return true
	}

	return false
}

void function Trophy_CheckForGeoIntersection( entity trophy )
{
	Assert( IsNewThread(), "Must be threaded off." )
	trophy.EndSignal( "OnDestroy" )

	while ( true )
	{
		array<entity> ignoreEnts = GetPlayerArray_Alive()
		ignoreEnts.append( trophy )

		vector startPos      = trophy.GetOrigin() + (trophy.GetUpVector() * 32)
		vector endPos        = startPos + trophy.GetUpVector()
		TraceResults results = TraceHull( startPos, endPos, TROPHY_INTERSECTION_BOUND_MINS, TROPHY_INTERSECTION_BOUND_MAXS, ignoreEnts, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )

		if ( results.startSolid && IsValid( results.hitEnt ) )
		{
			string hitEntClassname = results.hitEnt.GetClassName()
			if ( hitEntClassname == "phys_bone_follower" || hitEntClassname == "func_brush" || hitEntClassname == "script_mover" || hitEntClassname == "func_brush_lightweight" || hitEntClassname == "prop_dynamic" )
			{
				Trophy_DestroyExplosion( trophy )
				trophy.Destroy()
				return
			}
		}

		wait 0.25
	}
}

void function Trophy_InterceptProjectiles( entity trophy )
{
	Assert( IsNewThread(), "Must be threaded off." )
	trophy.EndSignal( "OnDestroy" )

	int attachmentID        = trophy.LookupAttachment( "handle" )
	vector attachmentOrigin = trophy.GetAttachmentOrigin( attachmentID )

	entity vortexSphere = CreateEntity( "vortex_sphere" )
	vortexSphere.kv.spawnflags = SF_BLOCK_OWNER_WEAPON
	vortexSphere.kv.enabled = 0
	vortexSphere.kv.radius = TROPHY_INTERCEPT_PROJECTILE_RANGE
	vortexSphere.kv.height = TROPHY_INTERCEPT_PROJECTILE_RANGE
	vortexSphere.kv.bullet_fov = 360
	vortexSphere.kv.physics_pull_strength = 0
	vortexSphere.kv.physics_side_dampening = 0
	vortexSphere.kv.physics_fov = 360
	vortexSphere.kv.physics_max_mass = 0
	vortexSphere.kv.physics_max_size = 0

	vortexSphere.SetAngles( <0, 0, 0> )
	vortexSphere.SetOrigin( attachmentOrigin )
	vortexSphere.SetMaxHealth( 100 )
	vortexSphere.SetHealth( 100 )

	DispatchSpawn( vortexSphere )
	if ( IsValid( trophy.GetOwner() ) )
		AddToUltimateRealm( trophy.GetOwner(), vortexSphere )

	vortexSphere.SetParent( trophy )

	TrophyVortexData data
	data.trophy = trophy
	file.vortexData[ vortexSphere ] <- data

	Vortex_ConvertToVortexTriggerArea( vortexSphere )
	SetCallback_VortexSphereTriggerOnBulletHit( vortexSphere, Trophy_OnBulletHitVortexTrigger )
	SetCallback_VortexSphereTriggerOnProjectileHit( vortexSphere, Trophy_OnProjectileHitVortexTrigger )

	vortexSphere.Fire( "Enable" )
	vortexSphere.SetInvulnerable()

	OnThreadEnd(
		function() : ( vortexSphere )
		{
			if ( vortexSphere in file.vortexData )
				delete file.vortexData[ vortexSphere ]
			if ( IsValid( vortexSphere ) )
				vortexSphere.Destroy()
		}
	)

	WaitForever()
}

void function Trophy_OnBulletHitVortexTrigger( entity weapon, entity vortexSphere, var damageInfo )
{
	return
}

void function Trophy_OnProjectileHitVortexTrigger( entity weapon, entity vortexSphere, entity attacker, entity projectile, vector contactPos )
{
	if ( !(vortexSphere in file.vortexData) )
		return

	TrophyVortexData data = file.vortexData[ vortexSphere ]
	entity trophy         = data.trophy

	if ( !IsValid( trophy ) || !IsValid( projectile ) )
		return

	if ( !projectile.DoesShareRealms( trophy ) )
		return

	if ( projectile.proj.isPlanted )
		return

	if ( !Trophy_ShouldTargetProjectile( trophy, projectile, contactPos ) )
		return

	if ( Trophy_HasLOSToTarget( trophy, projectile, contactPos ) )
	{
		projectile.RoundOriginAndAnglesToNearestNetworkValue()
		thread Trophy_ZapProjectile( trophy, projectile )
		Trophy_TryCreateArcStar( trophy, projectile )
		projectile.Destroy()
		vortexSphere.Signal( "Trophy_ZappedProjectile" )
	}
}

bool function Trophy_ProjectileIsValidIgnoreType( entity projectile, entity trophy )
{
	var ignoreLegacy = projectile.ProjectileGetWeaponInfoFileKeyField( "trophy_system_ignore" )
	if ( ignoreLegacy == 1 || ignoreLegacy == "1" )
		return true

	var ignore = projectile.ProjectileGetWeaponInfoFileKeyField( "trophy_system_ignores" )
	if ( ignore == "always" )
		return true
	if ( ignore == "friendlyOnly" && IsFriendlyTeam( projectile.GetTeam(), trophy.GetTeam() ) )
		return true
	if ( ignore == "enemyOnly" && !IsFriendlyTeam( projectile.GetTeam(), trophy.GetTeam() ) )
		return true

	return false
}

bool function Trophy_ShouldTargetProjectile( entity trophy, entity projectile, vector contactPos )
{
	if ( Trophy_ProjectileIsValidIgnoreType( projectile, trophy ) )
		return false

	var large = projectile.ProjectileGetWeaponInfoFileKeyField( "trophy_system_intercept_large" )
	if ( large == 1 || large == "1" )
		return true

	vector trophyOrigin = trophy.GetOrigin()
	if ( Distance( trophyOrigin, contactPos ) >= TROPHY_INTERCEPT_PROJECTILE_RANGE )
		return false

	if ( !(trophy in file.projTrackData) )
	{
		table< entity, TrophyProjTrackData > emptyTrack
		file.projTrackData[ trophy ] <- emptyTrack
	}

	table< entity, TrophyProjTrackData > trackTable = file.projTrackData[ trophy ]
	if ( !(projectile in trackTable) )
	{
		TrophyProjTrackData track
		track.firstContactPos = contactPos
		track.savedDir        = projectile.GetVelocity()
		trackTable[ projectile ] <- track
	}

	TrophyProjTrackData track = trackTable[ projectile ]
	vector projectileOrigin   = projectile.GetOrigin()
	vector velDirSaved        = Normalize( track.savedDir )
	vector velDir             = Normalize( projectile.GetVelocity() )
	float newOldDot           = DotProduct( velDir, velDirSaved )

	// Allow outgoing throws originating inside the pylon zone unless they will land inside the zone.
	float firstDistSqr = DistanceSqr( track.firstContactPos, trophyOrigin )
	if ( firstDistSqr <= TROPHY_INTERCEPT_PROJECTILE_RANGE_SQR && newOldDot > 0.0 )
	{
		float predictionTime      = 0.2
		TraceResults traceResults = TraceLineHighDetail( projectileOrigin, projectileOrigin + (projectile.GetVelocity() * predictionTime), [ projectile ], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_PROJECTILE )
		if ( traceResults.fraction < 1.0 )
		{
			float landDistanceSqr = DistanceSqr( traceResults.endPos, trophyOrigin )
			if ( landDistanceSqr >= TROPHY_INTERCEPT_PROJECTILE_RANGE_SQR )
				return false
		}
		else
		{
			return false
		}
	}

	return true
}

bool function Trophy_HasLOSToTarget( entity trophy, entity target, vector contactPos )
{
	if ( !(trophy in file.trophyZapTag) || !IsValid( file.trophyZapTag[ trophy ] ) )
		return false

	vector startOrigin   = file.trophyZapTag[ trophy ].GetOrigin()
	TraceResults results = TraceLineHighDetail( startOrigin, contactPos, [ trophy, target ], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
	return results.fraction == 1.0
}

asset function Trophy_GetZapFX( vector trophyOrigin, entity projectile )
{
	float distSqr = DistanceSqr( trophyOrigin, projectile.GetOrigin() )
	if ( distSqr < TROPHY_INTERCEPT_PROJECTILE_RANGE_MIN_SQR )
		return TROPHY_INTERCEPT_PROJECTILE_CLOSE_FX

	if ( projectile.IsProjectile() )
	{
		var large = projectile.ProjectileGetWeaponInfoFileKeyField( "trophy_system_intercept_large" )
		return (large == 1 || large == "1") ? TROPHY_INTERCEPT_PROJECTILE_LARGE_FX : TROPHY_INTERCEPT_PROJECTILE_SMALL_FX
	}

	return TROPHY_INTERCEPT_PROJECTILE_LARGE_FX
}

string function Trophy_GetZapSound( entity projectile )
{
	if ( projectile.IsProjectile() )
	{
		var large = projectile.ProjectileGetWeaponInfoFileKeyField( "trophy_system_intercept_large" )
		if ( large != 1 && large != "1" )
			return TROPHY_INTERCEPT_SMALL
	}

	return TROPHY_INTERCEPT_LARGE
}

// Upgrade: an intercepted enemy projectile leaves an Arc Star behind.
void function Trophy_TryCreateArcStar( entity trophy, entity projectile )
{
	entity owner = trophy.GetOwner()
	if ( !IsValid( owner ) || !owner.HasPassive( ePassives.PAS_ULT_UPGRADE_THREE ) )
		return

	if ( projectile.GetTeam() == owner.GetTeam() )
		return

	if ( trophy in file.nextArcStarTime && Time() < file.nextArcStarTime[ trophy ] )
		return
	file.nextArcStarTime[ trophy ] <- Time() + TROPHY_ARC_STAR_COOLDOWN

	entity arcStar = SpawnGenericLoot( "mp_weapon_grenade_emp", trophy.GetOrigin() + <0, 0, 60>, <0, 0, 0>, 1 )
	vector throwDir = VectorRotateAxis( AnglesToUp( < 30, 0, 0 > ), <0, 0, 1>, RandomFloatRange( 0, 360 ) )
	FakePhysicsThrow( trophy, arcStar, throwDir * RandomFloatRange( 100, 300 ) )
}

void function Trophy_ZapProjectile( entity trophy, entity projectile )
{
	vector projectileOrigin = projectile.GetOrigin()

	EmitSoundOnEntity( trophy, TROPHY_INTERCEPT_BEAM_SOUND )

	if ( !(trophy in file.trophyZapTag) || !IsValid( file.trophyZapTag[ trophy ] ) )
		return

	entity fakeTag  = file.trophyZapTag[ trophy ]
	asset zapFX     = Trophy_GetZapFX( fakeTag.GetOrigin(), projectile )
	string zapSound = Trophy_GetZapSound( projectile )
	EmitSoundAtPosition( TEAM_UNASSIGNED, projectileOrigin, zapSound, trophy )

	entity beamFX = CreateEntity( "info_particle_system" )
	beamFX.kv.cpoint1 = fakeTag.GetTargetName()
	beamFX.SetValueForEffectNameKey( zapFX )
	beamFX.kv.start_active = 1
	beamFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE
	beamFX.SetOrigin( projectileOrigin )
	DispatchSpawn( beamFX )

	entity trophyOwner = trophy.GetOwner()
	if ( IsValid( trophyOwner ) )
		AddToUltimateRealm( trophyOwner, beamFX )

	OnThreadEnd(
		function() : ( beamFX )
		{
			if ( IsValid( beamFX ) )
				beamFX.Destroy()
		}
	)

	wait 0.3
}

void function Trophy_DestroyExplosion( entity trophy )
{
	int idleAttachID   = trophy.LookupAttachment( "fx_center_spin" )
	vector soundOrigin = trophy.GetAttachmentOrigin( idleAttachID )
	EmitSoundAtPosition( TEAM_ANY, soundOrigin, TROPHY_DESTROY_SOUND, trophy )

	int damageFXID       = GetParticleSystemIndex( TROPHY_DESTROY_FX )
	int damageFXAttachID = trophy.LookupAttachment( "fx_center" )
	entity fx            = StartParticleEffectInWorld_ReturnEntity( damageFXID, trophy.GetAttachmentOrigin( damageFXAttachID ), trophy.GetAttachmentAngles( damageFXAttachID ) )
	if ( IsValid( trophy ) )
	{
		fx.RemoveFromAllRealms()
		fx.AddToOtherEntitysRealms( trophy )
	}
}

void function Trophy_PlayDamagedFX( entity trophy )
{
	if ( trophy.IsMarkedForDeletion() )
		return

	int damageFXID       = GetParticleSystemIndex( TROPHY_DAMAGE_SPARK_FX )
	int damageFXAttachID = trophy.LookupAttachment( "fx_center" )
	StartParticleEffectOnEntity_ReturnEntity( trophy, damageFXID, FX_PATTACH_POINT_FOLLOW, damageFXAttachID )
}

void function Trophy_OnTrophyDamaged( entity trophy, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( !IsValid( attacker ) )
		return

	entity inflictor = DamageInfo_GetInflictor( damageInfo )
	if ( !IsValid( inflictor ) )
		return

	int trapTeam       = trophy.GetTeam()
	int damageSourceID = DamageInfo_GetDamageSourceIdentifier( damageInfo )
	int inflictorTeam  = inflictor.GetTeam()
	bool isGasDamage   = (damageSourceID == eDamageSourceId.damagedef_grenade_gas || damageSourceID == eDamageSourceId.damagedef_gas_exposure)
	bool isFriendlyGas = isGasDamage && IsFriendlyTeam( inflictorTeam, trapTeam ) && (inflictorTeam != TEAM_UNASSIGNED)

	if ( (damageSourceID == eDamageSourceId.mp_weapon_tesla_trap) || isFriendlyGas )
	{
		DamageInfo_ScaleDamage( damageInfo, 0 )
		return
	}
}

void function Trophy_OnTrophyPostDamaged( entity trophy, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( !IsValid( attacker ) )
		return

	entity inflictor = DamageInfo_GetInflictor( damageInfo )
	if ( !IsValid( inflictor ) )
		return

	if ( !IsValid( trophy ) )
		return

	float damage = DamageInfo_GetDamage( damageInfo )
	if ( damage <= 0 )
		return

	DamageInfo_ScaleDamage( damageInfo, 0 )

	int maxHealth   = trophy.GetMaxHealth()
	int health      = trophy.GetHealth()
	float newHealth = max( health - damage, 0.0 )

	if ( newHealth <= 0.0 )
	{
		DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )
		TrackingVision_CreatePOI( eTrackingVisionNetworkedPOITypes.PLAYER_ABILITY_TROPHY_SYSTEM, trophy, trophy.GetOrigin(), attacker.GetTeam(), attacker )
	}

	float healthFrac = newHealth / maxHealth
	float currTime   = Time()
	float lastTime   = (trophy in file.lastDamageFxTime) ? file.lastDamageFxTime[ trophy ] : 0.0
	if ( (healthFrac <= 0.99) && ((currTime - lastTime) >= TROPHY_DAMAGE_FX_INTERVAL) )
	{
		Trophy_PlayDamagedFX( trophy )
		file.lastDamageFxTime[ trophy ] <- currTime
	}

	int damageFlags = DamageInfo_GetCustomDamageType( damageInfo )
	if ( attacker.IsPlayer() && ((damageFlags & DF_MELEE) == 0) )
	{
		attacker.NotifyDidDamage( trophy, 0, DamageInfo_GetDamagePosition( damageInfo ), DamageInfo_GetCustomDamageType( damageInfo ),
			damage, DamageInfo_GetDamageFlags( damageInfo ) | DF_NO_HITBEEP,
			DamageInfo_GetHitGroup( damageInfo ), DamageInfo_GetWeapon( damageInfo ), DamageInfo_GetDistFromAttackOrigin( damageInfo ) )
	}

	trophy.SetHealth( newHealth )
}
#endif // SERVER

#if CLIENT
void function Trophy_OnWeaponStatusUpdate( entity player, var rui, int slot )
{
	if ( slot != OFFHAND_TACTICAL )
		return

	entity tacticalWeapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
	if ( !IsValid( tacticalWeapon ) )
		return

	string weaponName = tacticalWeapon.GetWeaponClassName()
	if ( weaponName != "mp_weapon_tesla_trap" )
		return

	bool activeSuperChargeApplied = tacticalWeapon.HasMod( "interception_pylon_super_charge" )
	RuiSetBool( rui, "rechargeBoosted", activeSuperChargeApplied )
}
#endif

#if CLIENT
void function Trophy_OnPropScriptCreated( entity ent )
{
	if ( ent.GetScriptName() != TROPHY_SYSTEM_NAME )
		return

	thread Trophy_CreateHUDMarker( ent )
}

void function Trophy_CreateHUDMarker( entity trophy )
{
	trophy.EndSignal( "OnDestroy" )

	entity localViewPlayer = GetLocalViewPlayer()
	if ( !Trophy_ShouldShowIcon( localViewPlayer, trophy ) )
		return

	vector pos = trophy.GetOrigin() + ( trophy.GetUpVector() * TROPHY_ICON_HEIGHT )
	var rui = CreateCockpitRui( $"ui/dirty_bomb_marker_icons.rpak", RuiCalculateDistanceSortKey( localViewPlayer.EyePosition(), pos ) )
	RuiSetGameTime( rui, "startTime", Time() )
	RuiTrackFloat3( rui, "pos", trophy, RUI_TRACK_OVERHEAD_FOLLOW )
	RuiKeepSortKeyUpdated( rui, true, "pos" )

	asset icon = $"rui/hud/ultimate_icons/ultimate_wattson_in_world"

	RuiSetImage( rui, "bombImage", icon )
	RuiSetImage( rui, "triggeredImage", icon )

	OnThreadEnd(
		function() : ( rui )
		{
			RuiDestroy( rui )
		}
	)

	WaitForever()
}

bool function Trophy_ShouldShowIcon( entity localViewPlayer, entity trapProxy )
{
	entity owner = trapProxy.GetBossPlayer()

	if ( !IsValid( owner ) )
		return false

	if ( localViewPlayer.GetTeam() != owner.GetTeam() )
		return false

	if ( !GamePlayingOrSuddenDeath() )
		return false

	return true
}

void function TacticalChargeFXThink( entity player, entity cockpit )
{
	player.EndSignal( "EndTacticalChargeRepair" )
	player.EndSignal( "OnDeath" )
	cockpit.EndSignal( "OnDestroy" )

	entity tacticalWeapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )

	if ( !IsValid( tacticalWeapon ) )
		return

	string weaponName = tacticalWeapon.GetWeaponClassName()
	if ( weaponName != "mp_weapon_tesla_trap" )
		return

	tacticalWeapon.EndSignal( "OnDestroy" )

	OnThreadEnd(
		function() : ()
		{
			if ( !EffectDoesExist( file.tacticalChargeFXHandle ) )
				return

			EffectStop( file.tacticalChargeFXHandle, false, true )
		}
	)

	for ( ;; )
	{
		if ( !EffectDoesExist( file.tacticalChargeFXHandle ) )
		{
			file.tacticalChargeFXHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( TACTICAL_CHARGE_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
			EffectSetIsWithCockpit( file.tacticalChargeFXHandle, true )
			EmitSoundOnEntity( player, TROPHY_TACTICAL_CHARGE_SOUND )
		}

		vector controlPoint = <1,1,1>
		EffectSetControlPointVector( file.tacticalChargeFXHandle, 1, controlPoint )
		WaitFrame()
	}
}

void function ArmorChanged( entity player, string equipSlot, int new )
{
	player.Signal( "UpdateShieldRepair" )
}
#endif //
