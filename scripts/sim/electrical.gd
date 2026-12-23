class_name ElectricalSystem
extends RefCounted

## 12 V system: battery charge, alternator output, starter draw and main fuse.

var capacity_ah := 60.0
var charge := 1.0
var alternator_a := 90.0
var fuse_a := 120.0
var starter_a := 160.0
var voltage := 12.6
var current_a := 0.0
var fuse_blown := false


func setup(spec: Dictionary) -> void:
    capacity_ah = clampf(float(spec.get("ah", 60.0)), 5.0, 400.0)
    alternator_a = clampf(float(spec.get("alternator_a", 90.0)), 10.0, 300.0)
    fuse_a = clampf(float(spec.get("fuse_a", 120.0)), 5.0, 400.0)
    starter_a = clampf(float(spec.get("starter_a", 160.0)), 20.0, 600.0)
    charge = 1.0
    voltage = 12.6
    fuse_blown = false


func powered() -> bool:
    return not fuse_blown and charge > 0.02


func step(dt: float, rpm: float, engine_running: bool, load_a: float) -> void:
    if dt <= 0.0:
        return
    var output := 0.0
    if engine_running:
        output = alternator_a * clampf((rpm - 500.0) / 2000.0, 0.0, 1.0)
    var net := output - maxf(0.0, load_a)
    charge = clampf(charge + net * dt / 3600.0 / capacity_ah, 0.0, 1.0)
    current_a = absf(net)
    if current_a > fuse_a:
        fuse_blown = true
    var target_voltage := 12.6 * charge
    if engine_running and output > 1.0:
        target_voltage = 14.1 - 0.6 * (1.0 - charge)
    voltage = clampf(target_voltage, 8.0, 14.8)


func try_start() -> bool:
    if not powered() or charge < 0.15:
        return false
    charge = maxf(0.0, charge - starter_a * 0.8 / 3600.0 / capacity_ah)
    voltage = maxf(9.0, voltage - 2.5)
    return true
