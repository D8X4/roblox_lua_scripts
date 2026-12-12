--// Services
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local VirtualInputManager = game:GetService("VirtualInputManager")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local lp = Players.LocalPlayer
local playerGui = lp and lp:FindFirstChild("PlayerGui")
if not playerGui and lp then
	pcall(function() playerGui = lp:WaitForChild("PlayerGui", 10) end)
end

for _, container in ipairs({playerGui, CoreGui}) do
	if container then
		pcall(function()
			local old = container:FindFirstChild("WarTycoonGui")
			if old then old:Destroy() end
		end)
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "WarTycoonGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 100
gui.IgnoreGuiInset = true
gui.Parent = playerGui or CoreGui

local TycoonsFolder = Workspace:FindFirstChild("Tycoon") and Workspace.Tycoon:FindFirstChild("Tycoons")
if not TycoonsFolder then
	pcall(function()
		TycoonsFolder = Workspace:WaitForChild("Tycoon", 10):WaitForChild("Tycoons", 10)
	end)
end

local State = {
	AutoBuyCash = false,
	AutoBuyMedals = false,
	AutoBuyRebirth = false,
	BuySpeed = 0.5,
	CollectInterval = 3,
	HideRobux = true,
	HideSpecial = true,
	AutoPump = false,
	PumpTime = 20,
	Pumping = false,
	AntiAFK = false,
	OilSell = false,
	OilUpgrade = false,
	OilHold = 8,
	AutoCollectCrates = false,
	FarmLandCrates = false,
	FarmAirCrates = false,
	FarmNavalCrates = false,
	CrateSell = false,
	CrateUpgrade = false,
	CrateHold = 3,
	AutoCollectCosmic = false,
	CosmicHold = 0.5,
	AutoRepair = false,
	AutoRebirth = false,
	SelectedMount = "Pantsir S1",
	SelectedResearchType = "Health",
	SelectedGunName = nil,
	SelectedCarPoi = "Own Base",
	SelectedTpKey = "[Rig] Oil Rig1",
	LoopTpPlayer = nil,
	LoopKillPlayer = nil,
	KillingBusy = false,
	SavedKillSpot = nil,
	SelectedTarget = nil,
	KillOffsetMode = "Behind",
	KillDistance = 5,
	AutoDeleteM17 = false,
	SavedCarSpot = nil,
	OpsAutoFarm = false,
	OpsCaravanAuto = false,
	OpsCaravanDuration = 300,
	OpsCaravanVehicle = "MRZR Buggy",
	OpsCategory = "Vehicles",
	OpsSelectedKey = "Scavange",
	OpsHoldTime = 1.5,
	OpsCompletedCount = 0,
	OpsStatus = "Idle",
	OpsCurrentTarget = "None",
	ActiveToasts = 0,
	CrateAlt = false,
	OilAlt = false,
	KeyWarned = false,
	CachedButtons = nil,
	-- Troll / LTpC / Shield State
	LtpcMode = "Direct Lock",
	LtpcPlayer = nil,
	LtpcKey = nil,
	LtpcSavedModel = nil,
	LtpcSavedAnchor = nil,
	LtpcSpecActive = false,
	CarShieldActive = false,
	YeetBusy = false,
	LtpcOrbitRadius = 11,
	LtpcOrbitSpeed = 4.5,
	OptimizedMap = false,
}

local Fn = {}
local Cooldowns = {Crate = {}, Cosmic = {}, Oil = {}, Ops = {}}
local ownedMounts = {
	"MRZR Buggy",
	"ATV",
	"Humvee TOW-II",
	"Gurkha MPV",
	"M1117 Guardian",
	"Pantsir S1",
	"Humvee Hawkeye",
	"Lazar 3 APC",
	"M142 HIMARS",
	"Patriot AA",
	"HEMTT A3",
	"TYPE 625E",
}
local researchTypes = {"Health", "Speed", "Damage"}
local carPois = {
	"Own Base",
	"Cash Deposit",
	"Upgrade Deposit",
	"Cash Airdrop",
	"Oil Airdrop",
	"Oil Rig1",
	"Oil Rig2",
	"Oil Rig3",
	"Warehouse",
}
local ltpcModes = {"Direct Lock", "Circle / Orbit", "Above / Dive", "Launch / Yeet"}
local cratePrefixes = {"Land", "Air", "Naval"}
local rigNames = {"Oil Rig1", "Oil Rig2", "Oil Rig3", "Warehouse"}
local killModes = {"Behind", "Above", "In Front"}

local function getOwnerName(tycoon)
	local okAttr, owner = pcall(function() return tycoon:GetAttribute("Owner") end)
	if okAttr and owner ~= nil then return tostring(owner) end
	local ov = tycoon:FindFirstChild("Owner")
	if ov then
		local okVal, val = pcall(function() return ov.Value end)
		if okVal and val ~= nil then return tostring(val) end
	end
end

local mine = (function()
	if not TycoonsFolder then return nil end
	for _, tycoon in ipairs(TycoonsFolder:GetChildren()) do
		local name = getOwnerName(tycoon)
		if lp and (name == lp.Name or name == lp.DisplayName) then
			return tycoon
		end
	end
	return TycoonsFolder:GetChildren()[1]
end)()

if not mine then
	warn("No tycoon found")
	return
end
print("Bound to " .. mine.Name)

function Fn.hrp()
	local c = lp and lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

function Fn.hum()
	local c = lp and lp.Character
	return c and c:FindFirstChildWhichIsA("Humanoid")
end

function Fn.tp(pos)
	pcall(function() lw.teleport(pos) end)
end

function Fn.notify(text)
	print("[WarTycoon] " .. tostring(text))
	task.spawn(function()
		local slot = State.ActiveToasts
		State.ActiveToasts = slot + 1
		local toast = Instance.new("TextLabel")
		toast.Size = UDim2.new(0, 320, 0, 36)
		toast.Position = UDim2.new(1, -335, 0, 20 + slot * 44)
		toast.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
		toast.BorderSizePixel = 0
		toast.Text = tostring(text)
		toast.TextColor3 = Color3.fromRGB(255, 220, 120)
		toast.Font = Enum.Font.GothamBold
		toast.TextSize = 12
		toast.Parent = gui
		Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 6)
		local ts = Instance.new("UIStroke", toast)
		ts.Color = Color3.fromRGB(60, 60, 66)
		ts.Thickness = 1
		task.wait(6)
		toast:Destroy()
		State.ActiveToasts = math.max(0, State.ActiveToasts - 1)
	end)
end

function Fn.touch(part)
	local h = Fn.hrp()
	if h and part then
		pcall(function()
			firetouchinterest(h, part, 0)
			task.wait()
			firetouchinterest(h, part, 1)
		end)
	end
end

function Fn.parseMoney(text)
	if not text then return nil end
	local cleaned = tostring(text):gsub(",", ""):gsub("%+", "")
	local num, suffix = cleaned:match("([%d%.]+)%s*(%a*)")
	num = tonumber(num)
	if not num then return nil end
	local mult = ({K = 1e3, M = 1e6, B = 1e9, T = 1e12, QA = 1e15, QI = 1e18})[string.upper(suffix or "")] or 1
	return num * mult
end

local VK = {E = 0x45, Space = 0x20}
function Fn.sendKey(name, down)
	if pcall(function() VirtualInputManager:SendKeyEvent(down, Enum.KeyCode[name], false, game) end) then return end
	local fn = down and keypress or keyrelease
	if fn and pcall(fn, VK[name]) then return end
	if not State.KeyWarned then
		State.KeyWarned = true
		warn("No working key-press function found")
	end
end

function Fn.tapKey(name)
	Fn.sendKey(name, true)
	task.wait(0.05)
	Fn.sendKey(name, false)
end

function Fn.holdKey(name, seconds)
	if not seconds or seconds <= 0 then Fn.tapKey(name) return end
	Fn.sendKey(name, true)
	task.wait(seconds)
	Fn.sendKey(name, false)
end

function Fn.setDiff(inst, prop, val)
	local ok, cur = pcall(function() return inst[prop] end)
	if ok and cur ~= val then
		pcall(function() inst[prop] = val end)
		return true
	end
	return false
end

function Fn.prompt(p, holdTime)
	if not p then return false end
	local changed = Fn.setDiff(p, "HoldDuration", 0)
		or Fn.setDiff(p, "MaxActivationDistance", 100)
		or Fn.setDiff(p, "RequiresLineOfSight", false)
	if changed then task.wait() end
	pcall(function() fireproximityprompt(p) end)
	if holdTime and holdTime > 0 then Fn.holdKey("E", holdTime) end
	return true
end

function Fn.oilAuto()
	return State.OilSell or State.OilUpgrade
end

function Fn.basePart(tycoon)
	local ess = tycoon and tycoon:FindFirstChild("Essentials")
	return (ess and ess:FindFirstChild("CashGiverMain1") and ess.CashGiverMain1:FindFirstChildWhichIsA("BasePart", true))
		or (ess and ess:FindFirstChildWhichIsA("BasePart", true))
end

function Fn.rigPart(nm)
	local wh = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Warehouses")
	local rig = wh and wh:FindFirstChild(nm)
	local ns = rig and rig:FindFirstChild("No Stream")
	return (ns and ns:FindFirstChild("Concrete")) or (rig and rig:FindFirstChildWhichIsA("BasePart", true))
end

function Fn.findArevakhachPart()
	local mapAssets = Workspace:FindFirstChild("Map Assets")
	local eastereggs = mapAssets and mapAssets:FindFirstChild("Eastereggs")
	local pit = eastereggs and eastereggs:FindFirstChild("Khor Virap Pit")
	local target = pit and pit:FindFirstChild("Arevakhach", true)
	if target then
		if target:IsA("BasePart") then return target end
		if target:IsA("Model") then
			return target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
		end
		return target:FindFirstChild("Arevakhach", true) or target:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

function Fn.optimizeWorkspace()
	local mapAssets = Workspace:FindFirstChild("Map Assets")
	if not mapAssets then
		Fn.notify("Map Assets not found")
		return 0
	end
	local folderNames = {
		"DecorAssets",
		"Buildings",
		"Rocks",
		"Obstacles",
		"Bushes",
	}
	local removed = 0
	for _, folderName in ipairs(folderNames) do
		local folder = mapAssets:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				local protected = child:FindFirstChildWhichIsA("Humanoid", true)
					or child:FindFirstChildWhichIsA("ProximityPrompt", true)
					or child:FindFirstChildWhichIsA("TouchInterest", true)
				if not protected then
					local ok = pcall(function() child:Destroy() end)
					if ok then removed += 1 end
				end
			end
		end
	end
	State.OptimizedMap = true
	Fn.notify(string.format("Optimized map: removed %d asset(s)", removed))
	return removed
end

--// Vehicle, Mount & Research Helpers
local syncMountSelectors = nil

function Fn.setSelectedMount(name)
	if not name then return end
	State.SelectedMount = tostring(name)
	if syncMountSelectors then syncMountSelectors() end
end

function Fn.startMountResearch(mountName, statType)
	mountName = tostring(mountName or State.SelectedMount or "Humvee TOW-II")
	statType = tostring(statType or State.SelectedResearchType or "Health")

	local pkgs = ReplicatedStorage:FindFirstChild("Packages")
	local knit = pkgs and pkgs:FindFirstChild("Knit")
	local svc = knit and knit:FindFirstChild("Services")
	local rs = svc and svc:FindFirstChild("ResearchService")
	local rf = rs and rs:FindFirstChild("RF") and rs.RF:FindFirstChild("StartResearch")

	if not rf then
		Fn.notify("ResearchService.RF.StartResearch not found")
		return false
	end

	local ok, res = pcall(function()
		return rf:InvokeServer(mountName, statType)
	end)

	if ok then
		if res == false then
			Fn.notify(string.format("Research failed for %s (%s) — check Rebirth 4+ / resources", mountName, statType))
			return false
		end
		Fn.notify(string.format("Research started: %s [%s]", mountName, statType))
		return true
	end

	if typeof(lw) == "table" and typeof(lw.invoke) == "function" then
		local okLw = pcall(function() lw.invoke(rf, mountName, statType) end)
		if okLw then
			Fn.notify(string.format("Research invoked: %s [%s]", mountName, statType))
			return true
		end
	end

	Fn.notify("StartResearch error: " .. tostring(res))
	return false
end

function Fn.garageFloor()
	local po = mine:FindFirstChild("PurchasedObjects")
	local g = po and po:FindFirstChild("VehicleGarageUpgrade1")
	local f = g and g:FindFirstChild("Floor")
	return (f and f:IsA("BasePart") and f) or (g and g:FindFirstChildWhichIsA("BasePart", true))
end

function Fn.tpGarage()
	local f = Fn.garageFloor()
	if f then Fn.tp(f.Position + Vector3.new(0, 3, 0)) return true end
	Fn.notify("VehicleGarageUpgrade1.Floor not found")
	return false
end

function Fn.spawnRemote(name)
	local pkgs = ReplicatedStorage:FindFirstChild("Packages")
	local knit = pkgs and pkgs:FindFirstChild("Knit")
	local svc = knit and knit:FindFirstChild("Services")
	local ms = svc and svc:FindFirstChild("MountService")
	local re = ms and ms:FindFirstChild("RE") and ms.RE:FindFirstChild("SpawnMount")
	if not re then Fn.notify("SpawnMount not found") return false end
	if typeof(lw) == "table" and typeof(lw.fire) == "function" and pcall(function() lw.fire(re, name) end) then
		return true
	end
	if typeof(re.FireServer) == "function" and pcall(function() re:FireServer(name) end) then
		return true
	end
	Fn.notify("Failed to fire SpawnMount")
	return false
end

function Fn.vehModel(seat)
	local cur = seat and seat.Parent
	local last = nil
	while cur and cur ~= Workspace do
		if cur:IsA("Model") then
			last = cur
			if cur:FindFirstChild("DriveSeat", true) or cur:FindFirstChildWhichIsA("VehicleSeat", true) then break end
		end
		cur = cur.Parent
	end
	return last
end

function Fn.seatedVeh()
	local h = Fn.hum()
	local sp = h and h.SeatPart
	if sp and (sp:IsA("VehicleSeat") or sp:IsA("Seat")) then
		return h, sp, Fn.vehModel(sp)
	end
	return h, nil, nil
end

function Fn.waitSeat(timeout)
	local dl = os.clock() + (timeout or 6)
	while os.clock() < dl do
		local h = Fn.hum()
		local sp = h and h.SeatPart
		if sp and (sp:IsA("VehicleSeat") or sp:IsA("Seat")) then
			return sp, Fn.vehModel(sp)
		end
		task.wait(0.15)
	end
	local h = Fn.hum()
	local sp = h and h.SeatPart
	if sp and (sp:IsA("VehicleSeat") or sp:IsA("Seat")) then
		return sp, Fn.vehModel(sp)
	end
	return nil, nil
end

function Fn.deltaMove(seat, model, delta)
	local h = Fn.hrp()
	local welds, parts = {}, {}
	if model then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("WeldConstraint") then
				table.insert(welds, {w = d, e = d.Enabled})
				pcall(function() d.Enabled = false end)
			elseif d:IsA("BasePart") then
				table.insert(parts, {p = d, a = d.Anchored})
				pcall(function()
					d.Anchored = true
					d.AssemblyLinearVelocity = Vector3.zero
					d.AssemblyAngularVelocity = Vector3.zero
					d.CFrame = delta * d.CFrame
				end)
			end
		end
	elseif seat and seat:IsA("BasePart") then
		table.insert(parts, {p = seat, a = seat.Anchored})
		pcall(function()
			seat.Anchored = true
			seat.AssemblyLinearVelocity = Vector3.zero
			seat.AssemblyAngularVelocity = Vector3.zero
			seat.CFrame = delta * seat.CFrame
		end)
	end
	if h and h:IsA("BasePart") then
		pcall(function()
			h.AssemblyLinearVelocity = Vector3.zero
			h.AssemblyAngularVelocity = Vector3.zero
			h.CFrame = delta * h.CFrame
		end)
	end
	task.wait(0.15)
	for _, item in ipairs(welds) do pcall(function() item.w.Enabled = item.e end) end
	for _, item in ipairs(parts) do
		pcall(function()
			item.p.Anchored = item.a
			item.p.AssemblyLinearVelocity = Vector3.zero
			item.p.AssemblyAngularVelocity = Vector3.zero
		end)
	end
end

function Fn.moveVehPos(seat, model, targetPos)
	local anchor = (seat and seat:IsA("BasePart") and seat) or Fn.hrp()
	if not anchor or typeof(targetPos) ~= "Vector3" then return false end
	local curCF = anchor.CFrame
	local tgtCF = CFrame.new(targetPos + Vector3.new(0, 3, 0)) * (curCF - curCF.Position)
	Fn.deltaMove(seat, model, tgtCF * curCF:Inverse())
	return true
end

function Fn.tpCarToSpot(pos, label)
	if typeof(pos) ~= "Vector3" then Fn.notify("Invalid POI position") return false end
	local _, seat, model = Fn.seatedVeh()
	if seat or model then
		Fn.moveVehPos(seat, model, pos)
		Fn.notify("Car -> " .. tostring(label or "POI"))
		return true
	end
	Fn.tp(pos + Vector3.new(0, 3, 0))
	Fn.notify("TP -> " .. tostring(label or "POI"))
	return true
end

function Fn.goCarPoi(poiName)
	poiName = tostring(poiName or State.SelectedCarPoi or "Own Base")
	if poiName == "Own Base" then
		local pt = Fn.basePart(mine)
		if pt then Fn.tpCarToSpot(pt.Position, "Own Base") else Fn.notify("Own Base part not found") end
	elseif poiName == "Cash Deposit" then
		local d = Fn.oilSellPart()
		if d then Fn.tpCarToSpot(d.Position, "Cash Deposit") else Fn.notify("Cash Deposit not found") end
	elseif poiName == "Upgrade Deposit" then
		local u = Fn.oilUpgradeInfo()
		if u then Fn.tpCarToSpot(u.Position, "Upgrade Deposit") else Fn.notify("Upgrade Deposit not found") end
	elseif poiName == "Cash Airdrop" then
		local c = Fn.airdrops()
		if #c > 0 then local _, pt = Fn.promptPart(c[1]) if pt then Fn.tpCarToSpot(pt.Position, "Cash Airdrop") end else Fn.notify("No Cash Airdrop") end
	elseif poiName == "Oil Airdrop" then
		local _, o = Fn.airdrops()
		if #o > 0 then local _, pt = Fn.promptPart(o[1]) if pt then Fn.tpCarToSpot(pt.Position, "Oil Airdrop") end else Fn.notify("No Oil Airdrop") end
	else
		local c = Fn.rigPart(poiName)
		if c then Fn.tpCarToSpot(c.Position, poiName) else Fn.notify(poiName .. " not found") end
	end
end

function Fn.spawnMount(name, bringBack)
	name = tostring(name or State.SelectedMount or "MRZR Buggy")
	State.SelectedMount = name
	if syncMountSelectors then syncMountSelectors() end
	local h = Fn.hrp()
	local spot = h and h.Position
	if spot then State.SavedCarSpot = spot end
	if Fn.tpGarage() then task.wait(0.35) end
	if not Fn.spawnRemote(name) then return false end
	local seat, model = Fn.waitSeat(6)
	if not seat and not model then
		Fn.notify("Error: Cannot spawn " .. name .. " (not owned or not enough parts)")
		if spot then Fn.tp(spot) end
		return false
	end
	if bringBack then
		if spot then
			Fn.moveVehPos(seat, model, spot)
			Fn.notify("Spawned & brought " .. name)
			return true
		end
		return false
	end
	Fn.notify("Spawned " .. name)
	return true
end

function Fn.shiftCar(studs)
	local _, seat, model = Fn.seatedVeh()
	local anchor = (seat and seat:IsA("BasePart") and seat) or Fn.hrp()
	if not anchor then Fn.notify("Not seated in a vehicle") return false end
	local dist = tonumber(studs) or 20
	local curCF = anchor.CFrame
	local tgtCF = curCF * CFrame.new(0, 0, -dist)
	Fn.deltaMove(seat, model, tgtCF * curCF:Inverse())
	Fn.notify(string.format("Moved vehicle %.0f studs forward", dist))
	return true
end

function Fn.unseat()
	local h = Fn.hum()
	if h then
		pcall(function()
			h.Sit = false
			h:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	end
end

--// Player Status & LTpC / Car Shield Physics
local LTPC_MAX_SPEED = 3000
local LTPC_HOLD_RADIUS = 6
local LTPC_HOLD_MAX_SPEED = 900
local LTPC_MAX_TRANSIT = 45
local LTPC_TETHER_INTERVAL = 0.5
local LTPC_TARGET_OFFSET = Vector3.new(0, 0.5, 0)
local LTPC_SAFE_TETHER_OFFSET = Vector3.new(28, 45, 28)

local ltpcToken = 0
local shieldToken = 0
local ltpcRig = {
	anchor = nil,
	att = nil,
	lv = nil,
	ao = nil,
	savedCollide = {},
	savedCharCollide = {},
}
local shieldRig = {
	anchor = nil,
	att = nil,
	lv = nil,
	ao = nil,
	savedCollide = {},
	savedCharCollide = {},
}
local syncTrollVisuals = nil

local function ltpcPlayerKey(plr)
	local uid = nil
	pcall(function() uid = plr and plr.UserId end)
	if type(uid) == "number" and uid > 0 then return uid end
	return tostring(plr and plr.Name or plr)
end

local function ltpcSafePrimaryPart(model)
	if not model or not model:IsA("Model") then return nil end
	local pp = nil
	pcall(function() pp = model.PrimaryPart end)
	return (pp and pp:IsA("BasePart")) and pp or nil
end

local function ltpcTopAnchor(model)
	if not model or not model:IsA("Model") then return nil end
	local seat = model:FindFirstChild("DriveSeat", true) or model:FindFirstChildWhichIsA("VehicleSeat", true)
	if seat and seat:IsA("BasePart") then return seat end
	local pp = ltpcSafePrimaryPart(model)
	if pp then return pp end
	local body = model:FindFirstChild("Body")
	if body and body:IsA("BasePart") then return body end
	if body and body:IsA("Model") then
		local bp = ltpcSafePrimaryPart(body) or body:FindFirstChildWhichIsA("BasePart", true)
		if bp then return bp end
	end
	return model:FindFirstChildWhichIsA("BasePart", true)
end

local function ltpcIsCraftModel(model)
	if not model or not model:IsA("Model") then return false end
	local vehFolder = Workspace:FindFirstChild("Game Systems")
		and Workspace["Game Systems"]:FindFirstChild("Vehicle Workspace")
	if vehFolder and model:IsDescendantOf(vehFolder) then return true end
	if model:FindFirstChildWhichIsA("VehicleSeat", true) or model:FindFirstChild("DriveSeat", true) then
		return true
	end
	return false
end

local function ltpcFindCraftPos(plr)
	if not plr then return nil end
	local uName = tostring(plr.Name or "")
	local uId = plr.UserId
	local char = plr.Character

	if char and char.Parent then
		local hum = char:FindFirstChildWhichIsA("Humanoid")
		local seatPart = hum and hum.SeatPart
		if seatPart and seatPart:IsA("BasePart") then
			return seatPart.Position, seatPart.CFrame.LookVector
		end
	end

	local vehFolder = Workspace:FindFirstChild("Game Systems")
		and Workspace["Game Systems"]:FindFirstChild("Vehicle Workspace")
	local candidates = {}
	if vehFolder then
		for _, child in ipairs(vehFolder:GetChildren()) do
			if child:IsA("Model") then table.insert(candidates, child) end
		end
	end
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("Model") and child ~= char and child ~= (lp and lp.Character) and ltpcIsCraftModel(child) then
			table.insert(candidates, child)
		end
	end

	for _, child in ipairs(candidates) do
		local matched = false
		if char then
			for _, seat in ipairs(child:GetDescendants()) do
				if seat:IsA("Seat") or seat:IsA("VehicleSeat") then
					local occ = nil
					pcall(function() occ = seat.Occupant end)
					if occ and occ.Parent == char then
						matched = true
						break
					end
				end
			end
		end
		if not matched and uName ~= "" then
			local attrO = child:GetAttribute("Owner") or child:GetAttribute("Player") or child:GetAttribute("Pilot")
			if attrO == uName or attrO == uId then matched = true end
		end
		if not matched and uName ~= "" then
			for _, vObj in ipairs(child:GetDescendants()) do
				if vObj:IsA("ObjectValue") or vObj:IsA("StringValue") or vObj:IsA("IntValue") then
					local lname = string.lower(vObj.Name)
					if lname == "owner" or lname == "player" or lname == "pilot" then
						local val = nil
						pcall(function() val = vObj.Value end)
						if val == plr or val == uName or val == uId then
							matched = true
							break
						end
					end
				end
			end
		end
		if matched then
			local anchor = ltpcTopAnchor(child)
			if anchor and anchor:IsA("BasePart") then
				return anchor.Position, anchor.CFrame.LookVector
			end
		end
	end
	return nil
end

function Fn.playerStatusTag(plr)
	if not plr or plr.Parent ~= Players then return "Offline" end
	local craftPos = ltpcFindCraftPos(plr)
	local c = plr.Character
	local hum = c and c:FindFirstChildWhichIsA("Humanoid")
	local hrp = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Head"))
	local hp = 0
	if hum then
		pcall(function() hp = tonumber(hum.Health) or 0 end)
	end
	if craftPos then
		return "Craft"
	end
	if not c or not c.Parent or not hrp then
		return "Respawning"
	end
	if hum and hp <= 0 then
		return "Dead/Safe"
	end
	return plr == lp and "You/Foot" or "Foot"
end

local function ltpcTargetState(plr)
	if not plr or plr.Parent ~= Players then return nil, nil end
	local c = plr.Character
	if c and c.Parent then
		local hrp = c:FindFirstChild("HumanoidRootPart")
			or c:FindFirstChild("Torso")
			or c:FindFirstChild("UpperTorso")
			or c:FindFirstChild("Head")
		if hrp and hrp:IsA("BasePart") then
			return hrp.Position, hrp.CFrame.LookVector
		end
	end
	local craftPos, craftLook = ltpcFindCraftPos(plr)
	if craftPos then
		return craftPos, craftLook or Vector3.new(0, 0, -1)
	end
	if c and c.Parent then
		local anyPart = c:FindFirstChildWhichIsA("BasePart")
		if anyPart then return anyPart.Position, anyPart.CFrame.LookVector end
	end
	return nil, nil
end

local function ltpcFindNearestCar(originPos)
	local vehFolder = Workspace:FindFirstChild("Game Systems")
		and Workspace["Game Systems"]:FindFirstChild("Vehicle Workspace")
	local candidates = {}
	if vehFolder then
		for _, child in ipairs(vehFolder:GetChildren()) do
			if child:IsA("Model") then table.insert(candidates, child) end
		end
	end
	if #candidates == 0 then
		for _, child in ipairs(Workspace:GetChildren()) do
			if child:IsA("Model") and child ~= (lp and lp.Character) then
				if child:FindFirstChildWhichIsA("VehicleSeat", true) or child:FindFirstChild("DriveSeat", true) then
					table.insert(candidates, child)
				end
			end
		end
	end
	local bestM, bestA, bestD = nil, nil, math.huge
	for _, m in ipairs(candidates) do
		local a = ltpcTopAnchor(m)
		if a and a:IsA("BasePart") then
			local d = (a.Position - originPos).Magnitude
			if d < bestD then
				bestD = d
				bestM = m
				bestA = a
			end
		end
	end
	return bestM, bestA, bestD
end

local function ltpcResolveSavedCar()
	if State.LtpcSavedAnchor and State.LtpcSavedAnchor.Parent then
		local m = State.LtpcSavedModel
		if not m or not m.Parent then
			local anc = State.LtpcSavedAnchor.Parent
			while anc and anc ~= Workspace do
				if anc:IsA("Model") then m = anc break end
				anc = anc.Parent
			end
		end
		return m, State.LtpcSavedAnchor
	end
	return nil, nil
end

local function setCharNoclip(rigTbl, enabled)
	if not enabled then
		for part, wasCollide in pairs(rigTbl.savedCharCollide) do
			if typeof(part) == "Instance" and part.Parent then
				pcall(function() part.CanCollide = wasCollide end)
			end
		end
		table.clear(rigTbl.savedCharCollide)
		return
	end
	local c = lp and lp.Character
	if not c or not c.Parent then return end
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			if rigTbl.savedCharCollide[d] == nil then
				local ok, cc = pcall(function() return d.CanCollide end)
				if ok then rigTbl.savedCharCollide[d] = cc end
			end
			pcall(function() d.CanCollide = false end)
		end
	end
end

local function setModelNoclip(rigTbl, model, anchor, enabled)
	if not enabled then
		for part, wasCollide in pairs(rigTbl.savedCollide) do
			if typeof(part) == "Instance" and part.Parent then
				pcall(function() part.CanCollide = wasCollide end)
			end
		end
		table.clear(rigTbl.savedCollide)
		return
	end
	if model then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				if rigTbl.savedCollide[d] == nil then rigTbl.savedCollide[d] = d.CanCollide end
				pcall(function() d.CanCollide = false end)
			end
		end
	elseif anchor then
		if rigTbl.savedCollide[anchor] == nil then rigTbl.savedCollide[anchor] = anchor.CanCollide end
		pcall(function() anchor.CanCollide = false end)
	end
end

local function clearPhysicsRig(rigTbl, restoreCharClip)
	if rigTbl.lv and rigTbl.lv.Parent then
		pcall(function() rigTbl.lv.VectorVelocity = Vector3.zero end)
	end
	if rigTbl.anchor and rigTbl.anchor.Parent then
		pcall(function()
			rigTbl.anchor.AssemblyLinearVelocity = Vector3.zero
			rigTbl.anchor.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	setModelNoclip(rigTbl, nil, nil, false)
	if restoreCharClip then
		setCharNoclip(rigTbl, false)
	end
	for _, k in ipairs({"lv", "ao", "att"}) do
		if rigTbl[k] then
			pcall(function() rigTbl[k]:Destroy() end)
			rigTbl[k] = nil
		end
	end
	rigTbl.anchor = nil
end

local function buildPhysicsRig(rigTbl, anchor, tagPrefix)
	clearPhysicsRig(rigTbl, false)
	local att = Instance.new("Attachment")
	att.Name = tagPrefix .. "_Att"
	att.Parent = anchor

	local lv = Instance.new("LinearVelocity")
	lv.Name = tagPrefix .. "_LV"
	lv.Attachment0 = att
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = 1e9
	lv.VectorVelocity = Vector3.zero
	lv.Parent = anchor

	local ao = Instance.new("AlignOrientation")
	ao.Name = tagPrefix .. "_AO"
	ao.Attachment0 = att
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.RigidityEnabled = false
	ao.MaxTorque = 1e9
	ao.Responsiveness = 60
	ao.Parent = anchor

	rigTbl.anchor = anchor
	rigTbl.att = att
	rigTbl.lv = lv
	rigTbl.ao = ao
end

function Fn.restoreCam()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local hum = Fn.hum()
	local h = Fn.hrp()
	pcall(function()
		cam.CameraType = Enum.CameraType.Custom
		if hum then cam.CameraSubject = hum elseif h then cam.CameraSubject = h end
	end)
end

function Fn.saveNearbyCar()
	local h = Fn.hrp()
	local origin = h and h.Position or Vector3.zero
	local model, anchor, dist = ltpcFindNearestCar(origin)
	if not anchor then
		Fn.notify("No vehicle found nearby to save")
		return false
	end
	State.LtpcSavedModel = model
	State.LtpcSavedAnchor = anchor
	State.SavedCarSpot = anchor.Position
	Fn.notify(string.format("Saved %s (%.0f st)", tostring(model and model.Name or anchor.Name), dist))
	if syncTrollVisuals then syncTrollVisuals() end
	return true
end

function Fn.toggleSpecSavedCar()
	if State.LtpcSpecActive then
		State.LtpcSpecActive = false
		Fn.restoreCam()
		Fn.notify("Spectate car OFF")
		if syncTrollVisuals then syncTrollVisuals() end
		return
	end
	local _, anchor = ltpcResolveSavedCar()
	if not anchor or not anchor.Parent then
		Fn.notify("Save a car first before spectating")
		return
	end
	State.LtpcSpecActive = true
	Fn.notify("Spectating " .. tostring(State.LtpcSavedModel and State.LtpcSavedModel.Name or anchor.Name))
	if syncTrollVisuals then syncTrollVisuals() end
end

function Fn.stopShield()
	State.CarShieldActive = false
	shieldToken += 1
	clearPhysicsRig(shieldRig, false)
	if syncTrollVisuals then syncTrollVisuals() end
end

function Fn.toggleCarShield()
	if State.CarShieldActive then
		Fn.stopShield()
		Fn.notify("Car Shield OFF")
		return
	end
	local model, anchor = ltpcResolveSavedCar()
	if not anchor or not anchor.Parent then
		Fn.notify("Save a car first for Car Shield")
		return
	end
	if not Fn.hrp() then
		Fn.notify("No local HRP for Car Shield")
		return
	end
	if State.LtpcPlayer ~= nil then
		Fn.stopLtpc(nil)
	end

	State.CarShieldActive = true
	shieldToken += 1
	local myShieldToken = shieldToken
	buildPhysicsRig(shieldRig, anchor, "Shield")
	setModelNoclip(shieldRig, model, anchor, true)
	if syncTrollVisuals then syncTrollVisuals() end
	Fn.notify("Car Shield ON (" .. tostring(model and model.Name or anchor.Name) .. ")")

	task.spawn(function()
		local radius = 9.5
		while shieldToken == myShieldToken and State.CarShieldActive do
			if not shieldRig.anchor or not shieldRig.anchor.Parent or not shieldRig.lv then break end
			local myHrp = Fn.hrp()
			if not myHrp then
				task.wait(0.15)
				continue
			end
			local angularSpeed = tonumber(State.LtpcOrbitSpeed) or 2.4
			local angle = os.clock() * angularSpeed
			local desiredPos = myHrp.Position + Vector3.new(math.cos(angle) * radius, 2.2, math.sin(angle) * radius)
			local delta = desiredPos - shieldRig.anchor.Position
			local dist = delta.Magnitude
			if dist > 0.25 then
				local spd = math.min(dist * 10, 450)
				shieldRig.lv.VectorVelocity = delta.Unit * spd
			else
				shieldRig.lv.VectorVelocity = Vector3.zero
			end
			if shieldRig.ao and shieldRig.ao.Parent == shieldRig.anchor then
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				if tangent.Magnitude > 1e-4 then
					pcall(function() shieldRig.ao.CFrame = CFrame.lookAt(Vector3.zero, tangent.Unit) end)
				end
			end
			RunService.Heartbeat:Wait()
		end
		if shieldToken == myShieldToken then
			clearPhysicsRig(shieldRig, false)
			State.CarShieldActive = false
			if syncTrollVisuals then syncTrollVisuals() end
		end
	end)
end

function Fn.stopLtpc(returnPos)
	State.LtpcPlayer = nil
	State.LtpcKey = nil
	ltpcToken += 1
	clearPhysicsRig(ltpcRig, true)
	if returnPos and Fn.hrp() then
		Fn.tp(returnPos)
	end
	if syncTrollVisuals then syncTrollVisuals() end
end

local function ltpcResolveTarget()
	if State.LtpcPlayer and State.LtpcPlayer.Parent == Players then
		return State.LtpcPlayer
	end
	if State.LtpcKey ~= nil then
		for _, p in ipairs(Players:GetPlayers()) do
			if ltpcPlayerKey(p) == State.LtpcKey then
				State.LtpcPlayer = p
				return p
			end
		end
	end
	return nil
end

local function computeLtpcDestination(targetPos, targetLook, mode)
	if mode == "Circle / Orbit" then
		local spd = tonumber(State.LtpcOrbitSpeed) or 4.5
		local ang = os.clock() * spd
		local rad = tonumber(State.LtpcOrbitRadius) or 11
		return targetPos + Vector3.new(math.cos(ang) * rad, 2.5, math.sin(ang) * rad), 220, 1200
	elseif mode == "Above / Dive" then
		local phase = os.clock() * 3.2
		local diveY = 5 + (math.sin(phase) + 1) * 14
		return targetPos + Vector3.new(0, diveY, 0), 260, 1500
	elseif mode == "Launch / Yeet" then
		local cycle = os.clock() % 1.6
		if cycle < 0.95 then
			return targetPos + Vector3.new(0, 1.5, 0), 320, 2200
		end
		local dir = targetLook and Vector3.new(targetLook.X, 0.85, targetLook.Z).Unit or Vector3.new(0, 1, 0)
		return targetPos + (dir * 26), 1800, 3000
	end
	return targetPos + LTPC_TARGET_OFFSET, 12, LTPC_HOLD_MAX_SPEED
end

local function ltpcRunLoop(myToken)
	local model, anchor = ltpcResolveSavedCar()
	if not anchor or not anchor.Parent then
		Fn.notify("Save a car first with Save Car")
		return
	end
	local startHrp = Fn.hrp()
	if not startHrp then return end
	local originPos = startHrp.Position

	setCharNoclip(ltpcRig, true)
	Fn.tp(anchor.Position + LTPC_SAFE_TETHER_OFFSET)
	buildPhysicsRig(ltpcRig, anchor, "LTpC")
	setModelNoclip(ltpcRig, model, anchor, true)

	local tStart = os.clock()
	local lastTether = os.clock()
	local everReached = false

	while ltpcToken == myToken and State.LtpcPlayer ~= nil do
		if not ltpcRig.anchor or not ltpcRig.anchor.Parent or not ltpcRig.lv then break end
		local livePlr = ltpcResolveTarget()
		if not livePlr then break end

		local targetPos, targetLook = ltpcTargetState(livePlr)
		if not targetPos then
			ltpcRig.lv.VectorVelocity = Vector3.zero
			task.wait(0.1)
			continue
		end

		local dest, holdGain, holdCap = computeLtpcDestination(targetPos, targetLook, State.LtpcMode)
		local delta = dest - ltpcRig.anchor.Position
		local dMag = delta.Magnitude

		if dMag <= LTPC_HOLD_RADIUS then
			everReached = true
		end

		if (not everReached) and (os.clock() - tStart) > LTPC_MAX_TRANSIT then
			break
		end

		local now = os.clock()
		if (now - lastTether) >= LTPC_TETHER_INTERVAL then
			lastTether = now
			setCharNoclip(ltpcRig, true)
			Fn.tp(ltpcRig.anchor.Position + LTPC_SAFE_TETHER_OFFSET)
		end

		if dMag > 0.35 then
			local speed = (dMag > LTPC_HOLD_RADIUS)
				and math.min(dMag * 4, LTPC_MAX_SPEED)
				or math.min(dMag * holdGain, holdCap)
			ltpcRig.lv.VectorVelocity = delta.Unit * speed
		else
			ltpcRig.lv.VectorVelocity = Vector3.zero
		end

		if ltpcRig.ao and ltpcRig.ao.Parent == ltpcRig.anchor and targetLook then
			pcall(function()
				local flatLook = Vector3.new(targetLook.X, 0, targetLook.Z)
				if flatLook.Magnitude > 1e-4 then
					ltpcRig.ao.CFrame = CFrame.lookAt(Vector3.zero, flatLook.Unit)
				end
			end)
		end

		RunService.Heartbeat:Wait()
	end

	clearPhysicsRig(ltpcRig, true)
	if ltpcToken == myToken then
		Fn.tp(originPos)
	end
end

function Fn.toggleLtpc(plr)
	if not plr or plr.Parent ~= Players then return end
	local key = ltpcPlayerKey(plr)
	local same = (State.LtpcPlayer == plr) or (State.LtpcKey ~= nil and State.LtpcKey == key)
	if same then
		local h = Fn.hrp()
		Fn.stopLtpc(h and h.Position or nil)
		Fn.notify("LTpC OFF (@" .. tostring(plr.Name) .. ")")
		return
	end

	if State.CarShieldActive then
		Fn.stopShield()
	end

	local _, anchor = ltpcResolveSavedCar()
	if not anchor or not anchor.Parent then
		Fn.notify("Save a car first with Save Car")
		return
	end
	local startHrp = Fn.hrp()
	if not startHrp then
		Fn.notify("No local HRP")
		return
	end

	local savedPos = startHrp.Position
	clearPhysicsRig(ltpcRig, false)
	State.SelectedTarget = plr
	State.LtpcPlayer = plr
	State.LtpcKey = key
	ltpcToken += 1
	local myToken = ltpcToken
	if syncTrollVisuals then syncTrollVisuals() end
	Fn.notify("LTpC ON (@" .. tostring(plr.Name) .. ") [" .. tostring(State.LtpcMode) .. "]")

	task.spawn(function()
		ltpcRunLoop(myToken)
		if ltpcToken == myToken then
			Fn.stopLtpc(savedPos)
		end
	end)
end

function Fn.yeetTarget(plr)
	if State.YeetBusy then
		Fn.notify("Yeet already in progress")
		return false
	end
	plr = plr or State.LtpcPlayer or State.SelectedTarget
	if not plr or plr.Parent ~= Players then
		Fn.notify("Select a valid target first")
		return false
	end
	local model, anchor = ltpcResolveSavedCar()
	if not anchor or not anchor.Parent then
		Fn.notify("Save a car first before Yeeting")
		return false
	end
	local startHrp = Fn.hrp()
	if not startHrp then
		Fn.notify("No local HRP")
		return false
	end

	State.YeetBusy = true
	State.SelectedTarget = plr
	if State.LtpcPlayer ~= nil then
		Fn.stopLtpc(nil)
	end
	if State.CarShieldActive then
		Fn.stopShield()
	end

	local returnPos = startHrp.Position
	setCharNoclip(ltpcRig, true)
	Fn.tp(anchor.Position + LTPC_SAFE_TETHER_OFFSET)
	buildPhysicsRig(ltpcRig, anchor, "Yeet")
	setModelNoclip(ltpcRig, model, anchor, true)

	local tStart = os.clock()
	local snapped = false
	while State.YeetBusy and (os.clock() - tStart) < 1.25 do
		if plr.Parent ~= Players or not ltpcRig.anchor or not ltpcRig.anchor.Parent or not ltpcRig.lv then break end
		local tPos, tLook = ltpcTargetState(plr)
		if not tPos then break end

		if not snapped and (os.clock() - tStart) < 0.45 then
			local delta = (tPos + Vector3.new(0, 1.5, 0)) - ltpcRig.anchor.Position
			ltpcRig.lv.VectorVelocity = delta * 14
		else
			snapped = true
			local dir = tLook and Vector3.new(tLook.X * 0.65, 1.15, tLook.Z * 0.65).Unit or Vector3.new(0.2, 1.2, 0.2).Unit
			ltpcRig.lv.VectorVelocity = dir * 2400
		end

		if (os.clock() - tStart) % 0.4 < 0.03 then
			Fn.tp(ltpcRig.anchor.Position + LTPC_SAFE_TETHER_OFFSET)
		end
		RunService.Heartbeat:Wait()
	end

	clearPhysicsRig(ltpcRig, true)
	Fn.tp(returnPos)
	State.YeetBusy = false
	if syncTrollVisuals then syncTrollVisuals() end
	Fn.notify("Yeeted @" .. tostring(plr.Name))
	return true
end

RunService.RenderStepped:Connect(function()
	if State.LtpcSpecActive then
		local _, anc = ltpcResolveSavedCar()
		local cam = Workspace.CurrentCamera
		if cam and anc and anc.Parent then
			pcall(function()
				cam.CameraType = Enum.CameraType.Custom
				cam.CameraSubject = anc
			end)
		else
			State.LtpcSpecActive = false
			Fn.restoreCam()
			if syncTrollVisuals then syncTrollVisuals() end
		end
	end
end)

--// Gun Givers, Backpack/M17, Health-Tracked Kill & Player Actions
function Fn.ownedGunGivers()
	local po = mine:FindFirstChild("PurchasedObjects")
	local list = {}
	if not po then return list end
	for _, obj in ipairs(po:GetChildren()) do
		local gName = tostring(obj.Name or ""):match("^(.-)%s+[Gg]iver$")
		if gName and gName ~= "" then
			table.insert(list, {GunName = gName, Inst = obj})
		end
	end
	table.sort(list, function(a, b) return string.lower(a.GunName) < string.lower(b.GunName) end)
	return list
end

function Fn.findGunTool(gunName)
	local tLow = string.lower(tostring(gunName or ""))
	if tLow == "" then return nil end
	local bp = lp and lp:FindFirstChildOfClass("Backpack")
	for _, cont in ipairs({lp and lp.Character, bp}) do
		if cont then
			for _, it in ipairs(cont:GetChildren()) do
				if it:IsA("Tool") then
					local iLow = string.lower(it.Name)
					if iLow == tLow or iLow:find(tLow, 1, true) then return it end
				end
			end
		end
	end
end

function Fn.equipTool(tool)
	local h = Fn.hum()
	if not tool or not tool:IsA("Tool") or not h then return false end
	if not pcall(function() h:EquipTool(tool) end) then
		pcall(function() tool.Parent = lp.Character end)
	end
	return true
end

function Fn.equipGun(info)
	if not info then return false end
	local tool = Fn.findGunTool(info.GunName)
	if not tool and info.Inst and info.Inst.Parent then
		local h = Fn.hrp()
		local orig = h and h.Position
		local part = info.Inst:IsA("BasePart") and info.Inst or info.Inst:FindFirstChildWhichIsA("BasePart", true)
		local pr = info.Inst:FindFirstChildWhichIsA("ProximityPrompt", true)
		if part and h then
			Fn.tp(part.Position + Vector3.new(0, 3, 0))
			task.wait(0.25)
			Fn.touch(part)
			if pr then Fn.prompt(pr, 0.5) end
			task.wait(0.35)
			if orig then Fn.tp(orig) end
		end
		tool = Fn.findGunTool(info.GunName)
	end
	if tool then
		Fn.equipTool(tool)
		Fn.notify("Equipped " .. tool.Name)
		return true
	end
	Fn.notify("Tool not found: " .. info.GunName)
	return false
end

function Fn.equipToolbarWeapon()
	local char = lp and lp.Character
	if char then
		for _, it in ipairs(char:GetChildren()) do
			if it:IsA("Tool") then return it end
		end
	end
	local bp = lp and lp:FindFirstChildOfClass("Backpack")
	if bp then
		local items = bp:GetChildren()
		for i = 1, math.min(9, #items) do
			if items[i]:IsA("Tool") then
				Fn.equipTool(items[i])
				return items[i]
			end
		end
	end
	return nil
end

function Fn.clearBackpack()
	local bp = lp and lp:FindFirstChildOfClass("Backpack")
	if not bp then Fn.notify("Backpack not found") return 0 end
	local removed = 0
	for _, item in ipairs(bp:GetChildren()) do
		if pcall(function() item:Destroy() end) then
			removed = removed + 1
		end
	end
	Fn.notify(string.format("Removed %d item(s) from Backpack", removed))
	return removed
end

function Fn.deleteM17Now()
	local deleted = 0
	for _, cont in ipairs({lp and lp:FindFirstChildOfClass("Backpack"), lp and lp.Character}) do
		local m17 = cont and cont:FindFirstChild("M17")
		if m17 and pcall(function() m17:Destroy() end) then
			deleted = deleted + 1
		end
	end
	return deleted
end

if lp then
	lp.CharacterAdded:Connect(function(char)
		if not State.AutoDeleteM17 then return end
		task.spawn(function()
			Fn.deleteM17Now()
			local bp = lp:FindFirstChildOfClass("Backpack")
			local conns = {}
			for _, cont in ipairs({bp, char}) do
				if cont then
					table.insert(conns, cont.ChildAdded:Connect(function(ch)
						if State.AutoDeleteM17 and ch.Name == "M17" then
							pcall(function() ch:Destroy() end)
						end
					end))
				end
			end
			task.wait(8)
			for _, c in ipairs(conns) do c:Disconnect() end
		end)
	end)
end

function Fn.computeKillPos(curHRP)
	local dist = tonumber(State.KillDistance) or 5
	local mode = tostring(State.KillOffsetMode or "Behind")
	if mode == "Above" then
		return curHRP.Position + Vector3.new(0, dist, 0)
	elseif mode == "In Front" then
		return curHRP.Position + (curHRP.CFrame.LookVector * dist) + Vector3.new(0, 1.5, 0)
	end
	return curHRP.Position - (curHRP.CFrame.LookVector * dist) + Vector3.new(0, 1.5, 0)
end

function Fn.fireEquippedOnce(tool)
	local active = tool
	if not active and lp and lp.Character then
		for _, ch in ipairs(lp.Character:GetChildren()) do
			if ch:IsA("Tool") then active = ch break end
		end
	end
	if active then
		pcall(function() active:Activate() end)
	end
	pcall(function()
		if typeof(mouse1press) == "function" then
			mouse1press()
			task.wait(0.05)
			if typeof(mouse1release) == "function" then mouse1release() end
		else
			VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
			task.wait(0.05)
			VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
		end
	end)
end

function Fn.plrHRP(p)
	local c = p and p.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

function Fn.plrHum(p)
	local c = p and p.Character
	return c and c:FindFirstChildWhichIsA("Humanoid")
end

function Fn.plrAimPart(p)
	local c = p and p.Character
	return c and (c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart"))
end

function Fn.tpPlr(p)
	State.SelectedTarget = p
	local tHRP = Fn.plrHRP(p)
	if not tHRP then Fn.notify("No target HRP") return false end
	Fn.tp(tHRP.Position + Vector3.new(0, 3, 0))
	return true
end

function Fn.bringMountToPlr(p, name)
	p = p or State.SelectedTarget
	State.SelectedTarget = p
	local tHRP = Fn.plrHRP(p)
	if not tHRP then Fn.notify("No target HRP") return false end
	local dest = tHRP.Position + Vector3.new(0, 2, 0)
	State.SavedCarSpot = dest

	local _, curSeat, curModel = Fn.seatedVeh()
	if curSeat or curModel then
		Fn.moveVehPos(curSeat, curModel, dest)
		Fn.notify("Moved current vehicle to " .. p.DisplayName)
		return true
	end

	name = tostring(name or State.SelectedMount or "Pantsir S1")
	if Fn.tpGarage() then task.wait(0.35) end
	if not Fn.spawnRemote(name) then return false end
	local seat, model = Fn.waitSeat(6)
	if seat or model then
		Fn.moveVehPos(seat, model, dest)
		Fn.notify("Brought " .. name .. " to " .. p.DisplayName)
		return true
	end
	Fn.notify("Error: Cannot spawn " .. name .. " (not owned or not enough parts)")
	Fn.tp(dest)
	return false
end

function Fn.killTrackTarget(p, maxSeconds, stopWhenDead)
	if not p or p.Parent ~= Players then return false end
	local tool = Fn.equipToolbarWeapon()
	local startClock = os.clock()
	local limit = maxSeconds or 6.0

	while p.Parent == Players and (os.clock() - startClock) < limit do
		local tHum = Fn.plrHum(p)
		local curHRP = Fn.plrHRP(p)
		local curAim = Fn.plrAimPart(p)
		local myHRP = Fn.hrp()
		if not tHum or not curHRP or not curAim or not myHRP then break end

		local hp = 0
		pcall(function() hp = tonumber(tHum.Health) or 0 end)
		if hp <= 0 then
			if stopWhenDead then break end
			task.wait(0.25)
			continue
		end

		if not tool or tool.Parent ~= (lp and lp.Character) then
			tool = Fn.equipToolbarWeapon() or tool
		end

		Fn.tp(Fn.computeKillPos(curHRP))
		pcall(function()
			myHRP.CFrame = CFrame.lookAt(myHRP.Position, Vector3.new(curAim.Position.X, myHRP.Position.Y, curAim.Position.Z))
			local cam = Workspace.CurrentCamera
			if cam then
				local eye = myHRP.Position + Vector3.new(0, 1.5, 0)
				cam.CFrame = CFrame.lookAt(eye, curAim.Position)
			end
		end)
		Fn.fireEquippedOnce(tool)
		RunService.RenderStepped:Wait()
	end
	return true
end

function Fn.killOnce(p)
	if not p or p.Parent ~= Players then Fn.notify("Target unavailable") return false end
	local h = Fn.hrp()
	if not h then Fn.notify("No local HRP") return false end
	State.SelectedTarget = p
	State.SavedKillSpot = h.Position
	State.KillingBusy = true
	Fn.notify(string.format("Killing %s (%s, %.0f st)...", p.DisplayName, State.KillOffsetMode, State.KillDistance))
	Fn.killTrackTarget(p, 6.0, true)
	if State.SavedKillSpot then
		Fn.tp(State.SavedKillSpot)
	end
	State.KillingBusy = false
	return true
end

function Fn.toggleLoopTp(p)
	if not p or State.LoopTpPlayer == p then
		State.LoopTpPlayer = nil
		Fn.notify("Loop TP off")
		return
	end
	State.SelectedTarget = p
	State.LoopTpPlayer = p
	Fn.notify("Loop TP on " .. p.DisplayName)
end

function Fn.toggleLoopKill(p)
	if not p or State.LoopKillPlayer == p then
		State.LoopKillPlayer = nil
		if State.SavedKillSpot and Fn.hrp() then
			Fn.tp(State.SavedKillSpot)
		end
		Fn.notify("Loop Kill off")
		return
	end
	local h = Fn.hrp()
	if h then State.SavedKillSpot = h.Position end
	State.SelectedTarget = p
	State.LoopKillPlayer = p
	Fn.notify("Loop Kill on " .. p.DisplayName)
end

task.spawn(function()
	while true do
		task.wait(0.45)
		if State.LoopTpPlayer and not State.Pumping and not State.KillingBusy then
			if State.LoopTpPlayer.Parent == Players then
				local tHRP = Fn.plrHRP(State.LoopTpPlayer)
				if tHRP then Fn.tp(tHRP.Position + Vector3.new(0, 3, 0)) end
			else
				State.LoopTpPlayer = nil
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if State.LoopKillPlayer and not State.Pumping and not State.KillingBusy then
			if State.LoopKillPlayer.Parent == Players then
				State.KillingBusy = true
				Fn.killTrackTarget(State.LoopKillPlayer, 8.0, false)
				State.KillingBusy = false
			else
				State.LoopKillPlayer = nil
				if State.SavedKillSpot and Fn.hrp() then Fn.tp(State.SavedKillSpot) end
			end
		end
	end
end)

--// Base & Economy Helpers
function Fn.collectCash(idx)
	local n = "CashGiverMain" .. idx
	local g = (idx == 1 and mine:FindFirstChild("Essentials") and mine.Essentials:FindFirstChild(n))
		or (mine:FindFirstChild("PurchasedObjects") and mine.PurchasedObjects:FindFirstChild(n))
	local part = g and g:FindFirstChild("CashCollector") and g.CashCollector:FindFirstChild("Collector")
	local h = Fn.hrp()
	if part and h then
		local orig = h.Position
		Fn.tp(part.Position + Vector3.new(0, 3, 0))
		task.wait(0.5)
		Fn.touch(part)
		task.wait(0.5)
		Fn.tp(orig)
	else
		Fn.notify("Don't own " .. n)
	end
end

function Fn.oilSellPart()
	for _, d in ipairs(mine:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			local ok, a, o = pcall(function() return string.lower(tostring(d.ActionText or "")), string.lower(tostring(d.ObjectText or "")) end)
			if ok and (a:find("sell") or a:find("exchange") or o:find("sell") or o:find("exchange")) then return d.Parent end
		end
	end
end

function Fn.oilUpgradeInfo()
	local dep = Fn.oilSellPart()
	if not dep then return nil end
	local pos = dep.Position + Vector3.new(-8.19, 0, -11.44)
	local pr = nil
	for _, d in ipairs(mine:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			local ok, a, o = pcall(function() return string.lower(tostring(d.ActionText or "")), string.lower(tostring(d.ObjectText or "")) end)
			if ok and (a:find("start") or a:find("upgrade") or o:find("upgrade") or o:find("production"))
				and d.Parent and d.Parent:IsA("BasePart") and (d.Parent.Position - pos).Magnitude < 20 then
				pr = d
				break
			end
		end
	end
	return {Position = pos, Prompt = pr}
end

function Fn.deliverDeposit(doUpgrade)
	if doUpgrade then
		local u = Fn.oilUpgradeInfo()
		if not u then Fn.notify("No upgrade point") return false end
		Fn.tp(u.Position + Vector3.new(0, 3, 0))
		task.wait(1)
		Fn.prompt(u.Prompt, 3)
		task.wait(1)
		return true
	end
	local dep = Fn.oilSellPart()
	if not dep then Fn.notify("No sell deposit") return false end
	Fn.tp(dep.Position + Vector3.new(0, 3, 0))
	task.wait(1)
	Fn.prompt(dep:FindFirstChildWhichIsA("ProximityPrompt", true), 3)
	task.wait(1)
	return true
end

function Fn.airdrops()
	local cash, oil, res = {}, {}, {}
	local gs = Workspace:FindFirstChild("Game Systems")
	local af = gs and gs:FindFirstChild("Airdrop Workspace")
	if af then
		for _, o in ipairs(af:GetChildren()) do
			local l = string.lower(o.Name or "")
			if l:find("cash") then table.insert(cash, o)
			elseif l:find("oil") then table.insert(oil, o)
			elseif l:find("research") then table.insert(res, o) end
		end
	end
	local coll = gs and gs:FindFirstChild("Collectibles Workspace")
	local bf = coll and coll:FindFirstChild("OilBarrel")
	if bf then
		for _, o in ipairs(bf:GetChildren()) do
			local l = string.lower(o.Name or "")
			if string.sub(l, 1, 24) == "airdrop_oilbarrelpallet_" or l:find("oilbarrelpallet") then table.insert(oil, o) end
		end
	end
	local rf = coll and coll:FindFirstChild("ResearchPile")
	if rf then
		for _, o in ipairs(rf:GetChildren()) do
			local l = string.lower(o.Name or "")
			if string.sub(l, 1, 22) == "airdrop_researchpallet" or l:find("researchpallet", 1, true)
				or l:find("research", 1, true) or o:FindFirstChildWhichIsA("ProximityPrompt", true) then
				table.insert(res, o)
			end
		end
	end
	return cash, oil, res
end

function Fn.promptPart(o)
	local pp = o:FindFirstChild("PromptPart")
	local pr = (pp and pp:FindFirstChildWhichIsA("ProximityPrompt", true)) or o:FindFirstChild("AirDropPrompt", true) or o:FindFirstChildWhichIsA("ProximityPrompt", true)
	local pt = pp or (pr and pr.Parent and pr.Parent:IsA("BasePart") and pr.Parent) or o:FindFirstChildWhichIsA("BasePart", true)
	return pr, pt
end

function Fn.collectWorldItem(item, holdTime, doTouch)
	if not item or not item.Parent or not Fn.hrp() then return false end
	local pr, pt = Fn.promptPart(item)
	if not pt then return false end
	Fn.tp(pt.Position + Vector3.new(0, 3, 0))
	task.wait(0.25)
	if doTouch then Fn.touch(pt) end
	if pr then Fn.prompt(pr, holdTime) end
	task.wait(0.25)
	return true
end

function Fn.crates(filtered)
	local out = {}
	local cf = Workspace:FindFirstChild("Game Systems")
		and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace")
		and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("PartCrate")
	if not cf then return out end
	local anyF = State.FarmLandCrates or State.FarmAirCrates or State.FarmNavalCrates
	for _, c in ipairs(cf:GetChildren()) do
		local low = string.lower(c.Name or "")
		local cat = nil
		for _, p in ipairs(cratePrefixes) do
			local pLow = string.lower(p)
			if low == pLow or string.sub(low, 1, #pLow + 1) == pLow .. "_" or low:find(pLow) then cat = p break end
		end
		local okCat = cat and (not filtered or not anyF
			or (cat == "Land" and State.FarmLandCrates)
			or (cat == "Air" and State.FarmAirCrates)
			or (cat == "Naval" and State.FarmNavalCrates))
		if okCat then
			local pr, pt = Fn.promptPart(c)
			if pt and pr then table.insert(out, {Model = c, Category = cat, PromptPart = pt, Prompt = pr}) end
		end
	end
	return out
end

function Fn.cosmics()
	local out = {}
	local coll = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace")
	local f = coll and (coll:FindFirstChild("CosmicFragment") or (function()
		for _, ch in ipairs(coll:GetChildren()) do
			local n = string.lower(ch.Name or "")
			if n:find("cosmic") or n:find("fragment") then return ch end
		end
	end)())
	if not f then return out end
	for _, fr in ipairs(f:GetChildren()) do
		local n = string.lower(fr.Name or "")
		if n:find("cosmic") or n:find("fragment") or fr:FindFirstChildWhichIsA("ProximityPrompt", true) then
			local pr, pt = Fn.promptPart(fr)
			if pt and pr then table.insert(out, {Model = fr, PromptPart = pt, Prompt = pr}) end
		end
	end
	return out
end

function Fn.readyBarrels()
	local out = {}
	local bf = Workspace:FindFirstChild("Game Systems")
		and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace")
		and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("OilBarrel")
	if not bf then return out end
	for _, b in ipairs(bf:GetChildren()) do
		local ft = b:FindFirstChild("DisplayPart") and b.DisplayPart:FindFirstChild("StatusGui") and b.DisplayPart.StatusGui:FindFirstChild("FillText")
		local txt = ""
		if ft then pcall(function() txt = tostring(ft.Text or "") end) end
		if txt == "Ready!" then
			local pp = b:FindFirstChild("PromptPart")
			local pr = pp and pp:FindFirstChildWhichIsA("ProximityPrompt", true)
			if pp and pr then table.insert(out, {Model = b, PromptPart = pp, Prompt = pr}) end
		end
	end
	return out
end

function Fn.btnPart(btn)
	if btn:IsA("BasePart") then return btn end
	for _, d in ipairs(btn:GetDescendants()) do
		if (d.Name == "TouchInterest" or d:IsA("TouchInterest")) and d.Parent and d.Parent:IsA("BasePart") then return d.Parent end
	end
	return btn:FindFirstChild("Neon", true) or btn:FindFirstChildWhichIsA("BasePart", true)
end

function Fn.btnPriceText(btn)
	local lbl = btn:FindFirstChild("Price", true)
	if lbl then
		local ok, t = pcall(function() return lbl.Text end)
		if ok and t and t ~= "" then return t end
		local a = lbl:GetAttribute("Text")
		if a and a ~= "" then return tostring(a) end
	end
	local nc = btn.Name:match("%$[%w,%.]+")
	if nc then return nc end
	local c = btn:GetAttribute("Cost")
	return c and ("$" .. tostring(c)) or nil
end

function Fn.availButtons(kind)
	local out = {}
	if not State.CachedButtons or not State.CachedButtons.Parent then
		State.CachedButtons = mine:FindFirstChild("UnpurchasedButtons")
	end
	if not State.CachedButtons then return out end
	for _, btn in ipairs(State.CachedButtons:GetChildren()) do
		local low = string.lower(btn.Name)
		local gp = low:find("gamepass") or low:find("2x") or low:find("paths") or low:find("highlight")
		if Fn.btnPart(btn) and not gp then
			local pt = Fn.btnPriceText(btn)
			local reb = pt and string.find(string.lower(pt), "rebirth") ~= nil
			local med = pt and string.find(string.lower(pt), "medal") ~= nil
			local rbx = pt and (string.find(pt, "R%$") ~= nil or string.find(string.lower(pt), "robux") ~= nil)
			local spc = pt and string.find(pt, "%[.-%]") ~= nil
			local ok = (kind == "rebirth" and reb)
				or (kind == "medal" and med and not reb)
				or (kind == "cash" and not reb and not med and not (State.HideRobux and rbx) and not (State.HideSpecial and spc))
			if ok then table.insert(out, btn) end
		end
	end
	table.sort(out, function(a, b) return (Fn.parseMoney(Fn.btnPriceText(a)) or math.huge) < (Fn.parseMoney(Fn.btnPriceText(b)) or math.huge) end)
	return out
end

function Fn.buyBtn(btn)
	local pt = Fn.btnPart(btn)
	local h = Fn.hrp()
	if h and pt then
		Fn.tp(pt.Position + Vector3.new(0, 3, 0))
		task.wait(0.2)
		Fn.touch(pt)
		task.wait(0.2)
	end
end

--// Operations Helpers
function Fn.opsTargets()
	local kLow = string.lower(tostring(State.OpsSelectedKey or ""))
	local h = Fn.hrp()
	local orig = (h and h.Position) or Vector3.zero
	local now = os.clock()
	local list = {}
	if kLow:find("air defense", 1, true) or kLow == "airdefense" then
		local c, _, r = Fn.airdrops()
		for _, grp in ipairs({{c, "CashDrop"}, {r, "ResearchDrop"}}) do
			for _, o in ipairs(grp[1]) do
				if o and o.Parent and not (Cooldowns.Ops[o:GetFullName()] and Cooldowns.Ops[o:GetFullName()] > now) then
					local pr, pt = Fn.promptPart(o)
					if pt and pt:IsA("BasePart") then
						table.insert(list, {Kind = grp[2], OpName = "Air Defense", PromptName = o.Name, Path = o:GetFullName(), Model = o, Prompt = pr, Part = pt, Dist = (pt.Position - orig).Magnitude})
					end
				end
			end
		end
	elseif kLow:find("caravan", 1, true) then
		return {{Kind = "VehicleSeat", OpName = "Caravan", PromptName = State.OpsCaravanVehicle or "MRZR Buggy", Dist = 0, Part = h}}
	end
	local of = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Operations")
	if of then
		local filt = (State.OpsSelectedKey and State.OpsSelectedKey ~= "ALL") and State.OpsSelectedKey or nil
		for _, opF in ipairs(of:GetChildren()) do
			if not filt or string.lower(opF.Name) == string.lower(filt) then
				for _, d in ipairs(opF:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						local pth = d:GetFullName()
						if not (Cooldowns.Ops[pth] and Cooldowns.Ops[pth] > now) then
							local en = true
							pcall(function() en = (d.Enabled ~= false) end)
							local cur, pt = d.Parent, nil
							while cur and cur ~= Workspace do
								if cur:IsA("BasePart") then pt = cur break end
								if cur:IsA("Model") then pt = cur.PrimaryPart or cur:FindFirstChildWhichIsA("BasePart", true) if pt then break end end
								cur = cur.Parent
							end
							if en and pt then
								table.insert(list, {Kind = "OpPrompt", OpName = opF.Name, PromptName = d.Name, Path = pth, Prompt = d, Part = pt, Dist = (pt.Position - orig).Magnitude})
							end
						end
					end
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.Dist < b.Dist end)
	return list
end

function Fn.collectOp(node)
	if not node or not node.Part or not Fn.hrp() then return false end
	local okP, pos = pcall(function() return node.Part.Position end)
	if not okP or typeof(pos) ~= "Vector3" then return false end
	Fn.tp(pos + Vector3.new(0, 3.5, 0))
	task.wait(0.25)
	Fn.touch(node.Part)
	if node.Prompt then Fn.prompt(node.Prompt, State.OpsHoldTime) else Fn.holdKey("E", math.max(State.OpsHoldTime, 1)) end
	local dl = os.clock() + 1.25
	while os.clock() < dl do
		local alive = pcall(function()
			return node.Model and node.Model.Parent ~= nil or (node.Prompt and node.Prompt.Parent ~= nil and node.Part.Parent ~= nil)
		end)
		if not alive then return true end
		local p2Ok, p2 = pcall(function() return node.Part.Position end)
		if p2Ok and typeof(p2) == "Vector3" then
			Fn.tp(p2 + Vector3.new(0, 3.5, 0))
			Fn.touch(node.Part)
			if node.Prompt then Fn.prompt(node.Prompt, 0.25) end
		end
		task.wait(0.2)
	end
	return not pcall(function()
		return node.Model and node.Model.Parent ~= nil or (node.Prompt and node.Prompt.Parent ~= nil and node.Part.Parent ~= nil)
	end)
end

--// Background Loops
task.spawn(function()
	while true do
		task.wait(3)
		if State.AutoRepair and not State.Pumping and Fn.hrp() then
			local po = mine:FindFirstChild("PurchasedObjects")
			if po then
				local orig = Fn.hrp().Position
				for _, d in ipairs(po:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						local en, a, o = false, "", ""
						pcall(function() en, a, o = d.Enabled, tostring(d.ActionText or ""), tostring(d.ObjectText or "") end)
						if en and (a:find("Repair") or o:find("Repair")) and d.Parent and d.Parent:IsA("BasePart") then
							Fn.tp(d.Parent.Position + Vector3.new(0, 3, 0))
							task.wait(0.5)
							Fn.prompt(d, 4)
							task.wait(0.5)
						end
					end
				end
				Fn.tp(orig)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(3)
		if State.AutoRebirth and not State.Pumping and Fn.hrp() then
			for _, d in ipairs(mine:GetDescendants()) do
				if d:IsA("ProximityPrompt") then
					local ok, en, act = pcall(function() return d.Enabled, string.lower(tostring(d.ActionText or "")) end)
					if ok and en and act:find("rebirth") and d.Parent and d.Parent:IsA("BasePart") then
						State.Pumping = true
						local orig = Fn.hrp().Position
						Fn.tp(d.Parent.Position + Vector3.new(0, 3, 0))
						task.wait(1)
						Fn.prompt(d, 4)
						task.wait(1)
						Fn.tp(orig)
						State.Pumping = false
						break
					end
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(1.5)
		if State.AutoCollectCrates and not State.Pumping and Fn.hrp() then
			for _, c in ipairs(Fn.crates(true)) do
				if not State.AutoCollectCrates or State.Pumping then break end
				if c.Model and c.Model.Parent and os.clock() - (Cooldowns.Crate[c.Model] or 0) > 12 then
					State.Pumping = true
					Cooldowns.Crate[c.Model] = os.clock()
					Fn.tp(c.PromptPart.Position + Vector3.new(0, 3, 0))
					task.wait(0.6)
					Fn.touch(c.PromptPart)
					Fn.prompt(c.Prompt, State.CrateHold)
					task.wait(0.7)
					if State.CrateSell and State.CrateUpgrade then
						Fn.deliverDeposit(State.CrateAlt)
						State.CrateAlt = not State.CrateAlt
					elseif State.CrateUpgrade or State.CrateSell then
						Fn.deliverDeposit(State.CrateUpgrade)
					end
					State.Pumping = false
					break
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if State.AutoCollectCosmic and not State.Pumping and Fn.hrp() then
			local frs = Fn.cosmics()
			if #frs > 0 then
				local orig = Fn.hrp().Position
				local moved = false
				for _, fr in ipairs(frs) do
					if not State.AutoCollectCosmic or State.Pumping then break end
					if fr.Model and fr.Model.Parent and os.clock() - (Cooldowns.Cosmic[fr.Model] or 0) > 5 then
						State.Pumping = true
						moved = true
						Cooldowns.Cosmic[fr.Model] = os.clock()
						Fn.tp(fr.PromptPart.Position + Vector3.new(0, 3, 0))
						task.wait(0.15)
						Fn.prompt(fr.Prompt, State.CosmicHold)
						task.wait(0.15)
						State.Pumping = false
					end
				end
				if moved then Fn.tp(orig) end
				State.Pumping = false
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		if not Fn.oilAuto() then
			if State.Pumping then State.Pumping = false end
			continue
		end
		if not State.Pumping and Fn.hrp() then
			for _, b in ipairs(Fn.readyBarrels()) do
				if not Fn.oilAuto() then break end
				if b.Model and b.Model.Parent and os.clock() - (Cooldowns.Oil[b.Model.Name] or 0) > 15 then
					State.Pumping = true
					local orig = Fn.hrp().Position
					Cooldowns.Oil[b.Model.Name] = os.clock()
					Fn.tp(b.PromptPart.Position + Vector3.new(0, 3, 0))
					task.wait(0.8)
					if Fn.oilAuto() then
						Fn.touch(b.PromptPart)
						Fn.prompt(b.Prompt, State.OilHold)
						task.wait(0.5)
					end
					if Fn.oilAuto() then
						if State.OilSell and State.OilUpgrade then
							Fn.deliverDeposit(State.OilAlt)
							State.OilAlt = not State.OilAlt
						else
							Fn.deliverDeposit(State.OilUpgrade)
						end
					end
					if Fn.oilAuto() then Fn.tp(orig) end
					State.Pumping = false
					break
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.6)
		if State.OpsCaravanAuto and not State.Pumping then
			local total = tonumber(State.OpsCaravanDuration) or 300
			local vName = State.OpsCaravanVehicle or "MRZR Buggy"
			local h = Fn.hrp()
			local sPos = h and h.Position
			State.Pumping = true
			State.OpsCurrentTarget = vName
			State.OpsStatus = "Spawning " .. vName
			if sPos and Fn.tpGarage() then task.wait(0.35) end
			Fn.spawnRemote(vName)
			local seat, model = Fn.waitSeat(6)
			if not seat and not model then
				Fn.notify("Error: Cannot spawn " .. vName .. " (not owned or not enough parts)")
				if sPos then Fn.tp(sPos) end
				State.Pumping = false
				State.OpsCaravanAuto = false
				State.OpsStatus = "Caravan failed"
				continue
			end
			if sPos then Fn.moveVehPos(seat, model, sPos) end
			local t0 = os.clock()
			while State.OpsCaravanAuto and (os.clock() - t0) < total do
				local hum = Fn.hum()
				if hum and not hum.Sit then
					if seat and seat.Parent then pcall(function() seat:Sit(hum) end) end
					pcall(function() hum.Sit = true end)
				end
				State.OpsStatus = string.format("Seated in %s (%ds left)", vName, math.max(0, math.ceil(total - (os.clock() - t0))))
				task.wait(1)
			end
			if (os.clock() - t0) >= (total - 0.5) then State.OpsCompletedCount = State.OpsCompletedCount + 1 end
			State.OpsStatus = "Caravan done"
			if sPos then Fn.tp(sPos) end
			State.Pumping = false
		elseif not State.OpsCaravanAuto and State.OpsAutoFarm and not State.Pumping then
			local nodes = Fn.opsTargets()
			if #nodes == 0 then
				State.OpsCurrentTarget = "None"
				State.OpsStatus = "Waiting for Ops"
				task.wait(1.2)
			else
				local ch = nodes[1]
				local h = Fn.hrp()
				local ret = h and h.Position
				State.Pumping = true
				State.OpsCurrentTarget = string.format("%s (%.0f st)", ch.PromptName, ch.Dist)
				State.OpsStatus = "Collecting: " .. ch.PromptName
				if Fn.collectOp(ch) then
					State.OpsCompletedCount = State.OpsCompletedCount + 1
				else
					Cooldowns.Ops[ch.Path] = os.clock() + 6
				end
				if ret then Fn.tp(ret) end
				State.Pumping = false
			end
		elseif not State.OpsAutoFarm and not State.OpsCaravanAuto and not State.Pumping and State.OpsStatus ~= "Idle" then
			State.OpsCurrentTarget = "None"
			State.OpsStatus = "Idle"
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		if State.AntiAFK then Fn.tapKey("Space") end
	end
end)

task.spawn(function()
	while true do
		if not State.AutoPump or State.Pumping then task.wait(0.5) continue end
		local po = mine:FindFirstChild("PurchasedObjects")
		local core, manual
		if po then
			for _, o in ipairs(po:GetChildren()) do
				if string.sub(o.Name, 1, 4) == "Pump" and o:FindFirstChild("Manual1") then
					core = o.Manual1:FindFirstChild("Core", true)
					manual = o.Manual1
					if core and core:IsA("BasePart") then break end
				end
			end
		end
		if core and Fn.hrp() then
			State.Pumping = true
			Fn.tp(core.Position + Vector3.new(0, 3, 0))
			task.wait(1)
			local pr = manual:FindFirstChildWhichIsA("ProximityPrompt", true)
			if pr then Fn.prompt(pr, 2.2) else Fn.holdKey("E", 2.2) end
			task.wait(1.5)
			local t0 = os.clock()
			while State.AutoPump and os.clock() - t0 < State.PumpTime do
				Fn.tapKey("E")
				task.wait(0.15)
			end
			Fn.tapKey("Space")
			task.wait(1)
			State.Pumping = false
			task.wait(2)
		else
			task.wait(2)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(State.BuySpeed)
		if (State.AutoBuyCash or State.AutoBuyMedals or State.AutoBuyRebirth) and not State.Pumping and Fn.hrp() then
			local orig = Fn.hrp().Position
			for _, k in ipairs({"cash", "medal", "rebirth"}) do
				if (k == "cash" and State.AutoBuyCash) or (k == "medal" and State.AutoBuyMedals) or (k == "rebirth" and State.AutoBuyRebirth) then
					for _, b in ipairs(Fn.availButtons(k)) do
						if not (State.AutoBuyCash or State.AutoBuyMedals or State.AutoBuyRebirth) or State.Pumping then break end
						Fn.buyBtn(b)
					end
				end
			end
			Fn.tp(orig)
		end
	end
end)

--// UI Builder & Real Overlay Dropdowns
local UI = {Static = {}, Dynamic = {}, Player = {}, Troll = {}, Dropdown = {}, Tabs = {}, Secs = {}}

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 560, 0, 390)
main.Position = UDim2.new(0.5, -280, 0.5, -195)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 22)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(40, 40, 45)
stroke.Thickness = 1

local dropdownLayer = Instance.new("Frame")
dropdownLayer.Name = "DropdownLayer"
dropdownLayer.Size = UDim2.new(1, 0, 1, 0)
dropdownLayer.BackgroundTransparency = 1
dropdownLayer.BorderSizePixel = 0
dropdownLayer.Visible = false
dropdownLayer.Active = false
dropdownLayer.ZIndex = 50
dropdownLayer.Parent = main

local dropdownPanel = Instance.new("ScrollingFrame")
dropdownPanel.Name = "DropdownPanel"
dropdownPanel.Size = UDim2.new(0, 240, 0, 160)
dropdownPanel.Position = UDim2.new(0, 0, 0, 0)
dropdownPanel.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
dropdownPanel.BorderSizePixel = 0
dropdownPanel.ScrollBarThickness = 3
dropdownPanel.ScrollBarImageColor3 = Color3.fromRGB(95, 95, 108)
dropdownPanel.CanvasSize = UDim2.new(0, 0, 0, 0)
dropdownPanel.ZIndex = 60
dropdownPanel.Parent = dropdownLayer
Instance.new("UICorner", dropdownPanel).CornerRadius = UDim.new(0, 6)
local ddStroke = Instance.new("UIStroke", dropdownPanel)
ddStroke.Color = Color3.fromRGB(75, 82, 102)
ddStroke.Thickness = 1

local activeDropdown = nil

function UI.closeDropdown()
	activeDropdown = nil
	dropdownLayer.Visible = false
	UI.Dropdown = {}
	for _, ch in ipairs(dropdownPanel:GetChildren()) do
		if not ch:IsA("UIStroke") and not ch:IsA("UICorner") then
			ch:Destroy()
		end
	end
	dropdownPanel.CanvasPosition = Vector2.zero
	dropdownPanel.CanvasSize = UDim2.new(0, 0, 0, 0)
end

function UI.bind(grp, obj, fn)
	table.insert(grp, {obj = obj, fn = fn})
end

function UI.inside(o, p)
	local a, sz = o.AbsolutePosition, o.AbsoluteSize
	return p.X >= a.X and p.X <= a.X + sz.X and p.Y >= a.Y and p.Y <= a.Y + sz.Y
end

function UI.clickable(o, p)
	if not o.Parent or not gui.Enabled then return false end
	local cur = o
	while cur and cur ~= gui do
		if cur:IsA("GuiObject") then
			if not cur.Visible then return false end
			if cur ~= o and cur.ClipsDescendants and not UI.inside(cur, p) then return false end
		end
		cur = cur.Parent
	end
	return UI.inside(o, p)
end

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	local p = UserInputService:GetMouseLocation()

	if activeDropdown and dropdownLayer.Visible then
		for i = #UI.Dropdown, 1, -1 do
			if UI.clickable(UI.Dropdown[i].obj, p) then
				task.spawn(UI.Dropdown[i].fn)
				return
			end
		end
		local trigger = activeDropdown.trigger
		local clickedTrigger = trigger and UI.clickable(trigger, p)
		UI.closeDropdown()
		if clickedTrigger then return end
		return
	end

	for _, grp in ipairs({UI.Troll, UI.Player, UI.Dynamic, UI.Static}) do
		for i = #grp, 1, -1 do
			if UI.clickable(grp[i].obj, p) then task.spawn(grp[i].fn) return end
		end
	end
end)

function UI.btn(grp, parent, text, fn)
	local b = Instance.new("TextLabel")
	b.Text = text or ""
	b.BorderSizePixel = 0
	b.Active = true
	b.Parent = parent
	UI.bind(grp, b, fn)
	return b
end

local sidebar = Instance.new("ScrollingFrame")
sidebar.Size = UDim2.new(0, 140, 1, -50)
sidebar.Position = UDim2.new(0, 0, 0, 50)
sidebar.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
sidebar.BorderSizePixel = 0
sidebar.ScrollBarThickness = 2
sidebar.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 85)
sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
sidebar.ZIndex = 1
sidebar.Parent = main
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 8)

local cornerFix = Instance.new("Frame")
cornerFix.Size = UDim2.new(0, 10, 1, -50)
cornerFix.Position = UDim2.new(0, 130, 0, 50)
cornerFix.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
cornerFix.BorderSizePixel = 0
cornerFix.Active = false
cornerFix.Parent = main

local logo = Instance.new("TextLabel")
logo.Size = UDim2.new(1, 0, 0, 40)
logo.Position = UDim2.new(0, 0, 0, 5)
logo.BackgroundTransparency = 1
logo.Active = true
logo.Text = "War Tycoon"
logo.TextColor3 = Color3.fromRGB(255, 255, 255)
logo.Font = Enum.Font.GothamBold
logo.TextSize = 18
logo.Parent = main
UI.bind(UI.Static, logo, function()
	UI.closeDropdown()
	local m0, p0 = UserInputService:GetMouseLocation(), main.Position
	while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
		local d = UserInputService:GetMouseLocation() - m0
		main.Position = UDim2.new(p0.X.Scale, p0.X.Offset + d.X, p0.Y.Scale, p0.Y.Offset + d.Y)
		task.wait()
	end
end)

local pagesContainer = Instance.new("Frame")
pagesContainer.Size = UDim2.new(1, -170, 1, -70)
pagesContainer.Position = UDim2.new(0, 155, 0, 60)
pagesContainer.BackgroundTransparency = 1
pagesContainer.ClipsDescendants = true
pagesContainer.Parent = main

function UI.layoutPage(page)
	local y = 0
	for _, s in ipairs(UI.Secs[page] or {}) do
		s.frame.Position = UDim2.new(0, 0, 0, y)
		y = y + s.height + 10
	end
	page.CanvasSize = UDim2.new(0, 0, 0, y)
end

function UI.relayout(sec)
	local y = 45
	for _, r in ipairs(sec.rows) do
		if r.Visible then
			r.Position = UDim2.new(0, 10, 0, y)
			y = y + 40
		end
	end
	sec.height = y + 5
	sec.frame.Size = UDim2.new(1, -8, 0, sec.height)
	UI.layoutPage(sec.page)
end

function UI.addRow(sec, row)
	row.Size = UDim2.new(1, -20, 0, 35)
	table.insert(sec.rows, row)
	UI.relayout(sec)
end

function UI.clearRows(sec)
	for _, r in ipairs(sec.rows) do r:Destroy() end
	sec.rows = {}
	UI.relayout(sec)
end

function UI.selectTab(idx)
	UI.closeDropdown()
	for i, t in ipairs(UI.Tabs) do
		local act = (i == idx)
		t.Page.Visible = act
		t.Button.BackgroundColor3 = act and Color3.fromRGB(35, 35, 40) or Color3.fromRGB(15, 15, 18)
		t.Button.TextColor3 = act and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 150, 160)
	end
end

function UI.tab(name)
	local idx = #UI.Tabs + 1
	local btn = UI.btn(UI.Static, sidebar, name, function() UI.selectTab(idx) end)
	btn.Size = UDim2.new(1, -20, 0, 36)
	btn.Position = UDim2.new(0, 10, 0, 8 + (idx - 1) * 41)
	btn.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	btn.TextColor3 = Color3.fromRGB(150, 150, 160)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.ZIndex = 2
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	sidebar.CanvasSize = UDim2.new(0, 0, 0, 8 + idx * 41 + 4)

	local page = Instance.new("ScrollingFrame", pagesContainer)
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Visible = false
	page.ScrollBarThickness = 2
	page.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 85)
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if activeDropdown and activeDropdown.page == page then
			UI.closeDropdown()
		end
	end)
	UI.Secs[page] = {}
	table.insert(UI.Tabs, {Button = btn, Page = page})
	return page
end

function UI.section(page, titleText)
	local frame = Instance.new("Frame", page)
	frame.Size = UDim2.new(1, -8, 0, 50)
	frame.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
	frame.BorderSizePixel = 0
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

	local title = Instance.new("TextLabel", frame)
	title.Size = UDim2.new(1, -20, 0, 40)
	title.Position = UDim2.new(0, 15, 0, 5)
	title.BackgroundTransparency = 1
	title.Text = titleText
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextXAlignment = Enum.TextXAlignment.Left

	local sec = {frame = frame, page = page, rows = {}, height = 50, title = title}
	table.insert(UI.Secs[page], sec)
	UI.relayout(sec)
	return sec
end

function UI.row(sec)
	local r = Instance.new("Frame", sec.frame)
	r.Size = UDim2.new(1, -20, 0, 35)
	r.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	r.BorderSizePixel = 0
	Instance.new("UICorner", r).CornerRadius = UDim.new(0, 6)
	return r
end

function UI.label(parent, text, w)
	local l = Instance.new("TextLabel", parent)
	l.Size = UDim2.new(1, w or -20, 1, 0)
	l.Position = UDim2.new(0, 15, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = Color3.fromRGB(230, 230, 230)
	l.Font = Enum.Font.Gotham
	l.TextSize = 13
	l.TextXAlignment = Enum.TextXAlignment.Left
	return l
end

function UI.statusRow(sec, text)
	local r = UI.row(sec)
	local l = UI.label(r, text, -20)
	l.TextXAlignment = Enum.TextXAlignment.Center
	UI.addRow(sec, r)
	return l
end

function UI.toggle(sec, name, def, cb)
	local r = UI.row(sec)
	UI.label(r, name, -60)
	local on = def
	local tb, kn
	local function flip()
		on = not on
		tb.BackgroundColor3 = on and Color3.fromRGB(200, 200, 200) or Color3.fromRGB(50, 50, 55)
		kn.Position = on and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 4, 0.5, -7)
		if cb then cb(on) end
	end
	tb = UI.btn(UI.Static, r, "", flip)
	tb.Size = UDim2.new(0, 36, 0, 20)
	tb.Position = UDim2.new(1, -46, 0.5, -10)
	tb.BackgroundColor3 = def and Color3.fromRGB(200, 200, 200) or Color3.fromRGB(50, 50, 55)
	Instance.new("UICorner", tb).CornerRadius = UDim.new(1, 0)
	kn = Instance.new("Frame", tb)
	kn.Size = UDim2.new(0, 14, 0, 14)
	kn.Position = def and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 4, 0.5, -7)
	kn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	kn.BorderSizePixel = 0
	Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
	UI.bind(UI.Static, kn, flip)
	UI.addRow(sec, r)
end

function UI.slider(sec, name, def, minV, maxV, stepV, cb)
	local r = UI.row(sec)
	UI.label(r, name, -100)
	local cur = def
	local vb
	vb = UI.btn(UI.Static, r, tostring(def), function()
		cur = cur + stepV
		if cur > maxV + 1e-6 then cur = minV end
		cur = math.floor(cur * 100 + 0.5) / 100
		vb.Text = tostring(cur)
		if cb then cb(cur) end
	end)
	vb.Size = UDim2.new(0, 50, 0, 20)
	vb.Position = UDim2.new(1, -65, 0.5, -10)
	vb.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	vb.TextColor3 = Color3.fromRGB(255, 255, 255)
	vb.Font = Enum.Font.GothamBold
	vb.TextSize = 12
	Instance.new("UICorner", vb).CornerRadius = UDim.new(0, 4)
	UI.addRow(sec, r)
end

function UI.inputBox(sec, name, def, minV, maxV, cb)
	local r = UI.row(sec)
	UI.label(r, name, -110)

	local function clampVal(n)
		if type(minV) == "number" then n = math.max(minV, n) end
		if type(maxV) == "number" then n = math.min(maxV, n) end
		return math.floor(n * 100 + 0.5) / 100
	end

	local cur = clampVal(tonumber(def) or 0)
	local isEditing = false

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0, 68, 0, 22)
	box.Position = UDim2.new(1, -80, 0.5, -11)
	box.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.PlaceholderText = tostring(cur)
	box.Text = tostring(cur)
	box.Font = Enum.Font.GothamBold
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.BorderSizePixel = 0
	box.Parent = r
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)
	local bStroke = Instance.new("UIStroke", box)
	bStroke.Color = Color3.fromRGB(70, 74, 88)
	bStroke.Thickness = 1

	local function commit(rawOverride)
		local sourceText = rawOverride ~= nil and tostring(rawOverride) or tostring(box.Text or "")
		local rawNum = sourceText:match("[%d%.%-]+")
		local parsed = tonumber(rawNum)
		if parsed ~= nil then
			cur = clampVal(parsed)
			if cb then cb(cur) end
		end
		box.Text = tostring(cur)
	end

	box.Focused:Connect(function()
		isEditing = true
	end)

	box.FocusLost:Connect(function(enterPressed)
		local finalText = box.Text
		isEditing = false
		task.defer(function()
			if not isEditing then
				commit(finalText)
			end
		end)
		if enterPressed then
			commit(finalText)
		end
	end)

	UI.addRow(sec, r)

	return {
		row = r,
		box = box,
		get = function() return cur end,
		set = function(v)
			local n = tonumber(v)
			if n == nil then return end
			cur = clampVal(n)
			if not isEditing then
				box.Text = tostring(cur)
			end
			if cb then cb(cur) end
		end,
	}
end

function UI.action(grp, sec, text, cb)
	local r = UI.row(sec)
	local b = UI.btn(grp, r, text, cb)
	b.Size = UDim2.new(1, -30, 0, 35)
	b.Position = UDim2.new(0, 15, 0, 0)
	b.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	UI.addRow(sec, r)
	return b
end

--// Expandable Dropdown Component
function UI.dropdown(sec, prefix, getCurrent, getItems, onSelect)
	local r = UI.row(sec)
	local btn = UI.btn(UI.Static, r, "", nil)
	btn.Size = UDim2.new(1, -30, 0, 35)
	btn.Position = UDim2.new(0, 15, 0, 0)
	btn.BackgroundColor3 = Color3.fromRGB(38, 42, 52)
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	local function refreshText(isOpen)
		local cur = getCurrent and getCurrent() or ""
		local arrow = isOpen and " ▲" or " ▼"
		btn.Text = tostring(prefix) .. ": " .. tostring(cur) .. arrow
	end
	refreshText(false)

	local function openMenu()
		if activeDropdown and activeDropdown.trigger == btn then
			UI.closeDropdown()
			refreshText(false)
			return
		end
		UI.closeDropdown()

		local items = getItems and getItems() or {}
		if #items == 0 then
			Fn.notify("No options available for " .. tostring(prefix))
			return
		end

		activeDropdown = {
			trigger = btn,
			page = sec.page,
			onClose = function() refreshText(false) end,
		}
		refreshText(true)

		local bPos = btn.AbsolutePosition
		local bSize = btn.AbsoluteSize
		local mPos = main.AbsolutePosition
		local mSize = main.AbsoluteSize

		local relX = math.clamp(bPos.X - mPos.X, 8, math.max(8, mSize.X - bSize.X - 8))
		local itemH = 28
		local pad = 4
		local contentH = (#items * itemH) + (pad * 2)
		local maxH = 165
		local panelH = math.min(maxH, contentH)

		local belowY = (bPos.Y - mPos.Y) + bSize.Y + 4
		local aboveY = (bPos.Y - mPos.Y) - panelH - 4
		local relY = belowY
		if (belowY + panelH) > (mSize.Y - 8) and aboveY >= 8 then
			relY = aboveY
		else
			relY = math.clamp(belowY, 8, math.max(8, mSize.Y - panelH - 8))
		end

		dropdownPanel.Size = UDim2.new(0, bSize.X, 0, panelH)
		dropdownPanel.Position = UDim2.new(0, relX, 0, relY)
		dropdownPanel.CanvasSize = UDim2.new(0, 0, 0, contentH)
		dropdownPanel.CanvasPosition = Vector2.zero

		local curVal = getCurrent and getCurrent()
		for i, raw in ipairs(items) do
			local label = type(raw) == "table" and tostring(raw.label or raw.value or "") or tostring(raw)
			local val = type(raw) == "table" and (raw.value ~= nil and raw.value or raw.label) or raw
			local isSelected = (val == curVal) or (label == curVal)

			local opt = Instance.new("TextLabel")
			opt.Size = UDim2.new(1, -12, 0, itemH - 2)
			opt.Position = UDim2.new(0, 6, 0, pad + (i - 1) * itemH)
			opt.BackgroundColor3 = isSelected and Color3.fromRGB(56, 86, 132) or Color3.fromRGB(28, 28, 34)
			opt.TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(225, 225, 232)
			opt.Font = isSelected and Enum.Font.GothamBold or Enum.Font.Gotham
			opt.TextSize = 12
			opt.TextXAlignment = Enum.TextXAlignment.Left
			opt.Text = "  " .. label
			opt.BorderSizePixel = 0
			opt.Active = true
			opt.ZIndex = 65
			opt.Parent = dropdownPanel
			Instance.new("UICorner", opt).CornerRadius = UDim.new(0, 4)

			UI.bind(UI.Dropdown, opt, function()
				UI.closeDropdown()
				if onSelect then onSelect(val, label) end
				refreshText(false)
			end)
		end

		dropdownLayer.Visible = true
	end

	UI.bind(UI.Static, btn, openMenu)
	UI.addRow(sec, r)

	return {
		button = btn,
		refresh = function()
			refreshText(activeDropdown and activeDropdown.trigger == btn)
		end,
	}
end

local mountDropdowns = {}
syncMountSelectors = function()
	for _, dd in ipairs(mountDropdowns) do
		if dd and dd.refresh then dd.refresh() end
	end
end

function UI.mountSpawnerBlock(sec)
	local dd = UI.dropdown(sec, "Mount", function()
		return State.SelectedMount or "MRZR Buggy"
	end, function()
		return ownedMounts
	end, function(val)
		Fn.setSelectedMount(val)
	end)
	table.insert(mountDropdowns, dd)

	local btnRow = UI.row(sec)
	local spawnBtn = UI.btn(UI.Static, btnRow, "Spawn", function()
		Fn.spawnMount(State.SelectedMount, false)
	end)
	spawnBtn.Size = UDim2.new(0.5, -4, 0, 27)
	spawnBtn.Position = UDim2.new(0, 4, 0.5, -13.5)
	spawnBtn.BackgroundColor3 = Color3.fromRGB(55, 110, 75)
	spawnBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	spawnBtn.Font = Enum.Font.GothamBold
	spawnBtn.TextSize = 12
	Instance.new("UICorner", spawnBtn).CornerRadius = UDim.new(0, 5)

	local bringBtn = UI.btn(UI.Static, btnRow, "Spawn & Bring", function()
		Fn.spawnMount(State.SelectedMount, true)
	end)
	bringBtn.Size = UDim2.new(0.5, -4, 0, 27)
	bringBtn.Position = UDim2.new(0.5, 0, 0.5, -13.5)
	bringBtn.BackgroundColor3 = Color3.fromRGB(55, 85, 130)
	bringBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	bringBtn.Font = Enum.Font.GothamBold
	bringBtn.TextSize = 12
	Instance.new("UICorner", bringBtn).CornerRadius = UDim.new(0, 5)
	UI.addRow(sec, btnRow)
end

function UI.buyRow(sec, btn)
	local r = UI.row(sec)
	UI.label(r, btn.Name, -190)
	local cl = Instance.new("TextLabel", r)
	cl.Size = UDim2.new(0, 100, 1, 0)
	cl.Position = UDim2.new(1, -170, 0, 0)
	cl.BackgroundTransparency = 1
	cl.Text = Fn.btnPriceText(btn) or "Unknown"
	cl.TextColor3 = Color3.fromRGB(150, 200, 150)
	cl.Font = Enum.Font.GothamBold
	cl.TextSize = 13
	cl.TextXAlignment = Enum.TextXAlignment.Right
	local bb = UI.btn(UI.Dynamic, r, "Buy", function() task.spawn(Fn.buyBtn, btn) end)
	bb.Size = UDim2.new(0, 50, 0, 20)
	bb.Position = UDim2.new(1, -60, 0.5, -10)
	bb.BackgroundColor3 = Color3.fromRGB(60, 120, 60)
	bb.TextColor3 = Color3.fromRGB(255, 255, 255)
	bb.Font = Enum.Font.GothamBold
	bb.TextSize = 12
	Instance.new("UICorner", bb).CornerRadius = UDim.new(0, 4)
	UI.addRow(sec, r)
end

function UI.playerRow(sec, plr)
	local r = UI.row(sec)
	local tag = Fn.playerStatusTag(plr)
	local baseName = plr.DisplayName ~= plr.Name and string.format("%s (@%s)", plr.DisplayName, plr.Name) or plr.DisplayName
	local lbl = UI.label(r, string.format("%s [%s]", baseName, tag), -220)
	lbl.TextSize = 12

	local defs = {
		{"TP", -212, 32, Color3.fromRGB(55, 95, 150), function() Fn.tpPlr(plr) end},
		{"Car", -176, 36, Color3.fromRGB(55, 120, 75), function() Fn.bringMountToPlr(plr, State.SelectedMount) end},
		{"Kill", -136, 38, Color3.fromRGB(165, 55, 55), function() Fn.killOnce(plr) end},
	}
	for _, d in ipairs(defs) do
		local b = UI.btn(UI.Player, r, d[1], d[5])
		b.Size = UDim2.new(0, d[3], 0, 22)
		b.Position = UDim2.new(1, d[2], 0.5, -11)
		b.BackgroundColor3 = d[4]
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
	end

	local lb
	lb = UI.btn(UI.Player, r, State.LoopTpPlayer == plr and "Loop*" or "Loop", function()
		Fn.toggleLoopTp(plr)
		lb.Text = State.LoopTpPlayer == plr and "Loop*" or "Loop"
	end)
	lb.Size = UDim2.new(0, 42, 0, 22)
	lb.Position = UDim2.new(1, -94, 0.5, -11)
	lb.BackgroundColor3 = Color3.fromRGB(130, 95, 45)
	lb.TextColor3 = Color3.fromRGB(255, 255, 255)
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 11
	Instance.new("UICorner", lb).CornerRadius = UDim.new(0, 4)

	local kb
	kb = UI.btn(UI.Player, r, State.LoopKillPlayer == plr and "LKill*" or "LKill", function()
		Fn.toggleLoopKill(plr)
		kb.Text = State.LoopKillPlayer == plr and "LKill*" or "LKill"
	end)
	kb.Size = UDim2.new(0, 44, 0, 22)
	kb.Position = UDim2.new(1, -48, 0.5, -11)
	kb.BackgroundColor3 = Color3.fromRGB(125, 45, 95)
	kb.TextColor3 = Color3.fromRGB(255, 255, 255)
	kb.Font = Enum.Font.GothamBold
	kb.TextSize = 11
	Instance.new("UICorner", kb).CornerRadius = UDim.new(0, 4)
	UI.addRow(sec, r)

	return {plr = plr, baseName = baseName, label = lbl, lastTag = tag}
end

--// Pages
do
	local t1 = UI.tab("Main")
	local cs = UI.section(t1, "Cash Collectors")
	UI.action(UI.Static, cs, "Collect Starter Cash", function() Fn.collectCash(1) end)
	UI.action(UI.Static, cs, "Collect 2nd Cash", function() Fn.collectCash(2) end)
	UI.action(UI.Static, cs, "Collect 3rd Cash", function() Fn.collectCash(3) end)

	local as = UI.section(t1, "Base Automation")
	UI.toggle(as, "Auto Repair Base Items", State.AutoRepair, function(v) State.AutoRepair = v end)
	UI.toggle(as, "Auto Rebirth", State.AutoRebirth, function(v) State.AutoRebirth = v end)
	UI.toggle(as, "Auto Hand Pump", State.AutoPump, function(v) State.AutoPump = v end)
	UI.slider(as, "Pump Time (s)", State.PumpTime, 5, 60, 5, function(v) State.PumpTime = v end)

	local crs = UI.section(t1, "Part Crates")
	local cLbls = {}
	for _, pfx in ipairs(cratePrefixes) do
		cLbls[pfx] = UI.statusRow(crs, pfx .. "_*: 0 Found")
	end
	UI.toggle(crs, "Auto Collect Crates", State.AutoCollectCrates, function(v) State.AutoCollectCrates = v end)
	UI.toggle(crs, "Farm Land Crates", State.FarmLandCrates, function(v) State.FarmLandCrates = v end)
	UI.toggle(crs, "Farm Air Crates", State.FarmAirCrates, function(v) State.FarmAirCrates = v end)
	UI.toggle(crs, "Farm Naval Crates", State.FarmNavalCrates, function(v) State.FarmNavalCrates = v end)
	UI.toggle(crs, "Crate -> Sell for Cash", State.CrateSell, function(v) State.CrateSell = v end)
	UI.toggle(crs, "Crate -> Upgrade Base", State.CrateUpgrade, function(v) State.CrateUpgrade = v end)

	local cos = UI.section(t1, "Cosmic Fragments")
	local coLbl = UI.statusRow(cos, "CosmicFragment: [NONE]")
	local coBtn = UI.action(UI.Static, cos, "Collect Cosmic Fragments (0)", function()
		if State.Pumping then return end
		local frs = Fn.cosmics()
		if #frs == 0 then Fn.notify("No cosmic fragments") return end
		local h = Fn.hrp()
		local orig = h and h.Position
		State.Pumping = true
		local n = 0
		for _, fr in ipairs(frs) do
			if fr.Model and fr.Model.Parent then
				Fn.tp(fr.PromptPart.Position + Vector3.new(0, 3, 0))
				task.wait(0.15)
				Fn.prompt(fr.Prompt, State.CosmicHold)
				task.wait(0.15)
				Cooldowns.Cosmic[fr.Model] = os.clock()
				n = n + 1
			end
		end
		if orig then Fn.tp(orig) end
		State.Pumping = false
		Fn.notify(string.format("Collected %d/%d cosmic fragment(s)", n, #frs))
	end)
	UI.toggle(cos, "Auto Collect Cosmic Fragments", State.AutoCollectCosmic, function(v) State.AutoCollectCosmic = v end)

	local rs = UI.section(t1, "Rig Status")
	local rLbls = {}
	for _, nm in ipairs(rigNames) do
		rLbls[nm] = UI.statusRow(rs, nm .. ": Inactive")
	end

	local osSec = UI.section(t1, "Oil Barrels (Rigs + Warehouses)")
	UI.toggle(osSec, "Capture Oil -> Sell for Cash", State.OilSell, function(v) State.OilSell = v if not v and not State.OilUpgrade then State.Pumping = false end end)
	UI.toggle(osSec, "Capture Oil -> Upgrade Base", State.OilUpgrade, function(v) State.OilUpgrade = v if not v and not State.OilSell then State.Pumping = false end end)

	local ws = UI.section(t1, "World Events")
	local bCash = UI.action(UI.Static, ws, "Claim Cash Airdrop", function()
		local c = Fn.airdrops()
		local h = Fn.hrp()
		if #c == 0 or not h then return end
		local orig = h.Position
		for _, o in ipairs(c) do
			if Fn.collectWorldItem(o, 5, false) then task.wait(0.5) end
		end
		Fn.tp(orig)
	end)
	local bOilD = UI.action(UI.Static, ws, "Claim Oil -> Deposit", function()
		local _, o = Fn.airdrops()
		local h = Fn.hrp()
		if #o == 0 or not h then return end
		local orig = h.Position
		for _, it in ipairs(o) do
			if Fn.collectWorldItem(it, State.OilHold, false) then Fn.deliverDeposit(false) end
		end
		Fn.tp(orig)
	end)
	local bOilU = UI.action(UI.Static, ws, "Claim Oil -> Upgrade", function()
		local _, o = Fn.airdrops()
		local h = Fn.hrp()
		if #o == 0 or not h then return end
		local orig = h.Position
		for _, it in ipairs(o) do
			if Fn.collectWorldItem(it, State.OilHold, false) then Fn.deliverDeposit(true) end
		end
		Fn.tp(orig)
	end)
	local bRes = UI.action(UI.Static, ws, "Claim Research Airdrop (0)", function()
		local _, _, r = Fn.airdrops()
		local h = Fn.hrp()
		if #r == 0 or not h then Fn.notify("No research airdrops") return end
		local orig = h.Position
		for _, it in ipairs(r) do
			Fn.collectWorldItem(it, State.OpsHoldTime, true)
		end
		Fn.tp(orig)
	end)
	UI.action(UI.Static, ws, "Capture Point (25s)", function()
		local pt = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("CapturePoint")
			and Workspace["Game Systems"].CapturePoint:FindFirstChild("Flag")
			and Workspace["Game Systems"].CapturePoint.Flag:FindFirstChildWhichIsA("BasePart", true)
		local h = Fn.hrp()
		if pt and h then local orig = h.Position Fn.tp(pt.Position + Vector3.new(0, 3, 0)) task.wait(25) Fn.tp(orig) end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			local counts = {Land = 0, Air = 0, Naval = 0}
			for _, cr in ipairs(Fn.crates(false)) do counts[cr.Category] = (counts[cr.Category] or 0) + 1 end
			for _, pfx in ipairs(cratePrefixes) do
				local n = counts[pfx] or 0
				cLbls[pfx].Text = n > 0 and string.format("%s_*: [%d AVAILABLE]", pfx, n) or (pfx .. "_*: [NONE]")
				cLbls[pfx].TextColor3 = n > 0 and Color3.fromRGB(150, 255, 150) or Color3.fromRGB(150, 150, 150)
			end
			local frs = Fn.cosmics()
			coLbl.Text = #frs > 0 and string.format("CosmicFragment: [%d AVAILABLE]", #frs) or "CosmicFragment: [NONE]"
			coLbl.TextColor3 = #frs > 0 and Color3.fromRGB(170, 200, 255) or Color3.fromRGB(150, 150, 150)
			coBtn.Text = string.format("Collect Cosmic Fragments (%d)", #frs)

			local bf = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace")
				and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("OilBarrel")
			for _, nm in ipairs(rigNames) do
				local br = nil
				if bf then for _, ch in ipairs(bf:GetChildren()) do if string.find(ch.Name, nm) then br = ch break end end end
				if br then
					local ft = br:FindFirstChild("DisplayPart") and br.DisplayPart:FindFirstChild("StatusGui") and br.DisplayPart.StatusGui:FindFirstChild("FillText")
					local tx = ""
					if ft then pcall(function() tx = tostring(ft.Text or "") end) end
					rLbls[nm].Text = nm .. (tx == "Ready!" and ": [READY]" or ": [FILLING...]")
					rLbls[nm].TextColor3 = tx == "Ready!" and Color3.fromRGB(150, 255, 150) or Color3.fromRGB(255, 200, 100)
				else
					rLbls[nm].Text = nm .. ": [NOT SPAWNED]"
					rLbls[nm].TextColor3 = Color3.fromRGB(150, 150, 150)
				end
			end

			local c, o, r = Fn.airdrops()
			bCash.Text = string.format("Claim Cash Airdrop (%d)", #c)
			bOilD.Text = string.format("Claim Oil -> Deposit (%d)", #o)
			bOilU.Text = string.format("Claim Oil -> Upgrade (%d)", #o)
			bRes.Text = string.format("Claim Research Airdrop (%d)", #r)
		end
	end)
end

do
	local t2 = UI.tab("Player")
	local actSec = UI.section(t2, "Combat & Loadout")
	local gunSec = UI.section(t2, "Gun Givers (0)")
	local plrSec = UI.section(t2, "Online Players (0)")

	UI.dropdown(actSec, "Kill Spot", function()
		return State.KillOffsetMode
	end, function()
		return killModes
	end, function(val)
		State.KillOffsetMode = tostring(val)
	end)
	UI.slider(actSec, "Kill Distance (studs)", State.KillDistance, 1, 20, 1, function(v) State.KillDistance = v end)
	UI.action(UI.Static, actSec, "Equip Toolbar Weapon", function()
		local w = Fn.equipToolbarWeapon()
		if w then Fn.notify("Equipped " .. w.Name) else Fn.notify("No toolbar weapon found") end
	end)
	UI.action(UI.Static, actSec, "Remove All from Backpack", function()
		Fn.clearBackpack()
	end)
	UI.toggle(actSec, "Auto Delete M17 on Respawn", State.AutoDeleteM17, function(v)
		State.AutoDeleteM17 = v
		if v then
			local n = Fn.deleteM17Now()
			if n > 0 then Fn.notify(string.format("Deleted %d M17", n)) end
		end
	end)
	UI.action(UI.Static, actSec, "Stop Loop TP / Loop Kill / Unseat", function()
		State.LoopTpPlayer = nil
		State.LoopKillPlayer = nil
		if State.SavedKillSpot and Fn.hrp() then Fn.tp(State.SavedKillSpot) end
		Fn.unseat()
		Fn.notify("Stopped loops & unseated")
	end)

	local gunCache = {}
	local gunDd = UI.dropdown(gunSec, "Gun", function()
		return State.SelectedGunName or "[None]"
	end, function()
		local labels = {}
		for _, g in ipairs(gunCache) do table.insert(labels, g.GunName) end
		return labels
	end, function(val)
		State.SelectedGunName = tostring(val)
	end)

	UI.action(UI.Static, gunSec, "Equip Selected Gun", function()
		for _, g in ipairs(gunCache) do
			if g.GunName == State.SelectedGunName then
				Fn.equipGun(g)
				return
			end
		end
		if #gunCache > 0 then
			State.SelectedGunName = gunCache[1].GunName
			gunDd.refresh()
			Fn.equipGun(gunCache[1])
		else
			Fn.notify("No Gun Giver found in PurchasedObjects")
		end
	end)

	local function syncGuns()
		local guns = Fn.ownedGunGivers()
		gunCache = guns
		gunSec.title.Text = string.format("Gun Givers (%d)", #guns)
		if #guns == 0 then
			State.SelectedGunName = nil
		else
			local found = false
			for _, g in ipairs(guns) do
				if g.GunName == State.SelectedGunName then found = true break end
			end
			if not found then State.SelectedGunName = guns[1].GunName end
		end
		gunDd.refresh()
	end
	syncGuns()

	local playerRowRefs = {}
	local lastPlrSig = nil
	local function refreshPlayerTags()
		for _, ref in ipairs(playerRowRefs) do
			if ref.plr and ref.plr.Parent == Players and ref.label and ref.label.Parent then
				local t = Fn.playerStatusTag(ref.plr)
				if t ~= ref.lastTag then
					ref.lastTag = t
					ref.label.Text = string.format("%s [%s]", ref.baseName, t)
				end
			end
		end
	end

	local function syncPlrs()
		local others = {}
		for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then table.insert(others, p) end end
		table.sort(others, function(a, b) return string.lower(a.DisplayName) < string.lower(b.DisplayName) end)
		local parts = {}
		for _, p in ipairs(others) do table.insert(parts, tostring(p.UserId) .. ":" .. p.DisplayName) end
		local sig = table.concat(parts, "|")
		plrSec.title.Text = string.format("Online Players (%d)", #others)
		if sig == lastPlrSig then
			refreshPlayerTags()
			return
		end
		lastPlrSig = sig
		UI.Player = {}
		table.clear(playerRowRefs)
		UI.clearRows(plrSec)
		if #others == 0 then
			UI.statusRow(plrSec, "No other players in server").TextColor3 = Color3.fromRGB(150, 150, 160)
		else
			for _, p in ipairs(others) do
				table.insert(playerRowRefs, UI.playerRow(plrSec, p))
			end
		end
	end
	syncPlrs()
	Players.PlayerAdded:Connect(function() task.defer(syncPlrs) end)
	Players.PlayerRemoving:Connect(function() task.defer(syncPlrs) end)

	task.spawn(function()
		while true do
			task.wait(1.5)
			syncGuns()
			syncPlrs()
		end
	end)
end

--// Troll Tab
do
	local tTroll = UI.tab("Troll")
	local quickSpawnSec = UI.section(tTroll, "Quick Spawn & Car Rig")
	local trollCtrlSec = UI.section(tTroll, "LTpC & Shield Controls")
	local trollPlrSec = UI.section(tTroll, "Players (LTpC)")

	UI.mountSpawnerBlock(quickSpawnSec)

	local carActionRow = UI.row(quickSpawnSec)
	local saveBtn = UI.btn(UI.Static, carActionRow, "Save Car", function()
		Fn.saveNearbyCar()
	end)
	saveBtn.Size = UDim2.new(0.5, -4, 0, 25)
	saveBtn.Position = UDim2.new(0, 0, 0.5, -12.5)
	saveBtn.BackgroundColor3 = Color3.fromRGB(52, 72, 108)
	saveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	saveBtn.Font = Enum.Font.GothamBold
	saveBtn.TextSize = 11
	Instance.new("UICorner", saveBtn).CornerRadius = UDim.new(0, 5)

	local specBtn = UI.btn(UI.Static, carActionRow, "Spec Car: OFF", function()
		Fn.toggleSpecSavedCar()
	end)
	specBtn.Size = UDim2.new(0.5, -4, 0, 25)
	specBtn.Position = UDim2.new(0.5, 4, 0.5, -12.5)
	specBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 54)
	specBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	specBtn.Font = Enum.Font.GothamBold
	specBtn.TextSize = 11
	Instance.new("UICorner", specBtn).CornerRadius = UDim.new(0, 5)
	UI.addRow(quickSpawnSec, carActionRow)

	local shieldLbl = UI.statusRow(trollCtrlSec, "Shield: OFF")

	local function formatTrollPlayerLabel(p, includeUser)
		local suffix = (p == lp) and " [You]" or ""
		if includeUser and p.DisplayName ~= p.Name then
			return string.format("%s (@%s)%s [%s]", p.DisplayName, p.Name, suffix, Fn.playerStatusTag(p))
		end
		return string.format("%s%s [%s]", p.DisplayName, suffix, Fn.playerStatusTag(p))
	end

	local function getTrollCandidates()
		local list = {}
		if lp and lp.Parent == Players then
			table.insert(list, lp)
		end
		local others = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then table.insert(others, p) end
		end
		table.sort(others, function(a, b) return string.lower(a.DisplayName) < string.lower(b.DisplayName) end)
		for _, p in ipairs(others) do
			table.insert(list, p)
		end
		return list
	end

	local targetDd = UI.dropdown(trollCtrlSec, "Target", function()
		local p = State.LtpcPlayer or State.SelectedTarget
		if p and p.Parent == Players then
			return formatTrollPlayerLabel(p, false)
		end
		return "[None]"
	end, function()
		local list = {}
		for _, p in ipairs(getTrollCandidates()) do
			table.insert(list, {
				label = formatTrollPlayerLabel(p, true),
				value = p,
			})
		end
		return list
	end, function(val)
		if typeof(val) == "Instance" and val:IsA("Player") then
			State.SelectedTarget = val
			if syncTrollVisuals then syncTrollVisuals() end
		end
	end)

	UI.dropdown(trollCtrlSec, "LTpC Mode", function()
		return State.LtpcMode
	end, function()
		return ltpcModes
	end, function(val)
		State.LtpcMode = tostring(val)
		Fn.notify("LTpC Mode: " .. State.LtpcMode)
	end)

	UI.inputBox(trollCtrlSec, "Orbit Radius (studs)", State.LtpcOrbitRadius, 1, 150, function(v)
		State.LtpcOrbitRadius = v
	end)

	UI.inputBox(trollCtrlSec, "Orbit Speed", State.LtpcOrbitSpeed, 0.2, 30, function(v)
		State.LtpcOrbitSpeed = v
	end)

	local lockYeetRow = UI.row(trollCtrlSec)
	local lockBtn = UI.btn(UI.Static, lockYeetRow, "Lock LTpC", function()
		local p = State.LtpcPlayer or State.SelectedTarget
		if not p or p.Parent ~= Players then
			p = lp
		end
		if p then Fn.toggleLtpc(p) else Fn.notify("No target player available") end
	end)
	lockBtn.Size = UDim2.new(0.5, -4, 0, 25)
	lockBtn.Position = UDim2.new(0, 0, 0.5, -12.5)
	lockBtn.BackgroundColor3 = Color3.fromRGB(55, 110, 75)
	lockBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	lockBtn.Font = Enum.Font.GothamBold
	lockBtn.TextSize = 11
	Instance.new("UICorner", lockBtn).CornerRadius = UDim.new(0, 5)

	local yeetBtn = UI.btn(UI.Static, lockYeetRow, "Yeet Target", function()
		Fn.yeetTarget(State.LtpcPlayer or State.SelectedTarget)
	end)
	yeetBtn.Size = UDim2.new(0.5, -4, 0, 25)
	yeetBtn.Position = UDim2.new(0.5, 4, 0.5, -12.5)
	yeetBtn.BackgroundColor3 = Color3.fromRGB(165, 65, 55)
	yeetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	yeetBtn.Font = Enum.Font.GothamBold
	yeetBtn.TextSize = 11
	Instance.new("UICorner", yeetBtn).CornerRadius = UDim.new(0, 5)
	UI.addRow(trollCtrlSec, lockYeetRow)

	local shieldBtn = UI.action(UI.Static, trollCtrlSec, "Toggle Car Shield (Bodyguard)", function()
		Fn.toggleCarShield()
	end)

	local trollRowBtns = {}
	syncTrollVisuals = function()
		local carName = (State.LtpcSavedModel and State.LtpcSavedModel.Name)
			or (State.LtpcSavedAnchor and State.LtpcSavedAnchor.Name)
		saveBtn.Text = carName and ("Saved: " .. tostring(carName)) or "Save Car"
		saveBtn.BackgroundColor3 = carName and Color3.fromRGB(46, 98, 72) or Color3.fromRGB(52, 72, 108)

		specBtn.Text = State.LtpcSpecActive and "Spec Car: ON" or "Spec Car: OFF"
		specBtn.BackgroundColor3 = State.LtpcSpecActive and Color3.fromRGB(75, 110, 175) or Color3.fromRGB(45, 45, 54)

		local activeTarget = State.LtpcPlayer or State.SelectedTarget
		if activeTarget and activeTarget.Parent ~= Players then
			activeTarget = nil
		end
		lockBtn.Text = State.LtpcPlayer and "Unlock LTpC*" or "Lock LTpC"
		lockBtn.BackgroundColor3 = State.LtpcPlayer and Color3.fromRGB(165, 75, 55) or Color3.fromRGB(55, 110, 75)
		yeetBtn.Text = State.YeetBusy and "Yeeting..." or "Yeet Target"

		if State.CarShieldActive then
			shieldLbl.Text = "Shield: ON (" .. tostring(carName or "Car") .. ")"
			shieldLbl.TextColor3 = Color3.fromRGB(150, 255, 175)
			shieldBtn.BackgroundColor3 = Color3.fromRGB(46, 98, 72)
		else
			shieldLbl.Text = "Shield: OFF"
			shieldLbl.TextColor3 = Color3.fromRGB(180, 180, 190)
			shieldBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
		end

		for key, item in pairs(trollRowBtns) do
			local plr = item.plr
			local btn = item.btn
			local lbl = item.label
			local active = (State.LtpcPlayer ~= nil and State.LtpcPlayer == plr)
				or (State.LtpcKey ~= nil and State.LtpcKey == key)
			btn.Text = active and "LTpC*" or "LTpC"
			btn.BackgroundColor3 = active and Color3.fromRGB(165, 75, 55) or Color3.fromRGB(55, 120, 75)
			if lbl and lbl.Parent and plr and plr.Parent == Players then
				lbl.Text = formatTrollPlayerLabel(plr, true)
			end
		end

		if targetDd and targetDd.refresh then
			targetDd.refresh()
		end
	end

	local function addTrollPlayerRow(sec, plr)
		local r = UI.row(sec)
		local lbl = UI.label(r, formatTrollPlayerLabel(plr, true), -85)
		lbl.TextSize = 12

		local key = ltpcPlayerKey(plr)
		local b = UI.btn(UI.Troll, r, "LTpC", function()
			Fn.toggleLtpc(plr)
		end)
		b.Size = UDim2.new(0, 62, 0, 22)
		b.Position = UDim2.new(1, -70, 0.5, -11)
		b.BackgroundColor3 = Color3.fromRGB(55, 120, 75)
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)

		trollRowBtns[key] = {plr = plr, btn = b, label = lbl}
		UI.addRow(sec, r)
	end

	local lastTrollPlrSig = nil
	local function syncTrollPlrs()
		local candidates = getTrollCandidates()
		local parts = {}
		for _, p in ipairs(candidates) do table.insert(parts, tostring(p.UserId) .. ":" .. p.DisplayName) end
		local sig = table.concat(parts, "|")
		trollPlrSec.title.Text = string.format("Players (%d)", #candidates)
		if sig == lastTrollPlrSig then
			syncTrollVisuals()
			return
		end
		lastTrollPlrSig = sig
		UI.Troll = {}
		table.clear(trollRowBtns)
		UI.clearRows(trollPlrSec)
		if #candidates == 0 then
			UI.statusRow(trollPlrSec, "No players available").TextColor3 = Color3.fromRGB(150, 150, 160)
		else
			for _, p in ipairs(candidates) do addTrollPlayerRow(trollPlrSec, p) end
		end
		syncTrollVisuals()
	end

	syncTrollPlrs()
	Players.PlayerAdded:Connect(function() task.defer(syncTrollPlrs) end)
	Players.PlayerRemoving:Connect(function(plr)
		if State.LtpcPlayer == plr or State.LtpcKey == ltpcPlayerKey(plr) then
			Fn.stopLtpc(nil)
		end
		task.defer(syncTrollPlrs)
	end)

	task.spawn(function()
		while true do
			task.wait(1.5)
			syncTrollPlrs()
		end
	end)
end

local function refreshBaseSection(sec, includeOwn)
	if not TycoonsFolder then return end
	local seen = {}
	for _, r in ipairs(sec.rows) do
		local l = r:FindFirstChildWhichIsA("TextLabel")
		if l then seen[l.Text] = true end
	end
	local bases = {}
	for _, ty in ipairs(TycoonsFolder:GetChildren()) do
		local isM = (ty == mine)
		if includeOwn or not isM then
			local disp = isM and "Own Base" or ty.Name
			if not getOwnerName(ty) then disp = disp .. " (Unclaimed)" end
			table.insert(bases, {d = disp, t = Fn.basePart(ty), m = isM})
		end
	end
	table.sort(bases, function(a, b)
		if a.m ~= b.m then return a.m end
		return a.d < b.d
	end)
	for _, b in ipairs(bases) do
		if not seen[b.d] then
			UI.action(UI.Static, sec, b.d, function()
				if not b.t then return end
				if includeOwn then
					Fn.tp(b.t.Position + Vector3.new(0, 3, 0))
				else
					Fn.tpCarToSpot(b.t.Position, b.d)
				end
			end)
		end
	end
end

do
	local t3 = UI.tab("Cars")
	local cs = UI.section(t3, "Vehicle Controls")
	UI.action(UI.Static, cs, "Move Car +20 Studs Forward", function() Fn.shiftCar(20) end)
	UI.action(UI.Static, cs, "Bring Seated Car to Saved Spot", function()
		local _, seat, model = Fn.seatedVeh()
		local dest = State.SavedCarSpot or (Fn.hrp() and Fn.hrp().Position)
		if dest and (seat or model) then Fn.moveVehPos(seat, model, dest) end
	end)
	UI.action(UI.Static, cs, "TP to My Garage Floor", Fn.tpGarage)
	UI.action(UI.Static, cs, "Unseat Character", Fn.unseat)

	local spSec = UI.section(t3, "Spawn Mount")
	UI.mountSpawnerBlock(spSec)

	local resSec = UI.section(t3, "Mount Research")
	UI.dropdown(resSec, "Research", function()
		return State.SelectedResearchType
	end, function()
		return researchTypes
	end, function(val)
		State.SelectedResearchType = tostring(val)
	end)
	UI.action(UI.Static, resSec, "Research", function()
		Fn.startMountResearch(State.SelectedMount, State.SelectedResearchType)
	end)

	local poiSec = UI.section(t3, "Car POIs")
	UI.dropdown(poiSec, "Car POI", function()
		return State.SelectedCarPoi
	end, function()
		return carPois
	end, function(val)
		State.SelectedCarPoi = tostring(val)
	end)
	UI.action(UI.Static, poiSec, "Go to Car POI", function()
		Fn.goCarPoi(State.SelectedCarPoi)
	end)

	local carBaseSec = UI.section(t3, "Car -> Other Bases")
	task.spawn(function()
		while true do
			refreshBaseSection(carBaseSec, false)
			task.wait(3)
		end
	end)
end

local cashBuySec, medalBuySec, rebirthBuySec
do
	local t4 = UI.tab("Cash Buy")
	local co = UI.section(t4, "Options")
	UI.toggle(co, "Auto Buy Loop (Cash)", State.AutoBuyCash, function(v) State.AutoBuyCash = v end)
	UI.toggle(co, "Hide Robux Items", State.HideRobux, function(v) State.HideRobux = v end)
	UI.toggle(co, "Hide [FREE] / [INVITE] / [SPINNER]", State.HideSpecial, function(v) State.HideSpecial = v end)
	cashBuySec = UI.section(t4, "Unpurchased Buttons")

	local t5 = UI.tab("Medal Buy")
	UI.toggle(UI.section(t5, "Options"), "Auto Buy Loop (Medals)", State.AutoBuyMedals, function(v) State.AutoBuyMedals = v end)
	medalBuySec = UI.section(t5, "Medal Buttons")

	local t6 = UI.tab("Rebirth Buy")
	UI.toggle(UI.section(t6, "Options"), "Auto Buy Loop (Rebirth)", State.AutoBuyRebirth, function(v) State.AutoBuyRebirth = v end)
	rebirthBuySec = UI.section(t6, "Rebirth Buttons")
end

do
	local t7 = UI.tab("Teleports")
	local tpSec = UI.section(t7, "All Teleports")

	local function buildTpEntries()
		local entries = {}
		local function addEntry(label, kind, ref)
			table.insert(entries, {
				label = label,
				value = label,
				kind = kind,
				ref = ref,
			})
		end

		addEntry("[Airdrop] Cash Airdrop", "airdrop_cash")
		addEntry("[Airdrop] Oil Airdrop", "airdrop_oil")

		for _, nm in ipairs(rigNames) do
			addEntry("[Rig] " .. nm, "rig", nm)
		end

		addEntry("[Deposit] Cash Deposit", "deposit_sell")
		addEntry("[Deposit] Upgrade Deposit", "deposit_upgrade")
		addEntry("[Easter Egg] Khor Virap Pit (Arevakhach)", "easter_arevakhach")

		if TycoonsFolder then
			local bases = {}
			for _, ty in ipairs(TycoonsFolder:GetChildren()) do
				local isM = (ty == mine)
				local disp = isM and "Own Base" or ty.Name
				if not getOwnerName(ty) then disp = disp .. " (Unclaimed)" end
				table.insert(bases, {disp = disp, part = Fn.basePart(ty), isMine = isM})
			end
			table.sort(bases, function(a, b)
				if a.isMine ~= b.isMine then return a.isMine end
				return a.disp < b.disp
			end)
			for _, b in ipairs(bases) do
				addEntry("[Base] " .. b.disp, "base_part", b.part)
			end
		end

		return entries
	end

	local tpEntries = buildTpEntries()
	local tpDd = UI.dropdown(tpSec, "TP", function()
		return State.SelectedTpKey or "[Rig] Oil Rig1"
	end, function()
		tpEntries = buildTpEntries()
		return tpEntries
	end, function(val)
		State.SelectedTpKey = tostring(val)
	end)

	UI.action(UI.Static, tpSec, "Teleport", function()
		local curEntries = buildTpEntries()
		local chosen = nil
		for _, item in ipairs(curEntries) do
			if item.label == State.SelectedTpKey then
				chosen = item
				break
			end
		end
		if not chosen and #curEntries > 0 then
			chosen = curEntries[1]
			State.SelectedTpKey = chosen.label
			tpDd.refresh()
		end
		if not chosen then
			Fn.notify("No teleport destination available")
			return
		end

		if chosen.kind == "airdrop_cash" then
			local c = Fn.airdrops()
			if #c > 0 then
				local _, pt = Fn.promptPart(c[1])
				if pt then Fn.tp(pt.Position + Vector3.new(0, 3, 0)) return end
			end
			Fn.notify("No Cash Airdrop found")
		elseif chosen.kind == "airdrop_oil" then
			local _, o = Fn.airdrops()
			if #o > 0 then
				local _, pt = Fn.promptPart(o[1])
				if pt then Fn.tp(pt.Position + Vector3.new(0, 3, 0)) return end
			end
			Fn.notify("No Oil Airdrop found")
		elseif chosen.kind == "rig" then
			local pt = Fn.rigPart(chosen.ref)
			if pt then Fn.tp(pt.Position + Vector3.new(0, 3, 0)) else Fn.notify(tostring(chosen.ref) .. " not found") end
		elseif chosen.kind == "deposit_sell" then
			local d = Fn.oilSellPart()
			if d then Fn.tp(d.Position + Vector3.new(0, 3, 0)) else Fn.notify("Cash Deposit not found") end
		elseif chosen.kind == "deposit_upgrade" then
			local u = Fn.oilUpgradeInfo()
			if u then Fn.tp(u.Position + Vector3.new(0, 3, 0)) else Fn.notify("Upgrade Deposit not found") end
		elseif chosen.kind == "easter_arevakhach" then
			local pt = Fn.findArevakhachPart()
			if pt then Fn.tp(pt.Position + Vector3.new(0, 3, 0)) else Fn.notify("Arevakhach not found") end
		elseif chosen.kind == "base_part" then
			if chosen.ref and chosen.ref.Parent then
				Fn.tp(chosen.ref.Position + Vector3.new(0, 3, 0))
			else
				Fn.notify("Base location not found")
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(3)
			tpEntries = buildTpEntries()
			tpDd.refresh()
		end
	end)
end

do
	local t8 = UI.tab("Operations")
	local stSec = UI.section(t8, "Status")
	local stLbl = UI.statusRow(stSec, "Status: Idle | Target: None | Nodes: 0 | Done: 0")

	local ctSec = UI.section(t8, "Controls")
	UI.toggle(ctSec, "Auto Farm Workspace Ops", State.OpsAutoFarm, function(v)
		State.OpsAutoFarm = v
		if not v and not State.OpsCaravanAuto and not State.Pumping then State.OpsStatus = "Idle" State.OpsCurrentTarget = "None" end
	end)
	UI.toggle(ctSec, "Auto Caravan (300s Ground Vehicle)", State.OpsCaravanAuto, function(v)
		State.OpsCaravanAuto = v
		if v then State.OpsSelectedKey = "Caravan"
		elseif not State.OpsAutoFarm and not State.Pumping then State.OpsStatus = "Idle" State.OpsCurrentTarget = "None" end
	end)

	local opKeys = {"Scavange", "Air Defense", "Caravan", "ALL"}
	UI.dropdown(ctSec, "Op Target", function()
		return State.OpsSelectedKey
	end, function()
		return opKeys
	end, function(val)
		State.OpsSelectedKey = tostring(val)
	end)

	UI.action(UI.Static, ctSec, "Select / Start Selected Op", function()
		local key = (State.OpsSelectedKey == "ALL") and "Scavange" or State.OpsSelectedKey
		local rf = ReplicatedStorage:FindFirstChild("Packages") and ReplicatedStorage.Packages:FindFirstChild("Knit")
			and ReplicatedStorage.Packages.Knit:FindFirstChild("Services")
			and ReplicatedStorage.Packages.Knit.Services:FindFirstChild("OperationService")
			and ReplicatedStorage.Packages.Knit.Services.OperationService:FindFirstChild("RF")
			and ReplicatedStorage.Packages.Knit.Services.OperationService.RF:FindFirstChild("SelectOperation")
		if rf then pcall(function() rf:InvokeServer(State.OpsCategory, key) end) end
		State.OpsStatus = "Attempted: " .. key
	end)
	UI.slider(ctSec, "Prompt Hold (s)", State.OpsHoldTime, 0.2, 5, 0.2, function(v) State.OpsHoldTime = v end)

	local ndSec = UI.section(t8, "Active Targets")
	local nLbls = {}
	for i = 1, 6 do
		nLbls[i] = UI.statusRow(ndSec, string.format("Target %d: --", i))
		nLbls[i].TextXAlignment = Enum.TextXAlignment.Left
	end

	task.spawn(function()
		while true do
			task.wait(1)
			local ns = Fn.opsTargets()
			stLbl.Text = string.format("Status: %s | Target: %s | Targets: %d | Done: %d", tostring(State.OpsStatus), tostring(State.OpsCurrentTarget), #ns, tonumber(State.OpsCompletedCount) or 0)
			for i = 1, #nLbls do
				local n = ns[i]
				nLbls[i].Text = n and string.format("[%s] %s (%.0f st)", n.Kind or n.OpName, n.PromptName, n.Dist) or string.format("Target %d: --", i)
				nLbls[i].TextColor3 = n and Color3.fromRGB(160, 240, 160) or Color3.fromRGB(130, 130, 140)
			end
		end
	end)
end

do
	local t9 = UI.tab("Settings")
	local iv = UI.section(t9, "Intervals & Hold Times")
	UI.slider(iv, "Collect Interval (s)", State.CollectInterval, 1, 10, 1, function(v) State.CollectInterval = v end)
	UI.slider(iv, "Buy Speed (s)", State.BuySpeed, 0.1, 2.0, 0.1, function(v) State.BuySpeed = v end)
	UI.slider(iv, "Oil Hold E (s)", State.OilHold, 2, 15, 1, function(v) State.OilHold = v end)
	UI.slider(iv, "Crate Hold E (s)", State.CrateHold, 1, 10, 1, function(v) State.CrateHold = v end)
	UI.slider(iv, "Cosmic Hold E (s)", State.CosmicHold, 0.2, 5, 0.2, function(v) State.CosmicHold = v end)

	local qs = UI.section(t9, "Session")
	UI.toggle(qs, "Anti-AFK", State.AntiAFK, function(v) State.AntiAFK = v end)
	UI.action(UI.Static, qs, "Optimize Map (Decor + Buildings + Nature)", function()
		Fn.optimizeWorkspace()
	end)
	local function forceDc()
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Escape, false, game)
			task.wait(0.2)
			VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Escape, false, game)
		end)
		task.wait(1)
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local cx, cy = cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2
		for x = -200, 0, 20 do
			for y = -50, 150, 20 do
				pcall(function()
					mousemoveabs(cx + x, cy + y)
					task.wait(0.05)
					VirtualInputManager:SendMouseButtonEvent(cx + x, cy + y, 0, true, game, 1)
					task.wait(0.05)
					VirtualInputManager:SendMouseButtonEvent(cx + x, cy + y, 0, false, game, 1)
				end)
			end
		end
	end
	UI.action(UI.Static, qs, "Rejoin Server", forceDc)
	UI.action(UI.Static, qs, "Server Hop", function()
		local ok, srv = pcall(function()
			return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")).data
		end)
		if ok and srv then
			for _, s in ipairs(srv) do
				if s.playing < s.maxPlayers and s.id ~= game.JobId then forceDc() return end
			end
		end
	end)
end

UI.selectTab(1)

local lastBtnSig = nil
task.spawn(function()
	while true do
		task.wait(2)
		local cList, mList, rList = Fn.availButtons("cash"), Fn.availButtons("medal"), Fn.availButtons("rebirth")
		local p = {}
		for _, b in ipairs(cList) do table.insert(p, "c:" .. b.Name) end
		for _, b in ipairs(mList) do table.insert(p, "m:" .. b.Name) end
		for _, b in ipairs(rList) do table.insert(p, "r:" .. b.Name) end
		local sig = table.concat(p, "|")
		if sig ~= lastBtnSig then
			lastBtnSig = sig
			UI.Dynamic = {}
			UI.clearRows(cashBuySec)
			UI.clearRows(medalBuySec)
			UI.clearRows(rebirthBuySec)
			for _, b in ipairs(cList) do UI.buyRow(cashBuySec, b) end
			for _, b in ipairs(mList) do UI.buyRow(medalBuySec, b) end
			for _, b in ipairs(rList) do UI.buyRow(rebirthBuySec, b) end
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.Quote then
		if gui.Enabled then UI.closeDropdown() end
		gui.Enabled = not gui.Enabled
	end
end)

getgenv().WarTycoon = {State = State, Tycoon = mine, GUI = gui, Touch = Fn.touch, Tabs = UI.Tabs}
