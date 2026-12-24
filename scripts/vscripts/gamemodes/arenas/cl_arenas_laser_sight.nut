global function Arenas_LaserSightInit
#if DEVELOPER
global function Arenas_DebugLaserSight
#endif

const asset ARENAS_LASER_SIGHT_EFFECT = $"P_arenas_laser_sight"

struct
{
    bool initialized = false
    int effect = -1
    entity weapon
    entity viewmodel
    asset model = $""
    int attachment = -1
    int mode = -1
    bool nativeBound = false
} file

// Paired weapons have a separate rendered viewmodel in active altHand. Keep
// its particle lifetime independent from the accepted primary laser path.
struct
{
    int effect = -1
    entity weapon
    entity viewmodel
    asset model = $""
    int attachment = -1
    int mode = -1
    bool nativeBound = false
} akimboMateLaserFile

// Native SDK projection accepts real player slots 1..128. Do not use the
// playlist-sized MAX_PLAYERS script variable as the native entity bound.
bool function Arenas_IsLaserSightPlayerReady( entity player )
{
    return IsValid( player ) && player.IsPlayer() && IsAlive( player )
        && player.GetEntIndex() >= 1 && player.GetEntIndex() <= 128
}

bool function Arenas_IsFiniteLaserSightVector( vector value )
{
    // Ordered comparisons reject both NaN and infinity before native FOV
    // projection. Attachment angles can be NaN during a same-entity model swap.
    return value.x == value.x && value.y == value.y && value.z == value.z
        && value.x >= FLT_LOWEST && value.x <= FLT_MAX
        && value.y >= FLT_LOWEST && value.y <= FLT_MAX
        && value.z >= FLT_LOWEST && value.z <= FLT_MAX
}

int function Arenas_GetLaserSightAttachment( entity weapon, entity viewmodel )
{
    if ( weapon.GetWeaponClassName() == ARENAS_AKIMBO_P2020 || weapon.GetWeaponClassName() == "mp_weapon_arenas_wingman" )
    {
        // The rendered model is authoritative while replicated mode and model
        // changes arrive separately. Native single P2020 lacks this emitter.
        int laserAttachment = viewmodel.LookupAttachment( "vfx_lasersight" )
        if ( laserAttachment > 0 )
            return laserAttachment
    }
    return viewmodel.LookupAttachment( "muzzle_flash" )
}

bool function Arenas_IsLaserSightContextCurrent( entity player, entity weapon, entity viewmodel, asset model, int attachment, int hand, int mode )
{
    if ( ArenasRetailPistols_IsLaserSuppressed( weapon, viewmodel ) )
        return false
    if ( !Arenas_IsLaserSightPlayerReady( player ) || GetLocalViewPlayer() != player
        || !IsValid( weapon ) || weapon.GetWeaponOwner() != player
        || player.GetActiveWeapon( hand ) != weapon || !IsValid( viewmodel )
        || weapon.GetWeaponViewmodel() != viewmodel || viewmodel.GetModelName() != model
        || Arenas_GetLaserSightAttachment( weapon, viewmodel ) != attachment )
        return false
    if ( Arenas_IsAkimboRef( weapon.GetWeaponClassName() )
        && (mode < 0 || mode > 1 || weapon.GetScriptInt0() != mode) )
        return false
    if ( hand == eActiveInventorySlot.altHand )
    {
        entity main = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
        if ( !IsValid( main ) || !Arenas_IsAkimboRef( main.GetWeaponClassName() )
            || main.GetScriptInt0() != 0 || main.GetWeaponClassName() != weapon.GetWeaponClassName() )
            return false
    }
    return true
}

void function Arenas_LaserSightInit()
{
    if ( file.initialized )
        return
    file.initialized = true
    RegisterSignal( "Arenas_RestartLaserSightThread" )
    PrecacheParticleSystem( ARENAS_LASER_SIGHT_EFFECT )
    AddCallback_EntitiesDidLoad( Arenas_LaserSightEntitiesLoaded )
}

void function Arenas_LaserSightEntitiesLoaded()
{
    Signal( clGlobal.signalDummy, "Arenas_RestartLaserSightThread" )
    thread Arenas_StartLaserSightThreads()
}

void function Arenas_StartLaserSightThreads()
{
    EndSignal( clGlobal.signalDummy, "Arenas_RestartLaserSightThread" )
    // Mod callbacks can precede Survival's entities-loaded callback. Let that
    // callback register its legacy thread before stopping it and taking over.
    WaitFrame()
    Signal( clGlobal.signalDummy, "RestartLaserSightThread" )
    thread Arenas_LaserSightThink()
    thread Arenas_AkimboMateLaserSightThink()
}

void function Arenas_StopLaserSight()
{
    if ( file.effect != -1 )
        EffectUnbindViewModelTrace( file.effect )
    if ( file.effect != -1 && EffectDoesExist( file.effect ) )
        EffectStop( file.effect, true, false )
    file.effect = -1
    file.weapon = null
    file.viewmodel = null
    file.model = $""
    file.attachment = -1
    file.mode = -1
    file.nativeBound = false
}

void function Arenas_LaserSightThink()
{
    EndSignal( clGlobal.signalDummy, "Arenas_RestartLaserSightThread" )
    OnThreadEnd( Arenas_StopLaserSight )
    while ( true )
    {
        WaitFrame()
        if ( file.effect != -1 && !EffectDoesExist( file.effect ) )
            Arenas_StopLaserSight()
        entity player = GetLocalViewPlayer()
        entity weapon
        bool show = Arenas_IsLaserSightPlayerReady( player )
        if ( show )
        {
            weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
            show = IsValid( weapon ) && !weapon.IsWeaponMelee()
                && (weapon == player.GetNormalWeapon( 0 ) || weapon == player.GetNormalWeapon( 1 ))
                && !weapon.IsWeaponAdsButtonPressed() && !weapon.IsDiscarding() && !weapon.IsReloading()
                && weapon.GetWeaponActivity() != ACT_VM_WEAPON_INSPECT
                && !player.Player_IsFreefalling() && !player.IsThirdPersonShoulderModeOn()
        }
        if ( show )
        {
            array<string> mods = weapon.GetMods()
            show = mods.contains( "laser_sight_l1" ) || mods.contains( "laser_sight_l2" ) || mods.contains( "laser_sight_l3" )
        }
        if ( !show || weapon != file.weapon )
            Arenas_StopLaserSight()
        if ( !show )
            continue
        entity viewmodel = weapon.GetWeaponViewmodel()
        if ( !IsValid( viewmodel ) )
        {
            Arenas_StopLaserSight()
            continue
        }
        int attachment = Arenas_GetLaserSightAttachment( weapon, viewmodel )
        if ( attachment <= 0 )
        {
            Arenas_StopLaserSight()
            continue
        }
        asset model = viewmodel.GetModelName()
        int mode = Arenas_IsAkimboRef( weapon.GetWeaponClassName() ) ? weapon.GetScriptInt0() : -1
        if ( model == $"" || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.mainHand, mode ) )
        {
            Arenas_StopLaserSight()
            continue
        }
        if ( viewmodel != file.viewmodel || model != file.model
            || attachment != file.attachment || mode != file.mode )
            Arenas_StopLaserSight()
        vector muzzle = viewmodel.GetAttachmentOrigin( attachment )
        if ( !Arenas_IsFiniteLaserSightVector( muzzle )
            || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.mainHand, mode ) )
        {
            Arenas_StopLaserSight()
            continue
        }
        if ( file.effect == -1 )
        {
            // Let the native attachment updater follow the rendered muzzle
            // after its pose changes. Copying cached CP0 from a script frame
            // leaves the beam behind the gun during movement. This graph is
            // a viewmodel effect, so its remaining position CPs use the same
            // native inverse FOV conversion as the following attachment.
            file.effect = StartParticleEffectOnEntity( viewmodel, GetParticleSystemIndex( ARENAS_LASER_SIGHT_EFFECT ), FX_PATTACH_POINT_FOLLOW, attachment )
            file.weapon = weapon
            file.viewmodel = viewmodel
            file.model = model
            file.attachment = attachment
            file.mode = mode
        }
        if ( file.effect != -1 && EffectDoesExist( file.effect ) )
        {
            string weaponClass = weapon.GetWeaponClassName()
            float beamCap = weaponClass == "mp_weapon_pdw" ? 18.0 : (weaponClass == "mp_weapon_volt_smg" ? 40.0 : 35.0)
            bool wasBound = file.nativeBound
            file.nativeBound = EffectBindViewModelTrace( file.effect, player.GetEntIndex(), beamCap, 1000.0, attachment )
            if ( wasBound && file.nativeBound )
                continue
            // Initialize a newly created effect, or keep the existing path
            // while native creation is pending. Once bound, the attachment
            // updater owns both positional endpoints in the rendered frame.
            vector angles = viewmodel.GetAttachmentAngles( attachment )
            if ( !Arenas_IsFiniteLaserSightVector( angles )
                || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.mainHand, mode ) )
            {
                Arenas_StopLaserSight()
                continue
            }
            vector ahead = muzzle + AnglesToForward( angles )
            if ( !Arenas_IsFiniteLaserSightVector( ahead ) )
            {
                Arenas_StopLaserSight()
                continue
            }
            vector worldMuzzle = ViewModelToWorldPosition( player.GetEntIndex(), muzzle )
            vector worldAhead = ViewModelToWorldPosition( player.GetEntIndex(), ahead )
            vector worldDirection = worldAhead - worldMuzzle
            float worldDirectionLengthSqr = worldDirection.LengthSqr()
            if ( !Arenas_IsFiniteLaserSightVector( worldDirection )
                || !(worldDirectionLengthSqr > FLT_EPSILON && worldDirectionLengthSqr <= FLT_MAX) )
            {
                Arenas_StopLaserSight()
                continue
            }
            worldDirection.Normalize()
            TraceResults trace = TraceLine( worldMuzzle, worldMuzzle + 1000.0 * worldDirection, player, TRACE_MASK_SHOT, TRACE_COLLISION_GROUP_NONE )
            if ( !Arenas_IsFiniteLaserSightVector( trace.endPos )
                || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.mainHand, mode ) )
            {
                Arenas_StopLaserSight()
                continue
            }
            vector viewmodelHit = WorldToViewModelPosition( player.GetEntIndex(), trace.endPos )
            vector direction = viewmodelHit - muzzle
            float hitDistanceSqr = (trace.endPos - worldMuzzle).LengthSqr()
            if ( !Arenas_IsFiniteLaserSightVector( direction ) || !(direction.LengthSqr() <= FLT_MAX)
                || !(hitDistanceSqr <= FLT_MAX)
                || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.mainHand, mode ) )
            {
                Arenas_StopLaserSight()
                continue
            }
            float beamLength = min( direction.Length(), beamCap )
            if ( direction.LengthSqr() > FLT_EPSILON )
                direction.Normalize()
            else
                direction = <0,0,0>
            // CP0 remains native attachment-following; writing it here would
            // turn it back into a frame-old, explicitly positioned point.
            EffectSetControlPointVector( file.effect, 1, muzzle + direction * beamLength )
            EffectSetControlPointVector( file.effect, 2, viewmodelHit )
            EffectSetControlPointVector( file.effect, 7, <255,45,13> )
            EffectSetControlPointVector( file.effect, 10, <1.0 - clamp((hitDistanceSqr - 2000.0) / 1500.0, 0.0, 1.0),0,0> )
            EffectSetControlPointVector( file.effect, 11, <beamLength,0,0> )
        }
    }
}


void function Arenas_StopAkimboMateLaserSight()
{
    if ( akimboMateLaserFile.effect != -1 )
        EffectUnbindViewModelTrace( akimboMateLaserFile.effect )
    if ( akimboMateLaserFile.effect != -1 && EffectDoesExist( akimboMateLaserFile.effect ) )
        EffectStop( akimboMateLaserFile.effect, true, false )
    akimboMateLaserFile.effect = -1
    akimboMateLaserFile.weapon = null
    akimboMateLaserFile.viewmodel = null
    akimboMateLaserFile.model = $""
    akimboMateLaserFile.attachment = -1
    akimboMateLaserFile.mode = -1
    akimboMateLaserFile.nativeBound = false
}

void function Arenas_AkimboMateLaserSightThink()
{
    EndSignal( clGlobal.signalDummy, "Arenas_RestartLaserSightThread" )
    OnThreadEnd( Arenas_StopAkimboMateLaserSight )
    while ( true )
    {
        WaitFrame()
        if ( akimboMateLaserFile.effect != -1 && !EffectDoesExist( akimboMateLaserFile.effect ) )
            Arenas_StopAkimboMateLaserSight()
        entity player = GetLocalViewPlayer()
        entity main
        entity weapon
        bool show = Arenas_IsLaserSightPlayerReady( player )
        if ( show )
        {
            main = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
            show = IsValid( main ) && Arenas_IsAkimboRef( main.GetWeaponClassName() )
                && main.HasMod( "arenas_akimbo_active" ) && main.GetScriptInt0() == 0
                && (main == player.GetNormalWeapon( 0 ) || main == player.GetNormalWeapon( 1 ))
                && !main.IsWeaponAdsButtonPressed() && !main.IsDiscarding() && !main.IsReloading()
                && main.GetWeaponActivity() != ACT_VM_WEAPON_INSPECT
                && !player.Player_IsFreefalling() && !player.IsThirdPersonShoulderModeOn()
        }
        if ( show )
        {
            int slot = main.GetInventoryIndex()
            weapon = slot >= 0 && slot <= 1 ? player.GetNormalWeapon( slot + 5 ) : null
            show = IsValid( weapon ) && player.GetActiveWeapon( eActiveInventorySlot.altHand ) == weapon
                && weapon.GetWeaponOwner() == player
                && weapon.GetWeaponClassName() == main.GetWeaponClassName()
                && weapon.HasMod( "arenas_akimbo_offhand" )
                && !weapon.IsDiscarding() && !weapon.IsReloading()
                && weapon.GetWeaponActivity() != ACT_VM_WEAPON_INSPECT
        }
        if ( show )
        {
            array<string> mods = weapon.GetMods()
            show = mods.contains( "laser_sight_l1" ) || mods.contains( "laser_sight_l2" ) || mods.contains( "laser_sight_l3" )
        }
        if ( !show || weapon != akimboMateLaserFile.weapon )
            Arenas_StopAkimboMateLaserSight()
        if ( !show )
            continue
        entity viewmodel = weapon.GetWeaponViewmodel()
        if ( !IsValid( viewmodel ) || viewmodel == main.GetWeaponViewmodel() )
        {
            // Never attach a duplicate beam if the two native viewmodel
            // lookups alias before the second replicated hand is ready.
            Arenas_StopAkimboMateLaserSight()
            continue
        }
        int attachment = Arenas_GetLaserSightAttachment( weapon, viewmodel )
        if ( attachment <= 0 )
        {
            Arenas_StopAkimboMateLaserSight()
            continue
        }
        asset model = viewmodel.GetModelName()
        int mode = Arenas_IsAkimboRef( weapon.GetWeaponClassName() ) ? weapon.GetScriptInt0() : -1
        if ( model == $"" || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.altHand, mode ) )
        {
            Arenas_StopAkimboMateLaserSight()
            continue
        }
        if ( viewmodel != akimboMateLaserFile.viewmodel || model != akimboMateLaserFile.model
            || attachment != akimboMateLaserFile.attachment || mode != akimboMateLaserFile.mode )
            Arenas_StopAkimboMateLaserSight()
        vector muzzle = viewmodel.GetAttachmentOrigin( attachment )
        if ( !Arenas_IsFiniteLaserSightVector( muzzle )
            || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.altHand, mode ) )
        {
            Arenas_StopAkimboMateLaserSight()
            continue
        }
        if ( akimboMateLaserFile.effect == -1 )
        {
            akimboMateLaserFile.effect = StartParticleEffectOnEntity( viewmodel, GetParticleSystemIndex( ARENAS_LASER_SIGHT_EFFECT ), FX_PATTACH_POINT_FOLLOW, attachment )
            akimboMateLaserFile.weapon = weapon
            akimboMateLaserFile.viewmodel = viewmodel
            akimboMateLaserFile.model = model
            akimboMateLaserFile.attachment = attachment
            akimboMateLaserFile.mode = mode
        }
        if ( akimboMateLaserFile.effect != -1 && EffectDoesExist( akimboMateLaserFile.effect ) )
        {
            bool wasBound = akimboMateLaserFile.nativeBound
            akimboMateLaserFile.nativeBound = EffectBindViewModelTrace( akimboMateLaserFile.effect, player.GetEntIndex(), 35.0, 1000.0, attachment )
            if ( wasBound && akimboMateLaserFile.nativeBound )
                continue
            vector angles = viewmodel.GetAttachmentAngles( attachment )
            if ( !Arenas_IsFiniteLaserSightVector( angles )
                || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.altHand, mode ) )
            {
                Arenas_StopAkimboMateLaserSight()
                continue
            }
            vector ahead = muzzle + AnglesToForward( angles )
            if ( !Arenas_IsFiniteLaserSightVector( ahead ) )
            {
                Arenas_StopAkimboMateLaserSight()
                continue
            }
            vector worldMuzzle = ViewModelToWorldPosition( player.GetEntIndex(), muzzle )
            vector worldAhead = ViewModelToWorldPosition( player.GetEntIndex(), ahead )
            vector worldDirection = worldAhead - worldMuzzle
            float worldDirectionLengthSqr = worldDirection.LengthSqr()
            if ( !Arenas_IsFiniteLaserSightVector( worldDirection )
                || !(worldDirectionLengthSqr > FLT_EPSILON && worldDirectionLengthSqr <= FLT_MAX) )
            {
                Arenas_StopAkimboMateLaserSight()
                continue
            }
            worldDirection.Normalize()
            TraceResults trace = TraceLine( worldMuzzle, worldMuzzle + 1000.0 * worldDirection, player, TRACE_MASK_SHOT, TRACE_COLLISION_GROUP_NONE )
            if ( !Arenas_IsFiniteLaserSightVector( trace.endPos )
                || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.altHand, mode ) )
            {
                Arenas_StopAkimboMateLaserSight()
                continue
            }
            vector viewmodelHit = WorldToViewModelPosition( player.GetEntIndex(), trace.endPos )
            vector direction = viewmodelHit - muzzle
            float hitDistanceSqr = (trace.endPos - worldMuzzle).LengthSqr()
            if ( !Arenas_IsFiniteLaserSightVector( direction ) || !(direction.LengthSqr() <= FLT_MAX)
                || !(hitDistanceSqr <= FLT_MAX)
                || !Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.altHand, mode ) )
            {
                Arenas_StopAkimboMateLaserSight()
                continue
            }
            float beamLength = min( direction.Length(), 35.0 )
            if ( direction.LengthSqr() > FLT_EPSILON )
                direction.Normalize()
            else
                direction = <0,0,0>
            EffectSetControlPointVector( akimboMateLaserFile.effect, 1, muzzle + direction * beamLength )
            EffectSetControlPointVector( akimboMateLaserFile.effect, 2, viewmodelHit )
            EffectSetControlPointVector( akimboMateLaserFile.effect, 7, <255,45,13> )
            EffectSetControlPointVector( akimboMateLaserFile.effect, 10, <1.0 - clamp((hitDistanceSqr - 2000.0) / 1500.0, 0.0, 1.0),0,0> )
            EffectSetControlPointVector( akimboMateLaserFile.effect, 11, <beamLength,0,0> )
        }
    }
}

#if DEVELOPER
void function Arenas_DebugLaserSight()
{
    entity player = GetLocalViewPlayer()
    printt( "ARENAS_LASER_HANDLE", file.effect, file.effect != -1 && EffectDoesExist( file.effect ), GetParticleSystemIndex( ARENAS_LASER_SIGHT_EFFECT ), "nativeBound", file.nativeBound )
    if ( !Arenas_IsLaserSightPlayerReady( player ) )
        return
    entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
    if ( !IsValid( weapon ) )
        return
    printt( "ARENAS_LASER_ELIGIBILITY", weapon.GetWeaponClassName(), weapon.GetMods().join( " " ), IsAlive( player ), weapon.IsWeaponAdsButtonPressed(), player.Player_IsFreefalling(), player.IsThirdPersonShoulderModeOn() )
    entity viewmodel = weapon.GetWeaponViewmodel()
    if ( !IsValid( viewmodel ) )
        return
    int attachment = Arenas_GetLaserSightAttachment( weapon, viewmodel )
    asset model = viewmodel.GetModelName()
    int mode = Arenas_IsAkimboRef( weapon.GetWeaponClassName() ) ? weapon.GetScriptInt0() : -1
    if ( attachment > 0 && model != $""
        && Arenas_IsLaserSightContextCurrent( player, weapon, viewmodel, model, attachment, eActiveInventorySlot.mainHand, mode ) )
    {
        vector rawMuzzle = viewmodel.GetAttachmentOrigin( attachment )
        if ( !Arenas_IsFiniteLaserSightVector( rawMuzzle ) )
        {
            printt( "ARENAS_LASER_ATTACHMENT_NOT_READY", attachment )
            return
        }
        printt( "ARENAS_LASER_PROJECTION", rawMuzzle, ViewModelToWorldPosition( player.GetEntIndex(), rawMuzzle ), "activity", weapon.GetWeaponActivity(), "reloading", weapon.IsReloading() )
    }
}
#endif
