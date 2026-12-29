global function ShArenasPostRoundSummary_Init

#if(CLIENT)
global function Arenas_OpenPostRoundSummary

#if(DEVELOPER)
global function Arenas_DevSetScoreSettings
#endif

struct ArenasPostRoundDetails
{
	int roundNum
	int leftTeamScore
	int rightTeamScore
	int numTies
	bool roundWon
}

struct {
	var gladCardRui = null
	NestedGladiatorCardHandle& nestedGCHandleFront
	var materialsSummary = null
	var score = null
	int scoreGeneration = 0

	#if(DEVELOPER)
	bool isDevMode = false
	ArenasPostRoundDetails& devScoreDetails
	#endif
} file
#endif

void function ShArenasPostRoundSummary_Init()
{
#if CLIENT
	RegisterSignal( "Arenas_CancelPostRoundSummary" )
	AddCallback_GameStateEnter( eGameState.WaitingForPlayers, Arenas_CancelPostRoundSummary )
	AddCallback_GameStateEnter( eGameState.PickLoadout, Arenas_CancelPostRoundSummary )
	AddCallback_GameStateEnter( eGameState.Playing, Arenas_CancelPostRoundSummary )
	AddCallback_GameStateEnter( eGameState.WinnerDetermined, Arenas_CancelPostRoundSummary )
#endif
}

#if(CLIENT)
void function Arenas_OpenPostRoundSummary( int leftTeam, int rightTeam, float endTime )
{
	if ( Time() >= endTime || GetGameState() != eGameState.Prematch )
		return
	Arenas_CancelPostRoundSummary()
	thread _OpenPostRoundSummary( leftTeam, rightTeam, endTime, file.scoreGeneration )
}

void function Arenas_CancelPostRoundSummary()
{
	// Invalidate the old menu owner before signalling its thread. Its finalizer
	// still destroys its own RUI, but cannot close a newer presentation.
	++file.scoreGeneration
	if ( IsValid( clGlobal.levelEnt ) )
		clGlobal.levelEnt.Signal( "Arenas_CancelPostRoundSummary" )
	CleanupScore()
	RunUIScript( "ClientToUI_Arenas_ClosePostRoundSummary" )
}

void function _OpenPostRoundSummary( int leftTeam, int rightTeam, float endTime, int generation )
{
	clGlobal.levelEnt.EndSignal( "OnDestroy", "Arenas_StopRoundPresentation", "Arenas_CancelPostRoundSummary" )
	array<var> ownedScore = [null]
	OnThreadEnd( void function() : ( ownedScore, generation )
	{
		if ( ownedScore[0] != null )
		{
			RuiDestroyIfAlive( ownedScore[0] )
			if ( file.score == ownedScore[0] )
				file.score = null
		}
		if ( file.scoreGeneration == generation )
			RunUIScript( "ClientToUI_Arenas_ClosePostRoundSummary" )
	} )
	if ( Time() >= endTime || GetGameState() != eGameState.Prematch || generation != file.scoreGeneration )
		return

	RunUIScript( "ClientToUI_Arenas_OpenPostRoundSummary" )
	ShowScore( leftTeam, rightTeam, ownedScore )

	while ( Time() < endTime && GetGameState() == eGameState.Prematch )
	{
		WaitFrame()
	}
}

#if(DEVELOPER)
void function Arenas_DevSetScoreSettings( int roundNum, int leftTeamScore, int rightTeamScore, int numTies, bool won )
{
	file.isDevMode = true
	ArenasPostRoundDetails d
	d.leftTeamScore = leftTeamScore
	d.rightTeamScore = rightTeamScore
	d.numTies = numTies
	d.roundNum = roundNum
	d.roundWon = won
	file.devScoreDetails = d
}
#endif

void function ShowScore( int leftTeam, int rightTeam, array<var> ownedScore )
{
	CleanupScore()

	int roundNum = GetRoundsPlayed()
	int leftTeamScore = Arenas_GetTeamWins( leftTeam )
	int rightTeamScore = Arenas_GetTeamWins( rightTeam )
	int numTies = GetGlobalNetIntSafe( "arenas_numties" )
	bool roundWon = GetGlobalNetIntSafe( "arenas_lastWonTeam" ) == GetLocalClientPlayer().GetTeam()

	var score = CreateFullscreenRui( $"ui/arenas_round_summary_score.rpak", RUI_SORT_GLADCARD )
	ownedScore[0] = score
	file.score = score
	RuiSetInt( score, "roundNum", roundNum )
	RuiSetInt( score, "leftTeamScore", leftTeamScore )
	RuiSetInt( score, "rightTeamScore", rightTeamScore )
	RuiSetInt( score, "numTies", numTies )
	RuiSetInt( score, "maxTies", GameMode_GetWinBy2MaxTies( GameRules_GetGameMode() ) )
	RuiSetBool( score, "roundWon", roundWon )

	#if(DEVELOPER)
		if ( file.isDevMode )
		{
			ArenasPostRoundDetails d = file.devScoreDetails
			RuiSetInt( score, "roundNum", d.roundNum )
			RuiSetInt( score, "leftTeamScore", d.leftTeamScore )
			RuiSetInt( score, "rightTeamScore", d.rightTeamScore )
			RuiSetInt( score, "numTies", d.numTies )
			RuiSetBool( score, "roundWon", d.roundWon )

			RunUIScript( "ClientToUI_Arenas_PopulatePostRoundSummary", d.roundNum, d.leftTeamScore, d.rightTeamScore, d.roundWon, d.numTies )
		}
		else
		{
			RunUIScript( "ClientToUI_Arenas_PopulatePostRoundSummary", roundNum, leftTeamScore, rightTeamScore, roundWon, numTies )
		}
	#else
		RunUIScript( "ClientToUI_Arenas_PopulatePostRoundSummary", roundNum, leftTeamScore, rightTeamScore, roundWon, numTies )
	#endif

	{
		array<entity> teamPlayers = GetPlayerArrayOfTeam( leftTeam )
		Arenas_PopulateTeamRuis( score, leftTeam, teamPlayers, "L" )
		int maxPortraits = minint( teamPlayers.len(), 3 )
		for( int i = 0; i < maxPortraits; ++i )
		{
			RuiSetInt( score, "portraitTeamMemberIndex_L" + (i+1), teamPlayers[i].GetTeamMemberIndex() )
		}
	}

	{
		array<entity> teamPlayers = GetPlayerArrayOfTeam( rightTeam )
		Arenas_PopulateTeamRuis( score, rightTeam, teamPlayers, "R" )
	}
}

void function CleanupScore()
{
	if( file.score != null )
		RuiDestroyIfAlive( file.score )

	file.score = null
}

#endif
