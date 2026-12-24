global function LootTicks_Init
global function SpawnLootTick
global function SpawnLootTickAtCrosshair

const asset LOOT_TICK_MODEL = $"mdl/robots/drone_frag/drone_frag_loot.rmdl"
const asset FX_LOOT_TICK_DEATH = $"P_loot_tick_exp_CP"
const asset FX_LOOT_TICK_IDLE = $"P_loot_tick_beam_idle_flash"
const int MAX_LOOT_TICKS_TO_SPAWN = 12

struct
{
	table<entity, array<string> > tickLootInside
} file

void function LootTicks_Init()
{
	PrecacheModel( LOOT_TICK_MODEL )
	PrecacheParticleSystem( FX_LOOT_TICK_DEATH )
	PrecacheParticleSystem( FX_LOOT_TICK_IDLE )

	#if SERVER
	if ( GetCurrentPlaylistVarBool( "loot_ticks_enabled", true ) )
		AddCallback_EntitiesDidLoad( SpawnMultipleLootTicksForMap )
	#endif
}

void function SpawnMultipleLootTicksForMap()
{
	array<entity> tickSpawns

	foreach ( lzEnt in GetEntArrayByClass_Expensive( "info_target" ) )
	{
		if ( lzEnt.GetScriptName() == "static_loot_tick_spawn" )
			tickSpawns.push( lzEnt )
	}

	if ( tickSpawns.len() == 0 )
		return

	int maxTicksToSpawn = minint( MAX_LOOT_TICKS_TO_SPAWN, tickSpawns.len() )
	tickSpawns.randomize()

	for ( int i = 0; i < maxTicksToSpawn; i++ )
	{
		entity lzEnt = tickSpawns[i]
		SpawnLootTick( lzEnt.GetOrigin() + <0, 0, 50>, lzEnt.GetAngles() )
	}
}

entity function SpawnLootTick( vector origin, vector angles, array<string> Lootpool = [ "loottick_static_01", "loottick_static_02", "loottick_static_03" ] )
{
	entity lootTick = CreateEntity( "npc_frag_drone" )
	SetSpawnOption_AISettings( lootTick, "npc_frag_drone_treasure_tick" )
	lootTick.SetOrigin( origin )
	lootTick.SetAngles( angles )
	lootTick.SetDamageNotifications( false )
	SetTeam( lootTick, TEAM_UNASSIGNED )

	AddEntityCallback_OnDamaged( lootTick, OnLootTickDamaged )
	AddEntityCallback_OnKilled( lootTick, OnLootTickKilled )

	file.tickLootInside[ lootTick ] <- []
	AddMultipleLootItemsToLootTick( lootTick, Lootpool )

	DispatchSpawn( lootTick )

	thread PlayAnim( lootTick, "sd_closed_to_open" )
	thread LootTickParticleThink( lootTick )
	thread LootTickSoundThink( lootTick )
	return lootTick
}

void function LootTickSoundThink( entity tick )
{
	tick.EndSignal( "OnDeath" )
	tick.EndSignal( "OnDestroy" )

	array<string> chirpSounds = [
		"LootTick_Vocal_Generic",
		"LootTick_Vocal_Cheerful",
		"LootTick_Vocal_Concerned",
		"LootTick_Vocal_Curious",
		"LootTick_Vocal_Fleeing"
	]

	while ( IsValid( tick ) )
	{
		string randomChirp = chirpSounds[ RandomInt( chirpSounds.len() ) ]
		EmitSoundOnEntity( tick, randomChirp )
		wait RandomFloatRange( 2.5, 6.0 )
	}
}

int function GetLootTickRarity( entity tick )
{
	if ( !IsValid( tick ) || !( tick in file.tickLootInside ) )
		return 0

	array<string> lootToSpawn = GetLootTickContents( tick )
	int lootTier = 0
	foreach ( ref in lootToSpawn )
	{
		if ( !SURVIVAL_Loot_IsRefValid( ref ) )
			continue
		LootData lootData = SURVIVAL_Loot_GetLootDataByRef( ref )
		if ( lootData.tier > lootTier )
			lootTier = lootData.tier
	}
	return lootTier
}

void function LootTickParticleThink( entity tick )
{
	tick.EndSignal( "OnDeath" )
	tick.EndSignal( "OnDestroy" )

	int lootTier = GetLootTickRarity( tick )
	vector rarityColor = GetFXRarityColorForTier( lootTier )

	array<entity> fxHandles = [
		PlayFXOnEntity( FX_LOOT_TICK_IDLE, tick, "FX_L_EYE" ),
		PlayFXOnEntity( FX_LOOT_TICK_IDLE, tick, "FX_C_EYE" ),
		PlayFXOnEntity( FX_LOOT_TICK_IDLE, tick, "FX_R_EYE" )
	]

	foreach ( entity fxHandle in fxHandles )
	{
		if ( IsValid( fxHandle ) )
			EffectSetControlPointVector( fxHandle, 1, rarityColor )
	}

	OnThreadEnd(
		function() : ( fxHandles, tick )
		{
			foreach ( entity fxHandle in fxHandles )
			{
				if ( IsValid( fxHandle ) )
					fxHandle.Destroy()
			}
			if ( tick in file.tickLootInside )
				delete file.tickLootInside[ tick ]
		}
	)

	WaitForever()
}

void function OnLootTickDamaged( entity tick, var damageInfo )
{
	DamageInfo_SetDamage( damageInfo, 0 )
	tick.Die()
}

void function OnLootTickKilled( entity tick, var damageInfo )
{
	EmitSoundOnEntity( tick, "LootTick_Vocal_Death" )
	EmitSoundAtPosition( TEAM_ANY, tick.GetOrigin(), "LootTick_Explosion" )
	CreateShake( tick.GetOrigin(), 10, 105, 1.25, 768 )

	int tier = GetLootTickRarity( tick )
	entity fxHandle = PlayFX( FX_LOOT_TICK_DEATH, tick.GetWorldSpaceCenter() )
	if ( IsValid( fxHandle ) )
	{
		EffectSetControlPointVector( fxHandle, 1, GetFXRarityColorForTier( tier ) )
		EntFireByHandle( fxHandle, "Kill", "", 5, null, null )
	}

	foreach ( ref in GetLootTickContents( tick ) )
		SpawnLootTickLoot( tick, ref )

	if ( tick in file.tickLootInside )
		delete file.tickLootInside[ tick ]

	tick.Gib( <0, 0, 100> )
}

void function SpawnLootTickLoot( entity tick, string ref )
{
	if ( !SURVIVAL_Loot_IsRefValid( ref ) )
		return

	LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
	entity loot = SpawnGenericLoot( ref, tick.GetOrigin() + <0, 0, 10>, tick.GetAngles(), data.countPerDrop )
	if ( IsValid( loot ) )
		FakePhysicsThrow( null, loot, <RandomFloatRange( 0, 360 ), RandomFloatRange( 0, 360 ), RandomFloatRange( 0, 360 )>, 5 )
}

void function AddMultipleLootItemsToLootTick( entity tick, array<string> refs )
{
	foreach ( string group in refs )
		AddLootToLootTick( tick, SURVIVAL_GetWeightedItemFromGroup( group ) )
}

void function AddLootToLootTick( entity tick, string ref )
{
	if ( ref != "" && ref != "blank" && SURVIVAL_Loot_IsRefValid( ref ) )
		file.tickLootInside[ tick ].append( ref )
}

array<string> function GetLootTickContents( entity tick )
{
	if ( !( tick in file.tickLootInside ) )
		return []

	for ( int i = file.tickLootInside[ tick ].len() - 1; i >= 0; i-- )
	{
		if ( file.tickLootInside[ tick ][i] == "blank" )
			file.tickLootInside[ tick ].remove( i )
	}

	return file.tickLootInside[ tick ]
}

void function SpawnLootTickAtCrosshair()
{
	array<entity> players = GetPlayerArray()
	if ( players.len() > 0 )
		thread SpawnLootTick( GetPlayerCrosshairOrigin( players[0] ), <0, 0, 0> )
}
