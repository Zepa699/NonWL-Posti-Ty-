ESX = exports["es_extended"]:getSharedObject()

local PAY = 8000 -- 💰 palkka per paketti

RegisterNetEvent('posti:pay')
AddEventHandler('posti:pay', function()
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    -- 💵 lisää käteinen
    xPlayer.addMoney(PAY)

    -- 📢 ilmoitus pelaajalle
    TriggerClientEvent('esx:showNotification', source,
        "Sait ~g~" .. PAY .. "€ ~w~postitoimituksesta!")
end)