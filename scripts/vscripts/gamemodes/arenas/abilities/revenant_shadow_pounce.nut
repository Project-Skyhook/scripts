#if SERVER
global function Arenas_EquipShadowPounceForTest
#endif
global function Arenas_ShadowPounce_Init
global function Arenas_Pounce_CanUse
global function Arenas_Pounce_Prep
global function Arenas_Pounce_Cancel
global function Arenas_Pounce_Toss
global function Arenas_Pounce_Release
global function Arenas_Pounce_Deactivate

const asset POUNCE_CHARGE = $"P_rev_reborn_FP_tac_charge_hands"
const asset POUNCE_ARMS = $"P_rev_reborn_FP_tac_charge_arms"
const asset POUNCE_FULL = $"P_rev_reborn_FP_tac_full_charge"
const asset POUNCE_IDLE = $"P_rev_reborn_FP_tac_Idle_hands"
const asset POUNCE_LAUNCH = $"P_rev_reborn_FP_tac_activation_hands"
const asset POUNCE_CHARGE_3P = $"P_rev_reborn_3p_tac_charge_hands"
const asset POUNCE_LAUNCH_3P = $"P_rev_reborn_3p_tac_activation_hands"
const asset POUNCE_JUMP = $"P_rev_reborn_3p_tac_activate_jump"
const asset POUNCE_TRAIL = $"P_rev_tac_jump_3P_body_trail"

const float POUNCE_CHARGE_TIME = 1.3
const float POUNCE_STOW_MIN = 0.2
const float POUNCE_WALL_LOCK = 0.75
const string POUNCE_END = "Arenas_PounceEnd"
const string POUNCE_LEAVE_HOLD = "Arenas_PounceLeaveHold"

struct
{
	table<entity, float> charge
	table<entity, bool> flying
} file

void function Arenas_ShadowPounce_Init()
{
	RegisterSignal( POUNCE_END )
	RegisterSignal( POUNCE_LEAVE_HOLD )
	foreach ( asset effect in [ POUNCE_CHARGE, POUNCE_ARMS, POUNCE_FULL, POUNCE_IDLE, POUNCE_LAUNCH, POUNCE_CHARGE_3P, POUNCE_LAUNCH_3P, POUNCE_JUMP, POUNCE_TRAIL ] )
		PrecacheParticleSystem( effect )
	PrecacheWeapon( "mp_ability_arenas_shadow_pounce" )
}

#if SERVER
// Explicit local testing only. The normal Arenas loadout still grants Silence.
void function Arenas_EquipShadowPounceForTest( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) || !Arenas_AreAbilitiesEnabled() )
		return
	if ( IsValid( player.GetOffhandWeapon( OFFHAND_TACTICAL ) ) )
		player.TakeOffhandWeapon( OFFHAND_TACTICAL )
	player.GiveOffhandWeapon( "mp_ability_arenas_shadow_pounce", OFFHAND_TACTICAL, [] )
}

void function Pounce_AddFX( array<entity> effects, entity player, entity target, asset effect, string attachment )
{
	if ( !IsValid( target ) )
		return
	int index = target.LookupAttachment( attachment )
	if ( index <= 0 )
		return
	entity fx = StartParticleEffectOnEntity_ReturnEntity( target, GetParticleSystemIndex( effect ), FX_PATTACH_POINT_FOLLOW, index )
	if ( !IsValid( fx ) )
		return
	effects.append( fx )
	fx.SetOwner( player )
	fx.kv.VisibilityFlags = target == player ? (ENTITY_VISIBLE_TO_FRIENDLY | ENTITY_VISIBLE_TO_ENEMY) : ENTITY_VISIBLE_TO_OWNER
	CopyRealmsFromTo( player, fx )
}

void function Pounce_StopFX( array<entity> effects )
{
	foreach ( entity fx in effects )
	{
		if ( IsValid( fx ) )
		{
			EffectStop( fx )
			fx.Destroy()
		}
	}
	effects.clear()
}
#endif

bool function Arenas_Pounce_CanUse( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	return IsValid( player ) && IsAlive( player ) && !(weapon in file.flying)
}

void function Arenas_Pounce_Prep( entity weapon, WeaponTossPrepParams params )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return
	#if CLIENT
		if ( !InPrediction() || !IsFirstTimePredicted() )
			return
	#endif
	weapon.Signal( POUNCE_END )
	weapon.w.startChargeTime = Time() + weapon.GetWeaponSettingFloat( eWeaponVar.toss_pullout_time )
	weapon.w.wasFired = false
	weapon.EmitWeaponSound_1p3p( "Revenant_Pounce_Windup_1P", "Revenant_Pounce_Windup_3P" )
	thread Pounce_Hold( player, weapon )
	#if SERVER
		thread Pounce_WatchCancel( player, weapon )
	#endif
}

void function Pounce_Hold( entity player, entity weapon )
{
	EndSignal( player, "OnDeath", "OnDestroy" )
	EndSignal( weapon, "OnDestroy", POUNCE_END, POUNCE_LEAVE_HOLD )
	array<entity> effects
	array<entity> charging
	int wallLock = -1
	#if SERVER
		wallLock = StatusEffect_AddEndless( player, eStatusEffect.disable_wall_run_and_double_jump, 1.0 )
	#endif
	OnThreadEnd( void function() : ( weapon, player, wallLock, effects, charging )
	{
		#if SERVER
			if ( IsValid( player ) )
				StatusEffect_Stop( player, wallLock )
			Pounce_StopFX( charging )
			Pounce_StopFX( effects )
		#endif
		if ( IsValid( weapon ) )
		{
			StopSoundOnEntity( weapon, "Revenant_Pounce_Windup_1P" )
			StopSoundOnEntity( weapon, "Revenant_Pounce_Windup_3P" )
		}
	} )
	#if SERVER
		entity view = player.GetViewModelEntity()
		foreach ( string hand in [ "L_HAND", "R_HAND" ] )
		{
			Pounce_AddFX( charging, player, view, POUNCE_CHARGE, hand )
			Pounce_AddFX( effects, player, player, POUNCE_CHARGE_3P, hand )
		}
	#endif
	wait weapon.GetWeaponSettingFloat( eWeaponVar.toss_pullout_time ) + POUNCE_CHARGE_TIME
	#if SERVER
		Pounce_StopFX( charging )
		foreach ( string hand in [ "L_HAND", "R_HAND" ] )
		{
			Pounce_AddFX( effects, player, view, POUNCE_FULL, hand )
			Pounce_AddFX( effects, player, view, POUNCE_IDLE, hand )
		}
	#endif
	#if CLIENT
		if ( player == GetLocalViewPlayer() )
			EmitSoundOnEntity( player, "Revenant_Pounce_FullyCharged_1P" )
	#endif
	WaitForever()
}

var function Arenas_Pounce_Cancel( entity weapon, WeaponPrimaryAttackParams params )
{
	weapon.Signal( POUNCE_LEAVE_HOLD )
	if ( weapon in file.charge )
		delete file.charge[weapon]
	if ( weapon.w.startChargeTime < 0.0 )
		return 0
	weapon.w.startChargeTime = -1.0
	weapon.EmitWeaponSound_1p3p( "Revenant_Pounce_Cancel_1P", "Revenant_Pounce_Cancel_3P" )
	return 0
}

void function Arenas_Pounce_Deactivate( entity weapon )
{
	weapon.Signal( POUNCE_LEAVE_HOLD )
	if ( weapon in file.charge )
		delete file.charge[weapon]
}

var function Arenas_Pounce_Toss( entity weapon, WeaponPrimaryAttackParams params )
{
	weapon.Signal( POUNCE_LEAVE_HOLD )
	if ( weapon.w.startChargeTime < 0.0 )
		return 0
	float fraction = Clamp( (Time() - weapon.w.startChargeTime) / POUNCE_CHARGE_TIME, 0.0, 1.0 )
	file.charge[weapon] <- fraction
	return weapon.GetAmmoPerShot()
}

#if SERVER
// S21 takes the pitch at launch and the charge at release. Looking down
// onto nearby ground changes the pitch before the upward adjustment.
vector function Pounce_Velocity( entity player, float fraction )
{
	vector aim = player.EyeAngles()
	float pitch = aim.x
	if ( pitch >= 20.0 )
	{
		vector eye = player.EyePosition()
		TraceResults floor = TraceLine( eye, eye + AnglesToForward( aim ) * 200.0, [player], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
		if ( IsValid( floor.hitEnt ) )
			pitch = 15.0
	}
	float speed = 700.0 + 450.0 * fraction
	if ( pitch >= -15.0 && pitch <= 75.0 )
		aim.x = pitch - 35.0
	else if ( pitch < -15.0 )
	{
		aim.x = pitch - GraphCapped( pitch, -15.0, -80.0, 35.0, 0.0 )
		speed /= GraphCapped( pitch, -15.0, -80.0, 1.0, 1.5 )
	}
	return AnglesToForward( aim ) * speed
}
#endif

var function Arenas_Pounce_Release( entity weapon, WeaponPrimaryAttackParams params )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) || !IsAlive( player ) || weapon in file.flying || weapon.w.startChargeTime < 0.0 )
		return 0
	#if CLIENT
		if ( !InPrediction() || !IsFirstTimePredicted() )
			return 0
	#endif
	weapon.Signal( POUNCE_LEAVE_HOLD )
	float fraction = weapon in file.charge ? file.charge[weapon] : 0.0
	if ( weapon in file.charge )
		delete file.charge[weapon]
	weapon.w.wasFired = true
	#if SERVER
		vector velocity = Pounce_Velocity( player, fraction )
		player.Zipline_Stop()
		player.ClearTraverse()
		StatusEffect_AddTimed( player, eStatusEffect.disable_wall_run_and_double_jump, 1.0, POUNCE_WALL_LOCK, 0.0 )
		player.SetVelocity( velocity )
		player.ViewPunch( player.GetCenter(), 35.0, -35.0, 5.0 )
		thread Pounce_Flight( player, weapon )
	#endif
	weapon.EmitWeaponSound_1p3p( "revenant_pounce_launch_1p", "revenant_pounce_launch_3p" )
	PlayerUsedOffhand( player, weapon )
	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

#if SERVER
void function Pounce_RestorePrimary( entity player, entity weapon )
{
	if ( !IsValid( player ) || !IsAlive( player ) || player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
		return
	entity latest = player.GetLatestPrimaryWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( latest ) )
		latest = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 )
	if ( IsValid( latest ) && latest != weapon && latest.GetWeaponOwner() == player )
		player.SetActiveWeaponByName( eActiveInventorySlot.mainHand, latest.GetWeaponClassName() )
}

// In S3 the melee flag alone can leave a primed toss queued until key-up.
void function Pounce_WatchCancel( entity player, entity weapon )
{
	EndSignal( player, "OnDeath", "OnDestroy", "BleedOut_OnStartDying" )
	EndSignal( weapon, "OnDestroy", POUNCE_END, POUNCE_LEAVE_HOLD )
	while ( !player.IsInputCommandHeld( IN_MELEE ) )
		WaitFrame()
	weapon.w.startChargeTime = -1.0
	weapon.EmitWeaponSound_1p3p( "Revenant_Pounce_Cancel_1P", "Revenant_Pounce_Cancel_3P" )
	Pounce_RestorePrimary( player, weapon )
	weapon.Signal( POUNCE_LEAVE_HOLD )
}

void function Pounce_Flight( entity player, entity weapon )
{
	EndSignal( player, "OnDeath", "OnDestroy", "BleedOut_OnStartDying" )
	EndSignal( weapon, "OnDestroy", POUNCE_END )
	float start = Time()
	file.flying[weapon] <- true
	array<entity> effects
	OnThreadEnd( void function() : ( player, weapon, effects )
	{
		Pounce_StopFX( effects )
		if ( weapon in file.flying )
			delete file.flying[weapon]
		if ( IsValid( player ) )
			StopSoundOnEntity( player, "Revenant_Pounce_AirborneMvmt_3p" )
		if ( IsValid( weapon ) )
		{
			if ( weapon.IsInCustomActivity() )
				weapon.StopCustomActivity()
			if ( weapon.HasMod( "pounce_in_flight" ) )
				weapon.RemoveMod( "pounce_in_flight" )
			Pounce_RestorePrimary( player, weapon )
		}
	} )
	foreach ( string hand in [ "L_HAND", "R_HAND" ] )
	{
		Pounce_AddFX( effects, player, player.GetViewModelEntity(), POUNCE_LAUNCH, hand )
		Pounce_AddFX( effects, player, player, POUNCE_LAUNCH_3P, hand )
	}
	Pounce_AddFX( effects, player, player, POUNCE_JUMP, "CHESTFOCUS" )
	Pounce_AddFX( effects, player, player, POUNCE_TRAIL, "CHESTFOCUS" )
	EmitSoundOnEntityExceptToPlayer( player, player, "Revenant_Pounce_AirborneMvmt_3p" )
	weapon.AddMod( "pounce_in_flight" )
	WaitFrame()
	while ( Time() - start < 8.0 && weapon.GetWeaponOwner() == player )
	{
		if ( player.IsZiplining() )
			return
		if ( Time() - start >= POUNCE_STOW_MIN && ( player.IsOnGround() || player.IsSliding() ) )
		{
			weapon.EmitWeaponSound_1p3p( "Arenas_Rev_Pounce_Land_1P", "Arenas_Rev_Pounce_Land_3P" )
			return
		}
		// S3 has no ACT_VM_POST_TOSS_LOOP. The private rig assigns that loop to idle.
		if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
		{
			player.SetSelectedOffhand( eActiveInventorySlot.mainHand, weapon )
			player.DeployWeapon()
			if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
				player.SetActiveWeaponByName( eActiveInventorySlot.mainHand, weapon.GetWeaponClassName() )
		}
		if ( !weapon.IsInCustomActivity() && weapon.Anim_HasActivity( "ACT_VM_IDLE" ) )
			weapon.StartCustomActivity( "ACT_VM_IDLE", WCAF_NONE )
		WaitFrame()
	}
}
#endif

