global function ClassicCrafting_Init
global function ClassicCrafting_RegisterNetworking
global function Crafting_GetStyle
global function Crafting_MaterialsEnabled
global function Crafting_Materials
global function ClassicCrafting_Options
global function ClassicCrafting_Available

#if SERVER
global function Crafting_SpawnHarvester
global function ClassicCrafting_PlaceHarvesters
global function ClassicCrafting_Pay
global function ClassicCrafting_GrantEvo
#elseif CLIENT
global function ClassicCrafting_SetOption
global function ClassicCrafting_GetPrompts
global function ServerCallback_HarvesterUsed
#endif

global const string CRAFTING_HARVESTER = "crafting_harvester"
global const string CRAFTING_ARMOR = "armor_pickup_lv0_evolving"
const asset SIPHON = $"mdl/props/crafting_siphon/crafting_siphon.rmdl"
const asset SIPHON_FX = $"P_siphon_idle"
const int EVO_AMOUNT = 100
const int ROTATION_START = 1583085600 // 1 March 2020, 10:00 Pacific

global struct ClassicRecipe
{
	string category
	string rotation
	string ref
	int cost
}

struct
{
	array<ClassicRecipe> recipes
	table<string, int> ammoPrices
	#if SERVER
		array<Point> markers
	#elseif CLIENT
		array<entity> empty
	#endif
} file

int function Crafting_GetStyle()
{
	int style = GetCurrentPlaylistVarInt( "sv_replicator_style", 1 )
	return style == 2 || style == 3 ? style : 1
}

bool function Crafting_MaterialsEnabled()
{
	return GameRules_GetGameMode() == SURVIVAL && Crafting_GetStyle() != 1 && GetCurrentPlaylistVarBool( "crafting_enabled", true )
}

void function ClassicCrafting_RegisterNetworking()
{
	RegisterNetworkedVariable( "craftingMaterials", SNDC_PLAYER_GLOBAL, SNVT_BIG_INT, 0 )
	RegisterNetworkedVariable( "craftingRotationDay", SNDC_GLOBAL, SNVT_BIG_INT, 0 )
	Remote_RegisterClientFunction( "ServerCallback_HarvesterUsed", "entity" )
	#if CLIENT
		RegisterNetworkedVariableChangeCallback_int( "craftingMaterials", ClassicCrafting_BalanceChanged )
	#endif
}

void function ClassicCrafting_Init()
{
	PrecacheModel( SIPHON )
	PrecacheParticleSystem( SIPHON_FX )
	#if SERVER
		AddSpawnCallbackEditorClass( "prop_dynamic", "script_survival_crafting_harvester", ClassicCrafting_RecordSiphon )
		Survival_AddCallback_OnLootbinOpened( ClassicCrafting_BinOpened )
		AddClientCommandCallback( "dev_spawn_harvester", ClientCommand_SpawnHarvester )
		AddClientCommandCallback( "dev_spawn_replicator", ClientCommand_SpawnReplicator )
		AddCallback_GameStateEnter( eGameState.Playing, ClassicCrafting_SetRotation )
	#elseif CLIENT
		AddCreateCallback( "prop_script", ClassicCrafting_OnPropCreated )
		AddDestroyCallback( "prop_script", ClassicCrafting_OnPropDestroyed )
		AddCallback_OnClientScriptInit( ClassicCrafting_RegisterIcons )
	#endif
}

int function Crafting_Materials( entity player )
{
	return Crafting_MaterialsEnabled() ? player.GetPlayerNetInt( "craftingMaterials" ) : 0
}

// Resolve the same bundles on both sides, including when a match crosses a rotation boundary.
array<ClassicRecipe> function ClassicCrafting_Options()
{
	if ( file.recipes.len() > 0 )
		return file.recipes

	int day = GetGlobalNetInt( "craftingRotationDay" )
	var categories = GetDataTable( $"datatable/crafting_workbench.rpak" )
	var bundles = GetDataTable( $"datatable/crafting_bundles.rpak" )
	for ( int i = 0; i < GetDatatableRowCount( categories ); i++ )
	{
		string category = GetDataTableString( categories, i, 0 )
		string rotation = GetDataTableString( categories, i, 1 )
		array<string> names = GetTrimmedSplitString( GetDataTableString( categories, i, 4 ), " " )
		int index = rotation == "weekly" ? day / 7 : day
		int start = GetDataTableRowMatchingStringValue( bundles, 0, names[index % names.len()] )
		int slots = GetDataTableInt( categories, i, 3 )
		for ( int row = start; row < GetDatatableRowCount( bundles ); row++ )
		{
			if ( row != start && GetDataTableString( bundles, row, 0 ) != "" )
				break

			ClassicRecipe item
			item.category = category
			item.rotation = rotation.toupper()
			item.ref = GetDataTableString( bundles, row, 1 )
			item.cost = GetDataTableInt( bundles, row, 2 )
			if ( category == "ammo" )
				file.ammoPrices[item.ref] <- item.cost
			if ( row - start >= slots )
				continue

			// Quickdraw is retired in this loot pool. Use the available pistol hop-up.
			if ( item.ref == "hopup_quickdraw_holster" && !SURVIVAL_Loot_IsRefValid( item.ref ) )
				item.ref = "hopup_unshielded_dmg"
			file.recipes.append( item )
		}
	}
	return file.recipes
}

int function ClassicCrafting_Cost( int index, array<string> items )
{
	ClassicRecipe recipe = file.recipes[index]
	if ( recipe.category != "ammo" )
		return recipe.cost

	int cost = 0
	foreach ( ref in items )
	{
		if ( ref in file.ammoPrices )
			cost += file.ammoPrices[ref]
	}
	return cost
}

bool function ClassicCrafting_Available( entity player, int index, array<string> items )
{
	if ( !Crafting_MaterialsEnabled() || items.len() == 0 )
		return false

	ClassicRecipe recipe = file.recipes[index]
	if ( recipe.category == "ammo" )
	{
		foreach ( ref in items )
		{
			if ( !(ref in file.ammoPrices) )
				return false
		}
	}
	if ( recipe.category == "evo" && (!UpgradeCore_IsEnabled() || UpgradeCore_IsLevelMaxLevel( UpgradeCore_GetPlayerLevel( player ) )) )
		return false

	return Crafting_Materials( player ) >= ClassicCrafting_Cost( index, items )
}

#if SERVER
void function ClassicCrafting_SetRotation()
{
	SetGlobalNetInt( "craftingRotationDay", (GetUnixTimestamp() - ROTATION_START) / 86400 )
}

void function ClassicCrafting_BinOpened( entity player, entity lootbin, array<string> loot )
{
	if ( Crafting_MaterialsEnabled() && IsValid( player ) && player.IsPlayer() )
		player.SetPlayerNetInt( "craftingMaterials", Crafting_Materials( player ) + 5 )
}

bool function ClassicCrafting_Pay( entity player, int index, array<string> items )
{
	if ( !ClassicCrafting_Available( player, index, items ) )
		return false

	player.SetPlayerNetInt( "craftingMaterials", Crafting_Materials( player ) - ClassicCrafting_Cost( index, items ) )
	return true
}

void function ClassicCrafting_GrantEvo( entity player )
{
	// Armor is part of the upgrade core here. Keep it equipped while the station prints XP.
	if ( IsValid( player ) && IsAlive( player ) )
		UpgradeCore_IncrementXP( player, EVO_AMOUNT, eUpgradeXPActions.XPCACHE )
}

entity function Crafting_SpawnHarvester( vector origin, vector angles )
{
	entity siphon = CreatePropScript_NoDispatchSpawn( SIPHON, origin, angles, 6 )
	siphon.SetScriptName( CRAFTING_HARVESTER )
	DispatchSpawn( siphon )
	siphon.Hide()
	siphon.SetFadeDistance( 15000 )
	if ( Crafting_MaterialsEnabled() )
	{
		siphon.SetUsable()
		siphon.AddUsableValue( USABLE_BY_ALL | USABLE_CUSTOM_HINTS )
		siphon.SetUsePrompts( "#CRAFTING_HARVESTER_USE_PROMPT", "#CRAFTING_HARVESTER_USE_PROMPT" )
		AddCallback_OnUseEntity( siphon, ClassicCrafting_Extract )
		siphon.Minimap_SetCustomState( eMinimapObject_prop_script.CRAFTING_SIPHON )
		siphon.Minimap_SetObjectScale( 1 )
		siphon.Minimap_SetZOrder( MINIMAP_Z_OBJECT )
		foreach ( team in GetTeamsForPlayers( GetPlayerArray() ) )
			siphon.Minimap_AlwaysShow( team, null )
	}
	return siphon
}

void function ClassicCrafting_Extract( entity siphon, entity player, int flags )
{
	if ( !Crafting_MaterialsEnabled() || !IsAlive( player ) || Bleedout_IsBleedingOut( player ) || Distance( player.GetOrigin(), siphon.GetOrigin() ) > 128 )
		return
	if ( player.GetLinkParentArray().contains( siphon ) )
		return

	siphon.LinkToEnt( player )
	player.SetPlayerNetInt( "craftingMaterials", Crafting_Materials( player ) + 25 )
	EmitSoundOnEntityOnlyToPlayer( siphon, player, "Crafting_Extractor_Collect_1P" )
	EmitSoundOnEntityExceptToPlayer( siphon, player, "Crafting_Extractor_Collect_3P" )
	Remote_CallFunction_NonReplay( player, "ServerCallback_HarvesterUsed", siphon )
}

// Check floor and headroom, leaving the station doors clear.
Point ornull function ClassicCrafting_Site( vector origin, float yaw, entity ignore, bool small )
{
	float width = small ? 18.0 : 44.0
	float height = small ? 80.0 : 144.0
	vector mins = <-width, -width, 0>
	vector maxs = <width, width, height>
	TraceResults tr = TraceHull( origin + <0,0,56>, origin - <0,0,112>, mins, maxs, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )
	if ( tr.startSolid || tr.fraction == 1.0 || tr.surfaceNormal.z < 0.94 )
		return null
	Point pt
	pt.origin = tr.endPos
	pt.angles = <0,yaw,0>
	return pt
}

void function ClassicCrafting_RecordSiphon( entity marker )
{
	Point pt
	pt.origin = marker.GetOrigin()
	pt.angles = marker.GetAngles()
	file.markers.append( pt )
	marker.Destroy()
}

void function ClassicCrafting_PlaceHarvesters( entity station )
{
	int placed = 0
	for ( int i = file.markers.len() - 1; i >= 0 && placed < 3; i-- )
	{
		Point pt = file.markers[i]
		if ( Distance( pt.origin, station.GetOrigin() ) > 1500.0 )
			continue

		Crafting_SpawnHarvester( pt.origin, pt.angles )
		file.markers.remove( i )
		placed++
	}

	for ( int i = placed; i < 3; i++ )
	{
		for ( int attempt = 0; attempt < 6; attempt++ )
		{
			float yaw = station.GetAngles().y + 120 * i + RandomFloatRange( -40, 40 )
			vector dest = station.GetOrigin() + AnglesToForward( <0,yaw,0> ) * RandomFloatRange( 240, 540 )
			Point ornull spot = ClassicCrafting_Site( dest, yaw + 180, null, true )
			if ( spot == null )
				continue
			expect Point( spot )
			Crafting_SpawnHarvester( spot.origin, spot.angles )
			break
		}
	}
}

bool function ClientCommand_SpawnHarvester( entity player, array<string> args )
{
	if ( GetConVarInt( "sv_cheats" ) != 1 )
		return false

	vector ahead = FlattenNormalizeVec( player.GetViewVector() )
	Point ornull spot = ClassicCrafting_Site( player.GetOrigin() + ahead * 100, player.GetAngles().y + 180, player, true )
	if ( spot != null )
	{
		expect Point( spot )
		Crafting_SpawnHarvester( spot.origin, spot.angles )
	}
	return true
}

bool function ClientCommand_SpawnReplicator( entity player, array<string> args )
{
	if ( GetConVarInt( "sv_cheats" ) != 1 )
		return false

	int choice = Crafting_GetStyle()
	if ( args.len() > 0 )
	{
		if ( !["1", "2", "3"].contains( args[0] ) )
			return false
		choice = int( args[0] )
	}
	bool drop = args.len() > 1 && args[1] == "air"
	vector ahead = FlattenNormalizeVec( player.GetViewVector() )
	vector right = CrossProduct( ahead, <0,0,1> )
	for ( int style = 1; style <= 2; style++ )
	{
		if ( choice != 3 && choice != style )
			continue

		vector dest = player.GetOrigin() + ahead * 180
		if ( choice == 3 )
			dest += right * (style == 1 ? -144 : 144)
		Point ornull spot = ClassicCrafting_Site( dest, player.GetAngles().y + 180, player, false )
		if ( spot != null )
		{
			expect Point( spot )
			Crafting_SpawnReplicator( spot.origin, spot.angles, drop, style )
		}
	}
	return true
}
#elseif CLIENT
void function ClassicCrafting_BalanceChanged( entity player, int previous, int balance, bool changed )
{
	if ( !changed || !Crafting_MaterialsEnabled() || player != GetLocalClientPlayer() || !IsAlive( player ) )
		return

	string message = balance > previous ? Localize( "#CRAFTING_HARVESTER_AWARD", balance - previous ) : Localize( "#CRAFTING_HARVESTER_BALANCE_UPDATE", balance )
	AnnouncementMessageRight( player, message, "", <214,214,214>, $"", 2.0 )
}

void function ClassicCrafting_RegisterIcons( entity player )
{
	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.CRAFTING_SIPHON, MINIMAP_OBJECT_RUI, ClassicCrafting_MapIcon, FULLMAP_OBJECT_RUI, ClassicCrafting_MapIcon )
}

void function ClassicCrafting_MapIcon( entity siphon, var rui )
{
	RuiSetImage( rui, "defaultIcon", $"rui/hud/gametype_icons/survival/crafting_harvester" )
	RuiSetImage( rui, "smallIcon", $"rui/hud/gametype_icons/survival/crafting_small_harvester" )
	RuiSetBool( rui, "hasSmallIcon", true )
	RuiSetImage( rui, "clampedDefaultIcon", $"" )
	RuiSetFloat3( rui, "iconColor", SrgbToLinear( <30,224,193> / 255.0 ) )
}

void function ClassicCrafting_OnPropCreated( entity siphon )
{
	if ( siphon.GetScriptName() != CRAFTING_HARVESTER )
		return

	SetCallback_CanUseEntityCallback( siphon, ClassicCrafting_CanHarvest )
	thread ClassicCrafting_ShowSiphon( siphon )
}

bool function ClassicCrafting_CanHarvest( entity player, entity siphon )
{
	return Crafting_MaterialsEnabled() && !file.empty.contains( siphon ) && IsAlive( player ) && !Bleedout_IsBleedingOut( player )
}

void function ClassicCrafting_OnPropDestroyed( entity siphon )
{
	file.empty.fastremovebyvalue( siphon )
}

// Each player harvests once, so only the local player's model drains.
void function ClassicCrafting_ShowSiphon( entity siphon )
{
	siphon.EndSignal( "OnDestroy" )
	entity model = CreateClientSidePropDynamic( siphon.GetOrigin(), siphon.GetAngles(), SIPHON )
	model.SetFadeDistance( 15000 )
	OnThreadEnd(
		function() : ( model )
		{
			if ( IsValid( model ) )
				model.Destroy()
		}
	)

	if ( Crafting_MaterialsEnabled() && !file.empty.contains( siphon ) )
	{
		model.Anim_Play( "source_full_idle" )
		EmitSoundOnEntity( model, "Crafting_Extractor_AmbientLoop" )
		int fx = StartParticleEffectOnEntity( model, GetParticleSystemIndex( SIPHON_FX ), FX_PATTACH_POINT_FOLLOW, model.LookupAttachment( "FX_INSIDE" ) )
		while ( !file.empty.contains( siphon ) )
			wait 0.1

		if ( EffectDoesExist( fx ) )
			EffectStop( fx, false, true )
		StopSoundOnEntity( model, "Crafting_Extractor_AmbientLoop" )
		model.Anim_Play( "source_full_to_empty" )
		wait model.GetSequenceDuration( "source_full_to_empty" )
	}
	model.Anim_Play( "source_empty_idle" )
	WaitForever()
}

void function ServerCallback_HarvesterUsed( entity siphon )
{
	if ( IsValid( siphon ) && !file.empty.contains( siphon ) )
		file.empty.append( siphon )
}

void function ClassicCrafting_SetOption( var rui, int index, array<string> items )
{
	entity player = GetLocalViewPlayer()
	ClassicRecipe recipe = file.recipes[index]
	bool ammo = recipe.category == "ammo"
	bool evo = recipe.category == "evo"
	RuiSetBool( rui, "isEnabled", ClassicCrafting_Available( player, index, items ) )
	RuiSetInt( rui, "cost", ClassicCrafting_Cost( index, items ) )
	RuiSetString( rui, "rotationStyle", recipe.rotation )
	RuiSetBool( rui, "isAmmo", ammo )
	RuiSetBool( rui, "isWeapon", evo )
	if ( evo )
	{
		RuiSetImage( rui, "icon", SURVIVAL_Loot_GetLootDataByRef( EvolvingArmor_GetRef( "armor_pickup_lv3" ) ).hudIcon )
		return
	}

	if ( items.len() == 0 )
		RuiSetImage( rui, "icon", $"rui/hud/gametype_icons/survival/sur_ammo_blank" )
	foreach ( i, ref in items )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
		RuiSetImage( rui, i == 0 ? "icon" : "altIcon", data.hudIcon )
		RuiSetInt( rui, "tier", data.tier )
		if ( ammo )
			RuiSetInt( rui, i == 0 ? "ammoAmount" : "ammoAmountAlt", Crafting_Count( data, true ) )
	}
}

string[2] function ClassicCrafting_GetPrompts( int index, array<string> items )
{
	ClassicRecipe recipe = file.recipes[index]
	string[2] text
	if ( recipe.category == "evo" )
	{
		text[0] = Localize( "#CRAFTING_EVO_POINTS" )
		text[1] = Localize( "#CRAFTING_EVO_POINTS_DESC", EVO_AMOUNT )
	}
	else if ( recipe.category == "ammo" )
	{
		text[0] = Localize( "#LOOT_CAT_AMMO" )
		foreach ( i, ref in items )
		{
			LootData data = SURVIVAL_Loot_GetLootDataByRef( ref )
			text[1] += (i == 0 ? "" : " + ") + Crafting_Count( data, true ) + " " + Localize( data.pickupString )
		}
	}
	else if ( items.len() > 0 )
	{
		LootData data = SURVIVAL_Loot_GetLootDataByRef( items[0] )
		text[0] = Localize( data.pickupString )
		text[1] = Localize( data.desc )
	}
	return text
}
#endif
