//=========================================================
//	sh_gamemode_ltm_modifiers.nut
//	Season 21 Survival LTM Modifiers backported for Skyhook:
//	- Solos (Free Skydive Respawn Token before Ring 4)
//	- Hardcore Royale (Minimal HUD, lethal ring, Lv1 armor cap)
//	- Three Strikes (3 squad strikes, invulnerable downed, fast revives, full-loadout sky respawn)
//	- Heatwave (Periodic solar heatwaves, roof-trace shelter, sliding/phase cooling)
//	- Airdrop Escalation (Multi-pod care package waves across rings)
//	- Straight Shot / Turbo (Fast drop, starter kit, auto-grab banners)
//=========================================================

global function Sh_LTMModifiers_Init
global function Sh_LTMModifiers_RegisterNetworking

global function IsSolosLTM
global function IsHardcoreLTM
global function IsStrikeoutLTM
global function IsHeatwaveLTM
global function IsAirdropExtraLTM
global function IsTurboLTM

#if SERVER
global function LTM_BroadcastAnnouncement
global function LTM_SendAnnouncementToPlayer
global function LTM_FindSafeSkydiveOrigin
#endif

#if CLIENT
global function ServerCallback_LTM_Announcement
#endif

global enum eLTMAnnounce
{
	SOLOS_TOKEN_USED,
	SOLOS_TOKENS_EXPIRED,
	STRIKEOUT_STRIKE_LOST,
	STRIKEOUT_FINAL_STRIKE,
	STRIKEOUT_STRIKES_EXPIRED,
	HEATWAVE_WARNING,
	HEATWAVE_ACTIVE,
	HEATWAVE_OVER,
	AIRDROP_ESCALATION_WAVE,
	TURBO_BANNER_AUTOGRAB,
	HARDCORE_START,

	// Winter Express
	WE_ROUND_START,
	WE_OBJECTIVE_UNLOCKED,
	WE_CAPTURING,
	WE_CONTESTED,
	WE_ROUND_CAPTURED,
	WE_ROUND_ELIMINATION,
	WE_ROUND_DRAW,
	WE_MATCH_POINT,
	WE_LOADOUT_CHANGED,

	// Shadow Royale
	SR_MODE_INTRO,
	SR_RESPAWN_AS_SHADOW,
	SR_SQUAD_LAST_LEGEND,
	SR_EVAC_INCOMING,
	SR_EVAC_ARRIVED,

	_count
}

#if SERVER
global struct SavedPlayerWeaponData
{
	string weaponName = ""
	array<string> mods
	int slot = 0
}

global struct SavedPlayerLoadout
{
	array<SavedPlayerWeaponData> weapons
	string armorRef = ""
	string helmetRef = ""
	string backpackRef = ""
	string incapshieldRef = ""
}

global struct BotModeObjective
{
	bool valid = false
	vector targetPos = <0, 0, 0>
	int goalType = 9
	float duration = 2.0
	int extraButtons = 0
	string label = ""
	bool meleeOnly = false
}

const float HEATWAVE_TRACE_HEIGHT = 1800.0
const float HEATWAVE_SKYDIVE_HEIGHT = 11000.0
const string HEATWAVE_DMG_SFX = "flesh_thermite_burn_1p"
#endif

struct
{
	#if SERVER
		// Solos
		table<entity, bool> solosHasRespawnToken
		bool solosTokensExpired = false

		// Three Strikes
		table<int, int> strikeoutTeamStrikes
		table<int, bool> strikeoutTeamRespawning
		table<entity, SavedPlayerLoadout> savedLoadouts
		bool strikeoutExpired = false

		// Heatwave
		bool heatwaveActive = false
	#endif
} file


//=========================================================
// Mode Predicates
//=========================================================

bool function IsSolosLTM()
{
	return GetCurrentPlaylistVarBool( "survival_solos_enabled", false )
}

bool function IsHardcoreLTM()
{
	return GetCurrentPlaylistVarBool( "survival_hardcore_enabled", false )
}

bool function IsStrikeoutLTM()
{
	return GetCurrentPlaylistVarBool( "survival_strikeout_enabled", false )
}

bool function IsHeatwaveLTM()
{
	return GetCurrentPlaylistVarBool( "survival_heatwave_enabled", false )
}

bool function IsAirdropExtraLTM()
{
	return GetCurrentPlaylistVarBool( "survival_airdropextra_enabled", false )
}

bool function IsTurboLTM()
{
	return GetCurrentPlaylistVarBool( "survival_turbo_enabled", false )
}


//=========================================================
// Networking & Init
//=========================================================

void function Sh_LTMModifiers_RegisterNetworking()
{
	Remote_RegisterClientFunction( "ServerCallback_LTM_Announcement", "int", 0, eLTMAnnounce._count, "int", -1, 1000, "int", -1, 1000 )
}

void function Sh_LTMModifiers_Init()
{
	#if SERVER
		if ( IsSolosLTM() )
			Solos_ServerInit()

		if ( IsHardcoreLTM() )
			Hardcore_ServerInit()

		if ( IsStrikeoutLTM() )
			Strikeout_ServerInit()

		if ( IsHeatwaveLTM() )
			Heatwave_ServerInit()

		if ( IsAirdropExtraLTM() )
			AirdropExtra_ServerInit()

		if ( IsTurboLTM() )
			Turbo_ServerInit()
	#endif

	#if CLIENT
		if ( IsHardcoreLTM() )
			AddCallback_GameStateEnter( eGameState.Playing, Hardcore_ClientOnPlaying )
	#endif
}


//=========================================================
// Shared Announcement Helpers
//=========================================================

#if SERVER
void function LTM_SendAnnouncementToPlayer( entity player, int announceId, int arg1 = 0, int arg2 = 0 )
{
	if ( !IsValid( player ) || !player.IsPlayer() )
		return

	Remote_CallFunction_NonReplay( player, "ServerCallback_LTM_Announcement", announceId, arg1, arg2 )
}

void function LTM_BroadcastAnnouncement( int announceId, int arg1 = 0, int arg2 = 0 )
{
	foreach ( entity player in GetPlayerArray() )
		LTM_SendAnnouncementToPlayer( player, announceId, arg1, arg2 )
}

vector function LTM_FindSafeSkydiveOrigin( vector preferredOrigin )
{
	vector center = preferredOrigin
	float radius = 2000.0

	if ( SURVIVAL_GetCurrentDeathFieldStage() >= 0 )
	{
		center = SURVIVAL_GetSafeZoneCenter()
		float safeRadius = SURVIVAL_GetSafeZoneRadius()
		if ( Distance2D( preferredOrigin, center ) < max( 500.0, safeRadius * 0.75 ) )
		{
			center = preferredOrigin
			radius = min( 1800.0, safeRadius * 0.35 )
		}
		else
		{
			radius = min( 2500.0, safeRadius * 0.45 )
		}
	}

	float angle = RandomFloat( 2.0 * PI )
	float dist = RandomFloat( radius )
	vector pos = < center.x + cos( angle ) * dist, center.y + sin( angle ) * dist, 0.0 >
	float floorZ = Survival_GetMapFloorZ( pos )
	pos.z = max( floorZ + 6500.0, 7500.0 )
	return pos
}
#endif // SERVER


#if CLIENT
void function ServerCallback_LTM_Announcement( int announceId, int arg1, int arg2 )
{
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) )
		return

	string title = ""
	string subText = ""
	vector color = <1.0, 0.85, 0.25>
	float duration = 4.0

	switch ( announceId )
	{
		case eLTMAnnounce.SOLOS_TOKEN_USED:
			title = "RESPAWN TOKEN ACTIVATED"
			subText = "Redeploying from the sky — this is your final life!"
			color = <0.35, 0.85, 1.0>
			break

		case eLTMAnnounce.SOLOS_TOKENS_EXPIRED:
			title = "RESPAWN TOKENS EXPIRED"
			subText = "Final rings — eliminations are now permanent"
			color = <1.0, 0.35, 0.25>
			break

		case eLTMAnnounce.STRIKEOUT_STRIKE_LOST:
			title = "STRIKE LOST — REDEPLOYING SQUAD"
			subText = format( "%i strikes remaining — gear preserved", arg1 )
			color = <1.0, 0.65, 0.15>
			break

		case eLTMAnnounce.STRIKEOUT_FINAL_STRIKE:
			title = "FINAL STRIKE — LAST CHANCE"
			subText = "0 strikes remaining — next squad wipe is elimination!"
			color = <1.0, 0.25, 0.2>
			duration = 5.0
			break

		case eLTMAnnounce.STRIKEOUT_STRIKES_EXPIRED:
			title = "FINAL RING — STRIKES DISABLED"
			subText = "All remaining eliminations are now permanent"
			color = <1.0, 0.25, 0.2>
			break

		case eLTMAnnounce.HEATWAVE_WARNING:
			title = "SOLAR HEATWAVE INCOMING"
			subText = format( "Seek shelter indoors in %i seconds!", arg1 )
			color = <1.0, 0.65, 0.15>
			break

		case eLTMAnnounce.HEATWAVE_ACTIVE:
			title = "HEATWAVE ACTIVE"
			subText = "Stay indoors, under cover, or slide to avoid sun damage!"
			color = <1.0, 0.25, 0.1>
			duration = 5.0
			break

		case eLTMAnnounce.HEATWAVE_OVER:
			title = "HEATWAVE SUBSIDED"
			subText = "Safe to move outdoors"
			color = <0.4, 0.9, 0.55>
			duration = 3.0
			break

		case eLTMAnnounce.AIRDROP_ESCALATION_WAVE:
			title = "AIRDROP ESCALATION"
			subText = format( "%i Care Packages inbound across the arena!", arg1 )
			color = <0.35, 0.75, 1.0>
			break

		case eLTMAnnounce.TURBO_BANNER_AUTOGRAB:
			title = "BANNER AUTO-RECOVERED"
			subText = "Bring your teammate's banner to any Respawn Beacon"
			color = <0.35, 0.9, 0.6>
			duration = 3.5
			break

		case eLTMAnnounce.HARDCORE_START:
			title = "HARDCORE ROYALE"
			subText = "No minimap • Lv1 Armor Cap • Lethal Ring"
			color = <1.0, 0.25, 0.2>
			duration = 5.0
			break

		// Winter Express
		case eLTMAnnounce.WE_ROUND_START:
			title = format( "ROUND %i — BOARD THE EXPRESS", arg1 )
			subText = "Eliminate rivals or capture the train to score (First to 3)"
			color = <0.45, 0.85, 1.0>
			duration = 4.5
			break

		case eLTMAnnounce.WE_OBJECTIVE_UNLOCKED:
			title = "TRAIN STOPPED — CAPTURE ACTIVE"
			subText = "Hold the Winter Express uncontested to win the round!"
			color = <0.35, 0.95, 0.65>
			break

		case eLTMAnnounce.WE_CAPTURING:
			title = format( "CAPTURING TRAIN (%i%%)", arg1 )
			subText = "Hold the cars to secure the point"
			color = <0.35, 0.95, 0.65>
			duration = 2.0
			break

		case eLTMAnnounce.WE_CONTESTED:
			title = "TRAIN CONTESTED"
			subText = "Clear enemy squads from the train!"
			color = <1.0, 0.55, 0.15>
			duration = 2.0
			break

		case eLTMAnnounce.WE_ROUND_CAPTURED:
			title = format( "SQUAD %i CAPTURED THE TRAIN!", arg1 )
			subText = format( "Score: %i / %i", arg2, GetCurrentPlaylistVarInt( "winterexpress_score_limit", 3 ) )
			color = <0.45, 0.95, 0.45>
			duration = 5.0
			break

		case eLTMAnnounce.WE_ROUND_ELIMINATION:
			title = format( "SQUAD %i WON BY ELIMINATION!", arg1 )
			subText = format( "Score: %i / %i", arg2, GetCurrentPlaylistVarInt( "winterexpress_score_limit", 3 ) )
			color = <1.0, 0.8, 0.25>
			duration = 5.0
			break

		case eLTMAnnounce.WE_ROUND_DRAW:
			title = "ROUND DRAW"
			subText = "No squad secured the train — advancing to next station"
			color = <0.8, 0.8, 0.8>
			duration = 4.0
			break

		case eLTMAnnounce.WE_MATCH_POINT:
			title = format( "MATCH POINT — SQUAD %i", arg1 )
			subText = "One more capture wins the Winter Express!"
			color = <1.0, 0.35, 0.2>
			duration = 4.5
			break

		case eLTMAnnounce.WE_LOADOUT_CHANGED:
			title = format( "LOADOUT CLASS %i SELECTED", arg1 )
			subText = "Applies immediately or on next round spawn"
			color = <0.45, 0.85, 1.0>
			duration = 3.0
			break

		// Shadow Royale
		case eLTMAnnounce.SR_MODE_INTRO:
			title = "SHADOW ROYALE"
			subText = "Fallen teammates return as Shadows while a living Legend survives!"
			color = <0.85, 0.25, 0.15>
			duration = 5.5
			break

		case eLTMAnnounce.SR_RESPAWN_AS_SHADOW:
			title = "YOU HAVE RISEN AS A SHADOW"
			subText = "Wallrun, double jump & protect your living Legend!"
			color = <1.0, 0.3, 0.15>
			duration = 4.5
			break

		case eLTMAnnounce.SR_SQUAD_LAST_LEGEND:
			title = "LAST LIVING LEGEND IN SQUAD"
			subText = "Stay alive so your Shadow teammates keep respawning!"
			color = <1.0, 0.6, 0.15>
			duration = 4.0
			break

		case eLTMAnnounce.SR_EVAC_INCOMING:
			title = "FINAL LEGENDS — EVAC SHIP INBOUND"
			subText = "Reach the extraction zone and survive the Shadows!"
			color = <0.35, 0.85, 1.0>
			duration = 5.0
			break

		case eLTMAnnounce.SR_EVAC_ARRIVED:
			title = "EVAC SHIP HAS LANDED"
			subText = "Board the ship to escape!"
			color = <0.35, 1.0, 0.55>
			duration = 5.0
			break

		default:
			return
	}

	AnnouncementMessageSweep( player, title, subText, color, $"", SFX_HUD_ANNOUNCE_QUICK, duration )
}
#endif // CLIENT


//=========================================================
// 1. SOLOS LTM (S21 Free Skydive Respawn Token)
//=========================================================

#if SERVER
void function Solos_ServerInit()
{
	AddCallback_OnClientConnected( Solos_OnClientConnected )
	AddCallback_GameStateEnter( eGameState.Playing, Solos_OnPlaying )
	Survival_SetPlayerKilledIntercept( Solos_OnPlayerKilledIntercept )
}

void function Solos_OnClientConnected( entity player )
{
	file.solosHasRespawnToken[ player ] <- true
}

void function Solos_OnPlaying()
{
	foreach ( entity player in GetPlayerArray() )
		file.solosHasRespawnToken[ player ] <- true

	thread Solos_MonitorRingCutoff_Thread()
}

void function Solos_MonitorRingCutoff_Thread()
{
	int cutoffStage = GetCurrentPlaylistVarInt( "survival_solos_respawn_cutoff_stage", 3 )

	while ( GetGameState() == eGameState.Playing )
	{
		if ( SURVIVAL_GetCurrentDeathFieldStage() >= cutoffStage )
		{
			file.solosTokensExpired = true
			foreach ( entity player in GetPlayerArray_AliveConnected() )
			{
				if ( player in file.solosHasRespawnToken && file.solosHasRespawnToken[ player ] )
				{
					file.solosHasRespawnToken[ player ] = false
					LTM_SendAnnouncementToPlayer( player, eLTMAnnounce.SOLOS_TOKENS_EXPIRED )
				}
			}
			return
		}
		wait 1.0
	}
}

bool function Solos_OnPlayerKilledIntercept( entity victim, entity attacker, var damageInfo )
{
	if ( file.solosTokensExpired )
		return false

	if ( !( victim in file.solosHasRespawnToken ) || !file.solosHasRespawnToken[ victim ] )
		return false

	// Consume the solo respawn token
	file.solosHasRespawnToken[ victim ] = false
	SavedPlayerLoadout saved = Survival_GetSavedPlayerLoadout( victim )
	vector deathPos = victim.GetOrigin()

	// Still drop a deathbox for the killer if they had loot
	CreateSurvivalDeathBoxForPlayer( victim, attacker, damageInfo )

	thread Solos_RespawnPlayerFromSky_Thread( victim, saved, deathPos )
	return true
}

void function Solos_RespawnPlayerFromSky_Thread( entity player, SavedPlayerLoadout saved, vector deathPos )
{
	if ( !IsValid( player ) )
		return

	player.EndSignal( "OnDestroy" )
	LTM_SendAnnouncementToPlayer( player, eLTMAnnounce.SOLOS_TOKEN_USED )

	wait 3.0

	if ( !IsValid( player ) || GetGameState() != eGameState.Playing )
		return

	vector skyOrigin = LTM_FindSafeSkydiveOrigin( deathPos )
	DecideRespawnPlayer( player, false )
	ClearPlayerEliminated( player )
	player.SetOrigin( skyOrigin )
	player.SetAngles( < 15, RandomFloat( 360.0 ), 0 > )

	// Keep armor/helmet + starter kit (or white armor if none)
	if ( saved.armorRef == "" )
		saved.armorRef = "armor_pickup_lv1"
	if ( saved.helmetRef == "" )
		saved.helmetRef = "helmet_pickup_lv1"

	// Give starter SMG/pistol if weapons were dropped or keep saved weapons
	if ( saved.weapons.len() == 0 )
	{
		SavedPlayerWeaponData starter
		starter.weaponName = "mp_weapon_alternator_smg"
		starter.slot = WEAPON_INVENTORY_SLOT_PRIMARY_0
		saved.weapons.append( starter )
	}

	Survival_RestorePlayerLoadout( player, saved )
	thread PlayerSkydiveFromCurrentPosition( player )
}
#endif // SERVER


//=========================================================
// 2. HARDCORE ROYALE LTM (S21 sh_gamemode_survival_hardcore)
//=========================================================

#if SERVER
void function Hardcore_ServerInit()
{
	AddCallback_GameStateEnter( eGameState.Playing, Hardcore_ServerOnPlaying )
}

void function Hardcore_ServerOnPlaying()
{
	SetServerVar( "minimapState", eMinimapState.Hidden )
	thread Hardcore_MonitorRules_Thread()
}

void function Hardcore_MonitorRules_Thread()
{
	wait 6.0
	LTM_BroadcastAnnouncement( eLTMAnnounce.HARDCORE_START )

	// Enforce Lv1 White Armor cap (authentic S21 Hardcore Royale rule)
	while ( GetGameState() == eGameState.Playing )
	{
		foreach ( entity player in GetPlayerArray_AliveConnected() )
		{
			if ( !IsValid( player ) )
				continue

			int armorTier = EquipmentSlot_GetEquipmentTier( player, "armor" )
			if ( armorTier > 1 )
			{
				int curShield = minint( player.GetShieldHealth(), 50 )
				Inventory_SetPlayerEquipment( player, "armor_pickup_lv1", "armor" )
				player.SetShieldHealth( curShield )
			}

			int helmetTier = EquipmentSlot_GetEquipmentTier( player, "helmet" )
			if ( helmetTier > 1 )
			{
				Inventory_SetPlayerEquipment( player, "helmet_pickup_lv1", "helmet" )
			}
		}
		wait 1.0
	}
}
#endif // SERVER

#if CLIENT
void function Hardcore_ClientOnPlaying()
{
	// Minimap & scorebar hiding are driven by playlist vars + server minimapState
	// Keep crosshair & weapon usability intact while stripping clutter
}
#endif


//=========================================================
// 3. THREE STRIKES LTM (S21 sh_gamemode_strikeout)
//=========================================================

#if SERVER
void function Strikeout_ServerInit()
{
	AddCallback_GameStateEnter( eGameState.Playing, Strikeout_OnPlaying )
	AddDamageCallback( "player", Strikeout_OnPlayerDamaged )
	Survival_SetPlayerKilledIntercept( Strikeout_OnPlayerKilledIntercept )
}

void function Strikeout_OnPlaying()
{
	int maxStrikes = GetCurrentPlaylistVarInt( "strikeout_max_strikes", 3 )
	foreach ( int team in GetTeamsForPlayers( GetPlayerArray() ) )
	{
		file.strikeoutTeamStrikes[ team ] <- maxStrikes
		file.strikeoutTeamRespawning[ team ] <- false
	}

	thread Strikeout_MonitorRingCutoff_Thread()
}

void function Strikeout_MonitorRingCutoff_Thread()
{
	int cutoffStage = GetCurrentPlaylistVarInt( "strikeout_cutoff_stage", 4 )

	while ( GetGameState() == eGameState.Playing )
	{
		if ( SURVIVAL_GetCurrentDeathFieldStage() >= cutoffStage )
		{
			file.strikeoutExpired = true
			LTM_BroadcastAnnouncement( eLTMAnnounce.STRIKEOUT_STRIKES_EXPIRED )
			return
		}
		wait 1.0
	}
}

void function Strikeout_OnPlayerDamaged( entity victim, var damageInfo )
{
	if ( !IsValid( victim ) || !victim.IsPlayer() )
		return

	// Invulnerable while knocked (authentic Three Strikes rule)
	if ( Bleedout_IsBleedingOut( victim ) )
	{
		int sourceId = DamageInfo_GetDamageSourceIdentifier( damageInfo )
		if ( sourceId != eDamageSourceId.deathField && sourceId != eDamageSourceId.outOfBounds && sourceId != eDamageSourceId.bleedout && sourceId != eDamageSourceId.fall )
		{
			DamageInfo_SetDamage( damageInfo, 0 )
		}
	}
}

bool function Strikeout_OnPlayerKilledIntercept( entity victim, entity attacker, var damageInfo )
{
	if ( file.strikeoutExpired )
		return false

	int team = victim.GetTeam()
	if ( !( team in file.strikeoutTeamStrikes ) )
		file.strikeoutTeamStrikes[ team ] <- GetCurrentPlaylistVarInt( "strikeout_max_strikes", 3 )

	// Save the player's loadout right as they die so squad respawn preserves gear
	file.savedLoadouts[ victim ] <- Survival_GetSavedPlayerLoadout( victim )

	if ( file.strikeoutTeamStrikes[ team ] <= 0 )
		return false

	// Check if any teammate is still alive and standing
	array<entity> aliveTeammates = GetPlayerArrayOfTeam_Alive( team )
	aliveTeammates.fastremovebyvalue( victim )

	if ( aliveTeammates.len() > 0 )
	{
		// Team is still fighting; victim spectates until squad wipe triggers strike respawn
		SetPlayerEliminated( victim )
		PlayerStartSpectating( victim, aliveTeammates[0] )
		return true
	}

	// Whole squad is wiped while holding strikes! Consume 1 strike and redeploy entire squad!
	if ( team in file.strikeoutTeamRespawning && file.strikeoutTeamRespawning[ team ] )
		return true

	file.strikeoutTeamRespawning[ team ] <- true
	file.strikeoutTeamStrikes[ team ] -= 1
	int remainingStrikes = file.strikeoutTeamStrikes[ team ]

	thread Strikeout_RespawnSquad_Thread( team, remainingStrikes, victim.GetOrigin() )
	return true
}

void function Strikeout_RespawnSquad_Thread( int team, int remainingStrikes, vector wipeOrigin )
{
	array<entity> squad = GetPlayerArrayOfTeam_Connected( team )
	foreach ( entity member in squad )
	{
		if ( !IsValid( member ) )
			continue

		if ( remainingStrikes > 0 )
			LTM_SendAnnouncementToPlayer( member, eLTMAnnounce.STRIKEOUT_STRIKE_LOST, remainingStrikes )
		else
			LTM_SendAnnouncementToPlayer( member, eLTMAnnounce.STRIKEOUT_FINAL_STRIKE, 0 )
	}

	wait 3.5

	file.strikeoutTeamRespawning[ team ] <- false

	if ( GetGameState() != eGameState.Playing )
		return

	vector skyCenter = LTM_FindSafeSkydiveOrigin( wipeOrigin )
	squad = GetPlayerArrayOfTeam_Connected( team )

	for ( int i = 0; i < squad.len(); i++ )
	{
		entity member = squad[i]
		if ( !IsValid( member ) )
			continue

		if ( !IsAlive( member ) )
			DecideRespawnPlayer( member, false )
		else
			Bleedout_ForceStop( member )

		ClearPlayerEliminated( member )
		member.SetHealth( member.GetMaxHealth() )

		vector offset = < ( i - 1 ) * 120.0, 0.0, 0.0 >
		member.SetOrigin( skyCenter + offset )
		member.SetAngles( < 15, RandomFloat( 360.0 ), 0 > )

		if ( member in file.savedLoadouts )
		{
			Survival_RestorePlayerLoadout( member, file.savedLoadouts[ member ] )
		}
		else
		{
			Inventory_SetPlayerEquipment( member, "armor_pickup_lv1", "armor" )
			member.SetShieldHealth( member.GetShieldHealthMax() )
		}

		thread PlayerSkydiveFromCurrentPosition( member )
	}
}
#endif // SERVER


//=========================================================
// 4. HEATWAVE LTM (S21 sh_gamemode_survival_heatwave)
//=========================================================

#if SERVER
void function Heatwave_ServerInit()
{
	AddCallback_GameStateEnter( eGameState.Playing, Heatwave_OnPlaying )
}

void function Heatwave_OnPlaying()
{
	file.heatwaveActive = false
	thread Heatwave_Cycle_Thread()
}

bool function Heatwave_IsPlayerProtected( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return true

	if ( player.GetPlayerNetBool( "playerInPlane" ) || player.GetPlayerNetBool( "freefallActive" ) )
		return true

	if ( player.IsSliding() || player.IsPhaseShifted() )
		return true

	// Straight-up ceiling/roof shelter trace (authentic S21 Heatwave logic)
	vector startPos = player.GetOrigin() + < 0, 0, 32 >
	TraceResults res = TraceLine( startPos, startPos + < 0, 0, HEATWAVE_TRACE_HEIGHT >, [ player ], TRACE_MASK_PLAYERSOLID_BRUSHONLY, TRACE_COLLISION_GROUP_NONE )
	if ( res.fraction < 1.0 )
		return true

	return false
}

void function Heatwave_Cycle_Thread()
{
	float cooldown = GetCurrentPlaylistVarFloat( "survival_heatwave_timer", 90.0 )
	float duration = GetCurrentPlaylistVarFloat( "survival_heatwave_duration", 25.0 )
	float warningTime = 10.0

	// Initial grace period after plane drop
	wait 45.0

	while ( GetGameState() == eGameState.Playing )
	{
		float waitBeforeWarn = max( 5.0, cooldown - warningTime )
		wait waitBeforeWarn

		if ( GetGameState() != eGameState.Playing )
			return

		LTM_BroadcastAnnouncement( eLTMAnnounce.HEATWAVE_WARNING, int( warningTime ) )
		wait warningTime

		if ( GetGameState() != eGameState.Playing )
			return

		// Activate Heatwave
		file.heatwaveActive = true
		LTM_BroadcastAnnouncement( eLTMAnnounce.HEATWAVE_ACTIVE )

		float endTime = Time() + duration
		float tickRate = GetCurrentPlaylistVarFloat( "survival_heatwave_damage_tick", 0.75 )
		float dmgPercent = GetCurrentPlaylistVarFloat( "survival_heatwave_damage_percent", 0.05 )

		while ( Time() < endTime && GetGameState() == eGameState.Playing )
		{
			foreach ( entity player in GetPlayerArray_AliveConnected() )
			{
				if ( Heatwave_IsPlayerProtected( player ) )
					continue

				float mult = Bleedout_IsBleedingOut( player ) ? 0.5 : 1.0
				float dmg = max( 1.0, dmgPercent * float( player.GetMaxHealth() ) * mult )

				player.TakeDamage( dmg, null, null, { scriptType = DF_BYPASS_SHIELD | DF_DOOMED_HEALTH_LOSS, damageSourceId = eDamageSourceId.deathField } )
				EmitSoundOnEntityOnlyToPlayer( player, player, HEATWAVE_DMG_SFX )
			}

			wait min( tickRate, max( 0.1, endTime - Time() ) )
		}

		file.heatwaveActive = false
		if ( GetGameState() == eGameState.Playing )
			LTM_BroadcastAnnouncement( eLTMAnnounce.HEATWAVE_OVER )
	}
}
#endif // SERVER


//=========================================================
// 5. AIRDROP ESCALATION LTM (S21 sh_gamemode_airdropextra)
//=========================================================

#if SERVER
void function AirdropExtra_ServerInit()
{
	AddCallback_GameStateEnter( eGameState.Playing, AirdropExtra_OnPlaying )
}

void function AirdropExtra_OnPlaying()
{
	thread AirdropExtra_Escalation_Thread()
}

void function AirdropExtra_Escalation_Thread()
{
	wait 20.0

	// Opening multi-pod escalation wave
	int introCount = GetCurrentPlaylistVarInt( "airdropextra_intro_count", 4 )
	AirdropExtra_SpawnWave( introCount, [ "care_package_1_L", "care_package_1_R", "care_package_1_C" ] )

	int lastStage = SURVIVAL_GetCurrentDeathFieldStage()
	while ( GetGameState() == eGameState.Playing )
	{
		int stage = SURVIVAL_GetCurrentDeathFieldStage()
		if ( stage > lastStage && stage <= 4 )
		{
			lastStage = stage
			int waveCount = maxint( 2, 5 - stage )
			array<string> contents = [ "care_package_2_L", "care_package_2_R", "care_package_2_C" ]
			if ( stage >= 2 )
				contents = [ "care_package_3_L", "care_package_3_R", "care_package_3_C" ]

			AirdropExtra_SpawnWave( waveCount, contents )
		}
		wait 2.0
	}
}

void function AirdropExtra_SpawnWave( int count, array<string> contents )
{
	vector center = SURVIVAL_GetCurrentDeathFieldStage() >= 0 ? SURVIVAL_GetSafeZoneCenter() : <0, 0, 0>
	float radius = SURVIVAL_GetCurrentDeathFieldStage() >= 0 ? SURVIVAL_GetSafeZoneRadius() : 18000.0
	array<vector> usedPoints

	int spawned = 0
	for ( int i = 0; i < count; i++ )
	{
		for ( int attempt = 0; attempt < 20; attempt++ )
		{
			Point pt = FindRandomAirdropDropPoint( AIRDROP_ANGLE_DEVIATION, center, radius, usedPoints )
			if ( VerifyAirdropPoint( pt.origin, pt.angles.y ) )
			{
				usedPoints.append( pt.origin )
				entity fx = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( DROPPOD_SPAWN_FX ), pt.origin, pt.angles )
				Survival_OnAirdropLaunched( fx, pt.origin )
				thread AirdropItems( pt.origin, pt.angles, contents, fx, "droppod_loot_drop", null, 0, "" )
				spawned++
				break
			}
		}
		wait 1.5
	}

	if ( spawned > 0 )
	{
		AddSurvivalCommentaryEvent( eSurvivalEventType.CARE_PACKAGE_DROPPING )
		LTM_BroadcastAnnouncement( eLTMAnnounce.AIRDROP_ESCALATION_WAVE, spawned )
	}
}
#endif // SERVER


//=========================================================
// 6. STRAIGHT SHOT / TURBO LTM (S21 sh_gamemode_turbo)
//=========================================================

#if SERVER
void function Turbo_ServerInit()
{
	AddCallback_GameStateEnter( eGameState.Playing, Turbo_OnPlaying )
	AddCallback_OnDeathBoxSpawned( Turbo_AutoGrabBanners )
}

void function Turbo_OnPlaying()
{
	thread Turbo_GiveStarterKit_Thread()
}

void function Turbo_GiveStarterKit_Thread()
{
	wait 1.5
	array<string> starterWeapons = [ "mp_weapon_alternator_smg", "mp_weapon_r97", "mp_weapon_rspn101", "mp_weapon_vinson", "mp_weapon_wingman" ]

	foreach ( entity player in GetPlayerArray_AliveConnected() )
	{
		if ( !IsValid( player ) )
			continue

		Inventory_SetPlayerEquipment( player, "armor_pickup_lv1", "armor" )
		Inventory_SetPlayerEquipment( player, "helmet_pickup_lv1", "helmet" )
		Inventory_SetPlayerEquipment( player, "incapshield_pickup_lv1", "incapshield" )
		player.SetShieldHealth( player.GetShieldHealthMax() )

		SURVIVAL_AddToPlayerInventory( player, "health_pickup_health_small", 2 )
		SURVIVAL_AddToPlayerInventory( player, "health_pickup_combo_small", 2 )

		if ( GetCurrentPlaylistVarBool( "turbo_starter_weapon", true ) )
		{
			string wpnRef = starterWeapons.getrandom()
			entity wpn = player.GiveWeapon( wpnRef, WEAPON_INVENTORY_SLOT_PRIMARY_0, [ "optic_cq_hcog_classic" ] )
			if ( IsValid( wpn ) )
			{
				string ammoType = AmmoType_GetRefFromIndex( wpn.GetWeaponAmmoPoolType() )
				if ( ammoType != "" && SURVIVAL_Loot_IsRefValid( ammoType ) )
					SURVIVAL_AddToPlayerInventory( player, ammoType, 60 )
			}
		}
	}
}

void function Turbo_AutoGrabBanners( entity deathBox, entity attacker, int damageSourceId )
{
	if ( !IsValid( deathBox ) )
		return

	entity owner = deathBox.GetOwner()
	if ( !IsValid( owner ) || !owner.IsPlayer() )
		return

	array<entity> aliveTeammates = GetPlayerArrayOfTeam_Alive( owner.GetTeam() )
	if ( aliveTeammates.len() == 0 )
		return

	// Auto-collect respawn banner for the living squad (authentic Straight Shot QoL)
	entity collector = aliveTeammates[0]
	if ( IsValid( collector ) )
	{
		owner.SetPlayerNetInt( "respawnStatus", eRespawnStatus.WAITING_FOR_DELIVERY )
		owner.SetPlayerNetTime( "respawnStatusEndTime", 0 )
		owner.SetPlayerNetTime( "respawnBannerPickedUpTime", Time() )
		foreach ( entity mate in aliveTeammates )
			LTM_SendAnnouncementToPlayer( mate, eLTMAnnounce.TURBO_BANNER_AUTOGRAB )
	}
}
#endif // SERVER
