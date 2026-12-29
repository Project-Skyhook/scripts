//=========================================================
//	sh_gamemode_winterexpress.nut
//	Winter Express Train Capture LTM backported for Skyhook
//	Runs on mp_rr_desertlands_holiday (or World's Edge with train enabled)
//=========================================================

global function Sh_WinterExpress_Init
global function IsWinterExpressMode

#if SERVER
const float WE_CAPTURE_DURATION = 15.0
const float WE_ROUND_TIME_LIMIT = 150.0
const float WE_TRAIN_TRAVEL_TIME = 18.0
const float WE_ROUND_INTERMISSION = 6.0
const float WE_TRAIN_FAST_SPEED = 720.0
const float WE_TRAIN_CRUISE_SPEED = 520.0

struct WinterExpressClassDef
{
	string name
	string primary
	array<string> primaryMods
	string secondary
	array<string> secondaryMods
	string armorRef
	string helmetRef
}
#endif

struct
{
	#if SERVER
		array<WinterExpressClassDef> classes
		table<entity, int> playerClassIndex
		table<int, int> teamScores
		int currentRound = 0
		bool roundActive = false
		bool objectiveUnlocked = false
		int capturingTeam = TEAM_UNASSIGNED
		float captureProgress = 0.0
		int lastAnnouncedPct = 0
		bool wasContested = false
	#endif
} file

bool function IsWinterExpressMode()
{
	return GetCurrentPlaylistVarBool( "winterexpress_enabled", false )
}

void function Sh_WinterExpress_Init()
{
	if ( !IsWinterExpressMode() )
		return

	#if SERVER
		WinterExpress_InitClasses()
		AddCallback_OnClientConnected( WinterExpress_OnClientConnected )
		AddClientCommandCallback( "loadout", WinterExpress_ClientCommand_Loadout )
		Survival_SetPlayerKilledIntercept( WinterExpress_OnPlayerKilledIntercept )
		Survival_SetMatchLoopOverride( WinterExpress_MatchLoop )
		DesertlandsTrain_AddCallback_TrainArrivedAtStation( WinterExpress_OnTrainArrivedAtStation )
		SkyhookBots_RegisterObjectiveProvider( WinterExpress_GetBotObjective )
	#endif
}

#if SERVER
BotModeObjective function WinterExpress_GetBotObjective( entity bot )
{
	BotModeObjective obj
	if ( !IsValid( bot ) || !IsAlive( bot ) || !file.roundActive )
		return obj

	entity train = DesertlandsTrain_GetTrain()
	if ( !IsValid( train ) )
		return obj

	obj.valid = true
	obj.goalType = 9 // BOT_GOAL_OBJECTIVE
	obj.duration = 1.6

	// Spread squadmates across front, center, and rear train cars so they contest the whole Express!
	vector trainPos = train.GetOrigin()
	vector trainFwd = train.GetForwardVector()
	int carSlot = bot.GetEntIndex() % 3
	float carOffset = ( carSlot == 0 ) ? 0.0 : ( ( carSlot == 1 ) ? 240.0 : -240.0 )
	vector targetCarPos = trainPos + trainFwd * carOffset + <0, 0, 56.0>

	if ( DesertlandsTrain_IsTeamOnTrain( bot.GetTeam() ) && Distance2D( bot.GetOrigin(), trainPos ) < 480.0 )
	{
		obj.targetPos = targetCarPos
		obj.label = file.wasContested ? "WE: Contest Train!" : "WE: Hold Train"
	}
	else
	{
		obj.targetPos = targetCarPos
		obj.label = file.objectiveUnlocked ? "WE: Capture Train" : "WE: Board Train"
	}
	return obj
}
void function WinterExpress_InitClasses()
{
	WinterExpressClassDef c0
	c0.name = "Assault"
	c0.primary = "mp_weapon_rspn101"
	c0.primaryMods = [ "optic_cq_hcog_bruiser", "bullets_mag_l3", "barrel_stabilizer_l3", "stock_tactical_l3" ]
	c0.secondary = "mp_weapon_energy_shotgun"
	c0.secondaryMods = [ "shotgun_bolt_l3", "optic_cq_hcog_classic" ]
	c0.armorRef = "armor_pickup_lv3"
	c0.helmetRef = "helmet_pickup_lv3"
	file.classes.append( c0 )

	WinterExpressClassDef c1
	c1.name = "Skirmisher"
	c1.primary = "mp_weapon_r97"
	c1.primaryMods = [ "optic_cq_threat", "bullets_mag_l3", "laser_sight_l3", "stock_tactical_l3" ]
	c1.secondary = "mp_weapon_wingman"
	c1.secondaryMods = [ "optic_cq_hcog_classic", "highcal_mag_l3", "laser_sight_l3" ]
	c1.armorRef = "armor_pickup_lv3"
	c1.helmetRef = "helmet_pickup_lv3"
	file.classes.append( c1 )

	WinterExpressClassDef c2
	c2.name = "Heavy"
	c2.primary = "mp_weapon_lmg"
	c2.primaryMods = [ "optic_cq_hcog_bruiser", "highcal_mag_l3", "barrel_stabilizer_l3", "stock_tactical_l3" ]
	c2.secondary = "mp_weapon_shotgun"
	c2.secondaryMods = [ "shotgun_bolt_l3" ]
	c2.armorRef = "armor_pickup_lv3"
	c2.helmetRef = "helmet_pickup_lv3"
	file.classes.append( c2 )

	WinterExpressClassDef c3
	c3.name = "Marksman"
	c3.primary = "mp_weapon_g2"
	c3.primaryMods = [ "optic_ranged_hcog", "bullets_mag_l3", "barrel_stabilizer_l3", "stock_sniper_l3" ]
	c3.secondary = "mp_weapon_pdw"
	c3.secondaryMods = [ "optic_cq_hcog_classic", "highcal_mag_l3", "stock_tactical_l3", "laser_sight_l3" ]
	c3.armorRef = "armor_pickup_lv3"
	c3.helmetRef = "helmet_pickup_lv3"
	file.classes.append( c3 )

	WinterExpressClassDef c4
	c4.name = "Recon"
	c4.primary = "mp_weapon_doubletake"
	c4.primaryMods = [ "optic_ranged_aog_variable", "stock_sniper_l3" ]
	c4.secondary = "mp_weapon_vinson"
	c4.secondaryMods = [ "optic_cq_hcog_classic", "highcal_mag_l3", "stock_tactical_l3" ]
	c4.armorRef = "armor_pickup_lv3"
	c4.helmetRef = "helmet_pickup_lv3"
	file.classes.append( c4 )
}

void function WinterExpress_OnClientConnected( entity player )
{
	if ( !( player in file.playerClassIndex ) )
		file.playerClassIndex[ player ] <- RandomInt( file.classes.len() )
}

bool function WinterExpress_ClientCommand_Loadout( entity player, array<string> args )
{
	if ( !IsValid( player ) || file.classes.len() == 0 )
		return false

	int idx = ( player in file.playerClassIndex ) ? ( ( file.playerClassIndex[ player ] + 1 ) % file.classes.len() ) : 0
	if ( args.len() > 0 )
	{
		int parsed = args[0].tointeger() - 1
		if ( parsed >= 0 && parsed < file.classes.len() )
			idx = parsed
	}

	file.playerClassIndex[ player ] <- idx
	LTM_SendAnnouncementToPlayer( player, eLTMAnnounce.WE_LOADOUT_CHANGED, idx + 1 )

	// If in intermission/travel before objective unlocks, apply immediately
	if ( IsAlive( player ) && !file.objectiveUnlocked )
		WinterExpress_GivePlayerLoadout( player )

	return true
}

void function WinterExpress_GivePlayerLoadout( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) || file.classes.len() == 0 )
		return

	int idx = ( player in file.playerClassIndex ) ? file.playerClassIndex[ player ] : 0
	idx = maxint( 0, minint( idx, file.classes.len() - 1 ) )
	WinterExpressClassDef c = file.classes[ idx ]

	// Strip existing weapons cleanly
	foreach ( entity wpn in SURVIVAL_GetPrimaryWeapons( player ) )
	{
		if ( IsValid( wpn ) )
			player.TakeWeaponByEntNow( wpn )
	}

	Inventory_SetPlayerEquipment( player, c.armorRef, "armor" )
	Inventory_SetPlayerEquipment( player, c.helmetRef, "helmet" )
	Inventory_SetPlayerEquipment( player, "backpack_pickup_lv3", "backpack" )
	player.SetHealth( player.GetMaxHealth() )
	player.SetShieldHealth( player.GetShieldHealthMax() )

	entity pWpn = player.GiveWeapon( c.primary, WEAPON_INVENTORY_SLOT_PRIMARY_0, c.primaryMods )
	if ( IsValid( pWpn ) )
	{
		string pAmmo = AmmoType_GetRefFromIndex( pWpn.GetWeaponAmmoPoolType() )
		if ( pAmmo != "" && SURVIVAL_Loot_IsRefValid( pAmmo ) )
			SURVIVAL_AddToPlayerInventory( player, pAmmo, 240 )
	}

	entity sWpn = player.GiveWeapon( c.secondary, WEAPON_INVENTORY_SLOT_PRIMARY_1, c.secondaryMods )
	if ( IsValid( sWpn ) )
	{
		string sAmmo = AmmoType_GetRefFromIndex( sWpn.GetWeaponAmmoPoolType() )
		if ( sAmmo != "" && SURVIVAL_Loot_IsRefValid( sAmmo ) )
			SURVIVAL_AddToPlayerInventory( player, sAmmo, 160 )
	}

	player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_0 )

	// Replenish meds & ordnance (authentic Winter Express infinite-med feel)
	SURVIVAL_AddToPlayerInventory( player, "health_pickup_health_small", 4 )
	SURVIVAL_AddToPlayerInventory( player, "health_pickup_health_large", 2 )
	SURVIVAL_AddToPlayerInventory( player, "health_pickup_combo_small", 4 )
	SURVIVAL_AddToPlayerInventory( player, "health_pickup_combo_large", 2 )
	SURVIVAL_AddToPlayerInventory( player, "mp_weapon_frag_grenade", 1 )
	SURVIVAL_AddToPlayerInventory( player, "mp_weapon_grenade_emp", 1 )
}

void function WinterExpress_OnTrainArrivedAtStation()
{
	if ( file.roundActive && !file.objectiveUnlocked )
	{
		file.objectiveUnlocked = true
		LTM_BroadcastAnnouncement( eLTMAnnounce.WE_OBJECTIVE_UNLOCKED )
	}
}

bool function WinterExpress_OnPlayerKilledIntercept( entity victim, entity attacker, var damageInfo )
{
	if ( !IsValid( victim ) )
		return false

	SetPlayerEliminated( victim )

	// Spectate living squadmate or train attacker until next round
	array<entity> aliveMates = GetPlayerArrayOfTeam_Alive( victim.GetTeam() )
	aliveMates.fastremovebyvalue( victim )
	if ( aliveMates.len() > 0 )
		PlayerStartSpectating( victim, aliveMates[0] )
	else
		PlayerStartSpectating( victim, IsValid( attacker ) ? attacker : null )

	return true
}

vector function WinterExpress_GetTrainAnchorOrigin()
{
	entity train = DesertlandsTrain_GetTrain()
	if ( IsValid( train ) )
		return train.GetOrigin()

	entity startEnt = GetEnt( "info_player_start" )
	if ( IsValid( startEnt ) )
		return startEnt.GetOrigin()

	return < 0, 0, 0 >
}

void function WinterExpress_SpawnAllSquadsForRound( int prevWinningTeam )
{
	vector trainOrigin = WinterExpress_GetTrainAnchorOrigin()
	array<int> teams = GetTeamsForPlayers( GetPlayerArray() )

	int teamIdx = 0
	foreach ( int team in teams )
	{
		array<entity> members = GetPlayerArrayOfTeam_Connected( team )
		float angle = ( float( teamIdx ) / max( 1.0, float( teams.len() ) ) ) * 2.0 * PI

		for ( int i = 0; i < members.len(); i++ )
		{
			entity player = members[i]
			if ( !IsValid( player ) )
				continue

			if ( !IsAlive( player ) )
				DecideRespawnPlayer( player, false )
			else
				Bleedout_ForceStop( player )

			ClearPlayerEliminated( player )
			WinterExpress_GivePlayerLoadout( player )

			if ( team == prevWinningTeam && IsValid( DesertlandsTrain_GetTrain() ) )
			{
				// Previous round winner starts defending on the train!
				vector defendPos = trainOrigin + < ( i - 1 ) * 80.0, 0.0, 128.0 >
				player.SetOrigin( defendPos )
				player.SetAngles( < 0, RandomFloat( 360.0 ), 0 > )
			}
			else
			{
				// Challenging squads skydive in around the Express
				vector dropOffset = < cos( angle ) * 1600.0 + ( i - 1 ) * 140.0, sin( angle ) * 1600.0, 0.0 >
				vector skyOrigin = < trainOrigin.x + dropOffset.x, trainOrigin.y + dropOffset.y, max( trainOrigin.z + 5200.0, 6000.0 ) >
				player.SetOrigin( skyOrigin )
				player.SetAngles( < 20, VectorToAngles( trainOrigin - skyOrigin ).y, 0 > )
				thread PlayerSkydiveFromCurrentPosition( player )
			}
		}

		teamIdx++
	}
}

void function WinterExpress_MatchLoop()
{
	int scoreLimit = GetCurrentPlaylistVarInt( "winterexpress_score_limit", 3 )
	int lastWinningTeam = TEAM_UNASSIGNED

	DesertlandsTrain_SetMaxSpeed( WE_TRAIN_CRUISE_SPEED )
	DesertlandsTrain_SetWaitDuration( WE_ROUND_TIME_LIMIT )

	// Brief settle after character select
	wait 2.0

	while ( GetGameState() == eGameState.Playing )
	{
		file.currentRound++
		file.roundActive = true
		file.objectiveUnlocked = false
		file.capturingTeam = TEAM_UNASSIGNED
		file.captureProgress = 0.0
		file.lastAnnouncedPct = 0
		file.wasContested = false

		// Move train toward next station & respawn squads
		DesertlandsTrain_SetMaxSpeed( WE_TRAIN_FAST_SPEED )
		DesertlandsTrain_ForceTrainLeaveStation()

		WinterExpress_SpawnAllSquadsForRound( lastWinningTeam )
		UpdatePlayerCounts()
		LTM_BroadcastAnnouncement( eLTMAnnounce.WE_ROUND_START, file.currentRound )

		float travelEnd = Time() + WE_TRAIN_TRAVEL_TIME
		float roundEnd = Time() + WE_ROUND_TIME_LIMIT
		int roundWinner = TEAM_UNASSIGNED
		bool wonByCapture = false

		while ( GetGameState() == eGameState.Playing && Time() < roundEnd )
		{
			// Unlock capture automatically once travel window finishes even if train hasn't hit a station trigger yet
			if ( !file.objectiveUnlocked && Time() >= travelEnd )
			{
				file.objectiveUnlocked = true
				DesertlandsTrain_SetMaxSpeed( WE_TRAIN_CRUISE_SPEED )
				LTM_BroadcastAnnouncement( eLTMAnnounce.WE_OBJECTIVE_UNLOCKED )
			}

			// Check last squad standing win condition
			array<int> aliveTeams = GetTeamsForPlayers( GetPlayerArray_AliveConnected() )
			if ( aliveTeams.len() == 1 && GetTeamsForPlayers( GetPlayerArray() ).len() > 1 )
			{
				roundWinner = aliveTeams[0]
				wonByCapture = false
				break
			}
			else if ( aliveTeams.len() == 0 )
			{
				roundWinner = TEAM_UNASSIGNED
				break
			}

			// Check train capture progression when objective is active
			if ( file.objectiveUnlocked )
			{
				array<int> teamsOnTrain
				foreach ( int team in aliveTeams )
				{
					if ( DesertlandsTrain_IsTeamOnTrain( team ) )
						teamsOnTrain.append( team )
				}

				if ( teamsOnTrain.len() == 1 )
				{
					int activeTeam = teamsOnTrain[0]
					file.wasContested = false

					if ( file.capturingTeam != activeTeam )
					{
						file.capturingTeam = activeTeam
						file.captureProgress = 0.0
						file.lastAnnouncedPct = 0
					}

					file.captureProgress += 0.25 / WE_CAPTURE_DURATION
					int pct = int( clamp( file.captureProgress * 100.0, 0.0, 100.0 ) )

					if ( pct >= 25 && file.lastAnnouncedPct < 25 )
					{
						file.lastAnnouncedPct = 25
						LTM_BroadcastAnnouncement( eLTMAnnounce.WE_CAPTURING, 25 )
					}
					else if ( pct >= 50 && file.lastAnnouncedPct < 50 )
					{
						file.lastAnnouncedPct = 50
						LTM_BroadcastAnnouncement( eLTMAnnounce.WE_CAPTURING, 50 )
					}
					else if ( pct >= 75 && file.lastAnnouncedPct < 75 )
					{
						file.lastAnnouncedPct = 75
						LTM_BroadcastAnnouncement( eLTMAnnounce.WE_CAPTURING, 75 )
					}

					if ( file.captureProgress >= 1.0 )
					{
						roundWinner = activeTeam
						wonByCapture = true
						break
					}
				}
				else if ( teamsOnTrain.len() > 1 )
				{
					if ( !file.wasContested )
					{
						file.wasContested = true
						LTM_BroadcastAnnouncement( eLTMAnnounce.WE_CONTESTED )
					}
				}
				else
				{
					file.wasContested = false
					file.captureProgress = max( 0.0, file.captureProgress - ( 0.125 / WE_CAPTURE_DURATION ) )
				}
			}

			wait 0.25
		}

		file.roundActive = false
		file.objectiveUnlocked = false

		if ( roundWinner != TEAM_UNASSIGNED )
		{
			lastWinningTeam = roundWinner
			if ( !( roundWinner in file.teamScores ) )
				file.teamScores[ roundWinner ] <- 0

			file.teamScores[ roundWinner ] += 1
			int newScore = file.teamScores[ roundWinner ]

			if ( wonByCapture )
				LTM_BroadcastAnnouncement( eLTMAnnounce.WE_ROUND_CAPTURED, roundWinner, newScore )
			else
				LTM_BroadcastAnnouncement( eLTMAnnounce.WE_ROUND_ELIMINATION, roundWinner, newScore )

			if ( newScore >= scoreLimit )
			{
				level.nv.winningTeam = roundWinner
				SetServerVar( "winningTeam", roundWinner )
				AddSurvivalCommentaryEvent( eSurvivalEventType.WINNER_WINNER )
				SetGameState( eGameState.WinnerDetermined )
				return
			}
			else if ( newScore == scoreLimit - 1 )
			{
				wait 2.5
				LTM_BroadcastAnnouncement( eLTMAnnounce.WE_MATCH_POINT, roundWinner )
			}
		}
		else
		{
			LTM_BroadcastAnnouncement( eLTMAnnounce.WE_ROUND_DRAW )
		}

		wait WE_ROUND_INTERMISSION
	}
}
#endif // SERVER
