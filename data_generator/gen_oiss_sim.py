#!/usr/bin/env python3
"""OISS practice dataset generator.

REAL: geography names (districts, sub-divisions, blocks, ULBs, DISCOM circles), scheme names,
scheme dates and status (see scheme_data.py / geo_data.py for sources).
SIMULATED: every population, target, achievement, date, register record and payment.

Layers written to --out:
  01-09  dimensions (geography, aliases, schemes, scheme versions, reporting entities)
  10     block / ULB / circle / district x scheme x financial-year returns (FY 2016-17 to 2025-26)
  11     district returns as departments submit them (for reconciliation with file 10)
  20-24  beneficiary-level registers for the pilot district(s) + monthly pension payment ledger
  90     answer key of planted data-quality issues

Usage:
  python gen_oiss_sim.py --out out                      # default: pilot district Koraput
  python gen_oiss_sim.py --out big --pilot ALL          # registers for all 30 districts (millions of rows)
  python gen_oiss_sim.py --out out --pilot Koraput,Khordha --ledger-months 6
"""
import argparse
import csv
import math
import os
import random
from collections import defaultdict
from datetime import date, timedelta

import geo_data as G
import scheme_data as S

AS_OF = date(2026, 11, 28)
NY = 10


def clip(x, lo, hi):
    return max(lo, min(hi, x))


def fy_start(y):
    return date(2016 + y, 4, 1)


def fy_end(y):
    return date(2017 + y, 3, 31)


def norm(s):
    return "".join(ch for ch in s.lower() if ch.isalnum())


def poisson(rng, lam):
    if lam <= 0:
        return 0
    L, k, p = math.exp(-lam), 0, 1.0
    while True:
        k += 1
        p *= rng.random()
        if p <= L:
            return k - 1


def rand_date(rng, a, b):
    if b <= a:
        return a
    return a + timedelta(days=rng.randint(0, (b - a).days))


class Writer:
    def __init__(self, out):
        self.out = out
        self.counts = {}
        os.makedirs(out, exist_ok=True)

    def write(self, name, fields, rows):
        path = os.path.join(self.out, name)
        n = 0
        with open(path, "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(fields)
            for r in rows:
                w.writerow([r.get(k, "") if isinstance(r, dict) else r[i] for i, k in enumerate(fields)])
                n += 1
        self.counts[name] = n
        return n


class AnswerKey:
    def __init__(self):
        self.rows = []

    def add(self, file, key, code, itype, detail):
        self.rows.append(dict(file=file, record_key=key, scheme_code=code, issue_type=itype, detail=detail))


# --------------------------------------------------------------------------- geography
def build_geo(rng):
    districts = []
    for i, (name, alias) in enumerate(G.DISTRICTS, 1):
        districts.append(dict(district_id=f"D{i:02d}", district_name=name, portal_alias=alias,
                              lgd_code="TO_FILL_FROM_LGD", source="https://odisha.gov.in/about-us/districts"))
    dmap = {d["district_name"]: d for d in districts}
    high_v = {"Koraput", "Malkangiri", "Nabarangpur", "Rayagada", "Kandhamal", "Gajapati", "Mayurbhanj",
              "Keonjhar", "Nuapada", "Kalahandi", "Sundargarh", "Balangir"}

    subdivs, sub_list, blocks = {}, [], []
    for line in G.BLOCKS_ORA.splitlines():
        d_src, sub, b_src = [x.strip() for x in line.split("|")]
        dist = G.ORA_TO_PORTAL.get(d_src, d_src)
        assert dist in dmap, dist
        key = (dist, sub)
        if key not in subdivs:
            sid = f"SD{len(subdivs) + 1:03d}"
            subdivs[key] = sid
            sub_list.append(dict(
                subdivision_id=sid, subdivision_name=sub, district_id=dmap[dist]["district_id"], district_name=dist,
                mapping_confidence=("Low - source layout unclear" if dist in G.LOW_CONFIDENCE_SUBDIV
                                    else "Medium - tool-extracted from PDF"),
                lgd_code="TO_FILL_FROM_LGD", source="Odisha Reference Annual 2017 (I&PR), pages 288-294"))
        name = b_src.replace(" (F)", "").replace("-F", "").strip()
        v = clip(rng.gauss(0.62 if dist in high_v else 0.32, 0.14), 0.0, 1.0)
        pop0 = int(clip(math.exp(rng.gauss(math.log(95000 if dist in high_v else 112000), 0.32)), 30000, 320000))
        blocks.append(dict(block_id=f"B{len(blocks) + 1:03d}", block_name=name, block_name_in_source=b_src,
                           subdivision_id=subdivs[key], subdivision_name=sub,
                           district_id=dmap[dist]["district_id"], district_name=dist,
                           sim_population_2016=pop0, sim_vulnerability_index=round(v, 3),
                           lgd_code="TO_FILL_FROM_LGD",
                           note=("Source marks block with (F)/-F" if name != b_src else "")))
    assert len(blocks) == 314, len(blocks)

    ulbs = []

    def add_ulb(dist, name, typ, source, valid_from="", valid_to="", note=""):
        assert dist in dmap, dist
        ulbs.append(dict(ulb_id=f"U{len(ulbs) + 1:03d}", ulb_name=name, ulb_type=typ,
                         district_id=dmap[dist]["district_id"], district_name=dist,
                         valid_from=valid_from or "on or before 2016-04-01 (assumed)", valid_to=valid_to,
                         successor_ulb_id="", parent_block_id="", subdivision_id="", subdivision_name="",
                         water_operator_illustrative="", sim_population_2016=0, lgd_code="TO_FILL_FROM_LGD",
                         source=source, note=note))
        return ulbs[-1]

    for line in G.ULBS_SEC.splitlines():
        d_src, name, typ = [x.strip() for x in line.split("|")]
        add_ulb(G.SEC_DISTRICT_TO_PORTAL.get(d_src, d_src), name, typ,
                "SEC district-wise ULB list 2022 (jharsuguda.odisha.gov.in/.../2022013196.pdf)")
    for dist, name, typ, src in G.EXTRA_ULBS:
        add_ulb(dist, name, typ, src)
    n_base = len(ulbs)
    puri_m = next(u for u in ulbs if u["ulb_name"] == "Puri")
    puri_m["ulb_name"] = "Puri Municipality"
    puri_m["valid_to"] = "2025-12-30"
    puri_m["note"] = "Upgraded to Municipal Corporation by H&UD notification of 31 Dec 2025"
    puri_mc = add_ulb("Puri", "Puri Municipal Corporation", "Municipal Corporation",
                      "OrissaPost / Sambad English / Drishti IAS, 31 Dec 2025 - 1 Jan 2026", valid_from="2025-12-31",
                      note="Effective date reported as 31 Dec 2025 (most reports) or 1 Jan 2026 (Drishti IAS)")
    puri_m["successor_ulb_id"] = puri_mc["ulb_id"]
    bname = {(b["district_name"], norm(b["block_name"])): b for b in blocks}
    for dist, name, typ, parent in G.NEW_ULBS_2025:
        u = add_ulb(dist, name, typ, "OrissaPost / Sambad English, 31 Dec 2025 (4 new NACs)",
                    valid_from="2025-12-31",
                    note="New NAC; carved out of a rural area" + ("" if parent else "; parent block not identified"))
        if parent:
            u["parent_block_id"] = bname[(dist, norm(parent))]["block_id"]

    # ULB alias table and sub-division mapping by name
    alias_of = {a: b for a, b in G.ULB_ALIASES}
    subs_by_name = {(s["district_name"], norm(s["subdivision_name"])): s for s in sub_list}
    for u in ulbs:
        nm = u["ulb_name"].replace(" Municipality", "").replace(" Municipal Corporation", "")
        cands = [norm(nm), norm(alias_of.get(nm, nm))]
        hit = None
        for c in cands:
            if (u["district_name"], c) in subs_by_name:
                hit = subs_by_name[(u["district_name"], c)]
                break
            if (u["district_name"], c) in bname:
                b = bname[(u["district_name"], c)]
                hit = dict(subdivision_id=b["subdivision_id"], subdivision_name=b["subdivision_name"])
                break
        if hit:
            u["subdivision_id"], u["subdivision_name"] = hit["subdivision_id"], hit["subdivision_name"]
        else:
            u["subdivision_name"] = "Not mapped (no name match)"
        # simulated population
        if u["ulb_type"] == "Municipal Corporation":
            u["sim_population_2016"] = {"Bhubaneswar": 850000, "Cuttack": 640000, "Berhampur": 360000,
                                        "Rourkela": 330000, "Sambalpur": 260000}.get(nm, 230000)
        elif u["ulb_type"] == "Municipality":
            u["sim_population_2016"] = int(clip(math.exp(rng.gauss(math.log(52000), 0.45)), 18000, 210000))
        else:
            u["sim_population_2016"] = int(clip(math.exp(rng.gauss(math.log(21000), 0.33)), 9000, 60000))
        if nm == "Puri":
            u["sim_population_2016"] = 205000
        u["sim_vulnerability_index"] = round(clip(rng.gauss(0.30, 0.12), 0, 1), 3)
    puri_mc["sim_population_2016"] = int(puri_m["sim_population_2016"] * 1.12)
    for u in ulbs[n_base + 1:]:
        if u["parent_block_id"]:
            pb = next(b for b in blocks if b["block_id"] == u["parent_block_id"])
            u["sim_population_2016"] = int(pb["sim_population_2016"] * 0.08)
        elif u["ulb_type"] == "NAC":
            u["sim_population_2016"] = 24000
    # illustrative water operator: WATCO 29 ULBs (MCs first), PHEO the rest
    order = sorted(ulbs[:n_base + 1], key=lambda u: (u["ulb_type"] != "Municipal Corporation", rng.random()))
    watco = {u["ulb_id"] for u in order[:29]}
    for u in ulbs:
        u["water_operator_illustrative"] = "WATCO" if u["ulb_id"] in watco else "PHEO"
    puri_mc["water_operator_illustrative"] = puri_m["water_operator_illustrative"]

    # circles
    circles = []
    for pred, succ, take, names in G.DISCOMS:
        for nm in names:
            circles.append(dict(circle_id=f"C{len(circles) + 1:02d}", circle_name=nm, predecessor_discom=pred,
                                successor_discom=succ, takeover_date=take))
    return districts, dmap, sub_list, blocks, ulbs, circles


# --------------------------------------------------------------------------- TRUE values
class World:
    def __init__(self, rng, districts, dmap, subs, blocks, ulbs, circles):
        self.rng, self.districts, self.dmap = rng, districts, dmap
        self.subs, self.blocks, self.ulbs, self.circles = subs, blocks, ulbs, circles
        self.re = {}
        self.new_nac_by_block = defaultdict(list)
        for u in ulbs:
            if u["valid_from"] == "2025-12-31" and u["parent_block_id"]:
                self.new_nac_by_block[u["parent_block_id"]].append(u)
        self.total_pop0 = sum(b["sim_population_2016"] for b in blocks) + \
            sum(u["sim_population_2016"] for u in ulbs if not u["valid_from"].startswith("2025"))
        tw = {"Puri": 0.30, "Khordha": 0.17, "Ganjam": 0.07, "Cuttack": 0.06, "Mayurbhanj": 0.04,
              "Koraput": 0.03, "Sambalpur": 0.03, "Balasore": 0.03, "Kandhamal": 0.02, "Rayagada": 0.015}
        rest = (1 - sum(tw.values())) / (30 - len(tw))
        self.tour_w = {d["district_name"]: tw.get(d["district_name"], rest) * rng.uniform(0.85, 1.15)
                       for d in districts}
        s = sum(self.tour_w.values())
        self.tour_w = {k: v / s for k, v in self.tour_w.items()}

    def r(self, code, uid, k=0):
        key = (code, uid, k)
        if key not in self.re:
            self.re[key] = self.rng.gauss(0, 1)
        return self.re[key]

    def pop(self, u, y, stock=True, kind="block"):
        g = 0.009 if kind == "block" else 0.022
        p = u["sim_population_2016"] * (1 + g) ** y
        if kind == "block" and y == 9:
            for nac in self.new_nac_by_block.get(u["block_id"], []):
                p -= nac["sim_population_2016"] * (1 if stock else 0.25)
        return p

    def unit_years(self, grain):
        """Yields (kind, unit, y, unit_months, unit_note)."""
        if grain in ("both", "rural"):
            for b in self.blocks:
                for y in range(NY):
                    note = "Parent block of a NAC created 31 Dec 2025" if (y == 9 and b["block_id"] in self.new_nac_by_block) else ""
                    yield "block", b, y, 12, note
        if grain in ("both", "urban"):
            for u in self.ulbs:
                for y in range(NY):
                    if u["valid_from"] == "2025-12-31":
                        if y == 9:
                            yield "ulb", u, y, 3, "New from 31 Dec 2025 (Jan-Mar 2026 only)"
                    elif u["valid_to"] == "2025-12-30":
                        yield "ulb", u, y, (9 if y == 9 else 12), ("Apr-Dec 2025 only (upgraded to MC)" if y == 9 else "")
                    else:
                        yield "ulb", u, y, 12, ""

    def dist_pop(self, dist, y):
        p = sum(self.pop(b, y) for b in self.blocks if b["district_name"] == dist)
        p += sum(self.pop(u, y, kind="ulb") for u in self.ulbs if u["district_name"] == dist
                 and not (y < 9 and u["valid_from"] == "2025-12-31") and not (y == 9 and u["valid_to"]))
        return p

    def dist_urban_pop(self, dist, y):
        return sum(self.pop(u, y, kind="ulb") for u in self.ulbs if u["district_name"] == dist
                   and not u["valid_from"].startswith("2025"))


def gen_true(world):
    rng = world.rng
    recs = []

    def add(code, kind, uid, y, t, a, months, unit_note=""):
        name, status, lmonths, note = S.lineage(code, y)
        m = min(months, lmonths) if lmonths else 0
        recs.append(dict(code=code, kind=kind, uid=uid, y=y, t=t, a=a, months=m, name_rep=name,
                         status=status, lin_note=note, unit_note=unit_note))

    for sc in S.SCHEMES:
        code, grain = sc["code"], sc["grain"]
        if grain in ("both", "rural", "urban"):
            # PM-KUSUM block shares need a pre-pass
            if code == "ENE04":
                w = {b["block_id"]: b["sim_population_2016"] * rng.uniform(0.2, 1.8) for b in world.blocks}
                sw = sum(w.values())
                S_tot = [None, None, 0, 0, 2500, 4000, 6000, 9000, 14000, 22000]
                I_tot = [None, None, 0, 0, 300, 1500, 3500, 5500, 8000, 13000]
            for kind, u, y, um, unote in world.unit_years(grain):
                uid = u["block_id"] if kind == "block" else u["ulb_id"]
                urban = kind == "ulb"
                flow = sc["vtype"].startswith("Flow")
                if (not flow) and um < 12 and unote.startswith("Apr-Dec"):
                    continue  # stock reported by the successor (Puri MC) only
                p = world.pop(u, y, stock=not flow, kind=kind)
                p0 = u["sim_population_2016"]
                v = u["sim_vulnerability_index"]
                fshare = um / 12 if flow else 1.0
                re = world.r(code, uid)
                _, _, lm, _ = S.lineage(code, y)
                t = a = None
                if lm == 0:
                    pass
                elif code == "HFW01":
                    t = p * 0.0175 * (0.92 if urban else 0.97) * fshare
                    a = t * clip(0.90 + re * 0.03 + rng.gauss(0, 0.015), 0.7, 0.99) * (0.96 if y == 4 else 1)
                elif code == "HFW02":
                    fam = p / 4.4
                    er = (0.42 + 0.1 * v) if y <= 1 else ((0.74 + 0.08 * v) if y <= 7 else (0.78 + 0.08 * v))
                    t = fam * er
                    use = [0.020, 0.022, 0.030, 0.045, 0.032, 0.048, 0.055, 0.060, 0.062, 0.075][y]
                    a = t * use * (1.15 if urban else 1) * math.exp(re * 0.12 + rng.gauss(0, 0.05)) * fshare
                elif code == "HFW03":
                    t = p * 0.0168 * fshare
                    a = t * clip(0.86 + 0.009 * y + re * 0.03 - (0.04 if y == 4 else 0) + rng.gauss(0, 0.012), 0.6, 1.0)
                elif code == "FSC01":
                    t = p0 * (0.55 if urban else 0.82) * (1 + 0.03 * v) * (p / (p0 * (1.022 if urban else 1.009) ** y))
                    f = clip(0.985 + rng.gauss(0, 0.006), 0.955, 1.0)
                    a = t * f * (0.955 if y == 8 else 0.968 if y == 9 else 1)
                elif code == "FSC02":
                    t = 2_500_000 * p0 / world.total_pop0 * (p / (p0 * (1.022 if urban else 1.009) ** y))
                    share = {2: 0.62, 3: 0.60, 4: 0.56, 5: 0.52, 6: 0.48, 7: 0.38, 8: 0.18, 9: 0.21}[y]
                    a = min(t, t * share * math.exp(re * 0.15))
                elif code == "FSC03":
                    t = p * (rng.uniform(0.030, 0.042) if y == 9 else rng.uniform(0.003, 0.006)) * (0.7 if y == 4 else 1) * fshare
                    a = t * (rng.uniform(0.45, 0.6) if y == 9 else rng.uniform(0.75, 0.9))
                elif code == "SSE01":
                    t = p * (0.055 + 0.02 * v) * (1 + 0.012 * y) * (1.11 if y >= 7 else 1)
                    a = t * rng.uniform(0.965, 0.995)
                elif code == "SSE02":
                    t = p * (0.010 + 0.006 * v) * (p0 / p)  # ceiling frozen at base population
                    a = t * rng.uniform(0.93, 0.995)
                elif code == "HUD01":
                    elig = p0 / 4.6 * 0.065 * (1 + 0.5 * v) * math.exp(re * 0.2)
                    sf = [0.22, 0.45, 0.66, 0.82, 0.93, 1.00, 1.00, 1.00, 1.00, 1.10][y]
                    cf = [0.02, 0.08, 0.20, 0.36, 0.50, 0.62, 0.73, 0.82, 0.88, 0.90][y]
                    t, a = elig * sf, elig * cf * clip(1 + world.r(code, uid, 1) * 0.05, 0.85, 1.0)
                elif code == "HUD02":
                    t = p / 1300 * clip(1 + re * 0.15, 0.6, 1.4) * (0.5 if y == 8 else 1) * fshare
                    a = t * rng.uniform(0.6, 1.05) * (0.5 if y == 4 else 1)
                elif code == "HUD03":
                    t = p / 4.6
                    sh = [0.38, 0.48, 0.60, 0.74, 0.84, 0.91, 0.95, 0.97, 0.98, 0.985][y]
                    a = t * clip(sh + re * 0.03 * (1 - y / 10), 0.1, 1.0)
                elif code == "HUD04":
                    t = p * clip(0.013 + re * 0.002, 0.008, 0.02) * (1 + 0.03 * y) * fshare
                    a = min(t, t * rng.uniform(0.65, 0.9) * (0.6 if y == 4 else 1) * (1.05 if y >= 5 else 1))
                elif code == "ENE02":
                    hh = p0 / 4.6
                    un0 = hh * clip(0.09 + 0.08 * v + re * 0.02, 0.02, 0.3)
                    rem = un0
                    seq = []
                    for yy in range(NY):
                        if yy == 0:
                            x = rem * 0.30
                        elif yy == 1:
                            x = rem * 0.32
                        elif yy == 2:
                            x = rem * 0.92
                        elif yy in (3, 4):
                            x = hh * 0.006
                        elif yy == 5:
                            x = hh * 0.0015
                        else:
                            x = 0 if world.r(code, uid, 10 + yy) < 0.6 else hh * 0.0015
                        rem = max(0, rem - x)
                        seq.append(x)
                    a = seq[y]
                    t = a * clip(1.12 + world.r(code, uid, 2) * 0.05, 1.0, 1.3)
                elif code == "ENE04":
                    if S_tot[y] is not None:
                        sh = w[uid] / sw
                        t = S_tot[y] * sh
                        a = min(t, I_tot[y] * sh)
                if t is not None:
                    t = int(round(t))
                if a is not None:
                    a = int(round(a))
                    if t is not None and code in ("HUD01", "HUD03", "ENE04"):
                        a = min(a, t)
                add(code, kind, uid, y, t, a, um, unote)
        elif grain == "district":
            for d in world.districts:
                dn, did = d["district_name"], d["district_id"]
                re = world.r(code, did)
                for y in range(NY):
                    t = a = None
                    if code == "TOU01":
                        tot = [1.30e7, 1.43e7, 1.55e7, 1.50e7, 0.24e7, 0.39e7, 0.86e7, 0.97e7, 1.13e7, 1.20e7][y]
                        a = tot * world.tour_w[dn] * math.exp(re * 0.05 + rng.gauss(0, 0.04))
                        if dn == "Puri" and y == 3:
                            a *= 0.8
                    elif code == "TOU02":
                        lam = (0.3 + 6 * world.tour_w[dn] * 10) * [1, 1, 1, 1, 0.4, 0.8, 1.2, 1.6, 1.6, 2.2][y]
                        t = poisson(rng, lam)
                        a = sum(1 for _ in range(t) if rng.random() < 0.6)
                    elif code == "TOU03":
                        base = (400 + 30000 * world.tour_w[dn]) * math.exp(re * 0.15)
                        a = base * (1.03 ** y) * (0.95 if y >= 4 else 1)
                    elif code == "ENE03":
                        base = world.dist_urban_pop(dn, 0) / 10000 + world.dist_pop(dn, 0) / 60000
                        base *= math.exp(re * 0.3)
                        a = base * [0.3, 0.6, 1.0, 1.8, 2.4, 3.1, 4.0, 5.5, 14, 32][y] * 8
                        t = a * clip(1.35 + world.r(code, did, 1) * 0.1, 1.15, 1.6)
                    add(code, "district", did, y, None if t is None else int(round(t)),
                        None if a is None else int(round(a)), 12)
        elif grain == "circle":
            dhh = {(d["district_name"], y): world.dist_pop(d["district_name"], y) / 4.6
                   for d in world.districts for y in range(NY)}
            for c in world.circles:
                for y in range(NY):
                    hh = sum(dhh[(dn, y)] * wgt for dn, wgt in G.CIRCLE_DISTRICTS[c["circle_name"]])
                    sh = [0.80, 0.84, 0.89, 0.92, 0.93, 0.94, 0.95, 0.96, 0.965, 0.97][y]
                    a = hh * sh * (1 + world.r(code, c["circle_id"]) * 0.01)
                    add(code, "circle", c["circle_id"], y, int(round(hh)), int(round(min(a, hh))), 12)
    return recs


# --------------------------------------------------------------------------- reported layer
DEPT_STYLE = {
    "HFW": {"Balasore": "Baleshwar", "Keonjhar": "Kendujhar", "Deogarh": "Debagarh"},
    "FSC": {"Khordha": "Khurda", "Sundargarh": "Sundergarh", "Nabarangpur": "Nawarangpur", "Kandhamal": "Kondhamal",
            "Jagatsinghapur": "Jagatsinghpur", "Subarnapur": "Sonepur"},
    "SSE": {},
    "HUD": {"Khordha": "Khurda", "Bargarh": "Baragarh", "Nabarangpur": "Nowrangpur", "Nuapada": "Nuapara",
            "Jagatsinghapur": "Jagatsinghpur"},
    "ENE": {"Balangir": "Bolangir"},
    "TOU": {"Balasore": "Baleswar", "Keonjhar": "Kendujhar", "Deogarh": "Debagarh"},
}
LAG = {"HFW": [-12, -6, -2, 0, 0, 3, 7], "FSC": [-5, 0, 4, 10, 18, 30], "SSE": [-8, -3, 0, 5, 12],
       "HUD": [0, 8, 20, 40, 75, 140], "ENE": [3, 12, 30, 60, 120, 170], "TOU": [20, 45, 90, 140, 200]}
PERSON_STOCK = {"FSC01", "FSC02", "SSE01", "SSE02"}
FIELDS10 = ["record_id", "scheme_code", "department", "scheme_name_as_reported", "scheme_status_in_period",
            "reporting_entity", "geo_level_as_reported", "geo_name_as_reported", "dept_geo_code",
            "district_as_reported", "financial_year", "period_basis", "months_covered", "target_measure",
            "target_value", "achieved_measure", "achieved_value", "unit", "value_type", "release_status",
            "due_date", "received_date", "channel", "is_simulated"]


def channel_for(code, y, unit_name):
    dept = code[:3]
    if code == "HUD04":
        if unit_name == "Bhubaneswar":
            return "BMC own system / Bhubaneswar.me (not SUJOG)"
        return "Offline register (Excel)" if y <= 3 else ("e-Municipality export" if y == 4 else "SUJOG export")
    return {"HFW": "HMIS portal export",
            "FSC": "Excel return" if y <= 4 else "Department MIS export",
            "SSE": "Excel return" if y <= 5 else "Pension MIS export",
            "HUD": "Scheme MIS export" if code in ("HUD01", "HUD02") else "Excel return (PHEO/WATCO)",
            "ENE": "Excel return (DISCOM)" if code == "ENE01" else "Excel return (OREDA/DISCOM)",
            "TOU": "Excel return" if code == "TOU02" else "PDF statistical bulletin"}[dept]


def build_reported(world, recs, ak):
    rng = world.rng
    sc_by = {s["code"]: s for s in S.SCHEMES}
    bmap = {b["block_id"]: b for b in world.blocks}
    umap = {u["ulb_id"]: u for u in world.ulbs}
    cmap = {c["circle_id"]: c for c in world.circles}
    dmap_id = {d["district_id"]: d for d in world.districts}
    ulb_alias = {a: b for a, b in G.ULB_ALIASES}
    dist_alias_pool = defaultdict(list)
    for al, canon, _ in G.DISTRICT_ALIASES:
        dist_alias_pool[canon].append(al)
    circle_alias = {a: b for a, b in G.CIRCLE_ALIASES}
    deptcode = {}

    def dcode(dept, uid):
        k = (dept, uid)
        if k not in deptcode:
            deptcode[k] = f"{dept}{rng.randint(10000, 99999)}"
        return deptcode[k]

    true_idx = {(r["code"], r["kind"], r["uid"], r["y"]): r for r in recs}
    # same-name block <-> ULB pairs (for double counting)
    pair = {}
    for u in world.ulbs:
        if u["valid_from"].startswith("2025") or u["valid_to"]:
            continue
        nm = u["ulb_name"]
        for b in world.blocks:
            if b["district_name"] == u["district_name"] and norm(b["block_name"]) in (norm(nm), norm(ulb_alias.get(nm, nm))):
                pair[b["block_id"]] = u["ulb_id"]

    out, seq = [], [0]

    def rid(code):
        seq[0] += 1
        return f"{code}-{seq[0]:06d}"

    logged_sy = set()
    for r in recs:
        code, kind, uid, y = r["code"], r["kind"], r["uid"], r["y"]
        sc = sc_by[code]
        dept = code[:3]
        flow = sc["vtype"].startswith("Flow")
        # geography as reported
        if kind == "block":
            b = bmap[uid]
            dist, geo_level, geo_name = b["district_name"], "Block", b["block_name"]
        elif kind == "ulb":
            u = umap[uid]
            dist, geo_level = u["district_name"], "ULB"
            geo_name = u["ulb_name"] if dept == "HUD" else ulb_alias.get(u["ulb_name"], u["ulb_name"])
        elif kind == "district":
            dist, geo_level, geo_name = dmap_id[uid]["district_name"], "District", ""
        else:
            c = cmap[uid]
            dist, geo_level, geo_name = "", "Electrical circle", c["circle_name"]
        dist_rep = DEPT_STYLE[dept].get(dist, dist) if dist else ""
        if kind == "district":
            geo_name = dist_rep
        # reporting entity
        if kind == "circle":
            take = date.fromisoformat(c["takeover_date"])
            entity = c["successor_discom"] if fy_end(y) >= take else c["predecessor_discom"]
            geo_name = circle_alias.get(geo_name, geo_name) if entity == c["predecessor_discom"] else geo_name
        elif code == "HUD03" and kind == "ulb":
            entity = umap[uid]["water_operator_illustrative"]
        elif kind == "ulb" and dept == "HUD":
            entity = umap[uid]["ulb_name"]
        else:
            entity = {"HFW": "District Health Society", "FSC": "District Civil Supplies Office",
                      "SSE": "District Social Security Office", "HUD": "ULB", "ENE": "OREDA / DISCOM",
                      "TOU": "District Tourist Office"}[dept]
        # dates
        due = date(2017 + y, 6, 30)
        lag = rng.choice(LAG[dept]) + rng.randint(-3, 3)
        received = due + timedelta(days=lag)
        sy = (code, y)
        if r["months"] < 12 and sy not in logged_sy and r["months"] > 0:
            logged_sy.add(sy)
            ak.add("10_fact_local_annual.csv", f"{code} FY {S.FYS[y]}", code, "part-year-period",
                   f"Scheme covers {r['months']} months in this FY ({r['status']}); YoY on this year is misleading")
        if r["lin_note"].startswith("Definition break") and sy not in logged_sy:
            logged_sy.add(sy)
            ak.add("10_fact_local_annual.csv", f"{code} FY {S.FYS[y]}", code, "definition-change", r["lin_note"])
        if y == 9 and received > AS_OF:
            ak.add("10_fact_local_annual.csv", f"{code}|{geo_level}|{geo_name or dist}|FY {S.FYS[y]}", code,
                   "not-yet-received", f"Return due {due} not received by {AS_OF}")
            continue
        if rng.random() < 0.008:
            ak.add("10_fact_local_annual.csv", f"{code}|{geo_level}|{geo_name or dist}|FY {S.FYS[y]}", code,
                   "missing-submission", "No row submitted for this unit and year")
            continue
        t, a = r["t"], r["a"]
        row = dict(record_id=rid(code), scheme_code=code, department=S.DEPARTMENTS[dept],
                   scheme_name_as_reported=r["name_rep"], scheme_status_in_period=r["status"],
                   reporting_entity=entity, geo_level_as_reported=geo_level, geo_name_as_reported=geo_name,
                   dept_geo_code=dcode(dept, uid), district_as_reported=dist_rep, financial_year=S.FYS[y],
                   period_basis="FY", months_covered=r["months"], target_measure=sc["tmeasure"],
                   target_value="" if t is None else t, achieved_measure=sc["ameasure"],
                   achieved_value="" if a is None else a, unit=sc["unit"], value_type=sc["vtype"],
                   release_status="Provisional" if y == 9 else "Final", due_date=due.isoformat(),
                   received_date=received.isoformat(), channel=channel_for(code, y, geo_name), is_simulated="TRUE")
        if r["unit_note"]:
            row["scheme_status_in_period"] += f" | {r['unit_note']}"
        rk = row["record_id"]
        F = "10_fact_local_annual.csv"
        # ---- planted issues
        if dist and rng.random() < 0.01 and dist_alias_pool.get(dist):
            alt = rng.choice(dist_alias_pool[dist] + [dist])
            if alt != row["district_as_reported"]:
                row["district_as_reported"] = alt
                if kind == "district":
                    row["geo_name_as_reported"] = alt
                ak.add(F, rk, code, "district-spelling-inconsistent", f"'{alt}' differs from this department's usual spelling '{dist_rep}'")
        if kind in ("block", "ulb") and rng.random() < 0.004:
            g = row["geo_name_as_reported"]
            bad = rng.choice([g.upper() + " BLOCK" if kind == "block" else g + " NAC", g.replace("a", "", 1),
                              g + " (Sadar)", g.replace(" ", "")])
            if bad != g:
                row["geo_name_as_reported"] = bad
                ak.add(F, rk, code, "unit-name-not-in-master", f"'{bad}' is not in the block/ULB master or alias table (true: {g})")
        if kind == "district" and code == "TOU01" and rng.random() < 0.15:
            places = [p for p, d in G.TOURIST_PLACES if d == dist]
            if places:
                pl = rng.choice(places)
                row["geo_level_as_reported"], row["geo_name_as_reported"] = "Tourist centre", pl
                ak.add(F, rk, code, "geography-not-a-district", f"Reported for tourist centre '{pl}' (district {dist}); figure may not be the district total")
        if code == "TOU01" and rng.random() < 0.12:
            row["period_basis"], row["financial_year"] = "CY", f"CY {2016 + y}"
            ak.add(F, rk, code, "calendar-year-in-fy-return", f"Calendar-year figure (CY {2016 + y}) sent in place of FY {S.FYS[y]}")
        if r["months"] == 0:
            if rng.random() < 0.06:
                row["achieved_value"], row["target_value"] = 0, 0
                ak.add(F, rk, code, "zero-for-not-applicable", "Scheme did not exist in this period; 0 reported instead of blank")
            elif code == "HUD02" and rng.random() < 0.04:
                prev = true_idx.get((code, kind, uid, y - 1))
                if prev and prev["a"] is not None:
                    row["achieved_value"], row["target_value"] = prev["a"], prev["t"]
                    ak.add(F, rk, code, "carried-forward-after-scheme-end", "Previous year's value repeated after the scheme ended")
        a_val = row["achieved_value"]
        if a_val not in ("", 0) and isinstance(a_val, int):
            x = rng.random()
            if x < 0.004:
                row["achieved_value"] = ""
                ak.add(F, rk, code, "blank-value", "Achieved value left blank")
            elif x < 0.0055:
                row["achieved_value"] = a_val * 10 + rng.randint(0, 9)
                ak.add(F, rk, code, "outlier-extra-digit", f"About 10x the true value {a_val}")
            elif x < 0.0075 and code in PERSON_STOCK:
                row["achieved_value"] = round(a_val / 100000, 2)
                ak.add(F, rk, code, "unit-error-lakh", f"Entered in lakh ({row['achieved_value']}) instead of a count ({a_val})")
            elif x < 0.0085 and flow:
                row["achieved_value"] = -a_val
                ak.add(F, rk, code, "negative-value", "Negative achievement")
            elif x < 0.0105 and not flow and y >= 2:
                row["achieved_value"] = int(a_val * 0.6)
                ak.add(F, rk, code, "cumulative-decrease", f"Stock/cumulative value falls versus previous year (true {a_val})")
            elif x < 0.0135 and code in ("HUD01", "HUD03", "ENE04") and t:
                row["achieved_value"] = int(t * 1.12)
                ak.add(F, rk, code, "achieved-exceeds-target", "Completed/installed exceeds sanctioned/households - impossible")
        # double counting: urban figure included in same-name block
        if kind == "block" and uid in pair and code in ("FSC01", "SSE01", "HFW02") and isinstance(row["achieved_value"], int) and rng.random() < 0.25:
            ur = true_idx.get((code, "ulb", pair[uid], y))
            if ur and ur["a"]:
                row["achieved_value"] += ur["a"]
                ak.add(F, rk, code, "urban-included-in-block", f"Block figure also includes ULB {umap[pair[uid]]['ulb_name']} ({ur['a']}) - double count with the ULB row")
        if kind == "block" and y == 9 and uid in world.new_nac_by_block and isinstance(row["achieved_value"], int) and rng.random() < 0.5:
            for nac in world.new_nac_by_block[uid]:
                nr = true_idx.get((code, "ulb", nac["ulb_id"], y))
                if nr and nr["a"]:
                    row["achieved_value"] += nr["a"]
                    ak.add(F, rk, code, "new-ulb-counted-in-parent-block", f"Includes new NAC {nac['ulb_name']} (from 31 Dec 2025), which also reports its own row")
        if rng.random() < 0.002:
            row["received_date"] = ""
            ak.add(F, rk, code, "missing-received-date", "Received date not recorded")
        out.append(row)
        if y == 8 and rng.random() < 0.03 and isinstance(row["achieved_value"], int) and row["achieved_value"] > 0:
            row["release_status"] = "Provisional"
            rev = dict(row)
            rev["record_id"] = rid(code)
            rev["release_status"] = "Revised"
            rev["achieved_value"] = int(row["achieved_value"] * rng.uniform(0.97, 1.05))
            rev["received_date"] = (received + timedelta(days=rng.randint(60, 200))).isoformat()
            out.append(rev)
            ak.add(F, rev["record_id"], code, "revision", f"Revised figure replaces provisional {rk}; keep latest for reporting, both for audit")
        if rng.random() < 0.0015:
            dup = dict(row)
            dup["record_id"] = rid(code)
            out.append(dup)
            ak.add(F, dup["record_id"], code, "exact-duplicate", f"Exact duplicate of {rk}")
        # predecessor part-year rows for DISCOM takeovers in FY 2020-21
        if kind == "circle" and y == 4 and c["predecessor_discom"] in ("CESU", "WESCO", "SOUTHCO"):
            prev = true_idx[(code, kind, uid, 3)]
            months = 2 if c["predecessor_discom"] == "CESU" else 9
            part = dict(row)
            part.update(record_id=rid(code), reporting_entity=c["predecessor_discom"],
                        geo_name_as_reported=circle_alias.get(c["circle_name"], c["circle_name"]),
                        months_covered=months, target_value=prev["t"],
                        achieved_value=int(prev["a"] * (1 + 0.003 * months)),
                        scheme_status_in_period="Active | Predecessor DISCOM closing stock (part year)")
            out.append(part)
            ak.add(F, part["record_id"], code, "predecessor-entity-part-year",
                   f"{c['predecessor_discom']} sent its closing stock for {months} months of FY 2020-21; do not add to {row['reporting_entity']}'s year-end stock")
    # Puri: some departments report the whole FY 2025-26 under the old Puri Municipality
    puri_mc = next(u for u in world.ulbs if u["ulb_name"] == "Puri Municipal Corporation")
    for row in out:
        if row["financial_year"] == S.FYS[9] and row["geo_name_as_reported"] == "Puri Municipal Corporation" and row["scheme_code"] in ("SSE01", "FSC01", "HUD03", "HUD01"):
            row["geo_name_as_reported"] = "Puri Municipality"
            ak.add("10_fact_local_annual.csv", row["record_id"], row["scheme_code"], "old-ulb-name-after-upgrade",
                   "Reported under 'Puri Municipality' although it became Puri Municipal Corporation on 31 Dec 2025")
    return out


def build_district_returns(world, recs, ak):
    rng = world.rng
    sc_by = {s["code"]: s for s in S.SCHEMES}
    bmap = {b["block_id"]: b for b in world.blocks}
    umap = {u["ulb_id"]: u for u in world.ulbs}
    agg = defaultdict(lambda: [0, 0, 0, False])  # t, a, a_rural, has_value
    meta = {}
    for r in recs:
        if r["kind"] not in ("block", "ulb"):
            continue
        dist = bmap[r["uid"]]["district_name"] if r["kind"] == "block" else umap[r["uid"]]["district_name"]
        k = (r["code"], dist, r["y"])
        meta[k] = r
        if r["a"] is None:
            continue
        g = agg[k]
        g[0] += r["t"] or 0
        g[1] += r["a"]
        if r["kind"] == "block":
            g[2] += r["a"]
        g[3] = True
    out, prev_rep = [], {}
    n = 0
    for (code, dist, y), r in sorted(meta.items(), key=lambda kv: (kv[0][0], kv[0][1], kv[0][2])):
        sc = sc_by[code]
        dept = code[:3]
        g = agg.get((code, dist, y), [0, 0, 0, False])
        n += 1
        rk = f"DR-{code}-{n:05d}"
        if rng.random() < 0.01:
            ak.add("11_fact_district_return.csv", f"{code}|{dist}|FY {S.FYS[y]}", code, "missing-district-return", "District return not submitted")
            continue
        t, a = (g[0], g[1]) if g[3] else ("", "")
        if g[3]:
            x = rng.random()
            if sc["grain"] == "both" and x < 0.05:
                a = g[2]
                ak.add("11_fact_district_return.csv", rk, code, "district-return-excludes-urban", f"Return covers blocks only; ULB figures ({g[1] - g[2]}) missing")
            elif x < 0.065 and (code, dist, y - 1) in prev_rep and prev_rep[(code, dist, y - 1)] != "":
                a = prev_rep[(code, dist, y - 1)]
                ak.add("11_fact_district_return.csv", rk, code, "stale-copy-of-previous-year", "Return repeats last year's figure")
            elif x < 0.125:
                f = rng.choice([0.96, 0.97, 0.98, 1.02, 1.03, 1.04])
                a = int(a * f)
                ak.add("11_fact_district_return.csv", rk, code, "return-differs-from-unit-sum", f"Differs from the sum of block/ULB rows by {round((f - 1) * 100)}%")
        prev_rep[(code, dist, y)] = a
        due = date(2017 + y, 7, 15)
        received = due + timedelta(days=rng.choice(LAG[dept]) + rng.randint(0, 10))
        out.append(dict(record_id=rk, scheme_code=code, department=S.DEPARTMENTS[dept],
                        scheme_name_as_reported=r["name_rep"], district_as_reported=DEPT_STYLE[dept].get(dist, dist),
                        financial_year=S.FYS[y], months_covered=S.lineage(code, y)[2], target_measure=sc["tmeasure"],
                        target_value=t, achieved_measure=sc["ameasure"], achieved_value=a, unit=sc["unit"],
                        value_type=sc["vtype"], release_status="Provisional" if y == 9 else "Final",
                        due_date=due.isoformat(), received_date=received.isoformat() if received <= AS_OF else "",
                        is_simulated="TRUE"))
    return out


# --------------------------------------------------------------------------- beneficiary registers
def token(rng, prefix="P"):
    return prefix + "%010x" % rng.getrandbits(40)


def build_registers(world, recs, pilots, ak, w, ledger_months):
    rng = world.rng
    true_idx = {(r["code"], r["kind"], r["uid"], r["y"]): r for r in recs}
    units = []
    for b in world.blocks:
        if b["district_name"] in pilots:
            units.append(("block", b, b["block_id"], b["block_name"], "Rural", b["district_name"]))
    for u in world.ulbs:
        if u["district_name"] in pilots and not u["valid_to"]:
            units.append(("ulb", u, u["ulb_id"], u["ulb_name"], "Urban", u["district_name"]))
    cut = date(2026, 3, 31)
    recon = []

    def area_code(kind, uid):
        n = 25 if kind == "block" else 20
        return (f"GP-{rng.randint(1, n):02d}" if kind == "block" else f"Ward-{rng.randint(1, n):02d}")

    # ---------------- pensions
    pen_fields = ["pension_id", "scheme_code", "sub_scheme", "person_token", "district", "block_or_ulb", "unit_id",
                  "area_type", "gp_or_ward_synthetic", "gender", "date_of_birth", "age_on_2026_03_31",
                  "social_category", "disability_pct", "sanction_date", "status", "status_date",
                  "aadhaar_seeded", "bank_seeded", "payment_mode", "is_simulated"]
    pens = []
    mbpy_tokens = defaultdict(list)
    for kind, u, uid, uname, area, dist in units:
        for code, subs in (("SSE01", [("Old age", 0.70), ("Widow", 0.22), ("Disability", 0.08)]),
                           ("SSE02", [("IGNOAPS", 0.75), ("IGNWPS", 0.18), ("IGNDPS", 0.07)])):
            tr = true_idx.get((code, kind, uid, 9))
            n_active = tr["a"] if tr and tr["a"] else 0
            n_extra = int(n_active * 0.05)
            recon.append((code, uid, uname, "Active pensioners on 31 Mar 2026", n_active))
            for i in range(n_active + n_extra):
                sub = rng.choices([s for s, _ in subs], [p for _, p in subs])[0]
                old = sub in ("Old age", "IGNOAPS")
                widow = sub in ("Widow", "IGNWPS")
                age = int(clip(rng.gauss(71, 7), 60, 99)) if old else (int(clip(rng.gauss(55, 10), 30, 79)) if widow else int(clip(rng.gauss(42, 15), 18, 79)))
                gender = "F" if widow else rng.choices(["F", "M", "T"], [0.52, 0.479, 0.001])[0]
                dob = cut - timedelta(days=int(age * 365.25) + rng.randint(0, 364))
                elig = dob + timedelta(days=int((60 if old else 18) * 365.25))
                sanc = rand_date(rng, max(date(2008, 1, 1) if code == "SSE01" else date(2009, 4, 1), elig), date(2026, 3, 20))
                if i < n_active:
                    status, sdate = "Active", ""
                else:
                    status = rng.choices(["Deceased", "Suspended - life certificate pending", "Cancelled - ineligible"], [0.7, 0.2, 0.1])[0]
                    sanc = min(sanc, date(2025, 12, 31))
                    sdate = rand_date(rng, max(date(2025, 4, 1), sanc + timedelta(days=30)), date(2026, 3, 31)).isoformat()
                bank = "Y" if rng.random() < 0.95 else "N"
                rec = dict(pension_id=f"{code}-{dist[:3].upper()}-{len(pens) + 1:07d}", scheme_code=code, sub_scheme=sub,
                           person_token=token(rng), district=dist, block_or_ulb=uname, unit_id=uid, area_type=area,
                           gp_or_ward_synthetic=area_code(kind, uid), gender=gender, date_of_birth=dob.isoformat(),
                           age_on_2026_03_31=age,
                           social_category=rng.choices(["ST", "SC", "OBC", "General", ""], [0.45, 0.15, 0.22, 0.12, 0.06])[0],
                           disability_pct=(rng.choice([40, 50, 60, 70, 80, 90, 100]) if sub in ("Disability", "IGNDPS") else ""),
                           sanction_date=sanc.isoformat(), status=status, status_date=sdate,
                           aadhaar_seeded="Y" if rng.random() < 0.97 else "N", bank_seeded=bank,
                           payment_mode="DBT" if bank == "Y" else "Cash", is_simulated="TRUE")
                F = "20_ben_pension_register.csv"
                x = rng.random()
                if old and x < 0.004:
                    rec["age_on_2026_03_31"] = rng.randint(52, 59)
                    rec["date_of_birth"] = (cut - timedelta(days=int(rec["age_on_2026_03_31"] * 365.25) + 30)).isoformat()
                    ak.add(F, rec["pension_id"], code, "below-eligibility-age", f"Old-age pensioner aged {rec['age_on_2026_03_31']}")
                elif widow and x < 0.006:
                    rec["gender"] = "M"
                    ak.add(F, rec["pension_id"], code, "gender-inconsistent-with-scheme", "Widow pension recorded as male")
                elif x < 0.010:
                    rec["gender"] = {"F": "2", "M": "1", "T": "3"}[rec["gender"]]
                    ak.add(F, rec["pension_id"], code, "legacy-code", "Gender stored as numeric legacy code")
                elif x < 0.013 and bank == "N":
                    rec["payment_mode"] = "DBT"
                    ak.add(F, rec["pension_id"], code, "dbt-without-bank-seeding", "Paid by DBT but bank account not seeded")
                if status == "Active" and code == "SSE01":
                    mbpy_tokens[uid].append(rec)
                pens.append(rec)
    # duplicates within MBPY and overlap MBPY-NSAP
    for rec in pens:
        if rec["status"] != "Active":
            continue
        pool = mbpy_tokens.get(rec["unit_id"])
        if not pool:
            continue
        x = rng.random()
        if rec["scheme_code"] == "SSE01" and x < 0.003:
            other = rng.choice(pool)
            if other is not rec:
                rec["person_token"] = other["person_token"]
                ak.add("20_ben_pension_register.csv", rec["pension_id"], "SSE01", "duplicate-person-same-scheme", f"Same person as {other['pension_id']}")
        elif rec["scheme_code"] == "SSE02" and x < 0.015:
            other = rng.choice(pool)
            rec["person_token"] = other["person_token"]
            ak.add("20_ben_pension_register.csv", rec["pension_id"], "SSE02", "person-in-two-schemes", f"Same person also on MBPY ({other['pension_id']}); check the convergence rule (not verified)")
    w.write("20_ben_pension_register.csv", pen_fields, pens)

    # ledger
    led_fields = ["payment_id", "pension_id", "scheme_code", "pay_month", "amount_inr_illustrative",
                  "payment_mode", "payment_status", "credited_date", "is_simulated"]
    months = []
    for k in range(12 - ledger_months, 12):
        yy, mm = (2025, 4 + k) if k < 9 else (2026, k - 8)
        months.append(date(yy, mm, 1))

    def ledger_rows():
        n = 0
        for rec in pens:
            sanc = date.fromisoformat(rec["sanction_date"])
            end = date(2026, 3, 31)
            after_death = 0
            if rec["status"] != "Active":
                end = date.fromisoformat(rec["status_date"])
                if rec["status"] == "Deceased" and rng.random() < 0.12:
                    after_death = rng.randint(1, 3)
            amt_ok = 3500 if (int(rec["age_on_2026_03_31"]) >= 80 or (rec["disability_pct"] != "" and int(rec["disability_pct"]) >= 80)) else 3000
            paid_after = 0
            for m in months:
                if m < date(sanc.year, sanc.month, 1):
                    continue
                if m > end:
                    if paid_after >= after_death:
                        break
                    paid_after += 1
                n += 1
                st = rng.choices(["Paid", "Failed", "Returned", "Held"], [0.973, 0.018, 0.005, 0.004])[0]
                amt = amt_ok
                row = [f"PAY{n:09d}", rec["pension_id"], rec["scheme_code"], m.strftime("%Y-%m"), amt,
                       rec["payment_mode"], st,
                       (date(m.year, m.month, rng.randint(1, 10)).isoformat() if st == "Paid" else ""), "TRUE"]
                if m > end:
                    ak.add("21_ben_pension_ledger_FY2025-26.csv", row[0], rec["scheme_code"], "payment-after-death", f"{rec['pension_id']} died {rec['status_date']}, paid for {row[3]}")
                elif rng.random() < 0.0008 and amt_ok == 3000:
                    row[4] = 3500
                    ak.add("21_ben_pension_ledger_FY2025-26.csv", row[0], rec["scheme_code"], "amount-mismatch", "Higher rate paid to a pensioner under 80")
                yield row
                if rng.random() < 0.0004:
                    n += 1
                    dup = list(row)
                    dup[0] = f"PAY{n:09d}"
                    ak.add("21_ben_pension_ledger_FY2025-26.csv", dup[0], rec["scheme_code"], "double-payment", f"Second payment to {rec['pension_id']} for {row[3]}")
                    yield dup

    path = os.path.join(w.out, "21_ben_pension_ledger_FY2025-26.csv")
    cnt = 0
    with open(path, "w", newline="", encoding="utf-8") as f:
        cw = csv.writer(f)
        cw.writerow(led_fields)
        for row in ledger_rows():
            cw.writerow(row)
            cnt += 1
    w.counts["21_ben_pension_ledger_FY2025-26.csv"] = cnt

    # ---------------- ration cards (household level)
    rc_fields = ["card_id", "card_type", "head_token", "members", "district", "block_or_ulb", "unit_id", "area_type",
                 "gp_or_ward_synthetic", "fps_code_synthetic", "issue_date", "status", "status_date",
                 "ekyc_members_done", "ekyc_status", "onorc_portability_used", "is_simulated"]
    sizes, sw = [1, 2, 3, 4, 5, 6, 7, 8, 9], [8, 14, 20, 24, 16, 9, 5, 3, 1]
    cards = []
    for kind, u, uid, uname, area, dist in units:
        nfps = 0
        for code in ("FSC01", "FSC02"):
            tr = true_idx.get((code, kind, uid, 9))
            persons = tr["a"] if tr and tr["a"] else 0
            recon.append((code, uid, uname, "Persons on active cards on 31 Mar 2026", persons))
            nfps = max(nfps, 1)
            left = persons
            fps_n = max(1, persons // 1500)
            while left > 0:
                m = min(left, rng.choices(sizes, sw)[0])
                left -= m
                ctype = "SFSS" if code == "FSC02" else ("AAY" if rng.random() < 0.12 else "PHH")
                start = date(2018, 10, 2) if code == "FSC02" else date(2015, 11, 16)
                done = m if rng.random() < 0.93 else rng.randint(0, m - 1) if m > 1 else 0
                cards.append(dict(card_id=f"RC-{dist[:3].upper()}-{len(cards) + 1:08d}", card_type=ctype,
                                  head_token=token(rng, "H"), members=m, district=dist, block_or_ulb=uname, unit_id=uid,
                                  area_type=area, gp_or_ward_synthetic=area_code(kind, uid),
                                  fps_code_synthetic=f"FPS-{uid}-{rng.randint(1, fps_n):03d}",
                                  issue_date=rand_date(rng, start, date(2026, 3, 31)).isoformat(), status="Active",
                                  status_date="", ekyc_members_done=done,
                                  ekyc_status="Complete" if done == m else ("Partial" if done > 0 else "Not done"),
                                  onorc_portability_used="Y" if rng.random() < 0.04 else "N", is_simulated="TRUE"))
            # cancelled cards (not counted)
            for _ in range(int(persons / 4.3 * 0.05)):
                cards.append(dict(card_id=f"RC-{dist[:3].upper()}-{len(cards) + 1:08d}",
                                  card_type="SFSS" if code == "FSC02" else "PHH", head_token=token(rng, "H"),
                                  members=rng.choices(sizes, sw)[0], district=dist, block_or_ulb=uname, unit_id=uid,
                                  area_type=area, gp_or_ward_synthetic=area_code(kind, uid),
                                  fps_code_synthetic=f"FPS-{uid}-{rng.randint(1, fps_n):03d}",
                                  issue_date=rand_date(rng, date(2016, 1, 1), date(2024, 3, 31)).isoformat(),
                                  status=rng.choices(["Cancelled - ineligible (e-KYC drive)", "Cancelled - death", "Surrendered"], [0.75, 0.2, 0.05])[0],
                                  status_date=rand_date(rng, date(2024, 8, 1), date(2026, 3, 31)).isoformat(),
                                  ekyc_members_done=0, ekyc_status="Not done", onorc_portability_used="N", is_simulated="TRUE"))
    F = "22_ben_ration_card_register.csv"
    active = [c for c in cards if c["status"] == "Active"]
    for c in active:
        x = rng.random()
        if x < 0.002:
            o = rng.choice(active)
            if o is not c:
                c["head_token"] = o["head_token"]
                ak.add(F, c["card_id"], "FSC01", "same-head-two-active-cards", f"Same head of household as {o['card_id']}")
        elif x < 0.004 and c["card_type"] == "SFSS":
            c["issue_date"] = rand_date(rng, date(2017, 1, 1), date(2018, 9, 30)).isoformat()
            ak.add(F, c["card_id"], "FSC02", "date-before-scheme-launch", "SFSS card issued before the scheme launched on 2 Oct 2018")
        elif x < 0.005 and c["members"] > 1:
            c["ekyc_members_done"] = c["members"] + rng.randint(1, 2)
            ak.add(F, c["card_id"], "FSC01", "ekyc-exceeds-members", "e-KYC count higher than members on the card")
    w.write("22_ben_ration_card_register.csv", rc_fields, cards)

    # ---------------- JSY
    jsy_fields = ["jsy_id", "mother_token", "financial_year", "district", "block_or_ulb", "unit_id", "area_type",
                  "facility_type", "delivery_date", "anc_visits", "payment_status", "payment_date", "is_simulated"]
    jsy = []
    for kind, u, uid, uname, area, dist in units:
        for y in (8, 9):
            tr = true_idx.get(("HFW01", kind, uid, y))
            n_paid = tr["a"] if tr and tr["a"] else 0
            recon.append(("HFW01", uid, uname, f"JSY paid, FY {S.FYS[y]}", n_paid))
            n_all = n_paid + int(n_paid * 0.06)
            for i in range(n_all):
                dd = rand_date(rng, fy_start(y), fy_end(y))
                if i < n_paid:
                    st, pdt = "Paid", (dd + timedelta(days=rng.randint(7, 60))).isoformat()
                else:
                    st, pdt = rng.choice(["Pending", "Pending", "Rejected"]), ""
                rec = dict(jsy_id=f"JSY-{dist[:3].upper()}-{len(jsy) + 1:07d}", mother_token=token(rng, "M"),
                           financial_year=S.FYS[y], district=dist, block_or_ulb=uname, unit_id=uid, area_type=area,
                           facility_type="Government" if rng.random() < 0.92 else "Accredited private",
                           delivery_date=dd.isoformat(), anc_visits=rng.choices([0, 1, 2, 3, 4], [3, 7, 15, 25, 50])[0],
                           payment_status=st, payment_date=pdt, is_simulated="TRUE")
                x = rng.random()
                F = "23_ben_jsy_register.csv"
                if st == "Paid" and x < 0.002:
                    rec["payment_date"] = (dd - timedelta(days=rng.randint(3, 30))).isoformat()
                    ak.add(F, rec["jsy_id"], "HFW01", "payment-before-delivery", "Payment date earlier than delivery date")
                elif x < 0.005:
                    rec["facility_type"] = ""
                    ak.add(F, rec["jsy_id"], "HFW01", "blank-mandatory-field", "Facility type blank")
                jsy.append(rec)
                if st == "Paid" and rng.random() < 0.001:
                    d2 = dict(rec)
                    d2["jsy_id"] = f"JSY-{dist[:3].upper()}-{len(jsy) + 1:07d}"
                    jsy.append(d2)
                    ak.add(F, d2["jsy_id"], "HFW01", "duplicate-beneficiary", f"Same mother and delivery as {rec['jsy_id']}")
    w.write("23_ben_jsy_register.csv", jsy_fields, jsy)

    # ---------------- PMAY-U
    pm_fields = ["house_id", "beneficiary_token", "district", "ulb", "unit_id", "scheme_version", "vertical",
                 "sanction_date", "stage", "completion_date", "geotagged", "installments_released", "is_simulated"]
    houses = []
    for kind, u, uid, uname, area, dist in units:
        if kind != "ulb":
            continue
        series = [true_idx.get(("HUD01", "ulb", uid, y)) for y in range(NY)]
        if not all(series):
            continue
        Sx = [s["t"] for s in series]
        Cx = [s["a"] for s in series]
        recon.append(("HUD01", uid, uname, "Houses sanctioned, cumulative to 31 Mar 2026", Sx[9]))
        recon.append(("HUD01", uid, uname, "Houses completed, cumulative to 31 Mar 2026", Cx[9]))
        hs = []
        prev = 0
        for y in range(NY):
            for _ in range(max(0, Sx[y] - prev)):
                sd = rand_date(rng, fy_start(y), fy_end(y))
                v2 = y >= 9
                hs.append(dict(house_id="", beneficiary_token=token(rng, "B"), district=dist, ulb=uname, unit_id=uid,
                               scheme_version="PMAY-U 2.0" if v2 else "PMAY-U",
                               vertical=(rng.choices(["BLC", "AHP", "ARH", "ISS"], [70, 15, 5, 10])[0] if v2 else
                                         rng.choices(["BLC", "AHP", "ISSR", "CLSS"], [80, 12, 3, 5])[0]),
                               sanction_date=sd, stage="Sanctioned", completion_date="", geotagged="N",
                               installments_released=0, is_simulated="TRUE"))
            prev = max(prev, Sx[y])
        hs.sort(key=lambda h: h["sanction_date"])
        prevc = 0
        for y in range(NY):
            need = max(0, Cx[y] - prevc)
            pool = [h for h in hs if not h["completion_date"] and h["sanction_date"] <= fy_end(y) - timedelta(days=150)]
            for h in pool[:need]:
                h["completion_date"] = rand_date(rng, max(fy_start(y), h["sanction_date"] + timedelta(days=150)), fy_end(y))
                h["stage"], h["geotagged"], h["installments_released"] = "Completed", "Y", 3
            prevc = max(prevc, Cx[y])
        for h in hs:
            if h["stage"] != "Completed":
                h["stage"] = rng.choices(["Sanctioned", "Foundation", "Lintel", "Roof"], [20, 25, 30, 25])[0]
                h["installments_released"] = {"Sanctioned": 0, "Foundation": 1, "Lintel": 2, "Roof": 2}[h["stage"]]
                h["geotagged"] = "Y" if h["stage"] != "Sanctioned" else "N"
            h["house_id"] = f"PMAYU-{dist[:3].upper()}-{len(houses) + 1:06d}"
            h["sanction_date"] = h["sanction_date"].isoformat()
            if h["completion_date"]:
                h["completion_date"] = h["completion_date"].isoformat()
            x = rng.random()
            F = "24_ben_pmayu_register.csv"
            if h["stage"] == "Completed" and x < 0.004:
                h["completion_date"] = ""
                ak.add(F, h["house_id"], "HUD01", "completed-without-date", "Stage Completed but no completion date")
            elif h["scheme_version"] == "PMAY-U 2.0" and x < 0.03:
                h["vertical"] = "CLSS"
                ak.add(F, h["house_id"], "HUD01", "invalid-code-for-version", "CLSS is a PMAY-U (1.0) vertical, not a PMAY-U 2.0 vertical")
            houses.append(h)
    w.write("24_ben_pmayu_register.csv", pm_fields, houses)
    w.write("25_reconciliation_register_vs_true.csv", ["scheme_code", "unit_id", "unit_name", "measure", "value_in_register"],
            [dict(scheme_code=a, unit_id=b, unit_name=c, measure=d, value_in_register=e) for a, b, c, d, e in recon])
    return pens, cards, jsy, houses


# --------------------------------------------------------------------------- main
def main():
    args = parse_args()
    rng = random.Random(args.seed)
    w = Writer(args.out)
    ak = AnswerKey()
    districts, dmap, subs, blocks, ulbs, circles = build_geo(rng)
    world = World(rng, districts, dmap, subs, blocks, ulbs, circles)
    for d in districts:
        dn = d["district_name"]
        d["n_subdivisions_in_extract"] = sum(1 for s in subs if s["district_name"] == dn)
        d["n_blocks"] = sum(1 for b in blocks if b["district_name"] == dn)
        d["n_ulbs_active_2026_03_31"] = sum(1 for u in ulbs if u["district_name"] == dn and not u["valid_to"])
        d["sim_population_2016"] = int(world.dist_pop(dn, 0))
    w.write("01_dim_district.csv", ["district_id", "district_name", "portal_alias", "n_subdivisions_in_extract", "n_blocks",
                                    "n_ulbs_active_2026_03_31", "sim_population_2016", "lgd_code", "source"], districts)
    w.write("02_dim_subdivision.csv", ["subdivision_id", "subdivision_name", "district_id", "district_name",
                                       "mapping_confidence", "lgd_code", "source"], subs)
    w.write("03_dim_block.csv", ["block_id", "block_name", "block_name_in_source", "subdivision_id", "subdivision_name",
                                 "district_id", "district_name", "sim_population_2016", "sim_vulnerability_index",
                                 "lgd_code", "note"], blocks)
    w.write("04_dim_ulb.csv", ["ulb_id", "ulb_name", "ulb_type", "district_id", "district_name", "subdivision_id",
                               "subdivision_name", "valid_from", "valid_to", "successor_ulb_id", "parent_block_id",
                               "water_operator_illustrative", "sim_population_2016", "sim_vulnerability_index",
                               "lgd_code", "source", "note"], ulbs)
    alias_rows = []
    for al, canon, src in G.DISTRICT_ALIASES:
        alias_rows.append(dict(entity_type="District", alias=al, canonical_id=dmap[canon]["district_id"], canonical_name=canon, alias_source=src))
    uby = {u["ulb_name"]: u for u in ulbs}
    for a, b in G.ULB_ALIASES:
        u = uby.get(a)
        if u:
            alias_rows.append(dict(entity_type="ULB", alias=b, canonical_id=u["ulb_id"], canonical_name=a,
                                   alias_source="Wikipedia, List of urban local bodies in Odisha"))
    cby = {c["circle_name"]: c for c in circles}
    for a, b in G.CIRCLE_ALIASES:
        alias_rows.append(dict(entity_type="Electrical circle", alias=b, canonical_id=cby[a]["circle_id"], canonical_name=a,
                               alias_source="Spelling in Tata Power release vs common spelling"))
    for p, d in G.TOURIST_PLACES:
        alias_rows.append(dict(entity_type="Tourist centre", alias=p, canonical_id=dmap[d]["district_id"], canonical_name=d,
                               alias_source="Place name used instead of district (maps to district, not an alias of it)"))
    w.write("05_geo_alias.csv", ["entity_type", "alias", "canonical_id", "canonical_name", "alias_source"], alias_rows)
    sch_rows = [dict(scheme_code=s["code"], department=S.DEPARTMENTS[s["dept"]], current_name=s["name"],
                     scheme_type=s["type"], geo_grain=s["grain"], unit=s["unit"], value_type=s["vtype"],
                     target_measure=s["tmeasure"], achieved_measure=s["ameasure"],
                     status_as_of_2026_11_28=s["status"], verification_status=s["verify"], key_facts=s["facts"],
                     sources=s["sources"]) for s in S.SCHEMES]
    w.write("06_dim_scheme.csv", list(sch_rows[0].keys()), sch_rows)
    ver = []
    for s in S.SCHEMES:
        for y in range(NY):
            name, status, months, note = S.lineage(s["code"], y)
            ver.append(dict(scheme_code=s["code"], financial_year=S.FYS[y], fy_start=fy_start(y).isoformat(),
                            fy_end=fy_end(y).isoformat(), scheme_name_as_reported=name, status_in_period=status,
                            months_covered=months, note=note))
    w.write("07_scheme_version.csv", list(ver[0].keys()), ver)
    ents = []
    for pred, succ, take, names in G.DISCOMS:
        ents.append(dict(entity=pred, entity_type="DISCOM", valid_from="1999 (approx.)",
                         valid_to=(date.fromisoformat(take) - timedelta(days=1)).isoformat(), successor=succ,
                         source="Tata Power press releases / trade press"))
        ents.append(dict(entity=succ, entity_type="DISCOM (Tata Power 51% : GoO 49%)", valid_from=take, valid_to="",
                         successor="", source="Tata Power press releases / trade press"))
    ents += [dict(entity="PHEO", entity_type="Urban water operator", valid_from="", valid_to="", successor="",
                  source="H&UD Activity Report 2025-26: 86 of 115 ULBs"),
             dict(entity="WATCO", entity_type="Urban water operator", valid_from="", valid_to="", successor="",
                  source="H&UD Activity Report 2025-26: 29 of 115 ULBs")]
    w.write("08_reporting_entity.csv", list(ents[0].keys()), ents)
    br = []
    for c in circles:
        for dn, wt in G.CIRCLE_DISTRICTS[c["circle_name"]]:
            br.append(dict(circle_id=c["circle_id"], circle_name=c["circle_name"], predecessor_discom=c["predecessor_discom"],
                           successor_discom=c["successor_discom"], takeover_date=c["takeover_date"],
                           district_id=dmap[dn]["district_id"], district_name=dn, allocation_weight=wt,
                           note="ILLUSTRATIVE mapping for practice - not official DISCOM boundaries"))
    w.write("09_bridge_circle_district.csv", list(br[0].keys()), br)

    recs = gen_true(world)
    rep = build_reported(world, recs, ak)
    w.write("10_fact_local_annual.csv", FIELDS10, rep)
    dr = build_district_returns(world, recs, ak)
    w.write("11_fact_district_return.csv", list(dr[0].keys()), dr)
    pilots = [d["district_name"] for d in districts] if args.pilot.upper() == "ALL" else [p.strip() for p in args.pilot.split(",") if p.strip()]
    for p in pilots:
        assert p in dmap, f"Unknown district {p}"
    build_registers(world, recs, set(pilots), ak, w, args.ledger_months)
    w.write("90_answer_key.csv", ["file", "record_key", "scheme_code", "issue_type", "detail"], ak.rows)
    # truth for checking (unit level, pre-issue)
    bm = {b["block_id"]: b for b in blocks}
    um = {u["ulb_id"]: u for u in ulbs}
    cm = {c["circle_id"]: c for c in circles}
    dm = {d["district_id"]: d for d in districts}

    def uname(r):
        return (bm[r["uid"]]["block_name"] if r["kind"] == "block" else um[r["uid"]]["ulb_name"] if r["kind"] == "ulb"
                else cm[r["uid"]]["circle_name"] if r["kind"] == "circle" else dm[r["uid"]]["district_name"])
    w.write("91_truth_local_annual.csv", ["scheme_code", "unit_kind", "unit_id", "unit_name", "financial_year", "months_covered",
                                         "target_value", "achieved_value"],
            [dict(scheme_code=r["code"], unit_kind=r["kind"], unit_id=r["uid"], unit_name=uname(r),
                  financial_year=S.FYS[r["y"]], months_covered=r["months"],
                  target_value="" if r["t"] is None else r["t"], achieved_value="" if r["a"] is None else r["a"]) for r in recs])
    with open(os.path.join(args.out, "_row_counts.txt"), "w") as f:
        for k, v in sorted(w.counts.items()):
            f.write(f"{k}\t{v}\n")
    for k, v in sorted(w.counts.items()):
        print(f"{v:>10,}  {k}")


def parse_args():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default="out")
    ap.add_argument("--seed", type=int, default=20261128)
    ap.add_argument("--pilot", default="Koraput", help="District(s) for beneficiary registers, comma-separated, or ALL")
    ap.add_argument("--ledger-months", type=int, default=12, help="Months of FY 2025-26 in the payment ledger (1-12)")
    return ap.parse_args()


if __name__ == "__main__":
    main()
