#if CLIENT
global function MpWeaponBow_Init
#endif
global function OnWeaponStartZoomIn_weapon_bow
global function OnWeaponStartZoomOut_weapon_bow
global function OnWeaponActivate_weapon_bow
global function OnWeaponDeactivate_weapon_bow
global function OnWeaponChargeBegin_weapon_bow
global function OnWeaponChargeLevelIncreased_weapon_bow
global function OnWeaponChargeEnd_weapon_bow
global function OnWeaponPrimaryAttack_weapon_bow

const string BOW_TEMPO = "marksmans_tempo_active"
const string BOW_SHATTER = "shatter_rounds_hipfire"

float function Bow_DrawPower( entity weapon )
{
	// Same polynomial as the reticle callback. The raw fraction can exceed one.
	float draw = weapon.GetWeaponChargeFraction()
	return clamp( ( ( 1.4205 * draw - 1.1607 ) * draw + 0.7338 ) * draw, 0.0, 1.0 )
}

#if CLIENT
const array<asset> BOW_LIGHTS = [ $"P_bow_charge_light_01", $"P_bow_charge_light_02", $"P_bow_charge_light_03" ]
const array<asset> BOW_SQUARE_LIGHTS = [ $"P_bow_charge_light_square_01", $"P_bow_charge_light_square_02", $"P_bow_charge_light_square_03" ]

void function MpWeaponBow_Init()
{
	RegisterSignal( "BowStopDraw" )
	foreach ( fx in BOW_LIGHTS )
		PrecacheParticleSystem( fx )
	foreach ( fx in BOW_SQUARE_LIGHTS )
		PrecacheParticleSystem( fx )
	foreach ( fx in [ $"p_bow_inspect_front", $"P_bow_inspect_powder", $"P_bow_inspect_mag_thick", $"p_bow_inspect_doodad" ] )
		PrecacheParticleSystem( fx )
}

void function Bow_DrawLights( entity weapon )
{
	weapon.Signal( "BowStopDraw" )
	weapon.EndSignal( "BowStopDraw" )
	weapon.EndSignal( "OnDestroy" )
	entity viewmodel = weapon.GetWeaponViewmodel()
	if ( !IsValid( viewmodel ) )
		return
	viewmodel.EndSignal( "OnDestroy" )

	bool square = weapon.HasMod( "optic_cq_hcog_classic" ) || weapon.HasMod( "optic_cq_hcog_bruiser" )
	string prefix = square ? "HCOG_OG" : "SIGHT"
	if ( weapon.HasMod( "optic_cq_holosight" ) )
		prefix = "HOLO"
	else if ( weapon.HasMod( "optic_ranged_hcog" ) )
		prefix = "ACGS"

	array<int> lights
	for ( int i = 0; i < 3; i++ )
	{
		string tag = prefix + "_LIGHT_0" + (i + 1)
		asset fx = square ? BOW_SQUARE_LIGHTS[i] : BOW_LIGHTS[i]
		int handle = weapon.PlayWeaponEffectReturnViewEffectHandle( fx, $"", tag )
		if ( EffectDoesExist( handle ) )
			lights.append( handle )
	}

	OnThreadEnd(
		function() : ( lights )
		{
			foreach ( handle in lights )
			{
				if ( EffectDoesExist( handle ) )
					EffectStop( handle, false, true )
			}
		}
	)
	while ( true )
	{
		float power = Bow_DrawPower( weapon )
		vector color = weapon.IsWeaponInAds() ? <135,206,235> : <255,122,52>
		foreach ( handle in lights )
		{
			if ( EffectDoesExist( handle ) )
			{
				EffectSetControlPointVector( handle, 1, <power,0,0> )
				EffectSetControlPointVector( handle, 2, color )
			}
		}
		WaitFrame()
	}
}
#endif

void function Bow_SetShatter( entity weapon, bool shatter )
{
	if ( shatter && !weapon.HasMod( BOW_SHATTER ) )
		weapon.AddMod( BOW_SHATTER )
	else if ( !shatter && weapon.HasMod( BOW_SHATTER ) )
		weapon.RemoveMod( BOW_SHATTER )
}

void function OnWeaponStartZoomIn_weapon_bow( entity weapon )
{
	Bow_SetShatter( weapon, false )
}

void function OnWeaponStartZoomOut_weapon_bow( entity weapon )
{
	Bow_SetShatter( weapon, true )
}

void function Bow_ClearShot( entity weapon )
{
	// Remove only the transient shot modifiers. Keep optics and the crate flag.
	foreach ( string mod in weapon.GetMods() )
	{
		if ( mod.find( "charge_lv" ) == 0 || mod.find( "std_charge_dmg_lv" ) == 0 || mod.find( "arrows_shatter_dmg_lv" ) == 0 )
			weapon.RemoveMod( mod )
	}
}

void function Bow_ResetTempo( entity weapon )
{
	weapon.SetScriptInt0( 0 )
	weapon.SetScriptTime0( -1.0 )
	if ( weapon.HasMod( BOW_TEMPO ) )
		weapon.RemoveMod( BOW_TEMPO )
}

void function OnWeaponActivate_weapon_bow( entity weapon )
{
	OnWeaponActivate_weapon_basic_bolt( weapon )
	Bow_SetShatter( weapon, !weapon.IsWeaponInAds() )
	Bow_ResetTempo( weapon )
}

void function OnWeaponDeactivate_weapon_bow( entity weapon )
{
	#if CLIENT
		weapon.Signal( "BowStopDraw" )
	#endif
	Bow_SetShatter( weapon, false )
	Bow_ClearShot( weapon )
	Bow_ResetTempo( weapon )
	weapon.SetWeaponChargeFraction( 0.0 )
}

bool function OnWeaponChargeBegin_weapon_bow( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) || !IsAlive( player ) )
		return false

	#if CLIENT
		// A new draw can be predicted before the previous shot's cleanup arrives.
		Bow_ClearShot( weapon )
		if ( InPrediction() && IsFirstTimePredicted() )
			thread Bow_DrawLights( weapon )
	#endif
	if ( Time() - weapon.GetScriptTime0() > 2.0 )
		Bow_ResetTempo( weapon )

	return true
}

bool function OnWeaponChargeLevelIncreased_weapon_bow( entity weapon )
{
	int level = minint( weapon.GetWeaponChargeLevel() - 1, 5 )
	if ( level > 0 )
	{
		Bow_ClearShot( weapon )
		weapon.AddMod( "charge_lv" + level )
	}
	if ( weapon.GetWeaponChargeLevel() == weapon.GetWeaponChargeLevelMax() )
		weapon.SetScriptTime0( Time() )
	return true
}

#if SERVER
void function Bow_ClearAfterRelease( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	// The engine reads the shot's spread and recoil through the end of this frame.
	WaitFrame()
	Bow_ClearShot( weapon )
}
#endif

void function OnWeaponChargeEnd_weapon_bow( entity weapon )
{
	#if CLIENT
		weapon.Signal( "BowStopDraw" )
	#else
		thread Bow_ClearAfterRelease( weapon )
	#endif
}

var function OnWeaponPrimaryAttack_weapon_bow( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) )
		return 0

	int level = maxint( 0, minint( weapon.GetWeaponChargeLevel() - 1, 5 ) )
	bool shatter = !weapon.IsWeaponInAds()
	Bow_SetShatter( weapon, shatter )
	if ( shatter )
	{
		int tier = level == 5 ? 5 : ( level >= 3 ? 3 : 0 )
		weapon.AddMod( "arrows_shatter_dmg_lv" + tier )
	}
	else if ( level >= 2 )
	{
		weapon.AddMod( "std_charge_dmg_lv" + level )
	}

	// This engine exposes raw draw progress. Apply the bow's cubic speed curve here.
	float power = Bow_DrawPower( weapon )
	float speedScale = 1.0 + power * (shatter ? 0.6 : 1.7)
	#if SERVER
		weapon.SetSoundCodeControllerValue( 100.0 * power )
	#endif
	weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, speedScale, 1.0, shatter )

	float grace = weapon.HasMod( BOW_TEMPO ) ? 0.45 : 0.30
	if ( level == 5 && Time() - weapon.GetScriptTime0() <= grace )
	{
		int count = minint( 2, weapon.GetScriptInt0() + 1 )
		weapon.SetScriptInt0( count )
		if ( count == 2 && !weapon.HasMod( BOW_TEMPO ) )
			weapon.AddMod( BOW_TEMPO )
	}
	else
	{
		Bow_ResetTempo( weapon )
	}
	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}
