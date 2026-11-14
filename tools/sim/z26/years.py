from grid import *
C=dict(PLAN,growth=1.0,income_s=30)
def yrs_split(L):
    tot=collections.Counter()
    for c in L["years"].values(): tot.update(c)
    return tot
rows=[]
for tag,label in [('nat_nowe','krótkie'),('nat_srednie','nat. średnie'),('nat_pozne','nat. późne'),('ext_srednie','średnie (emul.)'),('ext_pozne','długie (emul.)')]:
    for bot in ['bloody','soulful','balanced']:
        Ls=get(tag,bot); A=[];B2=[];B3=[];act=[];tm=[];ct=[];npaid=[];ln=[]
        for L in Ls:
            sp=yrs_split(L); total=L["years_total"]; time_y=sp.get("time",0); cnt=sp.get("counter:tribute",0)
            o=overlay(L,C); paid=sum(1 for x in o if x["can_b"])
            act.append(total); tm.append(time_y); ct.append(cnt); npaid.append(paid); ln.append(L["len_s"]/60)
            A.append(total-cnt+2*paid); B2.append(total-cnt-time_y+2*paid); B3.append(total-cnt-time_y+3*paid)
        f=lambda xs: f"{q(xs,.5):.0f} [{q(xs,.25):.0f}–{q(xs,.75):.0f}]"
        print(f"{label:16s} {bot:9s} min {f(ln)} | Lata dziś {f(act)} (czas {f(tm)}, Danina-Lada {f(ct)}) | Danin zapł. {f(npaid)} | A {f(A)} | B+2 {f(B2)} | B+3 {f(B3)}")
