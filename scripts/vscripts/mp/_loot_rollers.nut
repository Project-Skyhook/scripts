// Cargo Bot / Loot Roller Server Logic (Backported from S21 Respawn logic)

global function InitLootRollers
global function SpawnLootRoller_Parented
global function SpawnLootRoller_NoDispatchSpawn
global function LootRollers_GetAllLootRollers
global function LootRollers_ForceAddLootRefToRandomLootRollers

global const string LOOT_ROLLER_MODEL_SCRIPTNAME = "LootRollerModel"

const float LOOT_ROLLER_HEALTH = 50.0
const float LOOT_ROLLER_CYCLE_INTERVAL_BLUE   = 1.6
const float LOOT_ROLLER_CYCLE_INTERVAL_PURPLE = 1.2
const float LOOT_ROLLER_CYCLE_INTERVAL_GOLD   = 0.85

const string LOOT_ROLLER_AUDIO_EXPLOSION = "LootBall_Explode"
const string LOOT_ROLLER_VAULT_KEY_REF   = "data_knife"

struct LootRollerState
{
	entity        roller
	int           lootTier = 2
	bool          hasVaultKey = false
	array<string> forcedLootRefs
}

struct
{
	array<entity>                   allLootRollers
	table<entity, LootRollerState>  rollerStates
} file

void function InitLootRollers()
{
	PrecacheModel( LOOT_ROLLER_MODEL )
	PrecacheParticleSystem( LOOT_ROLLER_EYE_FX )
	PrecacheParticleSystem( FX_LOOT_ROLLER_EXPLOSION )

	RegisterSignal( "LootRollerStopCycling" )
}

array<entity> function LootRollers_GetAllLootRollers()
{
	ArrayRemoveInvalid( file.allLootRollers )
	return file.allLootRollers
}

void function LootRollers_ForceAddLootRefToRandomLootRollers( string lootRef, int count )
{
	array<entity> rollers = clone LootRollers_GetAllLootRollers()
	rollers.randomize()

	int added = 0
	foreach ( entity roller in rollers )
	{
		if ( added >= count )
			break
		if ( !( roller in file.rollerStates ) )
			continue

		LootRollerState state = file.rollerStates[ roller ]
		state.forcedLootRefs.append( lootRef )
		if ( lootRef == LOOT_ROLLER_VAULT_KEY_REF )
			state.hasVaultKey = true

		BroadcastLootRollerTierFX( state )
		added++
	}
}

entity function SpawnLootRoller_Parented( entity drone )
{
	entity roller = SpawnLootRoller_NoDispatchSpawn( drone.GetOrigin(), <0, 0, 0> )
	roller.SetParent( drone )
	DispatchSpawn( roller )

	LootRollerState state
	state.roller = roller
	state.lootTier = RandomIntRange( 2, 5 ) // Rare (2), Epic (3), Legendary (4)

	// Vault key chance on maps that have vaults (e.g. World's Edge)
	if ( SURVIVAL_Loot_IsRefValid( LOOT_ROLLER_VAULT_KEY_REF ) )
	{
		float vaultKeyChance = GetCurrentPlaylistVarFloat( "loot_rollers_vault_key_chance", 0.30 )
		if ( RandomFloat( 1.0 ) < vaultKeyChance )
		{
			state.hasVaultKey = true
			state.forcedLootRefs.append( LOOT_ROLLER_VAULT_KEY_REF )
		}
	}

	file.allLootRollers.append( roller )
	file.rollerStates[ roller ] <- state

	thread CycleLootRollerTierThink( state )
	return roller
}

entity function SpawnLootRoller_NoDispatchSpawn( vector origin, vector angles )
{
	entity roller = CreateEntity( "prop_physics" )
	roller.SetValueForModelKey( LOOT_ROLLER_MODEL )
	roller.SetScriptName( LOOT_ROLLER_MODEL_SCRIPTNAME )
	roller.SetOrigin( origin )
	roller.SetAngles( angles )

	roller.SetMaxHealth( LOOT_ROLLER_HEALTH )
	roller.SetHealth( LOOT_ROLLER_HEALTH )
	roller.SetTakeDamageType( DAMAGE_EVENTS_ONLY )
	AddEntityCallback_OnKilled( roller, LootRollers_OnKilled )
	AddEntityCallback_OnDamaged( roller, LootRollers_OnDamaged )

	roller.kv.CollisionGroup = TRACE_COLLISION_GROUP_NONE
	return roller
}

void function BroadcastLootRollerTierFX( LootRollerState state )
{
	if ( !IsValid( state.roller ) )
		return

	int handle = state.roller.GetEncodedEHandle()
	foreach ( entity player in GetPlayerArray() )
	{
		Remote_CallFunction_NonReplay( player, "ServerCallback_SetLootRollerLootTierFX", handle, state.lootTier, state.hasVaultKey )
	}
}

void function CycleLootRollerTierThink( LootRollerState state )
{
	entity roller = state.roller
	roller.EndSignal( "OnDeath" )
	roller.EndSignal( "OnDestroy" )
	roller.EndSignal( "LootRollerStopCycling" )

	// Wait briefly for clients to create the prop before first RPC
	wait 0.5

	while ( IsValid( roller ) )
	{
		BroadcastLootRollerTierFX( state )

		float waitTime = LOOT_ROLLER_CYCLE_INTERVAL_BLUE
		if ( state.lootTier == 3 )
			waitTime = LOOT_ROLLER_CYCLE_INTERVAL_PURPLE
		else if ( state.lootTier >= 4 )
			waitTime = LOOT_ROLLER_CYCLE_INTERVAL_GOLD

		wait waitTime

		// Cycle Rare (2) -> Epic (3) -> Legendary (4) -> Rare (2)
		state.lootTier++
		if ( state.lootTier > 4 )
			state.lootTier = 2
	}
}

array<string> function GenerateLootForRollerTier( LootRollerState state )
{
	array<string> results = []

	foreach ( string forcedRef in state.forcedLootRefs )
	{
		if ( SURVIVAL_Loot_IsRefValid( forcedRef ) )
			results.append( forcedRef )
	}

	array<string> groupPool
	switch ( state.lootTier )
	{
		case 4:
			groupPool = [ "loottick_static_03", "loottick_static_02", "loottick_static_01" ]
			break
		case 3:
			groupPool = [ "loottick_static_02", "loottick_static_02", "loottick_static_01" ]
			break
		default:
			groupPool = [ "loottick_static_01", "loottick_static_01", "loottick_static_02" ]
			break
	}

	foreach ( string group in groupPool )
	{
		string itemRef = SURVIVAL_GetWeightedItemFromGroup( group )
		if ( itemRef != "" && itemRef != "blank" && SURVIVAL_Loot_IsRefValid( itemRef ) )
			results.append( itemRef )
	}

	return results
}

void function LootRollers_OnKilled( entity ent, var damageInfo )
{
	vector origin = ent.GetOrigin()
	int tier = 2

	if ( ent in file.rollerStates )
	{
		LootRollerState state = file.rollerStates[ ent ]
		tier = state.lootTier

		int handle = ent.GetEncodedEHandle()
		foreach ( entity player in GetPlayerArray() )
			Remote_CallFunction_NonReplay( player, "ServerCallback_StopLootRollerFX", handle )

		array<string> lootRefs = GenerateLootForRollerTier( state )
		foreach ( string ref in lootRefs )
		{
			LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
			entity loot = SpawnGenericLoot( ref, origin + <0, 0, 12>, ent.GetAngles(), data.countPerDrop )
			if ( IsValid( loot ) )
			{
				FakePhysicsThrow( null, loot, <RandomFloatRange( -180, 180 ), RandomFloatRange( -180, 180 ), RandomFloatRange( -180, 180 )>, 6.0 )
			}
		}

		delete file.rollerStates[ ent ]
	}

	file.allLootRollers.fastremovebyvalue( ent )

	EmitSoundAtPosition( TEAM_ANY, origin, LOOT_ROLLER_AUDIO_EXPLOSION )
	CreateShake( origin, 8.0, 100.0, 0.8, 512.0 )

	entity effect = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( FX_LOOT_ROLLER_EXPLOSION ), origin, <0, 0, 0> )
	if ( IsValid( effect ) )
	{
		EffectSetControlPointVector( effect, 1, GetFXRarityColorForTier( tier ) )
		EntFireByHandle( effect, "Kill", "", 2.5, null, null )
	}
}

void function LootRollers_OnDamaged( entity ent, var damageInfo )
{
	entity attacker = DamageInfo_GetAttacker( damageInfo )

	if ( DamageInfo_GetDamageSourceIdentifier( damageInfo ) == LOOT_DRONE_EXPLOSION_DAMAGEID )
		return

	if ( !IsValid( attacker ) || !attacker.IsPlayer() )
		return

	attacker.NotifyDidDamage(
		ent,
		DamageInfo_GetHitBox( damageInfo ),
		DamageInfo_GetDamagePosition( damageInfo ),
		DamageInfo_GetCustomDamageType( damageInfo ),
		DamageInfo_GetDamage( damageInfo ),
		DamageInfo_GetDamageFlags( damageInfo ),
		DamageInfo_GetHitGroup( damageInfo ),
		DamageInfo_GetWeapon( damageInfo ),
		DamageInfo_GetDistFromAttackOrigin( damageInfo )
	)

	// Stop cycling once hit so players get the exact color they shot
	ent.Signal( "LootRollerStopCycling" )

	float nextHealth = ent.GetHealth() - DamageInfo_GetDamage( damageInfo )
	ent.SetHealth( nextHealth > 0.0 ? nextHealth : 0.0 )
}
