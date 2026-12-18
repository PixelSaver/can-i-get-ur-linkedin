## Manager for storing and accessing all waypoints.
## For example, the coffee position, printer position, and
## the working positions.
extends Node

var stations: Array[NPCStation] = []


func register_station(station: NPCStation) -> void:
	if not is_instance_valid(station):
		push_error("StationManager.register_station: Expected a valid NPCStation.")
		return
	if stations.has(station):
		push_warning("StationManager.register_station: %s is already registered." % station.name)
		return
	stations.append(station)


## Returns a random unoccupied station of the station type given.
## If there are no stations of the type or they're all occupied,
## this function returns `null`
func get_station(type: NPCStation.Type) -> NPCStation:
	for index in range(stations.size() - 1, -1, -1):
		if not is_instance_valid(stations[index]):
			push_warning(
				"StationManager.get_station: Removing an invalid station from the registry."
			)
			stations.remove_at(index)
	var filtered = stations.filter(
		func(_station: NPCStation) -> bool:
			return _station.station_type == type and not _station.is_occupied()
	)
	if filtered.is_empty():
		return null
	var station = filtered.pick_random()
	if station != null:
		station.occupied = true
	return station


func occupy_station(station: NPCStation, is_occupied: bool = true) -> void:
	if not is_instance_valid(station):
		push_warning("StationManager.occupy_station: Expected a valid NPCStation.")
		return
	if not stations.has(station):
		push_warning("StationManager.occupy_station: %s is not registered." % station.name)
		return
	station.occupied = is_occupied
