//=========================================================
//	mp/levels/cl_mp_rr_olympus.nut
//	Olympus Client Map Init
//=========================================================

global function ClientCodeCallback_MapInit
global function MinimapLabelsOlympus

void function ClientCodeCallback_MapInit()
{
	Olympus_MapInit_Common()
	MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_olympus.rpak" )
	MinimapLabelsOlympus()
}

void function MinimapLabelsOlympus()
{
	SURVIVAL_AddMinimapLevelLabel( "DOCKS", 0.36, 0.14, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "CARRIER", 0.25, 0.25, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "OASIS", 0.15, 0.37, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "POWER GRID", 0.51, 0.19, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "RIFT", 0.67, 0.23, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "TURBINE", 0.37, 0.38, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "ENERGY DEPOT", 0.55, 0.35, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "GARDENS", 0.80, 0.37, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "ESTATES", 0.29, 0.54, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "HAMMOND LABS", 0.48, 0.50, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "GROW TOWERS", 0.78, 0.55, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "ELYSIUM", 0.15, 0.61, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "HYDROPONICS", 0.21, 0.72, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "SOLAR ARRAY", 0.54, 0.69, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "BONSAI PLAZA", 0.45, 0.83, 0.55 )
	SURVIVAL_AddMinimapLevelLabel( "ORBITAL CANNON", 0.77, 0.77, 0.55 )
}
