global function MpAbilityTransportPortal_Init
global function OnWeaponAttemptOffhandSwitch_ability_transport_portal
global function OnWeaponTossPrep_ability_transport_portal
global function OnWeaponTossReleaseAnimEvent_ability_transport_portal
global function OnWeaponDeactivate_ability_transport_portal
global function OnWeaponActivate_ability_transport_portal_datapad
global function OnWeaponDeactivate_ability_transport_portal_datapad
global function OnWeaponPrimaryAttack_ability_transport_portal_datapad
#if SERVER
#else
global function ServerCallback_TransportPortalState
global function ServerCallback_NexusAudio
global function ServerCallback_NexusPositionCue
global function ServerCallback_NexusSquadUse
#endif

const asset NEXUS_MODEL = $"mdl/props/alter_teleporter/alter_teleporter.rmdl"
const asset NEXUS_TOP_MODEL = $"mdl/props/alter_teleporter/alter_teleporter_portal.rmdl"
const asset NEXUS_EMPTY = $"mdl/dev/empty_model.rmdl"
const string NEXUS_PAD = "mp_ability_transport_portal_datapad"
const string NEXUS_NAME = "arenas_alter_nexus"
const string NEXUS_CANCEL = "ArenasNexusCancel"
const string NEXUS_ROOT_END = "ArenasNexusRootEnd"
const string NEXUS_USE_CMD = "arenas_nexus_use"
const string NEXUS_DISMANTLE_CMD = "arenas_nexus_dismantle"
const string NEXUS_CANCEL_CMD = "arenas_nexus_cancel"
const float NEXUS_LIFETIME = 120.0
const float NEXUS_ENDLESS = 1000000.0
const float NEXUS_RANGE = 32000.0
const float NEXUS_USE_HOLD = 0.3
const float NEXUS_TRAVEL_SPEED = 1800.0
const float NEXUS_TRAVEL_TIME_MIN = 0.8
const float NEXUS_TRAVEL_TIME_MAX = 10.0
const float NEXUS_AIM_START = 0.995
const float NEXUS_AIM_HOLD = 0.985
const string NEXUS_AUDIO_UNTIL = "arenas_nexus_phase_audio_until"

enum NexusSound
{
    PLACE, IDLE, ACTIVE, DESTROYED, REMOTE_USED, ARRIVAL_FRIEND, ARRIVAL_ENEMY,
    CHASE_BUILD, CHASE_APPEAR, CHASE_LOOP, CHASE_ENDING, CHASE_CLOSE,
    CONFIRM, CHANNEL_1P, CHANNEL_3P, CHANNEL_DOWN_1P, CHANNEL_DOWN_3P, TRAVEL_1P, TRAVEL_3P, COUNT
}
const array<string> NEXUS_SOUNDS = [
    "Alter_Ult_Base_Activate_3p", "Alter_Ult_Base_Idle_Inactive_3p", "Alter_Ult_Base_Idle_Active_3p",
    "Alter_Ult_Base_Destroyed_3p", "Alter_Ult_Base_Alert_RemotelyUsed_3p",
    "Alter_Ult_Base_Alert_ArrivalWarning_Friendly_3p", "Alter_Ult_Base_Alert_ArrivalWarning_Enemy_3p",
    "Alter_Ult_ChasePortal_Channeling_3p", "Arenas_Alter_Ult_ChasePortal_Appear", "Alter_Ult_ChasePortal_Active_3p",
    "Alter_Ult_ChasePortal_Ending_3p", "Arenas_Alter_Ult_ChasePortal_Close", "Alter_Ult_UI_Teleport_Confirm_1p",
    "Alter_Ult_Teleport_Buildup_1p", "Alter_Ult_Teleport_Buildup_3p", "Alter_Ult_Teleport_Buildup_Downed_1p",
    "Alter_Ult_Teleport_Buildup_Downed_3p", "Arenas_Alter_Ult_Travel_1p", "Arenas_Alter_Ult_Travel_3p"
]

const array<asset> NEXUS_FX = [
    $"P_alter_ulti_prop_idle", $"P_alter_ulti_prop_activate", $"P_alter_ulti_prop_idle_top",
    $"P_alter_ulti_prop_activate_top", $"P_alter_ulti_portal_inactive", $"P_alter_ulti_portal_init",
    $"P_alter_ulti_portal_in", $"P_alter_ulti_portal_prop_exp", $"P_alter_ulti_portal_channeling",
    $"P_alter_ulti_portal_announce", $"P_alter_ulti_portal_warp_FP", $"P_alter_ulti_portal_dir_friendly",
    $"P_alter_ulti_portal_dir_enemy", $"P_alter_ulti_portal_warning_friendly", $"P_alter_ulti_portal_warning_enemy"
]

#if SERVER
struct NexusRoot
{
    entity receiver
    entity owner
    entity top
    entity surfaceParent
    vector placement
    vector angles
    vector parentOrigin
    vector parentAngles
    bool hadParent
    float expires
    float nextStateSync
    bool closing
    int users
    table<entity, bool> used
    array<entity> children
    array<int> realms
}
struct NexusChannel
{
    NexusRoot& root
    entity pad
    string previousEquipment
    array<string> previousMods
    int previousClip
    int previousSlot
    bool complete
    bool nativeReady
    float started = -1.0
}
#endif

struct
{
    bool initialized
    #if SERVER
        table<entity, NexusRoot> roots
        table<entity, NexusChannel> channels
        table<entity, float> debounce
        table<entity, bool> holding
    #else
        table<entity, bool> used
        table<entity, float> expires
        table<entity, var> markerRuis
        table<entity, table<entity, bool> > squadUses
        array<entity> receivers
        bool thinking
        entity target
        entity requestedReceiver
        entity channelPad
        float channelStart = -1.0
        float useStart = -1.0
    #endif
} file

void function MpAbilityTransportPortal_Init()
{
    if ( file.initialized ) return
    file.initialized = true
    RegisterSignal( NEXUS_CANCEL )
    RegisterSignal( NEXUS_ROOT_END )
    PrecacheWeapon( "mp_ability_transport_portal" )
    PrecacheWeapon( NEXUS_PAD )
    PrecacheWeapon( "mp_ability_transport_portal_datapad_knocked" )
    PrecacheModel( NEXUS_MODEL )
    PrecacheModel( NEXUS_TOP_MODEL )
    foreach ( asset fx in NEXUS_FX ) PrecacheParticleSystem( fx )
    if ( IsLobby() ) return
    Remote_RegisterClientFunction( "ServerCallback_TransportPortalState", "entity", "bool", "float", -1.0, 1000000.0, 32 )
    Remote_RegisterClientFunction( "ServerCallback_NexusAudio", "entity", "int", 0, NexusSound.COUNT, "bool" )
    Remote_RegisterClientFunction( "ServerCallback_NexusPositionCue", "int", 0, NexusSound.COUNT, "vector", -MAX_WORLD_COORD, MAX_WORLD_COORD, 32 )
    Remote_RegisterClientFunction( "ServerCallback_NexusSquadUse", "entity", "entity" )
    RegisterNetworkedVariableSafe( NEXUS_AUDIO_UNTIL, SNDC_PLAYER_GLOBAL, SNVT_TIME, -1.0 )
    AddCallback_PhaseShiftAudioOverride( Nexus_OwnsPhaseAudio )
    #if SERVER
        AddClientCommandCallback( NEXUS_USE_CMD, Nexus_UseCommand )
        AddClientCommandCallback( NEXUS_DISMANTLE_CMD, Nexus_DismantleCommand )
        AddClientCommandCallback( NEXUS_CANCEL_CMD, Nexus_CancelCommand )
        AddCallback_OnClientConnected( Nexus_OnConnected )
        AddCallback_OnClientDisconnected( Nexus_OnDisconnected )
    #else
        AddConCommandCallback( "+scriptCommand5", Nexus_DismantlePressed )
        AddCreateCallback( "prop_script", Nexus_OnPropCreated )
        AddCallback_OnClientScriptInit( Nexus_ClientBegin )
    #endif
}

bool function Nexus_OwnsPhaseAudio( entity player )
{
    return IsValid( player ) && player.IsPlayer() && player.GetPlayerNetTime( NEXUS_AUDIO_UNTIL ) > Time()
}

bool function Nexus_UseHeld( entity player )
{
    return player.IsInputCommandHeld( IN_USE ) || player.IsInputCommandHeld( IN_USE_LONG )
}

float function Nexus_Aim( entity player, entity receiver )
{
    // Aim at the same position as the world marker. Close up, accept the body too.
    vector dir = player.GetViewVector()
    vector offset = receiver.GetOrigin() - player.EyePosition()
    return max( DotProduct( dir, Normalize( offset ) ), DotProduct( dir, Normalize( offset + <0,0,24> ) ) )
}

bool function Nexus_CanUsePlayer( entity player )
{
    #if SERVER
        if ( IsValid( player ) && player.e.isInPhaseTunnel ) return false
    #endif
    return IsValid( player ) && player.IsPlayer() && IsAlive( player ) &&
        (!IsArenaMode() || Arenas_AreAbilitiesEnabled()) && !player.IsPhaseShiftedOrPending() &&
        !player.ContextAction_IsActive() &&
        StatusEffect_GetSeverity( player, eStatusEffect.silenced ) <= 0.0
}

bool function OnWeaponAttemptOffhandSwitch_ability_transport_portal( entity weapon )
{
    entity player = weapon.GetWeaponOwner()
    return Nexus_CanUsePlayer( player ) && !Bleedout_IsBleedingOut( player ) && weapon.GetWeaponPrimaryClipCount() >= weapon.GetAmmoPerShot()
}

void function OnWeaponTossPrep_ability_transport_portal( entity weapon, WeaponTossPrepParams prepParams )
{
    Grenade_OnWeaponTossPrep( weapon, prepParams )
}

var function OnWeaponTossReleaseAnimEvent_ability_transport_portal( entity weapon, WeaponPrimaryAttackParams attackParams )
{
    weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )
    Nexus_StopDrawSound( weapon )
    entity projectile = ThrowDeployable( weapon, attackParams, 1.0, Nexus_OnPlanted, <0,0,200> )
    if ( !IsValid( projectile ) ) return 0
    #if SERVER
        thread Nexus_ProjectileTimeout( projectile, weapon )
    #endif
    PlayerUsedOffhand( weapon.GetWeaponOwner(), weapon, true, projectile )
    return weapon.GetAmmoPerShot()
}

void function Nexus_OnPlanted( entity projectile )
{
    #if SERVER
        entity owner = projectile.GetOwner()
        entity weapon = projectile.GetWeaponSource()
        vector origin = projectile.GetOrigin()
        TraceResults floor = TraceLine( origin + <0,0,24>, origin - <0,0,48>, [projectile, owner], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
        if ( !IsValid( owner ) || floor.fraction == 1.0 || floor.startSolid || floor.surfaceNormal.z < 0.7 )
        {
            Nexus_Refund( weapon )
            projectile.Destroy()
            return
        }
        vector angles = <0, projectile.proj.savedAngles.y, 0>
        entity surfaceParent = floor.hitEnt
        origin = floor.endPos + <0,0,1>
        if ( !Nexus_PlacementClear( owner, origin, projectile ) )
        {
            Nexus_Refund( weapon )
            projectile.Destroy()
            return
        }
        projectile.Destroy()
        Nexus_Create( owner, origin, angles, surfaceParent )
    #endif
}

#if SERVER
void function Nexus_Refund( entity weapon )
{
    if ( IsValid( weapon ) ) weapon.SetWeaponPrimaryClipCount( minint( weapon.GetWeaponPrimaryClipCountMax(), weapon.GetWeaponPrimaryClipCount() + weapon.GetAmmoPerShot() ) )
}

void function Nexus_ProjectileTimeout( entity projectile, entity weapon )
{
    projectile.EndSignal( "OnDestroy" )
    wait 10.0
    Nexus_Refund( weapon )
    projectile.Destroy()
}

void function Nexus_CopyRealms( entity child, entity surfaceParent )
{
    child.RemoveFromAllRealms()
    child.AddToOtherEntitysRealms( surfaceParent )
    SetTeam( child, surfaceParent.GetTeam() )
}

void function Nexus_WorldSound( entity source, int cue, bool play = true )
{
    if ( !IsValid( source ) ) return
    foreach ( entity listener in GetPlayerArray() )
        if ( (!play || source.DoesShareRealms( listener )) && (!play || DistanceSqr( listener.GetOrigin(), source.GetOrigin() ) <= 6000.0 * 6000.0) )
            Remote_CallFunction_NonReplay( listener, "ServerCallback_NexusAudio", source, cue, play )
}

void function Nexus_PlayerSound( entity player, int firstPersonCue, int worldCue, bool play = true )
{
    if ( !IsValid( player ) ) return
    foreach ( entity listener in GetPlayerArray() )
        if ( (!play || player.DoesShareRealms( listener )) && (listener == player || !play || DistanceSqr( listener.GetOrigin(), player.GetOrigin() ) <= 6000.0 * 6000.0) )
            Remote_CallFunction_NonReplay( listener, "ServerCallback_NexusAudio", player, listener == player ? firstPersonCue : worldCue, play )
}

void function Nexus_PositionSound( NexusRoot root, int cue )
{
    // A destruction cue must outlive its prop. Keep its original realm scope.
    foreach ( entity listener in GetPlayerArray() )
    {
        bool sharesRealm = false
        foreach ( int realm in listener.GetRealms() )
            if ( root.realms.contains( realm ) ) { sharesRealm = true; break }
        if ( sharesRealm && DistanceSqr( listener.GetOrigin(), root.placement ) <= 6000.0 * 6000.0 )
            Remote_CallFunction_NonReplay( listener, "ServerCallback_NexusPositionCue", cue, root.placement )
    }
}

void function Nexus_ArrivalWarning( NexusRoot root, entity user )
{
    if ( !IsValid( root.receiver ) ) return
    foreach ( entity listener in GetPlayerArray() )
        if ( listener.DoesShareRealms( root.receiver ) && DistanceSqr( listener.GetOrigin(), root.placement ) <= 6000.0 * 6000.0 )
            Remote_CallFunction_NonReplay( listener, "ServerCallback_NexusAudio", root.receiver,
                listener.GetTeam() == user.GetTeam() ? NexusSound.ARRIVAL_FRIEND : NexusSound.ARRIVAL_ENEMY, true )
}

bool function Nexus_PointAllowed( entity player, vector origin )
{
    foreach ( string classname in ["trigger_hurt", "trigger_out_of_bounds", "trigger_networked_out_of_bounds", "trigger_no_object_placement", "trigger_no_object_placement_special", "trigger_networked_block_all_op"] )
    {
        foreach ( entity blocker in GetEntArrayByClass_Expensive( classname ) )
            if ( IsValid( blocker ) && player.DoesShareRealms( blocker ) &&
                (blocker.ContainsPoint( origin + <0,0,1> ) || blocker.ContainsPoint( origin + <0,0,36> )) ) return false
    }
    return true
}

bool function Nexus_PlacementClear( entity player, vector origin, entity projectile = null )
{
    array<entity> ignore = [player]
    if ( IsValid( projectile ) ) ignore.append( projectile )
    TraceResults hull = TraceHull( origin, origin + <0,0,0.25>, <-16,-16,0>, <16,16,32>, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
    return !hull.startSolid && !hull.allSolid && hull.fraction >= 0.99 && Nexus_PointAllowed( player, origin )
}

vector ornull function Nexus_FindExit( entity player, entity receiver )
{
    // The receiver itself remains solid. Find a supported full-hull endpoint beside it.
    for ( int ring = 0; ring < 3; ring++ )
    {
        for ( int i = 0; i < 8; i++ )
        {
            vector direction = AnglesToForward( <0, receiver.GetAngles().y + float(i) * 45.0, 0> )
            vector candidate = receiver.GetOrigin() + direction * (64.0 + float(ring) * 32.0) + <0,0,32>
            TraceResults ground = TraceHull( candidate, candidate - <0,0,128>, GetBoundsMin( HULL_HUMAN ), GetBoundsMax( HULL_HUMAN ), player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
            if ( ground.startSolid || ground.allSolid || ground.fraction == 1.0 || ground.hitSky || ground.surfaceNormal.z < 0.7 ) continue
            candidate = ground.endPos + <0,0,1>
            TraceResults clear = TraceHull( candidate, candidate + <0,0,0.25>, GetBoundsMin( HULL_HUMAN ), GetBoundsMax( HULL_HUMAN ), player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
            if ( !clear.startSolid && !clear.allSolid && clear.fraction >= 0.99 && Nexus_PointAllowed( player, candidate ) ) return candidate
        }
    }
    return null
}

entity function Nexus_Create( entity owner, vector origin, vector angles, entity surfaceParent )
{
    foreach ( entity receiver, NexusRoot oldRoot in clone file.roots )
        if ( oldRoot.owner == owner ) Nexus_Close( oldRoot )
    entity receiver = CreatePropScript( NEXUS_MODEL, origin, angles, SOLID_VPHYSICS )
    Nexus_CopyRealms( receiver, owner )
    receiver.SetOwner( owner )
    receiver.SetScriptName( NEXUS_NAME )
    receiver.SetTakeDamageType( DAMAGE_YES )
    receiver.SetMaxHealth( 140 )
    receiver.SetHealth( 140 )
    receiver.SetUsable()
    receiver.SetUsableByGroup( "pilot" )
    receiver.SetUsableDistanceOverride( 200 )
    AddCallback_OnUseEntity( receiver, Nexus_OnUse )
    entity top = CreatePropDynamic( NEXUS_TOP_MODEL, origin, angles )
    Nexus_CopyRealms( top, receiver )
    top.SetParent( receiver, "", true )
    NexusRoot root
    root.receiver = receiver
    root.owner = owner
    root.top = top
    root.surfaceParent = IsValid( surfaceParent ) && !surfaceParent.IsWorld() ? surfaceParent : null
    root.hadParent = IsValid( root.surfaceParent )
    if ( root.hadParent )
    {
        root.parentOrigin = root.surfaceParent.GetOrigin()
        root.parentAngles = root.surfaceParent.GetAngles()
    }
    root.placement = origin
    root.realms = receiver.GetRealms()
    root.angles = angles
    root.expires = PlayerHasPassive( root.owner, ePassives.PAS_ALTER_UPGRADE_ULT_DURATION ) ? NEXUS_ENDLESS : Time() + NEXUS_LIFETIME
    file.roots[receiver] <- root
    receiver.Anim_PlayOnly( "animseq/props/alter_teleporter/prop_alter_teleporter_deploy.rseq" )
    top.Anim_PlayOnly( "animseq/props/alter_teleporter/prop_alter_teleporter_deploy.rseq" )
    Nexus_StartFX( root, receiver, 1 )
    Nexus_StartFX( root, top, 3 )
    Nexus_WorldSound( receiver, NexusSound.PLACE )
    Nexus_BroadcastState( root )
    thread Nexus_Lifetime( root )
    return receiver
}

void function Nexus_BroadcastState( NexusRoot root )
{
    if ( !IsValid( root.receiver ) ) return
    foreach ( entity player in GetPlayerArray() )
        if ( player.DoesShareRealms( root.receiver ) )
        {
            Remote_CallFunction_NonReplay( player, "ServerCallback_TransportPortalState", root.receiver, player in root.used, root.closing ? -1.0 : root.expires )
            foreach ( entity user, bool used in root.used )
                if ( used && IsValid( user ) ) Remote_CallFunction_NonReplay( player, "ServerCallback_NexusSquadUse", root.receiver, user )
        }
}

void function Nexus_OnConnected( entity player )
{
    thread Nexus_SyncConnected( player )
}

void function Nexus_SyncConnected( entity player )
{
    player.EndSignal( "OnDestroy" )
    wait 1.0
    foreach ( entity receiver, NexusRoot root in file.roots ) Nexus_BroadcastState( root )
}

void function Nexus_OnDisconnected( entity player )
{
    foreach ( entity receiver, NexusRoot root in clone file.roots )
    {
        if ( root.owner == player ) Nexus_Close( root )
        if ( player in root.used ) delete root.used[player]
    }
    if ( player in file.debounce ) delete file.debounce[player]
}

void function Nexus_Lifetime( NexusRoot root )
{
    root.receiver.EndSignal( "OnDestroy" )
    root.owner.EndSignal( "OnDestroy", "CleanUpPlayerAbilities" )
    OnThreadEnd( void function() : (root) { Nexus_Close( root ) } )
    wait 0.5
    root.receiver.Anim_PlayOnly( "animseq/props/alter_teleporter/prop_alter_teleporter_idle.rseq" )
    root.top.Anim_PlayOnly( "animseq/props/alter_teleporter/prop_alter_teleporter_idle.rseq" )
    Nexus_StartFX( root, root.receiver, 0 )
    Nexus_StartFX( root, root.top, 2 )
    Nexus_WorldSound( root.receiver, NexusSound.IDLE )
    while ( !root.closing )
    {
        if ( !IsValid( root.owner ) || root.receiver.GetHealth() <= 0 || DistanceSqr( root.receiver.GetOrigin(), root.placement ) > 1.0 ) return
        if ( root.expires != NEXUS_ENDLESS && PlayerHasPassive( root.owner, ePassives.PAS_ALTER_UPGRADE_ULT_DURATION ) )
        {
            root.expires = NEXUS_ENDLESS
            root.nextStateSync = Time()
        }
        if ( Time() >= root.expires ) return
        // Never follow a moving surfaceParent with a destination whose safety has changed.
        if ( root.hadParent && (!IsValid( root.surfaceParent ) || DistanceSqr( root.surfaceParent.GetOrigin(), root.parentOrigin ) > 1.0 || DistanceSqr( root.surfaceParent.GetAngles(), root.parentAngles ) > 0.1) ) return
        if ( IsArenaMode() && !Arenas_AreAbilitiesEnabled() ) return
        if ( Time() >= root.nextStateSync )
        {
            root.nextStateSync = Time() + 2.0
            Nexus_BroadcastState( root )
        }
        wait 0.1
    }
}

entity function Nexus_StartFX( NexusRoot root, entity target, int index )
{
    entity fx = StartParticleEffectOnEntity_ReturnEntity( target, GetParticleSystemIndex( NEXUS_FX[index] ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
    if ( IsValid( fx ) )
    {
        Nexus_CopyRealms( fx, root.receiver )
        root.children.append( fx )
    }
    return fx
}

void function Nexus_Close( NexusRoot root )
{
    if ( root.closing ) return
    root.closing = true
    Nexus_WorldSound( root.receiver, NexusSound.IDLE, false )
    Nexus_WorldSound( root.receiver, NexusSound.ACTIVE, false )
    Nexus_PositionSound( root, NexusSound.DESTROYED )
    Nexus_BroadcastState( root )
    if ( IsValid( root.receiver ) ) root.receiver.Signal( NEXUS_ROOT_END )
    foreach ( entity player, NexusChannel channel in clone file.channels )
        if ( channel.root == root && IsValid( player ) ) player.Signal( NEXUS_CANCEL )
    // A separate tunnel entity owns travel; destruction cannot interrupt inside solid geometry.
    thread Nexus_FinishClose( root )
}

void function Nexus_FinishClose( NexusRoot root )
{
    while ( root.users > 0 ) WaitFrame()
    foreach ( entity child in root.children ) if ( IsValid( child ) ) child.Destroy()
    if ( IsValid( root.top ) ) root.top.Destroy()
    if ( IsValid( root.receiver ) ) root.receiver.Destroy()
    if ( root.receiver in file.roots ) delete file.roots[root.receiver]
}

bool function Nexus_Eligible( entity player, NexusRoot root )
{
    return !root.closing && IsValid( root.receiver ) && IsValid( root.owner ) && Time() < root.expires &&
        Nexus_CanUsePlayer( player ) && player.GetTeam() == root.receiver.GetTeam() && player.DoesShareRealms( root.receiver ) &&
        !(player in root.used) && !(player in file.channels) && DistanceSqr( player.GetOrigin(), root.receiver.GetOrigin() ) <= NEXUS_RANGE * NEXUS_RANGE
}

bool function Nexus_UseCommand( entity player, array<string> args )
{
    if ( args.len() != 1 ) return true
    entity receiver
    try { receiver = GetEntityFromEncodedEHandle( args[0].tointeger() ) }
    catch ( error ) { return true }
    if ( !IsValid( receiver ) || !(receiver in file.roots) ) return true
    NexusRoot root = file.roots[receiver]
    if ( !Nexus_Eligible( player, root ) ) return true
    thread Nexus_HoldUse( player, root )
    return true
}

void function Nexus_HoldUse( entity player, NexusRoot root )
{
    if ( player in file.holding ) return
    file.holding[player] <- true
    OnThreadEnd( void function() : (player) { if ( player in file.holding ) delete file.holding[player] } )
    player.EndSignal( "OnDestroy", "OnDeath", "CleanUpPlayerAbilities", NEXUS_CANCEL )
    root.receiver.EndSignal( "OnDestroy", NEXUS_ROOT_END )
    // The reliable command can arrive before the usercmd carrying Use and aim.
    // Only count consecutive server-validated input toward the hold.
    float deadline = Time() + 0.15
    while ( !Nexus_UseHeld( player ) || Nexus_Aim( player, root.receiver ) < NEXUS_AIM_START )
    {
        if ( Time() >= deadline || !Nexus_Eligible( player, root ) ) return
        WaitFrame()
    }
    float finish = Time() + NEXUS_USE_HOLD
    while ( true )
    {
        if ( !Nexus_Eligible( player, root ) || !Nexus_UseHeld( player ) || Nexus_Aim( player, root.receiver ) < NEXUS_AIM_HOLD ) return
        if ( Time() >= finish ) break
        WaitFrame()
    }
    Nexus_BeginRecall( player, root )
}

void function Nexus_BeginRecall( entity player, NexusRoot root )
{
    if ( !Nexus_Eligible( player, root ) || Nexus_FindExit( player, root.receiver ) == null ) return
    NexusChannel channel
    channel.root = root
    channel.previousSlot = player.GetLastCycleSlot()
    entity equipment = player.GetOffhandWeapon( OFFHAND_EQUIPMENT )
    if ( IsValid( equipment ) )
    {
        channel.previousEquipment = equipment.GetWeaponClassName()
        channel.previousMods = equipment.GetMods()
        channel.previousClip = equipment.GetWeaponPrimaryClipCount()
        player.TakeOffhandWeapon( OFFHAND_EQUIPMENT )
    }
    string padClass = Bleedout_IsBleedingOut( player ) ? "mp_ability_transport_portal_datapad_knocked" : NEXUS_PAD
    player.GiveOffhandWeapon( padClass, OFFHAND_EQUIPMENT, [] )
    channel.pad = player.GetOffhandWeapon( OFFHAND_EQUIPMENT )
    file.channels[player] <- channel
    player.SetSelectedOffhand( eActiveInventorySlot.mainHand, channel.pad )
    thread Nexus_Channel( player, channel )
}

void function Nexus_Channel( entity player, NexusChannel channel )
{
    player.EndSignal( "OnDestroy", "OnDeath", "CleanUpPlayerAbilities", NEXUS_CANCEL, "OnSyncedMeleeVictim" )
    channel.root.receiver.EndSignal( "OnDestroy", NEXUS_ROOT_END )
    entity fx = Nexus_StartFX( channel.root, player, 8 )
    bool knocked = Bleedout_IsBleedingOut( player )
    int firstCue = knocked ? NexusSound.CHANNEL_DOWN_1P : NexusSound.CHANNEL_1P
    int worldCue = knocked ? NexusSound.CHANNEL_DOWN_3P : NexusSound.CHANNEL_3P
    OnThreadEnd( void function() : (player, channel, fx, firstCue, worldCue) {
        if ( IsValid( fx ) ) fx.Destroy()
        Nexus_PlayerSound( player, firstCue, worldCue, false )
        Nexus_EndPad( player, channel )
    } )
    float activateDeadline = Time() + 1.0
    while ( IsValid( channel.pad ) && player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != channel.pad && Time() < activateDeadline ) WaitFrame()
    if ( !IsValid( channel.pad ) || player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != channel.pad ) return
    // GiveOffhandWeapon can activate synchronously, before its return value is bound.
    // Observe the actual equipped weapon rather than depending on that callback order.
    channel.started = Time()
    Remote_CallFunction_NonReplay( player, "ServerCallback_NexusAudio", player, NexusSound.CONFIRM, true )
    Nexus_PlayerSound( player, firstCue, worldCue )
    Nexus_WorldSound( channel.root.receiver, NexusSound.REMOTE_USED )
    Nexus_ArrivalWarning( channel.root, player )
    float deadline = channel.started + (knocked ? 4.0 : 3.0)
    // The native full-charge callback owns the original raise/charge timeline.
    // A separate completion timer races S3's automatic offhand holster.
    while ( !channel.nativeReady )
    {
        if ( Time() >= deadline || !IsAlive( player ) || Bleedout_IsBleedingOut( player ) != knocked || player.IsPhaseShiftedOrPending() || player.e.isInPhaseTunnel ||
            !IsValid( channel.pad ) || player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != channel.pad ||
            !player.DoesShareRealms( channel.root.receiver ) || !Nexus_CanUsePlayer( player ) ) return
        WaitFrame()
    }
    if ( !Nexus_CanUsePlayer( player ) || Bleedout_IsBleedingOut( player ) != knocked || !player.DoesShareRealms( channel.root.receiver ) ) return
    vector ornull exit = Nexus_FindExit( player, channel.root.receiver )
    if ( exit == null || channel.root.closing ) return
    expect vector( exit )
    channel.complete = true
    channel.root.used[player] <- true
    channel.root.receiver.Anim_PlayOnly( "animseq/props/alter_teleporter/prop_alter_teleporter_activate.rseq" )
    Nexus_BroadcastState( channel.root )
    vector start = player.GetOrigin()
    Nexus_EndPad( player, channel )
    thread Nexus_Travel( player, channel.root, start, exit )
    thread Nexus_Chase( channel.root, player, start )
}

void function Nexus_EndPad( entity player, NexusChannel channel )
{
    if ( !(player in file.channels) || file.channels[player].pad != channel.pad ) return
    delete file.channels[player]
    if ( !IsValid( player ) ) return
    entity equipment = player.GetOffhandWeapon( OFFHAND_EQUIPMENT )
    // Another ability/class change owns a replacement. Never remove it or restore over it.
    if ( IsValid( equipment ) && equipment != channel.pad ) return
    if ( IsValid( equipment ) ) player.TakeOffhandWeapon( OFFHAND_EQUIPMENT )
    if ( channel.previousEquipment != "" && IsAlive( player ) )
    {
        player.GiveOffhandWeapon( channel.previousEquipment, OFFHAND_EQUIPMENT, channel.previousMods )
        entity restored = player.GetOffhandWeapon( OFFHAND_EQUIPMENT )
        if ( IsValid( restored ) ) restored.SetWeaponPrimaryClipCount( channel.previousClip )
    }
    if ( IsAlive( player ) && !Bleedout_IsBleedingOut( player ) ) player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, channel.previousSlot )
}

bool function Nexus_DismantleCommand( entity player, array<string> args )
{
    foreach ( entity receiver, NexusRoot root in clone file.roots )
        if ( root.owner == player && IsAlive( player ) && player.DoesShareRealms( receiver ) ) Nexus_Close( root )
    return true
}

bool function Nexus_CancelCommand( entity player, array<string> args )
{
    if ( player in file.channels ) player.Signal( NEXUS_CANCEL )
    return true
}

// The exit can be blocked while the player is still travelling. If so, take the
// closest clear point on the way back to the entrance.
vector function Nexus_FindClearExit( entity player, vector start, vector destination )
{
    const int STEPS = 128
    for ( int i = 0; i < STEPS; ++i )
    {
        vector origin = destination + (start - destination) * (float( i ) / float( STEPS ))
        if ( Nexus_SafeTravelExit( player, origin ) ) return origin
    }
    return start
}

bool function Nexus_SafeTravelExit( entity player, vector origin )
{
    vector mins = GetBoundsMin( HULL_HUMAN )
    vector maxs = GetBoundsMax( HULL_HUMAN )
    TraceResults hull = TraceHull( origin, origin + <0,0,0.25>, mins, maxs, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
    if ( hull.startSolid || hull.allSolid || hull.fraction < 0.99 || !Nexus_PointAllowed( player, origin ) ) return false
    TraceResults floor = TraceHull( origin, origin - <0,0,128>, mins, maxs, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
    return !floor.startSolid && !floor.allSolid && floor.fraction < 1.0 && !floor.hitSky && floor.surfaceNormal.z >= 0.7 && Nexus_PointAllowed( player, floor.endPos + <0,0,1> )
}

void function Nexus_Travel( entity player, NexusRoot root, vector start, vector destination )
{
    if ( !IsValid( player ) || !IsAlive( player ) || player.e.isInPhaseTunnel ) return
    entity tunnel = CreatePropScript( NEXUS_EMPTY, start, <0,0,0> )
    Nexus_CopyRealms( tunnel, player )
    root.users++
    OnThreadEnd( void function() : (root, tunnel, player) {
        root.users--
        Nexus_PlayerSound( player, NexusSound.TRAVEL_1P, NexusSound.TRAVEL_3P, false )
        if ( root.users == 0 )
        {
            Nexus_WorldSound( root.receiver, NexusSound.ACTIVE, false )
            if ( !root.closing ) Nexus_WorldSound( root.receiver, NexusSound.IDLE )
        }
        if ( IsValid( tunnel ) ) tunnel.Destroy()
    } )
    float phaseTime = clamp( Distance( start, destination ) / NEXUS_TRAVEL_SPEED, NEXUS_TRAVEL_TIME_MIN, NEXUS_TRAVEL_TIME_MAX )
    player.SetPlayerNetTime( NEXUS_AUDIO_UNTIL, Time() + phaseTime + 0.25 )
    Nexus_PlayerSound( player, NexusSound.TRAVEL_1P, NexusSound.TRAVEL_3P )
    Nexus_WorldSound( root.receiver, NexusSound.IDLE, false )
    Nexus_WorldSound( root.receiver, NexusSound.ACTIVE )
    waitthread Nexus_MoveThroughVoid( player, tunnel, start, destination, phaseTime )
}

void function Nexus_MoveThroughVoid( entity player, entity tunnel, vector start, vector destination, float phaseTime )
{
    player.EndSignal( "OnDeath", "OnDestroy", "CleanUpPlayerAbilities" )
    tunnel.EndSignal( "OnDestroy" )

    entity mover = CreateScriptMover( start, player.GetAngles() )
    Nexus_CopyRealms( mover, player )

    // Loot carriers and knocked players have their weapons put away already
    bool holster = !SURVIVAL_IsPlayerCarryingLoot( player ) && !Bleedout_IsBleedingOut( player )
    bool crouched = player.IsCrouched()

    player.Zipline_Stop()
    player.ClearTraverse()
    player.SetPredictionEnabled( false )
    player.FreezeControlsOnServer()
    player.SetPlayerNetBool( "pingEnabled", false )
    if ( player.IsPhaseShifted() ) CancelPhaseShift( player )
    if ( holster ) HolsterAndDisableWeapons( player )
    player.e.isInPhaseTunnel = true

    OnThreadEnd( void function() : (player, mover, holster) {
        if ( IsValid( player ) )
        {
            vector angles = player.GetAngles()
            player.ClearParent()
            player.SetAbsAngles( <0, angles.y, 0> )
            player.SetPredictionEnabled( true )
            player.UnfreezeControlsOnServer()
            player.SetPlayerNetBool( "pingEnabled", true )
            player.e.isInPhaseTunnel = false
            if ( holster ) thread Nexus_ReturnWeapons( player )
        }
        if ( IsValid( mover ) ) mover.Destroy()
    } )

    player.SetParent( mover, "REF", false )
    ViewConeZeroInstant( player )
    WaitEndFrame()

    PhaseShift( player, 0.0, phaseTime, eShiftStyle.Tunnel )
    mover.NonPhysicsMoveTo( destination, phaseTime, 0, 0 )
    wait phaseTime

    vector exit = Nexus_FindClearExit( player, start, destination )
    player.ClearParent()
    // Moving and unparenting in one frame leaves the player facing a random direction
    WaitFrame()
    player.SetAbsOrigin( exit )
    player.SetVelocity( <0,0,0> )
    if ( crouched ) player.ForceCrouch()
    WaitFrame()
    if ( crouched ) player.UnforceCrouch()
}

void function Nexus_ReturnWeapons( entity player )
{
    player.EndSignal( "OnDestroy" )
    wait 0.4
    DeployAndEnableWeapons( player )
}

void function Nexus_Chase( NexusRoot root, entity originalUser, vector start )
{
    if ( root.closing || !IsValid( root.receiver ) ) return
    entity portal = CreatePropScript( NEXUS_EMPTY, start, <0,0,0> )
    Nexus_CopyRealms( portal, root.receiver )
    portal.SetOwner( root.receiver )
    root.children.append( portal )
    entity inactiveFX = Nexus_StartFX( root, portal, 4 )
    Nexus_WorldSound( portal, NexusSound.CHASE_BUILD )
    root.receiver.EndSignal( "OnDestroy", NEXUS_ROOT_END )
    array<entity> effects
    effects.append( inactiveFX )
    OnThreadEnd( void function() : (portal, effects) {
        Nexus_WorldSound( portal, NexusSound.CHASE_BUILD, false )
        Nexus_WorldSound( portal, NexusSound.CHASE_LOOP, false )
        Nexus_WorldSound( portal, NexusSound.CHASE_ENDING, false )
        foreach ( entity fx in effects ) if ( IsValid( fx ) ) fx.Destroy()
        if ( IsValid( portal ) ) portal.Destroy()
    } )
    wait 6.0
    Nexus_WorldSound( portal, NexusSound.CHASE_BUILD, false )
    Nexus_WorldSound( portal, NexusSound.CHASE_APPEAR )
    Nexus_WorldSound( portal, NexusSound.CHASE_LOOP )
    if ( IsValid( inactiveFX ) ) inactiveFX.Destroy()
    effects.append( Nexus_StartFX( root, portal, 5 ) )
    effects.append( Nexus_StartFX( root, portal, 6 ) )
    float closes = Time() + 10.0
    bool endingPlayed = false
    while ( Time() < closes )
    {
        if ( !endingPlayed && Time() >= closes - 5.0 )
        {
            endingPlayed = true
            Nexus_WorldSound( portal, NexusSound.CHASE_ENDING )
        }
        foreach ( entity player in GetPlayerArray() )
        {
            if ( !Nexus_CanUsePlayer( player ) || !player.DoesShareRealms( portal ) || DistanceSqr( player.GetOrigin(), start ) > 48.0 * 48.0 ) continue
            if ( player in file.debounce && file.debounce[player] > Time() ) continue
            if ( DotProduct( player.GetViewVector(), Normalize( start + <0,0,32> - player.EyePosition() ) ) < 0.2 ) continue
            vector ornull exit = Nexus_FindExit( player, root.receiver )
            if ( exit == null ) continue
            expect vector( exit )
            file.debounce[player] <- Time() + 2.0
            root.used[player] <- true
            Nexus_BroadcastState( root )
            Nexus_ArrivalWarning( root, player )
            thread Nexus_Travel( player, root, player.GetOrigin(), exit )
        }
        WaitFrame()
    }
    Nexus_WorldSound( portal, NexusSound.CHASE_LOOP, false )
    foreach ( entity fx in effects ) if ( IsValid( fx ) ) fx.Destroy()
    Nexus_WorldSound( portal, NexusSound.CHASE_CLOSE )
    wait 1.5
}



#endif

void function Nexus_OnUse( entity receiver, entity player, int flags )
{
    #if SERVER
        if ( receiver in file.roots && DistanceSqr( player.GetOrigin(), receiver.GetOrigin() ) <= 200.0 * 200.0 && Nexus_Eligible( player, file.roots[receiver] ) ) thread Nexus_HoldUse( player, file.roots[receiver] )
    #endif
}

void function OnWeaponActivate_ability_transport_portal_datapad( entity weapon )
{
    #if SERVER
        entity player = weapon.GetWeaponOwner()
        if ( player in file.channels && file.channels[player].pad == weapon ) file.channels[player].started = Time()
    #else
        if ( weapon.GetWeaponOwner() == GetLocalClientPlayer() )
        {
            file.channelPad = weapon
            file.channelStart = Time()
            thread Nexus_ChannelScreenFX( weapon.GetWeaponOwner(), weapon )
        }
    #endif
}

void function OnWeaponDeactivate_ability_transport_portal_datapad( entity weapon )
{
    #if SERVER
        entity player = weapon.GetWeaponOwner()
        if ( player in file.channels && file.channels[player].pad == weapon && !file.channels[player].complete && !file.channels[player].nativeReady ) player.Signal( NEXUS_CANCEL )
    #else
        weapon.Signal( NEXUS_CANCEL )
        if ( file.channelPad == weapon )
        {
            file.channelPad = null
            file.channelStart = -1.0
        }
    #endif
}

var function OnWeaponPrimaryAttack_ability_transport_portal_datapad( entity weapon, WeaponPrimaryAttackParams attackParams )
{
    if ( weapon.GetWeaponChargeFraction() < 1.0 ) return 0
    #if SERVER
        entity player = weapon.GetWeaponOwner()
        if ( !(player in file.channels) || file.channels[player].pad != weapon || !Nexus_CanUsePlayer( player ) ) return 0
        file.channels[player].nativeReady = true
    #endif
    return 1
}

void function OnWeaponDeactivate_ability_transport_portal( entity weapon )
{
    Nexus_StopDrawSound( weapon )
}

void function Nexus_StopDrawSound( entity weapon )
{
    #if CLIENT
        StopSoundOnEntity( weapon, "Alter_Ult_PreThrow_Draw_1p" )
        entity owner = weapon.GetWeaponOwner()
        if ( IsValid( owner ) ) StopSoundOnEntity( owner, "Alter_Ult_PreThrow_Draw_1p" )
    #endif
}

#if CLIENT
void function Nexus_ChannelScreenFX( entity player, entity weapon )
{
    player.EndSignal( "OnDestroy", "OnDeath" )
    weapon.EndSignal( "OnDestroy", NEXUS_CANCEL )
    if ( !IsValid( player.GetCockpit() ) ) return
    int effect = StartParticleEffectOnEntity( player, GetParticleSystemIndex( NEXUS_FX[10] ), FX_PATTACH_POINT_FOLLOW, player.GetCockpit().LookupAttachment( "CAMERA" ) )
    EffectSetIsWithCockpit( effect, true )
    OnThreadEnd( void function() : (effect) { if ( EffectDoesExist( effect ) ) EffectStop( effect, true, false ) } )
    float deadline = Time() + 5.0
    while ( IsValid( file.channelPad ) && file.channelPad == weapon && !player.IsPhaseShiftedOrPending() && Time() < deadline ) WaitFrame()
}

void function ServerCallback_NexusAudio( entity source, int cue, bool play )
{
    if ( !IsValid( source ) || cue < 0 || cue >= NEXUS_SOUNDS.len() ) return
    if ( play ) EmitSoundOnEntity( source, NEXUS_SOUNDS[cue] )
    else StopSoundOnEntity( source, NEXUS_SOUNDS[cue] )
}

void function ServerCallback_NexusPositionCue( int cue, vector origin )
{
    // Only one-shots use this route: loops always retain an entity owner.
    if ( cue != NexusSound.DESTROYED ) return
    EmitSoundAtPosition( TEAM_ANY, origin, NEXUS_SOUNDS[cue] )
}

void function Nexus_OnPropCreated( entity ent )
{
    if ( ent.GetScriptName() != NEXUS_NAME ) return
    if ( !file.receivers.contains( ent ) ) file.receivers.append( ent )
    AddCallback_OnUseEntity( ent, Nexus_OnUse )
}

void function ServerCallback_TransportPortalState( entity receiver, bool used, float expires )
{
    if ( !IsValid( receiver ) ) return
    file.used[receiver] <- used
    file.expires[receiver] <- expires
    if ( !file.receivers.contains( receiver ) ) file.receivers.append( receiver )
    entity player = GetLocalClientPlayer()
    if ( IsValid( player ) && !(receiver in file.markerRuis) ) thread Nexus_MarkerThink( player, receiver )
}

void function ServerCallback_NexusSquadUse( entity receiver, entity user )
{
    if ( !IsValid( receiver ) || !IsValid( user ) ) return
    if ( !(receiver in file.squadUses) )
    {
        table<entity, bool> uses
        file.squadUses[receiver] <- uses
    }
    file.squadUses[receiver][user] <- true
}

bool function Nexus_HasUsed( entity receiver, entity player )
{
    if ( player == GetLocalClientPlayer() && receiver in file.used ) return file.used[receiver]
    return receiver in file.squadUses && player in file.squadUses[receiver]
}

void function Nexus_MarkerThink( entity player, entity receiver )
{
    player.EndSignal( "OnDestroy" )
    receiver.EndSignal( "OnDestroy" )
    var marker = CreateCockpitPostFXRui( $"ui/in_world_alter_recall_icon.rpak", 1 )
    var hint = CreateCockpitPostFXRui( $"ui/alter_ult_hint_display.rpak", 2 )
    file.markerRuis[receiver] <- marker
    OnThreadEnd( void function() : (receiver, marker, hint) {
        RuiDestroyIfAlive( marker )
        RuiDestroyIfAlive( hint )
        if ( receiver in file.markerRuis ) delete file.markerRuis[receiver]
        if ( receiver in file.squadUses ) delete file.squadUses[receiver]
    } )
    while ( true )
    {
        bool valid = receiver in file.expires && file.expires[receiver] > Time() && player.DoesShareRealms( receiver ) &&
            receiver.GetTeam() == player.GetTeam() && GetLocalViewPlayer() == player && IsAlive( player ) && !player.IsPhaseShiftedOrPending()
        bool inRange = DistanceSqr( player.GetOrigin(), receiver.GetOrigin() ) <= NEXUS_RANGE * NEXUS_RANGE
        bool channeling = IsValid( file.channelPad ) && file.requestedReceiver == receiver && player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == file.channelPad
        float fill = 0.0
        if ( file.useStart >= 0.0 && file.target == receiver ) fill = clamp( (Time() - file.useStart) / NEXUS_USE_HOLD, 0.0, 1.0 )
        if ( channeling && file.channelStart >= 0.0 ) fill = clamp( (Time() - file.channelStart) / (Bleedout_IsBleedingOut( player ) ? 3.0 : 2.0), 0.0, 1.0 )
        array<entity> squad = [player]
        foreach ( entity mate in GetPlayerArrayOfTeam( player.GetTeam() ) )
            if ( mate != player && IsValid( mate ) && player.DoesShareRealms( mate ) && squad.len() < 3 ) squad.append( mate )
        int uses = 0
        foreach ( entity mate in squad ) if ( Nexus_HasUsed( receiver, mate ) ) uses++
        float expires = receiver in file.expires ? file.expires[receiver] : Time()
        foreach ( var rui in [marker, hint] )
        {
            RuiSetFloat3( rui, "pos", receiver.GetOrigin() )
            RuiSetBool( rui, "isInRange", inRange )
            RuiSetBool( rui, "isOwner", receiver.GetOwner() == player )
            RuiSetBool( rui, "isChanneling", channeling )
            RuiSetBool( rui, "isEndless", expires == NEXUS_ENDLESS )
            RuiSetInt( rui, "squadSize", squad.len() )
            RuiSetFloat( rui, "arcFill", fill )
            RuiSetGameTime( rui, "endTime", expires == NEXUS_ENDLESS ? RUI_BADGAMETIME : expires )
        }
        RuiSetBool( marker, "isVisible", valid && inRange )
        RuiSetFloat3( marker, "playerAngles", player.EyeAngles() )
        RuiSetInt( marker, "squadUses", uses )
        RuiSetBool( hint, "isVisible", valid && (file.target == receiver || channeling) )
        RuiSetBool( hint, "playerHasUsedRecall", Nexus_HasUsed( receiver, player ) )
        for ( int index = 1; index <= 2; index++ )
        {
            asset portrait = $""
            bool used = false
            if ( index < squad.len() && LoadoutSlot_IsReady( ToEHI( squad[index] ), Loadout_CharacterClass() ) )
            {
                ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( squad[index] ), Loadout_CharacterClass() )
                portrait = CharacterClass_GetGalleryPortrait( character )
                used = Nexus_HasUsed( receiver, squad[index] )
            }
            RuiSetImage( marker, "teammatePortrait" + index, portrait )
            RuiSetBool( marker, "teammateHasUsed" + index, used )
        }
        WaitFrame()
    }
}

void function Nexus_DismantlePressed( entity player )
{
    foreach ( entity receiver in file.receivers )
        if ( IsValid( receiver ) && receiver.GetOwner() == player ) { player.ClientCommand( NEXUS_DISMANTLE_CMD ); return }
}

void function Nexus_ClientBegin( entity player )
{
    if ( file.thinking || !IsValid( player ) ) return
    file.thinking = true
    thread Nexus_ClientThink( player )
}

void function Nexus_ClientThink( entity player )
{
    player.EndSignal( "OnDestroy" )
    OnThreadEnd( void function() : () { file.thinking = false } )
    bool held = true
    bool consumed = false
    while ( true )
    {
        bool pressed = Nexus_UseHeld( player )
        if ( !pressed ) consumed = false
        if ( Nexus_CanUsePlayer( player ) && GetLocalViewPlayer() == player )
        {
            entity best = null
            float aim = NEXUS_AIM_START
            foreach ( entity receiver in clone file.receivers )
            {
                if ( !IsValid( receiver ) )
                {
                    file.receivers.fastremovebyvalue( receiver )
                    if ( receiver in file.used ) delete file.used[receiver]
                    if ( receiver in file.expires ) delete file.expires[receiver]
                    continue
                }
                if ( !(receiver in file.expires) || file.expires[receiver] < Time() ||
                    receiver.GetTeam() != player.GetTeam() || !player.DoesShareRealms( receiver ) ) continue
                if ( DistanceSqr( player.GetOrigin(), receiver.GetOrigin() ) > NEXUS_RANGE * NEXUS_RANGE ) continue
                float dot = Nexus_Aim( player, receiver )
                if ( pressed && file.useStart >= 0.0 && file.requestedReceiver == receiver && dot >= NEXUS_AIM_HOLD )
                {
                    best = receiver
                    break
                }
                if ( dot >= aim ) { aim = dot; best = receiver }
            }
            if ( file.target != best || !pressed ) file.useStart = -1.0
            file.target = best
            if ( IsValid( file.channelPad ) )
            {
                if ( pressed && !held && player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == file.channelPad )
                    player.ClientCommand( NEXUS_CANCEL_CMD )
                consumed = true
            }
            else if ( pressed && !consumed && IsValid( best ) && !Nexus_HasUsed( best, player ) && file.useStart < 0.0 )
            {
                file.requestedReceiver = best
                file.useStart = Time()
                player.ClientCommand( format( "%s %d", NEXUS_USE_CMD, best.GetEncodedEHandle() ) )
            }
        }
        else { file.target = null; file.useStart = -1.0 }
        held = pressed
        WaitFrame()
    }
}
#endif
