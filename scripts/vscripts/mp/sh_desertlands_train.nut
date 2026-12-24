//=========================================================
//	sh_desertlands_train.nut (Backported S21 train stop panel, station stops & APIs)
//=========================================================

#if CLIENT
global function DesertlandsTrainAnnouncer_Init
global function ServerCallback_SetDesertlandsTrainAtStation
global function SCB_DLandsTrain_SetCustomSpeakerIdx
#endif

global function IsDesertlandsTrainAtStation
global function DesertlandsTrain_PreMapInit

#if SERVER
global function DesertlandsTrain_Init
global function DesertlandsTrain_Dev_TpPlayerZeroToTrain
global function DesertlandsTrain_GetJunctionNext
global function DesertlandsTrain_ThreadCheckJuncs
global function DesertlandsTrain_GetTrain
global function DesertlandsTrain_IsPlayerOnTrain
global function DesertlandsTrain_IsTeamOnTrain
global function DesertlandsTrain_SetMaxSpeed
global function DesertlandsTrain_SetAcceleration
global function DesertlandsTrain_SetWaitDuration
global function DesertlandsTrain_ForceTrainLeaveStation
global function DesertlandsTrain_AddCallback_TrainArrivedAtStation
global function DesertlandsTrain_AddCallback_TrainLeavingFromStation
#endif

const string TRAIN_MOVER_NAME = "desertlands_train_mover"
const int TRAIN_CAR_COUNT = 6

#if SERVER
const float TRAIN_DEFAULT_ACCELERATION = 50.0
const float TRAIN_DEFAULT_INIT_SPEED = 500.0
const float TRAIN_DEFAULT_MAX_SPEED = 500.0
const int   TRAIN_CAR_OFFSET = 850
const float TRAIN_EMERGENCY_STOP_DURATION = 60.0
const float TRAIN_STATION_WAIT_DURATION = 20.0
const float TRAIN_PLAYER_ON_TRAIN_DIST_SQ = 360.0 * 360.0

const asset  TRAIN_POI_BEAM = $"P_ar_hot_zone_far"
const string SFX_TRAIN_HORN = "Train_Horn_3P"
const string SFX_TRAIN_EMERGENCY_BRAKE_ACTIVATE = "Train_ControlPanel_Stop"
const string SFX_TRAIN_EMERGENCY_BRAKE_DEACTIVATE = "Train_ControlPanel_Start"
const string SFX_TRAIN_STOP_PANEL_DENY = "Train_ControlPanel_Deny"

enum eTrainState
{
	MOVING,
	STOPPED_EMERGENCY,
	STOPPED_STATION
}
#endif // SERVER

struct
{
	bool trainStoppedAtStation = false
	int  true_trainCarCount = TRAIN_CAR_COUNT
	int  customQueueIdx

	#if SERVER
		array<entity> cars
		entity        trainHead = null
		entity        stopPanel = null
		entity        lastStationNode = null
		int           trainState = eTrainState.MOVING
		float         maxSpeed = TRAIN_DEFAULT_MAX_SPEED
		float         acceleration = TRAIN_DEFAULT_ACCELERATION
		float         stationWaitDuration = TRAIN_STATION_WAIT_DURATION

		array< void functionref() > callbacks_trainArrivedAtStation
		array< void functionref() > callbacks_trainLeavingFromStation
	#endif
} file

#if CLIENT
void function DesertlandsTrainAnnouncer_Init()
{
	RegisterCSVDialogue( $"datatable/dialogue/train_dialogue.rpak" )
	AddCallback_EntitiesDidLoad( InitTrainClientEnts )
	AddCallback_FullUpdate( TrainOnFullUpdate )
}

void function InitTrainClientEnts()
{
	if ( !Desertlands_IsTrainEnabled() )
		return

	entity trainMover = GetEntByScriptName( format( "%s_%i", TRAIN_MOVER_NAME, 0 ) )
	foreach ( entity ambientGeneric in GetEntArrayByScriptName( "Vehicles_Train_SpeedController" ) )
		ambientGeneric.SetSoundCodeControllerEntity( trainMover )
}
#endif

void function DesertlandsTrain_PreMapInit()
{
	AddCallback_OnNetworkRegistration( DesertlandsTrain_OnNetworkRegistration )
}

void function DesertlandsTrain_OnNetworkRegistration()
{
	Remote_RegisterClientFunction( "SCB_DLandsTrain_SetCustomSpeakerIdx", "int", 0 )
}

#if CLIENT
void function SCB_DLandsTrain_SetCustomSpeakerIdx( int speakerIdx )
{
	file.customQueueIdx = speakerIdx
	InitAnnouncerEnts()
}

void function InitAnnouncerEnts()
{
	int numTrainCars = GetCurrentPlaylistVarInt( "desertlands_script_train_car_count", TRAIN_CAR_COUNT )
	array<entity> customSpeakers1

	if ( numTrainCars >= 1 )
		customSpeakers1.append( GetEntByScriptName( "train_announcer_target_0" ) )
	if ( numTrainCars >= 3 )
		customSpeakers1.append( GetEntByScriptName( "train_announcer_target_2" ) )
	if ( numTrainCars >= 5 )
		customSpeakers1.append( GetEntByScriptName( "train_announcer_target_4" ) )
}

void function TrainOnFullUpdate()
{
	if ( !Desertlands_IsTrainEnabled() )
		return
}
#endif

#if SERVER
entity function DesertlandsTrain_GetTrain()
{
	return file.trainHead
}

void function DesertlandsTrain_SetMaxSpeed( float newMaxSpeed )
{
	file.maxSpeed = max( 100.0, newMaxSpeed )
}

void function DesertlandsTrain_SetAcceleration( float newAcceleration )
{
	file.acceleration = max( 10.0, newAcceleration )
}

void function DesertlandsTrain_SetWaitDuration( float newWaitDuration )
{
	file.stationWaitDuration = max( 2.0, newWaitDuration )
}

void function DesertlandsTrain_AddCallback_TrainArrivedAtStation( void functionref() callbackFunc )
{
	file.callbacks_trainArrivedAtStation.append( callbackFunc )
}

void function DesertlandsTrain_AddCallback_TrainLeavingFromStation( void functionref() callbackFunc )
{
	file.callbacks_trainLeavingFromStation.append( callbackFunc )
}

bool function DesertlandsTrain_IsPlayerOnTrain( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return false

	vector pOrg = player.GetOrigin()
	foreach ( entity car in file.cars )
	{
		if ( IsValid( car ) && DistanceSqr( pOrg, car.GetOrigin() ) <= TRAIN_PLAYER_ON_TRAIN_DIST_SQ )
			return true
	}
	return false
}

bool function DesertlandsTrain_IsTeamOnTrain( int team )
{
	foreach ( entity player in GetPlayerArrayOfTeam_Alive( team ) )
	{
		if ( DesertlandsTrain_IsPlayerOnTrain( player ) )
			return true
	}
	return false
}

void function BroadcastTrainAtStation( bool atStation )
{
	file.trainStoppedAtStation = atStation
	foreach ( entity player in GetPlayerArray() )
		Remote_CallFunction_NonReplay( player, "ServerCallback_SetDesertlandsTrainAtStation", atStation )
}

void function DesertlandsTrain_ForceTrainLeaveStation()
{
	if ( IsValid( file.trainHead ) )
		file.trainHead.Signal( "TrainForceResume" )
}

void function OnTrainStopPanelActivate( entity panel, entity player, int useInputFlags )
{
	if ( ( useInputFlags & USE_INPUT_DEFAULT ) == 0 )
		return

	if ( file.cars.len() == 0 || !IsValid( file.trainHead ) )
		return

	if ( file.trainState == eTrainState.MOVING )
	{
		file.trainState = eTrainState.STOPPED_EMERGENCY
		foreach ( entity car in file.cars )
		{
			if ( IsValid( car ) )
				car.Train_StopSmoothly()
		}

		EmitSoundOnEntity( panel, SFX_TRAIN_EMERGENCY_BRAKE_ACTIVATE )
		panel.SetUsePrompts( "#TRAIN_CAN_START_HINT", "#TRAIN_CAN_START_HINT" )
		BroadcastTrainAtStation( true )
		thread ResumeTrainAfterEmergencyStop()
	}
	else if ( file.trainState == eTrainState.STOPPED_EMERGENCY || file.trainState == eTrainState.STOPPED_STATION )
	{
		ResumeTrainNow()
	}
	else
	{
		EmitSoundOnEntityOnlyToPlayer( panel, player, SFX_TRAIN_STOP_PANEL_DENY )
	}
}

void function ResumeTrainAfterEmergencyStop()
{
	EndSignal( file.trainHead, "OnDestroy" )
	EndSignal( file.trainHead, "TrainForceResume" )

	wait TRAIN_EMERGENCY_STOP_DURATION

	if ( file.trainState == eTrainState.STOPPED_EMERGENCY )
		ResumeTrainNow()
}

void function ResumeTrainNow()
{
	if ( file.cars.len() == 0 || !IsValid( file.trainHead ) )
		return

	file.trainHead.Signal( "TrainForceResume" )
	file.trainState = eTrainState.MOVING
	BroadcastTrainAtStation( false )

	if ( IsValid( file.stopPanel ) )
	{
		EmitSoundOnEntity( file.stopPanel, SFX_TRAIN_EMERGENCY_BRAKE_DEACTIVATE )
		file.stopPanel.SetUsePrompts( "#TRAIN_CAN_STOP_HINT", "#TRAIN_CAN_STOP_HINT" )
	}

	EmitSoundOnEntity( file.trainHead, SFX_TRAIN_HORN )

	foreach ( func in file.callbacks_trainLeavingFromStation )
		func()

	entity curNode = file.trainHead.Train_GetLastNode()
	if ( IsValid( curNode ) )
	{
		for ( int i = 0; i < file.cars.len(); i++ )
		{
			if ( IsValid( file.cars[i] ) )
				file.cars[i].Train_MoveToTrainNode( curNode, file.maxSpeed, file.acceleration )
		}
	}
}

void function DesertlandsTrain_Dev_TpPlayerZeroToTrain()
{
	entity trainhead = GetEntByScriptName( format( "%s_%i", TRAIN_MOVER_NAME, 0 ) )
	if ( !IsValid( trainhead ) )
		return

	array<entity> players = GetPlayerArray()
	if ( players.len() > 0 )
		players[0].SetOrigin( trainhead.GetOrigin() + <0, 0, 256> )
}

void function DesertlandsTrain_ThreadCheckJuncs( array<entity> cars )
{
	if ( cars.len() == 0 )
		return

	entity lastJunction = null
	string nextDirection = [ "left", "right" ].getrandom()

	while ( true )
	{
		wait 0.05

		if ( file.trainState != eTrainState.MOVING )
			continue

		foreach ( entity car in cars )
		{
			if ( !IsValid( car ) )
				continue

			entity cur = car.Train_GetLastNode()
			if ( !IsValid( cur ) || !cur.HasKey( "script_name" ) )
				continue

			string nodeName = expect string( cur.kv.script_name )
			if ( nodeName.find( "_inward" ) > 0 )
			{
				entity nextNode = DesertlandsTrain_GetJunctionNext( car, cur )
				if ( IsValid( nextNode ) )
					car.Train_MoveToTrainNode( nextNode, file.maxSpeed, file.acceleration )
			}
			else if ( nodeName.find( "_outward" ) > 0 )
			{
				if ( lastJunction != cur )
				{
					nextDirection = [ "left", "right" ].getrandom()
					lastJunction = cur
				}
				entity nextNode = DesertlandsTrain_GetJunctionNext( car, cur, nextDirection )
				if ( IsValid( nextNode ) )
					car.Train_MoveToTrainNode( nextNode, file.maxSpeed, file.acceleration )
			}
		}
	}
}

entity function DesertlandsTrain_GetJunctionNext( entity car, entity node, string noteworthy = "" )
{
	array<entity> junctions = GetEntArrayByScriptName( "train_track_helper_junction" )
	foreach ( entity junc in junctions )
	{
		bool isOurJunc = false
		array<entity> links = junc.GetLinkEntArray()
		foreach ( entity link in links )
		{
			if ( link == node )
			{
				isOurJunc = true
				break
			}
		}

		if ( !isOurJunc )
			continue

		foreach ( entity link in links )
		{
			if ( link == node )
				continue

			if ( link.GetClassName() == "script_mover_train_node" )
			{
				if ( link.HasKey( "script_name" ) &&
					( expect string( link.kv.script_name ).find( "_outward" ) > 0 ||
					  expect string( link.kv.script_name ).find( "_inward" ) > 0 ) )
					continue

				if ( noteworthy != "" )
				{
					if ( link.HasKey( "script_noteworthy" ) && expect string( link.kv.script_noteworthy ) == noteworthy )
						return link
					continue
				}

				return link
			}
		}
	}
	return null
}

void function DesertlandsTrain_Init()
{
	RegisterSignal( "TrainForceResume" )

	array<entity> stations = GetEntArrayByScriptName( "train_track_node_station" )
	if ( stations.len() == 0 )
		return

	entity station = stations.getrandom()
	file.lastStationNode = station

	file.cars.clear()
	for ( int idx = file.true_trainCarCount; idx > -1; idx-- )
	{
		array<entity> movers = GetEntArrayByScriptName( format( "%s_%i", TRAIN_MOVER_NAME, idx ) )
		if ( movers.len() == 1 )
			file.cars.append( movers[0] )
	}

	if ( file.cars.len() == 0 )
		return

	file.trainHead = file.cars[ file.cars.len() - 1 ]

	// Hook emergency stop / start control panel on the lead engine car
	array<entity> stopPanels = GetEntArrayByScriptName( "train_stop_panel" )
	if ( stopPanels.len() > 0 && IsValid( stopPanels[0] ) )
	{
		file.stopPanel = stopPanels[0]
		file.stopPanel.SetUsable()
		file.stopPanel.SetUsableByGroup( "pilot" )
		file.stopPanel.SetUsePrompts( "#TRAIN_CAN_STOP_HINT", "#TRAIN_CAN_STOP_HINT" )
		AddCallback_OnUseEntity( file.stopPanel, OnTrainStopPanelActivate )
	}

	// Parent loot bins and ground loot on the train cars
	array<entity> lootBins = GetEntArrayByClass_Expensive( "prop_dynamic" )
	array<entity> survivalItems = GetEntArrayByClass_Expensive( "prop_survival" )

	foreach ( entity car in file.cars )
	{
		foreach ( entity bin in lootBins )
		{
			if ( bin.GetModelName().find( "loot_bin_0" ) <= 0 )
				continue

			if ( Distance( car.GetOrigin(), bin.GetOrigin() ) > 300 )
				continue

			if ( GetCurrentPlaylistVarBool( "lootbin_loot_enable", true ) )
			{
				ClearLootBinContents( bin )
				AddMultipleLootItemsToLootBin( bin, SURVIVAL_GetMultipleWeightedItemsFromGroup( "POI_Ultra", 4 ) )
			}

			entity parentPoint = CreateEntity( "script_mover_lightweight" )
			parentPoint.kv.solid = 0
			parentPoint.SetValueForModelKey( bin.GetModelName() )
			parentPoint.kv.SpawnAsPhysicsMover = 0
			parentPoint.SetOrigin( bin.GetOrigin() )
			parentPoint.SetAngles( bin.GetAngles() )
			DispatchSpawn( parentPoint )
			parentPoint.SetParent( car )
			parentPoint.Hide()
			bin.SetParent( parentPoint )
		}

		foreach ( entity item in survivalItems )
		{
			if ( Distance( car.GetOrigin(), item.GetOrigin() ) > 320 )
				continue
			item.SetParent( car )
		}
	}

	PrecacheParticleSystem( TRAIN_POI_BEAM )
	entity trainBeam = StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( TRAIN_POI_BEAM ), file.trainHead.GetOrigin(), <90, 0, 0> )
	if ( IsValid( trainBeam ) )
		trainBeam.SetParent( file.trainHead )

	int carCount = minint( file.true_trainCarCount, file.cars.len() )
	for ( int i = 0; i < carCount; i++ )
	{
		file.cars[i].Hide()
		file.cars[i].Train_MoveToTrainNodeEx( station, i * TRAIN_CAR_OFFSET, TRAIN_DEFAULT_INIT_SPEED, file.maxSpeed, file.acceleration )
	}

	thread DesertlandsTrain_ThreadCheckJuncs( file.cars )
}
#endif // SERVER

#if CLIENT
bool function Desertlands_IsTrainEnabled()
{
	if ( GetCurrentPlaylistVarBool( "desertlands_script_train_enable", true ) )
	{
		for ( int idx = 0; idx < file.true_trainCarCount; idx++ )
		{
			array<entity> movers = GetEntArrayByScriptName( format( "%s_%i", TRAIN_MOVER_NAME, idx ) )
			if ( movers.len() < 1 )
				return false
		}
		return true
	}

	return false
}

void function ServerCallback_SetDesertlandsTrainAtStation( bool isAtStation )
{
	file.trainStoppedAtStation = isAtStation
}
#endif

bool function IsDesertlandsTrainAtStation()
{
	return file.trainStoppedAtStation
}
