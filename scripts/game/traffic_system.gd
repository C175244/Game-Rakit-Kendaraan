class_name TrafficSystem
extends Node3D

var cars: Array[TrafficCar] = []
var paused := false


func _ready() -> void:
    for spawn in RoadNetwork.traffic_spawns():
        var car := TrafficCar.new()
        add_child(car)
        car.setup(String(spawn["axis"]), float(spawn["offset"]),
            int(spawn["direction"]), float(spawn["start"]),
            float(spawn["speed"]), spawn["color"])
        cars.append(car)


func _physics_process(dt: float) -> void:
    if paused:
        return
    for car in cars:
        car.advance(dt)


func set_paused(value: bool) -> void:
    paused = value
