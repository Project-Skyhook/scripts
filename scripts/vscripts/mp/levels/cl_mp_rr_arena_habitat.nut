global function ClientCodeCallback_MapInit

const float HABITAT_LEVIATHAN_CYCLE_GAP = 0.3

struct
{
	float lastLeviathanCycle = -1.0
} file

void function ClientCodeCallback_MapInit()
{
	Habitat_Init()
	PrecacheModel( HABITAT_LEVIATHAN_MODEL )
	AddTargetNameCreateCallback( "leviathan_marker", Habitat_OnLeviathanMarkerCreated )
	AddTargetNameCreateCallback( "leviathan_marker2", Habitat_OnLeviathanMarkerCreated )
	AddTargetNameCreateCallback( "leviathan_marker3", Habitat_OnLeviathanMarkerCreated )
}

void function Habitat_OnLeviathanMarkerCreated( entity marker )
{
	entity leviathan = CreateClientSidePropDynamic( marker.GetOrigin(), marker.GetAngles(), HABITAT_LEVIATHAN_MODEL )
	SetAnimateInStaticShadow( leviathan, true )
	thread Habitat_PlayLeviathanIdle( marker, leviathan )
}

void function Habitat_PlayLeviathanIdle( entity marker, entity leviathan )
{
	marker.EndSignal( "OnDestroy" )
	leviathan.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function () : ( leviathan )
		{
			if ( IsValid( leviathan ) )
				leviathan.Destroy()
		}
	)

	leviathan.Anim_Play( "ACT_IDLE" )
	float cycle
	if ( file.lastLeviathanCycle < 0.0 )
	{
		cycle = RandomFloat( 1.0 )
	}
	else
	{
		float variation = RandomFloat( 1.0 - 2.0 * HABITAT_LEVIATHAN_CYCLE_GAP )
		cycle = ( file.lastLeviathanCycle + HABITAT_LEVIATHAN_CYCLE_GAP + variation ) % 1.0
	}

	file.lastLeviathanCycle = cycle
	leviathan.SetCycle( cycle )
	WaitForever()
}
