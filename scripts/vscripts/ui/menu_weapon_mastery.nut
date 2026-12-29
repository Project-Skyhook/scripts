global function InitWeaponMasteryMenu
global function OpenWeaponMasteryForWeapon

struct
{
	var menu
	int group = 0
	int selected = 0
	int page = 0
	int completed = 0
	string requestedWeapon = ""
	table<string, MasteryProgress> saved
	array<MasteryWeapon> weapons
} file

void function InitWeaponMasteryMenu( var menu )
{
	file.menu = menu
	for ( int i = 0; i < 5; i++ )
	{
		var emblem = Hud_GetChild( menu, "Emblem" + i )
		if ( !Hud_SetRuiVariant( emblem, "ui/mastery_weapon_trial_icon", [] ) )
			RuiSetImage( Hud_GetRui( emblem ), "basicImage", $"rui/menu/buttons/battlepass/badge" )
	}
	AddMenuEventHandler( menu, eUIEvent.MENU_SHOW, ShowMastery )
	AddMenuEventHandler( menu, eUIEvent.MENU_NAVIGATE_BACK, MasteryBack )
	AddMenuFooterOption( menu, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
	AddMenuFooterOption( menu, LEFT, BUTTON_A, true, "#A_BUTTON_SELECT", "" )
	foreach ( string prefix in ["Group", "Gun", "Page"] )
	{
		int count = prefix == "Group" ? 7 : (prefix == "Gun" ? 5 : 3)
		for ( int i = 0; i < count; i++ )
		{
			var button = Hud_GetChild( menu, prefix + i )
			Hud_AddEventHandler( button, UIE_CLICK, MasterySelect )
			if ( prefix == "Gun" )
				Hud_AddEventHandler( button, UIE_GET_FOCUS, MasteryFocus )
		}
	}
}

void function MasteryBack()
{
	CloseActiveMenu()
}

void function OpenWeaponMasteryForWeapon( string classname )
{
	file.requestedWeapon = Mastery_Class( classname )
	file.page = 0
	AdvanceMenu( file.menu )
}

void function ShowMastery()
{
	file.saved.clear()
	file.completed = 0
	array<string> recent = split( SkyhookStats_GetLoadoutSlot( "mastery.latest" ), "," )
	foreach ( def in Mastery_Weapons() )
	{
		if ( def.classname == file.requestedWeapon )
			file.group = def.group
		MasteryProgress progress = Mastery_Decode( SkyhookStats_GetLoadoutSlot( "mastery." + def.classname ) )
		if ( !recent.contains( def.token ) )
			progress.earned = 0
		file.saved[def.classname] <- progress
		if ( Mastery_Complete( def, progress ) )
			file.completed++
	}
	PopulateGroup()
	file.requestedWeapon = ""
	Hud_SetFocused( Hud_GetChild( file.menu, "Gun" + file.selected ) )
}

string function GunTitle( MasteryWeapon def )
{
	return Localize( GetWeaponInfoFileKeyField_GlobalString( def.classname, "shortprintname" ) )
}

void function PopulateGroup()
{
	array<string> groups = ["#weapon_category_ar_NAME", "#weapon_category_pistol_NAME", "#weapon_category_shotgun_NAME", "#TAG_MARKSMAN", "#weapon_category_smg_NAME", "#weapon_category_lmg_NAME", "#weapon_category_sniper_NAME"]
	foreach ( i, token in groups )
		SetButtonRuiText( Hud_GetChild( file.menu, "Group" + i ), (file.group == i ? "> " : "") + Localize( token ).toupper() )
	file.weapons.clear()
	foreach ( def in Mastery_Weapons() )
		if ( def.group == file.group )
		{
			if ( def.classname == file.requestedWeapon )
				file.selected = file.weapons.len()
			file.weapons.append( def )
		}

	for ( int i = 0; i < 5; i++ )
	{
		var button = Hud_GetChild( file.menu, "Gun" + i )
		Hud_SetVisible( button, i < file.weapons.len() )
		Hud_SetEnabled( button, i < file.weapons.len() )
		if ( i < file.weapons.len() )
		{
			Hud_SetNavDown( button, Hud_GetChild( file.menu, i + 1 < file.weapons.len() ? "Gun" + (i + 1) : "Page0" ) )
			if ( i == 0 )
				Hud_SetNavUp( button, Hud_GetChild( file.menu, "Group" + file.group ) )
			MasteryWeapon def = file.weapons[i]
			int level = Mastery_Level( file.saved[def.classname].xp )
			SetButtonRuiText( button, format( "%02d    %s", level, GunTitle( def ).toupper() ) )
		}
	}
	DrawMastery()
}

void function MasteryFocus( var button )
{
	int index = int( Hud_GetScriptID( button ) )
	if ( index < file.weapons.len() )
	{
		file.selected = index
		DrawMastery()
	}
}

void function MasterySelect( var button )
{
	int index = int( Hud_GetScriptID( button ) )
	if ( button == Hud_GetChild( file.menu, "Group" + index ) )
	{
		file.group = index
		file.selected = 0
		PopulateGroup()
		Hud_SetFocused( Hud_GetChild( file.menu, "Gun0" ) )
	}
	else if ( index < 3 && button == Hud_GetChild( file.menu, "Page" + index ) )
	{
		file.page = index
		DrawMastery()
	}
	else
		MasteryFocus( button )
}

void function Label( string key, string value )
{
	Hud_SetText( Hud_GetChild( file.menu, key ), value )
}

void function ProgressBar( string key, float fraction )
{
	var bar = Hud_GetChild( file.menu, key )
	Hud_SetVisible( bar, fraction > 0 )
	if ( fraction > 0 )
		Hud_SetWidth( bar, maxint( 1, int( Hud_GetWidth( Hud_GetChild( file.menu, key + "Base" ) ) * clamp( fraction, 0.0, 1.0 ) ) ) )
}

string function RewardName( string id, string fallback )
{
	int guid = ConvertItemFlavorGUIDStringToGUID( id )
	if ( IsValidItemFlavorGUID( guid ) )
		return Localize( ItemFlavor_GetLongName( GetItemFlavorByGUID( guid ) ) )
	return fallback
}

void function DrawMastery()
{
	MasteryWeapon def = file.weapons[file.selected]
	MasteryProgress stats = file.saved[def.classname]
	int level = Mastery_Level( stats.xp )
	int current = stats.xp - Mastery_XPAtLevel( level )
	int cost = Mastery_XPAtLevel( level + 1 ) - Mastery_XPAtLevel( level )
	string progress = cost == 0 ? "MAX" : format( "%d / %d XP", current, cost )
	var mastered = Hud_GetChild( file.menu, "Mastered" )
	Hud_SetVisible( mastered, Mastery_Complete( def, stats ) )
	asset badge = $"rui/menu/mastery/weaponmastery_trial_master_icon_small"
	RuiSetImage( Hud_GetRui( mastered ), "basicImage", RuiImageExists( badge ) ? badge : $"rui/menu/buttons/battlepass/badge" )
	Label( "WeaponTitle", format( "%03d     %s", level, GunTitle( def ).toupper() ) )
	Label( "XP", format( "%s      +%d XP", progress, stats.earned ) )
	ProgressBar( "Level", cost > 0 ? float( current ) / float( cost ) : 1.0 )
	RuiSetImage( Hud_GetRui( Hud_GetChild( file.menu, "WeaponIcon" ) ), "basicImage", GetWeaponInfoFileKeyFieldAsset_Global( def.classname, "hud_icon" ) )
	Label( "Overall", format( "%s   %d / %d", Localize( "#MASTERY_TRIALS_ALL_WEAPONS" ).toupper(), file.completed, Mastery_Weapons().len() ) )
	Label( "Stats", format( "%s  %d     %s  %d     %s  %d", Localize( "#KILLS" ), stats.kills, Localize( "#MASTERY_DAMAGE_HEADER" ), stats.damage, Localize( "#MASTERY_HEADSHOTS_HEADER" ), stats.heads ) )

	array<string> pages = ["#MASTERY_TRIALS", "#EOG_REWARDS_LABEL", "#MASTERY_XP_BREAKDOWN"]
	var selectedButton = Hud_GetChild( file.menu, "Gun" + file.selected )
	foreach ( i, token in pages )
	{
		var page = Hud_GetChild( file.menu, "Page" + i )
		Hud_SetNavDown( page, selectedButton )
		if ( i == 0 )
			Hud_SetNavLeft( page, selectedButton )
		if ( i == pages.len() - 1 )
			Hud_SetNavRight( page, selectedButton )
		SetButtonRuiText( page, (file.page == i ? "> " : "") + Localize( token ).toupper() )
	}

	array<string> rewards = [Localize( "#RANKED_REWARD_SHORT_BADGE" ), Localize( "#TRACKERS" ) + "  /  " + Localize( "#KILLS" ),
		Localize( "#RANKED_REWARD_SHORT_BADGE" ), Localize( "#TRACKERS" ) + "  /  " + Localize( "#MASTERY_DAMAGE_HEADER" ), Localize( "#APEX_PACK" )]
	array<string> xp = ["PLAYING", "KILLS", "DAMAGE", "HEADSHOTS"]
	int completed = 0
	foreach ( i, goal in def.goals )
	{
		string key = "#MASTERY_TRIAL_" + def.token + "_" + i
		int count = stats.trials[i]
		int required = (i + 1) * 20
		bool done = count >= goal
		bool locked = level < required
		if ( done )
			completed++

		string title = Localize( key + "_NAME" )
		string desc = Localize( key + "_DESC" )
		string status = locked ? Localize( "#LOCKED" ) : format( "%d / %d", count, goal )
		if ( file.page == 1 )
		{
			desc = title
			title = RewardName( def.rewards[i], rewards[i] )
			if ( i == 0 || i == 2 )
				title += i == 0 ? " I" : " II"
			status = done ? Localize( "#COMPLETED" ) : Localize( "#LOCKED" )
		}
		if ( file.page == 2 )
		{
			title = i < xp.len() ? Localize( "#MASTERY_" + xp[i] + "_HEADER" ) : Localize( "#STATS_SEASON_LABEL" )
			desc = i < xp.len() ? Localize( "#MASTERY_" + xp[i] + "_DESC" ) : format( "%d XP", stats.xp )
			status = ""
		}
		bool preview = false
		if ( i == 0 || i == 2 )
		{
			var button = Hud_GetChild( file.menu, "Badge" + i )
			var rui = Hud_GetRui( button )
			RuiDestroyNestedIfAlive( rui, "badge" )
			int guid = ConvertItemFlavorGUIDStringToGUID( def.rewards[i] )
			preview = file.page == 1 && IsValidItemFlavorGUID( guid )
			if ( preview )
				CreateNestedGladiatorCardBadge( rui, "badge", LocalClientEHI(), GetItemFlavorByGUID( guid ), -1, null, i == 0 ? 0 : 1 )
			Hud_SetVisible( button, preview )
		}
		var mark = Hud_GetChild( file.menu, "Mark" + i )
		Hud_SetVisible( mark, file.page != 2 && !done )
		Hud_SetVisible( Hud_GetChild( file.menu, "Emblem" + i ), file.page != 2 && done )
		if ( file.page != 2 && !done )
		{
			bool showLock = locked || file.page == 1
			asset icon = showLock ? $"rui/menu/mastery/mastery_lock_large" : $"rui/menu/mastery/weaponmastery_trial_icon"
			if ( !RuiImageExists( icon ) )
				icon = showLock ? $"rui/menu/buttons/lock" : $"rui/hud/gametype_icons/obj_foreground_diamond"
			RuiSetImage( Hud_GetRui( mark ), "basicImage", icon )
		}
		Label( "Index" + i, file.page == 2 || preview ? "" : string( required ) )
		Label( "Title" + i, title.toupper() )
		Label( "Desc" + i, desc )
		Label( "Status" + i, status )
		ProgressBar( "Trial" + i, file.page == 2 ? 0.0 : float( count ) / float( goal ) )
	}
	string frame = Localize( "#LOOT_CATEGORY_4" ).toupper()
	string all = file.completed == Mastery_Weapons().len() ? Localize( "#MASTERY_TRIALS_MASTERY_COMPLETE" ) : Localize( "#MASTERY_TRIALS_ALL_WEAPONS" )
	if ( file.page == 1 )
		all = RewardName( MASTERY_ALL_FRAME, all )
	string gun = file.page == 1 ? RewardName( def.rewards[5], GunTitle( def ) ) : GunTitle( def )
	Label( "Frames", format( "%s    /    %s    %d / 5         %s    %d / %d", frame, gun, completed, all, file.completed, Mastery_Weapons().len() ) )
}
