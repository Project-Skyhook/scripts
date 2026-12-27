global function WeaponDrivenConsumablesEnabled

global function OnWeaponAttemptOffhandSwitch_Consumable
global function OnWeaponActivate_Consumable
global function OnWeaponChargeBegin_Consumable
global function OnWeaponChargeEnd_Consumable
global function OnWeaponPrimaryAttack_Consumable
global function OnWeaponDeactivate_Consumable
global function OnWeaponOwnerChanged_Consumable
global function OnWeaponRaise_Consumable

global function Consumable_Init
global function Consumable_PredictConsumableUse
global function Consumable_IsValidConsumableInfo
global function Consumable_GetConsumableInfo
global function Consumable_CanUseConsumable
global function Consumable_CreatePotentialHealData
#if CLIENT
global function OnCreateChargeEffect_Consumable
global function OnCreateMuzzleFlashEffect_Consumable

global function Consumable_UseItemByType
global function Consumable_UseItemByRef
global function Consumable_UseCurrentSelectedItem
global function Consumable_GetBestConsumableTypeForPlayer
global function Consumable_GetLocalViewPlayerSelectedConsumableType
global function Consumable_SetSelectedConsumableType
global function Consumable_OnSelectedConsumableTypeNetIntChanged
global function Consumable_CancelHeal
global function Consumable_IsCurrentSelectedConsumableTypeUseful

global function Consumable_SetClientTypeOnly
#endif // CLIENT

#if SERVER
global function Consumable_AddCallback_OnPlayerHealingStarted
global function Consumable_AddCallback_OnPlayerHealingEnded
global function Consumable_IsValidModCommand
global function Consumable_ServerBotTryHeal
#endif // SERVER

global enum eConsumableType
{
	HEALTH_SMALL
	HEALTH_LARGE
	SHIELD_LARGE
	SHIELD_SMALL
	COMBO_FULL

	ULTIMATE

	_count
}

const float UNSET_CHARGE_TIME = -1
global struct ConsumableInfo
{
	LootData&           lootData
	float               chargeTime = UNSET_CHARGE_TIME
	string              cancelSoundName = ""
	float               healAmount
	float               shieldAmount
	float               ultimateAmount
	float               healTime
	table< int, float > healBonus = {
		[ePassives.PAS_SYRINGE_BONUS] = 0.0,
		[ePassives.PAS_HEALTH_BONUS_MED] = 0.0,
		[ePassives.PAS_HEALTH_BONUS_ALL] = 0.0
	}
	float               healCap = 100

	string modName
}

global struct PotentialHealData
{
	ConsumableInfo &consumableInfo
	int kitType
	int count
	int overHeal
	int overShield

	int possibleHealthAdd
	int possibleShieldAdd

	float healthPerSecond

	int totalOverheal
	int totalAppliedHeal
}

enum eUseConsumableResult
{
	ALLOW,
	DENY_NONE,
	DENY_ULT_FULL,
	DENY_ULT_NOTREADY,
	DENY_HEALTH_FULL,
	DENY_SHIELD_FULL,
	DENY_NO_HEALTH_KIT,
	DENY_NO_SHIELD_KIT,
	DENY_NO_PHOENIX_KIT,
	DENY_NO_KITS,
	DENY_NO_SHIELDS,
	DENY_FULL,
	COUNT,
}

enum eConsumableRecoveryType
{
	HEALTH,
	SHIELDS,
	COMBINED,
	ULTIMATE,
}

struct ConsumablePersistentData
{
	int usedHealth = 0
	int healAmount = 0
	int healthKitResourceId = 0
	int TEMP_shieldStatusHandle = 0
	int TEMP_healthStatusHandle = 0
	int lastMissingHealth = -1
	int lastMissingShields = -1
	int lastCurrentHealth = -1

	array<int> statusEffectHandles
}

struct
{
	table< string, int > modNameToConsumableType

	table< int, ConsumableInfo >              consumableTypeToInfo
	table< entity, array<int> >               playerHealResourceIds
	table< entity, ConsumablePersistentData > weaponPersistentData

	array< int > consumableUseOrder = []

	array< void functionref(entity) > Callbacks_OnPlayerHealingStarted
	array< void functionref(entity) > Callbacks_OnPlayerHealingEnded

	bool chargeTimesInitialized = false

	table< entity, float > playerToLastHealChatterTime
	table< entity, float > playerToLastShieldChatterTime

	#if SERVER
		table< entity, string > playerToNextMod
	#endif //SERVER
	#if CLIENT
		string clientPlayerNextMod

		bool healCompletedSuccessfully
		int  clientSelectedConsumableType
		int  healScreenFxHandle
	#endif // CLIENT

} file

global const int OFFHAND_SLOT_FOR_CONSUMABLES = OFFHAND_ANTIRODEO
global const string CONSUMABLE_WEAPON_NAME = "mp_ability_consumable"

const float HEAL_CHATTER_DEBOUNCE = 10.0
const RESTORE_HEALTH_COCKPIT_FX = $"P_heal_loop_screen"

//Wattson
const string WATTSON_EXTRA_ULT_ACCEL_SFX = "Wattson_Xtra_A"

// This init isn't with the rest of the weapon init functions in _utility_shared.gnut, because it has to run
// after the init for loot has been run so mods can be associated with the appropriate lootdata.
void function Consumable_Init()
{
	RegisterWeaponForUse( CONSUMABLE_WEAPON_NAME )
	RegisterSignal( "ConsumableDestroyRui" ) // idk really, from S7 or so...

	//Remote_RegisterUntypedFunction_deprecated( "ClientCallback_SetSelectedConsumableTypeNetInt") //, "int", INT_MIN, INT_MAX )
	//Remote_RegisterUntypedFunction_deprecated( "ClientCallback_SetNextHealModType") //, "string" )

	{ // Phoenix Kit - Full health and shields
		ConsumableInfo phoenixKit
		{
			phoenixKit.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_combo_full" )
			phoenixKit.healAmount = 100.0
			phoenixKit.shieldAmount = 100.0
			phoenixKit.cancelSoundName = ""
			phoenixKit.modName = "phoenix_kit"
		}
		file.consumableTypeToInfo[ eConsumableType.COMBO_FULL ] <- phoenixKit
	}

	{
		// Large shield cell
		ConsumableInfo shieldLarge
		{
			shieldLarge.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_combo_large" )
			shieldLarge.healAmount = 0.0
			shieldLarge.shieldAmount = 100.0
			shieldLarge.healCap = 0.0
			shieldLarge.cancelSoundName = ""
			shieldLarge.modName = "shield_large"
		}
		file.consumableTypeToInfo[ eConsumableType.SHIELD_LARGE ] <- shieldLarge
	}

	{
		// Small shield cell
		ConsumableInfo shieldSmall
		{
			shieldSmall.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_combo_small" )
			shieldSmall.healAmount = 0.0
			shieldSmall.shieldAmount = 25.0
			shieldSmall.healCap = 0.0
			shieldSmall.cancelSoundName = ""
			shieldSmall.modName = "shield_small"
		}
		file.consumableTypeToInfo[ eConsumableType.SHIELD_SMALL ] <- shieldSmall
	}

	{
		// Large health kit
		ConsumableInfo healthLarge
		{
			healthLarge.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_health_large" )
			healthLarge.healAmount = 100.0
			healthLarge.shieldAmount = 0.0
			healthLarge.cancelSoundName = ""
			healthLarge.modName = "health_large"
		}
		file.consumableTypeToInfo[ eConsumableType.HEALTH_LARGE ] <- healthLarge
	}

	{
		// Small health kit
		ConsumableInfo healthSmall
		{
			healthSmall.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_health_small" )
			healthSmall.healAmount = 25.0
			healthSmall.shieldAmount = 0.0
			healthSmall.cancelSoundName = ""
			healthSmall.modName = "health_small"
		}
		file.consumableTypeToInfo[ eConsumableType.HEALTH_SMALL ] <- healthSmall
	}

	{
		// Ultimate battery
		ConsumableInfo ultimateBattery
		{
			ultimateBattery.ultimateAmount = 35.0
			ultimateBattery.healAmount = 0
			ultimateBattery.healTime = 0.0
			ultimateBattery.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_ultimate" )
			ultimateBattery.cancelSoundName = ""
			ultimateBattery.modName = "ultimate_battery"
		}
		file.consumableTypeToInfo[ eConsumableType.ULTIMATE ] <- ultimateBattery
	}

	file.modNameToConsumableType[ "health_small" ] <-        eConsumableType.HEALTH_SMALL
	file.modNameToConsumableType[ "health_large" ] <-        eConsumableType.HEALTH_LARGE
	file.modNameToConsumableType[ "shield_small" ] <-        eConsumableType.SHIELD_SMALL
	file.modNameToConsumableType[ "shield_large" ] <-        eConsumableType.SHIELD_LARGE
	file.modNameToConsumableType[ "phoenix_kit" ] <-        eConsumableType.COMBO_FULL
	file.modNameToConsumableType[ "ultimate_battery" ] <-    eConsumableType.ULTIMATE

	file.consumableUseOrder.append( eConsumableType.SHIELD_LARGE )
	file.consumableUseOrder.append( eConsumableType.SHIELD_SMALL )
	file.consumableUseOrder.append( eConsumableType.COMBO_FULL )
	file.consumableUseOrder.append( eConsumableType.HEALTH_LARGE )
	file.consumableUseOrder.append( eConsumableType.HEALTH_SMALL )

	#if SERVER
		AddCallback_OnClientConnected( OnClientConnected )

		AddClientCommandCallbackNew( "SetSelectedConsumableTypeNetInt", ClientCommand_SetSelectedConsumableTypeNetInt )
		AddClientCommandCallbackNew( "SetNextHealModType", ClientCommand_SetNextHealModType  )

		RegisterSignal( "StartHeal" )
	#endif

	#if CLIENT
		AddCallback_OnPlayerConsumableInventoryChanged( SwitchSelectedConsumableIfEmptyAndPushClientSelectionToServer ) //client authoritative selection

		RegisterSignal( "StopChainHeal" )
		SetCallback_UseConsumable( Consumable_HandleConsumableUseCommand )
	#endif
}


void function OnClientConnected( entity player )
{
	file.playerHealResourceIds[player] <- []

	#if SERVER
	printt("OnClientConnected SERVER")
	file.playerToNextMod[player] <- "phoenix_kit"
	#endif
}

// =========================================================================================================================
// #     # #######    #    ######  ####### #     #       ####### #     # #     #  #####  ####### ### ####### #     #  #####
// #  #  # #         # #   #     # #     # ##    #       #       #     # ##    # #     #    #     #  #     # ##    # #     #
// #  #  # #        #   #  #     # #     # # #   #       #       #     # # #   # #          #     #  #     # # #   # #
// #  #  # #####   #     # ######  #     # #  #  #       #####   #     # #  #  # #          #     #  #     # #  #  #  #####
// #  #  # #       ####### #       #     # #   # #       #       #     # #   # # #          #     #  #     # #   # #       #
// #  #  # #       #     # #       #     # #    ##       #       #     # #    ## #     #    #     #  #     # #    ## #     #
//  ## ##  ####### #     # #       ####### #     #       #        #####  #     #  #####     #    ### ####### #     #  #####
// =========================================================================================================================


void function OnWeaponOwnerChanged_Consumable( entity weapon, WeaponOwnerChangedParams changeParams )
{
	// printt("OnWeaponOwnerChanged_Consumable")
	#if SERVER
		if ( !IsValid( changeParams.oldOwner ) )
		{
			ConsumablePersistentData data
			file.weaponPersistentData[ weapon ] <- data
		}
	#endif // SERVER

	file.playerToLastHealChatterTime[ weapon.GetOwner() ] <- Time()
	file.playerToLastShieldChatterTime[ weapon.GetOwner() ] <- Time()

	if ( file.chargeTimesInitialized )
		return

	foreach ( string modName, int consumableType in file.modNameToConsumableType )
	{
		ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]
		if ( info.chargeTime == UNSET_CHARGE_TIME )
		{
			#if SERVER
				weapon.SetMods( [ modName ] )
				info.chargeTime = weapon.GetWeaponSettingFloat( eWeaponVar.charge_time )
			#endif // SERVER
			#if CLIENT
				if ( weapon.GetOwner() != GetLocalClientPlayer() || !InPrediction() )
					return

				weapon.SetMods( [ modName ] )
				info.chargeTime = weapon.GetWeaponSettingFloat( eWeaponVar.charge_time )
			#endif // CLIENT
		}
	}

	file.chargeTimesInitialized = true
	weapon.SetMods( [] )
}


bool function OnWeaponAttemptOffhandSwitch_Consumable( entity weapon )
{
	if ( GetConsumableModOnWeapon( weapon ) == "" && weapon.GetOwner().IsBot() )
		return false

	printt("OnWeaponAttemptOffhandSwitch_Consumable#337")

#if SERVER
	if ( ! ( weapon.GetOwner() in file.playerToNextMod ) )
		return false

	printt("OnWeaponAttemptOffhandSwitch_Consumable#343")

	if ( !CanSwitchToWeapon( weapon, file.playerToNextMod[ weapon.GetOwner() ] ) )
		return false

	printt("OnWeaponAttemptOffhandSwitch_Consumable#348")
#endif

	#if CLIENT
		if ( !CanSwitchToWeapon( weapon, file.clientPlayerNextMod ) )
			return false
	#endif

	return true
}


void function OnWeaponActivate_Consumable( entity weapon )
{
	entity weaponOwner = weapon.GetOwner()
	string modName

	#if SERVER
		weapon.SetScriptTime0( Time() ) // sets heal start time for rui

		modName = file.playerToNextMod[ weaponOwner ]
		weapon.SetMods( [ modName ] )

		if ( modName == "phoenix_kit" )
			weapon.SetWeaponSkin( 1 )
		else
			weapon.SetWeaponSkin( 0 )

		Signal( weaponOwner, "StartHeal" )
		weaponOwner.SetPlayerNetBool( "isHealing", true )
		if ( modName == "shield_large" || modName == "shield_small" || modName == "phoenix_kit" )
			Mastery_Event( weaponOwner, "healing" )

		ConsumablePersistentData useData = file.weaponPersistentData[ weapon ]
		ResetConsumableData( useData )

		//Certain player movements are always restricted
		weaponOwner.DisableMantle()

		if ( GetCurrentPlaylistVarBool( "survival_healthkits_limit_movement", true ) )
		{
			useData.statusEffectHandles.append( StatusEffect_AddEndless( weaponOwner, eStatusEffect.move_slow, GetCurrentPlaylistVarFloat( "survival_healthkits_move_speed_reduction", 0.4 ) ) )
			useData.statusEffectHandles.append( StatusEffect_AddEndless( weaponOwner, eStatusEffect.disable_wall_run_and_double_jump, 1.0 ) )
		}

		foreach ( callbackFunc in file.Callbacks_OnPlayerHealingStarted )
		{
			callbackFunc( weaponOwner )
		}

		//Create tracking point of intrest for this heal.
		TrackingVision_CreatePOI( eTrackingVisionNetworkedPOITypes.PLAYER_HEAL, weaponOwner, weaponOwner.GetOrigin(), weaponOwner.GetTeam(), weaponOwner )
	#endif // SERVER

	#if CLIENT
		if ( weapon.GetOwner() != GetLocalClientPlayer() || !InPrediction() )
			return

		weapon.SetScriptTime0( Time() ) // sets heal start time for rui

		modName = file.clientPlayerNextMod
		weapon.SetMods( [ file.clientPlayerNextMod ] )

		file.healCompletedSuccessfully = false

		RunUIScript( "CloseAllMenus" )
	#endif // CLIENT

	if ( modName == "phoenix_kit" )
		weapon.SetWeaponSkin( 1 )
	else
		weapon.SetWeaponSkin( 0 )

	// The progress bar reads the duration here, before the raise callback.
	Consumable_SetUseMods( weapon, weaponOwner, modName )

	int consumableType  = file.modNameToConsumableType[ modName ]
	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]

#if CLIENT
	int count = SURVIVAL_CountItemsInInventory( weaponOwner, info.lootData.ref )
	if ( count <= 0 )
	{
		Consumable_CancelHeal( weaponOwner )
	}
	
	if ( IsFirstTimePredicted() )
	{
		Signal( weaponOwner, "StopChainHeal" )
		if ( GetCurrentPlaylistVarBool( "chain_heal_enabled", true ) )
		{
			int shieldGain = consumableType == eConsumableType.SHIELD_SMALL && Wildcard_FullCells( weaponOwner ) ? weaponOwner.GetShieldHealthMax() : int( info.shieldAmount )
			ChainHeal_Begin( consumableType, int( info.healAmount ), shieldGain, count,
				weaponOwner.GetMaxHealth() - weaponOwner.GetHealth(), weaponOwner.GetShieldHealthMax() - weaponOwner.GetShieldHealth(),
				Time(), GetCurrentPlaylistVarFloat( "chain_heal_queue_delay", 0.2 ) )
		}
	}

	Chroma_ConsumableBegin( weapon, info )
#endif // CLIENT

	#if SERVER
		weaponOwner.SetPlayerNetInt( "healingKitTypeCurrentlyBeingUsed", consumableType )
	#endif

	if ( file.consumableTypeToInfo[ consumableType ].healAmount > 0 )
	{
		if ( Time() - file.playerToLastHealChatterTime[ weaponOwner ] > HEAL_CHATTER_DEBOUNCE )
		{
			file.playerToLastHealChatterTime[ weaponOwner ] <- Time()
			PlayBattleChatterToSelfOnClientAndTeamOnServer( weaponOwner, "bc_healing" )
		}
	}
	else if ( file.consumableTypeToInfo[ consumableType ].shieldAmount > 0 )
	{
		if ( Time() - file.playerToLastShieldChatterTime[ weaponOwner ] > HEAL_CHATTER_DEBOUNCE )
		{
			file.playerToLastShieldChatterTime[ weaponOwner ] <- Time()
			PlayBattleChatterToSelfOnClientAndTeamOnServer( weaponOwner, "bc_usingShieldCell" )
		}
	}

	int consumableRecoveryType

	//Setting color for progress bar rui
	if ( file.consumableTypeToInfo[ consumableType ].healAmount > 0 )
	{
		if ( file.consumableTypeToInfo[ consumableType ].shieldAmount > 0 )
			consumableRecoveryType = eConsumableRecoveryType.COMBINED
		else
			 consumableRecoveryType = eConsumableRecoveryType.HEALTH
	}
	else if ( file.consumableTypeToInfo[ consumableType ].shieldAmount > 0 )
	{
		 consumableRecoveryType = eConsumableRecoveryType.SHIELDS
	}
	if ( file.consumableTypeToInfo[ consumableType ].ultimateAmount > 0 )
	{
		consumableRecoveryType = eConsumableRecoveryType.ULTIMATE
	}
	weapon.SetScriptInt0( consumableRecoveryType )

	#if CLIENT
		thread Consumable_DisplayProgressBar( weaponOwner, weapon, consumableRecoveryType )
	#endif
}


void function OnWeaponDeactivate_Consumable( entity weapon )
{
		entity weaponOwner = weapon.GetOwner()

	#if SERVER
		weaponOwner.SetPlayerNetBool( "isHealing", false )
		weaponOwner.SetPlayerNetInt( "healingKitTypeCurrentlyBeingUsed", -1 )

		ConsumablePersistentData useData = file.weaponPersistentData[ weapon ]

		if ( IsValid( weaponOwner ) )
		{
			foreach ( effectHandle in useData.statusEffectHandles )
				StatusEffect_Stop( weaponOwner, effectHandle )

			weaponOwner.EnableMantle()

			if ( useData.TEMP_shieldStatusHandle != 0 )
				StatusEffect_Stop( weaponOwner, useData.TEMP_shieldStatusHandle )

			if ( useData.TEMP_healthStatusHandle != 0 )
				StatusEffect_Stop( weaponOwner, useData.TEMP_healthStatusHandle )
		}

		foreach ( callbackFunc in file.Callbacks_OnPlayerHealingEnded )
			callbackFunc( weaponOwner )
	#endif // SERVER

	#if CLIENT
		if ( weapon.GetOwner() != GetLocalClientPlayer() )
			return

		Signal( weaponOwner, "ConsumableDestroyRui" )
		Chroma_ConsumableEnd()

		if ( !InPrediction() )
			return

		if ( IsFirstTimePredicted() )
		{
			if ( file.healCompletedSuccessfully && ChainHeal_GetQueued() >= 0 )
				thread UseQueuedHeal( weaponOwner, weapon )
			else
				ChainHeal_Finish( false )
		}

		string currentMod = GetConsumableModOnWeapon( weapon )
		if ( currentMod != "" )
		{
			int consumableType  = file.modNameToConsumableType[ currentMod ]
			ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]

			if ( !file.healCompletedSuccessfully && info.cancelSoundName != "" && DoesAliasExist( info.cancelSoundName ) )
			{
				EmitSoundOnEntity( weaponOwner, info.cancelSoundName )
			}
		}
	#endif //CLIENT
}


void function Consumable_SetUseMods( entity weapon, entity player, string modName )
{
	weapon.SetMods( [ modName ] )
	if ( modName == "shield_small" && Wildcard_FastCells( player ) )
		weapon.AddMod( "fast_heal" )
	if ( modName == "ultimate_battery" && PlayerHasPassive( player, ePassives.PAS_BATTERY_POWERED ) && PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_ONE ) )
		weapon.AddMod( "ultimate_battery_fast_charge" )
}


void function OnWeaponRaise_Consumable( entity weapon )
{
	string modName
	entity weaponOwner = weapon.GetOwner()

	#if SERVER
	modName = file.playerToNextMod[ weaponOwner ]
	#endif // SERVER

	#if CLIENT
		Assert( weaponOwner == GetLocalClientPlayer() )
		Assert( InPrediction() )

		if ( !IsFirstTimePredicted() )
			return

		modName = file.clientPlayerNextMod
	#endif // CLIENT

	int consumableType  = file.modNameToConsumableType[ modName ]

	if ( modName == "phoenix_kit" )
		weapon.SetWeaponSkin( 1 )
	else
		weapon.SetWeaponSkin( 0 )

	Consumable_SetUseMods( weapon, weaponOwner, modName )
	if ( file.consumableTypeToInfo[ consumableType ].ultimateAmount > 0 && ShouldPlayUltimateSuperchargedFX( weaponOwner ) )
		weapon.AddMod( "ultimate_battery_supercharged_fx" )
}


#if CLIENT
// These IDs refer to eConsumableType in this weapon script, including for shield items.
bool function Consumable_CanFollowHeal( entity player, int active, int selected )
{
	if ( !(active in file.consumableTypeToInfo) || !(selected in file.consumableTypeToInfo) )
		return false

	ConsumableInfo current = file.consumableTypeToInfo[ active ]
	if ( current.healAmount <= 0 && current.shieldAmount <= 0 )
		return false

	ConsumableInfo nextKit = file.consumableTypeToInfo[ selected ]
	int count = SURVIVAL_CountItemsInInventory( player, nextKit.lootData.ref )
	if ( count <= (selected == active ? 1 : 0) )
		return false

	int healthGap = player.GetMaxHealth() - player.GetHealth()
	int shieldGap = player.GetShieldHealthMax() - player.GetShieldHealth()
	if ( active == eConsumableType.SHIELD_SMALL && Wildcard_FullCells( player ) )
		shieldGap = 0
	return (nextKit.healAmount > 0 && healthGap > int( current.healAmount )) ||
	       (nextKit.shieldAmount > 0 && shieldGap > int( current.shieldAmount ))
}

void function Consumable_DisplayProgressBar( entity player, entity weapon, int consumableRecoveryType )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "ConsumableDestroyRui" )

	float startTime = Time()
	float duration = weapon.GetWeaponSettingFloat( eWeaponVar.raise_time ) + weapon.GetWeaponSettingFloat( eWeaponVar.charge_time )
	if ( duration <= 0.0 )
		return

	string activeMod = GetConsumableModOnWeapon( weapon )
	int active = activeMod in file.modNameToConsumableType ? file.modNameToConsumableType[ activeMod ] : -1
	var rui = CreateFullscreenRui( $"ui/s31/consumable_progress.rpak" )
	OnThreadEnd(
		function() : ( rui )
		{
			RuiDestroy( rui )
		}
	)

	RuiSetString( rui, "consumableName", weapon.GetWeaponSettingString( eWeaponVar.printname ) )
	RuiSetImage( rui, "hudIcon", weapon.GetWeaponSettingAsset( eWeaponVar.hud_icon ) )
	RuiSetInt( rui, "consumableType", consumableRecoveryType )
	RuiSetGameTime( rui, "healStartTime", startTime )
	RuiSetGameTime( rui, "setPointTime", startTime )
	RuiSetFloat( rui, "ratioAtSetPointTime", 0.0 )
	RuiSetFloat( rui, "totalHealTime", duration )
	RuiSetGameTime( rui, "endTime", startTime + duration )

	bool enabled = GetCurrentPlaylistVarBool( "chain_heal_enabled", true ) && active >= 0 && active != eConsumableType.ULTIMATE
	int lastMode = -1
	int lastQueued = -2
	bool lastEligible = false
	while ( Time() < startTime + duration )
	{
		int mode = enabled ? GetConVarInt( "hud_setting_chainHeal" ) : 0
		bool queueActive = mode == 1 || mode == 2
		int queued = queueActive ? ChainHeal_GetQueued() : -1
		if ( !(queued in file.consumableTypeToInfo) )
			queued = -1

		bool eligible = queueActive && Consumable_CanFollowHeal( player, active, file.clientSelectedConsumableType )
		if ( mode != lastMode || lastEligible != eligible )
		{
			RuiSetInt( rui, "chainHealMode", mode )
			RuiSetBool( rui, "queueActive", queueActive )
			RuiSetBool( rui, "canQueueSelectedItem", eligible )
			RuiSetString( rui, "hintKeyboardMouse", queueActive ? "#CHAIN_HEAL_CANCEL_HEAL_PC" : "#SURVIVAL_CANCEL_HEAL_PC" )
			RuiSetString( rui, "hintController", queueActive ? "#CHAIN_HEAL_CANCEL_HEAL_GAMEPAD" : "#SURVIVAL_CANCEL_HEAL_GAMEPAD" )
			lastEligible = eligible
			lastMode = mode
		}

		if ( queued != lastQueued )
		{
			asset icon = $""
			if ( queued >= 0 )
				icon = file.consumableTypeToInfo[ queued ].lootData.hudIcon
			RuiSetImage( rui, "nextHealInQueueIcon", icon )
			RuiSetInt( rui, "nextHealInQueue", queued )
			lastQueued = queued
		}
		WaitFrame()
	}
}


void function OnCreateMuzzleFlashEffect_Consumable( entity weapon, int fxHandle )
{
	if ( !IsValid( weapon.GetOwner() ) )
		return

	string modName = GetConsumableModOnWeapon( weapon )

	if ( modName == "health_small" )
		return

	if ( modName == "health_large" )
		return

	int armorTier   = EquipmentSlot_GetEquipmentTier( weapon.GetOwner(), "armor" )
	vector colorVec = GetFXRarityColorForTier( armorTier )

	EffectSetControlPointVector( fxHandle, 2, colorVec )
}

void function OnCreateChargeEffect_Consumable( entity weapon, int fxHandle )
{
	//printt( "Charge effect " + weapon + " " + fxHandle )
	if ( !IsValid( weapon.GetOwner() ) )
		return

	string modName = GetConsumableModOnWeapon( weapon )

	if ( modName == "health_small" )
		return

	if ( modName == "health_large" )
		return

	int armorTier   = EquipmentSlot_GetEquipmentTier( weapon.GetOwner(), "armor" )
	vector colorVec = GetFXRarityColorForTier( armorTier )

	weapon.kv.renderColor = colorVec
	EffectSetControlPointVector( fxHandle, 2, colorVec )
}
#endif // CLIENT

//true or false based on if you're allowed to charge
bool function OnWeaponChargeBegin_Consumable( entity weapon )
{
	string currentMod = GetConsumableModOnWeapon( weapon )
	Assert( currentMod != "", "No consumable mods on weapon" )
	if ( currentMod == "" )
		return false

	entity player = weapon.GetOwner()

	int consumableType  = file.modNameToConsumableType[ currentMod ]
	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]

	string itemName = info.lootData.ref

	weapon.SetWeaponChargeFractionForced( 0.0 )

	#if SERVER
		ConsumablePersistentData useData = file.weaponPersistentData[ weapon ]

		if ( consumableType == eConsumableType.SHIELD_SMALL && Wildcard_FullCells( player ) )
		{
			info = clone info
			info.shieldAmount = float( player.GetShieldHealthMax() )
		}
		thread UseConsumable( player, info, useData )
	#endif // SERVER

	#if CLIENT
		if ( player != GetLocalViewPlayer() || !(InPrediction() && IsFirstTimePredicted()) )
			return true

		if ( ShouldPlayUltimateSuperchargedFX( player ) && DoesAliasExist( WATTSON_EXTRA_ULT_ACCEL_SFX ) )
		{
			EmitSoundOnEntity( player, WATTSON_EXTRA_ULT_ACCEL_SFX )
		}

		if ( SURVIVAL_CountItemsInInventory( weapon.GetOwner(), info.lootData.ref ) <= 0 )
		{
			Consumable_CancelHeal( weapon.GetOwner() )
		}
	#endif // CLIENT

	return true

}

void function OnWeaponChargeEnd_Consumable( entity weapon )
{
	string currentMod = GetConsumableModOnWeapon( weapon )
	Assert( currentMod != "", "No consumable mod on weapon" )
	entity player = weapon.GetOwner()

	int consumableType  = file.modNameToConsumableType[ currentMod ]
	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]
	string itemName     = info.lootData.ref

	float chargeFracAtEnd = weapon.GetWeaponChargeFraction()

	if ( chargeFracAtEnd < 1.0 )
	{
		Signal( player, "OnChargeEnd" )
	}

	printt( "chargeFracAtEnd", chargeFracAtEnd )

	#if CLIENT
	if ( player != GetLocalViewPlayer() )
		return

	if ( currentMod != "" ) //
	{
		if ( ShouldPlayUltimateSuperchargedFX( player ) )
		{
			StopSoundOnEntity( player, WATTSON_EXTRA_ULT_ACCEL_SFX )
		}
	}
#endif

	#if SERVER
		ConsumablePersistentData useData = file.weaponPersistentData[ weapon ]

		if ( IsAlive( player ) )
		{
			if ( weapon.GetWeaponChargeFraction() < 1.0 && !useData.usedHealth )
			{
				EntityHealResource_Remove( player, useData.healthKitResourceId )
			}
		}
	#endif // SERVER
}


var function OnWeaponPrimaryAttack_Consumable( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	printt("OnWeaponPrimaryAttack_Consumable")
	entity player = weapon.GetOwner()

	if ( weapon.GetWeaponChargeFraction() < 1.0 )
		return 0

	string currentMod = GetConsumableModOnWeapon( weapon )

	int consumableType  = file.modNameToConsumableType[ currentMod ]
	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]

	if ( SURVIVAL_CountItemsInInventory( weapon.GetOwner(), info.lootData.ref ) <= 0 )
	{
		return 1
	}

	#if SERVER
		string itemName = info.lootData.ref
		float healAmount = CalculateTotalHealFromItem( player, info )

		PIN_OnPlayerHealed( player, int( min( info.shieldAmount, player.GetShieldHealthMax() - player.GetShieldHealth() ) ), itemName, player, true )
		PIN_OnPlayerHealed( player, int( min( healAmount, player.GetMaxHealth() - player.GetHealth() ) ), itemName, player )

		ConsumablePersistentData useData = file.weaponPersistentData[ weapon ]
		useData.usedHealth = 1
		UpdateConsumableUse( player, info, useData )
		useData.healAmount = int( healAmount )

		if( info.ultimateAmount > 0 )
			UltimatePackUse( player, info )

		SURVIVAL_RemoveFromPlayerInventory( player, itemName, 1 )
		StatsHook_PlayerUsedResource( player, null, itemName )
		if ( Wildcard_Enabled() && info.modName == "shield_small" )
			Wildcard_OnCell( player )
		Remote_CallFunction_NonReplay( player, "ServerCallback_RefreshInventory" )
	#endif

	#if CLIENT
		if ( player != GetLocalClientPlayer() )
			return

		file.healCompletedSuccessfully = true

		bool playerAtFullHealthAndShields = player.GetHealth() >= player.GetMaxHealth() && player.GetShieldHealth() >= player.GetShieldHealthMax()

		if ( !IsConsumableTypeUsefulToPlayer( player, file.clientSelectedConsumableType ) && !playerAtFullHealthAndShields )
		{
			TryUpdateCurrentSelectedConsumableToBest( player )
		}

		if ( info.healAmount > 0 && info.shieldAmount == 0 )
		{
			thread DoHealScreenFX( player )
		}
		Chroma_ConsumableSucceeded( info )
	#endif

	return 1
}

// ============================================================================================================================
//  #####  #       ### ####### #     # #######    ####### #     # #     #  #####  ####### ### ####### #     #  #####
// #     # #        #  #       ##    #    #       #       #     # ##    # #     #    #     #  #     # ##    # #     #
// #       #        #  #       # #   #    #       #       #     # # #   # #          #     #  #     # # #   # #
// #       #        #  #####   #  #  #    #       #####   #     # #  #  # #          #     #  #     # #  #  #  #####
// #       #        #  #       #   # #    #       #       #     # #   # # #          #     #  #     # #   # #       #
// #     # #        #  #       #    ##    #       #       #     # #    ## #     #    #     #  #     # #    ## #     #
//  #####  ####### ### ####### #     #    #       #        #####  #     #  #####     #    ### ####### #     #  #####
// ============================================================================================================================

#if CLIENT

void function Consumable_SetClientTypeOnly()
{
	file.clientSelectedConsumableType = eConsumableType.COMBO_FULL
}

void function Consumable_UseCurrentSelectedItem( entity player )
{
	int selectedPickupType = file.clientSelectedConsumableType
	//printt("Consumable_UseCurrentSelectedItem", selectedPickupType, Consumable_CanUseConsumable( player, selectedPickupType ))
	if ( !Consumable_CanUseConsumable( player, selectedPickupType ) )
	{
		return
		// auto-switch behavior - not using right now
		//selectedPickupType = Consumable_GetBestConsumableTypeForPlayer( player )
		//player.ClientCommand( "SetSelectedConsumableType " + selectedPickupType )
	}

	ConsumableInfo info = file.consumableTypeToInfo[ selectedPickupType ]

	thread AddModAndFireWeapon_Thread( player, info.modName )
}

void function Consumable_UseItemByRef( entity player, string itemName )
{
	ConsumableInfo info = GetConsumableInfoFromRef( itemName )

	thread AddModAndFireWeapon_Thread( player, info.modName )
}

void function Consumable_UseItemByType( entity player, int consumableType )
{
	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]

	thread AddModAndFireWeapon_Thread( player, info.modName )
}

void function Consumable_HandleConsumableUseCommand( entity player, string consumableCommand )
{
	int consumableType = eConsumableType._count

	if ( consumableCommand == "HEALTH_SMALL" )
		consumableType = eConsumableType.HEALTH_SMALL
	if ( consumableCommand == "HEALTH_LARGE" )
		consumableType = eConsumableType.HEALTH_LARGE
	if ( consumableCommand == "SHIELD_SMALL" )
		consumableType = eConsumableType.SHIELD_SMALL
	if ( consumableCommand == "SHIELD_LARGE" )
		consumableType = eConsumableType.SHIELD_LARGE
	if ( consumableCommand == "PHOENIX_KIT" )
		consumableType = eConsumableType.COMBO_FULL

	if ( consumableType == eConsumableType._count )
		return

	Consumable_UseItemByType( player, consumableType )
}

void function AddModAndFireWeapon_Thread( entity player, string modName )
{
	if ( ! (player == GetLocalClientPlayer() && player == GetLocalViewPlayer()) )
		return

	if ( player.IsBot() )
		return

	entity weapon = player.GetOffhandWeapon( OFFHAND_SLOT_FOR_CONSUMABLES )
	if ( !IsValid( weapon ) )
		return

	if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon )
	{
		int type = file.modNameToConsumableType[ modName ]
		ConsumableInfo info = file.consumableTypeToInfo[ type ]
		int count = SURVIVAL_CountItemsInInventory( player, info.lootData.ref )
		ChainHeal_Queue( type, int( info.healAmount ), int( info.shieldAmount ), count,
			player.GetMaxHealth() - player.GetHealth(), player.GetShieldHealthMax() - player.GetShieldHealth(), Time() )
		return
	}

	Signal( player, "StopChainHeal" )
	ChainHeal_Finish( false )
	StartConsumable( player, modName )
}

void function UseQueuedHeal( entity player, entity weapon )
{
	player.EndSignal( "StopChainHeal" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	// leave prediction and let the server replicate the completed use before checking the inventory and sending a single normal offhand request
	float deadline = Time() + 1.0
	WaitFrame()
	while ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon || player.GetPlayerNetBool( "isHealing" ) )
	{
		if ( Time() >= deadline || !IsValid( weapon ) || ChainHeal_GetQueued() < 0 )
		{
			ChainHeal_Finish( false )
			return
		}
		WaitFrame()
	}

	int next = ChainHeal_GetQueued()
	bool allowed = next >= 0 && IsValid( weapon ) && player.GetOffhandWeapon( OFFHAND_SLOT_FOR_CONSUMABLES ) == weapon
	allowed = allowed && Consumable_CanUseConsumable( player, next, false )
	next = ChainHeal_Finish( allowed )
	if ( next >= 0 )
		StartConsumable( player, file.consumableTypeToInfo[ next ].modName )
}

void function StartConsumable( entity player, string modName )
{
	file.clientPlayerNextMod = modName
	player.ClientCommand( "SetNextHealModType " + modName )
	//Remote_CallFunction_NonReplay( "ClientCallback_SetNextHealModType", modName )

	printt("AddModAndFireWeapon_Thread", "SetNextHealModType " + modName )

	ActivateOffhandWeaponByIndex( OFFHAND_SLOT_FOR_CONSUMABLES )
}

ConsumableInfo function GetConsumableInfoFromRef( string ref )
{
	foreach( int consumableType, ConsumableInfo info in file.consumableTypeToInfo )
	{
		if ( info.lootData.ref == ref )
			return info
	}

	Assert( 0, "Unknown ref \"" + ref + "\" used in mp_ability_consumable." )
	unreachable
}

int function Consumable_GetLocalViewPlayerSelectedConsumableType()
{
	return GetSelectedConsumableTypeForPlayer( GetLocalViewPlayer() )
}

int function GetSelectedConsumableTypeForPlayer( entity player )
{
	if ( !IsValid( player ) )
		return eConsumableType.HEALTH_SMALL

	return player.GetPlayerNetInt( "selectedHealthPickupType" )
}

void function Consumable_SetSelectedConsumableType( int type )
{
	GetLocalClientPlayer().ClientCommand( "SetSelectedConsumableTypeNetInt " + type )
	file.clientSelectedConsumableType = type
}

void function Consumable_OnSelectedConsumableTypeNetIntChanged( entity player, int oldkitType, int kitType, bool actuallyChanged )
{
	if ( !actuallyChanged )
		return

	if ( player != GetLocalClientPlayer() )
		return

	file.clientSelectedConsumableType = kitType
}

void function SwitchSelectedConsumableIfEmptyAndPushClientSelectionToServer( entity player )
{
	if ( player != GetLocalClientPlayer() )
		return

	ConsumableInfo kitInfo = Consumable_GetConsumableInfo( file.clientSelectedConsumableType )

	if ( SURVIVAL_CountItemsInInventory( player, kitInfo.lootData.ref ) == 0 )
	{
		file.clientSelectedConsumableType = Consumable_GetBestConsumableTypeForPlayer( player )
	}

	Consumable_SetSelectedConsumableType( file.clientSelectedConsumableType )
}

void function TryUpdateCurrentSelectedConsumableToBest( entity player )
{
	int healthPickupType = file.clientSelectedConsumableType

	if ( healthPickupType == -1 )
		return

	ConsumableInfo kitInfo = Consumable_GetConsumableInfo( healthPickupType )

	if ( SURVIVAL_CountItemsInInventory( player, kitInfo.lootData.ref ) > 0 )
	{
		// keep the current kit, because it heals and I don't have full health
		if ( kitInfo.healAmount > 0 && (player.GetHealth() < player.GetMaxHealth()) )
			return

		// keep the current kit because it shields and I don't have full shields
		if ( kitInfo.shieldAmount > 0 && player.GetShieldHealthMax() > 0 && (player.GetShieldHealth() < player.GetShieldHealthMax()) )
			return
	}

	healthPickupType = Consumable_GetBestConsumableTypeForPlayer( player )

	Consumable_SetSelectedConsumableType( healthPickupType )
}

int function Consumable_GetBestConsumableTypeForPlayer( entity player )
{
	array< PotentialHealData > healthDataArray
	foreach ( int consumableType in file.consumableUseOrder )
	{
		PotentialHealData healData = Consumable_CreatePotentialHealData( player, consumableType )
		healthDataArray.append( healData )
	}

	healthDataArray.sort( CompareHealData )

	foreach ( PotentialHealData healData in healthDataArray )
	{
		#if CLIENT
			printt( Localize( healData.consumableInfo.lootData.pickupString ), healData.totalAppliedHeal, healData.healthPerSecond )
		#endif
	}

	foreach ( PotentialHealData healData in healthDataArray )
	{
		if ( healData.count > 0 && IsConsumableTypeUsefulToPlayer( player, healData.kitType ) )
		{
			return healData.kitType
		}
	}

	return eConsumableType.HEALTH_SMALL
}

bool function Consumable_IsCurrentSelectedConsumableTypeUseful()
{
	entity player = GetLocalClientPlayer()

	return IsConsumableTypeUsefulToPlayer( player, file.clientSelectedConsumableType )
}

bool function IsConsumableTypeUsefulToPlayer( entity player, int consumableType )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return false

	if ( ! (consumableType in file.consumableTypeToInfo) )
		return false

	if ( SURVIVAL_CountItemsInInventory( player, file.consumableTypeToInfo[ GetSelectedConsumableTypeForPlayer( player ) ].lootData.ref ) == 0 )
		return true

	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]

	return (info.shieldAmount > 0 && (player.GetShieldHealth() < player.GetShieldHealthMax())) || (info.healAmount > 0 && (player.GetHealth() < player.GetMaxHealth()))
}

void function DoHealScreenFX( entity player )
{
	EndSignal( player, "OnDeath" )
	EndSignal( player, "OnDestroy" )

	if ( player != GetLocalViewPlayer() )
		return

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	if ( EffectDoesExist( file.healScreenFxHandle ) )
		return

	int fxID = GetParticleSystemIndex( RESTORE_HEALTH_COCKPIT_FX )
	file.healScreenFxHandle = StartParticleEffectOnEntity( cockpit, fxID, FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	EffectSetIsWithCockpit( file.healScreenFxHandle, true )

	OnThreadEnd( function() {
		if ( EffectDoesExist( file.healScreenFxHandle ) )
			EffectStop( file.healScreenFxHandle, false, true )
	} )

	WaitFrame()
}

void function PlayConsumableUseChroma( entity weapon, ConsumableInfo info )
{
	EndSignal( weapon.GetOwner(), "ConsumableDestroyRui" )

	float raiseTime = weapon.GetWeaponSettingFloat( eWeaponVar.raise_time )
	float chargeTime = weapon.GetWeaponSettingFloat( eWeaponVar.charge_time )

	Chroma_ConsumableBegin( weapon, info )

	OnThreadEnd(
		function() : ()
		{
			Chroma_ConsumableEnd()
		}
	)

	wait raiseTime + chargeTime

}

void function Consumable_CancelHeal( entity player )
{
	ChainHeal_Clear()
	entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( activeWeapon ) || activeWeapon.GetWeaponClassName() != CONSUMABLE_WEAPON_NAME )
		return

	player.ClientCommand( "invnext" )
}

bool function PlayerHasHealthKits( entity player )
{
	foreach ( int type, ConsumableInfo info in file.consumableTypeToInfo )
	{
		if ( info.healAmount > 0 )
		{
			if ( SURVIVAL_CountItemsInInventory( player, info.lootData.ref ) > 0 )
			{
				return true
			}
		}
	}

	return false
}

bool function PlayerHasShieldKits( entity player )
{
	foreach ( int type, ConsumableInfo info in file.consumableTypeToInfo )
	{
		if ( info.shieldAmount > 0 )
		{
			if ( SURVIVAL_CountItemsInInventory( player, info.lootData.ref ) > 0 )
			{
				return true
			}
		}
	}

	return false
}

string function GetCanUseResultString( int consumableUseActionResult )
{
	switch ( consumableUseActionResult )
	{
		case eUseConsumableResult.ALLOW:
		case eUseConsumableResult.DENY_NONE:
			return ""

		case eUseConsumableResult.DENY_ULT_FULL:
			return "#DENY_ULT_FULL"

		case eUseConsumableResult.DENY_ULT_NOTREADY:
			return "#DENY_ULT_NOTREADY"

		case eUseConsumableResult.DENY_HEALTH_FULL:
			return "#DENY_HEALTH_FULL"

		case eUseConsumableResult.DENY_SHIELD_FULL:
			return "#DENY_SHIELD_FULL"

		case eUseConsumableResult.DENY_NO_HEALTH_KIT:
			return "#DENY_NO_HEALTH_KIT"

		case eUseConsumableResult.DENY_NO_SHIELD_KIT:
			return "#DENY_NO_SHIELD_KIT"

		case eUseConsumableResult.DENY_NO_PHOENIX_KIT:
			return "#DENY_NO_PHOENIX_KIT"

		case eUseConsumableResult.DENY_NO_KITS:
			return "#DENY_NO_KITS"

		case eUseConsumableResult.DENY_NO_SHIELDS:
			return "#DENY_NO_SHIELDS"

		case eUseConsumableResult.DENY_FULL:
			return "#DENY_FULL"
		default:
			return ""
	}

	unreachable
}
#endif // CLIENT

// ================================================================================================================================
//  #####  ####### ######  #     # ####### ######     ####### #     # #     #  #####  ####### ### ####### #     #  #####
// #     # #       #     # #     # #       #     #    #       #     # ##    # #     #    #     #  #     # ##    # #     #
// #       #       #     # #     # #       #     #    #       #     # # #   # #          #     #  #     # # #   # #
//  #####  #####   ######  #     # #####   ######     #####   #     # #  #  # #          #     #  #     # #  #  #  #####
//       # #       #   #    #   #  #       #   #      #       #     # #   # # #          #     #  #     # #   # #       #
// #     # #       #    #    # #   #       #    #     #       #     # #    ## #     #    #     #  #     # #    ## #     #
//  #####  ####### #     #    #    ####### #     #    #        #####  #     #  #####     #    ### ####### #     #  #####
// ================================================================================================================================

#if SERVER
void function UseConsumable( entity player, ConsumableInfo info, ConsumablePersistentData useData )
{
	EndSignal( player, "OnChargeEnd" )

	string itemName = info.lootData.ref

	float delayScale
	if ( PlayerHasPassive( player, ePassives.PAS_FAST_HEAL ) || ( info.modName == "shield_small" && Wildcard_FastCells( player ) ) )
		delayScale = 0.5
	else if ( PlayerHasPassive( player, ePassives.PAS_MEDIC ) )
		delayScale = 0.75
	else
		delayScale = 1.0
	float delayTime = ( info.chargeTime * delayScale )

	float healDuration = max( info.healTime, 0.25 )
	float healAmount = CalculateTotalHealFromItem( player, info )
	float healPerSecond = healAmount / healDuration


	UpdateConsumableUse( player, info, useData )
	float endTime = Time() + delayTime
	while ( Time() < endTime )
	{
		UpdateConsumableUse( player, info, useData )
		WaitFrame()
	}
}

float function CalculateTotalHealFromItem( entity player, ConsumableInfo info )
{
	if( PlayerHasPassive( player, ePassives.PAS_SYRINGE_BONUS ) )
		return info.healAmount + info.healBonus[ ePassives.PAS_SYRINGE_BONUS ]

	if( PlayerHasPassive( player, ePassives.PAS_HEALTH_BONUS_MED ) )
		return info.healAmount + info.healBonus[ ePassives.PAS_HEALTH_BONUS_MED ]

	if( PlayerHasPassive( player, ePassives.PAS_HEALTH_BONUS_ALL ) )
		return info.healAmount + info.healBonus[ ePassives.PAS_HEALTH_BONUS_ALL ]

	return info.healAmount
}

void function UpdateConsumableUse( entity player, ConsumableInfo info, ConsumablePersistentData useData )
{
	int currentHealth = player.GetHealth()
	int currentShields = player.GetShieldHealth()
	int shieldHealthMax = player.GetShieldHealthMax()

	int resourceHealthRemaining = EntityHealResource_GetRemainingTotal( player )
	int virtualHealth = minint( currentHealth + resourceHealthRemaining, 100 )
	int missingHealth = 100 - virtualHealth
	int missingShields = shieldHealthMax - currentShields

	bool shouldUpdateHealth = missingHealth != useData.lastMissingHealth
	bool shouldUpdateShields = missingShields != useData.lastMissingShields

	if ( info.healAmount > 0 )
	{
		int healthToApply = minint( int( info.healAmount ), missingHealth )
		Assert( virtualHealth + healthToApply <= 100, "Bad math: " + virtualHealth + " + " + healthToApply + " > 100 " )

		int remainingHealth = int( info.healAmount - healthToApply )

		int shieldsToApply = 0
		if ( info.healCap > 100 && remainingHealth > 0 )
		{
			shieldsToApply = minint( remainingHealth, missingShields )
		}

		Assert( currentShields + shieldsToApply <= shieldHealthMax, "Bad math: " + currentShields + " + " + shieldsToApply + " > 100 " )

		if ( healthToApply || info.healTime > 0 ) // healTime items can exceed the cap
		{
			if ( useData.usedHealth )
			{
				StatusEffect_StopAllOfType( player, eStatusEffect.target_health )
				if ( info.healTime == 0 )
				{
					player.SetHealth( minint( currentHealth + healthToApply, player.GetMaxHealth() ) )
				}
				else
				{
					float healTime = info.healTime
					float healAmount = info.healAmount
					float HPS = healAmount / healTime
					if ( resourceHealthRemaining > 0 )
					{
						foreach ( resourceId in file.playerHealResourceIds[player] )
						{
							EntityHealResource_Remove( player, resourceId )
						}

						healAmount += float( resourceHealthRemaining )
						healTime += resourceHealthRemaining / healTime
					}

					useData.healthKitResourceId = EntityHealResource_Add( player, healTime, (healAmount / healTime), 0.0, info.lootData.ref, player )
					file.playerHealResourceIds[player].append( useData.healthKitResourceId )
				}
			}
			else if ( shouldUpdateHealth )
			{
				StatusEffect_StopAllOfType( player, eStatusEffect.target_health )
				useData.TEMP_healthStatusHandle = StatusEffect_AddEndless( player, eStatusEffect.target_health, (currentHealth + healthToApply + resourceHealthRemaining) / 100.0 )
			}
		}

		if ( shieldsToApply )
		{
			if ( useData.usedHealth )
			{
				StatusEffect_StopAllOfType( player, eStatusEffect.target_shields )
				player.SetShieldHealth( minint( currentShields + shieldsToApply, player.GetShieldHealthMax() ) )
			}
			else if ( shouldUpdateShields )
			{
				StatusEffect_StopAllOfType( player, eStatusEffect.target_shields )
				useData.TEMP_shieldStatusHandle = StatusEffect_AddEndless( player, eStatusEffect.target_shields, (currentShields + shieldsToApply) / float( shieldHealthMax ) )
			}
		}
	}

	if ( info.shieldAmount > 0 )
	{
		if ( useData.usedHealth )
		{
			player.SetShieldHealth( minint( int( player.GetShieldHealth() + info.shieldAmount ), shieldHealthMax ) )
		}
		else if ( shouldUpdateShields )
		{
			StatusEffect_StopAllOfType( player, eStatusEffect.target_shields )
			useData.TEMP_shieldStatusHandle = StatusEffect_AddEndless( player, eStatusEffect.target_shields, minint(player.GetShieldHealth() + int( info.shieldAmount ), shieldHealthMax) / float( shieldHealthMax ) )
		}
	}

	useData.lastMissingHealth = missingHealth
	useData.lastMissingShields = missingShields
	useData.lastCurrentHealth = currentHealth
}

int function EntityHealResource_GetRemainingTotal( entity player )
{
	array<int> activeHealResourceIds
	int totalRemaining

	foreach ( healResourceId in file.playerHealResourceIds[player] )
	{
		int remaining = EntityHealResource_GetRemainingHeals( player, healResourceId )
		if ( remaining <= 0 )
			continue

		activeHealResourceIds.append( healResourceId )
		totalRemaining = remaining
	}

	return totalRemaining
}

void function UltimatePackUse( entity player, ConsumableInfo info )
{
	entity ultimateAbility = player.GetOffhandWeapon( OFFHAND_INVENTORY )
	if ( !IsValid( ultimateAbility ) )
		return

	int ammo = ultimateAbility.GetWeaponPrimaryClipCount()
	int maxAmmo = ultimateAbility.GetWeaponPrimaryClipCountMax()
	int gain = int( maxAmmo * (info.ultimateAmount / 100.0) )
	if ( PlayerHasPassive( player, ePassives.PAS_BATTERY_POWERED ) )
		gain = maxAmmo
	else if ( PlayerHasPassive( player, ePassives.PAS_ULT_ACCEL_CHARGE ) )
	{
		// Round the upgraded fraction so 66.6 percent of 240 grants four full shots.
		float percent = GetCurrentPlaylistVarFloat( "upgrade_ult_accel_charge_frac", 66.6 )
		gain = int( maxAmmo * clamp( percent / 100.0, 0.0, 1.0 ) + 0.5 )
	}
	ultimateAbility.SetWeaponPrimaryClipCount( minint( ammo + gain, maxAmmo ) )
}

void function ClientCallback_SetNextHealModType(string nextModName)
{
	printt("ClientCallback_SetNextHealModType")
	//file.playerToNextMod[ player ] <- nextModName
}

void function ClientCallback_SetSelectedConsumableTypeNetInt( int consumableType )
{
	printt("ClientCallback_SetSelectedConsumableTypeNetInt")
	//SetSelectedConsumableTypeNetInt( player, consumableType )
}

void function ClientCommand_SetNextHealModType( entity player, array<string> args )
{
	if ( args.len() == 0 )
		return

	string nextModName = args[0]

	file.playerToNextMod[ player ] <- nextModName
}

void function ClientCommand_SetSelectedConsumableTypeNetInt( entity player, array<string> args )
{
	if ( args.len() == 0 )
		return

	int consumableType = int( args[0] )

	SetSelectedConsumableTypeNetInt( player, consumableType )
}

void function SetSelectedConsumableTypeNetInt( entity player, int consumableType )
{
	switch( consumableType )
	{
		case eConsumableType.COMBO_FULL:
		case eConsumableType.SHIELD_LARGE:
		case eConsumableType.SHIELD_SMALL:
		case eConsumableType.HEALTH_LARGE:
		case eConsumableType.HEALTH_SMALL:
			player.SetPlayerNetInt( "selectedHealthPickupType", consumableType )
			return

		default:
			Assert( 0, "tried to set an unsupported Consumable Type" )
			return
	}
}

void function ResetConsumableData( ConsumablePersistentData useData )
{
	useData.usedHealth = 0
	useData.healAmount = 0
	useData.healthKitResourceId = 0
	useData.TEMP_shieldStatusHandle = 0
	useData.TEMP_healthStatusHandle = 0
	useData.lastMissingHealth = -1
	useData.lastMissingShields = -1
	useData.lastCurrentHealth = -1
	useData.statusEffectHandles = []
}

void function Consumable_AddCallback_OnPlayerHealingStarted( void functionref(entity) callbackFunc )
{
	Assert( !file.Callbacks_OnPlayerHealingStarted.contains( callbackFunc ), "Already added " + string( callbackFunc ) + " with Consumable_AddCallback_OnPlayerHealingStarted" )
	file.Callbacks_OnPlayerHealingStarted.append( callbackFunc )
}

void function Consumable_AddCallback_OnPlayerHealingEnded( void functionref(entity) callbackFunc )
{
	Assert( !file.Callbacks_OnPlayerHealingEnded.contains( callbackFunc ), "Already added " + string( callbackFunc ) + " with Consumable_AddCallback_OnPlayerHealingStarted" )
	file.Callbacks_OnPlayerHealingEnded.append( callbackFunc )
}

bool function Consumable_IsValidModCommand( entity player, entity weapon, string mod, bool isAdd )
{
	if ( weapon.GetWeaponClassName() != CONSUMABLE_WEAPON_NAME )
		return false

	if ( ! ( mod in file.modNameToConsumableType ) )
		return false

	if ( isAdd )
	{
		if ( !Consumable_CanUseConsumable( player, file.modNameToConsumableType[ mod ], false ) )
			return false
	}

	return true
}
#endif // SERVER

// ======================================================================================================================
//  #####  #     #    #    ######  ####### ######     ####### #     # #     #  #####  ####### ### ####### #     #  #####
// #     # #     #   # #   #     # #       #     #    #       #     # ##    # #     #    #     #  #     # ##    # #     #
// #       #     #  #   #  #     # #       #     #    #       #     # # #   # #          #     #  #     # # #   # #
//  #####  ####### #     # ######  #####   #     #    #####   #     # #  #  # #          #     #  #     # #  #  #  #####
//       # #     # ####### #   #   #       #     #    #       #     # #   # # #          #     #  #     # #   # #       #
// #     # #     # #     # #    #  #       #     #    #       #     # #    ## #     #    #     #  #     # #    ## #     #
//  #####  #     # #     # #     # ####### ######     #        #####  #     #  #####     #    ### ####### #     #  #####
// ======================================================================================================================

bool function Consumable_IsValidConsumableInfo( int consumableType )
{
	return (consumableType in file.consumableTypeToInfo)
}


ConsumableInfo function Consumable_GetConsumableInfo( int consumableType )
{
	Assert( consumableType in file.consumableTypeToInfo, "Invalid ConsumableType \"" + consumableType + "\" not present in table." )

	return file.consumableTypeToInfo[ consumableType ]
}


PotentialHealData function Consumable_CreatePotentialHealData( entity player, int consumableType )
{
	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]
	string itemName     = info.lootData.ref

	PotentialHealData healData
	healData.kitType = consumableType
	healData.count = SURVIVAL_CountItemsInInventory( player, itemName )

	int missingHealth  = player.GetMaxHealth() - player.GetHealth()
	int missingShields = player.GetShieldHealthMax() - player.GetShieldHealth()

	healData.consumableInfo = clone info

	int appliedHeal = minint( missingHealth, int( info.healAmount ) )
	healData.overHeal = maxint( int( info.healAmount - missingHealth ), 0 )

	int appliedShields = minint( int( info.shieldAmount ), missingShields )
	healData.overShield = maxint( int( info.shieldAmount ) - missingShields, 0 )

	healData.totalAppliedHeal = appliedHeal + appliedShields
	healData.totalOverheal = (healData.overHeal + healData.overShield)

	healData.healthPerSecond = healData.totalAppliedHeal / info.chargeTime

	healData.possibleHealthAdd = int( info.healAmount )
	healData.possibleShieldAdd = minint( int( info.shieldAmount ), player.GetShieldHealthMax() )

	return healData
}


int function CompareHealData( PotentialHealData a, PotentialHealData b )
{
	if ( a.totalAppliedHeal < 75 && a.totalOverheal > 75 && a.totalOverheal > b.totalOverheal )
		return 1
	else if ( b.totalAppliedHeal < 75 && b.totalOverheal > 75 && b.totalOverheal > a.totalOverheal )
		return -1

	if ( a.totalAppliedHeal > 0 && b.totalAppliedHeal == 0 )
		return -1
	else if ( b.totalAppliedHeal > 0 && a.totalAppliedHeal == 0 )
		return 1

	if ( !a.possibleShieldAdd && !b.possibleShieldAdd )
	{
		if ( a.possibleHealthAdd > b.possibleHealthAdd )
			return -1
		else if ( b.possibleHealthAdd > a.possibleHealthAdd )
			return 1
	}

	if ( a.consumableInfo.chargeTime < b.consumableInfo.chargeTime )
		return -1
	else if ( a.consumableInfo.chargeTime > b.consumableInfo.chargeTime )
		return 1

	return 0
}


bool function Consumable_CanUseConsumable( entity player, int consumableType, bool printReason = true )
{

	if ( IsFallLTM() && IsPlayerShadowSquad( player ) )
		return false

	if ( InterruptedStopsHeals() && StatusEffect_GetSeverity( player, eStatusEffect.interrupted ) > 0.0 )
		return false

	int canUseResult = TryUseConsumable( player, consumableType )

	if ( canUseResult == eUseConsumableResult.ALLOW )
	{
		return true
	}

	#if CLIENT
		if ( printReason && !player.GetPlayerNetBool( "isHealing" ) )
		{
			switch( canUseResult )
			{
				case eUseConsumableResult.DENY_NO_KITS:
				case eUseConsumableResult.DENY_NO_HEALTH_KIT:
				case eUseConsumableResult.DENY_NO_PHOENIX_KIT:
				case eUseConsumableResult.DENY_SHIELD_FULL:
				case eUseConsumableResult.DENY_NO_SHIELDS:
					if ( player.GetHealth() < player.GetMaxHealth() && !PlayerHasHealthKits( player ) )
					{
						player.ClientCommand( "ClientCommand_Quickchat " + eCommsAction.INVENTORY_NEED_HEALTH )
					}
					else if ( player.GetShieldHealth() < player.GetShieldHealthMax() && !PlayerHasShieldKits( player ) )
					{
						player.ClientCommand( "ClientCommand_Quickchat " + eCommsAction.INVENTORY_NEED_SHIELDS )
					}
					break

				case eUseConsumableResult.DENY_NO_SHIELD_KIT:
				case eUseConsumableResult.DENY_HEALTH_FULL:
					if ( player.GetShieldHealth() < player.GetShieldHealthMax() && !PlayerHasShieldKits( player ) )
					{
						player.ClientCommand( "ClientCommand_Quickchat " + eCommsAction.INVENTORY_NEED_SHIELDS )
					}
					break

				default:
				}
			string reason = GetCanUseResultString( canUseResult )
			if ( reason == "" )
				return false

			if ( (PlayerHasHealthKits( player ) && player.GetHealth() < player.GetMaxHealth()) || (PlayerHasShieldKits( player ) && player.GetShieldHealth() < player.GetShieldHealthMax()) )
			{
				reason = Localize( "#SWITCH_HEALTH_KIT_ENTIRE", Localize ( GetCanUseResultString( canUseResult ) ), Localize( "#SWITCH_HEALTH_KIT" ) )
			}
			AnnouncementMessageRight( player, reason )
			return false
		}
	#endif
	return false
}


int function TryUseConsumable( entity player, int consumableType )
{
	#if CLIENT
		if ( player != GetLocalClientPlayer() )
			return eUseConsumableResult.DENY_NONE

		if ( player != GetLocalViewPlayer() )
			return eUseConsumableResult.DENY_NONE

		if ( IsWatchingReplay() )
			return eUseConsumableResult.DENY_NONE
	#elseif SERVER
		if ( Bleedout_IsPlayerGivingFirstAid( player ) )
			return eUseConsumableResult.DENY_NONE
	#endif
	if ( player.ContextAction_IsActive() && !player.ContextAction_IsRodeo() )
		return eUseConsumableResult.DENY_NONE

	if ( Bleedout_IsBleedingOut( player ) )
		return eUseConsumableResult.DENY_NONE

	if ( !IsAlive( player ) )
		return eUseConsumableResult.DENY_NONE

	if ( player.IsPhaseShifted() )
		return eUseConsumableResult.DENY_NONE

	if ( StatusEffect_GetSeverity( player, eStatusEffect.placing_phase_tunnel ) )
		return eUseConsumableResult.DENY_NONE

	if ( player.GetWeaponDisableFlags() == WEAPON_DISABLE_FLAGS_ALL )
		return eUseConsumableResult.DENY_NONE

	if ( player.IsTitan() )
		return eUseConsumableResult.DENY_NONE





	if ( consumableType == eConsumableType.ULTIMATE )
	{
		ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]
		int count           = SURVIVAL_CountItemsInInventory( player, info.lootData.ref )

		if ( count == 0 )
			return eUseConsumableResult.DENY_NONE

		entity ultimateAbility = player.GetOffhandWeapon( OFFHAND_INVENTORY )
		int ammo               = ultimateAbility.GetWeaponPrimaryClipCount()
		int maxAmmo            = ultimateAbility.GetWeaponPrimaryClipCountMax()

		if ( ammo >= maxAmmo )
			return eUseConsumableResult.DENY_ULT_FULL
		if ( !ultimateAbility.IsReadyToFire() )
			return eUseConsumableResult.DENY_ULT_NOTREADY
	}
	else
	{
		int currentHealth  = player.GetHealth()
		int currentShields = player.GetShieldHealth()
		bool canHeal       = false
		bool canShield     = false
		bool needHeal      = currentHealth < player.GetMaxHealth()
		bool needShield    = currentShields < player.GetShieldHealthMax()

		ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]

		int count = SURVIVAL_CountItemsInInventory( player, info.lootData.ref )
		if ( count == 0 )
		{
			if ( info.healAmount > 0 && info.shieldAmount > 0 )
				return eUseConsumableResult.DENY_NO_PHOENIX_KIT
			if ( info.healAmount > 0 )
				return eUseConsumableResult.DENY_NO_HEALTH_KIT
			if ( info.shieldAmount > 0 )
				return eUseConsumableResult.DENY_NO_SHIELD_KIT
		}

		if ( info.healAmount && !info.shieldAmount && info.healCap <= 100 )
		{
			if ( !needHeal )
				return eUseConsumableResult.DENY_HEALTH_FULL
		}
		else if ( info.shieldAmount && !info.healAmount )
		{
			if ( !needShield )
				return player.GetShieldHealthMax() > 0 ? eUseConsumableResult.DENY_SHIELD_FULL : eUseConsumableResult.DENY_NO_SHIELDS
		}
		else
		{
			if ( info.healAmount > 0 && currentHealth < info.healCap )
				canHeal = true

			if ( info.healAmount > 0 && info.healTime > 0 )
				canHeal = true

			if ( info.shieldAmount > 0 && needShield )
				canShield = true

			if ( info.healAmount > 0 && info.healCap > 100 )
			{
				int targetHealth = int( currentHealth + info.healAmount )
				int overHeal     = targetHealth - player.GetMaxHealth()
				if ( overHeal && currentShields < player.GetShieldHealthMax() )
					canShield = true
			}

			if ( !canHeal && !canShield )
			{
				if ( currentHealth == player.GetMaxHealth() && currentShields == player.GetShieldHealthMax() )
					return eUseConsumableResult.DENY_FULL

				return eUseConsumableResult.DENY_NO_KITS
			}
		}
	}

	return eUseConsumableResult.ALLOW
}


bool function CanSwitchToWeapon( entity weapon, string modName )
{
	if ( !IsValid( weapon ) )
		return false

	if ( !(modName in file.modNameToConsumableType) )
		return false

	entity player = weapon.GetOwner()

	int consumableType  = file.modNameToConsumableType[ modName ]
	ConsumableInfo info = file.consumableTypeToInfo[ consumableType ]
	string itemName     = info.lootData.ref


	if ( !Consumable_CanUseConsumable( player, consumableType, true ) )
		return false

	if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon )
		return false

	return true
}


string function GetConsumableModOnWeapon( entity weapon )
{
	foreach ( string mod in weapon.GetMods() )
	{
		foreach ( int consumableType, ConsumableInfo info in file.consumableTypeToInfo )
		{
			if ( mod == info.modName )
				return mod
		}
	}

	return ""
}


TargetKitHealthAmounts function Consumable_PredictConsumableUse( entity player, ConsumableInfo kitInfo )
{
	int currentHealth   = player.GetHealth()
	int maxHealth 		= player.GetMaxHealth()
	int currentShields  = player.GetShieldHealth()
	int shieldHealthMax = player.GetShieldHealthMax()

	int resourceHealthRemaining = 0
	int virtualHealth           = minint( currentHealth + resourceHealthRemaining, maxHealth )
	int missingHealth           = maxHealth - virtualHealth
	int missingShields          = shieldHealthMax - currentShields

	TargetKitHealthAmounts targetValues

	if ( kitInfo.healAmount > 0 )
	{
		int healthToApply = minint( int( kitInfo.healAmount ), missingHealth )
		Assert( virtualHealth + healthToApply <= maxHealth, "Bad math: " + virtualHealth + " + " + healthToApply + " > max health of " + maxHealth )

		if ( healthToApply || kitInfo.healTime > 0 ) //
			targetValues.targetHealth = (currentHealth + healthToApply + resourceHealthRemaining) / float( maxHealth )
	}

	if ( kitInfo.shieldAmount > 0 && shieldHealthMax > 0 )
		targetValues.targetShields = minint( player.GetShieldHealth() + int( kitInfo.shieldAmount ), shieldHealthMax ) / float( shieldHealthMax )

	return targetValues
}

bool function WeaponDrivenConsumablesEnabled()
{
	return (GetCurrentPlaylistVarInt( "weapon_driven_consumables", 1 ) == 1)
}


bool function ShouldPlayUltimateSuperchargedFX( entity player )
{
	if ( PlayerHasPassive( player, ePassives.PAS_BATTERY_POWERED ) )
		return true

	return false
}

#if SERVER
bool function Consumable_ServerBotTryHeal( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) || !player.IsBot() )
		return false

	int bestApHeal = AutoPlayerScript_PickBestHealingItem( player )
	int chosenType = -1
	switch ( bestApHeal )
	{
		case 0: chosenType = eConsumableType.SHIELD_SMALL; break
		case 1: chosenType = eConsumableType.SHIELD_LARGE; break
		case 2: chosenType = eConsumableType.HEALTH_SMALL; break
		case 3: chosenType = eConsumableType.HEALTH_LARGE; break
		case 4: chosenType = eConsumableType.COMBO_FULL;   break
	}

	if ( chosenType >= 0 && !Consumable_CanUseConsumable( player, chosenType, false ) )
		chosenType = -1

	if ( chosenType < 0 )
	{
		int hp = player.GetHealth()
		int maxHp = player.GetMaxHealth()
		int sh = player.GetShieldHealth()
		int maxSh = player.GetShieldHealthMax()
		bool needHp = (maxHp > 0 && hp < int( maxHp * 0.75 ))
		bool needSh = (maxSh > 0 && sh < int( maxSh * 0.60 ))

		if ( !needHp && !needSh )
			return false

		array<int> priorityOrder
		if ( needHp && needSh )
			priorityOrder = [ eConsumableType.COMBO_FULL, eConsumableType.SHIELD_LARGE, eConsumableType.HEALTH_LARGE, eConsumableType.SHIELD_SMALL, eConsumableType.HEALTH_SMALL ]
		else if ( needSh )
			priorityOrder = [ eConsumableType.SHIELD_LARGE, eConsumableType.SHIELD_SMALL, eConsumableType.COMBO_FULL ]
		else
			priorityOrder = [ eConsumableType.HEALTH_LARGE, eConsumableType.HEALTH_SMALL, eConsumableType.COMBO_FULL ]

		foreach ( int cType in priorityOrder )
		{
			if ( Consumable_CanUseConsumable( player, cType, false ) )
			{
				chosenType = cType
				break
			}
		}
	}

	if ( chosenType < 0 )
		return false

	ConsumableInfo info = file.consumableTypeToInfo[ chosenType ]
	file.playerToNextMod[ player ] <- info.modName
	thread Consumable_ServerBotHealThread( player, info )
	return true
}

void function Consumable_ServerBotHealThread( entity player, ConsumableInfo info )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	float dur = (info.chargeTime > 0.5) ? info.chargeTime : 3.5
	wait dur

	if ( !IsValid( player ) || !IsAlive( player ) || Bleedout_IsBleedingOut( player ) )
		return

	if ( SURVIVAL_CountItemsInInventory( player, info.lootData.ref ) <= 0 )
		return

	SURVIVAL_RemoveFromPlayerInventory( player, info.lootData.ref, 1 )

	if ( info.healAmount > 0 )
		player.SetHealth( minint( player.GetMaxHealth(), player.GetHealth() + int( info.healAmount ) ) )

	if ( info.shieldAmount > 0 && player.GetShieldHealthMax() > 0 )
		player.SetShieldHealth( minint( player.GetShieldHealthMax(), player.GetShieldHealth() + int( info.shieldAmount ) ) )
}
#endif // SERVER