global function MpAbilityPortableAutoLoader_Init
global function IsBallisticUltActive
global function DoesPlayerHaveAutoLoaderBuff
#if CLIENT
global function OnPrimaryWeaponStatusUpdate_FastReloadIcon
#endif
global function OnWeaponAttemptOffhandSwitch_portableAutoLoader
global function OnWeaponTossReleaseAnimEvent_ability_portable_auto_loader
global function OnWeaponActivate_ability_portable_auto_loader

const float AUTO_LOADER_DURATION = 30.0
const float AUTOLOADER_RANGE = 256.0
const vector AUTOLOADER_START_EFFECT_COLOR = <134, 182, 255>
const float AUTOLOADER_START_EFFECT_SIZE = 768.0

const float AUTOLOADER_SPEEDBOOST_SEVERITY = 0.075

const float MAX_DISTANCE = 3620 * 3620
const float ADDITIONAL_TIME = 5.0

int COCKPIT_AUTO_LOADER_SCREEN_FX
const asset AUTO_LOADER_1P_SCREEN_FX = $"P_clbr_ulti_screen"

const asset AUTO_LOADER_FLASH_FX = $"P_clbr_ulti_backpack_init"
const asset AUTO_LOADER_AURA_FX = $"P_clbr_ulti_buff_body"
const asset AUTO_LOADER_BEAM_FX = $"P_clbr_ulti_backpack_connect"
const asset AUTO_LOADER_BEAM_FX_INIT = $"P_clbr_ulti_backpack_cnct_init"

const asset AUTO_LOADER_BACKPACK_ARM_IDLE_L = $"P_clbr_ulti_backpack_arm_idle_l"
const asset AUTO_LOADER_BACKPACK_ARM_IDLE_R = $"P_clbr_ulti_backpack_arm_idle_r"
const asset AUTO_LOADER_BACKPACK_JET_IDLE = $"P_clbr_ulti_backpack_jet_idle"

const string BALLISTIC_ULT_ACTIVATED_1P = "Ballistic_Ult_Activate_1P"
const string BALLISTIC_ULT_ACTIVATED_3P_FRIENDLY = "Ballistic_Ult_Activate_3P_Friendly"
const string BALLISTIC_ULT_ACTIVATED_3P_ENEMY = "Ballistic_Ult_Activate_3P_Enemy"
const string BALLISTIC_ULT_DEACTIVATED_1P = "Ballistic_Ult_Deactivate_1P"
const string BALLISTIC_ULT_DEACTIVATED_3P_FRIENDLY = "Ballistic_Ult_Deactivate_3P_Friendly"
const string BALLISTIC_ULT_DEACTIVATED_3P_ENEMY = "Ballistic_Ult_Deactivate_3P_Enemy"
const string BALLISTIC_ULT_TEAMMATE_DEACTIVATED_3P_FRIENDLY = "Ballistic_Ult_Deactivate_Teammate_3P"
const string BALLISTIC_ULT_TEAMMATE_DEACTIVATED_3P_ENEMY = "Ballistic_Ult_Deactivate_Teammate_3P"
const string BALLISTIC_ULT_ENDING_SOON_1P = "Ballistic_Ult_5SecRemaining_1P"
const string BALLISTIC_ULT_TIME_ADDED = "Ballistic_Ult_TimeAdded_1P"
const string BALLISTIC_FRIEDNLY_NOTIFY_1P = "Ballistic_Ult_Activate_Teammate_1P"
const string BALLISTIC_FRIEDNLY_NOTIFY_3P = "Ballistic_Ult_Activate_Teammate_3P"
const string BALLISTIC_FRIENDLY_BUFF_DEACTIVATE = "Ballistic_Ult_Deactivate_Teammate_1P"


struct
{
	float autoLoaderDuration
	float additionalTime
} file

void function MpAbilityPortableAutoLoader_Init()
{
	PrecacheParticleSystem( AUTO_LOADER_1P_SCREEN_FX )
	COCKPIT_AUTO_LOADER_SCREEN_FX = PrecacheParticleSystem( AUTO_LOADER_1P_SCREEN_FX )
	PrecacheParticleSystem( AUTO_LOADER_FLASH_FX )
	PrecacheParticleSystem( AUTO_LOADER_AURA_FX )
	PrecacheParticleSystem( AUTO_LOADER_BEAM_FX )
	PrecacheParticleSystem( AUTO_LOADER_BACKPACK_ARM_IDLE_L )
	PrecacheParticleSystem( AUTO_LOADER_BACKPACK_ARM_IDLE_R )
	PrecacheParticleSystem( AUTO_LOADER_BACKPACK_JET_IDLE )
	PrecacheParticleSystem( AUTO_LOADER_BEAM_FX_INIT )

	RegisterSignal( "AutoLoaderEnded" )
	RegisterSignal( "EndUltBackpackVFX" )


	file.autoLoaderDuration = GetCurrentPlaylistVarFloat( "ballistic_ult_auto_loader_duration", AUTO_LOADER_DURATION )
	file.additionalTime = GetCurrentPlaylistVarFloat( "ballistic_ult_additional_time", ADDITIONAL_TIME )

	#if SERVER
		AddCallback_OnPlayerKilled( OnKilledWithAutoLoaderBuff )
		Bleedout_AddCallback_OnPlayerStartBleedout( OnKnockedWithAutoLoaderBuff )
	#endif

	#if CLIENT
		AddConCommandCallback( "+offhand4", AttemptSwapToSlingWhileUltIsActive )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.has_auto_loader, AutoLoaderScreenVFXEnabled )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.has_auto_loader, AutoLoaderScreenVFXDisabled )
		LegendFlag_AddChangedCallback( eLegendFlag.BALLISTIC_ULT, OnBallisticUltStatusChange )
	#endif
}

void function OnWeaponActivate_ability_portable_auto_loader( entity weapon )
{
	#if SERVER
		entity player = weapon.GetWeaponOwner()
		PlayBattleChatterLineToSpeakerAndTeam( player, "bc_super" )
	#endif
}

bool function IsBallisticUltActive( entity player )
{
	return LegendFlag_Get( player, eLegendFlag.BALLISTIC_ULT )
}

bool function DoesPlayerHaveAutoLoaderBuff( entity player )
{
	return StatusEffect_HasSeverity( player, eStatusEffect.has_auto_loader )
}

float function GetUpgradedTempestRangeMultiplier()
{
	return GetCurrentPlaylistVarFloat( "tempest_range_upgraded_multiplier", 50.0 )
}

float function GetAutoLoaderVFXRange( entity player )
{
	float result = AUTOLOADER_RANGE

		if( PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_ONE ) ) // upgrade_ballistic_ult_range
		{
			result *= GetUpgradedTempestRangeMultiplier()
		}

	return result
}

float function GetAutoLoaderRange( entity player )
{
	float result = MAX_DISTANCE

		if( PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_ONE ) ) // upgrade_ballistic_ult_range
		{
			result *= GetUpgradedTempestRangeMultiplier()
		}

	return result
}

bool function OnWeaponAttemptOffhandSwitch_portableAutoLoader( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if( IsBallisticUltActive( player ) )
		return false

	return true
}

var function OnWeaponTossReleaseAnimEvent_ability_portable_auto_loader( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	#if SERVER
		thread AutoLoader_Deploy( ownerPlayer, weapon )
		TrackingVision_CreatePOI( eTrackingVisionNetworkedPOITypes.PLAYER_ABILITY_BALLISTIC_PORTABLE_AUTO_LOADER, ownerPlayer, ownerPlayer.GetOrigin(), ownerPlayer.GetTeam(), ownerPlayer )
	#endif

	PlayerUsedOffhand( ownerPlayer, weapon )

	int ammoReq = weapon.GetAmmoPerShot()
	return ammoReq
}

#if SERVER
void function AutoLoader_Deploy( entity player, entity weapon )
{
	if ( !IsValid( player ) )
		return

	EndSignal( player, "OnDeath", "OnDestroy", "AutoLoaderEnded", "BleedOut_OnStartDying" )

	int team = player.GetTeam()

	EmitSoundOnEntityOnlyToPlayer( player, player, BALLISTIC_ULT_ACTIVATED_1P )
	EmitSoundOnEntityToTeamExceptPlayer( player, BALLISTIC_ULT_ACTIVATED_3P_FRIENDLY, team, player )
	EmitSoundOnEntityToEnemies( player, BALLISTIC_ULT_ACTIVATED_3P_ENEMY, team )

	LegendFlag_Set( player, eLegendFlag.BALLISTIC_ULT, true )

	thread ConvertSlingWeaponToGold( player )

	if( !DoesPlayerHaveAutoLoaderBuff( player ) )
	{
		thread AutoLoader_CreatePlayerEffects( player )
		thread AutoLoader_ApplyTeammateBuff_Think( player, player, file.autoLoaderDuration )
	}

	OnThreadEnd(
		function() : ( player, team, weapon )
		{
			if ( IsValid( weapon ) )
				StatusEffect_StopAllOfType( weapon, eStatusEffect.simple_timer )
			EmitSoundOnEntityOnlyToPlayer( player, player, BALLISTIC_ULT_DEACTIVATED_1P )
			EmitSoundOnEntityToTeamExceptPlayer( player, BALLISTIC_ULT_DEACTIVATED_3P_FRIENDLY, team, player )
			EmitSoundOnEntityToEnemies( player, BALLISTIC_ULT_DEACTIVATED_3P_ENEMY, team )

			LegendFlag_Set( player, eLegendFlag.BALLISTIC_ULT, false )

			if ( !IsPlayerWeaponSlingEmpty( player ) )
			{
				entity slingWeapon = GetPlayerSlingWeapon( player )
				bool shouldSetSlingActive = slingWeapon == player.GetActiveWeapon( eActiveInventorySlot.mainHand )
				int ammoLeftInClip = slingWeapon.GetWeaponPrimaryClipCount()
				bool hasBeenEnergized = slingWeapon.HasMod( "energized" )

				string slingRef = slingWeapon.GetWeaponClassName()
				Assert( slingRef != "", "Empty sling ref when player ending auto loader with a sling weapon in sling" )

				bool hasAltAmmoMod = false
				if ( slingWeapon.HasMod( "alt_ammo" ))
				{
					hasAltAmmoMod = true
				}

				{}

				player.TakeWeaponByEntNow( slingWeapon )

				GivePlayerSlingWeaponByRef( player, GetStoredPreSlingWeaponRefForPlayer( player ), shouldSetSlingActive, ammoLeftInClip, hasAltAmmoMod )

				if ( hasBeenEnergized )
				{
					entity newSlingWeapon = GetPlayerSlingWeapon( player )
					//Force energized on first pickup
					newSlingWeapon.AddMod ( "energized" )
				}
			}

			player.Signal( "AutoLoaderEnded" )
		}
	)

	float timeRemainingOnUlt = StatusEffect_GetTimeRemaining( player, eStatusEffect.has_auto_loader )

	float timerEnd = 0.0
	while ( timeRemainingOnUlt > 0 )
	{
		// The ultimate icon reads simple_timer on the weapon, including extensions.
		if ( Time() + timeRemainingOnUlt > timerEnd + 0.1 )
		{
			timerEnd = Time() + timeRemainingOnUlt
			StatusEffect_StopAllOfType( weapon, eStatusEffect.simple_timer )
			StatusEffect_AddTimed( weapon, eStatusEffect.simple_timer, 1.0, timeRemainingOnUlt, timeRemainingOnUlt )
		}
		array < entity > teammates = GetPlayerArrayOfTeam( player.GetTeam() )

		foreach ( teammate in teammates )
		{
			if ( !IsValid( teammate ) )
				continue

			if( teammate == player )
				continue

			if ( Bleedout_IsBleedingOut( teammate ) )
				continue

			if ( IsTeamRabid( team ) )
				continue

			float distanceSqr = DistanceSqr( player.GetOrigin(), teammate.GetOrigin() )
			if ( distanceSqr < ( GetAutoLoaderRange( player ) ) && !DoesPlayerHaveAutoLoaderBuff( teammate ) )
			{
				thread WarpBeamFXThread( player, teammate )
				thread AutoLoader_ApplyTeammateBuff_Think( player, teammate, timeRemainingOnUlt )
			}
		}

		WaitFrame()

		timeRemainingOnUlt = StatusEffect_GetTimeRemaining( player, eStatusEffect.has_auto_loader )
	}

	entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	while( IsValid( activeWeapon ) )
	{
		bool IsConsumable = IsBitFlagSet( activeWeapon.GetWeaponTypeFlags(), WPT_CONSUMABLE )
		if( !IsConsumable )
			break

		WaitFrame()

		activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	}

	if ( IsValid( activeWeapon ) )
	{
		entity slingWeapon = GetPlayerSlingWeapon( player )
		if( !IsValid( slingWeapon ) || slingWeapon != activeWeapon )
			return

		while ( IsValid( slingWeapon ) )
		{
			if( ( slingWeapon.GetNextAttackAllowedTime() > Time() ) )
			{
				WaitFrame()
				continue
			}
			else if( slingWeapon.IsReloading() )
			{
				WaitFrame()
				continue
			}
			else if ( false )
			{
				WaitFrame()
				continue
			}
			else if( IsWeaponSemiAuto( slingWeapon ) )
			{
				if( false )
				{
					WaitFrame()
					continue
				}
			}

			break
		}
	}
}

void function ConvertSlingWeaponToGold( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", "AutoLoaderEnded", "BleedOut_OnStartDying" )

	while( true )
	{
		entity slingWeapon = GetPlayerSlingWeapon( player )
		if ( IsValid( slingWeapon ) )
		{
			bool hasAltAmmoMod = false
			if ( slingWeapon.HasMod( "alt_ammo" ) )
			{
				hasAltAmmoMod = true
			}

			player.TakeWeaponByEntNow( slingWeapon )

			GivePlayerSlingWeaponByRef( player, GetStoredPreSlingWeaponRefForPlayer( player ), true, -1, hasAltAmmoMod, false )

			entity newSlingWeapon = GetPlayerSlingWeapon( player )

			if( !IsValid( newSlingWeapon ) )
				return

			if ( newSlingWeapon.UsesClipsForAmmo() )
				newSlingWeapon.SetWeaponPrimaryClipCount( newSlingWeapon.GetWeaponPrimaryClipCountMax() )

			bool hasEnergized = bool( GetWeaponInfoFileKeyField_GlobalInt_WithDefault( newSlingWeapon.GetWeaponClassName(), "has_energized", 0 ) )
			if ( hasEnergized )
			{
				//Force energized on first pickup
				float energizedDuration = GetWeaponInfoFileKeyField_GlobalFloat( newSlingWeapon.GetWeaponClassName(), "energized_duration" )
				newSlingWeapon.AddMod( "energized" )
			}

			return
		}
		WaitFrame()
	}
}

void function WarpBeamFXThread( entity player, entity teammate )
{
	int r_backpiston_fx_AttachmentID = player.LookupAttachment( "r_backpiston_fx" )
	int chestFocus = teammate.LookupAttachment( "CHESTFOCUS" )

	if( r_backpiston_fx_AttachmentID == 0 )
		return

	vector attachPosRight = player.GetAttachmentOrigin( r_backpiston_fx_AttachmentID )
	vector endPos = teammate.GetAttachmentOrigin( chestFocus )

	int l_backpiston_fx_AttachmentID = player.LookupAttachment( "l_backpiston_fx" )

	if( l_backpiston_fx_AttachmentID == 0 )
		return

	vector attachPosLeft = player.GetAttachmentOrigin( l_backpiston_fx_AttachmentID )

	entity r_ConnectInit
	entity l_ConnectInit

	int armIdle_r_FxId  = GetParticleSystemIndex( AUTO_LOADER_BEAM_FX_INIT )
	r_ConnectInit = StartParticleEffectOnEntityWithPos_ReturnEntity( player, armIdle_r_FxId, FX_PATTACH_ABSORIGIN_FOLLOW, r_backpiston_fx_AttachmentID, <0,0,0>, <-90,0,-90> )
	r_ConnectInit.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE | ENTITY_VISIBLE_EXCLUDE_PARENT_PLAYER
	r_ConnectInit.SetOwner( player )

	int armIdle_l_FxId  = GetParticleSystemIndex( AUTO_LOADER_BEAM_FX_INIT )
	l_ConnectInit = StartParticleEffectOnEntityWithPos_ReturnEntity( player, armIdle_l_FxId, FX_PATTACH_ABSORIGIN_FOLLOW, l_backpiston_fx_AttachmentID, <0,0,0>, <-90,0,-90> )
	l_ConnectInit.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE | ENTITY_VISIBLE_EXCLUDE_PARENT_PLAYER
	l_ConnectInit.SetOwner( player )

	entity controlPoint = CreateEntity( "info_placement_helper" )
	SetTargetName( controlPoint, UniqueString( "translocation_endPos" ) )
	controlPoint.SetOrigin( endPos )
	CopyRealmsFromTo( player, controlPoint )
	DispatchSpawn( controlPoint )

	entity beamFX = CreateEntity( "info_particle_system" )
	beamFX.SetValueForEffectNameKey( AUTO_LOADER_BEAM_FX )
	beamFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE
	beamFX.kv.cpoint1         = controlPoint.GetTargetName()
	beamFX.kv.start_active    = 1
	beamFX.SetOrigin( attachPosRight )
	CopyRealmsFromTo( player, beamFX )
	DispatchSpawn( beamFX )

	entity controlPoint2 = CreateEntity( "info_placement_helper" )
	SetTargetName( controlPoint2, UniqueString( "translocation_endPos" ) )
	controlPoint2.SetOrigin( endPos )
	CopyRealmsFromTo( player, controlPoint2 )
	DispatchSpawn( controlPoint2 )

	entity beamFXLeft = CreateEntity( "info_particle_system" )
	beamFXLeft.SetValueForEffectNameKey( AUTO_LOADER_BEAM_FX )
	beamFXLeft.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE
	beamFXLeft.kv.cpoint1         = controlPoint2.GetTargetName()
	beamFXLeft.kv.start_active    = 1
	beamFXLeft.SetOrigin( attachPosLeft )
	CopyRealmsFromTo( player, beamFXLeft )
	DispatchSpawn( beamFXLeft )

	OnThreadEnd( function () : ( beamFX, controlPoint, beamFXLeft, controlPoint2, l_ConnectInit, r_ConnectInit ) {
		if ( IsValid( beamFX ) )
			beamFX.Destroy()

		if ( IsValid( controlPoint ) )
			controlPoint.Destroy()

		if ( IsValid( beamFXLeft ) )
			beamFXLeft.Destroy()

		if ( IsValid( controlPoint2 ) )
			controlPoint2.Destroy()

		if ( IsValid( l_ConnectInit ) )
			l_ConnectInit.Destroy()

		if ( IsValid( r_ConnectInit ) )
			r_ConnectInit.Destroy()
	} )

	wait 2.0

	return
}

void function AutoLoader_CreatePlayerEffects( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", "AutoLoaderEnded", "BleedOut_OnStartDying" )

	entity pulseFx
	entity r_ArmIdleFx
	entity l_ArmIdleFx
	entity r_BackpackIdleFX
	entity l_BackpackIdleFX

	int r_backpiston_fx_AttachmentID = player.LookupAttachment( "r_backpiston_fx" )
	int pulseFxId = GetParticleSystemIndex( AUTO_LOADER_FLASH_FX )
	pulseFx = StartParticleEffectOnEntityWithPos_ReturnEntity( player, pulseFxId, FX_PATTACH_ABSORIGIN_FOLLOW, r_backpiston_fx_AttachmentID, <5,0,0>, <0,0,0> )
	pulseFx.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE
	EffectSetControlPointVector( pulseFx, 1, <10.0, GetAutoLoaderVFXRange( player ) / AUTOLOADER_START_EFFECT_SIZE, 0> )
	EffectSetControlPointVector( pulseFx, 2, AUTOLOADER_START_EFFECT_COLOR )
	pulseFx.SetOwner( player )

	int armIdle_r_FxId  = GetParticleSystemIndex( AUTO_LOADER_BACKPACK_ARM_IDLE_R )
	r_ArmIdleFx = StartParticleEffectOnEntityWithPos_ReturnEntity( player, armIdle_r_FxId, FX_PATTACH_ABSORIGIN_FOLLOW, r_backpiston_fx_AttachmentID, <0,0,0>, <-90,0,-90> )
	r_ArmIdleFx.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE | ENTITY_VISIBLE_EXCLUDE_PARENT_PLAYER
	r_ArmIdleFx.SetOwner( player )

	int l_backpiston_fx_AttachmentID = player.LookupAttachment( "l_backpiston_fx" )
	int armIdle_l_FxId  = GetParticleSystemIndex( AUTO_LOADER_BACKPACK_ARM_IDLE_L )
	l_ArmIdleFx = StartParticleEffectOnEntityWithPos_ReturnEntity( player, armIdle_l_FxId, FX_PATTACH_ABSORIGIN_FOLLOW, l_backpiston_fx_AttachmentID, <0,0,0>, <-90,0,-90> )
	l_ArmIdleFx.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE | ENTITY_VISIBLE_EXCLUDE_PARENT_PLAYER
	l_ArmIdleFx.SetOwner( player )

	int backpack_r_fx_AttachmentID = player.LookupAttachment( "c_backpack_r_fx" )
	int backpackIdleFxId  = GetParticleSystemIndex( AUTO_LOADER_BACKPACK_JET_IDLE )
	r_BackpackIdleFX = StartParticleEffectOnEntityWithPos_ReturnEntity( player, backpackIdleFxId, FX_PATTACH_ABSORIGIN_FOLLOW, backpack_r_fx_AttachmentID, <0,0,0>, <0,0,0> )
	r_BackpackIdleFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE | ENTITY_VISIBLE_EXCLUDE_PARENT_PLAYER
	r_BackpackIdleFX.SetOwner( player )

	int backpack_l_fx_AttachmentID = player.LookupAttachment( "c_backpack_l_fx" )
	l_BackpackIdleFX = StartParticleEffectOnEntityWithPos_ReturnEntity( player, backpackIdleFxId, FX_PATTACH_ABSORIGIN_FOLLOW, backpack_l_fx_AttachmentID, <0,0,0>, <0,0,0> )
	l_BackpackIdleFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE | ENTITY_VISIBLE_EXCLUDE_PARENT_PLAYER
	l_BackpackIdleFX.SetOwner( player )

	OnThreadEnd(
		function() : ( pulseFx, r_ArmIdleFx, l_ArmIdleFx, r_BackpackIdleFX, l_BackpackIdleFX  )
		{
			if( IsValid( pulseFx ) )
				pulseFx.Destroy()

			if( IsValid( r_ArmIdleFx ) )
				r_ArmIdleFx.Destroy()

			if( IsValid( l_ArmIdleFx ) )
				l_ArmIdleFx.Destroy()

			if( IsValid( r_BackpackIdleFX ) )
				r_BackpackIdleFX.Destroy()

			if( IsValid( l_BackpackIdleFX ) )
				l_BackpackIdleFX.Destroy()
		}
	)

	WaitForever()
}

struct AutoLoaderReserve
{
	int count
	bool finite
}

// Tempest uses the weapon's own reserve. An empty stockpile still blocks reloads
// even when the engine is set to leave the reserve untouched.
void function AutoLoader_BuffWeapon( entity weapon, table<entity, AutoLoaderReserve> reserves )
{
	if ( weapon in reserves || weapon.HasMod( "crate" ) )
		return

	LootData data = SURVIVAL_GetLootDataFromWeapon( weapon )
	if ( data.tier == eLootTier.HEIRLOOM || data.lootTags.contains( "crate" ) || !GetWeaponMods_Global( weapon.GetWeaponClassName() ).contains( "auto_loader" ) )
		return

	AutoLoaderReserve reserve
	reserve.count = weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
	reserve.finite = weapon.HasMod( "survival_finite_ammo" )
	reserves[weapon] <- reserve
	if ( reserve.finite )
		weapon.RemoveMod( "survival_finite_ammo" )
	weapon.AddMod( "auto_loader" )
	weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, weapon.GetWeaponPrimaryAmmoCountMax( AMMOSOURCE_STOCKPILE ) )
}

void function AutoLoader_ApplyTeammateBuff_Think( entity ballisticPlayer, entity teammate, float buffTime )
{
	if ( !IsValid( ballisticPlayer ) )
		return

	if ( !IsValid( teammate ) || !teammate.IsPlayer() )
		return

	if( ballisticPlayer != teammate )
		EndSignal( ballisticPlayer, "OnDeath", "OnDestroy" )
	EndSignal( teammate, "OnDeath", "OnDestroy", "AutoLoaderEnded", "BleedOut_OnStartDying" )

	StatusEffect_AddTimed( teammate, eStatusEffect.has_auto_loader, 1.0, buffTime, 0.5 )

	if ( teammate != ballisticPlayer )
	{
		EmitSoundOnEntityOnlyToPlayer( teammate, teammate, BALLISTIC_FRIEDNLY_NOTIFY_1P )
		EmitSoundOnEntityToTeamExceptPlayer( teammate, BALLISTIC_FRIEDNLY_NOTIFY_3P, teammate.GetTeam(), teammate )
	}

	bool fiveSecondWarningSet = false

	int AttachmentID = teammate.LookupAttachment( "CHESTFOCUS" )
	int fxid         = GetParticleSystemIndex( AUTO_LOADER_AURA_FX )

	entity fxHandle = StartParticleEffectOnEntity_ReturnEntity( teammate, fxid, FX_PATTACH_POINT_FOLLOW, AttachmentID )
	fxHandle.SetOwner( teammate )
	fxHandle.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE

	table<entity, AutoLoaderReserve> reserves
	foreach ( weapon in SURVIVAL_GetPrimaryWeaponsIncludingSling( teammate ) )
		AutoLoader_BuffWeapon( weapon, reserves )

	PassByReferenceInt speedBoostHandle
	speedBoostHandle.value = SE_INVALID_HANDLE

	OnThreadEnd(
		function() : ( teammate, fxHandle, ballisticPlayer, speedBoostHandle, reserves )
		{
			foreach ( weapon, reserve in reserves )
			{
				if ( IsValid( weapon ) && weapon.HasMod( "auto_loader" ) )
				{
					weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, reserve.count )
					weapon.RemoveMod( "auto_loader" )
					if ( reserve.finite )
						weapon.AddMod( "survival_finite_ammo" )
				}
			}

			if ( IsValid( fxHandle ) )
				EffectStop( fxHandle )

			StatusEffect_StopAllOfType( teammate, eStatusEffect.has_auto_loader )
			StatusEffect_Stop( teammate, speedBoostHandle.value )
			StopSoundOnEntity( teammate, BALLISTIC_ULT_ENDING_SOON_1P )
			StopSoundOnEntity( teammate, BALLISTIC_FRIEDNLY_NOTIFY_1P )

			if ( teammate != ballisticPlayer )
			{
				EmitSoundOnEntityToTeamExceptPlayer( teammate, BALLISTIC_ULT_TEAMMATE_DEACTIVATED_3P_FRIENDLY, teammate.GetTeam(), teammate )
				EmitSoundOnEntityToEnemies( teammate, BALLISTIC_ULT_TEAMMATE_DEACTIVATED_3P_ENEMY, teammate.GetTeam() )
				EmitSoundOnEntityOnlyToPlayer( teammate, teammate, BALLISTIC_FRIENDLY_BUFF_DEACTIVATE )

				if( IsValid( teammate ) )
					teammate.Signal( "AutoLoaderEnded" )
			}
		}
	)

	entity previousWeapon
	while ( DoesPlayerHaveAutoLoaderBuff( teammate ) )
	{
		entity weapon = teammate.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( IsValid( weapon ) )
		{
			bool isMountedTurret = weapon.GetWeaponClassName() == MOUNTED_TURRET_WEAPON_NAME

			int weaponFlags = weapon.GetWeaponTypeFlags()
			if ( !weapon.IsWeaponOffhand() && (weaponFlags & WPT_PRIMARY) != 0 && !isMountedTurret && weapon != previousWeapon )
				AutoLoader_BuffWeapon( weapon, reserves )
			previousWeapon = weapon

			if( speedBoostHandle.value == SE_INVALID_HANDLE && weapon.HasMod( "auto_loader" ) )
			{
				speedBoostHandle.value = StatusEffect_AddEndless( teammate, eStatusEffect.speed_boost, AUTOLOADER_SPEEDBOOST_SEVERITY )
			}
			else if( speedBoostHandle.value != SE_INVALID_HANDLE && !weapon.HasMod( "auto_loader" ) )
			{
				StatusEffect_Stop( teammate, speedBoostHandle.value )
				speedBoostHandle.value = SE_INVALID_HANDLE
			}
		}
		else
		{
			if( speedBoostHandle.value != SE_INVALID_HANDLE )
			{
				StatusEffect_Stop( teammate, speedBoostHandle.value )
				speedBoostHandle.value = SE_INVALID_HANDLE
			}
		}

		float timeRemainingOnUlt = StatusEffect_GetTimeRemaining( teammate, eStatusEffect.has_auto_loader )

		if ( timeRemainingOnUlt < 5.0 && !fiveSecondWarningSet )
		{
			EmitSoundOnEntityOnlyToPlayer( teammate, teammate, BALLISTIC_ULT_ENDING_SOON_1P )
			fiveSecondWarningSet = true
		}
		else if ( timeRemainingOnUlt > 5.0 && fiveSecondWarningSet )
		{
			fiveSecondWarningSet = false
			StopSoundOnEntity( teammate, BALLISTIC_ULT_ENDING_SOON_1P )
		}

		if( teammate.IsCloaked( true ) || teammate.IsPhaseShifted() )
			fxHandle.kv.VisibilityFlags = ENTITY_VISIBLE_TO_NOBODY
		else
			fxHandle.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE

		WaitFrame()
	}
}

void function OnKilledWithAutoLoaderBuff( entity victim, entity attacker, var damageInfo )
{
	if ( !IsValid( attacker ) )
		return

	if( !DoesPlayerHaveAutoLoaderBuff( attacker ) )
		return

	if ( !Bleedout_IsBleedingOut( victim ) )
	{
		ApplyTimeIncreaseToUlt( victim, attacker, damageInfo )
	}
}

void function OnKnockedWithAutoLoaderBuff( entity victim, entity attacker, var damageInfo )
{
	if ( !IsValid( attacker ) )
		return

	if( !DoesPlayerHaveAutoLoaderBuff( attacker ) )
		return

	ApplyTimeIncreaseToUlt( victim, attacker, damageInfo )
}

void function ApplyTimeIncreaseToUlt( entity victim, entity attacker, var damageInfo )
{
	int team = attacker.GetTeam()
	array<entity> teammates = GetPlayerArrayOfTeam_Alive( team )

	foreach ( teammate in teammates )
	{
		if ( DoesPlayerHaveAutoLoaderBuff( teammate ) )
		{
			float timeRemaining = StatusEffect_GetTimeRemaining( teammate, eStatusEffect.has_auto_loader )
			float buffTime      = timeRemaining + file.additionalTime

			StatusEffect_StopAllOfType( teammate, eStatusEffect.has_auto_loader )
			StatusEffect_AddTimed( teammate, eStatusEffect.has_auto_loader, 1.0, buffTime, 0.5 )
			EmitSoundOnEntityOnlyToPlayer( teammate, teammate, BALLISTIC_ULT_TIME_ADDED )

			Remote_CallFunction_Replay( teammate, "ServerCallback_ShowUltTimeIncreasedHint", teammate, file.additionalTime )

		}
	}
}
#endif //SERVER

#if CLIENT
void function OnPrimaryWeaponStatusUpdate_FastReloadIcon( var weaponRui, int seconds )
{
	if ( seconds > 0 )
	{
		RuiSetBool( weaponRui, "showPassiveBonusIconAmmo", true )
		RuiSetImage( weaponRui, "passiveBonusIconAmmo", $"rui/hud/ultimate_icons/ultimate_ballistic" )
		RuiSetBool( weaponRui, "showUltimateBonusWeaponInfo", true )
		RuiSetString( weaponRui, "ultimateBonusWeaponInfoText", Localize( "#MOD_FAST_RELOAD_NAME" ) + "   " + Localize( "#TIME_REMAINING_SECONDS", string( seconds ) ) )
	}
	else
	{
		RuiSetBool( weaponRui, "showPassiveBonusIconAmmo", false )
		RuiSetImage( weaponRui, "passiveBonusIconAmmo", $"" )
		RuiSetBool( weaponRui, "showUltimateBonusWeaponInfo", false )
		RuiSetString( weaponRui, "ultimateBonusWeaponInfoText", "" )
	}
}

void function AttemptSwapToSlingWhileUltIsActive( entity player )
{
	if ( player != GetLocalViewPlayer() || IsPlayerWeaponSlingEmpty( player ) || IsPlayerHoldingSlingWeapon( player ) || !IsBallisticUltActive( player ) )
		return

	AttemptWeaponSlingSwap( player )
}

void function AutoLoaderScreenVFXEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged )
		return

	entity viewPlayer = GetLocalViewPlayer()
	if ( ent != viewPlayer )
		return

	thread AutoLoader_1PFX_Thread( viewPlayer )
}

void function AutoLoaderScreenVFXDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	ent.Signal( "AutoLoaderEnded" )
}

void function AutoLoader_1PFX_Thread( entity player )
{
	player.EndSignal( "OnDeath", "OnDestroy", "BleedOut_OnStartDying", "AutoLoaderEnded" )

	int fxHandle
	fxHandle = StartParticleEffectOnEntityWithPos( player, COCKPIT_AUTO_LOADER_SCREEN_FX, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, player.EyePosition(), <0, 0, 0> )
	EffectSetIsWithCockpit( fxHandle, true )
	EffectSetControlPointVector( fxHandle, 1, <255, 255, 255> )
	EffectSetControlPointVector( fxHandle, 3, <0.8,0.8,0.8> )

	OnThreadEnd(
		function() : ( fxHandle )
		{
			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, false, true )
		}
	)

	for ( ;; )
	{
		if ( !EffectDoesExist( fxHandle ) )
			break

		EffectSetControlPointVector( fxHandle, 1, <1.0, 999, 0> )

		WaitFrame()
	}
}

void function OnBallisticUltStatusChange( entity player, bool ultIsActive )
{
	player.SetPoseParameter( "characterScriptParam", ultIsActive ? 1.0 : 0.0 )
}
#endif //CLIENT
