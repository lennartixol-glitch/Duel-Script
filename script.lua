-- LUA_FORGE | OP Duel — Sticky TP + Auto Hit + Unhittable + Anti-Ragdoll + Freeze
-- Client-Side | Medium Executor Compatible | F = ON/OFF
-- ON → Teleport in den Charakter des Ziels + Freeze (eingefroren) + Auto Hit + Unhittable + Anti-Ragdoll

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

local TOGGLE_KEY = Enum.KeyCode.F
local active = false
local targetPlayer = nil
local loopThread = nil

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "OPDuelFreeze"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 210, 0, 160)
frame.Position = UDim2.new(0.5, -105, 0.1, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 26)
title.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
title.BorderSizePixel = 0
title.Text = "OP Duel — Freeze"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 13
title.Font = Enum.Font.GothamBold
title.Parent = frame
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 10)

local targetBtn = Instance.new("TextButton")
targetBtn.Size = UDim2.new(1, -20, 0, 30)
targetBtn.Position = UDim2.new(0, 10, 0, 34)
targetBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
targetBtn.BorderSizePixel = 0
targetBtn.Text = "Ziel: (keiner)"
targetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
targetBtn.TextSize = 12
targetBtn.Font = Enum.Font.GothamBold
targetBtn.Parent = frame
Instance.new("UICorner", targetBtn).CornerRadius = UDim.new(0, 6)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 34)
toggleBtn.Position = UDim2.new(0, 10, 0, 70)
toggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 60)
toggleBtn.BorderSizePixel = 0
toggleBtn.Text = "OFF"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.TextSize = 14
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.Parent = frame
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 6)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 44)
status.Position = UDim2.new(0, 10, 0, 110)
status.BackgroundTransparency = 1
status.Text = "Bereit"
status.TextColor3 = Color3.fromRGB(150, 150, 170)
status.TextSize = 10
status.Font = Enum.Font.Gotham
status.TextWrapped = true
status.Parent = frame

-- Hilfsfunktionen
local function refreshList()
    local list = {}
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then table.insert(list, p) end
    end
    return list
end

local function cycleTarget()
    local list = refreshList()
    if #list == 0 then
        targetPlayer = nil
        targetBtn.Text = "Ziel: (keiner)"
        return
    end
    local currentIdx = 0
    for i, p in ipairs(list) do
        if p == targetPlayer then currentIdx = i break end
    end
    local nextIdx = (currentIdx % #list) + 1
    targetPlayer = list[nextIdx]
    targetBtn.Text = "Ziel: " .. targetPlayer.Name
end

local function getMyRoot()
    local c = LocalPlayer.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end

local function getTargetRoot()
    if not targetPlayer then return nil end
    local c = targetPlayer.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end

local function makeUnhittable()
    local c = LocalPlayer.Character
    if not c then return end
    for _, part in pairs(c:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.CanTouch = false
            part.CanQuery = false
        end
    end
end

local function antiRagdoll()
    local c = LocalPlayer.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local st = hum:GetState()
    if st == Enum.HumanoidStateType.Physics
       or st == Enum.HumanoidStateType.FallingDown
       or st == Enum.HumanoidStateType.Ragdoll then
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    if hum.PlatformStand then hum.PlatformStand = false end
    if hum.Sit then hum.Sit = false end
end

-- NEU: Freeze (eingefroren, aber aufrecht)
local function freeze()
    local c = LocalPlayer.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    -- Bewegung komplett einfrieren
    hum.WalkSpeed = 0
    hum.JumpPower = 0
    hum.JumpHeight = 0
    hum.AutoRotate = false
    -- Aufrecht halten (nicht umkippen)
    hum.PlatformStand = false
    hum.Sit = false
    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
end

local function unfreeze()
    local c = LocalPlayer.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    hum.WalkSpeed = 16
    hum.JumpPower = 50
    hum.JumpHeight = 7.2
    hum.AutoRotate = true
    hum.PlatformStand = false
end

local function doClick()
    local mouse = LocalPlayer:GetMouse()
    if not mouse then return end
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(mouse.X, mouse.Y, 0, true, game, 1)
        VirtualInputManager:SendMouseButtonEvent(mouse.X, mouse.Y, 0, false, game, 1)
    end)
    pcall(function()
        local VU = game:GetService("VirtualUser")
        VU:Button1Down(Vector2.new(mouse.X, mouse.Y))
        VU:Button1Up(Vector2.new(mouse.X, mouse.Y))
    end)
end

-- Hauptschleife
local function loop()
    while active do
        RunService.Heartbeat:Wait()
        if not active then break end

        local myRoot = getMyRoot()
        local targetRoot = getTargetRoot()

        antiRagdoll()

        if myRoot and targetRoot then
            -- 1. Teleport in den Charakter (Position übernehmen, Rotation behalten)
            local targetPos = targetRoot.Position
            local myRotation = myRoot.CFrame - myRoot.CFrame.Position
            myRoot.CFrame = CFrame.new(targetPos) * myRotation

            -- 2. Freeze (eingefroren, aufrecht)
            freeze()

            -- 3. Unhittable
            makeUnhittable()

            -- 4. Auto Hit
            doClick()

            status.Text = "Am Ziel: " .. targetPlayer.Name .. "\nFreeze: AN"
            status.TextColor3 = Color3.fromRGB(50, 220, 120)
        else
            status.Text = "Ziel nicht verfuegbar\nFreeze: AN"
            status.TextColor3 = Color3.fromRGB(255, 80, 80)
        end
    end
end

local function start()
    if not targetPlayer then
        status.Text = "Waehle zuerst ein Ziel!"
        status.TextColor3 = Color3.fromRGB(255, 80, 80)
        return
    end
    if not targetPlayer.Character then
        status.Text = "Ziel hat keinen Character!"
        status.TextColor3 = Color3.fromRGB(255, 80, 80)
        return
    end
    active = true
    toggleBtn.Text = "ON"
    toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 180, 80)
    status.Text = "Aktiv — Teleport + Freeze"
    status.TextColor3 = Color3.fromRGB(50, 220, 120)
    loopThread = task.spawn(loop)
    print("[OPDuel] START -> " .. targetPlayer.Name .. " (TP + Hit + Unhit + AntiRag + Freeze)")
end

local function stop()
    active = false
    if loopThread then pcall(function() task.cancel(loopThread) end); loopThread = nil end
    unfreeze()
    toggleBtn.Text = "OFF"
    toggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 60)
    status.Text = "Gestoppt"
    status.TextColor3 = Color3.fromRGB(150, 150, 170)
    print("[OPDuel] STOP")
end

local function toggle()
    print("[OPDuel] Toggle, active=" .. tostring(active))
    if active then stop() else start() end
end

toggleBtn.MouseButton1Click:Connect(toggle)
targetBtn.MouseButton1Click:Connect(cycleTarget)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == TOGGLE_KEY then toggle() end
end)

cycleTarget()
print("[LUA_FORGE] OP Duel — Freeze geladen. F = ON/OFF")
