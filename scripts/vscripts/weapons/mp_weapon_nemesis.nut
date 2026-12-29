global function Nemesis_Init
global function Nemesis_IsWeapon
global function Nemesis_GetCharge
global function Nemesis_GetDecayDelayRemaining
global function Nemesis_OnActivate
global function Nemesis_OnPrimaryAttack

const string NEMESIS_CLASS = "mp_weapon_nemesis"
const string NEMESIS_HEAT_PREFIX = "nemesis_heat_"
const int NEMESIS_CHARGE_Q = 24000
const int NEMESIS_CHARGE_PER_BULLET_Q = 1000
const float NEMESIS_DECAY_DELAY = 8.0
const float NEMESIS_DECAY_TIME = 8.0

#if SERVER
struct
{
	table<entity, bool> running
	table<entity, float> charge
} file
#endif

#if CLIENT
struct
{
} file
#endif

void function Nemesis_Init()
{
	PrecacheWeapon( NEMESIS_CLASS )
}

bool function Nemesis_IsWeapon( entity weapon )
{
	return IsValid( weapon ) && weapon.GetWeaponClassName() == NEMESIS_CLASS
}

float function Nemesis_GetCharge( entity weapon )
{
	if ( !Nemesis_IsWeapon( weapon ) )
		return 0.0
	return clamp( float( weapon.GetScriptInt0() ) / float( NEMESIS_CHARGE_Q ), 0.0, 1.0 )
}

float function Nemesis_GetDecayDelayRemaining( entity weapon )
{
	if ( Nemesis_GetCharge( weapon ) <= 0.0 )
		return 0.0
	return max( weapon.GetScriptTime0() - Time(), 0.0 )
}

void function Nemesis_OnActivate( entity weapon )
{
	OnWeaponActivate_weapon_basic_bolt( weapon )
#if SERVER
	if ( !(weapon in file.running) )
	{
		file.running[weapon] <- true
		file.charge[weapon] <- Nemesis_GetCharge( weapon )
		thread Nemesis_ChargeThink( weapon )
	}
#endif
}

var function Nemesis_OnPrimaryAttack( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	if ( weapon.GetWeaponPrimaryClipCount() <= 0 )
		return 0
	var result = OnWeaponPrimaryAttack_weapon_basic_bolt( weapon, attackParams )
#if SERVER
	// The engine invokes this once per bullet in its native four-shot burst.
	// It still owns ammo consumption, projectile prediction and burst scheduling.
	float charge = Nemesis_GetCharge( weapon )
	if ( weapon in file.charge )
		charge = file.charge[weapon]
	charge = min( charge + float( NEMESIS_CHARGE_PER_BULLET_Q ) / float( NEMESIS_CHARGE_Q ), 1.0 )
	file.charge[weapon] <- charge
	weapon.SetScriptTime0( Time() + NEMESIS_DECAY_DELAY )
	Nemesis_PublishCharge( weapon, charge )
#endif
	return result
}

#if SERVER
void function Nemesis_PublishCharge( entity weapon, float charge )
{
	int quantized = int( clamp( charge, 0.0, 1.0 ) * float( NEMESIS_CHARGE_Q ) + 0.5 )
	weapon.SetScriptInt0( quantized )
	// 17 attachments, Tempest and 13 heat states fit the native 31-mod mask, a cold gun has none.
	// The replicated charge remains continuous for the RUI and audio.
	int stage = quantized * 13 / NEMESIS_CHARGE_Q
	string required = stage > 0 ? NEMESIS_HEAT_PREFIX + string( stage ) : ""
	if ( required != "" && weapon.HasMod( required ) )
		return
	array<string> mods
	foreach ( string mod in weapon.GetMods() )
	{
		if ( mod.find( NEMESIS_HEAT_PREFIX ) != 0 )
			mods.append( mod )
	}
	if ( required != "" )
		mods.append( required )
	else if ( mods.len() == weapon.GetMods().len() )
		return // already cold
	weapon.SetMods( mods )
}

void function Nemesis_ChargeThink( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( weapon )
		{
			if ( weapon in file.running )
				delete file.running[weapon]
			if ( weapon in file.charge )
				delete file.charge[weapon]
		}
	)
	float previous = Time()
	while ( true )
	{
		float now = Time()
		float charge = file.charge[weapon]
		entity owner = weapon.GetWeaponOwner()
		if ( IsValid( owner ) && owner.IsPlayer() && !IsAlive( owner ) )
		{
			charge = 0.0
			weapon.SetScriptTime0( 0.0 )
		}
		else if ( now > weapon.GetScriptTime0() )
		{
			float elapsed = max( now - max( previous, weapon.GetScriptTime0() ), 0.0 )
			charge = max( charge - elapsed / NEMESIS_DECAY_TIME, 0.0 )
		}
		file.charge[weapon] = charge
		Nemesis_PublishCharge( weapon, charge )
		previous = now
		wait 0.05
	}
}
#endif

