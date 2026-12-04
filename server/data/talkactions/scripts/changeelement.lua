local ELEMENTS = {
    fire    = { type = COMBAT_FIREDAMAGE,   percent = 15 },
    ice     = { type = COMBAT_ICEDAMAGE,    percent = 15 },
    energy  = { type = COMBAT_ENERGYDAMAGE, percent = 15 },
    earth   = { type = COMBAT_EARTHDAMAGE,  percent = 15 },
    holy    = { type = COMBAT_HOLYDAMAGE,   percent = 15 },
    death   = { type = COMBAT_DEATHDAMAGE,  percent = 15 }
}

function onSay(player, words, param)
    local element = ELEMENTS[param:lower()]
    if not element and param:lower() ~= "off" then
        player:sendCancelMessage("Use: !element [fire/ice/energy/earth/holy/death/off]")
        return false
    end

    local weapon = player:getSlotItem(CONST_SLOT_RIGHT)
    if not weapon or not weapon:isItem() then
        player:sendCancelMessage("Você precisa ter uma arma na mão direita.")
        return false
    end

    -- limpar atributos antes
    weapon:removeAttribute(ITEM_ATTRIBUTE_ELEMENTTYPE)
    weapon:removeAttribute(ITEM_ATTRIBUTE_ELEMENTDAMAGE)

    if param:lower() ~= "off" then
        weapon:setAttribute(ITEM_ATTRIBUTE_ELEMENTTYPE, element.type)
        weapon:setAttribute(ITEM_ATTRIBUTE_ELEMENTDAMAGE, element.percent)
        player:sendTextMessage(MESSAGE_INFO_DESCR,
            "Sua arma agora tem elemento " .. param:lower() .. ".")
    else
        player:sendTextMessage(MESSAGE_INFO_DESCR,
            "Elemento removido da arma.")
    end
    return false
end
