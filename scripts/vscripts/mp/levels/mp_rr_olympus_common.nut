//=========================================================
//	mp/levels/mp_rr_olympus_common.nut
//	Olympus Shared Level Logic (Vehicle Barriers, Phase Runner, Safe Void)
//	Backported from Season 21 Respawn logic for Skyhook
//=========================================================

global function Olympus_MapInit_Common

#if SERVER
const float OLYMPUS_KILL_PLANE_Z = -14000.0
#endif

void function Olympus_MapInit_Common()
{
	printt( "Olympus_MapInit_Common" )

	SetVictorySequencePlatformModel( $"mdl/rocks/victory_platform.rmdl", < 0, 0, -10 >, < 0, 0, 0 > )

	#if SERVER
		FlagSet( "DisableDropships" )
		svGlobal.evacEnabled = false

		SURVIVAL_SetPlaneHeight( 12500 )
		SURVIVAL_SetAirburstHeight( 2500 )
		SURVIVAL_SetMapCenter( < 0, 0, 0 > )
		SURVIVAL_SetMapDelta( 4900 )

		AddCallback_EntitiesDidLoad( Olympus_EntitiesDidLoad )
		AddCallback_OnExitWarpGate( Olympus_OnExitWarpGate )
		thread Olympus_KillPlayersUnderMap_Thread()
	#endif

	#if CLIENT
		Freefall_SetPlaneHeight( 12500 )
		Freefall_SetDisplaySeaHeightForLevel( -11500.0 )

		SetVictorySequenceLocation( < -10000.0, 15000.0, -5000.0 >, < 0, 180, 0 > )
		SetVictorySequenceSunSkyIntensity( 1.2, 3.0 )

		if ( !IsPVEMode() )
			SetMapFeatureItem( 300, "#SUPPLY_DROP", "#SUPPLY_DROP_DESC", $"rui/hud/gametype_icons/survival/supply_drop" )

		SetMinimapBackgroundTileImage( $"overviews/mp_rr_olympus_bg" )
		AddCallback_OnEnumStaticPropRui( Olympus_FilterMissingStaticPropRui )
	#endif
}

#if CLIENT
bool function Olympus_FilterMissingStaticPropRui( StaticPropRui propRui )
{
	// Skip S7 Olympus decorative RUIs (bonsai/fish signs) whose .rpak assets are not present in S3
	if ( propRui.ruiName.find( "olympus_bonsai" ) != -1 || propRui.ruiName.find( "olympus_fish" ) != -1 )
		return true

	return false
}
#endif // CLIENT

#if SERVER
void function Olympus_EntitiesDidLoad()
{
	foreach ( entity brush in GetEntArrayByScriptName( "vehicle_fence_01" ) )
	{
		if ( IsValid( brush ) )
			brush.NotSolid()
	}
}

void function Olympus_OnExitWarpGate( entity entranceTrig, entity player )
{
	if ( IsValid( player ) )
		EmitSoundAtPosition( TEAM_ANY, player.GetOrigin(), "PhaseGate_Exit_Sky_3P", player )
}

void function Olympus_KillPlayersUnderMap_Thread()
{
	while ( true )
	{
		foreach ( entity player in GetPlayerArray_Alive() )
		{
			if ( !IsValid( player ) )
				continue

			if ( player.GetOrigin().z < OLYMPUS_KILL_PLANE_Z )
			{
				player.TakeDamage( player.GetMaxHealth() + 1000, svGlobal.worldspawn, svGlobal.worldspawn, { damageSourceId = eDamageSourceId.fall, scriptType = DF_BYPASS_SHIELD | DF_INSTANT } )
			}
		}

		wait 0.5
	}
}
#endif // SERVER
