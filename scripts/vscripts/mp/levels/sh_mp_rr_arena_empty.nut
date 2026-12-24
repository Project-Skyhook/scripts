//=========================================================
//	mp/levels/sh_mp_rr_arena_empty.nut
//	Arenas Empty Map Init
//=========================================================

global function ShInit_ArenaEmpty
global function CodeCallback_MapInit

void function CodeCallback_MapInit()
{
	ShInit_ArenaEmpty()
}

void function ShInit_ArenaEmpty()
{
	SetVictorySequencePlatformModel( $"mdl/dev/empty_model.rmdl", < 0, 0, -10 >, < 0, 0, 0 > )
	#if CLIENT
		SetVictorySequenceLocation( < 0, 0, 512 >, < 0, 0, 0 > )
	#endif
}
