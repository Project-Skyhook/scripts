global function InitGamemodeSelectV2Dialog
global function GamemodeSelectV2_IsEnabled
global function GamemodeSelectV2_UpdateSelectButton
global function GamemodeSelectV2_PlayVideo
global function GamemodeSelectV2_PlaylistIsDefaultSlot
global function Skyhook_GetRotatedMapForPlaylist
global function Skyhook_FormatRotationTimer

const int GM_TAB_PUBLIC = 0
const int GM_TAB_LTM    = 1
const int GM_TAB_ARENAS = 2
const int GM_TAB_CUSTOM = 3

const array<string> GM_EVENT_SIDE_MODES = [ "survival_straight_shot", "shadow_royale" ]
const array<string> GM_HOLIDAY_MODES = [ "winter_express", "survival_april_fools", "freedm_april_fools" ]

const array<string> GM_ARENA_PLAYLISTS = [ "survival_arenas", "survival_arenas_solo", "survival_arenas_duels" ]

struct GmRotationState
{
	string mapKey
	string mapDisplay
	asset  mapAsset
	int    remainingSec
	bool   rotates
	array<string> previewMaps
}

struct GmModeEntry
{
	string playlist
	string title
	string fullLabel
	string mapName
	string meta
	string desc
	asset  mapImage
	int    accentType
}

struct
{
	var menu
	var closeButton
	var frameRui
	var rotationPanel
	var mixEmblem
	var eventEmblem
	table<var, string> cardPlaylists
	string previewPlaylist

	array<var> tabButtons
	array<var> modeCards
	array<var> arenaCards
	array<var> subTiles
	array<var> practiceCards
	array<var> customCards

	int    activeTab = GM_TAB_PUBLIC
	string activeBrSub = "survival"
	string activeMixSub = "freedm_tdm"

	int   videoChannel = -1
	asset currentVideoAsset = $""

	table<var, string> selectButtonPlaylistNameMap
} file

const table<string, asset> GAMEMODE_IMAGE_MAP = {
	play_apex = $"rui/menu/gamemode/play_apex",
	apex_elite = $"rui/menu/gamemode/apex_elite",
	training = $"rui/menu/gamemode/training",
	firing_range = $"rui/menu/gamemode/firing_range",
	generic_01 = $"rui/menu/gamemode/generic_01",
	generic_02 = $"rui/menu/gamemode/generic_02",
	ranked_1 = $"rui/menu/gamemode/ranked_1",
	ranked_2 = $"rui/menu/gamemode/ranked_2",
	solo_iron_crown = $"rui/menu/gamemode/solo_iron_crown",
	duos = $"rui/menu/gamemode/duos",
	worlds_edge = $"rui/menu/gamemode/worlds_edge",
	shotguns_and_snipers = $"rui/menu/gamemode/shotguns_and_snipers",
	shadow_squad = $"rui/menu/gamemode/shadow_squad",
	worlds_edge_after_dark = $"rui/menu/gamemode/shadow_squad",
}

const table<string, asset> GAMEMODE_BINK_MAP = {
	play_apex = $"media/gamemodes/play_apex.bik",
	apex_elite = $"media/gamemodes/apex_elite.bik",
	training = $"media/gamemodes/training.bik",
	generic_01 = $"media/gamemodes/generic_01.bik",
	generic_02 = $"media/gamemodes/generic_02.bik",
	ranked_1 = $"media/gamemodes/ranked_1.bik",
	ranked_2 = $"media/gamemodes/ranked_2.bik",
	solo_iron_crown = $"media/gamemodes/solo_iron_crown.bik",
	duos = $"media/gamemodes/duos.bik",
	worlds_edge = $"media/gamemodes/worlds_edge.bik",
	shotguns_and_snipers = $"media/gamemodes/shotguns_and_snipers.bik",
	shadow_squad = $"media/gamemodes/shadow_squad.bik",
	worlds_edge_after_dark = $"media/gamemodes/wead.bik",
}

// =============================================================================
// GLOBALLY SYNCED STEAM UTC MAP ROTATIONS
// Every SkyHook client reads Steam_GetServerTime() (SteamUtils()->GetServerRealTime())
// so all players worldwide stay locked to the exact same map & countdown!
// =============================================================================
string function Skyhook_FormatRotationTimer( int sec )
{
	if ( sec < 0 ) sec = 0
	int hrs  = sec / 3600
	int mins = (sec % 3600) / 60
	int secs = sec % 60
	if ( hrs > 0 )
		return format( "%dh %02dm", hrs, mins )
	return format( "%dm %02ds", mins, secs )
}

string function Gm_GetDisplayNameForMapKey( string mapKey )
{
	if ( mapKey == "mp_rr_desertlands_64k_x_64k" )    return "World's Edge S3"
	if ( mapKey == "mp_rr_desertlands_64k_x_64k_tt" ) return "World's Edge MV"
	if ( mapKey == "mp_rr_desertlands_mu1" )          return "World's Edge S4"
	if ( mapKey == "mp_rr_desertlands_mu2" )          return "World's Edge S6"
	if ( mapKey == "mp_rr_desertlands_holiday" )      return "World's Edge Holiday"
	if ( mapKey == "mp_rr_desertlands_64k_x_64k_nx" ) return "World's Edge Night"
	if ( mapKey == "mp_rr_canyonlands_64k_x_64k" )    return "Kings Canyon S1"
	if ( mapKey == "mp_rr_canyonlands_mu1" )          return "Kings Canyon S2"
	if ( mapKey == "mp_rr_canyonlands_mu2" )          return "Kings Canyon S5"
	if ( mapKey == "mp_rr_canyonlands_mu1_night" )    return "Kings Canyon Night"
	if ( mapKey == "mp_rr_olympus" )                  return "Olympus"
	if ( mapKey == "mp_rr_olympus_tt" )               return "Olympus Fight Night"
	if ( mapKey == "mp_rr_tropic_island" )            return "Storm Point"
	if ( mapKey == "mp_rr_tropic_island_mu2" )        return "Storm Point (MU2)"
	if ( mapKey == "mp_rr_aqueduct" )                 return "Overflow"
	if ( mapKey == "mp_rr_party_crasher" )            return "Party Crasher"
	if ( mapKey == "mp_rr_arena_phase_runner" )       return "Phase Runner"
	if ( mapKey == "mp_rr_arena_composite" )          return "Drop Off"
	if ( mapKey == "mp_rr_canyonlands_staging" )      return "Firing Range"
	return GetUIMapName( mapKey )
}

GmRotationState function Gm_GetRotationState( string playlistName, bool includePreview = false )
{
	GmRotationState st
	st.rotates = false
	st.remainingSec = 0

	int nowUtc = Steam_GetServerTime()
	if ( nowUtc <= 0 )
		nowUtc = GetUnixTimestamp()

	string p = playlistName.tolower()
	array<string> pool = []
	int durationSec = 3600
	int slotOffset = 0

	if ( p == "survival" || p == "duos" || p == "survival_solos" )
	{
		// Public BR: 60-minute globally synced rotation across 5 classic & modern BR maps
		pool = [
			"mp_rr_desertlands_64k_x_64k",
			"mp_rr_canyonlands_mu1",
			"mp_rr_olympus",
			"mp_rr_desertlands_mu1",
			"mp_rr_canyonlands_mu2"
		]
		durationSec = 3600
	}
	else if ( p == "ranked" )
	{
		// Ranked Leagues: 24-hour daily globally synced rotation
		pool = [
			"mp_rr_desertlands_64k_x_64k",
			"mp_rr_canyonlands_mu1",
			"mp_rr_olympus"
		]
		durationSec = 86400
	}
	else if ( GM_ARENA_PLAYLISTS.contains( p ) )
	{
		pool = GetLobbyMapList( p )
		if ( pool.len() == 0 )
		{
			st.mapKey = ""
			st.mapDisplay = "No maps available"
			st.mapAsset = $"rui/menu/maps/map_not_found_big_icon"
			return st
		}
		durationSec = 900
		slotOffset = GM_ARENA_PLAYLISTS.find( p )
	}
	else if ( p == "freedm_tdm" || p == "freedm_april_fools" || p == "freedm_gungame" || p == "control" )
	{
		// Mixtape: fast 15-minute globally synced Arena rotation (each mode offset so all 3 show distinct live maps!)
		pool = [
			"mp_rr_aqueduct",
			"mp_rr_party_crasher",
			"mp_rr_arena_phase_runner",
			"mp_rr_arena_composite"
		]
		durationSec = 900
		if ( p == "freedm_gungame" ) slotOffset = 1
		else if ( p == "control" )
		{
			pool.remove( 1 )
			slotOffset = 2
		}
	}
	else if ( p == "survival_wildcard" || p == "survival_april_fools" )
	{
		pool = [ "mp_rr_canyonlands_mu1", "mp_rr_desertlands_64k_x_64k" ]
		durationSec = 1800
	}
	else if ( p == "survival_three_strikes" )
	{
		pool = [ "mp_rr_olympus", "mp_rr_desertlands_64k_x_64k", "mp_rr_canyonlands_mu1" ]
		durationSec = 3600
	}
	else if ( p == "survival_straight_shot" )
	{
		pool = [ "mp_rr_canyonlands_mu1", "mp_rr_olympus", "mp_rr_desertlands_64k_x_64k" ]
		durationSec = 3600
	}
	else if ( p == "shadow_royale" || p == "fallltm" || p.find( "shadow" ) >= 0 )
	{
		pool = [ "mp_rr_canyonlands_mu1_night", "mp_rr_desertlands_64k_x_64k_nx" ]
		durationSec = 3600
	}
	else if ( p == "winter_express" )
	{
		st.mapKey = "mp_rr_desertlands_holiday"
		st.mapDisplay = "World's Edge Holiday"
		st.mapAsset = $"rui/menu/skyhook_maps/mp_rr_desertlands_holiday"
		return st
	}
	else if ( p == "survival_training" )
	{
		st.mapKey = "mp_rr_canyonlands_staging"
		st.mapDisplay = "Training Grounds"
		st.mapAsset = $"rui/menu/gamemode/training"
		return st
	}
	else if ( p == "survival_firingrange" )
	{
		st.mapKey = "mp_rr_canyonlands_staging"
		st.mapDisplay = "Firing Range"
		st.mapAsset = $"rui/menu/gamemode/firing_range"
		return st
	}
	else
	{
		st.mapKey = "mp_rr_desertlands_64k_x_64k"
		st.mapDisplay = "World's Edge S3"
		st.mapAsset = $"rui/menu/skyhook_maps/mp_rr_desertlands_64k_x_64k"
		return st
	}

	int slotIdx = ((nowUtc / durationSec) + slotOffset) % pool.len()
	st.mapKey = pool[slotIdx]
	st.mapDisplay = Gm_GetDisplayNameForMapKey( st.mapKey )
	st.mapAsset = GetUIMapAsset( st.mapKey )
	st.remainingSec = durationSec - (nowUtc % durationSec)
	st.rotates = true
	// Sample all four slots with the same clock and pool as the map we launch.
	if ( includePreview && pool.len() > 1 )
	{
		for ( int i = 0; i < 4; i++ )
			st.previewMaps.append( pool[(slotIdx + i) % pool.len()] )
	}
	return st
}

string function Skyhook_GetRotatedMapForPlaylist( string playlistName )
{
	return Gm_GetRotationState( playlistName ).mapKey
}

// Curated authentic artwork per playlist (uses live rotated map art for rotating playlists!)
asset function Gm_GetMapArtForPlaylist( string playlistName )
{
	return Gm_GetRotationState( playlistName ).mapAsset
}

asset function Gm_GetLobbyButtonArt( string playlistName )
{
	string p = playlistName.tolower()
	if ( p == "survival_training" )    return $"rui/menu/gamemode/training"
	if ( p == "survival_firingrange" ) return $"rui/menu/gamemode/firing_range"
	return Gm_GetRotationState( playlistName ).mapAsset
}

asset function Gm_GetLiveRankEmblem()
{
	int rp = 0
	if ( IsConnected() && GetUIPlayer() != null )
		rp = GetPlayerRankScore( GetUIPlayer() )
	if ( rp >= 10000 ) return $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_apex"
	if ( rp >= 7200 )  return $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_diamond"
	if ( rp >= 4800 )  return $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_plat"
	if ( rp >= 2800 )  return $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_gold"
	if ( rp >= 1200 )  return $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_silver"
	return $"rui/gladiator_cards/badges/badge_ranked_s2_rewards_bronze"
}

asset function Gm_GetEmblemForPlaylist( string playlistName )
{
	if ( playlistName == "survival_wildcard" )
		return $"rui/s31/89aca90da52c6ef4"
	if ( playlistName == "freedm_tdm" )
		return $"rui/s31/a8e12252681f7a73"
	if ( playlistName == "freedm_gungame" )
		return $"rui/s31/cbe63eb0ca36d9a4"
	if ( playlistName == "control" )
		return $"rui/s31/db14ec622bd41b8d"
	if ( playlistName == "ranked" )
		return Gm_GetLiveRankEmblem()
	if ( playlistName == "shadow_royale" )
		return $"rui/menu/gamemode_emblem/shadowfall"
	return $""
}

GmModeEntry function Gm_GetModeInfo( string playlistName )
{
	GmModeEntry e
	e.playlist = playlistName
	e.mapImage = Gm_GetMapArtForPlaylist( playlistName )
	e.accentType = 0

	if ( playlistName == "survival" )
	{
		e.title = "PLAY APEX"
		e.fullLabel = "PLAY APEX - TRIOS"
		e.mapName = "World's Edge S3"
		e.meta = "60 PLAYERS  ·  TRIOS"
		e.desc = "Classic Season 3 Battle Royale Trios on World's Edge."
		e.accentType = 0
	}
	else if ( playlistName == "duos" )
	{
		e.title = "PLAY APEX"
		e.fullLabel = "PLAY APEX - DUOS"
		e.mapName = "Kings Canyon S2"
		e.meta = "60 PLAYERS  ·  DUOS"
		e.desc = "Partner up in 2-player squads across 30 teams."
		e.accentType = 0
	}
	else if ( playlistName == "survival_solos" )
	{
		e.title = "PLAY APEX"
		e.fullLabel = "PLAY APEX - SOLOS"
		e.mapName = "Kings Canyon S2"
		e.meta = "SOLO  ·  1 RESPAWN TOKEN"
		e.desc = "Every Legend for themselves with 1 automatic Respawn Token before Ring 4."
		e.accentType = 0
	}
	else if ( playlistName == "ranked" )
	{
		e.title = "RANKED LEAGUES"
		e.fullLabel = "RANKED LEAGUES"
		e.mapName = "World's Edge S3"
		e.meta = "SEASON 3 COMPETITIVE  ·  TRIOS"
		e.desc = "Earn RP through placements and kills to climb to Apex Predator."
		e.accentType = 1
	}
	else if ( playlistName == "freedm_tdm" )
	{
		e.title = "TEAM DEATHMATCH"
		e.fullLabel = "TEAM DEATHMATCH"
		e.mapName = "Overflow / Aqueduct"
		e.meta = "6V6  ·  FIRST TO 50 KILLS"
		e.desc = "Non-stop respawning 6v6 arena combat. First squad to 50 kills wins."
		e.accentType = 2
	}
	else if ( playlistName == "freedm_gungame" )
	{
		e.title = "GUN RUN"
		e.fullLabel = "GUN RUN"
		e.mapName = "Party Crasher"
		e.meta = "25 WEAPONS  ·  MIXTAPE"
		e.desc = "Advance your squad through 25 weapons. Win with the throwing knife."
		e.accentType = 2
	}
	else if ( playlistName == "control" )
	{
		e.title = "CONTROL"
		e.fullLabel = "CONTROL"
		e.mapName = "Phase Runner"
		e.meta = "9V9  ·  HOLD THREE ZONES"
		e.desc = "Capture zones to score. Hold all three to start a lockout."
		e.accentType = 2
	}
	else if ( playlistName == "survival_april_fools" || playlistName == "freedm_april_fools" )
	{
		bool tdm = playlistName == "freedm_april_fools"
		e.title = tdm ? "APRIL FOOLS TDM" : "APRIL FOOLS BR"
		e.fullLabel = e.title
		e.meta = tdm ? "6V6" : "TRIOS"
		e.desc = GetPlaylistVarString( playlistName, "description", "" )
		e.accentType = 3
	}
	else if ( playlistName == "survival_wildcard" )
	{
		e.title = "WILDCARD"
		e.fullLabel = "WILDCARD"
		e.meta = "30 PLAYERS  ·  TRIOS"
		e.desc = "Craft Wild Cards, collect EVO orbs and redeploy while a squadmate survives."
		e.accentType = 3
	}
	else if ( playlistName == "survival_three_strikes" )
	{
		e.title = "THREE STRIKES"
		e.fullLabel = "THREE STRIKES"
		e.mapName = "Olympus"
		e.meta = "3 SQUAD STRIKES  ·  FAST REVIVES"
		e.desc = "Downed Legends are invulnerable; wiped squads redeploy with their gear."
		e.accentType = 3
	}
	else if ( playlistName == "survival_straight_shot" )
	{
		e.title = "STRAIGHT SHOT"
		e.fullLabel = "STRAIGHT SHOT"
		e.mapName = "Kings Canyon S2"
		e.meta = "30 PLAYERS  ·  RAPID RINGS"
		e.desc = "Fast-paced Battle Royale with starter weapons and instant drops."
		e.accentType = 3
	}
	else if ( playlistName == "winter_express" )
	{
		e.title = "WINTER EXPRESS"
		e.fullLabel = "WINTER EXPRESS"
		e.mapName = "World's Edge Holiday"
		e.meta = "3 SQUADS  ·  TRAIN CAPTURE"
		e.desc = "Battle for control of the Holiday Train. First squad to 3 captures wins!"
		e.accentType = 0
	}
	else if ( playlistName == "shadow_royale" )
	{
		e.title = "SHADOW ROYALE"
		e.fullLabel = "SHADOW ROYALE"
		e.mapName = "Kings Canyon Night"
		e.meta = "TRIOS  ·  SHADOW RESPAWNS"
		e.desc = "Fallen squadmates return as wall-running Shadows while a Legend lives."
		e.accentType = 2
	}
	else if ( GM_ARENA_PLAYLISTS.contains( playlistName ) )
	{
		if ( playlistName == "survival_arenas_duels" )
		{
			e.title = "ARENA DUELS"
			e.meta = "1V1  ·  MATCHED LOADOUTS"
			e.desc = "Face a new opponent each round with the same weapons."
			e.accentType = 4
		}
		else
		{
			bool solo = playlistName == "survival_arenas_solo"
			e.title = solo ? "ARENAS 1V1" : "ARENAS 3V3"
			e.meta = solo ? "1V1  ·  BUY PHASE" : "3V3  ·  BUY PHASE"
			e.desc = "Buy weapons and abilities before each round."
			e.accentType = solo ? 1 : 5
		}
		e.fullLabel = e.title
	}
	else if ( playlistName == "survival_firingrange" )
	{
		e.title = "FIRING RANGE"
		e.fullLabel = "FIRING RANGE"
		e.mapName = "Firing Range"
		e.meta = "SOLO OR FULL PARTY"
		e.desc = "Solo sandbox or brings your entire Steam party with you."
		e.accentType = 5
	}
	else if ( playlistName == "survival_training" )
	{
		e.title = "TRAINING"
		e.fullLabel = "APEX TRAINING"
		e.mapName = "Training Grounds"
		e.meta = "TUTORIAL"
		e.desc = "Classic Apex fundamentals tutorial with Bloodhound & Pathfinder."
		e.accentType = 5
	}
	else
	{
		string rawName = GetPlaylistVarString( playlistName, "name", playlistName )
		e.title = Localize( rawName ).toupper()
		e.fullLabel = e.title
		e.mapName = "World's Edge S3"
		e.meta = "SKYHOOK MODE"
		e.desc = Localize( GetPlaylistVarString( playlistName, "description", "" ) )
		e.accentType = 0
	}

	if ( playlistName == "survival_training" || playlistName == "survival_firingrange" || playlistName == "winter_express" )
	{
		// Fixed non-rotating modes keep their explicit map names
	}
	else
	{
		GmRotationState rot = Gm_GetRotationState( playlistName )
		e.mapImage = rot.mapAsset
		e.mapName = rot.rotates ? (rot.mapDisplay + "  |  " + Skyhook_FormatRotationTimer( rot.remainingSec )) : rot.mapDisplay
	}

	return e
}

bool function GamemodeSelectV2_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "gamemode_select_v2_enable", true )
}

const int DRAW_NONE = 0
const int DRAW_IMAGE = 1
const int DRAW_RANK = 2

// Drives the new authentic Apex gm_lobby_button (367x168) on PlayPanel
void function GamemodeSelectV2_UpdateSelectButton( var button, string playlistName )
{
	var rui = Hud_GetRui( button )
	GmModeEntry info = Gm_GetModeInfo( playlistName )

	RuiSetImage( rui, "modeImage", Gm_GetLobbyButtonArt( playlistName ) )
	RuiSetString( rui, "modeNameText", info.fullLabel )

	bool isMatchmaking = QuickMatch_IsActive() || GetConVarBool( "party_readyToSearch" )
	string subLine = info.mapName
	if ( isMatchmaking )
		subLine = QuickMatch_IsActive() ? QuickMatch_GetStatus() : "MATCHMAKING..."
	else if ( playlistName == "survival_firingrange" )
	{
		int pc = SteamParty_GetMemberCount()
		subLine = pc > 1 ? format( "Firing Range · Party (%d)", pc ) : "Solo or Full Party"
	}
	RuiSetString( rui, "modeDescText", subLine )

	bool isLtm = (playlistName == "survival_three_strikes" || playlistName == "survival_straight_shot" ||
	              playlistName == "winter_express" || playlistName == "shadow_royale" ||
	              GetPlaylistVarBool( playlistName, "is_limited_time", false ))
	RuiSetBool( rui, "isLimitedTime", isLtm )
	RuiSetBool( rui, "isReady", isMatchmaking )

	asset emblem = Gm_GetEmblemForPlaylist( playlistName )
	if ( emblem != $"" )
	{
		RuiSetImage( rui, "emblemImage", emblem )
		RuiSetBool( rui, "hasEmblem", true )
	}
	else
	{
		RuiSetBool( rui, "hasEmblem", false )
	}

	bool isPlaylistAvailable = Lobby_IsPlaylistAvailable( playlistName )
	Hud_SetLocked( button, !isPlaylistAvailable )

	file.selectButtonPlaylistNameMap[button] <- playlistName
}

void function GamemodeSelectV2_PlayVideo( var button, string playlistName )
{
	// gm_lobby_button uses crisp static mode/map key art without Bink channels
}

void function VideoStopThread( var button )
{
	EndSignal( uiGlobal.signalDummy, "GamemodeSelectV2_EndVideoStopThread" )

	OnThreadEnd( function() : ( button ) {
		if ( IsValid( button ) )
		{
			var rui = Hud_GetRui( button )
			RuiSetInt( rui, "channel", -1 )
		}
		if ( file.currentVideoAsset != $"" )
		{
			StopVideoOnChannel( file.videoChannel )
			file.currentVideoAsset = $""
		}
	} )

	while ( GetFocus() == button )
		WaitFrame()

	wait 0.3
}

const string DEFAULT_PLAYLIST_UI_SLOT_NAME = "regular_1"
bool function GamemodeSelectV2_PlaylistIsDefaultSlot( string playlist )
{
	string uiSlot = GetPlaylistVarString( playlist, "ui_slot", "" )
	return (uiSlot == DEFAULT_PLAYLIST_UI_SLOT_NAME)
}

// =============================================================================
// INIT & DIALOG LIFECYCLE
// =============================================================================
void function InitGamemodeSelectV2Dialog( var newMenuArg )
{
	var menu = GetMenu( "GamemodeSelectV2Dialog" )
	file.menu = menu
	file.frameRui = Hud_GetRui( Hud_GetChild( menu, "GmSelectFrame" ) )
	file.rotationPanel = Hud_GetChild( menu, "GmRotation" )
	file.mixEmblem = Hud_GetChild( menu, "GmMixEmblem" )
	file.eventEmblem = Hud_GetChild( menu, "GmEventEmblem" )

	SetDialog( menu, true )
	SetClearBlur( menu, false )

	AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, OnOpenModeSelectDialog )
	AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, OnCloseModeSelectDialog )

	file.closeButton = Hud_GetChild( menu, "CloseButton" )
	Hud_AddEventHandler( file.closeButton, UIE_CLICK, OnCloseButton_Activate )

	file.tabButtons = [
		Hud_GetChild( menu, "GmTab0" ),
		Hud_GetChild( menu, "GmTab1" ),
		Hud_GetChild( menu, "GmTab2" ),
		Hud_GetChild( menu, "GmTab3" )
	]
	array<string> tabLabels = [ "PUBLIC MATCH", "LTM & EVENTS", "ARENAS", "PRIVATE" ]
	foreach ( idx, btn in file.tabButtons )
	{
		Hud_AddEventHandler( btn, UIE_CLICK, OnGmTopTab_Click )
		RuiSetString( Hud_GetRui( btn ), "buttonText", tabLabels[idx] )
		RuiSetInt( Hud_GetRui( btn ), "subTabActive", -1 )
		RuiSetBool( Hud_GetRui( btn ), "useCustomColors", true )
		SetSeasonTabColors( Hud_GetRui( btn ), true )
	}

	file.modeCards = [
		Hud_GetChild( menu, "GmCard0" ),
		Hud_GetChild( menu, "GmCard1" ),
		Hud_GetChild( menu, "GmCard2" ),
		Hud_GetChild( menu, "GmCard3" )
	]
	foreach ( btn in file.modeCards )
	{
		Hud_AddEventHandler( btn, UIE_CLICK, OnGmPlaylist_Click )
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, OnGmFocus_Enter )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, OnGmFocus_Leave )
	}

	file.arenaCards = [
		Hud_GetChild( menu, "GmArena0" ),
		Hud_GetChild( menu, "GmArena1" ),
		Hud_GetChild( menu, "GmArena2" )
	]
	foreach ( btn in file.arenaCards )
	{
		Hud_AddEventHandler( btn, UIE_CLICK, OnGmArenaCard_Click )
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, OnGmFocus_Enter )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, OnGmFocus_Leave )
	}

	file.subTiles = [
		Hud_GetChild( menu, "GmBrSub0" ),
		Hud_GetChild( menu, "GmBrSub1" ),
		Hud_GetChild( menu, "GmBrSub2" ),
		Hud_GetChild( menu, "GmMixSub0" ),
		Hud_GetChild( menu, "GmMixSub1" ),
		Hud_GetChild( menu, "GmMixSub2" )
	]
	foreach ( btn in file.subTiles )
	{
		Hud_AddEventHandler( btn, UIE_CLICK, OnGmPlaylist_Click )
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, OnGmFocus_Enter )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, OnGmFocus_Leave )
	}

	file.practiceCards = [
		Hud_GetChild( menu, "GmPractice0" ),
		Hud_GetChild( menu, "GmPractice1" )
	]
	foreach ( btn in file.practiceCards )
	{
		Hud_AddEventHandler( btn, UIE_CLICK, OnGmPlaylist_Click )
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, OnGmFocus_Enter )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, OnGmFocus_Leave )
	}

	file.customCards = [
		Hud_GetChild( menu, "GmCustom0" ),
		Hud_GetChild( menu, "GmCustom1" )
	]
	foreach ( btn in file.customCards )
	{
		Hud_AddEventHandler( btn, UIE_CLICK, OnGmCustomCard_Click )
		Hud_AddEventHandler( btn, UIE_GET_FOCUS, OnGmFocus_Enter )
		Hud_AddEventHandler( btn, UIE_LOSE_FOCUS, OnGmFocus_Leave )
	}

	RegisterSignal( "GamemodeSelectV2_EndVideoStopThread" )
	RegisterSignal( "Gm_StopRotationTicker" )

	AddMenuFooterOption( menu, LEFT, BUTTON_B, true, "#B_BUTTON_CLOSE", "#CLOSE" )
	AddMenuFooterOption( menu, LEFT, BUTTON_A, true, "#A_BUTTON_SELECT" )
}

void function Gm_UpdateRotationPreview()
{
	string playlist = file.previewPlaylist
	GmRotationState rotation = Gm_GetRotationState( playlist, true )
	bool visible = rotation.previewMaps.len() > 0
	Hud_SetVisible( file.rotationPanel, visible )
	if ( visible )
	{
		var strip = Hud_GetRui( file.rotationPanel )
		string mode = Gm_GetModeInfo( playlist ).fullLabel
		foreach ( index, mapKey in rotation.previewMaps )
		{
			string slot = "map" + (index + 1)
			RuiSetString( strip, slot + "Name", Gm_GetDisplayNameForMapKey( mapKey ) )
			RuiSetString( strip, slot + "Mode", mode )
			RuiSetImage( strip, slot + "Image", GetUIMapAsset( mapKey ) )
		}
	}
}

void function OnGmFocus_Enter( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
	if ( button in file.cardPlaylists )
	{
		file.previewPlaylist = file.cardPlaylists[button]
		Gm_UpdateRotationPreview()
	}
}

void function OnGmFocus_Leave( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

void function OnOpenModeSelectDialog()
{
	Hud_SetAboveBlur( GetMenu( "LobbyMenu" ), false )

	string curPl = Lobby_GetSelectedPlaylist()
	if ( curPl == "survival" || curPl == "duos" || curPl == "survival_solos" )
	{
		file.activeBrSub = curPl
		file.activeTab = GM_TAB_PUBLIC
	}
	else if ( curPl == "freedm_tdm" || curPl == "freedm_gungame" || curPl == "control" )
	{
		file.activeMixSub = curPl
		file.activeTab = GM_TAB_PUBLIC
	}
	else if ( GM_ARENA_PLAYLISTS.contains( curPl ) )
	{
		file.activeTab = GM_TAB_ARENAS
	}
	else if ( curPl == "survival_wildcard" || curPl == "survival_three_strikes" || curPl == "survival_straight_shot" || GM_HOLIDAY_MODES.contains( curPl ) || curPl == "shadow_royale" )
	{
		file.activeTab = GM_TAB_LTM
	}
	else
	{
		file.activeTab = GM_TAB_PUBLIC
	}

	Gm_RenderTab()
	thread Gm_RotationTickerThread()
}

void function Gm_RotationTickerThread()
{
	Signal( uiGlobal.signalDummy, "Gm_StopRotationTicker" )
	EndSignal( uiGlobal.signalDummy, "Gm_StopRotationTicker" )
	EndSignal( uiGlobal.signalDummy, "CleanupInGameMenus" )

	while ( GetActiveMenu() == file.menu )
	{
		wait 1.0
		if ( GetActiveMenu() != file.menu )
			break
		Gm_UpdateLiveRotationVisuals()
		Gm_UpdateRotationPreview()
	}
}

void function Gm_UpdateLiveRotationVisuals()
{
	if ( file.activeTab == GM_TAB_PUBLIC )
	{
		GmRotationState brRot  = Gm_GetRotationState( file.activeBrSub )
		GmRotationState rkRot  = Gm_GetRotationState( "ranked" )
		GmRotationState mixRot = Gm_GetRotationState( file.activeMixSub )

		var r0 = Hud_GetRui( file.modeCards[0] )
		RuiSetImage( r0, "mapImage", brRot.mapAsset )
		RuiSetString( r0, "mapText", brRot.mapDisplay + "  |  " + Skyhook_FormatRotationTimer( brRot.remainingSec ) )

		var r1 = Hud_GetRui( file.modeCards[1] )
		RuiSetImage( r1, "mapImage", rkRot.mapAsset )
		RuiSetString( r1, "mapText", rkRot.mapDisplay + "  |  " + Skyhook_FormatRotationTimer( rkRot.remainingSec ) )

		var r2 = Hud_GetRui( file.modeCards[2] )
		RuiSetImage( r2, "mapImage", mixRot.mapAsset )
		RuiSetString( r2, "mapText", mixRot.mapDisplay + "  |  " + Skyhook_FormatRotationTimer( mixRot.remainingSec ) )

		// Keep Mixtape sub-tiles synced to their live rotated maps too!
		array<string> mixPls = [ "freedm_tdm", "freedm_gungame", "control" ]
		array<string> mixPfx = [ "6v6 · ", "25 Weapons · ", "9v9 · " ]
		for ( int i = 0; i < 3; i++ )
		{
			GmRotationState mr = Gm_GetRotationState( mixPls[i] )
			var rt = Hud_GetRui( file.subTiles[3 + i] )
			RuiSetImage( rt, "tileImage", mr.mapAsset )
			RuiSetString( rt, "subText", mixPfx[i] + mr.mapDisplay )
		}
	}
	else if ( file.activeTab == GM_TAB_ARENAS )
	{
		foreach ( i, playlist in GM_ARENA_PLAYLISTS )
		{
			GmModeEntry info = Gm_GetModeInfo( playlist )
			var card = Hud_GetRui( file.arenaCards[i] )
			RuiSetImage( card, "mapImage", info.mapImage )
			RuiSetString( card, "mapText", info.mapName )
		}
	}
	else if ( file.activeTab == GM_TAB_LTM )
	{
		foreach ( card in file.modeCards )
		{
			if ( !(card in file.cardPlaylists) )
				continue
			string playlist = file.cardPlaylists[card]
			GmRotationState lr = Gm_GetRotationState( playlist )
			var rc = Hud_GetRui( card )
			if ( playlist != "survival_wildcard" )
				RuiSetImage( rc, "mapImage", lr.mapAsset )
			RuiSetString( rc, "mapText", lr.rotates ? (lr.mapDisplay + "  |  " + Skyhook_FormatRotationTimer( lr.remainingSec )) : lr.mapDisplay )
		}
		foreach ( i, playlist in GM_HOLIDAY_MODES )
		{
			GmModeEntry holiday = Gm_GetModeInfo( playlist )
			var tileRui = Hud_GetRui( file.subTiles[i + 3] )
			RuiSetString( tileRui, "subText", holiday.mapName )
			RuiSetImage( tileRui, "tileImage", holiday.mapImage )
		}
		foreach ( i, playlist in GM_EVENT_SIDE_MODES )
			RuiSetImage( Hud_GetRui( file.practiceCards[i] ), "mapImage", Gm_GetMapArtForPlaylist( playlist ) )
	}
}

array<string> function Gm_LimitedTimeCards()
{
	string selected = Lobby_GetSelectedPlaylist()
	string holiday = GM_HOLIDAY_MODES.contains( selected ) ? selected : "winter_express"
	return [ "survival_wildcard", "survival_three_strikes", holiday ]
}

void function OnCloseModeSelectDialog()
{
	Signal( uiGlobal.signalDummy, "Gm_StopRotationTicker" )
	Hud_SetAboveBlur( GetMenu( "LobbyMenu" ), true )

	var modeSelectButton = GetModeSelectButton()
	if ( modeSelectButton != null )
	{
		Hud_SetSelected( modeSelectButton, false )
		Hud_SetFocused( modeSelectButton )
	}

	Lobby_OnGamemodeSelectV2Close()
}

void function Gm_SetCardData( var cardBtn, GmModeEntry info, bool isSelected, bool isComingSoon, bool showEmblem, asset emblemAsset = $"", string crestSub = "" )
{
	file.cardPlaylists[cardBtn] <- info.playlist
	var rui = Hud_GetRui( cardBtn )
	RuiSetImage( rui, "mapImage", info.mapImage )
	RuiSetString( rui, "titleText", info.title )
	RuiSetString( rui, "subtitleText", info.desc )
	RuiSetString( rui, "mapText", info.mapName )
	RuiSetString( rui, "metaText", info.meta )
	RuiSetInt( rui, "accentType", info.accentType )
	RuiSetBool( rui, "isSelected", isSelected )
	RuiSetBool( rui, "isFocused", false )
	RuiSetBool( rui, "isComingSoon", isComingSoon )
	RuiSetBool( rui, "isVisible", true )
	RuiSetBool( rui, "showRankCrest", showEmblem && emblemAsset != $"" )
	if ( emblemAsset != $"" )
		RuiSetImage( rui, "emblemImage", emblemAsset )
	RuiSetString( rui, "crestText", crestSub )
	Hud_SetVisible( cardBtn, true )
	Hud_SetEnabled( cardBtn, true )
}

void function Gm_HideBtn( var btn )
{
	var rui = Hud_GetRui( btn )
	RuiSetBool( rui, "isVisible", false )
	RuiSetBool( rui, "isFocused", false )
	Hud_SetVisible( btn, false )
	Hud_SetEnabled( btn, false )
}

void function Gm_RenderTab()
{
	string selPl = Lobby_GetSelectedPlaylist()
	GmModeEntry selInfo = Gm_GetModeInfo( selPl )

	RuiSetString( file.frameRui, "activeModeLabel", selInfo.fullLabel )
	RuiSetString( file.frameRui, "activeMapLabel", selInfo.mapName )

	int tabWidth = 0
	foreach ( tabBtn in file.tabButtons )
	{
		int tid = int( Hud_GetScriptID( tabBtn ) )
		Hud_SetSelected( tabBtn, tid == file.activeTab )
		tabWidth += Hud_GetWidth( tabBtn )
	}
	Hud_SetX( file.tabButtons[0], -tabWidth / 2 )
	RuiSetInt( Hud_GetRui( Hud_GetChild( file.menu, "TabsBg" ) ), "totalWidth", int( tabWidth * 1080.0 / GetScreenSize().height ) )

	file.cardPlaylists.clear()
	Hud_SetVisible( file.mixEmblem, file.activeTab == GM_TAB_PUBLIC )
	Hud_SetVisible( file.eventEmblem, file.activeTab == GM_TAB_LTM )

	// Hide everything first
	foreach ( b in file.modeCards )     Gm_HideBtn( b )
	foreach ( b in file.arenaCards )    Gm_HideBtn( b )
	foreach ( b in file.subTiles )      Gm_HideBtn( b )
	foreach ( b in file.practiceCards ) Gm_HideBtn( b )
	foreach ( b in file.customCards )   Gm_HideBtn( b )

	if ( file.activeTab == GM_TAB_PUBLIC )
	{
		RuiSetString( file.frameRui, "titleText", "SELECT A GAME MODE" )
		RuiSetInt( file.frameRui, "layoutMode", 0 )
		RuiSetString( file.frameRui, "col0Hdr", "APEX GAMES - BATTLE ROYALE" )
		RuiSetString( file.frameRui, "col1Hdr", "COMPETITIVE" )
		RuiSetString( file.frameRui, "col2Hdr", "MIXTAPE" )
		RuiSetString( file.frameRui, "col3Hdr", "PRACTICE" )

		// Col 0: Play Apex (Trios / Duos / Solos)
		GmModeEntry brInfo = Gm_GetModeInfo( file.activeBrSub )
		bool brSelected = (selPl == "survival" || selPl == "duos" || selPl == "survival_solos")
		Gm_SetCardData( file.modeCards[0], brInfo, brSelected, false, false )

		// Col 1: Ranked Leagues (with player's live Respawn Ranked Emblem!)
		GmModeEntry rkInfo = Gm_GetModeInfo( "ranked" )
		Gm_SetCardData( file.modeCards[1], rkInfo, selPl == "ranked", false, true, Gm_GetLiveRankEmblem(), "SERIES 2" )

		// Col 2: Mixtape (TDM / Gun Run / Control)
		GmModeEntry mixInfo = Gm_GetModeInfo( file.activeMixSub )
		bool mixSelected = (selPl == "freedm_tdm" || selPl == "freedm_gungame" || selPl == "control")
		Gm_SetCardData( file.modeCards[2], mixInfo, mixSelected, false, false )
		RuiSetImage( Hud_GetRui( file.mixEmblem ), "assetPath", Gm_GetEmblemForPlaylist( file.activeMixSub ) )

		// Inline Image-Backed Sub-Mode Tiles (BR 0..2, Mixtape 3..5 — Mixtape uses live rotated maps!)
		array<string> subPlaylists = [ "survival", "duos", "survival_solos", "freedm_tdm", "freedm_gungame", "control" ]
		GmRotationState tdmRot = Gm_GetRotationState( "freedm_tdm" )
		GmRotationState ggRot  = Gm_GetRotationState( "freedm_gungame" )
		GmRotationState controlRot = Gm_GetRotationState( "control" )
		array<asset> subImages = [
			$"rui/menu/gamemode/play_apex",
			$"rui/menu/gamemode/duos",
			$"rui/menu/gamemode/solo_iron_crown",
			tdmRot.mapAsset,
			ggRot.mapAsset,
			controlRot.mapAsset
		]
		array<string> subDescs = [
			"3-Player Squads",
			"2-Player Squads",
			"Solo · 1 Respawn Token",
			"6v6 · " + tdmRot.mapDisplay,
			"25 Weapons · " + ggRot.mapDisplay,
			"9v9 · " + controlRot.mapDisplay
		]
		foreach ( tile in file.subTiles )
		{
			int sid = int( Hud_GetScriptID( tile ) )
			if ( sid >= 0 && sid < subPlaylists.len() )
			{
				string sp = subPlaylists[sid]
				file.cardPlaylists[tile] <- sp
				bool isSubSel = (sid < 3) ? (file.activeBrSub == sp) : (file.activeMixSub == sp)
				var rui = Hud_GetRui( tile )
				if ( sid >= 3 )
					RuiSetString( rui, "titleText", [ "TEAM DEATHMATCH", "GUN RUN", "CONTROL" ][sid - 3] )
				RuiSetImage( rui, "tileImage", subImages[sid] )
				RuiSetString( rui, "subText", subDescs[sid] )
				RuiSetBool( rui, "isSelected", isSubSel )
				RuiSetBool( rui, "isFocused", false )
				RuiSetBool( rui, "isVisible", true )
				Hud_SetVisible( tile, true )
				Hud_SetEnabled( tile, true )
			}
		}

		// Col 3: Practice Stack — Top = Training, Bottom = Firing Range (direct launch, brings full Steam party!)
		var pracTrain = file.practiceCards[0]
		file.cardPlaylists[pracTrain] <- "survival_training"
		var rTrain = Hud_GetRui( pracTrain )
		RuiSetImage( rTrain, "mapImage", $"rui/menu/gamemode/training" )
		RuiSetString( rTrain, "titleText", "TRAINING" )
		RuiSetString( rTrain, "subText", "Training Grounds" )
		RuiSetString( rTrain, "badgeText", "" )
		RuiSetBool( rTrain, "isSelected", selPl == "survival_training" )
		RuiSetBool( rTrain, "isFocused", false )
		RuiSetBool( rTrain, "isVisible", true )
		Hud_SetVisible( pracTrain, true )
		Hud_SetEnabled( pracTrain, true )

		var pracRange = file.practiceCards[1]
		file.cardPlaylists[pracRange] <- "survival_firingrange"
		var rRange = Hud_GetRui( pracRange )
		RuiSetImage( rRange, "mapImage", $"rui/menu/gamemode/firing_range" )
		RuiSetString( rRange, "titleText", "FIRING RANGE" )
		int partyCount = SteamParty_GetMemberCount()
		RuiSetString( rRange, "subText", partyCount > 1 ? format( "Firing Range · Party (%d)", partyCount ) : "Solo or Full Party" )
		RuiSetString( rRange, "badgeText", "" )
		RuiSetBool( rRange, "isSelected", selPl == "survival_firingrange" )
		RuiSetBool( rRange, "isFocused", false )
		RuiSetBool( rRange, "isVisible", true )
		Hud_SetVisible( pracRange, true )
		Hud_SetEnabled( pracRange, true )
	}
	else if ( file.activeTab == GM_TAB_LTM )
	{
		RuiSetString( file.frameRui, "titleText", "LIMITED TIME MODES" )
		RuiSetInt( file.frameRui, "layoutMode", 0 )
		RuiSetString( file.frameRui, "col0Hdr", "WILDCARD" )
		RuiSetString( file.frameRui, "col1Hdr", "LIMITED TIME" )
		RuiSetString( file.frameRui, "col2Hdr", "HOLIDAY EVENT" )
		RuiSetString( file.frameRui, "col3Hdr", "LIMITED TIME" )

		array<string> ltms = Gm_LimitedTimeCards()
		for ( int i = 0; i < ltms.len(); i++ )
		{
			GmModeEntry info = Gm_GetModeInfo( ltms[i] )
			if ( info.playlist == "survival_wildcard" )
			{
				info.mapImage = $"rui/s31/bbc4f8c00dd30ff3"
				RuiSetImage( Hud_GetRui( file.eventEmblem ), "assetPath", Gm_GetEmblemForPlaylist( info.playlist ) )
			}
			Gm_SetCardData( file.modeCards[i], info, selPl == ltms[i], false, false )
		}
		// The same three sub-tiles sit inside the third card on both tabs.
		foreach ( i, playlist in GM_HOLIDAY_MODES )
		{
			var tile = file.subTiles[i + 3]
			file.cardPlaylists[tile] <- playlist
			var rui = Hud_GetRui( tile )
			GmModeEntry holiday = Gm_GetModeInfo( playlist )
			RuiSetString( rui, "titleText", holiday.title )
			RuiSetString( rui, "subText", holiday.mapName )
			RuiSetImage( rui, "tileImage", holiday.mapImage )
			RuiSetBool( rui, "isSelected", selPl == playlist )
			RuiSetBool( rui, "isFocused", false )
			RuiSetBool( rui, "isVisible", true )
			Hud_SetVisible( tile, true )
			Hud_SetEnabled( tile, true )
		}
		// Share the last column without taking any of the other modes off the menu.
		foreach ( i, playlist in GM_EVENT_SIDE_MODES )
		{
			GmModeEntry info = Gm_GetModeInfo( playlist )
			var card = file.practiceCards[i]
			file.cardPlaylists[card] <- playlist
			var rui = Hud_GetRui( card )
			RuiSetImage( rui, "mapImage", info.mapImage )
			RuiSetString( rui, "titleText", info.title )
			RuiSetString( rui, "subText", info.meta )
			RuiSetString( rui, "badgeText", "" )
			RuiSetBool( rui, "isSelected", selPl == playlist )
			RuiSetBool( rui, "isFocused", false )
			RuiSetBool( rui, "isVisible", true )
			Hud_SetVisible( card, true )
			Hud_SetEnabled( card, true )
		}
	}
	else if ( file.activeTab == GM_TAB_ARENAS )
	{
		RuiSetString( file.frameRui, "titleText", "ARENAS" )
		RuiSetInt( file.frameRui, "layoutMode", 1 )
		RuiSetString( file.frameRui, "col0Hdr", "TEAM PLAY" )
		RuiSetString( file.frameRui, "col1Hdr", "HEAD TO HEAD" )
		RuiSetString( file.frameRui, "col2Hdr", "ROTATING OPPONENTS" )
		RuiSetString( file.frameRui, "col3Hdr", "" )

		foreach ( i, playlist in GM_ARENA_PLAYLISTS )
		{
			GmModeEntry info = Gm_GetModeInfo( playlist )
			Gm_SetCardData( file.arenaCards[i], info, selPl == playlist, false, false )
		}
	}
	else // GM_TAB_CUSTOM
	{
		RuiSetString( file.frameRui, "titleText", "PRIVATE & COMMUNITY MATCHES" )
		RuiSetInt( file.frameRui, "layoutMode", 2 )
		RuiSetString( file.frameRui, "col0Hdr", "COMMUNITY SERVERS" )
		RuiSetString( file.frameRui, "col1Hdr", "PRIVATE MATCH" )
		RuiSetString( file.frameRui, "col2Hdr", "" )
		RuiSetString( file.frameRui, "col3Hdr", "" )

		var c0 = file.customCards[0]
		var r0 = Hud_GetRui( c0 )
		RuiSetImage( r0, "mapImage", $"rui/menu/skyhook_maps/mp_rr_desertlands_64k_x_64k" )
		RuiSetBool( r0, "isFocused", false )
		RuiSetBool( r0, "isVisible", true )
		Hud_SetVisible( c0, true )
		Hud_SetEnabled( c0, true )

		var c1 = file.customCards[1]
		var r1 = Hud_GetRui( c1 )
		RuiSetImage( r1, "mapImage", $"rui/menu/skyhook_maps/mp_rr_canyonlands_mu1" )
		RuiSetBool( r1, "isFocused", false )
		RuiSetBool( r1, "isVisible", true )
		Hud_SetVisible( c1, true )
		Hud_SetEnabled( c1, true )
	}

	// Start with the selected mode only when it belongs to this tab.
	file.previewPlaylist = ""
	if ( file.activeTab != GM_TAB_CUSTOM )
	{
		var firstCard = file.activeTab == GM_TAB_ARENAS ? file.arenaCards[0] : file.modeCards[0]
		file.previewPlaylist = file.cardPlaylists[firstCard]
		foreach ( card, playlist in file.cardPlaylists )
		{
			if ( playlist == selPl )
				file.previewPlaylist = playlist
		}
	}
	Gm_UpdateRotationPreview()
}

// =============================================================================
// CLICK HANDLERS
// =============================================================================
void function OnGmTopTab_Click( var button )
{
	int newTab = int( Hud_GetScriptID( button ) )
	if ( newTab == file.activeTab )
		return
	file.activeTab = newTab
	Gm_RenderTab()
}

void function Gm_CommitPlaylist( string playlistName )
{
	if ( playlistName == "" )
		return
	Lobby_SetSelectedPlaylist( playlistName )
	CloseAllDialogs()
}

void function OnGmPlaylist_Click( var button )
{
	string playlist = file.cardPlaylists[button]
	if ( file.activeTab == GM_TAB_PUBLIC && file.subTiles.contains( button ) )
	{
		if ( int( Hud_GetScriptID( button ) ) < 3 )
			file.activeBrSub = playlist
		else
			file.activeMixSub = playlist
	}
	Gm_CommitPlaylist( playlist )
}

void function OnGmArenaCard_Click( var button )
{
	string playlist = GM_ARENA_PLAYLISTS[int( Hud_GetScriptID( button ) )]
	if ( GetLobbyMapList( playlist ).len() == 0 )
	{
		EmitUISound( "menu_deny" )
		return
	}
	Gm_CommitPlaylist( playlist )
}

void function OnGmCustomCard_Click( var button )
{
	int idx = int( Hud_GetScriptID( button ) )
	CloseAllDialogs()

	TabData tabData = GetTabDataForPanel( GetMenu( "LobbyMenu" ) )
	int tabIdx = Tab_GetTabIndexByBodyName( tabData, idx == 0 ? "ServerBrowserPanel" : "CreatePanel" )
	if ( tabIdx >= 0 )
		ActivateTab( tabData, tabIdx )
}

void function OnCloseButton_Activate( var button )
{
	CloseAllDialogs()
}
