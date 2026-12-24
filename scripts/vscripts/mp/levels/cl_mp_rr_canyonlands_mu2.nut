//=========================================================
//	mp/levels/cl_mp_rr_canyonlands_mu2.nut
//	Kings Canyon Season 5 (MU2) Client Map Init
//=========================================================

global function ClientCodeCallback_MapInit
global function MinimapLabelsCanyonlandsMU2

void function ClientCodeCallback_MapInit()
{
	Canyonlands_MapInit_Common()
	MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_canyonlands_mu2.rpak" )
	MinimapLabelsCanyonlandsMU2()

	RegisterSignal( "RoarStop" )
	AddCallback_GameStateEnter( eGameState.WinnerDetermined, MU2_OnWinnerDetermined )
}

void function MinimapLabelsCanyonlandsMU2()
{
	SURVIVAL_AddMinimapLevelLabel( "CAPACITOR", 0.77, 0.30, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "THE RIG", 0.87, 0.25, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "SALVAGE", 0.36, 0.75, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "SWAMPS", 0.93, 0.50, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "HYDRO DAM", 0.79, 0.62, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "LABS", 0.81, 0.51, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "WATER TREATMENT", 0.56, 0.91, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "RUNOFF", 0.13, 0.40, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "THE PIT", 0.24, 0.32, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "REPULSOR", 0.78, 0.74, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "ARTILLERY", 0.54, 0.15, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "AIRBASE", 0.13, 0.56, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "BUNKER", 0.34, 0.45, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "CONTAINMENT", 0.40, 0.30, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "THE CAGE", 0.66, 0.53, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "SLUM LAKES", 0.16, 0.23, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "MARKET", 0.49, 0.68, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "GAUNTLET", 0.16, 0.70, 0.55 )
}

void function MU2_OnWinnerDetermined()
{
	foreach ( entity fx in GetEntArrayByScriptName( "wraith_tt_portal_fx" ) )
	{
		if ( IsValid( fx ) )
			fx.Destroy()
	}
}
