//=========================================================
//	sh_gamemode_shadow_royale.nut
//	Season 21 Shadow Royale & restored ShadowFall Server Logic for Skyhook
//	- Shadow Royale (mode_shadow_royale = 1): Squad-based shadow respawns while a living Legend remains
//	- ShadowFall (mode_fall_ltm = 1): Solo->Top-10 Legends ally + Evac Ship extraction via sh_evac_ship.nut
//=========================================================

global function Sh_ShadowRoyale_Init
global function IsShadowRoyaleMode

#if SERVER
const int   SHADOW_MAX_HEALTH = 50
const float SHADOW_RESPAWN_DELAY = 3.5
const float SHADOW_MELEE_BONUS_DAMAGE = 20.0
const int   SHADOWFALL_TEAM_SHADOWS = 100
const int   SHADOWFALL_TEAM_LEGENDS = 101
#endif

struct
{
	#if SERVER
		table<entity, bool> isShadowPlayer
		bool evacSequenceStarted = false
		bool evacFinished = false
	#endif
} file

bool function IsShadowRoyaleMode()
{
	return GetCurrentPlaylistVarBool( "mode_shadow_royale", false )
}

void function Sh_ShadowRoyale_Init()
{
	if ( !IsShadowRoyaleMode() && !IsFallLTM() )
		return

	#if SERVER || CLIENT
		PrecacheWeapon( "melee_shadowsquad_hands" )
		PrecacheWeapon( "mp_weapon_shadow_squad_hands_primary" )
	#endif

	#if SERVER
		AddCallback_GameStateEnter( eGameState.Playing, ShadowMode_OnPlaying )
		AddDamageCallback( "player", ShadowMode_OnPlayerDamaged )
		Survival_SetPlayerKilledIntercept( ShadowMode_OnPlayerKilledIntercept )
		SkyhookBots_RegisterObjectiveProvider( ShadowRoyale_GetBotObjective )
	#endif
}

#if SERVER
BotModeObjective function ShadowRoyale_GetBotObjective( entity bot )
{
	BotModeObjective obj
	if ( !IsValid( bot ) || !IsAlive( bot ) )
		return obj

	if ( ShadowMode_IsPlayerShadow( bot ) )
	{
		entity nearest = SkyhookBots_FindNearestEnemy( bot )
		if ( IsValid( nearest ) )
		{
			obj.valid = true
			obj.goalType = 9 // BOT_GOAL_OBJECTIVE
			obj.duration = 1.6
			obj.meleeOnly = true
			obj.targetPos = nearest.GetOrigin()
			obj.label = "Shadow: Hunt Legend"
		}
	}
	return obj
}
void function ShadowMode_OnPlaying()
{
	foreach ( entity player in GetPlayerArray() )
		file.isShadowPlayer[ player ] <- false

	thread ShadowMode_IntroThread()
}

void function ShadowMode_IntroThread()
{
	wait 5.0
	if ( GetGameState() != eGameState.Playing )
		return

	if ( IsShadowRoyaleMode() )
		LTM_BroadcastAnnouncement( eLTMAnnounce.SR_MODE_INTRO )
	else if ( IsFallLTM() )
	{
		foreach ( entity player in GetPlayerArray() )
			Remote_CallFunction_NonReplay( player, "ServerCallback_ModeShadowSquad_AnnouncementSplash", eShadowSquadMessage.GAME_RULES_INTRO, 5.0 )
	}
}

bool function ShadowMode_IsPlayerShadow( entity player )
{
	if ( !IsValid( player ) )
		return false

	if ( player in file.isShadowPlayer && file.isShadowPlayer[ player ] )
		return true

	return player.GetPlayerNetBool( "isPlayerShadowForm" )
}

void function ShadowMode_OnPlayerDamaged( entity victim, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( !IsValid( attacker ) || !attacker.IsPlayer() )
		return

	// Shadows deal heavy melee claw damage (authentic Shadow Royale / ShadowFall 50-65 dmg)
	if ( ShadowMode_IsPlayerShadow( attacker ) )
	{
		int sourceId = DamageInfo_GetDamageSourceIdentifier( damageInfo )
		bool isMelee = ( ( DamageInfo_GetCustomDamageType( damageInfo ) & DF_MELEE ) != 0 )
			|| sourceId == eDamageSourceId.melee_pilot_emptyhanded
			|| sourceId == eDamageSourceId.melee_shadowsquad_hands
			|| sourceId == eDamageSourceId.mp_weapon_shadow_squad_hands_primary
		if ( isMelee )
		{
			float curDmg = DamageInfo_GetDamage( damageInfo )
			DamageInfo_SetDamage( damageInfo, curDmg + SHADOW_MELEE_BONUS_DAMAGE )
		}
	}
}

void function ShadowMode_TransformIntoShadow( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return

	file.isShadowPlayer[ player ] <- true
	player.SetPlayerNetBool( "isPlayerShadowForm", true )

	// Strip all weapons & armor -> equip Shadow Claws + Jumpkit (double jump & wallrun)
	foreach ( entity wpn in SURVIVAL_GetPrimaryWeapons( player ) )
	{
		if ( IsValid( wpn ) )
			player.TakeWeaponByEntNow( wpn )
	}

	Inventory_SetPlayerEquipment( player, "", "armor" )
	Inventory_SetPlayerEquipment( player, "", "helmet" )
	Inventory_SetPlayerEquipment( player, "", "incapshield" )

	player.SetMaxHealth( SHADOW_MAX_HEALTH )
	player.SetHealth( SHADOW_MAX_HEALTH )
	player.SetShieldHealthMax( 0 )
	player.SetShieldHealth( 0 )

	// Apply Shadow skin if available on the Legend model
	int shadowSkin = player.GetSkinIndexByName( "ShadowSqaud" )
	if ( shadowSkin >= 0 )
		player.SetSkin( shadowSkin )

	// Give Shadow Claws
	player.GiveWeapon( "mp_weapon_shadow_squad_hands_primary", WEAPON_INVENTORY_SLOT_PRIMARY_0, [] )
	player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, WEAPON_INVENTORY_SLOT_PRIMARY_0 )

	// Grant Shadow mobility speed boost
	StatusEffect_AddEndless( player, eStatusEffect.speed_boost, 0.30 )

	// Trigger authentic S3 client ShadowForm VFX/SFX
	foreach ( entity other in GetPlayerArray() )
		Remote_CallFunction_NonReplay( other, "ServerCallback_ShadowClientEffectsEnable", player, true )
}

array<entity> function ShadowRoyale_GetLivingLegendsOnTeam( int team, entity excludePlayer = null )
{
	array<entity> result
	foreach ( entity member in GetPlayerArrayOfTeam_Alive( team ) )
	{
		if ( member == excludePlayer )
			continue

		if ( !ShadowMode_IsPlayerShadow( member ) )
			result.append( member )
	}
	return result
}

bool function ShadowMode_OnPlayerKilledIntercept( entity victim, entity attacker, var damageInfo )
{
	if ( !IsValid( victim ) || !victim.IsPlayer() )
		return false

	if ( IsShadowRoyaleMode() )
		return ShadowRoyale_HandlePlayerKilled( victim, attacker, damageInfo )

	if ( IsFallLTM() )
		return ShadowFall_HandlePlayerKilled( victim, attacker, damageInfo )

	return false
}

//---------------------------------------------------------
// Shadow Royale (Squad-Based S21 Rules)
//---------------------------------------------------------
bool function ShadowRoyale_HandlePlayerKilled( entity victim, entity attacker, var damageInfo )
{
	int team = victim.GetTeam()
	bool wasShadow = ShadowMode_IsPlayerShadow( victim )

	// Drop deathbox only if victim died as a living Legend
	if ( !wasShadow )
		CreateSurvivalDeathBoxForPlayer( victim, attacker, damageInfo )

	array<entity> livingLegends = ShadowRoyale_GetLivingLegendsOnTeam( team, victim )

	if ( livingLegends.len() == 0 )
	{
		// Last living Legend on this squad died -> eliminate all Shadows on this squad too!
		foreach ( entity member in GetPlayerArrayOfTeam_Alive( team ) )
		{
			if ( member != victim && ShadowMode_IsPlayerShadow( member ) )
				member.Die( attacker, attacker, { damageSourceId = eDamageSourceId.bleedout } )
		}
		return false
	}

	// Warn the last remaining living Legend
	if ( livingLegends.len() == 1 && !wasShadow )
		LTM_SendAnnouncementToPlayer( livingLegends[0], eLTMAnnounce.SR_SQUAD_LAST_LEGEND )

	// Respawn victim from the sky as a Shadow protecting their living Legend(s)!
	vector anchorOrigin = livingLegends[0].GetOrigin()
	thread ShadowMode_RespawnAsShadow_Thread( victim, anchorOrigin, team )
	return true
}

//---------------------------------------------------------
// ShadowFall (Classic Solo -> Top-10 Evac Ship Extraction)
//---------------------------------------------------------
bool function ShadowFall_HandlePlayerKilled( entity victim, entity attacker, var damageInfo )
{
	bool wasShadow = ShadowMode_IsPlayerShadow( victim )
	vector deathPos = victim.GetOrigin()

	if ( !wasShadow )
		CreateSurvivalDeathBoxForPlayer( victim, attacker, damageInfo )

	// Check how many living Legends remain
	array<entity> livingLegends
	foreach ( entity p in GetPlayerArray_AliveConnected() )
	{
		if ( p != victim && !ShadowMode_IsPlayerShadow( p ) )
			livingLegends.append( p )
	}

	int finalLegendThreshold = GetCurrentPlaylistVarInt( "shadowfall_final_legends", 10 )

	if ( livingLegends.len() == 0 )
	{
		// Shadows win!
		level.nv.winningTeam = SHADOWFALL_TEAM_SHADOWS
		SetServerVar( "winningTeam", SHADOWFALL_TEAM_SHADOWS )
		foreach ( entity p in GetPlayerArray() )
			Remote_CallFunction_NonReplay( p, "ServerCallback_ModeShadowSquad_AnnouncementSplash", eShadowSquadMessage.END_LEGENDS_KILLED, 5.0 )

		SetGameState( eGameState.WinnerDetermined )
		return true
	}

	if ( !file.evacSequenceStarted && livingLegends.len() <= finalLegendThreshold )
	{
		file.evacSequenceStarted = true
		thread ShadowFall_StartEvacPhase_Thread( livingLegends )
	}

	// Respawn victim onto unified Shadow Team
	thread ShadowMode_RespawnAsShadow_Thread( victim, deathPos, SHADOWFALL_TEAM_SHADOWS )
	return true
}

void function ShadowFall_StartEvacPhase_Thread( array<entity> livingLegends )
{
	// Ally all remaining living Legends onto the unified Legend Team
	foreach ( entity legend in livingLegends )
	{
		if ( IsValid( legend ) && IsAlive( legend ) )
			SetTeam( legend, SHADOWFALL_TEAM_LEGENDS )
	}

	LTM_BroadcastAnnouncement( eLTMAnnounce.SR_EVAC_INCOMING )

	vector evacPos = SURVIVAL_GetCurrentDeathFieldStage() >= 0 ? SURVIVAL_GetSafeZoneCenter() : < 0, 0, 0 >
	evacPos.z = Survival_GetMapFloorZ( evacPos ) + 64.0

	// Use our S21-backported sh_evac_ship.nut sequence!
	entity evacShip = CreateEvacShipSequence(
		evacPos,
		< 0, RandomFloat( 360.0 ), 0 >,
		256.0,
		SHADOWFALL_TEAM_LEGENDS,
		30.0,
		20.0
	)

	AddEntityCallback_OnEvacShipArrived( evacShip, void function( entity ship )
	{
		LTM_BroadcastAnnouncement( eLTMAnnounce.SR_EVAC_ARRIVED )
	} )

	AddEntityCallback_OnEvacShipDeparted( evacShip, void function( entity ship )
	{
		if ( GetGameState() != eGameState.Playing )
			return

		array<entity> passengers = GetEvacShipPassengers( ship )
		if ( passengers.len() > 0 )
		{
			level.nv.winningTeam = SHADOWFALL_TEAM_LEGENDS
			SetServerVar( "winningTeam", SHADOWFALL_TEAM_LEGENDS )
			foreach ( entity p in GetPlayerArray() )
				Remote_CallFunction_NonReplay( p, "ServerCallback_ModeShadowSquad_AnnouncementSplash", eShadowSquadMessage.END_LEGENDS_ESCAPED, 5.0 )
		}
		else
		{
			level.nv.winningTeam = SHADOWFALL_TEAM_SHADOWS
			SetServerVar( "winningTeam", SHADOWFALL_TEAM_SHADOWS )
			foreach ( entity p in GetPlayerArray() )
				Remote_CallFunction_NonReplay( p, "ServerCallback_ModeShadowSquad_AnnouncementSplash", eShadowSquadMessage.END_LEGENDS_FAILED_TO_ESCAPE, 5.0 )
		}

		SetGameState( eGameState.WinnerDetermined )
	} )
}

void function ShadowMode_RespawnAsShadow_Thread( entity player, vector anchorOrigin, int targetTeam )
{
	if ( !IsValid( player ) )
		return

	player.EndSignal( "OnDestroy" )
	wait SHADOW_RESPAWN_DELAY

	if ( !IsValid( player ) || GetGameState() != eGameState.Playing )
		return

	// In Shadow Royale, verify at least one living Legend is still alive before respawning
	if ( IsShadowRoyaleMode() && ShadowRoyale_GetLivingLegendsOnTeam( targetTeam ).len() == 0 )
		return

	if ( player.GetTeam() != targetTeam )
		SetTeam( player, targetTeam )

	vector skyOrigin = LTM_FindSafeSkydiveOrigin( anchorOrigin )
	DecideRespawnPlayer( player, false )
	ClearPlayerEliminated( player )
	player.SetOrigin( skyOrigin )
	player.SetAngles( < 20, RandomFloat( 360.0 ), 0 > )

	ShadowMode_TransformIntoShadow( player )
	LTM_SendAnnouncementToPlayer( player, eLTMAnnounce.SR_RESPAWN_AS_SHADOW )
	thread PlayerSkydiveFromCurrentPosition( player )
}
#endif // SERVER
