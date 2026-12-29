global function InitDEVWeaponModPicker
global function DEV_Arenas_OpenWeaponModDialog
global function DEV_Arenas_SetPreferredOptic

const string DEV_SELECT_OPTIC_ACTION = "__select_optic__"
const string DEV_WEAPON_STRUCTURED_MARKER = "__devpreset__"
const string DEV_WEAPON_ARG_DEFAULT = "__default__"
const string DEV_WEAPON_OPTIC_KEEP = "__keep__"
const string DEV_WEAPON_OPTIC_NONE = "__none__"

const array<string> DEV_ARENA_WEAPON_MODS = [
	"",
	"whiteset",
	"blueset",
	"purpleset",
	"gold"
]

const array<string> DEV_ARENA_WEAPON_MOD_LABELS = [
	"Default",
	"Level 1 (Common)",
	"Level 2 (Rare)",
	"Level 3 (Epic)",
	"Legendary"
]

// The mounted S9 Arena card RUI uses a locked-set palette index one above
// this target's eLootTier values. Zero remains the un-tiered default card.
const array<int> DEV_ARENA_WEAPON_MOD_TIERS = [ 0, 2, 3, 4, 5 ]

const array<string> DEV_P2011_MODS = [
	"",
	"pas_fast_reload",
	"extended_ammo",
	"silencer",
	"slammer",
	"match_trigger",
	"pas_run_and_gun"
]

const array<string> DEV_P2011_MOD_LABELS = [
	"Default",
	"Fast Reload",
	"Extended Ammo",
	"Silencer",
	"Slammer",
	"Match Trigger",
	"Run and Gun"
]

const array<int> DEV_P2011_MOD_TIERS = [ 0, 0, 0, 0, 0, 0, 0 ]
const int DEV_MAX_WEAPON_MOD_BUTTONS = 8
const int DEV_WEAPON_MODS_PER_ROW = 5
const int DEV_WEAPON_MOD_ROW_HEIGHT = 168

struct
{
	var menu
	array<var> buttons
	string weaponClass = ""
	string weaponName = ""
	asset weaponIcon = $""
	int storeItemIndex = -1
	array<string> activeMods
	array<string> activeLabels
	array<int> activeTiers
	table<string, string> preferredOptics
} file

void function InitDEVWeaponModPicker( var menu )
{
	file.menu = menu

	SetDialog( menu, true )
	SetClearBlur( menu, false )

	Hud_AddEventHandler( Hud_GetChild( menu, "DarkenBackground" ), UIE_CLICK, OnCancel )

	for ( int i = 0; i < DEV_MAX_WEAPON_MOD_BUTTONS; ++i )
		file.buttons.append( Hud_GetChild( menu, "ModButton" + i ) )
	foreach ( button in file.buttons )
		AddButtonEventHandler( button, UIE_CLICK, OnModSelected )

	AddMenuFooterOption( menu, LEFT, BUTTON_A, true, "#A_BUTTON_SELECT" )
	AddMenuFooterOption( menu, LEFT, BUTTON_B, true, "#B_BUTTON_CLOSE", "#CLOSE" )
}

void function DEV_Arenas_OpenWeaponModDialog( int storeItemIndex, string weaponClass, string weaponName, asset weaponIcon, bool hasOptics )
{
	ArenasUI_EnsureMenusInitialized()

	file.storeItemIndex = storeItemIndex
	file.weaponClass = weaponClass
	file.weaponName = weaponName
	file.weaponIcon = weaponIcon

	if ( weaponClass == "mp_weapon_p2011" )
	{
		file.activeMods = clone DEV_P2011_MODS
		file.activeLabels = clone DEV_P2011_MOD_LABELS
		file.activeTiers = clone DEV_P2011_MOD_TIERS
		Hud_SetText( Hud_GetChild( file.menu, "Title" ), "SELECT P2011 MOD" )
	}
	else
	{
		file.activeMods = clone DEV_ARENA_WEAPON_MODS
		file.activeLabels = clone DEV_ARENA_WEAPON_MOD_LABELS
		file.activeTiers = clone DEV_ARENA_WEAPON_MOD_TIERS
		Hud_SetText( Hud_GetChild( file.menu, "Title" ), "SELECT WEAPON MOD" )
	}

	if ( hasOptics )
	{
		file.activeMods.append( DEV_SELECT_OPTIC_ACTION )
		file.activeLabels.append( "Select Optic" )
		file.activeTiers.append( 0 )
	}

	// The stock five-preset picker is one row, while custom weapons such as
	// the P2011 can add more choices. Grow the dark Arena frame by exactly one
	// card row for every populated row after the first, then restore its base
	// height when a five-card weapon is opened next.
	var dialogFrame = Hud_GetChild( file.menu, "DialogFrame" )
	int activeRowCount = (file.activeMods.len() + DEV_WEAPON_MODS_PER_ROW - 1) / DEV_WEAPON_MODS_PER_ROW
	int extraRowCount = activeRowCount > 1 ? activeRowCount - 1 : 0
	Hud_SetHeight( dialogFrame, Hud_GetBaseHeight( dialogFrame ) + (extraRowCount * DEV_WEAPON_MOD_ROW_HEIGHT) )

	Hud_SetText( Hud_GetChild( file.menu, "WeaponName" ), weaponName )

	for ( int i = 0; i < file.buttons.len(); ++i )
	{
		var button = file.buttons[i]
		var rui = Hud_GetRui( button )

		Hud_SetVisible( button, i < file.activeMods.len() )
		Hud_SetLocked( button, false )
		Hud_SetSelected( button, false )

		if ( i >= file.activeMods.len() )
			continue

		bool isOpticAction = file.activeMods[i] == DEV_SELECT_OPTIC_ACTION
		RuiSetString( rui, "weaponName", file.activeLabels[i] )
		// The stock weapon-card graph stretches its large image region wide.
		// Keep a weapon-shaped image here and show the chosen optic in the
		// correctly proportioned attachment slot on each preset card.
		RuiSetImage( rui, "iconImage", weaponIcon )
		RuiSetImage( rui, "ammoTypeImage", $"" )
		RuiSetInt( rui, "lootTier", file.activeTiers[i] )
		RuiSetInt( rui, "cost", -1 )
		RuiSetInt( rui, "sellPrice", -1 )
		RuiSetBool( rui, "hasPreReq", true )
		RuiSetBool( rui, "canAfford", true )
		RuiSetBool( rui, "wasOwned", false )
		// The stock graph draws an out-of-bounds UPGRADE strip whenever this is
		// true.  These are equip choices, so keep the tier color but suppress it.
		RuiSetBool( rui, "isLockedSet", false )
		RuiSetBool( rui, "isPlayerLoadoutButton", false )
		RuiSetBool( rui, "barrelAllowed", false )
		RuiSetBool( rui, "magAllowed", false )
		RuiSetBool( rui, "sightAllowed", false )
		RuiSetBool( rui, "gripAllowed", false )
		RuiSetBool( rui, "hopupAllowed", false )
		RuiSetBool( rui, "hopupMultiAAllowed", false )
		RuiSetBool( rui, "hopupMultiBAllowed", false )

		if ( !isOpticAction )
		{
			string preferredOpticArg = DEV_WEAPON_OPTIC_KEEP
			if ( weaponClass in file.preferredOptics )
				preferredOpticArg = file.preferredOptics[weaponClass] == "" ? DEV_WEAPON_OPTIC_NONE : file.preferredOptics[weaponClass]
			RunClientScript( "UICallback_DEV_Arenas_BindWeaponModButton", button, weaponClass, file.activeMods[i], preferredOpticArg )
		}
	}

	AdvanceMenu( file.menu )
	if ( file.buttons.len() > 0 )
		Hud_SetFocused( file.buttons[0] )

	EmitUISound( "ui_arenas_ingame_inventory_Optic_Selection_Open" )
}

void function OnModSelected( var button )
{
	if ( GetActiveMenu() != file.menu || file.weaponClass == "" )
		return

	int index = file.buttons.find( button )
	if ( index < 0 || index >= file.activeMods.len() )
		return

	if ( file.activeMods[index] == DEV_SELECT_OPTIC_ACTION )
	{
		RunClientScript( "UICallback_DEV_Arenas_OpenOpticSelector", file.storeItemIndex )
		return
	}

	string presetArg = file.activeMods[index] == "" ? DEV_WEAPON_ARG_DEFAULT : file.activeMods[index]
	string opticArg = DEV_WEAPON_OPTIC_KEEP
	if ( file.weaponClass in file.preferredOptics )
		opticArg = file.preferredOptics[file.weaponClass] == "" ? DEV_WEAPON_OPTIC_NONE : file.preferredOptics[file.weaponClass]

	string command = "DEV_Arenas_GiveWeapon " + file.weaponClass + " " + DEV_WEAPON_STRUCTURED_MARKER + " " + presetArg + " " + opticArg

	ClientCommand( command )
	EmitUISound( "ui_arenas_ingame_inventory_purchase" )
	UICodeCallback_NavigateBack()
}

void function DEV_Arenas_SetPreferredOptic( string weaponClass, string opticRef )
{
	file.preferredOptics[weaponClass] <- opticRef

	if ( weaponClass != file.weaponClass )
		return

	string preferredOpticArg = opticRef == "" ? DEV_WEAPON_OPTIC_NONE : opticRef
	for ( int i = 0; i < file.activeMods.len() && i < file.buttons.len(); ++i )
	{
		if ( file.activeMods[i] == DEV_SELECT_OPTIC_ACTION )
			continue

		RunClientScript( "UICallback_DEV_Arenas_BindWeaponModButton", file.buttons[i], weaponClass, file.activeMods[i], preferredOpticArg )
	}
}

void function OnCancel( var _ )
{
	UICodeCallback_NavigateBack()
}
