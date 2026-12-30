-- NYRA-I bat: the logo topper is a separate prop (nv_topper) attached to the held weapon's axle and turned about the shaft every frame.
-- Runs for every player (yourself and the ones in range), so everybody sees every bat spinning. Purely local: nothing is networked.

local WEAPON <const> = `WEAPON_NYRAISTICK`
local MODEL <const> = `nv_topper`
local AXLE_Z <const> = 1.252          -- axle height in weapon space (see build_nv_game.py)
local RANGE <const> = 60.0
local scanWait <const> = 250

local periodMs = 3200                -- one turn; /nvspin <seconds> changes it for this client
local leaves = {}                    -- [ped] = { obj = entity, weapon = entity }
local modelFailedAt = -100000

local function removeLeaf(ped)
    local leaf = leaves[ped]
    if not leaf then return end
    leaves[ped] = nil
    if DoesEntityExist(leaf.obj) then
        DeleteEntity(leaf.obj)
    end
end

local function loadModel()
    if HasModelLoaded(MODEL) then return true end
    if GetGameTimer() - modelFailedAt < 10000 then return false end
    if not IsModelInCdimage(MODEL) then
        modelFailedAt = GetGameTimer()
        print('^1[agony_nvstick]^7 model nv_topper is not registered (ytyp not loaded?) - the logo will not appear')
        return false
    end
    RequestModel(MODEL)
    local deadline = GetGameTimer() + 5000
    while not HasModelLoaded(MODEL) and GetGameTimer() < deadline do
        Wait(0)
    end
    if not HasModelLoaded(MODEL) then
        modelFailedAt = GetGameTimer()
        print('^1[agony_nvstick]^7 model nv_topper did not stream in')
        return false
    end
    return true
end

local function angleNow()
    return (GetGameTimer() % periodMs) / periodMs * 360.0
end

local function attach(leaf, angle)
    AttachEntityToEntity(leaf.obj, leaf.weapon, 0, 0.0, 0.0, AXLE_Z, 0.0, 0.0, angle, false, false, false, false, 2, true)
end

local function holdsTrop(ped)
    return ped ~= 0 and DoesEntityExist(ped) and not IsEntityDead(ped) and GetSelectedPedWeapon(ped) == WEAPON
end

local function ensureLeaf(ped)
    local weapon = GetCurrentPedWeaponEntityIndex(ped)
    if not weapon or weapon == 0 or not DoesEntityExist(weapon) then
        removeLeaf(ped)
        return
    end
    local leaf = leaves[ped]
    if leaf and DoesEntityExist(leaf.obj) then
        if leaf.weapon ~= weapon then          -- the weapon entity was recreated (re-draw, reload, vehicle exit)
            leaf.weapon = weapon
            attach(leaf, angleNow())
        end
        return
    end
    if leaf then leaves[ped] = nil end
    if not loadModel() then return end
    local c = GetEntityCoords(weapon, true)
    local obj = CreateObject(MODEL, c.x, c.y, c.z, false, false, false)
    if not obj or obj == 0 then return end
    SetEntityAsMissionEntity(obj, true, true)
    SetEntityCollision(obj, false, false)
    leaves[ped] = { obj = obj, weapon = weapon }
    attach(leaves[ped], angleNow())
end

-- scanner: who is holding NYRA-I bat near us
CreateThread(function()
    while true do
        local me = PlayerPedId()
        local mine = GetEntityCoords(me, true)
        local seen = {}
        for _, player in ipairs(GetActivePlayers()) do
            local ped = GetPlayerPed(player)
            if holdsTrop(ped) and #(GetEntityCoords(ped, true) - mine) < RANGE then
                seen[ped] = true
                ensureLeaf(ped)
            end
        end
        for ped in pairs(leaves) do
            if not seen[ped] then removeLeaf(ped) end
        end
        Wait(scanWait)
    end
end)

-- spinner: turns every live leaf each frame, and drops it the instant the weapon is gone
CreateThread(function()
    while true do
        if next(leaves) == nil then
            Wait(scanWait)
        else
            local angle = angleNow()
            for ped, leaf in pairs(leaves) do
                if holdsTrop(ped) and DoesEntityExist(leaf.weapon) and DoesEntityExist(leaf.obj) then
                    attach(leaf, angle)
                else
                    removeLeaf(ped)
                end
            end
            Wait(0)
        end
    end
end)

RegisterCommand('nvspin', function(_, args)
    local seconds = tonumber(args[1])
    if seconds and seconds >= 0.3 and seconds <= 30 then
        periodMs = math.floor(seconds * 1000)
    end
    print(('[agony_nvstick] one turn every %.2f s'):format(periodMs / 1000))
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for ped in pairs(leaves) do removeLeaf(ped) end
end)
