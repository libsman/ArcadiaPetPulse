ArcadiaPetPulse={Locales={},version="2.7.1",rows={}}
local C=ArcadiaPetPulse
function C.Settings()
 if type(ArcadiaPetPulseDB)~="table" then ArcadiaPetPulseDB={} end
 local d=ArcadiaPetPulseDB
 d.pets=d.pets or {}
 d.previous=d.previous or {}
 if d.warn==nil then d.warn=true end
 if d.mode~="on" and d.mode~="off" then d.mode="auto" end
 if not C.Valid(d.yellow,d.red) then d.yellow,d.red=0.8,1.5 end
 return d
end
function C.Valid(a,b)
 return type(a)=="number" and type(b)=="number" and a>0 and b>a and b<math.huge
end
function C.Remembered() return C.Settings().previous[C.ClassKey()] end
function C.Profile()
 local d=C.Settings()
 local key=tostring(C.org or C.Remembered() or 0)
 d.pets[key]=d.pets[key] or {}
 return d.pets[key]
end
function C.Config(r)
 local t=C.Profile()
 t[r.key]=t[r.key] or {}
 return t[r.key]
end
function C.Enabled(r)
 local cfg=C.Config(r)
 if r.slot and C.Settings().all==false then return false end
 if cfg.show~=nil then return cfg.show end
 if r.ignored then return false end
 if not r.slot then return not C.fairy end
 return true
end
function C.Buffs(r)
 if r.id==493385 then return nil end
 local v=C.Config(r).buff
 if v==0 then return nil end
 if v then return {v} end
 return r.aura
end
function C.Clear()
 C.since=nil
 for _,r in ipairs(C.rows) do
  r.hit,r.amount,r.other=nil,nil,nil
  if r.areaRow then r.areaRow.hit,r.areaRow.amount,r.areaRow.other=nil,nil,nil end
 end
end
local function low(v)
 local n=tonumber(v)
 if n and n>0 then return n%65536 end
end
function C.Refresh()
 local org=C.org
 local rows=org and C.Actions(org) or {}
 C.fairy=org and ((org>=102104 and org<=102108) or org==139493)
 for _,r in ipairs(rows) do
  if r.id==493385 then
   r.mode=C.Config(r).mode or "combined"
   if r.mode=="split" then
    r.areaRow={key=r.key,id=r.id,slot=r.slot,icon=r.icon,name=r.name,mode="area"}
   end
  end
  for _,old in ipairs(C.rows) do
   if old.key==r.key and old.mode==r.mode then
    r.hit,r.amount,r.other,r.cd,r.used=old.hit,old.amount,old.other,old.cd,old.used
    if r.areaRow and old.areaRow then r.areaRow=old.areaRow end
   end
  end
 end
 C.rows=rows
 C.dirty=true
 C.nextCheck=0
end
function C.Identity(force)
 local pet=low(UnitGUID("pet"))
 if pet and UnitIsDeadOrGhost("pet") then pet=nil end
 local org=pet and tonumber(UnitOrgID("pet"))
 if org==0 then org=nil end
 local target=low(UnitGUID("target"))
 if target and (UnitIsDeadOrGhost("target") or not UnitCanAttack("player","target")) then target=nil end
 if pet~=C.pet or org~=C.org or C.class~=C.ClassKey() then
  C.pet,C.org,C.class=pet,org,C.ClassKey()
  C.rows={}
  if org then C.Settings().previous[C.class]=org end
  C.since=nil
  force=true
 end
 if C.target~=target then C.target=target;C.Clear() end
 if force then C.Refresh() end
end
-- All nine variants share the same action name and image 578267.
-- 1494033/35 observed in combat. 32/34 share the reduced area damage coefficient.
local stab={
 [493385]="single",[494602]="single",[498199]="single",[498233]="single",
 [1490340]="single",[1494032]="area",[1494033]="area",[1494034]="area",[1494035]="area"
}
local aliases={[494209]=493382,[1491508]=493386,[1491545]=492675}
function C.ActionId(id)
 if stab[id] then return 493385,stab[id]=="area" end
 return aliases[id] or id,id==1490874
end
function C.Damage()
 if not (_sourceIsPet==true or _sourceIsPet==1) or (tonumber(_damage) or 0)<=0 or _source~=UnitName("player") then return end
 if not low(_sourceGUID) or low(_sourceGUID)~=low(UnitGUID("pet")) then return end
 C.Identity()
 if not C.pet or not low(_targetGUID) then return end
 local id,area=C.ActionId(tonumber(_skillID))
 local row
 for _,r in ipairs(C.rows) do
  if id and r.id==id then row=r;break end
  if (not id or id==0) and _skill and r.slot and r.name==_skill then row=r end
 end
 if not row then return end
 if row.id==493385 then
  if not stab[tonumber(_skillID)] and row.mode~="combined" then return end
  if (row.mode=="single" and area) or (row.mode=="area" and not area) then return end
  if area and row.areaRow then row=row.areaRow end
 end
 local now=GetTime()
 C.combat=true
 local onTarget=low(_targetGUID)==C.target
 if area or onTarget then
  row.hit,row.amount=now,tonumber(_damage)
 end
 if onTarget then row.other=nil
 else row.other={time=now,amount=tonumber(_damage)} end
end
function C.Check(now)
 if now<(C.nextCheck or 0) then return end
 C.nextCheck=now+0.15
 local buffs
 for _,r in ipairs(C.rows) do
  local ids=C.Buffs(r)
  if ids then
   if not buffs then
    buffs={}
    for i=1,200 do
     local n,_,_,id=UnitBuff("player",i)
     if not n then break end
     if tonumber(id) then buffs[tonumber(id)]=true end
    end
   end
   r.active=false
   for _,id in ipairs(ids) do if buffs[id] then r.active=true end end
  elseif r.slot and r.id~=493385 then
   local _,remaining=GetPetActionCooldown(r.slot)
   local cd=tonumber(remaining) or 0
   if cd>0 and r.cd==0 then r.used=now end
   r.cd=cd
  end
 end
end
function C.State(r,now)
 local d,L=C.Settings(),C.L
 if C.Buffs(r) then
  if r.active then return L.active,"green" end
  return L.missing,"red"
 end
 local gap=now-(r.other and r.other.time or r.hit or C.since or now)
 if r.other and gap<d.yellow then return "→ "..C.Amount(r.other.amount),"yellow" end
 if r.hit and gap<d.yellow then return C.Amount(r.amount),"green" end
 if r.slot then
  if r.cd and r.cd>0 then return C.Decimal(r.cd).." s","neutral" end
  if r.used and now-r.used<d.yellow then return L.used,"neutral" end
  if not r.hit and not r.other then return L.ready,"neutral" end
 end
 if not C.target then return L.target,"neutral" end
 if not C.combat then return L.ready,"neutral" end
 return C.Decimal(gap).." s",gap<d.red and "yellow" or "red"
end

