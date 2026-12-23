class_name Drivetrain
extends RefCounted

var ratios: Array = []
var final_drive := 4.0
var reverse_ratio := 3.4
var efficiency := 0.92
var gear := 0  # 0 neutral, -1 reverse, 1..n forward
var has_transfer := false
var transfer_low := 2.0
var low_range := false
var clutch_capacity_nm := 250.0
var clutch_wear := 0.0
var clutch_slip := 0.0
var drive_type := "shaft"


func _init(gearbox: Dictionary = {}) -> void:
    ratios = gearbox.get("ratios", [3.2, 2.1, 1.5, 1.1, 0.9, 0.75])
    final_drive = float(gearbox.get("final_drive", 4.0))
    reverse_ratio = float(gearbox.get("reverse", 3.4))
    drive_type = String(gearbox.get("final_drive_type", "shaft"))
    var default_efficiency := 0.92
    if drive_type == "chain":
        default_efficiency = 0.96
    elif drive_type == "belt":
        default_efficiency = 0.94
    efficiency = float(gearbox.get("efficiency", default_efficiency))
    clutch_capacity_nm = float(gearbox.get("clutch_capacity_nm", 250.0))
    transfer_low = float(gearbox.get("transfer_low", 2.0))
    has_transfer = gearbox.has("transfer_low")


func gear_count() -> int:
    return ratios.size()


func ratio_for(g: int = -99) -> float:
    var use_gear := gear if g == -99 else g
    if use_gear == 0:
        return 0.0
    if use_gear < 0:
        return -reverse_ratio
    return float(ratios[clampi(use_gear - 1, 0, ratios.size() - 1)])


func total_ratio(g: int = -99) -> float:
    var ratio := ratio_for(g) * final_drive
    if low_range:
        ratio *= transfer_low
    return ratio


func toggle_low_range() -> bool:
    if not has_transfer:
        return false
    low_range = not low_range
    return true


func transmit_torque(torque: float, clutch_input: float, dt: float) -> float:
    if clutch_input > 0.85:
        clutch_slip = 0.0
        return 0.0
    var capacity := clutch_capacity_nm * (1.0 - clampf(clutch_wear, 0.0, 1.0) * 0.6)
    capacity *= clampf(1.0 - clutch_input * 0.2, 0.75, 1.0)
    capacity = maxf(capacity, 20.0)
    var magnitude := absf(torque)
    if magnitude > capacity:
        clutch_slip = (magnitude - capacity) / capacity
        clutch_wear = clampf(clutch_wear + clutch_slip * dt * 0.002, 0.0, 1.0)
        return signf(torque) * capacity
    clutch_slip = 0.0
    return torque


func engine_rpm(wheel_rpm: float, g: int = -99) -> float:
    return absf(wheel_rpm * total_ratio(g))


func wheel_rpm(engine_rpm_value: float, g: int = -99) -> float:
    var tr := total_ratio(g)
    if absf(tr) < 0.001:
        return 0.0
    return engine_rpm_value / tr


func wheel_torque(engine_torque_nm: float, g: int = -99) -> float:
    return engine_torque_nm * total_ratio(g) * efficiency


func shift_up() -> void:
    if gear < gear_count():
        gear += 1


func shift_down() -> void:
    if gear > -1:
        gear -= 1


func auto_shift(engine_rpm_value: float, throttle: float, redline: float) -> bool:
    if gear <= 0:
        gear = 1
        return true
    if engine_rpm_value > redline * 0.96 and gear < gear_count():
        gear += 1
        return true
    if engine_rpm_value < redline * 0.42 and gear > 1 and throttle < 0.7:
        gear -= 1
        return true
    return false
