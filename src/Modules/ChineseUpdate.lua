local U = { version = "v0.26.0-zh.1", repo = "498531626/PathOfBuilding-PoE2-ZH" }
local function parts(tag)
	if type(tag) ~= "string" or #tag > 48 then return end
	local a,b,c,d=tag:match("^v(%d+)%.(%d+)%.(%d+)%-zh%.(%d+)$")
	if a then return {tonumber(a),tonumber(b),tonumber(c),tonumber(d)} end
end
function U.newer(tag)
	local localVersion, remote = parts(U.version), parts(tag)
	if not remote then return false end
	for i=1,4 do
		if localVersion[i] ~= remote[i] then return remote[i] > localVersion[i] end
	end
	return false
end
function U.select(release)
	if type(release)~="table" or release.draft~=false or release.prerelease~=false or
		not release.published_at or not U.newer(release.tag_name) or type(release.assets)~="table" then return end
	local tag=release.tag_name
	local name="PoB2-zh-CN-"..tag..".zip"
	for _,asset in ipairs(release.assets) do
		if asset.name==name and asset.state=="uploaded" and asset.browser_download_url=="https://github.com/"..U.repo.."/releases/download/"..tag.."/"..name then
			local hash=tostring(asset.digest):match("^sha256:([0-9a-f]+)$")
			if hash and #hash==64 then return tag,hash,tostring(release.body or "") end
		end
	end
	return nil,nil,nil,"新版本缺少可验证的汉化包"
end
return U
