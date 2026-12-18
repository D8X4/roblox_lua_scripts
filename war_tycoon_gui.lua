--// Load Obsidian (LinusWare Port)
local Library = loadstring(game:HttpGet("https://files.catbox.moe/sltwor.luau"))()

--// Services
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local RunService = game:GetService("RunService")

local lp = Players.LocalPlayer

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
	AutoPump = false,
	PumpTime = 20,
	AntiAFK = false,
	OilSell = false,
	OilUpgrade = false,
	AutoCollectCrates = false,
	FarmLandCrates = false,
	FarmAirCrates = false,
	FarmNavalCrates = false,
	AutoCollectCosmic = false,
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
	SavedCarSpot = nil,
	OpsAutoFarm = false,
	OpsHoldTime = 1.5,
	OpsCompletedCount = 0,
	OpsStatus = "Idle",
	OpsCurrentTarget = "None",
	KeyWarned = false,
	CachedButtons = nil,
	LtpcMode = "Direct Lock",
	OptimizedMap = false,
	LastResizeClock = 0,
	MouseDownResize = false,
	UiHidden = false,
	ToggleKeyName = "RightShift",
	ToggleKeyCode = Enum.KeyCode.RightShift,
	CaptureNextKey = false,
}

local Fn = {}
local ownedMounts = {
	"MRZR Buggy", "ATV", "Humvee TOW-II", "Gurkha MPV", "M1117 Guardian",
	"Pantsir S1", "Humvee Hawkeye", "Lazar 3 APC", "M142 HIMARS", "Patriot AA",
	"HEMTT A3", "TYPE 625E",
}
local researchTypes = {"Health", "Speed", "Damage"}
local carPois = {
	"Own Base", "Cash Deposit", "Upgrade Deposit", "Cash Airdrop",
	"Oil Airdrop", "Oil Rig1", "Oil Rig2", "Oil Rig3", "Warehouse",
}
local ltpcModes = {"Direct Lock", "Circle / Orbit", "Above / Dive", "Launch / Yeet"}
local cratePrefixes = {"Land", "Air", "Naval"}
local rigNames = {"Oil Rig1", "Oil Rig2", "Oil Rig3", "Warehouse"}
local killModes = {"Behind", "Above", "In Front"}
local commonToggleKeys = {
	"RightShift", "LeftAlt", "RightAlt", "Insert", "Delete", "Home", "End",
	"Quote", "Semicolon", "F1", "F2", "F3", "F4", "F6", "F7", "F8",
}

function Fn.trace(tag, err)
	local msg = string.format("[WarTycoon:%s] %s", tostring(tag), tostring(err))
	warn(msg)
	print(msg)
end

local function resolveKeyCode(name)
	if typeof(name) == "EnumItem" and name.EnumType == Enum.KeyCode then
		return name, name.Name
	end
	local raw = tostring(name or ""):gsub("%s+", "")
	if raw == "" then return nil, nil end
	for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
		if string.lower(item.Name) == string.lower(raw) then
			return item, item.Name
		end
	end
	return nil, nil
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
	pcall(function()
		if typeof(lw) == "table" and typeof(lw.teleport) == "function" then
			lw.teleport(pos)
		elseif Fn.hrp() then
			Fn.hrp().CFrame = CFrame.new(pos)
		end
	end)
end

function Fn.notify(text)
	print("[WarTycoon] " .. tostring(text))
	if Library then
		pcall(function()
			Library:Notify({
				Title = "War Tycoon",
				Description = tostring(text),
				Time = 4,
			})
		end)
	end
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
	if not target then return nil end
	if target:IsA("BasePart") then return target end
	if target:IsA("Model") then return target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true) end
	return target:FindFirstChildWhichIsA("BasePart", true)
end

function Fn.optimizeWorkspace()
	local mapAssets = Workspace:FindFirstChild("Map Assets")
	if not mapAssets then Fn.notify("Map Assets not found") return 0 end
	local folderNames = {"DecorAssets", "Buildings", "Rocks", "Obstacles", "Bushes"}
	local removed = 0
	for _, folderName in ipairs(folderNames) do
		local folder = mapAssets:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				local protected = child:FindFirstChildWhichIsA("Humanoid", true)
					or child:FindFirstChildWhichIsA("ProximityPrompt", true)
					or child:FindFirstChildWhichIsA("TouchInterest", true)
				if not protected and pcall(function() child:Destroy() end) then
					removed += 1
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
		Fn.notify(res == false and ("Research failed: " .. mountName) or ("Research started: " .. mountName .. " [" .. statType .. "]"))
		return res ~= false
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
	if typeof(pos) ~= "Vector3" then return false end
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
		if pt then Fn.tpCarToSpot(pt.Position, "Own Base") end
	else
		local c = Fn.rigPart(poiName)
		if c then Fn.tpCarToSpot(c.Position, poiName) else Fn.notify(poiName .. " not found") end
	end
end

function Fn.spawnMount(name, bringBack)
	name = tostring(name or State.SelectedMount or "MRZR Buggy")
	Fn.setSelectedMount(name)
	local h = Fn.hrp()
	local spot = h and h.Position
	if spot then State.SavedCarSpot = spot end
	if Fn.tpGarage() then task.wait(0.35) end
	if not Fn.spawnRemote(name) then return false end
	local seat, model = Fn.waitSeat(6)
	if not seat and not model then Fn.notify("Cannot spawn " .. name) if spot then Fn.tp(spot) end return false end
	if bringBack and spot then Fn.moveVehPos(seat, model, spot) end
	Fn.notify("Spawned " .. name)
	return true
end

function Fn.shiftCar(studs)
	local _, seat, model = Fn.seatedVeh()
	local anchor = (seat and seat:IsA("BasePart") and seat) or Fn.hrp()
	if not anchor then Fn.notify("Not seated in a vehicle") return false end
	local curCF = anchor.CFrame
	Fn.deltaMove(seat, model, (curCF * CFrame.new(0, 0, -(tonumber(studs) or 20))) * curCF:Inverse())
	return true
end

function Fn.unseat()
	local h = Fn.hum()
	if h then pcall(function() h.Sit = false h:ChangeState(Enum.HumanoidStateType.Jumping) end) end
end

--// Player, Combat & Collectibles
function Fn.plrHRP(p) local c = p and p.Character return c and c:FindFirstChild("HumanoidRootPart") end
function Fn.plrHum(p) local c = p and p.Character return c and c:FindFirstChildWhichIsA("Humanoid") end

function Fn.playerStatusTag(plr)
	if not plr or plr.Parent ~= Players then return "Offline" end
	local c = plr.Character
	local hum = c and c:FindFirstChildWhichIsA("Humanoid")
	local hrp = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Head"))
	if not c or not c.Parent or not hrp then return "Respawning" end
	if hum and (tonumber(hum.Health) or 0) <= 0 then return "Dead" end
	if hum and hum.SeatPart then return "Craft" end
	return plr == lp and "You" or "Foot"
end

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

function Fn.equipToolbarWeapon()
	local char = lp and lp.Character
	if char then for _, it in ipairs(char:GetChildren()) do if it:IsA("Tool") then return it end end end
	local bp = lp and lp:FindFirstChildOfClass("Backpack")
	local hum = Fn.hum()
	if bp and hum then
		for _, it in ipairs(bp:GetChildren()) do
			if it:IsA("Tool") then pcall(function() hum:EquipTool(it) end) return it end
		end
	end
end

function Fn.clearBackpack()
	local bp = lp and lp:FindFirstChildOfClass("Backpack")
	if not bp then return end
	for _, item in ipairs(bp:GetChildren()) do pcall(function() item:Destroy() end) end
end

function Fn.computeKillPos(curHRP)
	local dist = tonumber(State.KillDistance) or 5
	if State.KillOffsetMode == "Above" then return curHRP.Position + Vector3.new(0, dist, 0) end
	if State.KillOffsetMode == "In Front" then return curHRP.Position + (curHRP.CFrame.LookVector * dist) + Vector3.new(0, 1.5, 0) end
	return curHRP.Position - (curHRP.CFrame.LookVector * dist) + Vector3.new(0, 1.5, 0)
end

function Fn.killTrackTarget(p, maxSeconds, stopWhenDead)
	local tool = Fn.equipToolbarWeapon()
	local t0 = os.clock()
	while p.Parent == Players and (os.clock() - t0) < (maxSeconds or 6) do
		local tHum, curHRP, myHRP = Fn.plrHum(p), Fn.plrHRP(p), Fn.hrp()
		if not tHum or not curHRP or not myHRP then break end
		if (tonumber(tHum.Health) or 0) <= 0 then
			if stopWhenDead then break end
			task.wait(0.25)
			continue
		end
		Fn.tp(Fn.computeKillPos(curHRP))
		if tool then pcall(function() tool:Activate() end) end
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
	local g = (idx == 1 and mine:FindFirstChild("Essentials") and mine.Essentials:FindFirstChild(n))
		or (mine:FindFirstChild("PurchasedObjects") and mine.PurchasedObjects:FindFirstChild(n))
	local part = g and g:FindFirstChild("CashCollector") and g.CashCollector:FindFirstChild("Collector")
	local h = Fn.hrp()
	if part and h then
		local orig = h.Position
		Fn.tp(part.Position + Vector3.new(0, 3, 0)) task.wait(0.35) Fn.touch(part) task.wait(0.35) Fn.tp(orig)
	end
end

function Fn.btnPart(btn) return btn:IsA("BasePart") and btn or btn:FindFirstChildWhichIsA("BasePart", true) end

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

function Fn.equipGun(info)
	if not info then return end
	local tLow = string.lower(info.GunName)
	local hum = Fn.hum()
	for _, cont in ipairs({lp and lp.Character, lp and lp:FindFirstChildOfClass("Backpack")}) do
		if cont then
			for _, it in ipairs(cont:GetChildren()) do
				if it:IsA("Tool") and string.lower(it.Name):find(tLow, 1, true) then
					if hum then pcall(function() hum:EquipTool(it) end) end
					Fn.notify("Equipped " .. it.Name)
					return
				end
			end
		end
	end
	Fn.notify("Tool not found: " .. info.GunName)
end

function Fn.promptPart(o)
	local pp = o:FindFirstChild("PromptPart")
	local pr = (pp and pp:FindFirstChildWhichIsA("ProximityPrompt", true)) or o:FindFirstChildWhichIsA("ProximityPrompt", true)
	local pt = pp or (pr and pr.Parent and pr.Parent:IsA("BasePart") and pr.Parent) or o:FindFirstChildWhichIsA("BasePart", true)
	return pr, pt
end

function Fn.crates(filtered)
	local out = {}
	local cf = Workspace:FindFirstChild("Game Systems")
		and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace")
		and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("PartCrate")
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
	local f = Workspace:FindFirstChild("Game Systems")
		and Workspace["Game Systems"]:FindFirstChild("Collectibles Workspace")
		and Workspace["Game Systems"]["Collectibles Workspace"]:FindFirstChild("CosmicFragment")
	if not f then return out end
	for _, fr in ipairs(f:GetChildren()) do
		local pr, pt = Fn.promptPart(fr)
		if pt and pr then table.insert(out, {Model = fr, PromptPart = pt, Prompt = pr}) end
	end
	return out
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
					if pt then table.insert(list, {OpName = opF.Name, Prompt = d, Part = pt, Dist = (pt.Position - orig).Magnitude}) end
				end
			end
		end
	end
	return list
end

--// Resize Tracking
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

--// Obsidian UI Construction (NO custom cursor)
local Window = Library:CreateWindow({
	Title = "War Tycoon",
	Footer = "Made by d8x4444",
	Center = true,
	AutoShow = true,
})

local function findOwnedScreenGuis()
	local found = {}
	for _, root in ipairs({lp and lp:FindFirstChild("PlayerGui"), game:GetService("CoreGui")}) do
		if root then
			for _, gui in ipairs(root:GetChildren()) do
				if gui:IsA("ScreenGui") then
					local low = string.lower(gui.Name)
					if low:find("war", 1, true) or low:find("obsidian", 1, true) or low:find("linus", 1, true) then
						table.insert(found, gui)
					end
				end
			end
		end
	end
	return found
end

local function setGuiClickThrough(hidden)
	for _, gui in ipairs(findOwnedScreenGuis()) do
		pcall(function()
			gui.Enabled = not hidden
			gui.DisplayOrder = hidden and -50 or 50
		end)
	end
end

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

local function createTabCompatible(name, icon)
	local tab = nil
	local ok = pcall(function() tab = Window:AddTab(name, icon) end)
	if ok and tab then return tab end
	ok = pcall(function() tab = Window:AddTab({ Name = name, Icon = icon }) end)
	if ok and tab then return tab end
	ok = pcall(function() tab = Window:AddTab(name) end)
	if ok and tab then return tab end
	return nil
end

local function safeAddTab(name, icon, builder)
	local tab = createTabCompatible(name, icon)
	if not tab then
		Fn.trace("Tab:" .. tostring(name), "AddTab returned nil")
		return
	end
	local ok, err = pcall(function() builder(tab) end)
	if not ok then Fn.trace("Tab:" .. tostring(name), err) end
end

local cLbls, coLbl, rLbls = {}, nil, {}
local gunCache, gunDd, playerMap, plrDd = {}, nil, {}, nil
local trollMap, trollTargetDd = {}, nil
local cashBtnMap, cashBtnDd, cashSummaryLbl = {}, nil, nil
local medalBtnMap, medalBtnDd, medalSummaryLbl = {}, nil, nil
local rebirthBtnMap, rebirthBtnDd, rebirthSummaryLbl = {}, nil, nil
local tpEntries, tpDd = {}, nil
local stLbl, nLbls = nil, {}
local keyStatusLbl, keyPresetDd = nil, nil

local function setToggleKeyByName(name)
	local kc, canonical = resolveKeyCode(name)
	if not kc then
		Fn.notify("Unknown key: " .. tostring(name))
		return false
	end
	State.ToggleKeyCode = kc
	State.ToggleKeyName = canonical
	safeSetText(keyStatusLbl, "Toggle Key: " .. canonical)
	safeSetValues(keyPresetDd, commonToggleKeys, canonical, true)
	Fn.notify("GUI Toggle Key set to " .. canonical)
	return true
end

local function setWindowHidden(hidden)
	State.UiHidden = hidden
	pcall(function()
		if Window and Window.Frame ~= nil then
			Window.Frame.Visible = not hidden
		elseif Window and Window.Visible ~= nil then
			Window.Visible = not hidden
		end
	end)
	setGuiClickThrough(hidden)
end

--// 1. Main Tab
safeAddTab("Main", "home", function(MainTab)
	local cashGb = MainTab:AddGroupbox({ Side = "Left", Name = "Cash Collectors", IconName = "dollar-sign" })
	local autoGb = MainTab:AddGroupbox({ Side = "Left", Name = "Base Automation", IconName = "wrench" })
	local rigGb = MainTab:AddGroupbox({ Side = "Left", Name = "Rig & Oil", IconName = "flame" })
	local crateGb = MainTab:AddGroupbox({ Side = "Right", Name = "Part Crates", IconName = "package" })
	local cosmicGb = MainTab:AddGroupbox({ Side = "Right", Name = "Cosmic Fragments", IconName = "sparkles" })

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

	coLbl = cosmicGb:AddLabel("CosmicFragment: [NONE]")
	cosmicGb:AddToggle("AutoCollectCosmic", { Text = "Auto Collect Cosmic Fragments", Default = State.AutoCollectCosmic, Callback = function(v) State.AutoCollectCosmic = v end })

	for _, nm in ipairs(rigNames) do rLbls[nm] = rigGb:AddLabel(nm .. ": Inactive") end
	rigGb:AddToggle("OilSell", { Text = "Capture Oil -> Sell for Cash", Default = State.OilSell, Callback = function(v) State.OilSell = v end })
	rigGb:AddToggle("OilUpgrade", { Text = "Capture Oil -> Upgrade Base", Default = State.OilUpgrade, Callback = function(v) State.OilUpgrade = v end })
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
	combatGb:AddButton({ Text = "Stop Loop TP / Loop Kill / Unseat", Func = function() State.LoopTpPlayer = nil State.LoopKillPlayer = nil Fn.unseat() end })

	gunDd = gunGb:AddDropdown("SelectedGun", { Text = "Gun", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function(val) if val and val ~= "[None]" then State.SelectedGunName = tostring(val) end end })
	gunGb:AddButton({ Text = "Equip Selected Gun", Func = function()
		for _, g in ipairs(gunCache) do if g.GunName == State.SelectedGunName then Fn.equipGun(g) return end end
	end })

	plrDd = plrGb:AddDropdown("PlayerTargetSelect", { Text = "Select Player", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function(val)
		local entry = val and playerMap[tostring(val)]
		if entry and entry.Parent == Players then State.SelectedTarget = entry end
	end })
	plrGb:AddButton({ Text = "TP to Player", Func = function() if State.SelectedTarget then Fn.tpPlr(State.SelectedTarget) end end })
	plrGb:AddButton({ Text = "Bring Mount to Player", Func = function() if State.SelectedTarget then Fn.bringMountToPlr(State.SelectedTarget, State.SelectedMount) end end })
	plrGb:AddButton({ Text = "Kill Once", Func = function() if State.SelectedTarget then Fn.killOnce(State.SelectedTarget) end end })
	plrGb:AddButton({ Text = "Toggle Loop TP", Func = function() if State.SelectedTarget then Fn.toggleLoopTp(State.SelectedTarget) end end })
	plrGb:AddButton({ Text = "Toggle Loop Kill", Func = function() if State.SelectedTarget then Fn.toggleLoopKill(State.SelectedTarget) end end })
end)

--// 3. Troll Tab
safeAddTab("Troll", "zap", function(TrollTab)
	local carRigGb = TrollTab:AddGroupbox({ Side = "Left", Name = "Quick Spawn", IconName = "car" })
	local ltpcGb = TrollTab:AddGroupbox({ Side = "Right", Name = "Target Actions", IconName = "activity" })
	addMountSpawnerControls(carRigGb)
	trollTargetDd = ltpcGb:AddDropdown("LtpcTarget", { Text = "Target", Values = {"[None]"}, Default = "[None]", Searchable = true, Callback = function(val)
		local p = val and trollMap[tostring(val)]
		if typeof(p) == "Instance" and p:IsA("Player") then State.SelectedTarget = p end
	end })
	ltpcGb:AddDropdown("LtpcMode", { Text = "Mode", Values = ltpcModes, Default = State.LtpcMode, Callback = function(val) if val then State.LtpcMode = tostring(val) end end })
	ltpcGb:AddButton({ Text = "TP to Target", Func = function() if State.SelectedTarget then Fn.tpPlr(State.SelectedTarget) end end })
end)

--// 4. Cars Tab
safeAddTab("Cars", "truck", function(CarsTab)
	local vehCtrlGb = CarsTab:AddGroupbox({ Side = "Left", Name = "Vehicle Controls", IconName = "sliders" })
	local spawnGb = CarsTab:AddGroupbox({ Side = "Left", Name = "Spawn Mount", IconName = "plus-circle" })
	local resGb = CarsTab:AddGroupbox({ Side = "Right", Name = "Mount Research", IconName = "cpu" })
	local poiGb = CarsTab:AddGroupbox({ Side = "Right", Name = "Car POIs", IconName = "map-pin" })

	vehCtrlGb:AddButton({ Text = "Move Car +20 Studs Forward", Func = function() Fn.shiftCar(20) end })
	vehCtrlGb:AddButton({ Text = "TP to My Garage Floor", Func = Fn.tpGarage })
	vehCtrlGb:AddButton({ Text = "Unseat Character", Func = function() Fn.unseat() end })
	addMountSpawnerControls(spawnGb)

	resGb:AddDropdown("ResearchType", { Text = "Research Stat", Values = researchTypes, Default = State.SelectedResearchType, Callback = function(val) if val then State.SelectedResearchType = tostring(val) end end })
	resGb:AddButton({ Text = "Start Mount Research", Func = function() Fn.startMountResearch(State.SelectedMount, State.SelectedResearchType) end })

	poiGb:AddDropdown("CarPoiSelect", { Text = "Car POI", Values = carPois, Default = State.SelectedCarPoi, Searchable = true, Callback = function(val) if val then State.SelectedCarPoi = tostring(val) end end })
	poiGb:AddButton({ Text = "Go to Car POI", Func = function() Fn.goCarPoi(State.SelectedCarPoi) end })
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

--// 8. Settings Tab (GUI Toggle Keybind)
safeAddTab("Settings", "settings", function(SettingsTab)
	local bindGb = SettingsTab:AddGroupbox({ Side = "Left", Name = "GUI Toggle Keybind", IconName = "keyboard" })
	local ivGb = SettingsTab:AddGroupbox({ Side = "Right", Name = "Intervals & Session", IconName = "clock" })

	keyStatusLbl = bindGb:AddLabel("Toggle Key: " .. State.ToggleKeyName)
	keyPresetDd = bindGb:AddDropdown("ToggleKeyPreset", {
		Text = "Toggle Key",
		Values = commonToggleKeys,
		Default = State.ToggleKeyName,
		Callback = function(val) if val then setToggleKeyByName(val) end end,
	})
	bindGb:AddButton({
		Text = "Press Any Key to Bind",
		Func = function()
			State.CaptureNextKey = true
			Fn.notify("Press any key now (Esc cancels)...")
		end,
	})
	bindGb:AddButton({
		Text = "Hide / Show GUI (Enable In-Game Clicks)",
		Func = function() setWindowHidden(not State.UiHidden) end,
	})

	ivGb:AddSlider("BuySpeed", { Text = "Buy Speed (s)", Default = State.BuySpeed, Min = 0.1, Max = 2.0, Rounding = 1, Callback = function(v) State.BuySpeed = v end })
	ivGb:AddToggle("AntiAFK", { Text = "Anti-AFK", Default = State.AntiAFK, Callback = function(v) State.AntiAFK = v end })
	ivGb:AddButton({ Text = "Optimize Map (Decor + Buildings + Nature)", Func = function() Fn.optimizeWorkspace() end })
end)

--// Input Handler
local lastToggleClock = 0
UserInputService.InputBegan:Connect(function(input, gp)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if State.CaptureNextKey then
		State.CaptureNextKey = false
		if input.KeyCode == Enum.KeyCode.Escape then
			Fn.notify("Keybind capture cancelled")
			return
		end
		setToggleKeyByName(input.KeyCode.Name)
		return
	end
	if UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == State.ToggleKeyCode then
		if (os.clock() - lastToggleClock) < 0.2 then return end
		lastToggleClock = os.clock()
		setWindowHidden(not State.UiHidden)
	end
end)

--// Active Automation Loops
task.spawn(function()
	while true do
		task.wait(State.BuySpeed or 0.5)
		pcall(function()
			if State.AutoBuyCash then
				local list = Fn.availButtons("cash")
				if list[1] then Fn.buyBtn(list[1]) end
			end
			if State.AutoBuyMedals then
				local list = Fn.availButtons("medal")
				if list[1] then Fn.buyBtn(list[1]) end
			end
			if State.AutoBuyRebirth then
				local list = Fn.availButtons("rebirth")
				if list[1] then Fn.buyBtn(list[1]) end
			end
		end)
	end
end)

task.spawn(function()
	while true do
		task.wait(1.2)
		pcall(function()
			if State.AutoCollectCrates then
				local crates = Fn.crates(true)
				if crates[1] then
					Fn.tp(crates[1].PromptPart.Position + Vector3.new(0, 3, 0))
					Fn.prompt(crates[1].Prompt, 0.5)
				end
			end
			if State.AutoCollectCosmic then
				local cos = Fn.cosmics()
				if cos[1] then
					Fn.tp(cos[1].PromptPart.Position + Vector3.new(0, 3, 0))
					Fn.prompt(cos[1].Prompt, 0.5)
				end
			end
			if State.LoopTpPlayer and State.LoopTpPlayer.Parent == Players then
				Fn.tpPlr(State.LoopTpPlayer)
			end
			if State.LoopKillPlayer and State.LoopKillPlayer.Parent == Players and not State.KillingBusy then
				Fn.killOnce(State.LoopKillPlayer)
			end
		end)
	end
end)

lp.Idled:Connect(function()
	if State.AntiAFK then
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
			task.wait(0.05)
			VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
		end)
	end
end)

--// Deferred Initial Syncs & Background Refresh
task.defer(function()
	pcall(function()
		gunCache = Fn.ownedGunGivers()
		local gLabels = {}
		for _, g in ipairs(gunCache) do table.insert(gLabels, g.GunName) end
		if #gLabels > 0 then safeSetValues(gunDd, gLabels, gLabels[1], true) end
	end)
end)

task.spawn(function()
	while true do
		task.wait(3)
		if not isUiResizingOrSettling() then
			pcall(function()
				local ops = Fn.opsTargets()
				if stLbl then safeSetText(stLbl, string.format("Status: %s | Target: %s | Targets: %d | Done: %d", State.OpsStatus, State.OpsCurrentTarget, #ops, State.OpsCompletedCount)) end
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
		end
	end
end)

getgenv().WarTycoon = {State = State, Tycoon = mine, Window = Window, Library = Library, Touch = Fn.touch}
