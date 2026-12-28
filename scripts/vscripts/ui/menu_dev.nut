untyped

global function InitDevMenu
#if DEVELOPER
global function DEV_InitLoadoutDevSubMenu
global function SetupDevCommand // for dev
global function SetupDevFunc // for dev
global function SetupDevMenu
global function RepeatLastDevCommand
global function UpdatePrecachedSPWeapons
global function ServerCallback_OpenDevMenu
global function RunCodeDevCommandByAlias
global function DEV_ExecBoundDevMenuCommand
global function DEV_InitCodeDevMenu
#endif

global function AddLevelDevCommand

const string DEV_MENU_NAME = "[LEVEL]"
const int DEV_VISIBLE_ROWS = 20
const int DEV_WHEEL_STEP   = 4

const int DEV_TAB_QUICK   = 0
const int DEV_TAB_WEAPONS = 1
const int DEV_TAB_LOOT    = 2
const int DEV_TAB_LEGEND  = 3
const int DEV_TAB_WORLD   = 4

struct DevSectionDef
{
	string                  title
	string                  headerTitle
	void functionref()      func
	void functionref( var ) funcWithParm
	var                     parm
	bool                    isAsync = false
	string                  emptyHint = "No commands available in this section."
}

struct DevMenuPage
{
	string                  title = ""
	void functionref()      devMenuFunc
	void functionref( var ) devMenuFuncWithOpParm
	var                     devMenuOpParm
}

struct DevCommand
{
	string                  label
	string                  command
	var                     opParm
	void functionref( var ) func
	bool                    isAMenuCommand = false
	string                  tag = ""
	string                  desc = ""
	bool                    isToggle = false
	string                  toggleKey = ""
	string                  commandOn = ""
	string                  commandOff = ""
	string                  convarName = ""
	bool                    toggleDefault = false
}

struct
{
	var menu
	var header
	var frameRui
	var searchEntry
	var btnClearSearch
	var btnBack
	var btnPrevPage
	var btnNextPage
	var btnKeepOpen
	var btnCloseDev

	array<var> tabButtons
	array<var> sectionButtons
	array<var> buttons

	int activeTab = DEV_TAB_QUICK
	int activeSectionIdx = 0
	array<DevSectionDef> activeSections
	int scrollOffset = 0
	string searchFilter = ""

	// Stay open by default so clicking commands & flipping toggles never kicks you out!
	bool keepMenuOpen = true
	bool menuIsOpen = false
	bool buildingPage = false
	bool buildingGlobalPool = false
	string globalPoolTag = ""

	table<string, bool> toggleStates

	array<DevMenuPage> pageHistory = []
	DevMenuPage &      currentPage
	array<DevCommand>  devCommands
	array<DevCommand>  filteredCommands
	array<DevCommand>  globalSearchPool

	bool               precachedWeapons = false

	DevCommand& focusedCmd
	bool        focusedCmdIsAssigned = false

	DevCommand boundCmd
	bool       boundCmdIsAssigned = false

	var footerHelpTxtLabel

	bool                      initializingCodeDevMenu = false
	string                    codeDevMenuPrefix = DEV_MENU_NAME + "/"
	table<string, DevCommand> codeDevMenuCommands

	array<DevCommand> levelSpecificCommands = []
} file

function Dummy_Untyped( param )
{
}

void function InitDevMenu( var newMenuArg )
{
	#if DEVELOPER
		var menu = GetMenu( "DevMenu" )
		file.menu = menu

		AddMenuEventHandler( menu, eUIEvent.MENU_OPEN, OnOpenDevMenu )
		AddMenuEventHandler( menu, eUIEvent.MENU_CLOSE, OnCloseDevMenu )

		file.header         = Hud_GetChild( menu, "MenuTitle" )
		file.frameRui       = Hud_GetRui( Hud_GetChild( menu, "DevMenuFrame" ) )
		file.searchEntry    = Hud_GetChild( menu, "DevSearchEntry" )
		file.btnClearSearch = Hud_GetChild( menu, "BtnClearSearch" )
		file.btnBack        = Hud_GetChild( menu, "BtnDevBack" )
		file.btnPrevPage    = Hud_GetChild( menu, "BtnDevPrevPage" )
		file.btnNextPage    = Hud_GetChild( menu, "BtnDevNextPage" )
		file.btnKeepOpen    = Hud_GetChild( menu, "BtnKeepOpen" )
		file.btnCloseDev    = Hud_GetChild( menu, "BtnCloseDev" )

		// Top uniform Apex category tabs
		file.tabButtons = GetElementsByClassname( menu, "DevTabClass" )
		foreach ( tabBtn in file.tabButtons )
		{
			Hud_AddEventHandler( tabBtn, UIE_CLICK, OnDevTab_Click )
			Hud_AddEventHandler( tabBtn, UIE_GET_FOCUS, OnUtilBtn_GetFocus )
			Hud_AddEventHandler( tabBtn, UIE_LOSE_FOCUS, OnUtilBtn_LoseFocus )
		}

		// Sub-section pills
		file.sectionButtons = GetElementsByClassname( menu, "DevSectionClass" )
		foreach ( secBtn in file.sectionButtons )
		{
			Hud_AddEventHandler( secBtn, UIE_CLICK, OnDevSection_Click )
			Hud_AddEventHandler( secBtn, UIE_GET_FOCUS, OnSectionBtn_GetFocus )
			Hud_AddEventHandler( secBtn, UIE_LOSE_FOCUS, OnSectionBtn_LoseFocus )
		}

		// Live Global Search
		AddButtonEventHandler( file.searchEntry, UIE_CHANGE, OnDevSearch_Changed )

		// Navigation & utility buttons (no Repeat Last clutter!)
		array<var> utilBtns = [ file.btnClearSearch, file.btnBack, file.btnPrevPage, file.btnNextPage, file.btnKeepOpen, file.btnCloseDev ]
		Hud_AddEventHandler( file.btnClearSearch, UIE_CLICK, OnDevClearSearch_Click )
		Hud_AddEventHandler( file.btnBack, UIE_CLICK, OnDevBackBtn_Click )
		Hud_AddEventHandler( file.btnPrevPage, UIE_CLICK, OnDevPrevPage_Click )
		Hud_AddEventHandler( file.btnNextPage, UIE_CLICK, OnDevNextPage_Click )
		Hud_AddEventHandler( file.btnKeepOpen, UIE_CLICK, OnDevKeepOpen_Toggle )
		Hud_AddEventHandler( file.btnCloseDev, UIE_CLICK, OnDevCloseBtn_Click )
		foreach ( uBtn in utilBtns )
		{
			Hud_AddEventHandler( uBtn, UIE_GET_FOCUS, OnUtilBtn_GetFocus )
			Hud_AddEventHandler( uBtn, UIE_LOSE_FOCUS, OnUtilBtn_LoseFocus )
		}

		// 20 scrollable command & toggle rows
		file.buttons = GetElementsByClassname( menu, "DevButtonClass" )
		foreach ( button in file.buttons )
		{
			Hud_AddEventHandler( button, UIE_CLICK, OnDevButton_Activate )
			Hud_AddEventHandler( button, UIE_GET_FOCUS, OnDevButton_GetFocus )
			Hud_AddEventHandler( button, UIE_LOSE_FOCUS, OnDevButton_LoseFocus )

			var rui = Hud_GetRui( button )
			RuiSetString( rui, "buttonText", "" )
			RuiSetBool( rui, "isToggle", false )
			RuiSetBool( rui, "toggleOn", false )
			RuiSetBool( rui, "isSubmenu", false )
			RuiSetBool( rui, "isVisible", false )
			RuiSetBool( rui, "isFocused", false )
			Hud_SetEnabled( button, false )
		}

		AddMenuEventHandler( menu, eUIEvent.MENU_NAVIGATE_BACK, BackOnePage_Activate )
		file.footerHelpTxtLabel = GetElementsByClassname( menu, "FooterHelpTxt" )[0]

		RegisterSignal( "DEV_InitCodeDevMenu" )
		RegisterSignal( "DevMenu_AsyncRefresh" )
		AddUICallback_LevelLoadingFinished( DEV_InitCodeDevMenu )
		AddUICallback_LevelShutdown( ClearCodeDevMenu )
	#endif
}

void function AddLevelDevCommand( string label, string command )
{
	#if DEVELOPER
		string codeDevMenuAlias = DEV_MENU_NAME + "/" + label
		DevMenu_Alias_DEV( codeDevMenuAlias, command )

		DevCommand cmd
		cmd.label = label
		cmd.command = command
		cmd.tag = "LEVEL"
		cmd.desc = "Level-specific developer command registered for this map."
		file.levelSpecificCommands.append( cmd )
	#endif
}

#if DEVELOPER

// =============================================================================
// FOCUS & UTILITY HANDLERS
// =============================================================================
void function OnUtilBtn_GetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}

void function OnUtilBtn_LoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

void function OnSectionBtn_GetFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", true )
}

void function OnSectionBtn_LoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

string function Dev_GetTabName( int tabIdx )
{
	switch ( tabIdx )
	{
		case DEV_TAB_QUICK:   return "QUICK"
		case DEV_TAB_WEAPONS: return "WEAPONS"
		case DEV_TAB_LOOT:    return "LOOT"
		case DEV_TAB_LEGEND:  return "LEGEND"
		case DEV_TAB_WORLD:   return "WORLD"
	}
	return "DEV"
}

// =============================================================================
// FLAT SECTION DEFINITIONS PER TAB (1 CLICK TO EVERYTHING!)
// =============================================================================
DevSectionDef function MakeSec( string title, string headerTitle, void functionref() fn, string emptyHint = "No commands available in this section." )
{
	DevSectionDef s
	s.title = title
	s.headerTitle = headerTitle
	s.func = fn
	s.isAsync = false
	s.emptyHint = emptyHint
	return s
}

DevSectionDef function MakeSecParm( string title, string headerTitle, void functionref( var ) fn, var parm, bool isAsync = false, string emptyHint = "Only available while loaded into a Survival match." )
{
	DevSectionDef s
	s.title = title
	s.headerTitle = headerTitle
	s.funcWithParm = fn
	s.parm = parm
	s.isAsync = isAsync
	s.emptyHint = emptyHint
	return s
}

array<DevSectionDef> function Dev_GetSectionsForTab( int tabIdx )
{
	array<DevSectionDef> secs = []

	switch ( tabIdx )
	{
		case DEV_TAB_QUICK:
			secs.append( MakeSec( "Cheats",    "CHEATS & TOGGLES", SetupSec_QuickCheats ) )
			secs.append( MakeSec( "Camera",    "CAMERA & MOVEMENT", SetupSec_QuickCamera ) )
			secs.append( MakeSec( "Actions",   "QUICK MATCH ACTIONS", SetupSec_QuickActions ) )
			break

		case DEV_TAB_WEAPONS:
			secs.append( MakeSec( "Kitted",    "KITTED LOADOUT WEAPONS", SetupTDMweapsons ) )
			secs.append( MakeSec( "Base",      "BASE WEAPONS & GRENADES", SetupWeapons ) )
			secs.append( MakeSecParm( "Ground", "SURVIVAL GROUND WEAPONS", SetupSurvivalLootSafe, "main_weapon", true ) )
			secs.append( MakeSecParm( "Optics", "SURVIVAL ATTACHMENTS & OPTICS", SetupSurvivalLootSafe, "attachment", true ) )
			secs.append( MakeSecParm( "Custom", "CUSTOM ATTACHMENTS", SetupSurvivalLootSafe, "attachment_custom", true ) )
			break

		case DEV_TAB_LOOT:
			secs.append( MakeSecParm( "Armor",   "BODY SHIELDS / ARMOR", SetupSurvivalLootSafe, "armor", true ) )
			secs.append( MakeSecParm( "Helmets", "HELMETS", SetupSurvivalLootSafe, "helmet", true ) )
			secs.append( MakeSecParm( "Bags",    "BACKPACKS", SetupSurvivalLootSafe, "backpack", true ) )
			secs.append( MakeSecParm( "Shields", "KNOCKDOWN SHIELDS", SetupSurvivalLootSafe, "incapshield", true ) )
			// dev.menu has five section buttons. Keep gadgets reachable with the other supplies.
			secs.append( MakeSecParm( "Supplies", "MEDS, AMMO, ORDNANCE, EVO & SURVIVAL ITEMS", SetupSurvivalLootSafe, "ordnance ammo health custom_pickup data_knife evo_pickup gadget", true ) )
			break

		case DEV_TAB_LEGEND:
			secs.append( MakeSec( "Legends",   "SWITCH ACTIVE LEGEND", SetupSec_LegendCharacters, "Legend switching is only available when Survival characters are loaded." ) )
			secs.append( MakeSec( "Abilities", "TACTICAL & ULTIMATE ABILITIES", SetupAbilities ) )
			secs.append( MakeSec( "Respawn",   "RESPAWN PLAYERS & OVERRIDES", SetupSec_RespawnAll ) )
			break

		case DEV_TAB_WORLD:
			secs.append( MakeSec( "Survival",  "SURVIVAL & RING CONTROLS", SetupSurvival ) )
			secs.append( MakeSec( "Crafting", "REPLICATORS & MATERIALS", SetupSec_Crafting, "Enable crafting in a Survival match to spawn replicators." ) )
			secs.append( MakeSec( "Bots",      "BOTS, MODELS & PROTOTYPES", SetupSec_WorldExtras ) )
			secs.append( MakeSec( "Level",     "MAP-SPECIFIC LEVEL COMMANDS", SetupSec_LevelCommands, "This map has not registered any custom level commands." ) )
			break
	}

	return secs
}

void function SetupSurvivalLootSafe( var categories )
{
	if ( !IsSurvivalMenuEnabled() )
		return
	SetupSurvivalLoot( categories )
}

void function SetupSec_QuickCheats()
{
	SetupDevToggle( "God Mode", "script EnableDemigod( gp()[0] )", "script DisableDemigod( gp()[0] )", "god_mode", "CHEAT", "Prevents your legend from taking lethal damage (Demigod mode)." )
	SetupDevToggle( "NoClip", "noclip", "noclip", "noclip", "CHEAT", "Fly freely through walls and geometry with collision disabled." )
	SetupDevToggle( "Infinite Ammo", "infinite_ammo", "infinite_ammo", "infinite_ammo", "CHEAT", "Unlimited reserve and magazine ammo for all weapons." )
	SetupDevCommandEx( "Give Current Ammo", "givecurrentammo", "CHEAT", "Adds one stack of reserve ammo for the active gun or refills its built-in stockpile. Requires sv_cheats 1." )
	SetupDevCommandEx( "Recharge Abilities", "recharge", "CHEAT", "Instantly recharges Tactical and Ultimate abilities to 100%." )
	if ( UpgradeCore_IsEnabled() )
	{
		SetupDevCommand( "Give 450 EVO", "script UpgradeCore_IncrementXP( gp()[0], 450, eUpgradeXPActions.DAMAGE )" )
		for ( int level = 0; level <= UPGRADE_CORE_TOTAL_LEVELS; level++ )
			SetupDevCommand( "Set EVO Level " + (level + 1), "script UpgradeCore_SetLevel( gp()[0], " + level + " )" )
		SetupDevCommand( "Spawn EVO Harvester", "script UpgradeCore_SpawnHarvester( gp()[0].GetOrigin() + gp()[0].GetForwardVector() * 96 )" )
	}
}

void function SetupSec_QuickCamera()
{
	SetupDevToggle( "Third Person Mode", "ToggleThirdPerson", "ToggleThirdPerson", "third_person", "CAMERA", "Switches camera view between First Person and Third Person." )
	SetupDevToggle( "Hide HUD", "ToggleHUD", "ToggleHUD", "hide_hud", "CAMERA", "Hides or restores all HUD elements for clean screenshots and cinematics." )
	SetupDevToggle( "Skybox View", "script thread ToggleSkyboxView()", "script thread ToggleSkyboxView()", "skybox_view", "CAMERA", "Moves the camera into the 3D skybox." )
	SetupDevToggle( "Show Position & Velocity", "cl_showpos 1", "cl_showpos 0", "cl_showpos", "DEBUG", "Displays live world coordinates, angles, and movement speed.", "cl_showpos", false )
	SetupDevCommandEx( "Low Gravity (300)", "sv_gravity 300", "WORLD", "Sets the April Fools end gravity and stops any active gravity ramp." )
	SetupDevCommandEx( "Default Gravity (750)", "sv_gravity 750", "WORLD", "Restores default gravity for the server." )
	SetupDevCommandEx( "Start Skydive", "script thread SkydiveTest()", "PLAYER", "Launches your legend immediately into skydive mode." )
}

void function SetupSec_QuickActions()
{
	SetupDevToggle( "Match Ending Enabled", "mp_enablematchending 1", "mp_enablematchending 0", "match_ending", "WORLD", "Controls whether the match automatically ends when 1 squad remains.", "mp_enablematchending", true )
	SetupDevCommandEx( "Spawn Deathbox", "script thread SURVIVAL_CreateDeathBox(gp()[0], false)", "SPAWN", "Spawns a survival deathbox directly at your position." )
	SetupDevCommandEx( "Summon Players to Player 0", "script summonplayers()", "PLAYER", "Teleports all connected players to player 0's location." )
	SetupDevCommandEx( "Respawn Me", "respawn", "PLAYER", "Immediately respawns your legend." )
	SetupDevCommandEx( "Respawn All Players", "respawn all", "PLAYER", "Respawns every player in the match." )
	SetupDevCommandEx( "Drop Care Package (R1)", "script thread AirdropForRound( gp()[0].GetOrigin(), gp()[0].GetAngles(), 0 )", "SPAWN", "Calls a Round 1 Care Package down at your position." )
	SetupDevCommandEx( "Force Ring Shrink", "script FlagWait( \"DeathCircleActive\" );script svGlobal.levelEnt.Signal( \"DeathField_ShrinkNow\" );script FlagClear( \"DeathFieldPaused\" )", "RING", "Immediately starts shrinking the next Survival ring." )
}

void function SetupSec_LegendCharacters()
{
	if ( IsSurvivalMenuEnabled() )
		SetupChangeSurvivalCharacterClass()
}

void function SetupSec_RespawnAll()
{
	SetupRespawnPlayersDevMenu()
	SetupRespawnOverrideDevMenu()
}

void function SetupSec_Crafting()
{
	if ( !GetCurrentPlaylistVarBool( "crafting_enabled", true ) )
		return

	if ( GetCurrentPlaylistVarBool( "skyhook_wildcard", false ) )
	{
		SetupDevCommandEx( "Spawn Wildcard Replicator", "dev_spawn_replicator 1", "CRAFT", "Places a Wildcard station on clear ground ahead. Requires sv_cheats 1." )
		SetupDevCommandEx( "Drop Wildcard Replicator", "dev_spawn_replicator 1 air", "CRAFT", "Calls in a Wildcard station from above. Requires sv_cheats 1." )
		return
	}

	string placement = "Face clear ground in Survival with sv_cheats 1. Spawning a station keeps the current playlist rules."
	SetupDevCommandEx( "Spawn New Replicator", "dev_spawn_replicator 1", "CRAFT", placement )
	SetupDevCommandEx( "Spawn Classic Replicator", "dev_spawn_replicator 2", "CRAFT", placement )
	SetupDevCommandEx( "Spawn Both Replicators", "dev_spawn_replicator 3", "CRAFT", placement )
	SetupDevCommandEx( "Drop New Replicator", "dev_spawn_replicator 1 air", "CRAFT", placement )
	SetupDevCommandEx( "Drop Classic Replicator", "dev_spawn_replicator 2 air", "CRAFT", placement )
	SetupDevCommandEx( "Drop Both Replicators", "dev_spawn_replicator 3 air", "CRAFT", placement )
	string materials = "Collect crafting materials in Survival with sv_replicator_style 2 or 3. Spawning requires sv_cheats 1."
	SetupDevCommandEx( "Spawn Material Harvester", "dev_spawn_harvester", "CRAFT", materials )
	SetupDevCommandEx( "Spawn Supply Bin", "dev_spawn_lootbin", "CRAFT", materials )
}

void function SetupSec_WorldExtras()
{
	SetupDevCommandEx( "Spawn 1 Bot", "bot_add 1", "BOTS", "Spawns 1 Skyhook AutoPlayer bot into the match." )
	SetupDevCommandEx( "Spawn 6 Bots", "bot_add 6", "BOTS", "Spawns 6 Skyhook AutoPlayer bots across teams." )
	SetupDevCommandEx( "Fill Lobby (12 Players)", "bot_fill 12", "BOTS", "Maintains 12 total players with bot autofill." )
	SetupDevCommandEx( "Fill Lobby (60 Players)", "bot_fill 60", "BOTS", "Maintains full 60-player BR lobby with bot autofill." )
	SetupDevCommandEx( "Kick All Bots", "bot_kick_all", "BOTS", "Disables autofill and kicks all AI bots." )
	SetupDevCommandEx( "Bot Debug: OFF (0)", "bot_debug 0", "DEBUG", "Turns off all 3D bot debug overlays." )
	SetupDevCommandEx( "Bot Debug: HUD + Paths (1)", "bot_debug 1", "DEBUG", "Shows overhead goal/task HUD, NavMesh corridors, and target LOS." )
	SetupDevCommandEx( "Bot Debug: Full AI (2)", "bot_debug 2", "DEBUG", "Shows 12-ray steering feelers, cover/peek boxes, aim lead/miss-arcs, and utility scores." )
	SetupDevCommandEx( "Bot Debug: Inspector + HUD (3)", "bot_debug 3", "DEBUG", "Full AI overlay + pinned top-left Brain Inspector HUD + console logs." )
	SetupDevCommandEx( "Focus Nearest Bot Inspector", "bot_debug_focus 0", "DEBUG", "Focuses the Level 3 Inspector HUD on the bot closest to you." )
	SetupDevCommandEx( "Show All Bots Overlay", "bot_debug_focus -1", "DEBUG", "Renders debug overlays for all active bots." )
	SetupDevCommandEx( "Bot Skill: Easy (0.25)", "bot_difficulty 0.25", "BOTS", "Sets global bot combat skill to Easy." )
	SetupDevCommandEx( "Bot Skill: Medium (0.55)", "bot_difficulty 0.55", "BOTS", "Sets global bot combat skill to Medium." )
	SetupDevCommandEx( "Bot Skill: Hard (0.80)", "bot_difficulty 0.80", "BOTS", "Sets global bot combat skill to Hard." )
	SetupDevCommandEx( "Bot Skill: Master (1.0)", "bot_difficulty 1.0", "BOTS", "Sets global bot combat skill to Master." )
	SetupDevToggle( "Bot Combat Enabled", "bot_allow_combat 1", "bot_allow_combat 0", "bot_allow_combat", "BOTS", "Allows bots to acquire targets and shoot." )
	SetupDevToggle( "Bot Cover & Peeking", "autoplayer_use_peeking_system 1", "autoplayer_use_peeking_system 0", "autoplayer_use_peeking_system", "BOTS", "Enables retail cover-seeking and peek-cycling combat." )
	SetupPrototypesDevMenu()
	SetupSurvivalIncapShieldBot()
	SetupModelSpawner()
}

void function SetupSec_LevelCommands()
{
	foreach ( DevCommand cmd in file.levelSpecificCommands )
		SetupDevCommandEx( cmd.label, cmd.command, "LEVEL", cmd.desc )
}

// =============================================================================
// GLOBAL SEARCH INDEX (SEARCH ACROSS EVERY TAB AT ONCE!)
// =============================================================================
void function Dev_RebuildGlobalSearchPool()
{
	file.globalSearchPool.clear()
	file.buildingGlobalPool = true
	file.buildingPage = true

	file.globalPoolTag = "QUICK"
	SetupSec_QuickCheats()
	SetupSec_QuickCamera()
	SetupSec_QuickActions()

	file.globalPoolTag = "KITTED"
	SetupTDMweapsons()

	file.globalPoolTag = "WEAPON"
	SetupWeapons()

	file.globalPoolTag = "LEGEND"
	if ( IsSurvivalMenuEnabled() )
		SetupChangeSurvivalCharacterClass()

	file.globalPoolTag = "ABILITY"
	SetupAbilities()

	file.globalPoolTag = "RESPAWN"
	SetupSec_RespawnAll()

	file.globalPoolTag = "SURVIVAL"
	SetupSurvival()
	SetupSec_Crafting()

	file.globalPoolTag = "WORLD"
	SetupSec_WorldExtras()

	file.globalPoolTag = "LEVEL"
	SetupSec_LevelCommands()

	file.globalPoolTag = ""
	file.buildingGlobalPool = false
	file.buildingPage = false
}

// =============================================================================
// TAB / SECTION / SEARCH / SCROLL HANDLERS
// =============================================================================
void function Dev_UpdateTabVisuals()
{
	foreach ( tabBtn in file.tabButtons )
	{
		int sid = int( Hud_GetScriptID( tabBtn ) )
		RuiSetBool( Hud_GetRui( tabBtn ), "isSelected", sid == file.activeTab )
	}
}

void function Dev_RenderSectionRail()
{
	bool hideForSub = (file.pageHistory.len() > 0 && strip( file.searchFilter ) == "")
	foreach ( secBtn in file.sectionButtons )
	{
		int sid = int( Hud_GetScriptID( secBtn ) )
		var rui = Hud_GetRui( secBtn )

		if ( !hideForSub && sid < file.activeSections.len() )
		{
			DevSectionDef s = file.activeSections[sid]
			RuiSetString( rui, "buttonText", s.title )
			RuiSetBool( rui, "isSelected", sid == file.activeSectionIdx && file.searchFilter == "" )
			RuiSetBool( rui, "isFocused", false )
			RuiSetBool( rui, "isVisible", true )
			Hud_SetEnabled( secBtn, true )
		}
		else
		{
			RuiSetString( rui, "buttonText", "" )
			RuiSetBool( rui, "isSelected", false )
			RuiSetBool( rui, "isFocused", false )
			RuiSetBool( rui, "isVisible", false )
			Hud_SetEnabled( secBtn, false )
		}
	}
}

void function OnDevTab_Click( var button )
{
	int newTab = int( Hud_GetScriptID( button ) )
	EmitUISound( "menu_accept" )
	Dev_SelectTab( newTab, 0 )
}

void function OnDevSection_Click( var button )
{
	int secIdx = int( Hud_GetScriptID( button ) )
	if ( secIdx < 0 || secIdx >= file.activeSections.len() )
		return
	EmitUISound( "menu_accept" )
	Dev_SelectSection( secIdx )
}

void function Dev_SelectTab( int tabIdx, int sectionIdx = 0 )
{
	file.activeTab = tabIdx
	file.activeSections = Dev_GetSectionsForTab( tabIdx )
	if ( sectionIdx < 0 || sectionIdx >= file.activeSections.len() )
		sectionIdx = 0

	Dev_UpdateTabVisuals()
	Dev_SelectSection( sectionIdx )
}

void function Dev_SelectSection( int secIdx )
{
	Signal( uiGlobal.signalDummy, "DevMenu_AsyncRefresh" )
	file.activeSectionIdx = secIdx
	file.pageHistory.clear()
	file.scrollOffset = 0

	if ( file.searchFilter != "" )
	{
		file.searchFilter = ""
		Hud_SetText( file.searchEntry, "" )
	}

	DevSectionDef sec = file.activeSections[secIdx]
	file.currentPage.title = sec.headerTitle
	file.currentPage.devMenuFunc = sec.func
	file.currentPage.devMenuFuncWithOpParm = sec.funcWithParm
	file.currentPage.devMenuOpParm = sec.parm

	Dev_RenderSectionRail()
	UpdateDevMenuButtons()
}

void function OnDevSearch_Changed( var button )
{
	file.searchFilter = Hud_GetUTF8Text( file.searchEntry )
	file.scrollOffset = 0
	Dev_RenderSectionRail()
	Dev_ApplyFilterAndRenderPage()
}

void function OnDevClearSearch_Click( var button )
{
	EmitUISound( "menu_back" )
	file.searchFilter = ""
	Hud_SetText( file.searchEntry, "" )
	file.scrollOffset = 0
	Dev_RenderSectionRail()
	Dev_ApplyFilterAndRenderPage()
}

void function OnDevBackBtn_Click( var button )
{
	EmitUISound( "menu_back" )
	BackOnePage_Activate()
}

void function OnDevCloseBtn_Click( var button )
{
	EmitUISound( "menu_back" )
	CloseActiveMenu( true )
}

void function Dev_ScrollBy( int delta )
{
	int total = file.filteredCommands.len()
	if ( total <= DEV_VISIBLE_ROWS )
		return

	int maxOff = total - DEV_VISIBLE_ROWS
	int newOff = file.scrollOffset + delta
	if ( newOff < 0 )
		newOff = 0
	if ( newOff > maxOff )
		newOff = maxOff

	if ( newOff != file.scrollOffset )
	{
		file.scrollOffset = newOff
		Dev_RenderVisibleRows()
	}
}

void function OnDevMouseWheelDown( var button )
{
	if ( !file.menuIsOpen )
		return
	Dev_ScrollBy( DEV_WHEEL_STEP )
}

void function OnDevMouseWheelUp( var button )
{
	if ( !file.menuIsOpen )
		return
	Dev_ScrollBy( -DEV_WHEEL_STEP )
}

void function OnDevPrevPage_Click( var button )
{
	EmitUISound( "menu_focus" )
	Dev_ScrollBy( -DEV_VISIBLE_ROWS )
}

void function OnDevNextPage_Click( var button )
{
	EmitUISound( "menu_focus" )
	Dev_ScrollBy( DEV_VISIBLE_ROWS )
}

void function OnDevKeepOpen_Toggle( var button )
{
	file.keepMenuOpen = !file.keepMenuOpen
	EmitUISound( "menu_accept" )
	Dev_UpdateKeepOpenButton()
}

void function Dev_UpdateKeepOpenButton()
{
	var rui = Hud_GetRui( file.btnKeepOpen )
	RuiSetBool( rui, "isOn", file.keepMenuOpen )
}

bool function Dev_GetToggleState( DevCommand cmd )
{
	if ( !cmd.isToggle )
		return false
	if ( cmd.toggleKey in file.toggleStates )
		return file.toggleStates[cmd.toggleKey]
	return cmd.toggleDefault
}

int function Dev_GetTagColorType( string tag )
{
	string t = tag.toupper()
	if ( t == "CHEAT" ) return 0
	if ( t == "WEAPON" || t == "KITTED" || t == "GIVE" ) return 1
	if ( t == "LOOT" || t == "SPAWN LOOT" ) return 2
	if ( t == "LEGEND" || t == "ABILITY" || t == "COSMETIC" ) return 3
	if ( t == "WORLD" || t == "CAMERA" || t == "RING" || t == "DEBUG" || t == "SURVIVAL" ) return 4
	return 5
}

// =============================================================================
// MENU OPEN / CLOSE LIFECYCLE
// =============================================================================
void function OnOpenDevMenu()
{
	file.menuIsOpen = true
	file.pageHistory.clear()
	file.scrollOffset = 0

	RegisterButtonPressedCallback( MOUSE_WHEEL_DOWN, OnDevMouseWheelDown )
	RegisterButtonPressedCallback( MOUSE_WHEEL_UP, OnDevMouseWheelUp )

	Dev_UpdateKeepOpenButton()

	if ( file.initializingCodeDevMenu )
	{
		SetupDefaultDevCommandsMP()
		return
	}

	Dev_RebuildGlobalSearchPool()
	Dev_SelectTab( file.activeTab, file.activeSectionIdx )
}

void function OnCloseDevMenu()
{
	file.menuIsOpen = false
	Signal( uiGlobal.signalDummy, "DevMenu_AsyncRefresh" )
	DeregisterButtonPressedCallback( MOUSE_WHEEL_DOWN, OnDevMouseWheelDown )
	DeregisterButtonPressedCallback( MOUSE_WHEEL_UP, OnDevMouseWheelUp )
}

void function ServerCallback_OpenDevMenu()
{
	AdvanceMenu( GetMenu( "DevMenu" ) )
}

void function DEV_InitCodeDevMenu()
{
	thread DEV_InitCodeDevMenu_Internal()
}

void function DEV_InitCodeDevMenu_Internal()
{
	Signal( uiGlobal.signalDummy, "DEV_InitCodeDevMenu" )
	EndSignal( uiGlobal.signalDummy, "DEV_InitCodeDevMenu" )

	while ( !IsFullyConnected() || !IsItemFlavorRegistrationFinished() )
	{
		WaitFrame()
	}

	file.initializingCodeDevMenu = true
	DevMenu_Alias_DEV( DEV_MENU_NAME, "" )
	DevMenu_Rm_DEV( DEV_MENU_NAME )
	SetupDefaultDevCommandsMP()
	file.initializingCodeDevMenu = false
}

void function ClearCodeDevMenu()
{
	file.toggleStates.clear()
	DevMenu_Alias_DEV( DEV_MENU_NAME, "" )
	DevMenu_Rm_DEV( DEV_MENU_NAME )
}

// Legacy code-dev-menu registration (preserves full alias compatibility for engine dev menu!)
void function SetupDefaultDevCommandsMP()
{
	SetupSec_QuickCheats()
	SetupSec_QuickCamera()
	SetupSec_QuickActions()
	SetupDevMenu( "TDM Loadout Weapons", SetDevMenu_TDMWeapons )
	SetupDevMenu( "Equip Weapon", SetDevMenu_Weapons )
	if ( IsSurvivalMenuEnabled() )
	{
		SetupDevMenu( "Change Character", SetDevMenu_SurvivalCharacter )
		SetupDevMenu( "Survival", SetDevMenu_Survival )
		SetupSec_Crafting()
		SetupDevMenu( "Survival Weapons", SetDevMenu_SurvivalLoot, "main_weapon" )
		SetupDevMenu( "Survival Attachments", SetDevMenu_SurvivalLoot, "attachment" )
		SetupDevMenu( "Survival Armor", SetDevMenu_SurvivalLoot, "armor" )
		SetupDevMenu( "Survival Helmets", SetDevMenu_SurvivalLoot, "helmet" )
		SetupDevMenu( "Survival Backpacks", SetDevMenu_SurvivalLoot, "backpack" )
		SetupDevMenu( "Survival Knockdown Shields", SetDevMenu_SurvivalLoot, "incapshield" )
		SetupDevMenu( "Survival Items", SetDevMenu_SurvivalLoot, "ordnance ammo health custom_pickup data_knife evo_pickup gadget" )
	}
	SetupDevMenu( "Abilities", SetDevMenu_Abilities )
	SetupDevMenu( "Respawn Player(s)", SetDevMenu_RespawnPlayers )
	SetupDevMenu( "Set Respawn Behaviour Override", SetDevMenu_RespawnOverride )
	SetupDevMenu( "Prototypes", SetDevMenu_Prototypes )
	SetupSec_LevelCommands()
}

// =============================================================================
// FORMATTING, FILTERING, ASYNC LOOT REFRESH & RENDERING
// =============================================================================
string function Dev_CleanLabel( string raw )
{
	return strip( StringReplace( raw, "  ->", "" ) )
}

string function Dev_CommandKey( DevCommand cmd )
{
	return Dev_CleanLabel( cmd.label ) + "|" + cmd.command
}

string function Dev_InferTag( DevCommand cmd )
{
	if ( cmd.tag != "" )
		return cmd.tag
	if ( cmd.isAMenuCommand )
		return "SUBMENU"

	string low = cmd.command.tolower()
	if ( low.find( "spawngenericloot" ) >= 0 || low.find( "spawnalloptics" ) >= 0 )
		return "SPAWN LOOT"
	if ( low.find( "tgive" ) >= 0 )
		return "KITTED"
	if ( low.find( "give" ) >= 0 )
		return "GIVE"
	if ( low.find( "noclip" ) >= 0 || low.find( "demigod" ) >= 0 || low.find( "infinite_ammo" ) >= 0 || low.find( "recharge" ) >= 0 )
		return "CHEAT"
	if ( low.find( "respawn" ) >= 0 || low.find( "summon" ) >= 0 )
		return "PLAYER"
	if ( low.find( "script" ) >= 0 )
		return "SCRIPT"
	return "COMMAND"
}

string function Dev_InferDescription( DevCommand cmd )
{
	if ( cmd.desc != "" )
		return cmd.desc
	if ( cmd.isAMenuCommand )
		return "Opens the " + Dev_CleanLabel( cmd.label ) + " submenu."

	string low = cmd.command.tolower()
	if ( low.find( "spawngenericloot" ) >= 0 )
		return "Spawns this Survival loot item right at your feet so you can pick it up."
	if ( low.find( "tgive" ) >= 0 )
		return "Equips this fully kitted weapon with its optics, magazine, stock, and attachments."
	if ( low.find( "give " ) >= 0 || low.find( "give_server " ) >= 0 )
		return "Directly equips this weapon or ability on your legend."
	if ( cmd.command != "" )
		return "Executes this developer command immediately. The Dev Menu stays open unless you turn Stay Open off."
	return "Runs this developer action immediately."
}

void function Dev_ScheduleAsyncRefresh()
{
	thread Dev_AsyncRefreshThread()
}

void function Dev_AsyncRefreshThread()
{
	Signal( uiGlobal.signalDummy, "DevMenu_AsyncRefresh" )
	EndSignal( uiGlobal.signalDummy, "DevMenu_AsyncRefresh" )

	// Coalesce all incoming RunUIScript(SetupDevCommand) callbacks from cl_survival_loot.nut into 1 clean sort + redraw!
	WaitFrame()

	if ( !file.menuIsOpen )
		return

	file.devCommands.sort( int function( DevCommand a, DevCommand b ) {
		string la = Dev_CleanLabel( a.label ).tolower()
		string lb = Dev_CleanLabel( b.label ).tolower()
		if ( la < lb ) return -1
		if ( la > lb ) return 1
		return 0
	} )

	Dev_ApplyFilterAndRenderPage()
}

void function UpdateDevMenuButtons()
{
	file.devCommands.clear()
	if ( developer() == 0 )
		return
	if ( file.initializingCodeDevMenu )
		return

	file.buildingPage = true
	if ( file.currentPage.devMenuOpParm != null )
		file.currentPage.devMenuFuncWithOpParm( file.currentPage.devMenuOpParm )
	else if ( file.currentPage.devMenuFunc != null )
		file.currentPage.devMenuFunc()
	file.buildingPage = false

	file.scrollOffset = 0
	Dev_ApplyFilterAndRenderPage()
}

void function Dev_ApplyFilterAndRenderPage()
{
	file.filteredCommands.clear()
	string q = strip( file.searchFilter ).tolower()

	if ( q == "" )
	{
		foreach ( DevCommand cmd in file.devCommands )
			file.filteredCommands.append( cmd )
	}
	else
	{
		// Global search across ALL tabs + any currently loaded async loot!
		table<string, bool> seen = {}
		foreach ( DevCommand cmd in file.devCommands )
		{
			string k = Dev_CommandKey( cmd )
			if ( k in seen )
				continue
			if ( Dev_CleanLabel( cmd.label ).tolower().find( q ) >= 0 ||
				cmd.command.tolower().find( q ) >= 0 ||
				Dev_InferTag( cmd ).tolower().find( q ) >= 0 )
			{
				seen[k] <- true
				file.filteredCommands.append( cmd )
			}
		}
		foreach ( DevCommand cmd in file.globalSearchPool )
		{
			string k = Dev_CommandKey( cmd )
			if ( k in seen )
				continue
			if ( Dev_CleanLabel( cmd.label ).tolower().find( q ) >= 0 ||
				cmd.command.tolower().find( q ) >= 0 ||
				Dev_InferTag( cmd ).tolower().find( q ) >= 0 )
			{
				seen[k] <- true
				file.filteredCommands.append( cmd )
			}
		}
	}

	int maxOff = file.filteredCommands.len() - DEV_VISIBLE_ROWS
	if ( maxOff < 0 )
		maxOff = 0
	if ( file.scrollOffset > maxOff )
		file.scrollOffset = maxOff
	if ( file.scrollOffset < 0 )
		file.scrollOffset = 0

	Dev_RenderVisibleRows()
}

void function Dev_RenderVisibleRows()
{
	int total = file.filteredCommands.len()
	bool searching = (strip( file.searchFilter ) != "")
	bool inSub = (file.pageHistory.len() > 0 && !searching)

	string secHeader = searching
		? ("SEARCH: " + strip( file.searchFilter ).toupper())
		: (file.currentPage.title != "" ? file.currentPage.title : Dev_GetTabName( file.activeTab ))

	string emptyMsg = searching
		? "No matching commands."
		: (file.activeSectionIdx < file.activeSections.len() ? file.activeSections[file.activeSectionIdx].emptyHint : "No commands available.")

	bool canScroll = (total > DEV_VISIBLE_ROWS)
	string rangeStr = ""
	if ( total > 0 )
	{
		if ( canScroll )
		{
			int firstShown = file.scrollOffset + 1
			int lastShown = file.scrollOffset + DEV_VISIBLE_ROWS
			if ( lastShown > total )
				lastShown = total
			rangeStr = format( "%d-%d / %d", firstShown, lastShown, total )
		}
		else
		{
			rangeStr = format( "%d ITEMS", total )
		}
	}

	Hud_SetText( file.header, secHeader )
	RuiSetString( file.frameRui, "sectionTitle", secHeader )
	RuiSetInt( file.frameRui, "itemCount", total )
	RuiSetString( file.frameRui, "rangeText", rangeStr )
	RuiSetBool( file.frameRui, "isEmpty", total == 0 )
	RuiSetString( file.frameRui, "emptyText", emptyMsg )
	RuiSetBool( file.frameRui, "isSearchEmpty", !searching )
	RuiSetBool( file.frameRui, "inSubmenu", inSub )

	Dev_RenderSectionRail()

	Hud_SetVisible( file.btnClearSearch, searching )
	Hud_SetVisible( file.btnBack, inSub )

	Hud_SetVisible( file.btnPrevPage, canScroll )
	Hud_SetVisible( file.btnNextPage, canScroll )
	Hud_SetEnabled( file.btnPrevPage, canScroll && file.scrollOffset > 0 )
	Hud_SetEnabled( file.btnNextPage, canScroll && (file.scrollOffset + DEV_VISIBLE_ROWS) < total )

	bool updatedDetails = false

	foreach ( index, button in file.buttons )
	{
		int rowSlot = int( Hud_GetScriptID( button ) )
		int cmdIdx = file.scrollOffset + rowSlot
		var rui = Hud_GetRui( button )

		if ( cmdIdx < total )
		{
			DevCommand cmd = file.filteredCommands[cmdIdx]
			string clean = Dev_CleanLabel( cmd.label )
			bool togState = Dev_GetToggleState( cmd )

			RuiSetString( rui, "buttonText", clean )
			RuiSetBool( rui, "isToggle", cmd.isToggle )
			RuiSetBool( rui, "toggleOn", togState )
			RuiSetBool( rui, "isSubmenu", cmd.isAMenuCommand )
			RuiSetBool( rui, "isVisible", true )
			RuiSetBool( rui, "isFocused", false )
			Hud_SetEnabled( button, true )

			if ( !updatedDetails && rowSlot == 0 )
			{
				Dev_UpdateDetailsPanel( cmd )
				updatedDetails = true
			}
		}
		else
		{
			RuiSetString( rui, "buttonText", "" )
			RuiSetBool( rui, "isToggle", false )
			RuiSetBool( rui, "toggleOn", false )
			RuiSetBool( rui, "isSubmenu", false )
			RuiSetBool( rui, "isVisible", false )
			RuiSetBool( rui, "isFocused", false )
			Hud_SetEnabled( button, false )
		}
	}

	if ( !updatedDetails )
	{
		RuiSetString( file.frameRui, "cmdDesc", emptyMsg )
	}
}

void function Dev_UpdateDetailsPanel( DevCommand cmd )
{
	RuiSetString( file.frameRui, "cmdDesc", Dev_InferDescription( cmd ) )
}

// =============================================================================
// SUBMENU NAVIGATION (FOR LEGACY & ALTER LOADOUT COMPATIBILITY)
// =============================================================================
void function ChangeToThisMenu( void functionref() menuFunc, string subTitle = "" )
{
	if ( file.initializingCodeDevMenu )
	{
		menuFunc()
		return
	}
	PushPageHistory()
	file.currentPage.title = subTitle.toupper()
	file.currentPage.devMenuFunc = menuFunc
	file.currentPage.devMenuFuncWithOpParm = null
	file.currentPage.devMenuOpParm = null
	file.searchFilter = ""
	Hud_SetText( file.searchEntry, "" )
	UpdateDevMenuButtons()
}

void function ChangeToThisMenu_WithOpParm( void functionref( var ) menuFuncWithOpParm, opParm = null, string subTitle = "" )
{
	if ( file.initializingCodeDevMenu )
	{
		menuFuncWithOpParm( opParm )
		return
	}
	PushPageHistory()
	file.currentPage.title = subTitle.toupper()
	file.currentPage.devMenuFunc = null
	file.currentPage.devMenuFuncWithOpParm = menuFuncWithOpParm
	file.currentPage.devMenuOpParm = opParm
	file.searchFilter = ""
	Hud_SetText( file.searchEntry, "" )
	UpdateDevMenuButtons()
}

void function SetDevMenu_Abilities( var _ )         { thread ChangeToThisMenu( SetupAbilities, "Abilities" ) }
void function SetDevMenu_Weapons( var _ )           { thread ChangeToThisMenu( SetupWeapons, "Equip Weapon" ) }
void function SetDevMenu_TDMWeapons( var _ )        { thread ChangeToThisMenu( SetupTDMweapsons, "TDM Weapons" ) }
void function SetDevMenu_SurvivalCharacter( var _ ) { thread ChangeToThisMenu( SetupChangeSurvivalCharacterClass, "Change Character" ) }
void function SetDevMenu_Survival( var _ )          { thread ChangeToThisMenu( SetupSurvival, "Survival" ) }
void function SetDevMenu_SurvivalLoot( var cats )   { thread ChangeToThisMenu_WithOpParm( SetupSurvivalLoot, cats, "Survival Loot" ) }
void function SetDevMenu_RespawnPlayers( var _ )    { ChangeToThisMenu( SetupRespawnPlayersDevMenu, "Respawn Player(s)" ) }
void function SetDevMenu_RespawnOverride( var _ )   { ChangeToThisMenu( SetupRespawnOverrideDevMenu, "Respawn Override" ) }
void function SetDevMenu_Prototypes( var _ )        { thread ChangeToThisMenu( SetupPrototypesDevMenu, "Prototypes" ) }

void function DEV_InitLoadoutDevSubMenu()
{
	file.initializingCodeDevMenu = true
	string codeDevMenuPrefix = file.codeDevMenuPrefix
	file.codeDevMenuPrefix += "Alter Loadout/"
	DevMenu_Rm_DEV( file.codeDevMenuPrefix + "(Click to load this menu..)" )
	thread ChangeToThisMenu( SetupAlterLoadout, "Alter Loadout" )
	file.codeDevMenuPrefix = codeDevMenuPrefix
	file.initializingCodeDevMenu = false
}

void function SetupAlterLoadout()
{
	array<string> categories = []
	foreach ( LoadoutEntry entry in GetAllLoadoutSlots() )
	{
		if ( !categories.contains( entry.DEV_category ) )
			categories.append( entry.DEV_category )
	}
	categories.sort()
	foreach ( string category in categories )
	{
		SetupDevMenu( category, void function( var unused ) : ( category ) {
			thread ChangeToThisMenu( void function() : ( category ) {
				SetupAlterLoadout_CategoryScreen( category )
			}, category )
		} )
	}
}

void function SetupAlterLoadout_CategoryScreen( string category )
{
	array<LoadoutEntry> entries = clone GetAllLoadoutSlots()
	entries.sort( int function( LoadoutEntry a, LoadoutEntry b ) {
		if ( a.DEV_name < b.DEV_name ) return -1
		if ( a.DEV_name > b.DEV_name ) return 1
		return 0
	} )

	array<string> charactersUsed = []
	foreach ( LoadoutEntry entry in entries )
	{
		if ( entry.DEV_category != category )
			continue

		string prefix = "character_"
		if ( entry.DEV_name.find( prefix ) == 0 )
		{
			string character = split( entry.DEV_name.slice( prefix.len() ), " " )[0]
			if ( !charactersUsed.contains( character ) )
			{
				charactersUsed.append( character )
				SetupDevMenu( character, void function( var unused ) : ( category, character ) {
					thread ChangeToThisMenu( void function() : ( category, character ) {
						SetupAlterLoadout_CategoryScreenForCharacter( category, character )
					}, character )
				} )
			}
		}
		else
		{
			SetupDevMenu( entry.DEV_name, void function( var unused ) : ( entry ) {
				thread ChangeToThisMenu( void function() : ( entry ) {
					SetupAlterLoadout_SlotScreen( entry )
				}, entry.DEV_name )
			} )
		}
	}
}

void function SetupAlterLoadout_CategoryScreenForCharacter( string category, string character )
{
	array<LoadoutEntry> entries = clone GetAllLoadoutSlots()
	array<LoadoutEntry> entriesToUse
	foreach ( LoadoutEntry entry in entries )
	{
		if ( entry.DEV_category != category )
			continue
		string prefix = "character_"
		if ( entry.DEV_name.find( prefix ) != 0 )
			continue
		if ( split( entry.DEV_name.slice( prefix.len() ), " " )[0] != character )
			continue
		entriesToUse.append( entry )
	}

	if ( entriesToUse.len() > 1 )
	{
		foreach ( LoadoutEntry entry in entriesToUse )
		{
			SetupDevMenu( entry.DEV_name, void function( var unused ) : ( entry ) {
				thread ChangeToThisMenu( void function() : ( entry ) {
					SetupAlterLoadout_SlotScreen( entry )
				}, entry.DEV_name )
			} )
		}
	}
	else if ( entriesToUse.len() == 1 )
	{
		SetupAlterLoadout_SlotScreen( entriesToUse[0] )
	}
}

void function SetupAlterLoadout_SlotScreen( LoadoutEntry entry )
{
	array<ItemFlavor> flavors = clone DEV_GetValidItemFlavorsForLoadoutSlotForDev( LocalClientEHI(), entry )
	flavors.sort( int function( ItemFlavor a, ItemFlavor b ) {
		if ( Localize( ItemFlavor_GetLongName( a ) ) < Localize( ItemFlavor_GetLongName( b ) ) ) return -1
		if ( Localize( ItemFlavor_GetLongName( a ) ) > Localize( ItemFlavor_GetLongName( b ) ) ) return 1
		return 0
	} )
	foreach ( ItemFlavor flav in flavors )
	{
		SetupDevFunc( Localize( ItemFlavor_GetLongName( flav ) ), void function( var unused ) : ( entry, flav ) {
			DEV_RequestSetItemFlavorLoadoutSlot( LocalClientEHI(), entry, flav )
		} )
	}
}

void function UpdatePrecachedSPWeapons()
{
	file.precachedWeapons = true
}

void function SetupRespawnPlayersDevMenu()
{
	SetupDevCommand( "Respawn me", "respawn" )
	SetupDevCommand( "Respawn all players", "respawn all" )
	SetupDevCommand( "Respawn all dead players", "respawn alldead" )
	SetupDevCommand( "Respawn random player", "respawn random" )
	SetupDevCommand( "Respawn random dead player", "respawn randomdead" )
	SetupDevCommand( "Respawn bots", "respawn bots" )
	SetupDevCommand( "Respawn dead bots", "respawn deadbots" )
	SetupDevCommand( "Respawn my teammates", "respawn allies" )
	SetupDevCommand( "Respawn my enemies", "respawn enemies" )
}

void function SetupTDMweapsons()
{
	SetupDevCommand( "2x R-99", "tgive p mp_weapon_r97 optic_cq_hcog_bruiser stock_tactical_l3 laser_sight_l3 bullets_mag_l3" )
	SetupDevCommand( "3x G7 Scout", "tgive p mp_weapon_g2 optic_ranged_hcog stock_sniper_l3 barrel_stabilizer_l4_flash_hider bullets_mag_l3 hopup_double_tap" )
	SetupDevCommand( "2x RE-45", "tgive p mp_weapon_autopistol optic_cq_hcog_bruiser laser_sight_l3 bullets_mag_l3" )
	SetupDevCommand( "1x Volt SMG", "tgive p mp_weapon_volt_smg optic_cq_hcog_classic laser_sight_l3 energy_mag_l3" )
	SetupDevCommand( "2x R-301", "tgive p mp_weapon_rspn101 optic_cq_hcog_bruiser stock_tactical_l3 barrel_stabilizer_l4_flash_hider bullets_mag_l3" )
	SetupDevCommand( "1x P2020", "tgive p mp_weapon_semipistol optic_cq_hcog_classic bullets_mag_l3 laser_sight_l3 hopup_unshielded_dmg" )
	SetupDevCommand( "2x Alternator", "tgive p mp_weapon_alternator_smg optic_cq_hcog_bruiser stock_tactical_l3 laser_sight_l3 bullets_mag_l3" )
	SetupDevCommand( "2x Hemlok", "tgive p mp_weapon_hemlok optic_cq_hcog_bruiser stock_tactical_l3 barrel_stabilizer_l4_flash_hider highcal_mag_l3" )
	SetupDevCommand( "2x Flatline", "tgive p mp_weapon_vinson optic_cq_hcog_bruiser stock_tactical_l3 highcal_mag_l3" )
	SetupDevCommand( "2x Spitfire", "tgive p mp_weapon_lmg optic_cq_hcog_bruiser stock_tactical_l3 barrel_stabilizer_l4_flash_hider highcal_mag_l3" )
	SetupDevCommand( "1x Prowler", "tgive p mp_weapon_pdw optic_cq_hcog_classic stock_tactical_l3 highcal_mag_l3 laser_sight_l3" )
	SetupDevCommand( "1x Wingman", "tgive p mp_weapon_wingman optic_cq_hcog_classic highcal_mag_l3 laser_sight_l3" )
	SetupDevCommand( "4-8x Longbow", "tgive p mp_weapon_dmr optic_sniper_variable barrel_stabilizer_l4_flash_hider stock_sniper_l3 sniper_mag_l3" )
	SetupDevCommand( "4-10x Charge Rifle", "tgive p mp_weapon_defender optic_sniper_threat stock_sniper_l3" )
	SetupDevCommand( "2x Devotion", "tgive p mp_weapon_esaw optic_cq_hcog_bruiser stock_tactical_l3 barrel_stabilizer_l4_flash_hider energy_mag_l3 hopup_turbocharger" )
	SetupDevCommand( "2x Havoc", "tgive p mp_weapon_energy_ar optic_cq_hcog_bruiser stock_tactical_l3 energy_mag_l3 hopup_turbocharger" )
	SetupDevCommand( "1x EVA-8", "tgive s mp_weapon_shotgun shotgun_bolt_l3 optic_cq_hcog_classic hopup_double_tap" )
	SetupDevCommand( "1x Mozambique", "tgive s mp_weapon_shotgun_pistol shotgun_bolt_l3 optic_cq_hcog_classic hopup_unshielded_dmg" )
	SetupDevCommand( "1x Peacekeeper", "tgive s mp_weapon_energy_shotgun shotgun_bolt_l3 optic_cq_hcog_classic hopup_energy_choke" )
	SetupDevCommand( "3x Triple Take", "tgive p mp_weapon_doubletake energy_mag_l3 optic_ranged_hcog stock_sniper_l3 hopup_energy_choke" )
	SetupDevCommand( "Kraber", "tgive p mp_weapon_sniper" )
	SetupDevCommand( "L-STAR", "tgive p mp_weapon_lstar" )
	SetupDevCommand( "Mastiff", "tgive s mp_weapon_mastiff" )
}

void function SetupRespawnOverrideDevMenu()
{
	SetupDevCommand( "Use gamemode behaviour", "set_respawn_override off" )
	SetupDevCommand( "Override: Allow all respawning", "set_respawn_override allow" )
	SetupDevCommand( "Override: Deny all respawning", "set_respawn_override deny" )
	SetupDevCommand( "Override: Allow bot respawning", "set_respawn_override allowbots" )
}

void function SetupPrototypesDevMenu()
{
	SetupDevCommand( "Toggle Akimbo With Current Weapon", "script DEV_ToggleAkimboWeapon(gp()[0])" )
	SetupDevCommand( "Toggle Akimbo With Holstered Weapon", "script DEV_ToggleAkimboWeaponAlt(gp()[0])" )
}

void function RunCodeDevCommandByAlias( string alias )
{
	RunDevCommand( file.codeDevMenuCommands[alias], false )
}

void function SetupDevToggle( string label, string cmdOn, string cmdOff, string toggleKey, string tag, string desc, string convarName = "", bool defaultOn = false )
{
	DevCommand cmd
	cmd.label = label
	cmd.command = cmdOn
	cmd.isToggle = true
	cmd.toggleKey = toggleKey
	cmd.commandOn = cmdOn
	cmd.commandOff = cmdOff
	cmd.convarName = convarName
	cmd.toggleDefault = defaultOn
	cmd.tag = (tag != "" ? tag : "CHEAT")
	cmd.desc = desc

	if ( file.buildingGlobalPool )
	{
		file.globalSearchPool.append( cmd )
		return
	}

	file.devCommands.append( cmd )

	if ( file.initializingCodeDevMenu )
	{
		string codeDevMenuAlias   = file.codeDevMenuPrefix + label
		string codeDevMenuCommand = format( "script_ui RunCodeDevCommandByAlias( \"%s\" )", codeDevMenuAlias )
		file.codeDevMenuCommands[codeDevMenuAlias] <- cmd
		DevMenu_Alias_DEV( codeDevMenuAlias, codeDevMenuCommand )
		return
	}

	if ( !file.buildingPage && file.menuIsOpen )
		Dev_ScheduleAsyncRefresh()
}

void function SetupDevCommandEx( string label, string command, string tag, string desc )
{
	// Skip vanilla blank spacer entries (e.g. SetupAbilities line 150) in the visual UI
	if ( !file.initializingCodeDevMenu && Dev_CleanLabel( label ) == "" )
		return

	if ( command.len() >= 5 && command.slice( 0, 5 ) == "give " )
		command = "give_server " + command.slice( 5 )

	DevCommand cmd
	cmd.label = label
	cmd.command = command
	cmd.tag = (tag != "" ? tag : (file.buildingGlobalPool ? file.globalPoolTag : ""))
	cmd.desc = desc

	if ( file.buildingGlobalPool )
	{
		file.globalSearchPool.append( cmd )
		return
	}

	file.devCommands.append( cmd )

	if ( file.initializingCodeDevMenu )
	{
		string codeDevMenuAlias   = file.codeDevMenuPrefix + label
		string codeDevMenuCommand = format( "script_ui RunCodeDevCommandByAlias( \"%s\" )", codeDevMenuAlias )
		file.codeDevMenuCommands[codeDevMenuAlias] <- cmd
		DevMenu_Alias_DEV( codeDevMenuAlias, codeDevMenuCommand )
		return
	}

	// Async RunUIScript("SetupDevCommand", ...) from cl_survival_loot.nut arrives after UpdateDevMenuButtons()!
	if ( !file.buildingPage && file.menuIsOpen )
		Dev_ScheduleAsyncRefresh()
}

void function SetupDevCommand( string label, string command )
{
	SetupDevCommandEx( label, command, "", "" )
}

void function SetupDevFunc( string label, void functionref( var ) func, var opParm = null )
{
	if ( !file.initializingCodeDevMenu && Dev_CleanLabel( label ) == "" )
		return

	DevCommand cmd
	cmd.label = label
	cmd.func = func
	cmd.opParm = opParm
	cmd.tag = file.buildingGlobalPool ? file.globalPoolTag : "ACTION"

	if ( file.buildingGlobalPool )
	{
		file.globalSearchPool.append( cmd )
		return
	}

	file.devCommands.append( cmd )

	if ( file.initializingCodeDevMenu )
	{
		string codeDevMenuAlias   = file.codeDevMenuPrefix + label
		string codeDevMenuCommand = format( "script_ui RunCodeDevCommandByAlias( \"%s\" )", codeDevMenuAlias )
		file.codeDevMenuCommands[codeDevMenuAlias] <- cmd
		DevMenu_Alias_DEV( codeDevMenuAlias, codeDevMenuCommand )
		return
	}

	if ( !file.buildingPage && file.menuIsOpen )
		Dev_ScheduleAsyncRefresh()
}

void function SetupDevMenu( string label, void functionref( var ) func, var opParm = null )
{
	DevCommand cmd
	cmd.label = label
	cmd.func = func
	cmd.opParm = opParm
	cmd.isAMenuCommand = true
	cmd.tag = "SUBMENU"

	if ( file.buildingGlobalPool )
		return

	file.devCommands.append( cmd )

	if ( file.initializingCodeDevMenu )
	{
		string codeDevMenuPrefix = file.codeDevMenuPrefix
		file.codeDevMenuPrefix += label + "/"
		cmd.func( cmd.opParm )
		file.codeDevMenuPrefix = codeDevMenuPrefix
	}
}

// =============================================================================
// ROW INTERACTION & COMMAND EXECUTION (STAY OPEN BY DEFAULT!)
// =============================================================================
void function OnDevButton_Activate( var button )
{
	if ( level.ui.disableDev )
	{
		Warning( "Dev commands disabled on matchmaking servers." )
		return
	}

	int cmdIdx = file.scrollOffset + int( Hud_GetScriptID( button ) )
	if ( cmdIdx < 0 || cmdIdx >= file.filteredCommands.len() )
		return

	RunDevCommand( file.filteredCommands[cmdIdx], false )
}

void function OnDevButton_GetFocus( var button )
{
	file.focusedCmdIsAssigned = false
	int cmdIdx = file.scrollOffset + int( Hud_GetScriptID( button ) )
	if ( cmdIdx < 0 || cmdIdx >= file.filteredCommands.len() )
		return

	RuiSetBool( Hud_GetRui( button ), "isFocused", true )

	DevCommand cmd = file.filteredCommands[cmdIdx]
	Dev_UpdateDetailsPanel( cmd )

	if ( cmd.isAMenuCommand )
		return

	file.focusedCmd = cmd
	file.focusedCmdIsAssigned = true
}

void function OnDevButton_LoseFocus( var button )
{
	RuiSetBool( Hud_GetRui( button ), "isFocused", false )
}

void function RunDevCommand( DevCommand cmd, bool isARepeat )
{
	if ( cmd.isToggle )
	{
		bool wasOn = Dev_GetToggleState( cmd )
		bool nowOn = !wasOn
		if ( cmd.toggleKey != "" )
		{
			if ( cmd.toggleKey in file.toggleStates )
				file.toggleStates[cmd.toggleKey] = nowOn
			else
				file.toggleStates[cmd.toggleKey] <- nowOn
		}

		string execCmd = nowOn ? cmd.commandOn : cmd.commandOff
		EmitUISound( "menu_accept" )
		if ( execCmd != "" )
			ClientCommand( execCmd )

		if ( !file.keepMenuOpen )
		{
			if ( IsLobby() )
			{
				CloseAllMenus()
				AdvanceMenu( GetMenu( "LobbyMenu" ) )
			}
			else
			{
				CloseAllMenus()
			}
		}
		else if ( file.menuIsOpen )
		{
			Dev_RenderVisibleRows()
			Dev_UpdateDetailsPanel( cmd )
		}
		return
	}

	if ( cmd.command != "" )
	{
		EmitUISound( "menu_accept" )
		ClientCommand( cmd.command )
		if ( !file.keepMenuOpen )
		{
			if ( IsLobby() )
			{
				CloseAllMenus()
				AdvanceMenu( GetMenu( "LobbyMenu" ) )
			}
			else
			{
				CloseAllMenus()
			}
		}
		else if ( file.menuIsOpen )
		{
			Dev_RenderVisibleRows()
		}
	}
	else if ( cmd.func != null )
	{
		EmitUISound( "menu_accept" )
		cmd.func( cmd.opParm )
		if ( !cmd.isAMenuCommand && !file.keepMenuOpen )
		{
			if ( IsLobby() )
			{
				CloseAllMenus()
				AdvanceMenu( GetMenu( "LobbyMenu" ) )
			}
			else
			{
				CloseAllMenus()
			}
		}
		else if ( !cmd.isAMenuCommand && file.menuIsOpen )
		{
			Dev_RenderVisibleRows()
		}
	}
}

void function RepeatLastDevCommand( var _ )
{
	// Compatibility export retained; Last Run UI removed by design.
}

void function PushPageHistory()
{
	DevMenuPage page = file.currentPage
	if ( page.devMenuFunc != null || page.devMenuFuncWithOpParm != null )
		file.pageHistory.push( clone page )
}

void function BackOnePage_Activate()
{
	if ( file.pageHistory.len() == 0 )
	{
		CloseActiveMenu( true )
		return
	}

	file.currentPage = file.pageHistory.pop()
	file.scrollOffset = 0
	file.searchFilter = ""
	Hud_SetText( file.searchEntry, "" )
	UpdateDevMenuButtons()
}

void function BindCommandToGamepad_Activate( var button )
{
	if ( !BindCommandToGamepad_ShouldShow() )
		return

	ClientCommand( "bind back \"script_ui DEV_ExecBoundDevMenuCommand()\"" )

	file.boundCmd.command = file.focusedCmd.command
	file.boundCmd.isAMenuCommand = file.focusedCmd.isAMenuCommand
	file.boundCmd.label = file.focusedCmd.label
	file.boundCmd.func = file.focusedCmd.func
	file.boundCmd.opParm = file.focusedCmd.opParm
	file.boundCmdIsAssigned = true

	printt( "Bound to gamepad BACK: " + Dev_CleanLabel( file.focusedCmd.label ) )
	EmitUISound( "wpn_pickup_titanweapon_1p" )
	CloseAllMenus()
}

bool function BindCommandToGamepad_ShouldShow()
{
	if ( !file.focusedCmdIsAssigned )
		return false
	if ( file.focusedCmd.command.len() == 0 )
		return false
	return true
}

void function DEV_ExecBoundDevMenuCommand()
{
	if ( !file.boundCmdIsAssigned )
		return
	RunDevCommand( file.boundCmd, true )
}
#endif
