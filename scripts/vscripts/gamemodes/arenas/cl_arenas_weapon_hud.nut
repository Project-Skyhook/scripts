global function Arenas_WeaponHudInit
global function Arenas_SetWeaponHudShopOpen
global function Arenas_SetWeaponHudMarketOpen
#if DEVELOPER
global function Arenas_DebugWeaponHud
#endif

const vector SENTINEL_ENERGIZED_COLOR = <134, 255, 221>
const float SENTINEL_REENERGIZE_HINT_FRAC = 0.18

enum eChargeBar
{
	NONE,
	NEMESIS,
	SENTINEL,
	RAMPAGE,
	SNIPER_ULT,
}

enum eSentinelBar
{
	NEEDS_CELL,
	READY,
	ENERGIZING,
	ENERGIZED,
	RUNNING_OUT,
}

struct
{
	int sentinelBarState
	bool shopOpen
	bool marketOpen
	var rui
#if DEVELOPER
	var debugRui
	entity debugPlayer
	entity debugRetainedPlayer
	entity debugRetainedWeapon
	entity debugDisplayWeapon
	bool debugVisible
	bool debugIsMainWeaponSelected
	bool debugNoMainWeaponEquiped = true
	int debugWeaponTabSelected = -1
	string debugWeaponName
#endif
} file

void function Arenas_WeaponHudInit( entity localPlayer, var rui )
{
	thread Arenas_TrackWeaponHud( localPlayer, rui )
	if ( IsArenaMode() && !IsArenaDuelsMode() )
		thread Arenas_TrackTacticalChargeCount( localPlayer )
}

void function Arenas_TrackTacticalChargeCount( entity localPlayer )
{
	localPlayer.EndSignal( "OnDestroy" )
	var rui = CreatePermanentCockpitPostFXRui( $"ui/arenas_tactical_charges.rpak", HUD_Z_BASE + 1 )
	OnThreadEnd( void function() : ( rui )
	{
		RuiDestroyIfAlive( rui )
	} )
	RuiSetBool( rui, "isVisible", false )
	RuiSetBool( rui, "displayStockpileCharges", true )
	RuiSetBool( rui, "showTimerText", false )
	RuiSetInt( rui, "ammoMinToFire", 1 )
	while ( true )
	{
		entity player = GetLocalViewPlayer()
		entity tactical
		if ( IsValid( player ) )
			tactical = player.GetOffhandWeapon( OFFHAND_LEFT )
		int state = GetGameState()
		bool show = IsValid( player ) && IsAlive( player ) && IsValid( tactical ) && !IsWeaponInspectHidingHud()
			&& GetHudDefaultVisibility() && !file.shopOpen && !IsScoreboardShown() && !IsViewingDeathScreen()
			&& (state == eGameState.Prematch || state == eGameState.Playing)
		int clip = IsValid( tactical ) ? maxint( 0, tactical.GetWeaponPrimaryClipCount() ) : 0
		int reserve = IsValid( tactical ) ? maxint( 0, tactical.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) ) : 0
		// The animated Crypto slot already supplies the empty tactical frame.
		// Avoid a second charge badge containing zero when no drone remains.
		if ( show && PlayerHasPassive( player, ePassives.PAS_CRYPTO ) && clip == 0 && reserve == 0
			&& StatusEffect_GetSeverity( player, eStatusEffect.crypto_has_camera ) <= 0.0 )
			show = false
		RuiSetBool( rui, "isVisible", show )
		if ( show )
		{
			// Legacy ability metadata may report no reserve capacity even when
			// Arenas has placed paid uses into the native stockpile.
			int clipCapacity = maxint( clip, tactical.GetWeaponPrimaryClipCountMax() )
			int reserveCapacity = maxint( reserve, tactical.GetWeaponPrimaryAmmoCountMax( AMMOSOURCE_STOCKPILE ) )
			int unit = maxint( 1, tactical.GetWeaponSettingInt( eWeaponVar.ammo_per_shot ) )
				* maxint( 1, tactical.GetWeaponSettingInt( eWeaponVar.burst_fire_count ) )
			RuiSetInt( rui, "ammoMinToFire", unit )
			RuiSetInt( rui, "maxMagAmmo", clipCapacity )
			RuiSetInt( rui, "maxAmmo", reserveCapacity )
			// S9 truncates capacity*fraction before dividing by the charge unit.
			// A quarter ammo unit stays inside the same integer bucket while
			// preventing a floating-point round-trip from losing a whole charge.
			float clipFraction = clipCapacity > 0 ? min( 1.0, (float( clip ) + 0.25) / float( clipCapacity ) ) : 0.0
			float reserveFraction = reserveCapacity > 0 ? min( 1.0, (float( reserve ) + 0.25) / float( reserveCapacity ) ) : 0.0
			RuiSetFloat( rui, "chargeFrac", clipFraction )
			RuiSetFloat( rui, "stockpileFrac", reserveFraction )
			RuiSetBool( rui, "isSilenced", false )
			RuiSetFloat( rui, "reviveEndTime", player.GetPlayerNetTime( "reviveEndTime" ) )
			RuiSetFloat( rui, "bleedoutEndTime", player.GetPlayerNetTime( "bleedoutEndTime" ) )
		}
		WaitFrame()
	}
}

void function Arenas_SetWeaponHudShopOpen( bool open )
{
	file.shopOpen = open
}

void function Arenas_SetWeaponHudMarketOpen( bool open )
{
	file.marketOpen = open
	if ( file.rui != null )
		RuiSetBool( file.rui, "isDeathBoxMenuOpen", open )
}

bool function UsesAbilityWeaponHud( entity weapon )
{
	if ( !IsValid( weapon ) )
		return false

	string weaponClass = weapon.GetWeaponClassName()
	return weaponClass == MOBILE_HMG_WEAPON_NAME || weaponClass == MOUNTED_TURRET_WEAPON_NAME || weaponClass == SNIPERULT_WEAPON_NAME
}

void function Arenas_TrackWeaponHud( entity localPlayer, var rui )
{
	localPlayer.EndSignal( "OnDestroy" )
	WaitFrame()

	var chargeRui
	var nemesisRui
	int shownCharge = eChargeBar.NONE
	RuiSetBool( rui, "showChargeBar", false )
	RuiSetFloat3( rui, "chargeBarBorderOverlayColor", SrgbToLinear( <255,119,0> / 255.0 ) )
	RuiSetBool( rui, "showChargeBarBorderColor", false )
	RuiSetBool( rui, "showChargedAmmoIconOverride", false )
	RuiSetBool( rui, "showChargedAmmoOverride", false )
	file.rui = rui
	RuiSetBool( rui, "isDeathBoxMenuOpen", file.marketOpen )
#if DEVELOPER
	file.debugRui = rui
#endif
	OnThreadEnd( void function() : ( rui )
	{
		if ( file.rui == rui )
		{
			file.rui = null
			file.marketOpen = false
		}
		RuiDestroyIfAlive( rui )
#if DEVELOPER
		if ( file.debugRui == rui )
			file.debugRui = null
#endif
	} )

	entity previousPlayer
	entity previousWeapon
	entity previousPrimary
	entity previousSecondary
	entity retainedPrimaryPlayer
	entity retainedPrimaryWeapon
	string previousMods
	string previousRef
	int previousGrade = 0
	bool visible = false
	int tempestSeconds = 0
	asset previousAmmoBonus = $""
	RuiSetBool( rui, "isVisible", false )
	RuiSetBool( rui, "isTitan", false )
	RuiSetBool( rui, "showButtonHints", ShouldShowButtonHints() )

	while ( true )
	{
		entity player = GetLocalViewPlayer()
		bool tempest = IsValid( player ) && DoesPlayerHaveAutoLoaderBuff( player )
		int seconds = tempest ? maxint( 1, int( ceil( StatusEffect_GetTimeRemaining( player, eStatusEffect.has_auto_loader ) ) ) ) : 0
		if ( tempestSeconds != seconds )
		{
			tempestSeconds = seconds
			AutoLoader_UpdateWeaponHudTimer( rui, seconds )
		}
		int state = GetGameState()
		bool show = GetHudDefaultVisibility() && !IsViewingDeathScreen() && !file.shopOpen && (IsArenaDuelsMode() || !IsScoreboardShown()) && IsValid( player ) && IsAlive( player ) && !player.IsTitan()
			&& (state == eGameState.Prematch || state == eGameState.Playing)
		if ( IsArenaDuelsMode() )
			show = show && state == eGameState.Playing && player.GetPlayerNetInt( DUELS_STATE ) != eArenaDuelState.WAITING
		if ( show )
		{
			// Match the core inspect watcher, including animation cancellation.
			entity heldWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
			show = !IsValid( heldWeapon ) || heldWeapon.GetWeaponActivity() != ACT_VM_WEAPON_INSPECT
		}
		entity weapon
		entity primary
		entity secondary
		if ( show )
		{
			weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
			primary = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
			secondary = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 )
			if ( player != retainedPrimaryPlayer )
			{
				retainedPrimaryPlayer = player
				retainedPrimaryWeapon = null
			}
			if ( !IsValid( retainedPrimaryWeapon ) || (retainedPrimaryWeapon != primary && retainedPrimaryWeapon != secondary) )
				retainedPrimaryWeapon = null
			bool activePrimary = IsValid( weapon ) && (weapon == primary || weapon == secondary)
			bool activeAbility = UsesAbilityWeaponHud( weapon )
			if ( activePrimary )
				retainedPrimaryWeapon = weapon
			else if ( !activeAbility )
			{
				// Healing, ordnance and all ability previews temporarily select a
				// different hand weapon. Their ammo settings must not replace or
				// hide the last normal gun's inventory display.
				weapon = retainedPrimaryWeapon
				if ( !IsValid( weapon ) || (weapon != primary && weapon != secondary) )
					weapon = SURVIVAL_GetLastActiveWeapon( player )
				if ( !IsValid( weapon ) || (weapon != primary && weapon != secondary) )
					weapon = IsValid( primary ) ? primary : secondary
			}
			bool hasDisplayWeapon = IsValid( weapon ) && (weapon == primary || weapon == secondary || activeAbility)
			if ( !hasDisplayWeapon )
				weapon = null
		}

		// The ammo badge shares one slot. Tempest takes priority until its timer ends.
		asset ammoBonus = $""
		if ( tempest )
			ammoBonus = $"rui/hud/character_abilities/icon_caliber_fast_reload_dongle_2x_size"
		else if ( IsValid( weapon ) && weapon.HasMod( GUNNER_MOD_NAME ) )
			ammoBonus = $"rui/hud/character_abilities/rampart_passive_weapon_hud_dongle"

		if ( ammoBonus != previousAmmoBonus )
		{
			previousAmmoBonus = ammoBonus
			RuiSetBool( rui, "showPassiveBonusIconAmmo", ammoBonus != $"" )
			RuiSetImage( rui, "passiveBonusIconAmmo", ammoBonus )
		}

		if ( visible != show )
		{
			visible = show
			RuiSetBool( rui, "isVisible", show )
		}
#if DEVELOPER
		file.debugPlayer = player
		file.debugRetainedPlayer = retainedPrimaryPlayer
		file.debugRetainedWeapon = retainedPrimaryWeapon
		file.debugDisplayWeapon = weapon
		file.debugVisible = visible
#endif

		if ( show )
		{
			string mods = IsValid( weapon ) ? weapon.GetMods().join( " " ) : ""
			string weaponRef = IsValid( weapon ) ? GetWeaponClassNameWithLockedSet( weapon ) : ""
			int grade = IsValid( weapon ) ? weapon.GetGrade() : 0
			if ( player != previousPlayer || weapon != previousWeapon || mods != previousMods
				|| weaponRef != previousRef || grade != previousGrade
				|| primary != previousPrimary || secondary != previousSecondary )
			{
				if ( IsValid( weapon ) )
					Arenas_PopulateWeaponHud( rui, player, weapon, primary, secondary )
				else
					Arenas_ClearWeaponHud( rui, player )
				previousPlayer = player
				previousWeapon = weapon
				previousPrimary = primary
				previousSecondary = secondary
				previousMods = mods
				previousRef = weaponRef
				previousGrade = grade
			}
			if ( IsValid( weapon ) )
				Arenas_UpdateWeaponHudAmmo( rui, player, weapon )
		}
		// The nested bar shares the parent HUD lifetime and visibility. Read
		// the replicated charge every frame, including decay while holstered.
		int charge = eChargeBar.NONE
		if ( show && Nemesis_IsWeapon( weapon ) )
			charge = eChargeBar.NEMESIS
		else if ( show && IsValid( weapon ) && weapon.GetWeaponClassName() == SNIPERULT_WEAPON_NAME )
			charge = eChargeBar.SNIPER_ULT
		else if ( show && ChargedWeapon_IsSupported( weapon ) )
			charge = Rampage_IsWeapon( weapon ) ? eChargeBar.RAMPAGE : eChargeBar.SENTINEL

		if ( charge != shownCharge )
		{
			// S3 does not gate a nested draw through the parent boolean.
			// Destroy the owned child rather than leaving an empty bar behind.
			if ( chargeRui != null || nemesisRui != null )
				RuiDestroyNestedIfAlive( rui, "chargedHandle" )
			chargeRui = null
			nemesisRui = null
			if ( shownCharge == eChargeBar.SENTINEL || shownCharge == eChargeBar.RAMPAGE )
			{
				RuiSetBool( rui, "showChargeBarBorderColor", false )
				RuiSetBool( rui, "showChargedAmmoOverride", false )
				RuiSetBool( rui, "showChargedAmmoIconOverride", false )
				RuiSetFloat3( rui, "chargeBarBorderOverlayColor", SrgbToLinear( <255,119,0> / 255.0 ) )
			}

			if ( charge == eChargeBar.NEMESIS )
				nemesisRui = Arenas_CreateNemesisChargeBar( rui )
			else if ( charge != eChargeBar.NONE )
				chargeRui = Arenas_CreateSentinelChargeBar( rui, charge )
			shownCharge = charge
			RuiSetBool( rui, "showChargeBar", chargeRui != null || nemesisRui != null )
		}

		if ( nemesisRui != null )
			RuiSetFloat( nemesisRui, "chargeBarFrac", Nemesis_GetCharge( weapon ) )
		else if ( chargeRui != null )
		{
			if ( charge == eChargeBar.SNIPER_ULT )
				UpdateSniperUltChargeBar( chargeRui, player, weapon )
			else
				Arenas_UpdateSentinelChargeBar( rui, chargeRui, player, weapon )
		}
		WaitFrame()
	}
}

var function Arenas_CreateNemesisChargeBar( var rui )
{
	var chargeRui = RuiCreateNested( rui, "chargedHandle", $"ui/weapon_hud_charged_nemesis.rpak" )
	if ( chargeRui == null )
		return null

	RuiSetFloat3( chargeRui, "startBorderColor", SrgbToLinear( <127,127,127> / 255.0 ) )
	RuiSetFloat3( chargeRui, "middleBorderColor", SrgbToLinear( <84,130,219> / 255.0 ) )
	RuiSetFloat3( chargeRui, "endBorderColor", SrgbToLinear( <92,191,218> / 255.0 ) )
	RuiSetFloat( chargeRui, "chargeBarTimeRemaining", -1.0 )
	return chargeRui
}

var function Arenas_CreateSentinelChargeBar( var rui, int charge )
{
	bool rampage = charge == eChargeBar.RAMPAGE
	var chargeRui = RuiCreateNested( rui, "chargedHandle", $"ui/weapon_hud_charged.rpak" )
	if ( chargeRui == null )
		return null

	RuiSetFloat3( rui, "chargedAmmoOverrideColor", SrgbToLinear( (rampage ? <255,157,30> : SENTINEL_ENERGIZED_COLOR) / 255.0 ) )
	RuiSetImage( rui, "chargedAmmoIconOverride", $"rui/hud/gametype_icons/survival/sur_ammo_sniper_charged" )
	asset icon = rampage ? $"rui/ordnance_icons/grenade_incendiary" : $"rui/hud/loot/loot_stim_shield_small"
	if ( charge == eChargeBar.SNIPER_ULT )
	{
		icon = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_ultimate" ).hudIcon
		RuiSetBool( chargeRui, "showChargeProgressBar", true )
		RuiSetFloat3( chargeRui, "ammoColor", SrgbToLinear( ammoColors["sniper"] ) )
		RuiSetFloat3( chargeRui, "chargeBarColorLeft", SrgbToLinear( <22,110,194> / 255.0 ) )
		RuiSetFloat3( chargeRui, "chargeBarColorRight", SrgbToLinear( <73,161,245> / 255.0 ) )
		RuiSetFloat3( chargeRui, "chargeBGcolor", SrgbToLinear( <130,130,130> / 255.0 ) )
		RuiSetFloat3( chargeRui, "iconBGColor", SrgbToLinear( <130,130,130> / 255.0 ) )
		RuiSetFloat( chargeRui, "chargeBarTimeRemaining", -1.0 )
	}
	RuiSetImage( chargeRui, "chargeIcon", icon )
	RuiSetBool( chargeRui, "showChargeBar", true )
	RuiSetBool( chargeRui, "showChargeBarBorder", true )
	RuiSetBool( chargeRui, "showChargeIcon", true )
	RuiSetBool( chargeRui, "showChargeIconBG", true )
	file.sentinelBarState = -1
	return chargeRui
}

void function UpdateSniperUltChargeBar( var chargeRui, entity player, entity weapon )
{
	// The ammo counter already shows whole rounds. Fill the bar to the next one.
	int clip = maxint( 0, weapon.GetWeaponPrimaryClipCount() )
	int unit = maxint( 1, weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot ) )
	bool full = clip >= weapon.GetWeaponPrimaryClipCountMax()
	RuiSetFloat( chargeRui, "chargeBarFrac", full ? 1.0 : float( clip % unit ) / float( unit ) )

	bool available = !full && SniperUlt_CanUseAccelerant( player, weapon )
	int state = available ? eSentinelBar.READY : eSentinelBar.NEEDS_CELL
	if ( state != file.sentinelBarState )
	{
		file.sentinelBarState = state
		RuiSetFloat( chargeRui, "chargeBorderSaturation", available ? 1.0 : 0.0 )
		RuiSetFloat( chargeRui, "chargeIconSaturation", available ? 1.0 : 0.0 )
		RuiSetString( chargeRui, "chargeBarTextLeft", available ? Localize( "#WPN_SENTINEL_REENERGIZE_HINT" ) : "" )
	}
}

// Charge state is shared. A weapon change recreates the child with its own consumable.
void function Arenas_UpdateSentinelChargeBar( var rui, var chargeRui, entity player, entity weapon )
{
	// Only the player's own inventory is known here.
	bool rampage = Rampage_IsWeapon( weapon )
	bool available = player == GetLocalClientPlayer() && ChargedWeapon_HasConsumable( player, weapon )
	float energizingFrac = Sentinel_GetEnergizingFrac( player, weapon )
	float energizedFrac = Sentinel_GetEnergizedFrac( weapon )

	int state = available ? eSentinelBar.READY : eSentinelBar.NEEDS_CELL
	if ( energizingFrac >= 0.0 )
		state = eSentinelBar.ENERGIZING
	else if ( Sentinel_IsEnergized( weapon ) )
		state = available && energizedFrac < (rampage ? 0.25 : SENTINEL_REENERGIZE_HINT_FRAC) ? eSentinelBar.RUNNING_OUT : eSentinelBar.ENERGIZED

	if ( state != file.sentinelBarState )
	{
		file.sentinelBarState = state
		bool energizing = state == eSentinelBar.ENERGIZING
		bool energized = state == eSentinelBar.ENERGIZED || state == eSentinelBar.RUNNING_OUT
		vector barLeft = SrgbToLinear( (energized ? <0,155,146> : <22,110,194>) / 255.0 )
		vector barRight = SrgbToLinear( (energized ? SENTINEL_ENERGIZED_COLOR : <73,161,245>) / 255.0 )
		if ( rampage && energized )
		{
			barLeft = SrgbToLinear( <255,157,30> / 255.0 )
			barRight = SrgbToLinear( <255,0,4> / 255.0 )
		}
		vector background = SrgbToLinear( <130,130,130> / 255.0 )
		float saturation = state == eSentinelBar.NEEDS_CELL ? 0.0 : 1.0

		string label = ""
		string hint = ""
		if ( rampage )
		{
			if ( state == eSentinelBar.NEEDS_CELL )
				hint = Localize( "#WPN_DRAGON_LMG_ENERGIZE_CONSUMABLE_REQUIRED", Localize( "#WPN_THERMITE_GRENADE" ) )
			else if ( state == eSentinelBar.READY || state == eSentinelBar.RUNNING_OUT )
				hint = Localize( "#WPN_DRAGON_LMG_ENERGIZE_HINT" )
			else
				label = Localize( energizing ? "#WPN_DRAGON_LMG_ENERGIZING_LABEL" : "#WPN_DRAGON_LMG_ENERGIZE_LABEL" )
		}
		else if ( state == eSentinelBar.NEEDS_CELL )
			hint = Localize( "#WPN_SENTINEL_ENERGIZE_CONSUMABLE_REQUIRED", "1", Localize( "#SURVIVAL_PICKUP_HEALTH_COMBO_SMALL" ) )
		else if ( state == eSentinelBar.READY )
			hint = Localize( "#WPN_SENTINEL_ENERGIZE_HINT" )
		else if ( state == eSentinelBar.RUNNING_OUT )
			hint = Localize( "#WPN_SENTINEL_REENERGIZE_HINT" )
		else
			label = Localize( energizing ? "#WPN_SENTINEL_ENERGIZING_LABEL" : "#WPN_SENTINEL_ENERGIZE_LABEL" )

		foreach ( var target in [ rui, chargeRui ] )
		{
			RuiSetBool( target, "showChargeBarBorderColor", energized )
			RuiSetFloat3( target, "chargeBarBorderOverlayColor", barLeft )
			RuiSetBool( target, "showChargedAmmoIconOverride", energized && !rampage )
		}
		RuiSetBool( rui, "showChargedAmmoOverride", energized )

		RuiSetFloat3( chargeRui, "ammoColor", rampage && energized ? barLeft : SrgbToLinear( ammoColors[rampage ? "highcal" : "sniper"] ) )
		RuiSetString( chargeRui, "chargeBarTextLeft", label )
		RuiSetString( chargeRui, "chargeBarTextLeftLong", hint )
		RuiSetBool( chargeRui, "showChargeProgressBar", energizing || energized )
		RuiSetFloat3( chargeRui, "chargeBarColorLeft", barLeft )
		RuiSetFloat3( chargeRui, "chargeBarColorRight", barRight )
		RuiSetFloat3( chargeRui, "chargeBGcolor", energized ? barLeft : background )
		RuiSetFloat3( chargeRui, "iconBGColor", energized ? barRight : background )
		RuiSetFloat( chargeRui, "chargeBorderSaturation", saturation )
		RuiSetFloat( chargeRui, "chargeIconSaturation", saturation )
	}

	if ( state == eSentinelBar.ENERGIZING )
	{
		RuiSetFloat( chargeRui, "chargeBarFrac", energizingFrac )
		RuiSetFloat( chargeRui, "chargeBarTimeRemaining", (1.0 - energizingFrac) * Sentinel_GetEnergizeTime( weapon ) )
	}
	else
	{
		RuiSetFloat( chargeRui, "chargeBarFrac", energizedFrac )
		RuiSetFloat( chargeRui, "chargeBarTimeRemaining", -1.0 )
	}
}

void function Arenas_ClearWeaponHud( var rui, entity player )
{
	// Blank tab names hide unoccupied slots while the neutral panel stays up.
	RuiSetBool( rui, "isMainWeaponSelected", false )
	RuiSetBool( rui, "noMainWeaponEquiped", true )
	RuiSetInt( rui, "weaponTabSelected", -1 )
	RuiSetString( rui, "weaponName", "" )
	RuiSetString( rui, "skinName", "" )
	RuiSetInt( rui, "skinTier", 0 )
	RuiSetString( rui, "weaponNameTab0", "" )
	RuiSetString( rui, "weaponNameTab1", "" )
	RuiSetFloat3( rui, "ammoColorTab0", SrgbToLinear( <0.3,0.3,0.3> ) )
	RuiSetFloat3( rui, "ammoColorTab1", SrgbToLinear( <0.3,0.3,0.3> ) )
	RuiSetFloat3( rui, "ammoColor", SrgbToLinear( <0.5,0.5,0.5> ) )
	RuiSetFloat3( rui, "rarityColor", SrgbToLinear( <0.3,0.3,0.3> ) )
	RuiSetFloat3( rui, "borderDefaultColor", SrgbToLinear( <0.3,0.3,0.3> ) )
	RuiSetFloat3( rui, "ammoGlowColor", <0,0,0> )
	RuiSetInt( rui, "weaponTier", 0 )
	RuiSetInt( rui, "attachmentLockPips", 0 )
	RuiSetBool( rui, "ammoPoolVisible", false )
	RuiSetBool( rui, "hasAltAmmo", false )
	RuiSetInt( rui, "altMaxAmmo", 0 )
	RuiSetImage( rui, "altAmmoIcon", $"" )
	RuiSetFloat3( rui, "altAmmoColor", <0,0,0> )
	RuiSetInt( rui, "numFireModes", 1 )
	RuiSetInt( rui, "currentFireModeIndex", 0 )
	RuiSetString( rui, "fireMode", "" )
	RuiSetImage( rui, "fireModeIcon", $"" )
	RuiSetBool( rui, "shouldAlwaysUseFireModeColors", false )
	RuiSetBool( rui, "isWeaponAmped", false )
	RuiSetBool( rui, "sightDisabled", false )
	RuiSetImage( rui, "hudIcon", $"" )
	RuiSetImage( rui, "hudOverrideIcon", $"" )
	RuiSetBool( rui, "useHudOverrideIcon", false )
	RuiSetBool( rui, "hideInfiniteAmmoSymbol", false )
	RuiSetImage( rui, "ammoIcon", $"rui/hud/gametype_icons/survival/sur_ammo_blank" )
	foreach ( string name in ["maxMagAmmo", "maxAmmo", "clipAmmoFrac", "remainingAmmoFrac", "lifetimeShots", "ammoRegenRate"] )
		RuiSetFloat( rui, name, 0.0 )
	foreach ( string slot in ["barrel", "grip", "mag", "sight", "hopup", "hopupMultiA", "hopupMultiB"] )
	{
		RuiSetBool( rui, slot + "Allowed", false )
		RuiSetInt( rui, slot + "Tier", 0 )
		RuiSetImage( rui, slot + "Icon", $"" )
	}
	RuiTrackFloat( rui, "bleedoutEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )
	RuiTrackFloat( rui, "reviveEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "reviveEndTime" ) )
#if DEVELOPER
	file.debugIsMainWeaponSelected = false
	file.debugNoMainWeaponEquiped = true
	file.debugWeaponTabSelected = -1
	file.debugWeaponName = ""
#endif
}

void function Arenas_PopulateWeaponHud( var rui, entity player, entity weapon, entity primary, entity secondary )
{
	string weaponClass = weapon.GetWeaponClassName()
	bool isMobileSheila = weaponClass == MOBILE_HMG_WEAPON_NAME
	bool isSheila = isMobileSheila || weaponClass == MOUNTED_TURRET_WEAPON_NAME
	bool isSniperUlt = weaponClass == SNIPERULT_WEAPON_NAME
	// Only change the displayed tabs. The player's primary slots stay equipped.
	if ( UsesAbilityWeaponHud( weapon ) )
	{
		primary = isSniperUlt ? null : weapon
		secondary = isSniperUlt ? weapon : null
	}
	int selectedTab = -1
	if ( weapon == primary )
		selectedTab = 0
	else if ( weapon == secondary )
		selectedTab = 1
	vector ammoColor = Arenas_WeaponHudColor( weapon )
	RuiSetBool( rui, "isMainWeaponSelected", true )
	RuiSetBool( rui, "noMainWeaponEquiped", false )
	RuiSetInt( rui, "weaponTabSelected", selectedTab )
	RuiSetString( rui, "weaponName", Arenas_WeaponHudName( weapon ) )
#if DEVELOPER
	file.debugIsMainWeaponSelected = true
	file.debugNoMainWeaponEquiped = false
	file.debugWeaponTabSelected = selectedTab
	file.debugWeaponName = Arenas_WeaponHudName( weapon )
#endif
	RuiSetString( rui, "weaponNameTab0", Arenas_WeaponHudName( primary ) )
	RuiSetString( rui, "weaponNameTab1", Arenas_WeaponHudName( secondary ) )
	RuiSetFloat3( rui, "ammoColorTab0", Arenas_WeaponHudColor( primary ) )
	RuiSetFloat3( rui, "ammoColorTab1", Arenas_WeaponHudColor( secondary ) )
	RuiSetFloat3( rui, "ammoColor", ammoColor )
	RuiSetBool( rui, "sightDisabled", Akimbo_IsWeapon( weapon ) && weapon.GetScriptInt0() == 0 )
	RuiSetBool( rui, "ammoPoolVisible", weapon.GetWeaponSettingBool( eWeaponVar.uses_ammo_pool ) )
	RuiSetBool( rui, "isWeaponAmped", weapon.GetWeaponSettingBool( eWeaponVar.is_burn_mod ) )

	// The panel also displays CAR's alternate pool and a paired magazine.
	// All ammo counts use the same per-frame writer, so switching back from a
	// special weapon cannot retain an entity tracker for the previous gun.
	RuiSetFloat( rui, "lowAmmoFrac", weapon.GetWeaponSettingFloat( eWeaponVar.low_ammo_fraction ) )
	RuiTrackFloat( rui, "lifetimeShots", weapon, RUI_TRACK_WEAPON_LIFETIME_SHOTS )
	RuiTrackFloat( rui, "ammoRegenRate", weapon, RUI_TRACK_WEAPON_AMMO_REGEN_RATE )
	RuiTrackFloat( rui, "bleedoutEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )
	RuiTrackFloat( rui, "reviveEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "reviveEndTime" ) )
	asset hudIcon = isSheila ? $"rui/weapon_icons/weapon_rampart_turret" : Akimbo_GetHudIcon( weapon )
	RuiSetImage( rui, "hudIcon", hudIcon )
	RuiSetImage( rui, "hudOverrideIcon", isSniperUlt ? $"rui/weapon_icons/r5/weapon_vantage_sentinel" : $"" )
	RuiSetBool( rui, "useHudOverrideIcon", isSniperUlt )
	RuiSetBool( rui, "hideInfiniteAmmoSymbol", isSniperUlt )

	LootData data = WeaponHud_GetLootData( weapon )
	string skinName = ""
	int skinTier = 0
	if ( SURVIVAL_Loot_IsRefValid( data.ref ) && data.lootType == eLootType.MAINWEAPON && weapon.GetGrade() > 0 )
	{
		ItemFlavor weaponSkin = GetItemFlavorByNetworkIndex_DEPRECATED( weapon.GetGrade() )
		skinName = ItemFlavor_GetLongName( weaponSkin )
		if ( ItemFlavor_HasQuality( weaponSkin ) )
			skinTier = ItemFlavor_GetQuality( weaponSkin ) + 1
	}
	RuiSetString( rui, "skinName", skinName )
	RuiSetInt( rui, "skinTier", skinTier )
	int weaponTier = isSheila ? eLootTier.EPIC : data.tier
	RuiSetInt( rui, "weaponTier", weaponTier )
	bool locked = Akimbo_IsWeapon( weapon )
		|| (data.ref == weaponClass && GetWeaponClassNameWithLockedSet( weapon ) != weaponClass)
		|| (SURVIVAL_Loot_IsRefValid( data.ref ) && SURVIVAL_Weapon_IsAttachmentLocked( data.ref ))
	vector rarityColor = SrgbToLinear( <0.3,0.3,0.3> )
	if ( weaponTier > 0 && (locked || weaponTier > 1) )
		rarityColor = SrgbToLinear( GetKeyColor( COLORID_FRAME_LOOT_TIER0 + minint( weaponTier, 5 ) ) / 255.0 )
	RuiSetFloat3( rui, "rarityColor", rarityColor )
	RuiSetFloat3( rui, "borderDefaultColor", rarityColor )
	RuiSetFloat3( rui, "ammoGlowColor", locked || isSheila ? rarityColor : ammoColor )
	RuiSetInt( rui, "attachmentLockPips", locked && weaponTier < 5 ? weaponTier : 0 )
	asset ammoIcon = data.fakeAmmoIcon
	if ( isSniperUlt )
		ammoIcon = $"rui/hud/gametype_icons/survival/sur_ammo_sniper_charged"
	else if ( isSheila )
		ammoIcon = $"rui/hud/gametype_icons/survival/sur_ammo_rampart_hmg"
	else if ( Car_IsWeapon( weapon ) )
		ammoIcon = SURVIVAL_Loot_GetLootDataByRef( Car_GetActiveAmmoRef( weapon ) ).hudIcon
	else if ( data.tier != eLootTier.HEIRLOOM && SURVIVAL_Loot_IsRefValid( data.ammoType ) )
		ammoIcon = SURVIVAL_Loot_GetLootDataByRef( data.ammoType ).hudIcon
	if ( ammoIcon == $"" )
		ammoIcon = $"rui/hud/gametype_icons/survival/sur_ammo_unique"
	RuiSetImage( rui, "ammoIcon", ammoIcon )
	bool isCar = Car_IsWeapon( weapon )
	RuiSetBool( rui, "hasAltAmmo", isCar )
	RuiSetInt( rui, "altMaxAmmo", 0 )
	RuiSetImage( rui, "altAmmoIcon", isCar ? (Car_GetAlternateAmmoRef( weapon ) == "bullet"
		? $"rui/car_ui/secondary_light_ammo"
		: $"rui/car_ui/secondary_heavy_ammo") : $"" )
	RuiSetFloat3( rui, "altAmmoColor", isCar ? SrgbToLinear( ammoColors[Car_GetAlternateAmmoRef( weapon )] ) : <0,0,0> )

	array<string> allowedPoints = Arenas_GetWeaponAttachmentPoints( data.ref, weapon.GetMods() )
	array<string> points = ["barrel", "grip", "mag", "sight", "hopup", "hopupMulti_a", "hopupMulti_b"]
	array<string> slots = ["barrel", "grip", "mag", "sight", "hopup", "hopupMultiA", "hopupMultiB"]
	for ( int i = 0; i < points.len(); ++i )
	{
		string point = points[i]
		string slot = slots[i]
		bool allowed = allowedPoints.contains( point ) || (point == "sight" && Akimbo_IsWeapon( weapon ))
		int tier = 0
		asset icon = $""
		if ( allowed )
		{
			string installed = GetInstalledWeaponAttachment( weapon, point )
			if ( SURVIVAL_Loot_IsRefValid( installed ) )
			{
				LootData mod = SURVIVAL_Loot_GetLootDataByRef( installed )
				tier = mod.tier
				icon = mod.hudIcon
			}
			else
			{
				string style = GetAttachmentPointStyle( point, data.ref )
				if ( style in emptyAttachmentSlotImages )
					icon = emptyAttachmentSlotImages[style]
			}
		}
		RuiSetBool( rui, slot + "Allowed", allowed )
		RuiSetInt( rui, slot + "Tier", tier )
		RuiSetImage( rui, slot + "Icon", Arenas_GetPrivateSprite( icon ) )
	}
}

void function Arenas_UpdateWeaponHudAmmo( var rui, entity player, entity weapon )
{
	bool usesPool = weapon.GetWeaponSettingBool( eWeaponVar.uses_ammo_pool )
	int reserve = usesPool ? player.AmmoPool_GetCount( weapon.GetWeaponAmmoPoolType() )
		: weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
	int clip = maxint( 0, weapon.GetWeaponPrimaryClipCount() )
	int capacity = maxint( clip, weapon.GetWeaponPrimaryClipCountMax() )
	if ( usesPool && !weapon.UsesClipsForAmmo() )
	{
		// The L-STAR fires directly from its pool. Count those rounds only once.
		clip = maxint( 0, reserve )
		capacity = maxint( clip, player.AmmoPool_GetCapacity() )
		reserve = 0
	}
	else if ( weapon.GetWeaponClassName() == SNIPERULT_WEAPON_NAME )
	{
		// Sniper's Mark regenerates charge between whole shots.
		int unit = weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
		clip /= unit
		capacity /= unit
	}
	else if ( Akimbo_IsWeapon( weapon ) )
	{
		int pairClip = Akimbo_GetHudClip( weapon )
		int pairCapacity = Akimbo_GetHudCapacity( weapon )
		if ( pairClip >= 0 && pairCapacity >= pairClip )
		{
			clip = pairClip
			capacity = pairCapacity
		}
	}
	RuiSetFloat( rui, "maxMagAmmo", float( capacity ) )
	RuiSetFloat( rui, "clipAmmoFrac", capacity > 0 ? min( 1.0, (float( clip ) + 0.001) / float( capacity ) ) : 0.0 )
	// Infinity is a gameplay property, never a guessed large reserve count.
	bool infinite = GetCurrentPlaylistVarBool( "survival_infinite_ammo", false )
		|| weapon.GetWeaponSettingBool( eWeaponVar.ammo_no_remove_from_stockpile )
	RuiSetFloat( rui, "maxAmmo", UsesAbilityWeaponHud( weapon ) ? 0.0 : (infinite ? -1.0 : float( maxint( 0, reserve ) )) )
	RuiSetFloat( rui, "remainingAmmoFrac", 1.0 )
	if ( Car_IsWeapon( weapon ) )
	{
		int alternatePool = eAmmoPoolType[Car_GetAlternateAmmoRef( weapon )]
		// Unlike maxAmmo, this integer field has no infinity sentinel.
		RuiSetInt( rui, "altMaxAmmo", maxint( 0, player.AmmoPool_GetCount( alternatePool ) ) )
	}
	Arenas_UpdateWeaponHudFireMode( rui, player, weapon )
}

void function Arenas_UpdateWeaponHudFireMode( var rui, entity player, entity weapon )
{
	int modes = 1
	int selected = 0
	string name = ""
	asset icon = $""
	vector mode0Color = <1,1,1>
	vector mode1Color = <1,1,1>
	bool isCar = Car_IsWeapon( weapon )
	if ( isCar )
	{
		string activeRef = Car_GetActiveAmmoRef( weapon )
		// Keep both native ammo modes visible even when one pool is empty.
		// The server remains responsible for rejecting an empty finite swap.
		modes = 2
		selected = activeRef == "bullet" ? 1 : 0
		mode0Color = SrgbToLinear( ammoColors["highcal"] )
		mode1Color = SrgbToLinear( ammoColors["bullet"] )
		name = "#FIRE_MODE_AUTO"
		icon = $"rui/hud/weapon_toggle/automatic_fire"
	}
	else if ( Akimbo_IsWeapon( weapon ) && Akimbo_NativeModeAvailable() )
	{
		bool single = weapon.GetScriptInt0() == 1
		modes = 2
		selected = single ? 1 : 0
		name = single ? "#FIRE_MODE_SINGLE" : "#FIRE_MODE_AUTO"
		icon = single ? $"rui/hud/weapon_toggle/single_shot" : $"rui/hud/weapon_toggle/automatic_fire"
	}
	else if ( Akimbo_CanBePaired( weapon ) )
	{
		name = "#AKIMBO_EQUIP_ANOTHER"
		icon = $"rui/hud/weapon_toggle/automatic_fire"
	}
	else if ( DoesModExist( weapon, "vertical_firestar" ) || DoesModExist( weapon, "double_link_mod" ) )
	{
		bool firestar = DoesModExist( weapon, "vertical_firestar" )
		bool alternate = weapon.HasMod( firestar ? "vertical_firestar" : "double_link_mod" )
		modes = 2
		selected = alternate ? 1 : 0
		name = firestar ? (alternate ? "#FIRE_MODE_LINE" : "#FIRE_MODE_WALL") : (alternate ? "#FIRE_MODE_SPLIT" : "#FIRE_MODE_COMBINED")
		icon = alternate ? $"rui/hud/weapon_toggle/automatic_fire" : $"rui/hud/weapon_toggle/single_shot"
	}
	else
	{
		// Preserve the target's normal single/burst/auto select-fire behavior.
		bool selectfire = DoesModExist( weapon, "hopup_selectfire" ) && IsModActive( weapon, "hopup_selectfire" )
		bool highcal = DoesModExist( weapon, "hopup_highcal_rounds" ) && IsModActive( weapon, "hopup_highcal_rounds" )
		bool doubleTap = DoesModExist( weapon, "hopup_double_tap" ) && IsModActive( weapon, "hopup_double_tap" )
		bool altfire = DoesModExist( weapon, "altfire" )
		if ( selectfire || highcal || doubleTap || altfire )
		{
			modes = 2
			if ( highcal )
				selected = IsModActive( weapon, "altfire_highcal" ) ? 1 : 0
			else if ( doubleTap )
				selected = IsModActive( weapon, "altfire_double_tap" ) ? 1 : 0
			else if ( altfire )
				selected = IsModActive( weapon, "altfire" ) ? 1 : 0
			else
				selected = IsModActive( weapon, "hopup_selectfire" ) ? 1 : 0
		}
		if ( IsWeaponInSingleShotMode( weapon ) )
		{
			name = "#FIRE_MODE_SINGLE"
			icon = $"rui/hud/weapon_toggle/single_shot"
		}
		else if ( IsWeaponInBurstMode( weapon ) )
		{
			name = "#FIRE_MODE_BURST"
			icon = $"rui/hud/weapon_toggle/burst"
		}
		else if ( IsWeaponInAutomaticMode( weapon ) )
		{
			name = "#FIRE_MODE_AUTO"
			icon = $"rui/hud/weapon_toggle/automatic"
		}
		if ( weapon.GetWeaponClassName() == "mp_weapon_energy_shotgun" || weapon.HasMod( "hopup_energy_choke" ) )
		{
			bool enabled = weapon.IsChargeWeapon()
			modes = 2
			selected = enabled ? 0 : 1
			name = enabled ? "#ENERGY_CHOKE_ENABLED" : "#ENERGY_CHOKE_DISABLED"
			icon = enabled ? $"rui/hud/weapon_toggle/choke_enabled" : $"rui/hud/weapon_toggle/choke_disabled"
		}
	}
	RuiSetInt( rui, "numFireModes", modes )
	RuiSetInt( rui, "currentFireModeIndex", selected )
	RuiSetString( rui, "fireMode", name )
	RuiSetImage( rui, "fireModeIcon", icon )
	RuiSetBool( rui, "shouldAlwaysUseFireModeColors", isCar )
	RuiSetFloat3( rui, "firingMode0Color", mode0Color )
	RuiSetFloat3( rui, "firingMode1Color", mode1Color )
	RuiSetFloat3( rui, "firingMode2Color", <1,1,1> )
}

string function Arenas_WeaponHudName( entity weapon )
{
	if ( !IsValid( weapon ) )
		return ""
	string weaponClass = weapon.GetWeaponClassName()
	if ( weaponClass == MOUNTED_TURRET_WEAPON_NAME )
		weaponClass = MOBILE_HMG_WEAPON_NAME
	return GetWeaponInfoFileKeyField_GlobalString( weaponClass, "shortprintname" )
}

LootData function WeaponHud_GetLootData( entity weapon )
{
	LootData data = SURVIVAL_GetLootDataFromWeapon( weapon )
	string baseRef = weapon.GetWeaponClassName()
	// Mixtape can equip a tier that has no separate loot row. Keep its base ammo and slots.
	if ( !SURVIVAL_Loot_IsRefValid( data.ref ) && SURVIVAL_Loot_IsRefValid( baseRef ) )
	{
		data = clone SURVIVAL_Loot_GetLootDataByRef( baseRef )
		string ref = GetWeaponClassNameWithLockedSet( weapon )
		if ( ref == baseRef + WEAPON_LOCKEDSET_SUFFIX_WHITESET )
			data.tier = eLootTier.COMMON
		else if ( ref == baseRef + WEAPON_LOCKEDSET_SUFFIX_BLUESET )
			data.tier = eLootTier.RARE
		else if ( ref == baseRef + WEAPON_LOCKEDSET_SUFFIX_PURPLESET )
			data.tier = eLootTier.EPIC
		else if ( ref == baseRef + WEAPON_LOCKEDSET_SUFFIX_GOLD )
			data.tier = eLootTier.LEGENDARY
	}
	return data
}

vector function Arenas_WeaponHudColor( entity weapon )
{
	if ( !IsValid( weapon ) )
		return <0,0,0>
	string weaponClass = weapon.GetWeaponClassName()
	if ( weaponClass == SNIPERULT_WEAPON_NAME )
		return <0.1, 0.35, 1.0>
	if ( weaponClass == MOBILE_HMG_WEAPON_NAME || weaponClass == MOUNTED_TURRET_WEAPON_NAME )
		return SrgbToLinear( GetKeyColor( COLORID_FRAME_LOOT_TIER0 + eLootTier.EPIC ) / 255.0 )
	if ( Car_IsWeapon( weapon ) )
		return SrgbToLinear( ammoColors[Car_GetActiveAmmoRef( weapon )] )
	LootData data = WeaponHud_GetLootData( weapon )
	// S9 care-package weapons use their red special-ammo presentation even
	// when no normal ammo ref exists. Keep gold rarity separate from ammo.
	if ( data.tier == eLootTier.HEIRLOOM )
		return SrgbToLinear( AMMO_HEIRLOOM_COLOR )
	return SrgbToLinear( data.ammoType in ammoColors ? ammoColors[data.ammoType] : <0.5,0.5,0.5> )
}

#if DEVELOPER
string function Arenas_WeaponHudDebugWeapon( entity weapon )
{
	if ( !IsValid( weapon ) )
		return "invalid"
	return weapon.GetWeaponClassName() + " ehi=" + ToEHI( weapon )
}

void function Arenas_DebugWeaponHud()
{
	entity player = GetLocalViewPlayer()
	printt( "[Arenas Weapon HUD] state", GetGameState(), "playerValid", IsValid( player ), "ruiHandlePresent", file.debugRui != null,
		"shopOpen", file.shopOpen, "scoreboard", IsScoreboardShown() )
	if ( !IsValid( player ) )
		return
	entity primary = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
	entity secondary = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 )
	printt( "[Arenas Weapon HUD] alive", IsAlive( player ), "viewEhi", ToEHI( player ), "trackedViewMatches", file.debugPlayer == player,
		"retainedOwnerMatches", file.debugRetainedPlayer == player )
	printt( "[Arenas Weapon HUD] active", Arenas_WeaponHudDebugWeapon( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) ),
		"selected", Arenas_WeaponHudDebugWeapon( player.GetSelectedWeapon( eActiveInventorySlot.mainHand ) ) )
	printt( "[Arenas Weapon HUD] latestPrimary", Arenas_WeaponHudDebugWeapon( player.GetLatestPrimaryWeaponForIndexZeroOrOne( eActiveInventorySlot.mainHand ) ) )
	printt( "[Arenas Weapon HUD] normal0", Arenas_WeaponHudDebugWeapon( primary ), "normal1", Arenas_WeaponHudDebugWeapon( secondary ),
		"normal2", Arenas_WeaponHudDebugWeapon( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 ) ) )
	bool retainedOwned = IsValid( file.debugRetainedWeapon ) && (file.debugRetainedWeapon == primary || file.debugRetainedWeapon == secondary)
	printt( "[Arenas Weapon HUD] retained", Arenas_WeaponHudDebugWeapon( file.debugRetainedWeapon ), "retainedInGunSlots", retainedOwned,
		"display", Arenas_WeaponHudDebugWeapon( file.debugDisplayWeapon ) )
	// These are snapshots of our exact setters, not a fabricated native getter.
	printt( "[Arenas Weapon HUD] lastSet isVisible", file.debugVisible, "isMainWeaponSelected", file.debugIsMainWeaponSelected,
		"noMainWeaponEquiped", file.debugNoMainWeaponEquiped, "weaponTabSelected", file.debugWeaponTabSelected, "weaponName", file.debugWeaponName )
	printt( "[Arenas Weapon HUD] reviveEndTime", player.GetPlayerNetTime( "reviveEndTime" ),
		"bleedoutEndTime", player.GetPlayerNetTime( "bleedoutEndTime" ), "now", Time() )
	array<entity> mainWeapons = player.GetMainWeapons()
	for ( int i = 0; i < minint( mainWeapons.len(), 8 ); ++i )
		printt( "[Arenas Weapon HUD] main", i, Arenas_WeaponHudDebugWeapon( mainWeapons[i] ) )
}
#endif
