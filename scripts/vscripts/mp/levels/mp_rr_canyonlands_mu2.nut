//=========================================================
//	mp/levels/mp_rr_canyonlands_mu2.nut
//	Kings Canyon Season 5 (MU2) Server Map Init
//=========================================================

global function CodeCallback_MapInit

void function CodeCallback_MapInit()
{
	Canyonlands_MapInit_Common()
	MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_canyonlands_mu2.rpak" )

	InitOctaneTownTakeover()
	thread InitWraithAudioLog()
	thread PlaceOctaneTownTakeoverLoot()

	SURVIVAL_SetMapCenter( < 4000, 3000, 0 > )
}
