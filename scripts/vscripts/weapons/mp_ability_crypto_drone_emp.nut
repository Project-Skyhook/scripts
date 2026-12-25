#if(true)//

//
//
//

//

global function MpAbilityCryptoDroneEMP_Init
global function OnWeaponAttemptOffhandSwitch_ability_crypto_drone_emp
global function OnWeaponPrimaryAttack_ability_crypto_drone_emp
#if SERVER
global function DroneFireEMP
#if SERVER
global function AddEMPDamageDevice
global function AddEMPDestroyDevice
global function AddEMPDisableDevice
#endif
#endif

const asset AREA_SCAN_ACTIVATION_SCREEN_FX = $"P_sonar"
const asset EMP_CHARGE_UP_FX = $"P_emp_chargeup"
const CAMERA_EMP_EXPLOSION = "exp_drone_emp"
const asset FX_EMP_BODY_HUMAN = $"P_emp_body_human"
const asset FX_EMP_SUPPORT_FX = $"P_emp_explosion"
const int MAX_SHIELD_DAMAGE = 50
const asset EMP_WARNING_FX_SCREEN = $"P_emp_screen_player"
const asset EMP_WARNING_FX_3P = $"P_emp_body_human"
const asset EMP_WARNING_FX_GROUND = $"P_emp_body_human"
const asset EMP_RADIUS_FX = $"P_emp_charge_radius_MDL"

const float EMP_TIME_TO_DETONATE = 2.6	// from wiki
const float EMP_RADIUS = 1024	// guessed

//
const string EMP_CHARGING_3P = "Char11_UltimateA_A_3p"
const string EMP_CHARGING_CRYPTO_3P = "Char11_UltimateA_A_3p"
const string EMP_CHARGING_1P = "Char11_UltimateA_A"

struct
{
	#if CLIENT
	int colorCorrection
	int screenFxHandle
	#endif //
	#if SERVER
	int empDamageArrayID
	int empDestroyArrayID
	int empDisableArrayID
	table<entity, void functionref( entity )> empDisableCallbacks
	#endif
} file

void function MpAbilityCryptoDroneEMP_Init()
{
	#if SERVER
		file.empDamageArrayID = CreateScriptManagedEntArray()
		file.empDestroyArrayID = CreateScriptManagedEntArray()
		file.empDisableArrayID = CreateScriptManagedEntArray()
	#endif

	PrecacheParticleSystem( EMP_CHARGE_UP_FX )
	PrecacheParticleSystem( FX_EMP_SUPPORT_FX )
	PrecacheImpactEffectTable( CAMERA_EMP_EXPLOSION )
	PrecacheParticleSystem( FX_EMP_BODY_HUMAN )
	PrecacheParticleSystem( EMP_WARNING_FX_SCREEN )
	PrecacheParticleSystem( EMP_WARNING_FX_3P )
	PrecacheParticleSystem( EMP_RADIUS_FX )
	RegisterSignal( "Emp_Detonated" )
	RegisterSignal( "EMP_Destroy" )
	#if CLIENT
		RegisterSignal( "EndEMPWarningFX" )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.crypto_emp_warning, EMPWarningVisualsEnabled)
		StatusEffect_RegisterDisabledCallback( eStatusEffect.crypto_emp_warning, EMPWarningVisualsDisabled )
	#endif

	#if SERVER
		AddDamageCallbackSourceID( eDamageSourceId.mp_ability_crypto_drone_emp, DroneEMP_HandleDamageSource )
	#endif
}

#if SERVER

void function DroneEMP_HandleDamageSource( entity target, var damageInfo )
{
	float duration = 2.0

	StatusEffect_AddTimed( target, eStatusEffect.move_slow, 1.0, duration, duration )
	StatusEffect_AddTimed( target, eStatusEffect.turn_slow, 1.0, duration, duration )
	StatusEffect_AddTimed( target, eStatusEffect.emp, 1.0, duration, duration )
}

void function DroneFireEMP( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	entity camera = GetPlayerCamera( owner )

	// Shouldn't have happened, give their ult charge back!
	if( !IsValid( camera ) )
	{
		weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
		return
	}

	PlayBattleChatterLineToSpeakerAndTeam( owner, "bc_super" )

	camera.Anim_Play( "drone_EMP" )


	int attachIndex = camera.LookupAttachment( "handle" )
	int fxAttachType = ( attachIndex >= 0 ) ? FX_PATTACH_POINT_FOLLOW : FX_PATTACH_ABSORIGIN_FOLLOW
	entity chargeFX = StartParticleEffectOnEntity_ReturnEntity( camera, GetParticleSystemIndex( EMP_CHARGE_UP_FX ), fxAttachType, attachIndex )
	if ( IsValid( chargeFX ) )
		SetTeam( chargeFX, camera.GetTeam() )

	// Backported control point 5 so the EMP sphere radius ring renders accurately
	entity radiusFX = StartParticleEffectOnEntity_ReturnEntity( camera, GetParticleSystemIndex( EMP_RADIUS_FX ), fxAttachType, attachIndex )
	if ( IsValid( radiusFX ) )
	{
		SetTeam( radiusFX, camera.GetTeam() )
		EffectSetControlPointVector( radiusFX, 5, < 0.49 * EMP_GetRadius( owner ) / EMP_RADIUS, 0, 0 > )
	}

	entity triggerWarning = CreateEMPWarningNotifier( camera )
	triggerWarning.SetParent( camera )

	EmitSoundOnEntity( camera, EMP_CHARGING_3P )

	thread DroneFireEMP_Thread( weapon, camera, [ triggerWarning, chargeFX, radiusFX ] )
}

entity function CreateEMPWarningNotifier(entity camera)
{
	entity trigger = CreateEntity( "trigger_cylinder" )
	trigger.SetOwner( camera.GetOwner() )
	float empRadius = EMP_GetRadius( camera.GetOwner() )
	trigger.SetRadius( empRadius )
	trigger.SetOrigin( camera.GetOrigin() )
	trigger.SetAboveHeight( empRadius / 2 )
	trigger.SetBelowHeight( empRadius / 2 )
	trigger.SetOrigin( camera.GetOrigin() )
	trigger.SetPhaseShiftCanTouch( false )
	DispatchSpawn( trigger )

	trigger.RemoveFromAllRealms()
	trigger.AddToOtherEntitysRealms( camera )

	trigger.SetEnterCallback( OnEMPWarningTriggerEnter )
	trigger.SetLeaveCallback( OnEMPWarningTriggerLeave )
	trigger.SearchForNewTouchingEntity()

	return trigger
}

void function OnEMPWarningTriggerEnter( entity trigger, entity ent )
{
	if ( !ent.IsPlayer() && !ent.IsNPC() )
		return

	StatusEffect_AddEndless( ent, eStatusEffect.crypto_emp_warning, 1.0 )
}
void function OnEMPWarningTriggerLeave( entity trigger, entity ent )
{
	if ( !ent.IsPlayer() && !ent.IsNPC() )
		return

	StatusEffect_StopAllOfType( ent, eStatusEffect.crypto_emp_warning )
}


void function DroneFireEMP_Thread( entity weapon, entity camera, array<entity> toRemove )
{
	entity owner = IsValid( camera ) ? camera.GetOwner() : null
	bool completed = false

	OnThreadEnd(
		function() : ( weapon, camera, owner, toRemove, completed )
		{
			foreach ( entity e in toRemove )
			{
				if ( IsValid( e ) )
					e.Destroy()
			}

			if ( IsValid( camera ) )
				StopSoundOnEntity( camera, EMP_CHARGING_3P )

			// Restore ultimate charge if the drone was destroyed during charge-up (authentic rule)
			if ( !completed && IsValid( weapon ) && IsValid( owner ) )
				weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
		}
	)

	if ( IsValid( camera ) )
		camera.EndSignal( "OnDestroy" )

	wait EMP_TIME_TO_DETONATE

	if ( !IsValid( camera ) || !IsValid( weapon ) )
		return

	completed = true
	owner = camera.GetOwner()
	vector pos = camera.GetOrigin()
	int cameraTeam = camera.GetTeam()
	float empRadius = EMP_GetRadius( owner )

	StartParticleEffectOnEntity( camera, GetParticleSystemIndex( FX_EMP_SUPPORT_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	PlayImpactFXTable( pos, owner, CAMERA_EMP_EXPLOSION )

	foreach ( entity target in GetPlayersNpcsInRadius( pos, empRadius ) )
	{
		StatusEffect_StopAllOfType( target, eStatusEffect.crypto_emp_warning )

		if ( target.IsPhaseShifted() )
			continue

		// Friendly teammates are unaffected; Crypto self-damages and slows if inside his own EMP
		if ( IsFriendlyTeam( target.GetTeam(), cameraTeam ) && target != owner )
			continue

		target.TakeDamage( MAX_SHIELD_DAMAGE, owner, weapon,
		{
			scriptType = DF_SHIELD_DAMAGE,
			damageSourceId = eDamageSourceId.mp_ability_crypto_drone_emp
		})
	}

	foreach ( entity target in GetTargets( pos, empRadius ) )
	{
		if ( IsFriendlyTeam( target.GetTeam(), cameraTeam ) )
			continue

		if ( target.GetScriptName() == "gas_trap" )
			target.Signal( "DirtyBomb_Disarmed" )

		if ( target.GetScriptName() == "jump_pad" )
			target.Signal( "OnDestroy" )

		if ( target.GetScriptName() == TROPHY_SYSTEM_NAME || target.GetScriptName() == TESLA_TRAP_NAME )
			target.TakeDamage( target.GetMaxHealth() + 1, owner, weapon, { damageSourceId = eDamageSourceId.mp_ability_crypto_drone_emp } )
	}

	EMP_HitRegisteredDevices( owner, weapon, pos, cameraTeam, camera )

	CryptoDrone_GiveExplosionSpeedBoost( owner )

	camera.Anim_Play( "drone_active_twitch" )
}

// Devices from other abilities that Crypto's EMP damages, destroys or disables.
void function AddEMPDamageDevice( entity device )
{
	AddToScriptManagedEntArray( file.empDamageArrayID, device )
}

// The device gets the EMP_Destroy signal and cleans itself up.
void function AddEMPDestroyDevice( entity device )
{
	AddToScriptManagedEntArray( file.empDestroyArrayID, device )
}

void function AddEMPDisableDevice( entity device, void functionref( entity ) disableCallback )
{
	AddToScriptManagedEntArray( file.empDisableArrayID, device )
	file.empDisableCallbacks[ device ] <- disableCallback
}

float function EMP_GetRadius( entity owner )
{
	return IsValid( owner ) ? EMP_RADIUS * CryptoDrone_GetRangeScale( owner ) : EMP_RADIUS
}

void function EMP_HitRegisteredDevices( entity owner, entity weapon, vector origin, int team, entity camera )
{
	foreach ( entity device in GetScriptManagedEntArrayWithinCenter( file.empDestroyArrayID, TEAM_ANY, origin, EMP_GetRadius( owner ) ) )
	{
		if ( EMP_CanHitDevice( device, team, camera ) )
			device.Signal( "EMP_Destroy", { owner = owner, source = camera } )
	}

	foreach ( entity device in GetScriptManagedEntArrayWithinCenter( file.empDamageArrayID, TEAM_ANY, origin, EMP_GetRadius( owner ) ) )
	{
		if ( EMP_CanHitDevice( device, team, camera ) )
			device.TakeDamage( 100, owner, weapon, { damageSourceId = eDamageSourceId.mp_ability_crypto_drone_emp } )
	}

	foreach ( entity device in GetScriptManagedEntArrayWithinCenter( file.empDisableArrayID, TEAM_ANY, origin, EMP_GetRadius( owner ) ) )
	{
		if ( EMP_CanHitDevice( device, team, camera ) && device in file.empDisableCallbacks )
			file.empDisableCallbacks[ device ]( device )
	}

	// Forget devices that have since been destroyed
	array<entity> expired
	foreach ( entity device, void functionref( entity ) callbackFunc in file.empDisableCallbacks )
	{
		if ( !IsValid( device ) )
			expired.append( device )
	}
	foreach ( entity device in expired )
		delete file.empDisableCallbacks[ device ]
}

bool function EMP_CanHitDevice( entity device, int team, entity camera )
{
	return IsValid( device ) && !IsFriendlyTeam( device.GetTeam(), team ) && device.DoesShareRealms( camera )
}
array<entity> function GetPlayersNpcsInRadius(vector origin, float radius)
{
	array<entity> targets = GetNPCArray()
	targets.extend(GetPlayerArray())

	array<entity> validTargets = []
	foreach(entity target in targets)
	{
		if( !IsValid( target ) || !IsAlive( target ) )
			continue

		if( Distance( target.GetOrigin(), origin ) < radius )
			validTargets.append( target )
	}
	return validTargets
}

array<entity> function GetTargets(vector origin, float radius){
	array<entity> targets = ArrayEntSphere(origin, radius)

	array<entity> validTargets = []
	foreach(entity target in targets)
	{
		if( target.IsPlayer() || target.IsNPC() || target.IsPlayerDecoy() || target.GetScriptName() == "crypto_camera")
			continue

		if (target.GetScriptName() == TROPHY_SYSTEM_NAME || target.GetScriptName() == TESLA_TRAP_NAME || target.GetScriptName() == "gas_trap")
			validTargets.append( target )

		if ( target.GetScriptName() == "jump_pad")
			validTargets.append( target )
			continue

	}
	return validTargets
}
#endif


bool function OnWeaponAttemptOffhandSwitch_ability_crypto_drone_emp( entity weapon )
{
	int ammoReq = weapon.GetAmmoPerShot()
	int currAmmo = weapon.GetWeaponPrimaryClipCount()
	if ( currAmmo < ammoReq )
		return false

	entity player = weapon.GetWeaponOwner()
	if ( player.IsPhaseShifted() )
		return false

	if ( StatusEffect_GetSeverity( player, eStatusEffect.crypto_has_camera ) == 0.0 )
	{
		#if CLIENT
		AddPlayerHint( 1.0, 0.25, $"rui/hud/tactical_icons/tactical_crypto", "#CRYPTO_ULTIMATE_CAMERA_NOT_READY" )
		#endif
		return false
	}

	if ( StatusEffect_GetSeverity( player, eStatusEffect.crypto_camera_is_recalling ) > 0.0 )
	{
		//
		return false
	}

	return true
}

var function OnWeaponPrimaryAttack_ability_crypto_drone_emp( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity weaponOwner = weapon.GetWeaponOwner()
	if ( StatusEffect_GetSeverity( weaponOwner, eStatusEffect.crypto_has_camera ) == 0.0 )
		return 0

#if SERVER
	DroneFireEMP( weapon )
#endif

	PlayerUsedOffhand( weaponOwner, weapon )

	int ammoReq = weapon.GetAmmoPerShot()
	return ammoReq
}

#if SERVER




//



//





//


















//





















//































































































#endif
/*

























































*/

#if CLIENT

void function EMPWarningVisualsEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	entity player = ent

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	thread EMPWarningFXThink( player, cockpit )
}

void function EMPWarningVisualsDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	ent.Signal( "EndEMPWarningFX" )
}

void function EMPWarningFXThink( entity player, entity cockpit )
{
	player.EndSignal( "OnDeath" )
	cockpit.EndSignal( "OnDestroy" )

	int fxHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( EMP_WARNING_FX_SCREEN ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	EffectSetIsWithCockpit( fxHandle, true )
	EmitSoundOnEntity( player, "Wattson_Ultimate_G" )
	vector controlPoint = <1,1,1>
	EffectSetControlPointVector( fxHandle, 1, controlPoint )

	//
	int fxHandleGround = StartParticleEffectOnEntity( player, GetParticleSystemIndex( EMP_WARNING_FX_GROUND ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )

	player.WaitSignal( "EndEMPWarningFX" )

	if ( EffectDoesExist( fxHandle ) )
		EffectStop( fxHandle, true, false )

	if ( EffectDoesExist( fxHandleGround ) )
		EffectStop( fxHandleGround, true, false )
}
#endif //

#endif //