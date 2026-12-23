class_name FuelSystem
extends RefCounted

## Fuel tank model: capacity in litres, consumption by mass flow from the engine.

const DENSITY_KG_L := 0.745

var capacity_l := 45.0
var fuel_l := 45.0
var consumed_l := 0.0
var cetane := 51.0
var octane := 95.0


func set_cetane(value: float) -> void:
    cetane = clampf(value, 30.0, 70.0)


func set_octane(value: float) -> void:
    octane = clampf(value, 80.0, 105.0)


func setup(p_capacity_l: float) -> void:
    capacity_l = clampf(p_capacity_l, 1.0, 600.0)
    fuel_l = capacity_l
    consumed_l = 0.0


func step(dt: float, flow_kg_s: float) -> void:
    if dt <= 0.0 or flow_kg_s <= 0.0:
        return
    var used := minf(flow_kg_s * dt / DENSITY_KG_L, fuel_l)
    fuel_l -= used
    consumed_l += used


func refuel(liters: float) -> void:
    fuel_l = clampf(fuel_l + liters, 0.0, capacity_l)


func level_fraction() -> float:
    return clampf(fuel_l / maxf(capacity_l, 0.001), 0.0, 1.0)


func range_km(l_per_100km: float) -> float:
    if l_per_100km <= 0.1:
        return 9999.0
    return fuel_l / l_per_100km * 100.0


func consumption_l_per_100km(distance_m: float) -> float:
    if distance_m < 10.0 or consumed_l <= 0.0001:
        return 0.0
    return consumed_l / (distance_m / 1000.0) * 100.0
