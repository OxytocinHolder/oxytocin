-- Oxytocin | Made By Oxytocin Holder
-- We Made It Easy To Read So You Can Understand

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local HS = game:GetService("HttpService")

local player = Players.LocalPlayer
local cam = workspace.CurrentCamera

local char, hrp, hum
local function refreshChar()
    char = player.Character or player.CharacterAdded:Wait()
    hrp = char:WaitForChild("HumanoidRootPart")
    hum = char:WaitForChild("Humanoid")
end
refreshChar()
player.CharacterAdded:Connect(refreshChar)

local updateActiveCheats

-- ============================================================
-- CONFIG
-- ============================================================

local cfg = {
    flyEnabled=false, flySpeed=60,
    speedEnabled=false, walkSpeed=60,
    noclipEnabled=false,
    espEnabled=false, espType="highlight", espNames=true, espHP=true,
    headlockEnabled=false,
}
local theme = Color3.fromRGB(0, 210, 90)
local accentObjs = {}

local function corner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 3)
    c.Parent = p
    return c
end

local function accent(obj, prop)
    table.insert(accentObjs, {obj=obj, prop=prop})
    obj[prop] = theme
end

local function setTheme(c)
    theme = c
    for _, a in ipairs(accentObjs) do
        pcall(function()
            TS:Create(a.obj, TweenInfo.new(0.18), {[a.prop]=c}):Play()
        end)
    end
end

local function saveConfig()
    cfg.tr, cfg.tg, cfg.tb = math.floor(theme.R*255), math.floor(theme.G*255), math.floor(theme.B*255)
    if writefile then pcall(writefile, "oxy_cfg.json", HS:JSONEncode(cfg)) end
end

local function loadConfig()
    if readfile and isfile and isfile("oxy_cfg.json") then
        pcall(function()
            local d = HS:JSONDecode(readfile("oxy_cfg.json"))
            for k, v in pairs(d) do cfg[k] = v end
            if cfg.tr then theme = Color3.fromRGB(cfg.tr, cfg.tg, cfg.tb) end
        end)
    end
end
loadConfig()

-- ============================================================
-- CHEATS
-- ============================================================
local conns = {}

-- FLY
local function startFly()
    cfg.flyEnabled = true
    hum.PlatformStand = true

    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bv.Velocity = Vector3.zero
    bv.Name = "OxyFlyV"
    bv.Parent = hrp

    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    bg.P = 9e3
    bg.D = 500
    bg.Name = "OxyFlyG"
    bg.Parent = hrp

    conns.fly = RS.Heartbeat:Connect(function()
        if not cfg.flyEnabled then return end
        local cf = cam.CFrame
        local v = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then v += cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then v -= cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then v -= cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then v += cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then v += Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then v -= Vector3.new(0, 1, 0) end
        bv.Velocity = (v.Magnitude > 0) and (v.Unit * cfg.flySpeed) or Vector3.zero
        bg.CFrame = cf
        -- Built-in noclip while flying
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
end

local function stopFly()
    cfg.flyEnabled = false
    hum.PlatformStand = false
    if conns.fly then conns.fly:Disconnect(); conns.fly = nil end
    if hrp:FindFirstChild("OxyFlyV") then hrp.OxyFlyV:Destroy() end
    if hrp:FindFirstChild("OxyFlyG") then hrp.OxyFlyG:Destroy() end
    if not cfg.noclipEnabled then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = true end
        end
    end
end

-- SPEEDHACK
local function startSpeed() cfg.speedEnabled=true; hum.WalkSpeed=cfg.walkSpeed end
local function stopSpeed() cfg.speedEnabled=false; hum.WalkSpeed=16 end

-- NOCLIP 
local function startNoclip()
    cfg.noclipEnabled = true
    conns.noclip = RS.Stepped:Connect(function()
        if not cfg.noclipEnabled then return end
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
end
local function stopNoclip()
    cfg.noclipEnabled = false
    if conns.noclip then conns.noclip:Disconnect(); conns.noclip = nil end
    if not cfg.flyEnabled then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = true end
        end
    end
end

-- HEADLOCK (broken)
local function startHeadlock()
    cfg.headlockEnabled = true
    cam.CameraType = Enum.CameraType.Scriptable
    conns.headlock = RS.RenderStepped:Connect(function()
        if not cfg.headlockEnabled then return end
        local best, bestDist = nil, math.huge
        local center = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local head = p.Character:FindFirstChild("Head")
                if head then
                    local sp, vis = cam:WorldToScreenPoint(head.Position)
                    if vis then
                        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                        if d < bestDist then best=head; bestDist=d end
                    end
                end
            end
        end
        if best then
            cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, best.Position), 0.45)
        end
    end)
end
local function stopHeadlock()
    cfg.headlockEnabled = false
    if conns.headlock then conns.headlock:Disconnect(); conns.headlock=nil end
    cam.CameraType = Enum.CameraType.Custom
end

-- ESP
local espObjs = {}
local function clearESP()
    for _, list in pairs(espObjs) do
        for _, o in ipairs(list) do pcall(function() o:Destroy() end) end
    end
    espObjs = {}
end

local function buildESP(p)
    if p == player or not p.Character then return end
    local c = p.Character
    local list = {}

    if cfg.espType == "highlight" then
        local h = Instance.new("Highlight")
        h.FillColor = Color3.fromRGB(185, 28, 28)
        h.OutlineColor = theme
        h.FillTransparency = 0.55
        h.Parent = c
        table.insert(list, h)
    else
        local root = c:FindFirstChild("HumanoidRootPart")
        if root then
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.new(0, 52, 0, 88)
            bb.AlwaysOnTop = true
            bb.StudsOffsetWorldSpace = Vector3.new(0, 0.5, 0)
            bb.Adornee = root
            bb.Parent = workspace
            local box = Instance.new("Frame")
            box.Size = UDim2.new(1, 0, 1, 0)
            box.BackgroundTransparency = 1
            box.Parent = bb
            local stroke = Instance.new("UIStroke")
            stroke.Color = theme
            stroke.Thickness = 1.5
            stroke.Parent = box
            table.insert(list, bb)
        end
    end

    if cfg.espNames then
        local head = c:FindFirstChild("Head")
        if head then
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.new(0, 130, 0, 16)
            bb.StudsOffset = Vector3.new(0, 3.4, 0)
            bb.AlwaysOnTop = true
            bb.Adornee = head
            bb.Parent = workspace
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1,0,1,0)
            lbl.BackgroundTransparency = 1
            lbl.Text = p.Name
            lbl.TextColor3 = theme
            lbl.TextSize = 11
            lbl.Font = Enum.Font.GothamBold
            lbl.Parent = bb
            table.insert(list, bb)
        end
    end

    if cfg.espHP then
        local head = c:FindFirstChild("Head")
        local h2 = c:FindFirstChildOfClass("Humanoid")
        if head and h2 then
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.new(0, 130, 0, 14)
            bb.StudsOffset = Vector3.new(0, 2.1, 0)
            bb.AlwaysOnTop = true
            bb.Adornee = head
            bb.Parent = workspace
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1,0,1,0)
            lbl.BackgroundTransparency = 1
            lbl.TextColor3 = Color3.fromRGB(85, 255, 110)
            lbl.TextSize = 9
            lbl.Font = Enum.Font.Gotham
            lbl.Text = math.floor(h2.Health).." HP"
            lbl.Parent = bb
            local hc
            hc = RS.Heartbeat:Connect(function()
                if not cfg.espEnabled or not h2.Parent then hc:Disconnect(); return end
                lbl.Text = math.floor(h2.Health).." HP"
            end)
            table.insert(list, bb)
        end
    end

    espObjs[p.Name] = list
end

local function startESP()
    cfg.espEnabled = true; clearESP()
    for _, p in ipairs(Players:GetPlayers()) do buildESP(p) end
    if conns.espJoin then conns.espJoin:Disconnect() end
    conns.espJoin = Players.PlayerAdded:Connect(function(p)
        p.CharacterAdded:Connect(function()
            task.wait(1)
            if cfg.espEnabled then buildESP(p) end
        end)
    end)
end
local function stopESP()
    cfg.espEnabled = false; clearESP()
    if conns.espJoin then conns.espJoin:Disconnect(); conns.espJoin=nil end
end
local function refreshESP() if cfg.espEnabled then startESP() end end

-- ============================================================
-- GUI
-- ============================================================
local sg = Instance.new("ScreenGui")
sg.Name = "OxytocinGui"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = (gethui and gethui()) or game:GetService("CoreGui")

-- LOADING FRAME (hidden until 5 is pressed)
local lf = Instance.new("Frame")
lf.Size = UDim2.new(0, 240, 0, 84)
lf.Position = UDim2.new(0.5, -120, 0.5, -42)
lf.BackgroundColor3 = Color3.fromRGB(11, 11, 16)
lf.BorderSizePixel = 0
lf.Visible = false
lf.Parent = sg
corner(lf, 3)

local ltop = Instance.new("Frame")
ltop.Size = UDim2.new(1,0,0,2)
ltop.BorderSizePixel = 0
ltop.Parent = lf
accent(ltop, "BackgroundColor3")

local ltitle = Instance.new("TextLabel")
ltitle.Size = UDim2.new(1,0,0,44)
ltitle.Position = UDim2.new(0,0,0,8)
ltitle.BackgroundTransparency = 1
ltitle.Text = "oxytocin"
ltitle.TextSize = 24
ltitle.Font = Enum.Font.GothamBold
ltitle.Parent = lf
accent(ltitle, "TextColor3")

local ldot = Instance.new("TextLabel")
ldot.Size = UDim2.new(1,0,0,16)
ldot.Position = UDim2.new(0,0,0,62)
ldot.BackgroundTransparency = 1
ldot.Text = "loading."
ldot.TextColor3 = Color3.fromRGB(72, 72, 90)
ldot.TextSize = 10
ldot.Font = Enum.Font.Gotham
ldot.Parent = lf

-- ACTIVE CHEATS PANEL
local acp = Instance.new("Frame")
acp.Size = UDim2.new(0, 136, 0, 24)
acp.Position = UDim2.new(0, 8, 0.5, -12)
acp.BackgroundColor3 = Color3.fromRGB(11, 11, 16)
acp.BorderSizePixel = 0
acp.Visible = false
acp.Parent = sg
corner(acp, 2)

local acbar = Instance.new("Frame")
acbar.Size = UDim2.new(0, 2, 1, -8)
acbar.Position = UDim2.new(0, 0, 0, 4)
acbar.BorderSizePixel = 0
acbar.Parent = acp
accent(acbar, "BackgroundColor3")

local actitle = Instance.new("TextLabel")
actitle.Size = UDim2.new(1,-6,0,14)
actitle.Position = UDim2.new(0, 6, 0, 3)
actitle.BackgroundTransparency = 1
actitle.Text = "Active Cheats"
actitle.TextSize = 9
actitle.Font = Enum.Font.GothamBold
actitle.TextXAlignment = Enum.TextXAlignment.Left
actitle.Parent = acp
accent(actitle, "TextColor3")

local aclist = Instance.new("Frame")
aclist.Size = UDim2.new(1,-8,0,0)
aclist.Position = UDim2.new(0, 6, 0, 18)
aclist.BackgroundTransparency = 1
aclist.AutomaticSize = Enum.AutomaticSize.Y
aclist.Parent = acp

local acll = Instance.new("UIListLayout")
acll.Padding = UDim.new(0, 1)
acll.Parent = aclist

-- MAIN FRAME
local mf = Instance.new("Frame")
mf.Size = UDim2.new(0, 400, 0, 310)
mf.Position = UDim2.new(0.5, -200, 0.5, -155)
mf.BackgroundColor3 = Color3.fromRGB(11, 11, 16)
mf.BorderSizePixel = 0
mf.Visible = false
mf.Parent = sg
corner(mf, 3)

-- Top bar
local topbar = Instance.new("Frame")
topbar.Size = UDim2.new(1,0,0,28)
topbar.BackgroundColor3 = Color3.fromRGB(15, 15, 21)
topbar.BorderSizePixel = 0
topbar.Parent = mf
corner(topbar, 3)

local acline = Instance.new("Frame")
acline.Size = UDim2.new(1,0,0,2)
acline.Position = UDim2.new(0,0,0,28)
acline.BorderSizePixel = 0
acline.Parent = mf
accent(acline, "BackgroundColor3")

local uititle = Instance.new("TextLabel")
uititle.Size = UDim2.new(0.5,0,1,0)
uititle.Position = UDim2.new(0,10,0,0)
uititle.BackgroundTransparency = 1
uititle.Text = "oxytocin"
uititle.TextSize = 12
uititle.Font = Enum.Font.GothamBold
uititle.TextXAlignment = Enum.TextXAlignment.Left
uititle.Parent = topbar
accent(uititle, "TextColor3")

local kbhint = Instance.new("TextLabel")
kbhint.Size = UDim2.new(0,55,1,0)
kbhint.Position = UDim2.new(1,-88,0,0)
kbhint.BackgroundTransparency = 1
kbhint.Text = "[5] toggle"
kbhint.TextColor3 = Color3.fromRGB(45,45,60)
kbhint.TextSize = 8
kbhint.Font = Enum.Font.Gotham
kbhint.Parent = topbar

local xbtn = Instance.new("TextButton")
xbtn.Size = UDim2.new(0,20,0,14)
xbtn.Position = UDim2.new(1,-26,0.5,-7)
xbtn.BackgroundColor3 = Color3.fromRGB(140,30,30)
xbtn.Text = "x"
xbtn.TextColor3 = Color3.fromRGB(255,255,255)
xbtn.TextSize = 9
xbtn.Font = Enum.Font.GothamBold
xbtn.BorderSizePixel = 0
xbtn.AutoButtonColor = false
xbtn.Parent = topbar
corner(xbtn, 2)
xbtn.MouseButton1Click:Connect(function() mf.Visible=false end)

-- Sidebar
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 78, 1, -30)
sidebar.Position = UDim2.new(0,0,0,30)
sidebar.BackgroundColor3 = Color3.fromRGB(13,13,20)
sidebar.BorderSizePixel = 0
sidebar.Parent = mf

local sdiv = Instance.new("Frame")
sdiv.Size = UDim2.new(0,1,1,0)
sdiv.Position = UDim2.new(1,0,0,0)
sdiv.BackgroundColor3 = Color3.fromRGB(24,24,34)
sdiv.BorderSizePixel = 0
sdiv.Parent = sidebar

-- Content area
local ca = Instance.new("Frame")
ca.Size = UDim2.new(1,-80,1,-30)
ca.Position = UDim2.new(0,80,0,30)
ca.BackgroundTransparency = 1
ca.ClipsDescendants = true
ca.Parent = mf

-- ============================================================
-- TAB SYSTEM
-- ============================================================
local tabList = {}
local tabY = 6

local function addTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1,-4,0,24)
    btn.Position = UDim2.new(0,2,0,tabY)
    btn.BackgroundColor3 = Color3.fromRGB(13,13,20)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(90,90,110)
    btn.TextSize = 10
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Parent = sidebar
    corner(btn, 2)
    tabY += 28

    local ind = Instance.new("Frame")
    ind.Size = UDim2.new(0,2,0.45,0)
    ind.Position = UDim2.new(0,0,0.27,0)
    ind.BorderSizePixel = 0
    ind.Visible = false
    ind.Parent = btn
    accent(ind, "BackgroundColor3")

    local pg = Instance.new("ScrollingFrame")
    pg.Size = UDim2.new(1,0,1,0)
    pg.BackgroundTransparency = 1
    pg.BorderSizePixel = 0
    pg.ScrollBarThickness = 2
    pg.CanvasSize = UDim2.new(0,0,0,0)
    pg.AutomaticCanvasSize = Enum.AutomaticSize.Y
    pg.Visible = false
    pg.Parent = ca
    accent(pg, "ScrollBarImageColor3")

    local ul = Instance.new("UIListLayout")
    ul.Padding = UDim.new(0,4)
    ul.Parent = pg

    local up = Instance.new("UIPadding")
    up.PaddingTop = UDim.new(0,6)
    up.PaddingLeft = UDim.new(0,6)
    up.PaddingRight = UDim.new(0,7)
    up.Parent = pg

    tabList[name] = {btn=btn, pg=pg, ind=ind}

    btn.MouseButton1Click:Connect(function()
        for n, t in pairs(tabList) do
            local a = (n == name)
            t.pg.Visible = a
            t.ind.Visible = a
            t.btn.TextColor3 = a and Color3.fromRGB(208,208,220) or Color3.fromRGB(90,90,110)
            t.btn.BackgroundColor3 = a and Color3.fromRGB(17,17,25) or Color3.fromRGB(13,13,20)
        end
    end)

    return pg
end

local function activateTab(name)
    for n, t in pairs(tabList) do
        local a = (n == name)
        t.pg.Visible = a
        t.ind.Visible = a
        t.btn.TextColor3 = a and Color3.fromRGB(208,208,220) or Color3.fromRGB(90,90,110)
        t.btn.BackgroundColor3 = a and Color3.fromRGB(17,17,25) or Color3.fromRGB(13,13,20)
    end
end

-- ============================================================
-- UI COMPONENTS
-- ============================================================
local function sec(parent, text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1,0,0,12)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextSize = 8
    l.Font = Enum.Font.GothamBold
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextColor3 = Color3.fromRGB(58,58,75)
    l.Parent = parent
end

local function toggle(parent, label, initOn, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,26)
    row.BackgroundColor3 = Color3.fromRGB(17,17,25)
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 2)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.65,0,1,0)
    lbl.Position = UDim2.new(0,8,0,0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(170,170,188)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0,36,0,14)
    btn.Position = UDim2.new(1,-42,0.5,-7)
    btn.BackgroundColor3 = Color3.fromRGB(26,26,36)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.BorderSizePixel = 0
    btn.Parent = row
    corner(btn, 2)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0,10,0,10)
    dot.BorderSizePixel = 0
    dot.BackgroundColor3 = Color3.fromRGB(65,65,82)
    dot.Parent = btn
    corner(dot, 2)

    local on = initOn
    local function vis()
        dot.Position = on and UDim2.new(0,23,0.5,-5) or UDim2.new(0,3,0.5,-5)
        dot.BackgroundColor3 = on and Color3.fromRGB(255,255,255) or Color3.fromRGB(65,65,82)
        btn.BackgroundColor3 = on and theme or Color3.fromRGB(26,26,36)
    end
    vis()

    btn.MouseButton1Click:Connect(function()
        on = not on; vis(); cb(on)
    end)
    return row
end

local function slider(parent, label, mn, mx, def, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,40)
    row.BackgroundColor3 = Color3.fromRGB(17,17,25)
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 2)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.6,0,0,16)
    lbl.Position = UDim2.new(0,8,0,4)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(148,148,166)
    lbl.TextSize = 10
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local vallbl = Instance.new("TextLabel")
    vallbl.Size = UDim2.new(0.35,0,0,16)
    vallbl.Position = UDim2.new(0.63,0,0,4)
    vallbl.BackgroundTransparency = 1
    vallbl.Text = tostring(def)
    vallbl.TextSize = 10
    vallbl.Font = Enum.Font.GothamBold
    vallbl.TextXAlignment = Enum.TextXAlignment.Right
    vallbl.Parent = row
    accent(vallbl, "TextColor3")

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1,-16,0,3)
    track.Position = UDim2.new(0,8,0,28)
    track.BackgroundColor3 = Color3.fromRGB(26,26,36)
    track.BorderSizePixel = 0
    track.Parent = row
    corner(track, 2)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((def-mn)/(mx-mn),0,1,0)
    fill.BorderSizePixel = 0
    fill.Parent = track
    corner(fill, 2)
    accent(fill, "BackgroundColor3")

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0,9,0,9)
    knob.Position = UDim2.new((def-mn)/(mx-mn),-4,0.5,-4)
    knob.BackgroundColor3 = Color3.fromRGB(235,235,235)
    knob.BorderSizePixel = 0
    knob.ZIndex = 3
    knob.Parent = track
    corner(knob, 2)

    local dragging = false
    local function upd(x)
        local t = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local v = math.floor(mn + t*(mx-mn))
        fill.Size = UDim2.new(t,0,1,0)
        knob.Position = UDim2.new(t,-4,0.5,-4)
        vallbl.Text = tostring(v)
        cb(v)
    end

    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; upd(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then upd(i.Position.X) end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
end

local function picker(parent, label, opts, def, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1,0,0,46)
    row.BackgroundColor3 = Color3.fromRGB(17,17,25)
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 2)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1,-10,0,16)
    lbl.Position = UDim2.new(0,8,0,4)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(148,148,166)
    lbl.TextSize = 10
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local bmap = {}; local ox = 8
    for _, opt in ipairs(opts) do
        local ob = Instance.new("TextButton")
        ob.Size = UDim2.new(0,60,0,18)
        ob.Position = UDim2.new(0,ox,0,25)
        ob.BackgroundColor3 = (opt==def) and theme or Color3.fromRGB(26,26,36)
        ob.Text = opt
        ob.TextSize = 9
        ob.Font = Enum.Font.GothamBold
        ob.TextColor3 = (opt==def) and Color3.fromRGB(0,0,0) or Color3.fromRGB(125,125,144)
        ob.AutoButtonColor = false
        ob.BorderSizePixel = 0
        ob.Parent = row
        corner(ob, 2)
        bmap[opt] = ob; ox += 64
        ob.MouseButton1Click:Connect(function()
            for n, b in pairs(bmap) do
                b.BackgroundColor3 = (n==opt) and theme or Color3.fromRGB(26,26,36)
                b.TextColor3 = (n==opt) and Color3.fromRGB(0,0,0) or Color3.fromRGB(125,125,144)
            end
            cb(opt)
        end)
    end
end

-- ============================================================
-- BUILD PAGES
-- ============================================================
local mainPg = addTab("Main")
local settingsPg = addTab("Settings")

-- MAIN PAGE
sec(mainPg, "MOVEMENT")

toggle(mainPg, "Fly", cfg.flyEnabled, function(on)
    if on then startFly() else stopFly() end
    updateActiveCheats(); saveConfig()
end)

slider(mainPg, "Fly Speed", 10, 250, cfg.flySpeed, function(v)
    cfg.flySpeed = v; saveConfig()
end)

toggle(mainPg, "Speedhack", cfg.speedEnabled, function(on)
    if on then startSpeed() else stopSpeed() end
    updateActiveCheats(); saveConfig()
end)

slider(mainPg, "Walk Speed", 16, 250, cfg.walkSpeed, function(v)
    cfg.walkSpeed = v
    if cfg.speedEnabled then hum.WalkSpeed = v end
    saveConfig()
end)

toggle(mainPg, "Noclip", cfg.noclipEnabled, function(on)
    if on then startNoclip() else stopNoclip() end
    updateActiveCheats(); saveConfig()
end)

sec(mainPg, "VISUALS")

toggle(mainPg, "ESP", cfg.espEnabled, function(on)
    if on then startESP() else stopESP() end
    updateActiveCheats(); saveConfig()
end)

picker(mainPg, "ESP Type", {"square","highlight"}, cfg.espType, function(v)
    cfg.espType = v; refreshESP(); saveConfig()
end)

toggle(mainPg, "ESP Names", cfg.espNames, function(on)
    cfg.espNames = on; refreshESP(); saveConfig()
end)

toggle(mainPg, "ESP HP", cfg.espHP, function(on)
    cfg.espHP = on; refreshESP(); saveConfig()
end)

sec(mainPg, "COMBAT")

toggle(mainPg, "Headlock", cfg.headlockEnabled, function(on)
    if on then startHeadlock() else stopHeadlock() end
    updateActiveCheats(); saveConfig()
end)

-- SETTINGS PAGE
sec(settingsPg, "THEME COLOR")

local tcf = Instance.new("Frame")
tcf.Size = UDim2.new(1,0,0,36)
tcf.BackgroundColor3 = Color3.fromRGB(17,17,25)
tcf.BorderSizePixel = 0
tcf.Parent = settingsPg
corner(tcf, 2)

local themeColors = {
    {Color3.fromRGB(0,210,90), "Green"},
    {Color3.fromRGB(50,140,255), "Blue"},
    {Color3.fromRGB(255,140,0), "Orange"},
    {Color3.fromRGB(220,50,50), "Red"},
}
local tx = 10
for _, t in ipairs(themeColors) do
    local db = Instance.new("TextButton")
    db.Size = UDim2.new(0,22,0,22)
    db.Position = UDim2.new(0,tx,0.5,-11)
    db.BackgroundColor3 = t[1]
    db.Text = ""
    db.AutoButtonColor = false
    db.BorderSizePixel = 0
    db.Parent = tcf
    corner(db, 2)
    local col = t[1]
    db.MouseButton1Click:Connect(function() setTheme(col); saveConfig() end)
    local tini = Instance.new("TextLabel")
    tini.Size = UDim2.new(0,22,0,10)
    tini.Position = UDim2.new(0,tx,1,-10)
    tini.BackgroundTransparency = 1
    tini.Text = t[2]:sub(1,1)
    tini.TextColor3 = Color3.fromRGB(55,55,72)
    tini.TextSize = 7
    tini.Font = Enum.Font.GothamBold
    tini.Parent = tcf
    tx += 30
end

sec(settingsPg, "AUTO CONFIG")

local acRow = Instance.new("Frame")
acRow.Size = UDim2.new(1,0,0,26)
acRow.BackgroundColor3 = Color3.fromRGB(17,17,25)
acRow.BorderSizePixel = 0
acRow.Parent = settingsPg
corner(acRow, 2)

local acLbl = Instance.new("TextLabel")
acLbl.Size = UDim2.new(0.58,0,1,0)
acLbl.Position = UDim2.new(0,8,0,0)
acLbl.BackgroundTransparency = 1
acLbl.Text = "Auto Load Config"
acLbl.TextColor3 = Color3.fromRGB(170,170,188)
acLbl.TextSize = 11
acLbl.Font = Enum.Font.Gotham
acLbl.TextXAlignment = Enum.TextXAlignment.Left
acLbl.Parent = acRow

local hasFS = (readfile and isfile)
local acStatus = Instance.new("TextLabel")
acStatus.Size = UDim2.new(0.38,0,1,0)
acStatus.Position = UDim2.new(0.6,0,0,0)
acStatus.BackgroundTransparency = 1
acStatus.Text = hasFS and "Supported" or "Not Supported"
acStatus.TextColor3 = hasFS and Color3.fromRGB(0,200,80) or Color3.fromRGB(200,55,55)
acStatus.TextSize = 9
acStatus.Font = Enum.Font.Gotham
acStatus.Parent = acRow

local saveBt = Instance.new("TextButton")
saveBt.Size = UDim2.new(1,0,0,26)
saveBt.BackgroundColor3 = Color3.fromRGB(17,17,25)
saveBt.Text = "Save Config"
saveBt.TextSize = 11
saveBt.Font = Enum.Font.GothamBold
saveBt.AutoButtonColor = false
saveBt.BorderSizePixel = 0
saveBt.Parent = settingsPg
corner(saveBt, 2)
accent(saveBt, "TextColor3")

saveBt.MouseButton1Click:Connect(function()
    saveConfig()
    saveBt.Text = "Saved!"
    task.delay(1.5, function() saveBt.Text = "Save Config" end)
end)

-- ============================================================
-- ACTIVE CHEATS UPDATER
-- ============================================================
updateActiveCheats = function()
    for _, c in ipairs(aclist:GetChildren()) do
        if c:IsA("TextLabel") then c:Destroy() end
    end
    local active = {}
    if cfg.flyEnabled then table.insert(active, "Fly") end
    if cfg.espEnabled then table.insert(active, "ESP") end
    if cfg.speedEnabled then table.insert(active, "Speedhack") end
    if cfg.noclipEnabled then table.insert(active, "Noclip") end
    if cfg.headlockEnabled then table.insert(active, "Headlock") end

    if #active == 0 then acp.Visible = false; return end
    acp.Visible = true

    for _, name in ipairs(active) do
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1,0,0,13)
        l.BackgroundTransparency = 1
        l.Text = "- "..name
        l.TextColor3 = Color3.fromRGB(162,162,180)
        l.TextSize = 10
        l.Font = Enum.Font.Gotham
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Parent = aclist
    end

    TS:Create(acp, TweenInfo.new(0.14), {Size=UDim2.new(0,136,0,20+#active*14)}):Play()
end

-- ============================================================
-- DRAGGABLE
-- ============================================================
local dragOn, dStart, dPos
topbar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragOn=true; dStart=i.Position; dPos=mf.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragOn and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dStart
        mf.Position = UDim2.new(dPos.X.Scale, dPos.X.Offset+d.X, dPos.Y.Scale, dPos.Y.Offset+d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then dragOn=false end
end)

-- ============================================================
-- KEYBIND
-- ============================================================
local firstPress = false
local guiReady = false

UIS.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode ~= Enum.KeyCode.Five then return end

    if not firstPress then
        firstPress = true
        lf.Visible = true
        task.spawn(function()
            task.wait(1); ldot.Text = "loading.."
            task.wait(1); ldot.Text = "loading..."
            task.wait(1)
            TS:Create(lf, TweenInfo.new(0.25), {BackgroundTransparency=1}):Play()
            TS:Create(ltitle, TweenInfo.new(0.25), {TextTransparency=1}):Play()
            TS:Create(ldot, TweenInfo.new(0.25), {TextTransparency=1}):Play()
            TS:Create(ltop, TweenInfo.new(0.25), {BackgroundTransparency=1}):Play()
            task.wait(0.28)
            lf.Visible = false
            guiReady = true
            activateTab("Main")
            mf.Visible = true
            mf.BackgroundTransparency = 1
            TS:Create(mf, TweenInfo.new(0.18), {BackgroundTransparency=0}):Play()
        end)
    elseif guiReady then
        mf.Visible = not mf.Visible
        if mf.Visible then
            mf.BackgroundTransparency = 1
            TS:Create(mf, TweenInfo.new(0.15), {BackgroundTransparency=0}):Play()
        end
    end
end)

print("oxytocin | press 5 to load")
