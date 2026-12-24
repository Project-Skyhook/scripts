global function ArenasCar_Init
global function ArenasCar_IsWeapon
global function ArenasCar_GetActiveAmmoRef
global function ArenasCar_GetAlternateAmmoRef
global function ArenasCar_OnActivate
global function ArenasCar_OnDeactivate
global function ArenasCar_OnPrimaryAttack
global function ArenasCar_OnReload
global function ArenasCar_OnAmmoSwapComplete

const string CAR_SWAP_COMMAND = "ArenasCar_SwapAmmo"
const string CAR_HEAVY_CLASS = "mp_weapon_arenas_car"
const string CAR_LIGHT_CLASS = "mp_weapon_arenas_car_light"
const string CAR_ALT_AMMO_MOD = "alt_ammo"
const string CAR_SWAP_RELOAD_MOD = "ammo_type_swap"
const string CAR_MONITOR_SIGNAL = "ArenasCar_StopMonitor"

struct
{
	bool initialized = false
} carInitFile

#if SERVER
struct
{
	table<entity, float> nextSwap
} file
#endif

void function ArenasCar_Init()
{
	if ( carInitFile.initialized )
		return
	carInitFile.initialized = true
	RegisterSignal( CAR_MONITOR_SIGNAL )
	PrecacheWeapon( CAR_HEAVY_CLASS )
	PrecacheWeapon( CAR_LIGHT_CLASS )
#if CLIENT
	AddCallback_OnToggleFireSelect( ArenasCar_ToggleAmmoPressed )
#elseif SERVER
	AddClientCommandCallback( CAR_SWAP_COMMAND, ArenasCar_SwapCommand )
	AddCallback_OnClientDisconnected( ArenasCar_OnDisconnected )
#endif
}

bool function ArenasCar_IsWeapon( entity weapon )
{
	return IsValid( weapon ) && (weapon.GetWeaponClassName() == CAR_HEAVY_CLASS
		|| weapon.GetWeaponClassName() == CAR_LIGHT_CLASS)
}

string function ArenasCar_GetActiveAmmoRef( entity weapon )
{
	return weapon.GetWeaponClassName() == CAR_LIGHT_CLASS ? "bullet" : "highcal"
}

string function ArenasCar_GetAlternateAmmoRef( entity weapon )
{
	return weapon.GetWeaponClassName() == CAR_LIGHT_CLASS ? "highcal" : "bullet"
}

void function ArenasCar_OnActivate( entity weapon )
{
	OnWeaponActivate_weapon_basic_bolt( weapon )
#if SERVER
	weapon.Signal( CAR_MONITOR_SIGNAL )
	thread ArenasCar_Monitor( weapon )
#endif
}

void function ArenasCar_OnDeactivate( entity weapon )
{
#if SERVER
	weapon.Signal( CAR_MONITOR_SIGNAL )
#endif
}

var function ArenasCar_OnPrimaryAttack( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	if ( weapon.GetWeaponPrimaryClipCount() <= 0 )
		return 0
	return OnWeaponPrimaryAttack_weapon_basic_bolt( weapon, attackParams )
}

void function ArenasCar_OnReload( entity weapon, int milestoneIndex )
{
#if SERVER
	ArenasCar_ClearCompletedSwap( weapon )
#endif
}

void function ArenasCar_OnAmmoSwapComplete( entity weapon )
{
#if SERVER
	ArenasCar_ClearCompletedSwap( weapon )
#endif
}

#if CLIENT
bool function ArenasCar_ToggleAmmoPressed( entity player, entity weapon )
{
	if ( !ArenasCar_IsWeapon( weapon ) )
		return false
	if ( !weapon.IsReloading() && !weapon.HasMod( CAR_SWAP_RELOAD_MOD ) )
		player.ClientCommand( CAR_SWAP_COMMAND )
	return true
}
#endif

#if SERVER
void function ArenasCar_OnDisconnected( entity player )
{
	if ( player in file.nextSwap )
		delete file.nextSwap[player]
}

bool function ArenasCar_SwapCommand( entity player, array<string> args )
{
	if ( args.len() != 0 || !IsValid( player ) || !IsAlive( player ) )
		return false
	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	return ArenasCar_TrySwap( player, weapon )
}

bool function ArenasCar_TrySwap( entity player, entity weapon )
{
	if ( !ArenasCar_IsWeapon( weapon ) || weapon.GetWeaponOwner() != player
		|| player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon
		|| weapon.IsReloading() || weapon.HasMod( CAR_SWAP_RELOAD_MOD )
		|| weapon.IsDiscarding() || player.IsPhaseShifted()
		|| player.GetWeaponDisableFlags() == WEAPON_DISABLE_FLAGS_ALL )
		return false
	if ( player in file.nextSwap && file.nextSwap[player] > Time() )
		return false
	file.nextSwap[player] <- Time() + 0.25

	bool infinite = InfiniteAmmoEnabled()
	int oldPool = weapon.GetWeaponAmmoPoolType()
	int newPool = eAmmoPoolType[ ArenasCar_GetAlternateAmmoRef( weapon ) ]
	if ( !infinite && player.AmmoPool_GetCount( newPool ) <= 0 )
		return false

	int slot = weapon.GetInventoryIndex()
	if ( slot < 0 || slot > 1 || IsValid( player.GetNormalWeapon( slot + 5 ) ) )
		return false // Leave legacy dual-slot weapons alone.
	string oldClass = weapon.GetWeaponClassName()
	string newClass = oldClass == CAR_LIGHT_CLASS ? CAR_HEAVY_CLASS : CAR_LIGHT_CLASS
	array<string> oldMods = weapon.GetMods()
	array<string> newMods
	array<string> available = GetWeaponMods_Global( newClass )
	foreach ( string mod in oldMods )
	{
		if ( mod == CAR_ALT_AMMO_MOD || mod == CAR_SWAP_RELOAD_MOD )
			continue
		if ( !available.contains( mod ) )
			return false
		newMods.append( mod )
	}
	if ( !available.contains( CAR_SWAP_RELOAD_MOD ) )
		return false
	newMods.append( CAR_SWAP_RELOAD_MOD )
	int lockedSet = GetLockedSetFromName( GetWeaponClassNameWithLockedSet( weapon ) )
	int clip = weapon.GetWeaponPrimaryClipCount()
	entity replacement
	bool committed = false
	// S3's native fire/reload paths read fixed class ammo metadata. Replace
	// only this owned entity with the matching engine-owned ammo definition;
	// never mutate shared class data or intercept only one of its readers.
	try
	{
		weapon.SetWeaponPrimaryClipCount( 0 )
		player.TakeWeaponByEntNow( weapon )
		replacement = player.GiveWeapon( newClass, slot, newMods )
		if ( IsValid( replacement ) && replacement.GetWeaponOwner() == player
			&& player.GetNormalWeapon( slot ) == replacement )
		{
			replacement.SetWeaponPrimaryClipCount( 0 )
			InitEntityVars( replacement )
			SetEntityVar( replacement, "weaponLockedSet", lockedSet )
			player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, slot )
			committed = true
		}
	}
	catch ( swapError )
	{
		Warning( "[Arenas CAR] Ammo swap grant failed: %s", string( swapError ) )
	}
	if ( !committed )
	{
		if ( IsValid( replacement ) && replacement.GetWeaponOwner() == player )
		{
			replacement.SetWeaponPrimaryClipCount( 0 )
			player.TakeWeaponByEntNow( replacement )
		}
		// Reserves and overflow are unchanged until the empty replacement is
		// committed, so restoring the old magazine cannot duplicate ammo.
		entity restored
		try
		{
			if ( IsValid( weapon ) && player.GetNormalWeapon( slot ) == weapon )
				restored = weapon
			else if ( !IsValid( player.GetNormalWeapon( slot ) ) )
				restored = player.GiveWeapon( oldClass, slot, oldMods )
			if ( IsValid( restored ) )
			{
				restored.SetWeaponPrimaryClipCount( clip )
				InitEntityVars( restored )
				SetEntityVar( restored, "weaponLockedSet", lockedSet )
				player.SetActiveWeaponBySlot( eActiveInventorySlot.mainHand, slot )
			}
		}
		catch ( rollbackError )
		{
			Warning( "[Arenas CAR] Ammo swap rollback failed: %s", string( rollbackError ) )
		}
		if ( !IsValid( restored ) && !infinite )
			ArenasCar_ReturnMagazine( player, oldPool, clip )
		return false
	}
	if ( !infinite )
		ArenasCar_ReturnMagazine( player, oldPool, clip )
	player.ForceWeaponReload()
	return true
}

void function ArenasCar_ReturnMagazine( entity player, int pool, int clip )
{
	if ( clip <= 0 )
		return
	string ref = AmmoType_GetRefFromIndex( pool )
	// Simulate capacity: the native pool-change callback does the single add.
	int added = SURVIVAL_AddToPlayerInventory( player, ref, clip, false )
	int count = player.AmmoPool_GetCount( pool )
	added = minint( added, maxint( 0, player.AmmoPool_GetCapacity() - count ) )
	player.AmmoPool_SetCount( pool, count + added )
	if ( added < clip )
	{
		entity dropped = SpawnGenericLoot( ref, GetThrowOrigin( player ), <0,0,0>, clip - added )
		SetItemSpawnSource( dropped, eSpawnSource.PLAYER_DROP, player )
		FakePhysicsThrow( player, dropped, AnglesToForward( player.EyeAngles() ) * 100 )
	}
}

void function ArenasCar_ClearCompletedSwap( entity weapon )
{
	if ( ArenasCar_IsWeapon( weapon ) && weapon.HasMod( CAR_SWAP_RELOAD_MOD )
		&& !weapon.IsReloading() )
	{
		entity owner = weapon.GetWeaponOwner()
		bool loaded = weapon.GetWeaponPrimaryClipCount() > 0
		bool exhausted = IsValid( owner ) && !InfiniteAmmoEnabled()
			&& owner.AmmoPool_GetCount( weapon.GetWeaponAmmoPoolType() ) <= 0
		// A cancelled swap must not trap an empty CAR in the depleted pool.
		// The monitor can then request the other available ammo type normally.
		if ( loaded || exhausted )
			weapon.RemoveMod( CAR_SWAP_RELOAD_MOD )
	}
}

void function ArenasCar_Monitor( entity weapon )
{
	weapon.EndSignal( "OnDestroy", CAR_MONITOR_SIGNAL )
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return
	player.EndSignal( "OnDestroy", "OnDeath", "CleanUpPlayerAbilities" )
	WaitFrame()
	while ( IsAlive( player ) && weapon.GetWeaponOwner() == player
		&& player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon )
	{
		ArenasCar_ClearCompletedSwap( weapon )
		if ( weapon.GetWeaponPrimaryClipCount() <= 0 && !weapon.IsReloading() )
		{
			if ( weapon.HasMod( CAR_SWAP_RELOAD_MOD ) )
				player.ForceWeaponReload()
			else if ( !InfiniteAmmoEnabled() && player.AmmoPool_GetCount( weapon.GetWeaponAmmoPoolType() ) <= 0
				&& player.AmmoPool_GetCount( eAmmoPoolType[ ArenasCar_GetAlternateAmmoRef( weapon ) ] ) > 0 )
				// The transaction destroys/deactivates this weapon. A child thread
				// must own it so the monitor's EndSignal cannot cancel the grant.
				thread ArenasCar_AutoSwap( player, weapon )
		}
		wait 0.1
	}
}

void function ArenasCar_AutoSwap( entity player, entity weapon )
{
	ArenasCar_TrySwap( player, weapon )
}
#endif
