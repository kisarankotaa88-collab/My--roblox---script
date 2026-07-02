-- =====================================================================
-- CENTRALIZED CLIENT FEATURE SYSTEM (WITH ON/OFF TOGGLES)
-- Sisi Klien (Client-Side) - Tempatkan di StarterPlayerScripts
-- =====================================================================

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

-- 1. TABEL STATUS (Sakelar Utama untuk Setiap Fitur)
local FeatureStates = {
    SpeedLoop = false,
    ShiftLock = false,
    Fullbright = false,
    Invisibility = false, -- Fitur visibilitas karakter (Admin/Spectator Mode)
    TrackingVisual = false
}

-- 2. TABEL NILAI DEFAULT (Untuk mengembalikan kondisi awal saat OFF)
local KondisiDefault = {
    WalkSpeed = 16,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime
}

-- =====================================================================
-- IMPLEMENTASI LOGIKA SETIAP FITUR
-- =====================================================================

-- Fitur A: Speed Loop
local function jalankanSpeedLoop()
    local character = localPlayer.Character
    if character and character:FindFirstChild("Humanoid") then
        local humanoid = character.Humanoid
        if FeatureStates.SpeedLoop then
            humanoid.WalkSpeed = 60 -- Nilai kecepatan saat ON
        else
            humanoid.WalkSpeed = KondisiDefault.WalkSpeed -- Kembali ke normal saat OFF
        end
    end
end

-- Fitur B: Shift Lock
local function jalankanShiftLock(status)
    localPlayer.DevEnableMouseLock = status
end

-- Fitur C: Fullbright
local function jalankanFullbright()
    if FeatureStates.Fullbright then
        Lighting.Ambient = Color3.fromRGB(255, 255, 255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
    else
        -- Mengembalikan pengaturan pencahayaan map asli saat OFF
        Lighting.Ambient = KondisiDefault.Ambient
        Lighting.OutdoorAmbient = KondisiDefault.OutdoorAmbient
        Lighting.Brightness = KondisiDefault.Brightness
        Lighting.ClockTime = KondisiDefault.ClockTime
    end
end

-- Fitur D: Invisibility (Mengatur Transparansi Karakter / Stealth Mechanic)
local function jalankanInvisibility()
    local character = localPlayer.Character
    if not character then return end
    
    local targetTransparency = FeatureStates.Invisibility and 0.8 or 0 -- 0.8 jika ON (semi-transparan), 0 jika OFF (normal)
    
    for _, bagian tubuh in ipairs(character:GetDescendants()) do
        if bagian tubuh:IsA("BasePart") and bagian tubuh.Name ~= "HumanoidRootPart" then
            bagian tubuh.Transparency = targetTransparency
        end
    end
end

-- Fitur E: Tracking Visual (Membidik/Menghadap ke Objek Terdekat secara Otomatis)
local function jalankanTrackingVisual()
    if not FeatureStates.TrackingVisual then return end
    
    local character = localPlayer.Character
    if not character or not character:FindFirstChild("HumanoidRootPart") then return end
    
    -- Mencari target terdekat di dalam folder khusus NPC/Target
    local folderTarget = workspace:FindFirstChild("Targets")
    local targetTerdekat = nil
    local jarakTerdekat = math.huge
    
    if folderTarget then
        for _, objek in ipairs(folderTarget:GetChildren()) do
            if objek:FindFirstChild("HumanoidRootPart") then
                local jarak = (character.HumanoidRootPart.Position - objek.HumanoidRootPart.Position).Magnitude
                if jarak < jarakTerdekat then
                    jarakTerdekat = jarak
                    targetTerdekat = objek
                end
            end
        end
    end
    
    -- Jika target ditemukan, hadapkan karakter ke target tersebut
    if targetTerdekat then
        local asal = character.HumanoidRootPart.Position
        local tujuan = targetTerdekat.HumanoidRootPart.Position
        character.HumanoidRootPart.CFrame = CFrame.lookAt(Vector3.new(asal.X, asal.Y, asal.Z), Vector3.new(tujuan.X, asal.Y, tujuan.Z))
    end
end

-- =====================================================================
-- FUNGSI PENGONTROL UTAMA (Setiap kali tombol ON/OFF ditekan)
-- =====================================================================
local function setFiturToggle(namaFitur, statusBaru)
    if FeatureStates[namaFitur] == nil then return end
    
    -- Perbarui status di tabel
    FeatureStates[namaFitur] = statusBaru
    print("[Sistem] " .. namaFitur .. " diubah menjadi: " .. (statusBaru and "ON" or "OFF"))
    
    -- Eksekusi perubahan instan untuk fitur non-looping
    if namaFitur == "ShiftLock" then
        jalankanShiftLock(statusBaru)
    elseif namaFitur == "Fullbright" then
        jalankanFullbright()
    elseif namaFitur == "Invisibility" then
        jalankanInvisibility()
    end
end

-- ---------------------------------------------------------------------
-- LOOP UTAMA (RenderStepped) - Berjalan setiap frame untuk fitur dinamis
-- ---------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
    jalankanSpeedLoop()
    jalankanTrackingVisual()
end)

-- Otorun saat karakter respawn untuk memastikan status transparansi konsisten
localPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    jalankanInvisibility()
end)


-- =====================================================================
-- SIMULASI PENGGUNAAN (Contoh cara menghidupkan/mematikan lewat skrip)
-- =====================================================================

-- Menyalakan Speed dan Fullbright
setFiturToggle("SpeedLoop", true)
setFiturToggle("Fullbright", true)

task.wait(5) -- Berjalan selama 5 detik...

-- Mematikan Speed dan Fullbright (Kondisi game kembali normal secara instan)
setFiturToggle("SpeedLoop", false)
setFiturToggle("Fullbright", false)
