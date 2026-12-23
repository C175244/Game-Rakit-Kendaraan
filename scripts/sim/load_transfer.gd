class_name LoadTransfer
extends RefCounted

const GRAVITY := 9.81


static func factors(mass_kg: float, wheelbase_m: float, com_z_m: float,
        long_accel: float, lat_accel: float, track_m: float,
        cg_height_m: float = 0.5, downforce_n: float = 0.0) -> Dictionary:
    var m := maxf(1.0, mass_kg)
    var base := m * GRAVITY
    var front_share := clampf(0.5 - com_z_m / maxf(0.5, wheelbase_m), 0.2, 0.8)
    var transfer_long := m * long_accel * cg_height_m / maxf(0.5, wheelbase_m)
    var front_load := base * front_share - transfer_long + downforce_n * 0.40
    var rear_load := base * (1.0 - front_share) + transfer_long + downforce_n * 0.60
    var transfer_lat := m * lat_accel * cg_height_m / maxf(0.3, track_m)
    var left_load := base * 0.5 - transfer_lat
    var right_load := base * 0.5 + transfer_lat
    return {
        "front": clampf(front_load / maxf(1.0, base * front_share), 0.35, 1.9),
        "rear": clampf(rear_load / maxf(1.0, base * (1.0 - front_share)), 0.35, 1.9),
        "left": clampf(left_load / maxf(1.0, base * 0.5), 0.35, 1.9),
        "right": clampf(right_load / maxf(1.0, base * 0.5), 0.35, 1.9),
        "front_load_n": maxf(0.0, front_load),
        "rear_load_n": maxf(0.0, rear_load),
    }


static func wheel_factor(data: Dictionary, front: bool, left: bool) -> float:
    var axle := float(data["front" if front else "rear"])
    var side := float(data["left" if left else "right"])
    return clampf(sqrt(maxf(0.01, axle * side)), 0.35, 1.6)
