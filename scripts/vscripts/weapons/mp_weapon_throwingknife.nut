global function OnWeaponActivate_weapon_throwingknife
global function OnProjectileCollision_weapon_throwingknife

void function OnWeaponActivate_weapon_throwingknife( entity weapon )
{
	#if SERVER
		entity owner = weapon.GetWeaponOwner()
		bool hasSensor = IsValid( owner ) && owner.IsPlayer() && PlayerHasPassive( owner, ePassives.PAS_PARIAH )
		if ( hasSensor && !weapon.HasMod( "seer_passive_throwingknife" ) )
			weapon.AddMod( "seer_passive_throwingknife" )
		else if ( !hasSensor && weapon.HasMod( "seer_passive_throwingknife" ) )
			weapon.RemoveMod( "seer_passive_throwingknife" )
	#endif
}

void function OnProjectileCollision_weapon_throwingknife( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical )
{
	if ( !IsValid( projectile ) )
		return

	projectile.SetDoesExplode( false )
	#if SERVER
		projectile.kv.solid = SOLID_NONE
		entity weapon = projectile.GetWeaponSource()
		if ( IsValid( weapon ) )
			StopSoundOnEntity( projectile, GetGrenadeProjectileSound( weapon ) )
	#endif

	bool canStick = IsValid( hitEnt ) && projectile.GetOwner() != hitEnt
	if ( canStick && ( hitEnt.IsPlayer() || hitEnt.IsNPC() ) )
		canStick = IsAlive( hitEnt )
	if ( canStick && hitEnt.IsPlayer() )
		canStick = !IsFriendlyTeam( hitEnt.GetTeam(), projectile.GetTeam() ) && !Bleedout_IsBleedingOut( hitEnt ) && StatusEffect_GetTimeRemaining( hitEnt, eStatusEffect.death_totem_recall ) <= 0.0

	vector velocity = projectile.GetVelocity()
	vector dir = LengthSqr( velocity ) > 0 ? Normalize( velocity ) : normal
	vector point = pos + projectile.proj.savedDir
	table collision = { pos = point, normal = dir, hitEnt = hitEnt, hitbox = hitbox }
	bool stuck = canStick && PlantStickyEntity( projectile, collision, <90, 0, 0> )

	#if SERVER
		if ( stuck )
			thread ThrowingKnife_Cleanup( projectile, hitEnt )
		else
			projectile.Destroy()
	#elseif CLIENT
		if ( !stuck )
		{
			// Stop the predicted throw while the server's deletion is in flight.
			projectile.StopPhysics()
			projectile.SetVelocity( <0, 0, 0> )
			if ( LegalOrigin( point ) )
				projectile.SetOrigin( point )
		}
	#endif
}

#if SERVER
void function ThrowingKnife_Cleanup( entity projectile, entity hitEnt )
{
	projectile.EndSignal( "OnDestroy" )
	hitEnt.EndSignal( "OnDestroy" )
	if ( hitEnt.IsPlayer() || hitEnt.IsNPC() )
		hitEnt.EndSignal( "OnDeath" )

	OnThreadEnd(
		function() : ( projectile )
		{
			if ( IsValid( projectile ) )
				projectile.Destroy()
		}
	)

	wait 5.0
}
#endif
