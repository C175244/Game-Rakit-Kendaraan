class_name ElectricalSystem
extends RefCounted

## 12 V system: battery charge, alternator output, starter draw, main fuse,
## relays and per-circuit wiring.

const CIRCUITS := ["lights", "wipers", "horn"]
const COPPER_RESISTIVITY := 0.0175
const CIRCUIT_LOADS := {"lights": 8.0, "wipers": 10.0, "horn": 5.0}

var capacity_ah := 60.0
var charge := 1.0
var alternator_a := 90.0
var fuse_a := 120.0
var starter_a := 160.0
var voltage := 12.6
var current_a := 0.0
var fuse_blown := false
var relays: Dictionary = {"lights": true, "wipers": true, "horn": true}
var relay_allowed: Dictionary = {"lights": true, "wipers": true, "horn": true}
var wires: Dictionary = {}
var wire_temps: Dictionary = {}


func setup(spec: Dictionary) -> void:
    capacity_ah = clampf(float(spec.get("ah", 60.0)), 5.0, 400.0)
    alternator_a = clampf(float(spec.get("alternator_a", 90.0)), 10.0, 300.0)
    fuse_a = clampf(float(spec.get("fuse_a", 120.0)), 5.0, 400.0)
    starter_a = clampf(float(spec.get("starter_a", 160.0)), 20.0, 600.0)
    charge = 1.0
    voltage = 12.6
    fuse_blown = false
    wires = default_wires()
    wire_temps = {}
    for circuit in CIRCUITS:
        wire_temps[circuit] = 25.0


static func default_wires() -> Dictionary:
    return {
        "lights": {"mm2": 1.5, "length_m": 3.0, "relay": true},
        "wipers": {"mm2": 2.5, "length_m": 2.0, "relay": true},
        "horn": {"mm2": 1.0, "length_m": 2.0, "relay": true},
    }


static func ampacity_a(mm2: float) -> float:
    return clampf(mm2, 0.1, 50.0) * 6.0


func set_wire(circuit: String, mm2: float, length_m: float) -> void:
    if not CIRCUITS.has(circuit):
        return
    wires[circuit] = {"mm2": clampf(mm2, 0.5, 10.0),
        "length_m": clampf(length_m, 0.2, 20.0)}
    wire_temps[circuit] = 25.0


func wire_of(circuit: String) -> Dictionary:
    return wires.get(circuit, {"mm2": 1.5, "length_m": 3.0})


func set_relay(circuit: String, on: bool) -> void:
    if CIRCUITS.has(circuit):
        relays[circuit] = on


func allow_relay(circuit: String, on: bool) -> void:
    if CIRCUITS.has(circuit):
        relay_allowed[circuit] = on


func relay_on(circuit: String) -> bool:
    return bool(relays.get(circuit, true)) and bool(relay_allowed.get(circuit, true))


func wire_resistance(circuit: String) -> float:
    var wire := wire_of(circuit)
    return COPPER_RESISTIVITY * float(wire["length_m"]) / maxf(0.05, float(wire["mm2"]))


func circuit_voltage(circuit: String, load_a: float) -> float:
    if not powered() or not relay_on(circuit):
        return 0.0
    return maxf(0.0, voltage - maxf(0.0, load_a) * wire_resistance(circuit))


func wire_heat_c(circuit: String, load_a: float) -> float:
    var r := wire_resistance(circuit)
    var surface := maxf(0.01, float(wire_of(circuit)["mm2"]) * 0.01)
    return 25.0 + pow(maxf(0.0, load_a), 2.0) * r / surface * 0.35


func step_wires(dt: float, loads: Dictionary) -> void:
    if dt <= 0.0:
        return
    for circuit in CIRCUITS:
        var target := wire_heat_c(circuit, float(loads.get(circuit, 0.0)))
        var current := float(wire_temps.get(circuit, 25.0))
        var rate := 0.35 if target > current else 0.08
        wire_temps[circuit] = lerpf(current, target, clampf(dt * rate, 0.0, 1.0))


func wire_temperature_c(circuit: String) -> float:
    return float(wire_temps.get(circuit, 25.0))


func circuit_status(circuit: String, load_a: float) -> String:
    if load_a <= 0.0:
        return "off"
    if not powered():
        return "dead"
    if not bool(relay_allowed.get(circuit, true)):
        return "relay_off"
    if not bool(relays.get(circuit, true)):
        return "dead"
    var rating := ampacity_a(float(wire_of(circuit)["mm2"]))
    if wire_temperature_c(circuit) > 105.0:
        return "hot"
    if load_a > rating * 1.4:
        return "hot"
    var drop := voltage - circuit_voltage(circuit, load_a)
    if drop > 1.8:
        return "dim"
    if load_a > rating:
        return "overload"
    return "ok"


func circuit_warning(circuit: String, load_a: float) -> String:
    match circuit_status(circuit, load_a):
        "hot", "overload":
            return "wire_hot"
        "dim":
            return "circuit_dim"
        "relay_off":
            return "circuit_dead"
        _:
            return ""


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
