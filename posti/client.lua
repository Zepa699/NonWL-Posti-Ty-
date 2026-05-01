local ESX = exports["es_extended"]:getSharedObject()

local isOnJob = false
local jobVehicle = nil
local currentLocation = nil
local hasPackage = false
local packageProp = nil

-- 🔵 BLIP (start)
CreateThread(function()
    local blip = AddBlipForCoord(Config.StartLocation)
    SetBlipSprite(blip, 478)
    SetBlipScale(blip, 0.8)
    SetBlipColour(blip, 5)
    SetBlipAsShortRange(blip, true)

    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Posti Job")
    EndTextCommandSetBlipName(blip)
end)

-- 🟡 MARKER
function DrawMarkerSimple(coords)
    DrawMarker(1, coords.x, coords.y, coords.z - 1.0,
        0.0,0.0,0.0,0.0,0.0,0.0,
        1.5,1.5,1.0,
        255,255,0,150,
        false,true,2,false,nil,nil,false)
end

-- 🧾 3D TEXT
function DrawText3D(x,y,z,text)
    local onScreen,_x,_y=World3dToScreen2d(x,y,z)
    SetTextScale(0.35,0.35)
    SetTextFont(4)
    SetTextCentre(true)
    SetTextEntry("STRING")
    AddTextComponentString(text)
    DrawText(_x,_y)
end

-- 🚀 START / STOP (start + vehicle location)
CreateThread(function()
    while true do
        Wait(0)

        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        local nearStart = #(coords - Config.StartLocation) < 3.0
        local nearVehicle = #(coords - Config.Vehicle.coords) < 3.0

        if nearStart or nearVehicle then
            local drawCoords = isOnJob and Config.Vehicle.coords or Config.StartLocation

            if isOnJob then
                DrawText3D(drawCoords.x, drawCoords.y, drawCoords.z,
                    "[E] Lopeta Posti Job")
            else
                DrawText3D(drawCoords.x, drawCoords.y, drawCoords.z,
                    "[E] Aloita Posti Job")
            end

            if IsControlJustReleased(0, 38) then
                if isOnJob then
                    StopJob()
                else
                    StartJob()
                end
            end
        end
    end
end)

-- 🚀 START JOB
function StartJob()
    if isOnJob then return end

    isOnJob = true
    SpawnVehicle()
    NextDelivery()

    ESX.ShowNotification("Aloitit postityön!")
end

-- ❌ STOP JOB
function StopJob()
    local ped = PlayerPedId()

    isOnJob = false
    hasPackage = false

    -- 👤 pois autosta
    if IsPedInAnyVehicle(ped, false) then
        TaskLeaveVehicle(ped, GetVehiclePedIsIn(ped, false), 0)
        Wait(1500)
    end

    -- 🚚 delete auto
    if DoesEntityExist(jobVehicle) then
        DeleteEntity(jobVehicle)
        jobVehicle = nil
    end

    -- 📦 delete paketti
    if packageProp then
        DeleteObject(packageProp)
        packageProp = nil
    end

    ESX.ShowNotification("Lopetit postityön")
end

-- 🚚 SPAWN AUTO
function SpawnVehicle()
    local model = GetHashKey(Config.Vehicle.model)

    RequestModel(model)
    while not HasModelLoaded(model) do Wait(0) end

    jobVehicle = CreateVehicle(model,
        Config.Vehicle.coords.x,
        Config.Vehicle.coords.y,
        Config.Vehicle.coords.z,
        Config.Vehicle.heading,
        true,false)

    TaskWarpPedIntoVehicle(PlayerPedId(), jobVehicle, -1)
end

-- 📦 NEXT DELIVERY
function NextDelivery()
    currentLocation = Config.Deliveries[math.random(#Config.Deliveries)]
    hasPackage = false

    SetNewWaypoint(currentLocation.x, currentLocation.y)
end

-- 📦 TAKE PACKAGE
function TakePackage()
    local ped = PlayerPedId()

    RequestAnimDict("anim@heists@box_carry@")
    while not HasAnimDictLoaded("anim@heists@box_carry@") do Wait(0) end

    packageProp = CreateObject(GetHashKey("prop_cs_cardbox_01"), 0,0,0, true,true,true)

    AttachEntityToEntity(packageProp, ped, GetPedBoneIndex(ped, 28422),
        0.0,0.0,0.0,0.0,0.0,0.0,
        true,true,false,true,1,true)

    TaskPlayAnim(ped, "anim@heists@box_carry@", "idle",
        8.0,-8.0,-1,50,0,false,false,false)

    hasPackage = true
end

-- 🚪 DELIVERY + NPC
function DeliverPackage()
    local ped = PlayerPedId()

    TaskStartScenarioInPlace(ped, "WORLD_HUMAN_KNOCK_DOOR", 0, true)
    Wait(3000)
    ClearPedTasks(ped)

    local model = GetHashKey("a_m_m_business_01")
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(0) end

    local npc = CreatePed(4, model,
        currentLocation.x, currentLocation.y, currentLocation.z - 1.0,
        0.0, true, true)

    TaskGoToEntity(npc, ped, -1, 2.0, 2.0, 0, 0)
    Wait(2000)

    DeleteObject(packageProp)
    hasPackage = false

    TaskWanderStandard(npc, 10.0, 10)

    TriggerServerEvent('posti:pay')
    ESX.ShowNotification("Toimitettu! +8000€")

    Wait(2000)
    DeleteEntity(npc)

    NextDelivery()
end

-- 🔁 MAIN LOOP (delivery system)
CreateThread(function()
    while true do
        Wait(0)

        if isOnJob and currentLocation then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)

            DrawMarkerSimple(currentLocation)

            if #(coords - currentLocation) < 2.0 then

                if not hasPackage then
                    DrawText3D(currentLocation.x, currentLocation.y, currentLocation.z,
                        "[E] Ota paketti")

                    if IsControlJustReleased(0, 38) then
                        if not IsPedInAnyVehicle(ped, false) then
                            TakePackage()
                        else
                            ESX.ShowNotification("Poistu autosta!")
                        end
                    end
                else
                    DrawText3D(currentLocation.x, currentLocation.y, currentLocation.z,
                        "[E] Toimita paketti")

                    if IsControlJustReleased(0, 38) then
                        DeliverPackage()
                    end
                end
            end
        else
            Wait(500)
        end
    end
end)