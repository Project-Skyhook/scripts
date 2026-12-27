global function OnProjectileCollision_weapon_throwingknife

void function OnProjectileCollision_weapon_throwingknife( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical )
{
	if ( !IsValid( projectile ) || !IsValid( hitEnt ) || projectile.GetOwner() == hitEnt )
		return

	projectile.SetDoesExplode( false )
	bool ignore = hitEnt.IsPlayer() && ( IsFriendlyTeam( hitEnt.GetTeam(), projectile.GetTeam() ) || Bleedout_IsBleedingOut( hitEnt ) )
	vector dir = Normalize( projectile.GetVelocity() )
	table collision = { pos = pos + dir, normal = LengthSqr( dir ) > 0 ? dir : normal, hitEnt = hitEnt, hitbox = hitbox }
	bool stuck = !ignore && PlantStickyEntity( projectile, collision, <90, 0, 0> )

	#if SERVER
		if ( stuck )
			thread ThrowingKnife_Cleanup( projectile )
		else
			projectile.Destroy()
	#endif
}

#if SERVER
void function ThrowingKnife_Cleanup( entity projectile )
{
	projectile.EndSignal( "OnDestroy" )
	wait 5.0
	projectile.Destroy()
}
#endif
