-- Keep upstream IDs, mod lines, expressions and saved values in their original language.
local db = LoadModule("Localization/Catalog")
local ui = LoadModule("Localization/Interface")
local gems = LoadModule("Localization/GemNames")
local L = { db = db, gems = gems }
ui["Do you have Adrenaline?"] = "你有"..db.buffs.Adrenaline.."吗？"
ui["This will enable the Adrenaline buff, which grants:"] = "启用"..db.buffs.Adrenaline.."后获得以下效果："
ui["Is the enemy Unnerved?"] = "敌人是否处于"..db.buffs.Unnerve.."状态？"
ui["Unnerved enemies take 10% increased Spell Damage."] = "处于"..db.buffs.Unnerve.."状态的敌人受到的法术伤害提高 10%。"
ui["Is the enemy covered in Frost?"] = "敌人是否处于"..db.buffs["Covered in Frost"].."状态？"
ui["Covered in Frost applies the following to the enemy:"] = db.buffs["Covered in Frost"].."对敌人造成以下影响："
ui["Physical Overwhelm"] = "物理"..db.keywords.Overwhelm

-- Monster names can overlap other game terms. Resolve them only in minion controls.
function L.monster(name)
	return db.monsters[name] or (name.."（译名待核）")
end
local function lookup(s)
	if s:match("^%u%u+$") and #s>3 then s=s:sub(1,1)..s:sub(2):lower() end
	return gems[s] or ui[s] or db.areas[s] or db.bases[s] or db.unique[s] or db.classes[s] or db.passives[s]
		or db.treeStats[s] or db.tags[s] or db.keywords[s] or db.descriptions[s] or db.stats[s]
end

local reverse, ambiguous = {}, {}
local function shape(s)
	return (s:gsub("%s+", ""))
end
for en, cn in pairs(db.stats) do
	local id = shape(cn)
	if reverse[id] and reverse[id] ~= en then ambiguous[id] = true end
	reverse[id] = en
end

local function substitute(s, dict, chinese)
	local numbers = {}
	local function save(n)
		numbers[#numbers+1] = n
		return "#"
	end
	local key = s:gsub("%d+%.?%d*", save)
	if chinese then
		key = shape(key)
		if ambiguous[key] then return end
	end
	local template = dict[key]
	if not template then return end
	local i = 0
	local result = template:gsub("#", function()
		i = i + 1
		return numbers[i]
	end)
	if i == #numbers then return result end
end
function L.modToEnglish(s)
	return substitute(s, reverse, true)
end

local statuses = {Blinded="Blind",Burning="Burning",Chilled="Chill",Crushed="Crushed",Dazed="Daze",
	Frozen="Freeze",Ignited="Ignite",Intimidated="Intimidate",Maimed="Maim",Pinned="Pinned",
	Shocked="Shock",["covered in Ash"]="Covered In Ash"}
local function phrase(s)
	if s:find("%^") then return ui[s] end
	local v = lookup(s)
	if v then return v end
	if s:find("%d") then
		v = substitute(s, db.stats)
		if v then return v end
	end
	local pct = s:match("^([%d%.%-()]+%%) of base$")
	if pct then return "基础值的 "..pct end
	local seconds,uses = s:match("^([%d%.%-()]+) sec %(([%d%-()]+) uses%)$")
	if seconds then return seconds.." 秒（可使用 "..uses.." 次）" end
	local damage,dps = s:match("^(.-)%s*%(([%d%.]+) DPS%)$")
	if dps then return damage.."（每秒伤害 "..dps.."）" end
	local variant,n = s:match("^Variant: (.+) %((%d+) variants%)$")
	if variant then return "版本："..(lookup(variant) or variant).."（共 "..n.." 种）" end
	local title,class,used = s:match("^(.-) %(([^,]+), (%d+) points%)$")
	if title and db.classes[class] then
		return (title=="Default" and ui.Default or title).."（"..db.classes[class].."，"..used.." 点）"
	end
	local progress=s:match("^Act: Act (%d+)$")
	if progress then return "章节：第"..progress.."幕" end
	local act=s:match("^%(Act (%d+)%)$")
	if act then return "（第"..act.."幕）" end
	local shield = s:match("^Energy Shield: (%d+%%) of base Life$")
	if shield then return "能量护盾：基础生命的 "..shield end
	local source = s:match("^from (.+)$")
	if source and lookup(source) then return "来自"..lookup(source) end
	local points = s:match("^(%d+) points to node$")
	if points then return "需要 "..points.." 点" end
	local level = s:match("^(%d+) %(level from gem%)$")
	if level then return level.."（宝石等级）" end
	local equip=s:match("^Equipping this item in (.-) will give you:")
	local remove=s:match("^Removing this item from (.-) will give you:")
	if equip or remove then
		local slot=equip or remove
		return (equip and "装备到" or "从")..(phrase(slot) or slot)..(equip and "后的变化：" or "移除后的变化：")
	end
	local status = s:match("^Is the enemy (.-)%?$")
	if status and statuses[status] then return "敌人是否处于"..db.keywords[statuses[status]].."状态？" end
	local chapter, n, area = s:match("^(%a+) (%d+): (.+)$")
	if chapter and (chapter=="Act" or chapter=="Interlude") then
		return (chapter=="Act" and "第"..n.."幕" or "幕间"..n).."："..(db.areas[area] or area.."（译名待核）")
	end
	local from, to = s:match("^([%d%.]+) to ([%d%.]+)$")
	if from then return from.." 至 "..to end
	local value,unit=s:match("^([%+%-]?[%d%.]+%%?) (.+)$")
	if value then
		if unit=="Warnings" then return value.." 条警告" end
		if unit=="ms" then return value.." 毫秒" end
		if unit=="sec" then return value.." 秒" end
		local key, pct=unit:match("^(.-) (%(.-%))$")
		if lookup(key or unit) then return value.." "..lookup(key or unit)..(pct or "") end
	end
	local slot,num,endmark=s:match("^(.-) (%d+)(:?)$")
	if slot and lookup(slot) then return lookup(slot)..num..(endmark==":" and "：" or "") end
	local enemy=s:match("^Enemy (.+)$")
	if enemy then
		local skill=enemy:match("^Skill (.+)$")
		local translated=phrase(skill or enemy)
		if translated then return (skill and "敌方技能" or "敌人")..translated end
	end
	local label, tail = s:match("^([^:]+):%s*(.*)$")
	if label and lookup(label) then
		return lookup(label) .. "：" .. (lookup(tail) or tail)
	end
	if s:find(", ",1,true) then
		local tags={}
		for tag in s:gmatch("[^,]+") do
			local key=tag:match("^%s*(.-)%s*$")
			if not db.tags[key] then tags={} break end
			tags[#tags+1]=db.tags[key]
		end
		if #tags>0 then return table.concat(tags,"、") end
	end
	local name, base = s:match("^(.-), (.+)$")
	if name and db.bases[base] then return (db.unique[name] or (db.pending[name] and name.."（译名待核）" or name)).."，"..db.bases[base] end
	local a,b = s:match("^Act (%d+) (.+)$")
	if a then return "第"..a.."幕 "..b end
	if db.pending[s] then return s.."（待翻译，译名未核实）" end
end

local cache, size = {}, 0
local function fragment(s)
	local left, core, right = s:match("^(%s*)(.-)(%s*)$")
	return left .. (phrase(core) or core) .. right
end
function L.text(text)
	if type(text) ~= "string" or not text:find("%a") or #text > 4096 then return text end
	if cache[text] then return cache[text] end
	local original = text
	text = text:gsub("CNZ([0-9A-F]+)ZNC", function(hex)
		if #hex%2 ~= 0 then return end
		local value = hex:gsub("..",function(b) return string.char(tonumber(b,16)) end)
		local ok, n=pcall(require("lua-utf8").len,value)
		if value:find("[%c]") or not ok or not n then return end
		value=value:gsub("%^","＾")
		return value
	end)
	text = text:gsub(" per point%]", " 每点]"):gsub("%(FullDPS%)","（计入总每秒伤害）")
	text = text:gsub("Is the enemy (%^x%x%x%x%x%x%x)(%a+)%?", function(color, status)
		local id=statuses[status]
		if id then return "敌人是否处于"..color..db.keywords[id].."^7状态？" end
	end):gsub("Enemy (%^x%x%x%x%x%x%x)","敌人%1")
	text = text:gsub("20%% increased %^x3F6DB3Cold %^7Damage taken","受到的^x3F6DB3冰霜^7伤害提高 20%%")
	local translated = phrase(text)
	if not translated then
		-- Keep escape sequences in their original order.
		translated = text:gsub("(%^x%x%x%x%x%x%x)", "\1%1\1"):gsub("(%^%d)", "\1%1\1")
		translated = translated:gsub("[^\1\n]+", function(chunk)
			if chunk:sub(1,1) == "^" then return chunk end
			return fragment(chunk)
		end):gsub("\1","")
	end
	if size > 16000 then cache, size = {}, 0 end
	cache[original], size = translated, size + 1
	return translated
end
function L.search(s, translated)
	translated = translated or L.text(s)
	if s == translated then return s:lower() end
	return s:lower().."\n"..translated:lower()
end
function L.pending(s)
	local tr = L.text(s)
	if tr == s and s:find("%a%a") and not s:find("[\128-\255]") then
		return s .. "（待翻译，译名未核实）"
	end
	return tr
end

-- No spaces are required between Chinese glyphs. Never split a color or a UTF-8 character.
function L.wrap(s, height, width)
	local rows, chunks, used, pos = {}, {}, 0, 1
	while pos <= #s do
		local code = s:match("^%^x%x%x%x%x%x%x", pos) or s:match("^%^%d", pos)
		local ch = code or s:match("^.[\128-\191]*",pos)
		local advance = code and 0 or DrawStringWidth(height,"VAR",ch)
		if used > 0 and used + advance > width or ch == "\n" then
			rows[#rows+1] = table.concat(chunks)
			chunks, used = {}, 0
		end
		if ch ~= "\n" then
			chunks[#chunks+1] = ch
			used = used + advance
		end
		pos = pos + #ch
	end
	rows[#rows+1] = table.concat(chunks)
	return rows
end
return L
