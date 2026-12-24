global function InitCharactersPanel

// Legends are grouped by class like in S25: assault and skirmisher on the top row,
// recon, support and controller below. Sizes are for a 1080p screen.
const int LEGEND_BUTTON_WIDTH = 77
const int LEGEND_BUTTON_HEIGHT = 88
const int LEGEND_BUTTON_GAP = 6
const int LEGEND_CLASS_GAP = 90
const int LEGEND_CLASS_MIN_WIDTH = 268 // room for the class name
const float LEGEND_FOCUS_SCALE = 1.15

struct
{
	var                    panel
	var                    legendInfoRui
	array<var>             buttons
	array<var>             classShelves
	table<var, ItemFlavor> buttonToCharacter
	ItemFlavor ornull	   presentedCharacter
	//var                    actionButton
	var					   actionLabel
} file

void function InitCharactersPanel( var panel )
{
	file.panel = panel
	file.legendInfoRui = Hud_GetRui( Hud_GetChild( file.panel, "LegendInfo" ) )
	file.buttons = GetPanelElementsByClassname( panel, "CharacterButtonClass" )
	for ( int role = 0; role < CHARACTER_SELECT_DISPLAY_ROLE_COUNT; role++ )
		file.classShelves.append( Hud_GetChild( file.panel, "ClassShelf" + role ) )

	SetPanelTabTitle( panel, "#LEGENDS" )
	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, CharactersPanel_OnShow )
	AddPanelEventHandler( panel, eUIEvent.PANEL_HIDE, CharactersPanel_OnHide )
	AddPanelEventHandler_FocusChanged( panel, CharactersPanel_OnFocusChanged )

	foreach ( button in file.buttons )
	{
		Hud_AddEventHandler( button, UIE_CLICK, CharacterButton_OnActivate )
		Hud_AddEventHandler( button, UIE_CLICKRIGHT, CharacterButton_OnRightClick )
		Hud_AddEventHandler( button, UIE_MIDDLECLICK, CharacterButton_OnMiddleClick )
		//
		//ToolTipData toolTipData
		//toolTipData.tooltipStyle = eTooltipStyle.BUTTON_PROMPT
		//toolTipData.actionHint1 = "#X_BUTTON_TOGGLE_LOADOUT"
		//Hud_SetToolTipData( button, toolTipData )
	}

	AddPanelFooterOption( panel, LEFT, BUTTON_B, true, "#B_BUTTON_BACK", "#B_BUTTON_BACK" )
	AddPanelFooterOption( panel, LEFT, BUTTON_A, false, "#A_BUTTON_SELECT", "", null, IsCharacterButtonFocused )
	//AddPanelFooterOption( panel, LEFT, BUTTON_X, false, "#X_BUTTON_TOGGLE_LOADOUT", "#X_BUTTON_TOGGLE_LOADOUT", OpenFocusedCharacterSkillsDialog, IsCharacterButtonFocused )
	AddPanelFooterOption( panel, LEFT, BUTTON_Y, false, "#Y_BUTTON_UNLOCK", "#Y_BUTTON_UNLOCK", JumpToStoreCharacterFromFocus, IsReadyAndFocusedCharacterLocked )
	AddPanelFooterOption( panel, LEFT, BUTTON_Y, false, "#Y_BUTTON_SET_FEATURED", "#Y_BUTTON_SET_FEATURED", SetFeaturedCharacterFromFocus, IsReadyAndNonfeaturedCharacterButtonFocused )
	//AddPanelFooterOption( panel, LEFT, MOUSE_RIGHT, false, "", "#X_BUTTON_TOGGLE_LOADOUT", ToggleCharacterDetails ) // mouse

	//file.actionButton = Hud_GetChild( panel, "ActionButton" )
	//HudElem_SetRuiArg( file.actionButton, "bigText", "" )
	//HudElem_SetRuiArg( file.actionButton, "buttonText", "" )
	//HudElem_SetRuiArg( file.actionButton, "descText", "" )
	//HudElem_SetRuiArg( file.actionButton, "centerText", "#X_BUTTON_TOGGLE_LOADOUT" )
	//Hud_AddEventHandler( file.actionButton, UIE_CLICK, OpenFocusedCharacterSkillsDialog )

	file.actionLabel = Hud_GetChild( panel, "ActionLabel" )
	Hud_SetText( file.actionLabel, "#X_BUTTON_TOGGLE_LOADOUT" )
}


bool function IsReadyAndFocusedCharacterLocked()
{
	if ( !GRX_IsInventoryReady() )
		return false

	var focus = GetFocus()

	if ( focus in file.buttonToCharacter )
		return !GRX_IsItemOwnedByPlayer( file.buttonToCharacter[focus] )

	return false
}


bool function IsReadyAndNonfeaturedCharacterButtonFocused()
{
	if ( !GRX_IsInventoryReady() )
		return false

	var focus = GetFocus()

	if ( focus in file.buttonToCharacter )
		return file.buttonToCharacter[focus] != LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterClass() )

	return false
}


bool function IsCharacterButtonFocused()
{
	if ( file.buttons.contains( GetFocus() ) )
		return true

	return false
}


void function SetFeaturedCharacter( ItemFlavor character )
{
	if ( !GRX_IsItemOwnedByPlayer( character ) )
		return

	foreach ( button in file.buttons )
	{
		if ( button in file.buttonToCharacter )
			Hud_SetSelected( button, file.buttonToCharacter[button] == character )
	}

	Newness_IfNecessaryMarkItemFlavorAsNoLongerNewAndInformServer( character )
	RequestSetItemFlavorLoadoutSlot( LocalClientEHI(), Loadout_CharacterClass(), character )

	EmitUISound( "UI_Menu_Legend_SetFeatured" )
}


void function JumpToStoreCharacterFromFocus( var button )
{
	var focus = GetFocus()

	JumpToStoreCharacterFromButton( focus )
}

void function JumpToStoreCharacterFromButton( var button )
{
	if ( button in file.buttonToCharacter )
		JumpToStoreCharacter( file.buttonToCharacter[button] )

	EmitUISound( "menu_accept" )
}

void function SetFeaturedCharacterFromButton( var button )
{
	if ( button in file.buttonToCharacter )
		SetFeaturedCharacter( file.buttonToCharacter[button] )
}

void function SetFeaturedCharacterFromFocus( var button )
{
	var focus = GetFocus()

	SetFeaturedCharacterFromButton( focus )
}


void function OpenFocusedCharacterSkillsDialog( var button )
{
	var focus = GetFocus()

	if ( file.buttons.contains( focus ) )
		OpenCharacterSkillsDialog( file.buttonToCharacter[focus] )
}


void function InitCharacterButtons()
{
	file.buttonToCharacter.clear()

	array<ItemFlavor> shippingCharacters
	array<ItemFlavor> devCharacters
	array<ItemFlavor> allCharacters
	foreach ( ItemFlavor itemFlav in GetAllCharacters() )
	{
		bool isAvailable = IsItemFlavorUnlockedForLoadoutSlot( LocalClientEHI(), Loadout_CharacterClass(), itemFlav )
		if ( !isAvailable )
		{
			if ( !ItemFlavor_ShouldBeVisible( itemFlav, GetUIPlayer() ) )
				continue
		}

		allCharacters.append( itemFlav )
	}

	foreach ( button in file.buttons )
	{
		Hud_SetVisible( button, false )
		Hud_ReturnToBaseScaleOverTime( button, 0.0, INTERPOLATOR_DEACCEL )
	}

	array< array<var> > classButtons
	for ( int role = 0; role < CHARACTER_SELECT_DISPLAY_ROLE_COUNT; role++ )
	{
		array<var> members
		classButtons.append( members )
	}

	table<int,ItemFlavor> mappingTable = GetCharacterButtonMapping( allCharacters, file.buttons.len() )
	for ( int index = 0; index < file.buttons.len(); index++ )
	{
		if ( !( index in mappingTable ) )
			continue

		ItemFlavor character = mappingTable[index]
		CharacterButton_Init( file.buttons[index], character )
		classButtons[CharacterSelect_GetModernDisplayRole( character )].append( file.buttons[index] )
	}

	array<var> topRow = LayoutLegendRow( "TopRowAnchor", classButtons, 0, 2 )
	array<var> bottomRow = LayoutLegendRow( "BottomRowAnchor", classButtons, 2, CHARACTER_SELECT_DISPLAY_ROLE_COUNT )
	SetLegendRowNav( topRow, bottomRow )
}


int function GetLegendGroupWidth( int count )
{
	return count * LEGEND_BUTTON_WIDTH + (count - 1) * LEGEND_BUTTON_GAP
}


array<var> function LayoutLegendRow( string anchorName, array< array<var> > classButtons, int firstRole, int endRole )
{
	int rowWidth = 0
	for ( int role = firstRole; role < endRole; role++ )
	{
		Hud_SetVisible( file.classShelves[role], classButtons[role].len() > 0 )
		if ( classButtons[role].len() == 0 )
			continue
		if ( rowWidth > 0 )
			rowWidth += LEGEND_CLASS_GAP
		rowWidth += maxint( LEGEND_CLASS_MIN_WIDTH, GetLegendGroupWidth( classButtons[role].len() ) )
	}

	float scale = float( GetScreenSize().height ) / 1080.0
	int slotLeft = -rowWidth / 2
	array<var> row

	for ( int role = firstRole; role < endRole; role++ )
	{
		int count = classButtons[role].len()
		if ( count == 0 )
			continue

		int groupWidth = GetLegendGroupWidth( count )
		int slotWidth = maxint( LEGEND_CLASS_MIN_WIDTH, groupWidth )
		int left = slotLeft + (slotWidth - groupWidth) / 2

		// The shelf artwork starts at the centre of its element.
		Hud_SetX( file.classShelves[role], int( left * scale ) )
		CharacterSelect_SetupClassShelf( Hud_GetRui( file.classShelves[role] ), role, groupWidth )

		foreach ( int column, var button in classButtons[role] )
		{
			int center = left + column * (LEGEND_BUTTON_WIDTH + LEGEND_BUTTON_GAP) + LEGEND_BUTTON_WIDTH / 2
			Hud_SetPinSibling( button, anchorName )
			Hud_SetX( button, int( center * scale ) )
			Hud_SetY( button, int( -LEGEND_BUTTON_HEIGHT / 2 * scale ) )
			RuiSetImage( Hud_GetRui( button ), "roleImage", CharacterSelect_GetModernRoleIcon( role ) )
			row.append( button )
		}

		slotLeft += slotWidth + LEGEND_CLASS_GAP
	}

	return row
}


// The rows differ in length, so up and down go to the button at the same
// relative position in the other row.
void function SetLegendRowNav( array<var> topRow, array<var> bottomRow )
{
	foreach ( array<var> row in [ topRow, bottomRow ] )
	{
		if ( row.len() > 1 )
			SetNavLeftRight( row )
	}

	if ( topRow.len() == 0 || bottomRow.len() == 0 )
		return

	foreach ( int index, var button in topRow )
		Hud_SetNavDown( button, bottomRow[index * bottomRow.len() / topRow.len()] )
	foreach ( int index, var button in bottomRow )
		Hud_SetNavUp( button, topRow[index * topRow.len() / bottomRow.len()] )
}


void function CharacterButton_Init( var button, ItemFlavor character )
{
	file.buttonToCharacter[button] <- character

	//bool isNew = (Newness_ReverseQuery_GetNewCount( NEWNESS_QUERIES.CharacterButton[character] ) > 0)
	// todo(jpg): make new and locked mutually exclusive
	bool isLocked   = IsItemFlavorUnlockedForLoadoutSlot( LocalClientEHI(), Loadout_CharacterClass(), character )
	bool isSelected = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterClass() ) == character

	Hud_SetVisible( button, true )
	//Hud_SetNew( button, isNew )
	Hud_SetLocked( button, !IsItemFlavorUnlockedForLoadoutSlot( LocalClientEHI(), Loadout_CharacterClass(), character ) )
	Hud_SetSelected( button, isSelected )

	RuiSetString( Hud_GetRui( button ), "portraitName", Localize( ItemFlavor_GetLongName( character ) ) )
	RuiSetImage( Hud_GetRui( button ), "portraitImage", CharacterSelect_GetModernPortrait( character ) )
	RuiSetImage( Hud_GetRui( button ), "portraitBackground", CharacterClass_GetGalleryPortraitBackground( character ) )
	//RuiSetInt( Hud_GetRui( button ), "characterLevel", GetCharacterLevel( character ) )

	Newness_AddCallbackAndCallNow_OnRerverseQueryUpdated( NEWNESS_QUERIES.CharacterButton[character], OnNewnessQueryChangedUpdateButton, button )
}


void function CharactersPanel_OnShow( var panel )
{
	UI_SetPresentationType( ePresentationType.CHARACTER_SELECT )

	ItemFlavor character = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterClass() )
	SetTopLevelCustomizeContext( character )
	PresentCharacter( character )

	InitCharacterButtons()
}


void function CharactersPanel_OnHide( var panel )
{
	if ( NEWNESS_QUERIES.isValid )
		foreach ( var button, ItemFlavor character in file.buttonToCharacter )
			if ( character in NEWNESS_QUERIES.CharacterButton ) // todo(dw): aaarggggghhhhh
				Newness_RemoveCallback_OnRerverseQueryUpdated( NEWNESS_QUERIES.CharacterButton[character], OnNewnessQueryChangedUpdateButton, button )

	SetTopLevelCustomizeContext( null )
	RunMenuClientFunction( "ClearAllCharacterPreview" )

	file.buttonToCharacter.clear()
}


void function CharactersPanel_OnFocusChanged( var panel, var oldFocus, var newFocus )
{
	if ( !IsValid( panel ) ) // uiscript_reset
		return

	if ( !newFocus || GetParentMenu( panel ) != GetActiveMenu() )
		return

	UpdateFooterOptions()

	if ( oldFocus && file.buttons.contains( oldFocus ) )
		Hud_ReturnToBaseScaleOverTime( oldFocus, 0.1, INTERPOLATOR_DEACCEL )
	if ( file.buttons.contains( newFocus ) )
		Hud_ScaleOverTime( newFocus, LEGEND_FOCUS_SCALE, LEGEND_FOCUS_SCALE, 0.1, INTERPOLATOR_DEACCEL )

	ItemFlavor character
	if ( file.buttons.contains( newFocus ) )
		character = file.buttonToCharacter[newFocus]
	else
		character = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterClass() )


	//Hud_SetVisible( file.actionButton, IsCharacterButtonFocused() )
	Hud_SetVisible( file.actionLabel, IsCharacterButtonFocused() )

	printt( ItemFlavor_GetHumanReadableRef( character ) )
	PresentCharacter( character )
}


void function CharacterButton_OnActivate( var button )
{
	ItemFlavor character = file.buttonToCharacter[button]
	SetTopLevelCustomizeContext( character )
	CustomizeCharacterMenu_SetCharacter( character )
	if ( GRX_IsItemOwnedByPlayer( character ) )
		RequestSetItemFlavorLoadoutSlot( LocalClientEHI(), Loadout_CharacterClass(), character ) // TEMP, Some menu state is broken without this. Need Declan to look at why RefreshLoadoutSlotInternal doesn't run when editing a loadout that isn't the featured one before removing this.
	Newness_IfNecessaryMarkItemFlavorAsNoLongerNewAndInformServer( character )
	EmitUISound( "UI_Menu_Legend_Select" )
	AdvanceMenu( GetMenu( "CustomizeCharacterMenu" ) )
}


void function CharacterButton_OnRightClick( var button )
{
	OpenCharacterSkillsDialog( file.buttonToCharacter[button] )
}


void function CharacterButton_OnMiddleClick( var button )
{
	if ( Hud_IsLocked( button ) )
		JumpToStoreCharacterFromButton( button )
	else
		SetFeaturedCharacterFromButton( button )
}


void function PresentCharacter( ItemFlavor character )
{
	if ( file.presentedCharacter == character )
		return

	ItemFlavor passive = CharacterClass_GetPassiveAbility( character )
	ItemFlavor tactical = CharacterClass_GetTacticalAbility( character )
	ItemFlavor ultimate = CharacterClass_GetUltimateAbility( character )

	RuiSetString( file.legendInfoRui, "nameString", Localize( ItemFlavor_GetLongName( character ) ).toupper() )
	RuiSetString( file.legendInfoRui, "footnoteString", Localize( CharacterClass_GetCharacterSelectSubtitle( character ) ).toupper() )
	RuiSetString( file.legendInfoRui, "passiveNameString", Localize( ItemFlavor_GetLongName( passive ) ) )
	RuiSetString( file.legendInfoRui, "tacticalNameString", Localize( ItemFlavor_GetLongName( tactical ) ) )
	RuiSetString( file.legendInfoRui, "ultimateNameString", Localize( ItemFlavor_GetLongName( ultimate ) ) )
	RuiSetImage( file.legendInfoRui, "passiveIconImage", ItemFlavor_GetIcon( passive ) )
	RuiSetImage( file.legendInfoRui, "tacticalIconImage", ItemFlavor_GetIcon( tactical ) )
	RuiSetImage( file.legendInfoRui, "ultimateIconImage", ItemFlavor_GetIcon( ultimate ) )
	RuiSetFloat( file.legendInfoRui, "startTime", Time() )

	ItemFlavor characterSkin = LoadoutSlot_GetItemFlavor( LocalClientEHI(), Loadout_CharacterSkin( character ) )
	RunClientScript( "UIToClient_PreviewCharacterSkin", ItemFlavor_GetNetworkIndex_DEPRECATED( characterSkin ), ItemFlavor_GetNetworkIndex_DEPRECATED( character ) )

	file.presentedCharacter = character
}