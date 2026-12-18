-- Appended only inside the isolated verification copy. Never click actions or save a build.
local json = require("dkjson")
local out = assert(io.open("audit-events.jsonl","wb"))
local function emit(...)
 out:write(json.encode({...}),"\n")
end
local function plain(s)
 return (s:gsub("%^x%x%x%x%x%x%x",""):gsub("%^%d",""):gsub("%s+"," "):match("^%s*(.-)%s*$"))
end
local function useful(s)
 return s:find("%a%a") or s:find("[\128-\255]")
end
local function record(kind, page, key, source, translated, detail)
 if type(source)~="string" or not useful(source) then return end
 local result=translated or launch.zh.text(source)
 emit("text",kind,page,tostring(key),plain(source),plain(result),detail or "")
end

-- One application frame for each sample. Capture after the previous frame's mode switch.
local page,active,boxes,seen,controls
local function location()
 for level=3,10 do
  local info=debug.getinfo(level,"Sl")
  if not info then break end
  local file=info.short_src:gsub("\\","/"):match("([%w_]+/[%w_]+%.lua)$")
  if file and not file:find("ChineseText") then return file..":"..info.currentline end
 end
 return ""
end
local function measure(kind,id,s,available,height)
 if type(s)~="string" or not useful(s) or height<=0 then return end
 local width=DrawStringWidth(height,"VAR",s)
 if width>available+1 and available>0 then
  record("overflow",page,id,s,nil,kind.." "..math.ceil(width).." / "..math.floor(available).." px")
 end
end
local function inspect(c)
 if controls[c] then return end
 controls[c]=true
 local class=c._className
 local x,y=c:GetPos()
 local w,h=c:GetSize()
 local id=class.."@"..math.floor(x)..","..math.floor(y)
 emit("control",page,id)
 if c.tooltipText and not c.tooltipFunc then
  local ok,hint=pcall(c.GetProperty,c,"tooltipText")
  if ok then record("hint",page,id,hint) else emit("error",page,id,tostring(hint)) end
 end
 if class=="DropDownControl" then
  for index,value in ipairs(c.list) do
   local label,detail
   if type(value)=="table" then label,detail=value.label,value.detail else label=value end
   local option=id.."#"..index
   record("option",page,option,label)
   record("option",page,option,detail)
   local budget=w-h
   if type(detail)=="string" then budget=math.min(budget,w-24-DrawStringWidth(h-4,"VAR",detail)) end
   measure("dropdown",option,label,budget,h-4)
  end
 elseif class=="ButtonControl" or class=="LabelControl" or class=="CheckBoxControl" then
  local label=c:GetProperty("label")
  record("label",page,id,label)
  if type(label)~="string" or not useful(label) then return end
  local height=class=="ButtonControl" and h-4+2*(c.overSizeText or 0) or h
  if class=="ButtonControl" then measure("button",id,label,w-2,height) end
  if class=="CheckBoxControl" then height=w-4 end
  if height<=0 then return end
  local width=DrawStringWidth(height,"VAR",label)
  if class=="ButtonControl" then x=x+(w-width)/2; y=y+(h-height)/2 end
  if class=="CheckBoxControl" then x=c.labelRight and x+w+5 or x-5-width; y=y+2 end
  if x<0 or y<0 or x+width>main.screenW+2 or y+height>main.screenH+2 then
   record("bounds",page,id,label,nil,main.screenW.."x"..main.screenH)
  end
  for _,other in ipairs(boxes) do
   if math.min(x+width,other.right)-math.max(x,other.x)>3 and
      math.min(y+height,other.bottom)-math.max(y,other.y)>3 then
    record("overlap",page,id,label,nil,other.id.." "..plain(launch.zh.text(other.label)))
   end
  end
  boxes[#boxes+1]={x=x,y=y,right=x+width,bottom=y+height,id=id,label=label}
 end
end
local function hook()
 local old=DrawString
 DrawString=function(x,y,align,h,font,s,...)
  if active and type(s)=="string" and useful(s) and not seen[s] then
   seen[s]=true
   record("draw",page,location(),s)
  end
  return old(x,y,align,h,font,s,...)
 end
 -- Class methods are copied on inheritance, so wrap each distinct implementation once.
 local wrapped={}
 for _,class in pairs(common.classes) do
  local draw=class.Draw
  if draw and (class._className=="DropDownControl" or class._className=="ButtonControl"
        or class._className=="LabelControl" or class._className=="CheckBoxControl") then
   wrapped[draw]=wrapped[draw] or function(ctrl,...)
    if active then inspect(ctrl) end
    return draw(ctrl,...)
   end
   class.Draw=wrapped[draw]
  end
 end
end

local function scanData(b)
 local tt=new("Tooltip"):Tooltip()
 local original=tt.AddLine
 local group,id,total,errors
 tt.AddLine=function(self,size,s,...)
  if type(s)=="string" then
   for line in s:gmatch("[^\n]+") do record("tooltip",group,id,line) end
  end
  return original(self,size,s,...)
 end
 local function scan(name,values,fn)
  group,total,errors=name,0,0
  for key,obj in pairs(values) do
   id=tostring(key)
   tt:Clear(true)
   total=total+1
   local ok,err=pcall(fn,obj,key)
   if not ok then
    errors=errors+1
    emit("error",name,id,tostring(err))
   end
  end
  emit("count",name,total,errors)
  out:flush()
 end
 local viewer=b.treeTab.viewer
 -- Skip expensive build comparisons, keep the actual tooltip and mod rendering logic.
 viewer.showStatDifferences=false
 b.itemsTab.showStatDifferences=false
 scan("TREE",b.spec.nodes,function(node)
  id=id.." "..(node.dn or "")
  viewer:AddNodeTooltip(tt,node,b,0)
 end)
 local renderer=LoadModule("Classes/GemTooltip")
 scan("GEMS",b.data.gems,function(gem)
  id=id.." "..gem.name
  local instance={level=b.skillsTab:ProcessGemLevel(gem),quality=0,count=1,enabled=true,
   enableGlobal1=true,enableGlobal2=true,gemId=gem.id,nameSpec=gem.name,skillId=gem.grantedEffectId,
   gemData=gem,corruptLevel=b.skillsTab.defaultCorruptionLevel,corrupted=false}
  renderer.AddGemTooltip(tt,b,instance,{includeBuildPlannerNote=true})
 end)
 local function itemTooltip(item)
  b.itemsTab:AddItemTooltip(tt,item,nil,true)
  for i,v in ipairs(item.variantList or {}) do record("variant",group,id.." #"..i,v) end
  for _,key in ipairs({"implicitModLines","explicitModLines","enchantModLines","runeModLines"}) do
   for i,mod in ipairs(item[key] or {}) do record("modifier",group,id.." "..key.." #"..i,mod.line) end
  end
 end
 scan("UNIQUE",main.uniqueDB.list,itemTooltip)
 scan("RARE",main.rareDB.list,itemTooltip)
 scan("BASE",b.data.itemBases,function(base,key) record("base",group,id,base.name or key) end)
 scan("EFFECTS",b.data.skills,function(effect)
  record("effect",group,id,effect.name)
  record("effect",group,id,effect.description)
 end)
 scan("CONFIG",require("Modules.ConfigOptions"),function(row)
  id=row.var or id
  for _,key in ipairs({"label","tooltip","title","text","section"}) do record("config",group,id,row[key]) end
  if type(row.list)=="table" then
   for _,v in ipairs(row.list) do record("config",group,id,type(v)=="table" and v.label or v) end
  end
 end)
 local list=new("MinionListControl"):MinionListControl(nil,{0,0,210,230},b.data,{},nil,"",false)
 scan("MONSTERS",b.data.spectres,function(m,key)
  id=id.." "..m.name
  list:AddValueTooltip(tt,1,key)
 end)
 local count=0
 for line in io.lines("audit-input.jsonl") do
  local row=assert(json.decode(line))
  count=count+1
  record(row[1],row[2],row[3],row[4])
 end
 emit("count","SOURCE",count,0)
end

function launch:CheckForUpdate() end
local originalFrame=launch.OnFrame
local frame,idx,start,shot=0,0,nil,false
local screens={
 {"LIST"}, {"IMPORT"},{"NOTES"},{"CONFIG"},{"TREE"},{"SKILLS"},{"ITEMS"},{"CALCS"},{"PARTY"},{"COMPARE"},
 {"SAVE_AS",function(b) b:OpenSaveAsPopup() end},
 {"LOADOUTS",function(b) b:OpenBuildSetManagePopup() end},
 {"SKILL_SETS",function(b) b.skillsTab:OpenSkillSetManagePopup() end},
 {"ITEM_SETS",function(b) b.itemsTab:OpenItemSetManagePopup() end},
 {"CONFIG_SETS",function(b) b.configTab:OpenConfigSetManagePopup() end},
 {"SPECTRES",function(b) b:OpenSpectreLibrary("spectre") end},
 {"BEASTS",function(b) b:OpenSpectreLibrary("beast") end},
 {"OPTIONS",function() main:OpenOptionsPopup() end},
 {"HELP",function() main:OpenAboutPopup(1) end},
}
local function step(self)
 if frame==0 then hideTestWindow() end
 active=start and not shot and GetTime()-start>1100
 if active then seen,boxes,controls={},{},{} end
 originalFrame(self)
 if self.promptMsg then error(self.promptMsg) end
 frame=frame+1
 if frame==4 then hook(); main:SetMode("LIST") end
 if frame<12 then return end
 if active then
  TakeScreenshot()
  emit("screen",page,main.screenW,main.screenH)
  out:flush()
  shot=true
  active=false
  return
 end
 if start and not shot then return end
 if idx==1 and main.mode~="BUILD" then
  if shot then
   main:SetMode("BUILD","example.xml","Example")
   shot=false
   start=nil
  end
  return
 end
 if idx==1 and (main.uniqueDB.loading or main.rareDB.loading) then return end
 if idx>0 and screens[idx][2] then
  assert(main.popups[1],"missing popup "..page)
  main:ClosePopup()
 end
 idx=idx+1
 local b=main.modes.BUILD
 if not screens[idx] then
  scanData(b)
  emit("done")
  out:close()
  Exit()
  return
 end
 page=screens[idx][1]
 if screens[idx][2] then screens[idx][2](b)
 elseif idx>1 then b.viewMode=page end
 start,shot=GetTime(),false
end
function launch:OnFrame()
 local ok,err=pcall(step,self)
 if not ok then
  out:write(json.encode({"fatal",page or "",tostring(err)}),"\n")
  out:close()
  Exit()
 end
end
