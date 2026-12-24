// Ported from Apex Recharged for the Arenas ability variants.
#if SERVER || CLIENT || UI
global function Arenas_LobaTacticalTranslocation_LevelInit
#endif

#if SERVER || CLIENT
global function Arenas_OnProjectileCollision_ability_translocation
	global function Arenas_OnWeaponAttemptOffhandSwitch_ability_translocation
global function Arenas_OnWeaponActivate_ability_translocation
global function Arenas_OnWeaponDeactivate_ability_translocation
global function Arenas_OnWeaponTossPrep_ability_translocation
global function Arenas_OnWeaponToss_ability_translocation
global function Arenas_OnWeaponTossReleaseAnimEvent_ability_translocation
global function Arenas_OnWeaponRedirectProjectile_ability_translocation
#endif

#if CLIENT
global function Arenas_ServerToClient_Translocation_ClientProjectilePlantedHandler
global function Arenas_ServerToClient_Translocation_TeleportFailed
global function Arenas_ServerToClient_Translocation_StartVisualEffect
global function Arenas_ServerToClient_Translocation_ProjectileRedirected
#endif

#if SERVER || CLIENT
const asset TRANSLOCATION_WARP_SCREEN_FX = $"P_ability_warp_screen"
const asset TRANSLOCATION_WARP_BEAM_FX = $"P_ability_warp_travel"
const asset TRANSLOCATION_WARP_WORLD_FX = $"P_warp_imp_default"
const asset TRANSLOCATION_DROP_TO_GROUND_MARKER_FX = $"P_wrp_trl_grnd"
const asset TRANSLOCATION_DROP_TO_GROUND_ACTIVATE_FX = $"P_warp_proj_drop"
const asset TRANSLOCATION_DROP_TO_GROUND_DESTINATION_FX = $"P_warp_proj_drop_grnd"

const bool TRANSLOCATION_DEBUG = false
const float TRANSLOCATION_DEBUG_TIMEOUT = 40
const int MAX_BACKUP_CANDIDATE_SPOTS = 2 // If our trigger position failed, how many backup points should we test?
const bool TRANSLOCATION_DO_VERIFICATION = true // if we should verify our spot again - really only turn false if you need to debug the first canputplayerinsafespot
const bool TRANSLOCATION_ADDITIONAL_DEBUG = false

const float RUI_MAX_RANGE = 67.0                 //tied to projectile_launch_speed
const float RUI_MAX_RANGE_UPGRADED_AMOUNT = 10.0 //tied to projectile_launch_speed




const bool FORCE_TELEPORT_FAIL = false
#endif


#if CLIENT
enum eLobaCrosshairStage
{
	// This needs to match LOBA_CROSSHAIR_STAGE_* in loba.rui
	HELD = 0
	TOSSED = 1
	REDIRECTED = 2
	PLANTED = 3
	TELEPORTED = 4
	FAILED = 5
}
#endif


struct
{
	int lifecycleAuditCount = 0
	table<entity, bool> plantedStateByWeapon
	table<entity, bool> redirectedStateByWeapon
}file



#if SERVER || CLIENT || UI
void function Arenas_LobaTacticalTranslocation_LevelInit()
{
	#if SERVER || CLIENT
		PrecacheParticleSystem( TRANSLOCATION_WARP_BEAM_FX )
		PrecacheParticleSystem( TRANSLOCATION_WARP_WORLD_FX )

		RegisterNetworkedVariable( "Arenas_Translocation_ActiveProjectile", SNDC_PLAYER_EXCLUSIVE, SNVT_ENTITY )

		Remote_RegisterClientFunction( "Arenas_ServerToClient_Translocation_ClientProjectilePlantedHandler", "entity", "entity" )
		Remote_RegisterClientFunction( "Arenas_ServerToClient_Translocation_TeleportFailed", "entity" )
		Remote_RegisterClientFunction( "Arenas_ServerToClient_Translocation_StartVisualEffect" )
		Remote_RegisterClientFunction( "Arenas_ServerToClient_Translocation_ProjectileRedirected", "entity" )

		RegisterSignal( "Translocation_Deactivate" )

		AddCallback_PlayerCanUseZipline( CanUseZipline )
	#endif

	#if SERVER
		RegisterSignal( "Translocation_StopWarpBeamFX" )
	#endif

	#if CLIENT
		RegisterSignal( "Translocation_StopVisualEffect" )
		RegisterSignal( "Translocation_RedirectProjectile" )
		PrecacheParticleSystem( TRANSLOCATION_WARP_SCREEN_FX )
		PrecacheParticleSystem( TRANSLOCATION_DROP_TO_GROUND_MARKER_FX )
		PrecacheParticleSystem( TRANSLOCATION_DROP_TO_GROUND_ACTIVATE_FX )
		PrecacheParticleSystem( TRANSLOCATION_DROP_TO_GROUND_DESTINATION_FX )

		// The bracelet's animation events and ScriptAnimWindow settings use
		// these original names during draw, hold, release and recovery.
		PrecacheParticleSystem( $"P_warp_brac_end" )
		PrecacheParticleSystem( $"P_warp_brac_end_fail" )
		PrecacheParticleSystem( $"P_warp_brac_land" )
		PrecacheParticleSystem( $"P_warp_brac_loop_gear" )
		PrecacheParticleSystem( $"P_warp_brac_loop_gear_2" )
		PrecacheParticleSystem( $"P_warp_brac_loop_gear_3" )
		PrecacheParticleSystem( $"P_warp_brac_ring_drop" )
		PrecacheParticleSystem( $"P_warp_brac_ring_hld" )
		PrecacheParticleSystem( $"P_warp_brac_ring_hld_fail" )
		PrecacheParticleSystem( $"P_warp_brac_toss_arm" )
	#endif
}
#endif


#if SERVER || CLIENT
// Temporary bounded transition trace. No per-frame logging or gameplay changes.
void function LobaLifecycleAudit( string event, entity owner, entity weapon )
{
#if DEVELOPER
	if ( GetDeveloperLevel() <= 0 )
		return

	#if CLIENT
		// Cleanup can run after the weapon loses its owner. Native activity
		// getters then throw and would abort the actual OnThreadEnd cleanup.
		if ( !IsValid( owner ) || owner != GetLocalClientPlayer() || !IsValid( weapon ) || weapon.GetWeaponOwner() != owner )
			return
	#endif
	if ( file.lifecycleAuditCount >= 128 )
		return
	file.lifecycleAuditCount++
	string activeName = "NULL"
	if ( IsValid( owner ) )
	{
		entity active = owner.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( IsValid( active ) )
			activeName = active.GetWeaponClassName()
	}
	int clip = IsValid( weapon ) ? weapon.GetWeaponPrimaryClipCount() : -1
	int activity = IsValid( weapon ) ? weapon.GetWeaponActivity() : -1
	#if SERVER
		int locks = IsValid( owner ) ? owner.GetWeaponDisableFlags() : -1
		printt( "[LobaLife] SERVER", event, Time(), activeName, "clip", clip, "activity", activity, "locks", locks )
	#elseif CLIENT
		printt( "[LobaLife] CLIENT", event, Time(), activeName, "clip", clip, "activity", activity, "prediction", InPrediction() )
	#endif
#endif
}
#endif


#if SERVER || CLIENT
bool function Arenas_OnWeaponAttemptOffhandSwitch_ability_translocation( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()

	if ( !IsPlayerTranslocationPermitted( owner ) )
		return false

	return true
}
#endif


#if SERVER || CLIENT
void function Arenas_OnWeaponActivate_ability_translocation( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	Assert( IsValid( owner ) )

	// S3 lowers the bracelet during flight. Reselecting that same weapon for
	// the original pickup animation must not reset its live projectile or
	// start a second lifetime (and a second weapon lock).
	if ( IsValid( GetCurrentTranslocationProjectile( owner, weapon ) ) )
	{
		LobaLifecycleAudit( "activate-existing-flight", owner, weapon )
		return
	}

	#if SERVER
		weapon.w.translocate_initialProjectile = null
		weapon.w.translocate_redirectedProjectile = null
		weapon.w.translocate_hasProjectilePlanted = false
		weapon.w.translocate_wasTeleportSuccessState = null
		weapon.w.translocate_projectileThrowPathTaken.clear()
	#elseif CLIENT
		if ( !(InPrediction() && IsFirstTimePredicted()) )
			return

		weapon.w.translocate_predictedInitialProjectile = null
		weapon.w.translocate_predictedRedirectedProjectile = null
		if ( weapon in file.redirectedStateByWeapon )
			delete file.redirectedStateByWeapon[weapon]
		if ( weapon in file.plantedStateByWeapon )
			file.plantedStateByWeapon[weapon] = false
		else
			file.plantedStateByWeapon[weapon] <- false
	#endif

	LobaLifecycleAudit( "activate-thread", owner, weapon )
	thread TranslocationLifetimeThread( owner, weapon )
}
#endif


#if SERVER || CLIENT
void function Arenas_OnWeaponDeactivate_ability_translocation( entity weapon )
{
	LobaLifecycleAudit( "deactivate-entry", weapon.GetWeaponOwner(), weapon )

	#if TRANSLOCATION_ADDITIONAL_DEBUG
		entity weaponOwner = weapon.GetOwner()
		string ownerName = IsValid( weaponOwner ) ? weaponOwner.GetPlayerName() : "NULL"
	#endif

	#if CLIENT
		if ( !InPrediction() )
		{
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION:(" + ownerName + ") Client not in prediction when deactivating weapon" )
			#endif
			return
		}
	#endif

	#if TRANSLOCATION_ADDITIONAL_DEBUG
		printt( "TRANSLOCATION:(" + ownerName + ") Weapon deactivated" )
	#endif

	// S3 has no native toss_has_post_loop state and lowers this offhand
	// immediately after release. The projectile owns the flight lifetime.
	entity owner = weapon.GetWeaponOwner()
	if ( IsValid( owner ) && IsValid( GetCurrentTranslocationProjectile( owner, weapon ) ) )
	{
		LobaLifecycleAudit( "deactivate-flight-retained", owner, weapon )
		return
	}
	Signal( weapon, "Translocation_Deactivate" )
	#if SERVER
		thread Translocation_RestoreMainWeaponAfterLowering( owner, weapon )
	#endif
}
#endif


#if SERVER
// S3 can finish the later bracelet lowering animation with no active normal
// weapon while still selecting the tactical. Normal selection clears that
// native offhand state. Defer until the lowering callback has returned.
void function Translocation_RestoreMainWeaponAfterLowering( entity owner, entity weapon, bool restoreAfterPickup = false )
{
	if ( !IsValid( owner ) || !IsValid( weapon ) )
		return
	EndSignal( owner, "OnDeath" )
	EndSignal( weapon, "OnDestroy" )
	WaitFrame()

	if ( !IsAlive( owner ) || owner.GetOffhandWeapon( OFFHAND_TACTICAL ) != weapon )
		return
	if ( owner.GetWeaponDisableFlags() != 0 )
		return
	if ( !IsPlayerTranslocationPermitted( owner ) || IsValid( GetCurrentTranslocationProjectile( owner, weapon ) ) )
		return
	entity activeWeapon = owner.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( IsValid( activeWeapon ) && (activeWeapon != weapon || !restoreAfterPickup) )
		return

	entity latestWeapon = owner.GetLatestPrimaryWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( latestWeapon ) )
		latestWeapon = owner.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 )
	if ( !IsValid( latestWeapon ) || latestWeapon == weapon || latestWeapon.GetWeaponOwner() != owner )
		return

	owner.SetActiveWeaponByName( eActiveInventorySlot.mainHand, latestWeapon.GetWeaponClassName() )
	LobaLifecycleAudit( "main-hand-restored", owner, weapon )
}
#endif


#if SERVER || CLIENT
void function TranslocationLifetimeThread( entity owner, entity weapon )
{
	EndSignal( owner, "OnDeath" )
	EndSignal( weapon, "OnDestroy" )
	EndSignal( weapon, "Translocation_Deactivate" )

	string ownerName = IsValid( owner ) ? owner.GetPlayerName() : "NULL"

	var rui
	#if CLIENT
		rui = CreateFullscreenRui( $"ui/crosshair_loba_translocation.rpak", 500 )
		RuiSetFloat( rui, "weaponGrenadeDistToImpact", 0.0 )
		RuiSetFloat( rui, "estimatedMaxDist", GetLobaTacticalEstimatedMaxDistance( owner ) )
		float nextHeldDistanceUpdate = 0.0


		// The original S9 crosshair owns its localized hint. It does not
		// expose the later upgrade-only locString argument.

	#endif

	bool[1] haveLockedForToss = [false]
	bool[1] havePlayedPickup = [false]
	float pickupDeadline = -1.0
	int lastRecoveryActivity = -1

	OnThreadEnd( void function() : ( owner, weapon, rui, haveLockedForToss, havePlayedPickup, ownerName ) {
		LobaLifecycleAudit( "lifetime-end", owner, weapon )
		#if TRANSLOCATION_ADDITIONAL_DEBUG
			printt( "TRANSLOCATION:(" + ownerName + ") Translocation lifetime thread end" )
		#endif

		if ( IsValid( owner ) )
		{
			if ( haveLockedForToss[0] )
			{
				#if SERVER
					if ( weapon.w.translocate_wallClimbBlockStatusEffectID != null )
					{
						StatusEffect_Stop( owner, expect int( weapon.w.translocate_wallClimbBlockStatusEffectID ) )
						weapon.w.translocate_wallClimbBlockStatusEffectID = null

						Assert( weapon.w.translocate_doubleJumpBlockStatusEffectID != null )
						StatusEffect_Stop( owner, expect int( weapon.w.translocate_doubleJumpBlockStatusEffectID ) )
						weapon.w.translocate_doubleJumpBlockStatusEffectID = null

						Assert( weapon.w.translocate_wallHangBlockStatusEffectID != null )
						StatusEffect_Stop( owner, expect int( weapon.w.translocate_wallHangBlockStatusEffectID ) )
						weapon.w.translocate_wallHangBlockStatusEffectID = null

						if ( !GetLobaTacticalAllowMantle() )
							EnableMantle( owner )
					}
					// S3's static compiler cannot call the later
					// EnableWeaponTypes entity extension from this script.
					// The target-native lock helper safely restores weapon
					// switching and melee when the bracelet lifecycle ends.
					UnlockWeaponsAndMelee( owner )
					LobaLifecycleAudit( "unlocked", owner, weapon )
					thread Translocation_RestoreMainWeaponAfterLowering( owner, weapon, havePlayedPickup[0] )
				#endif
			}
		}

		#if CLIENT
			if ( weapon in file.plantedStateByWeapon )
				delete file.plantedStateByWeapon[weapon]
			if ( weapon in file.redirectedStateByWeapon )
				delete file.redirectedStateByWeapon[weapon]
			RuiDestroyIfAlive( rui )
		#endif
	} )

	while ( true )
	{
		#if CLIENT
			if ( owner != GetLocalClientPlayer() || weapon.GetWeaponOwner() != owner )
				break
		#endif
		// S3 exposes the currently raised offhand through mainHand while it is
		// active; GetOffhandActiveSlot was added in a later engine build.
		entity currentActiveOffhandWeapon = owner.GetActiveWeapon( eActiveInventorySlot.mainHand )
		entity currentProjectile = GetCurrentTranslocationProjectile( owner, weapon )
		// The source pickup lasts 2.212s; BraceletOn occurs at 1.667s. The
		// projectile disappears near 0.4s, before that wrist animation ends.
		// Keep the authored failure/finger-wag animation raised after the
		// unsuccessful projectile is destroyed, using the same bounded recovery.
		int recoveryActivity = weapon.GetWeaponActivity()
		bool pickupActive = weapon.IsInCustomActivity() && ( recoveryActivity == ACT_VM_PICKUP || recoveryActivity == ACT_VM_MISSCENTER )
		if ( pickupActive && (pickupDeadline < 0.0 || recoveryActivity != lastRecoveryActivity) )
		{
			lastRecoveryActivity = recoveryActivity
			havePlayedPickup[0] = true
			pickupDeadline = Time() + clamp( weapon.GetCustomActivityDuration(), 0.0, 3.0 )
			LobaLifecycleAudit( recoveryActivity == ACT_VM_MISSCENTER ? "failure-recovery-begin" : "pickup-recovery-begin", owner, weapon )
		}
		bool finishPickup = pickupActive && Time() < pickupDeadline

		// Preserve the single existing lock until pickup finishes, with a
		// hard deadline so a stuck native custom activity cannot strand it.
		if ( haveLockedForToss[0] && !IsValid( currentProjectile ) && !finishPickup )
		{
			LobaLifecycleAudit( "flight-complete", owner, weapon )
			break
		}
		if ( currentActiveOffhandWeapon != weapon && !IsValid( currentProjectile ) && !finishPickup )
		{
			LobaLifecycleAudit( "active-mismatch", owner, weapon )
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				string offhandWeaponName = IsValid( currentActiveOffhandWeapon ) ? currentActiveOffhandWeapon.GetWeaponClassName() : "NULL"
				printt( "TRANSLOCATION:(" + ownerName + ") Current active weapon in the offhand slot " + offhandWeaponName + " does not match this weapon " + weapon.GetWeaponClassName() )
			#endif
			break
		}

		#if CLIENT
			int crosshairStage = eLobaCrosshairStage.HELD
		#endif

		if ( IsValid( currentProjectile ) )
		{
			#if CLIENT
				if ( weapon in file.plantedStateByWeapon && file.plantedStateByWeapon[weapon] )
					crosshairStage = eLobaCrosshairStage.PLANTED
				else if ( weapon in file.redirectedStateByWeapon && file.redirectedStateByWeapon[weapon] )
					crosshairStage = eLobaCrosshairStage.REDIRECTED
				else
					crosshairStage = eLobaCrosshairStage.TOSSED
			#endif

			if ( !haveLockedForToss[0] )
			{
				#if SERVER // (dw): These disables aren't predicted, which may lead to small mispredictions

					Assert( weapon.w.translocate_wallClimbBlockStatusEffectID == null )
					weapon.w.translocate_wallClimbBlockStatusEffectID = StatusEffect_AddEndless( owner, eStatusEffect.disable_wall_run, 1.0 )

					Assert( weapon.w.translocate_doubleJumpBlockStatusEffectID == null )
					weapon.w.translocate_doubleJumpBlockStatusEffectID = StatusEffect_AddEndless( owner, eStatusEffect.disable_double_jump, 1.0 )

					Assert( weapon.w.translocate_wallHangBlockStatusEffectID == null )
					weapon.w.translocate_wallHangBlockStatusEffectID = StatusEffect_AddEndless( owner, eStatusEffect.disable_automantle_hang, 1.0 )

					if ( !GetLobaTacticalAllowMantle() )
						DisableMantle( owner )
					// Use the target-native S3 lock helper. Later builds pass
					// a debug-source string and toggle weapon-type masks here,
					// neither of which is available to this static compiler.
					LockWeaponsAndMelee( owner )
					LobaLifecycleAudit( "locked-projectile", owner, weapon )

				#endif

				haveLockedForToss[0] = true
			}
		}
		else
		{
			#if CLIENT
				if ( weapon.GetWeaponActivity() == ACT_VM_PICKUP )
					crosshairStage = eLobaCrosshairStage.TELEPORTED
				else if ( weapon.GetWeaponActivity() == ACT_VM_MISSCENTER )
					crosshairStage = eLobaCrosshairStage.FAILED
			#endif
		}

		#if CLIENT
			RuiSetInt( rui, "stage", crosshairStage )
			// The RUI converts engine units to meters. Use the native
			// grenade preview while held and the actual bracelet in flight.
			if ( IsValid( currentProjectile ) )
				RuiSetFloat( rui, "weaponGrenadeDistToImpact", Distance2D( owner.GetOrigin(), currentProjectile.GetOrigin() ) )
			else if ( crosshairStage == eLobaCrosshairStage.HELD && owner == GetLocalViewPlayer() && Time() >= nextHeldDistanceUpdate )
			{
				// The native preview draws every frame. The meter readout
				// needs only a periodic sample of the same trajectory.
				nextHeldDistanceUpdate = Time() + 0.05
				vector ornull endpoint = GetWeaponGrenadePreviewEndpoint( owner.GetEntIndex(), weapon.GetEntIndex() )
				if ( endpoint != null )
					RuiSetFloat( rui, "weaponGrenadeDistToImpact", Distance2D( owner.GetOrigin(), expect vector( endpoint ) ) )
				else
					RuiSetFloat( rui, "weaponGrenadeDistToImpact", 0.0 )
			}
		#endif

		WaitFrame()
	}
}
#endif



#if SERVER || CLIENT
bool function CanUseZipline( entity player, entity zipline, vector ziplineClosestPoint )
{
	entity mainHandWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( IsValid( mainHandWeapon ) && mainHandWeapon.GetWeaponClassName() == "mp_ability_arenas_translocation" )
		return GetLobaTacticalAllowZiplineWhileDeployed()

	return true
}
#endif


#if SERVER || CLIENT
void function Arenas_OnWeaponTossPrep_ability_translocation( entity weapon, WeaponTossPrepParams prepParams )
{
	entity owner = weapon.GetWeaponOwner()

	#if CLIENT
		if ( !(InPrediction() && IsFirstTimePredicted()) )
			return
	#endif

	weapon.EmitWeaponSound_1p3p( GetGrenadeDeploySound_1p( weapon ), GetGrenadeDeploySound_3p( weapon ) )

}
#endif


#if SERVER || CLIENT
var function Arenas_OnWeaponToss_ability_translocation( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()

	return weapon.GetAmmoPerShot()
}
#endif


#if SERVER || CLIENT
// Unlike ThrowDeployable, this starts at the exact throw position and plants through
// its own collision callback.
entity function ThrowTranslocationProjectile( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	#if CLIENT
		if ( !weapon.ShouldPredictProjectiles() )
			return null
	#endif

	entity owner = weapon.GetWeaponOwner()

	WeaponFireGrenadeParams fireGrenadeParams
	fireGrenadeParams.pos = attackParams.pos
	fireGrenadeParams.vel = AnglesToForward( VectorToAngles( attackParams.dir ) )
	fireGrenadeParams.angVel = <600, 300, 0>
	fireGrenadeParams.fuseTime = 0.0 // infinite
	fireGrenadeParams.scriptTouchDamageType = damageTypes.explosive
	fireGrenadeParams.scriptExplosionDamageType = damageTypes.explosive
	fireGrenadeParams.clientPredicted = owner.IsNPC() ? PROJECTILE_NOT_PREDICTED : PROJECTILE_PREDICTED
	fireGrenadeParams.lagCompensated = true
	fireGrenadeParams.useScriptOnDamage = true
	entity projectile = weapon.FireWeaponGrenade( fireGrenadeParams )

	#if SERVER
		if ( projectile )
		{
			CopyRealmsFromTo( owner, projectile )
			projectile.proj.savedOrigin = projectile.GetOrigin()
			projectile.proj.savedAngles = <0, VectorToAngles( attackParams.dir ).y, 0>
			Grenade_Init( projectile, weapon )
		}
	#endif

	return projectile
}

var function Arenas_OnWeaponTossReleaseAnimEvent_ability_translocation( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()

	#if SERVER
		//
	#elseif CLIENT
		if ( !(InPrediction() && IsFirstTimePredicted()) )
			return
	#endif

	if ( !IsValid( owner ) || IsValid( GetCurrentTranslocationProjectile( owner, weapon ) ) )
		return 0

	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )

	#if SERVER
		PlayBattleChatterLineToSpeakerAndTeam( owner, "bc_tactical" )
	#endif

	entity projectile = ThrowTranslocationProjectile( weapon, attackParams )
	if ( IsValid( projectile ) )
	{
		PlayerUsedOffhand( owner, weapon, true, projectile )

		#if SERVER
			weapon.w.translocate_initialProjectile = projectile
			owner.SetPlayerNetEnt( "Arenas_Translocation_ActiveProjectile", projectile )

			weapon.w.translocate_projectileThrowPathTaken.append( attackParams.pos )

			// S3 only defines jump-pad and Tesla-trap trigger categories.
			projectile.SetIgnorePredictedTriggerTypes( TT_JUMP_PAD | TT_TESLA_TRAP )

			projectile.SetTouchTriggers( true )

			string projectileSound = GetGrenadeProjectileSound( weapon )
			if ( projectileSound != "" )
				EmitSoundOnEntity( projectile, projectileSound )

		#elseif CLIENT
			weapon.w.translocate_predictedInitialProjectile = projectile
		#endif

		#if TRANSLOCATION_ADDITIONAL_DEBUG
			vector ownerPos = owner.GetOrigin(), ownerAng = owner.EyeAngles()
			printf( "TRANSLOCATION:(" + owner.GetPlayerName() + ") Toss from setpos %f %f %f; setang %f %f %f", ownerPos.x, ownerPos.y, ownerPos.z, ownerAng.x, ownerAng.y, ownerAng.z )
		#endif

		LobaLifecycleAudit( "projectile-valid", owner, weapon )
		thread TranslocationTossedThread( owner, weapon )
		#if SERVER
			thread Translocation_FlightAnimationThread( owner, weapon )
		#endif
	}

	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot ) //weapon.GetAmmoPerShot()
}
#endif


#if SERVER
void function Translocation_SelectBracelet( entity owner, entity weapon )
{
	owner.SetSelectedOffhand( eActiveInventorySlot.mainHand, weapon )
	owner.DeployWeapon()
	if ( owner.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
		owner.SetActiveWeaponByName( eActiveInventorySlot.mainHand, weapon.GetWeaponClassName() )
}

void function Translocation_FlightAnimationThread( entity owner, entity weapon )
{
	EndSignal( owner, "OnDeath" )
	EndSignal( weapon, "OnDestroy" )
	EndSignal( weapon, "Translocation_Deactivate" )

	// The release callback still owns the raised bracelet. Establish the
	// custom post-toss activity before yielding: S3 otherwise lowers the
	// offhand on this frame and briefly raises the primary weapon.
	if ( weapon.w.translocate_hasProjectilePlanted || !IsValid( GetCurrentTranslocationProjectile( owner, weapon ) ) )
		return

	// Separate ownership from the verified pickup-only override: its existing
	// thread still adds/removes loba_pickup_instant_swap exactly as before.
	bool ownsFlightSwapMod = !weapon.HasMod( "loba_flight_instant_swap" )
	if ( ownsFlightSwapMod )
		weapon.AddMod( "loba_flight_instant_swap" )
	OnThreadEnd( void function() : ( weapon, ownsFlightSwapMod )
	{
		if ( IsValid( weapon ) )
		{
			if ( weapon.IsInCustomActivity() && weapon.GetWeaponActivity() == ACT_VM_IDLE )
				weapon.StopCustomActivity()
			if ( ownsFlightSwapMod && weapon.HasMod( "loba_flight_instant_swap" ) )
				weapon.RemoveMod( "loba_flight_instant_swap" )
		}
	} )

	float selectionDeadline = Time() + 0.5
	bool started = false
	while ( IsValid( GetCurrentTranslocationProjectile( owner, weapon ) ) && !weapon.w.translocate_hasProjectilePlanted )
	{
		if ( !IsPlayerTranslocationPermitted( owner ) )
			return
		if ( !started && Time() > selectionDeadline )
			return
		if ( owner.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
		{
			Translocation_SelectBracelet( owner, weapon )
			WaitFrame()
			continue
		}
		// The Arenas bracelet viewmodel maps its two post-toss loops to ACT_VM_IDLE.
		// A drop's original HITCENTER activity remains authoritative until plant.
		if ( !weapon.IsInCustomActivity() && weapon.Anim_HasActivity( "ACT_VM_IDLE" ) )
		{
			if ( weapon.StartCustomActivity( "ACT_VM_IDLE", WCAF_NONE ) )
			{
				if ( !started )
					LobaLifecycleAudit( "flight-loop-started", owner, weapon )
				started = true
			}
		}
		WaitFrame()
	}
}
#endif


#if SERVER || CLIENT
bool function Arenas_OnWeaponRedirectProjectile_ability_translocation( entity weapon, var params )
{
	// Redirect/drop-to-ground was added after Season 3 and its native callback
	// supplies a WeaponRedirectParams type this executable does not register.
	// Keep the callback symbol for the weapon contract, but decline the later
	// redirect feature so the base throw, land, and teleport path stays safe.
	return false
}
#endif


#if SERVER || CLIENT
void function TranslocationTossedThread( entity owner, entity weapon )
{
	EndSignal( owner, "OnDeath" )
	EndSignal( weapon, "OnDestroy" )
	EndSignal( weapon, "Translocation_Deactivate" )

	array<int> fxIds

	string ownerName = IsValid( owner ) ? owner.GetPlayerName() : "NULL"
	float tossTime = Time()
	array<bool> dropRequested = [false]
	void functionref( entity ) requestDrop = null
	#if SERVER
		if ( GetLobaTacticalAllowDropToGround() )
		{
			// Pressed bits belong to individual native user commands and can be
			// overwritten before a WaitFrame thread sees them. Queue the actual
			// command callback, then let the existing flight loop perform the drop.
			requestDrop = void function( entity player ) : ( dropRequested, tossTime )
			{
				if ( Time() >= tossTime + GetCurrentPlaylistVarFloat( "loba_tactical_drop_minimum_time", 0.24 ) )
					dropRequested[0] = true
			}
			AddButtonPressedPlayerInputCallback( owner, IN_ATTACK, requestDrop )
			AddButtonPressedPlayerInputCallback( owner, IN_OFFHAND1, requestDrop )
		}
	#endif

	#if TRANSLOCATION_ADDITIONAL_DEBUG
		entity ownerParent = owner.GetParent()
		if( IsValid( ownerParent ) )
		{
			printt( "TRANSLOCATION:(" + ownerName + ") parented to " + ownerParent + " when starting the toss thread" )
		}
	#endif

	OnThreadEnd( void function() : ( owner, weapon, fxIds, ownerName, requestDrop ) {
		LobaLifecycleAudit( "tossed-end", owner, weapon )
		#if SERVER
			if ( IsValid( owner ) && requestDrop != null )
			{
				RemoveButtonPressedPlayerInputCallback( owner, IN_ATTACK, requestDrop )
				RemoveButtonPressedPlayerInputCallback( owner, IN_OFFHAND1, requestDrop )
			}
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION:(" + ownerName + ") Tossed thread ending" )
			#endif

			if ( IsValid( weapon ) )
			{
				entity currentProjectile = GetCurrentTranslocationProjectile( owner, weapon )

				if ( !IsValid( currentProjectile ) )
				{
					#if TRANSLOCATION_ADDITIONAL_DEBUG
						printt("TRANSLOCATION:(" + ownerName + ") Projectile was not valid when ending the tossed thread" )
					#endif
					weapon.w.translocate_wasTeleportSuccessState = false
				}

				// If our teleport was unnsuccessful..
				if ( weapon.w.translocate_wasTeleportSuccessState != true )
				{
					#if TRANSLOCATION_ADDITIONAL_DEBUG
						printt( "TRANSLOCATION:(" + ownerName + ") Teleport was unsuccessful. Refunding weapon ammo" )
					#endif

					// Refund the tactical charge.
					int ammoPerShot = weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
					int maxAmmo     = weapon.GetWeaponPrimaryClipCountMax()
					int curAmmo     = weapon.GetWeaponPrimaryClipCount()
					int newAmmo     = minint( curAmmo + ammoPerShot, maxAmmo )
					#if SERVER
						if ( weapon.HasMod( "arenas_tac_max_cooldown" ) )
						{
							int overflow = maxint( 0, curAmmo + ammoPerShot - maxAmmo )
							int reserve = weapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE )
							weapon.SetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE, minint( reserve + overflow, weapon.GetWeaponPrimaryAmmoCountMax( AMMOSOURCE_STOCKPILE ) ) )
						}
					#endif
					weapon.SetWeaponPrimaryClipCount( newAmmo )
					weapon.OverrideNextAttackTime( Time() )
					LobaLifecycleAudit( "charge-refunded", owner, weapon )

					// Play miss animation.
					if ( IsValid( owner ) )
					{
						#if TRANSLOCATION_ADDITIONAL_DEBUG
							entity mainhandWeapon = owner.GetActiveWeapon( eActiveInventorySlot.mainHand )
							string mainhandWeaponName = IsValid( mainhandWeapon ) ? mainhandWeapon.GetWeaponClassName() : "NULL"
							printt( "TRANSLOCATION:("+ owner.GetPlayerName() + ") Playing failure animation. Active weapon: " + mainhandWeaponName + " and current weapon activty: " + weapon.GetWeaponActivity() )
						#endif

						Signal( owner, "Translocation_StopWarpBeamFX" )
						//EmitSoundOnEntityOnlyToPlayer( owner, owner, "shield_battery_failure" )
						if ( weapon.Anim_HasActivity( "ACT_VM_MISSCENTER" ) )
							weapon.StartCustomActivity( "ACT_VM_MISSCENTER", WCAF_PLAYRAISEONCOMPLETE )

						Remote_CallFunction_Replay( owner, "Arenas_ServerToClient_Translocation_TeleportFailed", weapon )
					}
				}
			}

			// Destroy projectile if it still exists.

			if ( IsValid( weapon.w.translocate_initialProjectile ) )
				weapon.w.translocate_initialProjectile.Destroy()
			if ( IsValid( weapon.w.translocate_redirectedProjectile ) )
				weapon.w.translocate_redirectedProjectile.Destroy()
		#elseif CLIENT
			//if ( IsValid( weapon ) && weapon.GetWeaponOwner() == owner )
			//	weapon.SetWeaponPrimaryClipCount( 0 )

			foreach ( int fxId in fxIds )
				CleanupFXHandle( fxId )

			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION: Client tossed thread ended" )
			#endif
		#endif
	} )

	#if CLIENT
		// The S9 marker follows the projectile's ground point for this toss.
		// Its handle belongs to the existing tossed-thread cleanup above.
		int dropTargetFXId = -1
		if ( GetLobaTacticalAllowDropToGround() )
		{
			dropTargetFXId = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( TRANSLOCATION_DROP_TO_GROUND_MARKER_FX ),
				weapon.GetAttackPosition(), <-90, VectorToAngles( weapon.GetAttackDirection() ).y, 0> )
			if ( dropTargetFXId != -1 )
				fxIds.append( dropTargetFXId )
		}
	#endif

	bool didDrop        = false

	float timeoutDelay = weapon.GetWeaponSettingFloat( eWeaponVar.grenade_fuse_time )
	#if SERVER
		vector prevVel = <0, 0, 0>
	#endif

	//const float SAMPLE_TIME = 0.2
	//float nextSampleTime = Time() + SAMPLE_TIME
	while( true )
	{
		entity currentProjectile = GetCurrentTranslocationProjectile( owner, weapon )
		if ( !IsValid( currentProjectile ) )
		{
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION:(" + ownerName + ") Projectile was invalid in translocation tossed thread" )
			#endif
			break
		}

		#if CLIENT
			if ( dropTargetFXId != -1 && EffectDoesExist( dropTargetFXId ) )
			{
				// S3's OriginToGround lacks the donor's ignored-entity parameter.
				vector origin = currentProjectile.GetOrigin()
				TraceResults groundTrace = TraceLine( origin, origin - <0, 0, 2500>, currentProjectile, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
				EffectSetControlPointVector( dropTargetFXId, 0, groundTrace.endPos + <0, 0, 5> )
			}
		#endif

		#if SERVER
			if ( prevVel == <0, 0, 0> )
			{
				prevVel = currentProjectile.GetVelocity()
				prevVel = Normalize( prevVel )
			}
			// Track position along the path
			{
				vector curPos = currentProjectile.GetOrigin()
				weapon.w.translocate_projectileThrowPathTaken.append( curPos )
			}

			if ( weapon.w.translocate_wasTeleportSuccessState != null )
			{
				#if TRANSLOCATION_ADDITIONAL_DEBUG
					string successState = weapon.w.translocate_wasTeleportSuccessState ? "true" : "false"
					printf("TRANSLOCATION:(%s) Tossed thread ending because teleport was attempted and success state was %s", ownerName, successState )
				#endif
				break // The teleport has been attempted (whether it succeeded or failed)
			}

			// Cancel teleport if it takes too long
			float extendedWait = (weapon.w.translocate_hasProjectilePlanted ? 2.0 : 0.0)
			if ( Time() > tossTime + timeoutDelay + extendedWait )
			{
				LobaLifecycleAudit( "toss-timeout", owner, weapon )
				break
			}

		#endif

		// Cancel teleport if player is in a bad state
		if ( !IsPlayerTranslocationPermitted( owner ) )
			break

		#if SERVER
			// S3 never dispatches the later redirect callback. The scoped native
			// input callback above retains its press until this flight update.
			if ( !didDrop && !weapon.w.translocate_hasProjectilePlanted && GetLobaTacticalAllowDropToGround()
				&& dropRequested[0] )
			{
				// Keep the existing native projectile and its proven plant callback.
				// Reset bounce history as the donor's replacement projectile does.
				currentProjectile.proj.projectileBounceCount = 0
				currentProjectile.SetVelocity( <0, 0, -1650> ) // donor grenade_drop_velocity
				didDrop = true
				if ( weapon.Anim_HasActivity( "ACT_VM_HITCENTER" ) )
					weapon.StartCustomActivity( "ACT_VM_HITCENTER", WCAF_NONE )
				Remote_CallFunction_Replay( owner, "Arenas_ServerToClient_Translocation_ProjectileRedirected", weapon )
				LobaLifecycleAudit( "projectile-redirected", owner, weapon )
			}
		#endif

		//weapon.SetWeaponPrimaryClipCount( 0 )

		WaitFrame()
	}

	#if SERVER
		if ( weapon.w.translocate_wasTeleportSuccessState == null )
		{
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION:(" + ownerName + ") Teleport success state was never set to true or false" )
			#endif
			weapon.w.translocate_wasTeleportSuccessState = false
		}
	#endif
}
#endif

#if SERVER
bool function IsLandingPositionValid( vector position, entity player, array<int> realms, entity projectile )
{
	// Test the player's actual hull, not just the bracelet's small point ray.
	// This target-native helper traces GetPlayerMins/GetPlayerMaxs without
	// moving the owner; S3 has no CanPutPlayerInSafeSpot query.
	if ( !PlayerCanTeleportHere( player, position, projectile ) )
		return false

	// A point inside terrain reports startSolid, not fraction 1. Ignoring
	// that state allowed an underground bracelet position to pass this check.
	TraceResults tr = TraceLine( position, position + <0, 0, -1000>, [ player, projectile ], TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( tr.startSolid || tr.fraction == 1.0 )
	{
		printf( "TRANSLOCATION:(" + player.GetPlayerName() + ") Can fall to doom at setpos %f %f %f", position.x, position.y, position.z )
		return false
	}

	return true
}


#endif

#if SERVER || CLIENT
void function Arenas_OnProjectileCollision_ability_translocation( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical )
{
	#if SERVER
		if ( !IsValid( projectile ) || !IsValid( hitEnt ) )
			return

		entity weapon = projectile.GetWeaponSource()
		if ( !IsValid( weapon ) || weapon.w.translocate_hasProjectilePlanted )
			return

		table nativeParams = { pos = pos, normal = normal, hitEnt = hitEnt, hitbox = hitBox }
		if ( !PlantStickyEntityThatBouncesOffWalls( projectile, nativeParams, 0.7, <90, 0, 0> ) )
			return

		DeployableCollisionParams params
		params.pos = pos
		params.normal = normal
		params.hitEnt = hitEnt
		params.hitBox = hitBox
		params.isCritical = isCritical
		OnProjectilePlanted( projectile, params )
	#elseif CLIENT
		OnProjectileCollision_weapon_deployable( projectile, pos, normal, hitEnt, hitBox, isCritical )
	#endif
}

void function OnProjectilePlanted( entity projectile, DeployableCollisionParams collisionParams )
{
	entity owner = projectile.GetOwner()
	if ( !IsValid( owner ) )
		return

	entity weapon = projectile.GetWeaponSource()
	if ( !IsValid( weapon ) )
		return

	#if SERVER
		weapon.w.translocate_hasProjectilePlanted = true
		#if TRANSLOCATION_ADDITIONAL_DEBUG
			printt( "TRANSLOCATION:(" + owner.GetPlayerName() + ") Projectile planted" )
		#endif

		LobaLifecycleAudit( "projectile-planted", owner, weapon )
		thread TranslocatePlayerThread( owner, weapon, projectile, collisionParams, projectile.GetOrigin() )

		Remote_CallFunction_Replay( owner, "Arenas_ServerToClient_Translocation_ClientProjectilePlantedHandler", weapon, projectile )
	#elseif CLIENT
		#if TRANSLOCATION_ADDITIONAL_DEBUG
			printt( "TRANSLOCATION: Client projectile had predicted plant" )
		#endif
		ClientProjectilePlantHandler( weapon, projectile ) // predicted plant
	#endif
}
#endif


#if CLIENT
void function Arenas_ServerToClient_Translocation_ProjectileRedirected( entity weapon )
{
	if ( !IsValid( weapon ) )
		return
	if ( weapon in file.redirectedStateByWeapon )
		file.redirectedStateByWeapon[weapon] = true
	else
		file.redirectedStateByWeapon[weapon] <- true

	entity owner = weapon.GetWeaponOwner()
	if ( IsValid( owner ) )
	{
		entity projectile = GetCurrentTranslocationProjectile( owner, weapon )
		if ( IsValid( projectile ) )
			thread Translocation_DropVisualEffectThread( owner, projectile )
	}
}
#endif



#if CLIENT
void function Translocation_DropVisualEffectThread( entity owner, entity projectile )
{
	EndSignal( owner, "OnDeath" )
	EndSignal( projectile, "OnDestroy" )
	vector origin = projectile.GetOrigin()
	TraceResults groundTrace = TraceLine( origin, origin - <0, 0, 2500>, projectile, TRACE_MASK_SHOT, TRACE_COLLISION_GROUP_NONE )
	array<int> fxIds
	OnThreadEnd( void function() : ( fxIds ) {
		foreach ( int fxId in fxIds )
			CleanupFXHandle( fxId )
	} )
	int flashFX = StartParticleEffectOnEntity( projectile, GetParticleSystemIndex( TRANSLOCATION_DROP_TO_GROUND_ACTIVATE_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	if ( flashFX != -1 )
		fxIds.append( flashFX )
	int lineFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( TRANSLOCATION_DROP_TO_GROUND_DESTINATION_FX ), origin, <0, projectile.GetAngles().y, 0> )
	if ( lineFX != -1 )
	{
		fxIds.append( lineFX )
		EffectSetControlPointVector( lineFX, 1, groundTrace.endPos )
	}
	wait 2.0
}
#endif

#if CLIENT
void function Arenas_ServerToClient_Translocation_ClientProjectilePlantedHandler( entity weapon, entity projectile )
{
	if ( !IsValid( weapon ) || !IsValid( projectile ) )
		return

	ClientProjectilePlantHandler( weapon, projectile )
}
#endif


#if CLIENT
void function ClientProjectilePlantHandler( entity weapon, entity projectile )
{
	if ( weapon in file.plantedStateByWeapon )
		file.plantedStateByWeapon[weapon] = true
	else
		file.plantedStateByWeapon[weapon] <- true

	#if TRANSLOCATION_ADDITIONAL_DEBUG
		printt( "TRANSLOCATION: Client Projectile planted" )
	#endif
}
#endif


#if CLIENT
void function Arenas_ServerToClient_Translocation_TeleportFailed( entity weapon )
{
	#if TRANSLOCATION_ADDITIONAL_DEBUG
		printt( "TRANSLOCATION: Client teleport failed" )
	#endif

}
#endif


#if SERVER
void function TranslocatePlayerThread( entity owner, entity weapon, entity projectile, DeployableCollisionParams collisionParams, vector projectilePos )
{
	string ownerName = IsValid( owner ) ? owner.GetPlayerName() : "NULL"

	if ( !IsValid( projectile ) )
	{
		#if TRANSLOCATION_ADDITIONAL_DEBUG
			printt( "TRANSLOCATION:(" + owner.GetPlayerName() + ") Projectile was invalid when starting the translocate player thread" )
		#endif
		return
	}

	EndSignal( owner, "OnDeath" )
	EndSignal( weapon, "OnDestroy" )
	EndSignal( weapon, "Translocation_Deactivate" )
	EndSignal( projectile, "OnDestroy" )

	#if TRANSLOCATION_DEBUG
		int numPathPts = weapon.w.translocate_projectileThrowPathTaken.len()
		DebugDrawSphere( projectilePos, 5.0, COLOR_BLACK, false,TRANSLOCATION_DEBUG_TIMEOUT )
		for ( int i = 1; i < numPathPts; ++i )
		{
			vector pathPos = weapon.w.translocate_projectileThrowPathTaken[i]
			DebugDrawLine( weapon.w.translocate_projectileThrowPathTaken[i-1], pathPos, COLOR_RED, false,TRANSLOCATION_DEBUG_TIMEOUT )
			DebugDrawSphere( pathPos, 4.0, COLOR_RED, false,TRANSLOCATION_DEBUG_TIMEOUT )
			DebugDrawText( pathPos, string( Distance( pathPos, projectilePos ) ), false, TRANSLOCATION_DEBUG_TIMEOUT )
		}
		if ( numPathPts > 0 )
			DebugDrawLine( weapon.w.translocate_projectileThrowPathTaken[numPathPts-1], projectilePos, COLOR_RED, false,TRANSLOCATION_DEBUG_TIMEOUT )
	#endif

	array<vector> candidateSpots = []
	candidateSpots.append( projectilePos )
	FillBackupCandidateSpots( weapon.w.translocate_projectileThrowPathTaken,candidateSpots, MAX_BACKUP_CANDIDATE_SPOTS )

	// Check for a valid place to teleport to.
	vector ornull ownerMaybePos = TryTranslocateSpots( owner, weapon, projectile, candidateSpots, projectilePos )
	if ( ownerMaybePos == null )
	{
		// If none found, just immediately fail.
		printt( "TRANSLOCATION:(" + ownerName + ") Couldn't find a valid spot to teleport to" )
		weapon.w.translocate_wasTeleportSuccessState = false
		return
	}
	expect vector( ownerMaybePos )

	// Play a satisfying confirmation sound on plant (except when we early fail)
	EmitSoundOnEntityExceptToPlayer( projectile, owner, "Loba_Tactical_Impact_3P" )
	EmitSoundOnEntityOnlyToPlayer( projectile, owner, "Loba_Tactical_Impact_1P" )

	// Start the teleport sound early, for build up
	EmitSoundOnEntityOnlyToPlayer( owner, owner, "Loba_Tactical_Warp_1P" )

	OnThreadEnd( void function() : ( owner, weapon, ownerName ) {
		#if TRANSLOCATION_ADDITIONAL_DEBUG
			string successState = IsValid( weapon.w.translocate_wasTeleportSuccessState ) ? ( weapon.w.translocate_wasTeleportSuccessState ? "true" : "false" ) : "null"
			printf( "TRANSLOCATION:(%s) Translocate player thread ended and success state was %s", ownerName, successState )
		#endif

		if ( IsValid( owner ) && IsValid( weapon ) )
		{
			if ( weapon.w.translocate_wasTeleportSuccessState != true )
				StopSoundOnEntity( owner, "Loba_Tactical_Warp_1P" ) // cancel teleport sound if teleport fails
		}
	} )

	// S3 queues the returning offhand behind the primary weapon's raise timer.
	// instant_swap_to is the native override for that exact gate; enable it only
	// for this recovery, without releasing our existing weapon/melee lock.
	bool ownsPickupSwapMod = !weapon.HasMod( "loba_pickup_instant_swap" )
	if ( ownsPickupSwapMod )
		weapon.AddMod( "loba_pickup_instant_swap" )
	OnThreadEnd( void function() : ( weapon, ownsPickupSwapMod )
	{
		if ( ownsPickupSwapMod && IsValid( weapon ) && weapon.HasMod( "loba_pickup_instant_swap" ) )
			weapon.RemoveMod( "loba_pickup_instant_swap" )
	} )
	LobaLifecycleAudit( "pickup-instant-swap-enabled", owner, weapon )

	// The viewmodel still attaches during the engine update. Keep the existing
	// defensive bound for cancellation/invalid states; no weapon timer is reset.
	if ( owner.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
	{
		Translocation_SelectBracelet( owner, weapon )
		LobaLifecycleAudit( "pickup-offhand-selected", owner, weapon )
	}
	// Native selection bypasses the primary raise timer above; retain a bounded
	// wait for the viewmodel rather than extending the deadline again.
	float pickupSelectDeadline = Time() + 0.5
	bool hasPickupActivity = weapon.Anim_HasActivity( "ACT_VM_PICKUP" )
	bool pickupStarted = hasPickupActivity && weapon.StartCustomActivity( "ACT_VM_PICKUP", WCAF_PLAYRAISEONCOMPLETE )
	while ( hasPickupActivity && !pickupStarted && Time() < pickupSelectDeadline )
	{
		WaitFrame()
		if ( !IsValid( owner ) || !IsValid( weapon ) || !IsValid( projectile )
			|| !IsPlayerTranslocationPermitted( owner ) )
			return
		if ( owner.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon )
			Translocation_SelectBracelet( owner, weapon )
		pickupStarted = weapon.StartCustomActivity( "ACT_VM_PICKUP", WCAF_PLAYRAISEONCOMPLETE )
	}
	LobaLifecycleAudit( pickupStarted ? "pickup-started" : "pickup-start-failed", owner, weapon )

	float customActDuration = weapon.IsInCustomActivity() ? weapon.GetCustomActivityDuration() : 1.2 // defensive fix for R5DEV-149708
	thread RestoreWallclimbAndDoubleJumpAfterAnim( owner, weapon, customActDuration )

	// Wait a short time before teleporting the player.
	float plantTime = Time()
	float delay     = GetCurrentPlaylistVarFloat( "loba_tactical_pre_teleport_delay", 0.4 )
	float fxPreTime = 0.2
	#if TRANSLOCATION_ADDITIONAL_DEBUG
		printt( "TRANSLOCATION:(" + ownerName + ") Player reached first delay while loop with wait" )
	#endif
	while ( Time() < plantTime + delay - fxPreTime )
	{
		if ( !IsPlayerTranslocationPermitted( owner ) )
		{
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION:(" + ownerName + ") Player entered a bad state during the initial teleport delay and was not permitted to teleport" )
			#endif
			return // If the player enters a bad state, abort the teleport.
		}

		WaitFrame()
	}

	#if TRANSLOCATION_ADDITIONAL_DEBUG
		printt( "TRANSLOCATION:(" + ownerName + ") Player finished first delay while loop" )
	#endif

	// Season 3 has no translocation_visual_effect status-effect slot. Drive the
	// same local screen particle through a target-native client remote instead.
	Remote_CallFunction_Replay( owner, "Arenas_ServerToClient_Translocation_StartVisualEffect" )

	// Wait the rest of the time
	while ( Time() < plantTime + delay )
	{
		if ( !IsPlayerTranslocationPermitted( owner ) )
		{
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION:(" + ownerName + ") Player entered a bad state during the second teleport delay and was not permitted to teleport" )
			#endif
			return // If the player enters a bad state, abort the teleport.
		}

		WaitFrame()
	}

	// Store original position
	vector ownerOrigPos = owner.GetOrigin()
	vector ownerOrigAng = owner.GetAngles()
	vector ownerOrigVel = owner.GetVelocity()

	// Time has passed so we need to adjust the starting position
	// We've aleady played the success sound, so if we can't find a valid destination spot this time the player will be very disappointed... oh well.
	// also need to resort incase projectile is on a mover

	vector ornull ownerFinalPos = ownerMaybePos
	if ( TRANSLOCATION_DO_VERIFICATION )
	{
		// S3 does not expose the later CanPutPlayerInSafeSpot query helper.
		// Re-run the same landing/trigger checks used to select the candidate,
		// then let S3's PutPlayerInSafeSpot perform the actual move below.
		if ( !PassesAdditionalSafePosTests( ownerMaybePos, owner, projectile ) )
		{
			weapon.w.translocate_wasTeleportSuccessState = false
			#if TRANSLOCATION_ADDITIONAL_DEBUG
				printt( "TRANSLOCATION:(" + ownerName + ") Final teleport position was not valid" )
			#endif
			return
		}
		ownerFinalPos = ownerMaybePos
	}
	else
	{
		ownerFinalPos = ownerMaybePos
	}

	expect vector( ownerFinalPos )

	if ( owner.ContextAction_IsZipline() )
		owner.Zipline_Stop()

	// S3 does not expose PlayerMelee_ClearPlayerAsLungeTarget. Its native
	// teleport abilities also leave this later engine hook disabled.

	owner.SetAbsAngles( VectorToAngles( ownerFinalPos - ownerOrigPos ) )
	owner.SetVelocity( <0, 0, 0> )

	bool success = false
	#if !FORCE_TELEPORT_FAIL
		success = PutPlayerInSafeSpot( owner, null, null, ownerFinalPos, ownerFinalPos )
	#endif
	// The native mover may adjust the requested point. Validate where it
	// actually placed the player before committing success or consuming Q.
	if ( success && !PassesAdditionalSafePosTests( owner.GetOrigin(), owner, projectile ) )
	{
		owner.SetOrigin( ownerOrigPos )
		success = false
		LobaLifecycleAudit( "landing-rejected-after-move", owner, weapon )
	}
	if ( !success )
	{
		owner.SetAbsAngles( ownerOrigAng )
		owner.SetVelocity( ownerOrigVel )
		weapon.w.translocate_wasTeleportSuccessState = false
		#if TRANSLOCATION_ADDITIONAL_DEBUG
			printt( "TRANSLOCATION:(" + ownerName + ") Teleport player function was not successful" )
		#endif
		return
	}
	#if TRANSLOCATION_ADDITIONAL_DEBUG
		printt( "TRANSLOCATION:(" + ownerName + ") Teleport player function was successful" )
	#endif
	weapon.w.translocate_wasTeleportSuccessState = true
	LobaLifecycleAudit( "teleport-complete", owner, weapon )
	// (dw): Cannot call SetAbsAngles here otherwise it triggers any pending trigger enter callbacks IMMEDIATELY! (see R5DEV-136092)
	//owner.SetAbsAngles( VectorToAngles( owner.GetOrigin() - ownerOrigPos ) )
	//owner.SetVelocity( <0, 0, 0> )

	// Play cool sounds at start and destination
	EmitSoundAtPositionExceptToPlayer( owner.GetTeam(), ownerOrigPos, owner, "Loba_Tactical_WarpOut_3P" )
	EmitSoundAtPositionExceptToPlayer( owner.GetTeam(), ownerFinalPos, owner, "Loba_Tactical_WarpIn_3P" )
	// EmitWhizbySoundExceptToPlayer was added after S3. The endpoint sounds
	// retain the essential local and remote feedback.

	// Touch Triggers that the player may have passed
	owner.SetTouchTriggers( true )
	// TriggerAndTouchOwnerTouchedTriggers is a later projectile extension.

	// Play cool FX at start and destination
	vector ang = VectorToAngles( Normalize( ownerFinalPos - ownerOrigPos ) )
	StartParticleEffectInWorld( GetParticleSystemIndex( TRANSLOCATION_WARP_WORLD_FX ), ownerOrigPos, <0, ang.y, 0> )
	StartParticleEffectInWorld( GetParticleSystemIndex( TRANSLOCATION_WARP_WORLD_FX ), ownerFinalPos, <0, ang.y, 0> )

	// Play a beam effect
	thread WarpBeamFXThread( owner, ownerOrigPos + <0, 0, 32>, ownerFinalPos + <0, 0, 8> )

	Signal( owner, SIGNAL_TELEPORTED )
}

void function FillBackupCandidateSpots( array<vector> pathPts, array<vector> candidateSpots, int maxBackupSpots )
{
	// Due to the low frequency of updates for the projectile's path position, it can bounce around
	// a lot so getting interpolated positions might put us in unexpected positions.
	// It is always best to pick a location on the path if possible.
	//
	// Pick candidates that are close to where we threw and distanced from one another
	// We prefer a location actually on the path of the throw, but
	const float MIN_DIST_AWAY = 50  // If it's too close we might still get stuck
	const float MIN_DIST_AWAY_SQR = MIN_DIST_AWAY * MIN_DIST_AWAY
	const float MAX_DIST_AWAY_SQR = 4*MIN_DIST_AWAY_SQR
	const float MIN_DIST_AWAY_FROM_INITIAL_THROW_SQR = 40 * 40
	int numPathPts = pathPts.len()
	vector initialThrowPos = numPathPts > 0 ? pathPts[0] : <0, 0, 0>
	int backupCount = 0

	Assert( candidateSpots.len() >= 1 )
	for ( int i = numPathPts - 1; i >= 0 && backupCount < maxBackupSpots; )
	{
		vector pathPos = pathPts[i]
		vector prevPos = candidateSpots[candidateSpots.len()-1]

		float distAwaySqr = DistanceSqr(prevPos, pathPos );
		if ( distAwaySqr >= MIN_DIST_AWAY_SQR )
		{
			if ( distAwaySqr <= MAX_DIST_AWAY_SQR && DistanceSqr( pathPos, initialThrowPos ) >= MIN_DIST_AWAY_FROM_INITIAL_THROW_SQR )
			{
				candidateSpots.append( pathPos )
				backupCount++
				i--
			}
			else
			{
				vector interpDir = Normalize( pathPos - prevPos )
				vector newPos = prevPos + interpDir*MIN_DIST_AWAY
				if ( interpDir.Dot( newPos - pathPos ) < 0.0 )
				{
					if ( DistanceSqr( newPos, initialThrowPos ) < MIN_DIST_AWAY_FROM_INITIAL_THROW_SQR ) // Discard backups if we're getting too close to the player - don't waste their tac (we don't discard original pos because we assume deliberate intent)
						break

					candidateSpots.append( prevPos + interpDir*MIN_DIST_AWAY )
					backupCount++
				}
				else
					break // Don't go behind
			}
		}
		else
		{
			i--
		}
	}
}

void function RestoreWallclimbAndDoubleJumpAfterAnim( entity owner, entity weapon, float duration )
{
	if ( duration > 0.0 )
		wait duration

	if ( IsValid( weapon ) && IsValid( owner ) && weapon.w.translocate_wallClimbBlockStatusEffectID != null )
	{
		StatusEffect_Stop( owner, expect int( weapon.w.translocate_wallClimbBlockStatusEffectID ) )
		weapon.w.translocate_wallClimbBlockStatusEffectID = null

		Assert( weapon.w.translocate_doubleJumpBlockStatusEffectID != null )
		StatusEffect_Stop( owner, expect int( weapon.w.translocate_doubleJumpBlockStatusEffectID ) )
		weapon.w.translocate_doubleJumpBlockStatusEffectID = null

		Assert( weapon.w.translocate_wallHangBlockStatusEffectID != null )
		StatusEffect_Stop( owner, expect int( weapon.w.translocate_wallHangBlockStatusEffectID ) )
		weapon.w.translocate_wallHangBlockStatusEffectID = null

		if ( !GetLobaTacticalAllowMantle() )
			EnableMantle( owner )
	}
}

#endif

#if SERVER
vector ornull function TryTranslocateSpots( entity owner, entity weapon, entity projectile, array<vector> candidateSpots, vector projectilePos )
{
	#if TRANSLOCATION_DEBUG
		for ( int i = 0; i < candidateSpots.len(); i++ )
		{
			DebugDrawSphere( candidateSpots[i], 5.5, <204, 153, 255>, false, TRANSLOCATION_DEBUG_TIMEOUT )
		}
	#endif

	vector ownerOrigPos = owner.GetOrigin()
	vector prevPos
	int maxTries = candidateSpots.len()
	for ( int spotIdx = 0; spotIdx < maxTries; spotIdx++ )
	{
		vector spot = candidateSpots[spotIdx]

#if TRANSLOCATION_DEBUG
		DebugDrawArrow(  spot + 40*<0.0, 0.0, 1.0>, spot, 5.0, COLOR_RED, true, TRANSLOCATION_DEBUG_TIMEOUT )
#endif

		if ( PassesAdditionalSafePosTests( spot, owner, projectile ) )
		{
			// S3 lacks the later non-mutating CanPutPlayerInSafeSpot helper.
			// PassesAdditionalSafePosTests already validates the candidate without
			// moving the owner, which is required while iterating candidates.
			return spot
		}
	}
	return null
}
#endif

#if SERVER
bool function PassesAdditionalSafePosTests( vector pos, entity owner, entity projectile )
{
	if ( !IsLandingPositionValid( pos, owner, projectile.GetRealms(), projectile ) )
	 {
		 string ownerName = IsValid( owner ) ? owner.GetPlayerName() : "NULL"
		 printt(  "TRANSLOCATION:(" + ownerName + ") Landing into invalid triggers @ " + pos )
		 return false
	 }
	return true
}
#endif

#if SERVER || CLIENT
bool function IsPlayerTranslocationPermitted( entity player )
{
	// S3 has no IsPlayerInAnyVehicle query. A parented player is not a safe
	// bracelet-teleport source in this build, so reject all parented states.
	if ( IsValid( player.GetParent() ) )
		return false

	if ( IsPlayingFirstPersonAnimation( player ) )
		return false

	if ( IsPlayingFirstAndThirdPersonAnimation( player ) )
		return false

	if ( player.IsPhaseShifted() )
		return false

	if ( Bleedout_IsBleedingOut( player ) )
		return false

	bool allowDeployWhileZiplining = GetLobaTacticalAllowDeployWhileZiplining()
	bool allowZiplineWhileDeployed = GetLobaTacticalAllowZiplineWhileDeployed()
	bool isZiplining               = player.ContextAction_IsZipline()

	if ( IsBitFlagSet( player.GetWeaponDisableFlags(), WEAPON_DISABLE_FLAGS_MAIN ) )
	{
		if ( allowZiplineWhileDeployed && isZiplining )
		{
			// Hopping on a zipline temporarily disables the player's offhand weapons.
			// (dw): Feels weird to not check weapon disabling at all in this branch... but it's a problem with ziplines really.
		}
		else
		{
			return false
		}
	}

	if ( player.ContextAction_IsActive() )
	{
		if ( (allowDeployWhileZiplining || allowZiplineWhileDeployed) && isZiplining )
		{
			// (dw): Instead of blindly ignoring all context actions while the player is zipling, we should check "is
			// the player doing a context action other than ziplining?" but it's not easy, so oh well...
		}
		else
		{
			return false
		}
	}

	if ( player.ContextAction_IsMeleeExecution() || player.ContextAction_IsMeleeExecutionTarget() )
		return false

	return true
}
#endif


#if SERVER
void function WarpBeamFXThread( entity player, vector startPos, vector endPos )
{
	EndSignal( player, "OnDeath" )
	EndSignal( player, "Translocation_StopWarpBeamFX" )

	entity controlPoint = CreateEntity( "info_placement_helper" )
	SetTargetName( controlPoint, UniqueString( "translocation_endPos" ) )
	controlPoint.SetOrigin( endPos )
	DispatchSpawn( controlPoint )

	entity beamFX = CreateEntity( "info_particle_system" )
	beamFX.RemoveFromAllRealms()
	beamFX.AddToOtherEntitysRealms( player )
	beamFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE
	beamFX.SetValueForEffectNameKey( TRANSLOCATION_WARP_BEAM_FX )
	beamFX.kv.cpoint1 = controlPoint.GetTargetName()
	beamFX.kv.start_active = 1
	beamFX.SetOrigin( startPos )
	DispatchSpawn( beamFX )

	OnThreadEnd( function () : ( beamFX, controlPoint ) {
		if ( IsValid( beamFX ) )
			beamFX.Destroy()

		if ( IsValid( controlPoint ) )
			controlPoint.Destroy()
	} )

	wait 2.0
}
#endif


#if CLIENT
void function Arenas_ServerToClient_Translocation_StartVisualEffect()
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	player.Signal( "Translocation_StopVisualEffect" )

	thread (void function() : ( player ) {
		EndSignal( player, "OnDeath" )
		EndSignal( player, "Translocation_StopVisualEffect" )

		int fxHandle = StartParticleEffectOnEntityWithPos( player,
			GetParticleSystemIndex( TRANSLOCATION_WARP_SCREEN_FX ),
			FX_PATTACH_ABSORIGIN_FOLLOW, -1, player.EyePosition(), <0, 0, 0> )

		EffectSetIsWithCockpit( fxHandle, true )

		OnThreadEnd( function() : ( fxHandle ) {
			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, false, true )
		} )

		float endTime = Time() + GetCurrentPlaylistVarFloat( "loba_tactical_screen_fx_duration", 1.0 )
		while ( Time() < endTime )
		{
			if ( !EffectDoesExist( fxHandle ) )
				break

			EffectSetControlPointVector( fxHandle, 1, <1.0, 999, 0> )

			WaitFrame()
		}
	})()
}
#endif


#if SERVER || CLIENT
entity function GetCurrentTranslocationProjectile( entity owner, entity weapon )
{
	#if SERVER
		if ( IsValid( weapon.w.translocate_redirectedProjectile ) )
		{
			Assert( !IsValid( weapon.w.translocate_initialProjectile ) )
			return weapon.w.translocate_redirectedProjectile
		}
		else if ( IsValid( weapon.w.translocate_initialProjectile ) )
		{
			Assert( !IsValid( weapon.w.translocate_redirectedProjectile ) )
			return weapon.w.translocate_initialProjectile
		}
	#elseif CLIENT
		if ( IsValid( weapon.w.translocate_predictedRedirectedProjectile ) )
		{
			return weapon.w.translocate_predictedRedirectedProjectile
		}
		else if ( IsValid( weapon.w.translocate_predictedInitialProjectile ) )
		{
			return weapon.w.translocate_predictedInitialProjectile
		}
		else
		{
			entity serverProjectile = owner.GetPlayerNetEnt( "Arenas_Translocation_ActiveProjectile" )
			if ( IsValid( serverProjectile ) )
				return serverProjectile
		}
	#endif

	return null
}
#endif


#if SERVER || CLIENT
float function GetLobaTacticalEstimatedMaxDistance( entity owner )
{
	float result = RUI_MAX_RANGE
	return GetCurrentPlaylistVarFloat( "loba_tactical_estimated_max_distance", result )
}
#endif


#if SERVER || CLIENT
bool function GetLobaTacticalAllowDropToGround()
{
	// The target-native flight loop supplies the missing input/velocity path.
	return GetCurrentPlaylistVarBool( "loba_tactical_allow_drop_to_ground", true )
}
#endif


#if SERVER || CLIENT
bool function GetLobaTacticalAllowMantle()
{
	return GetCurrentPlaylistVarBool( "loba_tactical_allow_mantle", true )
}
#endif


#if SERVER || CLIENT
bool function GetLobaTacticalAllowZiplineWhileDeployed()
{
	return GetCurrentPlaylistVarBool( "loba_tactical_allow_zipline_while_deployed", false )
}
#endif


#if SERVER || CLIENT
bool function GetLobaTacticalAllowDeployWhileZiplining()
{
	return GetCurrentPlaylistVarBool( "loba_tactical_allow_deploy_while_ziplining", true )
}
#endif
