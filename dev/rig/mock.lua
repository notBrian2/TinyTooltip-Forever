-- Strict mock: secrets error on any operation tainted code may not do; C APIs reject secrets unless allowed.
local smt = {}
local function bad(op) return function() error("SECRET "..op, 2) end end
for _, k in ipairs{"__index","__newindex","__call","__add","__sub","__mul","__div","__unm","__lt","__le","__len","__mod"} do smt[k]=bad(k) end
smt.__tostring = bad("tostring")
smt.__concat = function(a,b) return SECRET((type(a)=="userdata" and REVEAL(a) or a)..(type(b)=="userdata" and REVEAL(b) or b)) end
local vals = setmetatable({}, {__mode="k"})
local proto = newproxy(true); for k,v in pairs(smt) do getmetatable(proto)[k]=v end
function SECRET(v) if v==nil then return nil end local p=newproxy(proto); vals[p]=v; return p end
function issecretvalue(v) return vals[v]~=nil end
function REVEAL(v) if vals[v]~=nil then return vals[v] end return v end
local function plain(name,...) for i=1,select("#",...) do if issecretvalue((select(i,...))) then error(name..": secret argument not allowed",3) end end end

local Mock; local mmt={}
mmt.__index=function(t,k) local m=Mock(); rawset(t,k,m); return m end
mmt.__call=function() return Mock() end
mmt.__concat=function(a,b) return "mock" end
local zero=function() return 0 end
mmt.__add,mmt.__sub,mmt.__mul,mmt.__div,mmt.__unm=zero,zero,zero,zero,zero
function Mock() return setmetatable({},mmt) end
FRAMES={}
local fmt={} for k,v in pairs(mmt) do fmt[k]=v end
fmt.__index=function(t,k) if type(k)=="string" and k:match("^%u") then local m=Mock(); rawset(t,k,m); return m end end

function MakeText(name)
  local f={_name=name,_shown=true}
  local function set(self,v) if issecretvalue(v) then self.sticky=true end self.text=v end
  f.SetText=function(self,v) set(self,v) end
  f.SetFormattedText=function(self,s,...) local a={...} local sec=false for i=1,select("#",...) do if issecretvalue(a[i]) then sec=true a[i]=REVEAL(a[i]) end end
     local out=string.format(s,unpack(a)); set(self, sec and SECRET(out) or out) end
  f.ClearText=function(self) self.text=nil self.sticky=nil end
  f.GetText=function(self) if self.sticky then return SECRET(self.text and REVEAL(self.text) or "") end return self.text end
  f.SetTextColor=function(self,r,g,b) assert(r~=nil and g~=nil and b~=nil,"nil color") self.color={REVEAL(r),REVEAL(g),REVEAL(b)} end
  f.IsShown=function() return true end
  f.SetFont=function() end; f.GetFont=function() return "font",12,"" end; f.GetWidth=function(self) return 50 end
  f.GetStringHeight=function() return 150 end
  return setmetatable(f,fmt)
end
function CreateFrame(ftype,name,parent,template)
  local f=setmetatable({},fmt)
  f._type,f._parent,f._points,f._scripts,f._shown,f._events,f._template=ftype,parent,{},{},true,{},template
  f._name=name or ("Frame"..#FRAMES)
  f.SetPoint=function(self,p,rel,rp,x,y) if type(rel)=="string" or type(rel)=="number" or rel==nil then rel,rp,x,y=parent,rel,rp,x end table.insert(self._points,{p,rel,rp,x,y}) end
  f.ClearAllPoints=function(self) self._points={} end
  f.GetPoint=function(self) local p=self._points[1] if p then return unpack(p,1,5) end end
  f.SetScript=function(self,s,fn) self._scripts[s]=fn end
  f.GetScript=function(self,s) return self._scripts[s] end
  f.HookScript=function(self,s,fn) local old=self._scripts[s]; self._scripts[s]=old and function(...) old(...); fn(...) end or fn end
  f.HasScript=function(self,s) return s~="OnTooltipSetQuest" end
  f.Show=function(self) local was=self._shown; self._shown=true; if not was and self._scripts.OnShow then self._scripts.OnShow(self) end end
  f.Hide=function(self) local was=self._shown; self._shown=false; if was and self._scripts.OnHide then self._scripts.OnHide(self) end end
  f.IsShown=function(self) return self._shown end
  f.IsForbidden=function() return false end
  f.GetParent=function(self) return self._parent end
  f.GetName=function(self) return self._name end
  f.GetObjectType=function(self) return self._type end
  f.GetWidth=function(self) return self._w or 200 end
  f.GetFacing=function() return 0 end
  f.GetFrameLevel=function() return 1 end
  f.CreateFontString=function() return MakeText("fs") end
  f.RegisterEvent=function(self,e) self._events[e]=true end
  f.UnregisterEvent=function(self,e) self._events[e]=nil end
  f.SetText=function(self,t) self.text=t end
  f.SetHeight=function(self,h) self._h=h end
  f.SetUnit=function(self,u) plain("SetUnit",u); if UNITS[u].hidden then error("RequiresDeclassifiedUnitIdentity") end self.unit=u end
  if template=="BackdropTemplate" then
    f.SetBackdrop=function(self,b) self.backdrop=b end
    f.GetBackdrop=function(self) return CopyTable(self.backdrop or {}) end
    local function mk(n) f["Set"..n]=function(self,r,g,b,a) assert(r~=nil,"nil color") for _,v in ipairs{r,g,b,a} do if issecretvalue(v) then self["st"..n]=true end end self[n]={REVEAL(r),REVEAL(g),REVEAL(b),REVEAL(a or 1)} end
      f["Get"..n]=function(self) local c=self[n] or {0,0,0,1} if self["st"..n] then return SECRET(c[1]),SECRET(c[2]),SECRET(c[3]),SECRET(c[4]) end return unpack(c) end end
    mk("BackdropColor") mk("BackdropBorderColor")
  end
  table.insert(FRAMES,f)
  if name then _G[name]=f end
  return f
end
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
CopyTable=function(t) local c={} for k,v in pairs(t) do c[k]=type(v)=="table" and CopyTable(v) or v end return c end
strsplit=function(sep,s) local o={} for p in string.gmatch(s,"([^"..sep.."]+)") do o[#o+1]=p end return unpack(o) end
strtrim=function(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
strsub,strfind,strupper,strlower,gsub=string.sub,string.find,string.upper,string.lower,string.gsub
format=function(...) return string.format(...) end
tinsert,tremove=table.insert,table.remove
floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
PRINTS={} print=function(...) local o={} for i=1,select("#",...) do o[i]=tostring((select(i,...))) end PRINTS[#PRINTS+1]=table.concat(o," ") end
ERRORS={} geterrorhandler=function() return function(e) ERRORS[#ERRORS+1]=tostring(e) end end
TIMERS={} C_Timer={After=function(_,fn) TIMERS[#TIMERS+1]=fn end}
function RUNTIMERS() local t=TIMERS TIMERS={} for _,f in ipairs(t) do f() end end
hooksecurefunc=function(a,b,c) if c==nil then local old=_G[a]; _G[a]=function(...) local r={old(...)} b(...) return unpack(r) end else local old=a[b]; a[b]=function(...) old(...) c(...) end end end
GetLocale=function() return LOCALE or "enUS" end
GetScreenWidth=function() return 1920 end GetScreenHeight=function() return 1080 end
UIParent=CreateFrame("Frame","UIParent")
SHIFT=false IsShiftKeyDown=function() return SHIFT end IsControlKeyDown=function() return false end IsAltKeyDown=function() return false end
COMBAT=false InCombatLockdown=function() return COMBAT end
LEVEL,TARGET,YOU,PVP,FACTION_HORDE,FACTION_ALLIANCE="Level","Target","You","Player vs. Player","Horde","Alliance"
PVP_ENABLED="PvP" DEAD="Dead" SETTINGS="Settings" OKAY="Okay" AFK="AFK" DND="DND" BOSS="Boss" ELITE="Elite" PLAYER="Player" MALE="Male" FEMALE="Female" GARRISON_MISSION_RARE="Rare" FRIENDS_LIST_OFFLINE="Offline" PLAYER_OFFLINE="Offline"
CUSTOM_CLASS_COLORS=false GetMouseFocus=false SharedTooltip_SetBackdropStyle=false LE_REALM_RELATION_COALESCED=false
GetItemInfo=false EmbeddedItemTooltip_OnTooltipSetItem=false QuestMapLogTitleButton_OnEnter=false HybridScrollFrame_CreateButtons=false InterfaceOptionsFramePanelContainer=false
GetMouseFoci=function() return {} end SetItemRef=function() end
FACTION_BAR_COLORS={} for i=1,8 do FACTION_BAR_COLORS[i]={r=i/10,g=0.5,b=0.1} end
QuestDifficultyColors=setmetatable({},{__index=function() return {r=1,g=1,b=0} end})
NameUtil={FormatUnitNameForDisplay=function(u) return (UnitName(u)) end}
-- units
UNITS={}
local function hid(u,v) if v==nil then return nil end if UNITS[u] and UNITS[u].hidden then return SECRET(v) end return v end
local function U(n,fn) _G[n]=function(u,...) plain(n,u,...) if u==nil then return nil end return fn(UNITS[u] or {},u,...) end end
U("UnitExists",function(x,u) return UNITS[u]~=nil end)
U("UnitName",function(x,u) if x.pvpname then return x.name end return hid(u,x.name) end)
U("UnitClass",function(x,u) return hid(u,x.class),hid(u,x.class) end)
U("UnitRace",function(x,u) return hid(u,"Human"),hid(u,"Human") end)
U("UnitSex",function(x,u) return hid(u,2) end) U("UnitGUID",function(x,u) return hid(u,x.guid) end)
U("UnitPVPName",function(x,u) return hid(u,x.name) end) U("UnitCreatureType",function(x,u) return hid(u,"Beast") end)
U("UnitIsPlayer",function(x) return x.player or false end) U("UnitLevel",function() return 10 end) U("UnitEffectiveLevel",function() return 10 end)
U("UnitReaction",function(x) return x.reaction or 5 end) U("UnitFactionGroup",function(x) return x.faction,x.faction end)
U("UnitClassification",function() return "normal" end) U("UnitGroupRolesAssigned",function(x,u) return hid(u,"NONE") end)
U("UnitIsPVP",function(x,u) return hid(u,true) end) U("UnitIsDeadOrGhost",function(x) return x.dead or false end)
U("UnitIsConnected",function() return true end) U("UnitIsAFK",function() return false end) U("UnitIsDND",function() return false end)
U("UnitIsVisible",function() return true end) U("UnitIsPVPFreeForAll",function() return false end) U("UnitIsQuestBoss",function() return false end)
U("UnitIsOtherPlayersPet",function() return false end) U("UnitSelectionColor",function() return 0.2,0.4,0.6 end)
U("UnitHealthMax",function(x,u) return SECRET(100) end) U("UnitHealth",function() return SECRET(50) end)
U("GetRaidTargetIndex",function() return SECRET(1) end) U("GetGuildInfo",function() return nil end)
U("GetUnitSpeed",function() return 0,0,0,0 end)
UnitIsUnit=function(a,b) plain("UnitIsUnit",a,b) local r=UNITS[a] and UNITS[b] and UNITS[a].guid==UNITS[b].guid or false if RESTRICTEDMAP then return SECRET(r) end return r end
IsInRaid=function() return false end GetNumGroupMembers=function() return 0 end GetRealmName=function() return "R" end
local CC={MAGE={.25,.78,.92},WARRIOR={.78,.61,.43},ROGUE={1,.96,.41}}
GetClassColor=function(c) plain("GetClassColor",c) local x=CC[c] or {1,1,1} return x[1],x[2],x[3],"ffaabbcc" end
C_ClassColor={GetClassColor=function(c) local x=CC[REVEAL(c)] if not x then return end if issecretvalue(c) then return {r=SECRET(x[1]),g=SECRET(x[2]),b=SECRET(x[3])} end return {r=x[1],g=x[2],b=x[3]} end}
GameTooltip_UnitColor=function(u) if UnitIsPVP(u) and issecretvalue(UnitIsPVP(u)) then error("boolean test on secret") end return .5,.5,.5 end
AbbreviateLargeNumbers=function(v) return v end
GameTooltip_SetDefaultAnchor=function() end
Enum={TooltipDataType={Unit=2,Item=0,Spell=1,UnitAura=7},TooltipDataLineType={SellPrice=11}}
POST={} TooltipDataProcessor={AddTooltipPostCall=function(t,f) POST[t]=POST[t] or {} table.insert(POST[t],f) end,AddLinePreCall=function() end}
-- tooltips
local function Tip(name)
  local t=CreateFrame("GameTooltip",name,UIParent) t._shown=false t.n=0
  t.NumLines=function(s) return s.n end
  for i=1,30 do _G[name.."TextLeft"..i]=MakeText(name..i) _G[name.."TextRight"..i]=MakeText(name.."r"..i) end
  t.AddLine=function(s,x,r,g,b) s.n=s.n+1 local l=_G[name.."TextLeft"..s.n] l:SetText(x) l:SetTextColor(r or 1,g or .82,b or 0) end
  t.ClearLines=function(s) for i=1,s.n do local l=_G[name.."TextLeft"..i] if s.blizz and s.blizz[i] then l:ClearText() else l.text=nil end end s.n=0 s.blizz={} if s._scripts.OnTooltipCleared then s._scripts.OnTooltipCleared(s) end end
  t.GetPrimaryTooltipInfo=function(s) return s.info end
  t.GetUnit=function(s) if not s.info or s.info.type~=2 then return end local g=s.info.tooltipData.guid if g==nil then return end
     local tok for k,v in pairs(UNITS) do if v.guid==REVEAL(g) and not k:find("target") then tok=k end end if issecretvalue(g) then return SECRET("x"),(not NILTOKEN) and SECRET(tok) or nil end return "x",tok end
  t.GetItem=function(s) if s.info and s.info.type==0 then return "Item","|Hitem:123:0|h[x]|h" end end
  t.SetMinimumWidth=function(s,w) plain("SetMinimumWidth",w) end
  t.GetWidth=function(s) for i=1,s.n do if issecretvalue(_G[name.."TextLeft"..i]:GetText()) then return SECRET(200) end end return 200 end
  t.Process=function(s,typ,getter,args,data) s:ClearLines() s.info={type=typ,getterName=getter,getterArgs=args,tooltipData=data}
     for i,l in ipairs(data.lines) do s:AddLine(l) data.lines[i]={leftText=l,type=0,lineIndex=i} s.blizz[i]=true end
     for _,f in ipairs(POST[typ] or {}) do f(s,data) end s:Show() end
  return t
end
GameTooltip=Tip("GameTooltip") ItemRefTooltip=Tip("ItemRefTooltip") ShoppingTooltip1=Tip("ShoppingTooltip1") ShoppingTooltip2=Tip("ShoppingTooltip2") ItemRefShoppingTooltip1=Tip("IRS1") ItemRefShoppingTooltip2=Tip("IRS2")
GameTooltip.SetHyperlink=function() end ItemRefTooltip.SetHyperlink=function() end GameTooltip.FadeOut=function() end GameTooltip.SetArtifactPowerByID=false
GameTooltipHeaderText,GameTooltipText,Tooltip_Small,NumberFontNormal=MakeText("h"),MakeText("b"),MakeText("s"),MakeText("n")
GameTooltipStatusBar=CreateFrame("StatusBar","GameTooltipStatusBar",GameTooltip)
GameTooltipStatusBar.SetStatusBarColor=function(s,r,g,b) assert(r~=nil) s.bar={REVEAL(r),REVEAL(g),REVEAL(b)} end
SlashCmdList={} ICON_LIST=setmetatable({},{__index=function() return "|Ticon:" end})
Settings={RegisterCanvasLayoutCategory=function() return {GetID=function() return 1 end} end,RegisterCanvasLayoutSubcategory=function() return {GetID=function() return 2 end} end,RegisterAddOnCategory=function() end,OpenToCategory=function(id) OPENED=id end}
C_AddOns={IsAddOnLoaded=function() return false end}
C_Item={GetItemInfo=function() return "n","l",2 end,GetItemInfoInstant=function() end,GetItemQualityColor=function() return 0,1,0 end}
C_MountJournal=false C_BattleNet=false C_ArtifactUI=false C_ChallengeMode=false C_Spell={GetSpellTexture=function() end}
setmetatable(_G,{__index=function(t,k) if type(k)=="string" and (k:match("^BigTip") or k:match("^TinyTooltip") or k=="LibStub" or k:match("^ICON") or k:match("TextLeft") or k:match("TextRight")) then return nil end return Mock() end})
function HOVER(u,getter,args) local x=UNITS[u] local g=x.guid local lines={x.name,"Level 10",x.player and "Mage" or "Beast"}
  if x.hidden then g=SECRET(g) for i,l in ipairs(lines) do lines[i]=SECRET(l) end end
  GameTooltip:Process(2,getter or "GetWorldCursor",args,{guid=g,lines=lines}) end
function TICK() if GameTooltip._scripts.OnUpdate then GameTooltip._scripts.OnUpdate(GameTooltip,0.25) end end
function LINES() local o={} for i=1,GameTooltip.n do local l=_G["GameTooltipTextLeft"..i] o[i]=tostring(l.text and REVEAL(l.text) or "")..(l.sticky and "*" or "") end return table.concat(o," / ") end
function LOADFILE(p,...) local f=assert(io.open(p,"rb")) local s=f:read("*a") f:close() return assert(loadstring(s,"@"..p))(...) end
TOOLTIP_UPDATE_TIME=0.2 BASE_MOVEMENT_SPEED=7 CLASS_ICON_TCOORDS=setmetatable({},{__index=function() return {0,1,0,1} end})
UnitRealmRelationship=function() return 1 end
do local cf=CreateFrame CreateFrame=function(a,b,c,d) local f=cf(a,b,c,d) if d=="TinyTooltipVariablesTemplate" then f.export=Mock() f.import=Mock() f.textarea=Mock() end return f end end
