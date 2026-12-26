//=========================================================
//	weapons/mp_ability_care_package.nut
//	Lifeline Care Package with Smart Squad-Upgrade Loot
//=========================================================

global function OnWeaponPrimaryAttack_care_package_medic

#if SERVER
const array<string> GOLD_PACKAGE_CONTENTS = [ "helmet_pickup_lv4_abilities", "backpack_pickup_lv4_revive_boost", "incapshield_pickup_lv4_selfrevive" ]
#endif

struct
{
	array<string> validSlots = [
		"armor",
		"helmet",
		"incapshield",
		"backpack",
	]

	#if SERVER
	table< entity, bool > usedGoldPackage
	#endif
} file

var function OnWeaponPrimaryAttack_care_package_medic( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	if ( ownerPlayer.IsPhaseShifted() )
		return 0

	CarePackagePlacementInfo placementInfo = GetCarePackagePlacementInfo( ownerPlayer )

	if ( placementInfo.failed )
		return 0

	#if SERVER
		vector origin = placementInfo.origin
		vector angles = placementInfo.angles

		entity fx = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( DROPPOD_SPAWN_FX ), origin, angles )
		array<string> smartContents = GenerateSmartCarePackageContents( ownerPlayer )

		// Upgrade: the first package after picking it holds gold gear only.
		if ( ownerPlayer.HasPassive( ePassives.PAS_ULT_UPGRADE_ONE ) && !( ownerPlayer in file.usedGoldPackage ) )
		{
			file.usedGoldPackage[ ownerPlayer ] <- true
			smartContents = clone GOLD_PACKAGE_CONTENTS
			if ( UpgradeCore_IsEnabled() )
				smartContents.append( "mp_pickup_xp_cache_dynamic" )
		}

		thread CreateCarePackageAirdrop(
			origin, angles,
			smartContents,
			fx, "droppod_loot_drop_lifeline",
			ownerPlayer, weapon.GetWeaponClassName()
		)
		PlayBattleChatterLineToSpeakerAndTeam( ownerPlayer, "bc_super" )

		PlayerUsedOffhand( ownerPlayer, weapon, true, null, { pos = origin } )
	#else
		PlayerUsedOffhand( ownerPlayer, weapon )
		SetCarePackageDeployed( true )
		ownerPlayer.Signal( "DeployableCarePackagePlacement" )
	#endif

	int ammoReq = weapon.GetAmmoPerShot()
	return ammoReq
}

#if SERVER
array<string> function GenerateSmartCarePackageContents( entity ownerPlayer )
{
	array<entity> teammates = GetPlayerArrayOfTeam_Alive( ownerPlayer.GetTeam() )
	if ( teammates.len() == 0 )
		return [ "medic_super", "medic_super_side", "top_tier_inventory" ]

	// 1. Track lowest equipment tier across alive squadmates
	table<string, int> lowestEquipmentTier
	foreach ( entity teammate in teammates )
	{
		if ( !IsValid( teammate ) )
			continue

		foreach ( string slot in file.validSlots )
		{
			int tier = EquipmentSlot_GetEquipmentTier( teammate, slot )
			if ( !( slot in lowestEquipmentTier ) || tier < lowestEquipmentTier[ slot ] )
				lowestEquipmentTier[ slot ] <- tier
		}
	}

	// Door 1: Guaranteed Armor Upgrade (min Rare/lv2, up to Epic/lv3 or Gold/lv4)
	string door1 = "medic_super"
	if ( "armor" in lowestEquipmentTier )
	{
		int targetArmorTier = maxint( lowestEquipmentTier[ "armor" ] + 1, eLootTier.RARE )
		if ( targetArmorTier <= eLootTier.LEGENDARY )
		{
			string suffix = ( targetArmorTier == eLootTier.LEGENDARY ) ? "_all_fast" : ""
			string candidate = "armor_pickup_lv" + targetArmorTier + suffix
			if ( SURVIVAL_Loot_IsRefValid( candidate ) && !SURVIVAL_Loot_IsRefDisabled( candidate ) )
				door1 = candidate
		}
	}

	// Door 2: Guaranteed Gear Upgrade (Helmet / Backpack / Knockdown Shield)
	array<string> gearUpgrades
	foreach ( string slot in [ "helmet", "backpack", "incapshield" ] )
	{
		if ( !( slot in lowestEquipmentTier ) )
			continue

		int targetTier = maxint( lowestEquipmentTier[ slot ] + 1, eLootTier.RARE )
		if ( targetTier > eLootTier.LEGENDARY )
			continue

		string suffix = ""
		if ( targetTier == eLootTier.LEGENDARY )
		{
			if ( slot == "helmet" )
				suffix = "_abilities"
			else if ( slot == "backpack" )
				suffix = "_revive_boost"
			else if ( slot == "incapshield" )
				suffix = "_selfrevive"
		}

		string candidate = slot + "_pickup_lv" + targetTier + suffix
		if ( SURVIVAL_Loot_IsRefValid( candidate ) && !SURVIVAL_Loot_IsRefDisabled( candidate ) )
			gearUpgrades.append( candidate )
	}

	string door2 = ( gearUpgrades.len() > 0 ) ? gearUpgrades.getrandom() : "medic_super_side"

	// Door 3: Guaranteed Weapon Attachment Upgrade for Squad's Primary Weapons
	array<string> attachmentUpgrades
	array<LootData> allAttachments = SURVIVAL_Loot_GetByType( eLootType.ATTACHMENT )

	foreach ( entity teammate in teammates )
	{
		if ( !IsValid( teammate ) )
			continue

		foreach ( entity wpn in SURVIVAL_GetPrimaryWeapons( teammate ) )
		{
			if ( !IsValid( wpn ) )
				continue

			string wpnClass = wpn.GetWeaponClassName()
			if ( !SURVIVAL_Loot_IsRefValid( wpnClass ) )
				continue

			LootData wpnData = SURVIVAL_Loot_GetLootDataByRef( wpnClass )
			foreach ( string attachPoint in wpnData.supportedAttachments )
			{
				if ( attachPoint != "barrel" && attachPoint != "mag" && attachPoint != "grip" )
					continue

				int curTier = 0
				string installed = GetInstalledWeaponAttachment( wpn, attachPoint )
				if ( installed != "" && SURVIVAL_Loot_IsRefValid( installed ) )
					curTier = SURVIVAL_Loot_GetLootDataByRef( installed ).tier

				int targetTier = maxint( curTier + 1, eLootTier.RARE )
				if ( targetTier > eLootTier.LEGENDARY )
					continue

				foreach ( LootData attachData in allAttachments )
				{
					if ( attachData.tier != targetTier )
						continue
					if ( SURVIVAL_Loot_IsRefDisabled( attachData.ref ) )
						continue
					if ( GetAttachPointForAttachment( attachData.ref ) != attachPoint )
						continue
					if ( !CanAttachToWeapon( attachData.ref, wpnClass ) )
						continue

					if ( !attachmentUpgrades.contains( attachData.ref ) )
						attachmentUpgrades.append( attachData.ref )
				}
			}
		}
	}

	string door3 = ( attachmentUpgrades.len() > 0 ) ? attachmentUpgrades.getrandom() : "top_tier_inventory"
	return [ door1, door2, door3 ]
}
#endif // SERVER
