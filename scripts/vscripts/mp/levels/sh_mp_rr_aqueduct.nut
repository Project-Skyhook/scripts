//=========================================================
//	mp/levels/sh_mp_rr_aqueduct.nut
//	Arenas Overflow (Aqueduct) Map Init
//=========================================================

global function ShInit_Aqueduct
global function CodeCallback_MapInit

void function CodeCallback_MapInit()
{
	ShInit_Aqueduct()
}

void function ShInit_Aqueduct()
{
	SetVictorySequencePlatformModel( $"mdl/dev/empty_model.rmdl", < 0, 0, -10 >, < 0, 0, 0 > )
	#if CLIENT
		SetVictorySequenceLocation( < 0, 0, 512 >, < 0, 0, 0 > )
	#endif
}
