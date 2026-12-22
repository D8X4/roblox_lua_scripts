local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

local LocalPlayer = Players.LocalPlayer
local BasesFolder = Workspace:WaitForChild("Bases")

local OilGridRemote = ReplicatedStorage:FindFirstChild("OilGridRemote")
local OilCommandRemote = OilGridRemote and OilGridRemote:FindFirstChild("Command")
local HeliRemote = ReplicatedStorage:FindFirstChild("HeliTravelRemote")

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("ProjectInterceptGui")
if oldGui then
	oldGui:Destroy()
end

local function setText(obj, value)
	if obj and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then
		obj.Text = tostring(value)
	end
end

local function lwFire(remote, ...)
	if not remote or not remote:IsA("RemoteEvent") then
		return false
	end
	local args = { ... }
	local ok, err = pcall(function()
		if typeof(lw) == "table" and type(lw.fire) == "function" then
			lw.fire(remote, table.unpack(args))
		else
			remote:FireServer(table.unpack(args))
		end
	end)
	if not ok then
		warn("[Project Intercept v1] Remote fire failed: " .. tostring(err))
		return false
	end
	return true
end

local function fireOilCommand(...)
	if not OilCommandRemote then
		warn("[Project Intercept v1] OilGridRemote.Command not found.")
		return false
	end
	return lwFire(OilCommandRemote, ...)
end

local function getOwnerText(baseFolder)
	local ownerTag = baseFolder:FindFirstChild("OwnerTag")
	if not ownerTag then return nil end
	local billboard = ownerTag:FindFirstChild("BillboardGui")
	if not billboard then return nil end
	local label = billboard:FindFirstChild("Text")
	if not (label and label:IsA("TextLabel")) then
		label = billboard:FindFirstChildWhichIsA("TextLabel")
	end
	return label and label.Text or nil
end

local function matchesPlayer(ownerText, player)
	if not ownerText or ownerText == "" then return false end
	local lower = string.lower(ownerText)
	return string.find(lower, string.lower(player.Name), 1, true) ~= nil
		or string.find(lower, string.lower(player.DisplayName), 1, true) ~= nil
end

local function scanBases()
	local ownedBase = nil
	for _, base in ipairs(BasesFolder:GetChildren()) do
		if base:IsA("Folder") or base:IsA("Model") then
			if matchesPlayer(getOwnerText(base), LocalPlayer) then
				ownedBase = base
			end
		end
	end
	return ownedBase
end

local function getBaseplate(baseFolder)
	if baseFolder then
		local bp = baseFolder:FindFirstChild("Baseplate")
		if bp and bp:IsA("BasePart") then return bp end
	end
	local base2 = BasesFolder:FindFirstChild("Base2")
	local bp2 = base2 and base2:FindFirstChild("Baseplate")
	return (bp2 and bp2:IsA("BasePart")) and bp2 or nil
end

local function getBaseAnchorCFrame(baseFolder)
	local bp = getBaseplate(baseFolder)
	if bp then
		return bp.CFrame + Vector3.new(0, bp.Size.Y * 0.5 + 4, 0)
	end
	for _, name in ipairs({ "SpawnLocation", "OwnerTag" }) do
		local p = baseFolder and baseFolder:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			return p.CFrame + Vector3.new(0, 4, 0)
		end
	end
	return nil
end

local function isInsideBaseplateXZ(baseplate, pos, margin)
	if not baseplate or not pos then return false end
	local pad = margin or 0
	local localPos = baseplate.CFrame:PointToObjectSpace(pos)
	local halfX = math.max(0, baseplate.Size.X * 0.5 - pad)
	local halfZ = math.max(0, baseplate.Size.Z * 0.5 - pad)
	return math.abs(localPos.X) <= halfX and math.abs(localPos.Z) <= halfZ
end

local function clampToBaseplateXZ(baseplate, pos, margin)
	local pad = margin or 1
	local localPos = baseplate.CFrame:PointToObjectSpace(pos)
	local halfX = math.max(0, baseplate.Size.X * 0.5 - pad)
	local halfZ = math.max(0, baseplate.Size.Z * 0.5 - pad)
	return baseplate.CFrame:PointToWorldSpace(Vector3.new(
		math.clamp(localPos.X, -halfX, halfX),
		localPos.Y,
		math.clamp(localPos.Z, -halfZ, halfZ)
	))
end

local function getInstancePos(inst)
	if not inst then return nil end
	if inst:IsA("BasePart") then return inst.Position end
	if inst:IsA("Model") then return inst:GetPivot().Position end
	local part = inst:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position or nil
end

local function getInstanceCFrame(inst)
	if not inst then return nil end
	if inst:IsA("BasePart") then return inst.CFrame end
	if inst:IsA("Model") then return inst:GetPivot() end
	local part = inst:FindFirstChildWhichIsA("BasePart", true)
	return part and part.CFrame or nil
end

local function getPlacedDrillsFolder()
	local map = Workspace:FindFirstChild("OilPlacementMap")
	return map and map:FindFirstChild("PlacedDrills") or nil
end

local function resolveDrillTarget(inst)
	if not inst then return nil end
	local placedFolder = getPlacedDrillsFolder()
	if not placedFolder then return inst end
	local curr = inst
	while curr and curr ~= Workspace do
		if curr.Parent == placedFolder then return curr end
		curr = curr.Parent
	end
	return inst
end

local savedLayoutSnapshot = {}
local lastHoveredInstance = nil
local statusResultLabel = nil
local currentOwnedBase = nil

local function getTargetBase()
	if not currentOwnedBase then currentOwnedBase = scanBases() end
	return currentOwnedBase or BasesFolder:FindFirstChild("Base2") or BasesFolder:FindFirstChild("Base5")
end

local function craftRocket(rocketId, count)
	local id = tostring(rocketId or ""):match("^%s*(.-)%s*$")
	if id == "" then id = "Hydra70" end
	local total = math.clamp(math.floor(tonumber(count) or 1), 1, 25)
	local sent = 0

	for i = 1, total do
		if fireOilCommand("Craft", id) then sent += 1 end
		if i < total then task.wait(0.25) end
	end
	setText(statusResultLabel, string.format("Crafted %d/%d: %s", sent, total, id))
end

local function scanPersonnelDoors(baseFolder)
	local placedFolder = getPlacedDrillsFolder()
	local results = {}
	if not placedFolder then return results end

	local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local baseplate = getBaseplate(baseFolder)

	for _, desc in ipairs(placedFolder:GetDescendants()) do
		if desc.Name == "PersonnelDoor" then
			local cf = getInstanceCFrame(desc)
			local pos = cf and cf.Position
			if pos then
				local prompt = desc:FindFirstChildWhichIsA("ProximityPrompt", true)
				local part = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
				local charDist = hrp and (pos - hrp.Position).Magnitude or math.huge
				local plateDist = baseplate
					and (Vector3.new(pos.X, baseplate.Position.Y, pos.Z) - Vector3.new(baseplate.Position.X, baseplate.Position.Y, baseplate.Position.Z)).Magnitude
					or math.huge
				local inPlate = baseplate and isInsideBaseplateXZ(baseplate, pos, -24) or false

				table.insert(results, {
					door = desc,
					part = part or desc,
					prompt = prompt,
					cf = cf,
					pos = pos,
					charDist = charDist,
					plateDist = plateDist,
					inPlate = inPlate,
				})
			end
		end
	end

	table.sort(results, function(a, b)
		if a.inPlate ~= b.inPlate then return a.inPlate end
		if baseplate and a.plateDist ~= b.plateDist then return a.plateDist < b.plateDist end
		return a.charDist < b.charDist
	end)

	return results
end

local function probeFactoryPrompts(baseFolder)
	local doors = scanPersonnelDoors(baseFolder)
	print(string.format("=== Project Intercept v1 Door Scan (%d found) ===", #doors))
	for i, entry in ipairs(doors) do
		print(string.format("  #%d %s | dist=%.1f | nearBase=%s",
			i, entry.door:GetFullName(), entry.charDist, tostring(entry.inPlate)))
	end
	local best = doors[1]
	setText(statusResultLabel, string.format("Doors: %d (best %.0f st)", #doors, best and best.charDist or -1))
end

local function collectNearbyDrills(radiusStuds, baseFolder)
	local items = {}
	local placedFolder = getPlacedDrillsFolder()
	local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not (placedFolder and hrp) then return items end

	local baseplate = getBaseplate(baseFolder)
	local seen = {}

	local function consider(obj)
		local target = resolveDrillTarget(obj)
		if not target or seen[target] then return end
		local pos = getInstancePos(target)
		if not pos then return end
		local dist = (pos - hrp.Position).Magnitude
		if dist <= (radiusStuds or 500) then
			seen[target] = true
			table.insert(items, {
				instance = target,
				name = target.Name,
				pos = pos,
				offset = baseplate and baseplate.CFrame:PointToObjectSpace(pos) or pos,
				dist = dist,
			})
		end
	end

	for _, child in ipairs(placedFolder:GetChildren()) do consider(child) end
	for _, desc in ipairs(placedFolder:GetDescendants()) do
		if desc:IsA("Model") or desc:IsA("BasePart") then consider(desc) end
	end
	table.sort(items, function(a, b) return a.dist < b.dist end)
	return items
end

-- Build Mode / Freecam
local freecamEnabled = false
local freecamSpeed = 65
local freecamSensitivity = 0.22
local camYaw, camPitch = 0, 0
local camPos = Vector3.zero
local savedCameraType = Enum.CameraType.Custom
local savedHrpAnchored, savedAutoRotate, hasFrozenChar = false, true, false
local conns = {}
local rightDragging, windowFocused = false, true
local buildStatusLabel, buildToggleBtn, hoverLabel

local function unlockMouse()
	rightDragging = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

local function freezeCharacter(freeze)
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")
	if freeze then
		if not hasFrozenChar then
			savedHrpAnchored = hrp and hrp.Anchored or false
			savedAutoRotate = hum and hum.AutoRotate or true
			hasFrozenChar = true
		end
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.Anchored = true
		end
		if hum then hum.AutoRotate = false end
	else
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.Anchored = savedHrpAnchored
		end
		if hum then
			hum.AutoRotate = savedAutoRotate
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
		hasFrozenChar = false
	end
end

local function clearConns()
	for k, c in pairs(conns) do
		c:Disconnect()
		conns[k] = nil
	end
end

local function restoreNormalCamera()
	local cam = Workspace.CurrentCamera
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
	unlockMouse()
	if cam then
		cam.CameraType = (savedCameraType == Enum.CameraType.Scriptable) and Enum.CameraType.Custom or savedCameraType
		if hum then cam.CameraSubject = hum end
	end
end

local function getHoverTarget()
	local cam = Workspace.CurrentCamera
	local mouse = LocalPlayer:GetMouse()
	if not cam or not mouse then return nil end
	local unitRay = cam:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if LocalPlayer.Character then params.FilterDescendantsInstances = { LocalPlayer.Character } end
	local res = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 1500, params)
	return res and res.Instance or nil
end

local function setFreecam(enabled)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if enabled then
		if freecamEnabled then return end
		freecamEnabled = true
		windowFocused = true
		savedCameraType = cam.CameraType
		cam.CameraType = Enum.CameraType.Scriptable
		local cf = cam.CFrame
		camPos = cf.Position
		local _, yRot, xRot = cf:ToEulerAnglesYXZ()
		camYaw, camPitch = math.deg(yRot), math.deg(xRot)
		freezeCharacter(true)
		clearConns()

		conns.focusLost = UserInputService.WindowFocusReleased:Connect(function() windowFocused = false; unlockMouse() end)
		conns.focusGain = UserInputService.WindowFocused:Connect(function() windowFocused = true; unlockMouse() end)
		conns.began = UserInputService.InputBegan:Connect(function(input, processed)
			if freecamEnabled and windowFocused and input.UserInputType == Enum.UserInputType.MouseButton2 and not processed then
				rightDragging = true
			end
		end)
		conns.ended = UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then unlockMouse() end
		end)
		conns.changed = UserInputService.InputChanged:Connect(function(input)
			if freecamEnabled and windowFocused and rightDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
				camYaw -= input.Delta.X * freecamSensitivity
				camPitch = math.clamp(camPitch - input.Delta.Y * freecamSensitivity, -85, 85)
			end
		end)
		conns.render = RunService.RenderStepped:Connect(function(dt)
			if not freecamEnabled or not windowFocused then unlockMouse(); return end
			local currentCam = Workspace.CurrentCamera
			if not currentCam then return end
			if currentCam.CameraType ~= Enum.CameraType.Scriptable then currentCam.CameraType = Enum.CameraType.Scriptable end

			local rotCF = CFrame.fromEulerAnglesYXZ(math.rad(camPitch), math.rad(camYaw), 0)
			local moveVec = Vector3.zero
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveVec += rotCF.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveVec -= rotCF.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveVec += rotCF.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveVec -= rotCF.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveVec += Vector3.yAxis end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveVec -= Vector3.yAxis end
			if moveVec.Magnitude > 0 then moveVec = moveVec.Unit end

			local mult = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 2.2 or 1.0
			camPos += moveVec * (freecamSpeed * mult) * dt
			currentCam.CFrame = CFrame.new(camPos) * rotCF

			local hitPart = getHoverTarget()
			lastHoveredInstance = hitPart
			setText(hoverLabel, "Hover: " .. (hitPart and hitPart:GetFullName() or "none"))
		end)
		setText(buildStatusLabel, "Build Mode: ON (Char Frozen)")
		setText(buildToggleBtn, "Disable Build Mode")
	else
		freecamEnabled = false
		clearConns()
		freezeCharacter(false)
		restoreNormalCamera()
		task.defer(restoreNormalCamera)
		setText(hoverLabel, "Hover: idle")
		setText(buildStatusLabel, "Build Mode: OFF (Char Free)")
		setText(buildToggleBtn, "Enable Build Mode")
	end
end

-- GUI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ProjectInterceptGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 340, 0, 375)
mainFrame.Position = UDim2.new(0.5, -170, 0.5, -187)
mainFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 8)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 34)
topBar.BackgroundColor3 = Color3.fromRGB(32, 35, 44)
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -40, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 14
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextColor3 = Color3.fromRGB(240, 242, 248)
titleLabel.Parent = topBar
setText(titleLabel, "Project Intercept v1")

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 34, 1, 0)
closeBtn.Position = UDim2.new(1, -34, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Color3.fromRGB(220, 110, 110)
closeBtn.Parent = topBar
setText(closeBtn, "X")
closeBtn.MouseButton1Click:Connect(function()
	setFreecam(false)
	screenGui:Destroy()
end)

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -16, 0, 28)
tabBar.Position = UDim2.new(0, 8, 0, 42)
tabBar.BackgroundColor3 = Color3.fromRGB(28, 31, 39)
tabBar.BorderSizePixel = 0
tabBar.Parent = mainFrame

local function makeTabButton(text, xOffset)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 104, 1, 0)
	btn.Position = UDim2.new(0, xOffset, 0, 0)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 12
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Parent = tabBar
	setText(btn, text)
	return btn
end

local mainTabBtn = makeTabButton("Main", 0)
local tpTabBtn = makeTabButton("Teleports", 108)
local buildTabBtn = makeTabButton("Build", 216)

local mainTabPage = Instance.new("Frame")
mainTabPage.Size = UDim2.new(1, -16, 1, -84)
mainTabPage.Position = UDim2.new(0, 8, 0, 76)
mainTabPage.BackgroundTransparency = 1
mainTabPage.Parent = mainFrame

local tpTabPage = Instance.new("ScrollingFrame")
tpTabPage.Size = UDim2.new(1, -16, 1, -84)
tpTabPage.Position = UDim2.new(0, 8, 0, 76)
tpTabPage.BackgroundTransparency = 1
tpTabPage.BorderSizePixel = 0
tpTabPage.ScrollBarThickness = 4
tpTabPage.CanvasSize = UDim2.new(0, 0, 0, 320)
tpTabPage.Visible = false
tpTabPage.Parent = mainFrame

local buildTabPage = Instance.new("Frame")
buildTabPage.Size = UDim2.new(1, -16, 1, -84)
buildTabPage.Position = UDim2.new(0, 8, 0, 76)
buildTabPage.BackgroundTransparency = 1
buildTabPage.Visible = false
buildTabPage.Parent = mainFrame

local function setActiveTab(tab)
	mainTabPage.Visible = (tab == "Main")
	tpTabPage.Visible = (tab == "Teleports")
	buildTabPage.Visible = (tab == "Build")
	mainTabBtn.BackgroundColor3 = (tab == "Main") and Color3.fromRGB(58, 92, 168) or Color3.fromRGB(40, 44, 56)
	tpTabBtn.BackgroundColor3 = (tab == "Teleports") and Color3.fromRGB(58, 92, 168) or Color3.fromRGB(40, 44, 56)
	buildTabBtn.BackgroundColor3 = (tab == "Build") and Color3.fromRGB(58, 92, 168) or Color3.fromRGB(40, 44, 56)
end
setActiveTab("Main")
mainTabBtn.MouseButton1Click:Connect(function() setActiveTab("Main") end)
tpTabBtn.MouseButton1Click:Connect(function() setActiveTab("Teleports") end)
buildTabBtn.MouseButton1Click:Connect(function() setActiveTab("Build") end)

local function makeButton(parent, text, x, y, w, h, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, w, 0, h)
	btn.Position = UDim2.new(0, x, 0, y)
	btn.BackgroundColor3 = color
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Parent = parent
	setText(btn, text)
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	return btn
end

-- Main Tab
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, 0, 0, 20)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextColor3 = Color3.fromRGB(200, 210, 225)
statusLabel.Parent = mainTabPage

statusResultLabel = Instance.new("TextLabel")
statusResultLabel.Size = UDim2.new(1, 0, 0, 20)
statusResultLabel.Position = UDim2.new(0, 0, 0, 20)
statusResultLabel.BackgroundTransparency = 1
statusResultLabel.Font = Enum.Font.Gotham
statusResultLabel.TextSize = 11
statusResultLabel.TextXAlignment = Enum.TextXAlignment.Left
statusResultLabel.TextColor3 = Color3.fromRGB(150, 195, 255)
statusResultLabel.Parent = mainTabPage
setText(statusResultLabel, "Rocket Factory v1: ready")

local rocketInput = Instance.new("TextBox")
rocketInput.Size = UDim2.new(0, 224, 0, 34)
rocketInput.Position = UDim2.new(0, 0, 0, 48)
rocketInput.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
rocketInput.BorderSizePixel = 0
rocketInput.Font = Enum.Font.Gotham
rocketInput.TextSize = 12
rocketInput.TextColor3 = Color3.fromRGB(240, 242, 248)
rocketInput.Parent = mainTabPage
setText(rocketInput, "Hydra70")
Instance.new("UICorner", rocketInput).CornerRadius = UDim.new(0, 6)

local burstCountInput = Instance.new("TextBox")
burstCountInput.Size = UDim2.new(0, 84, 0, 34)
burstCountInput.Position = UDim2.new(0, 232, 0, 48)
burstCountInput.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
burstCountInput.BorderSizePixel = 0
burstCountInput.Font = Enum.Font.GothamBold
burstCountInput.TextSize = 12
burstCountInput.TextColor3 = Color3.fromRGB(165, 215, 185)
burstCountInput.Parent = mainTabPage
setText(burstCountInput, "3")
Instance.new("UICorner", burstCountInput).CornerRadius = UDim.new(0, 6)

local craftOneBtn = makeButton(mainTabPage, "Craft Rocket (x1)", 0, 90, 154, 36, Color3.fromRGB(46, 125, 92))
local craftBurstBtn = makeButton(mainTabPage, "Craft Burst (xN)", 162, 90, 154, 36, Color3.fromRGB(158, 78, 46))
craftOneBtn.MouseButton1Click:Connect(function() craftRocket(rocketInput.Text, 1) end)
craftBurstBtn.MouseButton1Click:Connect(function()
	craftRocket(rocketInput.Text, tonumber(burstCountInput.Text) or 3)
end)

local presets = { "Hydra70", "Grad", "Fajr5" }
for i, name in ipairs(presets) do
	local btn = makeButton(mainTabPage, name, (i - 1) * 108, 136, 100, 30, Color3.fromRGB(52, 58, 74))
	btn.MouseButton1Click:Connect(function()
		setText(rocketInput, name)
		setText(statusResultLabel, "Selected: " .. name)
	end)
end

local probeBtn = makeButton(mainTabPage, "Probe Factory Doors", 0, 176, 316, 34, Color3.fromRGB(72, 62, 118))
probeBtn.MouseButton1Click:Connect(function() probeFactoryPrompts(getTargetBase()) end)

-- Teleports Tab
local baseNames = { "Base1", "Base2", "Base3", "Base4", "Base5", "Base6" }
local distRows = {}
for i, baseName in ipairs(baseNames) do
	local y = (i - 1) * 46
	local btn = makeButton(tpTabPage, "Travel -> " .. baseName, 0, y, 220, 36, Color3.fromRGB(42, 50, 68))
	local dLbl = Instance.new("TextLabel")
	dLbl.Size = UDim2.new(0, 92, 0, 36)
	dLbl.Position = UDim2.new(0, 226, 0, y)
	dLbl.BackgroundTransparency = 1
	dLbl.Font = Enum.Font.Gotham
	dLbl.TextSize = 11
	dLbl.TextXAlignment = Enum.TextXAlignment.Left
	dLbl.TextColor3 = Color3.fromRGB(190, 200, 215)
	dLbl.Parent = tpTabPage
	setText(dLbl, "-- studs")
	table.insert(distRows, { name = baseName, label = dLbl })
	btn.MouseButton1Click:Connect(function()
		lwFire(HeliRemote, "Travel", baseName)
		setText(statusResultLabel, "Travel -> " .. baseName)
	end)
end

-- Build Tab
buildStatusLabel = Instance.new("TextLabel")
buildStatusLabel.Size = UDim2.new(1, 0, 0, 22)
buildStatusLabel.BackgroundTransparency = 1
buildStatusLabel.Font = Enum.Font.GothamSemibold
buildStatusLabel.TextSize = 12
buildStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
buildStatusLabel.TextColor3 = Color3.fromRGB(205, 220, 240)
buildStatusLabel.Parent = buildTabPage
setText(buildStatusLabel, "Build Mode: OFF (Char Free)")

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, 0, 0, 20)
speedLabel.Position = UDim2.new(0, 0, 0, 24)
speedLabel.BackgroundTransparency = 1
speedLabel.Font = Enum.Font.Gotham
speedLabel.TextSize = 11
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.TextColor3 = Color3.fromRGB(150, 195, 255)
speedLabel.Parent = buildTabPage
setText(speedLabel, "Cam Speed: 65 (Hold RMB to look)")

buildToggleBtn = makeButton(buildTabPage, "Enable Build Mode", 0, 50, 316, 36, Color3.fromRGB(46, 125, 92))
buildToggleBtn.MouseButton1Click:Connect(function() setFreecam(not freecamEnabled) end)

local scanPickBtn = makeButton(buildTabPage, "Scan Drills (500st)", 0, 94, 154, 32, Color3.fromRGB(52, 58, 74))
local pickAllBtn = makeButton(buildTabPage, "Pick Up Drills (500st)", 162, 94, 154, 32, Color3.fromRGB(158, 78, 46))
scanPickBtn.MouseButton1Click:Connect(function()
	local list = collectNearbyDrills(500, getTargetBase())
	setText(statusResultLabel, string.format("Scan: %d drills (500st)", #list))
end)
pickAllBtn.MouseButton1Click:Connect(function()
	local list = collectNearbyDrills(500, getTargetBase())
	table.clear(savedLayoutSnapshot)
	local picked = 0
	for _, entry in ipairs(list) do
		table.insert(savedLayoutSnapshot, { name = entry.name, offset = entry.offset, pos = entry.pos })
		if fireOilCommand("PickUp", entry.instance) then picked += 1 end
		task.wait(0.08)
	end
	setText(statusResultLabel, string.format("Picked %d/%d", picked, #list))
end)

local itemInput = Instance.new("TextBox")
itemInput.Size = UDim2.new(0, 154, 0, 32)
itemInput.Position = UDim2.new(0, 0, 0, 134)
itemInput.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
itemInput.BorderSizePixel = 0
itemInput.Font = Enum.Font.Gotham
itemInput.TextSize = 11
itemInput.TextColor3 = Color3.fromRGB(240, 242, 248)
itemInput.Parent = buildTabPage
setText(itemInput, "PhalanxCIWS")
Instance.new("UICorner", itemInput).CornerRadius = UDim.new(0, 6)

local beginPlaceBtn = makeButton(buildTabPage, "BeginInventoryPlacement", 162, 134, 154, 32, Color3.fromRGB(68, 108, 168))
beginPlaceBtn.MouseButton1Click:Connect(function()
	local itemName = itemInput.Text ~= "" and itemInput.Text or "PhalanxCIWS"
	if fireOilCommand("BeginInventoryPlacement", itemName) then
		local bp = getBaseplate(getTargetBase())
		local hoverPos = lastHoveredInstance and getInstancePos(lastHoveredInstance)
		if bp and hoverPos then
			local rel = bp.CFrame:PointToObjectSpace(clampToBaseplateXZ(bp, hoverPos, 2))
			setText(statusResultLabel, string.format("Prep %s @ plate(%.1f, %.1f)", itemName, rel.X, rel.Z))
		end
	end
end)

hoverLabel = Instance.new("TextLabel")
hoverLabel.Size = UDim2.new(1, 0, 0, 64)
hoverLabel.Position = UDim2.new(0, 0, 0, 178)
hoverLabel.BackgroundTransparency = 1
hoverLabel.Font = Enum.Font.Gotham
hoverLabel.TextSize = 10
hoverLabel.TextWrapped = true
hoverLabel.TextXAlignment = Enum.TextXAlignment.Left
hoverLabel.TextColor3 = Color3.fromRGB(165, 215, 185)
hoverLabel.Parent = buildTabPage
setText(hoverLabel, "Hover: idle")

task.spawn(function()
	while screenGui.Parent do
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			for _, row in ipairs(distRows) do
				local baseFolder = BasesFolder:FindFirstChild(row.name)
				local cf = baseFolder and getBaseAnchorCFrame(baseFolder)
				setText(row.label, cf and string.format("%.0f studs", (cf.Position - hrp.Position).Magnitude) or "missing")
			end
		end
		task.wait(0.5)
	end
end)

local foundBase = scanBases()
currentOwnedBase = foundBase
setText(statusLabel, "Owned Base: " .. (foundBase and foundBase.Name or "None"))
