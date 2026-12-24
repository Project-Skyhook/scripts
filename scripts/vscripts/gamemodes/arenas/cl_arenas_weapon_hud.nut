global function Arenas_WeaponHudInit
global function Arenas_SetWeaponHudShopOpen
global function Arenas_SetWeaponHudMarketOpen
#if DEVELOPER
global function Arenas_DebugWeaponHud
#endif

struct
{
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

void function Arenas_WeaponHudInit( entity localPlayer )
{
	thread Arenas_TrackWeaponHud( localPlayer )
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
	RuiSetBool( rui, "weaponInspect", false )
	RuiSetInt( rui, "ammoMinToFire", 1 )
	while ( true )
	{
		entity player = GetLocalViewPlayer()
		entity tactical
		if ( IsValid( player ) )
			tactical = player.GetOffhandWeapon( OFFHAND_LEFT )
		int state = GetGameState()
		bool show = IsValid( player ) && IsAlive( player ) && IsValid( tactical )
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

// Ordinary modes keep their native HUD until a private weapon is present.
bool function Arenas_UsesAddedWeaponHud( entity player )
{
	if ( !IsValid( player ) )
		return false
	foreach ( int slot in [0,1] )
	{
		entity weapon = player.GetNormalWeapon( slot )
		if ( ArenasCar_IsWeapon( weapon ) || ArenasNemesis_IsWeapon( weapon )
			|| (IsValid( weapon ) && Arenas_IsAkimboRef( weapon.GetWeaponClassName() )) )
			return true
	}
	entity active = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	return IsValid( active ) && (active.GetWeaponClassName() == ARENAS_MOBILE_HMG
		|| active.GetWeaponClassName() == Arenas_MOUNTED_TURRET_WEAPON_NAME)
}

void function Arenas_TrackWeaponHud( entity localPlayer )
{
	localPlayer.EndSignal( "OnDestroy" )
	WaitFrame()

	var rui = CreatePermanentCockpitPostFXRui( $"ui/arenas/s25/weapon_hud_v2.rpak", HUD_Z_BASE )
	var nemesisChargeRui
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
	var stock = ClWeaponStatus_GetWeaponHudRui( localPlayer )
	OnThreadEnd( void function() : ( rui, stock )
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
		if ( stock != null )
			RuiSetVisible( stock, true )
	} )

	entity previousPlayer
	entity previousWeapon
	entity previousPrimary
	entity previousSecondary
	entity retainedPrimaryPlayer
	entity retainedPrimaryWeapon
	string previousMods
	bool visible = false
	RuiSetBool( rui, "isVisible", false )
	RuiSetBool( rui, "isTitan", false )
	RuiSetBool( rui, "showButtonHints", ShouldShowButtonHints() )

	while ( true )
	{
		entity player = GetLocalViewPlayer()
		bool privateHud = IsArenaMode() || Arenas_UsesAddedWeaponHud( player )
		if ( stock != null )
			RuiSetVisible( stock, !privateHud )
		int state = GetGameState()
		bool show = privateHud && GetHudDefaultVisibility() && !IsViewingDeathScreen() && !file.shopOpen && (IsArenaDuelsMode() || !IsScoreboardShown()) && IsValid( player ) && IsAlive( player )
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
			bool activeSheila = IsValid( weapon ) && (weapon.GetWeaponClassName() == ARENAS_MOBILE_HMG
				|| weapon.GetWeaponClassName() == Arenas_MOUNTED_TURRET_WEAPON_NAME)
			if ( activePrimary )
				retainedPrimaryWeapon = weapon
			else if ( !activeSheila )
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
			bool hasDisplayWeapon = IsValid( weapon ) && (weapon == primary || weapon == secondary
				|| weapon.GetWeaponClassName() == ARENAS_MOBILE_HMG
				|| weapon.GetWeaponClassName() == Arenas_MOUNTED_TURRET_WEAPON_NAME)
			if ( !hasDisplayWeapon )
				weapon = null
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
			if ( player != previousPlayer || weapon != previousWeapon || mods != previousMods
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
			}
			if ( IsValid( weapon ) )
				Arenas_UpdateWeaponHudAmmo( rui, player, weapon )
		}
		// The nested bar shares the parent HUD lifetime and visibility. Read
		// the replicated charge every frame, including decay while holstered.
		bool showNemesisCharge = show && ArenasNemesis_IsWeapon( weapon )
		if ( showNemesisCharge && nemesisChargeRui == null )
		{
			nemesisChargeRui = RuiCreateNested( rui, "chargedHandle", $"ui/arenas/s25/weapon_hud_charged_nemesis.rpak" )
			if ( nemesisChargeRui != null )
			{
				RuiSetFloat3( nemesisChargeRui, "startBorderColor", SrgbToLinear( <127,127,127> / 255.0 ) )
				RuiSetFloat3( nemesisChargeRui, "middleBorderColor", SrgbToLinear( <84,130,219> / 255.0 ) )
				RuiSetFloat3( nemesisChargeRui, "endBorderColor", SrgbToLinear( <92,191,218> / 255.0 ) )
				RuiSetFloat( nemesisChargeRui, "chargeBarTimeRemaining", -1.0 )
			}
		}
		else if ( !showNemesisCharge && nemesisChargeRui != null )
		{
			// S3 does not gate a nested draw through the S25 parent boolean.
			// Destroy the owned child rather than leaving an empty bar behind.
			RuiDestroyNestedIfAlive( rui, "chargedHandle" )
			nemesisChargeRui = null
		}
		RuiSetBool( rui, "showChargeBar", showNemesisCharge && nemesisChargeRui != null )
		if ( nemesisChargeRui != null )
			RuiSetFloat( nemesisChargeRui, "chargeBarFrac", showNemesisCharge ? ArenasNemesis_GetCharge( weapon ) : 0.0 )
		WaitFrame()
	}
}

void function Arenas_ClearWeaponHud( var rui, entity player )
{
	// Blank tab names hide unoccupied slots while the neutral panel stays up.
	RuiSetBool( rui, "isMainWeaponSelected", false )
	RuiSetBool( rui, "noMainWeaponEquiped", true )
	RuiSetInt( rui, "weaponTabSelected", -1 )
	RuiSetString( rui, "weaponName", "" )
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
	bool isMobileSheila = weaponClass == ARENAS_MOBILE_HMG
	bool isSheila = isMobileSheila || weaponClass == Arenas_MOUNTED_TURRET_WEAPON_NAME
	int selectedTab = -1
	if ( isSheila || weapon == primary )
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
	RuiSetString( rui, "weaponNameTab0", Arenas_WeaponHudName( isSheila ? weapon : primary ) )
	RuiSetString( rui, "weaponNameTab1", Arenas_WeaponHudName( isSheila ? null : secondary ) )
	RuiSetFloat3( rui, "ammoColorTab0", Arenas_WeaponHudColor( isSheila ? weapon : primary ) )
	RuiSetFloat3( rui, "ammoColorTab1", Arenas_WeaponHudColor( isSheila ? null : secondary ) )
	RuiSetFloat3( rui, "ammoColor", ammoColor )
	RuiSetBool( rui, "sightDisabled", ArenasAkimbo_IsWeapon( weapon ) && weapon.GetScriptInt0() == 0 )
	RuiSetBool( rui, "ammoPoolVisible", weapon.GetWeaponSettingBool( eWeaponVar.uses_ammo_pool ) )
	RuiSetBool( rui, "isWeaponAmped", weapon.GetWeaponSettingBool( eWeaponVar.is_burn_mod ) )

	// The S25 panel also displays CAR's alternate pool and a paired magazine.
	// All ammo counts use the same per-frame writer, so switching back from a
	// special weapon cannot retain an entity tracker for the previous gun.
	RuiSetFloat( rui, "lowAmmoFrac", weapon.GetWeaponSettingFloat( eWeaponVar.low_ammo_fraction ) )
	RuiTrackFloat( rui, "lifetimeShots", weapon, RUI_TRACK_WEAPON_LIFETIME_SHOTS )
	RuiTrackFloat( rui, "ammoRegenRate", weapon, RUI_TRACK_WEAPON_AMMO_REGEN_RATE )
	RuiTrackFloat( rui, "bleedoutEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )
	RuiTrackFloat( rui, "reviveEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "reviveEndTime" ) )
	asset hudIcon = isSheila ? $"rui/arenas/weapon_icons/weapon_rampart_turret" : ArenasAkimbo_GetHudIcon( weapon )
	RuiSetImage( rui, "hudIcon", hudIcon )

	LootData data = SURVIVAL_GetLootDataFromWeapon( weapon )
	int weaponTier = isSheila ? eLootTier.EPIC : data.tier
	RuiSetInt( rui, "weaponTier", weaponTier )
	bool locked = ArenasAkimbo_IsWeapon( weapon )
		|| (SURVIVAL_Loot_IsRefValid( data.ref ) && SURVIVAL_Weapon_IsAttachmentLocked( data.ref ))
	vector rarityColor = SrgbToLinear( <0.3,0.3,0.3> )
	if ( weaponTier > 0 && (locked || weaponTier > 1) )
		rarityColor = SrgbToLinear( GetKeyColor( COLORID_FRAME_LOOT_TIER0 + minint( weaponTier, 5 ) ) / 255.0 )
	RuiSetFloat3( rui, "rarityColor", rarityColor )
	RuiSetFloat3( rui, "borderDefaultColor", rarityColor )
	RuiSetFloat3( rui, "ammoGlowColor", locked || isSheila ? rarityColor : ammoColor )
	RuiSetInt( rui, "attachmentLockPips", locked && weaponTier < 5 ? weaponTier : 0 )
	asset ammoIcon = data.fakeAmmoIcon
	if ( isSheila )
		ammoIcon = $"rui/hud/gametype_icons/survival/sur_ammo_rampart_hmg"
	else if ( ArenasCar_IsWeapon( weapon ) )
		ammoIcon = SURVIVAL_Loot_GetLootDataByRef( ArenasCar_GetActiveAmmoRef( weapon ) ).hudIcon
	else if ( data.tier != eLootTier.HEIRLOOM && SURVIVAL_Loot_IsRefValid( data.ammoType ) )
		ammoIcon = SURVIVAL_Loot_GetLootDataByRef( data.ammoType ).hudIcon
	if ( ammoIcon == $"" )
		ammoIcon = $"rui/hud/gametype_icons/survival/sur_ammo_unique"
	RuiSetImage( rui, "ammoIcon", ammoIcon )
	bool isCar = ArenasCar_IsWeapon( weapon )
	RuiSetBool( rui, "hasAltAmmo", isCar )
	RuiSetInt( rui, "altMaxAmmo", 0 )
	RuiSetImage( rui, "altAmmoIcon", isCar ? (ArenasCar_GetAlternateAmmoRef( weapon ) == "bullet"
		? $"rui/arenas/car_ui/secondary_light_ammo"
		: $"rui/arenas/car_ui/secondary_heavy_ammo") : $"" )
	RuiSetFloat3( rui, "altAmmoColor", isCar ? SrgbToLinear( ammoColors[ArenasCar_GetAlternateAmmoRef( weapon )] ) : <0,0,0> )

	array<string> allowedPoints = Arenas_GetWeaponAttachmentPoints( data.ref, weapon.GetMods() )
	array<string> points = ["barrel", "grip", "mag", "sight", "hopup", "hopupMulti_a", "hopupMulti_b"]
	array<string> slots = ["barrel", "grip", "mag", "sight", "hopup", "hopupMultiA", "hopupMultiB"]
	for ( int i = 0; i < points.len(); ++i )
	{
		string point = points[i]
		string slot = slots[i]
		bool allowed = allowedPoints.contains( point ) || (point == "sight" && ArenasAkimbo_IsWeapon( weapon ))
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
	int clip = maxint( 0, weapon.GetWeaponPrimaryClipCount() )
	int capacity = maxint( clip, weapon.GetWeaponPrimaryClipCountMax() )
	if ( ArenasAkimbo_IsWeapon( weapon ) )
	{
		int pairClip = ArenasAkimbo_GetHudClip( weapon )
		int pairCapacity = ArenasAkimbo_GetHudCapacity( weapon )
		if ( pairClip >= 0 && pairCapacity >= pairClip )
		{
			clip = pairClip
			capacity = pairCapacity
		}
	}
	RuiSetFloat( rui, "maxMagAmmo", float( capacity ) )
	RuiSetFloat( rui, "clipAmmoFrac", capacity > 0 ? min( 1.0, (float( clip ) + 0.001) / float( capacity ) ) : 0.0 )
	string weaponClass = weapon.GetWeaponClassName()
	bool isSheila = weaponClass == ARENAS_MOBILE_HMG || weaponClass == Arenas_MOUNTED_TURRET_WEAPON_NAME
	// Infinity is a gameplay property, never a guessed large reserve count.
	bool infinite = GetCurrentPlaylistVarBool( "survival_infinite_ammo", false )
		|| weapon.GetWeaponSettingBool( eWeaponVar.ammo_no_remove_from_stockpile )
	int reserve = weapon.GetWeaponSettingBool( eWeaponVar.uses_ammo_pool )
		? player.AmmoPool_GetCount( weapon.GetWeaponAmmoPoolType() )
		: weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
	RuiSetFloat( rui, "maxAmmo", isSheila ? 0.0 : (infinite ? -1.0 : float( maxint( 0, reserve ) )) )
	RuiSetFloat( rui, "remainingAmmoFrac", 1.0 )
	if ( ArenasCar_IsWeapon( weapon ) )
	{
		int alternatePool = eAmmoPoolType[ArenasCar_GetAlternateAmmoRef( weapon )]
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
	bool isCar = ArenasCar_IsWeapon( weapon )
	if ( isCar )
	{
		string activeRef = ArenasCar_GetActiveAmmoRef( weapon )
		// Keep both native ammo modes visible even when one pool is empty.
		// The server remains responsible for rejecting an empty finite swap.
		modes = 2
		selected = activeRef == "bullet" ? 1 : 0
		mode0Color = SrgbToLinear( ammoColors["highcal"] )
		mode1Color = SrgbToLinear( ammoColors["bullet"] )
		name = "#FIRE_MODE_AUTO"
		icon = $"rui/hud/weapon_toggle/automatic_fire"
	}
	else if ( ArenasAkimbo_IsWeapon( weapon ) && Arenas_AkimboNativeModeAvailable() )
	{
		bool single = weapon.GetScriptInt0() == 1
		modes = 2
		selected = single ? 1 : 0
		name = single ? "#FIRE_MODE_SINGLE" : "#FIRE_MODE_AUTO"
		icon = single ? $"rui/hud/weapon_toggle/single_shot" : $"rui/hud/weapon_toggle/automatic_fire"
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
		if ( weapon.HasMod( "hopup_energy_choke" ) )
		{
			modes = 2
			selected = weapon.HasMod( "choke" ) ? 0 : 1
			name = weapon.HasMod( "choke" ) ? "#ENERGY_CHOKE_ENABLED" : "#ENERGY_CHOKE_DISABLED"
			icon = weapon.HasMod( "choke" ) ? $"rui/hud/weapon_toggle/choke_enabled" : $"rui/hud/weapon_toggle/choke_disabled"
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
	if ( weaponClass == Arenas_MOUNTED_TURRET_WEAPON_NAME )
		weaponClass = ARENAS_MOBILE_HMG
	return GetWeaponInfoFileKeyField_GlobalString( weaponClass, "shortprintname" )
}

vector function Arenas_WeaponHudColor( entity weapon )
{
	if ( !IsValid( weapon ) )
		return <0,0,0>
	string weaponClass = weapon.GetWeaponClassName()
	if ( weaponClass == ARENAS_MOBILE_HMG || weaponClass == Arenas_MOUNTED_TURRET_WEAPON_NAME )
		return SrgbToLinear( GetKeyColor( COLORID_FRAME_LOOT_TIER0 + eLootTier.EPIC ) / 255.0 )
	if ( ArenasCar_IsWeapon( weapon ) )
		return SrgbToLinear( ammoColors[ArenasCar_GetActiveAmmoRef( weapon )] )
	LootData data = SURVIVAL_GetLootDataFromWeapon( weapon )
	// S9 care-package weapons use their red special-ammo presentation even
	// when no normal ammo ref exists. Keep gold rarity separate from ammo.
	if ( data.tier == eLootTier.HEIRLOOM )
		return SrgbToLinear( <216,0,73> / 255.0 )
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
