local jobactive = false
local vehicle = nil
local oldhousestate = "not started"
local oldhouse = nil
local newhousestate = "not started"
local newhouse = nil
local holdingbox = false
local boxesmovedtovan = 0
local boxesmovedtonewhouse = 0
local box = nil
local blip = nil
local oldhousezone = nil
local newhousezone = nil

RequestAnimDict("anim@heists@box_carry@")
while not HasAnimDictLoaded("anim@heists@box_carry@") do
    Wait(10)
end

local propHash = GetHashKey("prop_cs_cardbox_01")
RequestModel(propHash)
while not HasModelLoaded(propHash) do
    Wait(10)
end

exports.ox_target:addBoxZone({
    coords = Config.startjoblocation,
    size = Config.startjobsize,
    rotation = Config.startjobheading,
    options = {
        label = "Start/stop verhuis job",
        icon = "fa-solid fa-truck",
        distance = 3,
        canInteract = function()
            return true --job logica
        end,
        onSelect = function()
            if not jobactive then
                jobactive = true
                TriggerServerEvent('verhuizer:server:spawncar', carspawncoords, carspawnheading)
                lib.notify({
                    type = 'info',
                    description = 'Je hebt zojuist je verhuis dienst gestart! Volg de route naar het eerste huis. En doe daar de achterklep open.',
                    duration = 16000
                })

                oldhouse = Config.oldhouses[math.random(1, #Config.oldhouses)]
                local oldhouseblip = AddBlipForCoord(oldhouse.location)
                blip = oldhouseblip
                SetBlipSprite(oldhouseblip, 473)
                SetNewWaypoint(oldhouse.location)
            else
                RemoveBlip(blip)
                DeleteVehicle(vehicle)
                if newhousestate == "finished" and oldhousestate == "finished" then
                    local reward = math.random(Config.minreward, Config.maxreward)
                    -- betaal werknemer reward logica
                    lib.notify({
                        type = 'success',
                        description = 'De bus is ingeleverd en je hebt ' .. reward .. ' euro ontvangen voor je werk!',
                        duration = 3000
                    })
                else
                    lib.notify({
                        type = 'error',
                        description = 'Je bent niet betaald voor je werk, omdat je de opdracht niet hebt voltooid!',
                        duration = 3000
                    })
                end
                jobactive = false
                vehicle = nil
                oldhousestate = "not started"
                oldhouse = nil
                newhousestate = "not started"
                newhouse = nil
                holdingbox = false
                boxesmovedtovan = 0
                boxesmovedtonewhouse = 0
                box = nil
                blip = nil
                oldhousezone = nil
                newhousezone = nil
            end
        end
    }
})

RegisterNetEvent('verhuizer:client:registercar')
AddEventHandler('verhuizer:client:registercar', function()
    while GetVehiclePedIsIn(PlayerPedId(), false) == 0 do
        Wait(50)
        vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
        if GetVehiclePedIsIn(PlayerPedId(), false) ~= 0 then
            break
        end
    end
    exports.ox_target:addLocalEntity(vehicle, {
        label = 'Start met dozen verhuizen',
        name = "start_moving",
        icon = "fa-solid fa-box-open",
        bones = {"boot"},
        canInteract = function()
            return (jobactive and oldhousestate == "not started") or (jobactive and oldhousestate == "finished" and newhousestate == "not started")
        end,
        onSelect = function()
            if oldhousestate == "not started" then
                oldhousestate = "started"
                SetVehicleDoorOpen(vehicle, 5, false, false)
                lib.notify({
                    type = 'info',
                    description = 'Haal een doos bij de voordeur en breng die naar de bus.',
                    duration = 3000
                })
                oldhousezone = exports.ox_target:addBoxZone({
                    coords = oldhouse.location,
                    size = oldhouse.size,
                    rotation = oldhouse.heading,
                    options = {
                        label = "Haal een doos uit het oude huis",
                        name = "takeBoxOldHouse",
                        canInteract = function ()
                            return not holdingbox
                        end,
                        onSelect = function ()
                            holdingbox = true
                            TaskPlayAnim(PlayerPedId(), "anim@heists@box_carry@", "idle", 8.0, -8.0, -1, 50, 0, false, false, false)
                            box = CreateObject(propHash, GetEntityCoords(PlayerPedId()), true, true, true)
                            AttachEntityToEntity(box, PlayerPedId(), GetPedBoneIndex(PlayerPedId(), 57005), 0.12, 0.085, -0.25, 65.0, 250.0, 190.0, true, true, false, true, 1, true)
                        end
                    }
                })
                exports.ox_target:addLocalEntity(vehicle, {
                    label = "Stop verhuisdoos in bus",
                    name = "putBoxInVan",
                    bones = {"boot"},
                    canInteract = function()
                        return holdingbox
                    end,
                    onSelect = function()
                        holdingbox = false
                        DeleteEntity(box)
                        ClearPedTasks(PlayerPedId())
                        boxesmovedtovan = boxesmovedtovan + 1
                        if boxesmovedtovan == Config.amountofboxes then
                            exports.ox_target:removeZone(oldhousezone)
                            exports.ox_target:removeLocalEntity(vehicle, "putBoxInVan")
                            oldhousestate = "finished"
                            SetVehicleDoorShut(vehicle, 5, false)
                            lib.notify({
                                type = 'info',
                                description = 'Je hebt alle dozen in de bus gedaan! Rij nu naar het nieuwe huis en doe daar de achterklep weer open.',
                                duration = 3000
                            })
   
                            RemoveBlip(blip)
                            newhouse = Config.newhouses[math.random(1, #Config.newhouses)]
                            local newhouseblip = AddBlipForCoord(newhouse.location)
                            blip = newhouseblip
                            SetBlipSprite(newhouseblip, 473)
                            SetNewWaypoint(newhouse.location)
                        end
                end})
            elseif oldhousestate == "finished" and newhousestate == "not started" then
                newhousestate = "started"
                SetVehicleDoorOpen(vehicle, 5, false, false)
                lib.notify({
                    type = 'info',
                    description = 'Haal een doos uit de bus en breng hem naar de voordeur.',
                    duration = 3000
                })

                exports.ox_target:addLocalEntity(vehicle, {
                    label = "Pak verhuisdoos uit bus",
                    name = "takeBoxOutVan",
                    bones = {"boot"},
                    canInteract = function()
                        return not holdingbox
                    end,
                    onSelect = function()
                        holdingbox = true
                        TaskPlayAnim(PlayerPedId(), "anim@heists@box_carry@", "idle", 8.0, -8.0, -1, 50, 0, false, false, false)
                        box = CreateObject(propHash, GetEntityCoords(PlayerPedId()), true, true, true)
                        AttachEntityToEntity(box, PlayerPedId(), GetPedBoneIndex(PlayerPedId(), 57005), 0.12, 0.085, -0.25, 65.0, 250.0, 190.0, true, true, false, true, 1, true)
                    end
                })
                newhousezone = exports.ox_target:addBoxZone{
                    coords = newhouse.location,
                    size = newhouse.size,
                    rotation = newhouse.heading,
                    options = {
                        label = "Leg verhuisdoos binnen",
                        name = "putBoxInNewHouse",
                        canInteract = function()
                            return holdingbox
                        end,
                        onSelect = function()
                            holdingbox = false
                            DeleteEntity(box)
                            ClearPedTasks(PlayerPedId())
                            boxesmovedtonewhouse = boxesmovedtonewhouse + 1
                            if boxesmovedtonewhouse == Config.amountofboxes then
                                exports.ox_target:removeZone(newhousezone)
                                exports.ox_target:removeLocalEntity("takeBoxOutVan")
                                newhousestate = "finished"
                                SetVehicleDoorShut(vehicle, 5, false)
                                lib.notify({
                                    type = 'success',
                                    description = 'Je werk zit erop. Rij terug naar het warehuis om de bus in te leveren en betaald te worden.',
                                    duration = 6000
                                })

                                RemoveBlip(blip)
                                local finishblip = AddBlipForCoord(Config.carspawncoords)
                                blip = finishblip
                                SetNewWaypoint(Config.carspawncoords.x, Config.carspawncoords.y)
                            end
                        end
                    }
                }
            end
        end}
    )
end)

RegisterCommand('housescheck', function ()
    print("oldhouse: " .. oldhousestate, "newhouse: " .. newhousestate)
end, false)