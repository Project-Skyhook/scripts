global function InitGamemodeMapPanel
global function SetMapSelectionPlaylist
global function Maps_PageForward
global function Maps_PageBackwards

const int MAX_SHOWN_MAPS = 5
const int MAX_FOOTER_PAGES = 21

struct {
	var panel
	string playlist = "survival_dev"
	int currentPage = 0
	array<string> m_vMaps
} file

void function InitGamemodeMapPanel( var panel )
{
	file.panel = panel
	AddPanelEventHandler( panel, eUIEvent.PANEL_SHOW, OnShow )

	Hud_AddEventHandler( Hud_GetChild(panel, "PrevButton"), UIE_CLICK, Maps_PageBackwards )
	Hud_AddEventHandler( Hud_GetChild(panel, "NextButton"), UIE_CLICK, Maps_PageForward )

	for(int i = 0; i < MAX_SHOWN_MAPS; i++)
	{
		Hud_AddEventHandler( Hud_GetChild(panel, "MapButton" + i), UIE_CLICK, Select_Map )
	}
}

void function SetMapSelectionPlaylist( string playlist )
{
	file.playlist = playlist
}

void function Select_Map(var button)
{
	int index = Hud_GetScriptID( button ).tointeger() + file.currentPage * MAX_SHOWN_MAPS
	if ( index < 0 || index >= file.m_vMaps.len() )
		return

	if ( file.playlist == "survival_dev" )
		SetFreeRoamMap(file.m_vMaps[index])

	HidePanel(file.panel)

	R5RPlay_SetSelectedPlaylist(file.m_vMaps[index], GetUIMapAsset(file.m_vMaps[index], true), file.playlist, GetUIPlaylistName( file.playlist ) + " - " + GetUIMapName( file.m_vMaps[index] ) )
	CloseActiveMenu()
}

void function OnShow(var panel)
{
	file.m_vMaps = GetLobbyMapList( file.playlist )
	LoadMaps(0)
}

void function Maps_PageForward(var button)
{
	int pages = GetMaxPages()
	if ( pages < 2 )
		return
	LoadMaps( (file.currentPage + 1) % pages )
}

void function Maps_PageBackwards(var button)
{
	int pages = GetMaxPages()
	if ( pages < 2 )
		return
	LoadMaps( (file.currentPage + pages - 1) % pages )
}

int function GetMaxPages()
{
	return (file.m_vMaps.len() + MAX_SHOWN_MAPS - 1) / MAX_SHOWN_MAPS
}

void function LoadMaps(int page)
{
	EmitUISound( "UI_Menu_BattlePass_LevelTab" )

	int pages = GetMaxPages()
	file.currentPage = pages > 0 ? maxint( 0, minint( page, pages - 1 ) ) : 0
	// The native footer has 21 dots. Window those dots without limiting the
	// map list itself when mods supply more than 105 maps.
	int footerStart = (file.currentPage / MAX_FOOTER_PAGES) * MAX_FOOTER_PAGES
	var footer = Hud_GetChild( file.panel, "PagesFooter" )
	HudElem_SetRuiArg( footer, "currentPage", file.currentPage - footerStart )
	HudElem_SetRuiArg( footer, "numPages", maxint( 1, minint( MAX_FOOTER_PAGES, pages - footerStart ) ) )
	Hud_SetVisible( footer, pages > 1 )

	for(int i = 0; i < MAX_SHOWN_MAPS; i++)
	{
		int adjustedPageIndex = i + file.currentPage * MAX_SHOWN_MAPS
		bool invalidIndex = adjustedPageIndex >= file.m_vMaps.len()

		Hud_SetVisible( Hud_GetChild(file.panel, "MapButton" + i), !invalidIndex )

		if(!invalidIndex)
		{
			RuiSetString( Hud_GetRui( Hud_GetChild( file.panel, "MapButton" + i ) ), "modeNameText", GetUIMapName(file.m_vMaps[adjustedPageIndex]) )
			RuiSetImage( Hud_GetRui( Hud_GetChild( file.panel, "MapButton" + i ) ), "thumbnailImage", GetUIMapAsset(file.m_vMaps[adjustedPageIndex], true) )
		}
	}
}
