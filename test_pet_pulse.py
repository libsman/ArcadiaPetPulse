from pathlib import Path
import unittest
from xml.etree import ElementTree as ET
from lupa.lua51 import LuaRuntime

root=Path("ArcadiaPetPulse")

class PetPulseTests(unittest.TestCase):
    def setUp(self):
        lua=LuaRuntime()
        self.runlua=lua.execute
        lua.execute("""
        now=0;target=205;pet=1121;org=102803;ids={[5]=494612};buffs={};cd={}
        SlashCmdList={};StaticPopupDialogs={}
        function StaticPopup_Show(k) dialog=StaticPopupDialogs[k] end
        function UnitClassToken() return 'WARDEN','RANGER' end
        function UnitOrgID() return org end
        function UnitName(unit) return unit end
        function UnitExists() return pet~=nil end
        function UnitGUID(unit) if unit=='pet' then return pet else return target end end
        function UnitIsDeadOrGhost() return dead end
        function UnitCanAttack() return true end
        function GetCursorPos() return mx or 0,my or 0 end
        function GetUIScale() return 1 end
        function GetTime() return now end
        function GetPlayerCombatState() return false end
        function TEXT(k) return "Name"..k end
        function GetPetActionInfo(i) if ids[i] then return "icon"..i end end
        function GetPetActionLink(i) return "|Hskill:"..ids[i].." 105|h" end
        function GetPetActionCooldown(i) return 6,cd[i] or 0 end
        function UsePetAction(i) used=i end
        function UnitBuff(u,i) if buffs[i] then return 'b',nil,nil,buffs[i] end end
        function GetNumSkill(p) return p==1 and 2 or 0 end
        function GetSkillDetail(p,i) return 'skill',0,0,0,0,0,0,0,true,0,i==1 and 493645 or 494212 end
        function GetSkillHyperLink(p,i) return '|Hskill:'..(i==1 and 493645 or 494212)..' 1' end
        function UseSkill(p,i) cast=i end
        function SaveVariablesPerCharacter() end
        function GetLanguage() return 'DE' end
        function IsShiftKeyDown() return false end
        function CreateUIComponent(kind,key)
          local t={shown=false,txt="",GetName=function() return key end}
          function t:GetPos() return 100,100 end
          function t:GetSize() return 1920,1080 end
          function t:Show() self.shown=true end
          function t:Hide() self.shown=false end
          function t:IsVisible() return self.shown end
          function t:SetText(v) self.txt=v end
          function t:GetText() return self.txt end
          function t:SetChecked(v) self.checked=v end
          function t:IsChecked() return self.checked end
          function t:SetAnchor(p,q,f,x,y) self.anchor=f;self.x=x;self.y=y end
          function t:SetSize(w,h) self.width=w;self.height=h end
          function t:LockHighlight() self.selected=true end
          function t:UnlockHighlight() self.selected=false end
          function t:SetColor(r,g,b) self.r=r;self.g=g end
          setmetatable(t,{__index=function() return function() end end})
          _G[key]=t;return t
        end
        CreateUIComponent('Frame','UIParent')
        CreateUIComponent('Frame','PetActionBarFrame'):Show()
        function hit(s,t,k,d,mine)
          _sourceGUID=s;_targetGUID=t;_source=mine or 'player';_skillID=k;_damage=d
          ArcadiaPetPulse.Event('COMBATMETER_DAMAGE')
          tick()
        end
        function tick() now=now+.16;C.Update() end
        """)
        for file in (root/'ArcadiaPetPulse.toc').read_text().splitlines():
            if file.endswith('.xml'):
                for node in ET.parse(root/file).iter():
                    if node.get("name"):
                        lua.globals().CreateUIComponent("Frame",node.get("name"))
            else:
                lua.execute((root/file).read_bytes())
        lua.execute("C=ArcadiaPetPulse;C.Event('VARIABLES_LOADED');C.Event('PLAYER_ENTER_COMBAT');_sourceIsPet=true")

    def test_compact_hover(self):
        self.runlua("""
        tick();assert(ArcadiaPetPulseView.width==244 and ArcadiaPetPulseView.height==46)
        assert(not APManage.shown and not APOpen.shown)
        mx=130;my=110;tick();assert(APManage.shown and APManage.y==-24)
        my=90;tick();assert(APManage.shown)
        mx=500;tick();assert(not APManage.shown)
        pet=nil;C.Event('UNIT_PET_CHANGED');assert(APManage.shown and APManage.y==0)
        """)

    def test_owner_pet_and_skill(self):
        self.runlua("""
        hit(5899361,5898445,540000,100,'other')
        hit(5899362,5898445,540000,100)
        hit(5899361,5898445,540001,100)
        hit(5899361,5898445,540000,0)
        _sourceIsPet=false;hit(5899361,5898445,540000,100)
        assert(not C.rows[1].hit)
        _sourceIsPet=true;hit(5899361,5898445,540000,23320366)
        hit(1121,205,494612,555)
        assert(APPulseValue1.txt=='23,3 Mio.' and APPulseValue2.txt=='555')
        now=now+.5;tick();assert(APPulseValue1.g==.82)
        now=now+.8;tick();assert(APPulseValue1.g==.34)
        """)
    def test_oak(self):
        self.runlua("""
        org=102297;ids[5]=493382;ids[6]=493384;C.Event('UNIT_PET_CHANGED')
        hit(1121,205,493382,120);assert(APPulseValue2.txt=='120')
        cd[6]=4;tick();assert(APPulseValue3.txt=='4,0 s' and not C.rows[3].hit)
        target=206;C.Event('PLAYER_TARGET_CHANGED');assert(not C.rows[2].hit)
        org=102324;ids={[5]=493385};C.Event('UNIT_PET_CHANGED')
        hit(1121,206,493385,999);assert(APPulseValue2.txt=='999')
        """)
    def test_oak_area_and_pet_icon(self):
        self.runlua("""
        function GetObjectInfo(id,key)
          if id==493343 and key=='imageid' then return 578259 end
          if id==578259 and key=='actfield' then return 'oak-icon' end
        end
        org=102324;ids={[5]=493385};C.Event('UNIT_PET_CHANGED')
        assert(C.rows[1].icon=='oak-icon')
        hit(1121,206,1494035,65800)
        assert(C.rows[2].amount==65800 and not C.rows[1].hit)
        hit(1121,206,540000,12);assert(not C.rows[1].hit)
        hit(1122,206,1494035,1);assert(C.rows[2].amount==65800)
        target=nil;tick();hit(1121,208,1494035,20);assert(C.rows[2].amount==20)
        ids[5]=1494035;C.Event('PET_ACTIONBAR_UPDATE')
        target=205;tick();hit(1121,205,493385,33);assert(C.rows[2].amount==33)
        org=102803;ids[5]=494612;C.Event('UNIT_PET_CHANGED')
        hit(1121,205,1494035,17);assert(not C.rows[2].hit)
        """)
    def test_warden_druid_stab(self):
        self.runlua("""
        org=102324
        for _,id in ipairs({493385,494602,498199,498233,1490340,1494032,1494033,1494034,1494035}) do
          ids[5]=id;C.Event('UNIT_PET_CHANGED')
          hit(1121,205,1490340,2100000)
          assert(#C.rows==2 and C.rows[2].amount==2100000)
          hit(1121,206,1494033,1400000)
          assert(C.rows[2].amount==1400000 and not C.rows[1].hit)
          hit(1121,206,1490340,21);assert(C.rows[2].amount==1400000)
          hit(1121,205,id,12);assert(C.rows[2].amount==12)
        end
        """)
    def test_flame_toggle_and_fairy_recall(self):
        self.runlua("""
        local known=491577
        function GetSkillDetail(p,i) return 'skill',0,0,0,0,0,0,0,true,0,i==1 and 493645 or known end
        function GetSkillHyperLink(p,i) return '|Hskill:'..(i==1 and 493645 or known)..' 1' end
        org=101686;C.Event('UNIT_PET_CHANGED')
        C.Request();dialog.OnCancel();assert(not cast)
        C.Request();pet=nil;dialog.OnAccept();assert(not cast)
        C.Event('UNIT_PET_CHANGED');C.Request();assert(cast==2)
        pet=222;C.Event('UNIT_PET_CHANGED')
        for _,id in ipairs({491577,492631,493327,497791}) do
          known=id;cast=nil;C.Request();assert(not cast);dialog.OnAccept();assert(cast==2)
        end
        known=493330;org=102104;cast=nil;C.Event('UNIT_PET_CHANGED')
        C.Request();dialog.OnAccept();assert(cast==2)
        """)
    def test_fairy(self):
        self.runlua("""
        org=102104;ids={[5]=493277,[6]=493508};buffs={503734};C.Event('UNIT_PET_CHANGED')
        assert(APPulseValue1.txt=='Fehlt' and not APPulseValue2.shown and not used)
        C.Use(1);assert(used==5);buffs={1500756};tick();assert(APPulseValue1.txt=='Aktiv')
        C.Command('show');assert(APBuff2.txt=='1500756')
        APBuff2:SetText('999');C.Save();assert(APPulseValue1.txt=='Fehlt')
        buffs={999};tick();assert(APPulseValue1.txt=='Aktiv')
        """)
    def test_settings(self):
        self.runlua("""
        assert(ArcadiaPetPulseView.anchor==PetActionBarFrame)
        C.Command('show');APTrack2:SetChecked(false);C.Save()
        assert(not APPulseValue2.shown)
        C.Command('0,6 1,3');assert(C.Settings().yellow==.6)
        C.Command('');assert(not ArcadiaPetPulseView.shown)
        C.Command('auto');assert(ArcadiaPetPulseView.shown)
        pet=nil;C.Event('UNIT_PET_CHANGED');assert(ArcadiaPetPulseView.shown)
        C.Command('show');APWarn:SetChecked(false);C.Save();assert(not ArcadiaPetPulseView.shown)
        pet=122;C.Event('UNIT_PET_CHANGED');assert(ArcadiaPetPulseView.shown and not APPulseValue2.shown)
        """)
    def test_confirm(self):
        self.runlua("""
        C.Request();assert(not cast);dialog.OnCancel();assert(not cast)
        C.Request();pet=222;dialog.OnAccept();assert(not cast)
        C.Request();dialog.OnAccept();assert(cast==1)
        pet=nil;C.Event('UNIT_PET_CHANGED');C.Request();assert(cast==2)
        """)
    def test_all_slots_and_fairy_defaults(self):
        self.runlua("""
        ids={[5]=1,[6]=2,[7]=3,[8]=4,[9]=5,[10]=6}
        C.Event('PET_ACTIONBAR_UPDATE')
        hit(1121,205,6,155);assert(APPulseValue7.txt=='155')
        for i,b in ipairs({1500756,503736,503459,503461,503507}) do
          org=102103+i;ids={[5]=493276+i};buffs={}
          C.Event('UNIT_PET_CHANGED')
          assert(APPulseValue1.txt=='Fehlt' and not APPulseValue2.shown)
          buffs={b};tick();assert(APPulseValue1.txt=='Aktiv')
        end
        """)
    def test_phantom(self):
        self.runlua("""
        function GetAllPhantom() return {250020} end
        function PhantomSummon(id) summoned=id end
        org=139358;C.Event('UNIT_PET_CHANGED')
        pet=nil;C.Event('UNIT_PET_CHANGED')
        C.Request();dialog.OnCancel();assert(not summoned)
        C.Request();dialog.OnAccept();assert(summoned==250020)
        """)
    def test_live_slash_signature(self):
        self.runlua("""
        local slash=SlashCmdList.ARCADIAPETPULSE
        assert(SLASH_ARCADIAPETPULSE1=='/app')
        slash({},'');assert(not ArcadiaPetPulseView.shown)
        slash({},nil);assert(ArcadiaPetPulseView.shown)
        slash({},' show ');assert(APSettings.shown and not APStab1.shown)
        slash({},'show');assert(not APSettings.shown)
        """)
    def test_modes(self):
        self.runlua("""
        org=102324;ids={[5]=1490340};C.Event('UNIT_PET_CHANGED')
        local function mode(m)
          SlashCmdList.ARCADIAPETPULSE({},'show')
          assert(APStab1.shown and not APBuff2.shown)
          assert(APStab1.y+26<APPulseRule2.y and APSave.y+26<APSettings.height)
          C.ChooseMode(m);C.Save()
        end
        hit(1121,205,1490340,5);hit(1121,206,1494033,10)
        assert(APPulseValue2.txt=='→ 10' and not APPulseValue3.shown)
        mode('split');hit(1121,205,1490340,20);hit(1121,206,1494033,30)
        assert(APPulseValue2.txt=='20' and APPulseValue3.txt=='→ 30')
        C.Event('PET_ACTIONBAR_UPDATE');tick();assert(APPulseValue3.txt=='→ 30')
        mode('area');hit(1121,206,1494035,40);hit(1121,205,493385,50)
        assert(APPulseValue2.txt=='→ 40' and not APPulseValue3.shown)
        mode('single');hit(1121,205,493385,60);hit(1121,205,1494035,70)
        assert(APPulseValue2.txt=='60' and not APPulseValue3.shown)
        mode('split');ids={493,1,1,1,493385,2,3,4,5,6};C.Event('PET_ACTIONBAR_UPDATE')
        assert(APPulseValue8.shown);C.Options();assert(APStab2.selected and APSettings.height==575)
        C.Save();target=206;tick();assert(not C.rows[2].areaRow.hit)
        """)
    def test_aliases(self):
        self.runlua("""
        for _,v in ipairs({{102297,493382,494209},{102324,493386,1491508},{101686,492675,1491545}}) do
          org=v[1];ids={[5]=v[2]};C.Event('UNIT_PET_CHANGED')
          hit(1121,205,v[3],500);assert(C.rows[2].amount==500)
          _skill=C.rows[2].name;hit(1121,205,492303,1);assert(C.rows[2].amount==500)
          ids[5]=v[3];C.Event('PET_ACTIONBAR_UPDATE');hit(1121,205,v[2],200)
          assert(C.rows[2].amount==200)
        end
        ids[6]=497972;buffs={620185};C.Event('PET_ACTIONBAR_UPDATE')
        assert(APPulseValue3.txt=='Aktiv');C.Use(3);assert(not used)
        org=139348;ids={[5]=1490874};C.Event('UNIT_PET_CHANGED')
        hit(1121,206,1490874,120);assert(C.rows[2].amount==120)
        """)
    def test_off_target_feedback(self):
        self.runlua("""
        hit(1121,205,540000,12)
        hit(1121,206,540000,21929456)
        assert(APPulseName1.txt=='Chiron' and APPulseValue1.txt=='→ 21,9 Mio.')
        assert(APPulseValue1.g==.82 and C.rows[1].amount==12)
        C.Options();assert(APPulseOptName1.txt=='Chiron' and not APBuff2.shown);C.Save()
        hit(1121,205,540000,13);assert(APPulseValue1.txt=='13' and APPulseValue1.g==1)
        target=nil;tick();hit(1121,206,540000,99);assert(APPulseValue1.txt=='→ 99')
        target=206;tick();assert(not C.rows[1].other)
        """)
    def test_languages(self):
        self.runlua("""
        local n=0
        for _,t in pairs(C.Locales) do
         n=n+1
         for k,v in pairs(C.Locales.EN) do assert(t[k] and #t[k]>0) end
        end
        assert(n==11)
        """)

