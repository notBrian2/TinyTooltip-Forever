import os,re,sys
import lupa.lua51 as lupa
HERE=os.path.dirname(os.path.abspath(__file__)); ADDON=sys.argv[1]; res=[]
def check(n,ok,d=""):
    res.append(bool(ok)); print(("PASS " if ok else "FAIL ")+n+("" if ok else "  -> "+str(d)))
def boot(pre="",locale="enUS",saved="",options=True):
    L=lupa.LuaRuntime(unpack_returned_tuples=True,encoding="utf-8")
    L.execute('LOCALE="%s"'%locale); L.execute(open(HERE+"/mock.lua",encoding="utf-8").read()); L.execute("NS={}")
    toc=[l.strip().replace("\\","/") for l in open(ADDON+"/TinyTooltip.toc",encoding="utf-8") if l.strip() and not l.startswith("#")]
    files=[]
    for t in toc:
        if t=="libs/lib.xml": files+=["libs/LibStub/LibStub.lua","libs/LibEvent.lua","libs/LibSchedule.lua","libs/LibJSON.lua","libs/LibDropdown.lua"]
        elif t=="locales/locales.xml": files+=["locales/%s.lua"%x for x in("enUS","ruRU","zhCN","zhTW")]
        elif t.endswith(".lua"): files.append(t)
    for f in files:
        L.eval('function(p) return LOADFILE(p,"TinyTooltip",NS) end')(ADDON+"/"+f)
    L.execute(saved)
    L.execute('LibStub:GetLibrary("LibEvent.7000"):event("VARIABLES_LOADED")')
    L.execute(pre)
    return L
UN='''
UNITS.player={name="Me",class="WARRIOR",player=true,guid="P1",faction="Alliance"}
function BG(o) UNITS.mouseover={name="Enemy",class="MAGE",player=true,guid="P2",faction="Horde",reaction=2,hidden=true} if o then UNITS.mouseover.pvpname=true end end
function MOB() RESTRICTEDMAP=true UNITS.mouseover={name="Boss",class="WARRIOR",guid="C1",reaction=2,hidden=true} end
function NORMAL() UNITS.mouseover={name="Friend",class="ROGUE",player=true,guid="P3",faction="Alliance"} UNITS.mouseovertarget=nil end
'''
S='GameTooltip.style'
def col(L,e): 
    t=L.eval(e); return tuple(round(t[i],2) for i in(1,2,3)) if t else None
def run(name,fn):
    try: fn()
    except Exception as e: check(name+" ran without error",False,str(e)[:600])
def noerr(L): return L.eval('table.concat(PRINTS,"|").."#"..table.concat(ERRORS,"|")')=="#"
def pr(L): return L.eval('table.concat(PRINTS,"|").."#"..table.concat(ERRORS,"|")')
MAGE=(.25,.78,.92)
def bg():
    for nm,b,nt in(("BG enemy","false","false"),("BG enemy, readable name","true","false"),("BG enemy, no unit token","false","true")):
        L=boot(UN+"BG(%s) NILTOKEN=%s HOVER('mouseover')"%(b,nt))
        check(nm+": name class colour",col(L,"GameTooltipTextLeft1.color")==MAGE,col(L,"GameTooltipTextLeft1.color"))
        check(nm+": border class colour",col(L,S+".BackdropBorderColor")==MAGE,col(L,S+".BackdropBorderColor"))
        check(nm+": Blizzard text kept, no errors",L.eval("LINES()").startswith("Enemy* / Level 10* / Mage*") and noerr(L),(L.eval("LINES()"),pr(L)))
        L.execute("GameTooltipStatusBar._scripts.OnValueChanged(GameTooltipStatusBar,SECRET(.5))")
        check(nm+": health bar class colour",col(L,"GameTooltipStatusBar.bar")==MAGE)
def inst():
    L=boot(UN+"MOB() UNITS.mouseovertarget={name='Tank',class='WARRIOR',player=true,guid='P9',hidden=true} HOVER('mouseover')")
    check("dungeon mob: reaction border",col(L,S+".BackdropBorderColor")==(.2,.5,.1),col(L,S+".BackdropBorderColor"))
    check("dungeon mob: hidden target line",L.eval("LINES()").endswith("Target:|r Tank*") and noerr(L),(L.eval("LINES()"),pr(L)))
    n=L.eval("GameTooltip.n"); L.execute("for i=1,5 do TICK() end")
    check("target line not duplicated by the timer",L.eval("GameTooltip.n")==n,L.eval("LINES()"))
    L.execute("UNITS.mouseovertarget=nil TICK() UNITS.mouseovertarget={name='Tank2',class='MAGE',player=true,guid='P9',hidden=true} TICK() UNITS.mouseovertarget=nil TICK() TICK()")
    check("target lost and regained: same line, blank at the end",L.eval("GameTooltip.n")==n and L.eval("LINES()").endswith("/ *") and noerr(L),(L.eval("LINES()"),pr(L)))
    L.execute("for i=1,3 do HOVER('mouseover') end"); check("rebuilds are clean",noerr(L),pr(L))
    L=boot(UN+"MOB() UNITS.target=UNITS.mouseover HOVER('target','GetUnit',{'target'})")
    check("boss unit frame styled",col(L,S+".BackdropBorderColor")==(.2,.5,.1) and noerr(L),pr(L))
    L=boot(UN+"NORMAL() UNITS.mouseovertarget={name='Boss',guid='C1',reaction=2,hidden=true} HOVER('mouseover') TICK()")
    check("teammate targeting a hidden boss",L.eval("LINES()").count("Target:")==1 and "Boss" in L.eval("LINES()") and noerr(L),(L.eval("LINES()"),pr(L)))
def after():
    base=boot(UN+"NORMAL() UNITS.mouseovertarget={name='Pal',class='MAGE',player=true,guid='P7'} HOVER('mouseover') TICK()")
    L=boot(UN+"MOB() UNITS.mouseovertarget={name='Tank',class='WARRIOR',player=true,guid='P9',hidden=true} HOVER('mouseover') TICK() GameTooltip:Hide() RESTRICTEDMAP=false NORMAL() UNITS.mouseovertarget={name='Pal',class='MAGE',player=true,guid='P7'} HOVER('mouseover') TICK()")
    check("normal tooltip after a hidden one is identical",L.eval("LINES()")==base.eval("LINES()") and noerr(L),(L.eval("LINES()"),base.eval("LINES()"),pr(L)))
    print("   ",base.eval("LINES()"))
    L=boot(UN+"BG() HOVER('mouseover') GameTooltip:Hide() NORMAL() HOVER('mouseover')")
    check("border colour correct after a hidden one",col(L,S+".BackdropBorderColor")==(1,.96,.41),col(L,S+".BackdropBorderColor"))
    L.execute("LibStub:GetLibrary('LibEvent.7000'):trigger('TINYTOOLTIP_GENERAL_INIT')"); check("settings re-applied after a hidden one",noerr(L),pr(L))
def off():
    L=boot(UN+"TinyTooltip.db.general.restrictedTooltips=false MOB() UNITS.mouseovertarget={name='T',class='MAGE',player=true,guid='P9',hidden=true} HOVER('mouseover') TICK()")
    check("option off: untouched as in 1.1.4",L.eval("LINES()")=="Boss* / Level 10* / Beast*" and col(L,S+".BackdropBorderColor")==(.6,.6,.6) and noerr(L),(L.eval("LINES()"),pr(L)))
    L=boot(UN+"C_ClassColor.GetClassColor=function() error('blocked') end BG() for i=1,4 do HOVER('mouseover') end")
    check("a blocked API: one chat line, tooltip survives",L.eval("#PRINTS")==1 and L.eval("LINES()").startswith("Enemy*"),pr(L)); print("   ",pr(L))
    L=boot(UN+"TinyTooltip.db.unit.player.grayForDead=true BG() UNITS.mouseover.dead=true HOVER('mouseover')")
    check("dead enemy gray",col(L,"GameTooltipTextLeft1.color")==(.7,.7,.7) and noerr(L),pr(L))
    L=boot(UN+"for _,k in ipairs{'class','level','reaction','selection','faction','itemQuality','default','ff0000'} do TinyTooltip.db.unit.player.coloredBorder=k TinyTooltip.db.unit.player.background.colorfunc=k BG() HOVER('mouseover') end")
    check("every border/background colour option",noerr(L),pr(L))
    L=boot(UN+"SlashCmdList.TinyTooltip('debug') BG() HOVER('mouseover') RUNTIMERS()")
    check("/tt debug prints hidden units","hides this unit" in pr(L) and "<secret>" in pr(L),pr(L)[:300])
def ids():
    I="GameTooltip:Process(0,'GetBagItem',nil,{lines={'Sword'}})"
    for nm,s,exp in(("default shows ID","",1),("never, no key","TinyTooltip.db.general.neverShowIds=true",0),("never, SHIFT held","TinyTooltip.db.general.neverShowIds=true SHIFT=true",0),("never + always off + SHIFT","TinyTooltip.db.general.neverShowIds=true TinyTooltip.db.general.alwaysShowIdInfo=false SHIFT=true",0),("always off, no key","TinyTooltip.db.general.alwaysShowIdInfo=false",0),("always off, SHIFT","TinyTooltip.db.general.alwaysShowIdInfo=false SHIFT=true",1)):
        L=boot(UN+s+" "+I); check("IDs: "+nm,L.eval("LINES()").count("123")==exp,L.eval("LINES()"))
def notice():
    fire="for _,f in ipairs(FRAMES) do if f._events and f._events.%s and f._scripts.OnEvent then f._scripts.OnEvent(f,'%s') end end "
    ent=fire%(("PLAYER_ENTERING_WORLD",)*2)+"RUNTIMERS() "
    L=boot(UN+ent)
    check("notice shows on first login",L.eval("TinyTooltipNotice~=nil and TinyTooltipNotice._shown"))
    check("not marked seen until closed",L.eval("BigTipDB.notice115")is None)
    L.execute("TinyTooltipNotice.ok._scripts.OnClick()"); check("OK closes and remembers",L.eval("BigTipDB.notice115==true and not TinyTooltipNotice._shown"))
    L=boot(UN+ent,saved="BigTipDB={notice115=true}"); check("not shown again",L.eval("TinyTooltipNotice==nil"))
    L=boot(UN+ent,saved="BigTipDB={notice115=true} SlashCmdList.TinyTooltip('reset')"); check("not shown again after /tt reset",L.eval("TinyTooltipNotice==nil"))
    L=boot(UN+"COMBAT=true "+ent); a=L.eval("TinyTooltipNotice==nil"); L.execute("COMBAT=false "+fire%(("PLAYER_REGEN_ENABLED",)*2)); check("in combat: waits for the fight to end",a and L.eval("TinyTooltipNotice~=nil"))
    L=boot(UN+ent); L.execute("TinyTooltipNotice.settings._scripts.OnClick()"); check("Settings button opens settings and remembers",L.eval("OPENED==1 and BigTipDB.notice115"))
    for loc in("enUS","ruRU","zhCN","zhTW"):
        L=boot(UN+ent,locale=loc); t=L.eval("TinyTooltipNotice.text.text"); check("notice text "+loc,"CurseForge" in t and "General" in t and len(t)>80,t)
    L=boot(UN)
    k=L.eval("(function() local n=0 for _,f in ipairs(FRAMES) do if rawget(f,'keystring')=='general.neverShowIds' or rawget(f,'keystring')=='general.restrictedTooltips' then n=n+1 end end return n end)()")
    check("both checkboxes built, no page errors",k==2 and noerr(L),(k,pr(L)))
for n,f in list(dict(bg=bg,inst=inst,after=after,off=off,ids=ids,notice=notice).items()): run(n,f)
print("%d/%d passed"%(sum(res),len(res)))
