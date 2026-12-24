//=========================================================
//	weapons/mp_weapon_sentinel.nut
//	Sentinel Sniper Rifle with S21 Amped / Disruptor Shield-Cell Charge
//=========================================================

global function MpWeaponSentinel_Init
global function OnWeaponPrimaryAttack_weapon_sentinel

const string SENTINEL_ENERGIZED_MOD        = "energized"
const string SENTINEL_CELL_REF             = "health_pickup_combo_small"
const int    SENTINEL_CELLS_REQUIRED       = 2
const int    SENTINEL_CELLS_GOLD_ARMOR     = 1
const float  SENTINEL_CHARGE_TIME          = 3.5
const float  SENTINEL_ENERGIZED_DURATION   = 90.0
const float  SENTINEL_ENERGIZED_SHOT_DRAIN = 15.0

struct
{
	#if SERVER
		table<entity, float> weaponEnergizedEndTime
		table<entity, bool>  playerIsCharging
	#endif
} file

void function MpWeaponSentinel_Init()
{
	#if SERVER
		AddClientCommandCallback( "Sur_ChargeSentinel", ClientCommand_Sur_ChargeSentinel )
		RegisterSignal( "SentinelChargeCancel" )
	#endif

	#if CLIENT
		RegisterConCommandTriggeredCallback( "+scriptCommand3", Sentinel_TryRequestCharge )
	#endif
}

#if CLIENT
void function Sentinel_TryRequestCharge( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return

	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != "mp_weapon_sentinel" )
		return

	player.ClientCommand( "Sur_ChargeSentinel" )
}
#endif // CLIENT

#if SERVER
bool function ClientCommand_Sur_ChargeSentinel( entity player, array<string> args )
{
	if ( !IsValid( player ) || !IsAlive( player ) || Bleedout_IsBleedingOut( player ) )
		return true

	if ( player in file.playerIsCharging && file.playerIsCharging[ player ] )
		return true

	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != "mp_weapon_sentinel" )
		return true

	if ( weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		return true

	int cellsRequired = PlayerHasPassive( player, ePassives.PAS_FAST_HEAL ) ? SENTINEL_CELLS_GOLD_ARMOR : SENTINEL_CELLS_REQUIRED
	if ( SURVIVAL_CountItemsInInventory( player, SENTINEL_CELL_REF ) < cellsRequired )
		return true

	thread Sentinel_ChargeWeapon_Thread( player, weapon, cellsRequired )
	return true
}

void function Sentinel_ChargeWeapon_Thread( entity player, entity weapon, int cellsRequired )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "BleedOut_OnStartDying" )
	player.EndSignal( "SentinelChargeCancel" )
	weapon.EndSignal( "OnDestroy" )

	file.playerIsCharging[ player ] <- true
	EmitSoundOnEntityOnlyToPlayer( player, player, "Shield_Battery_Charge_Short" )
	EmitSoundOnEntityExceptToPlayer( player, player, "Shield_Battery_Charge_Short" )

	OnThreadEnd(
		function() : ( player )
		{
			if ( IsValid( player ) )
			{
				file.playerIsCharging[ player ] <- false
				StopSoundOnEntity( player, "Shield_Battery_Charge_Short" )
			}
		}
	)

	float endCharge = Time() + SENTINEL_CHARGE_TIME
	while ( Time() < endCharge )
	{
		if ( !IsValid( player ) || !IsValid( weapon ) )
			return

		if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
			return

		if ( player.IsSprinting() || player.IsPhaseShifted() )
			return

		WaitFrame()
	}

	if ( SURVIVAL_CountItemsInInventory( player, SENTINEL_CELL_REF ) < cellsRequired )
		return

	SURVIVAL_RemoveFromPlayerInventory( player, SENTINEL_CELL_REF, cellsRequired )

	if ( !weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
		weapon.AddMod( SENTINEL_ENERGIZED_MOD )

	file.weaponEnergizedEndTime[ weapon ] <- Time() + SENTINEL_ENERGIZED_DURATION
	EmitSoundOnEntityOnlyToPlayer( player, player, "Wattson_Xtra_A" )
	Remote_CallFunction_NonReplay( player, "ServerCallback_RefreshInventoryAndWeaponInfo" )

	thread Sentinel_EnergizedDecay_Thread( weapon, player )
}

void function Sentinel_EnergizedDecay_Thread( entity weapon, entity owner )
{
	weapon.EndSignal( "OnDestroy" )

	while ( IsValid( weapon ) && weapon.HasMod( SENTINEL_ENERGIZED_MOD ) )
	{
		if ( !( weapon in file.weaponEnergizedEndTime ) || Time() >= file.weaponEnergizedEndTime[ weapon ] )
		{
			weapon.RemoveMod( SENTINEL_ENERGIZED_MOD )
			if ( weapon in file.weaponEnergizedEndTime )
				delete file.weaponEnergizedEndTime[ weapon ]

			if ( IsValid( owner ) )
				Remote_CallFunction_NonReplay( owner, "ServerCallback_UpdateHudWeaponData", weapon )
			return
		}
		wait 0.25
	}
}
#endif // SERVER

var function OnWeaponPrimaryAttack_weapon_sentinel( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return 0

	player.HolsterWeapon()
	player.DeployWeapon()

	weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )

	#if SERVER
		if ( weapon.HasMod( SENTINEL_ENERGIZED_MOD ) && ( weapon in file.weaponEnergizedEndTime ) )
		{
			file.weaponEnergizedEndTime[ weapon ] -= SENTINEL_ENERGIZED_SHOT_DRAIN
		}
	#endif

	int ammoPerShot = weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
	return ammoPerShot
}
