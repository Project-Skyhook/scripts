global function Crafting_Init
global function Crafting_RegisterNetworking
global function Crafting_IsReserved
global function Crafting_IsStation
global function Crafting_Count

#if SERVER
global function Crafting_SpawnReplicator
#elseif CLIENT
global function ServerCallback_Replicator
global function ServerCallback_ReplicatorPrint
global function Crafting_OptionCount
global function Crafting_SetOption
global function Crafting_GetPrompts
global function Crafting_IsClassicMenu
global function Crafting_Select
#endif

const string STATION = "crafting_workbench_cluster"
const string AIRDROP = "crafting_workbench_airdropped"
const asset GROUND_MODEL = $"mdl/props/crafting_replicator/crafting_replicator_no_engine.rmdl"
const asset DROP_MODEL = $"mdl/props/crafting_replicator/crafting_replicator.rmdl"
const asset HOLOGRAM = $"P_workbench_s20"
const asset START_FX = $"P_workbench_s20_start"
const asset BEAM = $"P_workbench_s20_stock_beam_LT"
const asset PRINT_FX = $"P_replipod_printing_CP"
const asset OPEN_FX = $"P_lootpod_door_open"
const asset LANDING_FX = $"P_ar_loot_drop_point_cp"
const vector STATION_COLOR = <183, 135, 255>
const string CLASSIC = "crafting_workbench"
const string CLASSIC_DROP = "crafting_workbench_cluster_airdropped"
const asset CLASSIC_HOLOGRAM = $"P_workbench_holo"
const asset CLASSIC_BEAM = $"P_workbench_stock_beam_LT"
const asset CLASSIC_START = $"P_workbench_start"
const vector CLASSIC_COLOR = <30,224,193>
const float USE_DISTANCE = 144.0
const float MENU_TIMEOUT = 20.0
const float DOOR_DURATION = 0.8
const float CLASSIC_PRINT_DURATION = 10.0
const float DISPENSER_PRINT_DURATION = 5.0

enum eRecipe
{
	AMMO,
	MEDKIT,
	BATTERY,
	BANNERS,
	COUNT
}

#if SERVER
struct StationData
{
	entity marker
	int printing
	array<entity> users
	array<int> busyDoors
}

struct CraftSession
{
	entity station
	int door
	float deadline
	bool printing
}
#endif

struct
{
	#if SERVER
		table<entity, StationData> stations
		table<entity, CraftSession> sessions
		array<Point> markers
		int autoPlaced
	#elseif CLIENT
		array<entity> used
		entity current
	#endif
} file

void function Crafting_RegisterNetworking()
{
	Wildcard_RegisterNetworking()
	ClassicCrafting_RegisterNetworking()
	Remote_RegisterClientFunction( "ServerCallback_Replicator", "entity", "bool" )
	Remote_RegisterClientFunction( "ServerCallback_ReplicatorPrint", "entity", "int", 0, 3, "float", 0.0, 86400.0, 32 )
}

void function Crafting_Init()
{
	Wildcard_Init()
	if ( GameRules_GetGameMode() != SURVIVAL || !GetCurrentPlaylistVarBool( "crafting_enabled", true ) )
		return

	ClassicCrafting_Init()
	PrecacheModel( GROUND_MODEL )
	PrecacheModel( DROP_MODEL )
	foreach ( fx in [HOLOGRAM, START_FX, BEAM, PRINT_FX, OPEN_FX, LANDING_FX, CLASSIC_HOLOGRAM, CLASSIC_BEAM, CLASSIC_START] )
		PrecacheParticleSystem( fx )

	#if SERVER
		AddSpawnCallbackEditorClass( "prop_dynamic", "script_survival_crafting_workbench_cluster", Crafting_RecordMarker )
		AddCallback_GameStateEnter( eGameState.Playing, Crafting_OnGameStart )
		AddCallback_OnClientDisconnected( Crafting_OnDisconnect )
		AddClientCommandCallback( "CraftItem", ClientCommand_CraftItem )
	#elseif CLIENT
		AddCallback_OnClientScriptInit( Crafting_RegisterMapIcons )
		AddCreateCallback( "prop_script", Crafting_OnPropCreated )
		AddDestroyCallback( "prop_script", Crafting_OnPropDestroyed )
	#endif
}

bool function Crafting_IsClassic( entity station )
{
	return station.GetScriptName() == CLASSIC || station.GetScriptName() == CLASSIC_DROP
}

bool function Crafting_IsDrop( entity station )
{
	return station.GetScriptName() == AIRDROP || station.GetScriptName() == CLASSIC_DROP
}

int function Crafting_OptionCount( bool classic )
{
	if ( classic )
		return ClassicCrafting_Options().len()

	return GetRespawnStyle() == eRespawnStyle.RESPAWN_CHAMBERS ? eRecipe.COUNT : eRecipe.BANNERS
}

bool function Crafting_HasSupport( entity player )
{
	foreach ( mate in GetPlayerArrayOfTeam( player.GetTeam() ) )
	{
		EHI handle = ToEHI( mate )
		if ( LoadoutSlot_IsReady( handle, Loadout_CharacterClass() ) && CharacterSelect_GetModernDisplayRole( LoadoutSlot_GetItemFlavor( handle, Loadout_CharacterClass() ) ) == 3 )
			return true
	}
	return false
}

array<entity> function Crafting_ExpiredBanners( entity player )
{
	array<entity> result
	foreach ( mate in GetPlayerArrayOfTeam( player.GetTeam() ) )
	{
		if ( !IsAlive( mate ) && mate.GetPlayerNetInt( "respawnStatus" ) == eRespawnStatus.PICKUP_DESTROYED )
			result.append( mate )
	}
	return result
}

array<string> function Crafting_Items( entity player, int recipe, bool classic )
{
	array<string> refs
	if ( classic )
	{
		ClassicRecipe selected = ClassicCrafting_Options()[recipe]
		if ( selected.category != "ammo" )
		{
			if ( selected.ref == CRAFTING_ARMOR || SURVIVAL_Loot_IsRefValid( selected.ref ) )
				refs.append( selected.ref )
			return refs
		}
		recipe = eRecipe.AMMO
	}
	switch ( recipe )
	{
		case eRecipe.AMMO:
			foreach ( weapon in SURVIVAL_GetPrimaryWeapons( player ) )
			{
				if ( !weapon.GetWeaponSettingBool( eWeaponVar.uses_ammo_pool ) )
					continue

				string ref = AmmoType_GetRefFromIndex( weapon.GetWeaponAmmoPoolType() )
				if ( SURVIVAL_Loot_IsRefValid( ref ) && SURVIVAL_Loot_GetLootDataByRef( ref ).lootType == eLootType.AMMO )
					refs.append( ref )
			}
			break
		case eRecipe.MEDKIT:
			refs.append( "health_pickup_health_large" )
			break
		case eRecipe.BATTERY:
			refs.append( "health_pickup_combo_large" )
			break
		case eRecipe.BANNERS:
			if ( Crafting_HasSupport( player ) && Crafting_ExpiredBanners( player ).len() > 0 )
				refs.append( "expired_banners" )
			break
	}
	return refs
}

int function Crafting_Count( LootData data, bool classic = false )
{
	if ( data.lootType != eLootType.AMMO )
		return 1

	bool small = data.ref == "shotgun" || data.ref == "sniper" || data.ref == "arrows"
	if ( classic )
		return data.countPerDrop * (small ? 2 : 3)
	int multi = small ? GetCurrentPlaylistVarInt( "dispensers_ammo_multi_small", 4 ) : GetCurrentPlaylistVarInt( "dispensers_ammo_multi", 6 )
	return data.countPerDrop * maxint( multi, 1 )
}

bool function Crafting_IsReserved( entity player, entity loot )
{
	entity owner = loot.GetOwner()
	if ( !IsValid( owner ) || owner == player )
		return false

	return Crafting_IsStation( loot.GetParent() )
}

bool function Crafting_IsStation( entity station )
{
	return IsValid( station ) && (station.GetScriptName() == STATION || station.GetScriptName() == AIRDROP || Crafting_IsClassic( station ))
}

bool function Crafting_CanUse( entity player, entity station )
{
	return IsAlive( player ) && !Bleedout_IsBleedingOut( player ) && (!IsValid( player.GetParent() ) || player.GetParent() == station) && Distance( player.GetOrigin(), station.GetOrigin() ) <= USE_DISTANCE
}

string function Crafting_DoorName( int door )
{
	array<string> poses = ["C", "A", "B"]
	return poses[door]
}

#if SERVER
void function Crafting_RecordMarker( entity marker )
{
	Point pt
	pt.origin = marker.GetOrigin()
	pt.angles = marker.GetAngles()
	file.markers.append( pt )
	marker.Destroy()
}

void function Crafting_OnGameStart()
{
	thread Crafting_PlaceStations()
}

void function Crafting_PlaceStations()
{
	int count = GetCurrentPlaylistVarInt( "crafting_cluster_goal_override", Wildcard_Enabled() ? 25 : 12 )
	if ( count <= 0 )
		return

	file.markers.randomize()
	foreach ( pt in file.markers )
	{
		if ( file.stations.len() >= count )
			break
		Crafting_PlaceStation( pt, false )
	}

	array<DeathFieldStageData> rings = SURVIVAL_GetDeathFieldStages()
	if ( rings.len() == 0 )
		return

	// Older maps have no crafting markers. Only use sites with clearance for all three doors.
	if ( file.markers.len() == 0 )
		Crafting_PlaceInRing( rings[0].endPos, rings[0].endRadius * 1.4, count, false )

	if ( !GetCurrentPlaylistVarBool( "crafting_midgame_airdrop_enabled", true ) )
		return

	table<int, int> drops
	foreach ( pair in GetTrimmedSplitString( GetCurrentPlaylistVarString( "crafting_dispensers_airdrop_stages", "1:2 2:1 3:1" ), " " ) )
	{
		array<string> entry = GetTrimmedSplitString( pair, ":" )
		if ( entry.len() == 2 )
			drops[int( entry[0] )] <- int( entry[1] )
	}

	while ( GamePlaying() && drops.len() > 0 )
	{
		int stage = SURVIVAL_GetCurrentDeathFieldStage()
		if ( stage in drops && stage >= 0 && stage < rings.len() )
		{
			Crafting_PlaceInRing( rings[stage].endPos, rings[stage].endRadius, drops[stage], true )
			delete drops[stage]
		}
		wait 1.0
	}
}

void function Crafting_PlaceInRing( vector center, float radius, int count, bool airdrop )
{
	float startAngle = RandomFloatRange( 0.0, 360.0 )
	for ( int i = 0; i < count; i++ )
	{
		float angle = startAngle + 360.0 * i / count
		float gap = min( radius * 0.6, GetCurrentPlaylistVarFloat( "crafting_crafter_exclusion_distance", 16250.0 ) )
		for ( int attempt = 0; attempt < 30; attempt++ )
		{
			WaitFrame()
			vector spot = GetRandomCenter( center, radius * 0.15, radius, angle - 30.0, angle + 30.0 )
			TraceResults trace = TraceHull( <spot.x, spot.y, SURVIVAL_GetPlaneHeight()>, <spot.x, spot.y, -20000>, <-32, -32, 0>, <32, 32, 128>, null, TRACE_MASK_TITANSOLID, TRACE_COLLISION_GROUP_NONE )
			if ( trace.fraction == 1.0 || trace.startSolid )
				continue

			Point pt = GetClosestAirdropPoint( trace.endPos )
			if ( Distance2D( center, pt.origin ) > radius || !VerifyAirdropPoint( pt.origin, pt.angles.y, true ) )
				continue

			bool clear = true
			foreach ( station, state in file.stations )
			{
				if ( Distance2D( pt.origin, station.GetOrigin() ) < gap )
				{
					clear = false
					break
				}
			}
			if ( !clear )
				continue

			Crafting_PlaceStation( pt, airdrop )
			break
		}
	}
}

void function Crafting_PlaceStation( Point pt, bool airdrop )
{
	int style = Wildcard_Enabled() ? 1 : Crafting_GetStyle()
	// Alternate successful sites so rejected terrain never skews mixed matches.
	if ( style == 3 )
		style = 1 + file.autoPlaced % 2
	file.autoPlaced++
	entity station = Crafting_SpawnReplicator( pt.origin, pt.angles, airdrop, style )
	if ( !airdrop && style == 2 )
		ClassicCrafting_PlaceHarvesters( station )
}

entity function Crafting_SpawnReplicator( vector origin, vector angles, bool airdrop = false, int style = 1 )
{
	entity station = CreatePropScript_NoDispatchSpawn( Wildcard_Enabled() ? Wildcard_Model( airdrop ) : ( airdrop ? DROP_MODEL : GROUND_MODEL ), origin, angles, 6 )
	station.SetScriptName( style == 2 ? (airdrop ? CLASSIC_DROP : CLASSIC) : (airdrop ? AIRDROP : STATION) )
	station.SetSkin( Wildcard_Enabled() || style == 2 ? 0 : 2 )
	DispatchSpawn( station )
	station.SetFadeDistance( 15000 )
	station.DisableHibernation()
	StationData data
	file.stations[station] <- data
	station.Minimap_SetCustomState( eMinimapObject_prop_script.REPLICATOR )
	station.Minimap_SetObjectScale( 1 )
	station.Minimap_SetAlignUpright( true )
	station.Minimap_SetZOrder( MINIMAP_Z_OBJECT )
	foreach ( team in GetTeamsForPlayers( GetPlayerArray() ) )
		station.Minimap_AlwaysShow( team, null )

	thread Crafting_ReadyStation( station, airdrop )
	return station
}

void function Crafting_ReadyStation( entity station, bool airdrop )
{
	station.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( station )
		{
			entity marker = file.stations[station].marker
			if ( IsValid( marker ) )
				marker.Destroy()
			delete file.stations[station]
		}
	)
	bool classic = Crafting_IsClassic( station )
	if ( airdrop )
	{
		station.NotSolid()
		entity marker = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( Wildcard_Enabled() ? $"P_wc31_loot_drop_point_CP" : LANDING_FX ), station.GetOrigin(), station.GetAngles() )
		file.stations[station].marker = marker
		EffectSetControlPointVector( marker, 1, Wildcard_Enabled() ? <64,224,208> : ( classic ? CLASSIC_COLOR : STATION_COLOR ) )
		station.Anim_Play( "crafting_replicator_drop" )
		wait station.GetSequenceDuration( "crafting_replicator_drop" )
		if ( IsValid( marker ) )
			marker.Destroy()
		station.Solid()
	}

	station.Anim_Play( airdrop ? "crafting_replicator_ready_idle" : "crafting_replicator_ready_groundidle" )
	EmitSoundOnEntity( station, classic ? "Crafting_Replicator_AmbientLoop" : "Crafting_V2_0_Replicator_AmbientLoop" )
	station.SetUsable()
	station.AddUsableValue( USABLE_BY_ALL | USABLE_CUSTOM_HINTS )
	string prompt = classic ? "#CRAFTING_WORKBENCH_USE_PROMPT" : "#DISPENSER_USE_PROMPT"
	station.SetUsePrompts( prompt, prompt )
	SetCallback_CanUseEntityCallback( station, Crafting_CanUse )
	AddCallback_OnUseEntity( station, Crafting_OnUse )
	WaitForever()
}

void function Crafting_OnDisconnect( entity player )
{
	if ( player in file.sessions )
		delete file.sessions[player]
}

int function Crafting_Door( entity station, entity player )
{
	int door = 0
	float best = FLT_MAX
	for ( int i = 0; i < 3; i++ )
	{
		vector pos = station.GetAttachmentOrigin( station.LookupAttachment( "door_open_" + (i + 1) ) )
		float dist = Distance2D( player.GetOrigin(), pos )
		if ( dist < best )
		{
			best = dist
			door = i
		}
	}
	return door
}

void function Crafting_OnUse( entity station, entity player, int useFlags )
{
	if ( !(useFlags & USE_INPUT_LONG) || !Crafting_CanUse( player, station ) || player in file.sessions || IsValid( player.GetParent() ) || player.ContextAction_IsActive() || player.ContextAction_IsBusy() )
		return

	if ( Wildcard_Enabled() )
	{
		Wildcard_UseStation( player, station )
		return
	}

	StationData data = file.stations[station]
	if ( data.users.contains( player ) )
	{
		Remote_CallFunction_NonReplay( player, "ServerCallback_Replicator", station, true )
		return
	}

	CraftSession session
	session.station = station
	session.door = Crafting_Door( station, player )
	if ( data.busyDoors.contains( session.door ) )
		return

	EmitSoundOnEntityOnlyToPlayer( station, player, "Crafting_ReplicateMenu_OpenStart" )
	data.busyDoors.append( session.door )
	file.sessions[player] <- session
	thread Crafting_WatchSession( player, session )
}

bool function Crafting_CanAnimate( entity player, string suffix )
{
	entity proxy = player.GetFirstPersonProxy()
	if ( !IsValid( proxy ) || !EntHasModelSet( proxy ) )
		return false

	foreach ( step in ["start_", "idle_", "end_"] )
	{
		if ( !proxy.Anim_HasSequence( "ptpov_crafting_replicator_" + step + suffix ) || !player.Anim_HasSequence( "pilot_crafting_replicator_" + step + suffix ) )
			return false
	}
	return true
}

float function Crafting_Play( entity player, entity station, string sequence )
{
	string body = "pilot_crafting_replicator_" + sequence
	PlayParentedFirstAndThirdPersonAnimation( player, station, "ref", "ptpov_crafting_replicator_" + sequence, body )
	ViewConeZeroInstant( player )
	return player.GetSequenceDuration( body )
}

void function Crafting_WatchSession( entity player, CraftSession session )
{
	entity station = session.station
	station.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "BleedOut_OnStartDying" )
	player.EndSignal( "StartPhaseShift" )
	player.EndSignal( "Interrupted" )

	string suffix = Crafting_DoorName( session.door ) + (Crafting_IsDrop( station ) ? "_air" : "")
	bool animate = Crafting_CanAnimate( player, suffix )
	vector safeSpot = player.GetOrigin()
	OnThreadEnd(
		function() : ( player, session, station, safeSpot, animate )
		{
			if ( player in file.sessions && file.sessions[player] == session )
				delete file.sessions[player]
			if ( !session.printing && station in file.stations )
				file.stations[station].busyDoors.fastremovebyvalue( session.door )
			if ( !animate || !IsValid( player ) )
				return

			if ( player.GetParent() == station )
			{
				player.Anim_Stop()
				ClearPlayerAnimViewEntity( player )
				DestroyPlayAnimationEntityBlocker( player )
				player.ClearParent()
				if ( IsAlive( player ) )
					PutPlayerInSafeSpot( player, null, null, safeSpot, safeSpot )
			}
			ViewConeFree( player )
			player.ContextAction_ClearBusy()
			DeployAndEnableWeapons( player )
		}
	)

	if ( animate )
	{
		player.ContextAction_SetBusy()
		HolsterAndDisableWeapons( player )
		wait Crafting_Play( player, station, "start_" + suffix )
		Crafting_Play( player, station, "idle_" + suffix )
	}

	EmitSoundOnEntityOnlyToPlayer( station, player, "Crafting_ReplicateMenu_OpenSuccess" )
	session.deadline = Time() + MENU_TIMEOUT
	Remote_CallFunction_NonReplay( player, "ServerCallback_Replicator", station, false )
	while ( player in file.sessions && file.sessions[player] == session && Time() < session.deadline && Crafting_CanUse( player, station ) )
		WaitFrame()

	if ( animate && player.GetParent() == station )
		wait Crafting_Play( player, station, "end_" + suffix )
}

bool function ClientCommand_CraftItem( entity player, array<string> args )
{
	if ( !(player in file.sessions) || args.len() != 2 )
		return true

	CraftSession session = file.sessions[player]
	entity station = session.station
	if ( session.deadline == 0.0 )
		return true
	if ( !IsValid( station ) || Time() > session.deadline || !Crafting_CanUse( player, station ) )
	{
		delete file.sessions[player]
		return true
	}
	if ( args[0] != string( station.GetEncodedEHandle() ) )
		return true

	delete file.sessions[player]
	bool classic = Crafting_IsClassic( station )
	int recipe = -1
	for ( int i = 0; i < Crafting_OptionCount( classic ); i++ )
	{
		if ( args[1] == string( i ) )
			recipe = i
	}
	if ( recipe < 0 )
		return true

	StationData data = file.stations[station]
	int door = session.door
	if ( data.users.contains( player ) || door != Crafting_Door( station, player ) )
		return true

	TraceResults trace = TraceLine( player.EyePosition(), station.GetOrigin() + <0,0,48>, player, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	if ( trace.fraction < 1.0 && trace.hitEnt != station )
		return true

	array<string> items = Crafting_Items( player, recipe, classic )
	if ( items.len() == 0 )
		return true

	if ( classic )
	{
		if ( !ClassicCrafting_Pay( player, recipe, items ) )
			return true
	}
	else
	{
		data.users.append( player )
		Remote_CallFunction_NonReplay( player, "ServerCallback_Replicator", station, true )
	}
	session.printing = true
	thread Crafting_Print( station, player, door, items )
	return true
}

void function Crafting_Print( entity station, entity player, int door, array<string> items )
{
	station.EndSignal( "OnDestroy" )
	array<string> sides = ["R", "C", "L"]
	string side = Crafting_DoorName( door )
	int pose = station.LookupPoseParameterIndex( "Open" + side )
	int nozzle = station.LookupAttachment( "FX_DOOR_OPEN_" + side )
	bool classic = Crafting_IsClassic( station )
	vector color = classic ? CLASSIC_COLOR : STATION_COLOR
	EmitSoundOnEntityOnlyToPlayer( station, player, classic ? "Crafting_Replicator_Start_1P" : "Crafting_V2_0_Replicator_Crafting_Start_1P" )
	EmitSoundOnEntityExceptToPlayer( station, player, classic ? "Crafting_Replicator_Start_3P" : "Crafting_V2_0_Replicator_Crafting_Start_3P" )
	entity pulse = StartParticleEffectOnEntityWithPos_ReturnEntity( station, GetParticleSystemIndex( classic ? CLASSIC_START : START_FX ), FX_PATTACH_POINT_FOLLOW_NOROTATE, station.LookupAttachment( "FX_LIGHT" ), <0,0,0>, <0,0,0> )
	EffectSetControlPointVector( pulse, 1, color )
	entity printer = StartParticleEffectOnEntityWithPos_ReturnEntity( station, GetParticleSystemIndex( PRINT_FX ), FX_PATTACH_POINT_FOLLOW, nozzle, <0,0,0>, <0,0,0> )
	EffectSetControlPointVector( printer, 1, color )
	StationData stationData = file.stations[station]
	if ( classic && stationData.printing == 0 )
		EmitSoundOnEntity( station, "Crafting_Replicator_CraftingLoop" )
	stationData.printing++

	float duration = classic ? CLASSIC_PRINT_DURATION : DISPENSER_PRINT_DURATION
	Remote_CallFunction_NonReplay( player, "ServerCallback_ReplicatorPrint", station, door, Time() + duration )
	wait duration

	stationData.printing--
	if ( classic )
	{
		if ( stationData.printing == 0 )
			StopSoundOnEntity( station, "Crafting_Replicator_CraftingLoop" )
		EmitSoundAtPosition( TEAM_ANY, station.GetAttachmentOrigin( nozzle ), "Crafting_Replicator_CraftingFinish", station )
	}
	EmitSoundAtPosition( TEAM_ANY, station.GetAttachmentOrigin( nozzle ), classic ? "Crafting_Replicator_DoorOpen" : "Crafting_V2_0_Replicator_Crafting_Finish_Eject", station )
	station.SetPoseParameterOverTime( pose, 1.0, DOOR_DURATION )
	StartParticleEffectOnEntity( station, GetParticleSystemIndex( OPEN_FX ), FX_PATTACH_POINT_FOLLOW, nozzle )

	float grace = max( 0.0, GetCurrentPlaylistVarFloat( "crafting_pickup_grace_period", 5.0 ) )
	float ejectTime = Time() + grace + GetCurrentPlaylistVarFloat( "crafting_auto_eject_time", 10.0 )
	array<entity> outputs
	if ( items[0] == CRAFTING_ARMOR )
		ClassicCrafting_GrantEvo( player )
	else if ( items[0] == "expired_banners" )
	{
		if ( IsValid( player ) )
		{
			foreach ( mate in Crafting_ExpiredBanners( player ) )
				RespawnBeacon_CollectBanner( player, mate )
		}
	}
	else
	{
		foreach ( index, ref in items )
		{
			LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
			string socket = "LOOT_" + sides[door] + (data.lootType == eLootType.AMMO ? "_AMMO_1" : "_MID")
			int attach = station.LookupAttachment( socket )
			vector angles = station.GetAttachmentAngles( attach )
			vector rotation = data.droppodRotate ? AnglesCompose( angles, <90,0,0> ) : angles
			vector origin = station.GetAttachmentOrigin( attach ) + AnglesToForward( rotation )
			if ( ref == "health_pickup_health_large" )
				origin -= AnglesToForward( angles ) * 5
			else if ( ref == "health_pickup_combo_large" )
				origin -= AnglesToUp( angles ) * 8
			else if ( items.len() == 2 )
				origin += AnglesToUp( angles ) * (index == 0 ? 10.5 : -14.0) - AnglesToRight( angles ) * 6

			entity loot = SpawnGenericLoot( ref, origin, rotation, Crafting_Count( data, classic ) )
			loot.SetParent( station, socket, true )
			loot.RemoveFromAllRealms()
			loot.AddToOtherEntitysRealms( station )
			if ( grace > 0.0 && IsValid( player ) )
				thread Crafting_ReserveLoot( loot, player, grace )
			outputs.append( loot )
		}
	}

	wait DOOR_DURATION
	if ( IsValid( printer ) )
		printer.Destroy()
	if ( IsValid( pulse ) )
		pulse.Destroy()

	bool eject = GetCurrentPlaylistVarBool( "crafting_auto_eject_enabled", true )
	while ( outputs.len() > 0 && (!eject || Time() < ejectTime) )
	{
		for ( int i = outputs.len() - 1; i >= 0; i-- )
		{
			if ( !IsValid( outputs[i] ) || outputs[i].GetParent() != station )
				outputs.remove( i )
		}
		wait 0.2
	}
	foreach ( loot in outputs )
	{
		if ( IsValid( loot ) && loot.GetParent() == station )
		{
			vector dir = Normalize( FlattenVec( loot.GetOrigin() - station.GetOrigin() ) )
			loot.ClearParent()
			FakePhysicsThrow( null, loot, dir * 110 + <0,0,40> )
		}
	}

	EmitSoundAtPosition( TEAM_ANY, station.GetAttachmentOrigin( nozzle ), classic ? "Crafting_Replicator_DoorClose" : "Crafting_V2_0_Replicator_Crafting_Close", station )
	station.SetPoseParameterOverTime( pose, 0.0, DOOR_DURATION )
	wait DOOR_DURATION
	file.stations[station].busyDoors.fastremovebyvalue( door )
}
void function Crafting_ReserveLoot( entity loot, entity player, float grace )
{
	loot.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDestroy" )
	loot.SetOwner( player )
	OnThreadEnd(
		function() : ( loot )
		{
			if ( IsValid( loot ) )
				loot.SetOwner( null )
		}
	)
	wait grace
}
#elseif CLIENT
void function Crafting_RegisterMapIcons( entity player )
{
	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.REPLICATOR, MINIMAP_OBJECT_RUI, Crafting_MapIcon, FULLMAP_OBJECT_RUI, Crafting_MapIcon )
}

void function Crafting_MapIcon( entity station, var rui )
{
	bool classic = Crafting_IsClassic( station )
	asset icon = Crafting_IsDrop( station ) ? $"rui/hud/gametype_icons/survival/crafting_workbench_airdrop_2" : $"rui/hud/gametype_icons/survival/crafting_workbench_2"
	if ( classic )
		icon = Crafting_IsDrop( station ) ? $"rui/hud/gametype_icons/survival/crafting_workbench_airdrop" : $"rui/hud/gametype_icons/survival/crafting_workbench"
	RuiSetImage( rui, "defaultIcon", icon )
	RuiSetImage( rui, "smallIcon", $"rui/hud/ping/icon_ping_crafting_2_hexagon" )
	RuiSetBool( rui, "hasSmallIcon", true )
	RuiSetImage( rui, "clampedDefaultIcon", $"" )
	RuiSetFloat3( rui, "iconColor", SrgbToLinear( ( Wildcard_Enabled() ? <64,224,208> : (classic ? CLASSIC_COLOR : STATION_COLOR) ) / 255.0 ) )
}

void function Crafting_OnPropCreated( entity station )
{
	if ( station.GetScriptName() != STATION && station.GetScriptName() != AIRDROP && !Crafting_IsClassic( station ) )
		return

	SetCallback_CanUseEntityCallback( station, Crafting_CanUse )
	AddEntityCallback_GetUseEntOverrideText( station, Crafting_UseText )
	thread Crafting_Hologram( station )
}

void function Crafting_OnPropDestroyed( entity station )
{
	file.used.fastremovebyvalue( station )
}

string function Crafting_UseText( entity station )
{
	if ( Wildcard_Enabled() )
		return "Choose a Wild Card"
	return file.used.contains( station ) ? Localize( "#DISPENSER_HAS_USED_PROMPT" ) : ""
}

void function Crafting_Hologram( entity station )
{
	station.EndSignal( "OnDestroy" )
	WaitFrame()
	if ( Wildcard_Enabled() && Crafting_IsDrop( station ) )
		thread Wildcard_Trails( station )
	while ( Crafting_IsDrop( station ) && station.GetSequence() == station.LookupSequence( "crafting_replicator_drop" ) )
		wait 0.1

	bool classic = Crafting_IsClassic( station )
	if ( Wildcard_Enabled() )
	{
		Wildcard_StationFX( station )
		return
	}

	vector color = classic ? CLASSIC_COLOR : STATION_COLOR
	int attach = station.LookupAttachment( "FX_LIGHT" )
	int holo = StartParticleEffectOnEntityWithPos( station, GetParticleSystemIndex( classic ? CLASSIC_HOLOGRAM : HOLOGRAM ), FX_PATTACH_POINT_FOLLOW_NOROTATE, attach, <0,0,0>, <-90,0,0> )
	EffectSetControlPointVector( holo, 1, color )
	int beam = -1
	if ( GetCurrentPlaylistVarBool( "crafting_dispensers_locationbeam", true ) )
	{
		beam = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( classic ? CLASSIC_BEAM : BEAM ), station.GetOrigin(), station.GetAngles() )
		EffectSetControlPointVector( beam, 1, color )
	}
	OnThreadEnd(
		function() : ( holo, beam )
		{
			if ( EffectDoesExist( holo ) )
				EffectStop( holo, false, true )
			if ( beam != -1 && EffectDoesExist( beam ) )
				EffectStop( beam, false, true )
		}
	)
	while ( !file.used.contains( station ) )
		wait 0.2
}

void function ServerCallback_ReplicatorPrint( entity station, int door, float endTime )
{
	entity player = GetLocalClientPlayer()
	if ( IsValid( station ) && IsAlive( player ) && player == GetLocalViewPlayer() && endTime > Time() )
		thread Crafting_ShowPrintTimer( station, player, door, endTime )
}

void function Crafting_ShowPrintTimer( entity station, entity player, int door, float endTime )
{
	station.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )

	bool classic = Crafting_IsClassic( station )
	float duration = classic ? CLASSIC_PRINT_DURATION : DISPENSER_PRINT_DURATION
	int nozzle = station.LookupAttachment( "FX_DOOR_OPEN_" + Crafting_DoorName( door ) )
	var timer = CreateWaypointRui( $"ui/waypoint_status_timer_entpos.rpak", 200 )
	OnThreadEnd(
		function() : ( timer )
		{
			RuiDestroy( timer )
		}
	)

	RuiSetFloat3( timer, "targetPos", station.GetAttachmentOrigin( nozzle ) )
	RuiSetBool( timer, "hasFocus", true )
	RuiSetImage( timer, "animImage", $"" )
	RuiTrackFloat3( timer, "playerAngles", player, RUI_TRACK_CAMANGLES_FOLLOW )
	RuiSetString( timer, "topLabelText", Localize( "#CRAFTING_FEATURE_GENERIC_TITLE" ) )
	RuiSetImage( timer, "iconImage", $"rui/hud/gametype_icons/survival/crafting_workbench" )
	RuiSetFloat3( timer, "iconColor", SrgbToLinear( (classic ? CLASSIC_COLOR : STATION_COLOR) / 255.0 ) )
	RuiSetFloat( timer, "iconSize", 56.0 )
	RuiSetFloat( timer, "iconSizePinned", 56.0 )
	RuiSetFloat( timer, "pingOpacity", 1.0 )
	RuiSetBool( timer, "useInactiveScalar", false )
	RuiSetGameTime( timer, "startTime", endTime - duration )
	RuiSetGameTime( timer, "countdownGoalTime", endTime )
	PlayerMatchState_RuiTrackInt( timer, "matchStateCurrent", player )
	wait max( 0.0, endTime - Time() )
}

void function ServerCallback_Replicator( entity station, bool used )
{
	if ( !IsValid( station ) )
		return
	if ( used )
	{
		if ( !file.used.contains( station ) )
			file.used.append( station )
		return
	}

	entity player = GetLocalClientPlayer()
	if ( player != GetLocalViewPlayer() || !Crafting_CanUse( player, station ) || IsCommsMenuActive() )
	{
		player.ClientCommand( "CraftItem " + station.GetEncodedEHandle() + " cancel" )
		return
	}

	file.current = station
	CommsMenu_OpenMenuTo( player, eChatPage.CRAFTING, eCommsMenuStyle.CRAFTING )
	thread Crafting_MonitorMenu( player, station )
}

void function Crafting_MonitorMenu( entity player, entity station )
{
	float deadline = Time() + MENU_TIMEOUT
	while ( file.current == station && IsCommsMenuActive() && CommsMenu_GetCurrentCommsMenu() == eCommsMenuStyle.CRAFTING )
	{
		if ( !IsValid( station ) || !IsValid( player ) || !Crafting_CanUse( player, station ) || Time() > deadline )
		{
			CommsMenu_Shutdown( true )
			break
		}
		WaitFrame()
	}
	if ( file.current == station )
	{
		if ( IsValid( player ) && IsValid( station ) )
			player.ClientCommand( "CraftItem " + station.GetEncodedEHandle() + " cancel" )
		file.current = null
	}
}

bool function Crafting_IsClassicMenu()
{
	return IsValid( file.current ) && Crafting_IsClassic( file.current )
}

bool function Crafting_Select( int recipe )
{
	entity player = GetLocalClientPlayer()
	if ( !IsValid( file.current ) || recipe < 0 || recipe >= Crafting_OptionCount( Crafting_IsClassicMenu() ) )
		return false

	bool classic = Crafting_IsClassicMenu()
	array<string> items = Crafting_Items( player, recipe, classic )
	if ( items.len() == 0 || (classic && !ClassicCrafting_Available( player, recipe, items )) )
		return false

	player.ClientCommand( "CraftItem " + file.current.GetEncodedEHandle() + " " + recipe )
	file.current = null
	return true
}

void function Crafting_SetOption( var menu, string handleArg, int recipe )
{
	bool classic = Crafting_IsClassicMenu()
	array<string> items = Crafting_Items( GetLocalViewPlayer(), recipe, classic )
	if ( classic )
	{
		var icon = RuiCreateNested( menu, handleArg, $"ui/comms_menu_icon_crafting.rpak" )
		ClassicCrafting_SetOption( icon, recipe, items )
		return
	}

	var rui = RuiCreateNested( menu, handleArg, $"ui/crafting_dispensers.rpak" )
	RuiSetBool( rui, "isEnabled", items.len() > 0 )
	RuiSetBool( rui, "isCrafting2pt0", true )
	RuiSetInt( rui, "cost", 0 )
	if ( recipe == eRecipe.BANNERS )
	{
		RuiSetImage( rui, "icon", $"rui/hud/gametype_icons/survival/perk_craftable_banner_double_generic" )
		return
	}

	RuiSetBool( rui, "isAmmo", recipe == eRecipe.AMMO )
	if ( items.len() == 0 )
		RuiSetImage( rui, "icon", $"rui/hud/gametype_icons/survival/sur_ammo_blank" )
	foreach ( i, ref in items )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
		RuiSetImage( rui, i == 0 ? "icon" : "altIcon", data.hudIcon )
		RuiSetInt( rui, "tier", data.tier )
		if ( recipe == eRecipe.AMMO )
			RuiSetInt( rui, i == 0 ? "ammoAmount" : "ammoAmountAlt", Crafting_Count( data ) )
	}
}

string[2] function Crafting_GetPrompts( entity player, int recipe )
{
	string[2] text
	bool classic = Crafting_IsClassicMenu()
	array<string> items = Crafting_Items( player, recipe, classic )
	if ( classic )
		return ClassicCrafting_GetPrompts( recipe, items )

	if ( recipe == eRecipe.BANNERS )
	{
		text[0] = Localize( "#BANNER" )
		if ( !Crafting_HasSupport( player ) )
			text[1] = Localize( "#DISPENSER_BANNER_NOSUPPORT_DESC" )
		else if ( items.len() == 0 )
			text[1] = Localize( "#DISPENSER_BANNER_NOBANNER_DESC" )
		else
			text[1] = Localize( "#REPLICATER_CRAFT_BANNER_DESCRIPTION" )
	}
	else if ( items.len() == 0 )
	{
		text[0] = Localize( "#LOOT_CAT_AMMO" )
	}
	else
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( items[0] )
		text[0] = Localize( data.pickupString )
		text[1] = Localize( data.desc )
		if ( items.len() > 1 )
		{
			text[1] = text[0] + " + " + Localize( SURVIVAL_Loot_GetLootDataByRef( items[1] ).pickupString )
			text[0] = Localize( "#LOOT_CAT_AMMO" )
		}
	}
	return text
}
#endif
