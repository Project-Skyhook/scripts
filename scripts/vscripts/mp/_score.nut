untyped

global function Score_Init

global function AddPlayerScore
global function AddCallback_OnPlayerScored
global function AddCallback_Score_OnPlayerKilled
global function ScoreEvent_PlayerKilled
global function PreScoreEventUpdateStats
global function PostScoreEventUpdateStats
global function SetVictoryKillMode
global function IsVictoryKillMode

// Legacy compatibility exports for S3 scripts
global function ScoreEvent_TitanDoomed
global function ScoreEvent_TitanKilled
global function ScoreEvent_NPCKilled
global function ScoreEvent_SetEarnMeterValues
global function ScoreEvent_SetupEarnMeterValuesForMixedModes

struct
{
	bool firstStrikeGiven = false
	bool victoryKillEnabled = false
	array<void functionref( entity, ScoreEvent )> onPlayerScoredCallbacks
	table<string, void functionref( entity, entity, var )> onPlayerKilledCallbacks
} file

void function Score_Init()
{
	file.firstStrikeGiven = false
	file.victoryKillEnabled = false
}

void function AddCallback_OnPlayerScored( void functionref( entity, ScoreEvent ) callbackFunc )
{
	file.onPlayerScoredCallbacks.append( callbackFunc )
}

void function AddCallback_Score_OnPlayerKilled( string gamemode, void functionref( entity, entity, var ) callbackFunc )
{
	file.onPlayerKilledCallbacks[ gamemode ] <- callbackFunc
}

void function AddPlayerScore( entity player, string scoreEventName, entity associatedEntity = null, string associatedString = "", int pointValueOverride = -1, string dialogueOverride = "", bool isTeam = false )
{
	if ( !IsValid( player ) || !player.IsPlayer() )
		return

	if ( !player.hasConnected || player.GetTeam() == TEAM_SPECTATOR )
		return

	ScoreEvent event = GetScoreEvent( scoreEventName )
	if ( !ScoreEvent_IsEnabled( event ) )
		return

	if ( pointValueOverride > 0 )
	{
		event = clone event
		ScoreEvent_SetPointValue( event, pointValueOverride )
	}

	foreach ( func in file.onPlayerScoredCallbacks )
	{
		func( player, event )
	}

	int pointVal = ScoreEvent_GetPointValue( event )
	if ( pointVal > 0 )
	{
		player.AddToPlayerGameStat( PGS_SCORE, pointVal )

		switch ( ScoreEvent_GetPointType( event ) )
		{
			case scoreEventPointType.ASSAULT:
				player.AddToPlayerGameStat( PGS_ASSAULT_SCORE, pointVal )
				break
			case scoreEventPointType.DEFENSE:
				player.AddToPlayerGameStat( PGS_DEFENSE_SCORE, pointVal )
				break
			case scoreEventPointType.DETONATION:
				player.AddToPlayerGameStat( PGS_DETONATION_SCORE, pointVal )
				break
			case scoreEventPointType.DISTANCE:
				player.AddToPlayerGameStat( PGS_DISTANCE_SCORE, pointVal )
				break
		}
	}

	int displayType = ScoreEvent_GetDisplayType( event )
	if ( ( displayType & eEventDisplayType.CALLINGCARD ) != 0 )
		associatedEntity = player

	int associatedHandle = 0
	float valueA = 0.0
	if ( IsValid( associatedEntity ) )
	{
		associatedHandle = associatedEntity.GetEncodedEHandle()
		valueA = GetTotalDamageTakenByPlayer( associatedEntity, player )
	}

	// S3 client ServerCallback_ScoreEvent( int scoreEventId, int unusedInt, int displayType, int associatedEntityHandle, float valueA, float valueB )
	Remote_CallFunction_NonReplay( player, "ServerCallback_ScoreEvent", ScoreEvent_GetEventId( event ), pointVal, displayType, associatedHandle, valueA, 0.0 )
}

void function ScoreEvent_PlayerKilled( entity player, entity attacker, var damageInfo )
{
	if ( !IsValid( attacker ) || !attacker.IsPlayer() || !IsValid( player ) || !player.IsPlayer() )
		return

	entity killer = attacker

	if ( Bleedout_IsBleedingOut( player ) )
	{
		killer = Bleedout_GetBleedoutAttacker( player )
		if ( !IsValid( killer ) || !killer.IsPlayer() )
		{
			killer = attacker
		}
	}

	string weaponClassName = GetLastDamageSourceStringForAttacker( player, killer )

	if ( GameRules_GetGameMode() in file.onPlayerKilledCallbacks )
	{
		file.onPlayerKilledCallbacks[ GameRules_GetGameMode() ]( player, attacker, damageInfo )
	}
	else if ( IsPilotEliminationBased() && IsPlayerEliminated( player ) )
	{
		AddPlayerScore( killer, "EliminatePilot", player, weaponClassName )
	}
	else
	{
		string dialogueOverride = ""
		int damageSourceId = DamageInfo_GetDamageSourceIdentifier( damageInfo )
		switch ( damageSourceId )
		{
			case eDamageSourceId.damagedef_titan_step:
				dialogueOverride = "kc_hitandrun"
				break
		}

		AddPlayerScore( killer, "KillPilot", player, weaponClassName, -1, dialogueOverride )
	}

	ScoreCheck_Kill( killer, player, damageInfo )
	if ( IsValidHeadShot( damageInfo, player ) )
		AddPlayerScore( killer, "Headshot", player )
}

void function PreScoreEventUpdateStats( entity attacker, entity victim )
{
	if ( !GamePlayingOrSuddenDeath() )
		return

	entity killer = attacker

	if ( Bleedout_IsBleedingOut( victim ) )
	{
		killer = Bleedout_GetBleedoutAttacker( victim )
		if ( !IsValid( killer ) || !killer.IsPlayer() )
			killer = attacker
	}

	if ( victim.IsPlayer() )
	{
		victim.p.numberOfDeaths++
		victim.p.numberOfDeathsSinceLastKill++

		victim.p.playerOrTitanKillsSinceLastDeath = 0

		victim.p.lastKiller = killer
		victim.p.seekingRevenge = true

		if ( IsValid( killer ) && killer.IsPlayer() )
		{
			if ( !( victim in killer.p.playerKillStreaks ) )
				killer.p.playerKillStreaks[ victim ] <- 0
			killer.p.playerKillStreaks[ victim ]++

			for ( int i = killer.p.recentPlayerKilledTimes.len() - 1; i >= 0; i-- )
			{
				if ( killer.p.recentPlayerKilledTimes[ i ] < ( Time() - CASCADINGKILL_REQUIREMENT_TIME ) )
					killer.p.recentPlayerKilledTimes.remove( i )
			}
			killer.p.recentPlayerKilledTimes.append( Time() )
		}
	}

	if ( IsValid( killer ) && killer.IsPlayer() )
	{
		killer.p.numberOfDeathsSinceLastKill = 0

		if ( IsAlive( killer ) )
		{
			if ( ShouldIncrementPlayerOrTitanKillsSinceLastDeath( killer, victim ) )
			{
				if ( victim.IsPlayer() && victim.IsTitan() )
					killer.p.playerOrTitanKillsSinceLastDeath += 2
				else
					killer.p.playerOrTitanKillsSinceLastDeath++
			}
		}

		for ( int i = killer.p.recentAllKilledTimes.len() - 1; i >= 0; i-- )
		{
			if ( killer.p.recentAllKilledTimes[ i ] < Time() - CASCADINGKILL_REQUIREMENT_TIME )
				killer.p.recentAllKilledTimes.remove( i )
		}
		killer.p.recentAllKilledTimes.append( Time() )
	}
}

bool function ShouldIncrementPlayerOrTitanKillsSinceLastDeath( entity attackerPlayer, entity victim )
{
	if ( victim.IsPlayer() )
		return true

	if ( victim.IsTitan() && victim.GetTeam() != attackerPlayer.GetTeam() )
		return true

	return false
}

void function PostScoreEventUpdateStats( entity attacker, entity victim )
{
	if ( !GamePlayingOrSuddenDeath() )
		return

	if ( victim.IsPlayer() )
	{
		if ( attacker in victim.p.playerKillStreaks )
			delete victim.p.playerKillStreaks[ attacker ]
	}

	if ( IsValid( attacker ) && attacker.IsPlayer() )
	{
		if ( victim.IsPlayer() )
		{
			for ( int i = 0; i < attacker.p.recentPlayerKilledTimes.len(); i++ )
			{
				attacker.p.recentPlayerKilledTimes[ i ] = Time()
			}
		}

		attacker.p.seekingRevenge = false
	}
}

void function ScoreCheck_Kill( entity attacker, entity victim, var damageInfo )
{
	Assert( IsValid( attacker ) )
	Assert( IsValid_ThisFrame( victim ) )

	if ( !GamePlayingOrSuddenDeath() )
		return

	float currentTime = Time()
	if ( attacker.IsPlayer() )
	{
		if ( victim.IsPlayer() )
		{
			ScoreCheck_FirstStrike( attacker, victim )
			ScoreCheck_KillingSpree( attacker, victim, damageInfo )
			ScoreCheck_Comeback( attacker )
			ScoreCheck_VictoryKill( attacker, victim )
			ScoreCheck_Nemesis( attacker, victim )
			ScoreCheck_Revenge( attacker, victim, currentTime )
		}
		else if ( victim.IsTitan() )
		{
			ScoreCheck_KillingSpree( attacker, victim, damageInfo )
		}
	}

	ScoreCheck_MultiKill( attacker, victim, currentTime )
}

void function ScoreCheck_VictoryKill( entity attacker, entity victim )
{
	if ( !IsVictoryKillMode() )
		return

	bool attackerIsOnWinningTeam = GameRules_GetTeamScore( attacker.GetTeam() ) == GetScoreLimit_FromPlaylist()
	if ( !attackerIsOnWinningTeam )
		return

	AddPlayerScore( attacker, "VictoryKill", victim )
}

void function SetVictoryKillMode( bool enabled )
{
	file.victoryKillEnabled = enabled
}

bool function IsVictoryKillMode()
{
	return file.victoryKillEnabled
}

void function ScoreCheck_FirstStrike( entity attacker, entity victim )
{
	if ( file.firstStrikeGiven )
		return
	file.firstStrikeGiven = true

	AddPlayerScore( attacker, "FirstStrike", attacker )
}

void function ScoreCheck_MultiKill( entity attacker, entity victim, float currentTime )
{
	float time = Time()

	if ( victim.IsPlayer() )
	{
		if ( attacker.p.recentPlayerKilledTimes.len() >= MEGAKILL_REQUIREMENT_KILLS )
			AddPlayerScore( attacker, "MegaKill" )
		else if ( attacker.p.recentPlayerKilledTimes.len() == TRIPLEKILL_REQUIREMENT_KILLS )
			AddPlayerScore( attacker, "TripleKill" )
		else if ( attacker.p.recentPlayerKilledTimes.len() == DOUBLEKILL_REQUIREMENT_KILLS )
			AddPlayerScore( attacker, "DoubleKill" )
	}

	int recentAllKilledLength = attacker.p.recentAllKilledTimes.len()
	if ( time > attacker.p.lastMayhemTime + CASCADINGKILL_REQUIREMENT_TIME && recentAllKilledLength >= MAYHEM_REQUIREMENT_KILLS )
	{
		float elapsedTimeForKills = currentTime - attacker.p.recentAllKilledTimes[ maxint( 0, recentAllKilledLength - MAYHEM_REQUIREMENT_KILLS ) ]
		if ( elapsedTimeForKills <= MAYHEM_REQUIREMENT_TIME )
		{
			AddPlayerScore( attacker, "Mayhem" )
			attacker.p.lastMayhemTime = time
		}
	}
	if ( time > attacker.p.lastOnslaughtTime + CASCADINGKILL_REQUIREMENT_TIME && recentAllKilledLength >= ONSLAUGHT_REQUIREMENT_KILLS )
	{
		float elapsedTimeForKills = currentTime - attacker.p.recentAllKilledTimes[ maxint( 0, recentAllKilledLength - ONSLAUGHT_REQUIREMENT_KILLS ) ]
		if ( elapsedTimeForKills <= ONSLAUGHT_REQUIREMENT_TIME )
		{
			AddPlayerScore( attacker, "Onslaught" )
			attacker.p.lastOnslaughtTime = time
		}
	}
}

void function ScoreCheck_Revenge( entity attacker, entity victim, float currentTime )
{
	if ( !attacker.p.seekingRevenge )
		return

	if ( attacker.p.lastKiller != victim )
		return

	if ( ( currentTime - attacker.p.lastDeathTime ) <= QUICK_REVENGE_TIME_LIMIT )
		AddPlayerScore( attacker, "QuickRevenge" )
	else
		AddPlayerScore( attacker, "Revenge" )
}

void function ScoreCheck_KillingSpree( entity attacker, entity victim, var damageInfo )
{
	if ( victim.IsPlayer() && victim.p.playerOrTitanKillsSinceLastDeath >= KILLINGSPREE_KILL_REQUIREMENT )
	{
		AddPlayerScore( attacker, "Showstopper" )
	}

	if ( attacker.p.playerOrTitanKillsSinceLastDeath == RAMPAGE_KILL_REQUIREMENT )
	{
		AddPlayerScore( attacker, "Rampage" )
		return
	}

	if ( attacker.p.playerOrTitanKillsSinceLastDeath == KILLINGSPREE_KILL_REQUIREMENT )
	{
		AddPlayerScore( attacker, "KillingSpree" )
		return
	}
}

void function ScoreCheck_Nemesis( entity attacker, entity victim )
{
	if ( victim in attacker.p.playerKillStreaks && attacker.p.playerKillStreaks[ victim ] >= DOMINATING_KILL_REQUIREMENT )
		AddPlayerScore( attacker, "Dominating" )

	if ( attacker in victim.p.playerKillStreaks )
	{
		if ( victim.p.playerKillStreaks[ attacker ] >= NEMESIS_KILL_REQUIREMENT )
			AddPlayerScore( attacker, "Nemesis" )
	}
}

void function ScoreCheck_Comeback( entity attacker )
{
	if ( attacker.p.numberOfDeathsSinceLastKill >= COMEBACK_DEATHS_REQUIREMENT )
		AddPlayerScore( attacker, "Comeback" )
}

void function ScoreEvent_TitanDoomed( entity titan, entity attacker, var damageInfo )
{
	if ( titan.IsNPC() )
		AddPlayerScore( attacker, "DoomAutoTitan", titan )
	else
		AddPlayerScore( attacker, "DoomTitan", titan )
}

void function ScoreEvent_TitanKilled( entity victim, entity attacker, var damageInfo )
{
	if ( attacker.IsTitan() )
		AddPlayerScore( attacker, "TitanKillTitan", victim.GetTitanSoul().GetOwner() )
	else
		AddPlayerScore( attacker, "KillTitan", victim.GetTitanSoul().GetOwner() )
}

void function ScoreEvent_NPCKilled( entity victim, entity attacker, var damageInfo )
{
	#if HAS_NPC_SCORE_EVENTS
		AddPlayerScore( attacker, ScoreEventForNPCKilled( victim, damageInfo ), victim )
	#endif
}

void function ScoreEvent_SetEarnMeterValues( string eventName, float earned, float owned, float coreScale = 1.0 )
{
	ScoreEvent event = GetScoreEvent( eventName )
	event.earnMeterEarnValue = earned
	event.earnMeterOwnValue = owned
	event.coreMeterScalar = coreScale
}

void function ScoreEvent_SetupEarnMeterValuesForMixedModes()
{
	ScoreEvent_SetEarnMeterValues( "KillPilot", 0.0, 0.05 )
	ScoreEvent_SetEarnMeterValues( "KillTitan", 0.0, 0.15 )
	ScoreEvent_SetEarnMeterValues( "TitanKillTitan", 0.0, 0.0 )
	ScoreEvent_SetEarnMeterValues( "PilotBatteryStolen", 0.0, 0.35 )

	ScoreEvent_SetEarnMeterValues( "KillGrunt", 0.0, 0.02, 0.5 )
	ScoreEvent_SetEarnMeterValues( "KillSpectre", 0.0, 0.02, 0.5 )
	ScoreEvent_SetEarnMeterValues( "LeechSpectre", 0.0, 0.02 )
	ScoreEvent_SetEarnMeterValues( "KillStalker", 0.0, 0.02, 0.5 )
	ScoreEvent_SetEarnMeterValues( "KillSuperSpectre", 0.0, 0.1, 0.5 )
}
