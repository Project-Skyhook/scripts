#if SERVER
global function CodeCallback_MapInit
#elseif CLIENT
global function ClientCodeCallback_MapInit
#endif

const float TROPICS_PLANE_HEIGHT = 26000.0

void function Tropics_MapInit()
{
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
	SURVIVAL_SetPlaneHeight( TROPICS_PLANE_HEIGHT )
	SURVIVAL_SetAirburstHeight( 2500 )
	SURVIVAL_SetMapCenter( <5000, 9000, 0> )
	if ( !GetCurrentPlaylistVarBool( "jump_from_plane_enabled", true ) )
		AddCallback_EntitiesDidLoad( Tropics_GroundStart )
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
