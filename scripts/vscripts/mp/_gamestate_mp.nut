untyped

global function GameState_GetTimeLimitOverride
global function GameState_SetTimeLimitOverride
global function IsRoundBasedGameOver
global function ShouldRunEvac
global function GiveTitanToPlayer
global function SetGameState
global function WaittillGameStateOrHigher
global function GameState_EntitiesDidLoad

global function SetWinner
global function IsWinnerDeterminedPlayable
global function GetMatchWinnerFromScore
global function RoundScoreLimit_Complete
global function GetWinnerDeterminedWait
global function SetCustomWinnerDeterminedLength
global function GetResolutionDuration
global function GetCustomResolutionDuration
global function SetCustomResolutionDuration
global function ForceResolutionEnd

global function SetEndRoundPlayerState
global function PlayerEnterEndRoundState
global function ClearPlayers
global function ClearPlayer
global function ClearWeapons
global function ShouldClearPlayersInWinnerDetermined

global function ProtectTeamFromElimination
global function ClearTeamEliminationProtection
global function SetSwitchSidesBased
global function SetRoundBasedUsingTeamScore
global function SetForceNoMoreRounds
global function GetGameWonAnnouncement
global function SetGameWonAnnouncement
global function GetGameLostAnnouncement
global function SetGameLostAnnouncement

struct
{
	table teamProtectedFromElimination = {
		[ TEAM_MILITIA ] = false,
		[ TEAM_IMC ] = false
	}

	float shotPropulsion
	float timeLimitOverride = -1.0
	float customWinnerDeterminedLength = -1.0
	float customResolutionDuration = -1.0

	string gameWonAnnouncement = "#GAMEMODE_WIN_ANNOUNCEMENT"
	string gameLostAnnouncement = "#GAMEMODE_LOSS_ANNOUNCEMENT"
} file

float function GameState_GetTimeLimitOverride()
{
	return file.timeLimitOverride
}

void function GameState_SetTimeLimitOverride( float timeLimitOverride )
{
	file.timeLimitOverride = timeLimitOverride
}

bool function ShouldRunEvac()
{
	return true
}

void function GiveTitanToPlayer( entity player )
{
}

void function SetGameState( int newState )
{
	if ( newState == GetGameState() )
		return

	RegisterSignal( "GameStateChanged" )
	level.nv.gameStateChangeTime = Time()
	level.nv.gameState = newState
	SetServerVar( "gameState", newState )
	if ( Flag( "EntitiesDidLoad" ) )
		SetGlobalNetInt( "gameState", newState )

	Signal( svGlobal.levelEnt, "GameStateChanged", { newState = newState } )

	if ( newState == eGameState.Playing )
	{
		float gravity = GetCurrentPlaylistVarFloat( "sv_gravity", 0.0 )
		if ( gravity > 0.0 )
			thread RunPlaylistGravity( gravity )
	}

	// Added via AddCallback_GameStateEnter
	foreach ( callbackFunc in svGlobal.gameStateEnterCallbacks[ newState ] )
	{
		callbackFunc()
	}
}

// Only playlists that opt in own gravity for the duration of play.
void function RunPlaylistGravity( float startGravity )
{
	EndSignal( svGlobal.levelEnt, "GameStateChanged" )
	EndSignal( svGlobal.levelEnt, "OnDestroy" )

	float previous = GetConVarFloat( "sv_gravity" )
	OnThreadEnd(
		void function() : ( previous )
		{
			SetConVarFloat( "sv_gravity", previous )
		}
	)

	float endGravity = GetCurrentPlaylistVarFloat( "sv_gravity_end", startGravity )
	float duration = GetCurrentPlaylistVarFloat( "sv_gravity_seconds", 0.0 )
	float startTime = Time()
	float applied = startGravity
	SetConVarFloat( "sv_gravity", applied )

	if ( duration > 0.0 && endGravity > 0.0 && startGravity != endGravity )
	{
		while ( Time() - startTime < duration )
		{
			wait 1.0
			// Respect a live console change or the host's gravity slider.
			if ( fabs( GetConVarFloat( "sv_gravity" ) - applied ) > 0.01 )
				break

			applied = GraphCapped( Time() - startTime, 0.0, duration, startGravity, endGravity )
			SetConVarFloat( "sv_gravity", applied )
		}
	}

	WaitForever()
}

void function WaittillGameStateOrHigher( int state )
{
	for ( ;; )
	{
		if ( GetGameState() >= state )
			return
		svGlobal.levelEnt.WaitSignal( "GameStateChanged" )
	}
}

void function GameState_EntitiesDidLoad()
{
	SetGlobalNetInt( "gameState", GetGameState() )

	AddCallback_OnPlayerRespawned( ApplyPlayerGravity )
	thread WatchPlayerGravity()

	file.shotPropulsion = GetCurrentPlaylistVarFloat( "shot_propulsion", 0.0 )
	if ( file.shotPropulsion > 0.0 )
		AddCallback_OnWeaponAttack( ApplyShotPropulsion )
}

void function ApplyPlayerGravity( entity player )
{
	// Entity gravity is a multiplier. Zero selects the engine default.
	float gravity = GetConVarFloat( "sv_gravity" )
	player.kv.gravity = gravity == 0.0 ? 0.000001 : gravity / WORLD_GRAVITY
}

void function WatchPlayerGravity()
{
	EndSignal( svGlobal.levelEnt, "OnDestroy" )
	float previous = WORLD_GRAVITY
	while ( true )
	{
		float gravity = GetConVarFloat( "sv_gravity" )
		if ( gravity != previous )
		{
			foreach ( entity player in GetPlayerArray_Alive() )
				ApplyPlayerGravity( player )
			previous = gravity
		}
		wait 0.1
	}
}

void function ApplyShotPropulsion( entity player, entity weapon, string weaponName, int ammoUsed, vector origin, vector dir )
{
	if ( GetGameState() != eGameState.Playing || !IsAlive( player ) || !player.IsPlayer() || !IsValid( weapon ) )
		return
	if ( ammoUsed <= 0 || weapon.IsTossWeapon() || player.IsOnGround() )
		return
	if ( weapon != player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) && weapon != player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 ) )
		return

	player.SetVelocity( player.GetVelocity() - Normalize( dir ) * file.shotPropulsion )
}

void function SetSwitchSidesBased( bool state )
{
	level.nv.switchSides = state
}

void function SetRoundBasedUsingTeamScore( bool state )
{
	level.roundBasedUsingTeamScore = state
}

void function SetForceNoMoreRounds( bool state )
{
	level.forceNoMoreRounds = state
}

string function GetGameWonAnnouncement()
{
	return file.gameWonAnnouncement
}

void function SetGameWonAnnouncement( string announcement )
{
	file.gameWonAnnouncement = announcement
}

string function GetGameLostAnnouncement()
{
	return file.gameLostAnnouncement
}

void function SetGameLostAnnouncement( string announcement )
{
	file.gameLostAnnouncement = announcement
}

void function SetCustomWinnerDeterminedLength( float duration )
{
	file.customWinnerDeterminedLength = duration
}

float function GetWinnerDeterminedWait()
{
	if ( file.customWinnerDeterminedLength >= 0.0 )
		return file.customWinnerDeterminedLength

	if ( IsRoundBased() )
	{
		if ( RoundScoreLimit_Complete() )
			return GAME_WINNER_DETERMINED_WAIT
		return GetCurrentPlaylistVarFloat( "round_end_fade_time", GAME_WINNER_DETERMINED_ROUND_WAIT )
	}

	return GAME_WINNER_DETERMINED_WAIT
}

void function SetCustomResolutionDuration( float duration )
{
	file.customResolutionDuration = duration
}

float function GetCustomResolutionDuration()
{
	return file.customResolutionDuration
}

float function GetResolutionDuration()
{
	float customDuration = GetCustomResolutionDuration()
	if ( customDuration > 0.0 )
		return customDuration

	return 2.0
}

void function ForceResolutionEnd()
{
	if ( GetGameState() >= eGameState.WinnerDetermined )
		SetGameState( eGameState.Postmatch )
}

void function SetEndRoundPlayerState( int endRoundType )
{
	level.endOfRoundPlayerState = endRoundType
}

void function PlayerEnterEndRoundState( entity player )
{
	if ( !IsValid( player ) )
		return

	switch ( level.endOfRoundPlayerState )
	{
		case ENDROUND_MOVEONLY:
			TakeAmmoFromPlayer( player )
			break

		case ENDROUND_FREE:
			break

		case ENDROUND_FREEZE:
		default:
			player.FreezeControlsOnServer()
			break
	}
}

bool function ShouldClearPlayersInWinnerDetermined()
{
	if ( !IsRoundBased() )
		return false

	return !RoundScoreLimit_Complete()
}

void function ClearPlayers()
{
	foreach ( player in GetPlayerArray() )
	{
		ClearPlayer( player )
	}

	array<entity> batteries = GetEntArrayByClass_Expensive( "item_titan_battery" )
	foreach ( battery in batteries )
		battery.Destroy()

	svGlobal.levelEnt.Signal( "ClearedPlayers" )
}

void function ClearPlayer( entity player )
{
	if ( !IsValid( player ) )
		return

	player.ClearInvulnerable()
	player.ClearParent()
	SetPlayerEliminated( player )

	if ( IsAlive( player ) )
		player.Die( svGlobal.worldspawn, svGlobal.worldspawn, { damageSourceId = eDamageSourceId.round_end } )
}

void function ClearWeapons()
{
	array<entity> weapons = GetWeaponArray( true )
	foreach ( weapon in weapons )
	{
		if ( IsValid( weapon ) )
			weapon.Destroy()
	}
}

void function ProtectTeamFromElimination( int team )
{
	file.teamProtectedFromElimination[ team ] <- true
}

void function ClearTeamEliminationProtection()
{
	foreach ( team, isProtected in file.teamProtectedFromElimination )
	{
		file.teamProtectedFromElimination[ team ] = false
	}
}

bool function RoundScoreLimit_Complete()
{
	if ( "forceNoMoreRounds" in level && level.forceNoMoreRounds )
		return true

	int roundScoreLimit = GetRoundScoreLimit_FromPlaylist()
	if ( roundScoreLimit <= 0 )
		return false

	foreach ( entity player in GetPlayerArray() )
	{
		int team = player.GetTeam()
		if ( GameRules_GetTeamScore2( team ) >= roundScoreLimit )
			return true
	}

	return false
}

bool function IsWinnerDeterminedPlayable()
{
	if ( IsRoundBased() )
		return RoundScoreLimit_Complete()

	return true
}

bool function IsRoundBasedGameOver()
{
	if ( !IsRoundBased() )
		return false

	if ( RoundScoreLimit_Complete() )
		return true

	int populatedTeams = 0
	table<int, bool> seenTeams
	foreach ( entity player in GetPlayerArray() )
	{
		int team = player.GetTeam()
		if ( team == TEAM_SPECTATOR || team == TEAM_UNASSIGNED )
			continue
		if ( !( team in seenTeams ) )
		{
			seenTeams[ team ] <- true
			populatedTeams++
		}
	}

	return ( populatedTeams <= 1 && GetRoundsPlayed() > 1 )
}

int function GetMatchWinnerFromScore()
{
	int bestTeam = TEAM_UNASSIGNED
	int bestScore = 0

	foreach ( entity player in GetPlayerArray() )
	{
		int playerTeam = player.GetTeam()
		if ( playerTeam == bestTeam || playerTeam == TEAM_SPECTATOR || playerTeam == TEAM_UNASSIGNED )
			continue

		int score = IsRoundBased() ? GameRules_GetTeamScore2( playerTeam ) : GameRules_GetTeamScore( playerTeam )
		if ( score > bestScore )
		{
			bestTeam = playerTeam
			bestScore = score
		}
		else if ( score == bestScore && bestTeam != TEAM_UNASSIGNED )
		{
			return TEAM_UNASSIGNED
		}
	}

	return bestTeam
}

void function SetWinner( int winningTeam, int winReason = eWinReason.DEFAULT, string winReasonText = "", string lossReasonText = "", bool overrideWinLossReasonForLastRound = true )
{
	if ( GetGameState() >= eGameState.WinnerDetermined )
		return

	SetServerVar( "winningTeam", winningTeam )
	level.nv.winningTeam = winningTeam

	if ( IsRoundBased() )
	{
		int curRoundScore = GameRules_GetTeamScore2( winningTeam )
		GameRules_SetTeamScore2( winningTeam, curRoundScore + 1 )
	}

	SetGameState( eGameState.WinnerDetermined )
}
