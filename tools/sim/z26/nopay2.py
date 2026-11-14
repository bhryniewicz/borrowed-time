from evalrule import *
def pens(L, pen1, pen2, from_T=0, interval0=90, step=5, per=10, mn=60, rate=1.0):
    T=interval0; prev=False; out=[]
    while T<=L["len_s"]:
        if T>=from_T:
            out.append((T, pen2 if prev else pen1)); prev=True
        T+=max(mn, interval0-step*int(years_at(L,T)//per))
    return out
def first_order(L, pen1=20, pen2=40, from_T=0, rate=1.0):
    """1. rząd: każda sekunda kary = sekunda życia / rate (rate 0,5 w emulacji = 2 s życia)."""
    P=pens(L,pen1,pen2,from_T); Lp=L["len_s"]
    for _ in range(50):
        s=sum(p for T,p in P if T<=Lp)/rate
        new=L["len_s"]-s
        if abs(new-Lp)<0.5: break
        Lp=new
    return max(0,Lp)
if __name__=="__main__":
    for p1,p2 in [(20,40),(20,20),(15,30),(10,20)]:
        row=[]
        for tag in ['nat_nowe','nat_srednie','nat_pozne']:
            r=[first_order(L,p1,p2)/L["len_s"] for bot in ['bloody','soulful','balanced'] for L in get(tag,bot)]
            row.append(f"{tag}:{med_iqr(r)}")
        print(p1,p2," ".join(row))
