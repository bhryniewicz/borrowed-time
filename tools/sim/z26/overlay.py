"""Nakladka Daniny (post-hoc) na prawdziwy przebieg życia z dziennika. Danina NIE istnieje w grze – to rachunek na dochodzie z symulacji."""
import bisect, math
def r5(x): return max(5, int(5*round(x/5.0)))
def years_at(L, t):
    y=0.0
    for tt,yy in L["yrs_series"]:
        if tt<=t: y=yy
        else: break
    return y
def bal_at(L, cur, t):
    v=0
    for tt,c,tot in L["bal"]:
        if tt>t: break
        if c==cur: v=tot
    return v
def sand_at(L,t):
    v=None
    for tt,s in L["sand_series"]:
        if tt>t: break
        v=s
    return v
def overlay(L, rule):
    """rule: dict(interval0, step_s, per_years, min_s, mode('income'|'fixed'), income_s, growth, base, souls_ratio, pen1, pen2, tribute_years)"""
    end = L["len_s"] or 0
    ib, is_ = L["ib"], L["is"]
    cum_b = cum_s = 0.0; paid_b = paid_s = 0.0
    T = rule["interval0"]; k = 0; out=[]; prev_unpaid=False; extra_years=0.0
    last=0; base0=0
    def inc(a,b0,b1): return sum(a.get(i,0) for i in range(int(b0),int(b1)))
    while T <= end:
        y = years_at(L,T) + (extra_years if rule.get("years_into_interval",True) else 0)
        rb = inc(ib,T-60,T)/60.0; rs = inc(is_,T-60,T)/60.0
        sr = rule.get("souls_ratio",0.6)
        if rule["mode"]=="income":
            secs = min(rule.get("income_cap_s",1e9), rule["income_s"] + rule.get("income_step_s",0)*k)
            X = r5(secs*(rb + rs/sr) * rule["growth"]**k)
        elif rule["mode"]=="first":
            if k==0: base0 = rule["income_s"]*(rb + rs/sr)
            X = r5(base0 * rule["growth"]**k)
        else:
            X = r5(rule["base"]*rule["growth"]**k)
        Y = r5(sr*X)
        I_prev = T - last
        inc_int_eq = inc(ib,last,T) + inc(is_,last,T)/sr   # dochod w przedziale (ekw. Krwi)
        cum_eq = inc(ib,0,T) + inc(is_,0,T)/sr
        paid_eq = paid_b + paid_s/sr
        # (a) z faktycznego stanu bota (bez zmian zakupow) – pomniejszony o wczesniejsze daniny
        bb = bal_at(L,"blood",T) - paid_b; bs = bal_at(L,"souls",T) - paid_s
        can_a = bb>=X or bs>=Y
        # (b) gracz stawia Danine przed zakupami: skumulowany dochod - zaplacone >= kwota
        can_b = cum_eq - paid_eq >= X
        if can_b:
            # placi waluta, ktorej ma wiecej w stosunku do kwoty
            if bal_at(L,"blood",T)-paid_b >= X or (inc(ib,0,T)-paid_b) >= X and (inc(is_,0,T)-paid_s) < Y: paid_b += X
            else: paid_s += Y
            extra_years += rule.get("tribute_years",2); pen=0; prev_unpaid=False
        else:
            pen = rule["pen2"] if prev_unpaid else rule["pen1"]; prev_unpaid=True
        out.append({"k":k,"T":T,"X":X,"Y":Y,"years":y,"share_int":X/max(1e-9,inc_int_eq),"can_a":can_a,"can_b":can_b,"pen":pen,"I":I_prev})
        last=T; k+=1
        step = max(rule["min_s"], rule["interval0"] - rule["step_s"]*int(y//rule["per_years"]))
        T += step
    return out
PLAN = dict(interval0=90, step_s=5, per_years=10, min_s=60, mode="income", income_s=45, growth=1.15, souls_ratio=0.6, pen1=20, pen2=40, tribute_years=2)
