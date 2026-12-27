global function _CustomTDM_Init
global function _RegisterLocation


enum eTDMState
{
    IN_PROGRESS = 0
    WINNER_DECIDED = 1
}

struct {
    int tdmState = eTDMState.IN_PROGRESS
    array<entity> playerSpawnedProps
    LocationSettings& selectedLocation
    bool hasSelectedLocation = false
    bool inIntroCutscene = false
    table<entity, bool> weaponsHolstered
    int roundSpawnCursor = -1

    array<LocationSettings> locationSettings


    array<string> whitelistedWeapons

    entity bubbleBoundary
} file;

void function _CustomTDM_Init()
{
    if ( Mixtape_Mode() != 0 )
    {
        Mixtape_Init()
        return
    }

    AddCallback_OnClientConnected( void function(entity player) { thread _OnPlayerConnected(player) } )
    AddCallback_OnPlayerKilled(void function(entity victim, entity attacker, var damageInfo) {thread _OnPlayerDied(victim, attacker, damageInfo)})

    AddClientCommandCallback("next_round", ClientCommand_NextRound)

    thread RunTDM()

    // Whitelisted weapons
    for(int i = 0; GetCurrentPlaylistVarString("whitelisted_weapon_" + i.tostring(), "~~none~~") != "~~none~~"; i++)
    {
        file.whitelistedWeapons.append(GetCurrentPlaylistVarString("whitelisted_weapon_" + i.tostring(), "~~none~~"))
    }

    if( CMD_GetTGiveEnabled() )
    {
        AddClientCommandCallback("tgive", ClientCommand_GiveWeapon)
    }

    SkyhookBots_RegisterObjectiveProvider( CustomTDM_GetBotObjective )
}

BotModeObjective function CustomTDM_GetBotObjective( entity bot )
{
    BotModeObjective obj
    if ( !IsValid( bot ) || !IsAlive( bot ) || file.tdmState != eTDMState.IN_PROGRESS )
        return obj

    entity nearest = SkyhookBots_FindNearestEnemy( bot )
    if ( !IsValid( nearest ) )
        return obj

    obj.valid = true
    obj.goalType = 9 // BOT_GOAL_OBJECTIVE
    obj.duration = 1.8

    if ( IsGunGameMode() )
    {
        // Detect melee/knife tier in Gun Game so bots sprint-slide-melee instead of hesitating
        entity act = bot.GetActiveWeapon( eActiveInventorySlot.mainHand )
        if ( IsValid( act ) && act.GetWeaponClassName().find( "melee" ) >= 0 )
        {
            obj.meleeOnly = true
            obj.targetPos = nearest.GetOrigin()
            obj.label = "GunGame: Melee Rush"
            return obj
        }
        obj.targetPos = nearest.GetOrigin()
        obj.label = "GunGame: Hunt"
        return obj
    }

    // TDM: push enemy with natural per-bot flank offsets so squads don't single-file
    vector ePos = nearest.GetOrigin()
    float d = Distance2D( bot.GetOrigin(), ePos )
    int role = bot.GetEntIndex() % 3
    if ( d > 520.0 && role != 0 )
    {
        vector toE = Normalize( ePos - bot.GetOrigin() )
        vector side = <-toE.y, toE.x, 0.0>
        float sign = ( role == 1 ) ? 1.0 : -1.0
        obj.targetPos = ePos + side * ( sign * 240.0 )
        obj.label = ( role == 1 ) ? "TDM: Flank Left" : "TDM: Flank Right"
    }
    else
    {
        obj.targetPos = ePos
        obj.label = "TDM: Push Fight"
    }
    return obj
}

// BEGIN CLIENT COMMANDS

// purpose: clientcommand callback for "next_round"
bool function ClientCommand_NextRound(entity player, array<string> args)
{
    if( !IsServer() ) return false;
    file.tdmState = eTDMState.WINNER_DECIDED
    return true
}

// purpose: clientcommand callback for "tgive"
bool function ClientCommand_GiveWeapon(entity player, array<string> args)
{
    if(args.len() < 2) return false;

    bool foundMatch = false


    foreach(weaponName in file.whitelistedWeapons)
    {
        if(args[1] == weaponName)
        {
            foundMatch = true
            break
        }
    }

    if(file.whitelistedWeapons.find(args[1]) == -1 && file.whitelistedWeapons.len()) return false

    entity weapon

    try {
        entity primary = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
        entity secondary = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 )
        entity tactical = player.GetOffhandWeapon( OFFHAND_TACTICAL )
        entity ultimate = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
        switch(args[0])
        {
            case "p":
            case "primary":
                if( IsValid( primary ) ) player.TakeWeaponByEntNow( primary )
                weapon = player.GiveWeapon(args[1], WEAPON_INVENTORY_SLOT_PRIMARY_0)
                break
            case "s":
            case "secondary":
                if( IsValid( secondary ) ) player.TakeWeaponByEntNow( secondary )
                weapon = player.GiveWeapon(args[1], WEAPON_INVENTORY_SLOT_PRIMARY_1)
                break
            case "t":
            case "tactical":
                if( IsValid( tactical ) ) player.TakeOffhandWeapon( OFFHAND_TACTICAL )
                weapon = player.GiveOffhandWeapon(args[1], OFFHAND_TACTICAL)
                break
            case "u":
            case "ultimate":
                if( IsValid( ultimate ) ) player.TakeOffhandWeapon( OFFHAND_ULTIMATE )
                weapon = player.GiveOffhandWeapon(args[1], OFFHAND_ULTIMATE)
                break
        }
    }
    catch( e1 ) { }

    if( args.len() > 2 )
    {
        try {
            weapon.SetMods(args.slice(2, args.len()))
        }
        catch( e2 ) {
            print(e2)
        }
    }

    if( IsValid(weapon) && !weapon.IsWeaponOffhand() ) player.SetActiveWeaponBySlot(eActiveInventorySlot.mainHand, GetSlotForWeapon(player, weapon))
    return true
}

// END CLIENT COMMANDS

// BEGIN MAIN FUNCTIONS

// purpose: main TDM function for handling game phases
void function RunTDM()
{
    WaitForGameState(eGameState.Playing)
    AddSpawnCallback("prop_dynamic", _OnPropDynamicSpawned)

    bool firstMigratedRound = SkyhookMigration_IsRestoringMatch()
    int rlRoundsOnMap = 0
    for( ; ; )
    {
        if ( firstMigratedRound && file.locationSettings.len() > 0 )
        {
            firstMigratedRound = false
            int restoredLoc = SkyhookMigration_GetRestoredTDMLocationIndex()
            if ( restoredLoc < 0 || restoredLoc >= file.locationSettings.len() )
                restoredLoc = 0
            file.selectedLocation = file.locationSettings[restoredLoc]
            file.hasSelectedLocation = true
            SkyhookMigration_SetTDMLocationIndex( restoredLoc )
            StartRound( true )
            continue
        }
        firstMigratedRound = false
        VotingPhase();
        StartRound( false );

        // Headless TDM RL Self-Play: rotate maps after every round to reset engine edict pool
        // (prevents CreateEdict failed on high-baseline maps like Kings Canyon) & train across all maps!
        if ( GetConVarBool( "bot_rl_train" ) )
        {
            rlRoundsOnMap++
            if ( rlRoundsOnMap >= 1 )
            {
                DestroyPlayerProps()
                foreach ( entity pl in GetPlayerArray() )
                {
                    if ( !IsValid( pl ) )
                        continue
                    if ( pl.IsZiplining() )
                        pl.Zipline_Stop()
                    if ( IsValid( pl.GetParent() ) )
                        pl.ClearParent()
                }
                wait 0.25
                array<string> rlTdmMaps = [
                    "mp_rr_canyonlands_mu1",
                    "mp_rr_desertlands_64k_x_64k",
                    "mp_rr_aqueduct",
                    "mp_rr_arena_composite",
                    "mp_rr_party_crasher",
                    "mp_rr_arena_phase_runner",
                    "mp_rr_olympus"
                ]
                string curMap = GetMapName()
                string nextMap = rlTdmMaps[ 0 ]
                for ( int mi = 0; mi < rlTdmMaps.len(); mi++ )
                {
                    if ( rlTdmMaps[ mi ] == curMap )
                    {
                        nextMap = rlTdmMaps[ (mi + 1) % rlTdmMaps.len() ]
                        break
                    }
                }
                GameRules_ChangeMap( nextMap, GetCurrentPlaylistName() )
                WaitForever()
            }
        }
    }
    WaitForever()
}

// purpose: destroy all player-spawned props, traps, drones & dropped loot between rounds
void function DestroyPlayerProps()
{
    foreach( prop in file.playerSpawnedProps )
    {
        if( IsValid( prop ) )
            prop.Destroy()
    }
    file.playerSpawnedProps.clear()

    // Clean up player-owned ability props (Caustic traps, Wattson fences/pylons, Octane pads, Crypto drones)
    foreach ( entity ps in GetEntArrayByClass_Expensive( "prop_script" ) )
    {
        if ( !IsValid( ps ) )
            continue
        string sn = ps.GetScriptName()
        if ( sn == "gas_trap" || sn == "tesla_trap" || sn == "trophy_system" || sn == "jump_pad" || sn == "dirty_bomb" || sn == "survival_loot_deathbox" )
            ps.Destroy()
    }
    foreach ( entity pv in GetEntArrayByClass_Expensive( "player_vehicle" ) )
    {
        if ( IsValid( pv ) )
            pv.Destroy()
    }
    foreach ( entity loot in GetEntArrayByClass_Expensive( "prop_survival" ) )
    {
        if ( IsValid( loot ) )
            loot.Destroy()
    }
    foreach ( entity wpn in GetEntArrayByClass_Expensive( "weaponx" ) )
    {
        if ( IsValid( wpn ) && !IsValid( wpn.GetWeaponOwner() ) )
            wpn.Destroy()
    }
    foreach ( entity tv in GetEntArrayByClass_Expensive( "trace_volume" ) )
    {
        if ( IsValid( tv ) )
            tv.Destroy()
    }
}

// purpose: run the voting phase for all players
void function VotingPhase()
{
    DestroyPlayerProps();
    file.inIntroCutscene = false
    file.weaponsHolstered.clear()
    SkyhookBot_SetArenaBounds( false, <0, 0, 0>, 0.0 )
    SetGameState(eGameState.MapVoting)

    //Reset scores
    GameRules_SetTeamScore(TEAM_IMC, 0)
    GameRules_SetTeamScore(TEAM_MILITIA, 0)

    foreach( player in GetPlayerArray() )
    {
        if( !IsValid( player ) )
            continue

        _HandleRespawn(player)
        TDM_SafeMakeInvincible(player)
        TDM_SafeHolsterWeapons( player )

        player.ForceStand()

        if ( !player.IsBot() )
        {
            if ( IsGunGameMode() )
                Remote_CallFunction_NonReplay(player, "ServerCallback_TDM_DoAnnouncement", 6, eTDMAnnounce.VOTING_PHASE_GG)
            else
                Remote_CallFunction_NonReplay(player, "ServerCallback_TDM_DoAnnouncement", 2, eTDMAnnounce.VOTING_PHASE)
        }

        TpPlayerToSpawnPoint(player)

        player.UnfreezeControlsOnServer();

        // reset player stats net vars
        player.SetPlayerNetInt("kills", 0)
        player.SetPlayerNetInt("assists", 0)
    }
    wait Deathmatch_GetVotingTime()
    int choice = RandomIntRangeInclusive(0, file.locationSettings.len() - 1)

    file.selectedLocation = file.locationSettings[choice]
    file.hasSelectedLocation = true
    SkyhookMigration_SetTDMLocationIndex( choice )

    foreach(player in GetPlayerArray())
    {
        if ( IsValid( player ) && !player.IsBot() )
            Remote_CallFunction_NonReplay(player, "ServerCallback_TDM_SetSelectedLocation", choice)
    }
}

void function TDM_SafeMakeInvincible( entity player )
{
    if ( IsValid( player ) && IsAlive( player ) && !player.IsInvulnerable() )
        MakeInvincible( player )
}

void function TDM_SafeClearInvincible( entity player )
{
    if ( !IsValid( player ) )
        return
    int guard = 0
    while ( player.IsInvulnerable() && guard < 10 )
    {
        ClearInvincible( player )
        guard++
    }
}

void function TDM_SafeHolsterWeapons( entity player )
{
    if ( !IsValid( player ) )
        return
    if ( !(player in file.weaponsHolstered) || !file.weaponsHolstered[ player ] )
    {
        HolsterAndDisableWeapons( player )
        file.weaponsHolstered[ player ] <- true
    }
}

void function TDM_SafeDeployWeapons( entity player )
{
    if ( !IsValid( player ) )
        return
    if ( player in file.weaponsHolstered && file.weaponsHolstered[ player ] )
    {
        DeployAndEnableWeapons( player )
        file.weaponsHolstered[ player ] = false
    }
    else
    {
        player.DeployWeapon()
        player.Server_TurnOffhandWeaponsDisabledOff()
    }
}

void function StartRound( bool skipIntroForMigration = false )
{
    SetGameState(eGameState.Playing)
    bool skipIntro = skipIntroForMigration || GetConVarBool( "bot_rl_train" )

    if ( !skipIntro )
    {
        file.inIntroCutscene = true
        foreach( player in GetPlayerArray() )
        {
            if( IsValid( player ) )
            {
                if ( !player.IsBot() )
                {
                    thread ScreenFadeToFromBlack(player)
                    AddCinematicFlag(player, CE_FLAG_HIDE_MAIN_HUD | CE_FLAG_INTRO)
                }
                if ( IsAlive( player ) )
                    TDM_SafeMakeInvincible( player )
                TDM_SafeHolsterWeapons( player )
                player.FreezeControlsOnServer()
            }

        }
        wait 1
        foreach(player in GetPlayerArray())
        {
            if( IsValid( player ) && !player.IsBot() )
                Remote_CallFunction_NonReplay(player, "ServerCallback_TDM_DoLocationIntroCutscene")
        }

        foreach(player in GetPlayerArray())
        {
            if( IsValid( player ) && !player.IsBot() )
                Remote_CallFunction_NonReplay(player, "ServerCallback_TDM_DoAnnouncement", 4, eTDMAnnounce.MAP_FLYOVER)
        }
        wait Deathmatch_GetIntroCutsceneSpawnDuration() * Deathmatch_GetIntroCutsceneNumSpawns()
    }

    file.inIntroCutscene = false
    file.roundSpawnCursor = 0

    foreach(player in GetPlayerArray())
    {
        if( IsValid( player ) )
        {
            if ( !player.IsBot() )
            {
                if ( !skipIntro )
                {
                    thread ScreenFadeFromBlack(player, 0.5, 0.5)
                    Remote_CallFunction_NonReplay(player, "ServerCallback_TDM_DoAnnouncement", 5, eTDMAnnounce.ROUND_START)
                }
                RemoveCinematicFlag(player, CE_FLAG_HIDE_MAIN_HUD | CE_FLAG_INTRO)
            }
            if ( !IsAlive( player ) )
                _HandleRespawn( player )
            TDM_SafeClearInvincible(player)
            TDM_SafeDeployWeapons(player)
            player.UnforceStand()
            player.UnfreezeControlsOnServer()
            if ( IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) ) )
                player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_0 )
            if ( !skipIntroForMigration || !SkyhookMigration_RestorePlayerIfPending( player ) )
                TpPlayerToSpawnPoint(player)
        }

    }
    file.roundSpawnCursor = -1


    file.bubbleBoundary = CreateBubbleBoundary(file.selectedLocation)

    foreach(team, v in GetPlayerTeamCountTable())
    {
        array<entity> squad = GetPlayerArrayOfTeam(team)
        //thread RespawnPlayersInDropshipAtPoint(squad, squad[0].GetOrigin(), squad[0].GetAngles())
    }
    float roundDur = GetCurrentPlaylistVarFloat("round_time", 480)
    if ( skipIntroForMigration )
    {
        float rem = SkyhookMigration_GetRestoredRoundTimeRemaining()
        if ( rem > 5.0 )
            roundDur = rem
    }
    float endTime = Time() + roundDur
    SkyhookMigration_SetTDMRoundEndTime( endTime )
    while( Time() <= endTime )
    {
        if(file.tdmState == eTDMState.WINNER_DECIDED)
            break
        WaitFrame()
    }
    file.tdmState = eTDMState.IN_PROGRESS
    int imcScore = GameRules_GetTeamScore( TEAM_IMC )
    int milScore = GameRules_GetTeamScore( TEAM_MILITIA )
    int winTeam = (imcScore >= milScore) ? TEAM_IMC : TEAM_MILITIA
    SkyhookBot_RLNotifyMatchEnd( winTeam )
    SkyhookBot_SetArenaBounds( false, <0, 0, 0>, 0.0 )

    if ( IsValid( file.bubbleBoundary ) )
        file.bubbleBoundary.Destroy()
}

// END MAIN FUNCTIONS

// BEGIN INTERNAL FUNCTIONS

// purpose: internal function to register a new TDM location
void function _RegisterLocation(LocationSettings locationSettings)
{
    file.locationSettings.append(locationSettings)
    if ( Mixtape_Mode() != 0 )
        Mixtape_AddLocation( locationSettings )
}

LocPair function _GetVotingLocation()
{
    switch(GetMapName())
    {
        case "mp_rr_canyonlands_staging":
            return NewLocPair(<26794, -6241, -27479>, <0, 0, 0>)
        case "mp_rr_arena_skygarden":
            return NewLocPair(<0, 1581, 3010>, <0, -90, 0>)
        case "mp_rr_ashs_redemption"://our first custom tdm map
            return NewLocPair(<-20917, 5852, -26741>, <0, -90, 0>)
		case "mp_rr_aqueduct"://our first ported map
		case "mp_rr_aqueduct_night":
            return NewLocPair(<703, -4379, 487>, <0, 90, 0>)
        case "mp_rr_canyonlands_64k_x_64k":
        case "mp_rr_canyonlands_mu1":
        case "mp_rr_canyonlands_mu1_night":
            return NewLocPair(<-6252, -16500, 3296>, <0, 0, 0>)
        case "mp_rr_canyonlands_mu2":
        case "mp_rr_canyonlands_mu2_tt":
            return NewLocPair(<-110, -9977, 2987>, <0, 0, 0>)
        case "mp_rr_desertlands_64k_x_64k":
        case "mp_rr_desertlands_64k_x_64k_mv":
        case "mp_rr_desertlands_64k_x_64k_nx":
        case "mp_rr_desertlands_holiday":
        case "mp_rr_desertlands_mu1":
        case "mp_rr_desertlands_mu1_tt":
        case "mp_rr_desertlands_mu2":
            return NewLocPair(<1763, 5463, -3145>, <5, -95, 0>)
        case "mp_rr_desertlands_64k_x_64k_tt":
            return NewLocPair(<-25197, -4278, -2138>, <0, -34, 0>)
        case "mp_rr_arena_composite":
            return NewLocPair(<0, 4780, 220>, <0, -90, 0>)
        case "mp_rr_party_crasher":
            return NewLocPair(<575, 1280, 760>, <0, 0, 0>)
        case "mp_rr_arena_phase_runner":
            return NewLocPair(<26112, 17800, -300>, <0, 90, 0>)
        case "mp_rr_arena_empty":
            return NewLocPair(<0, 0, 128>, <0, 0, 0>)
        case "mp_rr_olympus":
        case "mp_rr_olympus_tt":
            return NewLocPair(<-5512, -34676, -2300>, <0, 90, 0>)
        default:
            if ( file.locationSettings.len() > 0 && file.locationSettings[0].spawns.len() > 0 )
                return file.locationSettings[0].spawns[0]
            return NewLocPair(<0, 0, 512>, <0, 0, 0>)
    }
    return NewLocPair(<0, 0, 512>, <0, 0, 0>)
}

void function _OnPropDynamicSpawned(entity prop)
{
    file.playerSpawnedProps.append(prop)
}

void function _HandleRespawnOnLand(entity player)
{
    RemovePlayerMovementEventCallback(player, ePlayerMovementEvents.TOUCH_GROUND, _HandleRespawnOnLand)
}

// purpose: fade the player's screen to black and then return it to normal after a specified amount of time
void function ScreenFadeToFromBlack(entity player, float fadeTime = 1, float holdTime = 1)
{
    if( IsValid( player ) )
        ScreenFadeToBlack(player, fadeTime / 2, holdTime / 2)

    wait fadeTime

    if( IsValid( player ) )
        ScreenFadeFromBlack(player, fadeTime / 2, holdTime / 2)
}

// purpose: internal function for handling player connection
void function _OnPlayerConnected(entity player)
{
    if( !IsValid( player ) )
    return

    // Ensure bots receive a distinct legend before first respawn in custom_tdm
    if ( player.IsBot() )
        SkyhookBots_AssignLegendToBot( player, false )

    //Give passive regen (pilot blood)
    GivePassive( player, ePassives.PAS_PILOT_BLOOD )

    if( !IsAlive( player ) )
        _HandleRespawn( player )


    switch( GetGameState() )
    {

    case eGameState.WaitingForPlayers:
        player.FreezeControlsOnServer()
        break
    case eGameState.MapVoting:
        if ( IsAlive( player ) )
            TDM_SafeMakeInvincible( player )
        TDM_SafeHolsterWeapons( player )
        player.UnfreezeControlsOnServer()
        break
    case eGameState.Playing:
        if ( file.inIntroCutscene )
        {
            if ( IsAlive( player ) )
                TDM_SafeMakeInvincible( player )
            TDM_SafeHolsterWeapons( player )
            player.FreezeControlsOnServer()
        }
        else
        {
            TDM_SafeClearInvincible( player )
            TDM_SafeDeployWeapons( player )
            player.UnfreezeControlsOnServer()
            if ( !player.IsBot() )
                Remote_CallFunction_NonReplay( player, "ServerCallback_TDM_DoAnnouncement", 5, eTDMAnnounce.ROUND_START )
        }
        break
    default:
        break
    }
}

// purpose: internal function for handling player death
void function _OnPlayerDied( entity victim, entity attacker, var damageInfo )
{
    if( !victim.IsBot() )
    {
        if( victim.GetObserverTarget() != null )
            victim.SetObserverTarget( null )

        victim.StartObserverMode( OBS_MODE_DEATHCAM )
    }
    
    switch( GetGameState() )
    {
    case eGameState.Playing:

        // What happens to victim
        void functionref() victimHandleFunc = void function() : ( victim, attacker, damageInfo ) {

            if( !IsValid( victim ) )
                return

            victim.p.storedWeapons = StoreWeapons(victim)

            if ( victim.IsBot() )
            {
                SkyhookBot_RLNotifyDeath( victim.GetEntIndex(), 2, 2 )
                float botRespawnWait = GetConVarBool( "bot_rl_train" ) ? 0.5 : min( Deathmatch_GetRespawnDelay(), 3.0 )
                wait botRespawnWait
                if ( IsValid( victim ) )
                {
                    _HandleRespawn( victim )
                    if ( !file.inIntroCutscene )
                    {
                        TDM_SafeDeployWeapons( victim )
                        victim.UnfreezeControlsOnServer()
                    }
                }
                return
            }

            float reservedTime = max(1, Deathmatch_GetRespawnDelay() - 1) // so we dont immediately go to killcam
            wait reservedTime

            if( Spectator_GetReplayIsEnabled() && IsValid( victim ) && ShouldSetObserverTarget( attacker ) )
            {
                //Add a death to the victim
                int invscore = victim.GetPlayerNetInt( "assists" )
                invscore++;
                victim.SetPlayerNetInt( "assists", invscore )

                victim.SetObserverTarget( attacker )
                victim.SetSpecReplayDelay( Spectator_GetReplayDelay() )
                victim.StartObserverMode( OBS_MODE_IN_EYE )
                Remote_CallFunction_NonReplay( victim, "ServerCallback_KillReplayHud_Activate")
            }

            wait max(0, Deathmatch_GetRespawnDelay() - reservedTime)

            if( IsValid( victim ) )
            {
                _HandleRespawn( victim )
            }
        }

        // What happens to attacker
        void functionref() attackerHandleFunc = void function() : (victim, attacker, damageInfo)  {
            if( IsValid(attacker) && attacker.IsPlayer() && IsAlive( attacker ) && attacker != victim )
            {
                int score = GameRules_GetTeamScore(attacker.GetTeam());

                score++;

                GameRules_SetTeamScore(attacker.GetTeam(), score);

                if ( attacker.IsBot() && attacker != victim )
                    SkyhookBot_RLNotifyDamageDealt( attacker.GetEntIndex(), 0.0, false, false, true )

                int invscore = attacker.GetPlayerNetInt( "kills" )
                invscore++;

                attacker.SetPlayerNetInt( "kills", invscore )

                if ( IsGunGameMode() )
                {

                    int currentWeaponIndex = RandomInt( 21 )
                    array<GunGameWeapon> weapons = GetGunGameWeapons()

                    GunGameWeapon weapon = weapons[ currentWeaponIndex ]

                    entity primary = attacker.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
                    entity secondary = attacker.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 )


                    // take old weapons from the attacker so we can give the next tier of weapons
                    {
                        if( IsValid( primary ) )
                            attacker.TakeWeaponByEntNow( primary )

                        if( IsValid( secondary ) )
                            attacker.TakeWeaponByEntNow( secondary )
                    }

                    attacker.GiveWeapon( weapon.weapon, WEAPON_INVENTORY_SLOT_PRIMARY_0, weapon.mods )

                    if ( GetCurrentPlaylistVarBool( "double_weapon", false ) )
                        attacker.GiveWeapon( weapon.weapon, WEAPON_INVENTORY_SLOT_PRIMARY_1, weapon.mods )

                    attacker.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_0 )

                    wait 0.8
                    if ( IsValid( attacker ) && !attacker.IsBot() )
                        EmitSoundOnEntityOnlyToPlayer( attacker, attacker, "pilot_collectible_pickup" )
                }

                if(score >= SCORE_GOAL_TO_WIN)
                {
                    foreach( entity player in GetPlayerArray() )
                    {
                        thread EmitSoundOnEntityOnlyToPlayer( player, player, "diag_ap_aiNotify_winnerFound" )
                    }
                    file.tdmState = eTDMState.WINNER_DECIDED
                }
                PlayerRestoreHP(attacker, 100, Equipment_GetDefaultShieldHP())
            }
        }

        thread victimHandleFunc()
        thread attackerHandleFunc()
        //Tell each player to update their Score RUI
        foreach( player in GetPlayerArray() )
        {
            if ( IsValid( player ) && !player.IsBot() )
                Remote_CallFunction_NonReplay( player, "ServerCallback_TDM_PlayerKilled" )
        }
        break
    default:

    }
}

void function _HandleRespawn(entity player, bool forceGive = false)
{
    if( !IsValid( player ) )
        return

    if( player.IsObserver() )
    {
        player.StopObserverMode()
        Remote_CallFunction_NonReplay(player, "ServerCallback_KillReplayHud_Deactivate")
    }

    if( !IsAlive( player ) || forceGive )
    {

        if( Equipment_GetRespawnKitEnabled() )
        {
            DecideRespawnPlayer(player, true)
            player.TakeOffhandWeapon(OFFHAND_TACTICAL)
            player.TakeOffhandWeapon(OFFHAND_ULTIMATE)
            array<StoredWeapon> weapons = [
                Equipment_GetRespawnKit_PrimaryWeapon(),
                Equipment_GetRespawnKit_SecondaryWeapon(),
                Equipment_GetRespawnKit_Tactical(),
                Equipment_GetRespawnKit_Ultimate()
            ]

            foreach (storedWeapon in weapons)
            {
                if ( !storedWeapon.name.len() ) continue

                if( storedWeapon.weaponType == eStoredWeaponType.main)
                    player.GiveWeapon( storedWeapon.name, storedWeapon.inventoryIndex, storedWeapon.mods )
                else
                    player.GiveOffhandWeapon( storedWeapon.name, storedWeapon.inventoryIndex, storedWeapon.mods )
            }
            player.SetActiveWeaponBySlot(eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_0)
        }
        else
        {
            if( !player.p.storedWeapons.len() )
            {
                DecideRespawnPlayer(player, true)
            }
            else
            {
                DecideRespawnPlayer(player, false)
                GiveWeaponsFromStoredArray(player, player.p.storedWeapons)
            }

        }
        if ( IsGunGameMode() )
            {
                int currentWeaponIndex = RandomInt( 21 )
                array<GunGameWeapon> weapons = GetGunGameWeapons()

                GunGameWeapon weapon = weapons[ currentWeaponIndex ]
                player.GiveWeapon( weapon.weapon, WEAPON_INVENTORY_SLOT_PRIMARY_0, weapon.mods )

                if ( GetCurrentPlaylistVarBool( "double_weapon", false ) ){
                    player.GiveWeapon( weapon.weapon, WEAPON_INVENTORY_SLOT_PRIMARY_1, weapon.mods )}
            }

        if ( IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) ) )
            player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_0 )
    }

    if ( IsGunGameMode() )
        SetPlayerSettings(player, TDM_GG_PLAYER_SETTINGS)
    else
        SetPlayerSettings(player, TDM_PLAYER_SETTINGS)

    PlayerRestoreHP(player, 100, Equipment_GetDefaultShieldHP())

    TpPlayerToSpawnPoint(player)
    thread GrantSpawnImmunity(player, 3)
}


entity function CreateBubbleBoundary(LocationSettings location)
{
    array<LocPair> spawns = location.spawns

    vector bubbleCenter
    foreach(spawn in spawns)
    {
        bubbleCenter += spawn.origin
    }

    bubbleCenter /= spawns.len()

    float bubbleRadius = 0

    foreach(LocPair spawn in spawns)
    {
        if(Distance(spawn.origin, bubbleCenter) > bubbleRadius)
        bubbleRadius = Distance(spawn.origin, bubbleCenter)
    }

    bubbleRadius += GetCurrentPlaylistVarFloat("bubble_radius_padding", 800)

    SkyhookBot_SetArenaBounds( true, bubbleCenter, bubbleRadius )

    entity bubbleShield = CreateEntity( "prop_dynamic" )
    bubbleShield.SetValueForModelKey( BUBBLE_BUNKER_SHIELD_COLLISION_MODEL )
    bubbleShield.SetOrigin(bubbleCenter)
    bubbleShield.SetModelScale(bubbleRadius / 235)
    bubbleShield.kv.solid = 0
    bubbleShield.kv.CollisionGroup = 0
    bubbleShield.kv.rendercolor = "127 73 37"
    DispatchSpawn( bubbleShield )
    bubbleShield.NotSolid()

    thread MonitorBubbleBoundary(bubbleShield, bubbleCenter, bubbleRadius)

    return bubbleShield
}

void function MonitorBubbleBoundary(entity bubbleShield, vector bubbleCenter, float bubbleRadius)
{
    while(IsValid(bubbleShield))
    {
        foreach(player in GetPlayerArray_Alive())
        {
            if(!IsValid(player)) continue
            if(Distance(player.GetOrigin(), bubbleCenter) > bubbleRadius)
            {
                Remote_CallFunction_Replay( player, "ServerCallback_PlayerTookDamage", 0, 0, 0, 0, DF_BYPASS_SHIELD | DF_DOOMED_HEALTH_LOSS, eDamageSourceId.deathField, null )
                player.TakeDamage( int( Deathmatch_GetOOBDamagePercent() / 100 * float( player.GetMaxHealth() ) ), null, null, { scriptType = DF_BYPASS_SHIELD | DF_DOOMED_HEALTH_LOSS, damageSourceId = eDamageSourceId.deathField } )
            }
        }
        wait 1
    }
}

void function PlayerRestoreHP(entity player, float health, float shields)
{
    if(!IsValid(player)) return;
    if(!IsAlive(player)) return;
    player.SetHealth( health )
    Inventory_SetPlayerEquipment(player, "helmet_pickup_lv4_abilities", "helmet")

    if(shields == 0) return;
    else if(shields <= 50)
        Inventory_SetPlayerEquipment(player, "armor_pickup_lv1", "armor")
    else if(shields <= 75)
        Inventory_SetPlayerEquipment(player, "armor_pickup_lv2", "armor")
    else if(shields <= 100)
        Inventory_SetPlayerEquipment(player, "armor_pickup_lv3", "armor")
    player.SetShieldHealth( shields )

}

void function GrantSpawnImmunity(entity player, float duration)
{
    if(!IsValid(player) || !IsAlive(player)) return;
    TDM_SafeMakeInvincible(player)
    wait duration
    if(!IsValid(player)) return;
    if ( GetGameState() == eGameState.Playing && !file.inIntroCutscene )
        TDM_SafeClearInvincible(player)
}


LocPair function _GetAppropriateSpawnLocation(entity player)
{
    int ourTeam = player.GetTeam()

    LocPair selectedSpawn = _GetVotingLocation()

    switch(GetGameState())
    {
    case eGameState.MapVoting:
        selectedSpawn = _GetVotingLocation()
        break
    case eGameState.Playing:
        if ( !file.hasSelectedLocation || file.selectedLocation.spawns.len() == 0 )
            break

        // Spread initial round spawns across all location spawn points so players & bots never fall back to voting spawn
        if ( file.roundSpawnCursor >= 0 )
        {
            LocPair baseSpawn = file.selectedLocation.spawns[ file.roundSpawnCursor % file.selectedLocation.spawns.len() ]
            int ringIdx = file.roundSpawnCursor / file.selectedLocation.spawns.len()
            file.roundSpawnCursor++
            if ( ringIdx > 0 )
            {
                float ang = float( file.roundSpawnCursor ) * 1.7
                float rad = 64.0 * float( ringIdx )
                return NewLocPair( baseSpawn.origin + <cos( ang ) * rad, sin( ang ) * rad, 16.0>, baseSpawn.angles )
            }
            return baseSpawn
        }

        float maxDistToEnemy = -1.0
        selectedSpawn = file.selectedLocation.spawns[ RandomInt( file.selectedLocation.spawns.len() ) ]
        foreach(spawn in file.selectedLocation.spawns)
        {
            vector enemyOrigin = GetClosestEnemyToOrigin(spawn.origin, ourTeam)
            float distToEnemy = Distance(spawn.origin, enemyOrigin)

            if(distToEnemy > maxDistToEnemy)
            {
                maxDistToEnemy = distToEnemy
                selectedSpawn = spawn
            }
        }
        break

    }
    return selectedSpawn
}

vector function GetClosestEnemyToOrigin(vector origin, int ourTeam)
{
    float minDist = -1
    vector enemyOrigin = <0, 0, 0>

    foreach(player in GetPlayerArray_Alive())
    {
        if(player.GetTeam() == ourTeam) continue

        float dist = Distance(player.GetOrigin(), origin)
        if(dist < minDist || minDist < 0)
        {
            minDist = dist
            enemyOrigin = player.GetOrigin()
        }
    }

    return enemyOrigin
}

void function TpPlayerToSpawnPoint(entity player)
{
    LocPair loc = _GetAppropriateSpawnLocation(player)
    vector spawnPos = loc.origin
    vector mins = player.GetPlayerMins()
    vector maxs = player.GetPlayerMaxs()

    TraceResults tr = TraceHull( spawnPos + <0,0,2>, spawnPos + <0,0,2>, mins, maxs, [player], TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
    if ( tr.startSolid )
    {
        TraceResults trUp = TraceHull( spawnPos + <0,0,24>, spawnPos + <0,0,2>, mins, maxs, [player], TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
        if ( !trUp.startSolid )
            spawnPos = trUp.endPos
        else if ( file.hasSelectedLocation && file.selectedLocation.spawns.len() > 0 )
            spawnPos = file.selectedLocation.spawns[ RandomInt( file.selectedLocation.spawns.len() ) ].origin + <0,0,4>
    }

    player.SetOrigin( spawnPos )
    player.SetAngles( loc.angles )
}

// END