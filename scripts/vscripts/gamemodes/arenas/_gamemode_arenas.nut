global function Arenas_RotateMap
global function Arenas_ServerGamemode_Init
global function Arenas_DebugPrintState
global function Arenas_CleanupRoundLoot
global function Arenas_ReplaceWeaponAtSlot
global function Arenas_PrepareDuelPlayer
global function Arenas_BleedoutEnabled
global function Arenas_TryStartBleedout

// GAME LOOP:
//   WaitingForPlayers -> Prematch -> [BuyPhase -> CombatPhase -> RoundEnd] x N -> MatchEnd
//   - Buy phase: Players confined by start zone walls, buy menu open (Prematch game state)
//   - Combat phase: Walls toggled off, canisters spawned, elimination polling (Playing game state)
//   - First to ARENAS_ROUNDS_TO_WIN wins (win-by-2 at high scores, sudden death after max ties)
//
// MAP ENTITIES (via AddSpawnCallbackEditorClass):
//   info_arenas_spawn_location (2)         - Team spawn origins, players spread in triangle formation
//   func_brush_arenas_start_zone (9)       - Spawn room walls, toggled solid/invisible between phases
//   info_arenas_materials_canister (3)      - Positions where prop_script canisters are spawned each round
//   info_arenas_airdrop_location (2)        - Care package drop points
//   info_arenas_circle_end_location (2)     - Ring/deathfield closure endpoints
//   info_arenas_defensive_end_location (2)  - Defensive positions with script_radius
//   info_arenas_intro_camera (4)            - Cinematic intro camera positions
//   info_arenas_map_location (1)            - Master config: map name, radius, deathfield stages
//   info_arenas_med_lootbin_location (2)    - Loot bin placement positions
//
// ECONOMY:
//   - Base materials per round from Arenas_GetCashAmountForRound() (escalating per round)
//   - Kill bonus: ARENAS_KILL_REWARD awarded in real-time, carried over via materialsCarryover
//   - Canister bonus: ARENAS_CANISTER_REWARD on use, configurable via playlist var
//   - Client buy menu sends "Arenas_Select <idx> <cost> <ref>" via ClientCommand
//   - Server validates, deducts, syncs arenas_current_cash netvar -> client UI refresh
//
// DEPENDENCIES:
//   - sh_gamemode_arenas.nut: Networking registration, client callbacks, Arenas_GetCashAmountForRound()
//   - sh_arenas_buy_system.nut: Economy constants, client buy menu UI, store data
//   - sh_cash_station.gnut: Model precache, client canister UI (ServerToClient_OnUseCashStationSmall)
// ============================================================================

// Economy constants defined in sh_arenas_buy_system.nut (shared):
// ARENAS_MAX_CASH, ARENAS_KILL_REWARD, ARENAS_CANISTER_REWARD, ARENAS_ROUND_PER_LOSE_CASH

// Dev mode: skip buy phase, give default loadout, jump straight to combat
const bool ARENAS_DEV_MODE = false
const string ARENAS_SELF_REVIVE_SHIELD = "incapshield_pickup_lv4_selfrevive"
const string ARENAS_FINITE_TACTICAL_MOD = "arenas_tac_max_cooldown"
const string ARENAS_PAUSE_ABILITY_REGEN_MOD = "survival_ammo_regen_paused"

// Timing constants
const float ARENAS_BUY_PHASE_DURATION = 30.0
const float ARENAS_ROUND_END_DELAY = 3.0
const float ARENAS_ROUND_RESTART_DELAY = 2.0
const float ARENAS_MATCH_END_DELAY = 13.0
const float ARENAS_PREMATCH_DELAY = 3.0
const float ARENAS_RING_CLOSURE_DELAY = 90.0
const float ARENAS_RING_CLIENT_MARGIN = 5.0

// Post-round summary duration (fade-to-black, score animation, Ash effects).
// Client calculates summary window as: gameStartTime - shopDuration.
// Must match sh_gamemode_arenas.nut ROUND_SUMMARY_DURATION (intro 2.5 + outro 1.5 = 4.0)
// plus margin for fade-from-black (0.35) and audio cues.
const float ARENAS_POST_ROUND_SUMMARY_DURATION = 5.0

// Win condition constants
const int ARENAS_ROUNDS_TO_WIN = 3
const int ARENAS_MAX_TIES = 2

// Game phase enum
global enum eArenaPhase
{
	PREMATCH,
	BUY_PHASE,
	COMBAT,
	ROUND_END,
	MATCH_END
}

struct ArenasPurchaseSpec
{
	string ref = ""
	int cost = -1
	int count = 1
	int passive = -1
}

struct ArenasSelectedItem
{
	string ref = ""
	int cost = 0
	int count = 1
	int passive = -1
}

struct ArenasAbilityAmmo
{
	int remaining
	int lastClip
}

struct ArenaPlayerData
{
	int setupRound = -1
	int selfReviveUsedRound = -1
	bool setupComplete = false
	bool needsArenaTeam = false
	int materials = 0
	int materialsCarryover = 0
	int killsThisRound = 0
	int killsThisMatch = 0
	int killsLastRound = 0
	int damageThisRound = 0
	int damageThisMatch = 0
	int canistersThisRound = 0
	int canistersThisMatch = 0
	int canistersLastRound = 0
	array<ArenasSelectedItem> selectedItems
	array<int> purchasedPassives
	string knockdownShieldBeforePurchase = ""
	string selectedOptic = ""
	bool hasConfirmedLoadout = false
	bool isEliminated = false
}

// Start near the map's team marker and keep the preferred three slots distinct.
const array<vector> ARENAS_SPAWN_OFFSETS = [
	<0, 0, 0>,
	<-48, 32, 0>,
	<48, 32, 0>,
	<0, 64, 0>,
	<-48, 0, 0>,
	<48, 0, 0>,
	<-48, -48, 0>,
	<48, -48, 0>,
	<0, -64, 0>,
	<-72, 72, 0>,
	<72, 72, 0>,
	<0, 112, 0>,
	<0, -112, 0>
]

struct
{
	int currentPhase = eArenaPhase.PREMATCH
	int roundNumber = 0
	int leftTeam = TEAM_IMC
	int rightTeam = TEAM_MILITIA
	int leftTeamScore = 0
	int rightTeamScore = 0
	int numTies = 0
	int lastWonTeam = 0
	bool matchOver = false

	table<entity, ArenaPlayerData> playerData

	// Map entities collected via AddSpawnCallbackEditorClass
	array<entity> spawnLocations              // info_arenas_spawn_location (2 per map, one per team)
	array<entity> startZoneBrushes            // func_brush_arenas_start_zone (spawn room walls)
	bool startZoneBrushCallbacksGuarded
	bool startZoneWallsEnabled
	array<entity> canisterInfoEnts            // info_arenas_materials_canister (canister position markers)
	array<entity> airdropLocations            // info_arenas_airdrop_location (care package drop points)
	array<entity> circleEndLocations          // info_arenas_circle_end_location (ring closure endpoints)
	array<entity> defensiveEndLocations       // info_arenas_defensive_end_location
	array<entity> introCameras                // info_arenas_intro_camera
	array<entity> medLootbinLocations         // info_arenas_med_lootbin_location
	entity        mapLocationEnt = null       // info_arenas_map_location (master config, one per map)

	// Spawned canister props (created from canisterInfoEnts positions)
	array<entity> activeCanisters

	// Spawned loot bins (created from medLootbinLocations)
	array<entity> activeLootBins
	bool mapLootBinsReconciled
	array<string> currentAirdropContents

	// Legacy spawn arrays (populated from spawnLocations)
	array<entity> leftSpawns
	array<entity> rightSpawns

	float buyPhaseEndTime = 0.0
	bool mainLoopStarted = false
	bool onboardingComplete = false
	bool teamsAssigned = false
	entity deathfieldMarker
	entity safeZoneMarker
	table<entity, ArenasAbilityAmmo> finiteAbilityAmmo
	bool forceNextRound = false
	bool firstBloodAnnounced = false
	#if DEVELOPER
		int environmentalDamageAuditCount
	#endif

	// Map config extracted from info_arenas_map_location
	string mapName = ""
	float mapRadius = 6000.0
	array<float> deathfieldStagesRadius
} file

// ============================================================================
// INITIALIZATION
// ============================================================================
void function Arenas_ServerGamemode_Init()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] ServerGamemode_Init called" )
	#endif

	RegisterSignal( "Arenas_StopDeathfield" )
	RegisterSignal( "GenerateDeathFieldData" )
	PrecacheModel( $"mdl/dev/empty_model.rmdl" )
	AddCallback_OnClientConnected( Arenas_OnClientConnected )
	AddCallback_OnClientDisconnected( Arenas_OnClientDisconnected )
	AddCallback_OnPlayerKilled( Arenas_OnPlayerKilled )
	Bleedout_AddSelfResEligibilityCallback( Arenas_CanSelfRevive )
	BleedoutState_AddCallback_OnPlayerBleedoutStateChanged( Arenas_OnPlayerBleedoutStateChanged )
	Bleedout_AddCallback_OnPlayerGotFirstAid( Arenas_OnPlayerGotFirstAid )
	AddDamageCallback( "player", Arenas_OnPlayerDamaged )
	AddCallback_EntitiesDidLoad( Arenas_EntitiesDidLoad )
	// Onboarding system handles WaitingForPlayers -> PickLoadout -> Prematch -> Playing
	// Assign teams early so character select draft and UI work correctly.
	// PickLoadout may be skipped if char select is disabled, so also hook Prematch as fallback.
	AddCallback_GameStateEnter( eGameState.PickLoadout, Arenas_OnPickLoadout )
	AddCallback_GameStateEnter( eGameState.Prematch, Arenas_OnPrematch )

	// Buy system client commands
	AddClientCommandCallback( "Arenas_Select", ClientCommand_Arenas_Select )
	AddClientCommandCallback( "Arenas_Unselect", ClientCommand_Arenas_Unselect )
	AddClientCommandCallback( "Arenas_SetOptic", ClientCommand_Arenas_SetOptic )
	AddClientCommandCallback( "Arenas_ChangeWeaponTab", ClientCommand_Arenas_ChangeWeaponTab )
	AddClientCommandCallback( "Arenas_OnBuyMenuOpen", ClientCommand_Arenas_OnBuyMenuOpen )
	AddClientCommandCallback( "Arenas_OnBuyMenuClose", ClientCommand_Arenas_OnBuyMenuClose )
	AddClientCommandCallback( "next_round", ClientCommand_Arenas_ForceNextRound )

	// Register editorclass spawn callbacks for all arenas entity types
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_spawn_location", Arenas_OnSpawnLocationCreated )
	Arenas_InstallStartZoneBrushGuard()
	AddSpawnCallbackEditorClass( "func_brush", "func_brush_arenas_start_zone", Arenas_OnStartZoneBrushCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_materials_canister", Arenas_OnCanisterInfoCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_cash_station_small", Arenas_OnCanisterInfoCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_airdrop_location", Arenas_OnAirdropLocationCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_circle_end_location", Arenas_OnCircleEndLocationCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_defensive_end_location", Arenas_OnDefensiveEndLocationCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_intro_camera", Arenas_OnIntroCameraCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_map_location", Arenas_OnMapLocationCreated )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_med_lootbin_location", Arenas_OnMedLootbinLocationCreated )

	SetRoundBased( true )

	// Equipment netvars are set in EntitiesDidLoad (SetGlobalNetIntSafe requires entity system)

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] ServerGamemode_Init complete" )
	#endif
}

void function Arenas_EntitiesDidLoad()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] EntitiesDidLoad - gathering spawn points" )
	#endif
	Arenas_GatherSpawnPoints()
	Arenas_CaptureDoors()

	// Set equipment netvars here - loot datatables loaded (sh_init.gnut:185) and
	// entity system is up so SetGlobalNetIntSafe works
	Arenas_SetEquipmentNetvars()
	thread Arenas_RunOnboarding()
}

void function Arenas_RunOnboarding()
{
	svGlobal.levelEnt.EndSignal( "OnDestroy" )
	wait PreGame_GetWaitingForPlayersDelayMin()
	// The shared MinPlayersReached flag is only checked while a player is still
	// connecting, so it can miss the last one. Keep counting here instead.
	while ( GetPlayerArray().len() < GetCurrentPlaylistVarInt( "min_players", 1 ) )
		wait 0.1

	float startTime = Time() + PreGame_GetWaitingForPlayersCountdown()
	float transitionDuration = CharSelect_GetIntroTransitionDuration()
	SetGlobalNetTime( "PreGameStartTime", startTime )
	SetGlobalNetTime( "pickLoadoutGamestateStartTime", startTime + transitionDuration + CharSelect_GetIntroCountdownDuration() )
	wait max( 0.0, startTime - Time() )

	if ( Survival_CharacterSelectEnabled() )
		waitthread Arenas_RunLegendSelection( transitionDuration )

	file.onboardingComplete = true
	SetGameState( eGameState.Prematch )
}

void function Arenas_RunLegendSelection( float transitionDuration )
{
	Arenas_OnPickLoadout()
	AssignLockStepOrder()
	ScreenCoverTransition_AllPlayers( Time() + transitionDuration )
	wait transitionDuration

	float countdown = CharSelect_GetIntroCountdownDuration()
	float pickDelay = CharSelect_GetPickingDelayBeforeAll()
	float lockDelay = CharSelect_GetPickingDelayAfterEachLock()
	float finishDelay = CharSelect_GetPickingDelayAfterAll()
	float pickStart = Time() + countdown + pickDelay
	float selectionEnd = pickStart + finishDelay + CharSelect_GetPickingDelayOnFirst()
	for ( int pickIndex = 0; pickIndex < MAX_TEAM_PLAYERS; pickIndex++ )
		selectionEnd += Survival_GetCharacterSelectDuration( pickIndex ) + lockDelay

	SetGlobalNetInt( "characterSelectLockstepIndex", -1 )
	SetGlobalNetTime( "pickLoadoutGamestateStartTime", pickStart )
	SetGlobalNetTime( "squadPresentationStartTime", selectionEnd )
	SetGlobalNetTime( "championSquadPresentationStartTime", selectionEnd )
	SetGlobalNetTime( "pickLoadoutGamestateEndTime", selectionEnd )
	SetGameState( eGameState.PickLoadout )
	SetGlobalNetBool( "characterSelectionReady", true )
	wait countdown + pickDelay

	for ( int pickIndex = 0; pickIndex < MAX_TEAM_PLAYERS; pickIndex++ )
	{
		float duration = Survival_GetCharacterSelectDuration( pickIndex )
		if ( pickIndex == 0 )
			duration += CharSelect_GetPickingDelayOnFirst()

		foreach ( entity player in GetAllPlayersOfLockstepIndex( pickIndex ) )
		{
			if ( IsValid( player ) )
				Arenas_AssignUniqueCharacter( player, player.IsBot() )
		}

		SetGlobalNetInt( "characterSelectLockstepIndex", pickIndex )
		SetGlobalNetTime( "characterSelectLockstepStartTime", Time() )
		SetGlobalNetTime( "characterSelectLockstepEndTime", Time() + duration )
		wait duration

		foreach ( entity player in GetAllPlayersOfLockstepIndex( pickIndex ) )
		{
			if ( IsValid( player ) && !player.GetPlayerNetBool( "hasLockedInCharacter" ) )
				CharacterSelect_AssignCharacter( player, LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() ) )
		}
		wait lockDelay
	}

	SetGlobalNetInt( "characterSelectLockstepIndex", MAX_TEAM_PLAYERS )
	foreach ( entity player in GetPlayerArray() )
	{
		if ( IsValid( player ) && !player.GetPlayerNetBool( "hasLockedInCharacter" ) )
			Arenas_AssignUniqueCharacter( player, true )
	}
	wait finishDelay
}

void function Arenas_OnPickLoadout()
{
	if ( file.teamsAssigned )
		return

	file.teamsAssigned = true
	Arenas_AssignTeams()
}

void function Arenas_OnPrematch()
{
	if ( !file.onboardingComplete || file.mainLoopStarted )
		return

	Arenas_OnPickLoadout()
	file.mainLoopStarted = true
	InitDeathFieldDataAndStageData()
	thread Arenas_MainGameLoop()
}

// ============================================================================
// EDITORCLASS ENTITY SPAWN CALLBACKS
// ============================================================================
void function Arenas_OnSpawnLocationCreated( entity ent )
{
	file.spawnLocations.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Spawn location registered at", ent.GetOrigin() )
	#endif
}

void function Arenas_InstallStartZoneBrushGuard()
{
	AddSpawnCallback( "func_brush", Arenas_GuardStartZoneBrushCallbacks )
	foreach ( spawnCallbackFuncArray group in svGlobal.spawnCallbackFuncs )
	{
		if ( group.entityClassname != "func_brush" )
			continue

		group.callbackArray.removebyvalue( Arenas_GuardStartZoneBrushCallbacks )
		group.callbackArray.insert( 0, Arenas_GuardStartZoneBrushCallbacks )
		return
	}
}

void function Arenas_GuardStartZoneBrushCallbacks( entity brush )
{
	if ( file.startZoneBrushCallbacksGuarded || GetEditorClass( brush ) != "func_brush_arenas_start_zone" )
		return

	// The map registers its brush cleanup before the entities spawn. Guard those
	// callbacks here so the start-zone walls reach the editor-class callback.
	foreach ( spawnCallbackFuncArray group in svGlobal.spawnCallbackFuncs )
	{
		if ( group.entityClassname != "func_brush" )
			continue

		for ( int index = 1; index < group.callbackArray.len(); index++ )
		{
			void functionref( entity ) callback = group.callbackArray[index]
			group.callbackArray[index] = void function( entity ent ) : ( callback )
			{
				if ( GetEditorClass( ent ) != "func_brush_arenas_start_zone" )
					callback( ent )
			}
		}

		file.startZoneBrushCallbacksGuarded = true
		return
	}
}

void function Arenas_OnStartZoneBrushCreated( entity ent )
{
	if ( !IsValid( ent ) )
		return

	ent.NotSolid()
	ent.Hide()
	file.startZoneBrushes.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Start zone brush registered at", ent.GetOrigin() )
	#endif
}

void function Arenas_OnCanisterInfoCreated( entity ent )
{
	file.canisterInfoEnts.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Canister info entity registered at", ent.GetOrigin() )
	#endif
}

void function Arenas_OnAirdropLocationCreated( entity ent )
{
	file.airdropLocations.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Airdrop location registered at", ent.GetOrigin() )
	#endif
}

void function Arenas_OnCircleEndLocationCreated( entity ent )
{
	file.circleEndLocations.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Circle end location registered at", ent.GetOrigin() )
	#endif
}

void function Arenas_OnDefensiveEndLocationCreated( entity ent )
{
	file.defensiveEndLocations.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Defensive end location registered at", ent.GetOrigin() )
	#endif
}

void function Arenas_OnIntroCameraCreated( entity ent )
{
	file.introCameras.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Intro camera registered at", ent.GetOrigin() )
	#endif
}

void function Arenas_OnMapLocationCreated( entity ent )
{
	file.mapLocationEnt = ent

	// Extract map configuration from KV pairs
	if ( ent.HasKey( "script_noteworthy" ) )
		file.mapName = ent.GetValueForKey( "script_noteworthy" )

	if ( ent.HasKey( "script_radius" ) )
		file.mapRadius = ent.GetValueForKey( "script_radius" ).tofloat()

	if ( ent.HasKey( "deathfield_stages_radius" ) )
	{
		string radiusStr = ent.GetValueForKey( "deathfield_stages_radius" )
		array<string> parts = split( radiusStr, " " )
		file.deathfieldStagesRadius.clear()
		foreach ( string part in parts )
			file.deathfieldStagesRadius.append( part.tofloat() )
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Map location registered:", file.mapName, "radius:", file.mapRadius, "deathfield stages:", file.deathfieldStagesRadius.len() )
	#endif
}

void function Arenas_OnMedLootbinLocationCreated( entity ent )
{
	file.medLootbinLocations.append( ent )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Med lootbin location registered at", ent.GetOrigin() )
	#endif
}

// ============================================================================
// SPAWN POINT SETUP (from editorclass entities)
// ============================================================================
void function Arenas_GatherSpawnPoints()
{
	// Spawn locations are collected via AddSpawnCallbackEditorClass callbacks
	// by the time EntitiesDidLoad fires. Assign them to teams.
	if ( file.spawnLocations.len() >= 2 )
	{
		// Two spawn locations: first = left team, second = right team
		file.leftSpawns.clear()
		file.rightSpawns.clear()
		file.leftSpawns.append( file.spawnLocations[0] )
		file.rightSpawns.append( file.spawnLocations[1] )
	}
	else if ( file.spawnLocations.len() == 1 )
	{
		// Only one spawn location found, use it for both teams
		file.leftSpawns.append( file.spawnLocations[0] )
		file.rightSpawns.append( file.spawnLocations[0] )
		Warning( "[Arenas] Only 1 spawn location found, using for both teams" )
	}
	else
	{
		// No editorclass spawn locations found, fall back to info_player_start
		Warning( "[Arenas] No info_arenas_spawn_location entities found, using generic spawns" )
		array<entity> genericSpawns = GetEntArrayByClass_Expensive( "info_player_start" )
		if ( genericSpawns.len() >= 2 )
		{
			file.leftSpawns.append( genericSpawns[0] )
			file.rightSpawns.append( genericSpawns[1] )
		}
		else if ( genericSpawns.len() >= 1 )
		{
			file.leftSpawns = clone genericSpawns
			file.rightSpawns = clone genericSpawns
		}
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Spawn setup complete - Left:", file.leftSpawns.len(), "Right:", file.rightSpawns.len(),
				"Walls:", file.startZoneBrushes.len(), "Canisters:", file.canisterInfoEnts.len(),
				"Airdrops:", file.airdropLocations.len(), "CircleEnds:", file.circleEndLocations.len() )
	#endif
}

// ============================================================================
// PLAYER CONNECTION CALLBACKS
// ============================================================================
void function Arenas_OnClientConnected( entity player )
{
	// Bots added from the console default to the spectator team, which is left out of
	// GetPlayerArray, so the match would wait for them forever.
	if ( player.IsBot() && player.GetTeam() == TEAM_SPECTATOR )
		SetTeam( player, GetPlayerArrayOfTeam( file.leftTeam ).len() <= GetPlayerArrayOfTeam( file.rightTeam ).len() ? file.leftTeam : file.rightTeam )

	ArenaPlayerData data
	data.needsArenaTeam = file.teamsAssigned
	data.materials = Arenas_GetCashAmountForRound( file.roundNumber )
	file.playerData[player] <- data

	// Sync initial cash to client
	player.SetPlayerNetInt( "arenas_current_cash", data.materials )

	// If joining mid-match during buy phase, open buy menu
	if ( file.currentPhase == eArenaPhase.BUY_PHASE )
	{
		thread Arenas_LateJoinBuyPhase( player )
	}
}

void function Arenas_OnClientDisconnected( entity player )
{
	if ( player in file.playerData )
		delete file.playerData[player]

	// Check if a team was eliminated by this disconnect
	if ( file.currentPhase == eArenaPhase.COMBAT )
	{
		thread Arenas_CheckTeamEliminated()
	}
}

void function Arenas_LateJoinBuyPhase( entity player )
{
	player.EndSignal( "OnDestroy" )
	// Wait for character data without blocking command dispatch.
	wait 1.0
	float deadline = Time() + 10.0
	while ( IsValid( player ) && file.currentPhase == eArenaPhase.BUY_PHASE && Time() < deadline )
	{
		if ( LoadoutSlot_IsReady( ToEHI( player ), Loadout_CharacterClass() ) )
		{
			if ( Arenas_PrepareBuyPlayer( player ) )
			{
				if ( player.IsBot() )
					return
				ScreenFadeFromBlack( player, 0.5, 0.0 )
				Arenas_SyncCashToClient( player )
				Remote_CallFunction_NonReplay( player, "ServerCallback_DisplayArenasPrematch", file.leftTeam, file.rightTeam, 0, 0, 0 )
				Arenas_SendAirdropPreview( player )
				return
			}
		}
		wait 0.1
	}
	// If the buy window ended, the next ordinary buy setup prepares this player.
}

// ============================================================================
// ECONOMY SYSTEM
// ============================================================================
void function Arenas_AwardMaterials( entity player, int amount )
{
	if ( !( player in file.playerData ) )
		return

	ArenaPlayerData data = file.playerData[player]
	data.materials = minint( data.materials + amount, ARENAS_MAX_CASH )
	file.playerData[player] = data
}

void function Arenas_SetMaterials( entity player, int amount )
{
	if ( !( player in file.playerData ) )
		return

	ArenaPlayerData data = file.playerData[player]
	data.materials = minint( maxint( amount, 0 ), ARENAS_MAX_CASH )
	file.playerData[player] = data
}

int function Arenas_GetMaterials( entity player )
{
	if ( !( player in file.playerData ) )
		return 0

	return file.playerData[player].materials
}

bool function Arenas_DeductMaterials( entity player, int cost )
{
	if ( !( player in file.playerData ) )
		return false

	ArenaPlayerData data = file.playerData[player]
	if ( data.materials < cost )
		return false

	data.materials -= cost
	file.playerData[player] = data
	return true
}

void function Arenas_SyncCashToClient( entity player )
{
	if ( !IsValid( player ) )
		return

	if ( !( player in file.playerData ) )
		return

	player.SetPlayerNetInt( "arenas_current_cash", file.playerData[player].materials )
}

void function Arenas_SyncCashToAllClients()
{
	foreach ( entity player, ArenaPlayerData data in file.playerData )
	{
		if ( !IsValid( player ) )
			continue
		player.SetPlayerNetInt( "arenas_current_cash", data.materials )
	}
}

void function Arenas_ResetEconomyForRound()
{
	int baseMaterials = Arenas_GetCashAmountForRound( file.roundNumber )

	foreach ( entity player, ArenaPlayerData data in file.playerData )
	{
		if ( !IsValid( player ) )
			continue

		// Save previous round stats before resetting (used by prematch callback)
		data.killsLastRound = data.killsThisRound
		data.canistersLastRound = data.canistersThisRound

		// The live balance includes unspent buy cash plus combat rewards.
		// materialsCarryover is the buy-end unspent amount used by the RUI
		// breakdown; it does not include later kills or canister collections.
		int previousBalance = file.roundNumber > 0 ? data.materials : 0
		int totalMaterials = baseMaterials + previousBalance

		data.materials = minint( totalMaterials, ARENAS_MAX_CASH )
		data.killsThisRound = 0
		data.damageThisRound = 0
		data.canistersThisRound = 0
		foreach ( int passive in data.purchasedPassives )
			if ( player.HasPassive( passive ) )
				TakePassive( player, passive )
		data.purchasedPassives.clear()
		data.knockdownShieldBeforePurchase = ""
		data.selectedItems.clear()
		data.selectedOptic = ""
		data.hasConfirmedLoadout = false
		data.isEliminated = false
		file.playerData[player] = data

		// Sync materials to client for buy menu display
		player.SetPlayerNetInt( "arenas_current_cash", data.materials )
	}
}

// ============================================================================
// MAIN GAME LOOP
// ============================================================================
void function Arenas_MainGameLoop()
{
	// Teams were already assigned in Arenas_OnPickLoadout before character select.
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] MainGameLoop started, players:", GetPlayerArray().len(),
				"IMC:", GetPlayerArrayOfTeam( file.leftTeam ).len(),
				"MILITIA:", GetPlayerArrayOfTeam( file.rightTeam ).len() )
	#endif

	// Prematch notification
	file.currentPhase = eArenaPhase.PREMATCH
	file.roundNumber = 0
	file.leftTeamScore = 0
	file.rightTeamScore = 0
	file.numTies = 0
	file.matchOver = false

	// Update networked vars
	SetGlobalNetIntSafe( "arenas_numties", 0 )
	SetGlobalNetIntSafe( "arenas_lastWonTeam", 0 )
	SetGlobalNetIntSafe( "roundsPlayed", 0 )
	level.nv.roundsPlayed = 0
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Prematch setup complete, entering round loop" )
	#endif

	// Main round loop
	while ( !file.matchOver )
	{
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] === ROUND", file.roundNumber + 1, "=== Score:", file.leftTeamScore, "-", file.rightTeamScore )
		#endif
		Arenas_ResetEconomyForRound()
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Economy reset, entering buy phase" )
		#endif
		Arenas_BuyPhase()
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Buy phase complete, entering combat phase" )
		#endif
		Arenas_CombatPhase()
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Combat phase complete, matchOver:", file.matchOver )
		#endif

		// Wait handled inside RoundEnd
		if ( file.matchOver )
			break

		file.roundNumber++
		SetGlobalNetIntSafe( "roundsPlayed", file.roundNumber )
		level.nv.roundsPlayed = file.roundNumber
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Match over! Final score:", file.leftTeamScore, "-", file.rightTeamScore )
	#endif
	// Match end sequence
	Arenas_MatchEnd()
}

// ============================================================================
// TEAM ASSIGNMENT
// ============================================================================
void function Arenas_AssignTeams()
{
	array<entity> allPlayers = GetPlayerArray()

	// Shuffle players for random team assignment
	allPlayers.randomize()

	int halfSize = allPlayers.len() / 2
	if ( halfSize > 0 && halfSize < allPlayers.len() )
	{
		int firstTeam = allPlayers[0].GetTeam()
		int secondTeam = allPlayers[halfSize].GetTeam()
		bool sameGroups = firstTeam != secondTeam
			&& (firstTeam == file.leftTeam || firstTeam == file.rightTeam)
			&& (secondTeam == file.leftTeam || secondTeam == file.rightTeam)
		for ( int i = 0; i < allPlayers.len() && sameGroups; ++i )
			sameGroups = allPlayers[i].GetTeam() == (i < halfSize ? firstTeam : secondTeam)
		// A random shuffle can recreate the previous squads, even on opposite
		// sides. Exchange one member to give the next map different teammates.
		if ( sameGroups && (allPlayers.len() > 2 || firstTeam == file.leftTeam) )
		{
			entity exchanged = allPlayers[0]
			allPlayers[0] = allPlayers[halfSize]
			allPlayers[halfSize] = exchanged
		}
	}
	int leftIndex = 0
	int rightIndex = 0

	for ( int i = 0; i < allPlayers.len(); i++ )
	{
		entity player = allPlayers[i]
		if ( i < halfSize )
		{
			SetTeam( player, file.leftTeam )
			player.SetTeamMemberIndex( leftIndex++ )
		}
		else
		{
			SetTeam( player, file.rightTeam )
			player.SetTeamMemberIndex( rightIndex++ )
		}
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Teams assigned - IMC:", GetPlayerArrayOfTeam( file.leftTeam ).len(), "MILITIA:", GetPlayerArrayOfTeam( file.rightTeam ).len() )
	#endif
}

// ============================================================================
// BUY PHASE
// ============================================================================
void function Arenas_BuyPhase()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] BuyPhase started" )
	#endif
	file.currentPhase = eArenaPhase.BUY_PHASE
	SetGameState( eGameState.Prematch )
	SetGlobalNetIntSafe( "gameState", eGameState.Prematch )
	SetGlobalNetIntSafe( "roundsPlayed", file.roundNumber )
	level.nv.roundsPlayed = file.roundNumber

	Arenas_ResetDeathfield()
	if ( file.roundNumber > 0 )
		Arenas_CleanupRoundLoot() // Catch death drops queued after the result callback.

	if ( ARENAS_DEV_MODE )
	{
		Arenas_DevMode_SetupPlayers()
		Arenas_SetStartZoneWalls( false )
		return
	}

	// Enable spawn room blockers
	Arenas_SetStartZoneWalls( true )

	// Reset and teleport all players BEFORE setting the timer,
	// so processing time doesn't eat into the buy phase duration.
	foreach ( entity player in GetPlayerArray() )
		Arenas_PrepareBuyPlayer( player )

	Arenas_ResetDoors()

	// Brief delay for respawns to settle
	wait 0.5

	// Fade from black after teleport (round 0 has no prior fade, but harmless to call)
	foreach ( entity player in GetPlayerArray() )
	{
		if ( IsValid( player ) )
			ScreenFadeFromBlack( player, 0.5, 0.0 )
	}

	// gameStartTime marks when combat begins. The client uses it to derive:
	//   summaryEndTime = gameStartTime - shopDuration  (post-round summary window)
	//   buyPhaseEndTime = gameStartTime                (buy menu countdown target)
	// For round 0 there is no summary, so gameStartTime = now + buyDuration.
	// For rounds > 0 we prepend the post-round summary window.
	// IMPORTANT: Set timer AFTER player processing so the full duration is available.
	float totalDuration = GetCurrentPlaylistVarFloat( "arenas_shop_duration", ARENAS_BUY_PHASE_DURATION )
	if ( file.roundNumber > 0 )
		totalDuration += ARENAS_POST_ROUND_SUMMARY_DURATION

	file.buyPhaseEndTime = Time() + totalDuration
	array<DeathFieldStageData> ringStages = SURVIVAL_GetDeathFieldStages()
	if ( ringStages.len() > 0 )
	{
		float firstShrink = file.buyPhaseEndTime + ARENAS_RING_ACTIVATION_DELAY + ringStages[0].preShrinkDuration
		SetGlobalNetTimeSafe( "nextCircleStartTime", firstShrink - ARENAS_RING_CLIENT_MARGIN )
		SetGlobalNetTimeSafe( "circleCloseTime", firstShrink + ringStages[0].shrinkDuration )
	}
	// Set level.nv.gameStartTime directly -- this is the engine networked variable
	// that GetGameStartTime() reads on the client. SetServerVar writes to a separate
	// script-level variable table that GetGameStartTime() does NOT read.
	level.nv.gameStartTime = file.buyPhaseEndTime
	SetServerVar( "gameStartTime", file.buyPhaseEndTime )
	SetGlobalNetTimeSafe( "arenas_buyMenuStartTime", Time() )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Buy phase timer set, totalDuration:", totalDuration, "gameStartTime:", file.buyPhaseEndTime )
	#endif

	// Notify all clients to open buy menu
	Arenas_SelectAirdropContents()
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) || player.IsBot() )
			continue

		ArenaPlayerData data = Arenas_GetPlayerData( player )

		// Send previous round's stats to the client for the cash breakdown display:
		// savedCash = unspent materials carried from last round
		// kills = kills scored in the last round (for kill bonus line)
		// canisters = canisters collected in the last round (for canister bonus line)
		Remote_CallFunction_NonReplay( player, "ServerCallback_DisplayArenasPrematch",
			file.leftTeam, file.rightTeam,
			data.materialsCarryover, data.killsLastRound, data.canistersLastRound )
		Arenas_SendAirdropPreview( player )
	}

	// Closing the shop is not a ready vote: players may inspect the map,
	// inventory or reopen the shop. Preserve the shared S9 countdown.
	float endTime = file.buyPhaseEndTime
	while ( Time() < endTime )
	{
		if ( file.forceNextRound )
			break
		WaitFrame()
	}

	// Timer expired: close buy menu and open doors immediately so the RUI
	// transition and door opening happen at the same moment for players.
	SetGlobalNetTimeSafe( "arenas_buyMenuStartTime", -1.0 )
	Arenas_SetStartZoneWalls( false )

	// Items were already granted immediately on purchase via Arenas_GrantItem.
	// Just save carryover materials for next round.
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue
		if ( player in file.playerData )
		{
			ArenaPlayerData data = file.playerData[player]
			data.materialsCarryover = data.materials
			file.playerData[player] = data
		}
	}
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Buy phase ended, carryover saved" )
	#endif
}

bool function Arenas_PrepareBuyPlayer( entity player )
{
	if ( !IsValid( player ) || !(player in file.playerData) || file.currentPhase != eArenaPhase.BUY_PHASE )
		return false
	ArenaPlayerData data = file.playerData[player]
	if ( data.setupRound == file.roundNumber )
		return data.setupComplete
	// Claim before the respawn yield so the roster loop and late-join thread
	// cannot reset a player twice or erase purchases made during preparation.
	int round = file.roundNumber
	data.setupRound = round
	data.setupComplete = false
	if ( data.needsArenaTeam || (player.GetTeam() != file.leftTeam && player.GetTeam() != file.rightTeam) )
	{
		int leftCount = 0
		int rightCount = 0
		foreach ( entity other in GetPlayerArray() )
		{
			if ( !IsValid( other ) || other == player )
				continue
			if ( other.GetTeam() == file.leftTeam )
				leftCount++
			else if ( other.GetTeam() == file.rightTeam )
				rightCount++
		}
		SetTeam( player, leftCount <= rightCount ? file.leftTeam : file.rightTeam )
		data.needsArenaTeam = false
	}
	file.playerData[player] = data
	if ( IsAlive( player ) && Bleedout_IsBleedingOut( player ) )
		Bleedout_ForceStop( player )
	if ( IsPlayerEliminated( player ) )
		ClearPlayerEliminated( player )
	if ( player.IsBot() && !LoadoutSlot_IsReady( ToEHI( player ), Loadout_CharacterClass() ) )
		Arenas_AssignUniqueCharacter( player, true )
	if ( !IsAlive( player ) )
	{
		PlayerStopSpectating( player )
		player.SetObserverTarget( null )
		DecideRespawnPlayer( player, false )
		wait 0.1
	}
	if ( !IsValid( player ) || !(player in file.playerData) )
		return false
	data = file.playerData[player]
	if ( !IsAlive( player ) || file.currentPhase != eArenaPhase.BUY_PHASE || file.roundNumber != round )
	{
		data.setupRound = -1
		file.playerData[player] = data
		return false
	}
	player.UnfreezeControlsOnServer()
	player.SetPlayerNetBool( "usedSelfRevive", false )
	player.SetMinimapZoomScale( ARENAS_PREMATCH_MINIMAP_ZOOM, 0.0 )
	Arenas_ResetPlayerForRound( player )
	player.Server_DisableAbilities()
	Arenas_TeleportToSpawn( player )
	if ( player.IsBot() )
		Arenas_GrantWeaponItem( player, "mp_weapon_semipistol" )
	data = file.playerData[player]
	data.setupComplete = true
	file.playerData[player] = data
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Buy player ready", player.GetPlayerName(), "team", player.GetTeam(), "round", round )
	#endif
	return true
}

// Duels shares the Arenas loadout/reset implementation, without running the
// two-team buy/round loop or importing another mode's respawn controller.
bool function Arenas_PrepareDuelPlayer( entity player, string primary, string secondary )
{
	if ( !IsValid( player ) )
		return false
	array<float> abilityCharge
	ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
	array<string> abilityClasses = Alter_GetAbilityClasses( character )
	foreach ( int index, int slot in [OFFHAND_TACTICAL, OFFHAND_ULTIMATE] )
	{
		entity ability = player.GetOffhandWeapon( slot )
		abilityCharge.append( IsAlive( player ) && IsValid( ability ) && ability.GetWeaponClassName() == abilityClasses[index]
			? float( ability.GetWeaponPrimaryClipCount() ) / float( maxint( 1, ability.GetWeaponPrimaryClipCountMax() ) ) : -1.0 )
	}
	player.Signal( "CleanUpPlayerAbilities" )
	if ( IsPlayerEliminated( player ) )
		ClearPlayerEliminated( player )
	if ( !IsAlive( player ) )
	{
		PlayerStopSpectating( player )
		player.SetObserverTarget( null )
		DecideRespawnPlayer( player, false )
		WaitFrame()
	}
	if ( !IsValid( player ) || !IsAlive( player ) )
		return false
	ClearPlayerIntroDropSettings( player )
	Arenas_ResetPlayerForRound( player, false )
	foreach ( int index, int slot in [OFFHAND_TACTICAL, OFFHAND_ULTIMATE] )
	{
		entity ability = player.GetOffhandWeapon( slot )
		if ( IsValid( ability ) && abilityCharge[index] >= 0.0 )
			ability.SetWeaponPrimaryClipCount( int( abilityCharge[index] * float( ability.GetWeaponPrimaryClipCountMax() ) + 0.5 ) )
	}
	// These server-validated fixed loadouts have no shop upgrade prerequisite.
	// Keep both holstered until the single final primary-slot selection below.
	if ( !IsValid( Arenas_GiveWeaponAtSlot( player, primary, WEAPON_INVENTORY_SLOT_PRIMARY_0, false ) ) ||
		!IsValid( Arenas_GiveWeaponAtSlot( player, secondary, WEAPON_INVENTORY_SLOT_PRIMARY_1, false ) ) )
		return false
	Arenas_GiveRoundAmmo( player )
	// The infinite-ammo playlist flag controls the HUD and pickups. Native
	// reload still needs ammunition in the weapon's actual reserve pool.
	foreach ( entity weapon in player.GetMainWeapons() )
		if ( GetWeaponInfoFileKeyField_GlobalBool( weapon.GetWeaponClassName(), "uses_ammo_pool" ) )
			player.AmmoPool_SetCount( weapon.GetWeaponAmmoPoolType(), 999 )
	Arenas_SelectLoadoutSlot( player, WEAPON_INVENTORY_SLOT_PRIMARY_0 )
	// The Duels queue owns its ability block and releases it at FIGHT.
	return true
}

void function Arenas_ResetPlayerForRound( entity player, bool deployMelee = true )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] ResetPlayer health/shields:", player )
	#endif

	// Full health restore
	player.SetHealth( player.GetMaxHealth() )

	// Shield restore
	int maxShields = player.GetShieldHealthMax()
	player.SetShieldHealth( maxShields )

	// Strip all weapons and inventory (clean slate for new buy phase)
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] ResetPlayer strip weapons:", player )
	#endif
	if ( EquipmentSlot_IsValidEquipmentSlot( "gadgetslot" ) )
		Inventory_SetPlayerEquipment( player, "", "gadgetslot" )
	Akimbo_ClearPlayer( player )
	TakeAllWeapons( player )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] ResetPlayer clear inventory:", player )
	#endif
	SetPlayerInventory( player, [] )
	foreach ( string ammoRef, int ammoType in eAmmoPoolType )
	{
		if ( SURVIVAL_Loot_IsRefValid( ammoRef ) )
			player.AmmoPool_SetCount( ammoType, 0 )
	}

	// Give melee back
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] ResetPlayer give melee:", player )
	#endif
	// Duels builds its full loadout before one primary selection. Deploying
	// melee here starts a holster while the incoming mate is already drawing.
	GiveLoadoutMelee( player, deployMelee )

	// Give consumable slot (so heals are usable during buy phase if granted)
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] ResetPlayer give consumable:", player )
	#endif
	player.GiveOffhandWeapon( CONSUMABLE_WEAPON_NAME, OFFHAND_SLOT_FOR_CONSUMABLES, [] )

	// Apply the playlist's actual round loadout (rounds 0/1 use blue armor).
	Survival_SetInventoryEnabled( player, true )
	Arenas_GiveRoundEquipment( player )
	// Gold self-revive is a shop purchase. Clear the previous round's charge
	// before applying any explicit server equipment override.
	if ( player.HasPassive( ePassives.PAS_SELF_REVIVE ) )
		TakePassive( player, ePassives.PAS_SELF_REVIVE )
	string knockdownShield = GetCurrentPlaylistVarString( "arenas_knockdown_shield", "" )
	if ( SURVIVAL_Loot_IsRefValid( knockdownShield ) )
		SURVIVAL_GivePlayerEquipment( player, knockdownShield, 0 )
	Arenas_ApplyRoundLegend( player )
	if ( IsArenaDuelsMode() )
		Arenas_GiveLegendAbilities( player )
	else
		// Buy-round Arenas keeps both slots but purchases their ammunition.
		Arenas_GiveEmptyLegendAbilities( player )
	if ( knockdownShield == ARENAS_SELF_REVIVE_SHIELD && !player.HasPassive( ePassives.PAS_SELF_REVIVE ) )
		GivePassive( player, ePassives.PAS_SELF_REVIVE )

	// Set ability netvars to base values (no abilities purchased yet)
	// passiveCharges belongs to paid character passives, not tactical ammunition.
	// ultimateCooldown counts remaining round lockouts; none are scheduled here.
	player.SetPlayerNetInt( "passiveCharges", 0 )
	player.SetPlayerNetInt( "ultimateCooldown", 0 )
	player.SetPlayerNetInt( "respawnStatus", eRespawnStatus.NONE )

	// Reset elimination state (economy/selections cleared by Arenas_ResetEconomyForRound)
	if ( player in file.playerData )
	{
		ArenaPlayerData data = file.playerData[player]
		data.isEliminated = false
		file.playerData[player] = data
	}
}


bool function Arenas_BleedoutEnabled()
{
	return file.currentPhase == eArenaPhase.COMBAT && GetCurrentPlaylistVarBool( "bleedout_enabled", false ) && PlayerRevivingEnabled()
}

void function Arenas_TryStartBleedout( entity victim, entity attacker, var damageInfo )
{
	if ( !( victim in file.playerData ) || !IsAlive( victim ) || Bleedout_IsBleedingOut( victim ) )
		return

	int sourceId = DamageInfo_GetDamageSourceIdentifier( damageInfo )
	if ( sourceId == eDamageSourceId.bleedout || IsInstantDeath( damageInfo ) || DamageInfo_GetForceKill( damageInfo ) )
		return

	// The self-revive check includes the victim and already downed teammates.
	if ( !Bleedout_AnyOtherSquadmatesAliveAndNotBleedingOut( victim ) && !Bleedout_CanTeammatesSelfRevive( victim ) )
		return

	Bleedout_StartPlayerBleedout( victim, attacker, damageInfo )
	victim.SetShieldHealth( 0 )
	DamageInfo_SetDamage( damageInfo, 1 )

	if ( IsValid( attacker ) && attacker.IsPlayer() && attacker != victim && attacker.GetTeam() != victim.GetTeam() )
	{
		foreach ( entity viewer in GetPlayerArray() )
			Remote_CallFunction_Replay( viewer, "ServerCallback_OnEnemyDowned", attacker, victim, DamageInfo_GetCustomDamageType( damageInfo ), sourceId )
	}
}

bool function Arenas_HasSelfReviveShield( entity player )
{
	return ( IsArenaMode()
		&& ( player in file.playerData )
		&& file.playerData[player].selfReviveUsedRound != file.roundNumber
		&& Inventory_GetPlayerEquipment( player, "incapshield" ) == ARENAS_SELF_REVIVE_SHIELD )
}

bool function Arenas_CanSelfRevive( entity player )
{
	if ( file.currentPhase != eArenaPhase.COMBAT || !Arenas_HasSelfReviveShield( player ) )
		return false

	// A survivor still owns the charge after a teammate revived them and the standing class cleared the passive.
	int state = BleedoutState_GetPlayerBleedoutState( player )
	if ( state == BS_NOT_BLEEDING_OUT )
		return true

	// Once knocked, let the native channel start only after the gold passive has been restored.
	return state != BS_ENTERING_BLEEDOUT && PlayerHasPassive( player, ePassives.PAS_SELF_REVIVE )
}

void function Arenas_OnPlayerBleedoutStateChanged( entity player, int state )
{
	// The downed class change clears passives before this transition.
	if ( state == BS_BLEEDING_OUT && file.currentPhase == eArenaPhase.COMBAT
		&& Arenas_HasSelfReviveShield( player ) && !PlayerHasPassive( player, ePassives.PAS_SELF_REVIVE ) )
	{
		GivePassive( player, ePassives.PAS_SELF_REVIVE )
	}
}

void function Arenas_OnPlayerGotFirstAid( entity player, entity reviver )
{
	if ( file.currentPhase == eArenaPhase.COMBAT && ( player in file.playerData ) )
		thread Arenas_RestorePassivesAfterRevive( player, file.roundNumber )

	if ( player != reviver || !Arenas_HasSelfReviveShield( player ) )
		return

	ArenaPlayerData data = file.playerData[player]
	data.selfReviveUsedRound = file.roundNumber
	file.playerData[player] = data
	thread Arenas_ConsumeSelfReviveAfterCleanup( player, file.roundNumber )
}

void function Arenas_RestorePassivesAfterRevive( entity player, int round )
{
	if ( !Arenas_AreAbilitiesEnabled() )
		return
	player.EndSignal( "OnDestroy", "OnDeath", "BleedOut_OnStartDying" )

	// Native first aid finishes the standing class change after notifying this callback.
	while ( Bleedout_IsBleedingOut( player ) )
	{
		if ( file.currentPhase != eArenaPhase.COMBAT || file.roundNumber != round )
			return
		WaitFrame()
	}
	WaitFrame()

	if ( !IsValid( player ) || !IsAlive( player ) || Bleedout_IsBleedingOut( player )
		|| file.currentPhase != eArenaPhase.COMBAT || file.roundNumber != round || !( player in file.playerData ) )
		return

	EHI playerEHI = ToEHI( player )
	if ( LoadoutSlot_IsReady( playerEHI, Loadout_CharacterClass() ) )
		Arenas_ApplyFreeLegendPassives( player, LoadoutSlot_GetItemFlavor( playerEHI, Loadout_CharacterClass() ) )

	foreach ( int passive in file.playerData[player].purchasedPassives )
	{
		if ( passive != ePassives.PAS_SELF_REVIVE && !PlayerHasPassive( player, passive ) )
			GivePassive( player, passive )
	}
}

void function Arenas_ConsumeSelfReviveAfterCleanup( entity player, int round )
{
	WaitFrame()
	if ( !IsValid( player ) || file.roundNumber != round )
		return

	// If the standing class change cleared the passive, native cleanup can skip the downgrade.
	if ( Inventory_GetPlayerEquipment( player, "incapshield" ) == ARENAS_SELF_REVIVE_SHIELD )
	{
		SURVIVAL_GivePlayerEquipment( player, "incapshield_pickup_lv3", 0 )
		PlayBattleChatterLineToSpeakerAndTeam( player, "bc_reviveSelf" )
	}
	if ( PlayerHasPassive( player, ePassives.PAS_SELF_REVIVE ) )
		TakePassive( player, ePassives.PAS_SELF_REVIVE )
}

void function Arenas_GiveRoundEquipment( entity player )
{
	string defaults = GetCurrentPlaylistVarString( "arenas_default_equipment", "armor_pickup_lv3 incapshield_pickup_lv1 helmet_pickup_lv3 backpack_pickup_lv3" )
	string equipment = GetCurrentPlaylistVarString( "arenas_round_" + file.roundNumber + "_equipment", defaults )
	foreach ( string ref in split( equipment, " " ) )
	{
		if ( ref == "" || !SURVIVAL_Loot_IsRefValid( ref ) )
			continue
		LootData loot = SURVIVAL_Loot_GetLootDataByRef( ref )
		LootTypeData lootType = GetLootTypeData( loot.lootType )
		if ( lootType.equipmentSlot != "" )
			Inventory_SetPlayerEquipment( player, ref, lootType.equipmentSlot )
	}
	player.SetShieldHealth( player.GetShieldHealthMax() )
	string itemDefaults = GetCurrentPlaylistVarString( "arenas_default_items", "health_pickup_health_small:2 health_pickup_combo_small:2" )
	string items = GetCurrentPlaylistVarString( "arenas_round_" + file.roundNumber + "_items", itemDefaults )
	foreach ( string entry in split( items, " " ) )
	{
		array<string> parts = split( entry, ":" )
		if ( parts.len() != 2 || !SURVIVAL_Loot_IsRefValid( parts[0] ) )
			continue
		int count = parts[1].tointeger()
		if ( count > 0 )
			SURVIVAL_AddToPlayerInventory( player, parts[0], count )
	}
}

void function Arenas_ApplyRoundLegend( entity player )
{
	EHI playerEHI = ToEHI( player )
	if ( !LoadoutSlot_IsReady( playerEHI, Loadout_CharacterClass() ) )
		return

	ItemFlavor character = LoadoutSlot_GetItemFlavor( playerEHI, Loadout_CharacterClass() )
	// Skin/loadout changes do not update the engine's voice, hull and movement
	// settings on a living player. Keep those in step with the new legend.
	player.SetPlayerSettingsWithMods( CharacterClass_GetSetFile( character ), [] )
	LoadoutEntry skinSlot = Loadout_CharacterSkin( character )
	if ( LoadoutSlot_IsReady( playerEHI, skinSlot ) )
		CharacterSkin_Apply( player, LoadoutSlot_GetItemFlavor( playerEHI, skinSlot ) )

	Arenas_ApplyFreeLegendPassives( player, character )
}

void function Arenas_ApplyFreeLegendPassives( entity player, ItemFlavor character )
{
	if ( !Arenas_AreAbilitiesEnabled() )
	{
		RemoveLegendPassives( player )
		return
	}
	ItemFlavor passive = CharacterClass_GetPassiveAbility( character )
	string ref = GetGlobalSettingsString( ItemFlavor_GetAsset( passive ), "passiveScriptRef" )
	if ( ref in ePassives )
	{
		var items = GetDataTable( $"datatable/arenas/arenas_items.rpak" )
		int row = GetDataTableRowMatchingStringValue( items, GetDataTableColumnByName( items, "ref" ), ref )
		int index = ePassives[ref]
		if ( row >= 0 && GetDataTableInt( items, row, GetDataTableColumnByName( items, "cost" ) ) == 0 && !player.HasPassive( index ) )
			GivePassive( player, index )
	}

	string characterRef = ItemFlavor_GetHumanReadableRef( character )
	if ( (characterRef == "character_caustic" || characterRef == "character_gibraltar") && !player.HasPassive( ePassives.PAS_FORTIFIED ) )
		GivePassive( player, ePassives.PAS_FORTIFIED )
}

void function Arenas_GiveLegendAbilities( entity player )
{
	if ( !IsValid( player ) || !Arenas_AreAbilitiesEnabled() )
		return

	// Give character's tactical and ultimate abilities
	ItemFlavor character = LoadoutSlot_WaitForItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
	ItemFlavor tacticalAbility = CharacterClass_GetTacticalAbility( character )

	string tacticalClass = CharacterAbility_GetWeaponClassname( tacticalAbility )
	player.GiveOffhandWeapon( tacticalClass, OFFHAND_TACTICAL, GetLegendAbilityMods( tacticalClass ) )
	if ( CharacterClass_HasUltimateAbility( character ) )
		player.GiveOffhandWeapon( CharacterAbility_GetWeaponClassname( CharacterClass_GetUltimateAbility( character ) ), OFFHAND_ULTIMATE, [] )
}

void function Arenas_GiveEmptyLegendAbilities( entity player )
{
	if ( !Arenas_AreAbilitiesEnabled() )
		return
	ItemFlavor character = LoadoutSlot_WaitForItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
	array<int> slots = [OFFHAND_TACTICAL, OFFHAND_ULTIMATE]
	array<string> abilityClasses = Alter_GetAbilityClasses( character )
	foreach ( int index, int slot in slots )
	{
		string weaponClass = abilityClasses[index]
		if ( weaponClass == "" )
			continue
		string finiteMod = slot == OFFHAND_TACTICAL ? ARENAS_FINITE_TACTICAL_MOD : "arenas_ultimate_finite"
		bool supportsFiniteMod = GetWeaponMods_Global( weaponClass ).contains( finiteMod )
		array<string> mods = GetLegendAbilityMods( weaponClass )
		if ( supportsFiniteMod )
			mods.append( finiteMod )
		player.GiveOffhandWeapon( weaponClass, slot, mods )
		entity weapon = player.GetOffhandWeapon( slot )
		if ( !IsValid( weapon ) )
			continue
		Arenas_ZeroAbilityAmmo( weapon )
		if ( supportsFiniteMod )
		{
			if ( slot == OFFHAND_TACTICAL )
				thread Arenas_RefillFiniteTactical( player, weapon, file.roundNumber )
		}
		else
		{
			ArenasAbilityAmmo ammo
			file.finiteAbilityAmmo[weapon] <- ammo
			thread Arenas_ClampAbilityAmmo( weapon )
		}
	}
}

void function Arenas_ZeroAbilityAmmo( entity weapon )
{
	weapon.SetWeaponPrimaryClipCount( 0 )
	weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, 0 )
	if ( weapon in file.finiteAbilityAmmo )
	{
		ArenasAbilityAmmo ammo = file.finiteAbilityAmmo[weapon]
		ammo.remaining = 0
		ammo.lastClip = 0
		file.finiteAbilityAmmo[weapon] = ammo
	}
}

void function Arenas_DevMode_SetupPlayers()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] DEV MODE - skipping buy phase, giving default loadout" )
	#endif

	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue

		if ( !IsAlive( player ) )
		{
			DecideRespawnPlayer( player, false )
			wait 0.1
			if ( !IsValid( player ) || !IsAlive( player ) )
				continue
		}

		player.UnfreezeControlsOnServer()
		Arenas_ResetPlayerForRound( player )
		Arenas_TeleportToSpawn( player )

		// Give wingman + full ammo
		player.GiveWeapon( "mp_weapon_wingman", WEAPON_INVENTORY_SLOT_PRIMARY_0, [] )
		entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
		if ( IsValid( weapon ) )
		{
			weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
			Arenas_SelectLoadoutSlot( player, WEAPON_INVENTORY_SLOT_PRIMARY_0 )
		}

		// Give legend abilities
		Arenas_GiveLegendAbilities( player )

		// Give full armor and health
		player.SetHealth( player.GetMaxHealth() )
		player.SetShieldHealth( player.GetShieldHealthMax() )

		ScreenFadeFromBlack( player, 0.3, 0.0 )
	}
}

void function Arenas_TeleportToSpawn( entity player )
{
	if ( !IsValid( player ) )
		return

	int team = player.GetTeam()
	array<entity> spawns = team == file.leftTeam ? file.leftSpawns : file.rightSpawns
	array<entity> teammates = GetPlayerArrayOfTeam( team )
	int playerIndex = maxint( 0, teammates.find( player ) )
	int preferredSlot = playerIndex % ARENAS_SPAWN_OFFSETS.len()
	vector mins = <-16, -16, 0>
	vector maxs = <16, 16, 72>
	bool isAqueduct = GetMapName() == "mp_rr_aqueduct"
	bool isPhaseRunner = GetMapName() == "mp_rr_arena_phase_runner"
	vector floorSearchDepth = isAqueduct ? <0, 0, 96> : <0, 0, 40>

	foreach ( entity spawn in spawns )
	{
		if ( !IsValid( spawn ) )
			continue

		vector origin = spawn.GetOrigin()
		vector angles = <0, spawn.GetAngles().y, 0>
		vector forward = AnglesToForward( angles )
		vector right = AnglesToRight( angles )
		// Aqueduct's authored markers sit behind and below its player start.
		// Use the stock start's offset in each team's local spawn orientation.
		if ( isAqueduct )
			origin += forward * 136.2 - right * 18.3 + <0, 0, 72>
		// Phase Runner's second marker is inside a prop. Use the first team's
		// spot mirrored across the map.
		else if ( isPhaseRunner && origin.x > 26112.0 )
			origin = <32264, 17528, -816>

		for ( int i = 0; i < ARENAS_SPAWN_OFFSETS.len(); ++i )
		{
			vector offset = ARENAS_SPAWN_OFFSETS[(preferredSlot + i) % ARENAS_SPAWN_OFFSETS.len()]
			vector candidate = origin + right * offset.x + forward * offset.y
			TraceResults floor = TraceHull( candidate + <0, 0, 8>, candidate - floorSearchDepth, mins, maxs, [player], TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
			if ( floor.startSolid || floor.fraction == 1.0 || floor.surfaceNormal.z < 0.7 )
				continue

			vector position = floor.endPos + <0, 0, 1>
			TraceResults clearance = TraceHull( position, position + <0, 0, 1>, mins, maxs, [player], TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
			if ( clearance.startSolid || clearance.fraction < 1.0 )
				continue

			vector roomStart = isAqueduct ? <origin.x, origin.y, position.z + 36.0> : origin + <0, 0, 36>
			TraceResults room = TraceLine( roomStart, position + <0, 0, 36>, player, TRACE_MASK_PLAYERSOLID_BRUSHONLY, TRACE_COLLISION_GROUP_PLAYER )
			if ( room.startSolid || room.fraction < 1.0 )
				continue

			bool occupied = false
			foreach ( entity teammate in teammates )
			{
				if ( teammate == player || !IsAlive( teammate ) )
					continue
				vector other = teammate.GetOrigin()
				if ( fabs( other.z - position.z ) < 72.0 && Distance2D( position, other ) < 48.0 )
				{
					occupied = true
					break
				}
			}
			if ( occupied )
				continue

			player.SetOrigin( position )
			player.SetVelocity( <0, 0, 0> )
			player.SetAngles( angles )
			player.SnapEyeAngles( angles )
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas] Spawned player", player.GetPlayerName(), "team", team, "at", position, "angles", angles )
			#endif
			return
		}
	}

	Warning( "[Arenas] No clear spawn for %s on team %d", player.GetPlayerName(), team )
}

bool function Arenas_AllPlayersConfirmed()
{
	foreach ( entity player, ArenaPlayerData data in file.playerData )
	{
		if ( !IsValid( player ) )
			continue
		if ( !data.hasConfirmedLoadout )
			return false
	}
	return true
}

void function Arenas_SetStartZoneWalls( bool enabled )
{
	if ( file.startZoneWallsEnabled == enabled )
		return

	file.startZoneWallsEnabled = enabled

	int updatedWalls = 0
	foreach ( entity wall in file.startZoneBrushes )
	{
		if ( !IsValid( wall ) )
			continue

		updatedWalls++

		if ( enabled )
		{
			wall.Solid()
			// The Arena pack supplies the complete compatible grid material.
			wall.Show()
			EmitSoundOnEntity( wall, ARENAS_SPAWNROOMWALL_SOUND_EVENT_NAME )
		}
		else
		{
			StopSoundOnEntity( wall, ARENAS_SPAWNROOMWALL_SOUND_EVENT_NAME )
			EmitSoundOnEntity( wall, ARENAS_SPAWNROOMWALL_DISSOLVE_SOUND )
			wall.NotSolid()
			wall.Hide()
		}
	}
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Start zone walls", enabled ? "enabled" : "disabled", "(" + updatedWalls + " brushes)" )
	#endif
}

// ============================================================================
// MATERIAL CANISTERS (Cash Stations)
// ============================================================================
void function Arenas_SpawnCanisters()
{
	// Clean up any existing canisters from a previous round
	Arenas_CleanupCanisters()

	foreach ( entity infoEnt in file.canisterInfoEnts )
	{
		if ( !IsValid( infoEnt ) )
			continue

		vector origin = infoEnt.GetOrigin()
		vector angles = infoEnt.GetAngles()

		// Create a usable prop_script at the canister position
		entity canister = CreatePropScript( CASH_STATION_MODEL_SMALL, origin, angles, 6 )

		if ( !IsValid( canister ) )
			continue

		canister.SetScriptName( CASH_STATION_SMALL_SCRIPTNAME )
		canister.Minimap_SetCustomState( ARENAS_CASH_STATION_MINIMAP_STATE )
		canister.SetUsable()
		canister.SetUsableByGroup( "pilot" )
		canister.SetUsablePriority( USABLE_PRIORITY_LOW )
		canister.SetUsePrompts( "#ARENAS_GET_CASH", "#ARENAS_GET_CASH" )
		AddCallback_OnUseEntity( canister, Arenas_OnCanisterUsed )

		thread PlayAnim( canister, "source_full_idle" )

		file.activeCanisters.append( canister )
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Spawned canister at", origin )
		#endif
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Spawned", file.activeCanisters.len(), "material canisters" )
	#endif
}

void function Arenas_CleanupCanisters()
{
	foreach ( entity canister in file.activeCanisters )
	{
		if ( IsValid( canister ) )
			canister.Destroy()
	}
	file.activeCanisters.clear()
}

// ============================================================================
// LOOT BINS
// ============================================================================
void function Arenas_RemoveOverlappingMapLootBins()
{
	// Party Crasher has stock supply bins already placed at its Arenas markers.
	const float placementToleranceSqr = 64.0 // 8 world units
	foreach ( entity lootbin in clone GetAllLootBins() )
	{
		if ( !IsValid( lootbin ) || lootbin.GetScriptName() != LOOT_BIN_SCRIPTNAME )
			continue

		vector origin = lootbin.GetOrigin()
		foreach ( entity location in file.medLootbinLocations )
		{
			if ( !IsValid( location ) || DistanceSqr( origin, location.GetOrigin() ) > placementToleranceSqr )
				continue

			DestroyLootBin( lootbin )
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas] Removed overlapping map loot bin at", origin )
			#endif
			break
		}
	}
}

void function Arenas_SpawnLootBins()
{
	Arenas_CleanupLootBins()
	if ( !file.mapLootBinsReconciled )
	{
		Arenas_RemoveOverlappingMapLootBins()
		file.mapLootBinsReconciled = true
	}

	// Med loot bins contain healing items for mid-round recovery
	array<string> healingRefs = [
		"health_pickup_health_small",
		"health_pickup_health_large",
		"health_pickup_combo_small",
		"health_pickup_combo_large"
	]

	foreach ( entity locationEnt in file.medLootbinLocations )
	{
		if ( !IsValid( locationEnt ) )
			continue

		vector origin = locationEnt.GetOrigin()
		vector angles = locationEnt.GetAngles()

		// Spawn loot bin with random healing items (2-3 items per bin)
		int numItems = RandomIntRangeInclusive( 2, 3 )
		array<string> lootRefs
		for ( int i = 0; i < numItems; i++ )
			lootRefs.append( healingRefs.getrandom() )

		entity lootbin = CreateCustomLootBin( origin, angles, lootRefs )
		file.activeLootBins.append( lootbin )
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Loot bin spawned at", origin, "with", numItems, "items" )
		#endif
	}
}

void function Arenas_CleanupLootBins()
{
	array<entity> registeredLootBins = GetAllLootBins()
	foreach ( entity lootbin in file.activeLootBins )
	{
		if ( IsValid( lootbin ) && registeredLootBins.contains( lootbin ) )
			DestroyLootBin( lootbin )
	}
	file.activeLootBins.clear()
}

// ============================================================================
// DEATHFIELD / RING MANAGEMENT
// ============================================================================
entity function Arenas_CreateRingMarker( string name, vector center, float radius, bool safeZone )
{
	entity marker = CreateEntity( "prop_script" )
	marker.SetValueForModelKey( $"mdl/dev/empty_model.rmdl" )
	marker.SetOrigin( center )
	marker.NotSolid()
	marker.Hide()
	marker.DisableHibernation()
	marker.Minimap_SetObjectScale( radius / SURVIVAL_MINIMAP_RING_SCALE )
	marker.Minimap_SetZOrder( safeZone ? 2 : 1 )
	if ( safeZone )
	{
		marker.Minimap_SetCustomState( eMinimapObject_prop_script.OBJECTIVE_AREA )
		marker.Minimap_SetClampToEdge( true )
		marker.Minimap_SetAlignUpright( true )
	}
	SetTargetName( marker, name )
	DispatchSpawn( marker )
	foreach ( entity player in GetPlayerArray() )
	{
		if ( IsValid( player ) )
			marker.Minimap_AlwaysShow( 0, player )
	}
	return marker
}

void function Arenas_RunDeathfield()
{
	svGlobal.levelEnt.EndSignal( "Arenas_StopDeathfield" )
	DeathFieldData ring = SURVIVAL_GetDeathFieldData()
	array<DeathFieldStageData> stages = SURVIVAL_GetDeathFieldStages()
	if ( stages.len() == 0 )
		return

	file.deathfieldMarker = Arenas_CreateRingMarker( "deathField", ring.center, ring.startRadius, false )
	file.safeZoneMarker = Arenas_CreateRingMarker( "safeZone", ring.center, ring.startRadius, true )

	foreach ( int index, DeathFieldStageData stage in stages )
	{
		float preShrink = stage.preShrinkDuration + (index == 0 ? ARENAS_RING_ACTIVATION_DELAY : 0.0)
		float startTime = Time() + preShrink
		float endTime = startTime + stage.shrinkDuration
		vector startCenter = ring.center
		ring.startRadius = ring.currentRadius
		ring.endRadius = stage.endRadius
		ring.nextCenter = stage.endPos
		ring.startTime = startTime
		ring.endTime = endTime
		file.safeZoneMarker.SetOrigin( ring.nextCenter )
		file.safeZoneMarker.Minimap_SetObjectScale( ring.endRadius / SURVIVAL_MINIMAP_RING_SCALE )
		SetGlobalNetIntSafe( "currentDeathFieldStage", index )
		SetGlobalNetTimeSafe( "nextCircleStartTime", startTime - ARENAS_RING_CLIENT_MARGIN )
		SetGlobalNetTimeSafe( "circleCloseTime", endTime )
		SetDeathFieldParams( ring.center, ring.startRadius, ring.endRadius, startTime, endTime )
		ring.percentDamagePerTick = stage.percentDamagePerTick
		if ( index == 0 )
			thread Arenas_RingDamage( file.deathfieldMarker )

		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Ring stage", index + 1, "starts in", preShrink, "seconds, radius:", ring.startRadius, "to", ring.endRadius, "center:", startCenter, "to", ring.nextCenter )
		#endif
		wait preShrink

		foreach ( entity player in GetPlayerArray_Alive() )
		{
			if ( IsValid( player ) )
				Remote_CallFunction_NonReplay( player, "ServerCallback_AnnounceCircleClosing" )
		}
		while ( Time() < endTime )
		{
			float fraction = clamp( (Time() - startTime) / stage.shrinkDuration, 0.0, 1.0 )
			ring.center = startCenter + (ring.nextCenter - startCenter) * fraction
			file.deathfieldMarker.SetOrigin( ring.center )
			SetDeathFieldParams( ring.center, ring.startRadius, ring.endRadius, startTime, endTime )
			ring.currentRadius = Arenas_GetCurrentDeathfieldRadius( ring )
			file.deathfieldMarker.Minimap_SetObjectScale( ring.currentRadius / SURVIVAL_MINIMAP_RING_SCALE )
			WaitFrame()
		}
		ring.currentRadius = ring.endRadius
		ring.center = ring.nextCenter
		file.deathfieldMarker.SetOrigin( ring.center )
		file.deathfieldMarker.Minimap_SetObjectScale( ring.currentRadius / SURVIVAL_MINIMAP_RING_SCALE )
		SetDeathFieldParams( ring.center, ring.endRadius, ring.endRadius, Time(), Time() + 1.0 )
	}
}

float function Arenas_GetCurrentDeathfieldRadius( DeathFieldData ring )
{
	// S3's server "ForNow" query can disagree with the client boundary during
	// the pre-shrink wait. Use the same capped linear interpolation with the
	// authoritative script stage times, including its unchanged opening radius.
	float now = Time()
	if ( now < ring.startTime )
		return ring.startRadius
	if ( now >= ring.endTime || ring.endTime <= ring.startTime )
		return ring.endRadius
	float fraction = clamp( (now - ring.startTime) / (ring.endTime - ring.startTime), 0.0, 1.0 )
	return ring.startRadius + (ring.endRadius - ring.startRadius) * fraction
}

void function Arenas_RingDamage( entity marker )
{
	svGlobal.levelEnt.EndSignal( "Arenas_StopDeathfield" )
	marker.EndSignal( "OnDestroy" )
	// Let the opening boundary reach clients, then enforce it during the wait
	// for the first shrink as well as every later ring stage.
	wait 1.0
	DeathFieldData ring = SURVIVAL_GetDeathFieldData()
	while ( file.currentPhase == eArenaPhase.COMBAT )
	{
		float radius = Arenas_GetCurrentDeathfieldRadius( ring )
		foreach ( entity player in GetPlayerArray_Alive() )
		{
			if ( !IsValid( player ) || !player.DoesShareRealms( marker ) || HasDeathFieldImmunity( player ) || player.IsPhaseShifted() )
				continue
			if ( Distance2D( player.GetOrigin(), ring.center ) <= radius )
				continue

			int damage = int( ring.percentDamagePerTick * player.GetMaxHealth() )
			Remote_CallFunction_Replay( player, "ServerCallback_PlayerTookDamage", 0, 0, 0, 0, DF_BYPASS_SHIELD | DF_DOOMED_HEALTH_LOSS, eDamageSourceId.deathField, 0 )
			player.TakeDamage( damage, null, null, { scriptType = DF_BYPASS_SHIELD | DF_DOOMED_HEALTH_LOSS, damageSourceId = eDamageSourceId.deathField } )
		}
		wait 1.5
	}
}

void function Arenas_FreezeDeathfield()
{
	svGlobal.levelEnt.Signal( "Arenas_StopDeathfield" )
	svGlobal.levelEnt.Signal( "GenerateDeathFieldData" )
	DeathFieldData ring = SURVIVAL_GetDeathFieldData()
	float radius = Arenas_GetCurrentDeathfieldRadius( ring )
	ring.currentRadius = radius
	SetDeathFieldParams( ring.center, radius, radius, Time(), Time() + 1.0 )
}

void function Arenas_ResetDeathfield()
{
	Arenas_StopDeathfield()
	#if DEVELOPER
		file.environmentalDamageAuditCount = 0
	#endif

	vector center = <0, 0, 0>
	if ( IsValid( file.mapLocationEnt ) )
		center = file.mapLocationEnt.GetOrigin()
	else if ( file.leftSpawns.len() > 0 && file.rightSpawns.len() > 0 && IsValid( file.leftSpawns[0] ) && IsValid( file.rightSpawns[0] ) )
		center = (file.leftSpawns[0].GetOrigin() + file.rightSpawns[0].GetOrigin()) * 0.5

	array<entity> locations = clone file.circleEndLocations
	ArrayRemoveInvalid( locations )
	vector goal = locations.len() > 0 ? locations.getrandom().GetOrigin() : center
	float openingRadius = file.mapRadius
	foreach ( entity spawnPoint in file.spawnLocations )
	{
		if ( IsValid( spawnPoint ) )
			openingRadius = max( openingRadius, Distance2D( center, spawnPoint.GetOrigin() ) + 128.0 )
	}

	float radius = openingRadius
	vector stageCenter = center
	array<DeathFieldStageData> stages = SURVIVAL_GetDeathFieldStages()
	foreach ( int index, DeathFieldStageData stage in stages )
	{
		float previousRadius = radius
		if ( index < file.deathfieldStagesRadius.len() )
			stage.endRadius = file.deathfieldStagesRadius[index]
		radius = clamp( stage.endRadius, 1.0, previousRadius )
		// Keep the next circle inside the one it replaces.
		float distance = Distance2D( stageCenter, goal )
		if ( distance > 0.0 )
			stageCenter += (goal - stageCenter) * min( 1.0, (previousRadius - radius) / distance )
		stage.endPos = stageCenter
		stage.endRadius = radius
		float speed = max( 1.0, GetCurrentPlaylistVarFloat( "deathfield_shrinkSpeed_" + index, 140.0 ) )
		stage.shrinkDuration = max( 0.1, (previousRadius - radius) / speed )
	}

	DeathFieldData ring = SURVIVAL_GetDeathFieldData()
	ring.center = center
	ring.nextCenter = center
	ring.currentRadius = openingRadius
	ring.startRadius = openingRadius
	ring.endRadius = openingRadius
	ring.percentDamagePerTick = stages.len() > 0 ? stages[0].percentDamagePerTick : 0.1
	SetGlobalNetIntSafe( "currentDeathFieldStage", 0 )
	SetDeathFieldParams( center, ring.startRadius, ring.endRadius, Time(), Time() + 1.0 )
}

void function Arenas_StopDeathfield()
{
	svGlobal.levelEnt.Signal( "Arenas_StopDeathfield" )
	if ( IsValid( file.deathfieldMarker ) )
		file.deathfieldMarker.Destroy()
	if ( IsValid( file.safeZoneMarker ) )
		file.safeZoneMarker.Destroy()
	file.deathfieldMarker = null
	file.safeZoneMarker = null
	SetDeathFieldParams( <0, 0, 0>, 100000, 100000, Time(), Time() + 1.0 )
}

// ============================================================================
// CARE PACKAGE AIRDROPS
// ============================================================================
void function Arenas_SelectAirdropContents()
{
	file.currentAirdropContents.clear()
	if ( !GetCurrentPlaylistVarBool( "arenas_airdrop_enabled", true ) || file.airdropLocations.len() == 0 )
		return

	int rotationRounds = maxint( 1, GetCurrentPlaylistVarInt( "arenas_airdrop_rotation_rounds", 1 ) )
	int roundIndex = file.roundNumber % rotationRounds
	string defaultContents = GetCurrentPlaylistVarString( "arenas_airdrop_default_contents", "" )
	string contents = GetCurrentPlaylistVarString( "arenas_round_" + roundIndex + "_airdrop_contents", defaultContents )
	array<string> loot = split( contents, " " )
	if ( loot.len() == 3 && SURVIVAL_Loot_IsRefValid( loot[0] ) && SURVIVAL_Loot_IsRefValid( loot[1] ) && SURVIVAL_Loot_IsRefValid( loot[2] ) )
	{
		file.currentAirdropContents = loot
		return
	}

	Warning( "[Arenas] Invalid care package contents for rotation round %d: %s", roundIndex, contents )
}

void function Arenas_SendAirdropPreview( entity player )
{
	if ( !IsValid( player ) )
		return

	if ( file.currentAirdropContents.len() != 3 )
	{
		Remote_CallFunction_NonReplay( player, "ServerCallback_Arenas_UpdateAirdropPreview", -1, -1, -1 )
		return
	}

	Remote_CallFunction_NonReplay( player, "ServerCallback_Arenas_UpdateAirdropPreview",
		SURVIVAL_Loot_GetLootDataByRef( file.currentAirdropContents[0] ).index,
		SURVIVAL_Loot_GetLootDataByRef( file.currentAirdropContents[1] ).index,
		SURVIVAL_Loot_GetLootDataByRef( file.currentAirdropContents[2] ).index )
}

void function Arenas_AirdropTimer()
{
	svGlobal.levelEnt.EndSignal( "GenerateDeathFieldData" )

	wait max( 0.0, GetCurrentPlaylistVarFloat( "arenas_airdrop_delay", ARENAS_AIRDROP_DELAY ) )

	if ( file.matchOver || file.currentPhase != eArenaPhase.COMBAT )
		return

	Arenas_SpawnAirdrops()
}

void function Arenas_SpawnAirdrops()
{
	foreach ( entity locationEnt in file.airdropLocations )
	{
		if ( !IsValid( locationEnt ) )
			continue

		vector origin = locationEnt.GetOrigin()
		vector angles = locationEnt.GetAngles()

		// N1094 uses the original direct droppod signature.
		thread AirdropItems( origin, angles, file.currentAirdropContents, null, ARENAS_AIRDROP_ANIMATION, null, 0, "" )

		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Care package airdrop spawned at", origin )
		#endif
	}

}

void function Arenas_CleanupAirdrops()
{
	Arenas_CarePackageAmmo_Cleanup()
	array<entity> carePackages = GetEntArrayByScriptName( CARE_PACKAGE_SCRIPTNAME )
	for ( int i = carePackages.len() - 1; i >= 0; i-- )
	{
		entity pod = carePackages[i]
		if ( IsValid( pod ) )
			pod.Destroy()
	}
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Airdrops cleaned up" )
	#endif
}

void function Arenas_OnCanisterUsed( entity canister, entity player, int useInputFlags )
{
	if ( file.currentPhase != eArenaPhase.COMBAT )
		return

	if ( !IsValid( player ) || !player.IsPlayer() )
		return

	if ( !( player in file.playerData ) )
		return

	// Award materials
	int reward = GetCurrentPlaylistVarInt( "arenas_cash_station_small_reward", ARENAS_CANISTER_REWARD )
	Arenas_AwardMaterials( player, reward )
	Arenas_SyncCashToClient( player )

	// Track canister collection (both per-round and cumulative)
	ArenaPlayerData data = file.playerData[player]
	data.canistersThisRound++
	data.canistersThisMatch++
	file.playerData[player] = data

	// Prevent double-use
	canister.UnsetUsable()
	file.activeCanisters.fastremovebyvalue( canister )

	// Play collection sounds
	EmitSoundOnEntityOnlyToPlayer( canister, player, "Crafting_Extractor_Collect_1P" )
	EmitSoundOnEntityExceptToPlayer( canister, player, "Crafting_Extractor_Collect_3P" )

	// Notify client while entity is still alive (needed for remote call entity param)
	Remote_CallFunction_NonReplay( player, "ServerCallback_Arenas_AnnounceResourcesCollected", reward )
	// The Arena callback above owns the popup; this one only removes the world marker.
	Remote_CallFunction_NonReplay( player, "ServerToClient_OnUseCashStationSmall", canister, 0 )

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Player", player.GetPlayerName(), "collected canister for", reward, "materials" )
	#endif

	// Play collection animation then destroy
	thread Arenas_CanisterCollectedAnim( canister )
}

void function Arenas_CanisterCollectedAnim( entity canister )
{
	if ( !IsValid( canister ) )
		return

	waitthread PlayAnim( canister, "source_full_to_empty" )

	if ( IsValid( canister ) )
	{
		thread PlayAnim( canister, "source_empty_idle" )
		wait 2.0
	}

	if ( IsValid( canister ) )
		canister.Destroy()
}

// ============================================================================
// LOADOUT GRANTING
// ============================================================================

// Strips all weapons and inventory from a player to prepare for loadout grant.
// Follows the same pattern as TakeLoadoutRelatedWeapons + TakeAllWeapons.
void function Arenas_StripPlayerLoadout( entity player )
{
	Akimbo_ClearPlayer( player )
	// Strip primary weapon slots
	if ( IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) ) )
		player.TakeNormalWeaponByIndexNow( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
	if ( IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 ) ) )
		player.TakeNormalWeaponByIndexNow( WEAPON_INVENTORY_SLOT_PRIMARY_1 )

	// Strip ordnance (BR grenades use ANTI_TITAN slot, not OFFHAND_ORDNANCE)
	entity ordnance = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_ANTI_TITAN )
	if ( IsValid( ordnance ) )
		player.TakeWeaponByEnt( ordnance )

	// Strip consumable slot
	if ( IsValid( player.GetOffhandWeapon( OFFHAND_SLOT_FOR_CONSUMABLES ) ) )
		player.TakeOffhandWeapon( OFFHAND_SLOT_FOR_CONSUMABLES )

	// Clear survival inventory (heals, ammo, etc.)
	SetPlayerInventory( player, [] )
}

// Determines if a loot ref is a main weapon (not ordnance, melee, or attachment).
// Uses the survival loot data system for proper classification.
bool function Arenas_IsWeaponRef( string ref )
{
	if ( SURVIVAL_Loot_IsRefValid( ref ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
		return data.lootType == eLootType.MAINWEAPON
	}
	// Fallback: check prefix for weapons not in loot table
	return ref.find( "mp_weapon_" ) == 0
		&& ref.find( "melee" ) == -1
		&& ref.find( "frag_grenade" ) == -1
		&& ref.find( "thermite_grenade" ) == -1
		&& ref.find( "arc_star" ) == -1
		&& ref.find( "grenade_" ) == -1
}

// Determines if a loot ref is ordnance (grenades, arc stars, thermites).
bool function Arenas_IsOrdnanceRef( string ref )
{
	if ( SURVIVAL_Loot_IsRefValid( ref ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
		return data.lootType == eLootType.ORDNANCE
	}
	return ref.find( "frag_grenade" ) != -1
		|| ref.find( "thermite_grenade" ) != -1
		|| ref.find( "arc_star" ) != -1
}

// Determines if a loot ref is a healing item (syringes, medkits, cells, batteries).
bool function Arenas_IsHealingRef( string ref )
{
	if ( SURVIVAL_Loot_IsRefValid( ref ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
		return data.lootType == eLootType.HEALTH
	}
	return ref.find( "health_pickup_" ) == 0
}

// Gets the base weapon classname and mods array from a loot ref.
// For locked set weapons (whiteset/blueset/purpleset), the baseMods contain
// the tier mod which tells the engine what attachments to apply.
// Returns: [baseWeapon, modsArray]
string function Arenas_GetBaseWeaponFromRef( string ref )
{
	if ( SURVIVAL_Loot_IsRefValid( ref ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
		if ( data.baseWeapon != "" )
			return data.baseWeapon
	}
	return ref
}

array<string> function Arenas_GetWeaponModsFromRef( string ref )
{
	if ( SURVIVAL_Loot_IsRefValid( ref ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
		return Arenas_GetResolvedWeaponSetMods( ref )
	}
	return []
}

void function Arenas_SetGrantedWeaponTier( entity weapon, string ref )
{
	// GiveWeapon creates the base class. Replicate the purchased locked-set tier separately.
	InitEntityVars( weapon )
	SetEntityVar( weapon, "weaponLockedSet", IsAkimboRef( ref ) ? eWeaponLockedSet.INVALID : GetLockedSetFromName( ref ) )
}

// Main loadout granting function. Called at the end of each buy phase.
// Grants weapons based on selectedItems, following CTF/WinterExpress patterns.
void function Arenas_GrantPurchasedLoadout( entity player )
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas Grant] ENTER" )
	#endif

	if ( !IsValid( player ) || !IsAlive( player ) )
	{
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas Grant] BAIL - invalid or dead" )
		#endif
		return
	}

	if ( !( player in file.playerData ) )
	{
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas Grant] BAIL - not in playerData" )
		#endif
		return
	}

	ArenaPlayerData data = file.playerData[player]
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas Grant] selections:", data.selectedItems.len(), "materials:", data.materials )
	#endif

	// Save unspent materials as carryover for next round
	data.materialsCarryover = data.materials

	Akimbo_ClearPlayer( player )

	// Strip primary weapon slots only (melee, abilities, consumable already set by ResetPlayerForRound)
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas Grant] Stripping primary weapons" )
	#endif
	if ( IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) ) )
		player.TakeNormalWeaponByIndexNow( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
	if ( IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 ) ) )
		player.TakeNormalWeaponByIndexNow( WEAPON_INVENTORY_SLOT_PRIMARY_1 )

	Survival_SetInventoryEnabled( player, true )
	Inventory_SetPlayerEquipment( player, "backpack_pickup_lv3", "backpack" )
	Inventory_SetPlayerEquipment( player, "helmet_pickup_lv3", "helmet" )
	Inventory_SetPlayerEquipment( player, "armor_pickup_lv3", "armor" )

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas Grant] Base equipment given, granting purchases" )
	#endif

	// Deduplicate weapon selections: when a player buys a base weapon then upgrades it,
	// both the base and upgrade refs are in selectedItems. Only grant the highest tier.
	table<string, string> highestWeaponByBase
	for ( int i = 0; i < data.selectedItems.len(); i++ )
	{
		string ref = data.selectedItems[i].ref
		if ( ref.find( "mp_weapon_" ) != 0 )
			continue
		if ( !SURVIVAL_Loot_IsRefValid( ref ) )
			continue
		LootData wData = SURVIVAL_Loot_GetLootDataByRef( ref )
		if ( wData.lootType != eLootType.MAINWEAPON )
			continue
		string baseRef = GetWeaponFamily( ref )
		if ( !(baseRef in highestWeaponByBase) || GetWeaponUpgradeLevel( ref ) >= GetWeaponUpgradeLevel( highestWeaponByBase[baseRef] ) )
			highestWeaponByBase[baseRef] <- ref
	}

	int weaponSlot = 0

	for ( int i = 0; i < data.selectedItems.len(); i++ )
	{
		string ref = data.selectedItems[i].ref
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas Grant] Item", i, "ref:", ref )
		#endif
		if ( !Arenas_AreAbilitiesEnabled() && (ref == "tactical_upgrade" || ref == "arenas_full_ultimate" || ref == "buy_passive") )
			continue

		// Ability purchases - grant weapon and apply charges/cooldown
		if ( ref == "tactical_upgrade" )
		{
			// Give tactical weapon if not already given this round
			entity existingTactical = player.GetOffhandWeapon( OFFHAND_TACTICAL )
			if ( !IsValid( existingTactical ) )
			{
				ItemFlavor character = LoadoutSlot_WaitForItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
				ItemFlavor tacticalAbility = CharacterClass_GetTacticalAbility( character )
				string tacticalClass = CharacterAbility_GetWeaponClassname( tacticalAbility )
				player.GiveOffhandWeapon( tacticalClass, OFFHAND_TACTICAL, GetLegendAbilityMods( tacticalClass ) )
				#if DEVELOPER
					if ( GetDeveloperLevel() > 0 )
						printt( "[Arenas Grant] Tactical weapon given" )
				#endif
			}
			int currentCharges = player.GetPlayerNetInt( "passiveCharges" )
			player.SetPlayerNetInt( "passiveCharges", currentCharges + 1 )
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas Grant] Tactical upgrade applied, charges now:", currentCharges + 1 )
			#endif
			continue
		}
		if ( ref == "arenas_full_ultimate" )
		{
			// Give ultimate weapon if not already given this round
			entity existingUlt = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
			if ( !IsValid( existingUlt ) )
			{
				ItemFlavor character = LoadoutSlot_WaitForItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
				if ( !CharacterClass_HasUltimateAbility( character ) )
					continue
				ItemFlavor ultimateAbility = CharacterClass_GetUltimateAbility( character )
				player.GiveOffhandWeapon( CharacterAbility_GetWeaponClassname( ultimateAbility ), OFFHAND_ULTIMATE, [] )
				#if DEVELOPER
					if ( GetDeveloperLevel() > 0 )
						printt( "[Arenas Grant] Ultimate weapon given" )
				#endif
			}
			// Set ultimate to ready (0 = not on cooldown = ready to use)
			player.SetPlayerNetInt( "ultimateCooldown", 0 )
			// Charge the ultimate weapon to full
			entity ultWeapon = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
			if ( IsValid( ultWeapon ) )
			{
				ultWeapon.SetWeaponPrimaryClipCount( ultWeapon.GetWeaponPrimaryClipCountMax() )
			}
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas Grant] Full ultimate applied" )
			#endif
			continue
		}
		if ( ref == "buy_passive" )
		{
			// Passive ability purchase - increment passive charges
			int currentCharges = player.GetPlayerNetInt( "passiveCharges" )
			player.SetPlayerNetInt( "passiveCharges", currentCharges + 1 )
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas Grant] Passive upgrade applied, charges now:", currentCharges + 1 )
			#endif
			continue
		}

		// Check if it's a weapon by prefix
		if ( ref.find( "mp_weapon_" ) == 0 && weaponSlot < 2 )
		{
			// Skip lower tiers of same weapon (only grant highest purchased tier)
			if ( SURVIVAL_Loot_IsRefValid( ref ) )
			{
				LootData skipCheck = SURVIVAL_Loot_GetLootDataByRef( ref )
				string skipBase = GetWeaponFamily( ref )
				if ( skipBase in highestWeaponByBase && highestWeaponByBase[skipBase] != ref )
				{
					#if DEVELOPER
						if ( GetDeveloperLevel() > 0 )
							printt( "[Arenas Grant] Skipping lower tier:", ref, "highest:", highestWeaponByBase[skipBase] )
					#endif
					continue
				}
			}

			// Get base weapon and mods from loot data if available
			string baseWeapon = ref
			array<string> mods = []
			if ( SURVIVAL_Loot_IsRefValid( ref ) )
			{
				LootData lootData = SURVIVAL_Loot_GetLootDataByRef( ref )
				if ( lootData.baseWeapon != "" )
					baseWeapon = lootData.baseWeapon
				mods = Arenas_GetResolvedWeaponSetMods( ref )
			}

			int slot = WEAPON_INVENTORY_SLOT_PRIMARY_0 + weaponSlot
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas Grant] GiveWeapon:", baseWeapon, "slot:", slot, "mods:", mods.len() )
			#endif
			// Build every bought pair before the single final slot selection.
			// Activating each grant creates an immediate reversal at round start.
			entity weapon = Arenas_GiveWeaponAtSlot( player, ref, slot, false )
            if ( IsAkimboRef( ref ) && !IsValid( weapon ) )
            {
                string fallback = GetWeaponFamily( ref ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET
                weapon = Arenas_GiveWeaponAtSlot( player, fallback, slot )
                data.materials = minint( ARENAS_MAX_CASH, data.materials + data.selectedItems[i].cost )
                data.materialsCarryover = data.materials
                data.selectedItems.remove( i )
                --i
                Akimbo_RejectPurchase( player, ref, false )
                ref = fallback
            }

			if ( IsValid( weapon ) )
			{
				Arenas_SetGrantedWeaponTier( weapon, ref )
				// Fill clip and give ammo
				if ( weapon.UsesClipsForAmmo() )
					weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
				#if DEVELOPER
					if ( GetDeveloperLevel() > 0 )
						printt( "[Arenas Grant] Weapon given successfully:", baseWeapon )
				#endif
			}
			else
			{
				Warning( "[Arenas Grant] Failed to give weapon %s", baseWeapon )
			}

			weaponSlot++
			continue
		}

		// Ordnance (grenades) - uses WEAPON_INVENTORY_SLOT_ANTI_TITAN with survival_finite_ordnance mod
		if ( Arenas_IsOrdnanceRef( ref ) )
		{
			string ordWeapon = Arenas_GetBaseWeaponFromRef( ref )
			SURVIVAL_AddToPlayerInventory( player, ref, 1 )

			entity existingOrd = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_ANTI_TITAN )
			if ( IsValid( existingOrd ) && existingOrd.GetWeaponClassName() == ordWeapon )
			{
				int count = SURVIVAL_CountItemsInInventory( player, ref )
				existingOrd.SetWeaponPrimaryClipCount( minint( count, existingOrd.GetWeaponPrimaryClipCountMax() ) )
			}
			else
			{
				if ( IsValid( existingOrd ) )
					player.TakeWeaponByEnt( existingOrd )
				player.GiveWeapon( ordWeapon, WEAPON_INVENTORY_SLOT_ANTI_TITAN, ["survival_finite_ordnance"] )
				entity newOrd = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_ANTI_TITAN )
				if ( IsValid( newOrd ) )
				{
					int count = SURVIVAL_CountItemsInInventory( player, ref )
					newOrd.SetWeaponPrimaryClipCount( minint( count, newOrd.GetWeaponPrimaryClipCountMax() ) )
				}
			}
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas Grant] Ordnance given:", ordWeapon )
			#endif
			continue
		}

		// Healing items
		if ( ref.find( "health_pickup_" ) == 0 )
		{
			SURVIVAL_AddToPlayerInventory( player, ref, 1 )
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas Grant] Heal given:", ref )
			#endif
			continue
		}

		// Everything else - try adding to inventory
		if ( SURVIVAL_Loot_IsRefValid( ref ) )
			SURVIVAL_AddToPlayerInventory( player, ref, 1 )
		else
			Warning( "[Arenas Grant] Unrecognized purchase ref %s", ref )
	}

	// Set active weapon
	if ( weaponSlot > 0 && IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) ) )
		Arenas_SelectLoadoutSlot( player, WEAPON_INVENTORY_SLOT_PRIMARY_0 )

	file.playerData[player] = data
	Arenas_SyncCashToClient( player )

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas Grant] DONE - weapons:", weaponSlot )
	#endif
}

// ============================================================================
// IMMEDIATE GRANT / REVOKE (called on buy/sell during buy phase)
// ============================================================================

// Main-weapon grants report native success before the purchase commits cash.
// This path has no script yield between capacity validation, grant and commit.
entity function Arenas_GiveWeaponAtSlot( entity player, string ref, int slot, bool activate = true )
{
    if ( IsAkimboRef( ref ) )
        return Akimbo_GivePair( player, ref, slot, activate )
    entity weapon
    try
    {
        if ( activate )
            weapon = player.GiveWeapon( Arenas_GetBaseWeaponFromRef( ref ), slot, Arenas_GetWeaponModsFromRef( ref ) )
        else
            weapon = player.GiveWeapon_NoDeploy( Arenas_GetBaseWeaponFromRef( ref ), slot, Arenas_GetWeaponModsFromRef( ref ) )
    }
    catch ( error )
    {
        Warning( "[Arenas] Native weapon grant failed for %s: %s", ref, string( error ) )
    }
    if ( IsValid( weapon ) )
    {
        Arenas_SetGrantedWeaponTier( weapon, ref )
        if ( weapon.UsesClipsForAmmo() )
            weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
    }
    return weapon
}

// Match the pair grant path for deferred loadouts. A plain main-hand
// selection can play a one-handed draw before the other hand is queued.
void function Arenas_SelectLoadoutSlot( entity player, int slot )
{
	entity main = player.GetNormalWeapon( slot )
	bool paired = IsValid( main ) && IsAkimboRef( main.GetWeaponClassName() )
		&& main.GetScriptInt0() == 0 && IsValid( player.GetNormalWeapon( slot + 5 ) )
	entity outgoing = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( paired && (!IsValid( outgoing ) || outgoing == main) )
		Akimbo_NativePrepareActivation( main.GetEntIndex(), main.GetEncodedEHandle() )
	player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, slot )
	if ( paired && IsValid( main ) && player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == main )
		Akimbo_NativeSetActive( main.GetEntIndex(), main.GetEncodedEHandle(), true )
}

bool function Arenas_ReplaceWeaponAtSlot( entity player, int slot, string targetRef, bool activate = true )
{
    entity previous = player.GetNormalWeapon( slot )
    // Catalog purchases are canonical. Replacing an equipped light-ammo CAR
    // keeps that engine-owned native class and its correct static ammo pool.
    if ( IsValid( previous ) && previous.GetWeaponClassName() == "mp_weapon_car_light" )
        targetRef = GetCarLightWeaponRef( targetRef )
    entity oldAlt = player.GetNormalWeapon( slot + 5 )
    if ( IsAkimboRef( targetRef ) && (!Akimbo_NativeAvailable()
        || (IsValid( oldAlt ) && !IsAkimboRef( oldAlt.GetWeaponClassName() ))) )
        return false
    string previousRef = IsValid( previous ) ? GetWeaponClassNameWithLockedSet( previous ) : ""
    array<string> previousMods
    if ( IsValid( previous ) )
        previousMods = previous.GetMods()
    int previousClip = IsValid( previous ) ? previous.GetWeaponPrimaryClipCount() : 0
    int previousAltClip = IsValid( oldAlt ) && IsAkimboRef( oldAlt.GetWeaponClassName() ) ? oldAlt.GetWeaponPrimaryClipCount() : 0
    Akimbo_ClearSlot( player, slot )
    if ( IsValid( previous ) )
        player.TakeNormalWeaponByIndexNow( slot )
    entity weapon = targetRef == "" ? null : Arenas_GiveWeaponAtSlot( player, targetRef, slot, activate )
    if ( targetRef != "" && !IsValid( weapon ) )
    {
        // No yield, cash deduction or selection commit occurs before this
        // replacement succeeds. Restore the exact prior tier/ammunition.
        entity restored
        if ( IsAkimboRef( previousRef ) )
            restored = Akimbo_GivePair( player, previousRef, slot, activate )
        else if ( previousRef != "" )
        {
            try
            {
                restored = player.GiveWeapon( Arenas_GetBaseWeaponFromRef( previousRef ), slot, previousMods )
            }
            catch ( error )
            {
                Warning( "[Arenas] Previous weapon restoration failed: %s", string( error ) )
            }
        }
        if ( IsValid( restored ) )
        {
            Arenas_SetGrantedWeaponTier( restored, previousRef )
            restored.SetWeaponPrimaryClipCount( minint( previousClip, restored.GetWeaponPrimaryClipCountMax() ) )
            entity restoredAlt = player.GetNormalWeapon( slot + 5 )
            if ( IsValid( restoredAlt ) && IsAkimboRef( restoredAlt.GetWeaponClassName() ) )
                restoredAlt.SetWeaponPrimaryClipCount( minint( previousAltClip, restoredAlt.GetWeaponPrimaryClipCountMax() ) )
            if ( activate && !IsAkimboRef( previousRef ) ) Arenas_SelectLoadoutSlot( player, slot )
        }
        return false
    }
    int activeSlot = slot
    if ( !IsValid( player.GetNormalWeapon( activeSlot ) ) )
        activeSlot = slot == 0 ? 1 : 0
    if ( !IsValid( player.GetNormalWeapon( activeSlot ) ) )
    {
        activeSlot = WEAPON_INVENTORY_SLOT_PRIMARY_2
        if ( !IsValid( player.GetNormalWeapon( activeSlot ) ) )
            GiveLoadoutMelee( player, activate )
    }
    // A newly granted pair has already queued both hands. A second main
    // selection here can interrupt its first draw during the same frame.
    if ( activate && !(activeSlot == slot && IsAkimboRef( targetRef )) )
        Arenas_SelectLoadoutSlot( player, activeSlot )
    return true
}

bool function Arenas_GrantWeaponItem( entity player, string ref, bool activate = true )
{
    if ( !IsValid( player ) || !IsAlive( player ) )
        return false
    string family = GetWeaponFamily( ref )
    for ( int slot = 0; slot < 2; ++slot )
    {
        entity previous = player.GetNormalWeapon( slot )
        if ( !IsValid( previous ) || GetWeaponFamily( previous.GetWeaponClassName() ) != family )
            continue
        if ( IsAkimboUpgradeRef( ref ) && GetWeaponClassNameWithLockedSet( previous ) != family + WEAPON_LOCKEDSET_SUFFIX_PURPLESET )
            return false
        return Arenas_ReplaceWeaponAtSlot( player, slot, ref, activate )
    }
    // Akimbo is an extra upgrade of an owned purple gun, never a base buy.
    if ( IsAkimboUpgradeRef( ref ) )
        return false
    for ( int slot = 0; slot < 2; ++slot )
        if ( !IsValid( player.GetNormalWeapon( slot ) ) )
            return Arenas_ReplaceWeaponAtSlot( player, slot, ref, activate )
    return false
}

bool function Arenas_RevokeWeaponItem( entity player, string ref, ArenaPlayerData data )
{
    string family = GetWeaponFamily( ref )
    for ( int slot = 0; slot < 2; ++slot )
    {
        entity previous = player.GetNormalWeapon( slot )
        if ( !IsValid( previous ) || GetWeaponFamily( previous.GetWeaponClassName() ) != family )
            continue
        string remainingRef = Arenas_GetHighestRemainingTier( data, family, ref )
        if ( GetCanonicalWeaponRef( remainingRef ) == GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( previous ) ) )
            return true
        return Arenas_ReplaceWeaponAtSlot( player, slot, remainingRef )
    }
    return true
}

// Grants a single item immediately when purchased during buy phase.
// Called from ClientCommand_Arenas_Select after materials are deducted.
void function Arenas_GrantItem( entity player, string ref, int countToGive = 1 )
{
	if ( !IsValid( player ) )
		return
	if ( !Arenas_AreAbilitiesEnabled() && (ref == "tactical_upgrade" || ref == "arenas_full_ultimate" || ref == "buy_passive") )
		return
	if ( ref == "gold_knockdown_shield" )
	{
		SURVIVAL_GivePlayerEquipment( player, ARENAS_SELF_REVIVE_SHIELD, 0 )
		if ( !PlayerHasPassive( player, ePassives.PAS_SELF_REVIVE ) )
			GivePassive( player, ePassives.PAS_SELF_REVIVE )
		return
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas GrantItem]", ref )
	#endif

	// A purchase is one real native charge, using this ability's ammo units.
	if ( ref == "tactical_upgrade" )
	{
		Arenas_AddTacticalCharge( player )
		return
	}

	if ( ref == "arenas_full_ultimate" )
	{
		Arenas_GrantUltimate( player )
		return
	}

	// Passive ability
	if ( ref == "buy_passive" )
	{
		int currentCharges = player.GetPlayerNetInt( "passiveCharges" )
		player.SetPlayerNetInt( "passiveCharges", currentCharges + 1 )
		return
	}

	// Ordnance (grenades) - use correct BR slot
	if ( Arenas_IsOrdnanceRef( ref ) )
	{
		string ordWeapon = Arenas_GetBaseWeaponFromRef( ref )
		SURVIVAL_AddToPlayerInventory( player, ref, countToGive )

		entity existingOrd = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_ANTI_TITAN )
		if ( IsValid( existingOrd ) && existingOrd.GetWeaponClassName() == ordWeapon )
		{
			int count = SURVIVAL_CountItemsInInventory( player, ref )
			existingOrd.SetWeaponPrimaryClipCount( minint( count, existingOrd.GetWeaponPrimaryClipCountMax() ) )
		}
		else
		{
			if ( IsValid( existingOrd ) )
				player.TakeWeaponByEnt( existingOrd )
			player.GiveWeapon( ordWeapon, WEAPON_INVENTORY_SLOT_ANTI_TITAN, ["survival_finite_ordnance"] )
			entity newOrd = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_ANTI_TITAN )
			if ( IsValid( newOrd ) )
			{
				int count = SURVIVAL_CountItemsInInventory( player, ref )
				newOrd.SetWeaponPrimaryClipCount( minint( count, newOrd.GetWeaponPrimaryClipCountMax() ) )
			}
		}
		return
	}

	// Healing items
	if ( Arenas_IsHealingRef( ref ) )
	{
		SURVIVAL_AddToPlayerInventory( player, ref, countToGive )
		return
	}

	// Weapons
	if ( Arenas_IsWeaponRef( ref ) )
	{
		Arenas_GrantWeaponItem( player, ref )
		return
	}

	// Fallback
	if ( SURVIVAL_Loot_IsRefValid( ref ) )
		SURVIVAL_AddToPlayerInventory( player, ref, countToGive )
}

// Revokes a single item immediately when sold during buy phase.
// Called from ClientCommand_Arenas_Unselect after materials are refunded.
void function Arenas_RevokeItem( entity player, string ref, ArenaPlayerData data, int countToTake = 1 )
{
	if ( !IsValid( player ) )
		return

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas RevokeItem]", ref )
	#endif

	if ( ref == "tactical_upgrade" )
	{
		Arenas_RemoveTacticalCharge( player, data )
		return
	}

	// Full ultimate
	if ( ref == "arenas_full_ultimate" )
	{
		player.SetPlayerNetInt( "ultimateCooldown", 0 )
		entity ult = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
		if ( IsValid( ult ) )
			Arenas_ZeroAbilityAmmo( ult )
		return
	}

	// Passive ability
	if ( ref == "buy_passive" )
	{
		int currentCharges = player.GetPlayerNetInt( "passiveCharges" )
		player.SetPlayerNetInt( "passiveCharges", maxint( 0, currentCharges - 1 ) )
		return
	}

	// Ordnance
	if ( Arenas_IsOrdnanceRef( ref ) )
	{
		SURVIVAL_RemoveFromPlayerInventory( player, ref, countToTake )
		int remaining = SURVIVAL_CountItemsInInventory( player, ref )
		entity ordWeapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_ANTI_TITAN )
		if ( remaining <= 0 )
		{
			if ( IsValid( ordWeapon ) )
				player.TakeWeaponByEnt( ordWeapon )
		}
		else if ( IsValid( ordWeapon ) )
		{
			ordWeapon.SetWeaponPrimaryClipCount( minint( remaining, ordWeapon.GetWeaponPrimaryClipCountMax() ) )
		}
		return
	}

	// Healing items
	if ( Arenas_IsHealingRef( ref ) )
	{
		SURVIVAL_RemoveFromPlayerInventory( player, ref, countToTake )
		return
	}

    // Weapons
    if ( Arenas_IsWeaponRef( ref ) )
    {
        Arenas_RevokeWeaponItem( player, ref, data )
        return
    }

	// Fallback
	if ( SURVIVAL_Loot_IsRefValid( ref ) )
		SURVIVAL_RemoveFromPlayerInventory( player, ref, countToTake )
}

// Finds the highest tier weapon ref still in selectedItems for the given base weapon,
// excluding a specific ref (the one being sold). Returns "" if none found.
string function Arenas_GetHighestRemainingTier( ArenaPlayerData data, string baseWeapon, string excludeRef )
{
	string bestRef = ""
	int bestTier = -1

	foreach ( ArenasSelectedItem item in data.selectedItems )
	{
		if ( item.ref == excludeRef )
			continue
		if ( !Arenas_IsWeaponRef( item.ref ) )
			continue

		string itemBase = GetWeaponFamily( item.ref )
		if ( itemBase != baseWeapon )
			continue

		// Determine tier from loot data
		int tier = 0
		if ( SURVIVAL_Loot_IsRefValid( item.ref ) )
		{
			LootData lootData = SURVIVAL_Loot_GetLootDataByRef( item.ref )
			tier = Arenas_GetShopWeaponTier( item.ref )
		}

		if ( tier >= bestTier )
		{
			bestTier = tier
			bestRef = item.ref
		}
	}

	return bestRef
}

// ============================================================================
// COMBAT PHASE
// ============================================================================
void function Arenas_GiveRoundAmmo( entity player )
{
	var weapons = GetDataTable( $"datatable/arenas/arenas_weapon_data.rpak" )
	int refColumn = GetDataTableColumnByName( weapons, "weaponRef" )
	int ammoColumn = GetDataTableColumnByName( weapons, "startingAmmo" )
	player.AmmoPool_SetCapacity( 999 )

	for ( int slot = WEAPON_INVENTORY_SLOT_PRIMARY_0; slot <= WEAPON_INVENTORY_SLOT_PRIMARY_1; slot++ )
	{
		entity weapon = player.GetNormalWeapon( slot )
		if ( !IsValid( weapon ) )
			continue
		if ( weapon.UsesClipsForAmmo() )
			weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
		if ( !GetWeaponInfoFileKeyField_GlobalBool( weapon.GetWeaponClassName(), "uses_ammo_pool" ) )
			continue

		string weaponRef = GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapon ) )
        weapons = AutopistolFusion_WeaponDataTable( weaponRef )
		int row = GetDataTableRowMatchingStringValue( weapons, refColumn, weaponRef )
		array<int> ammoTypes = [weapon.GetWeaponAmmoPoolType()]
		// CAR's two native definitions share one purchase. Supply both real
		// pools so the alternate mode works without buying a second weapon.
		if ( Car_IsWeapon( weapon ) )
			ammoTypes.append( eAmmoPoolType[Car_GetAlternateAmmoRef( weapon )] )
		foreach ( int ammoType in ammoTypes )
		{
			string ammoRef = AmmoType_GetRefFromIndex( ammoType )
			if ( !SURVIVAL_Loot_IsRefValid( ammoRef ) )
				continue
			int amount = row >= 0 ? GetDataTableInt( weapons, row, ammoColumn ) : 2 * SURVIVAL_Loot_GetLootDataByRef( ammoRef ).inventorySlotCount
			if ( amount > 0 )
				SURVIVAL_AddToPlayerInventory( player, ammoRef, amount )
			player.AmmoPool_SetCount( ammoType, SURVIVAL_CountItemsInInventory( player, ammoRef ) )
		}
	}
}

void function Arenas_CombatPhase()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] CombatPhase started" )
	#endif
	file.currentPhase = eArenaPhase.COMBAT
	foreach ( entity player, ArenaPlayerData data in file.playerData )
	{
		if ( Arenas_AreAbilitiesEnabled() && IsValid( player ) && data.setupRound == file.roundNumber && data.setupComplete && StatusEffect_GetSeverity( player, eStatusEffect.silenced ) <= 0.0 )
			player.Server_EnableAbilities()
	}
	foreach ( entity player in GetPlayerArray_Alive() )
		Arenas_GiveRoundAmmo( player )
	SetGameState( eGameState.Playing )
	SetGlobalNetIntSafe( "gameState", eGameState.Playing )

	// Log team state at combat start for debugging
	array<entity> leftAll = GetPlayerArrayOfTeam( file.leftTeam )
	array<entity> rightAll = GetPlayerArrayOfTeam( file.rightTeam )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Combat teams - IMC total:", leftAll.len(), "alive:", GetPlayerArrayOfTeam_Alive( file.leftTeam ).len(),
				"MILITIA total:", rightAll.len(), "alive:", GetPlayerArrayOfTeam_Alive( file.rightTeam ).len() )
	#endif

	// Walls already opened at end of BuyPhase (synced with client RUI timer)

	// Zoom minimap out for combat
	foreach ( entity player in GetPlayerArray() )
	{
		if ( IsValid( player ) )
			player.SetMinimapZoomScale( ARENAS_DEFAULT_MINIMAP_ZOOM, 1.0 )
	}

	// Spawn material canisters and loot bins for this round
	Arenas_SpawnCanisters()
	Arenas_SpawnLootBins()

	// Notify all clients that combat has begun (per-player announcement style)
	Arenas_SendRoundStartAnnouncement()

	// Round start battle chatter
	thread SurvivalCommentary_HostAnnounce( Arenas_GetRoundCommentaryBucket( file.roundNumber ), ARENAS_ROUNDSTART_BC_DELAY )

	thread Arenas_RunDeathfield()

	// Care package airdrop timer
	if ( file.currentAirdropContents.len() == 3 )
		thread Arenas_AirdropTimer()

	// Wait for one team to be eliminated or timeout
	float combatStartTime = Time()
	bool roundResolved = false

	while ( !roundResolved )
	{
		// Force next round via debug command
		if ( file.forceNextRound )
		{
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas] Force next round triggered" )
			#endif
			file.forceNextRound = false
			Arenas_RoundEnd( file.leftTeam )
			roundResolved = true
			break
		}

		// Check if either team is fully eliminated
		array<entity> leftAlive = GetPlayerArrayOfTeam_Alive( file.leftTeam )
		array<entity> rightAlive = GetPlayerArrayOfTeam_Alive( file.rightTeam )

		if ( leftAlive.len() == 0 && rightAlive.len() == 0 )
		{
			// Both teams eliminated simultaneously - draw/tie
			Arenas_RoundEnd( 0 ) // 0 = draw
			roundResolved = true
		}
		else if ( leftAlive.len() == 0 )
		{
			// Left team eliminated - right team wins
			Arenas_RoundEnd( file.rightTeam )
			roundResolved = true
		}
		else if ( rightAlive.len() == 0 )
		{
			// Right team eliminated - left team wins
			Arenas_RoundEnd( file.leftTeam )
			roundResolved = true
		}

		if ( !roundResolved )
			WaitFrame()
	}
}

// ============================================================================
// ROUND END
// ============================================================================
int function Arenas_CleanupRoundLoot( int realm = -1 )
{
	int removed = 0
	foreach ( string classname in ["prop_death_box", "prop_survival"] )
	{
		foreach ( entity loot in GetEntArrayByClass_Expensive( classname ) )
		{
			if ( !IsValid( loot ) || (realm >= 0 && !loot.GetRealms().contains( realm )) )
				continue
			loot.Destroy()
			removed++
		}
	}
	return removed
}

void function Arenas_RoundEnd( int winningTeam )
{
	file.currentPhase = eArenaPhase.ROUND_END

	// Clean up any remaining canisters, loot bins, airdrops
	Arenas_CleanupCanisters()
	Arenas_CleanupLootBins()
	Arenas_CleanupAirdrops()
	ClearCoverWalls()
	ClearPlacedTurrets()

	// Freeze ring in place (stays visible during round-end celebration)
	Arenas_FreezeDeathfield()

	// Clean up player abilities, tracked projectiles (traps, gas, drones, etc.), and deathboxes
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue

		PROTO_CleanupTrackedProjectiles( player )
		player.Signal( "CleanUpPlayerAbilities" )
	}

	Arenas_CleanupRoundLoot()

	if ( winningTeam == 0 )
	{
		// A simultaneous elimination does not advance either team's score.
		// numTies counts score tiebreakers, not drawn rounds.
		file.lastWonTeam = 0
		SetGlobalNetIntSafe( "arenas_lastWonTeam", 0 )
	}
	else
	{
		// Update scores
		if ( winningTeam == file.leftTeam )
			file.leftTeamScore++
		else
			file.rightTeamScore++

		file.lastWonTeam = winningTeam
		SetGlobalNetIntSafe( "arenas_lastWonTeam", winningTeam )

		// The stock scoreboard reads score; the Arenas HUD tracks round wins in score2.
		GameRules_SetTeamScore( file.leftTeam, file.leftTeamScore )
		GameRules_SetTeamScore( file.rightTeam, file.rightTeamScore )
		GameRules_SetTeamScore2( file.leftTeam, file.leftTeamScore )
		GameRules_SetTeamScore2( file.rightTeam, file.rightTeamScore )
	}

	// S9 has tiebreakers at 2-2 and 3-3, then sudden death at 4-4.
	// Keep the RUI's two completed-tiebreaker pips in sync with those scores.
	file.numTies = minint( ARENAS_MAX_TIES, maxint( 0, minint( file.leftTeamScore, file.rightTeamScore ) - (ARENAS_ROUNDS_TO_WIN - 1) ) )
	SetGlobalNetIntSafe( "arenas_numties", file.numTies )

	// Determine round won descriptor
	int roundWonDesc = Arenas_GetRoundWonDescriptor( winningTeam )

	// Notify clients
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue

		if ( winningTeam == 0 )
		{
			// Draw round - display as lost for everyone
			Remote_CallFunction_NonReplay( player, "ServerCallback_DisplayRoundLost" )
		}
		else if ( player.GetTeam() == winningTeam )
		{
			Remote_CallFunction_NonReplay( player, "ServerCallback_DisplayRoundWon", roundWonDesc )
		}
		else
		{
			Remote_CallFunction_NonReplay( player, "ServerCallback_DisplayRoundLost" )
		}
	}

	// Round end battle chatter
	thread SurvivalCommentary_HostAnnounce( eSurvivalCommentaryBucket.ROUND_WIN_BY_ELIM, ARENAS_ROUNDEND_BC_DELAY )

	wait ARENAS_ROUND_END_DELAY

	// Check match end conditions
	if ( Arenas_CheckMatchEnd() )
	{
		file.matchOver = true
		Arenas_StopDeathfield()
		return
	}

	// Fade to black before round restart (players will be teleported during black screen)
	foreach ( entity player in GetPlayerArray() )
	{
		if ( IsValid( player ) )
			ScreenFadeToBlack( player, 1.0, ARENAS_ROUND_RESTART_DELAY + 1.0 )
	}

	// Wait for fade before destroying ring
	wait 1.0

	Arenas_StopDeathfield()

	wait ARENAS_ROUND_RESTART_DELAY - 1.0
}

int function Arenas_GetRoundWonDescriptor( int winningTeam )
{
	if ( winningTeam == 0 )
		return eArenasRoundWonDescriptor.DEFAULT

	// Check for perfect round (winning team took no damage)
	bool perfectRound = true
	bool flawlessRound = true

	array<entity> winners = GetPlayerArrayOfTeam( winningTeam )
	foreach ( entity player in winners )
	{
		if ( !IsValid( player ) )
			continue
		if ( player in file.playerData )
		{
			// If anyone on the winning team died, not perfect
			if ( file.playerData[player].isEliminated )
				perfectRound = false
		}
		// Check health - if any damage taken at all, not flawless
		if ( IsAlive( player ) && player.GetHealth() < player.GetMaxHealth() )
			flawlessRound = false
	}

	// Check for clutch (1 alive vs full team)
	array<entity> aliveWinners = GetPlayerArrayOfTeam_Alive( winningTeam )
	int losingTeam = ( winningTeam == file.leftTeam ) ? file.rightTeam : file.leftTeam
	array<entity> losingTeamPlayers = GetPlayerArrayOfTeam( losingTeam )

	if ( aliveWinners.len() == 1 && losingTeamPlayers.len() >= 3 )
		return eArenasRoundWonDescriptor.CLUTCH

	if ( flawlessRound )
		return eArenasRoundWonDescriptor.FLAWLESS

	if ( perfectRound )
		return eArenasRoundWonDescriptor.PERFECT

	return eArenasRoundWonDescriptor.DEFAULT
}

bool function Arenas_CheckMatchEnd()
{
	int leftScore = file.leftTeamScore
	int rightScore = file.rightTeamScore
	int difference = maxint( leftScore, rightScore ) - minint( leftScore, rightScore )
	if ( difference == 0 )
		return false
	// The ninth decisive round ends the match 5-4 after a 4-4 tie.
	if ( minint( leftScore, rightScore ) >= ARENAS_ROUNDS_TO_WIN - 1 + ARENAS_MAX_TIES )
		return true
	return maxint( leftScore, rightScore ) >= ARENAS_ROUNDS_TO_WIN && difference >= 2
}

// ============================================================================
// MATCH END
// ============================================================================
void function Arenas_MatchEnd()
{
	file.currentPhase = eArenaPhase.MATCH_END

	// Signal to client that the match is complete (used by Arenas_IsMatchComplete())
	SetServerVar( "roundScoreLimitComplete", true )

	int winningTeam = 0
	if ( file.leftTeamScore > file.rightTeamScore )
		winningTeam = file.leftTeam
	else if ( file.rightTeamScore > file.leftTeamScore )
		winningTeam = file.rightTeam

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Match ended - Winner:", winningTeam, "Score:", file.leftTeamScore, "-", file.rightTeamScore )
	#endif

	// Match end battle chatter
	thread SurvivalCommentary_HostAnnounce( eSurvivalCommentaryBucket.WINNER, ARENAS_MATCHEND_COMMENTARY_DEALY )

	// Set winning team so GetWinningTeam() works on client for champion screen
	level.nv.winningTeam = winningTeam

	// Send winning squad data for champion screen display.
	// First clear existing data, then populate with each winning team member's stats.
	array<entity> winningPlayers = GetPlayerArrayOfTeam( winningTeam )
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue

		// This target exposes the original seven-argument winner callback rather
		// than the later Base/Extra pair used by the Season 9 scripts.
		Remote_CallFunction_NonReplay( player, "ServerCallback_AddWinningSquadData", -1, -1, 0, 0, 0, 0, 0 )

		// Send each winning team member's stats (S3 split: Base + Extra)
		foreach ( int idx, entity winner in winningPlayers )
		{
			if ( !IsValid( winner ) )
				continue

			int kills = 0
			int damage = 0
			if ( winner in file.playerData )
			{
				ArenaPlayerData data = file.playerData[winner]
				kills = data.killsThisMatch
				damage = data.damageThisMatch
			}

			Remote_CallFunction_NonReplay( player, "ServerCallback_AddWinningSquadData",
				idx, winner.GetEncodedEHandle(), kills, damage, 0, 0, 0 )
		}
	}

	// Use the regular podium sequence. It displays the local squad's
	// persisted match statistics when the camera move is complete.
	SetGameState( eGameState.Epilogue )
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue

		MakeInvincible( player )
		player.FreezeControlsOnServer()
		if ( player.IsBot() )
			continue

		Arenas_WriteMatchSummary( player, winningTeam )
		Remote_CallFunction_NonReplay( player, "ServerCallback_ShowWinningSquadSequence" )
	}

	wait max( 0.0, GetCurrentPlaylistVarFloat( "arenas_post_match_duration", ARENAS_MATCH_END_DELAY ) )
	Arenas_DisconnectFillerBotsForMapRestart()
	Arenas_RotateMap()
}

void function Arenas_WriteMatchSummary( entity viewer, int winningTeam )
{
	array<entity> squad = GetPlayerArrayOfTeam( viewer.GetTeam() )
	ArrayRemoveInvalid( squad )
	if ( squad.len() == 0 )
		squad.append( viewer )

	viewer.SetPersistentVar( "lastGameRank", viewer.GetTeam() == winningTeam ? 1 : 2 )
	int count = PersistenceGetArrayCount( "lastGameSquadStats" )
	for ( int i = 0; i < count; i++ )
	{
		entity member = i < squad.len() ? squad[i] : null
		int kills = 0
		int damage = 0
		if ( IsValid( member ) && member in file.playerData )
		{
			ArenaPlayerData data = file.playerData[member]
			kills = data.killsThisMatch
			damage = data.damageThisMatch
		}

		string slot = "lastGameSquadStats[" + i + "]"
		viewer.SetPersistentVar( slot + ".eHandle", IsValid( member ) ? member.GetEncodedEHandle() : 0 )
		viewer.SetPersistentVar( slot + ".kills", kills )
		viewer.SetPersistentVar( slot + ".damageDealt", damage )
		viewer.SetPersistentVar( slot + ".survivalTime", 0 )
		viewer.SetPersistentVar( slot + ".revivesGiven", 0 )
		viewer.SetPersistentVar( slot + ".respawnsGiven", 0 )
	}
}

void function Arenas_RotateMap()
{
	string playlist = GetCurrentPlaylistName()
	if ( !GetCurrentPlaylistVarBool( "arenas_rotate_maps", true ) )
	{
		GameRules_ChangeMap( GetMapName(), playlist )
		return
	}

	array<string> maps = Arenas_GetAvailablePlaylistMaps( playlist )
	if ( maps.len() == 0 )
	{
		Warning( "[Arenas] Playlist %s has no available maps; restarting the current map", playlist )
		GameRules_ChangeMap( GetMapName(), playlist )
		return
	}

	int currentIndex = maps.find( GetMapName() )
	string nextMap = maps[(currentIndex + 1) % maps.len()]
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Loading next map:", nextMap )
	#endif
	GameRules_ChangeMap( nextMap, playlist )
}

void function Arenas_DisconnectFillerBotsForMapRestart()
{
	int numBotsKicked = 0
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) || !player.IsBot() )
			continue

		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Disconnecting filler bot before map restart:", player.GetPlayerName() )
		#endif
		KickPlayerByName( player.GetPlayerName(), "arena_match_complete" )
		numBotsKicked++
	}

	if ( numBotsKicked == 0 )
		return

	// Let disconnect callbacks and the server snapshot queue release every fake
	// client before ChangeMap tears down the current engine job table.
	float timeoutTime = Time() + 5.0
	while ( Time() < timeoutTime )
	{
		bool hasConnectedBot = false
		foreach ( entity player in GetPlayerArray() )
		{
			if ( IsValid( player ) && player.IsBot() )
			{
				hasConnectedBot = true
				break
			}
		}

		if ( !hasConnectedBot )
			break

		wait 0.1
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Filler bot drain complete before map restart" )
	#endif
}

// ============================================================================
// PLAYER KILL TRACKING
// ============================================================================
void function Arenas_OnPlayerKilled( entity victim, entity attacker, var damageInfo )
{
	if ( file.currentPhase != eArenaPhase.COMBAT )
		return

	if ( !IsValid( victim ) )
		return
	victim.SetPlayerNetInt( "respawnStatus", eRespawnStatus.PLAYER_ELIMINATED )
	if ( !victim.IsBot() )
		thread Arenas_SpectateAfterDeath( victim )

	// Mark player as eliminated
	if ( victim in file.playerData )
	{
		ArenaPlayerData data = file.playerData[victim]
		data.isEliminated = true
		file.playerData[victim] = data
	}

	// Track kill for attacker and award kill bonus materials
	if ( IsValid( attacker ) && attacker.IsPlayer() && attacker != victim )
	{
		if ( attacker.GetTeam() != victim.GetTeam() )
		{
			if ( attacker in file.playerData )
			{
				ArenaPlayerData attackerData = file.playerData[attacker]
				attackerData.killsThisRound++
				attackerData.killsThisMatch++
				attackerData.materials = minint( attackerData.materials + ARENAS_KILL_REWARD, ARENAS_MAX_CASH )
				file.playerData[attacker] = attackerData
				Arenas_SyncCashToClient( attacker )

				// Sync kills to client netvar for HUD display
				attacker.SetPlayerNetInt( "kills", attackerData.killsThisMatch )
			}

			// First blood commentary
			if ( !file.firstBloodAnnounced )
			{
				file.firstBloodAnnounced = true
				thread SurvivalCommentary_KilledPlayerAnnounce( eSurvivalCommentaryBucket.FIRST_BLOOD, attacker, ARENAS_ONKILL_BC_DELAY, "bc_firstBlood", "bc_weTookFirstBlood" )
			}
		}
	}

	thread Arenas_CheckTeamEliminated()
}

void function Arenas_SpectateAfterDeath( entity player )
{
	player.EndSignal( "OnDestroy", "OnRespawned" )
	int round = file.roundNumber
	wait max( 0.0, GetCurrentPlaylistVarFloat( "arenas_deathcam_duration", 1.5 ) )
	bool openedDeathScreen = false

	while ( !IsAlive( player ) && file.currentPhase == eArenaPhase.COMBAT && file.roundNumber == round )
	{
		array<entity> teammates = GetPlayerArrayOfTeam_Alive( player.GetTeam() )
		if ( teammates.len() == 0 )
			return

		entity target = player.GetObserverTarget()
		player.SetPlayerNetInt( "spectatorTargetCount", teammates.len() )
		if ( !teammates.contains( target ) )
			player.SetObserverTarget( teammates[0] )
		if ( player.GetObserverMode() != OBS_MODE_IN_EYE )
		{
			player.SetSpecReplayDelay( Spectator_GetReplayDelay() )
			player.StartObserverMode( OBS_MODE_IN_EYE )
			player.UnfreezeControlsOnServer()
		}
		if ( !openedDeathScreen )
		{
			Remote_CallFunction_NonReplay( player, "ServerCallback_ShowDeathScreen" )
			openedDeathScreen = true
		}

		wait 0.25
	}
}

// ============================================================================
// DAMAGE TRACKING
// ============================================================================
#if DEVELOPER
string function Arenas_DamageAuditEntity( entity ent )
{
	if ( !IsValid( ent ) )
		return "invalid"

	string description = ent.GetClassName() + "#" + string( ent.GetEntIndex() )
	description += " script=" + ent.GetScriptName() + " position=" + string( ent.GetOrigin() )
	if ( ent.HasKey( "targetname" ) )
		description += " target=" + ent.GetValueForKey( "targetname" )
	if ( ent.GetClassName() == "trigger_hurt" )
	{
		foreach ( string key in ["damageSourceName", "damageSourceId", "damage", "damagemodel"] )
			if ( ent.HasKey( key ) )
				description += " " + key + "=" + ent.GetValueForKey( key )
	}
	return description
}
#endif

void function Arenas_OnPlayerDamaged( entity victim, var damageInfo )
{
	if ( file.currentPhase != eArenaPhase.COMBAT )
		return

	if ( !IsValid( victim ) )
		return

	entity attacker = DamageInfo_GetAttacker( damageInfo )
	int damage = int( DamageInfo_GetDamage( damageInfo ) )

	if ( damage <= 0 )
		return

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 && (!IsValid( attacker ) || !attacker.IsPlayer()) && file.environmentalDamageAuditCount < 36 )
		{
			file.environmentalDamageAuditCount++
			int source = DamageInfo_GetDamageSourceIdentifier( damageInfo )
			entity inflictor = DamageInfo_GetInflictor( damageInfo )
			entity weapon = DamageInfo_GetWeapon( damageInfo )
			DeathFieldData ring = SURVIVAL_GetDeathFieldData()
			printt( "[Arenas Ring Audit] SERVER", "round", file.roundNumber, "combatTime", Time() - file.buyPhaseEndTime,
				"victim", victim.GetPlayerName(), "source", source, "ringSource", eDamageSourceId.deathField,
				"damage", damage, "position", victim.GetOrigin(), "center", ring.center, "distance", Distance2D( victim.GetOrigin(), ring.center ),
				"radius", Arenas_GetCurrentDeathfieldRadius( ring ), "nativeRadius", DeathField_GetRadiusForNow(), "shrinkStartsIn", ring.startTime - Time() )
			// Non-player attackers include real NPC fire as well as map hazards.
			// Keep attribution next to the bounded ring sample instead of inferring
			// an environmental source from the callback's attacker filter.
			printt( "[Arenas Damage Audit] SOURCE", "sample", file.environmentalDamageAuditCount, "time", Time(),
				"source", source, "sourceRef", DamageSourceIDHasString( source ) ? DamageSourceIDToString( source ) : "unmapped",
				"damageType", DamageInfo_GetDamageType( damageInfo ), "scriptFlags", DamageInfo_GetCustomDamageType( damageInfo ),
				"damagePosition", DamageInfo_GetDamagePosition( damageInfo ),
				"attacker", Arenas_DamageAuditEntity( attacker ), "inflictor", Arenas_DamageAuditEntity( inflictor ),
				"weapon", Arenas_DamageAuditEntity( weapon ), "weaponClass", IsValid( weapon ) ? weapon.GetWeaponClassName() : "none" )
		}
	#endif

	// Track damage dealt by attacker
	if ( IsValid( attacker ) && attacker.IsPlayer() && attacker != victim )
	{
		if ( attacker.GetTeam() != victim.GetTeam() && attacker in file.playerData )
		{
			ArenaPlayerData attackerData = file.playerData[attacker]
			attackerData.damageThisRound += damage
			attackerData.damageThisMatch += damage
			file.playerData[attacker] = attackerData
		}
	}
}

// ============================================================================
// TEAM ELIMINATION CHECK (for deaths and disconnects during combat)
// ============================================================================
void function Arenas_CheckTeamEliminated()
{
	wait 0.1 // Let the departing player leave the alive list.

	if ( !Arenas_BleedoutEnabled() )
		return

	// A death or disconnect can remove the last rescuer without a new knock.
	CheckForTeamBleedout( file.leftTeam )
	CheckForTeamBleedout( file.rightTeam )
}

// ============================================================================
// BUY SYSTEM SERVER CALLBACKS
// ============================================================================
// Buy flow:
// 1. Client clicks item in buy menu
// 2. Client sends "Arenas_Select <idx> <cost> <ref>" via ClientCommand
// 3. Server validates affordability, deducts materials, tracks selection
// 4. Server syncs arenas_current_cash netvar -> client OnCurrentCashChanged -> UI refresh
// 5. Server sends ServerCallback_FinishedProcessingClickEvent to unblock UI

// ============================================================================
// ANNOUNCE STYLE PER-PLAYER (server sends appropriate style to each player)
// ============================================================================
void function Arenas_SendRoundStartAnnouncement()
{
	int leftScore = file.leftTeamScore
	int rightScore = file.rightTeamScore
	int minWinScore = ARENAS_ROUNDS_TO_WIN

	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue

		int announceStyle = eArenasRoundStartAnnounce.ROUND_NUM

		// Sudden death
		if ( file.numTies >= ARENAS_MAX_TIES )
		{
			announceStyle = eArenasRoundStartAnnounce.SUDDEN_DEATH
		}
		// Tiebreaker
		else if ( leftScore == rightScore && leftScore + 1 >= minWinScore )
		{
			announceStyle = eArenasRoundStartAnnounce.TIEBREAKER
		}
		// Match point
		else
		{
			int myTeam = player.GetTeam()
			int myScore = ( myTeam == file.leftTeam ) ? leftScore : rightScore
			int enemyScore = ( myTeam == file.leftTeam ) ? rightScore : leftScore

			bool enemyMatchPoint = enemyScore >= (minWinScore - 1) && enemyScore - myScore >= 1
			bool myMatchPoint = myScore >= (minWinScore - 1) && myScore - enemyScore >= 1

			if ( enemyMatchPoint )
				announceStyle = eArenasRoundStartAnnounce.MATCHPOINT_ENEMY
			else if ( myMatchPoint )
				announceStyle = eArenasRoundStartAnnounce.MATCHPOINT_YOU
		}

		Remote_CallFunction_NonReplay( player, "ServerCallback_Arenas_AnnounceRoundStart", announceStyle )
	}
}

// ============================================================================
// CLIENT COMMAND HANDLERS (Buy System)
// ============================================================================

bool function Arenas_CanPurchaseWeaponTier( entity player, string ref )
{
	if ( !(player in file.playerData) || !SURVIVAL_Loot_IsRefValid( ref ) )
		return false
	array<string> disabledWeapons = split( GetCurrentPlaylistVarString( "survival_disabled_weapons", "" ).tolower(), " " )
	if ( !Arenas_IsShopWeaponEligible( ref, SURVIVAL_Loot_GetLootDataByRef( ref ), disabledWeapons ) )
		return false
	string family = GetWeaponFamily( ref )
	array<string> chain = Arenas_GetShopWeaponChain( ref )
	int requestedTier = Arenas_GetShopWeaponTier( ref )
	if ( requestedTier < 0 )
		return false
	array<int> selectedTiers
	foreach ( ArenasSelectedItem purchase in file.playerData[player].selectedItems )
	{
		if ( !Arenas_IsWeaponRef( purchase.ref ) || GetWeaponFamily( purchase.ref ) != family )
			continue
		for ( int i = 0; i < chain.len(); ++i )
			if ( chain[i] == GetCanonicalWeaponRef( purchase.ref ) )
			{
				if ( i >= requestedTier )
					return false // Duplicate and downward buys must use the sale path.
				selectedTiers.append( i )
			}
	}
	// Prices may be zero. The authoritative purchase prefix, rather than a
	// cost or S3's native rarity classification, authorizes the next tier.
	for ( int i = 0; i < requestedTier; ++i )
		if ( !selectedTiers.contains( i ) )
			return false
	return true
}

void function Arenas_FinishShopRequest( entity player, string requestedRef )
{
	if ( !IsValid( player ) )
		return
	string ref = requestedRef == "fullUltimate" ? "arenas_full_ultimate" : requestedRef
	var items = GetDataTable( $"datatable/arenas/arenas_items.rpak" )
	int refColumn = GetDataTableColumnByName( items, "ref" )
	int lootColumn = GetDataTableColumnByName( items, "lootOrPerkRef" )
	int row = GetDataTableRowMatchingStringValue( items, refColumn, ref )
	if ( row < 0 )
		row = GetDataTableRowMatchingStringValue( items, lootColumn, ref )
	int kind = 1
	int identity = row
	string rowRef = row >= 0 ? GetDataTableString( items, row, refColumn ) : ref
	string lootRef = row >= 0 ? GetDataTableString( items, row, lootColumn ) : ref
	if ( row < 0 && SURVIVAL_Loot_IsRefValid( ref ) )
	{
		kind = 0
		identity = SURVIVAL_Loot_GetLootDataByRef( ref ).index
	}
	if ( identity >= 0 )
	{
		int count = 0
		if ( player in file.playerData )
			foreach ( ArenasSelectedItem purchase in file.playerData[player].selectedItems )
				if ( purchase.ref == rowRef || (lootRef != "" && purchase.ref == lootRef) )
					count++
		Remote_CallFunction_NonReplay( player, "Arenas_ShopState", kind, identity,
			minint( count, ARENAS_MAX_SELECTION_SYNC_COUNT ) )
	}
	Remote_CallFunction_NonReplay( player, "ServerCallback_FinishedProcessingClickEvent" )
}

ArenasPurchaseSpec function Arenas_GetPurchaseSpec( entity player, string requestedRef )
{
	ArenasPurchaseSpec spec
	spec.ref = requestedRef == "fullUltimate" ? "arenas_full_ultimate" : requestedRef
	if ( GetCanonicalWeaponRef( spec.ref ) != spec.ref )
		return spec // Internal native ammo variants are never direct purchases.

    if ( IsAkimboUpgradeRef( spec.ref ) )
    {
        if ( !Akimbo_NativeAvailable() || !SURVIVAL_Loot_IsRefValid( spec.ref ) || !(player in file.playerData) )
            return spec
        string prerequisite = GetWeaponFamily( spec.ref ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET
        bool hasPurple = false
        foreach ( ArenasSelectedItem purchase in file.playerData[player].selectedItems )
        {
            if ( purchase.ref == spec.ref )
                return spec
            if ( purchase.ref == prerequisite )
                hasPurple = true
        }
        if ( hasPurple )
            spec.cost = GetCurrentPlaylistVarInt( "arenas_" + spec.ref + "_cost_override", 300 )
        return spec
    }
	var items = GetDataTable( $"datatable/arenas/arenas_items.rpak" )
	int refColumn = GetDataTableColumnByName( items, "ref" )
	int row = GetDataTableRowMatchingStringValue( items, refColumn, spec.ref )
	if ( row < 0 )
		row = GetDataTableRowMatchingStringValue( items, GetDataTableColumnByName( items, "lootOrPerkRef" ), spec.ref )
	if ( row >= 0 )
	{
		string storeRef = GetDataTableString( items, row, refColumn )
		// Reject the whole skill category, including raw ability/passive refs
		// sent directly by a client instead of the three normal shop buttons.
		if ( !Arenas_AreAbilitiesEnabled() && GetDataTableString( items, row, GetDataTableColumnByName( items, "category" ) ) == "skills" )
			return spec
		if ( storeRef == "gold_knockdown_shield" )
			spec.ref = storeRef
		spec.count = maxint( 1, GetDataTableInt( items, row, GetDataTableColumnByName( items, "numToGive" ) ) )
		string passiveName = GetDataTableString( items, row, GetDataTableColumnByName( items, "passive" ) )
		if ( passiveName in ePassives )
			spec.passive = ePassives[passiveName]
		if ( spec.ref == "tactical_upgrade" || spec.ref == "arenas_full_ultimate" || spec.ref == "buy_passive" )
		{
			if ( !LoadoutSlot_IsReady( ToEHI( player ), Loadout_CharacterClass() ) )
				return spec
			ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
			if ( spec.ref == "buy_passive" )
			{
				ItemFlavor ability = CharacterClass_GetPassiveAbility( character )
				storeRef = GetGlobalSettingsString( ItemFlavor_GetAsset( ability ), "passiveScriptRef" )
				if ( !(storeRef in ePassives) )
					return spec
				spec.passive = ePassives[storeRef]
			}
			else
			{
				if ( spec.ref == "arenas_full_ultimate" && !CharacterClass_HasUltimateAbility( character ) )
					return spec
				ItemFlavor ability = spec.ref == "tactical_upgrade" ? CharacterClass_GetTacticalAbility( character ) : CharacterClass_GetUltimateAbility( character )
				storeRef = CharacterAbility_GetWeaponClassname( ability )
			}
			if ( spec.ref == "arenas_full_ultimate" && !Arenas_HasFiniteUltimateSupport( storeRef ) )
				return spec
			if ( storeRef == "mp_ability_phase_door" && !PhaseDoor_HasTeleportBackend() )
				return spec
			if ( spec.ref == "tactical_upgrade" && !Arenas_HasFiniteTacticalSupport( storeRef ) )
			{
				Warning( "[Arenas Ammo] Tactical config is absent from the target install: " + storeRef )
				return spec
			}
			storeRef = GetShopAbilityPriceRef( storeRef )
			row = GetDataTableRowMatchingStringValue( items, refColumn, storeRef )
			if ( row < 0 )
				return spec
		}
		int cost = GetDataTableInt( items, row, GetDataTableColumnByName( items, "cost" ) )
		spec.cost = GetCurrentPlaylistVarInt( "arenas_" + storeRef + "_cost_override", cost )
		return spec
	}
	if ( !Arenas_IsWeaponRef( spec.ref ) )
		return spec
	var weapons = GetDataTable( $"datatable/arenas/arenas_weapon_data.rpak" )
	weapons = AutopistolFusion_WeaponDataTable( spec.ref )
	row = GetDataTableRowMatchingStringValue( weapons, GetDataTableColumnByName( weapons, "weaponRef" ), spec.ref )
	if ( row < 0 )
		return spec
	int cost = GetDataTableInt( weapons, row, GetDataTableColumnByName( weapons, "cost" ) )
	spec.cost = GetCurrentPlaylistVarInt( "arenas_" + spec.ref + "_cost_override", cost )
	return spec
}

bool function ClientCommand_Arenas_Select( entity player, array<string> args )
{
	// Expected args: <index> <cost> <ref>
	if ( !IsValid( player ) || args.len() < 3 )
		return false

	if ( file.currentPhase != eArenaPhase.BUY_PHASE || !IsAlive( player ) || !( player in file.playerData ) )
	{
		Arenas_FinishShopRequest( player, args[2] )
		return false
	}

	ArenasPurchaseSpec spec = Arenas_GetPurchaseSpec( player, args[2] )
	int cost = spec.cost
	string ref = spec.ref
	if ( cost < 0 || cost > ARENAS_MAX_CASH || (spec.passive >= 0 && player.HasPassive( spec.passive )) )
	{
		Arenas_FinishShopRequest( player, args[2] )
		return true
	}

	if ( Arenas_IsWeaponRef( ref ) && !Arenas_CanPurchaseWeaponTier( player, ref ) )
	{
		Arenas_FinishShopRequest( player, args[2] )
		return true
	}

	ArenaPlayerData data = file.playerData[player]

	if ( ref == "gold_knockdown_shield" && Inventory_GetPlayerEquipment( player, "incapshield" ) == ARENAS_SELF_REVIVE_SHIELD )
	{
		Arenas_FinishShopRequest( player, args[2] )
		return true
	}

	// Enforce ability purchase limits server-side
	if ( ref == "tactical_upgrade" || ref == "arenas_full_ultimate" || ref == "buy_passive" )
	{
		int refCount = 0
		foreach ( sel in data.selectedItems )
			if ( sel.ref == ref )
				refCount++

		int maxCount = 1
		if ( ref == "tactical_upgrade" )
			maxCount = GetCurrentPlaylistVarInt( "arenas_max_tactical_upgrades", 2 )

		if ( refCount >= maxCount )
		{
			#if DEVELOPER
				if ( GetDeveloperLevel() > 0 )
					printt( "[Arenas] Player", player.GetPlayerName(), "already at max for", ref, "count:", refCount )
			#endif
			Arenas_FinishShopRequest( player, args[2] )
			return true
		}
	}

	// Check if player can afford it
	if ( data.materials < cost )
	{
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Player", player.GetPlayerName(), "cannot afford", ref, "cost:", cost, "has:", data.materials )
		#endif
		Arenas_FinishShopRequest( player, args[2] )
		return true
	}

	// Validate the actual native slots and grant before committing weapon cost.
	// UI capacity checks can be stale or bypassed by another client command.
	bool weaponGranted = spec.passive < 0 && Arenas_IsWeaponRef( ref )
	if ( weaponGranted && !Arenas_GrantWeaponItem( player, ref ) )
	{
		Arenas_FinishShopRequest( player, args[2] )
		return true
	}
	bool tacticalGranted = ref == "tactical_upgrade"
	bool ultimateGranted = ref == "arenas_full_ultimate"
	if ( (tacticalGranted && !Arenas_AddTacticalCharge( player )) || (ultimateGranted && !Arenas_GrantUltimate( player )) )
	{
		Arenas_FinishShopRequest( player, args[2] )
		return true
	}

	// Deduct materials and track selection
	data.materials -= cost
	ArenasSelectedItem selection
	selection.ref = ref
	selection.cost = cost
	selection.count = spec.count
	selection.passive = spec.passive
	data.selectedItems.append( selection )
	file.playerData[player] = data

	// The packed store's count/passive fields are part of the purchase.
	if ( spec.passive >= 0 )
	{
		if ( ref == "gold_knockdown_shield" )
		{
			data.knockdownShieldBeforePurchase = Inventory_GetPlayerEquipment( player, "incapshield" )
			SURVIVAL_GivePlayerEquipment( player, ARENAS_SELF_REVIVE_SHIELD, 0 )
		}
		GivePassive( player, spec.passive )
		data.purchasedPassives.append( spec.passive )
		file.playerData[player] = data
	}
	else if ( !weaponGranted && !tacticalGranted && !ultimateGranted )
		Arenas_GrantItem( player, ref, spec.count )

	// Sync cash to client (triggers OnCurrentCashChanged -> UI refresh)
	Arenas_SyncCashToClient( player )

	// Tell client we finished processing
	Arenas_FinishShopRequest( player, args[2] )

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Player", player.GetPlayerName(), "bought", ref, "for", cost, "remaining:", data.materials )
	#endif
	return true
}

bool function ClientCommand_Arenas_Unselect( entity player, array<string> args )
{
	// Expected args: <index> <cost> <ref>
	if ( !IsValid( player ) || args.len() < 3 )
		return false

	if ( file.currentPhase != eArenaPhase.BUY_PHASE || !IsAlive( player ) || !( player in file.playerData ) )
	{
		Arenas_FinishShopRequest( player, args[2] )
		return false
	}

	int cost = 0
	int count = 1
	int passive = -1
	string ref = args[2] == "fullUltimate" ? "arenas_full_ultimate" : args[2]

	// Find and remove the matching item from selections
	ArenaPlayerData data = file.playerData[player]

    if ( Arenas_IsWeaponRef( ref ) )
        foreach ( ArenasSelectedItem purchase in data.selectedItems )
            if ( Arenas_IsWeaponRef( purchase.ref ) && GetWeaponFamily( purchase.ref ) == GetWeaponFamily( ref )
                && Arenas_GetShopWeaponTier( purchase.ref ) > Arenas_GetShopWeaponTier( ref ) )
            {
                Arenas_FinishShopRequest( player, args[2] )
                return true
            }
    bool weaponRevoked = false
	bool found = false
	for ( int i = 0; i < data.selectedItems.len(); i++ )
	{
		if ( data.selectedItems[i].ref == ref )
		{
			cost = data.selectedItems[i].cost // Use server-tracked purchase metadata for refund
			count = data.selectedItems[i].count
			passive = data.selectedItems[i].passive

            weaponRevoked = passive < 0 && Arenas_IsWeaponRef( ref )
            if ( weaponRevoked && !Arenas_RevokeWeaponItem( player, ref, data ) )
            {
                Arenas_FinishShopRequest( player, args[2] )
                return true
            }
			data.selectedItems.remove( i )
			found = true
			break
		}
	}

	if ( !found )
	{
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Player", player.GetPlayerName(), "tried to unselect", ref, "but it was not found" )
		#endif
		Arenas_FinishShopRequest( player, args[2] )
		return true
	}

	// Refund materials
	data.materials = minint( data.materials + cost, ARENAS_MAX_CASH )
	file.playerData[player] = data

	if ( passive >= 0 )
	{
		TakePassive( player, passive )
		data.purchasedPassives.fastremovebyvalue( passive )
		if ( ref == "gold_knockdown_shield" )
		{
			if ( SURVIVAL_Loot_IsRefValid( data.knockdownShieldBeforePurchase ) )
				SURVIVAL_GivePlayerEquipment( player, data.knockdownShieldBeforePurchase, 0 )
			data.knockdownShieldBeforePurchase = ""
		}
		file.playerData[player] = data
	}
	else if ( !weaponRevoked )
		Arenas_RevokeItem( player, ref, data, count )

	// Sync cash to client
	Arenas_SyncCashToClient( player )

	// Tell client we finished processing
	Arenas_FinishShopRequest( player, args[2] )

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Player", player.GetPlayerName(), "refunded", ref, "for", cost, "remaining:", data.materials )
	#endif
	return true
}

bool function ClientCommand_Arenas_SetOptic( entity player, array<string> args )
{
	if ( !IsValid( player ) || !IsAlive( player ) || args.len() < 2 || file.currentPhase != eArenaPhase.BUY_PHASE )
		return false
	if ( !Arenas_IsIntegerArgument( args[0] ) || !Arenas_IsIntegerArgument( args[1], true ) )
		return false
	int weaponIndex = args[0].tointeger()
	int opticIndex = args[1].tointeger()
	if ( !SURVIVAL_Loot_IsLootIndexValid( weaponIndex ) || (opticIndex != -1 && !SURVIVAL_Loot_IsLootIndexValid( opticIndex )) )
		return false
	LootData weaponData = SURVIVAL_Loot_GetLootDataByIndex( weaponIndex )
	if ( weaponData.lootType != eLootType.MAINWEAPON )
		return false
	string canonicalWeaponRef = GetCanonicalWeaponRef( weaponData.ref )
	entity weapon = null
	for ( int slot = WEAPON_INVENTORY_SLOT_PRIMARY_0; slot <= WEAPON_INVENTORY_SLOT_PRIMARY_1; slot++ )
	{
		entity candidate = player.GetNormalWeapon( slot )
		if ( IsValid( candidate ) && GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( candidate ) ) == canonicalWeaponRef )
		{
			weapon = candidate
			break
		}
	}
	if ( !IsValid( weapon ) )
		return true
	string opticRef = ""
	if ( opticIndex >= 0 )
	{
		LootData opticData = SURVIVAL_Loot_GetLootDataByIndex( opticIndex )
		opticRef = opticData.ref
		if ( !CanAttachmentEquipToAttachPoint( opticData.ref, "sight" ) || !CanAttachToWeapon( opticRef, weapon.GetWeaponClassName() ) )
			return false
		var tableData = AutopistolFusion_WeaponDataTable( canonicalWeaponRef )
		array<string> allowedOptics
		foreach ( string suffix in ["", WEAPON_LOCKEDSET_SUFFIX_WHITESET, WEAPON_LOCKEDSET_SUFFIX_BLUESET, WEAPON_LOCKEDSET_SUFFIX_PURPLESET] )
		{
			string tierRef = GetWeaponFamily( canonicalWeaponRef ) + suffix
			int row = GetDataTableRowMatchingStringValue( tableData, GetDataTableColumnByName( tableData, "weaponRef" ), tierRef )
			if ( row >= 0 )
				allowedOptics.extend( split( GetDataTableString( tableData, row, GetDataTableColumnByName( tableData, "availableOptics" ) ), " " ) )
			if ( tierRef == canonicalWeaponRef )
				break
		}
		if ( !allowedOptics.contains( opticRef ) )
			return false
	}
	if ( IsAkimboRef( weapon.GetWeaponClassName() ) )
		return Akimbo_SetOptic( weapon, opticRef )
	array<entity> opticWeapons = [weapon]
	foreach ( entity target in opticWeapons )
	{
		array<string> previousOptics
		foreach ( string mod in target.GetMods() )
			if ( SURVIVAL_Loot_IsRefValid( mod ) && CanAttachmentEquipToAttachPoint( mod, "sight" ) )
				previousOptics.append( mod )
		foreach ( string mod in previousOptics )
			target.RemoveMod( mod )
		if ( opticRef != "" )
			target.AddMod( opticRef )
	}
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Applied optic", opticRef, "to", weaponData.ref )
	#endif
	return true
}

bool function ClientCommand_Arenas_ChangeWeaponTab( entity player, array<string> args )
{
	if ( !IsValid( player ) || args.len() < 1 )
		return false

	// Tab change is client-side only, server just acknowledges
	return true
}

bool function ClientCommand_Arenas_OnBuyMenuOpen( entity player, array<string> args )
{
	if ( !IsValid( player ) )
		return false
	if ( player in file.playerData )
		file.playerData[player].hasConfirmedLoadout = false
	return true
}

bool function ClientCommand_Arenas_OnBuyMenuClose( entity player, array<string> args )
{
	if ( !IsValid( player ) )
		return false

	// Track that the player has closed/confirmed their buy menu
	if ( player in file.playerData )
		file.playerData[player].hasConfirmedLoadout = true

	return true
}

bool function ClientCommand_Arenas_ForceNextRound( entity player, array<string> args )
{
	if ( !IsValid( player ) )
		return false

	if ( !GetDeveloperLevel() )
		return false

	file.forceNextRound = true
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Force next round requested by", player.GetPlayerName() )
	#endif
	return true
}

// ============================================================================
// EQUIPMENT NETVAR SETUP
// ============================================================================
// Sets arenas_available_equipment_0..10 global netvars so the client buy menu
// knows which store indices to display in the heal/ordnance/ability slots.
// Called directly from Arenas_ServerGamemode_Init (loot datatables already loaded by then).
//
// UI layout expects:
//   Slots 0-2 = Ability section  (tactical_upgrade, arenas_full_ultimate, buy_passive)
//   Slots 3-10 = Consumable section (heals, ordnance, utility items)
//
// The datatable row order may not match this layout, so we sort items
// by type before assigning them to slots.
void function Arenas_SetEquipmentNetvars()
{
	// The client builds store indices as:
	//   [0..N-1] = weapons from SURVIVAL_Loot_GetLootDataTable() (MAINWEAPON entries)
	//   [N..N+M-1] = rows from arenas_items datatable
	// We need to count weapons the same way the client does to get the offset.

	table<string, LootData> allLootData = SURVIVAL_Loot_GetLootDataTable()
	array<string> disabledWeapons = split( GetCurrentPlaylistVarString( "survival_disabled_weapons", "" ).tolower(), " " )

	int weaponCount = 0
	foreach ( ref, data in allLootData )
	{
		if ( !Arenas_IsShopWeaponEligible( ref, data, disabledWeapons ) )
			continue
		weaponCount++
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Equipment netvar setup - weapon count offset:", weaponCount )
	#endif

	// Read arenas_items datatable (same one the client reads)
	var dataTable = GetDataTable( $"datatable/arenas/arenas_items.rpak" )
	int numRows = GetDatatableRowCount( dataTable )

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Equipment netvar setup - datatable rows:", numRows )
	#endif

	// Separate items into abilities and consumables.
	// The client UI has hardcoded expectations:
	//   Slot 0 = buy_passive       (Ability_0 in UI)
	//   Slot 1 = tactical_upgrade  (Ability_1 in UI, also read by arenas_player_tactical)
	//   Slot 2 = arenas_full_ultimate (Ability_2 in UI, also read by arenas_player_ultimate)
	//   Slots 3-10 = consumable items (Equipment_0..7 in UI)
	int passiveRow = -1
	int tacticalRow = -1
	int ultimateRow = -1
	array<int> consumableRows

	for ( int i = 0; i < numRows; i++ )
	{
		string itemRef = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "ref" ) )
		if ( itemRef == "buy_passive" )
			passiveRow = i
		else if ( itemRef == "tactical_upgrade" )
			tacticalRow = i
		else if ( itemRef == "arenas_full_ultimate" )
			ultimateRow = i
		else
			consumableRows.append( i )

		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Datatable row", i, "ref:", itemRef )
		#endif
	}

	// Assign abilities to their fixed slots
	if ( passiveRow != -1 )
	{
		SetGlobalNetIntSafe( "arenas_available_equipment_0", weaponCount + passiveRow )
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Slot 0 (passive) = store index", weaponCount + passiveRow, "(row", passiveRow, ")" )
		#endif
	}
	if ( tacticalRow != -1 )
	{
		SetGlobalNetIntSafe( "arenas_available_equipment_1", weaponCount + tacticalRow )
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Slot 1 (tactical) = store index", weaponCount + tacticalRow, "(row", tacticalRow, ")" )
		#endif
	}
	if ( ultimateRow != -1 )
	{
		SetGlobalNetIntSafe( "arenas_available_equipment_2", weaponCount + ultimateRow )
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Slot 2 (ultimate) = store index", weaponCount + ultimateRow, "(row", ultimateRow, ")" )
		#endif
	}

	// Assign consumables to slots 3-10
	int slotIndex = 3
	foreach ( int row in consumableRows )
	{
		if ( slotIndex >= 11 )
			break
		int storeIndex = weaponCount + row
		SetGlobalNetIntSafe( "arenas_available_equipment_" + slotIndex, storeIndex )
		string itemRef = GetDataTableString( dataTable, row, GetDataTableColumnByName( dataTable, "ref" ) )
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas] Consumable slot", slotIndex, "= store index", storeIndex, "ref:", itemRef, "(row", row, ")" )
		#endif
		slotIndex++
	}

	int abilityCount = ( passiveRow != -1 ? 1 : 0 ) + ( tacticalRow != -1 ? 1 : 0 ) + ( ultimateRow != -1 ? 1 : 0 )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas] Equipment netvars set:", abilityCount, "abilities +", consumableRows.len(), "consumables =", slotIndex, "total slots" )
	#endif
}

// ============================================================================
// UTILITY FUNCTIONS
// ============================================================================
ArenaPlayerData function Arenas_GetPlayerData( entity player )
{
	if ( player in file.playerData )
		return file.playerData[player]

	ArenaPlayerData data
	return data
}

// Read-only runtime evidence for the isolated local mode test.
void function Arenas_DebugPrintState()
{
	printt( "[Arenas Audit] phase", file.currentPhase, "round", file.roundNumber, "score", file.leftTeamScore, file.rightTeamScore, "buyRemaining", file.buyPhaseEndTime - Time(), "spawns", file.spawnLocations.len(), "walls", file.startZoneBrushes.len() )
	foreach ( entity player in GetPlayerArray() )
	{
		if ( !IsValid( player ) )
			continue
		printt( "[Arenas Audit] player", player.GetPlayerName(), "team", player.GetTeam(), "bot", player.IsBot(), "alive", IsAlive( player ), "origin", player.GetOrigin() )
		if ( player in file.playerData )
		{
			ArenaPlayerData data = file.playerData[player]
			printt( "[Arenas Audit] economy", data.materials, "buyUnspent", data.materialsCarryover, "kills", data.killsThisRound, "canisters", data.canistersThisRound, "purchases", data.selectedItems.len() )
		}
		if ( IsAlive( player ) )
		{
			printt( "[Arenas Audit] equipment", EquipmentSlot_GetLootRefForSlot( player, "armor" ), EquipmentSlot_GetLootRefForSlot( player, "helmet" ), "shields", player.GetShieldHealth(), player.GetShieldHealthMax(), "syringes", SURVIVAL_CountItemsInInventory( player, "health_pickup_health_small" ), "cells", SURVIVAL_CountItemsInInventory( player, "health_pickup_combo_small" ) )
			entity tactical = player.GetOffhandWeapon( OFFHAND_TACTICAL )
			if ( IsValid( tactical ) )
				printt( "[Arenas Audit] tactical", tactical.GetWeaponClassName(), "clip", tactical.GetWeaponPrimaryClipCount(), "reserve", tactical.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ), "unit", Arenas_TacticalAmmoPerCharge( tactical ), "nativeRegen", tactical.GetWeaponSettingFloat( eWeaponVar.regen_ammo_refill_rate ), "modCount", tactical.GetMods().len() )
			if ( EquipmentSlot_IsValidEquipmentSlot( "gadgetslot" ) )
				printt( "[Arenas Audit] gadget", EquipmentSlot_GetLootRefForSlot( player, "gadgetslot" ), "slot6", player.GetNormalWeapon( 6 ) )
		}
	}
}

// S3 lacks S9/ammo_regen_takes_from_stockpile. Keep native clip and
// stockpile counts, and transfer paid reserve at the original weapon rate.
int function Arenas_TacticalAmmoPerCharge( entity weapon )
{
	return maxint( 1, weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot ) ) * maxint( 1, weapon.GetWeaponSettingInt( eWeaponVar.burst_fire_count ) )
}

int function Arenas_TacticalAmmoTotal( entity weapon )
{
	return weapon.GetWeaponPrimaryClipCount() + weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
}

bool function Arenas_AddTacticalCharge( entity player )
{
	if ( !Arenas_AreAbilitiesEnabled() )
		return false
	entity weapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
	bool newWeapon = !IsValid( weapon )
	if ( newWeapon )
	{
		// GetPurchaseSpec already established that the character slot is ready.
		ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
		ItemFlavor tactical = CharacterClass_GetTacticalAbility( character )
		string weaponClass = CharacterAbility_GetWeaponClassname( tactical )
		array<string> mods = GetLegendAbilityMods( weaponClass )
		if ( GetWeaponMods_Global( weaponClass ).contains( ARENAS_FINITE_TACTICAL_MOD ) )
			mods.append( ARENAS_FINITE_TACTICAL_MOD )
		player.GiveOffhandWeapon( weaponClass, OFFHAND_TACTICAL, mods )
		weapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
	}
	if ( !IsValid( weapon ) )
		return false
	if ( !GetWeaponMods_Global( weapon.GetWeaponClassName() ).contains( ARENAS_FINITE_TACTICAL_MOD ) )
	{
		int charge = Arenas_TacticalAmmoPerCharge( weapon )
		bool firstCharge = !(weapon in file.finiteAbilityAmmo)
		if ( firstCharge )
		{
			ArenasAbilityAmmo ammo
			file.finiteAbilityAmmo[weapon] <- ammo
			weapon.SetWeaponPrimaryClipCount( 0 )
			weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, 0 )
		}
		ArenasAbilityAmmo ammo = file.finiteAbilityAmmo[weapon]
		ammo.remaining += charge
		int clip = minint( weapon.GetWeaponPrimaryClipCountMax(), weapon.GetWeaponPrimaryClipCount() + charge )
		weapon.SetWeaponPrimaryClipCount( minint( clip, ammo.remaining ) )
		weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, maxint( 0, ammo.remaining - weapon.GetWeaponPrimaryClipCount() ) )
		ammo.lastClip = weapon.GetWeaponPrimaryClipCount()
		file.finiteAbilityAmmo[weapon] = ammo
		if ( firstCharge )
			thread Arenas_ClampAbilityAmmo( weapon )
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas Ammo] stock purchase", weapon.GetWeaponClassName(), "paid ammo:", ammo.remaining )
		#endif
		return true
	}
	bool startRefill = newWeapon || !weapon.HasMod( ARENAS_FINITE_TACTICAL_MOD )
	if ( startRefill )
	{
		if ( !weapon.HasMod( ARENAS_FINITE_TACTICAL_MOD ) )
			weapon.AddMod( ARENAS_FINITE_TACTICAL_MOD )
		// Never inherit free default clip/reserve from GiveOffhandWeapon.
		weapon.SetWeaponPrimaryClipCount( 0 )
		weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, 0 )
	}
	int amount = Arenas_TacticalAmmoPerCharge( weapon )
	int clipSpace = maxint( 0, weapon.GetWeaponPrimaryClipCountMax() - weapon.GetWeaponPrimaryClipCount() )
	int intoClip = minint( clipSpace, amount )
	weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCount() + intoClip )
	weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) + amount - intoClip )
	if ( startRefill )
		thread Arenas_RefillFiniteTactical( player, weapon, file.roundNumber )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas Ammo] purchase", weapon.GetWeaponClassName(), "unit", amount, "clip", weapon.GetWeaponPrimaryClipCount(), "reserve", weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) )
	#endif
	return true
}

bool function Arenas_GrantUltimate( entity player )
{
	if ( !Arenas_AreAbilitiesEnabled() )
		return false
	const string finiteMod = "arenas_ultimate_finite"
	ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
	if ( !CharacterClass_HasUltimateAbility( character ) )
		return false
	string weaponClass = CharacterAbility_GetWeaponClassname( CharacterClass_GetUltimateAbility( character ) )
	bool supportsFiniteMod = GetWeaponMods_Global( weaponClass ).contains( finiteMod )
	entity weapon = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
	if ( !IsValid( weapon ) )
	{
		array<string> mods
		if ( supportsFiniteMod )
			mods.append( finiteMod )
		player.GiveOffhandWeapon( weaponClass, OFFHAND_ULTIMATE, mods )
		weapon = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
	}
	if ( !IsValid( weapon ) )
		return false

	int capacity = weapon.GetWeaponPrimaryClipCountMax()
	if ( supportsFiniteMod )
	{
		if ( !weapon.HasMod( finiteMod ) )
			weapon.AddMod( finiteMod )
		capacity = weapon.GetWeaponPrimaryClipCountMax()
	}
	weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, 0 )
	weapon.SetWeaponPrimaryClipCount( capacity )
	if ( !supportsFiniteMod )
	{
		bool startClamp = !(weapon in file.finiteAbilityAmmo)
		ArenasAbilityAmmo ammo
		ammo.remaining = capacity
		ammo.lastClip = weapon.GetWeaponPrimaryClipCount()
		file.finiteAbilityAmmo[weapon] <- ammo
		if ( startClamp )
			thread Arenas_ClampAbilityAmmo( weapon )
	}
	player.SetPlayerNetInt( "ultimateCooldown", 0 )
	return true
}

void function Arenas_ClampAbilityAmmo( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	OnThreadEnd( function() : ( weapon )
	{
		if ( weapon in file.finiteAbilityAmmo )
			delete file.finiteAbilityAmmo[weapon]
	} )
	bool canPause = GetWeaponMods_Global( weapon.GetWeaponClassName() ).contains( ARENAS_PAUSE_ABILITY_REGEN_MOD )
	bool pausedByArenas = false
	bool normallyRegenerates = weapon.GetWeaponSettingFloat( eWeaponVar.regen_ammo_refill_rate ) > 0.0
	bool isGrapple = weapon.GetWeaponClassName() == "mp_ability_grapple"
	float lastGrappleAttachTime = isGrapple ? weapon.e.lastGrappleTime : 0.0
	while ( true )
	{
		ArenasAbilityAmmo ammo = file.finiteAbilityAmmo[weapon]
		int clip = weapon.GetWeaponPrimaryClipCount()
		// Stock grapple holds its entire clip at zero while attached/coasting.
		// Keep regeneration paused until that native drain thread has ended.
		bool grappleDraining = isGrapple && weapon.HasMod( "grapple_regen_stop" )
		int spent = 0
		if ( isGrapple )
		{
			// The stock attach timestamp identifies a real use independently of
			// transient clip suppression or a drain completed within one frame.
			// Activation resets it to -1; a missed shot must not cost a charge.
			float attachTime = weapon.e.lastGrappleTime
			if ( attachTime > 0.0 && attachTime != lastGrappleAttachTime )
			{
				spent = Arenas_TacticalAmmoPerCharge( weapon )
				lastGrappleAttachTime = attachTime
			}
		}
		else
		{
			spent = ammo.lastClip - clip
			if ( spent > 0 )
			{
				// Animation-event abilities can drain their clip without a matching
				// generic attack callback. Allow a one-unit native rounding error.
				int charge = Arenas_TacticalAmmoPerCharge( weapon )
				if ( charge > 2 && abs( spent - charge ) <= 1 )
					spent = charge
			}
		}
		if ( spent > 0 )
			ammo.remaining = maxint( 0, ammo.remaining - spent )
		int targetClip = minint( ammo.remaining, normallyRegenerates ? clip : weapon.GetWeaponPrimaryClipCountMax() )
		if ( targetClip != clip )
			weapon.SetWeaponPrimaryClipCountNoRegenReset( targetClip )
		// Expose the same conserved paid reserve to the native HUD as weapons
		// with the finite-ammo mod. The client must never count hidden credit.
		int targetReserve = maxint( 0, ammo.remaining - targetClip )
		if ( weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) != targetReserve )
			weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, targetReserve )

		// The stock weapon and its HUD predict another charge whenever this rate
		// stays positive. Pause native recharge once all paid ammo is in the clip.
		bool needsCharge = !grappleDraining && ammo.remaining > targetClip && ammo.remaining >= weapon.GetWeaponSettingInt( eWeaponVar.ammo_min_to_fire )
		if ( canPause && !needsCharge && !weapon.HasMod( ARENAS_PAUSE_ABILITY_REGEN_MOD ) )
		{
			weapon.AddMod( ARENAS_PAUSE_ABILITY_REGEN_MOD )
			pausedByArenas = true
		}
		else if ( pausedByArenas && needsCharge )
		{
			if ( weapon.HasMod( ARENAS_PAUSE_ABILITY_REGEN_MOD ) )
				weapon.RemoveMod( ARENAS_PAUSE_ABILITY_REGEN_MOD )
			pausedByArenas = false
		}
		ammo.lastClip = weapon.GetWeaponPrimaryClipCount()
		file.finiteAbilityAmmo[weapon] = ammo
		WaitFrame()
	}
}

void function Arenas_RemoveTacticalCharge( entity player, ArenaPlayerData data )
{
	entity weapon = player.GetOffhandWeapon( OFFHAND_TACTICAL )
	if ( !IsValid( weapon ) )
		return
	int remainingPurchases = 0
	foreach ( selection in data.selectedItems )
		if ( selection.ref == "tactical_upgrade" )
			remainingPurchases++
	if ( remainingPurchases == 0 )
	{
		Arenas_ZeroAbilityAmmo( weapon )
		return
	}
	int amount = Arenas_TacticalAmmoPerCharge( weapon )
	if ( weapon in file.finiteAbilityAmmo )
	{
		ArenasAbilityAmmo ammo = file.finiteAbilityAmmo[weapon]
		ammo.remaining = maxint( 0, ammo.remaining - amount )
		weapon.SetWeaponPrimaryClipCount( minint( ammo.remaining, weapon.GetWeaponPrimaryClipCount() ) )
		weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, maxint( 0, ammo.remaining - weapon.GetWeaponPrimaryClipCount() ) )
		ammo.lastClip = weapon.GetWeaponPrimaryClipCount()
		file.finiteAbilityAmmo[weapon] = ammo
		return
	}
	int reserve = weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
	int fromReserve = minint( reserve, amount )
	weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, reserve - fromReserve )
	weapon.SetWeaponPrimaryClipCount( maxint( 0, weapon.GetWeaponPrimaryClipCount() - (amount - fromReserve) ) )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas Ammo] refund", weapon.GetWeaponClassName(), "clip", weapon.GetWeaponPrimaryClipCount(), "reserve", weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) )
	#endif
}

void function Arenas_RefillFiniteTactical( entity player, entity weapon, int roundNumber )
{
	player.EndSignal( "OnDestroy" )
	weapon.EndSignal( "OnDestroy" )
	float lastTime = Time()
	float delayUntil = Time()
	float credit = 0.0
	int previousClip = weapon.GetWeaponPrimaryClipCount()
	array<string> rateMods
	bool haveRate = false
	float rate = 0.0
	while ( IsValid( player ) && IsAlive( player ) && IsValid( weapon ) && file.roundNumber == roundNumber )
	{
		if ( player.GetOffhandWeapon( OFFHAND_TACTICAL ) != weapon )
			return
		array<string> nativeMods = weapon.GetMods()
		if ( nativeMods.contains( ARENAS_FINITE_TACTICAL_MOD ) )
			nativeMods.fastremovebyvalue( ARENAS_FINITE_TACTICAL_MOD )
		if ( !weapon.HasMod( ARENAS_FINITE_TACTICAL_MOD ) || weapon.GetWeaponSettingFloat( eWeaponVar.regen_ammo_refill_rate ) != 0.0 )
		{
			array<string> finiteMods = clone nativeMods
			finiteMods.append( ARENAS_FINITE_TACTICAL_MOD )
			weapon.SetMods( finiteMods )
		}
		// Native lookup evaluates every other current mod, including grapple's
		// temporary regen stop. The actual entity remains at native regen=0.
		bool rateChanged = !haveRate || nativeMods.len() != rateMods.len()
		if ( !rateChanged )
		{
			for ( int i = 0; i < nativeMods.len(); i++ )
				if ( nativeMods[i] != rateMods[i] )
					rateChanged = true
		}
		if ( rateChanged )
		{
			var nativeRate = GetWeaponInfoFileKeyField_WithMods_Global( weapon.GetWeaponClassName(), nativeMods, "regen_ammo_refill_rate" )
			rate = nativeRate == null ? 0.0 : expect float( nativeRate )
			rateMods = clone nativeMods
			haveRate = true
		}
		float delay = weapon.GetWeaponSettingFloat( eWeaponVar.regen_ammo_refill_start_delay )
		float now = Time()
		int clip = weapon.GetWeaponPrimaryClipCount()
		if ( clip < previousClip )
		{
			delayUntil = now + max( 0.0, delay )
			credit = 0.0
		}
		int reserve = weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
		int room = maxint( 0, weapon.GetWeaponPrimaryClipCountMax() - clip )
		if ( rate <= 0.0 || reserve <= 0 || room <= 0 )
			credit = 0.0
		else if ( now > delayUntil )
		{
			credit += max( 0.0, now - max( lastTime, delayUntil ) ) * rate
			int transfer = minint( minint( int( credit ), reserve ), room )
			if ( transfer > 0 )
			{
				// Conservation: reserve decreases by exactly the native clip gain.
				weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, reserve - transfer )
				weapon.SetWeaponPrimaryClipCount( clip + transfer )
				credit -= float( transfer )
			}
		}
		previousClip = weapon.GetWeaponPrimaryClipCount()
		lastTime = now
		WaitFrame()
	}
}

bool function Arenas_HasFiniteTacticalSupport( string ref )
{
	array<string> supported = [
		"mp_weapon_grenade_bangalore", "mp_ability_area_sonar_scan", "mp_weapon_dirty_bomb", "mp_weapon_bubble_bunker",
		"mp_weapon_deployable_medic", "mp_ability_holopilot", "mp_ability_heal", "mp_ability_grapple",
		"mp_ability_phase_walk", "mp_weapon_tesla_trap", "mp_ability_crypto_drone", "mp_ability_silence",
		"mp_ability_revenant_shadow_pounce_free", "mp_ability_translocation", "mp_weapon_cover_wall", "mp_ability_item_spawner",
		"mp_ability_space_elevator_tac", "mp_ability_phase_door",
		"mp_weapon_arc_bolt", "mp_ability_debuff_zone", "mp_ability_spike_strip", "mp_ability_conduit_arc_flash",
		"mp_weapon_riot_drill", "mp_ability_shield_throw", "mp_ability_sonic_blast", "mp_ability_companion_launch_entry",
		"mp_weapon_cluster_bomb_launcher", "mp_ability_valk_cluster_missile"
	]
	return supported.contains( ref )
}

bool function Arenas_HasFiniteUltimateSupport( string ref )
{
	array<string> supported = [
		"mp_weapon_grenade_creeping_bombardment", "mp_ability_hunt_mode", "mp_weapon_grenade_gas", "mp_weapon_grenade_defensive_bombardment",
		"mp_ability_care_package", "mp_ability_mirage_ultimate", "mp_weapon_jump_pad", "mp_weapon_zipline",
		"mp_weapon_phase_tunnel", "mp_weapon_trophy_defense_system", "mp_ability_crypto_drone_emp", "mp_ability_revenant_death_totem",
		"mp_ability_shadow_form", "mp_ability_black_market", "mp_weapon_mounted_turret_placeable", "mp_weapon_mobile_hmg",
		"mp_ability_horizon_black_hole", "mp_ability_panic_button", "mp_ability_transport_portal",
		"mp_weapon_phase_breach", "mp_ability_portable_auto_loader", "mp_weapon_ferro_wall", "mp_ability_conduit_shield_mines",
		"mp_ability_wrecking_ball", "mp_ability_armored_leap", "mp_ability_echo_locator", "mp_ability_sniper_ult",
		"mp_weapon_mortar_ring", "mp_ability_valk_skyward"
	]
	return supported.contains( ref )
}

int function Arenas_GetRoundCommentaryBucket( int round )
{
	int roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND1

	switch( round )
	{
		case 1:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND2
			break
		case 2:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND3
			break
		case 3:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND4
			break
		case 4:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND5
			break
		case 5:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND6
			break
		case 6:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND7
			break
		case 7:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND8
			break
		case 8:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND9
			break
		case 9:
			roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND_FINAL
			break
	}

	if( SURVIVAL_IsFinalDeathFieldStage() )
		roundeNum = eSurvivalCommentaryBucket.BEGIN_ROUND_FINAL

	return roundeNum
}
