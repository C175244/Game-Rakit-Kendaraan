class_name AeroSystem
extends RefCounted

const GRAVITY := 9.81


static func air_density(altitude_m: float, temp_c: float) -> float:
    var altitude_factor := exp(-altitude_m / 8500.0)
    var temp_factor := 288.15 / (273.15 + maxf(-40.0, temp_c))
    return 1.225 * altitude_factor * temp_factor


static func drag_force(rho: float, cd: float, area_m2: float, speed_m_s: float) -> float:
    return 0.5 * rho * maxf(0.0, cd) * maxf(0.0, area_m2) * speed_m_s * speed_m_s


static func downforce(rho: float, cl: float, area_m2: float, speed_m_s: float) -> float:
    return 0.5 * rho * maxf(0.0, cl) * maxf(0.0, area_m2) * speed_m_s * speed_m_s


static func top_speed(power_w: float, rho: float, cd: float, area_m2: float,
        rolling_n: float) -> float:
    var best := 0.0
    for kmh in range(10, 401):
        var speed := float(kmh) / 3.6
        var needed := drag_force(rho, cd, area_m2, speed) * speed + rolling_n * speed
        if needed <= power_w:
            best = float(kmh)
        else:
            break
    return best


static func grade_force(mass_kg: float, grade_pct: float) -> float:
    var angle := atan(maxf(0.0, grade_pct) / 100.0)
    return mass_kg * GRAVITY * sin(angle)


static func max_grade(mass_kg: float, traction_n: float, rolling_n: float) -> float:
    var usable := maxf(0.0, traction_n - rolling_n)
    var ratio := usable / maxf(1.0, mass_kg * GRAVITY)
    return clampf(ratio * 100.0, 0.0, 150.0)


static func braking_distance(speed_kmh: float, mu: float, reaction_s: float = 0.3) -> float:
    var speed := maxf(0.0, speed_kmh) / 3.6
    var grip := clampf(mu, 0.05, 1.5) * GRAVITY
    return speed * reaction_s + speed * speed / (2.0 * grip)


static func frontal_area(width_m: float, height_m: float) -> float:
    return maxf(0.5, width_m * height_m * 0.78)
