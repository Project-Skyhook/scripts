#if SERVER
global function CodeCallback_MapInit
#elseif CLIENT
global function ClientCodeCallback_MapInit
#endif

const float TROPICS_PLANE_HEIGHT = 26000.0
const asset CANNON_HOLOGRAM = $"mdl/fx/hologram_gravity_cannon.rmdl"
const asset CANNON_READY = $"P_gravity_canon_spawnpoint"
const asset CANNON_CHARGE = $"P_toy_gravity_cannon_charge"
const float CANNON_LAUNCH_DELAY = 1.0

void function Tropics_MapInit()
{
	PrecacheModel( CANNON_HOLOGRAM )
	PrecacheParticleSystem( CANNON_READY )
	PrecacheParticleSystem( CANNON_CHARGE )
	if ( GetMapName() == "mp_rr_tropic_island_mu2" )
	{
		MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_tropic_island_mu2.rpak" )
		SetVictorySequencePlatformModel( $"mdl/celebration/modes_victory_podium_01/modes_victory_podium_base_01.rmdl", <0, 0, -10>, <0, 0, 0> )
	}
	else
	{
		MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_tropic_island.rpak" )
		SetVictorySequencePlatformModel( $"mdl/levels_terrain/mp_rr_tropic/tropic_victory_platform.rmdl", <0, 0, -10>, <0, 0, 0> )
	}
}

#if SERVER
void function CodeCallback_MapInit()
{
	Tropics_MapInit()
	RegisterSignal( "TropicsCannonFire" )
	AddCallback_EntitiesDidLoad( Tropics_SetupCannons )
	SURVIVAL_SetPlaneHeight( TROPICS_PLANE_HEIGHT )
	SURVIVAL_SetAirburstHeight( 2500 )
	SURVIVAL_SetMapCenter( <5000, 9000, 0> )
	if ( !GetCurrentPlaylistVarBool( "jump_from_plane_enabled", true ) )
		AddCallback_EntitiesDidLoad( Tropics_GroundStart )
}

struct
{
	table<entity, vector> landings
	table<entity, bool> charging
	table<entity, bool> airborne
} cannons

void function Tropics_SetupCannons()
{
	// Control and FreeDM boundaries cut across six MU2 routes in Survival.
	if ( GameRules_GetGameMode() == SURVIVAL && GetMapName() == "mp_rr_tropic_island_mu2" )
	{
		foreach ( entity brush in GetEntArrayByClass_Expensive( "func_brush" ) )
		{
			string kind = GetEditorClass( brush )
			if ( kind == "func_brush_control_wall" || kind == "func_brush_freedm_wall" )
			{
				brush.NotSolid()
				brush.Hide()
			}
		}
	}

	// Some landings are one-way. The map supplies a destination for every launch.
	array<entity> pads
	foreach ( entity prop in GetEntArrayByClass_Expensive( "prop_dynamic" ) )
	{
		if ( prop.GetModelName() == $"mdl/props/gravity_cannon/gravity_cannon_v21_base_w.rmdl" )
			pads.append( prop )
	}

	foreach ( entity marker in GetEntArrayByClass_Expensive( "script_ref" ) )
	{
		if ( GetEditorClass( marker ) != "script_gravity_cannon" )
			continue

		vector origin = marker.GetOrigin()
		foreach ( entity pad in pads )
		{
			int attach = pad.LookupAttachment( "fx_center" )
			vector center = pad.GetAttachmentOrigin( attach )
			if ( Distance( center, origin ) > 128.0 )
				continue

			pad.SetScriptName( "gravity_cannon" )
			pad.Anim_Play( "gravity_cannon_idle_hum" )

			entity trigger = CreateEntity( "trigger_cylinder" )
			trigger.SetOrigin( origin )
			trigger.SetRadius( 116 )
			trigger.SetAboveHeight( 96 )
			trigger.SetBelowHeight( 144 )
			trigger.kv.triggerFilterNpc = "none"
			trigger.kv.triggerFilterPlayer = "all"
			trigger.kv.triggerFilterNonCharacter = 0
			trigger.SetOwner( pad )
			trigger.SetScriptName( "gravity_cannon_launch" )
			DispatchSpawn( trigger )
			cannons.landings[trigger] <- StringToVector( marker.GetValueForKey( "landing_location" ) )
			cannons.charging[trigger] <- false
			trigger.SetEnterCallback( Tropics_OnCannonEnter )
			break
		}
	}
}

bool function Tropics_CanLaunch( entity player )
{
	if ( !IsValid( player ) || !player.IsPlayer() || !IsAlive( player ) || player in cannons.airborne )
		return false

	return !player.IsPhaseShifted() && !player.ContextAction_IsActive() && !player.IsZiplining() && !player.Player_IsFreefalling() && !IsValid( player.GetParent() )
}

void function Tropics_OnCannonEnter( entity trigger, entity player )
{
	if ( !cannons.charging[trigger] && Tropics_CanLaunch( player ) )
		thread Tropics_FireCannon( trigger )
}

void function Tropics_FireCannon( entity trigger )
{
	trigger.EndSignal( "OnDestroy" )
	entity pad = trigger.GetOwner()
	pad.EndSignal( "OnDestroy" )
	pad.Signal( "TropicsCannonFire" )
	pad.EndSignal( "TropicsCannonFire" )
	cannons.charging[trigger] = true
	pad.Anim_Play( "gravity_cannon_fireA" )
	// Both maps already place the idle effect at every pad.
	int attach = pad.LookupAttachment( "fx_center" )
	StartParticleEffectOnEntity( pad, GetParticleSystemIndex( CANNON_CHARGE ), FX_PATTACH_POINT_FOLLOW, attach )
	EmitSoundOnEntity( pad, "GravityCannon_Charge" )
	wait CANNON_LAUNCH_DELAY

	cannons.charging[trigger] = false
	bool launched = false
	foreach ( entity player in trigger.GetTouchingEntities() )
	{
		if ( !Tropics_CanLaunch( player ) )
			continue

		thread Tropics_LaunchPlayer( player, cannons.landings[trigger] )
		launched = true
	}
	EmitSoundOnEntity( pad, launched ? "GravityCannon_Launch" : "GravityCannon_Launch_Empty" )

	float remaining = pad.GetSequenceDuration( "gravity_cannon_fireA" ) - CANNON_LAUNCH_DELAY
	if ( remaining > 0.0 )
		wait remaining
	pad.Anim_Play( "gravity_cannon_idle_hum" )
}

void function Tropics_LaunchPlayer( entity player, vector landing )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	cannons.airborne[player] <- true
	OnThreadEnd(
		void function() : ( player )
		{
			delete cannons.airborne[player]
			if ( IsValid( player ) )
			{
				StopSoundOnEntity( player, "GravityCannon_Travel_1p" )
				StopSoundOnEntity( player, "GravityCannon_Travel_3p" )
			}
		}
	)

	// Keep the downhill end of each arc steep enough to clear the ramp.
	vector delta = landing - player.GetOrigin()
	float gravity = max( 1.0, GetConVarFloat( "sv_gravity" ) )
	float duration = sqrt( 2.0 * ( 0.8 * delta.Length2D() + fabs( delta.z ) ) / gravity )
	vector velocity = delta / duration + <0, 0, 0.5 * gravity * duration>
	player.SetVelocity( velocity )
	EmitSoundOnEntityOnlyToPlayer( player, player, "GravityCannon_Travel_1p" )
	EmitSoundOnEntityExceptToPlayer( player, player, "GravityCannon_Travel_3p" )

	// Slow the final approach so the sloped pad cannot bounce the player past it.
	float deadline = Time() + duration + 0.5
	do
	{
		WaitFrame()
		if ( player.IsOnGround() || player.IsZiplining() || player.Player_IsFreefalling() || IsValid( player.GetParent() ) )
			break

		vector remaining = landing - player.GetOrigin()
		if ( remaining.Length() < 360.0 && player.GetVelocity().z < 0 && remaining.Dot( player.GetVelocity() ) > 0 )
		{
			float approach = 0.45
			player.SetVelocity( remaining / approach + <0, 0, 0.5 * gravity * approach> )
			wait approach
			break
		}
	} while ( Time() < deadline )
	wait 0.5
}

void function Tropics_GroundStart()
{
	// The original start is overhead. FindOpenSpotAround only searches 320 units below it.
	entity start = GetEnt( "info_player_start" )
	vector origin = start.GetOrigin()
	foreach ( vector top in [ origin, origin + <512, 0, 0>, origin - <512, 0, 0>, origin + <0, 512, 0>, origin - <0, 512, 0> ] )
	{
		TraceResults ground = TraceHull( top, <top.x, top.y, -2048>, <-20, -20, 0>, <20, 20, 80>, null, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( ground.startSolid || ground.fraction >= 1.0 || ground.surfaceNormal.z < 0.7 )
			continue

		vector point = ground.endPos + <0, 0, 2>
		if ( !IsPointOutOfBounds( point ) )
		{
			start.SetOrigin( point )
			break
		}
	}
}
#elseif CLIENT
void function ClientCodeCallback_MapInit()
{
	Tropics_MapInit()
	Freefall_SetPlaneHeight( TROPICS_PLANE_HEIGHT )
	Freefall_SetDisplaySeaHeightForLevel( 0.0 )
	SetVictorySequenceLocation( <5000, 9000, 5400>, <0, 180, 0> )
	RegisterWaitingForPlayersCamera( GetMapName(), <-104, 4272, 20436>, <62, 43, 0> )
	RegisterWaitingForPlayersCamera( GetMapName(), <26858, -11600, 9500>, <23, 137, 0> )

	if ( GetMapName() == "mp_rr_tropic_island_mu2" )
		Tropics_UpdatedLabels()
	else
		Tropics_OriginalLabels()
}

void function Tropics_UpdatedLabels()
{
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_6_AMP_STATION_A_SHORT", 0.75, 0.11, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_7_LIGHTNING_ROD", 0.80, 0.23, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_6_COMMANDCENTER", 0.64, 0.30, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_2_CHECKPOINT", 0.31, 0.31, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_2_NORTHPAD", 0.26, 0.16, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_6_WALL", 0.51, 0.15, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_12_BAROMETER", 0.35, 0.73, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_11_CENOTE", 0.17, 0.70, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_1_MILL", 0.15, 0.47, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_6_AMP_STATION_B_SHORT", 0.37, 0.47, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_4_CASCADE", 0.51, 0.38, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_1_DOWNED_BEAST", 0.11, 0.29, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_16_LAUNCHPAD", 0.77, 0.63, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_1_COAST", 0.82, 0.77, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_16_PYLON_SHORT", 0.58, 0.69, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_14_ECHO", 0.49, 0.90, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_15_ECHOHQ", 0.65, 0.82, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_8_STORMCATCHER", 0.74, 0.42, 0.5 )
}

void function Tropics_OriginalLabels()
{
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_7_LIGHTNING_ROD", 0.87, 0.16, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_7_HIGHPOINT", 0.75, 0.11, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_8_THUNDERWATCH", 0.79, 0.26, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_6_COMMANDCENTER", 0.64, 0.30, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_2_CHECKPOINT", 0.31, 0.31, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_2_NORTHPAD", 0.26, 0.16, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_6_WALL", 0.51, 0.15, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_12_BAROMETER", 0.35, 0.73, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_11_CENOTE", 0.17, 0.70, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_1_MILL", 0.15, 0.47, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_4_CASCADE", 0.51, 0.38, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_16_LAUNCHPAD", 0.77, 0.63, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_1_FISH_FARMS", 0.82, 0.82, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_10_ANTENNA", 0.58, 0.69, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_15_SHIPFALL", 0.49, 0.90, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_15_GALESTATION", 0.65, 0.82, 0.5 )
	SURVIVAL_AddMinimapLevelLabel( "#TRO_ZONE_8_STORMCATCHER", 0.74, 0.42, 0.5 )
}
#endif
