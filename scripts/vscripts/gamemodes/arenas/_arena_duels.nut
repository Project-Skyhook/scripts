global function ArenaDuels_ServerInit

struct ArenaDuelPlayer
{
	bool ready = false
	bool preparing = false
	bool abilitiesBlocked = false
	float availableAt = 0.0
	entity lastOpponent
	int number = 0
}

struct ArenaDuelFight
{
	entity first
	entity second
	int realm
	bool finished = false
	float readyAt
	float endAt
	int locationIndex
}

struct
{
	table<entity, ArenaDuelPlayer> players
	array<ArenaDuelFight> fights
	array<ArenaDuelsLocation> locations
	array<entity> waitingSpawns
	bool started = false
	bool ending = false
	int nextPlayer = 0
	int nextLocation = 0
	table<string, bool> loadoutWarnings
} file

void function ArenaDuels_ServerInit()
{
	SetRoundBased( false )
	if ( SURVIVAL_GetPlaneHeight() == 0 )
		SURVIVAL_SetPlaneHeight( 17000.0 )
	AddCallback_OnClientConnected( ArenaDuels_OnConnected )
	AddCallback_OnClientDisconnected( ArenaDuels_OnDisconnected )
	AddCallback_OnPlayerKilled( ArenaDuels_OnKilled )
	AddDamageCallback( "player", ArenaDuels_OnDamaged )
	AddDamageFinalCallback( "player", ArenaDuels_RecordDamage )
	AddSpawnCallbackEditorClass( "script_ref", "info_arenas_spawn_location", ArenaDuels_OnWaitingSpawn )
	AddSpawnCallbackEditorClass( "func_brush", "func_brush_arenas_start_zone", ArenaDuels_OpenStartZone )
	AddCallback_EntitiesDidLoad( ArenaDuels_OnMapLoaded )
}

void function ArenaDuels_OnWaitingSpawn( entity spawn )
{
	file.waitingSpawns.append( spawn )
}

void function ArenaDuels_OpenStartZone( entity brush )
{
	brush.NotSolid()
	brush.Hide()
}

void function ArenaDuels_OnMapLoaded()
{
	file.locations = ArenaDuels_GetLocations()
	Assert( file.locations.len() > 0, "Arena Duels has no authored locations for " + GetMapName() )
	thread ArenaDuels_Match()
}

void function ArenaDuels_OnConnected( entity player )
{
	ArenaDuelPlayer data
	data.number = file.nextPlayer++
	file.players[player] <- data
	// Reconnects reuse a free team rather than wrapping onto an occupied one.
	for ( int team = TEAM_IMC; team < TEAM_IMC + GetCurrentPlaylistVarInt( "max_teams", 12 ); ++team )
	{
		bool occupied = false
		foreach ( entity other, ArenaDuelPlayer otherData in file.players )
			if ( other != player && IsValid( other ) && other.GetTeam() == team )
				occupied = true
		if ( !occupied )
		{
			SetTeam( player, team )
			break
		}
	}
	thread ArenaDuels_Join( player )
}

void function ArenaDuels_Join( entity player )
{
	player.EndSignal( "OnDestroy" )
	wait 0.5
	if ( !LoadoutSlot_IsReady( ToEHI( player ), Loadout_CharacterClass() ) )
	{
		array<ItemFlavor> choices
		foreach ( ItemFlavor character in GetAllCharacters() )
			if ( ItemFlavor_GetHumanReadableRef( character ) != "character_dummie"
				&& GetItemFlavorPlaylistOpinion( ItemFlavor_GetHumanReadableRef( character ) ) != eItemFlavorPlaylistOpinion.LOCKED )
				choices.append( character )
		if ( choices.len() == 0 )
			return
		CharacterSelect_AssignCharacter( player, choices.getrandom() )
	}
	LoadoutSlot_WaitForItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
	player.SetPlayerNetInt( "kills", 0 )
	player.SetPlayerNetInt( "damage", 0 )
	ArenaDuels_ReturnToQueue( player )
}

void function ArenaDuels_ReturnToQueue( entity player )
{
	if ( file.ending || !IsValid( player ) || !(player in file.players) )
		return
	player.SetPlayerNetInt( DUELS_STATE, eArenaDuelState.WAITING )
	Highlight_ClearEnemyHighlight( player )
	player.Signal( "CleanUpPlayerAbilities" )
	Arenas_ClearCoverWalls( player )
	Arenas_ClearPlacedTurrets( player )
	PROTO_CleanupTrackedProjectiles( player )
	// Mounted abilities must release their parent/view state before realm changes.
	foreach ( entity trap in clone player.e.activeUltimateTraps )
		if ( IsValid( trap ) )
			trap.Destroy()
	player.SetPlayerNetEnt( DUELS_OPPONENT, null )
	player.SetPlayerNetTime( DUELS_END_TIME, -1.0 )
	player.RemoveFromAllRealms()
	player.AddToRealm( 0 )
	if ( !IsAlive( player ) )
	{
		PlayerStopSpectating( player )
		player.SetObserverTarget( null )
		if ( IsPlayerEliminated( player ) )
			ClearPlayerEliminated( player )
		DecideRespawnPlayer( player, false )
		WaitFrame()
	}
	if ( file.ending || !IsValid( player ) || !(player in file.players) )
		return
	if ( !IsInvincible( player ) )
		MakeInvincible( player )
	player.FreezeControlsOnServer()
	ArenaDuels_BlockAbilities( player, true )
	// Leave offhands equipped so their native cooldown continues while queued.
	// The next Arenas reset preserves their charge before rebuilding the loadout.
	// Unbind/remove owned mates before enumerating mains: removing a bound main
	// can also remove its mate, invalidating a previously captured weapon array.
	Arenas_AkimboClearPlayer( player )
	foreach ( entity weapon in player.GetMainWeapons() )
		if ( IsValid( weapon ) && weapon.GetWeaponOwner() == player )
			player.TakeWeaponByEnt( weapon )
	vector origin = file.locations[0].first
	vector angles = <0,0,0>
	if ( file.waitingSpawns.len() > 0 )
	{
		entity spawn = file.waitingSpawns[file.players[player].number % file.waitingSpawns.len()]
		origin = spawn.GetOrigin()
		angles = spawn.GetAngles()
	}
	player.ClearParent()
	player.SetOrigin( origin )
	player.SetVelocity( <0,0,0> )
	player.SetAngles( angles )
	player.SnapEyeAngles( angles )
	file.players[player].ready = true
	file.players[player].preparing = false
	file.players[player].availableAt = Time() + 0.5
}

void function ArenaDuels_Match()
{
	svGlobal.levelEnt.EndSignal( "OnDestroy" )
	// Use the same pregame/cover lifecycle as Arenas, without a buy round.
	wait PreGame_GetWaitingForPlayersDelayMin()
	for ( ;; )
	{
		while ( GetPlayerArray().len() < 2 )
			wait 0.1
		float startingAt = Time() + PreGame_GetWaitingForPlayersCountdown()
		SetGlobalNetTimeSafe( "PreGameStartTime", startingAt )
		while ( Time() < startingAt && GetPlayerArray().len() >= 2 )
			wait 0.1
		if ( GetPlayerArray().len() >= 2 )
			break
		SetGlobalNetTimeSafe( "PreGameStartTime", -1.0 )
	}
	float introEnd = Time() + 3.0
	SetGlobalNetTimeSafe( "PreGameStartTime", introEnd )
	SetGameState( eGameState.Prematch )
	ScreenCoverTransition_AllPlayers( introEnd )
	wait 3.0
	float end = Time() + GetCurrentPlaylistVarFloat( "arena_duels_match_duration", 300.0 )
	SetGlobalNetTime( DUELS_MATCH_END, end )
	SetGameState( eGameState.Playing )
	file.started = true
	while ( Time() < end || file.fights.len() > 0 || ArenaDuels_HasPendingPlayers() )
	{
		for ( int i = file.fights.len() - 1; i >= 0; --i )
		{
			ArenaDuelFight fight = file.fights[i]
			if ( !fight.finished && (!IsValid( fight.first ) || !IsValid( fight.second )) )
				ArenaDuels_Finish( fight, IsValid( fight.first ) ? fight.first : fight.second )
			if ( !fight.finished && Time() >= fight.endAt )
			{
				int firstDamage = fight.first.GetPlayerNetInt( DUELS_DAMAGE )
				int secondDamage = fight.second.GetPlayerNetInt( DUELS_DAMAGE )
				entity winner = firstDamage == secondDamage ? null : (firstDamage > secondDamage ? fight.first : fight.second)
				ArenaDuels_Finish( fight, winner )
			}
			if ( fight.finished && (!IsValid( fight.first ) || !fight.first.IsInRealm( fight.realm ))
				&& (!IsValid( fight.second ) || !fight.second.IsInRealm( fight.realm )) )
			{
				// Keep this realm leased throughout both result/queue transitions.
				// Late death drops are removed before any new pair can reuse it.
				Arenas_CleanupRoundLoot( fight.realm )
				file.fights.remove( i )
			}
		}
		// A match ending stops new pairings; already running duels conclude.
		if ( Time() >= end )
		{
			wait 0.1
			continue
		}
		array<entity> queue
		foreach ( entity player, ArenaDuelPlayer data in file.players )
			if ( IsValid( player ) && data.ready && !data.preparing && Time() >= data.availableAt )
				queue.append( player )
		queue.sort( ArenaDuels_QueueOrder )
		while ( queue.len() >= 2 )
		{
			entity first = queue[0]
			int secondIndex = 1
			for ( int i = 1; i < queue.len(); ++i )
			{
				if ( queue[i] != file.players[first].lastOpponent && file.players[queue[i]].lastOpponent != first )
				{
					secondIndex = i
					break
				}
			}
			entity second = queue[secondIndex]
			queue.remove( secondIndex )
			queue.remove( 0 )
			file.players[first].preparing = true
			file.players[second].preparing = true
			thread ArenaDuels_StartFight( first, second, end )
		}
		wait 0.1
	}
	file.ending = true
	Arenas_CleanupRoundLoot()
	array<entity> ranked = GetPlayerArray()
	ranked.sort( ArenaDuels_FinalOrder )
	entity winner = ranked.len() > 0 ? ranked[0] : null
	level.nv.winningTeam = IsValid( winner ) ? winner.GetTeam() : TEAM_UNASSIGNED
	SetServerVar( "roundScoreLimitComplete", true )
	foreach ( entity viewer in ranked )
	{
		Remote_CallFunction_NonReplay( viewer, "ServerCallback_AddWinningSquadData", -1, -1, 0, 0, 0, 0, 0 )
		if ( IsValid( winner ) )
			Remote_CallFunction_NonReplay( viewer, "ServerCallback_AddWinningSquadData", 0, winner.GetEncodedEHandle(),
				minint( 5001, winner.GetPlayerNetInt( "kills" ) ), winner.GetPlayerNetInt( "damage" ), 0, 0, 0 )
		ArenaDuels_WriteMatchSummary( viewer, ranked.find( viewer ) + 1 )
	}
	SetGameState( eGameState.WinnerDetermined )
	foreach ( entity player in GetPlayerArray() )
	{
		// Finish outstanding queue/result transitions before the podium owns
		// the camera. Delayed result threads must not respawn a frozen winner.
		player.SetPlayerNetInt( DUELS_STATE, eArenaDuelState.WAITING )
		player.SetPlayerNetEnt( DUELS_OPPONENT, null )
		player.Signal( "CleanUpPlayerAbilities" )
		Arenas_ClearCoverWalls( player )
		Arenas_ClearPlacedTurrets( player )
		PROTO_CleanupTrackedProjectiles( player )
		Highlight_ClearEnemyHighlight( player )
		player.RemoveFromAllRealms()
		player.AddToRealm( 0 )
		player.FreezeControlsOnServer()
		if ( !IsInvincible( player ) )
			MakeInvincible( player )
		player.SetPlayerNetTime( DUELS_END_TIME, -1.0 )
	}
	wait 3.0
	SetGameState( eGameState.Epilogue )
	foreach ( entity viewer in GetPlayerArray() )
		if ( !viewer.IsBot() )
			Remote_CallFunction_NonReplay( viewer, "ServerCallback_ShowWinningSquadSequence" )
	wait max( 10.0, GetCurrentPlaylistVarFloat( "arenas_post_match_duration", 20.0 ) )
	// Arena map rotation remains local to this playlist.
	foreach ( entity player in GetPlayerArray() )
		if ( player.IsBot() )
			KickPlayerByName( player.GetPlayerName(), "arena_duels_complete" )
	wait 0.5
	Arenas_RotateMap()
}

int function ArenaDuels_FinalOrder( entity a, entity b )
{
	int wins = b.GetPlayerNetInt( DUELS_WINS ) - a.GetPlayerNetInt( DUELS_WINS )
	if ( wins != 0 )
		return wins
	int damage = b.GetPlayerNetInt( "damage" ) - a.GetPlayerNetInt( "damage" )
	return damage != 0 ? damage : a.GetEntIndex() - b.GetEntIndex()
}

void function ArenaDuels_WriteMatchSummary( entity player, int rank )
{
	player.SetPersistentVar( "lastGameRank", rank )
	for ( int i = 0; i < PersistenceGetArrayCount( "lastGameSquadStats" ); ++i )
	{
		string field = "lastGameSquadStats[" + i + "]."
		player.SetPersistentVar( field + "eHandle", i == 0 ? player.GetEncodedEHandle() : 0 )
		player.SetPersistentVar( field + "kills", i == 0 ? player.GetPlayerNetInt( "kills" ) : 0 )
		player.SetPersistentVar( field + "damageDealt", i == 0 ? player.GetPlayerNetInt( "damage" ) : 0 )
		player.SetPersistentVar( field + "survivalTime", i == 0 ? int( GetCurrentPlaylistVarFloat( "arena_duels_match_duration", 300.0 ) ) : 0 )
		player.SetPersistentVar( field + "revivesGiven", 0 )
		player.SetPersistentVar( field + "respawnsGiven", 0 )
	}
}

bool function ArenaDuels_HasPendingPlayers()
{
	foreach ( entity player, ArenaDuelPlayer data in file.players )
		if ( IsValid( player ) && (data.preparing || player.GetPlayerNetTime( DUELS_RESULT_END ) > Time()) )
			return true
	return false
}

int function ArenaDuels_QueueOrder( entity a, entity b )
{
	float difference = file.players[a].availableAt - file.players[b].availableAt
	return difference == 0 ? file.players[a].number - file.players[b].number : (difference < 0 ? -1 : 1)
}

array<string> function ArenaDuels_GetLoadoutChoices( string variable, string defaults )
{
	array<string> choices
	string configured = GetCurrentPlaylistVarString( variable, defaults )
	foreach ( string entry in split( configured, " \t\r\n," ) )
	{
		string ref = Arenas_GetCanonicalWeaponRef( entry )
		bool valid = SURVIVAL_Loot_IsRefValid( ref )
		if ( valid )
			valid = SURVIVAL_Loot_GetLootDataByRef( ref ).lootType == eLootType.MAINWEAPON
		if ( valid && Arenas_IsAkimboRef( ref ) )
			valid = Arenas_AkimboNativeAvailable()
		if ( !valid )
		{
			string warningKey = variable + ":" + entry
			if ( !(warningKey in file.loadoutWarnings) )
			{
				file.loadoutWarnings[warningKey] <- true
				Warning( "[Arena Duels] Ignoring invalid loadout ref %s in %s", entry, variable )
			}
			continue
		}
		if ( !choices.contains( ref ) && choices.len() < 64 )
			choices.append( ref )
	}
	// An empty or mistyped server configuration must not leave matchmaking
	// retrying an empty random selection. Both opponents receive this same pool.
	if ( choices.len() == 0 )
		choices = split( defaults, " " )
	return choices
}

void function ArenaDuels_StartFight( entity first, entity second, float matchEnd )
{
	svGlobal.levelEnt.EndSignal( "OnDestroy" )
	array<entity> pair = [first, second]
	array<bool> published = [false]
	OnThreadEnd( function() : (pair, published) {
		if ( published[0] )
			return
		// Every failed setup releases both queue reservations. Otherwise one
		// early return can keep the final-duels drain waiting forever.
		foreach ( entity player in pair )
		{
			if ( !IsValid( player ) || !(player in file.players) )
				continue
			file.players[player].ready = false
			file.players[player].preparing = false
			if ( !file.ending )
				thread ArenaDuels_ReturnToQueue( player )
		}
	} )
	if ( file.ending || Time() >= matchEnd || !IsValid( first ) || !IsValid( second )
		|| !(first in file.players) || !(second in file.players) )
		return
	array<ItemFlavor> legends
	foreach ( ItemFlavor legend in GetAllCharacters() )
		if ( ItemFlavor_GetHumanReadableRef( legend ) != "character_dummie"
			&& GetItemFlavorPlaylistOpinion( ItemFlavor_GetHumanReadableRef( legend ) ) != eItemFlavorPlaylistOpinion.LOCKED )
			legends.append( legend )
	if ( legends.len() == 0 )
		return
	ItemFlavor selectedLegend = legends.getrandom()
	foreach ( entity player in pair )
	{
		if ( !IsValid( player ) )
			return
		player.Signal( "CleanUpPlayerAbilities" )
		TakeAllPassives( player )
		CharacterSelect_AssignCharacter( player, selectedLegend, true )
	}
	array<string> primaries = ArenaDuels_GetLoadoutChoices( "arena_duels_primary", "mp_weapon_rspn101_purpleset mp_weapon_vinson_purpleset mp_weapon_r97_purpleset mp_weapon_arenas_car_purpleset" )
	array<string> secondaries = ArenaDuels_GetLoadoutChoices( "arena_duels_secondary", "mp_weapon_wingman_purpleset mp_weapon_autopistol_purpleset" )
	string primary = primaries.getrandom()
	string secondary = secondaries.getrandom()
	bool preparedFirst = Arenas_PrepareDuelPlayer( first, primary, secondary )
	bool preparedSecond = Arenas_PrepareDuelPlayer( second, primary, secondary )
	if ( !preparedFirst || !preparedSecond || !IsValid( first ) || !IsValid( second )
		|| !(first in file.players) || !(second in file.players) || file.ending || Time() >= matchEnd )
		return
	int realm = 1
	for ( ;; ++realm )
	{
		bool taken = false
		foreach ( ArenaDuelFight active in file.fights )
			if ( active.realm == realm )
				taken = true
		if ( !taken )
			break
	}
	ArenaDuelFight fight
	fight.first = first
	fight.second = second
	fight.realm = realm
	fight.readyAt = Time() + 3.0
	fight.endAt = fight.readyAt + GetCurrentPlaylistVarFloat( "arena_duels_round_duration", 30.0 )
	int locationIndex = -1
	array<vector> positions
	for ( int attempt = 0; attempt < file.locations.len(); ++attempt )
	{
		int candidate = file.nextLocation++ % file.locations.len()
		positions = ArenaDuels_FindSpawnPair( first, second, file.locations[candidate] )
		if ( positions.len() == 2 )
		{
			locationIndex = candidate
			break
		}
	}
	if ( locationIndex < 0 )
	{
		Warning( "No clear Arena Duels spawn pair on " + GetMapName() )
		return
	}
	fight.locationIndex = locationIndex
	file.fights.append( fight )
	published[0] = true
	foreach ( int i, entity player in pair )
	{
		file.players[player].ready = false
		file.players[player].preparing = false
		vector position = positions[i]
		vector target = positions[1-i]
		vector angles = VectorToAngles( target - position )
		angles.x = 0
		player.RemoveFromAllRealms()
		player.AddToRealm( realm )
		foreach ( entity weapon in player.GetMainWeapons() )
			CopyRealmsFromTo( player, weapon )
		player.SetOrigin( position )
		player.SetAngles( angles )
		player.SnapEyeAngles( angles )
		player.SetVelocity( <0,0,0> )
		Highlight_SetEnemyHighlight( player, "enemy_sonar" )
		player.Highlight_Enable()
		player.FreezeControlsOnServer()
		if ( !IsInvincible( player ) )
			MakeInvincible( player )
		player.SetPlayerNetEnt( DUELS_OPPONENT, pair[1-i] )
		player.SetPlayerNetInt( DUELS_STATE, eArenaDuelState.READY )
		player.SetPlayerNetInt( DUELS_LOCATION, locationIndex )
		player.SetPlayerNetInt( DUELS_DAMAGE, 0 )
		player.SetPlayerNetInt( DUELS_OPPONENT_DAMAGE, 0 )
		player.SetPlayerNetTime( DUELS_READY_TIME, fight.readyAt )
		player.SetPlayerNetTime( DUELS_END_TIME, fight.endAt )
		player.SetPlayerNetTime( DUELS_RESULT_END, -1.0 )
		ScreenFadeFromBlack( player, 0.25, 0.0 )
	}
	wait 3.0
	if ( fight.finished || file.ending )
		return
	foreach ( entity player in pair )
	{
		if ( !IsValid( player ) )
			continue
		ClearInvincible( player )
		Highlight_ClearEnemyHighlight( player )
		player.UnfreezeControlsOnServer()
		// All old ability/intro threads have ended before this reset. Release
		// their outstanding stacks, including a spawn with more than one hold.
		while ( player.p.disableOffhandWeaponsStackCount > 0 )
			EnableOffhandWeapons( player )
		player.DeployWeapon()
		player.Server_TurnOffhandWeaponsDisabledOff()
		ArenaDuels_BlockAbilities( player, false )
		player.SetPlayerNetInt( DUELS_STATE, eArenaDuelState.FIGHT )
	}
	thread ArenaDuels_EnforceBoundary( fight )
}

void function ArenaDuels_EnforceBoundary( ArenaDuelFight fight )
{
	svGlobal.levelEnt.EndSignal( "OnDestroy" )
	vector center = ArenaDuels_BoundaryCenter( file.locations[fight.locationIndex] )
	float radius = ArenaDuels_BoundaryRadius( file.locations[fight.locationIndex] )
	while ( !fight.finished && !file.ending )
	{
		foreach ( entity player in [fight.first, fight.second] )
		{
			if ( !IsValid( player ) || !IsAlive( player ) || player.IsPhaseShifted()
				|| HasDeathFieldImmunity( player ) || Distance2D( player.GetOrigin(), center ) <= radius )
				continue
			int damage = maxint( 1, int( player.GetMaxHealth() * 0.05 ) )
			Remote_CallFunction_Replay( player, "ServerCallback_PlayerTookDamage", 0, <0,0,0>, DF_BYPASS_SHIELD | DF_DOOMED_HEALTH_LOSS, eDamageSourceId.deathField, 0 )
			player.TakeDamage( damage, null, null, { scriptType = DF_BYPASS_SHIELD | DF_DOOMED_HEALTH_LOSS, damageSourceId = eDamageSourceId.deathField } )
		}
		wait 0.5
	}
}

// Validate the selected legend's actual hull, including floor support. A bad
// authored point is skipped instead of teleporting a player into solid geometry.
array<vector> function ArenaDuels_FindSpawnPair( entity first, entity second, ArenaDuelsLocation location )
{
	array<vector> positions
	array<entity> pair = [first, second]
	foreach ( int index, entity player in pair )
	{
		vector authored = index == 0 ? location.first : location.second
		bool found = false
		foreach ( vector offset in [<0,0,0>, <32,0,0>, <-32,0,0>, <0,32,0>, <0,-32,0>, <64,64,0>, <-64,64,0>, <64,-64,0>, <-64,-64,0>] )
		{
			vector probe = authored + offset
			TraceResults floor = TraceHull( probe + <0,0,64>, probe - <0,0,96>,
				player.GetPlayerMins(), player.GetPlayerMaxs(), pair, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
			if ( floor.startSolid || floor.fraction >= 1.0 || floor.surfaceNormal.z < 0.65 )
				continue
			vector position = floor.endPos + <0,0,1>
			if ( !PlayerCanTeleportHere( player, position, pair[1-index] ) )
				continue
			positions.append( position )
			found = true
			break
		}
		if ( !found )
			return []
	}
	return positions
}

void function ArenaDuels_BlockAbilities( entity player, bool blocked )
{
	blocked = blocked || !Arenas_AreAbilitiesEnabled()
	if ( !IsValid( player ) || !(player in file.players) || file.players[player].abilitiesBlocked == blocked )
		return
	file.players[player].abilitiesBlocked = blocked
	if ( blocked )
		player.Server_DisableAbilities()
	else
		player.Server_EnableAbilities()
}

void function ArenaDuels_OnDamaged( entity victim, var damageInfo )
{
	if ( victim.GetPlayerNetInt( DUELS_STATE ) == eArenaDuelState.FIGHT
		&& DamageInfo_GetDamageSourceIdentifier( damageInfo ) == eDamageSourceId.deathField )
	{
		foreach ( ArenaDuelFight fight in file.fights )
			if ( !fight.finished && (fight.first == victim || fight.second == victim)
				&& Distance2D( victim.GetOrigin(), ArenaDuels_BoundaryCenter( file.locations[fight.locationIndex] ) ) > ArenaDuels_BoundaryRadius( file.locations[fight.locationIndex] ) )
				return
	}
	entity attacker = InflictorOwner( DamageInfo_GetAttacker( damageInfo ) )
	if ( victim.GetPlayerNetInt( DUELS_STATE ) != eArenaDuelState.FIGHT
		|| !IsValid( attacker ) || attacker != victim.GetPlayerNetEnt( DUELS_OPPONENT ) )
	{
		DamageInfo_ScaleDamage( damageInfo, 0.0 )
		return
	}
}

void function ArenaDuels_RecordDamage( entity victim, var damageInfo )
{
	entity attacker = InflictorOwner( DamageInfo_GetAttacker( damageInfo ) )
	if ( victim.GetPlayerNetInt( DUELS_STATE ) != eArenaDuelState.FIGHT
		|| !IsValid( attacker ) || attacker != victim.GetPlayerNetEnt( DUELS_OPPONENT ) )
		return
	// Count after the core has applied shield/health multipliers, including
	// Fortified. The early callback above only rejects unrelated damage.
	int damage = int( max( 0.0, min( DamageInfo_GetDamage( damageInfo ), float( victim.GetHealth() + victim.GetShieldHealth() ) ) ) )
	int total = attacker.GetPlayerNetInt( DUELS_DAMAGE ) + damage
	attacker.SetPlayerNetInt( DUELS_DAMAGE, total )
	victim.SetPlayerNetInt( DUELS_OPPONENT_DAMAGE, total )
	attacker.SetPlayerNetInt( "damage", attacker.GetPlayerNetInt( "damage" ) + damage )
}

void function ArenaDuels_OnKilled( entity victim, entity attacker, var damageInfo )
{
	foreach ( ArenaDuelFight fight in file.fights )
	{
		if ( !fight.finished && (fight.first == victim || fight.second == victim) )
		{
			entity winner = fight.first == victim ? fight.second : fight.first
			ArenaDuels_Finish( fight, winner )
			return
		}
	}
}

void function ArenaDuels_Finish( ArenaDuelFight fight, entity winner )
{
	if ( fight.finished )
		return
	fight.finished = true
	Arenas_CleanupRoundLoot( fight.realm )
	if ( IsValid( winner ) )
		winner.SetPlayerNetInt( DUELS_WINS, winner.GetPlayerNetInt( DUELS_WINS ) + 1 )
	foreach ( entity player in [fight.first, fight.second] )
	{
		if ( !IsValid( player ) || !(player in file.players) )
			continue
		file.players[player].lastOpponent = player == fight.first ? fight.second : fight.first
		player.SetPlayerNetInt( DUELS_RESULT, !IsValid( winner ) ? eArenaDuelResult.DRAW : (player == winner ? eArenaDuelResult.WIN : eArenaDuelResult.LOSS) )
		player.SetPlayerNetInt( DUELS_STATE, eArenaDuelState.RESULT )
		player.SetPlayerNetTime( DUELS_END_TIME, -1.0 )
		player.SetPlayerNetTime( DUELS_RESULT_END, Time() + 3.0 )
		if ( IsAlive( player ) )
		{
			if ( !IsInvincible( player ) )
				MakeInvincible( player )
			player.UnfreezeControlsOnServer()
		}
		thread ArenaDuels_AfterResult( player )
	}
}

void function ArenaDuels_AfterResult( entity player )
{
	player.EndSignal( "OnDestroy" )
	wait 3.0
	if ( file.ending )
		return
	waitthread ArenaDuels_ReturnToQueue( player )
}

void function ArenaDuels_OnDisconnected( entity player )
{
	foreach ( ArenaDuelFight fight in file.fights )
		if ( !fight.finished && (fight.first == player || fight.second == player) )
			ArenaDuels_Finish( fight, fight.first == player ? fight.second : fight.first )
	if ( player in file.players )
		delete file.players[player]
}
