## Manager for storing and accessing all waypoints.
## For example, the coffee position, printer position, and
## the working positions.
extends Node

var stations: Array[NPCStation] = []


func register_station(station: NPCStation) -> void:
	stations.append(station)


## Returns a random unoccupied station of the station type given.
## If there are no stations of the type or they're all occupied,
## this function returns `null`
func get_station(type: NPCStation.Type) -> NPCStation:
	var filtered = stations.filter(
		func(station: NPCStation) -> bool:
			return station.station_type == type and not station.is_occupied()
	)
	return filtered.pick_random()
