// Sentinel. A shield cell charges the rifle for a while, every shot shortens that time.
// Deadeye's Tempo: firing as soon as the bolt is back speeds up the next bolt.

global function MpWeaponSentinel_Init
global function OnWeaponActivate_weapon_sentinel
global function OnWeaponDeactivate_weapon_sentinel
global function OnWeaponPrimaryAttack_weapon_sentinel

global function ChargedWeapon_IsSupported
global function Rampage_IsWeapon
global function Sentinel_IsEnergized
global function Sentinel_GetEnergizedFrac
global function Sentinel_GetEnergizingFrac
global function Sentinel_GetEnergizeTime
global function ChargedWeapon_HasConsumable
#if CLIENT
global function ChargedWeapon_GetConsumable
global function SniperUlt_CanUseAccelerant
global function Sentinel_GetWeaponForConsumable
#endif

global const string SENTINEL_CLASS = "mp_weapon_sentinel"

const string RAMPAGE_CLASS = "mp_weapon_dragon_lmg"
const string RAMPAGE_CONSUMABLE = "mp_weapon_thermite_grenade"
const asset RAMPAGE_CHAMBER_OPEN_FX = $"P_rampage_chamber_opening"
const asset RAMPAGE_CHARGE_FX_1P = $"P_drg_ignited_amb_FP"
const asset RAMPAGE_CHARGE_FX_3P = $"P_drg_ignited_amb_3P"
const asset RAMPAGE_EXHAUST_1P = $"P_Exhaust_drg_ignited_FP"
const asset RAMPAGE_EXHAUST_3P = $"P_Exhaust_drg_ignited_3P"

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
// Preserve the fractional cost of Rampage shots across repeated updates.
const float SENTINEL_FLAGS_TIME_SCALE = 100.0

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
	float rampageDuration
	float rampageTimePerShot
	float rampageChargeTime
	float rampageMaxFrac
	float tempoGraceBuildup
	float tempoGraceActive
	int tempoRequiredShots

	#if CLIENT
		var crosshairRui
	#endif
} file


void function MpWeaponSentinel_Init()
{
	PrecacheParticleSystem( RAMPAGE_CHAMBER_OPEN_FX )
	PrecacheParticleSystem( RAMPAGE_CHARGE_FX_1P )
	PrecacheParticleSystem( RAMPAGE_CHARGE_FX_3P )
	PrecacheParticleSystem( RAMPAGE_EXHAUST_1P )
	PrecacheParticleSystem( RAMPAGE_EXHAUST_3P )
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
		AddConCommandCallback( "+scriptCommand3", Sentinel_TryRequestCharge )
	#endif
}


// Weapon files can't be read yet when the scripts start.
void function Sentinel_LoadSettings()
{
	if ( file.settingsLoaded )
		return

	file.settingsLoaded = true
	file.rampageDuration = GetWeaponInfoFileKeyField_GlobalFloat( RAMPAGE_CLASS, "energized_duration" )
	file.rampageTimePerShot = GetWeaponInfoFileKeyField_GlobalFloat( RAMPAGE_CLASS, "energized_time_consumed_per_shot" )
	file.rampageChargeTime = GetWeaponInfoFileKeyField_GlobalFloat( RAMPAGE_CLASS, "energize_activity_time" )
	file.rampageMaxFrac = GetWeaponInfoFileKeyField_GlobalFloat( RAMPAGE_CLASS, "energized_max_reenergize_frac" )
	file.energizeTime = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energize_activity_time" )
	file.energizedDuration = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energized_duration" )
	file.energizedTimePerShot = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energized_time_consumed_per_shot" )
	file.maxReenergizeFrac = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "energized_max_reenergize_frac" )
	file.tempoGraceBuildup = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "marksmans_tempo_grace_time" )
	file.tempoGraceActive = GetWeaponInfoFileKeyField_GlobalFloat( SENTINEL_CLASS, "marksmans_tempo_grace_time_in_tempo" )
	file.tempoRequiredShots = GetWeaponInfoFileKeyField_GlobalInt( SENTINEL_CLASS, "marksmans_tempo_required_shots" )
}


bool function Rampage_IsWeapon( entity weapon )
{
	return IsValid( weapon ) && weapon.GetWeaponClassName() == RAMPAGE_CLASS
}


bool function ChargedWeapon_IsSupported( entity weapon )
{
	return IsValid( weapon ) && (weapon.GetWeaponClassName() == SENTINEL_CLASS || Rampage_IsWeapon( weapon ))
}


string function ChargedWeapon_GetConsumable( entity weapon )
{
	return Rampage_IsWeapon( weapon ) ? RAMPAGE_CONSUMABLE : SENTINEL_CONSUMABLE
}


float function ChargedWeapon_GetDuration( entity weapon )
{
	return Rampage_IsWeapon( weapon ) ? file.rampageDuration : file.energizedDuration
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
	return ChargedWeapon_IsSupported( weapon ) && weapon.HasMod( SENTINEL_ENERGIZED_MOD )
}


float function Sentinel_GetEnergizedFrac( entity weapon )
{
	if ( !Sentinel_IsEnergized( weapon ) )
		return 0.0

	Sentinel_LoadSettings()
	return clamp( (Sentinel_GetEnergizedEndTime( weapon ) - Time()) / ChargedWeapon_GetDuration( weapon ), 0.0, 1.0 )
}


// Seconds from the start of the animation to the charged rifle.
float function Sentinel_GetEnergizeTime( entity weapon )
{
	Sentinel_LoadSettings()

	if ( Rampage_IsWeapon( weapon ) )
		return file.rampageChargeTime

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
	if ( startTime < 0.0 || !ChargedWeapon_IsSupported( weapon ) )
		return -1.0

	return clamp( (Time() - startTime) / Sentinel_GetEnergizeTime( weapon ), 0.0, 1.0 )
}


bool function ChargedWeapon_HasConsumable( entity player, entity weapon )
{
	return SURVIVAL_CountItemsInInventory( player, ChargedWeapon_GetConsumable( weapon ) ) > 0
}


void function Sentinel_StopChargeEffects( entity weapon )
{
	if ( Rampage_IsWeapon( weapon ) )
		weapon.StopWeaponEffect( RAMPAGE_CHARGE_FX_1P, RAMPAGE_CHARGE_FX_3P )
	else
		weapon.StopWeaponEffect( SENTINEL_CHARGE_FX_1P, SENTINEL_CHARGE_FX_3P )
}


void function Sentinel_StartChargeEffects( entity weapon )
{
	Sentinel_StopChargeEffects( weapon )

	if ( Rampage_IsWeapon( weapon ) )
	{
		weapon.PlayWeaponEffect( RAMPAGE_CHARGE_FX_1P, RAMPAGE_CHARGE_FX_3P, SENTINEL_CHARGE_FX_ATTACH, true )
		return
	}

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
	if ( !ChargedWeapon_IsSupported( weapon ) || weapon.IsReloading() || weapon.IsInCustomActivity() )
		return true

	// The bolt is still moving.
	if ( !Rampage_IsWeapon( weapon ) && Time() < weapon.GetScriptTime0() )
		return true

	Sentinel_LoadSettings()
	if ( Sentinel_GetEnergizedFrac( weapon ) > (Rampage_IsWeapon( weapon ) ? file.rampageMaxFrac : file.maxReenergizeFrac) || !ChargedWeapon_HasConsumable( player, weapon ) )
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

	bool rampage = Rampage_IsWeapon( weapon )
	bool animated = weapon.StartCustomActivity( SENTINEL_ENERGIZE_ACTIVITY, WCAF_ISINTERRUPTIBLE )
	if ( rampage )
	{
		if ( !animated )
			return
		weapon.PlayWeaponEffectNoCull( RAMPAGE_CHAMBER_OPEN_FX, $"", SENTINEL_CHARGE_FX_ATTACH )
		weapon.EmitWeaponSound_1p3p( "", "weapon_rampage_thermite_charge_3p" )
	}
	float endTime = Time() + Sentinel_GetEnergizeTime( weapon )
	player.SetPlayerNetTime( SENTINEL_ENERGIZE_START_NETVAR, Time() )

	OnThreadEnd(
		function() : ( player, weapon, rampage )
		{
			if ( rampage && IsValid( weapon ) )
				weapon.StopWeaponSound( "weapon_rampage_thermite_charge_3p" )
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

	if ( !ChargedWeapon_HasConsumable( player, weapon ) )
		return

	SURVIVAL_RemoveFromPlayerInventory( player, ChargedWeapon_GetConsumable( weapon ), 1 )
	if ( rampage )
	{
		// The slot can hold a different grenade from the stack just spent.
		entity grenade = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_ANTI_TITAN )
		if ( IsValid( grenade ) && grenade.GetWeaponClassName() == RAMPAGE_CONSUMABLE )
		{
			int remaining = SURVIVAL_CountItemsInInventory( player, RAMPAGE_CONSUMABLE )
			if ( remaining == 0 )
				player.TakeWeaponByEnt( grenade )
			else
				grenade.SetWeaponPrimaryClipCount( minint( remaining, grenade.GetWeaponPrimaryClipCountMax() ) )
		}
	}
	Sentinel_SetEnergizedEndTime( weapon, Time() + ChargedWeapon_GetDuration( weapon ) )
	if ( !weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		weapon.AddMod( SENTINEL_ENERGIZED_MOD )
	weapon.SetWeaponChargeFractionForced( 1.0 )
	Sentinel_StartChargeEffects( weapon )
	thread Sentinel_EnergizedThink( weapon )

	Remote_CallFunction_NonReplay( player, "ServerCallback_RefreshInventoryAndWeaponInfo" )
}


void function Sentinel_SetEnergizedEndTime( entity weapon, float endTime )
{
	int packed = int( max( endTime, 0.0 ) * SENTINEL_FLAGS_TIME_SCALE + 0.5 ) << SENTINEL_FLAGS_SHIFT
	weapon.SetScriptFlags0( packed | (weapon.GetScriptFlags0() & SENTINEL_FLAGS_ENGINE_MASK) )
}


void function Sentinel_EnergizedThink( entity weapon )
{
	weapon.Signal( "SentinelEnergizedThink" )
	weapon.EndSignal( "SentinelEnergizedThink" )
	weapon.EndSignal( "OnDestroy" )

	bool rampage = Rampage_IsWeapon( weapon )
	while ( Time() < Sentinel_GetEnergizedEndTime( weapon ) )
	{
		if ( rampage )
			weapon.SetWeaponChargeFractionForced( Sentinel_GetEnergizedFrac( weapon ) )
		wait 0.1
	}

	if ( rampage )
	{
		weapon.StopWeaponSound( "weapon_rampage_lmg_loop_1p_alt" )
		weapon.StopWeaponSound( "weapon_rampage_lmg_loop_3p_alt" )
		entity owner = weapon.GetWeaponOwner()
		if ( IsValid( owner ) && owner.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon )
			weapon.EmitWeaponSound_1p3p( "weapon_rampage_lmg_charge_end_1p", "weapon_rampage_lmg_charge_end_3p" )
	}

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
			if ( Rampage_IsWeapon( weapon ) && Sentinel_GetEnergizedEndTime( weapon ) > Time() )
				weapon.EmitWeaponSound_1p3p( "weapon_rampage_thermite_charge_04_equip", "" )
			// Clears the charge at once when it ran out or didn't come along to a new weapon.
			weapon.SetWeaponChargeFractionForced( 1.0 )
			thread Sentinel_EnergizedThink( weapon )
		}
	#endif

	if ( weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		Sentinel_StartChargeEffects( weapon )

	#if CLIENT
		if ( Rampage_IsWeapon( weapon ) )
			OnWeaponActivate_weapon_basic_bolt( weapon )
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

	if ( !Rampage_IsWeapon( weapon ) )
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

		if ( !Rampage_IsWeapon( weapon ) && IsFirstTimePredicted() && weapon.GetWeaponPrimaryClipCount() > ammoPerShot && !Sentinel_HasFullscreenScope( weapon ) )
			thread Sentinel_BoltDotThread( player, weapon )
	#endif

	if ( !Rampage_IsWeapon( weapon ) )
		Sentinel_UpdateTempoOnFire( weapon )

	#if SERVER
		if ( weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		{
			bool rampage = Rampage_IsWeapon( weapon )
			if ( rampage )
				weapon.PlayWeaponEffect( RAMPAGE_EXHAUST_1P, RAMPAGE_EXHAUST_3P, SENTINEL_CHARGE_FX_ATTACH, false )
			float cost = rampage ? file.rampageTimePerShot : file.energizedTimePerShot
			Sentinel_SetEnergizedEndTime( weapon, Sentinel_GetEnergizedEndTime( weapon ) - cost )
		}
	#endif

	return ammoPerShot
}


// -------------------------------------------------- Client ---------------------------------------------------

#if CLIENT
// Show the matching weapon on shield cells and Thermite grenades.
entity function Sentinel_GetWeaponForConsumable( entity player, string ref )
{
	if ( ref != SENTINEL_CONSUMABLE && ref != RAMPAGE_CONSUMABLE )
		return null

	foreach ( int slot in [ WEAPON_INVENTORY_SLOT_PRIMARY_0, WEAPON_INVENTORY_SLOT_PRIMARY_1 ] )
	{
		entity weapon = player.GetNormalWeapon( slot )
		if ( ChargedWeapon_IsSupported( weapon ) && ref == ChargedWeapon_GetConsumable( weapon ) )
			return weapon
	}

	return null
}


bool function SniperUlt_CanUseAccelerant( entity player, entity weapon )
{
	if ( player != GetLocalClientPlayer() || player.GetOffhandWeapon( OFFHAND_INVENTORY ) != weapon )
		return false

	if ( WeaponDrivenConsumablesEnabled() )
		return Consumable_CanUseConsumable( player, eConsumableType.ULTIMATE, false )

	return Survival_CanUseHealthPack( player, eHealthPickupType.ULTIMATE, true, false )
}


void function Sentinel_TryRequestCharge( entity player )
{
	if ( !IsValid( player ) || player != GetLocalClientPlayer() || player != GetLocalViewPlayer() || !IsAlive( player ) )
		return

	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( weapon ) || Bleedout_IsBleedingOut( player ) )
		return

	if ( weapon.GetWeaponClassName() == SNIPERULT_WEAPON_NAME )
	{
		if ( SniperUlt_CanUseAccelerant( player, weapon ) )
		{
			if ( WeaponDrivenConsumablesEnabled() )
				Consumable_UseItemByType( player, eConsumableType.ULTIMATE )
			else
				Survival_UseHealthPack( player, SURVIVAL_Loot_GetHealthPickupRefFromType( eHealthPickupType.ULTIMATE ) )
		}
		return
	}

	if ( !ChargedWeapon_IsSupported( weapon ) )
		return

	Sentinel_LoadSettings()
	if ( Sentinel_GetEnergizedFrac( weapon ) > (Rampage_IsWeapon( weapon ) ? file.rampageMaxFrac : file.maxReenergizeFrac) )
	{
		AnnouncementMessageRight( player, Localize( Rampage_IsWeapon( weapon ) ? "#WPN_DRAGON_LMG_ENERGIZE_FULL" : "#WPN_SENTINEL_ENERGIZE_FULL" ) )
		return
	}

	if ( !ChargedWeapon_HasConsumable( player, weapon ) )
	{
		if ( Rampage_IsWeapon( weapon ) )
			AnnouncementMessageRight( player, Localize( "#WPN_DRAGON_LMG_ENERGIZE_CONSUMABLE_REQUIRED", Localize( "#WPN_THERMITE_GRENADE" ) ) )
		else
		{
			AnnouncementMessageRight( player, Localize( "#WPN_SENTINEL_ENERGIZE_CONSUMABLE_REQUIRED", "1", Localize( "#SURVIVAL_PICKUP_HEALTH_COMBO_SMALL" ) ) )
			Quickchat( player, eCommsAction.INVENTORY_NEED_SHIELDS )
		}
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
	RuiSetFloat3( rui, "energizeColor", SrgbToLinear( (Rampage_IsWeapon( weapon ) ? <255, 157, 30> : <134, 255, 221>) / 255.0 ) )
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

	table<string, var> dot = {}
	dot.rui <- null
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
