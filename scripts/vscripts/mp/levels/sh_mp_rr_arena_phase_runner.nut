//=========================================================
//	mp/levels/sh_mp_rr_arena_phase_runner.nut
//	Arenas Phase Runner Map Init (Backported from S21)
//=========================================================

global function ShInit_PhaseRunner
global function CodeCallback_MapInit

void function CodeCallback_MapInit()
{
	ShInit_PhaseRunner()
	#if SERVER
		AddCallback_OnExitWarpGate( PhaseRunner_OnEntityExitWarpGate )
		AddSpawnCallbackEditorClass( "trigger_multiple", "trigger_warp_gate", PhaseRunner_CreatePingVolume )
	#endif
}

void function ShInit_PhaseRunner()
{
	SetVictorySequencePlatformModel( $"mdl/dev/empty_model.rmdl", < 0, 0, -10 >, < 0, 0, 0 > )
	#if CLIENT
		SetVictorySequenceLocation( < 26112, 17800, -1310 >, < 0, 0, 0 > )
	#endif
}

#if SERVER
void function PhaseRunner_OnEntityExitWarpGate( entity entranceTrig, entity player )
{
	if ( IsValid( player ) )
		EmitSoundAtPosition( TEAM_ANY, player.GetOrigin(), "PhaseGate_Exit_Sky_3P", player )
}

void function PhaseRunner_CreatePingVolume( entity trig )
{
	if ( !IsValid( trig ) )
		return

	CreateTraceBlockerVolume( trig.GetOrigin(), 140.0, false, CONTENTS_BLOCK_PING | CONTENTS_NOGRAPPLE, TEAM_MILITIA, "pr_pingvol" )
}
#endif
