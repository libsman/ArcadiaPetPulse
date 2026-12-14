local C=ArcadiaPetPulse
local lang=tostring(GetLanguage() or "EN"):upper():sub(1,2)
lang=({KO="KR",JA="JP",ZH="CN"})[lang] or lang
local L=C.Locales[lang] or C.Locales.EN
C.L=L
local view=ArcadiaPetPulseView
local W,H=244,25
local colors={green={.36,1,.57},red={1,.34,.31},yellow={1,.82,.22},neutral={.78,.81,.86},other={1,.56,.14},gold={1,.83,.4}}
local drag,dock,shift,lastCheck
local function place()
 local d=C.Settings()
 local w,h=UIParent:GetSize()
 view:ClearAllAnchors()
 dock=nil
 if type(d.x)=="number" and type(d.y)=="number" then
  view:SetAnchor("TOPLEFT","TOPLEFT",UIParent,math.max(0,math.min(w-W,d.x)),math.max(0,math.min(h-H,d.y)))
 else
  dock=PetActionBarFrame and PetActionBarFrame:IsVisible() and PetActionBarFrame or BottomActionBarFrame
  if dock then view:SetAnchor("BOTTOM","TOP",dock,0,-4)
  else view:SetAnchor("BOTTOM","BOTTOM",UIParent,0,-130) end
 end
end
function C.Down(key)
 if drag or not IsShiftKeyDown() or (key~="RBUTTON" and key~="RightButton") then return end
 local x,y=GetCursorPos()
 drag={x=x,y=y}
 view:StartMoving("TOPLEFT")
end
function C.Up()
 if not drag then return end
 view:StopMovingOrSizing()
 local mx,my=GetCursorPos()
 if math.abs(mx-drag.x)>=4 or math.abs(my-drag.y)>=4 then
  local x,y=view:GetPos()
  local d=C.Settings()
  d.x,d.y=x/GetUIScale(),y/GetUIScale()
 end
 drag=nil;place()
end
function C.Decimal(n)
 local s=string.format("%.1f",n)
 if lang=="DE" or lang=="FR" or lang=="ES" or lang=="PL" or lang=="TR" or lang=="RU" then return (s:gsub("%.",",")) end
 return s
end
function C.Amount(n)
 if n>=1e9 then return C.Decimal(n/1e9).." B" end
 if n>=1e6 then return C.Decimal(n/1e6)..(lang=="DE" and " Mio." or " M") end
 if n>=1000 then return C.Decimal(n/1000)..(lang=="DE" and " Tsd." or " K") end
 return tostring(n)
end
local function visible(f,on) if on then f:Show() else f:Hide() end end
local function make(parent,kind,suffix,x,y,w,h,layer)
 local name="APPulse"..suffix
 local c=_G[name] or CreateUIComponent(kind,name,parent:GetName())
 c:SetSize(w,h)
 c:ClearAllAnchors();c:SetAnchor("TOPLEFT","TOPLEFT",parent,x,y)
 parent:SetLayers(layer,c)
 if c.SetMouseEnable then c:SetMouseEnable(false) end
 return c
end
local function font(p,n,x,y,w,h,size,col,right)
 local f=make(p,"FontString",n,x,y,w,h,3)
 f:SetFont("Fonts/DFHEIMDU.TTF",size,"NORMAL","NORMAL")
 f:SetJustifyHType(right and "RIGHT" or "LEFT")
 f:SetColor(unpack(colors[col or "neutral"]))
 return f
end
local function rect(p,n,x,y,w,h,r,g,b,a)
 local t=make(p,"Texture",n,x,y,w,h,1)
 t:SetFile("Interface/Common/Block-Fill")
 t:SetColor(r,g,b);t:SetAlpha(a or 1)
 return t
end
local display,heading,settingsRows={},nil,{}
local function position(f,x,y,w,h)
 f:ClearAllAnchors()
 f:SetAnchor("TOPLEFT","TOPLEFT",view,x,y)
 f:SetSize(w,h)
end
local expanded,above
local function controls(force)
 local x,y=view:GetPos()
 local mx,my=GetCursorPos()
 local scale=GetUIScale()
 local top=y and y>=25*scale
 local show=force
 if not force then
  show=not drag and x and y and mx>=x and mx<=x+W*scale
   and my>=y-(top and expanded and 25*scale or 0)
   and my<=y+(H+(not top and expanded and 25 or 0))*scale or false
 end
 if expanded==show and above==top then return end
 expanded,above=show,top
 local offset=force and 0 or top and -24 or H
 position(APOpen,0,offset,force and 31 or 119,24)
 position(APManage,W-119,offset,119,24)
 APOpen:SetText(force and "..." or L.options)
 visible(APOpen,show);visible(APManage,show)
end
local function setup()
 if heading then return end
 rect(view,"Header",0,0,W,24,.08,.063,.045,.94)
 rect(view,"Edge",0,24,W,1,.80,.62,.31,.95)
 heading=font(view,"Title",35,0,87,24,11,"gold")
 ArcadiaPetPulseHandle:SetFrameLevel(20)
 for i=1,8 do
  local y=(i-1)*23
  position(_G["APUse"..i],4,y,W-4,22)
  display[i]={
   bg=rect(view,"Bg"..i,0,y,W,22,.036,.045,.052,.87),
   bar=rect(view,"Bar"..i,0,y,3,22,1,1,1),
   icon=make(view,"Texture","Icon"..i,6,y+2,18,18,2),
   title=font(view,"Name"..i,29,y,114,22,12),
   value=font(view,"Value"..i,144,y,94,22,13,"neutral",true)
  }
 end
end
local function short(name,max)
 local t={}
 for ch in name:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
  t[#t+1]=ch
  if #t>max then return table.concat(t,"",1,max-2).."…" end
 end
 return name
end
local function petLabel()
 if C.org==102803 then return "Chiron" end
 return UnitName("pet") or L.pet
end
local function layout()
 setup()
 local n=0
 heading:SetText(C.pet and short(petLabel(),12) or L.missing)
 heading:SetColor(unpack(colors[C.pet and "gold" or "red"]))
 APManage:SetText(C.pet and L.dismiss or L.summon)
 if C.pet or C.Remembered() then APManage:Enable() else APManage:Disable() end
 local function add(r,suffix)
   n=n+1
   local f=display[n]
   f.row=r;f.icon:SetFile(r.icon)
   f.title:SetText(short(r.slot and r.name or petLabel(),suffix and 9 or 16)..(suffix and " · "..suffix or ""))
   visible(_G["APUse"..n],C.Buffs(r)~=nil and r.id~=497972)
 end
 for _,r in ipairs(C.rows) do
  if C.Enabled(r) then
   add(r,(r.mode=="split" or r.mode=="single") and L.st or r.mode=="area" and L.aoe)
   if r.areaRow then add(r.areaRow,L.aoe) end
  end
 end
 for i,f in ipairs(display) do
  if i>n then f.row=nil;_G["APUse"..i]:Hide() end
  for _,k in ipairs({"bg","icon","title","value","bar"}) do visible(f[k],i<=n) end
 end
 H=n==0 and 25 or n*23
 visible(APPulseHeader,n==0);visible(APPulseEdge,n==0);visible(heading,n==0)
 expanded=nil
 view:SetSize(W,H);ArcadiaPetPulseHandle:SetSize(W,H)
 if not drag then place() end
 C.dirty=false
end
function C.Use(i)
 local r=display[i] and display[i].row
 if not r or not r.slot or r.id==497972 or not C.Buffs(r) or IsShiftKeyDown() then return end
 local old=C.pet
 C.Identity()
 if not old or old~=C.pet then return end
 for _,a in ipairs(C.Actions(C.org)) do
  if a.slot==r.slot and a.key==r.key and a.icon==r.icon then UsePetAction(r.slot);return end
 end
end
local function render(now)
 local d=C.Settings()
 if d.mode=="off" or (not C.pet and d.mode=="auto" and not (d.warn and C.Remembered())) then
  if not drag then view:Hide() end
  return
 end
 if not heading or C.dirty then layout() end
 if not view:IsVisible() then view:Show() end
 if not drag and not d.x and dock~=(PetActionBarFrame and PetActionBarFrame:IsVisible() and PetActionBarFrame or BottomActionBarFrame) then place() end
 controls(H==25)
 if C.target and C.combat then C.since=C.since or now end
 C.Check(now)
 for _,f in ipairs(display) do
  if f.row then
   local text,color=C.State(f.row,now)
   if text~=f.text then f.text=text;f.value:SetText(text) end
   if color~=f.color then
    local rgb=colors[color]
    f.bg:SetColor(.025+.075*rgb[1],.025+.075*rgb[2],.025+.075*rgb[3])
    f.color=color;f.value:SetColor(unpack(colors[color]));f.bar:SetColor(unpack(colors[color]))
   end
  end
 end
end
function C.Update()
 local held=not not IsShiftKeyDown()
 if drag and not held then C.Up() end
 if shift~=held then shift=held;visible(ArcadiaPetPulseHandle,held) end
 local now=GetTime()
 if lastCheck and now-lastCheck<.05 then return end
 lastCheck=now
 C.Identity()
 render(now)
end
local panel=APSettings
local caption,signature,choice
local modes={"combined","split","single","area"}
function C.ChooseMode(mode)
 choice=mode
 for i,k in ipairs(modes) do
  local button=_G["APStab"..i]
  if k==mode then button:LockHighlight() else button:UnlockHighlight() end
 end
end
local function initPanel()
 if caption then return end
 local function label(k,x,y,w,t,color,size)
  local f=font(panel,k,x,y,w,26,size or 14,color)
  f:SetText(t);return f
 end
 local brand=label("Brand",44,4,356,"Arcadia Pet Pulse   ·   "..C.version,"gold",16)
 brand:SetJustifyHType("CENTER")
 APClose:SetText("X")
 label("AutoText",49,47,385,L.auto)
 label("WarnText",49,76,385,L.warn)
 label("TrackText",21,114,112,L.options,"gold")
 rect(panel,"TrackBand",17,113,422,28,.22,.16,.08,.72)
 caption=label("Pet",136,114,191,"","gold")
 label("StabTitle",21,350,412,"","gold")
 label("BuffText",334,114,105,L.buff,"gold")
 rect(panel,"Rule",20,141,414,1,.48,.4,.24)
 for i=1,7 do
  local y=150+(i-1)*34
  settingsRows[i]={stripe=rect(panel,"Stripe"..i,17,y-5,422,33,.03,.022,.015,i%2==1 and .72 or .35),
    icon=make(panel,"Texture","OptIcon"..i,53,y,23,23,2),
    name=label("OptName"..i,85,y-1,240,""),show=_G["APTrack"..i],buff=_G["APBuff"..i]}
 end
 rect(panel,"Rule2",20,394,414,1,.48,.4,.24)
 label("YellowText",21,403,100,L.yellow,"yellow")
 label("RedText",225,403,118,L.red,"red")
 label("DragText",21,431,414,L.drag,nil,12)
 APDock:SetText(L.dock);APSave:SetText(L.save)
end
local function current()
 local t={C.class,tostring(C.org)}
 for _,r in ipairs(C.rows) do t[#t+1]=r.key end
 return table.concat(t,":")
end
function C.FocusOff()
 APYellow:ClearFocus();APRed:ClearFocus()
 for _,f in ipairs(settingsRows) do f.buff:ClearFocus() end
end
local damageOnly={[494612]=true,[493382]=true,[492675]=true,[1490874]=true,[1491454]=true}
local function showBuff(r)
 return r and r.slot and r.id~=493385 and (not damageOnly[r.id] or C.Buffs(r)~=nil)
end
local function fill()
 initPanel()
 local stab,buffs
 for _,r in ipairs(C.rows) do
  if r.id==493385 then stab=r elseif showBuff(r) then buffs=true end
 end
 local delta=(7-math.max(1,#C.rows))*34-(stab and 66 or 0)
 panel:SetSize(456,509-delta)
 local function move(f,x,y)
  f:ClearAllAnchors()
  f:SetAnchor("TOPLEFT","TOPLEFT",panel,x,y-delta)
 end
 move(APPulseRule2,20,394)
 visible(APPulseBuffText,buffs)
 visible(APPulseStabTitle,stab)
 if stab then
  APPulseStabTitle:SetText(stab.name)
  move(APPulseStabTitle,21,326)
  C.ChooseMode(stab.mode)
 end
 for i,k in ipairs(modes) do
  local button=_G["APStab"..i]
  visible(button,stab)
  if stab then button:SetText(L[k]);move(button,20+(i-1)*105,356) end
 end
 move(APPulseYellowText,21,403);move(APYellow,123,406)
 move(APPulseRedText,225,403);move(APRed,344,406)
 move(APPulseDragText,21,431)
 move(APDock,21,464);move(APSave,282,464)
 signature=current()
 local d=C.Settings()
 APAuto:SetChecked(d.mode~="off");APWarn:SetChecked(d.warn)
 APYellow:SetText(tostring(d.yellow));APRed:SetText(tostring(d.red))
 caption:SetText(C.pet and "" or L.missing)
 for i,f in ipairs(settingsRows) do
  local r=C.rows[i]
  visible(f.stripe,r);visible(f.show,r);visible(f.icon,r);visible(f.buff,showBuff(r))
  if r then
   f.show:SetChecked(C.Enabled(r));f.icon:SetFile(r.icon)
   f.name:SetText((r.slot and r.slot.."   " or "")..short(r.slot and r.name or petLabel(),30))
   local ids=C.Buffs(r)
   f.original=ids and tostring(ids[1]) or ""
   f.buff:SetText(f.original)
  else f.name:SetText(i==1 and L.empty or "") end
 end
end
function C.Options()
 if panel:IsVisible() then panel:Hide();return end
 C.Identity(true);fill();panel:Show()
end
function C.Save()
 C.Identity()
 if signature~=current() then fill();return end
 local function num(f) return tonumber((f:GetText():gsub(",","."))) end
 local a,b=num(APYellow),num(APRed)
 if not C.Valid(a,b) then print(L.invalid);return end
 local d=C.Settings()
 d.yellow,d.red,d.warn=a,b,APWarn:IsChecked()
 d.mode=APAuto:IsChecked() and "auto" or "off"
 d.all=true
 for i,r in ipairs(C.rows) do
  local cfg,f=C.Config(r),settingsRows[i]
  cfg.show=f.show:IsChecked() and true or false
  if r.id==493385 then cfg.mode=choice
  elseif r.slot and f.buff:GetText()~=f.original then
   cfg.buff=tonumber(f.buff:GetText()) or 0
   if r.aura and r.aura[1]==cfg.buff then cfg.buff=nil end
  end
 end
 panel:Hide();C.Refresh();render(GetTime())
end
function C.Command(msg)
 local d=C.Settings()
 msg=(msg or ""):lower():gsub(",","."):match("^%s*(.-)%s*$")
 if msg=="show" then C.Options();return end
 local a,b=msg:match("^([%d.]+)%s+([%d.]+)$")
 if msg=="" then d.mode=view:IsVisible() and "off" or "on"
 elseif msg=="auto" or msg=="on" or msg=="off" then d.mode=msg
 elseif msg=="all" or msg=="hits" then d.all=msg=="all"
 elseif msg=="dock" then d.x,d.y=nil,nil
 elseif msg=="reset" then
  d.mode,d.yellow,d.red,d.all,d.x,d.y,d.warn,d.pets="auto",.8,1.5,true,nil,nil,true,{}
  C.Clear()
 elseif C.Valid(tonumber(a),tonumber(b)) then d.yellow,d.red=tonumber(a),tonumber(b)
 else
  print("Arcadia Pet Pulse "..C.version.."  |  /app  |  /app show  |  /app auto  |  /app dock")
  print(L.drag.."  |  /app 0.8 1.5  |  /app hits  |  /app all  |  /app reset")
  return
 end
 C.Identity(true);render(GetTime())
 if panel:IsVisible() and msg~="dock" then fill() end
end
function C.Event(e)
 if e=="COMBATMETER_DAMAGE" then C.Damage();return end
 if e=="PLAYER_LEAVE_COMBAT" or e=="ZONE_CHANGED" then C.combat=false;C.Clear()
 elseif e=="PLAYER_ENTER_COMBAT" then
  if not C.combat then C.Clear() end
  C.combat=true
 elseif e=="LOADING_END" or e=="VARIABLES_LOADED" then
  C.combat=GetPlayerCombatState()
 end
 C.Identity(e~="PLAYER_TARGET_CHANGED" and e~="PLAYER_ENTER_COMBAT" and e~="PLAYER_LEAVE_COMBAT")
 render(GetTime())
 if panel:IsVisible() and current()~=signature then fill() end
end
local f=ArcadiaPetPulseEvents or CreateUIComponent("Frame","ArcadiaPetPulseEvents","UIParent")
SaveVariablesPerCharacter("ArcadiaPetPulseDB")
for _,e in ipairs({"PET_ACTIONBAR_SHOW","PET_ACTIONBAR_HIDE","PET_ACTIONBAR_UPDATE","VARIABLES_LOADED","LOADING_END","PLAYER_ENTER_COMBAT","PLAYER_LEAVE_COMBAT","COMBATMETER_DAMAGE","PLAYER_TARGET_CHANGED","UNIT_PET_CHANGED","UNIT_CLASS_CHANGED","ZONE_CHANGED"}) do f:RegisterEvent(e) end
f:SetScripts("OnEvent","ArcadiaPetPulse.Event(event)")
SLASH_ARCADIAPETPULSE1="/app"
SlashCmdList["ARCADIAPETPULSE"]=function(editBox,msg)
 if type(editBox)=="string" and msg==nil then msg=editBox end
 C.Command(msg)
end
C.RegisterDialogs()
