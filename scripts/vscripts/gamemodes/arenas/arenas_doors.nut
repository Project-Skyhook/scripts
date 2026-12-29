global function Arenas_CaptureDoors
global function Arenas_ResetDoors

struct ArenasDoor
{
	entity door
	vector origin
	vector angles
	asset model
	string scriptName
	array<int> linkIndexes
}

struct
{
	array<ArenasDoor> doors
} file

void function Arenas_CaptureDoors()
{
	table<entity, int> doorIndexes
	foreach ( entity door in GetAllPropDoors() )
	{
		if ( !IsValid( door ) || !IsCodeDoor( door ) )
			continue

		ArenasDoor data
		data.door = door
		data.origin = door.GetOrigin()
		data.angles = door.GetAngles()
		data.model = door.GetModelName()
		data.scriptName = door.GetScriptName()
		doorIndexes[door] <- file.doors.len()
		file.doors.append( data )
	}

	foreach ( int index, ArenasDoor data in file.doors )
	{
		foreach ( entity linkedDoor in data.door.GetLinkEntArray() )
		{
			if ( IsValid( linkedDoor ) && linkedDoor in doorIndexes )
				data.linkIndexes.append( doorIndexes[linkedDoor] )
		}
		file.doors[index] = data
	}
}

void function Arenas_ResetDoors()
{
	array<bool> rebuild
	foreach ( ArenasDoor data in file.doors )
		rebuild.append( !IsValid( data.door ) )

	// An authored link can run in either direction from the broken leaf.
	bool foundPartner = true
	while ( foundPartner )
	{
		foundPartner = false
		foreach ( int index, ArenasDoor data in file.doors )
		{
			foreach ( int partnerIndex in data.linkIndexes )
			{
				if ( rebuild[index] == rebuild[partnerIndex] )
					continue

				rebuild[index] = true
				rebuild[partnerIndex] = true
				foundPartner = true
			}
		}
	}

	foreach ( int index, ArenasDoor data in file.doors )
	{
		if ( rebuild[index] && IsValid( data.door ) )
			data.door.Destroy()
	}

	foreach ( int index, ArenasDoor data in file.doors )
	{
		if ( !rebuild[index] )
			continue

		entity door = CreateEntity( "prop_door" )
		door.SetValueForModelKey( data.model )
		door.SetOrigin( data.origin )
		door.SetAngles( data.angles )
		door.SetScriptName( data.scriptName )
		data.door = door
		file.doors[index] = data
	}

	foreach ( int index, ArenasDoor data in file.doors )
	{
		if ( !rebuild[index] )
			continue

		foreach ( int partnerIndex in data.linkIndexes )
			data.door.LinkToEnt( file.doors[partnerIndex].door )
	}

	// The native door builders spawn the target leaf before its link owner.
	array<entity> linkedOwners
	foreach ( int index, ArenasDoor data in file.doors )
	{
		if ( !rebuild[index] )
			continue

		if ( data.linkIndexes.len() == 0 )
			DispatchSpawn( data.door )
		else
			linkedOwners.append( data.door )
	}
	foreach ( entity door in linkedOwners )
		DispatchSpawn( door )

	foreach ( ArenasDoor data in file.doors )
	{
		data.door.Signal( "OnDoorReset" )
		data.door.SetHealth( data.door.GetMaxHealth() )
		if ( IsCodeDoor( data.door ) )
			data.door.CloseDoor( null )
	}
}
