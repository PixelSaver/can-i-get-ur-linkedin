## Manager for storing and accessing all waypoints.
## For example, the coffee position, printer position, and
## the working positions.
extends Node

var stations: Array[NPCStation] = []


func register_station(station: NPCStation) -> void:
	stations.append(station)


func get_station(type: NPCStation.Type) -> NPCStation:
	if type == NPCStation.Type.CUBICLE:
		return null
	else:
		return null
