// Sentinel. A shield cell charges the rifle for a while, every shot shortens that time.
// Deadeye's Tempo: firing as soon as the bolt is back speeds up the next bolt.

global function MpWeaponSentinel_Init
global function OnWeaponActivate_weapon_sentinel
global function OnWeaponDeactivate_weapon_sentinel
global function OnWeaponPrimaryAttack_weapon_sentinel

global function Sentinel_IsWeapon
global function Sentinel_IsEnergized
global function Sentinel_GetEnergizedFrac
global function Sentinel_GetEnergizingFrac
global function Sentinel_GetEnergizeTime
global function Sentinel_HasConsumable
#if CLIENT
global function Sentinel_GetWeaponForConsumable
#endif

global const string SENTINEL_CLASS = "mp_weapon_sentinel"

const string SENTINEL_ENERGIZED_MOD = "energized"
const string SENTINEL_TEMPO_ACTIVE_MOD = "marksmans_tempo_active"
const string SENTINEL_TEMPO_BUILDUP_MOD = "marksmans_tempo_buildup"
const string SENTINEL_CONSUMABLE = "health_pickup_combo_small"
const string SENTINEL_ENERGIZE_START_NETVAR = "sentinelEnergizeStartTime"
const string SENTINEL_ENERGIZE_ACTIVITY = "ACT_VM_CHARGE_VER4"

// The cell slams in at this part of the animation.
const float SENTINEL_ENERGIZED_ANIM_FRAC = 0.776
// The bolt is back at frame 50 of 63.
const float SENTINEL_RECHAMBER_READY_FRAC = 50.0 / 63.0

// The charge's end is kept in the weapon's flags, above the bits the engine uses.
const int SENTINEL_FLAGS_SHIFT = 3
const int SENTINEL_FLAGS_ENGINE_MASK = 7
const float SENTINEL_FLAGS_TIME_SCALE = 10.0

const asset SENTINEL_CHARGE_FX_1P = $"P_wpn_sentinel_charge_FP"
const asset SENTINEL_CHARGE_FX_3P = $"P_wpn_sentinel_charge_3P"
const string SENTINEL_CHARGE_FX_ATTACH = "muzzle_flash"

#if CLIENT
const asset SENTINEL_CROSSHAIR_RUI = $"ui/crosshair_energize_status_sentinel.rpak"
const asset SENTINEL_BOLT_DOT_RUI = $"ui/crosshair_single_dot_helper.rpak"
#endif

struct
{
	bool settingsLoaded = false
	float energizeTime
	float energizedDuration
	float energizedTimePerShot
	float maxReenergizeFrac
	float tempoGraceBuildup
	float tempoGraceActive
	int tempoRequiredShots

	#if CLIENT
		var crosshairRui
	#endif
} file


void function MpWeaponSentinel_Init()
{
	PrecacheParticleSystem( SENTINEL_CHARGE_FX_1P )
	PrecacheParticleSystem( SENTINEL_CHARGE_FX_3P )

	RegisterSignal( "SentinelDeactivate" )
	RegisterSignal( "SentinelTempoAbort" )
	RegisterSignal( "SentinelEnergizedThink" )
	RegisterSignal( "SentinelBoltDotAbort" )
	RegisterSignal( "SentinelCrosshairAbort" )

	RegisterNetworkedVariable( SENTINEL_ENERGIZE_START_NETVAR, SNDC_PLAYER_GLOBAL, SNVT_TIME, -1.0 )

	#if SERVER
		AddClientCommandCallback( "Sur_ChargeSentinel", ClientCommand_Sur_ChargeSentinel )
	#endif

	#if CLIENT
		RegisterConCommandTriggeredCallback( "+scriptCommand3", Sentinel_TryRequestCharge )
	#endif
}


// Weapon files can't be read yet when the scripts start.
void function Sentinel_LoadSettings()
{
	if ( file.settingsLoaded )
		return

	file.settingsLoaded = true
	file.energizeTime = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energize_activity_time" )
	file.energizedDuration = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energized_duration" )
	file.energizedTimePerShot = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energized_time_consumed_per_shot" )
	file.maxReenergizeFrac = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energized_max_reenergize_frac" )
	file.tempoGraceBuildup = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "marksmans_tempo_grace_time" )
	file.tempoGraceActive = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "marksmans_tempo_grace_time_in_tempo" )
	file.tempoRequiredShots = GetWeaponInfoFileKeyField_GlobalInt( SENTINEL_CLASS, "marksmans_tempo_required_shots" )
}


bool function Sentinel_IsWeapon( entity weapon )
{
	return IsValid( weapon ) && weapon.GetWeaponClassName() == SENTINEL_CLASS
}


bool function Sentinel_HasFullscreenScope( entity weapon )
{
	return weapon.HasMod( "optic_sniper" ) || weapon.HasMod( "optic_sniper_variable" ) || weapon.HasMod( "optic_sniper_threat" )
}


// -------------------------------------------------- Charge ---------------------------------------------------

float function Sentinel_GetEnergizedEndTime( entity weapon )
{
	return float( weapon.GetScriptFlags0() >> SENTINEL_FLAGS_SHIFT ) / SENTINEL_FLAGS_TIME_SCALE
}


bool function Sentinel_IsEnergized( entity weapon )
{
	return Sentinel_IsWeapon( weapon ) && weapon.HasMod( SENTINEL_ENERGIZED_MOD )
}


float function Sentinel_GetEnergizedFrac( entity weapon )
{
	if ( !Sentinel_IsEnergized( weapon ) )
		return 0.0

	Sentinel_LoadSettings()
	return clamp( (Sentinel_GetEnergizedEndTime( weapon ) - Time()) / file.energizedDuration, 0.0, 1.0 )
}


// Seconds from the start of the animation to the charged rifle.
float function Sentinel_GetEnergizeTime( entity weapon )
{
	Sentinel_LoadSettings()

	if ( weapon.IsInCustomActivity() )
	{
		float animTime = weapon.GetCustomActivityDuration() * SENTINEL_ENERGIZED_ANIM_FRAC
		if ( animTime > 1.0 )
			return animTime
	}

	return file.energizeTime
}


// Below zero while the player isn't charging the rifle.
float function Sentinel_GetEnergizingFrac( entity player, entity weapon )
{
	float startTime = player.GetPlayerNetTime( SENTINEL_ENERGIZE_START_NETVAR )
	if ( startTime < 0.0 || !Sentinel_IsWeapon( weapon ) )
		return -1.0

	return clamp( (Time() - startTime) / Sentinel_GetEnergizeTime( weapon ), 0.0, 1.0 )
}


bool function Sentinel_HasConsumable( entity player )
{
	return SURVIVAL_CountItemsInInventory( player, SENTINEL_CONSUMABLE ) > 0
}


void function Sentinel_StopChargeEffects( entity weapon )
{
	weapon.StopWeaponEffect( SENTINEL_CHARGE_FX_1P, SENTINEL_CHARGE_FX_3P )
}


void function Sentinel_StartChargeEffects( entity weapon )
{
	Sentinel_StopChargeEffects( weapon )

	// The full-screen scopes would have the glow right in front of the lens.
	asset effect1p = Sentinel_HasFullscreenScope( weapon ) ? $"" : SENTINEL_CHARGE_FX_1P
	weapon.PlayWeaponEffect( effect1p, SENTINEL_CHARGE_FX_3P, SENTINEL_CHARGE_FX_ATTACH, true )
}


#if SERVER
bool function ClientCommand_Sur_ChargeSentinel( entity player, array<string> args )
{
	if ( !IsValid( player ) || !IsAlive( player ) || Bleedout_IsBleedingOut( player ) )
		return true

	if ( player.GetPlayerNetTime( SENTINEL_ENERGIZE_START_NETVAR ) >= 0.0 )
		return true

	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !Sentinel_IsWeapon( weapon ) || weapon.IsReloading() || weapon.IsInCustomActivity() )
		return true

	// The bolt is still moving.
	if ( Time() < weapon.GetScriptTime0() )
		return true

	Sentinel_LoadSettings()
	if ( Sentinel_GetEnergizedFrac( weapon ) > file.maxReenergizeFrac || !Sentinel_HasConsumable( player ) )
		return true

	thread Sentinel_EnergizeThread( player, weapon )
	return true
}


void function Sentinel_EnergizeThread( entity player, entity weapon )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "BleedOut_OnStartDying" )
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( "SentinelDeactivate" )

	bool animated = weapon.StartCustomActivity( SENTINEL_ENERGIZE_ACTIVITY, WCAF_ISINTERRUPTIBLE )
	float endTime = Time() + Sentinel_GetEnergizeTime( weapon )
	player.SetPlayerNetTime( SENTINEL_ENERGIZE_START_NETVAR, Time() )

	OnThreadEnd(
		function() : ( player )
		{
			if ( IsValid( player ) )
				player.SetPlayerNetTime( SENTINEL_ENERGIZE_START_NETVAR, -1.0 )
		}
	)

	while ( Time() < endTime )
	{
		WaitFrame()

		if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
			return

		// Sprinting, firing or meleeing stops the animation.
		if ( animated && !weapon.IsInCustomActivity() )
			return
	}

	if ( !Sentinel_HasConsumable( player ) )
		return

	SURVIVAL_RemoveFromPlayerInventory( player, SENTINEL_CONSUMABLE, 1 )
	Sentinel_SetEnergizedEndTime( weapon, Time() + file.energizedDuration )
	if ( !weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		weapon.AddMod( SENTINEL_ENERGIZED_MOD )
	weapon.SetWeaponChargeFractionForced( 1.0 )
	Sentinel_StartChargeEffects( weapon )
	thread Sentinel_EnergizedThink( weapon )

	Remote_CallFunction_NonReplay( player, "ServerCallback_RefreshInventoryAndWeaponInfo" )
}


void function Sentinel_SetEnergizedEndTime( entity weapon, float endTime )
{
	int packed = int( max( endTime, 0.0 ) * SENTINEL_FLAGS_TIME_SCALE ) << SENTINEL_FLAGS_SHIFT
	weapon.SetScriptFlags0( packed | (weapon.GetScriptFlags0() & SENTINEL_FLAGS_ENGINE_MASK) )
}


void function Sentinel_EnergizedThink( entity weapon )
{
	weapon.Signal( "SentinelEnergizedThink" )
	weapon.EndSignal( "SentinelEnergizedThink" )
	weapon.EndSignal( "OnDestroy" )

	while ( Time() < Sentinel_GetEnergizedEndTime( weapon ) )
		wait 0.1

	Sentinel_SetEnergizedEndTime( weapon, 0.0 )
	weapon.RemoveMod( SENTINEL_ENERGIZED_MOD )
	weapon.SetWeaponChargeFractionForced( 0.0 )
	Sentinel_StopChargeEffects( weapon )
}
#endif // SERVER


// --------------------------------------------- Deadeye's Tempo -----------------------------------------------
// ScriptTime0 is the moment the next shot is perfect, ScriptInt0 the number of perfect shots.

void function Sentinel_ClearTempo( entity weapon )
{
	weapon.SetScriptInt0( 0 )
	weapon.RemoveMod( SENTINEL_TEMPO_ACTIVE_MOD )
	weapon.RemoveMod( SENTINEL_TEMPO_BUILDUP_MOD )
}


void function Sentinel_UpdateTempoOnFire( entity weapon )
{
	Sentinel_LoadSettings()
	weapon.Signal( "SentinelTempoAbort" )
	weapon.RemoveMod( SENTINEL_TEMPO_BUILDUP_MOD )

	float graceTime = weapon.HasMod( SENTINEL_TEMPO_ACTIVE_MOD ) ? file.tempoGraceActive : file.tempoGraceBuildup
	if ( Time() <= weapon.GetScriptTime0() + graceTime )
	{
		int shots = minint( weapon.GetScriptInt0() + 1, file.tempoRequiredShots )
		weapon.SetScriptInt0( shots )
		if ( shots < file.tempoRequiredShots )
			weapon.AddMod( SENTINEL_TEMPO_BUILDUP_MOD )
		else if ( !weapon.HasMod( SENTINEL_TEMPO_ACTIVE_MOD ) )
			weapon.AddMod( SENTINEL_TEMPO_ACTIVE_MOD )
	}
	else
	{
		Sentinel_ClearTempo( weapon )
	}

	float fireCooldown = 1.0 / weapon.GetWeaponSettingFloat( eWeaponVar.fire_rate )
	float perfectDelay = fireCooldown + weapon.GetWeaponSettingFloat( eWeaponVar.rechamber_time ) * SENTINEL_RECHAMBER_READY_FRAC
	weapon.SetScriptTime0( Time() + perfectDelay )

	#if SERVER
		float nextGraceTime = weapon.HasMod( SENTINEL_TEMPO_ACTIVE_MOD ) ? file.tempoGraceActive : file.tempoGraceBuildup
		thread Sentinel_TempoFadeoff( weapon, perfectDelay + nextGraceTime )
	#endif
}


#if SERVER
void function Sentinel_TempoFadeoff( entity weapon, float delay )
{
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( "SentinelDeactivate" )
	weapon.EndSignal( "SentinelTempoAbort" )

	wait delay
	Sentinel_ClearTempo( weapon )
}
#endif // SERVER


// --------------------------------------------- Weapon callbacks ----------------------------------------------

void function OnWeaponActivate_weapon_sentinel( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return

	#if SERVER
		if ( weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		{
			// Clears the charge at once when it ran out or didn't come along to a new weapon.
			weapon.SetWeaponChargeFractionForced( 1.0 )
			thread Sentinel_EnergizedThink( weapon )
		}
	#endif

	if ( weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		Sentinel_StartChargeEffects( weapon )

	#if CLIENT
		if ( player.IsPlayer() && player == GetLocalViewPlayer() )
			thread Sentinel_CrosshairThread( player, weapon )
	#endif
}


void function OnWeaponDeactivate_weapon_sentinel( entity weapon )
{
	weapon.Signal( "SentinelDeactivate" )
	Sentinel_StopChargeEffects( weapon )

	#if CLIENT
		if ( !InPrediction() )
			return
	#endif

	Sentinel_ClearTempo( weapon )
}


var function OnWeaponPrimaryAttack_weapon_sentinel( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return 0

	weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )
	int ammoPerShot = weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )

	#if CLIENT
		if ( !InPrediction() )
			return ammoPerShot

		if ( IsFirstTimePredicted() && weapon.GetWeaponPrimaryClipCount() > ammoPerShot && !Sentinel_HasFullscreenScope( weapon ) )
			thread Sentinel_BoltDotThread( player, weapon )
	#endif

	Sentinel_UpdateTempoOnFire( weapon )

	#if SERVER
		if ( weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
			Sentinel_SetEnergizedEndTime( weapon, Sentinel_GetEnergizedEndTime( weapon ) - file.energizedTimePerShot )
	#endif

	return ammoPerShot
}


// -------------------------------------------------- Client ---------------------------------------------------

#if CLIENT
// The Sentinel this item could charge, if the player carries one.
entity function Sentinel_GetWeaponForConsumable( entity player, string ref )
{
	if ( ref != SENTINEL_CONSUMABLE )
		return null

	foreach ( int slot in [ WEAPON_INVENTORY_SLOT_PRIMARY_0, WEAPON_INVENTORY_SLOT_PRIMARY_1 ] )
	{
		entity weapon = player.GetNormalWeapon( slot )
		if ( Sentinel_IsWeapon( weapon ) )
			return weapon
	}

	return null
}


void function Sentinel_TryRequestCharge( entity player )
{
	if ( !IsValid( player ) || player != GetLocalClientPlayer() || player != GetLocalViewPlayer() || !IsAlive( player ) )
		return

	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !Sentinel_IsWeapon( weapon ) || Bleedout_IsBleedingOut( player ) )
		return

	Sentinel_LoadSettings()
	if ( Sentinel_GetEnergizedFrac( weapon ) > file.maxReenergizeFrac )
	{
		AnnouncementMessageRight( player, Localize( "#WPN_SENTINEL_ENERGIZE_FULL" ) )
		return
	}

	if ( !Sentinel_HasConsumable( player ) )
	{
		AnnouncementMessageRight( player, Localize( "#WPN_SENTINEL_ENERGIZE_CONSUMABLE_REQUIRED", "1", Localize( "#SURVIVAL_PICKUP_HEALTH_COMBO_SMALL" ) ) )
		Quickchat( player, eCommsAction.INVENTORY_NEED_SHIELDS )
		return
	}

	player.ClientCommand( "Sur_ChargeSentinel" )
}


void function Sentinel_CrosshairThread( entity player, entity weapon )
{
	weapon.Signal( "SentinelCrosshairAbort" )
	weapon.EndSignal( "SentinelCrosshairAbort" )
	weapon.EndSignal( "SentinelDeactivate" )
	weapon.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	var rui = CreateCockpitPostFXRui( SENTINEL_CROSSHAIR_RUI, HUD_Z_BASE )
	file.crosshairRui = rui
	RuiSetBool( rui, "isActive", false )
	RuiSetFloat3( rui, "energizeColor", SrgbToLinear( <134, 255, 221> / 255.0 ) )
	RuiSetFloat( rui, "offset", 0.05 )

	OnThreadEnd(
		function() : ( rui )
		{
			if ( file.crosshairRui == rui )
				file.crosshairRui = null
			RuiDestroyIfAlive( rui )
		}
	)

	while ( true )
	{
		bool active = weapon.HasMod( SENTINEL_ENERGIZED_MOD ) && player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon
		RuiSetBool( rui, "isActive", active )
		if ( active )
		{
			RuiSetFloat( rui, "energizeFrac", Sentinel_GetEnergizedFrac( weapon ) )
			RuiSetFloat( rui, "adsFrac", player.GetZoomFrac() )
		}
		WaitFrame()
	}
}


// A dot in the middle of the screen while the bolt moves, for the perfect shot.
void function Sentinel_BoltDotThread( entity player, entity weapon )
{
	weapon.Signal( "SentinelBoltDotAbort" )
	weapon.EndSignal( "SentinelBoltDotAbort" )
	weapon.EndSignal( "SentinelDeactivate" )
	weapon.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	table<string, var> dot = { rui = null }
	OnThreadEnd(
		function() : ( dot )
		{
			if ( dot.rui != null )
				RuiDestroyIfAlive( dot.rui )
			if ( file.crosshairRui != null )
				RuiSetBool( file.crosshairRui, "isRechambering", false )
		}
	)

	wait 1.0 / weapon.GetWeaponSettingFloat( eWeaponVar.fire_rate )

	if ( file.crosshairRui != null )
		RuiSetBool( file.crosshairRui, "isRechambering", true )

	float duration = weapon.GetWeaponSettingFloat( eWeaponVar.rechamber_time ) * 0.66
	dot.rui = CreateCockpitPostFXRui( SENTINEL_BOLT_DOT_RUI, HUD_Z_BASE )
	RuiSetBool( dot.rui, "isActive", true )
	RuiSetFloat( dot.rui, "birthTime", Time() )
	RuiSetFloat( dot.rui, "deathTime", Time() + duration )
	RuiSetFloat( dot.rui, "dotAlpha", 0.5 )
	RuiSetFloat( dot.rui, "fadeInDuration", 0.1 )
	RuiSetFloat( dot.rui, "fadeOutDuration", 0.2 )

	wait duration
}
#endif // CLIENT
