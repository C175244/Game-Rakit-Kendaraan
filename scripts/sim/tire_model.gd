class_name TireModel
extends RefCounted

## Simplified Pacejka magic formula. Slip is normalised (0..1+).

const B := 9.5
const C := 1.65
const E := 0.97


static func curve(slip: float) -> float:
    var x := absf(slip)
    return sin(C * atan(B * x - E * (B * x - atan(B * x))))


static func force(slip: float, mu: float, load_n: float) -> float:
    return curve(slip) * maxf(0.0, mu) * maxf(0.0, load_n)


static func peak_slip() -> float:
    var best := 0.0
    var best_value := 0.0
    for i in range(1, 101):
        var slip := float(i) / 100.0
        var value := curve(slip)
        if value > best_value:
            best_value = value
            best = slip
    return best


static func peak_factor() -> float:
    return curve(peak_slip())


static func slip_ratio(wheel_surface_speed: float, vehicle_speed: float) -> float:
    var denom := maxf(1.0, absf(vehicle_speed))
    return clampf((wheel_surface_speed - vehicle_speed) / denom, -2.0, 2.0)
