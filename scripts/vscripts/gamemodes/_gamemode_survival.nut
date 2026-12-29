global function GamemodeSurvival_Init
global function Survival_SetFriendlyOwnerHighlight
global function SURVIVAL_AddSpawnPointGroup
global function SURVIVAL_IsCharacterClassLocked
global function SURVIVAL_IsValidCircleLocation
global function _GetSquadRank
global function JetwashFX
global function Survival_PlayerRespawnedTeammate
global function UpdateDeathBoxHighlight
global function HandleSquadElimination
global function PlayerFullyDoomed
// these probably doesn't belong here
//----------------------------------
global function Survival_GetMapFloorZ
global function SURVIVAL_GetClosestValidCircleEndLocation
global function SURVIVAL_CalculateAirdropPositions
global function SURVIVAL_AddLootBin
global function SURVIVAL_AddLootGroupRemapping
global function SURVIVAL_DebugLoot
global function Survival_AddCallback_OnAirdropLaunched
global function Survival_OnAirdropLaunched
global function Survival_CleanupPlayerPermanents
global function Survival_SetCallback_Leviathan_ConsiderLookAtEnt
global function Survival_Leviathan_ConsiderLookAtEnt
global function CreateSurvivalDeathBoxForPlayer
global function Survival_SetPlayerKilledIntercept
global function Survival_SetMatchLoopOverride
global function Survival_GetSavedPlayerLoadout
global function Survival_RestorePlayerLoadout

struct
{
	void functionref( entity, float, float ) leviathanConsiderLookAtEntCallback = null
	array< void functionref( entity, vector ) > onAirdropLaunchedCallbacks
	bool functionref( entity, entity, var ) playerKilledInterceptCallback = null
	void functionref() matchLoopOverrideCallback = null
	int initialSquadCount = 0
	bool announcedHalfSquads = false
	bool announcedSixSquads = false
	bool announcedThreeSquads = false
	bool announcedTwoSquads = false
	bool announcedOneVsOne = false
	table<entity, array<DeathRecapDamageData> > playerDeathRecapBlocks
} file

void function GamemodeSurvival_Init()
{
	SurvivalFreefall_Init()
	Sh_ArenaDeathField_Init()
	SurvivalShip_Init()

	RegisterSignal( "CleanupPlayerPermanents" )

	FlagInit( "SpawnInDropship", false )
	FlagInit( "PlaneDrop_Respawn_SetUseCallback", false )

	AddCallback_OnPlayerKilled( OnPlayerKilled )
	AddCallback_OnClientConnected( OnClientConnected )
	AddCallback_OnClientDisconnected( OnClientDisconnected )

	AddCallback_GameStateEnter(
		eGameState.Playing,
		void function()
		{
			thread Sequence_Playing()
		}
	)

	thread SURVIVAL_RunArenaDeathField()
}

void function Survival_SetCallback_Leviathan_ConsiderLookAtEnt( void functionref( entity, float, float ) callback )
{
	file.leviathanConsiderLookAtEntCallback = callback
}

void function Survival_Leviathan_ConsiderLookAtEnt(entity ent)
{
    wait 1 //Wait until the ent has decided their direction
    if(file.leviathanConsiderLookAtEntCallback != null)
        file.leviathanConsiderLookAtEntCallback( ent, 10, 0.3 )
}

void function RespawnPlayerInDropship( entity player )
{
	const float POS_OFFSET = -500.0 // Offset from dropship's origin

	entity dropship = Sur_GetPlaneEnt()

	vector dropshipPlayerOrigin = dropship.GetOrigin()
	dropshipPlayerOrigin.z += POS_OFFSET

	DecideRespawnPlayer( player, false )

	player.SetParent( dropship )

	player.SetOrigin( dropshipPlayerOrigin )
	player.SetAngles( dropship.GetAngles() )

	player.UnfreezeControlsOnServer()

	player.ForceCrouch()
	player.Hide()
	player.NotSolid()

	player.SetPlayerNetBool( "isJumpingWithSquad", true )
	player.SetPlayerNetBool( "playerInPlane", true )

	PlayerMatchState_Set( player, ePlayerMatchState.SKYDIVE_PRELAUNCH )

	if ( Flag( "PlaneDrop_Respawn_SetUseCallback" ) )
		AddCallback_OnUseButtonPressed( player, Survival_DropPlayerFromPlane_UseCallback )

	array<entity> playerTeam = GetPlayerArrayOfTeam( player.GetTeam() )
	bool isAlone = playerTeam.len() <= 1

	if ( isAlone )
		player.SetPlayerNetBool( "isJumpmaster", true )

	AddCinematicFlag( player, CE_FLAG_HIDE_MAIN_HUD_INSTANT )
}

void function Sequence_Playing()
{
	SetServerVar( "minimapState", ( IsFiringRangeGameMode() || GetCurrentPlaylistVarBool( "survival_hardcore_enabled", false ) ) ? eMinimapState.Hidden : eMinimapState.Default )

	if ( file.matchLoopOverrideCallback != null )
	{
		file.matchLoopOverrideCallback()
		return
	}

	if ( IsFiringRangeGameMode() )
	{
		SetGameState( eGameState.WaitingForPlayers )

		foreach ( player in GetPlayerArray() )
		{
			SetRandomStagingPositionForPlayer( player )
			DecideRespawnPlayer( player )
		}

		return
	}

	if ( SkyhookMigration_IsRestoringMatch() )
	{
		foreach ( player in GetPlayerArray() )
		{
			if ( !IsValid( player ) )
				continue
			if ( !IsAlive( player ) )
				DecideRespawnPlayer( player, false )
			PlayerMatchState_Set( player, ePlayerMatchState.NORMAL )
			SkyhookMigration_RestorePlayerIfPending( player )
		}

		FlagSet( "DeathCircleActive" )
		UpdatePlayerCounts()
		return
	}

	if ( !GetCurrentPlaylistVarBool( "jump_from_plane_enabled", true ) )
	{
		vector pos = GetEnt( "info_player_start" ).GetOrigin()
		pos.z += 5

		int i = 0
		foreach ( player in GetPlayerArray() )
		{
			player.SetOrigin( FindOpenSpotAround( player, pos, i, GetPlayerArray().len() ) )

			DecideRespawnPlayer( player )

			i++
		}

		// Show the squad and player counter
		UpdatePlayerCounts()
	}
	else
	{
		float DROP_TOTAL_TIME = GetCurrentPlaylistVarFloat( "survival_plane_jump_duration", 45.0 )
		float DROP_WAIT_TIME = GetCurrentPlaylistVarFloat( "survival_plane_jump_delay", 5.0 )
		float DROP_TIMEOUT_TIME = GetCurrentPlaylistVarFloat( "survival_plane_jump_timeout", 5.0 )

		array<vector> foundFlightPath = Survival_GeneratePlaneFlightPath()

		vector shipStart = foundFlightPath[0]
		vector shipEnd = foundFlightPath[1]
		vector shipAngles = foundFlightPath[2]
		vector shipPathCenter = foundFlightPath[3]

		SkyhookBots_SetDropshipPath( shipStart, shipEnd )

		entity centerEnt = CreatePropScript_NoDispatchSpawn( $"mdl/dev/empty_model.rmdl", shipPathCenter, shipAngles )
		centerEnt.Minimap_AlwaysShow( 0, null )
		SetTargetName( centerEnt, "pathCenterEnt" )
		DispatchSpawn( centerEnt )

		entity dropship = Survival_CreatePlane( shipStart, shipAngles )

		Sur_SetPlaneEnt( dropship )

		entity minimapPlaneEnt = CreatePropScript_NoDispatchSpawn( $"mdl/dev/empty_model.rmdl", dropship.GetOrigin(), dropship.GetAngles() )
		minimapPlaneEnt.NotSolid()
		minimapPlaneEnt.SetParent( dropship )
		minimapPlaneEnt.Minimap_AlwaysShow( 0, null )
		SetTargetName( minimapPlaneEnt, "planeEnt" )
		DispatchSpawn( minimapPlaneEnt )

		foreach ( team in GetTeamsForPlayers( GetPlayerArray() ) )
		{
			array<entity> teamMembers = GetPlayerArrayOfTeam( team )

			bool foundJumpmaster = false
			entity ornull jumpMaster = null

			for ( int idx = teamMembers.len() - 1; idx >= 0; idx-- )
			{
				entity teamMember = teamMembers[idx]

				if ( Survival_IsPlayerEligibleForJumpmaster( teamMember ) )
				{
					foundJumpmaster = true
					jumpMaster = teamMember

					break
				}
			}

			if ( !foundJumpmaster ) // No eligible jumpmasters? Shouldn't happen, but just in case
				jumpMaster = teamMembers.getrandom()

			if ( jumpMaster != null )
			{
				expect entity( jumpMaster )

				jumpMaster.SetPlayerNetBool( "isJumpmaster", true )
			}
		}

		FlagSet( "SpawnInDropship" )

		foreach ( player in GetPlayerArray() )
			RespawnPlayerInDropship( player )

		// Show the squad and player counter
		UpdatePlayerCounts()

		// Update the networked duration
		float timeDoorOpenWait = CharSelect_GetOutroTransitionDuration() + DROP_WAIT_TIME
		float timeDoorCloseWait = DROP_TOTAL_TIME

		float referenceTime = Time()
		SetGlobalNetTime( "PlaneDoorsOpenTime", referenceTime + timeDoorOpenWait )
		SetGlobalNetTime( "PlaneDoorsCloseTime", referenceTime + timeDoorOpenWait + timeDoorCloseWait )

		dropship.NonPhysicsMoveTo( shipEnd, DROP_TOTAL_TIME + DROP_WAIT_TIME + DROP_TIMEOUT_TIME, 0.0, 0.0 )

		wait CharSelect_GetOutroTransitionDuration()

		wait DROP_WAIT_TIME

		FlagSet( "PlaneDrop_Respawn_SetUseCallback" )

		foreach ( player in GetPlayerArray_AliveConnected() )
			AddCallback_OnUseButtonPressed( player, Survival_DropPlayerFromPlane_UseCallback )

		wait DROP_TOTAL_TIME

		FlagClear( "PlaneDrop_Respawn_SetUseCallback" )

		FlagClear( "SpawnInDropship" )

		// First eject any jumpmasters still aboard so their squad drops together,
		// then force-eject any remaining stragglers (even if isJumpingWithSquad was still true).
		foreach ( player in GetPlayerArray() )
		{
			if ( IsValid( player ) && player.GetPlayerNetBool( "playerInPlane" ) && player.GetPlayerNetBool( "isJumpmaster" ) )
				Survival_DropPlayerFromPlane( player, true, true )
		}
		foreach ( player in GetPlayerArray() )
		{
			if ( IsValid( player ) && player.GetPlayerNetBool( "playerInPlane" ) )
				Survival_DropPlayerFromPlane( player, true, true )
		}

		wait DROP_TIMEOUT_TIME

		// Safety detach: guarantee no player is still parented to the dropship before Destroy()
		foreach ( player in GetPlayerArray() )
		{
			if ( !IsValid( player ) )
				continue
			entity p = player.GetParent()
			if ( p == dropship || p == minimapPlaneEnt || p == centerEnt )
			{
				if ( player.GetPlayerNetBool( "playerInPlane" ) )
					Survival_DropPlayerFromPlane( player, true, true )
				if ( IsValid( player ) && IsValid( player.GetParent() ) )
					player.ClearParent()
				if ( IsValid( player ) )
				{
					player.SetPlayerNetBool( "playerInPlane", false )
					player.Show()
					player.Solid()
				}
			}
		}

		if ( IsValid( centerEnt ) )
			centerEnt.Destroy()
		if ( IsValid( minimapPlaneEnt ) )
			minimapPlaneEnt.Destroy()
		if ( IsValid( dropship ) )
			dropship.Destroy()
	}

	wait 5.0

	file.initialSquadCount = GetNumTeamsRemaining()

	if ( GetCurrentPlaylistVarBool( "survival_deathfield_enabled", true ) )
		FlagSet( "DeathCircleActive" )

	if ( !GetCurrentPlaylistVarBool( "match_ending_enabled", true ) || GetConVarInt( "mp_enablematchending" ) < 1 )
		WaitForever() // match never ending

	float rlMatchStartTime = Time()
	while ( GetGameState() == eGameState.Playing )
	{
		bool rlTimeCapReached = SkyhookBot_IsRLTraining() && (Time() - rlMatchStartTime) > 540.0
		if ( GetNumTeamsRemaining() <= 1 || rlTimeCapReached )
		{
			array<int> remainingTeams = GetTeamsForPlayers( GetPlayerArray_AliveConnected() )
			int winnerTeam = remainingTeams.len() > 0 ? remainingTeams[0] : TEAM_UNASSIGNED
			level.nv.winningTeam = winnerTeam
			SetServerVar( "winningTeam", winnerTeam )

			if ( winnerTeam != TEAM_UNASSIGNED )
				AddSurvivalCommentaryEvent( eSurvivalEventType.WINNER_WINNER )

			SetGameState( eGameState.WinnerDetermined )
		}
		WaitFrame()
	}

	thread Sequence_WinnerDetermined()
}

void function Sequence_WinnerDetermined()
{
	FlagSet( "DeathFieldPaused" )
	SkyhookBot_RLNotifyMatchEnd( GetWinningTeam() )

	// Headless Survival RL Self-Play: cleanly detach all players/vehicles & fast-cycle into the next match!
	if ( SkyhookBot_IsRLTraining() )
	{
		foreach ( entity p in GetPlayerArray() )
		{
			if ( !IsValid( p ) )
				continue
			if ( Bleedout_IsPlayerGivingFirstAid( p ) || Bleedout_IsPlayerGettingFirstAid( p ) )
				Bleedout_ReviveForceStop( p )
			if ( p.IsZiplining() )
				p.Zipline_Stop()
			if ( IsValid( p.GetParent() ) )
				p.ClearParent()
		}
		wait 1.2
		array<string> rlMaps = [ "mp_rr_canyonlands_mu1", "mp_rr_desertlands_64k_x_64k", "mp_rr_olympus" ]
		string curMap = GetMapName()
		int curIdx = rlMaps.find( curMap )
		string nextMap = (curIdx >= 0) ? rlMaps[ (curIdx + 1) % rlMaps.len() ] : curMap
		GameRules_ChangeMap( nextMap, GetCurrentPlaylistName() )
		return
	}

	foreach ( player in GetPlayerArray() )
	{
		MakeInvincible( player )
		Remote_CallFunction_NonReplay( player, "ServerCallback_PlayMatchEndMusic" )
		Remote_CallFunction_NonReplay( player, "ServerCallback_MatchEndAnnouncement", player.GetTeam() == GetWinningTeam(), GetWinningTeam() )
	}

	wait 15.0

	thread Sequence_Epilogue()
}

void function Sequence_Epilogue()
{
	SetGameState( eGameState.Epilogue )

	UpdateMatchSummaryPersistentVars( GetWinningTeam() )

	foreach ( player in GetPlayerArray() )
	{
		player.FreezeControlsOnServer()

		// Clear all residue data
		Remote_CallFunction_NonReplay( player, "ServerCallback_AddWinningSquadData", -1, -1, 0, 0, 0, 0, 0 )

		foreach ( int i, entity champion in GetPlayerArrayOfTeam( GetWinningTeam() ) )
		{
			GameSummarySquadData gameSummaryData = GameSummary_GetPlayerData( champion )

			Remote_CallFunction_NonReplay(
				player,
				"ServerCallback_AddWinningSquadData",
				i, // Champion index
				champion.GetEncodedEHandle(), // Champion EEH
				gameSummaryData.kills,
				gameSummaryData.damageDealt,
				gameSummaryData.survivalTime,
				gameSummaryData.revivesGiven,
				gameSummaryData.respawnsGiven
			)
		}

		Remote_CallFunction_NonReplay( player, "ServerCallback_ShowWinningSquadSequence" )
	}

	WaitForever()
}

void function UpdateMatchSummaryPersistentVars( int team )
{
	array<entity> squadMembers = GetPlayerArrayOfTeam( team )
	int maxTrackedSquadMembers = PersistenceGetArrayCount( "lastGameSquadStats" )

	foreach ( teamMember in squadMembers )
	{
		teamMember.SetPersistentVar( "lastGameRank", Survival_GetCurrentRank( teamMember ) )
		teamMember.SetPersistentVar( "lastGameSquads", maxint( file.initialSquadCount, maxint( Survival_GetCurrentRank( teamMember ), 1 ) ) )

		for ( int i = 0; i < maxTrackedSquadMembers; i++ )
		{
			if ( i >= squadMembers.len() )
			{
				teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].eHandle", 0 )
				teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].kills", 0 )
				teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].damageDealt", 0 )
				teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].survivalTime", 0 )
				teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].revivesGiven", 0 )
				teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].respawnsGiven", 0 )
				continue
			}

			entity statMember = squadMembers[i]
			GameSummarySquadData statSummaryData = GameSummary_GetPlayerData( statMember )

			teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].eHandle", statMember.GetEncodedEHandle() )
			teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].kills", statSummaryData.kills )
			teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].damageDealt", statSummaryData.damageDealt )
			teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].survivalTime", statSummaryData.survivalTime )
			teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].revivesGiven", statSummaryData.revivesGiven )
			teamMember.SetPersistentVar( "lastGameSquadStats[" + i + "].respawnsGiven", statSummaryData.respawnsGiven )
		}
	}
}

void function HandleSquadElimination( int team )
{
	RespawnBeacons_OnSquadEliminated( team )
	array<entity> squadPlayers = GetPlayerArrayOfTeam_Connected( team )
	StatsHook_SquadEliminated( squadPlayers )

	foreach ( entity squadPlayer in squadPlayers )
	{
		if ( IsValid( squadPlayer ) )
		{
			squadPlayer.Signal( "SquadEliminated" )
			Survival_CleanupPlayerPermanents( squadPlayer )
		}
	}

	UpdateMatchSummaryPersistentVars( team )

	foreach ( player in GetPlayerArray() )
		Remote_CallFunction_NonReplay( player, "ServerCallback_SquadEliminated", team )

	UpdateSquadsRemainingCommentary()
}

void function UpdateSquadsRemainingCommentary()
{
	if ( GetGameState() != eGameState.Playing )
		return

	int teamsLeft = GetNumTeamsRemaining()
	int playersLeft = GetPlayerArray_AliveConnected().len()

	if ( teamsLeft == 2 && playersLeft == 2 && !file.announcedOneVsOne )
	{
		file.announcedOneVsOne = true
		file.announcedTwoSquads = true
		AddSurvivalCommentaryEvent( eSurvivalEventType.ONE_VS_ONE )
	}
	else if ( teamsLeft == 2 && !file.announcedTwoSquads )
	{
		file.announcedTwoSquads = true
		AddSurvivalCommentaryEvent( eSurvivalEventType.ONE_VS_ONE )
	}
	else if ( teamsLeft == 3 && !file.announcedThreeSquads )
	{
		file.announcedThreeSquads = true
		AddSurvivalCommentaryEvent( eSurvivalEventType.SQUADS_ALIVE_3 )
	}
	else if ( teamsLeft == 6 && !file.announcedSixSquads )
	{
		file.announcedSixSquads = true
		AddSurvivalCommentaryEvent( eSurvivalEventType.SQUADS_ALIVE_6 )
	}
	else if ( file.initialSquadCount >= 6 && teamsLeft <= ( file.initialSquadCount / 2 ) && !file.announcedHalfSquads )
	{
		file.announcedHalfSquads = true
		AddSurvivalCommentaryEvent( eSurvivalEventType.HALF_SQUADS_ALIVE )
	}
	else
	{
		AddSurvivalCommentaryEvent( eSurvivalEventType.SQUAD_ELIMINATED )
	}
}

// Fully doomed, no chance to respawn, game over
void function PlayerFullyDoomed( entity player )
{
	player.p.respawnChanceExpiryTime = Time()
	player.p.squadRank = Survival_GetCurrentRank( player )

	StatsHook_RecordPlacementStats( player )
}

const float DEATH_RECAP_WINDOW_SECONDS = 35.0
const float DEATH_RECAP_MERGE_WINDOW   = 6.0
const int   DEATH_RECAP_MAX_BLOCKS     = 10

void function DeathRecap_RecordEventForPlayer( entity owner, int attackerEHandle, int victimEHandle, int damageSourceID, int damageType, int dmgInt, bool isHeadshot, float healthFrac, float shieldFrac )
{
	if ( !IsValid( owner ) || !owner.IsPlayer() || owner.IsBot() )
		return

	if ( dmgInt <= 0 )
		return

	float now = Time()
	if ( !(owner in file.playerDeathRecapBlocks) )
		file.playerDeathRecapBlocks[ owner ] <- []

	array<DeathRecapDamageData> blocks = file.playerDeathRecapBlocks[ owner ]

	// Prune stale exchanges outside the combat recap window
	for ( int i = blocks.len() - 1; i >= 0; i-- )
	{
		if ( now - blocks[ i ].blockTime > DEATH_RECAP_WINDOW_SECONDS )
			blocks.remove( i )
	}

	// Merge consecutive hits from the same (attacker, victim, weapon) within merge window
	if ( blocks.len() > 0 )
	{
		DeathRecapDamageData top = blocks[ 0 ]
		if ( top.attackerEHandle == attackerEHandle &&
			top.victimEHandle == victimEHandle &&
			top.damageSourceID == damageSourceID &&
			(now - top.blockTime) <= DEATH_RECAP_MERGE_WINDOW )
		{
			top.totalDamage += dmgInt
			int hitIdx = top.hitCount
			top.hitCount += 1
			if ( isHeadshot && hitIdx < 30 )
				top.headShotBits = top.headShotBits | (1 << hitIdx)
			top.damageType = top.damageType | (damageType & ~DF_KNOCKDOWN)
			top.healthFrac = healthFrac
			top.shieldFrac = shieldFrac
			top.blockTime = now
			return
		}
	}

	DeathRecapDamageData block
	block.attackerEHandle = attackerEHandle
	block.victimEHandle = victimEHandle
	block.damageSourceID = damageSourceID
	block.damageType = damageType & ~DF_KNOCKDOWN
	block.totalDamage = dmgInt
	block.hitCount = 1
	block.headShotBits = isHeadshot ? 1 : 0
	block.healthFrac = healthFrac
	block.shieldFrac = shieldFrac
	block.blockTime = now

	blocks.insert( 0, block )
	if ( blocks.len() > DEATH_RECAP_MAX_BLOCKS )
		blocks.resize( DEATH_RECAP_MAX_BLOCKS )
}

void function DeathRecap_SendToPlayer( entity victim, entity killer, int fallbackSourceId, int fallbackDamageType, int fallbackDamage, bool gotKnockedDown )
{
	if ( !IsValid( victim ) || !victim.IsPlayer() || victim.IsBot() )
		return

	array<DeathRecapDamageData> blocks
	if ( victim in file.playerDeathRecapBlocks )
		blocks = file.playerDeathRecapBlocks[ victim ]

	int victimEHandle = victim.GetEncodedEHandle()
	int killerEHandle = (IsValid( killer ) && killer.IsPlayer()) ? killer.GetEncodedEHandle() : -1

	// Ensure block [0] (MainDamageBlock) is always incoming damage that knocked/killed the victim
	if ( blocks.len() == 0 || blocks[ 0 ].victimEHandle != victimEHandle )
	{
		int incomingIdx = -1
		for ( int i = 0; i < blocks.len(); i++ )
		{
			if ( blocks[ i ].victimEHandle == victimEHandle )
			{
				incomingIdx = i
				break
			}
		}

		if ( incomingIdx > 0 )
		{
			DeathRecapDamageData lethalBlock = blocks[ incomingIdx ]
			blocks.remove( incomingIdx )
			blocks.insert( 0, lethalBlock )
		}
		else if ( incomingIdx == -1 )
		{
			DeathRecapDamageData fallbackBlock
			fallbackBlock.attackerEHandle = killerEHandle
			fallbackBlock.victimEHandle = victimEHandle
			fallbackBlock.damageSourceID = fallbackSourceId
			fallbackBlock.damageType = fallbackDamageType & ~DF_KNOCKDOWN
			fallbackBlock.totalDamage = maxint( 1, fallbackDamage )
			fallbackBlock.hitCount = 1
			fallbackBlock.headShotBits = 0
			fallbackBlock.healthFrac = 0.0
			fallbackBlock.shieldFrac = 0.0
			fallbackBlock.blockTime = Time()
			blocks.insert( 0, fallbackBlock )
		}
	}

	int sendCount = minint( blocks.len(), DEATH_RECAP_MAX_BLOCKS )
	for ( int i = 0; i < sendCount; i++ )
	{
		DeathRecapDamageData b = blocks[ i ]
		int dmgType = b.damageType
		if ( i == 0 )
		{
			if ( gotKnockedDown )
				dmgType = dmgType | DF_KNOCKDOWN
			else
				dmgType = dmgType & ~DF_KNOCKDOWN
		}

		Remote_CallFunction_NonReplay(
			victim,
			"ServerCallback_SendDeathRecapData",
			maxint( -1, b.attackerEHandle ),
			maxint( -1, b.victimEHandle ),
			maxint( -1, b.damageSourceID ),
			dmgType,
			maxint( 1, b.totalDamage ),
			maxint( 1, b.hitCount ),
			maxint( 0, b.headShotBits ),
			clamp( b.healthFrac, 0.0, 1.0 ),
			clamp( b.shieldFrac, 0.0, 1.0 ),
			clamp( b.blockTime, 0.0, 86400.0 )
		)
	}

	Remote_CallFunction_NonReplay( victim, "ServerCallback_DeathRecapDataUpdated", gotKnockedDown, maxint( -1, killerEHandle ) )
}

void function OnPlayerDamaged( entity victim, var damageInfo )
{
	if ( !IsValid( victim ) || !victim.IsPlayer() )
		return

	int sourceId = DamageInfo_GetDamageSourceIdentifier( damageInfo )
	float damage = DamageInfo_GetDamage( damageInfo )
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	int damageType = DamageInfo_GetCustomDamageType( damageInfo )
	bool isHeadshot = ((damageType & DF_HEADSHOT) != 0) || (DamageInfo_GetHitGroup( damageInfo ) == HITGROUP_HEAD)

	// Record Death Recap blocks for both victim (damage taken) and attacker (damage dealt)
	int dmgInt = int( damage + 0.5 )
	if ( dmgInt > 0 && sourceId != eDamageSourceId.bleedout )
	{
		entity recapAttacker = IsValid( attacker ) && !attacker.IsPlayer() ? GetPlayerFromEntity( attacker ) : attacker
		int attackerEHandle = IsValid( recapAttacker ) && recapAttacker.IsPlayer() ? recapAttacker.GetEncodedEHandle() : -1
		int victimEHandle = victim.GetEncodedEHandle()
		float hpFrac = clamp( float( maxint( 0, victim.GetHealth() ) ) / max( 1.0, float( victim.GetMaxHealth() ) ), 0.0, 1.0 )
		float shFrac = victim.GetShieldHealthMax() > 0 ? clamp( float( maxint( 0, victim.GetShieldHealth() ) ) / float( victim.GetShieldHealthMax() ), 0.0, 1.0 ) : 0.0

		DeathRecap_RecordEventForPlayer( victim, attackerEHandle, victimEHandle, sourceId, damageType, dmgInt, isHeadshot, hpFrac, shFrac )
		if ( IsValid( recapAttacker ) && recapAttacker.IsPlayer() && recapAttacker != victim )
			DeathRecap_RecordEventForPlayer( recapAttacker, attackerEHandle, victimEHandle, sourceId, damageType, dmgInt, isHeadshot, hpFrac, shFrac )
	}

	if ( Bleedout_IsBleedingOut( victim ) )
		return

	if ( sourceId == eDamageSourceId.bleedout || sourceId == eDamageSourceId.human_execution )
		return

	int currentHealth = victim.GetHealth()
	if ( !( damageType & DF_BYPASS_SHIELD ) )
		currentHealth += victim.GetShieldHealth() + GetPlayerExtraShields( victim )

	vector damagePosition = DamageInfo_GetDamagePosition( damageInfo )

	StoreDamageHistoryAndUpdate( victim, Time() + 30, damage, damagePosition, damageType, sourceId, attacker )
	UpgradeCore_PlayerDealtDamage( attacker, victim, min( damage, float( currentHealth ) ) )

	if ( currentHealth - damage <= 0 && PlayerRevivingEnabled() && !IsInstantDeath( damageInfo ) )
	{
		// Supposed to be bleeding
		Bleedout_StartPlayerBleedout( victim, attacker, damageInfo )
		DeathRecap_SendToPlayer( victim, attacker, sourceId, damageType, maxint( 1, dmgInt ), true )
		if ( IsValid( attacker ) && attacker.IsPlayer() && attacker.IsBot() && attacker != victim )
			SkyhookBot_RLNotifyDamageDealt( attacker.GetEntIndex(), 0.0, false, true, false )

		// Add the cool splashy blood and big red crosshair hitmarker
		DamageInfo_AddCustomDamageType( damageInfo, DF_KILLSHOT )

		// Notify the player of the damage (even though it's *technically* canceled and we're hijacking the damage in order to not make an alive 100hp player instantly dead with a well placed kraber shot)
		if ( IsValid( attacker ) && attacker.IsPlayer() && !IsWorldSpawn( attacker ) )
		{
			attacker.NotifyDidDamage( victim, DamageInfo_GetHitBox( damageInfo ), damagePosition, damageType, damage, DamageInfo_GetDamageFlags( damageInfo ), DamageInfo_GetHitGroup( damageInfo ), DamageInfo_GetWeapon( damageInfo ), DamageInfo_GetDistFromAttackOrigin( damageInfo ) )
		}
		// Cancel the damage
		// Setting damage to 0 cancels all knockback, setting it to 1 doesn't
		// There might be a better way to do this, but this works well enough
		DamageInfo_SetDamage( damageInfo, 1 )

		// Delete any shield health remaining
		victim.SetShieldHealth( 0 )

		if ( GetGameState() >= eGameState.Playing && IsValid( attacker ) && attacker.IsPlayer() && attacker != victim )
		{
			AddPlayerScore( attacker, "Sur_DownedPilot", victim )
		}

		foreach ( cbPlayer in GetPlayerArray() )
			Remote_CallFunction_Replay( cbPlayer, "ServerCallback_OnEnemyDowned", attacker, victim, damageType, sourceId )
	}
}

array<ConsumableInventoryItem> function GetAllDroppableItems( entity player )
{
	array<ConsumableInventoryItem> final = []

	// Consumable inventory
	final.extend( SURVIVAL_GetPlayerInventory( player ) )

	// Weapon related items
	foreach ( weapon in SURVIVAL_GetPrimaryWeapons( player ) )
	{
		LootData data = SURVIVAL_GetLootDataFromWeapon( weapon )
		if ( data.ref == "" )
			continue

		// Add the weapon
		ConsumableInventoryItem item

		item.type = data.index
		item.count = weapon.GetWeaponPrimaryClipCount()

		// A pair of pistols is left behind as two single ones.
		if ( IsAkimboRef( data.ref ) && !IsArenaMode() )
		{
			item.type = SURVIVAL_Loot_GetLootDataByRef( GetWeaponFamily( data.ref ) ).index

			ConsumableInventoryItem secondItem
			secondItem.type = item.type
			secondItem.count = maxint( 0, Akimbo_GetMateClip( weapon ) )
			final.append( secondItem )
		}

		final.append( item )

		foreach ( esRef, mod in GetAllWeaponAttachments( weapon ) )
		{
			if ( !SURVIVAL_Loot_IsRefValid( mod ) )
				continue

			if ( data.baseMods.contains( mod ) )
				continue

			LootData attachmentData = SURVIVAL_Loot_GetLootDataByRef( mod )

			// Add the attachment
			ConsumableInventoryItem attachmentItem

			attachmentItem.type = attachmentData.index
			attachmentItem.count = 1

			final.append( attachmentItem )
		}
	}

	// Non-weapon equipment slots
	foreach ( string ref, EquipmentSlot es in EquipmentSlot_GetAllEquipmentSlots() )
	{
		if ( EquipmentSlot_IsMainWeaponSlot( ref ) || EquipmentSlot_IsAttachmentSlot( ref ) )
			continue

		LootData data = EquipmentSlot_GetEquippedLootDataForSlot( player, ref )
		if ( data.ref == "" )
			continue

		// Add the equipped loot
		ConsumableInventoryItem equippedItem

		equippedItem.type = data.index
		equippedItem.count = 1

		final.append( equippedItem )
	}

	return final
}

void function CreateSurvivalDeathBoxForPlayer( entity victim, entity attacker, var damageInfo )
{
	entity deathBox = SURVIVAL_CreateDeathBox( victim, true )

	foreach ( invItem in GetAllDroppableItems( victim ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByIndex( invItem.type )

		entity loot = SpawnGenericLoot( data.ref, deathBox.GetOrigin(), deathBox.GetAngles(), invItem.count )
		AddToDeathBox( loot, deathBox )
	}

	UpdateDeathBoxHighlight( deathBox )

	foreach ( func in svGlobal.onDeathBoxSpawnedCallbacks )
		func( deathBox, attacker, damageInfo != null ? DamageInfo_GetDamageSourceIdentifier( damageInfo ) : 0 )
}

void function OnPlayerKilled( entity victim, entity attacker, var damageInfo )
{
	if ( !IsValid( victim ) || !victim.IsPlayer() )
		return

	if ( victim.GetObserverTarget() != null )
		victim.SetObserverTarget( null )

	victim.StartObserverMode( OBS_MODE_DEATHCAM )

	if ( IsFiringRangeGameMode() )
	{
		thread function() : ( victim )
		{
			wait 5.0
			if ( !IsValid( victim ) )
				return

			SetRandomStagingPositionForPlayer( victim )
			DecideRespawnPlayer( victim )
		}()

		return
	}

	// Refill shields on completing a Finisher (authentic Apex mechanic)
	int sourceId = damageInfo != null ? DamageInfo_GetDamageSourceIdentifier( damageInfo ) : 0
	if ( sourceId == eDamageSourceId.human_execution && IsValid( attacker ) && attacker.IsPlayer() && IsAlive( attacker ) )
	{
		int maxShield = attacker.GetShieldHealthMax()
		if ( maxShield > 0 )
			attacker.SetShieldHealth( maxShield )
	}

	// Attribute kill to the player who originally knocked the victim when finished by another source
	entity creditedKiller = attacker
	entity bleedoutAttacker = Bleedout_GetBleedoutAttacker( victim )
	if ( IsValid( bleedoutAttacker ) && bleedoutAttacker.IsPlayer() && bleedoutAttacker.GetTeam() != victim.GetTeam() )
		creditedKiller = bleedoutAttacker

	if ( IsValid( creditedKiller ) && creditedKiller.IsPlayer() && creditedKiller != victim && creditedKiller.GetTeam() != victim.GetTeam() )
	{
		PreScoreEventUpdateStats( creditedKiller, victim )
		ScoreEvent_PlayerKilled( victim, creditedKiller, damageInfo )
		PostScoreEventUpdateStats( creditedKiller, victim )
		if ( creditedKiller.IsBot() )
			SkyhookBot_RLNotifyDamageDealt( creditedKiller.GetEntIndex(), 0.0, false, false, true )
	}

	if ( victim.IsBot() )
		SkyhookBot_RLNotifyDeath( victim.GetEntIndex(), Survival_GetCurrentRank( victim ), maxint( file.initialSquadCount, 1 ) )

	// Allow active LTMs (Solos Token, Three Strikes, Shadow Royale, Winter Express) to handle custom respawn/elimination
	if ( file.playerKilledInterceptCallback != null )
	{
		if ( file.playerKilledInterceptCallback( victim, IsValid( creditedKiller ) ? creditedKiller : attacker, damageInfo ) )
		{
			UpdatePlayerCounts()
			return
		}
	}

	// Send final Death Recap before opening the Death Screen so the Recap tab is immediately enabled & populated
	entity recapKiller = IsValid( creditedKiller ) ? creditedKiller : attacker
	int killDamageType = damageInfo != null ? DamageInfo_GetCustomDamageType( damageInfo ) : 0
	int killDamageAmt = damageInfo != null ? maxint( 1, int( DamageInfo_GetDamage( damageInfo ) + 0.5 ) ) : 100
	DeathRecap_SendToPlayer( victim, recapKiller, sourceId, killDamageType, killDamageAmt, false )
	if ( victim in file.playerDeathRecapBlocks )
		delete file.playerDeathRecapBlocks[ victim ]

	SetPlayerEliminated( victim )
	PlayerStartSpectating( victim, recapKiller )

	int victimTeamNumber = victim.GetTeam()
	array<entity> victimTeam = GetPlayerArrayOfTeam_Alive( victimTeamNumber )
	bool teamEliminated = victimTeam.len() == 0

	bool canPlayerBeRespawned = PlayerRespawnEnabled() && !teamEliminated
	if ( Wildcard_Enabled() )
	{
		// A knock can store the primary weapons. Recover them before the redeploy snapshot.
		if ( victim.p.storedWeapons.len() > 0 )
			RetrievePilotWeapons( victim )
		Wildcard_OnEliminated( victim, sourceId )
		canPlayerBeRespawned = !teamEliminated && Wildcard_StartRespawn( victim )
	}

	// PlayerFullyDoomed MUST be called before HandleSquadElimination
	// HandleSquadElimination accesses player.p.respawnChanceExpiryTime which is set by PlayerFullyDoomed
	if ( !canPlayerBeRespawned )
		PlayerFullyDoomed( victim )

	if ( teamEliminated )
		HandleSquadElimination( victim.GetTeam() )

	// Restore weapons for deathbox
	if ( victim.p.storedWeapons.len() > 0 )
		RetrievePilotWeapons( victim )

	int droppableItems = GetAllDroppableItems( victim ).len()

	if ( !Wildcard_Enabled() && ( canPlayerBeRespawned || droppableItems > 0 ) )
		CreateSurvivalDeathBoxForPlayer( victim, IsValid( creditedKiller ) ? creditedKiller : attacker, damageInfo )

	UpdatePlayerCounts()
}

void function OnClientDisconnected( entity player )
{
	if ( !IsValid( player ) )
		return

	if ( player in file.playerDeathRecapBlocks )
		delete file.playerDeathRecapBlocks[ player ]

	Survival_CleanupPlayerPermanents( player )
	UpdatePlayerCounts()
}

void function OnClientConnected( entity player )
{
	array<entity> playerTeam = GetPlayerArrayOfTeam( player.GetTeam() )
	bool isAlone = playerTeam.len() <= 1

	playerTeam.fastremovebyvalue( player )

	player.p.squadRank = 0

	AddEntityCallback_OnDamaged( player, OnPlayerDamaged )

	switch ( GetGameState() )
	{
		case eGameState.Prematch:
			if ( IsValid( Sur_GetPlaneEnt() ) )
				RespawnPlayerInDropship( player )

			break
		case eGameState.Playing:
			if ( !player.GetPlayerNetBool( "hasLockedInCharacter" ) )
				// Joined too late, assign a random legend so everything runs fine
				CharacterSelect_TryAssignCharacterCandidatesToPlayer( player, [] )

			if ( IsFiringRangeGameMode() )
			{
				PlayerMatchState_Set( player, ePlayerMatchState.STAGING_AREA )

				SetRandomStagingPositionForPlayer( player )
				DecideRespawnPlayer( player )
			}
			else if ( Flag( "SpawnInDropship" ) )
				RespawnPlayerInDropship( player )
			else
			{
				PlayerMatchState_Set( player, ePlayerMatchState.NORMAL )

				if ( IsPlayerEliminated( player ) )
					PlayerStartSpectating( player, null )
				else
				{
					array<entity> respawnCandidates = isAlone ? [ GetEnt( "info_player_start" ) ] : playerTeam
					respawnCandidates.fastremovebyvalue( player )

					if ( isAlone && !IsValid( respawnCandidates[0] ) )
						respawnCandidates = GetPlayerArray_AliveConnected()

					if ( respawnCandidates.len() == 0 )
						break

					vector origin = respawnCandidates.getrandom().GetOrigin()

					DecideRespawnPlayer( player )

					player.SetOrigin( origin )
				}
			}

			break
	}
}

void function Survival_SetFriendlyOwnerHighlight( entity player, entity characterModel )
{
	if ( !IsValid( player ) || !IsValid( characterModel ) )
		return

	Highlight_SetFriendlyHighlight( characterModel, "sp_friendly_hero" )
}

void function SURVIVAL_AddSpawnPointGroup( string ref )
{
}

bool function SURVIVAL_IsCharacterClassLocked( entity player )
{
	return player.GetPlayerNetBool( "hasLockedInCharacter" ) || player.GetPlayerNetInt( "characterSelectLockstepPlayerIndex" ) != GetGlobalNetInt( "characterSelectLockstepIndex" )
}

bool function SURVIVAL_IsValidCircleLocation( vector origin )
{
	if ( Distance2D( origin, <0, 0, 0> ) > REALBIG_CIRCLE_END_RADIUS )
		return false

	if ( IsPointOutOfBounds( origin ) )
		return false

	TraceResults trace = TraceHull( <origin.x, origin.y, 10000>, <origin.x, origin.y, -512>, <-40, -40, 0>, <40, 40, 128>, null, TRACE_MASK_TITANSOLID, TRACE_COLLISION_GROUP_NONE )
	if ( trace.fraction >= 1.0 )
		return false

	if ( IsPointOutOfBounds( trace.endPos ) )
		return false

	return true
}

int function _GetSquadRank( entity player )
{
	return player.p.squadRank
}

void function JetwashFX( entity dropship )
{

}

void function Survival_PlayerRespawnedTeammate( entity playerWhoRespawned, entity respawnedPlayer )
{
	playerWhoRespawned.p.respawnsGiven++

	respawnedPlayer.p.respawnChanceExpiryTime = 0.0
	ClearPlayerEliminated( respawnedPlayer )

	StatsHook_PlayerRespawnedTeammate( playerWhoRespawned, respawnedPlayer )
}

void function UpdateDeathBoxHighlight( entity box )
{
	int highestTier = 0

	foreach ( item in box.GetLinkEntArray() )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByIndex( item.GetSurvivalInt() )
		if ( data.ref == "" )
			continue

		if ( data.tier > highestTier )
			highestTier = data.tier
	}

	box.SetNetInt( "lootRarity", highestTier )
	Highlight_SetNeutralHighlight( box, SURVIVAL_GetHighlightForTier( highestTier ) )

	foreach ( player in GetPlayerArray() )
		Remote_CallFunction_Replay( player, "ServerCallback_RefreshDeathBoxHighlight" )
}

float function Survival_GetMapFloorZ( vector field )
{
	field.z = SURVIVAL_GetPlaneHeight()
	vector endOrigin = field - < 0, 0, 50000 >
	TraceResults traceResult = TraceLine( field, endOrigin, [], TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	vector endPos = traceResult.endPos
	return endPos.z
}

vector function SURVIVAL_GetClosestValidCircleEndLocation( vector origin )
{
	return origin
}

void function SURVIVAL_CalculateAirdropPositions()
{
    calculatedAirdropData.clear()

    array<vector> previousAirdrops

    array<DeathFieldStageData> deathFieldData = SURVIVAL_GetDeathFieldStages()

    for ( int i = deathFieldData.len() - 1; i >= 0; i-- )
    {
        string airdropPlaylistData = GetCurrentPlaylistVarString( "airdrop_data_round_" + i, "" )

        if (airdropPlaylistData.len() == 0) //if no airdrop data for this ring, continue to next
            continue;

        //Split the PlaylistVar that we can parse it
        array<string> dataArr = split(airdropPlaylistData, ":" )
        if(dataArr.len() < 5)
            return;

        //First part of the playlist string is the number of airdrops for this round.
        int numAirdropsForThisRound = dataArr[0].tointeger()

        //Create our AirdropData entry now.
        AirdropData airdropData;
        airdropData.dropCircle = i
        airdropData.dropCount = numAirdropsForThisRound
        airdropData.preWait = dataArr[1].tofloat()

        //Get the deathfield data.
        DeathFieldStageData data = deathFieldData[i]

        vector center = data.endPos
        float radius = data.endRadius
        const int MAX_AIRDROP_ATTEMPTS = 25
        for ( int j = 0; j < numAirdropsForThisRound; j++ )
        {
            bool foundPoint = false
            for ( int attempt = 0; attempt < MAX_AIRDROP_ATTEMPTS; attempt++ )
            {
                Point airdropPoint = FindRandomAirdropDropPoint( AIRDROP_ANGLE_DEVIATION, center, radius, previousAirdrops )
                if ( VerifyAirdropPoint( airdropPoint.origin, airdropPoint.angles.y ) )
                {
                    previousAirdrops.push( airdropPoint.origin )
                    airdropData.originArray.append( airdropPoint.origin )
                    airdropData.anglesArray.append( airdropPoint.angles )
                    airdropData.contents.append( [ dataArr[2], dataArr[3], dataArr[4] ] )
                    foundPoint = true
                    break
                }
            }

            if ( !foundPoint )
                Warning( "SURVIVAL_CalculateAirdropPositions: could not find valid drop point for round " + i + " slot " + j )
        }
        airdropData.dropCount = airdropData.originArray.len()
        if ( airdropData.dropCount > 0 )
            calculatedAirdropData.append( airdropData )
    }
    thread AirdropSpawnThink()
}

void function SURVIVAL_AddLootBin( entity lootbin )
{
	// InitLootBin( lootbin )
}

void function SURVIVAL_AddLootGroupRemapping( string hovertank, string supplyship )
{
}

void function SURVIVAL_DebugLoot( string lootBinsLootInside, vector origin )
{
}

void function Survival_AddCallback_OnAirdropLaunched( void functionref( entity dropPod, vector origin ) callbackFunc )
{
	Assert( !file.onAirdropLaunchedCallbacks.contains( callbackFunc ) )
	file.onAirdropLaunchedCallbacks.append( callbackFunc )
}

void function Survival_OnAirdropLaunched( entity dropPod, vector origin )
{
	foreach ( callbackFunc in file.onAirdropLaunchedCallbacks )
		callbackFunc( dropPod, origin )
}

void function Survival_CleanupPlayerPermanents( entity player )
{
	if ( !IsValid( player ) )
		return

	player.Signal( "CleanupPlayerPermanents" )
	PROTO_CleanupTrackedProjectiles( player )
}

void function Survival_SetPlayerKilledIntercept( bool functionref( entity, entity, var ) callback )
{
	file.playerKilledInterceptCallback = callback
}

void function Survival_SetMatchLoopOverride( void functionref() callback )
{
	file.matchLoopOverrideCallback = callback
}

SavedPlayerLoadout function Survival_GetSavedPlayerLoadout( entity player )
{
	SavedPlayerLoadout loadout
	if ( !IsValid( player ) )
		return loadout

	foreach ( entity weapon in SURVIVAL_GetPrimaryWeapons( player ) )
	{
		if ( !IsValid( weapon ) )
			continue

		SavedPlayerWeaponData wData
		wData.weaponName = weapon.GetWeaponClassName()
		wData.mods = clone weapon.GetMods()
		wData.slot = GetSlotForWeapon( player, weapon )
		loadout.weapons.append( wData )
	}

	loadout.armorRef = EquipmentSlot_GetLootRefForSlot( player, "armor" )
	loadout.helmetRef = EquipmentSlot_GetLootRefForSlot( player, "helmet" )
	loadout.backpackRef = EquipmentSlot_GetLootRefForSlot( player, "backpack" )
	loadout.incapshieldRef = EquipmentSlot_GetLootRefForSlot( player, "incapshield" )

	return loadout
}

void function Survival_RestorePlayerLoadout( entity player, SavedPlayerLoadout loadout )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return

	if ( loadout.armorRef != "" )
	{
		Inventory_SetPlayerEquipment( player, loadout.armorRef, "armor" )
		player.SetShieldHealth( player.GetShieldHealthMax() )
	}
	if ( loadout.helmetRef != "" )
		Inventory_SetPlayerEquipment( player, loadout.helmetRef, "helmet" )
	if ( loadout.backpackRef != "" )
		Inventory_SetPlayerEquipment( player, loadout.backpackRef, "backpack" )
	if ( loadout.incapshieldRef != "" )
		Inventory_SetPlayerEquipment( player, loadout.incapshieldRef, "incapshield" )

	foreach ( SavedPlayerWeaponData wData in loadout.weapons )
	{
		if ( wData.weaponName == "" )
			continue

		int slot = wData.slot
		if ( slot != WEAPON_INVENTORY_SLOT_PRIMARY_0 && slot != WEAPON_INVENTORY_SLOT_PRIMARY_1 )
			slot = WEAPON_INVENTORY_SLOT_PRIMARY_0

		entity existing = player.GetNormalWeapon( slot )
		if ( IsValid( existing ) )
			player.TakeWeaponByEntNow( existing )

		entity given = player.GiveWeapon( wData.weaponName, slot, wData.mods )
		if ( IsValid( given ) )
		{
			string ammoType = AmmoType_GetRefFromIndex( given.GetWeaponAmmoPoolType() )
			if ( ammoType != "" && SURVIVAL_Loot_IsRefValid( ammoType ) )
				SURVIVAL_AddToPlayerInventory( player, ammoType, 60 )
		}
	}

	SURVIVAL_AddToPlayerInventory( player, "health_pickup_health_small", 2 )
	SURVIVAL_AddToPlayerInventory( player, "health_pickup_combo_small", 2 )
}