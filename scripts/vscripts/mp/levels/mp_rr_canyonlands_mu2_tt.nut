//=========================================================
//	mp/levels/mp_rr_canyonlands_mu2_tt.nut
//	Kings Canyon Season 5 Crypto Town Takeover Server Map Init
//=========================================================

global function CodeCallback_MapInit

void function CodeCallback_MapInit()
{
	Canyonlands_MapInit_Common()
	MapZones_RegisterDataTable( $"datatable/map_zones/zones_mp_rr_canyonlands_mu2_tt.rpak" )

	InitOctaneTownTakeover()
	thread InitWraithAudioLog()
	thread PlaceOctaneTownTakeoverLoot()

	CryptoTT_Init()

	SURVIVAL_SetMapCenter( < 4000, 3000, 0 > )
}
