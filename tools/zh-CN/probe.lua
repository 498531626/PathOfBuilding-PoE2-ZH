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
function launch:CheckForUpdate() end
local originalFrame=launch.OnFrame
function launch:OnFrame()
 originalFrame(self)
 frame=frame+1
 local ok,msg=pcall(function()
  if self.promptMsg then error(self.promptMsg) end
  if frame==1 then log(main.mode..' '..tostring(self.devMode)..' '..self.versionNumber) end
  if frame==3 then main:SetMode("LIST") end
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
  if frame==26 then main:SetMode("BUILD",false,"Sample") end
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
    end
  end
  if frame==48 then
   local raw=main.modes.BUILD:SaveDB('code')
   local skill=[[<SkillSet id="1"><Skill enabled="true" mainActiveSkill="1">
    <Gem nameSpec="Fireball" gemId="Metadata/Items/Gem/SkillGemFireball" variantId="Fireball" level="5" quality="0" enabled="true" count="1"/>
   </Skill></SkillSet>]]
   local ring=[[<Item id="1">
Rarity: NORMAL
Two-Stone Ring
Base Type Id: Metadata/Items/Rings/FourRing13a
Implicits: 1
+15% to Fire and Cold Resistances
</Item>]]
   raw=raw:gsub('<SkillSet id="1"/>',skill)
   raw=raw:gsub('<ItemSet id="1"',function() return ring..'<ItemSet id="1"' end)
   raw=raw:gsub('itemId="0" itemPbURL="" name="Ring 1"','itemId="1" itemPbURL="" name="Ring 1"')
   main:SetMode("BUILD",false,"Example",raw)
  end
  if frame==66 or frame==85 then
   local b=main.modes.BUILD
   local xml=b:SaveDB('code')
   local out=b.calcsTab.mainOutput
   log(('Resistances %s %s %s'):format(out.FireResist,out.ColdResist,out.LightningResist))
   assert(xml:find('nameSpec="Fireball"',1,true),'missing gem')
   assert(out.FireResist==-35 and out.ColdResist==-35 and out.LightningResist==-50,'wrong ring')
   local code=common.base64.encode(Deflate(xml)):gsub("+","-"):gsub("/","_")
   if frame==66 then
    write('example.xml',xml)
    write('example.txt',code)
    local decoded=Inflate(common.base64.decode(code:gsub("-","+"):gsub("_","/")))
    assert(decoded==xml)
    main:SetMode("BUILD",false,"Example",decoded)
   else
    write('reloaded.xml',xml)
    log('done')
    Exit()
   end
  end
 end)
 if not ok then log(msg) Exit() end
end
