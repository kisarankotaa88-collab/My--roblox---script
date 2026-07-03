-- =====================================================================
-- ULTRA SMOOTH DUAL-THREADED ITEM ESP & TRACERS (NO FPS DROPS)
-- =====================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Camera = Workspace.CurrentCamera
local localPlayer = Players.LocalPlayer

_G.Item_ESP_Active = true
_G.Item_Tracer_Active = true

local ActiveItems = {}
local CachedTargets = {}
local IsScanning = false

-- Bersihkan UI lama jika ada sebelum menjalankan ulang
local TargetGui = (gethiddenui or get_hidden_ui) and (gethiddenui() or get_hidden_ui()) or CoreGui
if TargetGui:FindFirstChild("SeparatedItemEspGuiFix") then TargetGui.SeparatedItemEspGuiFix:Destroy() end

-- =====================================================================
-- MENU UI
-- =====================================================================
local ScreenGui = Instance.new("ScreenGui", TargetGui)
ScreenGui.Name = "SeparatedItemEspGuiFix"

local Frame = Instance.new("Frame", ScreenGui)
Frame.Size = UDim2.new(0, 140, 0, 95)
Frame.Position = UDim2.new(0.02, 0, 0.35, 0)
Frame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
Frame.Active = true
Frame.Draggable = true
Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 8)

local TombolESP = Instance.new("TextButton", Frame)
TombolESP.Size = UDim2.new(0.9, 0, 0.4, 0)
TombolESP.Position = UDim2.new(0.05, 0, 0.08, 0)
TombolESP.BackgroundColor3 = Color3.fromRGB(215, 175, 0)
TombolESP.Text = "ITEM BOX: ON"
TombolESP.Font = Enum.Font.SourceSansBold
TombolESP.TextSize = 13
TombolESP.TextColor3 = Color3.new(0, 0, 0)
Instance.new("UICorner", TombolESP).CornerRadius = UDim.new(0, 5)

local TombolTracer = Instance.new("TextButton", Frame)
TombolTracer.Size = UDim2.new(0.9, 0, 0.4, 0)
TombolTracer.Position = UDim2.new(0.05, 0, 0.52, 0)
TombolTracer.BackgroundColor3 = Color3.fromRGB(215, 175, 0)
TombolTracer.Text = "ITEM TRACERS: ON"
TombolTracer.Font = Enum.Font.SourceSansBold
TombolTracer.TextSize = 12
TombolTracer.TextColor3 = Color3.new(0, 0, 0)
Instance.new("UICorner", TombolTracer).CornerRadius = UDim.new(0, 5)

-- =====================================================================
-- LOGIKA MANAGEMENT DRAWING (LIGHTWEIGHT SQUARES)
-- =====================================================================
local function HapusVisual(item)
    if ActiveItems[item] then
        if ActiveItems[item].Box then ActiveItems[item].Box:Remove() end
        if ActiveItems[item].Tracer then ActiveItems[item].Tracer:Remove() end
        if ActiveItems[item].DistanceText then ActiveItems[item].DistanceText:Remove() end
        ActiveItems[item] = nil
    end
end

local function PasangVisual(item)
    if ActiveItems[item] then return end

    local box = Drawing.new("Square")
    box.Visible = false
    box.Color = Color3.fromRGB(255, 215, 0)
    box.Thickness = 1
    box.Filled = false

    local tracer = Drawing.new("Line")
    tracer.Visible = false
    tracer.Color = Color3.fromRGB(255, 215, 0)
    tracer.Thickness = 1

    local distText = Drawing.new("Text")
    distText.Visible = false
    distText.Color = Color3.fromRGB(255, 255, 255)
    distText.Size = 13
    distText.Center = true
    distText.Outline = true
    distText.OutlineColor = Color3.fromRGB(0, 0, 0)

    ActiveItems[item] = {Box = box, Tracer = tracer, DistanceText = distText}
end

-- =====================================================================
-- THREAD ASINKRONUS (BACKGROUND THREAD SCANNING)
-- =====================================================================
-- Loop ini berjalan terpisah agar proses pencarian item tidak mencekik main thread game
task.spawn(function()
    while true do
        if _G.Item_ESP_Active or _G.Item_Tracer_Active then
            local TempTargets = {}
            local descendants = Workspace:GetDescendants()
            
            -- Memecah iterasi per 200 objek agar tidak memicu micro-stuttering (lag patah-patah)
            for i, v in ipairs(descendants) do
                if i % 200 == 0 then task.wait() end 
                
                local namaKecil = v.Name:lower()
                local isTargetItem = false
                local namaTampilan = "Item"

                if v:IsA("Tool") or namaKecil:find("tool") then
                    isTargetItem = true
                    namaTampilan = "Tool"
                elseif namaKecil:find("weapon") then
                    isTargetItem = true
                    namaTampilan = "Weapon"
                elseif namaKecil:find("sword") then
                    isTargetItem = true
                    namaTampilan = "Sword"
                elseif namaKecil:find("cheese") then
                    isTargetItem = true
                    namaTampilan = "Keju"
                elseif namaKecil:find("key") and not namaKecil:find("doorkey") then
                    isTargetItem = true
                    namaTampilan = "Key"
                end

                if isTargetItem and not v:IsDescendantOf(localPlayer.Character) then
                    local rootPart = v:IsA("BasePart") and v or v:FindFirstChild("Handle") or v:FindFirstChildWhichIsA("BasePart")
                    if rootPart and rootPart.Parent then
                        table.insert(TempTargets, {Instance = v, Part = rootPart, Label = namaTampilan})
                    end
                end
            end
            CachedTargets = TempTargets
        end
        task.wait(0.8) -- Scan ulang dilakukan santai setiap 0.8 detik murni di latar belakang
    end
end)

-- =====================================================================
-- RENDER LOOP (MURNI UPDATE POSISI 60+ FPS TANPA SCANNING)
-- =====================================================================
if _G.ItemLoopConnectionFix then _G.ItemLoopConnectionFix:Disconnect() end

_G.ItemLoopConnectionFix = RunService.RenderStepped:Connect(function()
    if not _G.Item_ESP_Active and not _G.Item_Tracer_Active then
        for item, _ in pairs(ActiveItems) do HapusVisual(item) end
        return
    end

    local AntreanAktif = {}

    -- Hanya memproses update matematika posisi kamera (Sangat cepat dan ringan)
    for _, data in ipairs(CachedTargets) do
        local item = data.Instance
        local rootPart = data.Part
        
        if item and item.Parent and rootPart and rootPart.Parent then
            AntreanAktif[item] = true
            PasangVisual(item)

            local info = ActiveItems[item]
            if info then
                local pos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
                
                if onScreen and localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") then
                    local startX, startY = Camera.ViewportSize.X / 2, Camera.ViewportSize.Y
                    local jarak = math.floor((localPlayer.Character.HumanoidRootPart.Position - rootPart.Position).Magnitude)

                    -- 1. Render Box 2D
                    if _G.Item_ESP_Active then
                        local size = math.clamp(800 / pos.Z, 8, 50)
                        info.Box.Size = Vector2.new(size, size)
                        info.Box.Position = Vector2.new(pos.X - (size / 2), pos.Y - (size / 2))
                        info.Box.Visible = true
                    else
                        info.Box.Visible = false
                    end

                    -- 2. Render Tracer Line
                    if _G.Item_Tracer_Active then
                        info.Tracer.From = Vector2.new(startX, startY)
                        info.Tracer.To = Vector2.new(pos.X, pos.Y)
                        info.Tracer.Visible = true
                    else
                        info.Tracer.Visible = false
                    end

                    -- 3. Render Text Info
                    if _G.Item_Tracer_Active or _G.Item_ESP_Active then
                        if _G.Item_Tracer_Active then
                            info.DistanceText.Position = Vector2.new((startX + pos.X) / 2, (startY + pos.Y) / 2 - 10)
                        else
                            local size = math.clamp(800 / pos.Z, 8, 50)
                            info.DistanceText.Position = Vector2.new(pos.X, pos.Y - (size / 2) - 15)
                        end
                        info.DistanceText.Text = data.Label .. " (" .. tostring(jarak) .. "m)"
                        info.DistanceText.Visible = true
                    else
                        info.DistanceText.Visible = false
                    end
                else
                    info.Box.Visible = false
                    info.Tracer.Visible = false
                    info.DistanceText.Visible = false
                end
            end
        end
    end

    -- Hapus objek lama yang sudah hancur/diambil pemain
    for item, _ in pairs(ActiveItems) do
        if not AntreanAktif[item] then HapusVisual(item) end
    end
end)

-- =====================================================================
-- SISTEM SAKELAR TOMBOL
-- =====================================================================
TombolESP.MouseButton1Click:Connect(function()
    _G.Item_ESP_Active = not _G.Item_ESP_Active
    TombolESP.Text = _G.Item_ESP_Active and "ITEM BOX: ON" or "ITEM BOX: OFF"
    TombolESP.BackgroundColor3 = _G.Item_ESP_Active and Color3.fromRGB(215, 175, 0) or Color3.fromRGB(200, 40, 40)
    TombolESP.TextColor3 = _G.Item_ESP_Active and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
end)

TombolTracer.MouseButton1Click:Connect(function()
    _G.Item_Tracer_Active = not _G.Item_Tracer_Active
    TombolTracer.Text = _G.Item_Tracer_Active and "ITEM TRACERS: ON" or "ITEM TRACERS: OFF"
    TombolTracer.BackgroundColor3 = _G.Item_Tracer_Active and Color3.fromRGB(215, 175, 0) or Color3.fromRGB(200, 40, 40)
    TombolTracer.TextColor3 = _G.Item_Tracer_Active and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
end)

print("[Optimasi Selesai] Skrip menggunakan Dual-Thread. No Lag & Bebas ngeframe!")
