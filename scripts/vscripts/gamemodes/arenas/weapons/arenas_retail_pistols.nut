#if CLIENT
global function ArenasRetailPistols_IsLaserSuppressed
#endif

global function ArenasRetailPistols_Init
global function OnWeaponActivate_arenas_retail_fusion
global function OnWeaponDeactivate_arenas_retail_fusion
global function OnWeaponPrimaryAttack_arenas_retail_fusion
global function OnWeaponReload_arenas_retail_fusion
global function OnWeaponPrimaryAttack_arenas_retail_wingman
global function ArenasRetailPistols_WeaponDataTable
global function ArenasRetailPistols_EnableLaserAttachments

global const string ARENAS_RETAIL_WINGMAN = "mp_weapon_arenas_wingman"
global const string ARENAS_RETAIL_FUSION = "mp_weapon_arenas_autopistol_fusion"

var function ArenasRetailPistols_WeaponDataTable( string ref )
{
    return GetDataTable( ref == ARENAS_RETAIL_WINGMAN || ref == ARENAS_RETAIL_FUSION
        ? $"datatable/arenas/retail_pistols/weapon_data.rpak"
        : $"datatable/arenas/arenas_weapon_data.rpak" )
}

void function ArenasRetailPistols_EnableLaserAttachments()
{
    foreach ( string weapon in [ARENAS_RETAIL_WINGMAN, ARENAS_RETAIL_FUSION] )
    {
        if ( !SURVIVAL_Loot_IsRefValid( weapon ) )
            continue
        array<string> nativeMods = GetWeaponMods_Global( weapon )
        foreach ( string ref in ["laser_sight_l1", "laser_sight_l2", "laser_sight_l3"] )
        {
            if ( !IsValidAttachment( ref ) || !nativeMods.contains( ref ) )
                continue
            AttachmentData data = GetAttachmentData( ref )
            if ( !data.compatibleWeapons.contains( weapon ) )
                data.compatibleWeapons.append( weapon )
        }
    }
}

struct
{
    bool initialized = false
    #if SERVER
        table<entity, float> lastFusionShot
    #endif
    #if CLIENT
        table<entity, int> laserWindows
    #endif
} retailPistolsFile

#if CLIENT

bool function ArenasRetailPistols_IsLaserSuppressed( entity weapon, entity viewmodel )
{
    return (IsValid( weapon ) && weapon in retailPistolsFile.laserWindows)
        || (IsValid( viewmodel ) && viewmodel in retailPistolsFile.laserWindows)
}

void function ArenasRetailPistols_LaserWindowStart( entity ent, string parameter )
{
    if ( !IsValid( ent ) )
        return
    if ( !(ent in retailPistolsFile.laserWindows) )
        retailPistolsFile.laserWindows[ent] <- 0
    retailPistolsFile.laserWindows[ent]++
}

void function ArenasRetailPistols_LaserWindowStop( entity ent, string parameter )
{
    if ( !(ent in retailPistolsFile.laserWindows) )
        return
    retailPistolsFile.laserWindows[ent]--
    if ( retailPistolsFile.laserWindows[ent] <= 0 )
        delete retailPistolsFile.laserWindows[ent]
}
#endif

void function ArenasRetailPistols_Init()
{
    if ( retailPistolsFile.initialized )
        return
    retailPistolsFile.initialized = true
    foreach ( string ref, string family in { [ARENAS_RETAIL_WINGMAN] = "mp_weapon_wingman", [ARENAS_RETAIL_FUSION] = "mp_weapon_autopistol" } )
    {
        if ( !SURVIVAL_Loot_IsRefValid( ref ) || !SURVIVAL_Loot_IsRefValid( family ) )
            continue
        LootData target = SURVIVAL_Loot_GetLootDataByRef( ref )
        LootData donor = SURVIVAL_Loot_GetLootDataByRef( family )
        target.attachSound = donor.attachSound
        target.pickupSound_1p = donor.pickupSound_1p
        target.pickupSound_3p = donor.pickupSound_3p
        target.carrySound = donor.carrySound
    }
    // Called outside the Arenas playlist gate on both native VM roles.
    PrecacheWeapon( ARENAS_RETAIL_WINGMAN )
    PrecacheWeapon( ARENAS_RETAIL_FUSION )
    RegisterSignal( "Arenas_RetailFusionRegen" )
    #if CLIENT
        RegisterScriptAnimWindowCallbacks( "DisableGunTargetingLaser", ArenasRetailPistols_LaserWindowStart, ArenasRetailPistols_LaserWindowStop )
        thread ArenasRetailPistols_LocalUiThink()
    #endif
}

#if CLIENT
void function ArenasRetailPistols_LocalUiThink()
{
    EndSignal( clGlobal.signalDummy, "OnDestroy" )
    for ( ;; )
    {
        entity player = GetLocalViewPlayer()
        if ( IsValid( player ) && player.IsPlayer() )
            ArenasRetailPistols_UpdateUiSnapshot( player.GetEntIndex(), player.GetEncodedEHandle(), player.GetFOV(), player.IsCloaked( true ) )
        else
            ArenasRetailPistols_UpdateUiSnapshot( 0, 0, 90.0, false )
        WaitFrame()
    }
}
#endif

void function OnWeaponActivate_arenas_retail_fusion( entity weapon )
{
    OnWeaponActivate_weapon_basic_bolt( weapon )
    #if SERVER
        if ( IsValid( weapon ) && weapon.GetWeaponClassName() == ARENAS_RETAIL_FUSION )
        {
            entity owner = weapon.GetWeaponOwner()
            if ( IsValid( owner ) && owner.IsPlayer() && IsAlive( owner ) )
            {
                weapon.Signal( "Arenas_RetailFusionRegen" )
                thread ArenasRetailPistols_FusionReserveThink( weapon, owner )
            }
        }
    #endif
}

void function OnWeaponDeactivate_arenas_retail_fusion( entity weapon )
{
    // Use the real native charge setter; no simulated charge fraction/timer.
    #if CLIENT
        if ( InPrediction() && !IsFirstTimePredicted() )
            return
    #endif
    if ( IsValid( weapon ) && weapon.GetWeaponClassName() == ARENAS_RETAIL_FUSION )
        weapon.SetWeaponChargeFractionForced( 0.0 )
}

void function OnWeaponReload_arenas_retail_fusion( entity weapon, int milestoneIndex )
{
    #if CLIENT
        // Exact current retail client callback prediction boundary.
        if ( !(InPrediction() && IsFirstTimePredicted()) )
            return
    #endif
    if ( IsValid( weapon ) && weapon.GetWeaponClassName() == ARENAS_RETAIL_FUSION )
        weapon.SetWeaponChargeFractionForced( 0.0 )
}

var function OnWeaponPrimaryAttack_arenas_retail_fusion( entity weapon, WeaponPrimaryAttackParams attackParams )
{
    if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != ARENAS_RETAIL_FUSION
        || weapon.GetWeaponChargeFraction() < 1.0 )
        return 0
    // S3 owns input/charge/burst scheduling, ammo, prediction and permissions.
    // This is the same charged bullet entry used by stock Havoc, with the
    // actual fusion WEPN selecting25rps /3 rounds /0.16s burst delay.
    var consumed = OnWeaponPrimaryAttack_weapon_basic_bolt( weapon, attackParams )
    #if SERVER
        retailPistolsFile.lastFusionShot[weapon] <- Time()
    #endif
    return consumed
}

var function OnWeaponPrimaryAttack_arenas_retail_wingman( entity weapon, WeaponPrimaryAttackParams attackParams )
{
    if ( !Arenas_AkimboNativeRetailWingmanAvailable() )
        return 0
    return OnWeaponPrimaryAttack_weapon_basic_bolt( weapon, attackParams )
}

#if SERVER
void function ArenasRetailPistols_FusionReserveThink( entity weapon, entity owner )
{
    weapon.EndSignal( "OnDestroy", "Arenas_RetailFusionRegen" )
    owner.EndSignal( "OnDestroy", "OnDeath" )
    if ( !(weapon in retailPistolsFile.lastFusionShot) )
        retailPistolsFile.lastFusionShot[weapon] <- Time()
    OnThreadEnd( function() : (weapon)
    {
        if ( weapon in retailPistolsFile.lastFusionShot )
            delete retailPistolsFile.lastFusionShot[weapon]
    } )
    float previousTime = Time()
    float credit = 0.0
    for ( ;; )
    {
        WaitFrame()
        if ( !IsValid( weapon ) || !IsValid( owner ) || !IsAlive( owner )
            || weapon.GetWeaponOwner() != owner || weapon.GetWeaponClassName() != ARENAS_RETAIL_FUSION )
            return
        float now = Time()
        float elapsed = max( 0.0, now - previousTime )
        previousTime = now
        bool held = owner.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon && owner.IsInputCommandHeld( IN_ATTACK )
        if ( held || weapon.IsReloading() || weapon.IsDiscarding() || now < retailPistolsFile.lastFusionShot[weapon] + 0.1 )
        {
            credit = 0.0
            continue
        }
        int current = weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
        int capacity = weapon.GetWeaponPrimaryAmmoCountMax( AMMOSOURCE_STOCKPILE )
        if ( current < 0 || capacity < 0 || current >= capacity )
        {
            credit = 0.0
            continue
        }
        // The donor rate is seconds per effective magazine, not rounds/sec.
        // Credit only the real reserve, preserving native magazine/reload state.
        int magazineCapacity = weapon.GetWeaponPrimaryClipCountMax()
        if ( magazineCapacity <= 0 )
            continue
        credit += elapsed * float( magazineCapacity ) / 18.0
        int available = int( credit )
        int addition = minint( available, capacity - current )
        if ( addition > 0 )
        {
            weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, current + addition )
            credit -= float( addition )
        }
    }
}
#endif
