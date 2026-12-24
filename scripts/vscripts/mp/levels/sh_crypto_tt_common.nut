//=========================================================
//	mp/levels/sh_crypto_tt_common.nut
//	Kings Canyon MU2 Crypto Map Room Satellite Scan
//	Backported from Season 21 Respawn logic for Skyhook
//=========================================================

global function CryptoTT_Init

const float CRYPTO_TT_BUTTON_USE_TIME = 5.0
const float CRYPTO_TT_MAP_SCAN_DELAY = 45.0
const float CRYPTO_TT_PREFIRE_TIME = 1.27

#if SERVER
const float CRYPTO_TT_SAT_BLEND_FIRE = 10.0
const float CRYPTO_TT_SAT_BLEND_BASE = 0.0
const float CRYPTO_TT_INPUT_DELAY = 0.5
const float CRYPTO_TT_POSE_DECAY_TIME = 10.0
const float CRYPTO_TT_ENEMY_REVEAL_PULSES = 3
const float CRYPTO_TT_ENEMY_PULSE_INTERVAL = 5.0
#endif

struct
{
	vector cryptoHoloMapOrigin
	entity cryptoHoloMapEnt
	float  mapScanCooldown = CRYPTO_TT_MAP_SCAN_DELAY

	#if SERVER
		entity cryptoSatProp
		bool   satelliteBlendThinkActive = false
		float  satelliteBlendThinkTarget = 0.0
		bool   scanUseSucceeded = false
	#endif
} file

void function CryptoTT_Init()
{
	AddCallback_EntitiesDidLoad( CryptoTT_EntitiesDidLoad )
}

void function CryptoTT_EntitiesDidLoad()
{
	if ( !GetCurrentPlaylistVarBool( "crypto_map_scan_enabled", true ) )
		return

	array< entity > holoMapRaw = GetEntArrayByScriptName( "crypto_tt_holo_map_center" )
	array< entity > switchRaw = GetEntArrayByScriptName( "crypto_map_switch" )
	if ( switchRaw.len() == 0 )
		return

	file.mapScanCooldown = GetCurrentPlaylistVarFloat( "crypto_map_scan_cooldown_override", CRYPTO_TT_MAP_SCAN_DELAY )

	if ( holoMapRaw.len() > 0 && IsValid( holoMapRaw[ 0 ] ) )
	{
		file.cryptoHoloMapEnt = holoMapRaw[ 0 ]
		file.cryptoHoloMapOrigin = file.cryptoHoloMapEnt.GetOrigin()
	}
	else
	{
		file.cryptoHoloMapOrigin = switchRaw[ 0 ].GetOrigin()
	}

	entity cryptoTTSwitch = switchRaw[ 0 ]
	CryptoTT_SetButtonUsable( cryptoTTSwitch )

	#if SERVER
		array< entity > satRaw = GetEntArrayByScriptName( "crypto_tt_satellite_prop" )
		if ( satRaw.len() > 0 && IsValid( satRaw[ 0 ] ) )
		{
			file.cryptoSatProp = satRaw[ 0 ]
			thread PlayAnim( file.cryptoSatProp, "crypto_satellite_dish_idle" )
		}
	#endif
}

void function CryptoTT_SetButtonUsable( entity prop )
{
	if ( !IsValid( prop ) )
		return

	#if SERVER
		CryptoTT_SetButtonUsable_Server( prop )
	#endif

	AddCallback_OnUseEntity( prop, CryptoTT_OnUse )
	SetCallback_CanUseEntityCallback( prop, CryptoTT_CanUse )
}

#if SERVER
void function CryptoTT_SetButtonUsable_Server( entity switchEnt )
{
	switchEnt.SetUsable()
	switchEnt.SetFadeDistance( 100000 )
	switchEnt.SetUsableByGroup( "pilot" )
	switchEnt.AddUsableValue( USABLE_CUSTOM_HINTS | USABLE_BY_OWNER | USABLE_BY_PILOTS | USABLE_BY_ENEMIES )
	switchEnt.SetUsablePriority( USABLE_PRIORITY_LOW )
	switchEnt.SetUsePrompts( "Hold %use_long% to Activate Satellite Scan", "Hold %use_long% to Activate Satellite Scan" )
	switchEnt.SetSkin( 0 )
}
#endif

bool function CryptoTT_CanUse( entity user, entity button )
{
	if ( !IsValid( user ) || !IsValid( button ) )
		return false

	if ( Bleedout_IsBleedingOut( user ) )
		return false

	if ( user.ContextAction_IsActive() )
		return false

	entity activeWeapon = user.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( IsValid( activeWeapon ) && activeWeapon.IsWeaponOffhand() )
		return false

	if ( button.e.isBusy )
		return false

	return true
}

void function CryptoTT_OnUse( entity panel, entity user, int useInputFlags )
{
	if ( ( useInputFlags & USE_INPUT_LONG ) == 0 )
		return

	ExtendedUseSettings settings
	settings.duration = CRYPTO_TT_BUTTON_USE_TIME
	settings.useInputFlag = IN_USE_LONG
	settings.successSound = "lootVault_Access"

	#if CLIENT
		settings.loopSound = "survival_titan_linking_loop"
		settings.displayRuiFunc = DisplayHoldUseRUIForCryptoTTSatellite
		settings.displayRui = $"ui/s25/health_use_progress.rpak"
		settings.icon = $"rui/hud/gametype_icons/survival/data_knife"
		settings.hint = "ACTIVATING SATELLITE SCAN"
	#endif

	#if SERVER
		settings.startFunc = CryptoTTScan_UseStart
		settings.successFunc = CryptoTTScan_UseSuccess
		settings.endFunc = CryptoTTScan_UseEnd
		settings.exclusiveUse = true
		settings.movementDisable = true
		settings.holsterWeapon = true
	#endif

	thread ExtendedUse( panel, user, settings )
}

#if CLIENT
void function DisplayHoldUseRUIForCryptoTTSatellite( entity ent, entity player, var rui, ExtendedUseSettings settings )
{
	RuiSetBool( rui, "isVisible", true )
	RuiSetImage( rui, "icon", settings.icon )
	RuiSetGameTime( rui, "startTime", Time() )
	RuiSetGameTime( rui, "endTime", Time() + settings.duration )
	RuiSetString( rui, "hintKeyboardMouse", settings.hint )
	RuiSetString( rui, "hintController", settings.hint )
}
#endif

#if SERVER
vector function CryptoTT_GetExteriorSoundOrigin()
{
	if ( IsValid( file.cryptoSatProp ) )
	{
		int attach = file.cryptoSatProp.LookupAttachment( "sat_center" )
		if ( attach > 0 )
			return file.cryptoSatProp.GetAttachmentOrigin( attach ) + ( file.cryptoSatProp.GetAttachmentUp( attach ) * 320.0 )
		return file.cryptoSatProp.GetOrigin() + < 0, 0, 320 >
	}
	return file.cryptoHoloMapOrigin + < 0, 0, 320 >
}

vector function CryptoTT_GetInteriorSoundOrigin()
{
	return file.cryptoHoloMapOrigin + < 0, 0, 128 >
}

void function CryptoTTScan_UseStart( entity button, entity player, ExtendedUseSettings settings )
{
	file.scanUseSucceeded = false
	file.satelliteBlendThinkTarget = CRYPTO_TT_SAT_BLEND_FIRE
	if ( IsValid( file.cryptoSatProp ) && !file.satelliteBlendThinkActive )
		thread CryptoTT_SatelliteWarmupPoseParamsThink()

	EmitSoundAtPosition( TEAM_UNASSIGNED, CryptoTT_GetInteriorSoundOrigin(), "Canyonlands_Cryto_TT_Warmup_Sequence", button )
	EmitSoundAtPosition( TEAM_UNASSIGNED, CryptoTT_GetExteriorSoundOrigin(), "Canyonlands_Cryto_TT_Warmup_Sequence_Exterior", button )
}

void function CryptoTTScan_UseSuccess( entity button, entity player, ExtendedUseSettings settings )
{
	file.scanUseSucceeded = true
	thread CryptoTTScan_UseSuccess_Thread( button, player )
}

void function CryptoTTScan_UseEnd( entity button, entity player, ExtendedUseSettings settings )
{
	if ( file.scanUseSucceeded )
	{
		thread CryptoTTScan_KeepUnusableAfterSuccess( button )
		return
	}

	EmitSoundAtPosition( TEAM_UNASSIGNED, CryptoTT_GetInteriorSoundOrigin(), "Canyonlands_Cryto_TT_Warmup_Sequence_Interrupt", button )
	EmitSoundAtPosition( TEAM_UNASSIGNED, CryptoTT_GetExteriorSoundOrigin(), "Canyonlands_Cryto_TT_Warmup_Sequence_Exterior_Interrupt", button )
	file.satelliteBlendThinkTarget = CRYPTO_TT_SAT_BLEND_BASE
}

void function CryptoTTScan_KeepUnusableAfterSuccess( entity button )
{
	WaitFrame()
	if ( IsValid( button ) )
	{
		button.UnsetUsable()
		button.SetSkin( 1 )
	}
}

void function CryptoTT_SatelliteWarmupPoseParamsThink()
{
	if ( !IsValid( file.cryptoSatProp ) )
		return

	int poseID = file.cryptoSatProp.LookupPoseParameterIndex( "transition" )
	if ( poseID < 0 )
		return

	file.satelliteBlendThinkActive = true
	float poseParamValue = 0.0
	float lastBlendTarget = -1.0
	float blendPoseEndTime = Time()
	float blendPoseStartTime = Time()
	float blendPoseGraphStartValue = 0.0

	while ( IsValid( file.cryptoSatProp ) )
	{
		if ( lastBlendTarget != file.satelliteBlendThinkTarget )
		{
			blendPoseGraphStartValue = poseParamValue
			if ( file.satelliteBlendThinkTarget == CRYPTO_TT_SAT_BLEND_FIRE )
			{
				blendPoseEndTime = Time() + CRYPTO_TT_BUTTON_USE_TIME
				blendPoseStartTime = Time() + CRYPTO_TT_INPUT_DELAY
			}
			else
			{
				float timeToBase = ( poseParamValue / CRYPTO_TT_SAT_BLEND_FIRE ) * CRYPTO_TT_POSE_DECAY_TIME
				blendPoseEndTime = Time() + timeToBase
				blendPoseStartTime = Time()
			}
		}

		poseParamValue = GraphCapped( Time(), blendPoseStartTime, blendPoseEndTime, blendPoseGraphStartValue, file.satelliteBlendThinkTarget )
		lastBlendTarget = file.satelliteBlendThinkTarget
		file.cryptoSatProp.SetPoseParameter( poseID, poseParamValue )

		if ( poseParamValue == CRYPTO_TT_SAT_BLEND_BASE || poseParamValue == CRYPTO_TT_SAT_BLEND_FIRE )
			break

		WaitFrame()
	}

	file.satelliteBlendThinkActive = false
}

void function CryptoTTScan_UseSuccess_Thread( entity button, entity player )
{
	if ( !IsValid( button ) )
		return

	EndSignal( button, "OnDestroy" )

	vector intSoundOrg = CryptoTT_GetInteriorSoundOrigin()
	EmitSoundAtPosition( TEAM_UNASSIGNED, intSoundOrg, "Canyonlands_Scr_Cryto_TT_Prefire_Sequence", button )

	if ( IsValid( file.cryptoSatProp ) )
		thread AnimateCryptoTTSatellite()

	button.UnsetUsable()
	button.SetSkin( 1 )

	wait CRYPTO_TT_PREFIRE_TIME

	StopSoundAtPosition( intSoundOrg, "Canyonlands_Scr_Cryto_TT_Prefire_Sequence" )
	EmitSoundAtPosition( TEAM_UNASSIGNED, intSoundOrg, "Canyonlands_Scr_Cryto_TT_Fire_Sequence_3P", button )
	EmitSoundAtPosition( TEAM_UNASSIGNED, CryptoTT_GetExteriorSoundOrigin(), "Canyonlands_Scr_Cryto_TT_Fired_Distant", button )

	if ( IsValid( player ) )
	{
		int activatingTeam = player.GetTeam()
		thread CryptoTT_RevealEnemiesToTeam( activatingTeam )

		int currentStage = SURVIVAL_GetCurrentDeathFieldStage()
		if ( currentStage >= 0 )
			Pathfinder_SurveySuccess( button, player )
	}

	thread CryptoTTScan_SetUsableAfterDelay( button, file.mapScanCooldown )

	wait 5.0
	EmitSoundAtPosition( TEAM_UNASSIGNED, intSoundOrg, "Canyonlands_Scr_Cryto_TT_Cooldown", button )
	EmitSoundAtPosition( TEAM_UNASSIGNED, CryptoTT_GetExteriorSoundOrigin(), "Canyonlands_Scr_Cryto_TT_Cooldown_Exterior", button )
}

void function CryptoTT_RevealEnemiesToTeam( int team )
{
	for ( int pulse = 0; pulse < CRYPTO_TT_ENEMY_REVEAL_PULSES; pulse++ )
	{
		array< entity > squad = GetPlayerArrayOfTeam( team )
		array< entity > enemies
		foreach ( entity p in GetPlayerArray_Alive() )
		{
			if ( IsValid( p ) && p.GetTeam() != team )
				enemies.append( p )
		}

		foreach ( entity teammate in squad )
		{
			if ( !IsValid( teammate ) )
				continue

			foreach ( entity enemy in enemies )
				Remote_CallFunction_NonReplay( teammate, "ServerCallback_SUR_PingMinimap", enemy.GetOrigin(), CRYPTO_TT_ENEMY_PULSE_INTERVAL, 400.0, 60.0, 1 )
		}

		wait CRYPTO_TT_ENEMY_PULSE_INTERVAL
	}
}

void function AnimateCryptoTTSatellite()
{
	if ( !IsValid( file.cryptoSatProp ) )
		return

	waitthread PlayAnim( file.cryptoSatProp, "crypto_satellite_dish_activate" )
	if ( !IsValid( file.cryptoSatProp ) )
		return

	file.satelliteBlendThinkTarget = CRYPTO_TT_SAT_BLEND_BASE
	int poseID = file.cryptoSatProp.LookupPoseParameterIndex( "transition" )
	if ( poseID >= 0 )
		file.cryptoSatProp.SetPoseParameter( poseID, 0.0 )
	thread PlayAnim( file.cryptoSatProp, "crypto_satellite_dish_idle" )
}

void function CryptoTTScan_SetUsableAfterDelay( entity button, float delay )
{
	wait delay
	if ( IsValid( button ) )
		CryptoTT_SetButtonUsable_Server( button )
}
#endif // SERVER
