import csv, collections, sys
O = sys.argv[1] if len(sys.argv) > 1 else "out"
rd = lambda f: list(csv.DictReader(open(f"{O}/{f}", encoding="utf-8")))
truth = rd("91_truth_local_annual.csv")
T = {(r["scheme_code"], r["unit_id"], r["financial_year"]): r for r in truth}
ok = True
def chk(cond, msg):
    global ok
    if not cond:
        ok = False; print("FAIL:", msg)
# 1 register reconciliation
pen = collections.Counter((r["scheme_code"], r["unit_id"]) for r in rd("20_ben_pension_register.csv") if r["status"] == "Active")
for (sc, uid), n in pen.items():
    chk(int(T[(sc, uid, "2025-26")]["achieved_value"]) == n, f"pension {sc} {uid}")
rc = collections.Counter()
for r in rd("22_ben_ration_card_register.csv"):
    if r["status"] == "Active":
        rc[("FSC02" if r["card_type"] == "SFSS" else "FSC01", r["unit_id"])] += int(r["members"])
for (sc, uid), n in rc.items():
    chk(int(T[(sc, uid, "2025-26")]["achieved_value"]) == n, f"ration {sc} {uid} {n}")
js = collections.Counter((r["unit_id"], r["financial_year"]) for r in rd("23_ben_jsy_register.csv") if r["payment_status"] == "Paid")
# duplicates planted add extra Paid rows; compare allowing the planted duplicates
dups = collections.Counter()
for r in rd("90_answer_key.csv"):
    if r["issue_type"] == "duplicate-beneficiary":
        dups[r["record_key"]] += 1
jr = {r["jsy_id"]: r for r in rd("23_ben_jsy_register.csv")}
dupc = collections.Counter((jr[k]["unit_id"], jr[k]["financial_year"]) for k in dups)
for (uid, fy), n in js.items():
    chk(int(T[("HFW01", uid, fy)]["achieved_value"]) == n - dupc[(uid, fy)], f"jsy {uid} {fy}")
pm = rd("24_ben_pmayu_register.csv")
for uid in {r["unit_id"] for r in pm}:
    for i, fy in enumerate(["2016-17","2017-18","2018-19","2019-20","2020-21","2021-22","2022-23","2023-24","2024-25","2025-26"]):
        end = f"{2017+i}-03-31"
        s = sum(1 for r in pm if r["unit_id"] == uid and r["sanction_date"] <= end)
        c = sum(1 for r in pm if r["unit_id"] == uid and r["stage"] == "Completed" and (r["completion_date"] == "" or r["completion_date"] <= end))
        t = T[("HUD01", uid, fy)]
        chk(int(t["target_value"]) == s, f"pmay S {uid} {fy} {s} vs {t['target_value']}")
        # completed-without-date planted rows counted as completed at all years -> allow small diff
        planted = sum(1 for r in pm if r["unit_id"] == uid and r["stage"] == "Completed" and r["completion_date"] == "")
        chk(0 <= c - int(t["achieved_value"]) <= planted, f"pmay C {uid} {fy} {c} vs {t['achieved_value']}")
# 2 stock monotonic in truth
ser = collections.defaultdict(list)
for r in truth:
    ser[(r["scheme_code"], r["unit_id"])].append(r)
for sc in ("HUD01", "HUD03", "ENE03", "ENE04", "ENE01"):
    for (s, u), rows in ser.items():
        if s != sc: continue
        vals = [int(x["achieved_value"]) for x in rows if x["achieved_value"] != ""]
        if sc in ("HUD03", "ENE01") and any(x["months_covered"] != "12" for x in rows):
            continue
        chk(all(b >= a for a, b in zip(vals, vals[1:])), f"monotone {sc} {u} {vals}")
# 3 not-applicable rows blank in truth
for r in truth:
    if r["months_covered"] == "0":
        chk(r["achieved_value"] == "", f"NA not blank {r}")
    elif r["achieved_value"] != "":
        chk(int(r["achieved_value"]) >= 0, f"negative truth {r}")
# 4 summary
fact = rd("10_fact_local_annual.csv")
print("fact rows", len(fact), "schemes", len({r["scheme_code"] for r in fact}))
print("geo levels", collections.Counter(r["geo_level_as_reported"] for r in fact))
ak = rd("90_answer_key.csv")
print("answer key", len(ak))
for k, v in collections.Counter(r["issue_type"] for r in ak).most_common():
    print(f"  {v:>6} {k}")
nyr = collections.Counter(r["scheme_code"][:3] for r in ak if r["issue_type"] == "not-yet-received")
print("not yet received by dept", nyr)
late = collections.Counter()
for r in fact:
    if r["received_date"] and r["received_date"] > r["due_date"]:
        late[r["department"]] += 1
print("late rows by dept", late)
print("OK" if ok else "FAILURES")
