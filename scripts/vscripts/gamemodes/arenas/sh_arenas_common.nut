#if(CLIENT)
global function UICallback_Arenas_UpdateMenuInfo
global function UIToClient_ArenasBuyMenuShow
global function UIToClient_ArenasBuyMenuHide
global function UIToClient_ArenasBuyMenuOpen
global function UIToClient_ArenasBuyMenuClose
global function Arenas_PopulateTeamRuis

const string SOUND_STORE_OPEN		= "ui_arenas_ingame_inventory_Open"
const string SOUND_STORE_CLOSE		= "ui_arenas_ingame_inventory_Close"
#endif

#if(CLIENT)

void function UICallback_Arenas_UpdateMenuInfo( var playerLoadout, var squadmateLoadout0, var squadmateLoadout1 )
{
	if ( IsLobby() )
		return

	var playerRui		= Hud_GetRui( playerLoadout )

	array<var> squadmateRuis
	squadmateRuis.append( Hud_GetRui( squadmateLoadout0 ) )
	squadmateRuis.append( Hud_GetRui( squadmateLoadout1 ) )

	Arenas_PopulatePlayerLoadouts( playerRui, squadmateRuis )
}

void function UIToClient_ArenasBuyMenuShow()
{

}

void function UIToClient_ArenasBuyMenuHide()
{

}

void function UIToClient_ArenasBuyMenuOpen()
{
	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
		return

	EmitSoundOnEntity( localPlayer, SOUND_STORE_OPEN )
	if ( DEV_Arenas_IsWeaponBrowserOpen() )
		return
	if ( !IsArenaMode() )
		return

	Arenas_OnBuyMenuOpen()
	localPlayer.ClientCommand( "Arenas_OnBuyMenuOpen" )
}

void function UIToClient_ArenasBuyMenuClose()
{
	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
		return

	EmitSoundOnEntity( localPlayer, SOUND_STORE_CLOSE )
	if ( DEV_Arenas_IsWeaponBrowserOpen() )
		return
	if ( !IsArenaMode() )
		return

	thread Arenas_OnBuyMenuClose()
	localPlayer.ClientCommand( "Arenas_OnBuyMenuClose" )
}


void function Arenas_PopulateTeamRuis( var rui, int team, array<entity> teamPlayers, string side )
{
	int INTRO_MAX_SLOTS = 3
	ArrayRemoveInvalid( teamPlayers )

	if ( side == "L" )
	{
		entity player = GetLocalClientPlayer()
		if ( IsValid( player ) && player.GetTeam() == team )
		{
			teamPlayers.removebyvalue( player )
			teamPlayers.insert( 0, player )
		}
	}

	// The single right-hand frame reads R3. The local frame reads L1.
	bool mirrorSolo = side == "R" && GetCurrentPlaylistVarInt( "max_team_size", 3 ) == 1 && teamPlayers.len() <= 1
	for ( int i=0; i<INTRO_MAX_SLOTS; i++ )
	{
		int slot = mirrorSolo ? INTRO_MAX_SLOTS - 1 - i : i
		if ( teamPlayers.len() > slot )
		{
			entity player = teamPlayers[ slot ]
			PopulateCharacterRui( rui, player, i, side )
		}
		else
		{
			PopulateCharacterRui( rui, null, i, side )
		}
	}
}

void function PopulateCharacterRui( var rui, entity player, int i, string side )
{
	ItemFlavor ornull characterOrNull = null
	if ( IsValid( player ) )
	{
		if ( LoadoutSlot_IsReady( ToEHI( player ), Loadout_CharacterClass() ) )
			characterOrNull = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_CharacterClass() )
		else
		{
			// A replicated player can precede its character loadout (including
			// bots). Use the actual player class until that loadout arrives.
			foreach ( ItemFlavor candidate in GetAllCharacters() )
				if ( CharacterClass_GetSetFile( candidate ) == player.GetPlayerSettings() )
				{
					characterOrNull = candidate
					break
				}
		}
	}
	if ( characterOrNull != null )
	{
		ItemFlavor character = expect ItemFlavor( characterOrNull )
		RuiSetImage( rui, "portraitImage_" + side + (i+1), CharacterClass_GetGalleryPortrait( character ) )
		RuiSetBool( rui, "portraitImageVisible_" + side + (i+1), true )
		RuiSetImage( rui, "portraitBackground_" + side + (i+1), CharacterClass_GetGalleryPortraitBackground( character ) )
		RuiSetString( rui, "portraitText_" + side + (i+1), player.GetPlayerName() )
		RuiTrackInt( rui, "portraitTeamMemberIndex_" + side + (i+1), player, RUI_TRACK_PLAYER_TEAM_MEMBER_INDEX )
		RuiTrackInt( rui, "respawnStatus_" + side + (i+1), player, RUI_TRACK_SCRIPT_NETWORK_VAR_INT, GetNetworkedVariableIndexSafe( "respawnStatus" ) )
	}
	else
	{
		RuiSetBool( rui, "portraitImageVisible_" + side + (i+1), false )
	}
}

#endif
