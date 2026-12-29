global function UserInfoPanels_LevelInit

void function UserInfoPanels_LevelInit()
{
	// These classes are the store balances. The player card and in-match
	// crafting counter are separate controls.
	foreach ( string classname in [ "UserInfo", "PremiumBalance", "CreditBalance", "CraftingBalance" ] )
	{
		foreach ( var elem in GetElementsByClassnameForMenus( classname, uiGlobal.allMenus ) )
			Hud_SetVisible( elem, false )
	}
}
