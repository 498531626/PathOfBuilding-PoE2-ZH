-- Convert the clipboard only. All valid stats still go through Item and ModParser.
local L = launch.zh
local function index(t)
	local out = {}
	for en, cn in pairs(t) do
		if out[cn] == nil then out[cn] = en else out[cn] = false end
	end
	return out
end
local bases, uniques = index(L.db.bases), index(L.db.unique)
local rarity = { ["普通"]="NORMAL", ["魔法"]="MAGIC", ["稀有"]="RARE", ["传奇"]="UNIQUE" }
local function trim(s) return s:match("^%s*(.-)%s*$") end
local function shape(s)
	return s:gsub("%([%d%.]+%-[%d%.]+%)","#"):gsub("%d+%.?%d*","#")
end
-- Upstream's item reader replaces non-ASCII bytes with '?'. Opaque unsupported
-- lines survive a round trip through the English client without becoming stats.
local function preserve(s,unsupported)
	return (unsupported and "CNZU" or "CNZ")..s:gsub(".",function(ch) return ("%02X"):format(ch:byte()) end).."ZNC"
end
local function convert(raw)
	if not raw or not raw:find("稀有度",1,true) or raw:match("^Rarity:") then return raw end
	if #raw > 65536 then return nil,"装备文本过长" end
	local parts = {}
	for block in (raw:gsub("\r",""):gsub("：",":").."--------"):gmatch("(.-)%-%-%-%-%-%-%-%-") do
		parts[#parts+1] = trim(block)
	end
	local kind,name = parts[1]:match("稀有度:%s*(%S+)%s+(.+)")
	local rank = rarity[kind]
	if not rank then return nil,"无法确认装备稀有度" end
	local base, title, best
	for cn, en in pairs(bases) do
		if en and data.itemBasesByName[en] and #cn > (best or 0) then
			local at = rank=="MAGIC" and name:find(cn,1,true) or name:sub(-#cn)==cn and #name-#cn+1
			if at and (rank=="MAGIC" or at+#cn>#name) then
				base, title, best = en, trim(name:sub(1,at-1)), #cn
			end
		end
	end
	if not base then return nil,"无法唯一确认装备底材，请检查名称" end
	local out = {"Rarity: "..rank}
	if rank=="RARE" or rank=="UNIQUE" then
		out[#out+1] = rank=="UNIQUE" and uniques[title] or preserve(title~="" and title or name)
	end
	out[#out+1] = base
	local mods, implicit, missing = {}, {}, {}
	local function add(s, forced)
		s=trim(s)
		if s=="" then return end
		if s=="已腐化" then out[#out+1]="Corrupted" return end
		if s:find("^未鉴定") then out[#out+1]="Unidentified" return end
		local line = trim(s:gsub("(%d)%s*%([+-]?[%d%.]+%s*%-%s*[+-]?[%d%.]+%)","%1"):gsub("%(implicit%)",""))
		local en=L.modToEnglish(line)
		if en then
			local list, extra = modLib.parseMod(en)
			if list and not extra then
				local into = (forced or s:find("(implicit)",1,true)) and implicit or mods
				into[#into+1]=en
				return
			end
		end
		-- The chat or a web page may have flattened multiple lines.
		for i in line:gmatch("()%s+") do
			if #line>1500 then break end
			if L.modToEnglish(line:sub(1,i-1)) and L.modToEnglish(line:sub(i+1)) then
				add(line:sub(1,i-1),forced)
				add(line:sub(i+1),forced)
				return
			end
		end
		missing[#missing+1]=s
		mods[#mods+1]=preserve(s,en~=nil)
	end
	local quality = 0
	for i=2,#parts do
		local part=parts[i]
		local level = part:match("^物品等级:%s*(%d+)")
		if level then
			out[#out+1]="Item Level: "..level
		elseif part:find("^需求:") then
			local req=part:match("等级%s*(%d+)")
			if req then out[#out+1]="LevelReq: "..req end
		elseif part:find("^品质:") or part:find("^能量护盾:") or part:find("^护甲:") or part:find("^闪避值:") or part:find("^物理伤害:") then
			quality=part:match("品质:%s*%+?(%d+)") or quality
		else
			local forced=false
			for row in part:gsub("(%b{})","\n%1\n"):gmatch("[^\n]+") do
				if row:match("^%b{}$") then
					forced=row:find("固有",1,true) or row:find("基底",1,true)
				else
					add(row,forced)
				end
			end
		end
	end
	local candidates=data.itemBasesByName[base]
	local selected, count=nil,0
	for _, b in ipairs(candidates) do
		if b.implicit then
			for _, rows in ipairs({implicit,mods}) do
				for i, line in ipairs(rows) do
					if shape(b.implicit)==shape(line) then
						selected={base=b,rows=rows,index=i}
						count=count+1
					end
				end
			end
		end
	end
	if count==1 then
		out[#out+1]="Base Type Id: "..selected.base.id
		if selected.rows==mods then implicit[#implicit+1]=table.remove(mods,selected.index) end
	elseif #candidates>1 then
		return nil,"同名底材无法区分，请保留固有词缀"
	end
	out[#out+1]="Quality: "..quality
	out[#out+1]="Implicits: "..#implicit
	for _,rows in ipairs({implicit,mods}) do
		for _,line in ipairs(rows) do out[#out+1]=line end
	end
	return table.concat(out,"\n"), missing
end
return convert
