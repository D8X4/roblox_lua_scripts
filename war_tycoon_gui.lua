--// Load Obsidian (LinusWare Port)
local Library = loadstring(game:HttpGet("https://files.catbox.moe/sltwor.luau"))()

--// Services
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local lp = Players.LocalPlayer

-- Clean up any leftover legacy GUI if present
for _, container in ipairs({lp and lp:FindFirstChild("PlayerGui"), game:GetService("CoreGui")}) do
	if container then
		pcall(function()
			local old = container:FindFirstChild("WarTycoonGui")
			if old then old:Destroy() end
		end)
	end
end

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
	-- Resize / UI Guard
	LastResizeClock = 0,
	MouseDownResize = false,
	UiHidden = false,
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

function Fn.trace(tag, err)
	warn(string.format("[WarTycoon:%s] %s", tostring(tag), tostring(err)))
end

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
	pcall(function()
		Library:Notify({
			Title = "War Tycoon",
			Description = tostring(text),
			Time = 5,
		})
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
	local folderNames = {"DecorAssets", "Buildings", "Rocks", "Obstacles", "Bushes"}
	local removed = 0
	for _, folderName in ipairs(folderNames) do
		local folder = mapAssets:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				local protected = child:FindFirstChildWhichIsA("Humanoid", true)
					or child:FindFirstChildWhichIsA("ProximityPrompt", true)
					or child:FindFirstChildWhichIsA("TouchInterest", true)
				if not protected then
					if pcall(function() child:Destroy() end) then removed += 1 end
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
	if not rf then Fn.notify("ResearchService.RF.StartResearch not found") return false end
	local ok, res = pcall(function() return rf:InvokeServer(mountName, statType) end)
	if ok then
		if res == false then Fn.notify(string.format("Research failed for %s (%s)", mountName, statType)) return false end
		Fn.notify(string.format("Research started: %s [%s]", mountName, statType))
		return true
	end
	if typeof(lw) == "table" and typeof(lw.invoke) == "function" and pcall(function() lw.invoke(rf, mountName, statType) end) then
		Fn.notify(string.format("Research invoked: %s [%s]", mountName, statType))
		return true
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
	if typeof(lw) == "table" and typeof(lw.fire) == "function" and pcall(function() lw.fire(re, name) end) then return true end
	if typeof(re.FireServer) == "function" and pcall(function() re:FireServer(name) end) then return true end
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
	if sp and (sp:IsA("VehicleSeat") or sp:IsA("Seat")) then return h, sp, Fn.vehModel(sp) end
	return h, nil, nil
end

function Fn.waitSeat(timeout)
	local dl = os.clock() + (timeout or 6)
	while os.clock() < dl do
		local h = Fn.hum()
		local sp = h and h.SeatPart
		if sp and (sp:IsA("VehicleSeat") or sp:IsA("Seat")) then return sp, Fn.vehModel(sp) end
		task.wait(0.15)
	end
	local h = Fn.hum()
	local sp = h and h.SeatPart
	if sp and (sp:IsA("VehicleSeat") or sp:IsA("Seat")) then return sp, Fn.vehModel(sp) end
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
	if seat or model then Fn.moveVehPos(seat, model, pos) Fn.notify("Car -> " .. tostring(label or "POI")) return true end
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
		Fn.notify("Error: Cannot spawn " .. name)
		if spot then Fn.tp(spot) end
		return false
	end
	if bringBack and spot then Fn.moveVehPos(seat, model, spot) Fn.notify("Spawned & brought " .. name) return true end
	Fn.notify("Spawned " .. name)
	return true
end

function Fn.shiftCar(studs)
	local _, seat, model = Fn.seatedVeh()
	local anchor = (seat and seat:IsA("BasePart") and seat) or Fn.hrp()
	if not anchor then Fn.notify("Not seated in a vehicle") return false end
	local dist = tonumber(studs) or 20
	local curCF = anchor.CFrame
	Fn.deltaMove(seat, model, (curCF * CFrame.new(0, 0, -dist)) * curCF:Inverse())
	Fn.notify(string.format("Moved vehicle %.0f studs forward", dist))
	return true
end

function Fn.unseat()
	local h = Fn.hum()
	if h then pcall(function() h.Sit = false h:ChangeState(Enum.HumanoidStateType.Jumping) end) end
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
local ltpcRig = {anchor = nil, att = nil, lv = nil, ao = nil, savedCollide = {}, savedCharCollide = {}}
local shieldRig = {anchor = nil, att = nil, lv = nil, ao = nil, savedCollide = {}, savedCharCollide = {}}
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
	if body and body:IsA("Model") then return ltpcSafePrimaryPart(body) or body:FindFirstChildWhichIsA("BasePart", true) end
	return model:FindFirstChildWhichIsA("BasePart", true)
end

local function ltpcIsCraftModel(model)
	if not model or not model:IsA("Model") then return false end
	local vehFolder = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Vehicle Workspace")
	if vehFolder and model:IsDescendantOf(vehFolder) then return true end
	return model:FindFirstChildWhichIsA("VehicleSeat", true) or model:FindFirstChild("DriveSeat", true) ~= nil
end

local function ltpcFindCraftPos(plr)
	if not plr then return nil end
	local uName, uId, char = tostring(plr.Name or ""), plr.UserId, plr.Character
	if char and char.Parent then
		local hum = char:FindFirstChildWhichIsA("Humanoid")
		local seatPart = hum and hum.SeatPart
		if seatPart and seatPart:IsA("BasePart") then return seatPart.Position, seatPart.CFrame.LookVector end
	end
	local vehFolder = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Vehicle Workspace")
	local candidates = {}
	if vehFolder then
		for _, child in ipairs(vehFolder:GetChildren()) do if child:IsA("Model") then table.insert(candidates, child) end end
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
					if occ and occ.Parent == char then matched = true break end
				end
			end
		end
		if not matched and uName ~= "" then
			local attrO = child:GetAttribute("Owner") or child:GetAttribute("Player") or child:GetAttribute("Pilot")
			if attrO == uName or attrO == uId then matched = true end
		end
		if matched then
			local anchor = ltpcTopAnchor(child)
			if anchor and anchor:IsA("BasePart") then return anchor.Position, anchor.CFrame.LookVector end
		end
	end
	return nil
end

function Fn.playerStatusTag(plr)
	if not plr or plr.Parent ~= Players then return "Offline" end
	if ltpcFindCraftPos(plr) then return "Craft" end
	local c = plr.Character
	local hum = c and c:FindFirstChildWhichIsA("Humanoid")
	local hrp = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Head"))
	local hp = 0
	if hum then pcall(function() hp = tonumber(hum.Health) or 0 end) end
	if not c or not c.Parent or not hrp then return "Respawning" end
	if hum and hp <= 0 then return "Dead/Safe" end
	return plr == lp and "You/Foot" or "Foot"
end

local function ltpcTargetState(plr)
	if not plr or plr.Parent ~= Players then return nil, nil end
	local c = plr.Character
	if c and c.Parent then
		local hrp = c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso") or c:FindFirstChild("Head")
		if hrp and hrp:IsA("BasePart") then return hrp.Position, hrp.CFrame.LookVector end
	end
	local craftPos, craftLook = ltpcFindCraftPos(plr)
	if craftPos then return craftPos, craftLook or Vector3.new(0, 0, -1) end
	return nil, nil
end

local function ltpcFindNearestCar(originPos)
	local vehFolder = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Vehicle Workspace")
	local candidates = {}
	if vehFolder then
		for _, child in ipairs(vehFolder:GetChildren()) do if child:IsA("Model") then table.insert(candidates, child) end end
	end
	local bestM, bestA, bestD = nil, nil, math.huge
	for _, m in ipairs(candidates) do
		local a = ltpcTopAnchor(m)
		if a and a:IsA("BasePart") then
			local d = (a.Position - originPos).Magnitude
			if d < bestD then bestD, bestM, bestA = d, m, a end
		end
	end
	return bestM, bestA, bestD
end

local function ltpcResolveSavedCar()
	if State.LtpcSavedAnchor and State.LtpcSavedAnchor.Parent then
		return State.LtpcSavedModel, State.LtpcSavedAnchor
	end
	return nil, nil
end

local function setCharNoclip(rigTbl, enabled)
	if not enabled then
		for part, wasCollide in pairs(rigTbl.savedCharCollide) do
			if typeof(part) == "Instance" and part.Parent then pcall(function() part.CanCollide = wasCollide end) end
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
			if typeof(part) == "Instance" and part.Parent then pcall(function() part.CanCollide = wasCollide end) end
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
	if rigTbl.lv and rigTbl.lv.Parent then pcall(function() rigTbl.lv.VectorVelocity = Vector3.zero end) end
	if rigTbl.anchor and rigTbl.anchor.Parent then
		pcall(function()
			rigTbl.anchor.AssemblyLinearVelocity = Vector3.zero
			rigTbl.anchor.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	setModelNoclip(rigTbl, nil, nil, false)
	if restoreCharClip then setCharNoclip(rigTbl, false) end
	for _, k in ipairs({"lv", "ao", "att"}) do
		if rigTbl[k] then pcall(function() rigTbl[k]:Destroy() end) rigTbl[k] = nil end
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
	rigTbl.anchor, rigTbl.att, rigTbl.lv, rigTbl.ao = anchor, att, lv, ao
end

function Fn.restoreCam()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local hum, h = Fn.hum(), Fn.hrp()
	pcall(function()
		cam.CameraType = Enum.CameraType.Custom
		if hum then cam.CameraSubject = hum elseif h then cam.CameraSubject = h end
	end)
end

function Fn.saveNearbyCar()
	local h = Fn.hrp()
	local model, anchor, dist = ltpcFindNearestCar(h and h.Position or Vector3.zero)
	if not anchor then Fn.notify("No vehicle found nearby to save") return false end
	State.LtpcSavedModel, State.LtpcSavedAnchor, State.SavedCarSpot = model, anchor, anchor.Position
	Fn.notify(string.format("Saved %s (%.0f st)", tostring(model and model.Name or anchor.Name), dist))
	if syncTrollVisuals then syncTrollVisuals(true) end
	return true
end

function Fn.toggleSpecSavedCar()
	if State.LtpcSpecActive then State.LtpcSpecActive = false Fn.restoreCam() Fn.notify("Spectate car OFF") return end
	local _, anchor = ltpcResolveSavedCar()
	if not anchor then Fn.notify("Save a car first") return end
	State.LtpcSpecActive = true
	Fn.notify("Spectating " .. tostring(State.LtpcSavedModel and State.LtpcSavedModel.Name or anchor.Name))
end

function Fn.stopShield()
	State.CarShieldActive = false
	shieldToken += 1
	clearPhysicsRig(shieldRig, false)
	if syncTrollVisuals then syncTrollVisuals(true) end
end

function Fn.toggleCarShield()
	if State.CarShieldActive then Fn.stopShield() Fn.notify("Car Shield OFF") return end
	local model, anchor = ltpcResolveSavedCar()
	if not anchor or not Fn.hrp() then Fn.notify("Save a car first for Car Shield") return end
	if State.LtpcPlayer ~= nil then Fn.stopLtpc(nil) end
	State.CarShieldActive = true
	shieldToken += 1
	local myShieldToken = shieldToken
	buildPhysicsRig(shieldRig, anchor, "Shield")
	setModelNoclip(shieldRig, model, anchor, true)
	task.spawn(function()
		while shieldToken == myShieldToken and State.CarShieldActive do
			if not shieldRig.anchor or not shieldRig.anchor.Parent or not shieldRig.lv then break end
			local myHrp = Fn.hrp()
			if not myHrp then task.wait(0.15) continue end
			local angle = os.clock() * (tonumber(State.LtpcOrbitSpeed) or 2.4)
			local desiredPos = myHrp.Position + Vector3.new(math.cos(angle) * 9.5, 2.2, math.sin(angle) * 9.5)
			local delta = desiredPos - shieldRig.anchor.Position
			shieldRig.lv.VectorVelocity = delta.Magnitude > 0.25 and (delta.Unit * math.min(delta.Magnitude * 10, 450)) or Vector3.zero
			RunService.Heartbeat:Wait()
		end
		if shieldToken == myShieldToken then clearPhysicsRig(shieldRig, false) State.CarShieldActive = false end
	end)
end

function Fn.stopLtpc(returnPos)
	State.LtpcPlayer, State.LtpcKey = nil, nil
	ltpcToken += 1
	clearPhysicsRig(ltpcRig, true)
	if returnPos and Fn.hrp() then Fn.tp(returnPos) end
	if syncTrollVisuals then syncTrollVisuals(true) end
end

local function computeLtpcDestination(targetPos, targetLook, mode)
	if mode == "Circle / Orbit" then
		local ang = os.clock() * (tonumber(State.LtpcOrbitSpeed) or 4.5)
		local rad = tonumber(State.LtpcOrbitRadius) or 11
		return targetPos + Vector3.new(math.cos(ang) * rad, 2.5, math.sin(ang) * rad), 220, 1200
	elseif mode == "Above / Dive" then
		return targetPos + Vector3.new(0, 5 + (math.sin(os.clock() * 3.2) + 1) * 14, 0), 260, 1500
	elseif mode == "Launch / Yeet" then
		if (os.clock() % 1.6) < 0.95 then return targetPos + Vector3.new(0, 1.5, 0), 320, 2200 end
		local dir = targetLook and Vector3.new(targetLook.X, 0.85, targetLook.Z).Unit or Vector3.new(0, 1, 0)
		return targetPos + (dir * 26), 1800, 3000
	end
	return targetPos + LTPC_TARGET_OFFSET, 12, LTPC_HOLD_MAX_SPEED
end

function Fn.toggleLtpc(plr)
	if not plr or plr.Parent ~= Players then return end
	if State.LtpcPlayer == plr then Fn.stopLtpc(Fn.hrp() and Fn.hrp().Position) return end
	if State.CarShieldActive then Fn.stopShield() end
	local model, anchor = ltpcResolveSavedCar()
	local startHrp = Fn.hrp()
	if not anchor or not startHrp then Fn.notify("Save a car first") return end
	local savedPos = startHrp.Position
	State.SelectedTarget, State.LtpcPlayer, State.LtpcKey = plr, plr, ltpcPlayerKey(plr)
	ltpcToken += 1
	local myToken = ltpcToken
	task.spawn(function()
		setCharNoclip(ltpcRig, true)
		Fn.tp(anchor.Position + LTPC_SAFE_TETHER_OFFSET)
		buildPhysicsRig(ltpcRig, anchor, "LTpC")
		setModelNoclip(ltpcRig, model, anchor, true)
		local tStart, lastTether, everReached = os.clock(), os.clock(), false
		while ltpcToken == myToken and State.LtpcPlayer == plr do
			if not ltpcRig.anchor or not ltpcRig.anchor.Parent or not ltpcRig.lv then break end
			local tPos, tLook = ltpcTargetState(plr)
			if not tPos then task.wait(0.1) continue end
			local dest, holdGain, holdCap = computeLtpcDestination(tPos, tLook, State.LtpcMode)
			local delta = dest - ltpcRig.anchor.Position
			if delta.Magnitude <= LTPC_HOLD_RADIUS then everReached = true end
			if (not everReached) and (os.clock() - tStart) > LTPC_MAX_TRANSIT then break end
			if (os.clock() - lastTether) >= LTPC_TETHER_INTERVAL then
				lastTether = os.clock()
				Fn.tp(ltpcRig.anchor.Position + LTPC_SAFE_TETHER_OFFSET)
			end
			ltpcRig.lv.VectorVelocity = delta.Magnitude > 0.35 and (delta.Unit * (delta.Magnitude > LTPC_HOLD_RADIUS and math.min(delta.Magnitude * 4, LTPC_MAX_SPEED) or math.min(delta.Magnitude * holdGain, holdCap))) or Vector3.zero
			RunService.Heartbeat:Wait()
		end
		if ltpcToken == myToken then Fn.stopLtpc(savedPos) end
	end)
end

function Fn.yeetTarget(plr)
	if State.YeetBusy then return false end
	plr = plr or State.LtpcPlayer or State.SelectedTarget
	local model, anchor = ltpcResolveSavedCar()
	local startHrp = Fn.hrp()
	if not plr or not anchor or not startHrp then Fn.notify("Select target & save car first") return false end
	State.YeetBusy = true
	local returnPos = startHrp.Position
	setCharNoclip(ltpcRig, true)
	Fn.tp(anchor.Position + LTPC_SAFE_TETHER_OFFSET)
	buildPhysicsRig(ltpcRig, anchor, "Yeet")
	setModelNoclip(ltpcRig, model, anchor, true)
	local t0 = os.clock()
	while State.YeetBusy and (os.clock() - t0) < 1.25 do
		local tPos, tLook = ltpcTargetState(plr)
		if not tPos or not ltpcRig.lv then break end
		if (os.clock() - t0) < 0.45 then
			ltpcRig.lv.VectorVelocity = ((tPos + Vector3.new(0, 1.5, 0)) - ltpcRig.anchor.Position) * 14
		else
			local dir = tLook and Vector3.new(tLook.X * 0.65, 1.15, tLook.Z * 0.65).Unit or Vector3.new(0.2, 1.2, 0.2).Unit
			ltpcRig.lv.VectorVelocity = dir * 2400
		end
		RunService.Heartbeat:Wait()
	end
	clearPhysicsRig(ltpcRig, true)
	Fn.tp(returnPos)
	State.YeetBusy = false
	return true
end

RunService.RenderStepped:Connect(function()
	if State.LtpcSpecActive then
		local _, anc = ltpcResolveSavedCar()
		local cam = Workspace.CurrentCamera
		if cam and anc and anc.Parent then
			pcall(function() cam.CameraType = Enum.CameraType.Custom cam.CameraSubject = anc end)
		else
			State.LtpcSpecActive = false
			Fn.restoreCam()
		end
	end
end)

--// Combat, Guns, Economy & Operations Helpers
function Fn.ownedGunGivers()
	local po = mine:FindFirstChild("PurchasedObjects")
	local list = {}
	if not po then return list end
	for _, obj in ipairs(po:GetChildren()) do
		local gName = tostring(obj.Name or ""):match("^(.-)%s+[Gg]iver$")
		if gName and gName ~= "" then table.insert(list, {GunName = gName, Inst = obj}) end
	end
	table.sort(list, function(a, b) return string.lower(a.GunName) < string.lower(b.GunName) end)
	return list
end

function Fn.findGunTool(gunName)
	local tLow = string.lower(tostring(gunName or ""))
	if tLow == "" then return nil end
	for _, cont in ipairs({lp and lp.Character, lp and lp:FindFirstChildOfClass("Backpack")}) do
		if cont then
			for _, it in ipairs(cont:GetChildren()) do
				if it:IsA("Tool") and (string.lower(it.Name) == tLow or string.lower(it.Name):find(tLow, 1, true)) then return it end
			end
		end
	end
end

function Fn.equipTool(tool)
	local h = Fn.hum()
	if tool and h and not pcall(function() h:EquipTool(tool) end) then pcall(function() tool.Parent = lp.Character end) end
end

function Fn.equipGun(info)
	if not info then return end
	local tool = Fn.findGunTool(info.GunName)
	if tool then Fn.equipTool(tool) Fn.notify("Equipped " .. tool.Name) else Fn.notify("Tool not found: " .. info.GunName) end
end

function Fn.equipToolbarWeapon()
	local char = lp and lp.Character
	if char then for _, it in ipairs(char:GetChildren()) do if it:IsA("Tool") then return it end end end
	local bp = lp and lp:FindFirstChildOfClass("Backpack")
	if bp then
		for i = 1, math.min(9, #bp:GetChildren()) do
			local it = bp:GetChildren()[i]
			if it and it:IsA("Tool") then Fn.equipTool(it) return it end
		end
	end
end

function Fn.clearBackpack()
	local bp = lp and lp:FindFirstChildOfClass("Backpack")
	if not bp then return end
	for _, item in ipairs(bp:GetChildren()) do pcall(function() item:Destroy() end) end
end

function Fn.deleteM17Now()
	local deleted = 0
	for _, cont in ipairs({lp and lp:FindFirstChildOfClass("Backpack"), lp and lp.Character}) do
		local m17 = cont and cont:FindFirstChild("M17")
		if m17 and pcall(function() m17:Destroy() end) then deleted += 1 end
	end
	return deleted
end

function Fn.computeKillPos(curHRP)
	local dist = tonumber(State.KillDistance) or 5
	if State.KillOffsetMode == "Above" then return curHRP.Position + Vector3.new(0, dist, 0) end
	if State.KillOffsetMode == "In Front" then return curHRP.Position + (curHRP.CFrame.LookVector * dist) + Vector3.new(0, 1.5, 0) end
	return curHRP.Position - (curHRP.CFrame.LookVector * dist) + Vector3.new(0, 1.5, 0)
end

function Fn.fireEquippedOnce(tool)
	local active = tool
	if active then pcall(function() active:Activate() end) end
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
		task.wait(0.05)
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
	end)
end

function Fn.plrHRP(p) local c = p and p.Character return c and c:FindFirstChild("HumanoidRootPart") end
function Fn.plrHum(p) local c = p and p.Character return c and c:FindFirstChildWhichIsA("Humanoid") end
function Fn.plrAimPart(p) local c = p and p.Character return c and (c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")) end

function Fn.tpPlr(p)
	local tHRP = Fn.plrHRP(p)
	if tHRP then Fn.tp(tHRP.Position + Vector3.new(0, 3, 0)) end
end

function Fn.bringMountToPlr(p, name)
	local tHRP = Fn.plrHRP(p)
	if not tHRP then return end
	local dest = tHRP.Position + Vector3.new(0, 2, 0)
	State.SavedCarSpot = dest
	if Fn.tpGarage() then task.wait(0.35) end
	Fn.spawnRemote(name or State.SelectedMount)
	local seat, model = Fn.waitSeat(6)
	if seat or model then Fn.moveVehPos(seat, model, dest) else Fn.tp(dest) end
end

function Fn.killTrackTarget(p, maxSeconds, stopWhenDead)
	local tool = Fn.equipToolbarWeapon()
	local t0 = os.clock()
	while p.Parent == Players and (os.clock() - t0) < (maxSeconds or 6) do
		local tHum, curHRP, curAim, myHRP = Fn.plrHum(p), Fn.plrHRP(p), Fn.plrAimPart(p), Fn.hrp()
		if not tHum or not curHRP or not curAim or not myHRP then break end
		if (tonumber(tHum.Health) or 0) <= 0 then
			if stopWhenDead then break end
			task.wait(0.25)
			continue
		end
		Fn.tp(Fn.computeKillPos(curHRP))
		Fn.fireEquippedOnce(tool)
		RunService.RenderStepped:Wait()
	end
end

function Fn.killOnce(p)
	local h = Fn.hrp()
	if not p or not h then return end
	State.SavedKillSpot, State.KillingBusy = h.Position, true
	Fn.killTrackTarget(p, 6, true)
	if State.SavedKillSpot then Fn.tp(State.SavedKillSpot) end
	State.KillingBusy = false
end

function Fn.toggleLoopTp(p) State.LoopTpPlayer = (State.LoopTpPlayer == p) and nil or p end
function Fn.toggleLoopKill(p) State.LoopKillPlayer = (State.LoopKillPlayer == p) and nil or p end

function Fn.collectCash(idx)
	local n = "CashGiverMain" .. idx
	local g = (idx == 1 and mine:FindFirstChild("Essentials") and mine.Essentials:FindFirstChild(n)) or (mine:FindFirstChild("PurchasedObjects") and mine.PurchasedObjects:FindFirstChild(n))
	local part = g and g:FindFirstChild("CashCollector") and g.CashCollector:FindFirstChild("Collector")
	local h = Fn.hrp()
	if part and h then
		local orig = h.Position
		Fn.tp(part.Position + Vector3.new(0, 3, 0)) task.wait(0.5) Fn.touch(part) task.wait(0.5) Fn.tp(orig)
	end
end

function Fn.oilSellPart()
	for _, d in ipairs(mine:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			local a, o = string.lower(tostring(d.ActionText or "")), string.lower(tostring(d.ObjectText or ""))
			if a:find("sell") or a:find("exchange") or o:find("sell") or o:find("exchange") then return d.Parent end
		end
	end
end

function Fn.oilUpgradeInfo()
	local dep = Fn.oilSellPart()
	if not dep then return nil end
	return {Position = dep.Position + Vector3.new(-8.19, 0, -11.44), Prompt = dep:FindFirstChildWhichIsA("ProximityPrompt", true)}
end

function Fn.deliverDeposit(doUpgrade)
	local info = doUpgrade and Fn.oilUpgradeInfo() or {Position = Fn.oilSellPart() and Fn.oilSellPart().Position}
	if not info or not info.Position then return end
	Fn.tp(info.Position + Vector3.new(0, 3, 0)) task.wait(1) Fn.prompt(info.Prompt, 3) task.wait(1)
end

function Fn.airdrops()
	local cash, oil, res = {}, {}, {}
	local af = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Airdrop Workspace")
	if af then
		for _, o in ipairs(af:GetChildren()) do
			local l = string.lower(o.Name or "")
			if l:find("cash") then table.insert(cash, o) elseif l:find("oil") then table.insert(oil, o) elseif l:find("research") then table.insert(res, o) end
		end
	end
	return cash, oil, res
end

function Fn.promptPart(o)
	local pp = o:FindFirstChild("PromptPart")
	local pr = (pp and pp:FindFirstChildWhichIsA("ProximityPrompt", true)) or o:FindFirstChildWhichIsA("ProximityPrompt", true)
	local pt = pp or (pr and pr.Parent and pr.Parent:IsA("BasePart") and pr.Parent) or o:FindFirstChildWhichIsA("BasePart", true)
	return pr, pt
end

function Fn.collectWorldItem(item, holdTime, doTouch)
	local pr, pt = Fn.promptPart(item)
	if not pt or not Fn.hrp() then return false end
	Fn.tp(pt.Position + Vector3.new(0, 3, 0)) task.wait(0.25)
	if doTouch then Fn.touch(pt) end
	if pr then Fn.prompt(pr, holdTime) end
	return true
end

function Fn.crates(filtered)
	local out = {}
	local cf = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace") and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("PartCrate")
	if not cf then return out end
	for _, c in ipairs(cf:GetChildren()) do
		local low = string.lower(c.Name or "")
		local cat = low:find("land") and "Land" or (low:find("air") and "Air" or (low:find("naval") and "Naval" or nil))
		if cat and (not filtered or (cat == "Land" and State.FarmLandCrates) or (cat == "Air" and State.FarmAirCrates) or (cat == "Naval" and State.FarmNavalCrates)) then
			local pr, pt = Fn.promptPart(c)
			if pt and pr then table.insert(out, {Model = c, Category = cat, PromptPart = pt, Prompt = pr}) end
		end
	end
	return out
end

function Fn.cosmics()
	local out = {}
	local f = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace") and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("CosmicFragment")
	if not f then return out end
	for _, fr in ipairs(f:GetChildren()) do
		local pr, pt = Fn.promptPart(fr)
		if pt and pr then table.insert(out, {Model = fr, PromptPart = pt, Prompt = pr}) end
	end
	return out
end

function Fn.readyBarrels()
	local out = {}
	local bf = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace") and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("OilBarrel")
	if not bf then return out end
	for _, b in ipairs(bf:GetChildren()) do
		local ft = b:FindFirstChild("DisplayPart") and b.DisplayPart:FindFirstChild("StatusGui") and b.DisplayPart.StatusGui:FindFirstChild("FillText")
		if ft and tostring(ft.Text or "") == "Ready!" then
			local pr, pt = Fn.promptPart(b)
			if pt and pr then table.insert(out, {Model = b, PromptPart = pt, Prompt = pr}) end
		end
	end
	return out
end

function Fn.btnPart(btn)
	return btn:IsA("BasePart") and btn or btn:FindFirstChildWhichIsA("BasePart", true)
end

function Fn.btnPriceText(btn)
	local lbl = btn:FindFirstChild("Price", true)
	if lbl then local ok, t = pcall(function() return lbl.Text end) if ok and t ~= "" then return t end end
	return btn.Name:match("%$[%w,%.]+")
end

function Fn.availButtons(kind)
	local out = {}
	if not State.CachedButtons or not State.CachedButtons.Parent then State.CachedButtons = mine:FindFirstChild("UnpurchasedButtons") end
	if not State.CachedButtons then return out end
	for _, btn in ipairs(State.CachedButtons:GetChildren()) do
		if Fn.btnPart(btn) then
			local pt = string.lower(tostring(Fn.btnPriceText(btn) or ""))
			local reb, med = pt:find("rebirth") ~= nil, pt:find("medal") ~= nil
			if (kind == "rebirth" and reb) or (kind == "medal" and med and not reb) or (kind == "cash" and not reb and not med) then
				table.insert(out, btn)
			end
		end
	end
	return out
end

function Fn.buyBtn(btn)
	local pt, h = Fn.btnPart(btn), Fn.hrp()
	if pt and h then Fn.tp(pt.Position + Vector3.new(0, 3, 0)) task.wait(0.2) Fn.touch(pt) end
end

function Fn.opsTargets()
	local list, h = {}, Fn.hrp()
	local orig = h and h.Position or Vector3.zero
	local of = Workspace:FindFirstChild("Game Systems") and Workspace["Game Systems"]:FindFirstChild("Operations")
	if of then
		for _, opF in ipairs(of:GetChildren()) do
			for _, d in ipairs(opF:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled ~= false then
					local pr, pt = Fn.promptPart(opF)
					if pt then table.insert(list, {Kind = "OpPrompt", OpName = opF.Name, PromptName = d.Name, Path = d:GetFullName(), Prompt = d, Part = pt, Dist = (pt.Position - orig).Magnitude}) end
				end
			end
		end
	end
	return list
end

function Fn.collectOp(node)
	if not node or not node.Part or not Fn.hrp() then return false end
	Fn.tp(node.Part.Position + Vector3.new(0, 3.5, 0)) Fn.touch(node.Part)
	if node.Prompt then Fn.prompt(node.Prompt, State.OpsHoldTime) end
	return true
end

--// Resize & Click Unblock Guard
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		State.MouseDownResize = true
		State.LastResizeClock = os.clock()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		State.MouseDownResize = false
		State.LastResizeClock = os.clock()
	end
end)

local function isUiResizingOrSettling()
	return State.MouseDownResize or (os.clock() - (State.LastResizeClock or 0)) < 0.35
end

local function unblockGameClicks()
	pcall(function() GuiService.SelectedObject = nil end)
	for _, root in ipairs({lp and lp:FindFirstChild("PlayerGui"), game:GetService("CoreGui")}) do
		if root then
			for _, gui in ipairs(root:GetChildren()) do
				if gui:IsA("ScreenGui") and gui.Name ~= "WarTycoon" then
					local low = string.lower(gui.Name)
					if low:find("obsidian", 1, true) or low:find("modal", 1, true) or low:find("overlay", 1, true) then
						pcall(function() gui.Enabled = false end)
					end
				end
			end
		end
	end
end

--// Obsidian UI Construction
local Window = Library:CreateWindow({
	Title = "War Tycoon",
	Footer = "Made by d8x4444",
	Center = true,
	AutoShow = true,
})

local function safeSetText(lbl, text)
	if not lbl then return end
	local str = tostring(text)
	if lbl.__lastText == str then return end
	lbl.__lastText = str
	pcall(function()
		if typeof(lbl.SetText) == "function" then lbl:SetText(str) elseif lbl.Text ~= nil then lbl.Text = str end
	end)
end

local function safeSetValues(dd, values, selected, force)
	if not dd then return end
	if (not force) and isUiResizingOrSettling() then return end
	local sig = table.concat(values or {}, "\031") .. "\030" .. tostring(selected or "")
	if (not force) and dd.__lastSig == sig then return end
	dd.__lastSig = sig
	pcall(function()
		if typeof(dd.SetValues) == "function" then dd:SetValues(values) end
		if selected ~= nil and typeof(dd.SetValue) == "function" then dd:SetValue(selected) end
	end)
end

local mountDropdowns = {}
syncMountSelectors = function()
	for _, dd in ipairs(mountDropdowns) do safeSetValues(dd, ownedMounts, State.SelectedMount, true) end
end

local function addMountSpawnerControls(gb)
	local dd = gb:AddDropdown("MountSelect_" .. tostring(gb), {
		Text = "Mount",
		Values = ownedMounts,
		Default = State.SelectedMount or "MRZR Buggy",
		Searchable = true,
		Callback = function(val) if val then Fn.setSelectedMount(val) end end,
	})
	table.insert(mountDropdowns, dd)
	gb:AddButton({ Text = "Spawn Mount", Func = function() Fn.spawnMount(State.SelectedMount, false) end })
	gb:AddButton({ Text = "Spawn & Bring", Func = function() Fn.spawnMount(State.SelectedMount, true) end })
end

local function safeAddTab(name, icon, builder)
	local ok, err = pcall(function()
		local tab = Window:AddTab(name, icon)
		builder(tab)
	end)
	if not ok then Fn.trace("Tab:" .. tostring(name), err) end
end

--// Refs shared across tabs/loops
local cLbls, coLbl, coBtn, rLbls, bCash, bOilD, bOilU, bRes = {}, nil, nil, {}, nil, nil, nil, nil
local gunCache, gunDd, playerMap, plrDd, plrStatusLbl = {}, nil, {}, nil, nil
local savedCarLbl, shieldStatusLbl, trollMap, trollTargetDd = nil, nil, {}, nil
local carBaseMap, carBaseDd = {}, nil
local cashBtnMap, cashBtnDd, cashSummaryLbl = {}, nil, nil
local medalBtnMap, medalBtnDd, medalSummaryLbl = {}, nil, nil
local rebirthBtnMap, rebirthBtnDd, rebirthSummaryLbl = {}, nil, nil
local tpEntries, tpDd = {}, nil
local stLbl, nLbls = nil, {}

--// 1. Main Tab
safeAddTab("Main", "home", function(MainTab)
	local cashGb = MainTab:AddGroupbox({ Side = "Left", Name = "Cash Collectors", IconName = "dollar-sign" })
	local autoGb = MainTab:AddGroupbox({ Side = "Left", Name = "Base Automation", IconName = "wrench" })
	local rigGb = MainTab:AddGroupbox({ Side = "Left", Name = "Rig & Oil", IconName = "flame" })
	local crateGb = MainTab:AddGroupbox({ Side = "Right", Name = "Part Crates", IconName = "package" })
	local cosmicGb = MainTab:AddGroupbox({ Side = "Right", Name = "Cosmic Fragments", IconName = "sparkles" })
	local worldGb = MainTab:AddGroupbox({ Side = "Right", Name = "World Events", IconName = "globe" })

	cashGb:AddButton({ Text = "Collect Starter Cash", Func = function() Fn.collectCash(1) end })
	cashGb:AddButton({ Text = "Collect 2nd Cash", Func = function() Fn.collectCash(2) end })
	cashGb:AddButton({ Text = "Collect 3rd Cash", Func = function() Fn.collectCash(3) end })

	autoGb:AddToggle("AutoRepair", { Text = "Auto Repair Base Items", Default = State.AutoRepair, Callback = function(v) State.AutoRepair = v end })
	autoGb:AddToggle("AutoRebirth", { Text = "Auto Rebirth", Default = State.AutoRebirth, Callback = function(v) State.AutoRebirth = v end })
	autoGb:AddToggle("AutoPump", { Text = "Auto Hand Pump", Default = State.AutoPump, Callback = function(v) State.AutoPump = v end })
	autoGb:AddSlider("PumpTime", { Text = "Pump Time (s)", Default = State.PumpTime, Min = 5, Max = 60, Rounding = 0, Callback = function(v) State.PumpTime = v end })

	for _, pfx in ipairs(cratePrefixes) do cLbls[pfx] = crateGb:AddLabel(pfx .. "_*: 0 Found") end
	crateGb:AddToggle("AutoCollectCrates", { Text = "Auto Collect Crates", Default = State.AutoCollectCrates, Callback = function(v) State.AutoCollectCrates = v end })
	crateGb:AddToggle("FarmLandCrates", { Text = "Farm Land Crates", Default = State.FarmLandCrates, Callback = function(v) State.FarmLandCrates = v end })
	crateGb:AddToggle("FarmAirCrates", { Text = "Farm Air Crates", Default = State.FarmAirCrates, Callback = function(v) State.FarmAirCrates = v end })
	crateGb:AddToggle("FarmNavalCrates", { Text = "Farm Naval Crates", Default = State.FarmNavalCrates, Callback = function(v) State.FarmNavalCrates = v end })
	crateGb:AddToggle("CrateSell", { Text = "Crate -> Sell for Cash", Default = State.CrateSell, Callback = function(v) State.CrateSell = v end })
	crateGb:AddToggle("CrateUpgrade", { Text = "Crate -> Upgrade Base", Default = State.CrateUpgrade, Callback = function(v) State.CrateUpgrade = v end })

	coLbl = cosmicGb:AddLabel("CosmicFragment: [NONE]")
	coBtn = cosmicGb:AddButton({ Text = "Collect Cosmic Fragments (0)", Func = function() end })
	cosmicGb:AddToggle("AutoCollectCosmic", { Text = "Auto Collect Cosmic Fragments", Default = State.AutoCollectCosmic, Callback = function(v) State.AutoCollectCosmic = v end })

	for _, nm in ipairs(rigNames) do rLbls[nm] = rigGb:AddLabel(nm .. ": Inactive") end
	rigGb:AddToggle("OilSell", { Text = "Capture Oil -> Sell for Cash", Default = State.OilSell, Callback = function(v) State.OilSell = v end })
	rigGb:AddToggle("OilUpgrade", { Text = "Capture Oil -> Upgrade Base", Default = State.OilUpgrade, Callback = function(v) State.OilUpgrade = v end })

	bCash = worldGb:AddButton({ Text = "Claim Cash Airdrop", Func = function() end })
	bOilD = worldGb:AddButton({ Text = "Claim Oil -> Deposit", Func = function() end })
	bOilU = worldGb:AddButton({ Text = "Claim Oil -> Upgrade", Func = function() end })
	bRes = worldGb:AddButton({ Text = "Claim Research Airdrop (0)", Func = function() end })
end)

--// 2. Player Tab
safeAddTab("Player", "user", function(PlayerTab)
	local combatGb = PlayerTab:AddGroupbox({ Side = "Left", Name = "Combat & Loadout", IconName = "crosshair" })
	local gunGb = PlayerTab:AddGroupbox({ Side = "Left", Name = "Gun Givers", IconName = "shield" })
	local plrGb = PlayerTab:AddGroupbox({ Side = "Right", Name = "Online Players", IconName = "users" })

	combatGb:AddDropdown("KillSpotMode", { Text = "Kill Spot", Values = killModes, Default = State.KillOffsetMode, Callback = function(val) if val then State.KillOffsetMode = tostring(val) end end })
	combatGb:AddSlider("KillDistance", { Text = "Kill Distance (studs)", Default = State.KillDistance, Min = 1, Max = 20, Rounding = 0, Callback = function(v) State.KillDistance = v end })
	combatGb:AddButton({ Text = "Equip Toolbar Weapon", Func = function() Fn.equipToolbarWeapon() end })
	combatGb:AddButton({ Text = "Remove All from Backpack", Func = function() Fn.clearBackpack() end })
	combatGb:AddToggle("AutoDeleteM17", { Text = "Auto Delete M17 on Respawn", Default = State.AutoDeleteM17, Callback = function(v) State.AutoDeleteM17 = v end })
	combatGb:AddButton({ Text = "Stop Loop TP / Loop Kill / Unseat", Func = function() State.LoopTpPlayer = nil State.LoopKillPlayer = nil Fn.unseat() end })

	gunDd = gunGb:AddDropdown("SelectedGun", { Text = "Gun", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function(val) if val and val ~= "[None]" then State.SelectedGunName = tostring(val) end end })
	gunGb:AddButton({ Text = "Equip Selected Gun", Func = function()
		for _, g in ipairs(gunCache) do if g.GunName == State.SelectedGunName then Fn.equipGun(g) return end end
	end })

	plrDd = plrGb:AddDropdown("PlayerTargetSelect", { Text = "Select Player", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function(val)
		local entry = val and playerMap[tostring(val)]
		if entry and entry.Parent == Players then State.SelectedTarget = entry end
	end })
	plrStatusLbl = plrGb:AddLabel("Selected: None")
	plrGb:AddButton({ Text = "TP to Player", Func = function() if State.SelectedTarget then Fn.tpPlr(State.SelectedTarget) end end })
	plrGb:AddButton({ Text = "Bring Mount to Player", Func = function() if State.SelectedTarget then Fn.bringMountToPlr(State.SelectedTarget, State.SelectedMount) end end })
	plrGb:AddButton({ Text = "Kill Once", Func = function() if State.SelectedTarget then Fn.killOnce(State.SelectedTarget) end end })
	plrGb:AddButton({ Text = "Toggle Loop TP", Func = function() if State.SelectedTarget then Fn.toggleLoopTp(State.SelectedTarget) end end })
	plrGb:AddButton({ Text = "Toggle Loop Kill", Func = function() if State.SelectedTarget then Fn.toggleLoopKill(State.SelectedTarget) end end })
end)

--// 3. Troll Tab
safeAddTab("Troll", "zap", function(TrollTab)
	local carRigGb = TrollTab:AddGroupbox({ Side = "Left", Name = "Quick Spawn & Car Rig", IconName = "car" })
	local ltpcGb = TrollTab:AddGroupbox({ Side = "Right", Name = "LTpC & Shield Controls", IconName = "activity" })

	addMountSpawnerControls(carRigGb)
	savedCarLbl = carRigGb:AddLabel("Saved Car: None")
	carRigGb:AddButton({ Text = "Save Nearby Car", Func = function() Fn.saveNearbyCar() end })
	carRigGb:AddButton({ Text = "Toggle Spec Saved Car", Func = function() Fn.toggleSpecSavedCar() end })

	shieldStatusLbl = ltpcGb:AddLabel("Shield: OFF")
	trollTargetDd = ltpcGb:AddDropdown("LtpcTarget", { Text = "Target", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function(val)
		local p = val and trollMap[tostring(val)]
		if typeof(p) == "Instance" and p:IsA("Player") then State.SelectedTarget = p end
	end })
	ltpcGb:AddDropdown("LtpcMode", { Text = "LTpC Mode", Values = ltpcModes, Default = State.LtpcMode, Callback = function(val) if val then State.LtpcMode = tostring(val) end end })
	ltpcGb:AddButton({ Text = "Lock / Unlock LTpC", Func = function() Fn.toggleLtpc(State.LtpcPlayer or State.SelectedTarget or lp) end })
	ltpcGb:AddButton({ Text = "Yeet Target", Func = function() Fn.yeetTarget(State.LtpcPlayer or State.SelectedTarget) end })
	ltpcGb:AddButton({ Text = "Toggle Car Shield (Bodyguard)", Func = function() Fn.toggleCarShield() end })
end)

--// 4. Cars Tab
safeAddTab("Cars", "truck", function(CarsTab)
	local vehCtrlGb = CarsTab:AddGroupbox({ Side = "Left", Name = "Vehicle Controls", IconName = "sliders" })
	local spawnGb = CarsTab:AddGroupbox({ Side = "Left", Name = "Spawn Mount", IconName = "plus-circle" })
	local resGb = CarsTab:AddGroupbox({ Side = "Right", Name = "Mount Research", IconName = "cpu" })
	local poiGb = CarsTab:AddGroupbox({ Side = "Right", Name = "Car POIs & Bases", IconName = "map-pin" })

	vehCtrlGb:AddButton({ Text = "Move Car +20 Studs Forward", Func = function() Fn.shiftCar(20) end })
	vehCtrlGb:AddButton({ Text = "TP to My Garage Floor", Func = Fn.tpGarage })
	vehCtrlGb:AddButton({ Text = "Unseat Character", Func = Fn.unseat })
	addMountSpawnerControls(spawnGb)

	resGb:AddDropdown("ResearchType", { Text = "Research Stat", Values = researchTypes, Default = State.SelectedResearchType, Callback = function(val) if val then State.SelectedResearchType = tostring(val) end end })
	resGb:AddButton({ Text = "Start Mount Research", Func = function() Fn.startMountResearch(State.SelectedMount, State.SelectedResearchType) end })

	poiGb:AddDropdown("CarPoiSelect", { Text = "Car POI", Values = carPois, Default = State.SelectedCarPoi, Searchable = true, Callback = function(val) if val then State.SelectedCarPoi = tostring(val) end end })
	poiGb:AddButton({ Text = "Go to Car POI", Func = function() Fn.goCarPoi(State.SelectedCarPoi) end })
	carBaseDd = poiGb:AddDropdown("CarOtherBase", { Text = "Car -> Other Base", Values = {"[None]"}, Default = "[None]", Callback = function() end })
	poiGb:AddButton({ Text = "Send Car to Selected Base", Func = function()
		local entry = carBaseDd and carBaseMap[tostring(carBaseDd.Value)]
		if entry and entry.part and entry.part.Parent then Fn.tpCarToSpot(entry.part.Position, entry.disp) end
	end })
end)

--// 5. Buy Tabs
safeAddTab("Cash Buy", "shopping-cart", function(CashBuyTab)
	local cashOptGb = CashBuyTab:AddGroupbox({ Side = "Left", Name = "Options", IconName = "settings" })
	local cashListGb = CashBuyTab:AddGroupbox({ Side = "Right", Name = "Unpurchased Buttons", IconName = "list" })
	cashOptGb:AddToggle("AutoBuyCash", { Text = "Auto Buy Loop (Cash)", Default = State.AutoBuyCash, Callback = function(v) State.AutoBuyCash = v end })
	cashBtnDd = cashListGb:AddDropdown("CashButtonSelect", { Text = "Cash Button", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function() end })
	cashSummaryLbl = cashListGb:AddLabel("Available: 0")
	cashListGb:AddButton({ Text = "Buy Selected Cash Button", Func = function() local b = cashBtnDd and cashBtnMap[tostring(cashBtnDd.Value)] if b then task.spawn(Fn.buyBtn, b) end end })
end)

safeAddTab("Medal Buy", "award", function(MedalBuyTab)
	local medalOptGb = MedalBuyTab:AddGroupbox({ Side = "Left", Name = "Options", IconName = "settings" })
	local medalListGb = MedalBuyTab:AddGroupbox({ Side = "Right", Name = "Medal Buttons", IconName = "list" })
	medalOptGb:AddToggle("AutoBuyMedals", { Text = "Auto Buy Loop (Medals)", Default = State.AutoBuyMedals, Callback = function(v) State.AutoBuyMedals = v end })
	medalBtnDd = medalListGb:AddDropdown("MedalButtonSelect", { Text = "Medal Button", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function() end })
	medalSummaryLbl = medalListGb:AddLabel("Available: 0")
	medalListGb:AddButton({ Text = "Buy Selected Medal Button", Func = function() local b = medalBtnDd and medalBtnMap[tostring(medalBtnDd.Value)] if b then task.spawn(Fn.buyBtn, b) end end })
end)

safeAddTab("Rebirth Buy", "refresh-cw", function(RebirthBuyTab)
	local rebirthOptGb = RebirthBuyTab:AddGroupbox({ Side = "Left", Name = "Options", IconName = "settings" })
	local rebirthListGb = RebirthBuyTab:AddGroupbox({ Side = "Right", Name = "Rebirth Buttons", IconName = "list" })
	rebirthOptGb:AddToggle("AutoBuyRebirth", { Text = "Auto Buy Loop (Rebirth)", Default = State.AutoBuyRebirth, Callback = function(v) State.AutoBuyRebirth = v end })
	rebirthBtnDd = rebirthListGb:AddDropdown("RebirthButtonSelect", { Text = "Rebirth Button", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function() end })
	rebirthSummaryLbl = rebirthListGb:AddLabel("Available: 0")
	rebirthListGb:AddButton({ Text = "Buy Selected Rebirth Button", Func = function() local b = rebirthBtnDd and rebirthBtnMap[tostring(rebirthBtnDd.Value)] if b then task.spawn(Fn.buyBtn, b) end end })
end)

--// 6. Teleports Tab
safeAddTab("Teleports", "navigation", function(TpTab)
	local tpGb = TpTab:AddGroupbox({ Side = "Left", Name = "All Teleports", IconName = "compass" })
	tpEntries = {
		{label = "[Rig] Oil Rig1", kind = "rig", ref = "Oil Rig1"},
		{label = "[Rig] Oil Rig2", kind = "rig", ref = "Oil Rig2"},
		{label = "[Rig] Oil Rig3", kind = "rig", ref = "Oil Rig3"},
		{label = "[Rig] Warehouse", kind = "rig", ref = "Warehouse"},
		{label = "[Easter Egg] Khor Virap Pit (Arevakhach)", kind = "easter"},
	}
	local labels = {}
	for _, item in ipairs(tpEntries) do table.insert(labels, item.label) end
	tpDd = tpGb:AddDropdown("TpDestination", { Text = "Destination", Values = labels, Default = State.SelectedTpKey, Searchable = true, Callback = function(val) if val then State.SelectedTpKey = tostring(val) end end })
	tpGb:AddButton({ Text = "Teleport", Func = function()
		if State.SelectedTpKey:find("Arevakhach") then
			local pt = Fn.findArevakhachPart()
			if pt then Fn.tp(pt.Position + Vector3.new(0, 3, 0)) end
		else
			local nm = State.SelectedTpKey:match("%[Rig%]%s*(.+)") or "Oil Rig1"
			local pt = Fn.rigPart(nm)
			if pt then Fn.tp(pt.Position + Vector3.new(0, 3, 0)) end
		end
	end })
end)

--// 7. Operations Tab
safeAddTab("Operations", "target", function(OpsTab)
	local opsStGb = OpsTab:AddGroupbox({ Side = "Left", Name = "Status", IconName = "info" })
	local opsCtGb = OpsTab:AddGroupbox({ Side = "Left", Name = "Controls", IconName = "play" })
	local opsNdGb = OpsTab:AddGroupbox({ Side = "Right", Name = "Active Targets", IconName = "crosshair" })
	stLbl = opsStGb:AddLabel("Status: Idle | Target: None | Targets: 0 | Done: 0")
	opsCtGb:AddToggle("OpsAutoFarm", { Text = "Auto Farm Workspace Ops", Default = State.OpsAutoFarm, Callback = function(v) State.OpsAutoFarm = v end })
	opsCtGb:AddSlider("OpsHoldTime", { Text = "Prompt Hold (s)", Default = State.OpsHoldTime, Min = 0.2, Max = 5, Rounding = 1, Callback = function(v) State.OpsHoldTime = v end })
	for i = 1, 6 do nLbls[i] = opsNdGb:AddLabel(string.format("Target %d: --", i)) end
end)

--// 8. Settings Tab
safeAddTab("Settings", "settings", function(SettingsTab)
	local ivGb = SettingsTab:AddGroupbox({ Side = "Left", Name = "Intervals & Hold Times", IconName = "clock" })
	local qsGb = SettingsTab:AddGroupbox({ Side = "Right", Name = "Session & Click Fix", IconName = "power" })
	ivGb:AddSlider("BuySpeed", { Text = "Buy Speed (s)", Default = State.BuySpeed, Min = 0.1, Max = 2.0, Rounding = 1, Callback = function(v) State.BuySpeed = v end })
	qsGb:AddToggle("AntiAFK", { Text = "Anti-AFK", Default = State.AntiAFK, Callback = function(v) State.AntiAFK = v end })
	qsGb:AddButton({ Text = "Unblock In-Game GUI Clicks", Func = function() unblockGameClicks() Fn.notify("Cleared GUI selection/blockers") end })
	qsGb:AddButton({ Text = "Optimize Map (Decor + Buildings + Nature)", Func = function() Fn.optimizeWorkspace() end })
end)

--// Safe ' Toggle (never breaks in-game clicks or triggers double toggles)
local lastToggleClock = 0
local function setWindowHidden(hidden)
	State.UiHidden = hidden
	pcall(function()
		if Window and Window.Frame ~= nil then
			Window.Frame.Visible = not hidden
		elseif Window and Window.Visible ~= nil then
			Window.Visible = not hidden
		end
	end)
	if hidden then unblockGameClicks() end
end

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.Quote then
		if (os.clock() - lastToggleClock) < 0.25 then return end
		lastToggleClock = os.clock()
		setWindowHidden(not State.UiHidden)
	end
end)

--// Deferred Initial Syncs (guarded)
task.defer(function()
	local ok, err = pcall(function()
		gunCache = Fn.ownedGunGivers()
		local gLabels = {}
		for _, g in ipairs(gunCache) do table.insert(gLabels, g.GunName) end
		if #gLabels > 0 then safeSetValues(gunDd, gLabels, gLabels[1], true) end
	end)
	if not ok then Fn.trace("InitGuns", err) end
end)

--// Background Sync Loop
task.spawn(function()
	while true do
		task.wait(3)
		if not isUiResizingOrSettling() then
			local ok, err = pcall(function()
				if stLbl then safeSetText(stLbl, string.format("Status: %s | Target: %s | Targets: %d | Done: %d", State.OpsStatus, State.OpsCurrentTarget, #Fn.opsTargets(), State.OpsCompletedCount)) end
				local others = {}
				for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then table.insert(others, p) end end
				table.clear(playerMap)
				table.clear(trollMap)
				local pLabels = {}
				for _, p in ipairs(others) do
					local lbl = string.format("%s [%s]", p.DisplayName, Fn.playerStatusTag(p))
					table.insert(pLabels, lbl)
					playerMap[lbl] = p
					trollMap[lbl] = p
				end
				if #pLabels > 0 then
					safeSetValues(plrDd, pLabels, pLabels[1])
					safeSetValues(trollTargetDd, pLabels, pLabels[1])
				end
			end)
			if not ok then Fn.trace("SyncLoop", err) end
		end
	end
end)

getgenv().WarTycoon = {State = State, Tycoon = mine, Window = Window, Library = Library, Touch = Fn.touch}
