// Ported from Apex Recharged for the Arenas ability variants.
global function MpAbilitySilence_Init
global function OnProjectileCollision_ability_silence
global function OnWeaponReadyToFire_ability_silence
global function OnWeaponTossReleaseAnimEvent_ability_silence
global function OnWeaponDeactivate_ability_silence

global function Silence_GetEffectDuration

#if SERVER
global function Hack_HandleSilenceDamage
#endif

//SILENCE AREA VARS
const float SILENCE_AREA_DURATION = 10.0
const float SILENCE_AREA_RADIUS = 150.0 // damagedef_ability_silence radius
const float SILENCE_EFFECT_DURATION = 20.0 //
const string SILENCE_SELF_MOD = "self_silence"

//SILENCE FX
const asset FX_SILENCE_READY_1P = $"P_wpn_bSilence_glow_FP"
const asset FX_SILENCE_READY_3P = $"P_wpn_bSilence_glow_3P"

const asset FX_SILENCE_SMOKE_CENTER = $"P_bSilent_orb"
const asset FX_SILENCE_SMOKE = $"P_bSilent_fill"
const vector FX_SILENCE_SMOKE_OFFSET = <0,0,-20>

const asset FX_SILENCE_REV_VICTIM_3P = $"P_bSilent_body"
const asset SHADOW_SCREEN_FX = $"P_Bshadow_screen"

//const string SILENCE_SOUND_VICTIM = "Bangalore_DoubleTime_Activate"

global const string SILENCE_MOVER_SCRIPTNAME = "silence_mover"
global const string SILENCE_TRACE_SCRIPTNAME = "silence_trace_blocker"

const float SILENCE_BOUNCE_DOT_MAX = 0.5

const bool SILENCE_DEBUG = false
const bool SILENCE_DEBUG_STATUSEFFECT = false
const bool SILENCE_DEBUG_WEAPONEFFECT = false

struct
{
	float effectDuration
} file

void function MpAbilitySilence_Init()
{
	PrecacheParticleSystem( FX_SILENCE_READY_1P )
	PrecacheParticleSystem( FX_SILENCE_READY_3P )
	PrecacheParticleSystem( FX_SILENCE_SMOKE )
	PrecacheParticleSystem( FX_SILENCE_SMOKE_CENTER )
	PrecacheParticleSystem( SHADOW_SCREEN_FX )
	PrecacheParticleSystem( $"P_exp_bSilent_default" )

	RegisterSignal( "hasBeenSilenced" )
	#if CLIENT
		RegisterSignal( "FadeModelIntensityOverTime" )
	#endif

	var revenant_silence_effect_duration = GetWeaponInfoFileKeyField_Global( "mp_ability_silence", "revenant_silence_effect_duration" )
	if( revenant_silence_effect_duration != null )
		file.effectDuration = expect float( revenant_silence_effect_duration )

	#if SERVER
	AddDamageCallbackSourceID( eDamageSourceId.damagedef_ability_silence, ApplySilence )
	#endif
}

void function OnWeaponReadyToFire_ability_silence( entity weapon )
{
	if ( SILENCE_DEBUG_WEAPONEFFECT )
		printt( "WEAPON: READY TO FIRE")

	weapon.PlayWeaponEffect( FX_SILENCE_READY_1P, FX_SILENCE_READY_3P, "muzzle_flash" )

	#if CLIENT
		thread PROTO_FadeModelIntensityOverTime( weapon, 1.0, 0.0, 255.0 )
	#endif

}

void function OnWeaponDeactivate_ability_silence( entity weapon )
{
	if ( SILENCE_DEBUG_WEAPONEFFECT )
		printt( "WEAPON: DEACTIVATE")

	weapon.StopWeaponEffect( FX_SILENCE_READY_1P, FX_SILENCE_READY_3P )

	#if CLIENT
		thread PROTO_FadeModelIntensityOverTime( weapon, 0.25, 255.0, 0.0 )
	#endif

	Grenade_OnWeaponDeactivate( weapon )
}

var function OnWeaponTossReleaseAnimEvent_ability_silence( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	if ( SILENCE_DEBUG_WEAPONEFFECT )
		printt( "WEAPON: TOSS RELEASE")

	weapon.StopWeaponEffect( FX_SILENCE_READY_1P, FX_SILENCE_READY_3P )
	Grenade_OnWeaponTossReleaseAnimEvent( weapon, attackParams )

	#if SERVER
		// Optional developer/game-mode hook: a successfully released Silence
		// projectile also applies the normal timed Revenant Silence to its owner.
		if ( weapon.HasMod( SILENCE_SELF_MOD ) )
		{
			entity owner = weapon.GetWeaponOwner()
			if ( IsValid( owner ) && owner.IsPlayer() )
				thread SilenceThink( owner, owner, SILENCE_AREA_DURATION, Silence_GetEffectDuration(), true )
		}
	#endif

	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

#if SERVER
bool function ShouldStickToHitEnt( entity hitEnt )
{
	// Static ground uses world particles. Only attach a mover to moving geometry.
	return IsValid( hitEnt ) && !hitEnt.IsPlayer() && hitEnt.HasPusherAncestor()
}
#endif // SERVER

void function OnProjectileCollision_ability_silence( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical)
{
	projectile.proj.projectileBounceCount++
	bool isPassthrough = false
	if ( projectile.proj.projectileBounceCount <= projectile.GetProjectileWeaponSettingInt( eWeaponVar.projectile_ricochet_max_count )
			&& DotProduct( normal, <0, 0, 1> ) < SILENCE_BOUNCE_DOT_MAX )
	{
		return
	}

	#if SERVER
		entity player = projectile.GetOwner()
		vector projectileOrigin = projectile.GetOrigin()
		if ( IsValid( player ) )
		{
			const float CROUCH_COVER_HEIGHT_CLEARANCE = 41
			TraceResults trace = TraceLine( projectileOrigin, projectileOrigin + normal * CROUCH_COVER_HEIGHT_CLEARANCE, [projectile, hitEnt], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
			vector origin = trace.endPos
			TraceResults downTrace = TraceLine( origin, origin + <0,0,-CROUCH_COVER_HEIGHT_CLEARANCE>, [projectile], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
			if ( downTrace.fraction < 1.0 )
			{
				float upFraction = 1.0 - downTrace.fraction
				TraceResults upTrace = TraceLine( origin, origin + <0,0,CROUCH_COVER_HEIGHT_CLEARANCE * upFraction>, [projectile], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
				origin = upTrace.endPos
			}

			entity mover
			if ( ShouldStickToHitEnt( hitEnt ) )
			{
				mover = CreateArenasMover( SILENCE_MOVER_SCRIPTNAME, origin, FlattenAngles( projectile.GetAngles() ) )

				mover.SetParent( hitEnt )

				mover.RemoveFromAllRealms()
				mover.AddToOtherEntitysRealms( player )
			}
			thread CreateSilenceField( player, origin, mover, normal )
		}
		projectile.GrenadeExplode( normal )
	#endif
}

#if SERVER
void function CreateSilenceField( entity player, vector origin, entity mover, vector normal )
{
	player.EndSignal( "OnDestroy", "CleanUpPlayerAbilities" )
	if ( IsValid( mover ) )
	{
		mover.EndSignal( "OnDestroy" )
		OnThreadEnd( void function() : ( mover )
		{
			if ( IsValid( mover ) )
				mover.Destroy()
		} )
	}
	wait 0.25
	if ( !IsValid( player ) )	//Defensive fix - shouldn't be necessary R5DEV-123707
		return

	entity inflictor = CreateDamageInflictorHelper( SILENCE_AREA_DURATION )
	inflictor.SetScriptName( "arenas_silence_damage_inflictor" )
	inflictor.EndSignal( "OnDestroy" )
	inflictor.RemoveFromAllRealms()
	inflictor.AddToOtherEntitysRealms( player )

	if ( SILENCE_DEBUG )
		DebugDrawSphere( origin, SILENCE_AREA_RADIUS, 255, 0, 0, true, SILENCE_AREA_DURATION )

	if ( IsValid( mover ) )
	{
		EmitSoundOnEntity( mover, "Revenant_Silence_Sustain" )
	}
	else
	{
		EmitSoundAtPosition( TEAM_UNASSIGNED, origin, "Revenant_Silence_Sustain", player )
	}

	if ( SILENCE_DEBUG )
		DebugDrawSphere( origin, 100, 0, 255, 0, true, SILENCE_AREA_DURATION )

	vector center = origin
	float radius = SILENCE_AREA_RADIUS
	//float endTime = Time() + smokescreen.lifetime

	float offset = radius / 1.5
	array<vector> offsetVectors = [
	MapAngleToRadius( 0, 0 ),
	MapAngleToRadius( 0, offset ),
	MapAngleToRadius( 45, offset ),
	MapAngleToRadius( 90, offset ),
	MapAngleToRadius( 135, offset ),
	MapAngleToRadius( 180, offset ),
	MapAngleToRadius( 225, offset ),
	MapAngleToRadius( 270, offset ),
	MapAngleToRadius( 315, offset )
	]

	table<int ,array<entity> > smokeFXs
	for ( int i=0; i<offsetVectors.len(); i++ )
	{
		smokeFXs[i] <- [null,null]
	}

	OnThreadEnd(
	function() : ( smokeFXs, mover, origin )
		{
			foreach ( entArray in smokeFXs )
			{
				if ( IsValid( entArray[0] ) )
				{
					entArray[0].Destroy()
				}
				if ( IsValid( entArray[1] ) )
				{
					entArray[1].Destroy()
				}
			}
			if ( IsValid( mover ) )
			{
				StopSoundOnEntity( mover, "Revenant_Silence_Sustain" )
			}
			else
			{
				StopSoundAtPosition( origin, "Revenant_Silence_Sustain" )
			}
		}
	)

	bool fxDestroyed = false

	int team = player.GetTeam()
	while( true )
	{
		for ( int i=0; i<offsetVectors.len(); i++ )
		{
			if ( IsValid( mover ) )
				center = mover.GetOrigin()

			#if DEVELOPER
			if ( SILENCE_DEBUG )
				DebugDrawMark( center, 15, [0, 255, 0], true, 0.1 )
			#endif

			vector offsetVector = offsetVectors[i]
			vector offsetCenter = center + offsetVector
			vector radiusOrigin = offsetCenter
			int index = i==0?GetParticleSystemIndex( FX_SILENCE_SMOKE_CENTER ):GetParticleSystemIndex( FX_SILENCE_SMOKE )

			TraceResults trace

			trace = TraceLine( center, offsetCenter, [], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS, inflictor )

			#if DEVELOPER
			if ( SILENCE_DEBUG )
				DebugDrawLine( center, trace.endPos, 255,0,0, true, 0.1 )
			#endif

			if ( i != 0 && trace.hitEnt != null && !trace.hitSky )
			{
				vector dif = ( offsetCenter - center ) * trace.fraction
				radiusOrigin = center + dif

				if ( !fxDestroyed )
				{
					if ( trace.fraction < 0.5 )
					{
						if ( offsetVector != offsetVectors[0] )
						{
							if ( IsValid( smokeFXs[i][0] ) )
								smokeFXs[i][0].Destroy()

							if ( IsValid( smokeFXs[i][1] ) )
								smokeFXs[i][1].Destroy()
						}

						continue
					}
					else
					{
						//if ( i != 0 )
						//{
							if ( !IsValid( smokeFXs[i][0] ) )
							{
								entity fx
								if ( !IsValid( mover ) )
								{
									fx = StartParticleEffectInWorld_ReturnEntity( index, radiusOrigin + FX_SILENCE_SMOKE_OFFSET, <0,0,0> )
									EffectSetControlPointVector( fx, 1, center + FX_SILENCE_SMOKE_OFFSET )
								}
								else
								{
									fx = StartParticleEffectOnEntityWithPos_ReturnEntity( mover, index, FX_PATTACH_ABSORIGIN_FOLLOW_NOROTATE, -1, dif + FX_SILENCE_SMOKE_OFFSET, <0,0,0> )
									EffectAddTrackingForControlPoint( fx, 1, mover, FX_PATTACH_ABSORIGIN_FOLLOW_NOROTATE, mover.LookupAttachment( "REF" ) ) //probably needs and offset too
								}

								smokeFXs[i][0] = fx
								smokeFXs[i][1] = CreateTraceBlockerVolume( (radiusOrigin + FX_SILENCE_SMOKE_OFFSET), (radius * 0.45), true, CONTENTS_BLOCK_PING, team, SILENCE_TRACE_SCRIPTNAME )

								if ( IsValid( mover ) )
									smokeFXs[i][1].SetParent( mover )

								if ( IsValid( player ) )
								{
									foreach ( ent in smokeFXs[ i ] )
									{
										ent.RemoveFromAllRealms()
										ent.AddToOtherEntitysRealms( player )
									}
								}
							}
							else
							{
								vector org = radiusOrigin + FX_SILENCE_SMOKE_OFFSET
								if ( !IsValid( mover ) )
								{
									if ( IsValid( smokeFXs[i][0] ) )
										smokeFXs[i][0].SetOrigin( org )
									if ( IsValid( smokeFXs[i][1] ) )
										smokeFXs[i][1].SetOrigin( org )
									if ( SILENCE_DEBUG )
										DebugDrawSphere( org, 64, 0, 255, 255, true, 0.1 )
								}
							}
						//}
					}
				}
			}
			else if ( !fxDestroyed )
			{
				if ( !IsValid( smokeFXs[i][0] ) )
				{
					entity fx

					if ( !IsValid( mover ) )
					{
						fx = StartParticleEffectInWorld_ReturnEntity( index, offsetCenter + FX_SILENCE_SMOKE_OFFSET, <0,0,0> )
						EffectSetControlPointVector( fx, 1, center + FX_SILENCE_SMOKE_OFFSET)
					}
					else
					{
						fx = StartParticleEffectOnEntityWithPos_ReturnEntity( mover, index, FX_PATTACH_ABSORIGIN_FOLLOW_NOROTATE, -1, offsetVector + FX_SILENCE_SMOKE_OFFSET, <0,0,0> )
						EffectAddTrackingForControlPoint( fx, 1, mover, FX_PATTACH_ABSORIGIN_FOLLOW_NOROTATE, mover.LookupAttachment( "REF" ) ) //probably needs and offset too
					}

					smokeFXs[i][0] = fx
					smokeFXs[i][1] = CreateTraceBlockerVolume( (offsetCenter + FX_SILENCE_SMOKE_OFFSET), (radius * 0.45), true, CONTENTS_BLOCK_PING, team, SILENCE_TRACE_SCRIPTNAME )

					if ( IsValid( mover ) )
						smokeFXs[i][1].SetParent( mover )

					if ( IsValid( player ) )
					{
						foreach ( ent in smokeFXs[ i ] )
						{
							ent.RemoveFromAllRealms()
							ent.AddToOtherEntitysRealms( player )
						}
					}
				}
				else
				{
					vector org = offsetCenter + FX_SILENCE_SMOKE_OFFSET
					if ( !IsValid( mover ) )
					{
						if ( IsValid( smokeFXs[i][0] ) )
							smokeFXs[i][0].SetOrigin( org )
						if ( IsValid( smokeFXs[i][1] ) )
							smokeFXs[i][1].SetOrigin( org )
						if ( SILENCE_DEBUG )
							DebugDrawSphere( org, 64, 0, 255, 255, true, 0.1 )
					}
				}
			}
		}

		vector explosionOrigin = IsValid( mover ) ? mover.GetOrigin() : origin
		Explosion_DamageDefSimple( damagedef_ability_silence, explosionOrigin, player, inflictor, explosionOrigin )
		WaitFrame()
	}
}

// HACK - Push into damageSourceIDCallbacks after R5DEV-124266 is finished
void function Hack_HandleSilenceDamage( entity ent, var damageInfo )
{
	int damageSourceID = DamageInfo_GetDamageSourceIdentifier( damageInfo )

	if ( damageSourceID == eDamageSourceId.damagedef_ability_silence )
	{

		if ( !IsFlyer( ent ) )
		{
			DamageInfo_SetDamage( damageInfo, 0.0 )
			return
		}
	}
}

void function ApplySilence( entity ent, var damageInfo )
{
	// The generic damage ID can be used by other modes/mods. Handle only
	// this private ability's actual projectile or marked area-damage helper.
	entity source = DamageInfo_GetInflictor( damageInfo )
	if ( !IsValid( source ) || (source.GetScriptName() != "arenas_silence_damage_inflictor"
		&& !(source.IsProjectile() && source.ProjectileGetWeaponClassName() == "mp_ability_silence")) )
		return
	if ( !IsValid( ent ) ) // defensive check for R5DEV-133937
		return

	if ( ent.GetScriptName() == GIBRALTAR_GUN_SHIELD_NAME )
		ent = ent.GetOwner()

	if ( !IsValid( ent ) || !ent.IsPlayer() )
		return

	bool heightCheck = false
	vector damagePos = DamageInfo_GetDamagePosition( damageInfo )
	if ( damagePos.z >= ent.GetWorldSpaceCenter().z )
	{
		if ( damagePos.z - ent.GetOrigin().z < 100 ) //Tune with debug circles to match FX size
			heightCheck = true
	}
	else
	{
		if ( ent.EyePosition().z - damagePos.z < 100 ) //Tune with debug circles to match FX size
			heightCheck = true
	}
	if ( heightCheck )
	{
		entity silenceOwner = DamageInfo_GetAttacker( damageInfo )
		if ( !IsValid( silenceOwner ) || silenceOwner.GetTeam() == ent.GetTeam() )
		{
			DamageInfo_SetDamage( damageInfo, 0.0 )
			return //(mk): don't silence yourself.
		}

		if ( silenceOwner.IsPlayer() && silenceOwner.HasPassive( ePassives.PAS_FEAR_PARALYSIS ) )
			StatusEffect_AddTimed( ent, eStatusEffect.move_slow, 0.25, 2.5, 0.5 )

		float effectDuration = Silence_GetEffectDuration()
		thread SilenceThink( ent, silenceOwner, SILENCE_AREA_DURATION, effectDuration, true )
	}
	else
	{
		DamageInfo_SetDamage( damageInfo, 0.0 )
		entity inflictor = DamageInfo_GetInflictor( damageInfo )
		if ( IsValid( inflictor ) )
			inflictor.e.damagedEntities.fastremovebyvalue( ent )
	}

	ent.Signal( "hasBeenSilenced" )
}
#endif //SERVER

float function Silence_GetEffectDuration()
{
	return file.effectDuration
}
