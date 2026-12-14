-- Client MagicCollect -> MagicObject summon effect -> NPC.
local C=ArcadiaPetPulse
local summon={
 [102803]=494212,[102297]=493333,[102324]=493343,[102325]=493344,
 [102646]=493992,[139345]=1490473,[139346]=1490520,[139347]=1490672,
 [139348]=1490531,[139493]=1491255,[101686]=491577,[140279]=494051,
 [139220]=490236,[139492]=1491285,
 [102104]=493267,[102105]=493268,[102106]=493269,[102107]=493270,[102108]=493271
}
local phantom={}
for i=0,20 do
 local npc=i<6 and 104926+i or i<15 and 139030+i-6 or 139353+i-15
 phantom[npc]=250000+i
end
local aura={
 [497972]={620185},[493263]={503535},
 [493277]={1500756}, -- owner only, not the group aura 503734
 [493278]={503736,1501653},[493279]={503459},[493280]={503461,506535,623019},
 [493281]={503507,503742,623016},[499966]={623016},[499970]={623019}
}
local function localized(id)
 if not id then return end
 local k="Sys"..id.."_name"
 local n=TEXT(k)
 if n and n~="" and n~=k then return n end
end
function C.ClassKey()
 local a,b=UnitClassToken("player")
 return tostring(a).."/"..tostring(b)
end
local icons={}
local function petIcon(org)
 if icons[org] then return icons[org] end
 local source=summon[org] or phantom[org] or org
 if source and GetObjectInfo then
  local image=tonumber((GetObjectInfo(source,"imageid")))
  if image and image>0 then
   local path=GetObjectInfo(image,"actfield")
   if type(path)=="string" and path~="" and path~="0" then
    icons[org]=path
    return path
   end
  end
 end
 return "interface/icons/pet_skill_attack.dds"
end
function C.Actions(org)
 local rows={{key="white",name=C.L.white,icon=petIcon(org),id=540000}}
 for i=5,10 do
  local icon=GetPetActionInfo(i)
  if type(icon)=="string" and icon~="" then
   local link=GetPetActionLink(i)
   local id=link and tonumber(link:match("|Hskill:(%d+)"))
   if not id and link then
    local _,data=ParseHyperlink(link)
    id=tonumber(tostring(data):match("^(%d+)"))
   end
   if i==5 and not id then
    if org==102104 then id=493277 elseif org==102803 then id=494612 end
   end
   if org==102324 and i==5 and not id then id=493385 end
   local actual=id
   id=C.ActionId(id)
   local key=id and tostring(id) or "slot"..i
   rows[#rows+1]={slot=i,id=id,key=key,icon=icon,name=localized(actual) or localized(id) or C.L.slot.." "..i,
    aura=aura[id],ignored=id==493508}
  end
 end
 return rows
end

function C.FindSkill(id)
 if not id then return end
 for p=1,6 do
  for s=1,(GetNumSkill(p) or 0) do
   local n,_,_,_,_,_,_,_,learned,_,skill=GetSkillDetail(p,s)
   if n and learned and (tonumber(skill)==id or n==localized(id)) then
    local link=GetSkillHyperLink(p,s)
    if link and tonumber(link:match("|Hskill:(%d+)"))==id then return p,s end
   end
  end
 end
end
local function companionSkill(org,dismiss)
 if org==101686 then
  -- Flame Spirit toggles via the learned Flame Soul variant.
  for _,id in ipairs({491577,492631,493327,497791}) do
   if C.FindSkill(id) then return id end
  end
  return
 end
 if org==139492 or not dismiss then return summon[org] end
 if org and ((org>=102104 and org<=102108) or org==139493) and C.FindSkill(493330) then return 493330 end
 return 493645
end
local function cast(id)
 local p,s=C.FindSkill(id)
 if p then UseSkill(p,s) else print(C.L.unavailable) end
end
local pending
function C.Answer(ok)
 local q=pending
 pending=nil
 if not ok or not q or C.ClassKey()~=q.class then return end
 if q.phantom then
  if UnitExists("pet") or C.Remembered()~=q.org then return end
  for _,id in ipairs(GetAllPhantom() or {}) do
   if id==q.phantom then PhantomSummon(id);return end
  end
  print(C.L.unavailable)
 elseif q.guid and UnitExists("pet") and not UnitIsDeadOrGhost("pet")
   and UnitGUID("pet")==q.guid and tonumber((UnitOrgID("pet")))==q.org and companionSkill(q.org,true)==q.skill then
  cast(q.skill)
 end
end
function C.Request()
 if pending then return end
 local org=C.Remembered()
 if UnitExists("pet") and not UnitIsDeadOrGhost("pet") then
  local active=tonumber((UnitOrgID("pet")))
  local skill=companionSkill(active,true)
  if not C.FindSkill(skill) then print(C.L.unavailable);return end
  pending={guid=UnitGUID("pet"),org=active,class=C.ClassKey(),skill=skill}
  StaticPopup_Show("APP_DISMISS",UnitName("pet"))
 elseif org and phantom[org] then
  pending={phantom=phantom[org],org=org,class=C.ClassKey()}
  StaticPopup_Show("APP_PHANTOM",localized(org) or C.L.pet)
 elseif org then cast(companionSkill(org,false)) else print(C.L.unavailable) end
end
function C.RegisterDialogs()
 for key,msg in pairs({APP_DISMISS=C.L.confirm,APP_PHANTOM=C.L.cost}) do
  StaticPopupDialogs[key]={text=msg,button1=C.L.yes,button2=C.L.no,
   hideOnEscape=1,OnAccept=function() C.Answer(true) end,OnCancel=function() C.Answer(false) end,
   OnHide=function() pending=nil end}
 end
end
function C.PreviousName()
 return localized(C.Remembered()) or C.L.pet
end
