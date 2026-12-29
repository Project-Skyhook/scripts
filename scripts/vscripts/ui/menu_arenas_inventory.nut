global function ArenasInventory_Init
#if DEVELOPER
global function ArenasInventory_Debug
#endif

struct ArenasInventoryAttachmentState
{
	var control
	bool wasEnabled
	bool wasLocked
}

struct
{
	bool callbacksRegistered = false
	array<var> controls
	array<var> attachmentControls
	array<ArenasInventoryAttachmentState> attachmentStates
} file

void function ArenasInventory_Init()
{
	if ( file.callbacksRegistered )
		return

	file.callbacksRegistered = true
	AddUICallback_OnLevelInit( ArenasInventory_Apply )
	AddUICallback_LevelShutdown( ArenasInventory_Restore )
	AddUICallback_UIShutdown( ArenasInventory_OnUIShutdown )
	var panel = GetPanel( "SurvivalQuickInventoryPanel" )
	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, ArenasInventory_OnPanelShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, ArenasInventory_OnPanelHide )
	AddMenuThinkFunc( GetParentMenu( panel ), ArenasInventory_UpdateAttachmentLocks )

	// uiscript_reset can recreate the UI VM within an already connected match.
	ArenasInventory_Apply()
}

void function ArenasInventory_Apply()
{
	if ( !IsFullyConnected() || !IsArenaMode() || IsLobby() || !GetCurrentPlaylistVarBool( "arenas_inventory_menu", false )
		|| SURVIVAL_IsAnInventoryMenuOpened() || file.controls.len() != 0 )
		return

	var inventory = GetPanel( "SurvivalQuickInventoryPanel" )
	var main = Hud_GetChild( inventory, "MainInventory" )
	var grid = Hud_GetChild( main, "BackpackGrid" )
	array<var> controls = GetElementsByClassname( GetParentMenu( inventory ), "DropSlot" )
	array<string> names = [
		"Helmet", "Armor", "IncapShield", "BackPack",
		"MainWeapon0", "MainWeapon1", "MainWeaponReskin0", "MainWeaponReskin1",
		"MainWeapon0_Barrel", "MainWeapon0_Mag", "MainWeapon0_Sight", "MainWeapon0_Grip", "MainWeapon0_Hopup",
		"MainWeapon1_Barrel", "MainWeapon1_Mag", "MainWeapon1_Sight", "MainWeapon1_Grip", "MainWeapon1_Hopup",
		"PlayerInfo", "TeammateInfo0", "TeammateInfo1", "PlayerUltimate"
	]
	foreach ( string name in names )
		controls.append( Hud_GetChild( main, name ) )
	foreach ( int slot in [0, 1] )
	{
		foreach ( string point in ["Barrel", "Mag", "Sight", "Grip", "Hopup"] )
			file.attachmentControls.append( Hud_GetChild( main, "MainWeapon" + slot + "_" + point ) )
	}

	for ( int row = 0; Hud_HasChild( grid, "GridButton" + row + "x0" ); row++ )
	{
		for ( int column = 0; Hud_HasChild( grid, "GridButton" + row + "x" + column ); column++ )
			controls.append( Hud_GetChild( grid, "GridButton" + row + "x" + column ) )
	}
	var tabs = Hud_GetChild( GetParentMenu( inventory ), "TabsCommon" )
	controls.append( Hud_GetChild( GetParentMenu( inventory ), "InventoryTabStrip" ) )
	for ( int tab = 0; Hud_HasChild( tabs, "Tab" + tab ); tab++ )
		controls.append( Hud_GetChild( tabs, "Tab" + tab ) )

	foreach ( var control in controls )
	{
		if ( !ArenasInventory_SetVariant( control ) )
		{
			ArenasInventory_Restore()
			#if DEVELOPER
				Warning( "Arenas could not apply inventory layout %s.", GetRuiLayoutBaseName( control ) )
			#endif
			return
		}
		file.controls.append( control )
	}
}

bool function ArenasInventory_SetVariant( var control )
{
	string layout = GetRuiLayoutBaseName( control )
	array<string> initialArgs
	switch ( layout )
	{
		case "tall_tabs_background":
		case "tab_button_tall":
			return true
		case "survival_inventory_grid_button_v2":
			initialArgs = ["isVisible", "isDisabled", "showBrackets", "pingCounter", "useCounter"]
			break
		case "survival_weapon_reskin_button":
		case "survival_equipment_button_v2":
		case "survival_equipment_button_wide":
			initialArgs = ["isVisible", "isDisabled", "showWhenEmpty"]
			break
		case "inventory_drop_slot":
			initialArgs = ["isVisible", "isDisabled", "isAlwaysVisible", "optionalText"]
			break
		case "inventory_player_info":
		case "unitframe_survival_inventory":
		case "inventory_ultimate_ability":
			initialArgs = ["isVisible"]
			break
		default:
			return false
	}

	bool installed = Hud_SetRuiVariant( control, "ui/" + layout, initialArgs )
	if ( installed && (layout == "inventory_player_info" || layout == "unitframe_survival_inventory") )
	{
		// defaults to an XP meter that the target's inventory writers do
		// not populate. Keep health, shields and native panel geometry only.
		var rui = Hud_GetRui( control )
		RuiSetBool( rui, "showProgressMeter", false )
		RuiSetBool( rui, "showProgressBar", false )
	}
	return installed
}

void function ArenasInventory_Restore()
{
	ArenasInventory_RestoreAttachmentLocks()
	file.attachmentControls.clear()
	foreach ( var control in file.controls )
	{
		if ( !Hud_ResetRuiVariant( control ) )
		{
			#if DEVELOPER
				Warning( "Arenas inventory could not restore a stock control." )
			#endif
		}
	}
	file.controls.clear()
}

void function ArenasInventory_UpdateAttachmentLocks( var panel )
{
	bool locked = IsFullyConnected() && IsArenaMode() && !IsLobby()
		&& file.controls.len() != 0
		&& !GetCurrentPlaylistVarBool( "survival_equip_attachment", true )
		&& !GetCurrentPlaylistVarBool( "survival_unequip_attachment", true )
		&& !GetCurrentPlaylistVarBool( "survival_transfer_attachment", true )
		&& Hud_IsVisible( GetPanel( "SurvivalQuickInventoryPanel" ) )
	if ( !locked )
	{
		ArenasInventory_RestoreAttachmentLocks()
		return
	}

	if ( file.attachmentStates.len() == 0 )
	{
		foreach ( var control in file.attachmentControls )
		{
			ArenasInventoryAttachmentState state
			state.control = control
			state.wasEnabled = Hud_IsEnabled( control )
			state.wasLocked = Hud_IsLocked( control )
			file.attachmentStates.append( state )
		}
	}

	// Stock equipment updates enable supported cells on each refresh. Seal the
	// actual controls after those writers, so neither mouse drag nor controller
	// activation offers a move that the Arenas server is required to reject.
	foreach ( var control in file.attachmentControls )
	{
		Hud_SetLocked( control, true )
		Hud_SetEnabled( control, false )
		// Keep the attachment icon visible without a lock badge. VGUI still
		// rejects interaction through the control's actual locked/disabled state.
		var rui = Hud_GetRui( control )
		RuiSetBool( rui, "isLocked", false )
		RuiSetBool( rui, "isDisabled", false )
	}
}

void function ArenasInventory_RestoreAttachmentLocks()
{
	foreach ( ArenasInventoryAttachmentState state in file.attachmentStates )
	{
		Hud_SetLocked( state.control, state.wasLocked )
		RuiSetBool( Hud_GetRui( state.control ), "isLocked", state.wasLocked )
		Hud_SetEnabled( state.control, state.wasEnabled )
		RuiSetBool( Hud_GetRui( state.control ), "isDisabled", !state.wasEnabled )
	}
	file.attachmentStates.clear()
}

void function ArenasInventory_OnPanelShow( var panel )
{
	// A UI VM reset clears the stock menu's cached capacity. The normal
	// inventory open path has a local player, unlike early level signon.
	if ( file.controls.len() != 0 && IsValid( GetUIPlayer() ) && SurvivalInventoryMenu_GetInventoryLimitMax() == 0 )
		RunClientScript( "Arenas_RefreshInventory" )
	ArenasInventory_UpdateAttachmentLocks( panel )
}

void function ArenasInventory_OnPanelHide( var panel )
{
	ArenasInventory_RestoreAttachmentLocks()
}

void function ArenasInventory_OnUIShutdown()
{
	// UI reset destroys the native menu tree before this callback. Its RUI
	// destructors release both variants; the old script controls are now stale.
	// LevelShutdown restores the stock descriptors when the UI itself survives.
	file.controls.clear()
	file.attachmentControls.clear()
	file.attachmentStates.clear()
}

#if DEVELOPER
void function ArenasInventory_Debug()
{
	printt( "ARENAS_INVENTORY_CONTROLS", file.controls.len(), "enabled", GetCurrentPlaylistVarBool( "arenas_inventory_menu", false ) )
	table<string, int> layouts
	foreach ( var control in file.controls )
	{
		string name = GetRuiLayoutBaseName( control )
		if ( !(name in layouts) )
			layouts[name] <- 0
		++layouts[name]
	}
	foreach ( string name, int count in layouts )
		printt( "ARENAS_INVENTORY_LAYOUT", name, count )
}
#endif
