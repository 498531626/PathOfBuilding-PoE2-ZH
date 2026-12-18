-- Appended only to a fresh temporary copy by verify.ps1. No automatic updates during comparison.
local frame=0
local function write(path,txt)
 local f=assert(io.open(path,"wb"))
 f:write(txt)
 f:close()
end
local function log(txt)
 local f=assert(io.open('probe.log','a'))
 f:write(tostring(txt),'\n')
 f:close()
end
local runCheck=launch.CheckForUpdate
function launch:CheckForUpdate() end
local seen, started, saved = {}, nil, nil
local modes={"IMPORT","NOTES","CONFIG","TREE","SKILLS","ITEMS","CALCS","PARTY","COMPARE"}
local originalFrame=launch.OnFrame
function launch:OnFrame()
 if frame==0 then hideTestWindow() end
 originalFrame(self)
 frame=frame+1
 local ok,msg=pcall(function()
  if self.promptMsg then error(self.promptMsg) end
  if frame==1 then log(main.mode..' '..tostring(self.devMode)..' '..self.versionNumber) end
  if frame==3 then
   main:SetMode("LIST")
   if self.zh then
    local old = DrawString
    DrawString=function(x,y,align,h,font,s,...)
     local str=self.zh.text(s)
     if type(str)=="string" then
      str=str:gsub("%^x%x%x%x%x%x%x",""):gsub("%^%d","")
      if str:find("%a%a") then seen[str]=true end
     end
     return old(x,y,align,h,font,s,...)
    end
   end
  end
  if frame==15 then
    local input=main.modes.LIST.controls.searchText
    input:SetText('火球A')
    input:OnKeyDown('LEFT')
    input:OnKeyDown('BACK')
    if self.chineseRenderer then assert(input.buf=='火A' and input.caret==4,'backspace') end
    input:SetText('火球A')
    input.caret=1
    input:OnKeyDown('DELETE')
    if self.chineseRenderer then assert(input.buf=='球A' and input.caret==1,'delete') end
    input:SetText('')
    if self.chineseRenderer then
     assert(self.chineseInput,'no native input handler')
     main.modes.LIST:SelectControl(input)
     -- Post WM_CHAR only to this test window. No global input or clipboard changes.
     local ffi=require("ffi")
     ffi.cdef[[
      void* glfwGetWin32Window(void*);
      int __stdcall PostMessageW(void*, unsigned int, uintptr_t, intptr_t);
     ]]
     local glfw=self.chineseInput[1]
     local window=glfw.glfwGetWin32Window(glfw.glfwGetCurrentContext())
     assert(window~=nil)
     local user=ffi.load("user32")
     assert(user.PostMessageW(window,0x102,0x706b,0)~=0)
     assert(user.PostMessageW(window,0x102,0x7403,0)~=0)
    end
  end
  if frame==20 and self.chineseRenderer then
   local input=main.modes.LIST.controls.searchText
   log('input='..input.buf)
   assert(input.buf=='火球','text callback failed')
   assert(DrawStringCursorIndex(16,"VAR","火球",17,2)==4)
   assert(DrawStringWidth(16,"VAR","^1火球")==32)
   local ctrl,paste=IsKeyDown,Paste
   IsKeyDown=function(k) return k=='CTRL' end
   Paste=function() return "中文" end
   input:OnKeyDown("v")
   IsKeyDown,Paste=ctrl,paste
   assert(input.buf=='火球中文','paste failed')
   local text=new("EditControl"):EditControl(nil,{0,0,240,90},"",nil,"%z",nil,nil,16)
   text:Insert("火球\r\n中文")
   assert(text.buf=="火球\n中文","multiline insert")
   text.sel=1
   text:ReplaceSel("替换")
   assert(text.buf=="替换" and text.caret==7,"selection")
   input:SetText('火球')
   local chars={}
   for cp=0x4e00,0x4e00+159 do chars[#chars+1]=require('lua-utf8').char(cp) end
   assert(DrawStringWidth(16,'VAR',table.concat(chars))==160*16)
   log('checked 160 glyph advances')
  end
  if frame>=21 and frame<=24 then
   if self.chineseRenderer then
    SetDrawLayer(1500)
    SetDrawColor(1,1,1)
    for y=0,4 do
     local row=''
     for i=0,31 do row=row..require('lua-utf8').char(0x4e00+y*32+i) end
     DrawString(0,160+28*y,'CENTER',24,'VAR',row)
    end
   end
   if frame==23 then TakeScreenshot() end
  end
  if self.zh and frame==25 then
   SetDPIScaleOverridePercent(125)
   main:OpenOptionsPopup()
  end
  if self.zh and frame==29 then main:ClosePopup() main:OpenAboutPopup(1) end
  if self.zh and frame==32 then
   main:ClosePopup()
   log("help at 125% "..main.screenW.."x"..main.screenH)
   SetDPIScaleOverridePercent(100)
  end
  if frame==33 then main:SetMode("BUILD",false,"Sample") end
  if frame==45 then
    local build=main.modes.BUILD
    log(main.mode)
    local raw=build:SaveDB('code')
    write('baseline.xml',raw)
    write('baseline.txt',common.base64.encode(Deflate(raw)):gsub("+","-"):gsub("/","_"))
    local out=build.calcsTab.mainOutput
    local values={}
    for k,v in pairs(out) do if type(v)=='number' then table.insert(values,tostring(k)..'='..string.format('%.17g',v)) end end
    table.sort(values)
    write('baseline-values.txt',table.concat(values,'\n'))
    log('outputs='..#values)
    if self.chineseRenderer then
     assert(self.zh.text("+16 to Evasion Rating")=="+16 点闪避值","passive stat")
     local gem=build.skillsTab.gemSlots[1].nameSpec
     gem.sortCache={canSupport={},dps={}}
     gem:BuildList("Fireball")
     local english=gem.list[1]
     gem:BuildList("火球")
     local cn=gem.list[1]
     assert(cn~='' and english==cn and gem.gems[cn].name=='Fireball','gem search mismatch')
     assert(gem.inactiveText('Fireball')=='火球')
     log('gem='..cn)
     local count=0
     local names=LoadModule("Localization/GemNames")
     for _,data in pairs(gem.gems) do
      local zh=names[data.name]
      if zh then
       assert(gem.inactiveText(data.name)==zh)
       assert(DrawStringWidth(16,'VAR',zh)>0)
       count=count+1
      end
     end
     log('selectable labels='..count)
     assert(count>900)
     local u=self.zhUpdate
     local tag="v999.1.1-zh.2"
     local asset="PoB2-zh-CN-"..tag..".zip"
     local release={draft=false,prerelease=false,tag_name=tag,published_at="test",assets={{name=asset,state="uploaded",
       browser_download_url="https://github.com/"..u.repo.."/releases/download/"..tag.."/"..asset,digest="sha256:"..string.rep("3",64)}}}
     assert(u.select(release)==tag)
     assert(not u.newer(u.version) and not u.newer("v999.1.1") and not u.newer("v0.0.1-zh.2"))
     release.draft=true
     assert(not u.select(release))
     release.draft,release.prerelease=false,true
     assert(not u.select(release))
     release.prerelease=false
     release.assets[1].digest="bad"
     assert(not u.select(release))
     local download=self.DownloadPage
     self.DownloadPage=function(_,url,callback,opts)
      assert(url=="https://api.github.com/repos/"..u.repo.."/releases/latest" and opts.strictSSL)
      callback({},"offline")
     end
     runCheck(self,true)
     assert(not self.updateAvailable and not self.updateErrMsg and not self.updateCheckRunning)
     release.assets[1].digest="sha256:"..string.rep("3",64)
     release.body="仅测试，不发布"
     self.DownloadPage=function(_,url,callback)
      callback({body=require("dkjson").encode(release)})
     end
     runCheck(self,true)
     self.DownloadPage=download
     assert(self.updateAvailable==tag and self.zhNotes==release.body,"update details")
     main:OpenUpdatePopup()
     main:ClosePopup()
     local path=GetRuntimePath().."/Update-"..u.version..".exe"
     local helper=io.open(path,"rb")
     if helper then
      helper:close()
      local spawn,quit,called,exited=SpawnProcess,Exit
      SpawnProcess=function(file,parameters)
       called=file==path and parameters:find(tag.." "..string.rep("3",64),1,true)==1
      end
      Exit=function() exited=true end
      self:ApplyUpdate(tag)
      SpawnProcess,Exit=spawn,quit
      assert(called and exited,"update invocation")
      log("helper invocation passed (mock process)")
     end
     self.updateAvailable=nil
     log("update source passed")
     assert(self.zh.text("Do you have Adrenaline?"):find("肾上腺素"))
     assert(self.zh.text("Is the enemy Unnerved?"):find("恐惧"))
     assert(self.zh.text("Is the enemy covered in Frost?"):find("冰霜缠身"))
     assert(self.zh.text("Enemy Skill Physical Overwhelm:"):find("物理镇压"))
     assert(self.zh.text("Acidic Concoction")=="酸性灵药")
     assert(DrawStringWidth(14,"VAR","New/Copy Custom")<=118,"custom loadout label exceeds its button")
     for _,line in ipairs({
      {"^x7F7F7F   Attack Damage: ^7217% of base","攻击伤害： ^7基础值的 217%"},
      {"^x7F7F7F   Cost Multiplier: ^7120%","消耗倍率： ^7120%"},
      {"^x7F7F7F   Cooldown Time: ^70.50 sec (5 uses)","冷却时间： ^70.50 秒（可使用 5 次）"},
      {"^xFFFF30Variant: Current (2 variants)","版本：当前（共 2 种）"},
      {"Requires allocation of node: The Unseen Path","需先分配天赋：无踪之道"},
      {"^78-17 (31.2 DPS)","8-17（每秒伤害 31.2）"},
     }) do assert(self.zh.text(line[1]):find(line[2],1,true),self.zh.text(line[1])) end
     local id="Metadata/Monsters/LeagueAbyss/Lightless/Cocoon3Spectre"
     build:OpenSpectreLibrary("spectre")
     local source=main.popups[1].controls.source
     assert(source:GetRowValue(1,1,id)=="暗光憎恶")
     assert(source:DoesEntryMatchFilters("暗光憎恶",id,1))
     assert(source:DoesEntryMatchFilters("lightless abomination",id,1))
     assert(not source:DoesEntryMatchFilters("火球",id,1))
     assert(build.data.minions[id].name=="Lightless Abomination")
     assert(self.zh.monster("Unknown monster")=="Unknown monster（译名待核）")
     main:ClosePopup()
     log("monster library, bilingual search and config statuses passed")
     local convert=LoadModule("Modules/ChineseItem")
     local helmet=[[物品类别: 头盔
稀有度: 稀有
刺荆 圆顶盔
卡马萨冠冕
--------
能量护盾: 199 (augmented)
--------
需求：
等级 75, 90 (augmented) 智慧
--------
物品等级: 81
--------
{ 前缀属性 "坚不可摧的" (等阶：1) — 能量护盾 }
能量护盾提高 93 (92-100)%
{ 后缀属性 "价值之" (等阶：5) }
属性需求降低 15%
{ 后缀属性 "闪亮之" (等阶：3) — 攻击 }
+18 (10-20) 命中值
照亮范围提高 5%
{ 后缀属性 "炉火之" (等阶：4) — 元素, 火焰, 抗性 }
火焰抗性 +30 (26-30)%]]
     local raw,unknown=convert(helmet)
     log(raw or unknown)
     assert(raw and #unknown==0,"helmet")
     local flat=helmet:gsub("\n"," ")
     assert(raw==convert(flat),"flat clipboard")
     local item=build.itemsTab:CreateDisplayItemFromRaw(flat,true)
     assert(item and item.baseName=="Kamasan Tiara" and item.itemLevel==81,"base")
     log(item:BuildRaw())
     log("ES="..tostring(item.armourData.EnergyShield).." Int="..tostring(item.requirements.intMod))
     assert(item.armourData.EnergyShield==199 and item.requirements.intMod==90 and #item.explicitModLines==5,"stats")
     assert(launch.zh.text(item.title)=="刺荆 圆顶盔","name")
     local partial,skipped=convert(helmet.."\n测试未知词缀 +999%")
     local other=build.itemsTab:CreateDisplayItemFromRaw(helmet.."\n测试未知词缀 +999%",true)
     assert(main.popups[1],"missing warning")
     main:ClosePopup()
     local warning={}
     for _,line in ipairs(build.itemsTab.displayItemTooltip.lines) do
      if line.text then warning[#warning+1]=line.text end
     end
     write("partial.txt",table.concat(warning,"\n"))
     assert(table.concat(warning):find("^1测试未知词缀",1,true) and table.concat(warning):find("未计入计算",1,true),"missing red warning")
     assert(#skipped==1 and other.explicitModLines[6].extra and other.armourData.EnergyShield==199,"partial")
     assert(launch.zh.text(other.explicitModLines[6].line)==skipped[1],"preserve")
     local ring=convert("稀有度: 普通 双玉戒指 -------- +15% 火焰与冰霜抗性")
     assert(ring and ring:find("FourRing13a") and not convert("稀有度: 普通 双玉戒指"),"ambiguous")
     assert(launch.zh.search("Two-Stone Ring"):find("双玉戒指"),"ring search")
     assert(launch.zh.text("93% increased Energy Shield")=="能量护盾提高 93%")
     for i,pair in ipairs({"火焰与冰霜","火焰与闪电","冰霜与闪电"}) do
      local source=assert(convert("稀有度: 普通 双玉戒指 -------- +15% "..pair.."抗性"))
      local result=new("Item"):Item(source)
      assert(result.base.id:find("FourRing13"..string.char(96+i)) and #result.implicitModLines==1,"ring "..i)
     end
     local viewer=build.treeTab.viewer
     for _,q in ipairs({"evasion","闪避"}) do
      viewer.searchParams={q}
      assert(viewer:DoesNodeMatchSearchParams(build,build.spec.nodes[13828]),"passive search "..q)
     end
     viewer.searchParams={}
     local db=build.itemsTab.controls.uniqueDB
     local found=false
     for name,candidate in pairs(main.uniqueDB.list) do
      if name:find("Ab Aeterno",1,true) then
       for _,q in ipairs({"Ab Aeterno","无始之时"}) do
        db.controls.search:SetText(q)
        assert(db:DoesItemMatchFilters(candidate),"unique search "..q)
       end
       found=true
       break
      end
     end
     assert(found,"empty unique list")
     db.controls.search:SetText("")
     log("clipboard and searches passed")
    end
  end
  if frame==48 then
   local raw=main.modes.BUILD:SaveDB('code')
   local skill=[[<SkillSet id="1"><Skill enabled="true" mainActiveSkill="1" includeInFullDPS="true">
    <Gem nameSpec="Fireball" gemId="Metadata/Items/Gem/SkillGemFireball" variantId="Fireball" level="5" quality="0" enabled="true" count="1"/>
   </Skill><Skill enabled="true" mainActiveSkill="1" includeInFullDPS="false">
    <Gem nameSpec="Skeletal Reaver" gemId="Metadata/Items/Gems/SkillGemSkeletalReaver" variantId="SkeletalReaver" level="10" quality="0" enabled="true" count="1"/>
   </Skill></SkillSet>]]
   local ring=[[<Item id="1">
Rarity: NORMAL
Two-Stone Ring
Base Type Id: Metadata/Items/Rings/FourRing13a
Implicits: 1
+15% to Fire and Cold Resistances
</Item>
<Item id="2">
Rarity: RARE
CNZE588BAE88D8620E59C86E9A1B6E79B94ZNC
Kamasan Tiara
Item Level: 81
Quality: 0
LevelReq: 75
Implicits: 0
93% increased Energy Shield
15% reduced Attribute Requirements
+18 to Accuracy Rating
5% increased Light Radius
+30% to Fire Resistance
CNZE6B58BE8AF95ZNC
</Item>]]
   raw=raw:gsub('characterLevelAutoMode="true"','characterLevelAutoMode="false"'):gsub('level="1" mainSocketGroup','level="81" mainSocketGroup')
   raw=raw:gsub('nodes="50459"','nodes="50459,13828"')
   raw=raw:gsub('<ConfigSet id="1">','<ConfigSet id="1"><Input name="conditionEnemyIgnited" boolean="true"/>')
   raw=raw:gsub('itemId="0" itemPbURL="" name="Helmet"','itemId="2" itemPbURL="" name="Helmet"')
   raw=raw:gsub('<SkillSet id="1"/>',skill)
   raw=raw:gsub('<ItemSet id="1"',function() return ring..'<ItemSet id="1"' end)
   raw=raw:gsub('itemId="0" itemPbURL="" name="Ring 1"','itemId="1" itemPbURL="" name="Ring 1"')
   main:SetMode("BUILD",false,"Example",raw)
  end
  if frame>=51 and frame<=59 then
   local b=main.modes.BUILD
   local tab=modes[frame-50]
   b.viewMode=tab
   if self.zh then
    local now=GetTime()
    if not started then started=now end
    if tab=="SKILLS" then
     SetViewport()
     local ctrl=b.skillsTab.gemSlots[1].nameSpec
     ctrl.tooltip:Clear(true)
     ctrl:AddGemTooltip(b.skillsTab.socketGroupList[1].gemList[1],true)
     local lines={}
     for _,line in ipairs(ctrl.tooltip.lines) do if line.text then lines[#lines+1]=line.text end end
     write("fireball.txt",table.concat(lines,"\n"))
     local w,h=GetVirtualScreenSize()
     SetDrawLayer(1500)
     ctrl.tooltip:Draw(460,70,100,24,{x=0,y=0,width=w,height=h})
    end
    if now-started<1150 then frame=frame-1
    else TakeScreenshot() started=nil log("capture "..tab) end
   end
  end
  if frame==60 then main.modes.BUILD.viewMode="TREE" end
  if frame==66 or frame==85 then
   local b=main.modes.BUILD
   local xml=b:SaveDB('code')
   local out=b.calcsTab.mainOutput
   log(('Resistances %s %s %s'):format(out.FireResist,out.ColdResist,out.LightningResist))
   assert(xml:find('nameSpec="Fireball"',1,true),'missing gem')
   assert(out.FireResist==-5 and out.ColdResist==-35 and out.LightningResist==-50,'wrong ring')
   assert(xml:find("SkeletalReaver") and xml:find("13828") and xml:find("conditionEnemyIgnited") and xml:find("CNZE6B58BE8AF95ZNC") and out.EnergyShield>=199, "lost fields")
   local values={}
   for k,v in pairs(out) do if type(v)=='number' then values[#values+1]=tostring(k)..'='..string.format('%.17g',v) end end
   table.sort(values)
   write(frame==66 and "example-values.txt" or "reloaded-values.txt",table.concat(values,"\n"))
   local code=common.base64.encode(Deflate(xml)):gsub("+","-"):gsub("/","_")
   if frame==66 then
    write('example.xml',xml)
    write('example.txt',code)
    local decoded=Inflate(common.base64.decode(code:gsub("-","+"):gsub("_","/")))
    assert(decoded==xml)
    main:SetMode("BUILD",false,"Example",decoded)
   else
    write('reloaded.xml',xml)
    if self.zh then
     local f=assert(io.open("fireball.txt","rb"))
     local tt=f:read("*a"):gsub("%^x%x%x%x%x%x%x",""):gsub("%^%d","")
     f:close()
     assert(tt:find("发射一个大型火球") and tt:find("发射 12 个投射物") and not tt:find("%a%a%a%a%a%a"),"fireball tooltip")
    end
    local leftover={}
    for k in pairs(seen) do leftover[#leftover+1]=k end
    table.sort(leftover)
    write("remaining.txt",table.concat(leftover,"\n"))
    saved=xml
    local function change(s) return s:gsub("FourRing13a","FourRing13b"):gsub("Fire and Cold Resistances","Fire and Lightning Resistances") end
    main:SetMode("BUILD",false,"Example",(change(saved)))
   end
  end
  if frame==103 or frame==121 then
   local out=main.modes.BUILD.calcsTab.mainOutput
   log(("ring %d: %s %s %s"):format(frame,out.FireResist,out.ColdResist,out.LightningResist))
   if frame==103 then
    assert(out.FireResist==-5 and out.ColdResist==-50 and out.LightningResist==-35,"ring b")
    main:SetMode("BUILD",false,"Example",(saved:gsub("FourRing13a","FourRing13c"):gsub("Fire and Cold Resistances","Cold and Lightning Resistances")))
   else
    assert(out.FireResist==-20 and out.ColdResist==-35 and out.LightningResist==-35,"ring c")
    log("done")
    Exit()
   end
  end
 end)
 if not ok then log(msg) Exit() end
end
