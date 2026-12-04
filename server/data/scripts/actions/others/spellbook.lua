local spellbook = Action()

function spellbook.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local text = ""
    local tlvl = {}
    local tml = {}

    for _, spell in ipairs(player:getInstantSpells()) do
        if spell.level > 0 or spell.mlevel > 0 then
            local manaCost = spell.manapercent > 0 and (spell.manapercent .. "%") or spell.mana

            if spell.level > 0 then
                table.insert(tlvl, {
                    name = spell.name,
                    words = spell.words,
                    level = spell.level,
                    mana = manaCost
                })
            elseif spell.mlevel > 0 then
                table.insert(tml, {
                    name = spell.name,
                    words = spell.words,
                    mlevel = spell.mlevel,
                    mana = manaCost
                })
            end
        end
    end

    table.sort(tlvl, function(a, b) return a.level < b.level end)
    local prevLevel = -1
    for i, spell in ipairs(tlvl) do
        if prevLevel ~= spell.level then
            text = text .. (i > 1 and "\n" or "") .. "**Spells para Level " .. spell.level .. "**\n"
            prevLevel = spell.level
        end
        text = text .. string.format("  %s - %s : %s\n", spell.words, spell.name, spell.mana)
    end

    text = text .. "\n"

    table.sort(tml, function(a, b) return a.mlevel < b.mlevel end)
    local prevmLevel = -1
    for i, spell in ipairs(tml) do
        if prevmLevel ~= spell.mlevel then
            text = text .. (i > 1 and "\n" or "") .. "**Spells para Magic Level " .. spell.mlevel .. "**\n"
            prevmLevel = spell.mlevel
        end
        text = text .. string.format("  %s - %s : %s\n", spell.words, spell.name, spell.mana)
    end

    player:showTextDialog(item:getId(), text)
    return true
end

spellbook:id(2175, 6120, 8900, 8901, 8902, 8903, 8904, 8918, 16112, 18401, 22422, 22423, 22424, 23771)
spellbook:register()
