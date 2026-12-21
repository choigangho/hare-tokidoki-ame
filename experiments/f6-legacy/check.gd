extends "res://tests/CheckRoute.gd"
func run() -> void:
	town = Town.new()
	root.add_child(town)
	check_port_road()
	quit(1 if failed else 0)
