]====]
local fn, err = loadstring(source, "=NinetyNineNights")
if not fn then
	return warn("[99 Nights] " .. tostring(err))
end
pcall(function()
	if not isfolder("Potent/scripts") then
		makefolder("Potent/scripts")
	end
	writefile("Potent/scripts/NinetyNineNights.lua", source)
	-- The hub loader picks the script by game id from this list.
	local http = game:GetService("HttpService")
	local ok, games = pcall(function()
		return http:JSONDecode(readfile("Potent/games.json"))
	end)
	games = ok and type(games) == "table" and games or {}
	games["7326934954"] = "NinetyNineNights"
	writefile("Potent/games.json", http:JSONEncode(games))
end)
getgenv().N99Compile = "ok-@V@"
fn()
