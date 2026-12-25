// Copycat Kits: survival slot items that give their owner the ability of another legend.
// The kit itself is only loot. While it is worn, the copied ability sits in a spare offhand slot
// and recharges there. Its charge stays with the player when the kit is dropped.

global function CopycatKit_IsKit
global function CopycatKit_GetAbility

#if SERVER || CLIENT
global function CopycatKit_Init
global function CopycatKit_AddToLootPools
global function CopycatKit_GetWeapon
global function CopycatKit_IsOwnAbility
#endif

#if SERVER
global function CopycatKit_Equip
global function CopycatKit_LendSlot
#endif

#if CLIENT
global function CopycatKit_Activate
global function CopycatKit_UpdateHud
#endif

global const string COPYCAT_KIT_REFS = "mp_ability_copycat_kit_bloodhound_sonar mp_ability_copycat_kit_horizon_elevator mp_ability_copycat_kit_mirage_holopilot mp_ability_copycat_kit_wraith_phase_walk mp_ability_copycat_kit_catalyst_wall mp_ability_copycat_kit_octane_pad mp_ability_copycat_kit_ash_phase_blade mp_ability_copycat_kit_caustic_grenade_gas"

const string COPYCAT_KIT_PREFIX = "mp_ability_copycat_kit"
const string COPYCAT_KIT_ULTIMATES = "mp_weapon_ferro_wall mp_weapon_jump_pad mp_weapon_phase_breach mp_weapon_grenade_gas"
const string COPYCAT_KIT_HUD_SIGNAL = "CopycatKitHudUpdated"
const float COPYCAT_KIT_MAX_KEPT_CHARGE = 0.8
const float COPYCAT_KIT_LEND_TIME = 25.0

// Legends whose own kit needs the equipment slot, by the class name of their ultimate.
const string COPYCAT_KIT_EQUIPMENT_SLOT_USERS = "mp_weapon_grenade_defensive_bombardment mp_ability_echo_locator mp_weapon_mortar_ring mp_ability_valk_skyward mp_weapon_phase_breach mp_ability_transport_portal"

struct
{
	array<string> copiedAbilities
} file


bool function CopycatKit_IsKit( string ref )
{
	return ref.find( COPYCAT_KIT_PREFIX ) == 0
}


string function CopycatKit_GetAbility( string kitRef )
{
	return GetWeaponInfoFileKeyField_GlobalString( kitRef, "disguise_ability" )
}


#if SERVER || CLIENT
void function CopycatKit_Init()
{
	#if SERVER
		AddCallback_ItemFlavorLoadoutSlotDidChange_AnyPlayer( Loadout_CharacterClass(), CopycatKit_OnCharacterChanged )
	#elseif CLIENT
		RegisterSignal( COPYCAT_KIT_HUD_SIGNAL )
	#endif
}


void function CopycatKit_AddToLootPools()
{
	AddCustomItemToLootPool( "mp_ability_copycat_kit_bloodhound_sonar", "copycat_kits", 19.0 )
	AddCustomItemToLootPool( "mp_ability_copycat_kit_horizon_elevator", "copycat_kits", 19.0 )
	AddCustomItemToLootPool( "mp_ability_copycat_kit_mirage_holopilot", "copycat_kits", 19.0 )
	AddCustomItemToLootPool( "mp_ability_copycat_kit_wraith_phase_walk", "copycat_kits", 19.0 )
	AddCustomItemToLootPool( "mp_ability_copycat_kit_catalyst_wall", "copycat_kits", 5.0 )
	AddCustomItemToLootPool( "mp_ability_copycat_kit_octane_pad", "copycat_kits", 7.0 )
	AddCustomItemToLootPool( "mp_ability_copycat_kit_ash_phase_blade", "copycat_kits", 7.0 )
	AddCustomItemToLootPool( "mp_ability_copycat_kit_caustic_grenade_gas", "copycat_kits", 5.0 )

	AddCustomItemToLootPool( "copycat_kits", "survival_items", 50.0 )
}


// The engine has six offhand slots and all of them have an owner. Every legend leaves one of these two free,
// except Gibraltar and Fuse, who get the second one and take it back during their ultimate.
int function CopycatKit_GetSlot( entity player )
{
	entity ultimate = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
	if ( IsValid( ultimate ) && split( COPYCAT_KIT_EQUIPMENT_SLOT_USERS, " " ).contains( ultimate.GetWeaponClassName() ) )
		return OFFHAND_RIGHT

	return OFFHAND_EQUIPMENT
}


// The copied ability the player is carrying now.
entity function CopycatKit_GetWeapon( entity player )
{
	foreach ( int slot in [ OFFHAND_EQUIPMENT, OFFHAND_RIGHT ] )
	{
		entity weapon = player.GetOffhandWeapon( slot )
		if ( IsValid( weapon ) && CopycatKit_IsCopiedAbility( weapon.GetWeaponClassName() ) )
			return weapon
	}

	return null
}


bool function CopycatKit_IsCopiedAbility( string weaponClass )
{
	if ( file.copiedAbilities.len() == 0 )
	{
		foreach ( string ref in split( COPYCAT_KIT_REFS, " " ) )
			file.copiedAbilities.append( CopycatKit_GetAbility( ref ) )
	}

	return file.copiedAbilities.contains( weaponClass )
}


// Legends cannot copy themselves.
bool function CopycatKit_IsOwnAbility( entity player, string kitRef )
{
	string ability = CopycatKit_GetAbility( kitRef )
	foreach ( int slot in [ OFFHAND_TACTICAL, OFFHAND_ULTIMATE ] )
	{
		entity weapon = player.GetOffhandWeapon( slot )
		if ( IsValid( weapon ) && weapon.GetWeaponClassName() == ability )
			return true
	}

	return false
}
#endif


#if SERVER
// Runs whenever the survival slot changes. An empty ref or another item only takes the copied ability away.
void function CopycatKit_Equip( entity player, string itemRef )
{
	CopycatKit_TakeAbility( player, COPYCAT_KIT_MAX_KEPT_CHARGE )

	if ( !IsAlive( player ) )
		return

	if ( !CopycatKit_IsKit( itemRef ) || CopycatKit_IsOwnAbility( player, itemRef ) )
	{
		// Vantage's whistle makes room for a kit.
		if ( PlayerHasPassive( player, ePassives.PAS_VANTAGE ) && !IsValid( player.GetOffhandWeapon( OFFHAND_EQUIPMENT ) ) )
			GivePlayerOffhandEquipment( player, VANTAGE_RECALL_WEAPON_NAME )
		return
	}

	int slot = CopycatKit_GetSlot( player )
	if ( IsValid( player.GetOffhandWeapon( slot ) ) )
		player.TakeOffhandWeapon( slot )

	string ability = CopycatKit_GetAbility( itemRef )
	player.GiveOffhandWeapon( ability, slot, [ COPYCAT_MOD ] )

	entity weapon = player.GetOffhandWeapon( slot )
	if ( !IsValid( weapon ) )
		return

	float charge = CopycatKit_IsUltimate( ability ) ? player.p.copycatUltCharge : player.p.copycatTactCharge
	weapon.SetWeaponPrimaryClipCount( int( weapon.GetWeaponPrimaryClipCountMax() * charge ) )
}


void function CopycatKit_TakeAbility( entity player, float maxKeptCharge )
{
	entity weapon = CopycatKit_GetWeapon( player )
	if ( !IsValid( weapon ) )
		return

	float charge = min( float( weapon.GetWeaponPrimaryClipCount() ) / max( 1, weapon.GetWeaponPrimaryClipCountMax() ), maxKeptCharge )
	if ( CopycatKit_IsUltimate( weapon.GetWeaponClassName() ) )
		player.p.copycatUltCharge = charge
	else
		player.p.copycatTactCharge = charge

	int slot = player.GetOffhandWeapon( OFFHAND_EQUIPMENT ) == weapon ? OFFHAND_EQUIPMENT : OFFHAND_RIGHT
	player.TakeOffhandWeapon( slot )
}


bool function CopycatKit_IsUltimate( string ability )
{
	return split( COPYCAT_KIT_ULTIMATES, " " ).contains( ability )
}


// The owner's own ultimate needs the slot. The copied ability comes back once that is over.
void function CopycatKit_LendSlot( entity player, int slot )
{
	entity weapon = CopycatKit_GetWeapon( player )
	if ( !IsValid( weapon ) || player.GetOffhandWeapon( slot ) != weapon )
		return

	CopycatKit_TakeAbility( player, 1.0 )
	thread CopycatKit_ReturnSlot_Thread( player )
}


void function CopycatKit_ReturnSlot_Thread( entity player )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	wait COPYCAT_KIT_LEND_TIME

	string itemRef = Inventory_GetPlayerEquipment( player, GADGET_SLOT )
	if ( CopycatKit_IsKit( itemRef ) && !IsValid( CopycatKit_GetWeapon( player ) ) )
		CopycatKit_Equip( player, itemRef )
}


void function CopycatKit_OnCharacterChanged( EHI playerEHI, ItemFlavor character )
{
	entity player = FromEHI( playerEHI )
	if ( IsValid( player ) && GadgetSlot_IsEnabled() )
		thread CopycatKit_OnCharacterChanged_Thread( player )
}


// The new legend may need the slot or have the same ability, so the kit goes on again after their own kit is in place.
void function CopycatKit_OnCharacterChanged_Thread( entity player )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	wait 0.5

	string itemRef = Inventory_GetPlayerEquipment( player, GADGET_SLOT )
	if ( !CopycatKit_IsKit( itemRef ) )
		return

	if ( CopycatKit_IsOwnAbility( player, itemRef ) )
	{
		PlayerThrowLoot( player, itemRef )
		Inventory_SetPlayerEquipment( player, "", GADGET_SLOT )
		return
	}

	CopycatKit_Equip( player, itemRef )
}
#endif


#if CLIENT
void function CopycatKit_Activate( entity player )
{
	entity weapon = CopycatKit_GetWeapon( player )
	if ( !IsValid( weapon ) || weapon.GetWeaponPrimaryClipCount() < weapon.GetAmmoPerShot() )
	{
		EmitSoundOnEntity( player, "Survival_UI_Ability_NotReady" )
		return
	}

	ActivateOffhandWeaponByIndex( player.GetOffhandWeapon( OFFHAND_EQUIPMENT ) == weapon ? OFFHAND_EQUIPMENT : OFFHAND_RIGHT )
}


// Charge of the copied ability in the survival slot of the HUD.
void function CopycatKit_UpdateHud( entity player, var rui, string itemRef )
{
	GetLocalClientPlayer().Signal( COPYCAT_KIT_HUD_SIGNAL )

	bool isKit = CopycatKit_IsKit( itemRef )
	RuiSetBool( rui, "gadgetChargeUIEnabled", isKit )
	if ( isKit )
		thread CopycatKit_UpdateHud_Thread( player, rui )
}


void function CopycatKit_UpdateHud_Thread( entity player, var rui )
{
	GetLocalClientPlayer().EndSignal( COPYCAT_KIT_HUD_SIGNAL )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	while ( true )
	{
		entity weapon = CopycatKit_GetWeapon( player )
		if ( IsValid( weapon ) )
		{
			float charge = float( weapon.GetWeaponPrimaryClipCount() ) / max( 1, weapon.GetWeaponPrimaryClipCountMax() )
			RuiSetString( rui, "gadgetChargePercent", Localize( "#N_PERCENT", int( charge * 100.0 ) ) )
			RuiSetFloat( rui, "gadgetChargeFrac", charge )
			RuiSetInt( rui, "ammoMinToFire", weapon.GetWeaponSettingInt( eWeaponVar.ammo_min_to_fire ) )
			RuiSetFloat( rui, "ammoRefillRate", weapon.GetWeaponSettingFloat( eWeaponVar.regen_ammo_refill_rate ) )
		}

		WaitFrame()
	}
}
#endif
