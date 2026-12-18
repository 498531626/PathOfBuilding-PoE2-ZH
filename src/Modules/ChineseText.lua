-- Keep the native renderer for ASCII. The edit controls use 1-based byte offsets.
local utf8 = require("lua-utf8")
local draw, measure, hit = DrawString, DrawStringWidth, DrawStringCursorIndex
local pages, extra = {}, {}
local index = 0x5200 + 64 + 96
for _, cp in utf8.codes("—–‘’“”…·℃×") do
	extra[cp], index = index, index + 1
end

-- Same slot ordering as tools/zh-CN/glyphs.py.
local function slot(cp)
	if cp >= 0x4e00 and cp < 0xa000 then return cp - 0x4e00 end
	if cp >= 0x3000 and cp < 0x3040 then return cp - 0x3000 + 0x5200 end
	if cp >= 0xff01 and cp < 0xff61 then return cp - 0xff01 + 0x5240 end
	return extra[cp]
end

local function glyph(id, x, y, height)
	local size = height <= 17 and 16 or 24
	local step = size + 2
	local cols = math.floor(4096 / step)
	local rows = math.ceil(index / cols)
	local col, row = id % cols, math.floor(id / cols)
	if not pages[size] then
		local image = NewImageHandle()
		image:Load("Localization/zh-" .. size .. ".png", "CLAMP")
		pages[size] = image
	end
	local pad = height / size
	DrawImage(pages[size], x - pad, y - pad, step * pad, step * pad,
		col / cols, row / rows, (col + 1) / cols, (row + 1) / rows)
end

local function mixed(s)
	return type(s) == "string" and s:find("[\128-\255]")
end

-- Consume formatting escapes without advancing. All operations share the same widths.
local function lineLayout(s, h, font, x, y, target)
	local i, width = 1, 0
	while i <= #s do
		local escape = s:match("^%^x%x%x%x%x%x%x", i) or s:match("^%^%d", i)
		if escape then
			if x then SetDrawColor(escape) end
			i = i + #escape
		else
			local ch = s:match("^[\240-\244][\128-\191][\128-\191][\128-\191]", i)
				or s:match("^[\224-\239][\128-\191][\128-\191]", i)
				or s:match("^[\194-\223][\128-\191]", i) or s:sub(i,i)
			-- A clipped label can end in the middle of a code point.
			if #ch == 1 and ch:byte() > 127 then ch = "?" end
			local id = #ch > 1 and slot(utf8.codepoint(ch)) or nil
			local advance = id and h or measure(h, font, ch)
			if target and target < width + advance * 0.5 then return i end
			if x then
				if id then
					glyph(id, x + width, y, h)
				else
					draw(x + width, y, "LEFT", h, font, ch)
				end
			end
			width = width + advance
			i = i + #ch
		end
	end
	return target and (#s + 1) or width
end

function DrawStringWidth(h, font, text)
	if not mixed(text) then return measure(h, font, text) end
	local maxWidth = 0
	for line in (text .. "\n"):gmatch("([^\n]*)\n") do
		maxWidth = math.max(maxWidth, lineLayout(line, h, font))
	end
	return maxWidth
end

function DrawStringCursorIndex(h, font, text, cx, cy)
	if not mixed(text) then return hit(h, font, text, cx, cy) end
	local start = 0
	for line in (text .. "\n"):gmatch("([^\n]*)\n") do
		if cy < h then return start + lineLayout(line, h, font, nil, nil, cx) end
		start, cy = start + #line + 1, cy - h
	end
	return #text + 1
end

function DrawString(left, top, align, h, font, text)
	if not mixed(text) then return draw(left, top, align, h, font, text) end
	local r, g, b, a = GetDrawColor()
	local screen = GetVirtualScreenSize()
	for line in (text .. "\n"):gmatch("([^\n]*)\n") do
		local x = left
		if align ~= "LEFT" then
			local w = lineLayout(line, h, font)
			if align == "CENTER_X" then x = left - w / 2
			elseif align == "CENTER" then x = left + (screen - w) / 2
			elseif align == "RIGHT_X" then x = left - w
			elseif align == "RIGHT" then x = screen - left - w end
		end
		lineLayout(line, h, font, x, top)
		top = top + h
	end
	if r then SetDrawColor(r, g, b, a) end
end

launch.zh.draw, launch.zh.width = DrawString, DrawStringWidth
function DrawString(left, top, align, h, font, text)
	return launch.zh.draw(left, top, align, h, font, launch.zh.text(text))
end
function DrawStringWidth(h, font, text)
	return launch.zh.width(h, font, launch.zh.text(text))
end

-- The native key-name handler drops non-ASCII text. Keep it for ASCII shortcuts.
local function installInput()
	local ok, ffi = pcall(require, "ffi")
	if not ok or ffi.os ~= "Windows" then return end
	local loaded, glfw = pcall(ffi.load, "glfw3")
	if not loaded then return end
	ffi.cdef[[
		typedef void (*ChineseCharHandler)(void*, unsigned int);
		void* glfwGetCurrentContext(void);
		ChineseCharHandler glfwSetCharCallback(void*, ChineseCharHandler);
	]]
	local window = glfw.glfwGetCurrentContext()
	if window == nil then return end
	local original
	local handler = ffi.cast("ChineseCharHandler", function(handle, cp)
		if cp < 128 then
			if original ~= nil then original(handle, cp) end
		elseif cp <= 0x10ffff and (cp < 0xd800 or cp > 0xdfff) then
			launch:OnChar(utf8.char(cp))
		end
	end)
	original = glfw.glfwSetCharCallback(window, handler)
	launch.chineseInput = { glfw, handler }
end
installInput()
launch.chineseRenderer = true
