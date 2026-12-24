global function Arenas_MobileHMG_Init
global function Arenas_OnWeaponActivate_weapon_mobile_hmg
global function Arenas_OnWeaponDeactivate_weapon_mobile_hmg
global function Arenas_OnWeaponPrimaryAttack_weapon_mobile_hmg
global function Arenas_OnWeaponStartZoomIn_weapon_mobile_hmg
global function Arenas_OnWeaponStartZoomOut_weapon_mobile_hmg
global function Arenas_OnWeaponZoomFOVToggle_weapon_mobile_hmg
global function Arenas_OnWeaponAttemptOffhandSwitch_weapon_mobile_hmg

#if CLIENT
global function Arenas_OnClientAnimEvent_weapon_mobile_hmg
#endif
#if SERVER
global function Arenas_ClearMobileHMGPlacement
#endif

global const string ARENAS_MOBILE_HMG = "mp_weapon_arenas_mobile_hmg"

const string ACTIVE_MOD = "mobile_hmg_active"
const string FROM_PLACEMENT_MOD = "mobile_hmg_fast_switch"
const string FROM_PLACEMENT_SIGNAL = "Arenas_StopSheilaPlacementRaise"
const string HINT_SIGNAL = "Arenas_StopMobileHMGHint"
const string TOGGLE_COMMAND = "Arenas_ToggleSheilaPlacement"
const string COOLDOWN_COMMAND = "Arenas_StowSheila"
const asset LASER_EFFECT = $"P_wpn_rampart_laser_aim_FP"
const asset CENTER_MUZZLE_FLASH = $"wpn_muzzleflash_turret_center_FP"
const string SPIN_LOOP_1P = "weapon_sheilaturret_motorloop_1p"
const string SPIN_LOOP_3P = "weapon_sheilaturret_mobile_motorloop_3p"
const string TRIGGER_1P = "weapon_sheilaturret_triggerpull"
const string TRIGGER_3P = "weapon_sheilaturret_triggerpull_3p"
const string WINDUP_1P = "weapon_sheilaturret_windup_1p"
const string WINDUP_3P = "weapon_sheilaturret_windup_3p"

#if CLIENT
struct
{
	int laser = -1
} file
#endif

void function Arenas_MobileHMG_Init()
{
	PrecacheParticleSystem( LASER_EFFECT )
	PrecacheParticleSystem( CENTER_MUZZLE_FLASH )
	RegisterSignal( HINT_SIGNAL )
	#if SERVER
		RegisterSignal( FROM_PLACEMENT_SIGNAL )
		AddClientCommandCallback( TOGGLE_COMMAND, ClientCommand_ToggleSheila )
		AddClientCommandCallback( COOLDOWN_COMMAND, ClientCommand_StowSheila )
	#elseif CLIENT
		RegisterConCommandTriggeredCallback( "+scriptCommand5", ToggleSheilaPressed )
		RegisterConCommandTriggeredCallback( "+scriptCommand3", StowSheilaPressed )
	#endif
}

void function Arenas_OnWeaponActivate_weapon_mobile_hmg( entity weapon )
{
	if ( !weapon.SetWeaponSpreadKickMinimum( -2.5 ) )
		Warning( "Arenas carried Sheila could not enable its signed spread minimum" )

	OnWeaponActivate_weapon_basic_bolt( weapon )
	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) )
		return

	#if SERVER
		if ( !weapon.HasMod( ACTIVE_MOD ) )
			weapon.AddMod( ACTIVE_MOD )
	#elseif CLIENT
		if ( owner == GetLocalViewPlayer() )
		{
			weapon.Signal( HINT_SIGNAL )
			thread ShowMobileSheilaHint( owner, weapon )
		}
	#endif
}

void function Arenas_OnWeaponDeactivate_weapon_mobile_hmg( entity weapon )
{
	StopSheilaSpin( weapon )
	#if SERVER
		weapon.Signal( FROM_PLACEMENT_SIGNAL )
	#elseif CLIENT
		StopSheilaLaser()
	#endif
}

bool function Arenas_OnWeaponAttemptOffhandSwitch_weapon_mobile_hmg( entity weapon )
{
	return GetGameState() == eGameState.Playing && weapon.GetWeaponPrimaryClipCount() > 0
}

var function Arenas_OnWeaponPrimaryAttack_weapon_mobile_hmg( entity weapon, WeaponPrimaryAttackParams params )
{
	entity owner = weapon.GetWeaponOwner()
	if ( GetGameState() != eGameState.Playing || !IsValid( owner ) || !weapon.IsWeaponInAds() || owner.GetZoomFrac() < 1.0 )
		return 0

	int ammo = weapon.GetWeaponPrimaryClipCount()
	if ( ammo <= 0 )
		return 0

	if ( ammo == weapon.GetWeaponPrimaryClipCountMax() )
		PlayerUsedOffhand( owner, weapon )
	#if SERVER
		if ( ammo == 1 )
			thread SwitchToPlacementWhenEmpty( owner, weapon )
	#endif
	return OnWeaponPrimaryAttack_weapon_basic_bolt( weapon, params )
}

void function Arenas_OnWeaponStartZoomIn_weapon_mobile_hmg( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) )
		return
	float seek = owner.GetZoomFrac() * weapon.GetWeaponSettingFloat( eWeaponVar.zoom_time_in )
	#if SERVER
		EmitSoundOnEntityExceptToPlayerWithSeek( weapon, owner, WINDUP_3P, seek )
	#elseif CLIENT
		if ( owner == GetLocalViewPlayer() )
			EmitSoundOnEntityWithSeek( weapon, WINDUP_1P, seek )
	#endif
}

void function Arenas_OnWeaponStartZoomOut_weapon_mobile_hmg( entity weapon )
{
	StopSheilaSpin( weapon )
	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) )
		return
	float seek = (1.0 - owner.GetZoomFrac()) * weapon.GetWeaponSettingFloat( eWeaponVar.zoom_time_out )
	#if SERVER
		EmitSoundOnEntityExceptToPlayerWithSeek( weapon, owner, "weapon_sheilaturret_winddown_3p", seek )
	#elseif CLIENT
		StopSheilaLaser()
		if ( owner == GetLocalViewPlayer() )
			EmitSoundOnEntityWithSeek( weapon, "weapon_sheilaturret_mobile_winddown_1p", seek )
	#endif
}

void function Arenas_OnWeaponZoomFOVToggle_weapon_mobile_hmg( entity weapon, float targetFOV )
{
	#if CLIENT
		if ( weapon.GetWeaponOwner() == GetLocalViewPlayer() )
		{
			bool defaultZoom = targetFOV == weapon.GetWeaponSettingFloat( eWeaponVar.zoom_fov )
			EmitSoundOnEntity( weapon, defaultZoom ? "weapon_sheilaturret_sightflipdown" : "weapon_sheilaturret_sightflipup" )
		}
	#endif
}

void function StopSheilaSpin( entity weapon )
{
	weapon.StopWeaponSound( SPIN_LOOP_1P )
	weapon.StopWeaponSound( SPIN_LOOP_3P )
	weapon.StopWeaponSound( TRIGGER_1P )
	weapon.StopWeaponSound( TRIGGER_3P )
	StopSoundOnEntity( weapon, WINDUP_1P )
	StopSoundOnEntity( weapon, WINDUP_3P )
}

bool function IsSheilaPlacementWeapon( entity weapon )
{
	return IsValid( weapon ) && weapon.GetWeaponClassName() == Arenas_MOUNTED_TURRET_PLACEABLE_WEAPON_NAME
}

#if SERVER
void function Arenas_ClearMobileHMGPlacement( entity player )
{
	if ( IsSheilaPlacementWeapon( player.GetOffhandWeapon( OFFHAND_RIGHT ) ) )
		player.TakeOffhandWeapon( OFFHAND_RIGHT )
}

bool function ClientCommand_ToggleSheila( entity player, array<string> args )
{
	if ( !IsAlive( player ) || GetGameState() != eGameState.Playing || player.IsMantling() || player.IsWallRunning() || player.IsWallHanging() )
		return false

	entity mobile = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
	entity active = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( mobile ) || mobile.GetWeaponClassName() != ARENAS_MOBILE_HMG || !IsValid( active ) )
		return false

	if ( active == mobile )
	{
		entity placement = player.GetOffhandWeapon( OFFHAND_RIGHT )
		if ( IsValid( placement ) && !IsSheilaPlacementWeapon( placement ) )
			return false
		if ( !IsValid( placement ) )
			player.GiveOffhandWeapon( Arenas_MOUNTED_TURRET_PLACEABLE_WEAPON_NAME, OFFHAND_RIGHT )
		player.SetActiveWeaponByName( eActiveInventorySlot.mainHand, Arenas_MOUNTED_TURRET_PLACEABLE_WEAPON_NAME )
		return true
	}

	if ( IsSheilaPlacementWeapon( active ) && mobile.GetWeaponPrimaryClipCount() > 0 )
	{
		mobile.Signal( FROM_PLACEMENT_SIGNAL )
		if ( !mobile.HasMod( FROM_PLACEMENT_MOD ) )
			mobile.AddMod( FROM_PLACEMENT_MOD )
		thread ClearSheilaPlacementRaiseMod( player, mobile )
		player.SetActiveWeaponByName( eActiveInventorySlot.mainHand, ARENAS_MOBILE_HMG )
		return true
	}
	return false
}

void function ClearSheilaPlacementRaiseMod( entity player, entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( FROM_PLACEMENT_SIGNAL )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	OnThreadEnd( void function() : ( weapon )
	{
		if ( IsValid( weapon ) && weapon.HasMod( FROM_PLACEMENT_MOD ) )
			weapon.RemoveMod( FROM_PLACEMENT_MOD )
	} )

	// Keep the modifier through activation and the special raise. The bound
	// also handles a switch that was interrupted before the raise started.
	float deadline = Time() + weapon.GetWeaponSettingFloat( eWeaponVar.raise_time ) + 0.5
	bool sawRaise = false
	while ( Time() < deadline )
	{
		WaitFrame()
		if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
			continue

		if ( weapon.GetWeaponActivity() == ACT_VM_RAISE )
			sawRaise = true
		else if ( sawRaise )
			return
	}
}

bool function ClientCommand_StowSheila( entity player, array<string> args )
{
	if ( !IsAlive( player ) || GetGameState() != eGameState.Playing )
		return false
	entity active = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	entity mobile = player.GetOffhandWeapon( OFFHAND_ULTIMATE )
	if ( !IsValid( mobile ) || mobile.GetWeaponClassName() != ARENAS_MOBILE_HMG || ( active != mobile && !IsSheilaPlacementWeapon( active ) ) )
		return false
	return SwapToLastEquippedPrimary( player )
}

void function SwitchToPlacementWhenEmpty( entity player, entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	WaitFrame()
	if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon && weapon.GetWeaponPrimaryClipCount() == 0 )
		ClientCommand_ToggleSheila( player, [] )
}
#endif

#if CLIENT
void function Arenas_OnClientAnimEvent_weapon_mobile_hmg( entity weapon, string eventName )
{
	GlobalClientEventHandler( weapon, eventName )
	if ( InPrediction() && !IsFirstTimePredicted() )
		return

	switch ( eventName )
	{
		case "rampart_turret_button_press":
		case "rampart_turret_mobile_button_press":
			weapon.EmitWeaponSound_1p3p( TRIGGER_1P, TRIGGER_3P )
			break
		case "rampart_turret_spin_up":
		case "rampart_turret_mobile_spin_up":
			weapon.EmitWeaponSound_1p3p( SPIN_LOOP_1P, SPIN_LOOP_3P )
			break
		case "muzzle_flash":
			weapon.PlayWeaponEffect( CENTER_MUZZLE_FLASH, $"", "muzzle_flash" )
			break
		case "rampart_turret_mobile_laser_on":
			entity viewModel = weapon.GetWeaponViewmodel()
			if ( IsValid( viewModel ) && weapon.GetWeaponOwner() == GetLocalViewPlayer() )
			{
				int attachment = viewModel.LookupAttachment( "LASER" )
				if ( attachment > 0 )
				{
					StopSheilaLaser()
					file.laser = StartParticleEffectOnEntity( viewModel, GetParticleSystemIndex( LASER_EFFECT ), FX_PATTACH_POINT_FOLLOW, attachment )
				}
			}
			break
	}
}

void function StopSheilaLaser()
{
	if ( file.laser < 0 )
		return
	EffectStop( file.laser, true, true )
	file.laser = -1
}

void function ShowMobileSheilaHint( entity player, entity mobile )
{
	mobile.EndSignal( HINT_SIGNAL )
	mobile.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	var hint = CreateCockpitRui( $"ui/arenas_mobile_hmg_hint.rpak" )
	RuiTrackBool( hint, "weaponIsDisabled", mobile, RUI_TRACK_WEAPON_IS_DISABLED )
	OnThreadEnd( function() : ( hint ) { RuiDestroyIfAlive( hint ) } )
	while ( true )
	{
		entity active = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( active == mobile )
			RuiSetString( hint, "hintText", "#WPN_MOBILE_HMG_SWITCH_TO_PLACEMENT" )
		else if ( IsSheilaPlacementWeapon( active ) && mobile.GetWeaponPrimaryClipCount() > 0 )
			RuiSetString( hint, "hintText", "#WPN_MOBILE_HMG_SWITCH_TO_FIRE" )
		else
			return
		WaitFrame()
	}
}

void function ToggleSheilaPressed( entity player )
{
	SendSheilaCommand( player, TOGGLE_COMMAND )
}

void function StowSheilaPressed( entity player )
{
	SendSheilaCommand( player, COOLDOWN_COMMAND )
}

void function SendSheilaCommand( entity player, string command )
{
	if ( player != GetLocalViewPlayer() || GetGameState() != eGameState.Playing )
		return
	entity active = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( IsValid( active ) && ( active.GetWeaponClassName() == ARENAS_MOBILE_HMG || IsSheilaPlacementWeapon( active ) ) )
		player.ClientCommand( command )
}
#endif
