//=========================================================
//	mp/spawn.nut
//	Smart LOS / Enemy-Distance / Teammate-Proximity Spawn Scoring
//	Backported from Season 21 Respawn logic for Skyhook
//=========================================================

global function Spawn_Init
global function Spawn_SetFriendlyRatingCap
global function Spawn_SetSpawnpointRatingFunc

global function CreateNoSpawnArea
global function DeleteNoSpawnArea
global function IsOriginInNoSpawnArea
global function IsSpawnpointValid
global function FilterSpawnpointsByTeam
global function EnableSpawnpoint
global function DisableSpawnpoint
global function IsSpawnpointEnabled

global function RateSpawnPointList
global function RateSpawnpoints_Generic
global function RateSpawnpoints_Directional
global function RateSpawnpoints_Frontline
global function RateSpawnpoints_SecondClosest
global function FindSpawnPoint
global function FindStartSpawnPoint
global function FindBestRespawnPoint

global function SetFrontlineDistanceFalloffStart
global function SetFrontlineDistanceFalloffEnd

global const float FRIENDLY_SPAWNPOINT_RATING_CAP = 1.25
global const float FRONTLINE_DISTANCE_MULTIPLIER = -2.0
const float UNSAFE_ENEMY_SPAWN_RADIUS_SQR = 512.0 * 512.0
const float IDEAL_TEAMMATE_DIST = 1400.0
const float IDEAL_ENEMY_DIST = 2600.0

global struct SvSpawnGlobals
{
	array<entity> allNormalAndStartSpawnpoints
	array<entity> allNormalSpawnpoints
	array<entity> infoIntermissions

	float frontlineDistanceFalloffStart = 3072.0
	float frontlineDistanceFalloffEnd = 4096.0
}
global SvSpawnGlobals svSpawnGlobals

struct NoSpawnAreaData
{
	int    blockSpecificTeam
	int    blockEnemiesOfTeam
	vector origin
	float  radiusSqr
	float  expireTime
}

struct
{
	table< string, NoSpawnAreaData > noSpawnAreas
	int                              nextNoSpawnAreaId = 1
	table< entity, bool >            disabledSpawnpoints
	table< entity, float >           spawnLastUsedTime
	table< entity, float >           spawnRatings
	float                            friendlyRatingCap = FRIENDLY_SPAWNPOINT_RATING_CAP
	void functionref( int, array<entity>, int, entity ) spawnpointRatingFunc
} file

void function Spawn_Init()
{
	file.spawnpointRatingFunc = RateSpawnpoints_Generic

	AddSpawnCallback( "info_player_teamspawn", InitSpawnpoint )
	AddSpawnCallback( "info_player_start", InitStartSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_droppod", InitSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_titan", InitSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_human", InitSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_dropship_start", InitStartSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_droppod_start", InitStartSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_titan_start", InitStartSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_human_start", InitStartSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_dropship", InitSpawnpoint )
	AddSpawnCallback( "info_spawnpoint_flag", InitSpawnpoint )
	AddSpawnCallback( "info_intermission", InitInfoIntermission )

	SpawnPoints_SetRatingMultiplier_PetTitan( 2.5 )
	RefreshRatingMultipliers()
}

void function InitSpawnpoint( entity sp )
{
	if ( !IsValid( sp ) )
		return

	if ( !svSpawnGlobals.allNormalSpawnpoints.contains( sp ) )
		svSpawnGlobals.allNormalSpawnpoints.append( sp )
	if ( !svSpawnGlobals.allNormalAndStartSpawnpoints.contains( sp ) )
		svSpawnGlobals.allNormalAndStartSpawnpoints.append( sp )
}

void function InitStartSpawnpoint( entity sp )
{
	if ( !IsValid( sp ) )
		return

	if ( !svSpawnGlobals.allNormalAndStartSpawnpoints.contains( sp ) )
		svSpawnGlobals.allNormalAndStartSpawnpoints.append( sp )
}

void function InitInfoIntermission( entity ent )
{
	if ( IsValid( ent ) && !svSpawnGlobals.infoIntermissions.contains( ent ) )
		svSpawnGlobals.infoIntermissions.append( ent )
}

void function RefreshRatingMultipliers()
{
	float scaleFriendly = GetCurrentPlaylistVarFloat( "spawn_rating_scale_friendly", 0.5 )
	float scaleEnemy = GetCurrentPlaylistVarFloat( "spawn_rating_scale_enemy", -2.0 )

	SpawnPoints_SetRatingMultipliers_Friendly( TD_TITAN, 1.25, 0.25, 0.0 )
	SpawnPoints_SetRatingMultipliers_Friendly( TD_PILOT, 0.25, scaleFriendly, 0.0 )

	SpawnPoints_SetRatingMultipliers_Enemy( TD_TITAN, -8.0, -4.0, -1.0 )
	SpawnPoints_SetRatingMultipliers_Enemy( TD_PILOT, -8.0, scaleEnemy, -1.0 )
}

void function Spawn_SetFriendlyRatingCap( float cap )
{
	file.friendlyRatingCap = cap
}

void function Spawn_SetSpawnpointRatingFunc( void functionref( int, array<entity>, int, entity ) func )
{
	file.spawnpointRatingFunc = func
}

void function SetFrontlineDistanceFalloffStart( float dist )
{
	svSpawnGlobals.frontlineDistanceFalloffStart = dist
}

void function SetFrontlineDistanceFalloffEnd( float dist )
{
	svSpawnGlobals.frontlineDistanceFalloffEnd = dist
}

void function EnableSpawnpoint( entity sp )
{
	if ( sp in file.disabledSpawnpoints )
		delete file.disabledSpawnpoints[ sp ]
}

void function DisableSpawnpoint( entity sp )
{
	if ( IsValid( sp ) )
		file.disabledSpawnpoints[ sp ] <- true
}

bool function IsSpawnpointEnabled( entity sp )
{
	if ( !IsValid( sp ) )
		return false

	return !( sp in file.disabledSpawnpoints )
}

string function CreateNoSpawnArea( int blockSpecificTeam, int blockEnemiesOfTeam, vector origin, float timeout, float length )
{
	string id = "nospawn_" + file.nextNoSpawnAreaId
	file.nextNoSpawnAreaId++

	NoSpawnAreaData area
	area.blockSpecificTeam = blockSpecificTeam
	area.blockEnemiesOfTeam = blockEnemiesOfTeam
	area.origin = origin
	float radius = max( length, 64.0 )
	area.radiusSqr = radius * radius
	area.expireTime = ( timeout > 0.0 ) ? ( Time() + timeout ) : -1.0

	file.noSpawnAreas[ id ] <- area
	return id
}

string function DeleteNoSpawnArea( string noSpawnIdx )
{
	if ( noSpawnIdx in file.noSpawnAreas )
		delete file.noSpawnAreas[ noSpawnIdx ]
	return ""
}

bool function IsOriginInNoSpawnArea( vector origin, int team )
{
	float now = Time()
	array<string> expiredIds

	foreach ( string id, NoSpawnAreaData area in file.noSpawnAreas )
	{
		if ( area.expireTime > 0.0 && now >= area.expireTime )
		{
			expiredIds.append( id )
			continue
		}

		bool blocksTeam = false
		if ( area.blockSpecificTeam == TEAM_ANY || area.blockSpecificTeam == team )
			blocksTeam = true
		else if ( area.blockEnemiesOfTeam != TEAM_UNASSIGNED && area.blockEnemiesOfTeam != team )
			blocksTeam = true

		if ( blocksTeam && DistanceSqr( origin, area.origin ) <= area.radiusSqr )
			return true
	}

	foreach ( string id in expiredIds )
		delete file.noSpawnAreas[ id ]

	return false
}

bool function IsSpawnpointVisibleToAnyEnemy( vector spawnOrigin, int team )
{
	vector eyePos = spawnOrigin + < 0, 0, 64 >
	foreach ( entity other in GetPlayerArray_Alive() )
	{
		if ( !IsValid( other ) || !IsEnemyTeam( team, other.GetTeam() ) )
			continue

		if ( DistanceSqr( eyePos, other.EyePosition() ) > ( 4500.0 * 4500.0 ) )
			continue

		TraceResults tr = TraceLine( other.EyePosition(), eyePos, [ other ], TRACE_MASK_SHOT, TRACE_COLLISION_GROUP_NONE )
		if ( tr.fraction >= 0.99 )
			return true
	}

	return false
}

bool function IsSpawnpointValid( entity spawnpoint, int team, bool testLOS = true )
{
	if ( !IsValid( spawnpoint ) )
		return false

	if ( !IsSpawnpointEnabled( spawnpoint ) )
		return false

	if ( spawnpoint in file.spawnLastUsedTime && file.spawnLastUsedTime[ spawnpoint ] == Time() )
		return false

	vector origin = spawnpoint.GetOrigin()

	if ( IsOriginInNoSpawnArea( origin, team ) )
		return false

	if ( SURVIVAL_DeathFieldIsValid() && SURVIVAL_PosInsideDeathField( origin ) )
		return false

	// Reject spawns right on top of a living enemy
	foreach ( entity other in GetPlayerArray_Alive() )
	{
		if ( !IsValid( other ) || !IsEnemyTeam( team, other.GetTeam() ) )
			continue

		if ( DistanceSqr( origin, other.GetOrigin() ) < UNSAFE_ENEMY_SPAWN_RADIUS_SQR )
			return false
	}

	if ( testLOS )
	{
		if ( spawnpoint.IsVisibleToEnemies( team ) )
			return false
		if ( IsSpawnpointVisibleToAnyEnemy( origin, team ) )
			return false
	}

	return true
}

void function FilterSpawnpointsByTeam( array<entity> spawnpoints, int team )
{
	array<entity> oldSpawns = clone spawnpoints
	spawnpoints.clear()

	foreach ( entity sp in oldSpawns )
	{
		if ( !IsValid( sp ) )
			continue

		int spTeam = sp.GetTeam()
		if ( spTeam == TEAM_UNASSIGNED || spTeam == team )
			spawnpoints.append( sp )
	}
}

void function RateSpawnPointList( entity player, array<entity> spawnpoints )
{
	Assert( IsValid( player ) )
	int team = player.GetTeam()

	file.spawnRatings.clear()
	SpawnPoints_InitRatings( player, file.friendlyRatingCap )
	file.spawnpointRatingFunc( TD_PILOT, spawnpoints, team, player )

	spawnpoints.sort( int function( entity a, entity b ) : () {
		float aRating = ( a in file.spawnRatings ) ? file.spawnRatings[ a ] : 0.0
		float bRating = ( b in file.spawnRatings ) ? file.spawnRatings[ b ] : 0.0
		if ( aRating > bRating )
			return -1
		else if ( aRating < bRating )
			return 1
		return 0
	} )

	SpawnPoints_DiscardRatings()
}

void function RateSpawnpoints_Generic( int checkClass, array<entity> spawnpoints, int team, entity player )
{
	foreach ( entity sp in spawnpoints )
	{
		if ( !IsValid( sp ) )
			continue
		file.spawnRatings[ sp ] <- sp.CalculateRating( checkClass, team, 0.0, 0.0 )
	}
}

void function RateSpawnpoints_Directional( int checkClass, array<entity> spawnpoints, int team, entity player )
{
	array<entity> friendlyPlayers = GetPlayerArrayOfTeam_Alive( team )
	array<entity> enemyPlayers
	foreach ( entity other in GetPlayerArray_Alive() )
	{
		if ( IsValid( other ) && IsEnemyTeam( team, other.GetTeam() ) )
			enemyPlayers.append( other )
	}

	if ( enemyPlayers.len() == 0 || friendlyPlayers.len() == 0 )
	{
		RateSpawnpoints_Generic( checkClass, spawnpoints, team, player )
		return
	}

	vector friendlyOrigin = GetMedianOriginOfPlayers( friendlyPlayers )
	vector enemyOrigin = GetMedianOriginOfPlayers( enemyPlayers )
	float distToEnemies = max( Distance( enemyOrigin, friendlyOrigin ), 1.0 )

	foreach ( entity sp in spawnpoints )
	{
		if ( !IsValid( sp ) )
			continue

		vector spOrg = sp.GetOrigin()
		float dist = Distance( spOrg, friendlyOrigin )
		float distMult = GraphCapped( dist, 0.0, distToEnemies, 1.0, 0.0 )
		vector vecToEnemies = Normalize( enemyOrigin - spOrg )
		float additionalRating = DotProduct( vecToEnemies, sp.GetForwardVector() ) * distMult

		file.spawnRatings[ sp ] <- sp.CalculateRating( checkClass, team, additionalRating, 0.0 )
	}
}

void function RateSpawnpoints_Frontline( int checkClass, array<entity> spawnpoints, int team, entity player )
{
	Frontline frontline = GetFrontline( team )
	foreach ( entity sp in spawnpoints )
	{
		if ( !IsValid( sp ) )
			continue

		vector spOrg = sp.GetOrigin()
		vector toFrontline = Normalize( frontline.origin - spOrg )
		float dot = DotProduct( toFrontline, frontline.combatDir )

		float frontlineRating = GraphCapped( dot, -1.0, 1.0, 1.0, 0.0 )
		frontlineRating *= frontlineRating
		frontlineRating = GraphCapped( frontlineRating, 0.0, 1.0, 1.0, -4.0 )

		float distFromFrontline = Distance( spOrg, frontline.origin )
		if ( distFromFrontline > svSpawnGlobals.frontlineDistanceFalloffStart )
			frontlineRating += Graph( distFromFrontline, svSpawnGlobals.frontlineDistanceFalloffStart, svSpawnGlobals.frontlineDistanceFalloffEnd, 0.0, FRONTLINE_DISTANCE_MULTIPLIER )

		float facing = DotProduct( sp.GetForwardVector(), toFrontline )
		file.spawnRatings[ sp ] <- sp.CalculateRating( checkClass, team, frontlineRating + facing, 0.0 )
	}
}

void function RateSpawnpoints_SecondClosest( int checkClass, array<entity> spawnpoints, int team, entity player )
{
	vector playerPos = player.GetOrigin()
	float closest = 0.0
	float secondClosest = 0.0
	entity closestSp = null
	entity secondClosestSp = null

	foreach ( entity sp in spawnpoints )
	{
		if ( !IsValid( sp ) )
			continue

		float rating = -Length2DSqr( playerPos - sp.GetOrigin() )
		file.spawnRatings[ sp ] <- rating
		if ( closest == 0.0 || closest < rating )
		{
			secondClosest = closest
			secondClosestSp = closestSp
			closest = rating
			closestSp = sp
		}
		else if ( secondClosest == 0.0 || secondClosest < rating )
		{
			secondClosest = rating
			secondClosestSp = sp
		}
	}

	if ( IsValid( secondClosestSp ) )
		file.spawnRatings[ secondClosestSp ] <- 100.0
}

entity function GetFirstValidSpawnpoint( array<entity> spawnpoints, int team, bool testLOS = true )
{
	foreach ( entity sp in spawnpoints )
	{
		if ( IsSpawnpointValid( sp, team, testLOS ) )
			return sp
	}
	return null
}

entity function FindSpawnPoint( entity player )
{
	int team = player.GetTeam()
	array<entity> spawnpoints = SpawnPoints_GetPilot()
	if ( spawnpoints.len() == 0 )
		spawnpoints = clone svSpawnGlobals.allNormalAndStartSpawnpoints

	if ( spawnpoints.len() == 0 )
		return null

	SpawnPoints_InitRatings( player, file.friendlyRatingCap )
	file.spawnpointRatingFunc( TD_PILOT, spawnpoints, team, player )
	SpawnPoints_SortPilot()
	spawnpoints = SpawnPoints_GetPilot()
	if ( spawnpoints.len() == 0 )
		spawnpoints = clone svSpawnGlobals.allNormalAndStartSpawnpoints

	entity chosen = GetFirstValidSpawnpoint( spawnpoints, team, true )
	if ( !IsValid( chosen ) )
		chosen = GetFirstValidSpawnpoint( spawnpoints, team, false )
	if ( !IsValid( chosen ) )
		chosen = spawnpoints[ 0 ]

	SpawnPoints_DiscardRatings()

	if ( IsValid( chosen ) )
	{
		file.spawnLastUsedTime[ chosen ] <- Time()
		player.SetLastSpawnPoint( chosen )
	}

	return chosen
}

entity function FindStartSpawnPoint( entity player )
{
	int team = player.GetTeam()
	array<entity> spawnpoints = SpawnPoints_GetPilotStart( team )
	if ( spawnpoints.len() == 0 )
		return FindSpawnPoint( player )

	SpawnPoints_InitRatings( player, file.friendlyRatingCap )
	file.spawnpointRatingFunc( TD_PILOT, spawnpoints, team, player )
	SpawnPoints_SortPilotStart()

	entity chosen = GetFirstValidSpawnpoint( spawnpoints, team, false )
	SpawnPoints_DiscardRatings()

	if ( !IsValid( chosen ) )
		return FindSpawnPoint( player )

	file.spawnLastUsedTime[ chosen ] <- Time()
	player.SetLastSpawnPoint( chosen )
	return chosen
}

// General-purpose LOS + Enemy-Distance + Teammate-Proximity scorer for custom respawn modes (Winter Express, Arenas, TDM, LTMs)
entity function FindBestRespawnPoint( entity player, array<entity> candidates )
{
	if ( candidates.len() == 0 )
		return FindSpawnPoint( player )

	int team = player.GetTeam()
	array<entity> teammates = GetPlayerArrayOfTeam_Alive( team )
	array<entity> enemies
	foreach ( entity other in GetPlayerArray_Alive() )
	{
		if ( IsValid( other ) && other != player && IsEnemyTeam( team, other.GetTeam() ) )
			enemies.append( other )
	}

	entity bestSp = null
	float bestScore = -999999.0

	foreach ( entity sp in candidates )
	{
		if ( !IsValid( sp ) || !IsSpawnpointEnabled( sp ) )
			continue

		vector org = sp.GetOrigin()
		float score = 0.0

		if ( IsOriginInNoSpawnArea( org, team ) )
			score -= 500.0

		if ( SURVIVAL_DeathFieldIsValid() && SURVIVAL_PosInsideDeathField( org ) )
			score -= 400.0

		if ( sp in file.spawnLastUsedTime && ( Time() - file.spawnLastUsedTime[ sp ] ) < 3.0 )
			score -= 100.0

		// Enemy distance & LOS penalties
		float nearestEnemyDist = 99999.0
		bool visibleToEnemy = false
		vector eyePos = org + < 0, 0, 64 >
		foreach ( entity enemy in enemies )
		{
			float d = Distance( org, enemy.GetOrigin() )
			if ( d < nearestEnemyDist )
				nearestEnemyDist = d

			if ( !visibleToEnemy && d < 4000.0 )
			{
				TraceResults tr = TraceLine( enemy.EyePosition(), eyePos, [ enemy ], TRACE_MASK_SHOT, TRACE_COLLISION_GROUP_NONE )
				if ( tr.fraction >= 0.99 )
					visibleToEnemy = true
			}
		}

		if ( visibleToEnemy )
			score -= 250.0

		if ( enemies.len() > 0 )
			score += GraphCapped( nearestEnemyDist, 256.0, IDEAL_ENEMY_DIST, -200.0, 100.0 )

		// Teammate proximity bonus (prefer spawning near living squadmates without stacking on top)
		if ( teammates.len() > 0 )
		{
			float nearestAllyDist = 99999.0
			foreach ( entity ally in teammates )
			{
				if ( ally == player )
					continue
				float d = Distance( org, ally.GetOrigin() )
				if ( d < nearestAllyDist )
					nearestAllyDist = d
			}

			if ( nearestAllyDist < 99999.0 )
				score += GraphCapped( nearestAllyDist, 200.0, IDEAL_TEAMMATE_DIST, 60.0, 0.0 )
		}

		// Slight tie-breaker jitter so identical points don't always pick index 0
		score += RandomFloatRange( -2.0, 2.0 )

		if ( score > bestScore )
		{
			bestScore = score
			bestSp = sp
		}
	}

	if ( IsValid( bestSp ) )
	{
		file.spawnLastUsedTime[ bestSp ] <- Time()
		player.SetLastSpawnPoint( bestSp )
	}

	return bestSp
}

vector function GetMedianOriginOfPlayers( array<entity> players )
{
	if ( players.len() == 0 )
		return < 0, 0, 0 >

	vector sum = < 0, 0, 0 >
	int count = 0
	foreach ( entity p in players )
	{
		if ( IsValid( p ) )
		{
			sum += p.GetOrigin()
			count++
		}
	}

	if ( count == 0 )
		return < 0, 0, 0 >

	return sum / float( count )
}
