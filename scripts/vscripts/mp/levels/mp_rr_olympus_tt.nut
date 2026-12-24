//=========================================================
//	mp/levels/mp_rr_olympus_tt.nut
//	Olympus Fight Night (Pathfinder TT) Server Map Init
//=========================================================

global function CodeCallback_MapInit

void function CodeCallback_MapInit()
{
	Olympus_MapInit_Common()
	MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_olympus_tt.rpak" )
	PathTT_Init()
}
