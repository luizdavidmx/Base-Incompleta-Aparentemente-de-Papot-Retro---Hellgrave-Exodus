-- ================= CONFIG =================
local STORAGE_LOOTMESSAGE_TOGGLE = 90210

local RARITY_TEXTCOLOR = {
    UNCOMMON  = TEXTCOLOR_LIGHTGREEN,
    RARE      = TEXTCOLOR_LIGHTBLUE,
    EPIC      = TEXTCOLOR_PURPLE,
    LEGENDARY = TEXTCOLOR_YELLOW,
    ARTEFACT  = TEXTCOLOR_RED
}

-- deixa "RARE" -> "Rare"
local function capitalize(str)
    return str:sub(1, 1):upper() .. str:sub(2):lower()
end

-- ================= SCAN DE LOOT =================
local function scanLoot(container, items, rarityMessages)
    for i = 0, container:getSize() - 1 do
        local it = container:getItem(i)
        if it then
            if it:isContainer() then
                scanLoot(it, items, rarityMessages)
            else
                local itemName = it:getName()
                local desc = it:getDescription():lower()
                local count = it:getCount()

                local rarityName = nil
                if desc:find("artefact") then rarityName = "ARTEFACT"
                elseif desc:find("legend") then rarityName = "LEGENDARY"
                elseif desc:find("epic") then rarityName = "EPIC"
                elseif desc:find("rare") then rarityName = "RARE"
                elseif desc:find("uncommon") then rarityName = "UNCOMMON"
                end

                -- nome final que vai aparecer na loot message
                local displayName = itemName
                if rarityName then
                    displayName = capitalize(rarityName) .. " " .. itemName
                end

                if itemName:find("gold") then
                    table.insert(items, count .. " " .. displayName)
                else
                    table.insert(items, displayName)
                end

                if rarityName then
                    table.insert(rarityMessages, {name = itemName, rarity = rarityName})
                end
            end
        end
    end
end

-- ================= HELPER: popup no corpo do mob =================
local function sendRarityPopup(pos, data)
    local textColor = RARITY_TEXTCOLOR[data.rarity] or TEXTCOLOR_WHITE
    local tile = Tile(pos)
    if tile then
        Game.sendAnimatedText(data.rarity, tile:getPosition(), textColor)
    end
end

-- ================= CREATURE EVENT: KILL =================
local ec = CreatureEvent("LootDirect")
function ec.onKill(player, target)
    if not target:isMonster() then return true end

    addEvent(function(pid, name, pos)
        local p = Player(pid)
        if not p then return end

        if p:getStorageValue(STORAGE_LOOTMESSAGE_TOGGLE) == 0 then return end

        local corpse = Tile(pos):getTopDownItem()
        if not corpse or not corpse:isContainer() then return end

        local allItems, rarities = {}, {}
        scanLoot(corpse, allItems, rarities)

        -- resumo já com nome de raridade incluso (ex: "Rare crossbow")
        local msg = "Loot of " .. name .. ": " .. (#allItems > 0 and table.concat(allItems, ", ") or "nothing")
        p:sendTextMessage(MESSAGE_LOOT, msg)

        -- popup colorido saindo do corpo, sem texto extra no chat
        for i, data in ipairs(rarities) do
            addEvent(sendRarityPopup, i * 400, pos, data)
        end
    end, 250, player:getId(), target:getName(), target:getPosition())

    return true
end
ec:register()

local lp = CreatureEvent("LootReg")
function lp.onLogin(player)
    player:registerEvent("LootDirect")
    return true
end
lp:register()

-- ================= TALKACTION: TOGGLE =================
local talk = TalkAction("!lootmessage")
function talk.onSay(player, words, param)
    local current = player:getStorageValue(STORAGE_LOOTMESSAGE_TOGGLE)

    if current == 1 or current == -1 then
        -- estava ligado (ou nunca setado, que é o padrão = ligado) -> desliga
        player:setStorageValue(STORAGE_LOOTMESSAGE_TOGGLE, 0)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Loot messages: OFF.")
    else
        -- estava desligado -> liga
        player:setStorageValue(STORAGE_LOOTMESSAGE_TOGGLE, 1)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Loot messages: ON.")
    end

    return false
end
talk:register()