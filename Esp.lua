-- =====================================================================
-- ADVANCED ESP SYSTEM (PLAYERS, NPCS, & ITEMS) WITH TOGGLES
-- =====================================================================

-- 1. CONFIGURATION / SAKELAR ON-OFF
local PengaturanESP = {
    PlayerESP = true,  -- Ubah ke false untuk mematikan ESP Player
    NpcESP    = true,  -- Ubah ke false untuk mematikan ESP NPC
    ItemESP   = true,  -- Ubah ke false untuk mematikan ESP Item/Objek
    
    -- Pengaturan Warna (RGB)
    WarnaPlayer = Color3.fromRGB(0, 255, 100), -- Hijau terang
    WarnaNpc    = Color3.fromRGB(255, 200, 0),   -- Kuning/Oranye
    WarnaItem   = Color3.fromRGB(0, 150, 255),  -- Biru terang
}

-- 2. SERVICES & VARIABLES
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local localPlayer = Players.LocalPlayer

-- Fungsi bantu untuk membuat efek Highlight
local function buatHighlight(model, warna, namaGrup)
    if not model:IsA("Model") and not model:IsA("BasePart") then return end
    
    -- Hapus highlight lama jika sudah ada agar tidak menumpuk
    local oldHighlight = model:FindFirstChild("ESPHighlight")
    if oldHighlight then oldHighlight:Destroy() end
    
    local highlight = Instance.new("Highlight")
    highlight.Name = "ESPHighlight"
    highlight.FillColor = warna
    highlight.FillOpacity = 0.4 -- Ketebalan warna dalam badan objek (0 = transparan, 1 = pekat)
    highlight.OutlineColor = warna
    highlight.OutlineOpacity = 1 -- Ketebalan garis luar
    highlight.Adornee = model
    highlight.Parent = model
    
    -- Tandai grupnya untuk mempermudah penghapusan saat fitur dimatikan
    highlight:SetAttribute("GrupESP", namaGrup)
end

-- Fungsi membersihkan ESP berdasarkan kategori
local function bersihkanESP(namaGrup)
    for _, objek in ipairs(Workspace:GetDescendants()) do
        if objek:IsA("Highlight") and objek:GetAttribute("GrupESP") == namaGrup then
            objek:Destroy()
        end
    end
end

-- =====================================================================
-- LOGIKA UTAMA ESP
-- =====================================================================

-- [A] LOGIKA PLAYER ESP
local function updatePlayerESP()
    if not PengaturanESP.PlayerESP then 
        bersihkanESP("Player")
        return 
    end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= localPlayer and player.Character then
            buatHighlight(player.Character, PengaturanESP.WarnaPlayer, "Player")
        end
    end
end

-- [B] LOGIKA NPC & ITEM ESP
local function scanWorkspaceESP()
    -- Scan NPC jika aktif
    if PengaturanESP.NpcESP then
        for _, objek in ipairs(Workspace:GetDescendants()) do
            -- Mengenali NPC: Punya Humanoid, tapi BUKAN karakter dari Player asli
            if objek:IsA("Humanoid") and objek.Parent and objek.Parent:IsA("Model") then
                local modelNPC = objek.Parent
                if not Players:GetPlayerFromCharacter(modelNPC) then
                    buatHighlight(modelNPC, PengaturanESP.WarnaNpc, "NPC")
                end
            end
        end
    else
        bersihkanESP("NPC")
    end

    -- Scan Item jika aktif
    if PengaturanESP.ItemESP then
        for _, objek in ipairs(Workspace:GetDescendants()) do
            -- Menargetkan objek item berharga. Biasanya berada di dalam folder bernama 'Items', 'Tools', atau 'Drops'
            -- Kamu bisa menyesuaikan nama foldernya di bawah ini:
            if objek:IsA("Tool") or (objek.Parent and (objek.Parent.Name == "Items" or objek.Parent.Name == "Drops")) then
                buatHighlight(objek, PengaturanESP.WarnaItem, "Item")
            end
        end
    else
        bersihkanESP("Item")
    end
end

-- =====================================================================
-- MENJALANKAN SISTEM & OTOMATISASI (LOOP)
-- =====================================================================

-- Jalankan scan pertama kali saat dieksekusi
updatePlayerESP()
scanWorkspaceESP()

-- Loop berkala untuk mendeteksi player baru atau item baru yang muncul di map
task.spawn(function()
    while task.wait(3) do -- Scan ulang setiap 3 detik agar game tidak lag
        updatePlayerESP()
        scanWorkspaceESP()
    end
end)

-- Deteksi otomatis jika karakter player lain respawn/kembali hidup
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        updatePlayerESP()
    end)
end)

print("[Sistem ESP] Berhasil dijalankan!")

