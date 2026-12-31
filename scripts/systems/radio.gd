extends RefCounted

var stations: Array = []
var station_index: int = 0


func setup(liste: Array) -> void:
	stations = liste
	station_index = clampi(station_index, 0, maxi(0, stations.size() - 1))


func station_courante() -> Dictionary:
	if stations.is_empty():
		return {}
	return stations[station_index]


func changer_station() -> Dictionary:
	if stations.is_empty():
		return {}
	station_index = (station_index + 1) % stations.size()
	return station_courante()


func programme_courant(heure: int) -> Dictionary:
	var station: Dictionary = station_courante()
	if station.is_empty():
		return {}
	var programmes: Array = station.get("programmes", [])
	for programme in programmes:
		var debut: int = int(programme["debut"])
		var fin: int = int(programme["fin"])
		if debut <= fin:
			if heure >= debut and heure < fin:
				return programme
		else:
			if heure >= debut or heure < fin:
				return programme
	if programmes.is_empty():
		return {}
	return programmes[0]


func exporter() -> Dictionary:
	return {"station_index": station_index}


func importer(data: Dictionary) -> void:
	station_index = int(data.get("station_index", 0))
	station_index = clampi(station_index, 0, maxi(0, stations.size() - 1))
