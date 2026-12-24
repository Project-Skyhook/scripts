// Evac Ship Sequence (Backported from S21 Respawn server/client logic for Shadowfall / Shadow Royale)
global function Sh_EvacShip_Init

#if SERVER
global function CreateEvacShipSequence
global function GetEvacShipPassengers
global function EvacShipForceEarlyDeparture
global function AddEntityCallback_OnEvacShipBeginningApproach
global function AddEntityCallback_OnEvacShipArrived
global function AddEntityCallback_OnEvacShipDeparted
global function AddEntityCallback_OnEvacShipPlayerBoarded
global function AddEntityCallback_OnEvacShipDepartureCompleted
global function IsPlayerEvacShipPassenger
#endif

global const string EVAC_DROPSHIP_TARGETNAME = "evac_dropship"
global const int    EVAC_SHIP_PASSENGERS_MAX = 6

const float DEFAULT_TIME_UNTIL_SHIP_ARRIVES = 60.0
const float DEFAULT_TIME_UNTIL_SHIP_DEPARTS = 30.0
const float DEFAULT_EVAC_RADIUS = 256.0
const float EVAC_SHIP_Z_OFFSET = 128.0

#if SERVER
const asset  EVAC_SHIP_MODEL = $"mdl/vehicle/goblin_dropship/goblin_dropship.rmdl"
const asset  FX_EVAC_BEACON  = $"P_lootcache_far_beam"
const asset  FX_EVAC_FLARE   = $"P_road_flare"
const string SFX_EVAC_FLYIN  = "goblin_imc_evac_hover"

global struct EvacShipData
{
	entity evacShip
	entity evacShipTrigger
	entity evacFlareFx
	entity evacBeaconFx
	array<entity> passengers
	float timeToArrive
	float timeToDepart
	vector origin
	vector angles
	int friendlyTeamOrAlliance = -1
	bool arrived = false
	bool departing = false
	bool shouldDepartIfFull = false

	array< void functionref( entity ) >         callbacksOnBeginningApproach
	array< void functionref( entity ) >         callbacksOnArrived
	array< void functionref( entity ) >         callbacksOnDeparted
	array< void functionref( entity, entity ) > callbacksOnPlayerBoarded
	array< void functionref( entity ) >         callbacksOnDepartureCompleted
}
#endif

struct
{
	#if SERVER
		table<entity, EvacShipData> evacShipDataStructs
	#endif
} file

void function Sh_EvacShip_Init()
{
	#if SERVER
		PrecacheModel( EVAC_SHIP_MODEL )
		PrecacheParticleSystem( FX_EVAC_BEACON )
		PrecacheParticleSystem( FX_EVAC_FLARE )
		RegisterSignal( "EvacShipForceDepart" )
	#endif
}

#if SERVER
entity function CreateEvacShipSequence( vector origin, vector angles, float evacRadius = DEFAULT_EVAC_RADIUS, int friendlyTeamOrAlliance = -1, float timeToArrive = DEFAULT_TIME_UNTIL_SHIP_ARRIVES, float timeToDepart = DEFAULT_TIME_UNTIL_SHIP_DEPARTS, bool shouldDepartIfFull = false )
{
	entity ship = CreateEntity( "npc_dropship" )
	SetSpawnOption_AISettings( ship, "npc_dropship_respawn" )
	SetTargetName( ship, EVAC_DROPSHIP_TARGETNAME )
	ship.SetOrigin( origin + <0, 0, EVAC_SHIP_Z_OFFSET> )
	ship.SetAngles( angles )
	DispatchSpawn( ship )
	ship.SetInvulnerable()
	ship.DisableHibernation()
	ship.MakeInvisible()

	EvacShipData data
	data.evacShip = ship
	data.origin = origin
	data.angles = angles
	data.friendlyTeamOrAlliance = friendlyTeamOrAlliance
	data.timeToArrive = timeToArrive
	data.timeToDepart = timeToDepart
	data.shouldDepartIfFull = shouldDepartIfFull

	data.evacFlareFx = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( FX_EVAC_FLARE ), origin, <0, 0, 0> )
	data.evacBeaconFx = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( FX_EVAC_BEACON ), origin, <0, 0, 0> )

	file.evacShipDataStructs[ ship ] <- data
	thread EvacShipLifecycle_Thread( data, evacRadius )
	return ship
}

void function EvacShipLifecycle_Thread( EvacShipData data, float evacRadius )
{
	entity ship = data.evacShip
	EndSignal( ship, "OnDestroy" )

	OnThreadEnd(
		function() : ( data, ship )
		{
			if ( IsValid( data.evacShipTrigger ) )
				data.evacShipTrigger.Destroy()
			if ( IsValid( data.evacFlareFx ) )
				data.evacFlareFx.Destroy()
			if ( IsValid( data.evacBeaconFx ) )
				data.evacBeaconFx.Destroy()
			if ( ship in file.evacShipDataStructs )
				delete file.evacShipDataStructs[ ship ]
		}
	)

	// Wait for approach window
	float approachLead = min( 8.0, data.timeToArrive )
	if ( data.timeToArrive > approachLead )
		wait ( data.timeToArrive - approachLead )

	foreach ( cb in data.callbacksOnBeginningApproach )
		cb( ship )

	if ( approachLead > 0.0 )
		wait approachLead

	// Warp in and hover at evac LZ
	ship.MakeVisible()
	EmitSoundOnEntity( ship, SFX_EVAC_FLYIN )
	data.arrived = true

	foreach ( cb in data.callbacksOnArrived )
		cb( ship )

	// Monitor boarding radius at LZ
	thread EvacShipMonitorBoarding_Thread( data, evacRadius )

	WaitSignalTimeout( ship, data.timeToDepart, "EvacShipForceDepart" )

	// Depart
	data.departing = true

	foreach ( cb in data.callbacksOnDeparted )
		cb( ship )

	ship.NonPhysicsMoveTo( data.origin + <0, 0, 4500>, 6.0, 2.0, 0.0 )
	wait 6.0

	foreach ( cb in data.callbacksOnDepartureCompleted )
		cb( ship )

	ship.Hide()
	ship.Destroy()
}

void function EvacShipMonitorBoarding_Thread( EvacShipData data, float evacRadius )
{
	entity ship = data.evacShip
	EndSignal( ship, "OnDestroy" )
	EndSignal( ship, "EvacShipForceDepart" )

	float radiusSq = evacRadius * evacRadius
	while ( !data.departing )
	{
		foreach ( entity player in GetPlayerArray_Alive() )
		{
			if ( !IsValid( player ) || Bleedout_IsBleedingOut( player ) )
				continue
			if ( data.passengers.contains( player ) )
				continue
			if ( data.friendlyTeamOrAlliance != -1 && player.GetTeam() != data.friendlyTeamOrAlliance )
				continue
			if ( data.passengers.len() >= EVAC_SHIP_PASSENGERS_MAX )
				break

			if ( Distance2DSqr( player.GetOrigin(), data.origin ) <= radiusSq && fabs( player.GetOrigin().z - data.origin.z ) <= 220.0 )
			{
				BoardEvacShip( data, player )
				if ( data.shouldDepartIfFull && data.passengers.len() >= EVAC_SHIP_PASSENGERS_MAX )
				{
					ship.Signal( "EvacShipForceDepart" )
					return
				}
			}
		}
		wait 0.1
	}
}

void function BoardEvacShip( EvacShipData data, entity player )
{
	data.passengers.append( player )
	player.SetInvulnerable()
	player.FreezeControlsOnServer()
	player.Hide()
	player.NotSolid()
	player.SetParent( data.evacShip )
	player.SetOrigin( data.evacShip.GetOrigin() )

	foreach ( cb in data.callbacksOnPlayerBoarded )
		cb( data.evacShip, player )
}

array<entity> function GetEvacShipPassengers( entity ship )
{
	if ( ship in file.evacShipDataStructs )
		return file.evacShipDataStructs[ ship ].passengers
	return []
}

bool function IsPlayerEvacShipPassenger( entity player )
{
	foreach ( entity ship, EvacShipData data in file.evacShipDataStructs )
	{
		if ( data.passengers.contains( player ) )
			return true
	}
	return false
}

void function EvacShipForceEarlyDeparture( entity ship )
{
	if ( IsValid( ship ) )
		ship.Signal( "EvacShipForceDepart" )
}

void function AddEntityCallback_OnEvacShipBeginningApproach( entity ship, void functionref( entity ) callback )
{
	if ( ship in file.evacShipDataStructs )
		file.evacShipDataStructs[ ship ].callbacksOnBeginningApproach.append( callback )
}

void function AddEntityCallback_OnEvacShipArrived( entity ship, void functionref( entity ) callback )
{
	if ( ship in file.evacShipDataStructs )
		file.evacShipDataStructs[ ship ].callbacksOnArrived.append( callback )
}

void function AddEntityCallback_OnEvacShipDeparted( entity ship, void functionref( entity ) callback )
{
	if ( ship in file.evacShipDataStructs )
		file.evacShipDataStructs[ ship ].callbacksOnDeparted.append( callback )
}

void function AddEntityCallback_OnEvacShipPlayerBoarded( entity ship, void functionref( entity, entity ) callback )
{
	if ( ship in file.evacShipDataStructs )
		file.evacShipDataStructs[ ship ].callbacksOnPlayerBoarded.append( callback )
}

void function AddEntityCallback_OnEvacShipDepartureCompleted( entity ship, void functionref( entity ) callback )
{
	if ( ship in file.evacShipDataStructs )
		file.evacShipDataStructs[ ship ].callbacksOnDepartureCompleted.append( callback )
}
#endif
