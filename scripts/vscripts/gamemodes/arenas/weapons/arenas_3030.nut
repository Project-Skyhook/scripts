global function Arenas3030_Init
global function OnWeaponActivate_weapon_arenas_3030
global function OnWeaponDeactivate_weapon_arenas_3030
global function OnWeaponChargeLevelIncreased_weapon_arenas_3030
global function OnWeaponChargeEnd_weapon_arenas_3030
global function OnWeaponPrimaryAttack_weapon_arenas_3030
global function OnWeaponReload_weapon_arenas_3030
global function OnWeaponReadyToFire_weapon_arenas_3030
#if CLIENT
global function OnClientAnimEvent_weapon_arenas_3030
#endif

const string ARENAS3030_ADS_ABORT = "arenas3030_ads_abort"
const string ARENAS3030_HAMMER_ABORT = "arenas3030_hammer_abort"
struct { EnergyChargeWeaponData chargeWeaponData } file

void function Arenas3030_Init()
{
    RegisterSignal( ARENAS3030_ADS_ABORT )
    RegisterSignal( ARENAS3030_HAMMER_ABORT )
    PrecacheParticleSystem( $"P_3030_reload_3p" )
    PrecacheParticleSystem( $"P_3030_reload_FP" )
    PrecacheParticleSystem( $"P_wpn_mflash_Repeater_FP_burn" )
    PrecacheParticleSystem( $"P_wpn_mflash_Repeater_FP_burn_3p" )
    PrecacheWeapon( "mp_weapon_arenas_3030" )
}

void function OnWeaponActivate_weapon_arenas_3030( entity weapon )
{
#if SERVER
    entity owner = weapon.GetWeaponOwner()
    if ( !IsValid( owner ) )
        return
    weapon.Signal( ARENAS3030_ADS_ABORT )
    weapon.RemoveMod( "charged" )
    Arenas3030_ResetReload( weapon )
    thread Arenas3030_ADSThink( owner, weapon )
#endif
#if CLIENT
    if ( InPrediction() )
        thread Arenas3030_HammerPose( weapon, weapon.GetWeaponPrimaryClipCount() == 0 ? 1.0 : 0.0 )
#endif
}

void function OnWeaponDeactivate_weapon_arenas_3030( entity weapon )
{
#if SERVER
    weapon.Signal( ARENAS3030_ADS_ABORT )
    weapon.RemoveMod( "in_ads" )
    weapon.RemoveMod( "charged" )
    Arenas3030_ResetReload( weapon )
#endif
#if CLIENT
    weapon.Signal( ARENAS3030_HAMMER_ABORT )
#endif
    EnergyChargeWeapon_OnWeaponChargeEnd( weapon, file.chargeWeaponData )
}

#if SERVER
void function Arenas3030_ADSThink( entity owner, entity weapon )
{
    owner.EndSignal( "OnDeath" )
    owner.EndSignal( "OnDestroy" )
    weapon.EndSignal( "OnDestroy" )
    weapon.EndSignal( ARENAS3030_ADS_ABORT )
    OnThreadEnd( function() : ( weapon ) {
        if ( IsValid( weapon ) )
            weapon.RemoveMod( "in_ads" )
    } )
    while ( IsValid( owner ) && IsValid( weapon ) && weapon.GetWeaponOwner() == owner )
    {
        bool ads = weapon.IsWeaponInAds() && owner.GetZoomFrac() >= 0.5
        if ( ads && !weapon.HasMod( "in_ads" ) )
            weapon.AddMod( "in_ads" )
        else if ( !ads && weapon.HasMod( "in_ads" ) )
            weapon.RemoveMod( "in_ads" )
        weapon.SetSoundCodeControllerValue( weapon.GetWeaponChargeFraction() )
        WaitFrame()
    }
}
#endif

#if CLIENT
void function Arenas3030_HammerPose( entity weapon, float value )
{
    weapon.Signal( ARENAS3030_HAMMER_ABORT )
    entity owner = weapon.GetWeaponOwner()
    if ( !IsValid( owner ) )
        return
    weapon.EndSignal( "OnDestroy" )
    weapon.EndSignal( ARENAS3030_HAMMER_ABORT )
    owner.EndSignal( "OnDestroy" )
    owner.EndSignal( "OnDeath" )
    while ( IsValid( owner ) && weapon.GetWeaponOwner() == owner )
    {
        entity viewmodel = weapon.GetWeaponViewmodel()
        if ( IsValid( viewmodel ) )
        {
            // The converted donor rig names the hammer blend pose script0.
            // Resolve it on the actual model, rather than writing engine memory.
            viewmodel.SetPoseParameter( "script0", value )
        }
        WaitFrame()
    }
}

void function OnClientAnimEvent_weapon_arenas_3030( entity weapon, string name )
{
    GlobalClientEventHandler( weapon, name )
    if ( name == "weapon_3030_open_hammer" && InPrediction() )
        thread Arenas3030_HammerPose( weapon, 0.0 )
}
#endif

bool function OnWeaponChargeLevelIncreased_weapon_arenas_3030( entity weapon )
{
    if ( weapon.GetWeaponChargeLevel() == 2 && !weapon.HasMod( "charged" ) )
        weapon.AddMod( "charged" )
    return EnergyChargeWeapon_OnWeaponChargeLevelIncreased( weapon, file.chargeWeaponData )
}

void function OnWeaponChargeEnd_weapon_arenas_3030( entity weapon )
{
    weapon.RemoveMod( "charged" )
    EnergyChargeWeapon_OnWeaponChargeEnd( weapon, file.chargeWeaponData )
}

var function OnWeaponPrimaryAttack_weapon_arenas_3030( entity weapon, WeaponPrimaryAttackParams attackParams )
{
    weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )
#if CLIENT
    if ( InPrediction() )
        thread Arenas3030_HammerPose( weapon, 1.0 )
#endif
    return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function Arenas3030_ResetReload( entity weapon )
{
    if ( weapon.HasMod( "segmented_speed_load" ) )
        weapon.RemoveMod( "segmented_speed_load" )
    weapon.SetScriptInt0( 0 )
}

void function OnWeaponReload_weapon_arenas_3030( entity weapon, int milestoneIndex )
{
    // Preserve the genuine donor count: acceleration starts on callback four.
    int count = weapon.GetScriptInt0()
    if ( count >= 3 && !weapon.HasMod( "segmented_speed_load" ) )
        weapon.AddMod( "segmented_speed_load" )
    weapon.SetScriptInt0( count + 1 )
}

void function OnWeaponReadyToFire_weapon_arenas_3030( entity weapon )
{
    if ( !weapon.IsReloading() )
        Arenas3030_ResetReload( weapon )
}
