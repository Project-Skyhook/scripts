global function Arenas_CarePackageAmmo_Init
global function Arenas_CarePackageAmmo_Cleanup

struct
{
    bool initialized = false
    int generation = 0
    table<entity, bool> processedWeapons
    array<entity> spawnedAmmo
} careAmmoFile

void function Arenas_CarePackageAmmo_Init()
{
    if ( careAmmoFile.initialized || !IsArenaMode() )
        return
    careAmmoFile.initialized = true
    AddSpawnCallback( "prop_survival", Arenas_CarePackageAmmo_OnLootSpawned )
}

void function Arenas_CarePackageAmmo_OnLootSpawned( entity loot )
{
    if ( !IsValid( loot ) )
        return
    // SpawnGenericLoot sets this native index before DispatchSpawn, but its
    // caller sets DROPPOD source and parent only after that function returns.
    int index = loot.GetSurvivalInt()
    if ( !SURVIVAL_Loot_IsLootIndexValid( index ) )
        return
    LootData data = SURVIVAL_Loot_GetLootDataByIndex( index )
    if ( data.lootType != eLootType.MAINWEAPON )
        return
    thread Arenas_CarePackageAmmo_AfterSpawn( loot, data, careAmmoFile.generation )
}

void function Arenas_CarePackageAmmo_AfterSpawn( entity weaponLoot, LootData weaponData, int generation )
{
    weaponLoot.EndSignal( "OnDestroy" )
    WaitFrame()
    if ( generation != careAmmoFile.generation || !IsValid( weaponLoot )
        || weaponLoot.e.spawnSource != eSpawnSource.DROPPOD || (weaponLoot in careAmmoFile.processedWeapons) )
        return
    entity pod = weaponLoot.GetParent()
    if ( !IsValid( pod ) || pod.GetScriptName() != CARE_PACKAGE_SCRIPTNAME )
        return // Excludes player drops, map/rack weapons and Lifeline's pod.

    string weaponClass = weaponData.baseWeapon != "" ? weaponData.baseWeapon : weaponData.ref
    string ammoRef = weaponData.ammoType
    // Finite crate weapons already carry their native lifetime/stockpile ammo.
    // Only genuine registered ammo pools may create a loose matching stack.
    if ( weaponData.baseMods.contains( WEAPON_LOCKEDSET_MOD_CRATE )
        || !GetWeaponInfoFileKeyField_GlobalBool( weaponClass, "uses_ammo_pool" )
        || !(ammoRef in eAmmoPoolType) || !SURVIVAL_Loot_IsRefValid( ammoRef ) )
        return
    LootData ammoData = SURVIVAL_Loot_GetLootDataByRef( ammoRef )
    if ( ammoData.lootType != eLootType.AMMO || ammoData.countPerDrop <= 0 )
        return

    array<string> weaponAttachments = ["LOOT_L_TOP", "LOOT_C_TOP", "LOOT_R_TOP"]
    array<string> ammoAttachments = ["LOOT_L_MID", "LOOT_C_MID", "LOOT_R_MID"]
    int side = -1
    float nearestDistance = -1.0
    for ( int i = 0; i < weaponAttachments.len(); ++i )
    {
        int attachment = pod.LookupAttachment( weaponAttachments[i] )
        if ( attachment <= 0 )
            continue
        float distance = DistanceSqr( weaponLoot.GetOrigin(), pod.GetAttachmentOrigin( attachment ) )
        if ( side < 0 || distance < nearestDistance )
        {
            side = i
            nearestDistance = distance
        }
    }
    if ( side < 0 )
        return
    int attachment = pod.LookupAttachment( ammoAttachments[side] )
    if ( attachment <= 0 )
        return

    // Once per original weapon entity, before spawning anything. Reopening,
    // partial ammo pickups, weapon drops or another frame cannot refill it.
    careAmmoFile.processedWeapons[weaponLoot] <- true
    vector angles = pod.GetAttachmentAngles( attachment )
    entity ammo = SpawnGenericLoot( ammoRef, pod.GetAttachmentOrigin( attachment ), angles, ammoData.countPerDrop )
    if ( !IsValid( ammo ) )
        return
    ammo.RemoveFromAllRealms()
    ammo.AddToOtherEntitysRealms( pod )
    SetItemSpawnSource( ammo, eSpawnSource.DROPPOD, pod )
    ammo.SetParent( pod, ammoAttachments[side], true )
    ammo.SetAbsAngles( angles )
    careAmmoFile.spawnedAmmo.append( ammo )
}

void function Arenas_CarePackageAmmo_Cleanup()
{
    ++careAmmoFile.generation // Cancels pending post-spawn work from this round.
    foreach ( entity ammo in careAmmoFile.spawnedAmmo )
        if ( IsValid( ammo ) )
            ammo.Destroy()
    careAmmoFile.spawnedAmmo.clear()
    careAmmoFile.processedWeapons.clear()
}
