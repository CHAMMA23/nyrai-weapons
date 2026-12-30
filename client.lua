---@param setName string
---@return boolean mounted
exports('requestFileSet', function(setName)
    local deadline = GetGameTimer() + 5000

    while not RequestResourceFileSet(setName) do
        if GetGameTimer() > deadline then
            return false
        end

        Wait(50)
    end

    return true
end)

-- Native shake is suppressed; explicit lobby rules add bounded, equal camera feedback.
CreateThread(function()
    local lastWeapon, lastAmmo
    while true do
        local ped = PlayerPedId()
        local weapon = GetSelectedPedWeapon(ped)
        SetWeaponRecoilShakeAmplitude(weapon, 0.0)
        if IsPedInAnyVehicle(ped, false) then
            local armed, vehicleWeapon = GetCurrentPedVehicleWeapon(ped)
            if armed then
                SetWeaponRecoilShakeAmplitude(vehicleWeapon, 0.0)
            end
        end
        local ammo = GetAmmoInPedWeapon(ped, weapon)
        local fired = lastWeapon == weapon and lastAmmo and ammo < lastAmmo and IsPedShooting(ped)
        lastWeapon, lastAmmo = weapon, ammo
        if fired then
            if LocalPlayer.state.nvmWeaponRecoil == true then
                -- Applied per shot, equally for base weapons and cosmetic replacements.
                SetGameplayCamRelativePitch(GetGameplayCamRelativePitch() + 0.35, 1.0)
            end
            if LocalPlayer.state.nvmWeaponShake == true then
                ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.035)
            else
                StopGameplayCamShaking(true)
            end
        end
        Wait(0)
    end
end)
