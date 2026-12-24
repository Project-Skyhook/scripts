//=========================================================
//	mp/levels/sh_pathfinder_tt_common.nut
//	Olympus Fight Night Boxing Ring (Melee-Only Arena)
//	Backported from Season 21 Respawn logic for Skyhook
//=========================================================

global function PathTT_Init

const string PLAYER_PASS_THROUGH_RING_SHIELD_SOUND = "Player_Enter_Ring_v1"
const string PLAYER_ENTER_RING_BELL = "Player_Enter_Ring_v2"

const string FLAG_ARENA_LIGHTS_01 = "arena_lights_01"
const string FLAG_ARENA_LIGHTS_02 = "arena_lights_02"
const string FLAG_ARENA_LIGHTS_03 = "arena_lights_03"
const string FLAG_ARENA_LIGHTS_04 = "arena_lights_04"
const string FLAG_ARENA_TOP_GLOVES = "arena_top_gloves"
const string FLAG_ARENA_TOP_TEXT = "arena_top_text"
const string FLAG_ARENA_ROPES = "arena_ropes"

#if SERVER
const float PATH_TT_BELL_DING_DEBOUNCE = 1.0
#endif

struct
{
	#if SERVER
		array< entity > playersInRing
		vector          centerRingSoundOrigin
		float           lastBellDingTime = -10.0
	#endif
} file

void function PathTT_Init()
{
	FlagInit( FLAG_ARENA_LIGHTS_01 )
	FlagInit( FLAG_ARENA_LIGHTS_02 )
	FlagInit( FLAG_ARENA_LIGHTS_03 )
	FlagInit( FLAG_ARENA_LIGHTS_04 )
	FlagInit( FLAG_ARENA_TOP_GLOVES )
	FlagInit( FLAG_ARENA_TOP_TEXT )
	FlagInit( FLAG_ARENA_ROPES )

	AddCallback_EntitiesDidLoad( PathTT_EntitiesDidLoad )
}

void function PathTT_EntitiesDidLoad()
{
	array< entity > enterTrigArr = GetEntArrayByScriptName( "path_tt_ring_trig" )
	if ( enterTrigArr.len() == 0 || !IsValid( enterTrigArr[ 0 ] ) )
		return

	#if SERVER
		entity ringTrig = enterTrigArr[ 0 ]
		file.centerRingSoundOrigin = ringTrig.GetOrigin()

		ringTrig.SetEnterCallback( PathTT_OnEnterRingTrigger )
		ringTrig.SetLeaveCallback( PathTT_OnExitRingTrigger )

		AddCallback_OnPlayerKilled( PathTT_OnPlayerKilled )
		thread PathTT_AlternateHolograms()
	#endif
}

#if SERVER
void function PathTT_AlternateHolograms()
{
	array< string > flagsToSet = [ FLAG_ARENA_TOP_GLOVES, FLAG_ARENA_TOP_TEXT ]
	int curIdx = 0
	while ( true )
	{
		FlagSet( flagsToSet[ curIdx ] )
		FlagClear( flagsToSet[ 1 - curIdx ] )
		wait 5.0
		curIdx = 1 - curIdx
	}
}

void function PathTT_OnEnterRingTrigger( entity trigger, entity ent )
{
	if ( !IsValid( ent ) || !ent.IsPlayer() || !IsAlive( ent ) )
		return

	if ( file.playersInRing.contains( ent ) )
		return

	file.playersInRing.append( ent )

	if ( file.playersInRing.len() == 1 )
	{
		FlagSet( FLAG_ARENA_LIGHTS_01 )
		FlagSet( FLAG_ARENA_LIGHTS_02 )
		FlagSet( FLAG_ARENA_LIGHTS_03 )
		FlagSet( FLAG_ARENA_LIGHTS_04 )
		FlagSet( FLAG_ARENA_ROPES )
	}

	if ( Time() - file.lastBellDingTime > PATH_TT_BELL_DING_DEBOUNCE )
	{
		EmitSoundAtPosition( TEAM_UNASSIGNED, file.centerRingSoundOrigin, PLAYER_ENTER_RING_BELL, trigger )
		file.lastBellDingTime = Time()
	}

	EmitSoundOnEntity( ent, PLAYER_PASS_THROUGH_RING_SHIELD_SOUND )

	// Enforce melee-only combat while inside the Fight Night boxing ring
	HolsterAndDisableWeapons( ent )
	thread PathTT_KeepWeaponsHolsteredThink( ent )
}

void function PathTT_KeepWeaponsHolsteredThink( entity player )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	while ( IsValid( player ) && file.playersInRing.contains( player ) )
	{
		entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( IsValid( activeWeapon ) && !activeWeapon.IsWeaponMelee() )
		{
			string weaponClass = activeWeapon.GetWeaponClassName()
			if ( weaponClass != "mp_ability_consumable" )
				player.HolsterWeapon()
		}

		wait 0.1
	}
}

void function PathTT_OnExitRingTrigger( entity trigger, entity ent )
{
	if ( !IsValid( ent ) || !ent.IsPlayer() )
		return

	if ( !file.playersInRing.contains( ent ) )
		return

	file.playersInRing.fastremovebyvalue( ent )

	if ( IsAlive( ent ) )
	{
		DeployAndEnableWeapons( ent )
		EmitSoundOnEntity( ent, PLAYER_PASS_THROUGH_RING_SHIELD_SOUND )
	}
	else
	{
		EnableOffhandWeapons( ent )
	}

	if ( file.playersInRing.len() == 0 )
	{
		FlagClear( FLAG_ARENA_LIGHTS_01 )
		FlagClear( FLAG_ARENA_LIGHTS_02 )
		FlagClear( FLAG_ARENA_LIGHTS_03 )
		FlagClear( FLAG_ARENA_LIGHTS_04 )
		FlagClear( FLAG_ARENA_ROPES )
	}
}

void function PathTT_OnPlayerKilled( entity victim, entity attacker, var damageInfo )
{
	if ( !IsValid( victim ) || !file.playersInRing.contains( victim ) )
		return

	file.playersInRing.fastremovebyvalue( victim )
	EnableOffhandWeapons( victim )

	if ( file.playersInRing.len() == 0 )
	{
		FlagClear( FLAG_ARENA_LIGHTS_01 )
		FlagClear( FLAG_ARENA_LIGHTS_02 )
		FlagClear( FLAG_ARENA_LIGHTS_03 )
		FlagClear( FLAG_ARENA_LIGHTS_04 )
		FlagClear( FLAG_ARENA_ROPES )
	}
}
#endif // SERVER
