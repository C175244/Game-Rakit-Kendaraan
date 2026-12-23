"""Calibrate the 0-D engine model against published engine data.

Equations are mirrored 1:1 in res://scripts/sim/engine_model.gd.
Run:  python3 tools/calibrate_engine_model.py
"""
import math
import numpy as np
from scipy.optimize import least_squares

GAMMA = 1.32
R_AIR = 287.05
P_AMB = 101325.0
T_AMB = 298.15
LHV = {"petrol": 43.5e6, "diesel": 42.7e6, "e85": 29.2e6}
AFR_POWER = {"petrol": 12.8, "diesel": 25.0, "e85": 8.5}
A_SOUND = 343.0


class Engine:
    def __init__(self, name, bore, stroke, ncyl, cr, fuel="petrol", runner=0.30,
                 duration=230, lift=9.0, curve=None, ic_eff=0.70, comp_eff=0.72,
                 ve_scale=1.0, redline=7000.0):
        self.name, self.bore, self.stroke, self.ncyl = name, bore, stroke, ncyl
        self.cr, self.fuel = cr, fuel
        self.runner, self.duration, self.lift = runner, duration, lift
        self.ic_eff, self.comp_eff, self.ve_scale = ic_eff, comp_eff, ve_scale
        self.boost_curve = curve
        self.redline = redline

    @property
    def disp(self):
        return math.pi / 4 * self.bore ** 2 * self.stroke * self.ncyl

    def boost_at(self, rpm):
        pts = self.boost_curve
        if not pts:
            return 0.0
        if rpm <= pts[0][0]:
            return pts[0][1]
        if rpm >= pts[-1][0]:
            return pts[-1][1]
        for i in range(len(pts) - 1):
            if pts[i][0] <= rpm <= pts[i + 1][0]:
                f = (rpm - pts[i][0]) / (pts[i + 1][0] - pts[i][0])
                return pts[i][1] + f * (pts[i + 1][1] - pts[i][1])
        return pts[-1][1]

    @property
    def ve_peak_rpm(self):
        return max(1200.0, 5.3 * A_SOUND / self.runner * (self.duration / 230.0))

    def ve(self, rpm, c):
        ve_base, lift_k, dur_k = c[6], c[7], c[8]
        peak = self.ve_peak_rpm
        width = peak * 0.55 + 2800.0 + 12.0 * (self.duration - 200.0)
        x = (rpm - peak) / max(1.0, width)
        shape = max(0.25, 1.0 - x * x)
        vmax = ve_base + lift_k * (self.lift - 8.0) + dur_k * (self.duration - 200.0)
        return min(1.30, max(0.30, vmax * shape * self.ve_scale))

    def manifold(self, rpm):
        b = self.boost_at(rpm)
        if b <= 0.001:
            return P_AMB, T_AMB + 15.0
        pr = 1.0 + b
        t_out = T_AMB * (1.0 + (pr ** 0.2857 - 1.0) / self.comp_eff)
        t_man = t_out - self.ic_eff * (t_out - T_AMB)
        return P_AMB * pr, t_man

    def cycle_eff(self):
        if self.fuel == "diesel":
            rc = 1.8 + 0.35 * self.cr / 17.0
            return 1.0 - (1.0 / self.cr ** (GAMMA - 1.0)) * (rc ** GAMMA - 1.0) / (GAMMA * (rc - 1.0))
        return 1.0 - 1.0 / self.cr ** (GAMMA - 1.0)

    def curve(self, c):
        eta_ht, f0, f1, f2, p0, p1 = c[:6]
        eta = self.cycle_eff() * (0.98 if self.fuel == "diesel" else 0.96) * eta_ht
        out = []
        for rpm in range(800, int(self.redline) + 101, 100):
            p_man, t_man = self.manifold(rpm)
            rho = p_man / (R_AIR * t_man)
            ve = self.ve(rpm, c)
            mdot_a = ve * rho * self.disp * rpm / 120.0
            mdot_f = mdot_a / AFR_POWER[self.fuel]
            p_ind = mdot_f * LHV[self.fuel] * eta
            sp = 2.0 * self.stroke * rpm / 60.0
            fmep = (f0 + f1 * sp + f2 * sp * sp) * 1e5
            if self.fuel == "diesel":
                fmep *= 1.15
            p_fric = fmep * self.disp * rpm / 120.0
            krpm = rpm / 1000.0
            p_pump = (p0 + p1 * krpm * krpm * (0.0 if self.fuel == "diesel" else 1.0)) * 1e5 * self.disp * rpm / 120.0
            p_br = max(0.0, p_ind - p_fric - p_pump)
            out.append((rpm, p_br / 1000.0, p_br / (rpm * 2 * math.pi / 60.0)))
        return out

    def peaks(self, c):
        cur = self.curve(c)
        pk = max(cur, key=lambda r: r[1])
        tq = max(cur, key=lambda r: r[2])
        return pk[1], pk[0], tq[2], tq[0]


TRAIN = [
    (Engine("Honda K20A", 0.086, 0.086, 4, 11.5, runner=0.30, duration=240, lift=11.5, redline=8400), 147.0, 193.0),
    (Engine("Toyota 1NZ-FE", 0.075, 0.0847, 4, 10.5, runner=0.38, duration=210, lift=7.9, redline=6000), 80.0, 141.0),
    (Engine("VW EA888 1.8 TSI", 0.0825, 0.0841, 4, 9.6, runner=0.35, duration=225, lift=10.0,
            curve=[(1000, 0.2), (1500, 0.5), (2500, 0.55), (4000, 0.5), (5000, 0.35), (6000, 0.15), (6800, 0.08)], redline=6800), 118.0, 250.0),
    (Engine("Cummins 6BT", 0.102, 0.120, 6, 17.5, fuel="diesel", runner=1.2, duration=200, lift=9.0,
            curve=[(1000, 0.55), (1600, 1.0), (2500, 0.9), (3200, 0.65)], redline=3200), 119.0, 542.0),
    (Engine("Yamaha YZF-R6", 0.067, 0.0425, 4, 12.8, runner=0.15, duration=265, lift=9.5, redline=16500), 87.0, 65.7),
]

VALID = [
    (Engine("BMW S54B32", 0.087, 0.091, 6, 11.5, runner=0.35, duration=250, lift=12.5, redline=8000), 252.0, 365.0),
    (Engine("Toyota 2JZ-GTE", 0.086, 0.086, 6, 8.5, runner=0.40, duration=235, lift=10.0,
            curve=[(1500, 0.35), (2400, 0.7), (3600, 0.75), (5000, 0.7), (6000, 0.5)], redline=7000), 239.0, 435.0),
    (Engine("Subaru EJ257", 0.0995, 0.079, 4, 8.2, runner=0.40, duration=230, lift=10.5,
            curve=[(1500, 0.45), (2800, 0.9), (4500, 0.9), (6000, 0.75)], redline=6700), 224.0, 392.0),
    (Engine("Toyota 2KD-FTV", 0.092, 0.0938, 4, 17.4, fuel="diesel", runner=0.90, duration=195, lift=8.5,
            curve=[(1200, 0.55), (1600, 1.0), (2400, 1.4), (3600, 0.9)], redline=4400), 75.0, 260.0),
    (Engine("Ford Coyote 5.0", 0.0922, 0.0927, 8, 11.0, runner=0.35, duration=245, lift=13.0, redline=7000), 324.0, 542.0),
]

#            eta_ht  f0     f1     f2      p0     p1      ve_base lift_k dur_k
FIXED = np.array([0.0, 0.35, 0.050, 0.0010, 0.0, 0.0, 0.0, 0.0, 0.0])
FREE = [0, 4, 5, 6, 7, 8]
LB = np.array([0.70, 0.35, 0.050, 0.0010, 0.10, 0.0005, 0.82, 0.005, 0.0005])
UB = np.array([0.94, 0.35, 0.050, 0.0010, 0.60, 0.0200, 0.98, 0.030, 0.0040])


def _expand(v):
    c = FIXED.copy()
    for i, idx in enumerate(FREE):
        c[idx] = v[i]
    return c


def residuals(c):
    r = []
    for e, kw, nm in TRAIN:
        p, _, t, _ = e.peaks(c)
        r.append((p - kw) / kw)
        r.append((t - nm) / nm)
    return np.array(r)


def report(c):
    print("constants: eta_ht=%.4f f0=%.4f f1=%.4f f2=%.5f p0=%.3f p1=%.4f ve_base=%.4f lift_k=%.4f dur_k=%.5f"
          % tuple(c))
    for label, data in (("TRAIN", TRAIN), ("VALID", VALID)):
        print(f"-- {label}")
        worst = 0.0
        for e, kw, nm in data:
            p, prpm, t, trpm = e.peaks(c)
            ep = (p - kw) / kw * 100
            et = (t - nm) / nm * 100
            worst = max(worst, abs(ep), abs(et))
            print(f"{e.name:20s} P {p:6.1f}/{kw:6.1f} kW {ep:+6.1f}%  "
                  f"T {t:6.1f}/{nm:6.1f} Nm {et:+6.1f}%  (peak@{prpm:.0f}/{trpm:.0f})")
        print(f"   worst {worst:.1f}%")
    return worst


if __name__ == "__main__":
    np.random.seed(11)
    best = None
    for _ in range(20):
        x0 = LB + (UB - LB) * np.random.rand(len(LB))
        sol = least_squares(lambda v: residuals(_expand(v)), x0[FREE],
                            bounds=(LB[FREE], UB[FREE]), max_nfev=600)
        if best is None or sol.cost < best.cost:
            best = sol
    c = _expand(best.x)
    report(c)
    print("cost", best.cost)
