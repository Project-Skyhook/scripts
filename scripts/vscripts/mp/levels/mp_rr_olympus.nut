//=========================================================
//	mp/levels/mp_rr_olympus.nut
//	Olympus Server Map Init
//=========================================================

global function CodeCallback_MapInit

void function CodeCallback_MapInit()
{
	Olympus_MapInit_Common()
	MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_olympus.rpak" )
}
