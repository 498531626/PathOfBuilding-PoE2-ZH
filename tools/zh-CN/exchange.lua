-- This runs inside the unmodified engine, once per leg of the exchange.
local function read(path)
 local f=assert(io.open(path,"rb"))
 local value=f:read("*a")
 f:close()
 return value
end
local function write(path,s)
 local f=assert(io.open(path,"wb"))
 f:write(s)
 f:close()
end
function launch:CheckForUpdate() end
local originalFrame=launch.OnFrame
local frame=0
function launch:OnFrame()
 if frame==0 then hideTestWindow() end
 originalFrame(self)
 frame=frame+1
 local ok,err=pcall(function()
  if self.promptMsg then error(self.promptMsg) end
  if frame==4 then main:SetMode("LIST") end
  if frame==12 then main:SetMode("BUILD","in.xml","Example") end
  if frame==30 or frame==50 then
   local b=main.modes.BUILD
   local raw=b:SaveDB("code")
   local ext=frame==30 and "xml" or "txt"
   assert(raw:find("CNZE6B58BE8AF95ZNC") and raw:find("SkeletalReaver") and raw:find("13828"))
   local out=b.calcsTab.mainOutput
   local values={}
   for k,v in pairs(out) do if type(v)=="number" then values[#values+1]=tostring(k).."="..string.format("%.17g",v) end end
   table.sort(values)
   write("out-"..ext.."-values.txt",table.concat(values,"\n"))
   if frame==30 then
    write("out.xml",raw)
    local code=read("in.txt")
    main:SetMode("BUILD",false,"Example",Inflate(common.base64.decode(code:gsub("-","+"):gsub("_","/"))))
   else
    write("out.txt",common.base64.encode(Deflate(raw)):gsub("+","-"):gsub("/","_"))
    write("exchange.log","done")
    Exit()
   end
  end
 end)
 if not ok then write("exchange.log",tostring(err)) Exit() end
end
