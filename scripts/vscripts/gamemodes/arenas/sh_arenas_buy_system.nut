global function ShGamemodeArenasBuySystemV2_Init
global function ShArenasBuy_RegisterNetworkingV2
global function Arenas_IsShopWeaponEligible
global function Arenas_GetShopWeaponChain
global function Arenas_GetShopWeaponTier

#if(CLIENT)
global function Arenas_GetPrivateSprite
global function UICallback_Arenas_BindWeaponTab
global function UICallback_Arenas_BindWeaponButton
global function UICallback_DEV_Arenas_BindWeaponModButton
global function UICallback_DEV_Arenas_OpenOpticSelector
global function UICallback_Arenas_BindOpticSlotButton
global function UICallback_Arenas_BindBuyButton
global function UICallback_Arenas_BindEquipment
global function UICallback_Arenas_OnWeaponTabClick
global function UICallback_Arenas_OnBuyButtonClick
global function UICallback_Arenas_OnBuyButtonRightClick
global function UICallback_Arenas_OnBuyButtonMiddleClick
global function UICallback_Arenas_OnOpticSlotButtonClick
global function UICallback_Arenas_OpticSelectDialogueClose
global function UICallback_Arenas_BindUtilityTitle
global function ServerCallback_RefreshMenu
global function ServerCallback_FinishedProcessingClickEvent
global function Arenas_ShopState
global function OnCurrentCashChanged
global function Arenas_OpenBuyMenu
global function Arenas_GetItemCostByRef
global function DEV_Arenas_OpenBuyMenu
global function DEV_Arenas_IsWeaponBrowserOpen

const string SOUND_BUY 				= "ui_arenas_ingame_inventory_purchase"
const string SOUND_SELL 			= "ui_arenas_ingame_inventory_sell"
const string SOUND_BUY_UPGRADE_LV1	= "ui_arenas_ingame_inventory_upgrade_lv1"
const string SOUND_BUY_UPGRADE_LV2	= "ui_arenas_ingame_inventory_upgrade_lv2"
const string SOUND_BUY_UPGRADE_LV3	= "ui_arenas_ingame_inventory_upgrade_lv3"
const string SOUND_CHANGE_TAB		= "ui_arenas_ingame_inventory_tab"
const string SOUND_SELECT_OPTIC		= "ui_arenas_ingame_inventory_Select_Optic"
#endif

const int ARENAS_WEAPON_UI_COLS = 4
const int ARENAS_WEAPON_UI_ROWS = 4
const int ARENAS_WEAPON_AVAILABLE_COLS = 3
const int ARENAS_WEAPON_AVAILABLE_ROWS = 4
const int ARENAS_MAX_EQUIPMENT = 11
const int ARENAS_STARTING_CASH = 500
const int ARENAS_MAX_WEAPON_TABS = 8
global const int ARENAS_MAX_SELECTION_SYNC_COUNT = 1024

global const int ARENAS_ROUND_PER_LOSE_CASH = 200
global const int ARENAS_KILL_REWARD = 75
global const int ARENAS_CANISTER_REWARD = 200
global const int ARENAS_MAX_CASH = 3500

const int		 ARENAS_MAX_ORDNANCE = 3
const int		 ARENAS_MAX_SYRINGES = 8
const int		 ARENAS_MAX_MEDKITS = 4
const int		 ARENAS_MAX_SHIELDCELLS = 8
const int		 ARENAS_MAX_SHIELDBATS = 4

struct ArenasStoreItem
{
	int index
	string ref

	string lootOrPerkRef
	int countToGive = 1
	int cost = 1
	asset icon
	string name
	string desc
	int passive = -1
	string mod = ""

	int startingCount = 0
	int maxCount = 0

	string category = ""
}

struct ArenasWeaponTab
{
	string name = ""
	array<string> weaponRefs
}

struct ArenasPurchaseData
{
	bool menuOpen = false

	int heals
	int skills
	int upgrades
	int weapons
	int ordnance
}

struct
{
	table<string, ArenasStoreItem> storeData
	array<ArenasStoreItem> storeDataArray

	#if(false)









#endif

	array<string> primaryWeapons
	table<string, array<string> > weaponUpgrades
	table<string, array<string> > weaponOptics
	array<ArenasWeaponTab>	weaponTabs
	table<entity, int>	playerSelectedTabs

	#if(CLIENT)
		int			selectedTab = 0
		array<int> selectedItems
		int        selectedWeaponForOptic = -1
		bool       autoCloseMenuOnSelect = true
		bool       isProcessingClickEvent = false
		bool       devPreviewMode = false
		bool       usingDevWeaponTabs = false
		table<string, asset> devWeaponIcons

		var passiveRui
	#endif
} file

void function ShGamemodeArenasBuySystemV2_Init()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] Init called" )
	#endif
	#if(CLIENT)
		// This callback runs after the target's survival loot table has been
		// parsed. Season 9 initialized the Arena catalog here; leaving it
		// deferred without a provider produced an empty shop (0 items/tabs).
		Arenas_OnLootDatatablesLoaded()
	#endif

	RegisterSignal( "UpdatePassiveRui" )
	RegisterSignal( "BuyMenu_RestoreState" )

	#if(CLIENT)
		AddCallback_OnClientScriptInit( Arenas_ClientScriptInit )
		AddCallback_PlayerClassChanged( OnPlayerClassChanged_Arenas )

		AddCallback_GameStateEnter( eGameState.Playing, OnGamePlaying_Client )
		AddCallback_GameStateEnter( eGameState.WaitingForPlayers, OnWaitingForPlayers_Client )
		AddCallback_GameStateEnter( eGameState.PickLoadout, OnPickLoadout_Client )

		// The target-native S4 tactical_ability_hud is already driven by
		// InitOffhandRui. The S9 Arena callback writes later stockpile-only
		// arguments (maxAmmo/maxMagAmmo) that this mounted RUI does not expose.
	#endif
}

#if(CLIENT)
void function Arenas_OnLootDatatablesLoaded()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] Deferred init - loot datatables now loaded" )
	#endif
	Arenas_InitStoreData()
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] CLIENT - store items loaded:", file.storeDataArray.len() )
	#endif
	Arenas_InitWeaponData()
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] CLIENT - weapon upgrades loaded:", file.weaponUpgrades.len() )
	#endif
	Arenas_InitWeaponTabs( false )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] CLIENT - weapon tabs loaded:", file.weaponTabs.len() )
	#endif
}
#endif

int function GetAvailableWeaponColumns( )
{
	return GetCurrentPlaylistVarInt( "arenas_available_weapon_columns", ARENAS_WEAPON_AVAILABLE_COLS )
}

int function GetAvailableWeaponRows( )
{
	return GetCurrentPlaylistVarInt( "arenas_available_weapon_rows", ARENAS_WEAPON_AVAILABLE_ROWS )
}

bool function Arenas_IsShopWeaponEligible( string ref, LootData data, array<string> disabledWeapons )
{
	// Both the client catalog and server equipment offset must count the same
	// native loot rows. CAR's internal ammo variants share one shop identity.
	if ( Arenas_GetCanonicalWeaponRef( ref ) != ref )
		return false
	if ( data.lootType != eLootType.MAINWEAPON || ref.find( WEAPON_LOCKEDSET_SUFFIX_GOLD ) >= 0 )
		return false
	if ( data.baseMods.contains( WEAPON_LOCKEDSET_MOD_CRATE ) )
		return false
	return !disabledWeapons.contains( Arenas_GetWeaponFamily( ref ) )
}

array<string> function Arenas_GetShopWeaponChain( string ref )
{
	if ( ref == ARENAS_RETAIL_FUSION ) return [ref]
	string family = Arenas_GetWeaponFamily( ref )
	array<string> chain = [family, family + WEAPON_LOCKEDSET_SUFFIX_WHITESET,
		family + WEAPON_LOCKEDSET_SUFFIX_BLUESET, family + WEAPON_LOCKEDSET_SUFFIX_PURPLESET]
	string akimbo = Arenas_AkimboUpgradeRef( chain[3] )
	if ( akimbo != chain[3] )
		chain.append( akimbo )
	return chain
}

int function Arenas_GetShopWeaponTier( string ref )
{
	ref = Arenas_GetCanonicalWeaponRef( ref )
	array<string> chain = Arenas_GetShopWeaponChain( ref )
	for ( int i = 0; i < chain.len(); ++i )
		if ( chain[i] == ref )
			return i
	return -1
}

void function ShArenasBuy_RegisterNetworkingV2()
{
	// Register symmetrically during the existing networking initialization,
	// before commands run. Identity comes from server tables, not UI indices.
	// Native integer upper bounds are exclusive: kind1 is the item-table path.
	Remote_RegisterClientFunction( "Arenas_ShopState", "int", 0, 2, "int", 0, INT_MAX, "int", 0, ARENAS_MAX_SELECTION_SYNC_COUNT + 1 )

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] RegisterNetworkingV2 called" )
	#endif

	RegisterNetworkedVariableSafe( "passiveCharges", SNDC_PLAYER_GLOBAL, SNVT_INT, 1 )
	RegisterNetworkedVariableSafe( "ultimateCooldown", SNDC_PLAYER_EXCLUSIVE, SNVT_INT, 1 )
#if(CLIENT)
	RegisterNetworkedVariableChangeCallback_int( "passiveCharges", OnBuyScreenVarUpdate )
	RegisterNetworkedVariableChangeCallback_int( "ultimateCooldown", OnBuyScreenVarUpdate )
#endif

	int startingCash = GetCurrentPlaylistVarInt( "arenas_round_0_currency", ARENAS_STARTING_CASH )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] Registering arenas_current_cash netvar, startingCash:", startingCash )
	#endif
	RegisterNetworkedVariableSafe( "arenas_current_cash", SNDC_PLAYER_EXCLUSIVE, SNVT_BIG_INT, startingCash )
	#if(CLIENT)
		RegisterNetworkedVariableChangeCallback_int( "arenas_current_cash",
			void function( entity player, int oldVal, int newVal, bool actuallyChanged ) : ()
			{
				OnCurrentCashChanged( player )
			}
		)
	#endif

	for( int i = 0; i < ARENAS_MAX_EQUIPMENT; ++i )
	{
		RegisterNetworkedVariableSafe( "arenas_available_equipment_" + i, SNDC_GLOBAL, SNVT_INT, -1 )
	}
}

#if(CLIENT)
const asset ARENAS_ITEMS_DATATABLE = $"datatable/arenas/arenas_items.rpak"

void function Arenas_InitStoreData()
{
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] InitStoreData - loading datatable:", ARENAS_ITEMS_DATATABLE )
	#endif
	var dataTable = GetDataTable( ARENAS_ITEMS_DATATABLE )
	int numRows = GetDatatableRowCount( dataTable )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] InitStoreData - datatable rows:", numRows )
	#endif

	array<string> disabledWeapons = split( GetCurrentPlaylistVarString( "survival_disabled_weapons", "" ).tolower(), " " )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] InitStoreData - disabled weapons:", disabledWeapons.len() )
	#endif

	table<string, LootData> allLootData = SURVIVAL_Loot_GetLootDataTable()
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] InitStoreData - loot data entries:", allLootData.len() )
	#endif

	int index = 0

	foreach( ref, data in allLootData )
	{
		if ( !Arenas_IsShopWeaponEligible( ref, data, disabledWeapons ) )
			continue

		ArenasStoreItem item
		item.index = index++
		item.ref = ref
		item.lootOrPerkRef = ref
		item.name = GetWeaponInfoFileKeyField_GlobalString( data.baseWeapon, "shortprintname" )
		item.desc = data.desc
		item.icon = data.hudIcon

		if ( WeaponLootRefIsLockedSet( ref ) || Arenas_IsAkimboUpgradeRef( ref ) )
			item.category = "upgrade"
		else
			item.category = "weapon"

		file.storeData[ item.ref ] <- item
		file.storeDataArray.append( item )
	}

	for( int i = 0; i < numRows; ++i )
	{
		ArenasStoreItem item
		item.index = index++

		item.ref = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "ref" ) )
		item.lootOrPerkRef = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "lootOrPerkRef" ) )

		item.countToGive = GetDataTableInt( dataTable, i, GetDataTableColumnByName( dataTable, "numToGive" ) )
		item.cost = GetDataTableInt( dataTable, i, GetDataTableColumnByName( dataTable, "cost" ) )
		item.cost = GetCurrentPlaylistVarInt( "arenas_" + item.ref + "_cost_override", item.cost )

		if ( SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
		{
			LootData data = SURVIVAL_Loot_GetLootDataByRef( item.lootOrPerkRef )
			item.name = data.pickupString
			item.desc = data.desc
			item.icon = data.hudIcon
		}

		string name = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "name" ) )
		item.name = name == "" ? item.name : name
		string desc = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "desc" ) )
		item.desc = desc == "" ? item.desc : desc
		asset icon = GetDataTableAsset( dataTable, i, GetDataTableColumnByName( dataTable, "icon" ) )
		item.icon = icon == $"" ? item.icon : icon

		string passiveString = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "passive" ) )
		if ( passiveString in ePassives )
		{
			item.passive = ePassives[ passiveString ]
		}

		string mod = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "mod" ) )
		item.mod = mod

		item.startingCount = GetDataTableInt( dataTable, i, GetDataTableColumnByName( dataTable, "startingCount" ) )
		item.maxCount = GetDataTableInt( dataTable, i, GetDataTableColumnByName( dataTable, "maxCount" ) )

		item.category = GetDataTableString( dataTable, i, GetDataTableColumnByName( dataTable, "category" ) )

		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas BuySystem] InitStoreData - equipment item", i, "ref:", item.ref, "lootOrPerkRef:", item.lootOrPerkRef, "category:", item.category, "cost:", item.cost, "storeIndex:", item.index )
		#endif

		file.storeData[ item.ref ] <- item
		file.storeDataArray.append( item )
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] InitStoreData COMPLETE - total store items:", file.storeDataArray.len(), "(weapons + equipment)" )
	#endif
}

string function GetNextUpgradedWeaponRef( string weaponRef )
{
	if ( weaponRef == ARENAS_RETAIL_FUSION ) return weaponRef
	weaponRef = Arenas_GetCanonicalWeaponRef( weaponRef )
	if ( Arenas_IsAkimboRef( weaponRef ) )
		return weaponRef
	string akimboRef = Arenas_AkimboUpgradeRef( weaponRef )
	if ( akimboRef != weaponRef && Arenas_AkimboNativeAvailable() && akimboRef in file.storeData )
		return akimboRef
	if ( weaponRef.find( WEAPON_LOCKEDSET_SUFFIX_GOLD ) != -1 )
		return GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET
	else if( weaponRef.find( WEAPON_LOCKEDSET_SUFFIX_PURPLESET ) != -1 )
		return weaponRef
	else if( weaponRef.find( WEAPON_LOCKEDSET_SUFFIX_BLUESET ) != -1 )
		return GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET
	else if( weaponRef.find( WEAPON_LOCKEDSET_SUFFIX_WHITESET ) != -1 )
		return GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_BLUESET

	return weaponRef + WEAPON_LOCKEDSET_SUFFIX_WHITESET
}

string function GetPrevUpgradedWeaponRef( string weaponRef )
{
	if ( weaponRef == ARENAS_RETAIL_FUSION ) return weaponRef
	weaponRef = Arenas_GetCanonicalWeaponRef( weaponRef )
	if ( Arenas_IsAkimboRef( weaponRef ) )
		return Arenas_GetWeaponFamily( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET
	if ( weaponRef.find( WEAPON_LOCKEDSET_SUFFIX_GOLD ) != -1 )
		return GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET
	else if( weaponRef.find( WEAPON_LOCKEDSET_SUFFIX_PURPLESET ) != -1 )
		return GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_BLUESET
	else if( weaponRef.find( WEAPON_LOCKEDSET_SUFFIX_BLUESET ) != -1 )
		return GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_WHITESET

	return GetBaseWeaponRef( weaponRef )
}

const asset ARENAS_WEAPON_DATA_DATATABLE = $"datatable/arenas/arenas_weapon_data.rpak"

void function Arenas_InitWeaponData()
{
    Arenas_InitWeaponDataFromTable( GetDataTable( ARENAS_WEAPON_DATA_DATATABLE ) )
    Arenas_InitWeaponDataFromTable( ArenasRetailPistols_WeaponDataTable( ARENAS_RETAIL_FUSION ) )
	// The final pair is a separate upgrade after purple and retains its optics.
	foreach ( string ref in [ARENAS_AKIMBO_P2020, ARENAS_AKIMBO_MOZAMBIQUE, ARENAS_RETAIL_WINGMAN] )
	{
		if ( !(ref in file.storeData) || !SURVIVAL_Loot_IsRefValid( ref ) )
			continue
		file.weaponUpgrades[ref] <- Arenas_GetResolvedWeaponSetMods( ref )
		string purpleRef = Arenas_GetWeaponFamily( ref ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET
		file.weaponOptics[ref] <- purpleRef in file.weaponOptics ? clone file.weaponOptics[purpleRef] : [""]
		file.storeData[ref].cost = GetCurrentPlaylistVarInt( "arenas_" + ref + "_cost_override", 300 )
	}
}

// Both the stock and private catalogs must initialize cost, attachments and
// optics before the same server/client shop indexes are bound to buttons.
void function Arenas_InitWeaponDataFromTable( var dataTable )
{
	int numRows      	= GetDatatableRowCount( dataTable )

	int col_weaponRef   = GetDataTableColumnByName( dataTable, "weaponRef" )
	int col_startAmmo   = GetDataTableColumnByName( dataTable, "startingAmmo" )
	int col_cost        = GetDataTableColumnByName( dataTable, "cost" )
	int col_attachments = GetDataTableColumnByName( dataTable, "attachments" )
	int col_optics      = GetDataTableColumnByName( dataTable, "availableOptics" )

	for( int i = 0; i < numRows; ++i )
	{
		string weaponRef = strip( GetDataTableString( dataTable, i, col_weaponRef ) ).tolower()

		if( weaponRef != "" && weaponRef.find( "!!data excluded!!" ) == -1 )
		{

			#if(false)




#endif

			if ( !(weaponRef in file.weaponUpgrades) )
			{
				// Match the actual server grant. The S9 shop's separate attachment
				// list predates lasers and can disagree with the mounted loot set.
				if ( SURVIVAL_Loot_IsRefValid( weaponRef ) )
					file.weaponUpgrades[ weaponRef ] <- Arenas_GetResolvedWeaponSetMods( weaponRef )
				else
					file.weaponUpgrades[ weaponRef ] <- split( GetDataTableString( dataTable, i, col_attachments ), " " )
			}
			else
				Warning( "Arenas_InitWeaponUpgradeData - weapon upgrades for %s already exists!", weaponRef )

			if ( !(weaponRef in file.weaponOptics) )
				file.weaponOptics[ weaponRef ] <- split( GetDataTableString( dataTable, i, col_optics ), " " )
			else
				Warning( "Arenas_InitWeaponUpgradeData - available optics for %s already exists!", weaponRef )

			int cost = GetDataTableInt( dataTable, i, col_cost )
			if( weaponRef in file.storeData )
			{
				file.storeData[ weaponRef ].cost = GetDataTableInt( dataTable, i, col_cost )
				file.storeData[ weaponRef ].cost = GetCurrentPlaylistVarInt( "arenas_" + weaponRef + "_cost_override", file.storeData[ weaponRef ].cost )
			}
			else if( WeaponLootRefIsLockedSet( weaponRef ) )
			{
				string baseWeaponRef = GetBaseWeaponRef( weaponRef )
				if( baseWeaponRef in file.storeData )
				{
					ArenasStoreItem weaponUpgrade = clone file.storeData[ baseWeaponRef ]
					weaponUpgrade.ref = weaponRef
					weaponUpgrade.cost = GetDataTableInt( dataTable, i, col_cost )
					weaponUpgrade.cost = GetCurrentPlaylistVarInt( "arenas_" + weaponRef + "_cost_override", weaponUpgrade.cost )
					weaponUpgrade.index = file.storeDataArray.len()

					file.storeData[ weaponUpgrade.ref ] <- weaponUpgrade
					file.storeDataArray.append( weaponUpgrade )
				}
			}
		}
		else
		{
			Warning( "Arenas_InitWeaponUpgradeData - Error reading arenas_weapon_upgrades datatable. Expected weaponRef!" )
		}
	}
}

int function CompareWeaponCost( string a, string b )
{
	if( !(a in file.storeData) || !(b in file.storeData) )
		return 0

	if( file.storeData[ a ].cost > file.storeData[ b ].cost )
		return 1
	else if( file.storeData[ a ].cost < file.storeData[ b ].cost )
		return -1

	return 0
}

const asset ARENAS_WEAPON_TAB_DATATABLE = $"datatable/arenas/arenas_weapon_tabs.rpak"
const asset DEV_ARENAS_WEAPON_TAB_DATATABLE = $"datatable/arenas/dev_weapon_tabs.rpak"

void function Arenas_InitWeaponTabs( bool useDevWeaponTabs )
{
	file.weaponTabs.clear()
	file.devWeaponIcons.clear()

	asset weaponTabDataTable = useDevWeaponTabs ? DEV_ARENAS_WEAPON_TAB_DATATABLE : ARENAS_WEAPON_TAB_DATATABLE
	var dataTable    	= GetDataTable( weaponTabDataTable )
	int numRows      	= GetDatatableRowCount( dataTable )

	int col_tab         = GetDataTableColumnByName( dataTable, "weaponTab" )
	int col_weapon      = GetDataTableColumnByName( dataTable, "weaponRef" )
	int col_icon        = useDevWeaponTabs ? GetDataTableColumnByName( dataTable, "icon" ) : -1

	ArenasWeaponTab currentTab
	array<string> weapons
	for( int i = 0; i < numRows; ++i )
	{
		string tabRef = strip( GetDataTableString( dataTable, i, col_tab ) )
		if( tabRef != "" && tabRef.find( "!!data excluded!!" ) == -1 )
		{
			if( currentTab.name != "" && weapons.len() > 0 )
			{
				currentTab.weaponRefs = clone weapons
				currentTab.weaponRefs.sort( CompareWeaponCost )
				file.weaponTabs.append( clone currentTab )
			}

			weapons.clear()
			currentTab.name = tabRef
		}
		else if( currentTab.name != "" )
		{
			string weaponRef = strip( GetDataTableString( dataTable, i, col_weapon ) ).tolower()
			if( weaponRef.find( "!!data excluded!!" ) != -1 )
				continue

			if ( useDevWeaponTabs )
			{
				asset icon = GetDataTableAsset( dataTable, i, col_icon )
				if ( icon != $"" )
					file.devWeaponIcons[ weaponRef ] <- icon
			}

			if( !weapons.contains( weaponRef ) )
				weapons.append( weaponRef )
			else
				Warning( "Arenas_InitWeaponTabs - Error reading arenas_weapon_tabs datatable. Weapon tab already contains ref: %s", weaponRef )
		}
		else
		{
			Warning( "Arenas_InitWeaponTabs - Error reading arenas_weapon_tabs datatable. Expected new tab!" )
		}
	}

	if( currentTab.name != "" && weapons.len() > 0 )
	{
		currentTab.weaponRefs = clone weapons
		currentTab.weaponRefs.sort( CompareWeaponCost )
		file.weaponTabs.append( clone currentTab )
	}

	// Only the burst RE-45 is a separate purchase. Pairs upgrade on their base card.
	foreach ( ArenasWeaponTab tab in file.weaponTabs )
		if ( ARENAS_RETAIL_FUSION in file.storeData && tab.weaponRefs.contains( "mp_weapon_autopistol" )
			&& !tab.weaponRefs.contains( ARENAS_RETAIL_FUSION )
			&& tab.weaponRefs.len() < GetAvailableWeaponColumns() * GetAvailableWeaponRows() )
			tab.weaponRefs.append( ARENAS_RETAIL_FUSION )

	// Playlist overrides belong to the real Arenas shop.  The dev browser uses
	// its own sdk_testing catalog verbatim so testing playlists cannot regroup it.
	if ( !useDevWeaponTabs )
	{
		if ( "mp_weapon_arenas_car" in file.storeData )
			foreach ( ArenasWeaponTab tab in file.weaponTabs )
			{
				int donorIndex = -1
				for ( int index = 0; index < tab.weaponRefs.len(); ++index )
					if ( tab.weaponRefs[index] == "mp_weapon_r97" )
						donorIndex = index
				if ( donorIndex < 0 || tab.weaponRefs.contains( "mp_weapon_arenas_car" ) )
					continue
				if ( tab.weaponRefs.len() < GetAvailableWeaponColumns() * GetAvailableWeaponRows() )
					tab.weaponRefs.insert( donorIndex + 1, "mp_weapon_arenas_car" )
				break
			}
		const string ARENAS_NO_TAB_OVERRIDE = "no_override"

		for( int i = 0; i < ARENAS_MAX_WEAPON_TABS; ++i )
		{
			string tabOverride = GetCurrentPlaylistVarString( "arenas_weapon_tab_" + i + "_override", ARENAS_NO_TAB_OVERRIDE )
			if( tabOverride == ARENAS_NO_TAB_OVERRIDE )
				continue

			array<string> weaponRefs = split( tabOverride, " " )
			if( weaponRefs.len() == 0 )
			{
				currentTab.name = ""
			}
			else
			{
				currentTab.name = weaponRefs[ 0 ]
				weaponRefs.fastremove( 0 )
			}

			currentTab.weaponRefs = clone weaponRefs

			if( file.weaponTabs.len() > i )
				file.weaponTabs[ i ] = clone currentTab
			else
				file.weaponTabs.append( clone currentTab )
		}
	}

	//
	for( int i = file.weaponTabs.len() - 1; i >= 0; --i )
	{
		if( file.weaponTabs[ i ].name == "" || file.weaponTabs[ i ].weaponRefs.len() == 0 )
			file.weaponTabs.fastremove( i )
	}
}
#endif // CLIENT - DataTable init functions

bool function IsAvailableWeapon( entity player, string weaponRef )
{
	if( !SURVIVAL_Loot_IsRefValid( weaponRef ) )
		return false

	LootData lootData = SURVIVAL_Loot_GetLootDataByRef( weaponRef )
	return lootData.lootType == eLootType.MAINWEAPON
}

bool function IsGoldUtilityItem( ArenasStoreItem item )
{
	return item.mod != "" || item.passive != -1
}

ArenasStoreItem function GetStoreDataByIndex( int index )
{
	return file.storeDataArray[ index ]
}

#if(CLIENT)
asset function DEV_Arenas_GetWeaponIcon( string weaponRef, asset fallbackIcon )
{
	if ( file.devPreviewMode && weaponRef in file.devWeaponIcons )
		return file.devWeaponIcons[ weaponRef ]

	return fallbackIcon
}

void function OnUnlockedItemChanged( entity player )
{

}

void function OnCurrentCashChanged( entity player )
{
	int cash = player.GetPlayerNetInt( "arenas_current_cash" )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] OnCurrentCashChanged - cash:", cash, "weapons:", SURVIVAL_GetPrimaryWeapons( player ).len() )
	#endif
	if( cash <= 0 && SURVIVAL_GetPrimaryWeapons( player ).len() >= 2 )
		RunUIScript( "ClientToUI_Arenas_CloseBuyMenu" )
	else
		RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
}

bool function IsStoreIndexSelected( entity player, int index )
{
	foreach( selectedIndex in file.selectedItems )
	{
		if( selectedIndex == index )
			return true
	}

	return false
}

int function Arenas_GetShopButtonIndex( entity player, string entVar )
{
	if( player == null )
		return -1

	if ( file.devPreviewMode && entVar.find( "arenas_player_weapon" ) == -1 && entVar.find( "arenas_available_weapon_" ) == -1 )
		return -1

	int result = -1
	string branch = "unknown"

	if( entVar.find( "arenas_player_weapon" ) != -1 )
	{
		branch = "player_weapon"
		result = GetPlayerWeapon( player, entVar )
	}
	else if( entVar.find( "arenas_player_tactical" ) != -1 )
	{
		branch = "player_tactical"
		result = GetGlobalNetIntSafe( "arenas_available_equipment_1" )
	}
	else if( entVar.find( "arenas_player_ultimate" ) != -1 )
	{
		branch = "player_ultimate"
		result = GetGlobalNetIntSafe( "arenas_available_equipment_2" )
	}
	else if ( entVar.find( "arenas_available_weapon_" ) != -1 )
	{
		branch = "weapon_grid"
		result = GetWeaponButtonIdx( player, entVar )
	}
	else
	{
		branch = "equipment_netvar"
		result = GetGlobalNetIntSafe( entVar )
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] GetShopButtonIndex entVar:", entVar, "branch:", branch, "result:", result )
	#endif
	return result
}

int function GetPlayerWeapon( entity player, string entVar )
{
	if( player == null )
		return -1

	int weaponIndex = -1
	if( entVar.find( "weapon_0" ) != -1 )
		weaponIndex = 0
	else if( entVar.find( "weapon_1" ) != -1 )
		weaponIndex = 1

	if( weaponIndex == -1 )
		return -1

	entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + weaponIndex )
	if( IsValid( weapon ) )
	{
		string weaponRef = GetNextUpgradedWeaponRef( Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapon ) ) )
		if( weaponRef in file.storeData )
			return file.storeData[ weaponRef ].index
	}

	return -1
}

void function UICallback_Arenas_BindWeaponTab( var button )
{
	if ( IsLobby() )
		return

	entity player = GetLocalClientPlayer()

	Hud_ClearToolTipData( button )
	Hud_SetVisible( button, false )

	var rui = Hud_GetRui( button )

	string entVar = Hud_GetScriptID( button )
	string weaponTab = "arenas_weapon_tab_"

	int tabIndex = int( entVar.slice( weaponTab.len() ) )
	Hud_SetSelected( button, tabIndex == file.selectedTab )

	if( tabIndex < file.weaponTabs.len() )
	{
		Hud_SetVisible( button, true )
		RuiSetString( rui, "tabName", Localize( file.weaponTabs[ tabIndex ].name ) )

		bool isOuterLeft = tabIndex == 0
		bool isOuterRight = tabIndex == file.weaponTabs.len() - 1
		RuiSetBool( rui, "outer", isOuterLeft || isOuterRight )
		RuiSetBool( rui, "flip", isOuterRight )
	}
}

ArenasStoreItem ornull function GetWeaponDataForButtonIndex( entity player, int searchIdx )
{
	if ( file.weaponTabs.len() == 0 || file.selectedTab >= file.weaponTabs.len() )
		return null

	array<string> weaponsInTab = file.weaponTabs[ file.selectedTab ].weaponRefs

	if ( weaponsInTab.len() <= searchIdx )
		return null

	// The dev weapon browser always shows the base weapon.  Do not advance a
	// tile to its next Arena upgrade just because the player is already holding
	// that gun.
	if ( file.devPreviewMode )
	{
		string baseRef = weaponsInTab[ searchIdx ]
		if ( baseRef in file.storeData )
			return file.storeData[ baseRef ]
		return null
	}

	array<entity> weapons
	array<string> baseWeaponRefs = [ "", "" ]
	weapons.append( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) )
	weapons.append( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 ) )

	for( int i = 0; i < weapons.len(); ++i )
	{
		if( IsValid( weapons[ i ] ) )
			baseWeaponRefs[i] = Arenas_GetWeaponFamily( weapons[ i ].GetWeaponClassName() )
	}

	// Build map of base weapon -> highest selected tier from buy phase selections.
	// During buy phase, player has no physical weapons; selections track purchases.
	table<string, string> selectedHighestByBase
	foreach( selectedIdx in file.selectedItems )
	{
		if( selectedIdx >= file.storeDataArray.len() )
			continue
		ArenasStoreItem selectedItem = file.storeDataArray[ selectedIdx ]
		if( !SURVIVAL_Loot_IsRefValid( selectedItem.ref ) )
			continue
		LootData selData = SURVIVAL_Loot_GetLootDataByRef( selectedItem.ref )
		if( selData.lootType != eLootType.MAINWEAPON )
			continue
		string selBase = Arenas_GetWeaponFamily( selectedItem.ref )
		if ( !(selBase in selectedHighestByBase) || Arenas_GetShopWeaponTier( selectedItem.ref ) >= Arenas_GetShopWeaponTier( selectedHighestByBase[selBase] ) )
			selectedHighestByBase[selBase] <- selectedItem.ref
	}

	array<ArenasStoreItem> items
	foreach ( ref in weaponsInTab )
	{
		if( !(ref in file.storeData) )
			continue

		ArenasStoreItem item = file.storeData[ ref ]

		// Immediate granting keeps a physical weapon in the player's slot during
		// the buy phase, but this older engine can classify a white locked set as
		// the maximum tier. The ordered purchase chain is authoritative while the
		// menu is open, so use it before consulting the replicated weapon entity.
		bool foundPurchase = false
		if( ref in selectedHighestByBase )
		{
			string highestRef = selectedHighestByBase[ref]
			string nextRef = GetNextUpgradedWeaponRef( highestRef )
			if( nextRef in file.storeData )
				item = file.storeData[ nextRef ]
			foundPurchase = true
		}

		// Fall back to the physical weapon outside the active purchase chain.
		if ( !foundPurchase )
		{
			for ( int i=0; i<baseWeaponRefs.len(); i++ )
			{
				if ( baseWeaponRefs[i] == ref )
				{
					string newRef = GetNextUpgradedWeaponRef( Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapons[ i ] ) ) )
					if( newRef in file.storeData )
						item = file.storeData[ newRef ]
					break
				}
			}
		}

		items.append( item )
	}

	if( items.len() <= searchIdx )
		return null

	return items[ searchIdx ]
}

int function GetWeaponButtonIdx( entity player, string entVar )
{
	int idx = -1

	if ( entVar.find( "arenas_available_weapon_" ) != -1 )
	{
		string subStr = entVar.slice( ( "arenas_available_weapon_" ).len(), entVar.len() )

		array<string> tokens = split( subStr, "_" )
		int row = int( tokens[0] )
		int col = int( tokens[1] )
		int searchIdx = (row * GetAvailableWeaponColumns()) + col

		ArenasStoreItem ornull item = GetWeaponDataForButtonIndex( player, searchIdx )
		if ( item != null )
		{
			expect ArenasStoreItem( item )
			idx = item.index
		}
	}

	return idx
}

void function UICallback_Arenas_BindWeaponButton( var button )
{
	if ( IsLobby() )
		return

	entity player = GetLocalClientPlayer()

	Hud_ClearToolTipData( button )
	Hud_SetSelected( button, false )

	var rui = Hud_GetRui( button )

	string entVar = Hud_GetScriptID( button )

	int idx = Arenas_GetShopButtonIndex( player, entVar )

	_Arenas_BindWeaponButton( player, button, rui, idx, entVar )
}

void function _Arenas_BindWeaponButton( entity player, var button, var rui, int idx, string entVar )
{
	RuiSetString( rui, "weaponName", "" )
	RuiSetBool( rui, "wasOwned", false )
	Arenas_SetShopImage( rui, "iconImage", $"" )
	Arenas_SetShopImage( rui, "ammoTypeImage", $"" )
	RuiSetInt( rui, "lootTier", 0 )
	RuiSetInt( rui, "cost", -1 )
	RuiSetInt( rui, "sellPrice", -1 )
	RuiSetBool( rui, "hasPreReq", true )
	RuiSetBool( rui, "isLockedSet", false )
	RuiSetBool( rui, "isPlayerLoadoutButton", entVar.find( "player" ) != -1 )
	RuiSetBool( rui, "barrelAllowed", false )
	RuiSetBool( rui, "magAllowed", false )
	RuiSetBool( rui, "sightAllowed", false )
	RuiSetBool( rui, "gripAllowed", false )
	RuiSetBool( rui, "hopupAllowed", false )
	RuiSetBool( rui, "hopupMultiAAllowed", false )
	RuiSetBool( rui, "hopupMultiBAllowed", false )

	if ( button != null )
	{
		Hud_SetWidth( button, Hud_GetBaseWidth( button ) )
		Hud_SetVisible( button, true )
		Hud_SetLocked( button, true )
	}

	if ( idx == -1 )
	{
		if ( button != null && file.devPreviewMode )
		{
			Hud_SetVisible( button, false )
			RuiSetFloat( rui, "baseAlpha", 0.0 )
		}
		return
	}

	RuiSetFloat( rui, "baseAlpha", 1.0 )

	ArenasStoreItem item = GetStoreDataByIndex( idx )

	bool owned = false
	bool selected = false
	bool hasPreReq = true
	bool canAfford = true
	bool wasOwned = false

	string prevRef = GetPrevUpgradedWeaponRef( item.lootOrPerkRef )

	if ( player != null )
	{
		if( entVar.find( "weapon" ) != -1 )
		{
			for( int i = 0; i < 2; ++i )
			{
				entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + i )
				if( IsValid( weapon ) )
				{
					string weaponRef = Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapon ) )
					if( weapon.HasMod( WEAPON_LOCKEDSET_MOD_GOLD ) )
						weaponRef = GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET

					if( item.ref == weaponRef )
					{
						owned = true
						break
					}
				}
			}

			// Also check buy phase selections (weapons purchased but not yet granted)
			if( !owned && IsStoreIndexSelected( player, item.index ) )
				owned = true

			if( owned && GetNextUpgradedWeaponRef( item.lootOrPerkRef ) == item.lootOrPerkRef )
				prevRef = item.lootOrPerkRef

			if( prevRef in file.storeData && IsStoreIndexSelected( player, file.storeData[ prevRef ].index ) )
				selected = true
		}

		hasPreReq = DoesPlayerHavePreReq( player, item.ref, entVar )
		canAfford = CanPlayerAfford( player, item.ref )
		wasOwned = owned
	}

	if ( file.devPreviewMode )
	{
		hasPreReq = true
		canAfford = true
		wasOwned = false
		selected = false
	}

	RuiSetBool( rui, "hasPreReq", hasPreReq )
	RuiSetBool( rui, "canAfford", canAfford )
	RuiSetBool( rui, "wasOwned", wasOwned )
	RuiSetInt( rui, "cost", file.devPreviewMode ? -1 : GetArenasStoreItemCost( player, item.ref ) )

	if( selected )
		RuiSetInt( rui, "sellPrice", GetArenasStoreItemCost( player, prevRef ) )

	Arenas_SetShopImage( rui, "iconImage", DEV_Arenas_GetWeaponIcon( item.ref, item.icon ) )
	RuiSetBool( rui, "arenasAkimboUpgrade", false )

	if ( SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( item.lootOrPerkRef )
		LootData prevData = SURVIVAL_Loot_GetLootDataByRef( prevRef )
		bool offersAkimbo = Arenas_IsAkimboUpgradeRef( item.lootOrPerkRef ) && !wasOwned && !file.devPreviewMode
		RuiSetBool( rui, "arenasAkimboUpgrade", offersAkimbo )
		// The S9 card subtracts one from an unowned upgrade's input tier.
		// Akimbo is step4 after purple3, while its actual loot rarity stays3.
		int cardTier = offersAkimbo ? Arenas_GetShopWeaponTier( item.lootOrPerkRef ) : data.tier
		RuiSetInt( rui, "lootTier", (WeaponLootRefIsLockedSet( item.lootOrPerkRef ) || Arenas_IsAkimboUpgradeRef( item.lootOrPerkRef )) ? cardTier : 0 )
		RuiSetBool( rui, "isLockedSet", WeaponLootRefIsLockedSet( item.lootOrPerkRef ) || Arenas_IsAkimboUpgradeRef( item.lootOrPerkRef ) )

		if ( data.lootType == eLootType.MAINWEAPON )
		{
			LootData baseWeaponData = SURVIVAL_Loot_GetLootDataByRef( data.baseWeapon )
			string ammoType = GetWeaponAmmoType( data.baseWeapon )
			if ( GetWeaponInfoFileKeyField_GlobalBool( data.baseWeapon, "uses_ammo_pool" ) )
			{
				LootData ammoData = SURVIVAL_Loot_GetLootDataByRef( ammoType )
				Arenas_SetShopImage( rui, "ammoTypeImage", ammoData.hudIcon )
			}

			LootData cardData = offersAkimbo ? prevData : data
			RuiSetString( rui, "weaponName", cardData.pickupString )
			if ( offersAkimbo )
				Arenas_SetShopImage( rui, "iconImage", DEV_Arenas_GetWeaponIcon( cardData.ref, cardData.hudIcon ) )

			RuiSetBool( rui, "barrelAllowed", false )
			RuiSetBool( rui, "magAllowed", false )
			RuiSetBool( rui, "sightAllowed", false )
			RuiSetBool( rui, "gripAllowed", false )
			RuiSetBool( rui, "hopupAllowed", false )
			RuiSetBool( rui, "hopupMultiAAllowed", false )
			RuiSetBool( rui, "hopupMultiBAllowed", false )

			// The dev browser chooses an entire preset in the next screen, so the
			// empty attachment slots under every weapon card are visual noise.
			if ( !file.devPreviewMode )
			{
				array<string> presetMods
				if ( item.lootOrPerkRef in file.weaponUpgrades )
					presetMods = file.weaponUpgrades[item.lootOrPerkRef]
				array<string> attachmentPoints = Arenas_GetWeaponAttachmentPoints( item.lootOrPerkRef, presetMods )
				for ( int i = 0; i < attachmentPoints.len(); ++i )
				{
					string attachment = attachmentPoints[i]
					if( attachment == "hopupMulti_a" )
						attachment = "hopupMultiA"
					else if( attachment == "hopupMulti_b" )
						attachment = "hopupMultiB"

					RuiSetBool( rui, attachment + "Allowed", true )
					RuiSetBool( rui, attachment + "Empty", true )
					RuiSetBool( rui, attachment + "UpgradeEmpty", true )
					RuiSetInt( rui, attachment + "Slot", i )

					string attachmentStyle = GetAttachmentPointStyle( attachmentPoints[i], baseWeaponData.ref )
					if ( attachmentStyle in emptyAttachmentSlotImages )
					{
						Arenas_SetShopImage( rui, attachment + "Icon", emptyAttachmentSlotImages[attachmentStyle] )
						Arenas_SetShopImage( rui, attachment + "UpgradeIcon", emptyAttachmentSlotImages[attachmentStyle] )
					}
				}
			}

			if( prevRef in file.weaponUpgrades )
			{
				array<string> upgrades = file.weaponUpgrades[ prevRef ]
				int attachIndex = 0
				for( int i = 0; i < upgrades.len(); ++i )
				{
					if( !SURVIVAL_Loot_IsRefValid( upgrades[i] ) )
						continue

					LootData lootData  = SURVIVAL_Loot_GetLootDataByRef( upgrades[i] )
					string attachStyle = Arenas_GetAttachmentPoint( prevRef, upgrades[i] )

					if( attachStyle == "hopupMulti_a" )
						attachStyle = "hopupMultiA"
					else if( attachStyle == "hopupMulti_b" )
						attachStyle = "hopupMultiB"

					if( attachStyle == "" )
						continue

					RuiSetBool( rui, attachStyle + "Empty", false )
					Arenas_SetShopImage( rui, attachStyle + "Icon", lootData.hudIcon )

					attachIndex++
				}
			}

			if( item.lootOrPerkRef in file.weaponUpgrades )
			{
				array<string> upgrades = file.weaponUpgrades[ item.lootOrPerkRef ]
				int attachIndex = 0
				for( int i = 0; i < upgrades.len(); ++i )
				{
					if( !SURVIVAL_Loot_IsRefValid( upgrades[i] ) )
						continue

					LootData lootData  = SURVIVAL_Loot_GetLootDataByRef( upgrades[i] )
					string attachStyle = Arenas_GetAttachmentPoint( item.lootOrPerkRef, upgrades[i] )

					if( attachStyle == "hopupMulti_a" )
						attachStyle = "hopupMultiA"
					else if( attachStyle == "hopupMulti_b" )
						attachStyle = "hopupMultiB"

					if( attachStyle == "" )
						continue

					Arenas_SetShopImage( rui, attachStyle + "UpgradeIcon", lootData.hudIcon )
					RuiSetBool( rui, attachStyle + "UpgradeEmpty", false )

					attachIndex++
				}
			}
		}
	}
	else if ( file.devPreviewMode && item.ref == "mp_weapon_p2011" )
	{
		RuiSetString( rui, "weaponName", item.name )
	}

	if ( button != null )
	{
		bool locked = false
		if( player != null && !file.devPreviewMode )
		{
			if( IsStoreIndexSelected( player, item.index ) )
				selected = true

			if( IsAvailableWeapon( player, item.ref ) )
			{
				if( IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ) ) && IsValid( player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 ) ) )
					locked = !selected

				if( !hasPreReq || (wasOwned && !selected ) )
					locked = true
			}
		}

		Hud_SetSelected( button, selected )
		Hud_SetLocked( button, locked )
	}
}

void function UICallback_DEV_Arenas_BindWeaponModButton( var button, string weaponClass, string lockedSetMod, string preferredOpticArg )
{
	var rui = Hud_GetRui( button )

	RuiSetBool( rui, "isLockedSet", false )
	RuiSetBool( rui, "barrelAllowed", false )
	RuiSetBool( rui, "magAllowed", false )
	RuiSetBool( rui, "sightAllowed", false )
	RuiSetBool( rui, "gripAllowed", false )
	RuiSetBool( rui, "hopupAllowed", false )
	RuiSetBool( rui, "hopupMultiAAllowed", false )
	RuiSetBool( rui, "hopupMultiBAllowed", false )

	string weaponDataRef = lockedSetMod == "" ? weaponClass : weaponClass + "_" + lockedSetMod
	if ( !SURVIVAL_Loot_IsRefValid( weaponDataRef ) || !SURVIVAL_Loot_IsRefValid( weaponClass ) )
		return

	LootData weaponData = SURVIVAL_Loot_GetLootDataByRef( weaponDataRef )
	LootData baseWeaponData = SURVIVAL_Loot_GetLootDataByRef( weaponClass )
	array<string> previewMods = Arenas_GetResolvedWeaponSetMods( weaponDataRef )
	array<string> attachmentPoints = Arenas_GetWeaponAttachmentPoints( weaponDataRef, previewMods )

	for( int i = 0; i < attachmentPoints.len(); ++i )
	{
		string attachment = attachmentPoints[i]
		if( attachment == "hopupMulti_a" )
			attachment = "hopupMultiA"
		else if( attachment == "hopupMulti_b" )
			attachment = "hopupMultiB"

		RuiSetBool( rui, attachment + "Allowed", true )
		RuiSetBool( rui, attachment + "Empty", true )
		RuiSetBool( rui, attachment + "UpgradeEmpty", true )
		RuiSetInt( rui, attachment + "Slot", i )

		string attachmentStyle = GetAttachmentPointStyle( attachmentPoints[i], baseWeaponData.ref )
		if ( attachmentStyle in emptyAttachmentSlotImages )
		{
			Arenas_SetShopImage( rui, attachment + "Icon", emptyAttachmentSlotImages[attachmentStyle] )
			Arenas_SetShopImage( rui, attachment + "UpgradeIcon", emptyAttachmentSlotImages[attachmentStyle] )
		}
	}

	foreach ( attachmentRef in previewMods )
	{
		if ( !SURVIVAL_Loot_IsRefValid( attachmentRef ) )
			continue

		string attachStyle = Arenas_GetAttachmentPoint( weaponDataRef, attachmentRef )
		if( attachStyle == "hopupMulti_a" )
			attachStyle = "hopupMultiA"
		else if( attachStyle == "hopupMulti_b" )
			attachStyle = "hopupMultiB"

		if ( attachStyle == "" )
			continue

		LootData attachmentData = SURVIVAL_Loot_GetLootDataByRef( attachmentRef )
		Arenas_SetShopImage( rui, attachStyle + "Icon", attachmentData.hudIcon )
		Arenas_SetShopImage( rui, attachStyle + "UpgradeIcon", attachmentData.hudIcon )
		RuiSetBool( rui, attachStyle + "Empty", false )
		RuiSetBool( rui, attachStyle + "UpgradeEmpty", false )
	}

	if ( preferredOpticArg == "__keep__" )
		return

	string sightSlot = ""
	string sightStyle = ""
	for ( int i = 0; i < baseWeaponData.supportedAttachments.len(); ++i )
	{
		// The style describes which empty-slot artwork to draw; it is not a
		// reliable attachment-point identifier. Some pistol magazines use a
		// sight-shaped style and caused the selected optic to replace slot 0.
		if ( baseWeaponData.supportedAttachments[i] != "sight" )
			continue

		sightSlot = "sight"
		sightStyle = GetAttachmentPointStyle( sightSlot, baseWeaponData.ref )
		break
	}

	if ( sightSlot == "" )
		return

	if ( preferredOpticArg == "__none__" )
	{
		Arenas_SetShopImage( rui, sightSlot + "Icon", emptyAttachmentSlotImages[sightStyle] )
		Arenas_SetShopImage( rui, sightSlot + "UpgradeIcon", emptyAttachmentSlotImages[sightStyle] )
		RuiSetBool( rui, sightSlot + "Empty", true )
		RuiSetBool( rui, sightSlot + "UpgradeEmpty", true )
		return
	}

	if ( !SURVIVAL_Loot_IsRefValid( preferredOpticArg ) || !CanAttachToWeapon( preferredOpticArg, weaponClass ) )
		return

	LootData preferredOpticData = SURVIVAL_Loot_GetLootDataByRef( preferredOpticArg )
	if ( !CanAttachmentEquipToAttachPoint( preferredOpticData.ref, "sight" ) )
		return

	Arenas_SetShopImage( rui, sightSlot + "Icon", preferredOpticData.hudIcon )
	Arenas_SetShopImage( rui, sightSlot + "UpgradeIcon", preferredOpticData.hudIcon )
	RuiSetBool( rui, sightSlot + "Empty", false )
	RuiSetBool( rui, sightSlot + "UpgradeEmpty", false )
}

void function UICallback_DEV_Arenas_OpenOpticSelector( int storeItemIndex )
{
	if ( !file.devPreviewMode || storeItemIndex < 0 || storeItemIndex >= file.storeDataArray.len() )
		return

	ArenasStoreItem item = GetStoreDataByIndex( storeItemIndex )
	if ( !SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
		return

	array<string> optics = GetAvailableOptics( storeItemIndex )
	if ( optics.len() <= 1 )
		return

	LootData weaponData = SURVIVAL_Loot_GetLootDataByRef( item.lootOrPerkRef )
	string baseWeaponClass = weaponData.baseWeapon != "" ? weaponData.baseWeapon : weaponData.ref
	int currentOpticLootIndex = -1
	entity player = GetLocalClientPlayer()

	for ( int slot = 0; slot < 2; ++slot )
	{
		entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + slot )
		if ( !IsValid( weapon ) || Arenas_GetWeaponFamily( weapon.GetWeaponClassName() ) != Arenas_GetWeaponFamily( baseWeaponClass ) )
			continue

		foreach ( string mod in weapon.GetMods() )
		{
			if ( !SURVIVAL_Loot_IsRefValid( mod ) )
				continue

			LootData modData = SURVIVAL_Loot_GetLootDataByRef( mod )
			if ( CanAttachmentEquipToAttachPoint( modData.ref, "sight" ) )
			{
				currentOpticLootIndex = modData.index
				break
			}
		}
		break
	}

	file.selectedWeaponForOptic = storeItemIndex
	RunUIScript( "ClientToUI_Arenas_OpenSelectOpticDialog", currentOpticLootIndex, minint( optics.len(), 8 ) )
}

array<string> function GetAvailableOptics( int index, bool unlockedOnly = false )
{
	array<string> availableOptics = [ "" ]
	if ( index == -1 )
		return availableOptics

	ArenasStoreItem weaponItem = GetStoreDataByIndex( index )
	if ( !SURVIVAL_Loot_IsRefValid( weaponItem.ref ) )
		return availableOptics

	string baseWeapon = Arenas_GetWeaponFamily( weaponItem.ref )

	array<string> suffixes = [ "", WEAPON_LOCKEDSET_SUFFIX_WHITESET, WEAPON_LOCKEDSET_SUFFIX_BLUESET, WEAPON_LOCKEDSET_SUFFIX_PURPLESET ]
	foreach ( suffix in suffixes )
	{
		string weaponRef = baseWeapon + suffix
		if ( weaponRef in file.weaponOptics )
		{
			foreach ( string optic in file.weaponOptics[weaponRef] )
			{
				if ( !availableOptics.contains( optic ) && CanAttachToWeapon( optic, baseWeapon ) && CanAttachmentEquipToAttachPoint( optic, "sight" ) )
					availableOptics.append( optic )
			}
		}

		if ( unlockedOnly && weaponItem.ref == weaponRef )
			break
	}

	return availableOptics
}

//
void function SetPreferredOptic( string itemRef )
{
	if( !IsAvailableWeapon( GetLocalClientPlayer(), itemRef ) )
		return

	string optic = ""
	for ( int i = 0; i < file.weaponUpgrades[ itemRef ].len(); ++i )
	{
		if ( !SURVIVAL_Loot_IsRefValid( file.weaponUpgrades[ itemRef ][i] ) )
			continue

		LootData attachData = SURVIVAL_Loot_GetLootDataByRef( file.weaponUpgrades[ itemRef ][i] )
		if ( CanAttachmentEquipToAttachPoint( attachData.ref, "sight" ) )
		{
			optic = file.weaponUpgrades[ itemRef ][i]
			break
		}
	}

	int opticIndex = -1
	if( optic != "" && SURVIVAL_Loot_IsRefValid( optic ) )
	{
		LootData newOpticData = SURVIVAL_Loot_GetLootDataByRef( optic )
		opticIndex = newOpticData.index
	}

	LootData weaponData = SURVIVAL_Loot_GetLootDataByRef( itemRef )
	GetLocalClientPlayer().ClientCommand( "Arenas_SetOptic " + weaponData.index + " " + opticIndex )
}

void function UICallback_Arenas_BindOpticSlotButton( var button )
{
	if ( IsLobby() )
		return

	if ( file.selectedWeaponForOptic == -1 )
		return

	var rui        = Hud_GetRui( button )
	int opticIndex = int(Hud_GetScriptID( button ))

	array<string> optics = GetAvailableOptics( file.selectedWeaponForOptic )

	if ( opticIndex >= optics.len() )
	{
		RuiSetFloat( rui, "baseAlpha", 0.0 )
		return
	}

	// The dev browser is an unrestricted loadout tool.  Normal Arenas still
	// limits optics to the currently purchased weapon tier.
	array<string> unlockedOptics
	if ( file.devPreviewMode )
		unlockedOptics = clone optics
	else
		unlockedOptics = GetAvailableOptics( file.selectedWeaponForOptic, true )

	bool hasPreReq = opticIndex < unlockedOptics.len()
	Hud_SetLocked( button, !hasPreReq )

	if( SURVIVAL_Loot_IsRefValid( optics[opticIndex] ) )
	{
	LootData data = SURVIVAL_Loot_GetLootDataByRef( optics[opticIndex] )
	Arenas_SetShopImage( rui, "iconImage", data.hudIcon )
	RuiSetInt( rui, "tier", data.tier )
	}
	else
	{
		Arenas_SetShopImage( rui, "iconImage", $"rui/pilot_loadout/mods/empty_sight" )
		RuiSetInt( rui, "tier", 0 )
	}

	RuiSetFloat( rui, "baseAlpha", 1.0 )
	RuiSetBool( rui, "hasPreReq", hasPreReq )
}

void function UICallback_Arenas_BindBuyButton( var button )
{
	if ( IsLobby() )
		return

	entity player = GetLocalClientPlayer()

	Hud_ClearToolTipData( button )
	Hud_SetSelected( button, false )
	Hud_SetVisible( button, false )

	var rui = Hud_GetRui( button )

	string entVar = Hud_GetScriptID( button )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] BindBuyButton - scriptID:", entVar, "storeDataArray.len:", file.storeDataArray.len() )
	#endif

	int idx = Arenas_GetShopButtonIndex( player, entVar )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] BindBuyButton - idx:", idx, "for:", entVar )
	#endif
	_Arenas_BindBuyButtonV2( player, button, rui, idx, entVar )
}

void function _Arenas_BindBuyButtonV2( entity player, var button, var rui, int idx, string entVar )
{
	RuiSetString( rui, "weaponName", "" )
	RuiSetBool( rui, "wasOwned", false )
	Arenas_SetShopImage( rui, "iconImage", $"" )
	Arenas_SetShopImage( rui, "ammoTypeImage", $"" )
	RuiSetInt( rui, "lootTier", 0 )
	RuiSetInt( rui, "count", 0 )
	RuiSetInt( rui, "cost", -1 )
	RuiSetBool( rui, "hasPreReq", true )
	RuiSetBool( rui, "isLockedSet", false )
	RuiSetBool( rui, "isPlayerLoadoutButton", entVar.find( "player" ) != -1 )

	if ( idx == -1 )
		return

	if ( button != null )
	{
		Hud_SetWidth( button, Hud_GetBaseWidth( button ) )
		Hud_SetVisible( button, true )
	}

	ArenasStoreItem item = GetStoreDataByIndex( idx )

	bool owned = false
	bool selected = false
	bool hasPreReq = true
	bool canAfford = true
	bool wasOwned = false
	bool ownsMaxItems = false

	if ( player != null )
	{
		if( item.passive != -1 && player.HasPassive( item.passive ) )
		{
			owned = true
		}
		else if ( item.ref == "tactical_upgrade" || item.ref == "arenas_full_ultimate" )
		{
			int slot = OFFHAND_TACTICAL
			switch ( item.ref )
			{
				case "tactical_upgrade":
					slot = OFFHAND_TACTICAL
					entity ability = player.GetOffhandWeapon( slot )
					if ( IsValid( ability ) )
						owned = ability.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) == ability.GetWeaponPrimaryAmmoCountMax( AMMOSOURCE_STOCKPILE )
					break
				case "arenas_full_ultimate":
					slot = OFFHAND_ULTIMATE
					entity ability = player.GetOffhandWeapon( slot )
					if ( IsValid( ability ) )
						owned = ability.GetWeaponPrimaryClipCount() == ability.GetWeaponPrimaryClipCountMax()
					break
			}

		}
		else if ( item.ref == "buy_passive" )
		{
			owned = PlayerHasCharacterPassive( player )
		}

		hasPreReq = DoesPlayerHavePreReq( player, item.ref, entVar )
		canAfford = CanPlayerAfford( player, item.ref )
		wasOwned = owned
	}

	RuiSetBool( rui, "hasPreReq", hasPreReq )
	RuiSetBool( rui, "canAfford", canAfford )
	RuiSetBool( rui, "wasOwned", wasOwned )
	RuiSetBool( rui, "ownsMaxItems", ownsMaxItems )
	RuiSetInt( rui, "cost", GetArenasStoreItemCost( player, item.ref ) )

	if ( item.ref == "arenas_full_ultimate" )
	{
		RuiSetInt( rui, "stock", player.GetPlayerNetInt( "ultimateCooldown" ) )

		RuiSetBool( rui, "hasPreReq", hasPreReq && ( player.GetPlayerNetInt( "ultimateCooldown" ) <= 0 || owned ) )
	}

	_Arenas_BindBuyButtonV2_PopulateInfoOnly( player, button, rui, idx )

	if ( button != null )
	{
		bool locked = !Arenas_AreAbilitiesEnabled() && item.category == "skills"
		if ( player != null && item.ref == "arenas_full_ultimate" && !CharacterClass_HasUltimateAbility( LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() ) ) )
			locked = true
		if( player != null )
		{
			if( IsStoreIndexSelected( player, item.index ) )
				selected = true

			if( SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
			{
				ownsMaxItems = DoesPlayerOwnMaxItems( player, item.ref )
			}
		}

		RuiSetBool( rui, "ownsMaxItems", ownsMaxItems )

		Hud_SetSelected( button, selected )
		Hud_SetLocked( button, locked )

		ToolTipData td
		td.titleText = Localize( item.name )
		td.descText = Localize( item.desc )
		td.tooltipStyle = eTooltipStyle.DEFAULT

		//
		if( !locked && !wasOwned && !ownsMaxItems )
			td.actionHint1 = Localize( "#ARENAS_BUY" )

		if( selected )
			td.actionHint1 = td.actionHint1 + " " + Localize( "#ARENAS_SELL" )

		if( !hasPreReq )
		{
			td.titleText = Localize( "LOCKED - " + td.titleText )
		}

		if( item.ref == "tactical_upgrade" )
		{
			ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
			ItemFlavor tac = CharacterClass_GetTacticalAbility( character )

			td.titleText = Localize( ItemFlavor_GetShortName( tac ) )
			td.descText = Localize( ItemFlavor_GetShortDescription( tac ) )
			RuiSetString( rui, "weaponName", td.titleText )
		}

		if( item.ref == "arenas_full_ultimate" )
		{
			ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
            if ( CharacterClass_HasUltimateAbility( character ) )
            {
                ItemFlavor ult = CharacterClass_GetUltimateAbility( character )
                td.titleText = Localize( ItemFlavor_GetShortName( ult ) )
                td.descText = Localize( ItemFlavor_GetShortDescription( ult ) )
            }
            else
            {
                td.titleText = Localize( "#ULTIMATE" )
                td.descText = Localize( "#ARENAS_ABILITY_UNAVAILABLE" )
                td.actionHint1 = ""
            }
            RuiSetString( rui, "weaponName", td.titleText )
		}

		if( item.ref == "buy_passive" )
		{
			ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
			ItemFlavor pas = CharacterClass_GetPassiveAbility( character )

			td.titleText = Localize( ItemFlavor_GetShortName( pas ) )
			td.descText = Localize( ItemFlavor_GetShortDescription( pas ) )
			RuiSetString( rui, "weaponName", td.titleText )
		}

		Hud_SetToolTipData( button,td )
	}
}

void function _Arenas_BindBuyButtonV2_PopulateInfoOnly( entity player, var button, var rui, int idx )
{
	ArenasStoreItem item = GetStoreDataByIndex( idx )

	RuiSetBool( rui, "isTacticalButton", false )
	Arenas_SetShopImage( rui, "iconImage", item.icon )

	if ( item.ref == "gold_knockdown_shield" )
	{
		bool equipped = IsValid( player ) && EquipmentSlot_GetEquippedLootDataForSlot( player, "incapshield" ).ref == item.lootOrPerkRef
		RuiSetInt( rui, "lootTier", eLootTier.LEGENDARY )
		RuiSetInt( rui, "count", equipped ? 1 : 0 )
		RuiSetInt( rui, "maxCount", item.maxCount )
	}
	else if ( SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( item.lootOrPerkRef )
		RuiSetInt( rui, "lootTier", data.tier )

		if( player != null )
		{
			RuiSetInt( rui, "count", SURVIVAL_CountItemsInInventory( player, data.ref ) )
			RuiSetBool( rui, "showWhenEmpty", true )
		}

		if( data.lootType == eLootType.ORDNANCE )
		{
			RuiSetInt( rui, "maxCount", Arenas_GetMaxOrdnance( player ) )
		}
		else if( data.lootType == eLootType.HEALTH )
		{
			int itemMax = 0
			if( item.lootOrPerkRef == "health_pickup_health_small" )
				itemMax = GetCurrentPlaylistVarInt( "arenas_max_syringes", ARENAS_MAX_SYRINGES )
			else if( item.lootOrPerkRef == "health_pickup_health_large" )
				itemMax = GetCurrentPlaylistVarInt( "arenas_max_medkits", ARENAS_MAX_MEDKITS )
			else if( item.lootOrPerkRef == "health_pickup_combo_small" )
				itemMax = GetCurrentPlaylistVarInt( "arenas_max_shield_cells", ARENAS_MAX_SHIELDCELLS )
			else if( item.lootOrPerkRef == "health_pickup_combo_large" )
				itemMax = GetCurrentPlaylistVarInt( "arenas_max_shield_batteries", ARENAS_MAX_SHIELDBATS )

			RuiSetInt( rui, "maxCount", itemMax )
		}
	}
	else if( IsGoldUtilityItem( item ) )
	{
		RuiSetInt( rui, "lootTier", 4 )
		RuiSetInt( rui, "count", PlayerHasPassive( player, item.passive ) ? 1 : 0 )
		RuiSetInt( rui, "maxCount", 1 )
	}
	else if ( item.ref == "tactical_upgrade" || item.ref == "arenas_full_ultimate" )
	{
		RuiSetBool( rui, "isTacticalButton", true )

		if( player != null )
		{
			ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
			ItemFlavor ability

			int slot = OFFHAND_TACTICAL
			int tier = eLootTier.RARE
			bool useStockpile

			switch ( item.ref )
			{
				case "tactical_upgrade":
					ability = CharacterClass_GetTacticalAbility( character )
					slot = OFFHAND_TACTICAL
					useStockpile = true
					break
				case "arenas_full_ultimate":
					if ( !CharacterClass_HasUltimateAbility( character ) )
					{
						Arenas_SetShopImage( rui, "iconImage", $"" )
						RuiSetInt( rui, "count", 0 )
						RuiSetInt( rui, "maxCount", 0 )
						return
					}
					ability = CharacterClass_GetUltimateAbility( character )
					slot = OFFHAND_ULTIMATE
					tier = eLootTier.LEGENDARY
					useStockpile = false
					break
			}

			Arenas_SetShopImage( rui, "iconImage", ItemFlavor_GetIcon( ability ) )
			entity weapon = player.GetOffhandWeapon( slot )
			if ( IsValid( weapon ) )
			{
				int burstCount = maxint( 1 , weapon.GetWeaponSettingInt( eWeaponVar.burst_fire_count ) )
				int ammoPerShot = weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
				int count = ( ( useStockpile ? weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) :  0 ) + weapon.GetWeaponPrimaryClipCount() ) / ( ammoPerShot * burstCount )
				int maxCount = useStockpile ? GetCurrentPlaylistVarInt( "arenas_max_tactical_upgrades", 2 ) : 1
				RuiSetInt( rui, "count", count )
				RuiSetInt( rui, "maxCount", maxCount )
			}
			else
			{
				RuiSetInt( rui, "count", 0 )
				RuiSetInt( rui, "maxCount", 1 )
			}
			RuiSetInt( rui, "lootTier", tier )
		}
	}
	else if ( item.ref == "buy_passive" )
	{
		RuiSetBool( rui, "isTacticalButton", true )

		if( player != null )
		{
			ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
			ItemFlavor ability   = CharacterClass_GetPassiveAbility( character )

			Arenas_SetShopImage( rui, "iconImage", ItemFlavor_GetIcon( ability ) )

			string passiveString = GetGlobalSettingsString( ItemFlavor_GetAsset( ability ), "passiveScriptRef" )
            if ( !(passiveString in file.storeData) )
            {
                // Script-only and innate passives need no purchasable row.
                // Keep their ability card without indexing an absent store item.
                RuiSetInt( rui, "count", PlayerHasCharacterPassive( player ) ? 1 : 0 )
                RuiSetInt( rui, "maxCount", 1 )
                RuiSetInt( rui, "lootTier", eLootTier.RARE )
                Hud_SetEnabled( button, false )
                return
            }
			ArenasStoreItem passiveData = file.storeData[ passiveString ]

			bool hasPassive = PlayerHasPassive( player, CharacterAbility_GetPassiveIndex( ability ) )
			int cost = passiveData.cost
			if ( cost == 0 )
			{
				RuiSetInt( rui, "count", hasPassive ? 1 : 0 )
			RuiSetInt( rui, "maxCount", 1 )
			}
			else
			{
				RuiSetInt( rui, "count", player.GetPlayerNetInt( "passiveCharges" ) )
				RuiSetInt( rui, "maxCount", passiveData.maxCount )
			}

			RuiSetInt( rui, "lootTier", eLootTier.RARE )
		}
	}
}

void function UICallback_Arenas_BindEquipment( var button )
{
	if ( IsLobby() )
		return

	entity player = GetLocalClientPlayer()

	Hud_ClearToolTipData( button )
	Hud_SetSelected( button, false )
	Hud_SetVisible( button, false )

	var rui = Hud_GetRui( button )

	string entVar = Hud_GetScriptID( button )

	LootData equippedData
	if( entVar.find( "helmet" ) != -1 )
		equippedData = EquipmentSlot_GetEquippedLootDataForSlot( player, "helmet" )
	else if( entVar.find( "armor" ) != -1 )
		equippedData = EquipmentSlot_GetEquippedLootDataForSlot( player, "armor" )
	else
		return

	Hud_SetVisible( button, true )

	RuiSetInt( rui, "count", 1 )
	RuiSetInt( rui, "maxCount", 1 )
	RuiSetInt( rui, "lootTier", equippedData.tier )
	Arenas_SetShopImage( rui, "iconImage", equippedData.hudIcon )
}

void function UICallback_Arenas_BindUtilityTitle( var button )
{
	if ( IsLobby() )
		return

	entity player = GetLocalClientPlayer()

	var rui = Hud_GetRui( button )
	ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
	asset icon = CharacterClass_GetGalleryPortrait( character )
	Arenas_SetShopImage( rui, "characterIcon", icon )
}

void function UICallback_Arenas_OnWeaponTabClick( var button )
{
	if( IsLobby() )
		return

	entity player = GetLocalClientPlayer()

	string entVar = Hud_GetScriptID( button )
	string weaponTab = "arenas_weapon_tab_"

	int tabIndex = int( entVar.slice( weaponTab.len() ) )
	file.selectedTab = tabIndex

	EmitSoundOnEntity( GetLocalClientPlayer(), SOUND_CHANGE_TAB )
	RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
	//
}

void function UICallback_Arenas_OnBuyButtonClick( var button )
{
	if ( IsLobby() || Hud_IsLocked( button ) || file.isProcessingClickEvent )
		return

	entity player = GetLocalClientPlayer()

	string entVar = Hud_GetScriptID( button )

	int idx = Arenas_GetShopButtonIndex( player, entVar )

	if ( idx == -1 )
		return

	ArenasStoreItem item = GetStoreDataByIndex( idx )

	if ( file.devPreviewMode )
	{
		if ( SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
		{
			LootData weaponData = SURVIVAL_Loot_GetLootDataByRef( item.lootOrPerkRef )
			if ( weaponData.lootType == eLootType.MAINWEAPON )
			{
				string weaponClass = weaponData.baseWeapon != "" ? weaponData.baseWeapon : item.lootOrPerkRef
				asset weaponIcon = DEV_Arenas_GetWeaponIcon( item.ref, weaponData.hudIcon )
				bool hasOptics = GetAvailableOptics( item.index ).len() > 1
				RunUIScript( "DEV_Arenas_OpenWeaponModDialog", item.index, weaponClass, Localize( weaponData.pickupString ), weaponIcon, hasOptics )
			}
		}
		return
	}

	if( IsAvailableWeapon( player, item.ref ) && IsStoreIndexSelected( player, idx ) )
		return

	if ( !CanPlayerBuy( player, item.ref ) )
		return

	if( item.passive != -1 && player.HasPassive( item.passive ) )
		return

	file.selectedItems.append( idx )
	file.isProcessingClickEvent = true

	string buySoundEvent = SOUND_BUY
	if( IsAvailableWeapon( player, item.ref ) )
	{
		if ( item.ref.find( WEAPON_LOCKEDSET_SUFFIX_WHITESET ) != -1 )
			buySoundEvent = SOUND_BUY_UPGRADE_LV1
		else if ( item.ref.find( WEAPON_LOCKEDSET_SUFFIX_BLUESET ) != -1 )
			buySoundEvent = SOUND_BUY_UPGRADE_LV2
		else if ( item.ref.find( WEAPON_LOCKEDSET_SUFFIX_PURPLESET ) != -1 )
			buySoundEvent = SOUND_BUY_UPGRADE_LV3
	}

	EmitSoundOnEntity( GetLocalClientPlayer(), buySoundEvent )
	if ( file.devPreviewMode )
	{
		file.isProcessingClickEvent = false
		RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
		return
	}

	int actualCost = GetArenasStoreItemCost( player, item.ref )
	GetLocalClientPlayer().ClientCommand( "Arenas_Select " + idx + " " + actualCost + " " + item.lootOrPerkRef )
	SetPreferredOptic( item.ref )
	// selectedItems is updated optimistically above, so repaint now instead of
	// waiting for the older target's delayed server callback. This advances the
	// visible weapon tile and attachment tier as soon as an upgrade is bought.
	RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
}

void function UICallback_Arenas_OnBuyButtonRightClick( var button )
{
	if ( IsLobby() || Hud_IsLocked( button ) || file.isProcessingClickEvent )
		return

	entity player = GetLocalClientPlayer()

	string entVar = Hud_GetScriptID( button )

	int idx = Arenas_GetShopButtonIndex( player, entVar )

	if ( idx == -1 )
		return

	int indexToRemove = idx

	ArenasStoreItem item = GetStoreDataByIndex( idx )
	if( IsAvailableWeapon( player, item.lootOrPerkRef ) )
	{
		string prevRef = GetPrevUpgradedWeaponRef( item.lootOrPerkRef )
		if ( GetNextUpgradedWeaponRef( item.lootOrPerkRef ) == item.lootOrPerkRef )
		{
			bool owned    = false
			for( int i = 0; i < 2; ++i )
			{
				entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + i )
				if ( IsValid( weapon ) )
				{
					if ( item.lootOrPerkRef == Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapon ) ) )
					{
						owned = true
						break
					}
				}
			}

			// Also check buy phase selections (weapons purchased but not yet granted)
			if ( !owned && IsStoreIndexSelected( player, idx ) )
				owned = true

			if ( owned )
				prevRef = item.lootOrPerkRef
		}

		if ( !(prevRef in file.storeData) )
			return

		if ( !IsStoreIndexSelected( player, file.storeData[ prevRef ].index ) )
			return

		indexToRemove = file.storeData[ prevRef ].index
	}
	else if( !IsStoreIndexSelected( player, idx ) )
		return

	for( int i = 0; i < file.selectedItems.len(); ++i )
	{
		if( file.selectedItems[ i ] == indexToRemove )
		{
			file.selectedItems.fastremove( i )
			break
		}
	}

	ArenasStoreItem removedItem = GetStoreDataByIndex( indexToRemove )
	file.isProcessingClickEvent = true
	EmitSoundOnEntity( GetLocalClientPlayer(), SOUND_SELL )
	if ( file.devPreviewMode )
	{
		file.isProcessingClickEvent = false
		RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
		return
	}

	int actualCost = GetArenasStoreItemCost( player, removedItem.ref )
	GetLocalClientPlayer().ClientCommand( "Arenas_Unselect " + indexToRemove + " " + actualCost + " " + removedItem.lootOrPerkRef )
	// Mirror the optimistic selectedItems removal immediately in the shop RUI.
	RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )

	//
	//
	if( IsAvailableWeapon( player, item.lootOrPerkRef ) )
	{
		string unselectRef = ""

		for( int i = 0; i < 2; ++i )
		{
			entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + i )
			if( IsValid( weapon ) && Arenas_GetWeaponFamily( weapon.GetWeaponClassName() ) == Arenas_GetWeaponFamily( item.ref ) )
			{
				if( Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapon ) ) == item.ref )
					unselectRef = item.ref
				else
					unselectRef = GetPrevUpgradedWeaponRef( item.ref )

				break
			}
		}

		if( unselectRef == "" )
			return

		string prevRef = GetPrevUpgradedWeaponRef( unselectRef )
		if( prevRef != unselectRef && prevRef in file.storeData )
			SetPreferredOptic( prevRef )
	}
}

void function UICallback_Arenas_OnBuyButtonMiddleClick( var button )
{
	entity player = GetLocalClientPlayer()

	string entVar = Hud_GetScriptID( button )

	int idx = Arenas_GetShopButtonIndex( player, entVar)

	if ( idx == -1 )
		return

	ArenasStoreItem item = GetStoreDataByIndex( idx )
	if ( Arenas_IsAkimboRef( item.ref ) )
		return // A dual-hand pair cannot equip an optic.
	if ( file.devPreviewMode )
	{
		if ( !(item.ref in file.weaponUpgrades) )
			return

		array<string> previewOptics = GetAvailableOptics( item.index )
		if ( previewOptics.len() <= 1 )
			return

		file.selectedWeaponForOptic = item.index
		RunUIScript( "ClientToUI_Arenas_OpenSelectOpticDialog", -1, previewOptics.len() )
		return
	}

	if ( !SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
		return
	string baseWeapon = GetBaseWeaponRef( item.lootOrPerkRef )
	entity equippedWeapon = null
	for ( int i = 0; i < 2; ++i )
	{
		entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + i )
		if ( IsValid( weapon ) && Arenas_GetWeaponFamily( weapon.GetWeaponClassName() ) == Arenas_GetWeaponFamily( baseWeapon ) )
		{
			equippedWeapon = weapon
			break
		}
	}

	if ( !IsValid( equippedWeapon ) )
		return

	string equippedRef = Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( equippedWeapon ) )
	if ( !(equippedRef in file.storeData) || !(equippedRef in file.weaponUpgrades) )
		return

	item = file.storeData[equippedRef]
	if ( GetAvailableOptics( item.index, true ).len() <= 1 )
		return
	array<string> optics = GetAvailableOptics( item.index )

	int opticLootIndex = -1
	foreach ( string mod in equippedWeapon.GetMods() )
	{
		if ( SURVIVAL_Loot_IsRefValid( mod ) && CanAttachmentEquipToAttachPoint( mod, "sight" ) )
		{
			opticLootIndex = SURVIVAL_Loot_GetLootDataByRef( mod ).index
			break
		}
	}

	file.selectedWeaponForOptic = item.index
	RunUIScript( "ClientToUI_Arenas_OpenSelectOpticDialog", opticLootIndex, optics.len() )
}

void function UICallback_Arenas_OnOpticSlotButtonClick( var button )
{
	if ( file.selectedWeaponForOptic == -1 || Hud_IsLocked( button ) )
		return

	entity player        = GetLocalClientPlayer()
	int opticIndex       = int(Hud_GetScriptID( button ))
	array<string> optics = GetAvailableOptics( file.selectedWeaponForOptic )

	if ( opticIndex < 0 || opticIndex >= optics.len() )
		return

	ArenasStoreItem item = GetStoreDataByIndex( file.selectedWeaponForOptic )
	if ( !(item.ref in file.weaponUpgrades) )
		return

	LootData currentWeaponData = SURVIVAL_Loot_GetLootDataByRef( item.ref )
	string selectedOpticRef = optics[opticIndex]

	if ( !file.devPreviewMode )
	{
		if ( !GetAvailableOptics( item.index, true ).contains( selectedOpticRef ) )
			return

		bool ownsSelectedTier = false
		for ( int i = 0; i < 2; ++i )
		{
			entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + i )
			if ( IsValid( weapon ) && Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapon ) ) == currentWeaponData.ref )
			{
				ownsSelectedTier = true
				break
			}
		}

		if ( !ownsSelectedTier )
			return
	}

	array<string> upgrades = file.weaponUpgrades[item.ref]
	for ( int i = upgrades.len() - 1; i >= 0; --i )
	{
		string attachment = upgrades[i]
		if ( SURVIVAL_Loot_IsRefValid( attachment ) && CanAttachmentEquipToAttachPoint( attachment, "sight" ) )
			upgrades.remove( i )
	}
	int opticLootIndex = -1
	if ( selectedOpticRef != "" )
	{
		upgrades.append( selectedOpticRef )
		opticLootIndex = SURVIVAL_Loot_GetLootDataByRef( selectedOpticRef ).index
	}

	EmitSoundOnEntity( GetLocalClientPlayer(), SOUND_SELECT_OPTIC )
	if ( file.devPreviewMode )
	{
		string baseWeaponClass = GetBaseWeaponRef( currentWeaponData.ref )
		string opticCommandArg = selectedOpticRef == "" ? "__none__" : selectedOpticRef
		RunUIScript( "DEV_Arenas_SetPreferredOptic", baseWeaponClass, selectedOpticRef )
		GetLocalClientPlayer().ClientCommand( "DEV_Arenas_SetOptic " + baseWeaponClass + " " + opticCommandArg )
	}
	else
		GetLocalClientPlayer().ClientCommand( "Arenas_SetOptic " + currentWeaponData.index + " " + opticLootIndex )
	RunUIScript( "ClientToUI_Arenas_CloseSelectOpticDialog" )
	RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
}

void function UICallback_Arenas_OpticSelectDialogueClose()
{
	file.selectedWeaponForOptic = -1
}

#endif

#if(CLIENT)
int function Arenas_GetMaxOrdnance( entity player )
{
	int maxOrdnance = GetCurrentPlaylistVarInt( "arenas_max_ordnance", ARENAS_MAX_ORDNANCE )
	// The target predates Fuse's passive enum. Preserve the Season 9 bonus when
	// that passive exists without indexing a missing enum on older builds.
	if( "PAS_FUSE" in ePassives && PlayerHasPassive( player, ePassives.PAS_FUSE ) )
		maxOrdnance *= 2

	return maxOrdnance
}

bool function PlayerHasRequiredWeapon( entity player, string ref )
{
	if( !( ref in file.storeData ) )
		return false

	string lootRef = file.storeData[ ref ].lootOrPerkRef

	if( !SURVIVAL_Loot_IsRefValid( lootRef ) )
		return true

	LootData data = SURVIVAL_Loot_GetLootDataByRef( lootRef )
	if( data.lootType == eLootType.MAINWEAPON )
	{
		if ( WeaponLootRefIsLockedSet( lootRef ) || Arenas_IsAkimboUpgradeRef( lootRef ) )
		{
			string prevRef = GetPrevUpgradedWeaponRef( lootRef )

			// Check physically equipped weapons (combat phase / post-grant)
			array<entity> weapons = [ player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 ), player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 ) ]
			foreach ( w in weapons )
			{
				if ( !IsValid( w ) )
					continue

				if ( Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( w ) ) == prevRef )
					return true
			}

			// Check buy phase selections (weapons purchased but not yet granted)
			if( prevRef in file.storeData )
			{
				int prevIdx = file.storeData[ prevRef ].index
				if( IsStoreIndexSelected( player, prevIdx ) )
					return true
			}

			return false
		}
	}

	return true
}

bool function DoesPlayerOwnMaxItems( entity player, string ref )
{
	if( !( ref in file.storeData ) )
		return false

	string lootRef = file.storeData[ ref ].lootOrPerkRef

	if( !SURVIVAL_Loot_IsRefValid( lootRef ) )
		return false

	LootData data = SURVIVAL_Loot_GetLootDataByRef( lootRef )
	if( data.lootType == eLootType.ORDNANCE )
	{
		int ordnanceCount = 0
		array<ConsumableInventoryItem> playerInventory = SURVIVAL_GetPlayerInventory( player )
		foreach( invItem in playerInventory )
		{
			LootData invData = SURVIVAL_Loot_GetLootDataByIndex( invItem.type )
			if( invData.lootType != eLootType.ORDNANCE )
				continue

			ordnanceCount += invItem.count
		}

		return ordnanceCount >= Arenas_GetMaxOrdnance( player )
	}
	else if( data.lootType == eLootType.HEALTH )
	{
		int itemCount = 0
		array<ConsumableInventoryItem> playerInventory = SURVIVAL_GetPlayerInventory( player )
		foreach( invItem in playerInventory )
		{
			LootData invData = SURVIVAL_Loot_GetLootDataByIndex( invItem.type )
			if( invData.ref != lootRef )
				continue

			itemCount += invItem.count
		}

		int itemMax = 0
		if( lootRef == "health_pickup_health_small" )
			itemMax = GetCurrentPlaylistVarInt( "arenas_max_syringes", ARENAS_MAX_SYRINGES )
		else if( lootRef == "health_pickup_health_large" )
			itemMax = GetCurrentPlaylistVarInt( "arenas_max_medkits", ARENAS_MAX_MEDKITS )
		else if( lootRef == "health_pickup_combo_small" )
			itemMax = GetCurrentPlaylistVarInt( "arenas_max_shield_cells", ARENAS_MAX_SHIELDCELLS )
		else if( lootRef == "health_pickup_combo_large" )
			itemMax = GetCurrentPlaylistVarInt( "arenas_max_shield_batteries", ARENAS_MAX_SHIELDBATS )

		return itemCount >= itemMax
	}

	return false
}

bool function DoesPlayerHavePreReq( entity player, string ref, string entVar )
{
	//
	//
	//
	//

	return true
}

int function GetArenasStoreItemPurchaseLimit( entity player, string ref )
{
	string refToUse = ref
	if ( ref == "tactical_upgrade" || ref == "arenas_full_ultimate" )
		refToUse = GetOffhandWeaponRef( player, ref )
	else if ( ref == "buy_passive" )
	{
		ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )

		ItemFlavor passive = CharacterClass_GetPassiveAbility( character )

		refToUse = GetGlobalSettingsString( ItemFlavor_GetAsset( passive ), "passiveScriptRef" )
		if ( refToUse == "" )
			return 0
	}

	if ( refToUse == "" )
		return 0
	if( !( refToUse in file.storeData ) )
	{
		Warning( "GetArenasStoreItemCost - ref %s not found in store", ref )
		return 0
	}

	return file.storeData[ refToUse ].maxCount
}

int function GetArenasStoreItemCost( entity player, string ref )
{
	string refToUse = ref
	if ( ref == "tactical_upgrade" || ref == "arenas_full_ultimate" )
		refToUse = GetOffhandWeaponRef( player, ref )
	else if ( ref == "buy_passive" )
	{
		ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )

		ItemFlavor passive = CharacterClass_GetPassiveAbility( character )

		refToUse = GetGlobalSettingsString( ItemFlavor_GetAsset( passive ), "passiveScriptRef" )
		if ( refToUse == "" )
			return 0
	}

	if ( refToUse == "" )
		return 0
	if( !( refToUse in file.storeData ) )
	{
		Warning( "GetArenasStoreItemCost - ref %s not found in store", refToUse )
		return 0
	}

	return file.storeData[ refToUse ].cost
}

int function Arenas_GetItemCostByRef( entity player, string itemRef )
{
	string refToUse = itemRef
	if ( itemRef == "tactical_upgrade" || itemRef == "arenas_full_ultimate" )
		refToUse = GetOffhandWeaponRef( player, itemRef )
	else if ( itemRef == "buy_passive" )
	{
		ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )

		ItemFlavor passive = CharacterClass_GetPassiveAbility( character )

		refToUse = GetGlobalSettingsString( ItemFlavor_GetAsset( passive ), "passiveScriptRef" )
		if ( refToUse == "" )
			return 0
	}

	if( refToUse in file.storeData )
		return file.storeData[ refToUse ].cost

	foreach( item in file.storeData )
	{
		if( item.lootOrPerkRef == refToUse )
			return item.cost

		if( item.passive != -1 && GetEnumString( "ePassives", item.passive ) == refToUse )
			return item.cost
	}

	return 0
}

string function GetOffhandWeaponRef( entity player, string ref )
{
	if ( ref == "tactical_upgrade" || ref == "arenas_full_ultimate" )
	{
		int slot
		switch ( ref )
		{
			case "tactical_upgrade":
				slot = OFFHAND_TACTICAL
				break

			case "arenas_full_ultimate":
				slot = OFFHAND_ULTIMATE
				break
		}
		entity ability = player.GetOffhandWeapon( slot )
		if ( IsValid( ability ) )
		{
			string weaponRef = ability.GetWeaponClassName()
			if ( weaponRef.find( "mp_ability_arenas_" ) != 0 && weaponRef.find( "mp_weapon_arenas_" ) != 0 )
				return weaponRef
		}

		// The store and server price the original character ability. Private
		// Arenas weapon names are implementation details, not catalog aliases.
		// Use the same character metadata for private or unequipped offhands.
		ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
		if ( ref == "arenas_full_ultimate" && !CharacterClass_HasUltimateAbility( character ) )
			return ""
		ItemFlavor abilityFlavor
		if ( ref == "tactical_upgrade" )
			abilityFlavor = CharacterClass_GetTacticalAbility( character )
		else
			abilityFlavor = CharacterClass_GetUltimateAbility( character )
		return CharacterAbility_GetWeaponClassname( abilityFlavor )
	}

	return ref
}

bool function CanPlayerBuy( entity player, string ref )
{
	if ( ref == "arenas_full_ultimate" && !CharacterClass_HasUltimateAbility( LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() ) ) )
		return false
	if ( ref == "tactical_upgrade" && GetOffhandWeaponRef( player, ref ) == "mp_ability_phase_door" && !PhaseDoor_HasTeleportBackend() )
		return false
	if ( Arenas_IsAkimboRef( ref ) && !Arenas_AkimboNativeAvailable() )
		return false
	if ( !Arenas_AreAbilitiesEnabled() && ref in file.storeData && file.storeData[ref].category == "skills" )
		return false
	if( !CanPlayerAfford( player, ref ) )
		return false

	if( IsPlayerMaxedOut( player, ref ) )
		return false

	if( DoesPlayerOwnMaxItems( player, ref ) )
		return false

	if ( !PlayerHasRequiredWeapon( player, ref ) )
		return false

	return true
}

bool function IsPlayerMaxedOut( entity player, string ref )
{
	if ( ref == "tactical_upgrade" || ref == "arenas_full_ultimate" || ref == "buy_passive" )
	{
		// Count how many times this ref has been purchased this round
		int purchaseCount = 0
		foreach ( selectedIdx in file.selectedItems )
		{
			ArenasStoreItem storeItem = GetStoreDataByIndex( selectedIdx )
			if ( storeItem.ref == ref )
				purchaseCount++
		}

		// Check against store maxCount
		if ( ref in file.storeData && file.storeData[ref].maxCount > 0 )
		{
			if ( purchaseCount >= file.storeData[ref].maxCount )
				return true
		}

		// Secondary validation from weapon state
		if ( ref == "tactical_upgrade" )
		{
			return purchaseCount >= GetCurrentPlaylistVarInt( "arenas_max_tactical_upgrades", 2 )
		}
		else if ( ref == "arenas_full_ultimate" )
		{
			entity ability = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
			if ( IsValid( ability ) )
				return (ability.GetWeaponPrimaryClipCount() == ability.GetWeaponPrimaryClipCountMax()) || player.GetPlayerNetInt( "ultimateCooldown" ) > 0
		}
		else if ( ref == "buy_passive" )
		{
			return PlayerHasCharacterPassive( player )
		}

		return false
	}

	return false
}

bool function CanPlayerAfford( entity player, string ref )
{
	if ( file.devPreviewMode )
		return true

	if ( player.GetPlayerNetInt( "arenas_current_cash" ) < GetArenasStoreItemCost( player, ref ) )
		return false

	return true
}

bool function PlayerHasCharacterPassive( entity player )
{
	bool owned = false

	ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )

	ItemFlavor passive = CharacterClass_GetPassiveAbility( character )

	int passiveIndex = CharacterAbility_GetPassiveIndex( passive )
	if ( passiveIndex == ePassives.INVALID )
		return GetCustomCharacterAssets().contains( ItemFlavor_GetAsset( character ) )

	if ( PlayerHasPassive( player, passiveIndex ) )
	{
		string passiveString = GetGlobalSettingsString( ItemFlavor_GetAsset( passive ), "passiveScriptRef" )
        if ( !(passiveString in file.storeData) )
            return true // The real native passive is already present; no purchase.
		ArenasStoreItem passiveData = file.storeData[ passiveString ]

		owned = passiveData.cost == 0 || player.GetPlayerNetInt( "passiveCharges" ) >= passiveData.maxCount
	}

	return owned
}

// Continuing #if(CLIENT) block
void function ServerCallback_RefreshMenu( )
{
	RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
}

void function ServerCallback_FinishedProcessingClickEvent()
{
	file.isProcessingClickEvent = false
	RunUIScript( "ClientToUI_Arenas_RefreshBuyMenu" )
}

void function Arenas_ShopState( int kind, int identity, int count )
{
	if ( identity < 0 || count < 0 || count > ARENAS_MAX_SELECTION_SYNC_COUNT )
		return
	string ref = ""
	if ( kind == 0 )
	{
		if ( !SURVIVAL_Loot_IsLootIndexValid( identity ) )
			return
		ref = SURVIVAL_Loot_GetLootDataByIndex( identity ).ref
	}
	else if ( kind == 1 )
	{
		var items = GetDataTable( ARENAS_ITEMS_DATATABLE )
		if ( identity >= GetDatatableRowCount( items ) )
			return
		ref = GetDataTableString( items, identity, GetDataTableColumnByName( items, "ref" ) )
	}
	else
		return
	if ( !(ref in file.storeData) )
		return
	int index = file.storeData[ref].index
	if ( index < 0 || index >= file.storeDataArray.len() || file.storeDataArray[index].ref != ref )
		return
	for ( int i = file.selectedItems.len() - 1; i >= 0; --i )
		if ( file.selectedItems[i] == index )
			file.selectedItems.remove( i )
	for ( int i = 0; i < count; ++i )
		file.selectedItems.append( index )
	// FinishedProcessingClickEvent follows this authoritative state, and is
	// the only acknowledgement that releases the next ordinary shop click.
}



void function Arenas_OpenBuyMenu( float endTime, bool playIntroTransition = false )
{
	file.devPreviewMode = false
	if ( file.usingDevWeaponTabs )
	{
		Arenas_InitWeaponTabs( false )
		file.usingDevWeaponTabs = false
		file.selectedTab = 0
	}
	RunUIScript( "ClientToUI_Arenas_SetDevBrowserMode", false, file.weaponTabs.len() )
	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] OpenBuyMenu called, endTime:", endTime, "storeItems:", file.storeDataArray.len(), "tabs:", file.weaponTabs.len() )
	#endif
	file.autoCloseMenuOnSelect = true
	thread _OpenBuyMenu( endTime, playIntroTransition )
}

void function DEV_Arenas_OpenBuyMenu()
{
	// This entry point is only used by the dev menu.  Keep it in browser mode
	// even when testing from an Arenas playlist so clicks can never spend cash.
	file.devPreviewMode = true
	file.isProcessingClickEvent = false

	// Arenas normally initializes this catalog from its game-mode callback.
	// Other playlists need the same read-only catalog before the UI can bind.
	if ( file.storeDataArray.len() == 0 )
		Arenas_OnLootDatatablesLoaded()
	if ( !file.usingDevWeaponTabs )
	{
		Arenas_InitWeaponTabs( true )
		file.usingDevWeaponTabs = true
		file.selectedTab = 0
	}

	if ( file.devPreviewMode )
		file.selectedItems.clear()

	RunUIScript( "ClientToUI_Arenas_SetDevBrowserMode", true, file.weaponTabs.len() )
	RunUIScript( "ClientToUI_Arenas_OpenBuyMenu", false )
}

bool function DEV_Arenas_IsWeaponBrowserOpen()
{
	return file.devPreviewMode
}

void function _OpenBuyMenu( float endTime, bool playIntroTransition )
{
	if ( Time() >= endTime )
	{
		#if DEVELOPER
			if ( GetDeveloperLevel() > 0 )
				printt( "[Arenas BuySystem] _OpenBuyMenu - time already past endTime, skipping" )
		#endif
		return
	}

	#if DEVELOPER
		if ( GetDeveloperLevel() > 0 )
			printt( "[Arenas BuySystem] _OpenBuyMenu - opening UI, playIntro:", playIntroTransition )
	#endif
	RunUIScript( "ClientToUI_Arenas_OpenBuyMenu", playIntroTransition )

	while ( Time() < endTime )
	{
		WaitFrame()
	}

	RunUIScript( "ClientToUI_Arenas_CloseBuyMenu" )
}

void function OnGamePlaying_Client()
{
	file.selectedItems.clear()
	file.isProcessingClickEvent = false
}

void function OnWaitingForPlayers_Client()
{
	if ( "ARENAS_SHOP_WEAPON" in eTooltipStyle )
		AddCallback_OnUpdateTooltip( eTooltipStyle.ARENAS_SHOP_WEAPON, OnUpdateTooltip )
}

void function OnPickLoadout_Client()
{

}

void function OnUpdateTooltip( int style, ToolTipData dt )
{
	if( dt.lootPromptData.index == -1 )
		return

	ArenasStoreItem item = GetStoreDataByIndex( dt.lootPromptData.index )

	var rui = GetTooltipRui()

	array<string> actionList
	if ( dt.actionHint1 != "" )
		actionList.append( dt.actionHint1 )
	if ( dt.actionHint2 != "" )
		actionList.append( dt.actionHint2 )
	if ( dt.actionHint3 != "" )
		actionList.append( dt.actionHint3 )

	entity player = GetLocalClientPlayer()
	bool owned = false
	if ( SURVIVAL_Loot_IsRefValid( item.lootOrPerkRef ) )
	{
		LootData data     = SURVIVAL_Loot_GetLootDataByRef( item.lootOrPerkRef )
		LootData baseWeaponData = SURVIVAL_Loot_GetLootDataByRef( data.baseWeapon )

		RuiSetInt( rui, "lootTier", (WeaponLootRefIsLockedSet( item.lootOrPerkRef ) || Arenas_IsAkimboUpgradeRef( item.lootOrPerkRef )) ? data.tier : 0 )
		RuiSetBool( rui, "isLockedSet", WeaponLootRefIsLockedSet( item.lootOrPerkRef ) || Arenas_IsAkimboUpgradeRef( item.lootOrPerkRef ) )

		string prevRef = GetPrevUpgradedWeaponRef( item.lootOrPerkRef )

		for( int i = 0; i < 2; ++i )
		{
			entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 + i )
			if( IsValid( weapon ) )
			{
				string weaponRef = Arenas_GetCanonicalWeaponRef( GetWeaponClassNameWithLockedSet( weapon ) )
				if( weapon.HasMod( WEAPON_LOCKEDSET_MOD_GOLD ) )
					weaponRef = GetBaseWeaponRef( weaponRef ) + WEAPON_LOCKEDSET_SUFFIX_PURPLESET

				if( item.ref == weaponRef )
				{
					owned = true
					break
				}
			}
		}

		string nextRef = GetNextUpgradedWeaponRef( item.lootOrPerkRef )
		if( owned && nextRef == item.lootOrPerkRef )
			prevRef = item.lootOrPerkRef

		RuiSetBool( rui, "barrelAllowed", false )
		RuiSetBool( rui, "magAllowed", false )
		RuiSetBool( rui, "sightAllowed", false )
		RuiSetBool( rui, "gripAllowed", false )
		RuiSetBool( rui, "hopupAllowed", false )
		RuiSetBool( rui, "hopupMultiAAllowed", false )
		RuiSetBool( rui, "hopupMultiBAllowed", false )

		array<string> presetMods
		if ( item.lootOrPerkRef in file.weaponUpgrades )
			presetMods = file.weaponUpgrades[item.lootOrPerkRef]
		array<string> attachmentPoints = Arenas_GetWeaponAttachmentPoints( item.lootOrPerkRef, presetMods )
		for ( int i = 0; i < attachmentPoints.len(); ++i )
		{
			string attachment = attachmentPoints[i]
			if( attachment == "hopupMulti_a" )
				attachment = "hopupMultiA"
			else if( attachment == "hopupMulti_b" )
				attachment = "hopupMultiB"

			RuiSetBool( rui, attachment + "Allowed", true )
			RuiSetBool( rui, attachment + "Empty", true )
			RuiSetBool( rui, attachment + "UpgradeEmpty", true )
			RuiSetInt( rui, attachment + "Slot", i )

			string attachmentStyle = GetAttachmentPointStyle( attachmentPoints[i], baseWeaponData.baseWeapon )
			if ( attachmentStyle in emptyAttachmentSlotImages )
			{
				Arenas_SetShopImage( rui, attachment + "Icon", emptyAttachmentSlotImages[attachmentStyle] )
				Arenas_SetShopImage( rui, attachment + "UpgradeIcon", emptyAttachmentSlotImages[attachmentStyle] )
			}
		}

		if( prevRef in file.weaponUpgrades )
		{
			array<string> upgrades = file.weaponUpgrades[ prevRef ]
			int attachIndex = 0
			for( int i = 0; i < upgrades.len(); ++i )
			{
				if( !SURVIVAL_Loot_IsRefValid( upgrades[i] ) )
					continue

				LootData attachData = SURVIVAL_Loot_GetLootDataByRef( upgrades[i] )
				// Artwork styles such as laser_sight are not attachment slots.
				string attachStyle = Arenas_GetAttachmentPoint( prevRef, upgrades[i] )
				if ( attachStyle == "hopupMulti_a" )
					attachStyle = "hopupMultiA"
				else if ( attachStyle == "hopupMulti_b" )
					attachStyle = "hopupMultiB"

				if( attachStyle == "" )
					continue

				Arenas_SetShopImage( rui, attachStyle + "Icon", attachData.hudIcon )
				RuiSetBool( rui, attachStyle + "Empty", false )

				attachIndex++
			}
		}

		if( item.lootOrPerkRef in file.weaponUpgrades )
		{
			array<string> upgrades = file.weaponUpgrades[ item.lootOrPerkRef ]
			int attachIndex = 0
			for( int i = 0; i < upgrades.len(); ++i )
			{
				if( !SURVIVAL_Loot_IsRefValid( upgrades[i] ) )
					continue

				LootData attachData = SURVIVAL_Loot_GetLootDataByRef( upgrades[i] )
				// Artwork styles such as laser_sight are not attachment slots.
				string attachStyle = Arenas_GetAttachmentPoint( item.lootOrPerkRef, upgrades[i] )
				if ( attachStyle == "hopupMulti_a" )
					attachStyle = "hopupMultiA"
				else if ( attachStyle == "hopupMulti_b" )
					attachStyle = "hopupMultiB"

				if( attachStyle == "" )
					continue

				Arenas_SetShopImage( rui, attachStyle + "UpgradeIcon", attachData.hudIcon )
				RuiSetBool( rui, attachStyle + "UpgradeEmpty", false )

				attachIndex++
			}
		}
	}

	Arenas_SetShopImage( rui, "iconImage", item.icon )
	RuiSetString( rui, "weaponName", item.name )
	RuiSetString( rui, "actionText1", actionList.len() > 0 ? actionList[0] : "" )
	RuiSetString( rui, "actionText2", actionList.len() > 1 ? actionList[1] : "" )
	RuiSetString( rui, "actionText3", actionList.len() > 2 ? actionList[2] : "" )
	RuiSetBool( rui, "wasOwned", owned )
	RuiSetInt( rui, "cost", GetArenasStoreItemCost( player, item.ref ) )
	RuiSetBool( rui, "canAfford", CanPlayerAfford( player, item.ref ) )
}

void function Arenas_ClientScriptInit( entity player )
{
	if ( file.passiveRui == null )
	{
		file.passiveRui = CreateCockpitPostFXRui( SURVIVAL_HUD_DPAD_RUI, HUD_Z_BASE )
		// The target-native S4 d-pad RUI intentionally remains authoritative.
		// Its layout does not expose the later S9-only additionalOffset argument.
		RuiSetBool( file.passiveRui, "showButtonHints", false )
		RuiSetBool( file.passiveRui, "isVisible", false )
	}

	if ( player == GetLocalViewPlayer() )
		UpdatePassiveRui( player )
}

void function OnPlayerClassChanged_Arenas( entity player )
{
	if ( player == GetLocalViewPlayer() )
		UpdatePassiveRui( player )
}

void function UpdatePassiveRui( entity player )
{
	if ( file.passiveRui == null )
		return

	if ( !IsLocalClientEHIValid() )
		return

	thread __UpdatePassiveRui( player )
}

void function __UpdatePassiveRui( entity player )
{
	player.Signal( "UpdatePassiveRui" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "UpdatePassiveRui" )

	ItemFlavor character = LoadoutSlot_WaitForItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
	ItemFlavor mainPassive = CharacterClass_GetPassiveAbility( character )

	string passiveRef = GetGlobalSettingsString( ItemFlavor_GetAsset( mainPassive ), "passiveScriptRef" )
	int cost = GetArenasStoreItemCost( player, passiveRef )

	if ( cost == 0 )
	{
		RuiSetBool( file.passiveRui, "isVisible", false )
		return
	}

	RuiSetBool( file.passiveRui, "isVisible", true )
	Arenas_SetShopImage( file.passiveRui, "selectedHealthPickupIcon", ItemFlavor_GetIcon( mainPassive ) )
	RuiSetInt( file.passiveRui, "selectedHealthPickupCount", player.GetPlayerNetInt( "passiveCharges" ) )
}

void function OnBuyScreenVarUpdate( entity player, int oldVal, int newVal, bool actuallyChanged )
{
	if ( player == GetLocalViewPlayer() )
		UpdatePassiveRui( player )
}

#endif //

#if CLIENT
// Only private Arena UI callers use this map; resident stock sprite names stay intact.
asset function Arenas_GetPrivateSprite( asset image )
{
	if ( image == $"rui/hud/gametype_icons/survival/crafting_currency" )
		return $"rui/arenas/icons/crafting_currency"
	if ( image == $"rui/hud/revenant_shadow_effects/player_info_shadow_mode" )
		return $"rui/arenas/death_protection/player_info_shadow_mode"
	if ( image == $"rui/weapon_icons/r5/weapon_rampart_turret" )
		return $"rui/arenas/weapon_icons/weapon_rampart_turret"
	if ( image == $"rui/pilot_loadout/mods/empty_mag_sniper" )
		return $"rui/arenas/s25_duels/60ab0fbdf400f1dc"
	if ( image == $"rui/pilot_loadout/mods/sniper_mag" )
		return $"rui/arenas/s25_duels/a83d6a4f9470df9c"
	if ( image == $"rui/pilot_loadout/mods/empty_laser_sight" )
		return $"rui/arenas/s25_duels/d18934bc4afdab27"
	if ( image == $"rui/pilot_loadout/mods/laser_sight" )
		return $"rui/arenas/s25_duels/d7cc27146d5e902e"
	return image
}

void function Arenas_SetShopImage( var rui, string argument, asset image )
{
	RuiSetImage( rui, argument, Arenas_GetPrivateSprite( image ) )
}
#endif
