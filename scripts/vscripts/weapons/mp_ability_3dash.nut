global function MpAbility3Dash_Init

global function OnWeaponActivate_ability_3dash
global function OnWeaponPrimaryAttack_ability_3dash
global function OnWeaponChargeBegin_ability_3dash
global function OnWeaponChargeEnd_ability_3dash

const float PHASE_WALK_PRE_TELL_TIME = 1.5
const asset PHASE_WALK_APPEAR_PRE_FX = $"P_phase_dash_pre_end_mdl"

void function MpAbility3Dash_Init()
{
	PrecacheParticleSystem( PHASE_WALK_APPEAR_PRE_FX )
}


void function OnWeaponActivate_ability_3dash( entity weapon )
{
	#if SERVER
		entity player = weapon.GetWeaponOwner()
		EmitSoundOnEntityExceptToPlayer(player, player, "Wraith_PhaseGate_Portal_Open")

		if ( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != player.GetOffhandWeapon( OFFHAND_INVENTORY ) )
			PlayBattleChatterLineToSpeakerAndTeam( player, "bc_skydive" )
	#endif
}


var function OnWeaponPrimaryAttack_ability_3dash( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

bool function OnWeaponChargeBegin_ability_3dash( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	float chargeTime = weapon.GetWeaponSettingFloat( eWeaponVar.charge_time )
	#if SERVER
		// LockWeaponsAndMelee( player )

		// if ( weapon.HasMod( "ult_active" ) )

		// thread PhaseWalkUnphaseTell( player, chargeTime )

		// EnableCloak(player, chargeTime + 0.2, 0)
		thread DashPlayer(player, chargeTime)
		PlayerUsedOffhand( player, weapon )
	#else
	ScreenFlash( 80, 100, 140, 0, 0.4 )
	#endif
	PhaseShift( player, 0, chargeTime, eShiftStyle.Dash )
	return true
}

#if SERVER

void function DashPlayer(entity player, float chargeTime)
{
	// entity mover = CreateScriptMover(player.GetOrigin())
	// player.SetParent(mover, "REF", false)
	// player.SetPredictionEnabled( false )

	if ( GetMapName() == "mp_rr_ashs_redemption" )
	return

	vector yes
	if(player.GetInputAxisForward() || player.GetInputAxisRight())
		yes = player.GetInputAxisForward() * player.GetViewForward() + player.GetInputAxisRight() * player.GetViewRight()
	else
		yes = player.GetVelocity()

	if ( LengthSqr( yes ) < 1.0 )
	{
		vector fwd = player.GetViewForward()
		yes = <fwd.x, fwd.y, 0.0>
		if ( LengthSqr( yes ) < 0.001 )
			yes = <1.0, 0.0, 0.0>
	}
	yes = Normalize( yes )

	vector originalPos = player.GetOrigin()
	vector mins = player.GetPlayerMins()
	vector maxs = player.GetPlayerMaxs()

	TraceResults result = TraceHull( originalPos, originalPos + 600.0 * yes, mins, maxs, [player], TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( !result.startSolid )
	{
		vector destPos = result.endPos
		if ( result.fraction < 1.0 && DistanceSqr( originalPos, destPos ) > 4.0 )
			destPos = destPos - yes * 2.0

		player.SetOrigin( destPos )
		player.SetVelocity( player.GetVelocity() + 800 * yes )
	}
	else
	{
		player.SetVelocity( player.GetVelocity() + 800 * yes )
	}

	// wait chargeTime
	// player.ClearParent()
	// player.SetPredictionEnabled( true )
	// mover.Destroy()
}

#endif
void function OnWeaponChargeEnd_ability_3dash( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	#if SERVER
		foreach ( effect in weapon.w.statusEffects )
		{
			StatusEffect_Stop( player, effect )
		}
		if ( player.IsMantling() || player.IsWallRunning() || player.p.isSkydiving )
			weapon.SetWeaponPrimaryClipCount( 0 ) //Defensive fix for the fact that primary fire isn't triggered when climbing.

	#endif
}