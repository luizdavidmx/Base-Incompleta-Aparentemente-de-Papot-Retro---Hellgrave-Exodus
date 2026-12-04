local ITEM_DROP_CHANCE = 15
local COMMON_BACKPACK_ID = 1988

local STORE_ITEMS = {
    -- BEST SELLERS / BOOSTS / PREMIUM / COINS
    [28954] = true,
    [28924] = true,
    [28923] = true,
    [28922] = true,
    [28920] = true,
    [28918] = true,
    [28911] = true,
    [28896] = true,
    [28897] = true,
    [28898] = true,
    [28899] = true,
    [28900] = true,
    [28901] = true,
    [28902] = true,
    [28903] = true,
    [28904] = true,

    [27634] = true,
    [28331] = true, [28332] = true, [28333] = true, [28334] = true,
    [28167] = true, [28168] = true, [28169] = true,
    [28160] = true,
    [6574] = true,
    [28281] = true,
    [28163] = true,

    -- BATTLEPASS
    [28084] = true,

    -- TRAINING
    [28184] = true,
    [27744] = true, [27745] = true, [27746] = true, [27747] = true,
    [27748] = true, [27749] = true, [28459] = true, [27760] = true,
    [27750] = true,

    -- CHESTS / KEYS
    [28377] = true, [28379] = true,
    [28380] = true, [28382] = true,
    [28383] = true, [28385] = true,
    [28386] = true, [28388] = true,

    -- MY PROJECT ITEMS
    [28196] = true,
    [28401] = true, [28402] = true, [28403] = true, [28404] = true, [28406] = true,
    [28177] = true,

    -- CASINO
    [28057] = true,
    [28369] = true,

    -- POTIONS / BUFFS
    [28389] = true, [28390] = true, [28391] = true, [28392] = true, [28393] = true,
    [28408] = true, [28409] = true, [28410] = true, [28411] = true,

    -- QUEST ACCESS
    [28161] = true, [28162] = true, [28163] = true,

    -- ITEMS
    [28432] = true,
    [28165] = true,
    [2173] = true,
    [28335] = true,
    [10513] = true, [10511] = true, [10515] = true,
    [5797] = true,
    [6561] = true,
    [28229] = true,
    [5710] = true,

    -- HOUSE COINS / MAILBOXES / CONTAINERS
    [28058] = true,
    [28274] = true, [28275] = true,
    [28285] = true, [28286] = true, [28287] = true,
    [20255] = true, [20297] = true,
    [20254] = true, [20295] = true,
    [6373] = true, [6371] = true,

    -- FLAGS / OLD DECORATIONS
    [28237] = true, [28238] = true, [28239] = true,
    [28617] = true, [28618] = true, [28619] = true, [28620] = true,
    [28621] = true, [28622] = true, [28623] = true, [28624] = true,
    [28625] = true, [28626] = true, [28627] = true, [28628] = true,
    [28629] = true, [28630] = true, [28631] = true, [28632] = true,
    [28633] = true, [28634] = true, [28635] = true, [28636] = true,
    [28637] = true, [28638] = true, [28639] = true, [28640] = true,
    [28641] = true, [28642] = true, [28643] = true, [28644] = true,
    [28645] = true, [28646] = true,

    -- DECORATIONS
    [28592] = true, [28593] = true, [28594] = true,
    [28233] = true, [28234] = true, [28235] = true, [28236] = true,
    [28240] = true,
    [28785] = true, [28786] = true, [28787] = true, [28788] = true,
    [28789] = true, [28790] = true, [28791] = true, [28792] = true,
    [28878] = true, [28793] = true,
    [28879] = true, [28794] = true,
    [28880] = true, [28795] = true,
    [28881] = true, [28796] = true,
    [28882] = true, [28797] = true,
    [28883] = true, [28798] = true,
    [28884] = true, [28799] = true,
    [28885] = true, [28800] = true,
    [28886] = true, [28806] = true,
    [28810] = true,
    [28241] = true, [28242] = true, [28243] = true, [28244] = true,
    [28263] = true, [28266] = true,
    [28648] = true, [28649] = true, [28650] = true, [28651] = true,
    [28652] = true, [28653] = true,
    [28678] = true, [28679] = true, [28680] = true,
    [28722] = true, [28723] = true, [28724] = true, [28725] = true,
    [28726] = true, [28727] = true,
    [28745] = true, [28746] = true, [28747] = true, [28748] = true,
    [28749] = true,

    -- SPECIAL DECORATION KITS / FINALS
    [28843] = true, [28730] = true,
    [28845] = true, [28733] = true,
    [28846] = true, [28734] = true,
    [28847] = true, [28760] = true,
    [28848] = true, [28761] = true,
    [28849] = true, [28762] = true,
    [28850] = true, [28777] = true,
    [28851] = true, [28778] = true,
    [28852] = true, [28779] = true,
    [28853] = true, [28780] = true,
    [28854] = true, [28781] = true,
    [28855] = true, [28824] = true,
    [28856] = true, [28825] = true,
    [28857] = true, [28826] = true,
    [28858] = true, [28827] = true,
    [28859] = true, [28828] = true,
    [28860] = true, [28829] = true,

    -- BEDS / BED KITS
    [7904] = true, [7811] = true, [7812] = true,
    [7905] = true, [7819] = true, [7820] = true,
    [7906] = true, [7815] = true, [7816] = true,
    [7907] = true, [1754] = true, [1755] = true,
    [20252] = true, [20197] = true, [20198] = true,

    -- FURNITURE KITS / FINALS
    [3905] = true, [1658] = true,
    [9974] = true, [9975] = true,
    [14329] = true, [1615] = true,
    [14328] = true, [1616] = true,
    [3901] = true, [1666] = true,
    [3902] = true, [1670] = true,
    [3903] = true,

    [28531] = true, [28581] = true,
    [28532] = true, [28582] = true,
    [28533] = true, [28583] = true,
    [28534] = true, [28584] = true,
    [28535] = true, [28605] = true,
    [28536] = true, [28607] = true,
    [28539] = true, [28612] = true,
    [28540] = true, [28613] = true,
    [28542] = true, [28601] = true,
    [28543] = true, [28603] = true,
    [28544] = true, [28561] = true,
    [28545] = true, [28565] = true,
    [28546] = true, [28566] = true,

    [3904] = true, [1674] = true,
    [3906] = true, [3813] = true,
    [3907] = true, [3817] = true,
    [3911] = true, [1614] = true,
    [3912] = true, [3806] = true,
    [3913] = true, [3807] = true,
    [3914] = true, [3809] = true,
    [3915] = true, [1716] = true,
    [3916] = true, [1724] = true,
    [3917] = true, [1732] = true,
    [3920] = true, [1750] = true,
    [3921] = true, [3832] = true,
    [3924] = true, [2064] = true,
    [3922] = true, [2095] = true,
    [3923] = true, [2098] = true,
    [3925] = true, [2582] = true,
    [3926] = true, [2117] = true,
    [3927] = true, [1728] = true,
    [3931] = true, [2034] = true,
    [3937] = true, [2101] = true,
    [6114] = true, [6111] = true,
    [6115] = true, [6109] = true,
    [8692] = true, [8688] = true,
    [11126] = true, [11127] = true,
    [11133] = true, [11129] = true,
    [11205] = true, [11203] = true,
    [16075] = true, [16020] = true,
    [16099] = true, [16098] = true,
    [20257] = true, [20299] = true,

    -- PLANTS
    [28225] = true, [28228] = true,
    [28521] = true, [28567] = true,
    [28522] = true, [28568] = true,
    [28523] = true, [28571] = true,
    [28524] = true, [28572] = true,
    [28525] = true, [28573] = true,
    [28526] = true, [28574] = true,
    [28527] = true, [28575] = true,
    [28528] = true, [28576] = true,
    [28529] = true, [28577] = true,
    [28530] = true, [28578] = true,
    [28541] = true, [28614] = true,

    [28836] = true, [28702] = true,
    [28837] = true, [28763] = true,
    [28838] = true, [28764] = true,
    [28839] = true, [28765] = true,
    [28840] = true, [28767] = true,
    [28841] = true, [28771] = true,
    [28842] = true, [28775] = true,

    [28861] = true, [28682] = true,
    [28862] = true, [28683] = true,
    [28863] = true, [28684] = true,
    [28864] = true, [28690] = true,
    [28865] = true, [28691] = true,
    [28866] = true, [28692] = true,
    [28867] = true, [28693] = true,
    [28868] = true, [28697] = true,
    [28869] = true, [28698] = true,
    [28870] = true, [28699] = true,
    [28871] = true, [28700] = true,
    [28872] = true, [28701] = true,
    [28873] = true, [28703] = true,
    [28874] = true, [28751] = true,
    [28875] = true, [28752] = true,
    [28876] = true, [28753] = true,
    [28877] = true, [28754] = true,

    -- FLOORS / TAPESTRIES
    [28819] = true,
    [28585] = true,
    [28268] = true, [28269] = true, [28271] = true, [28272] = true, [28273] = true,
    [28245] = true, [28246] = true, [28247] = true, [28248] = true, [28249] = true,
    [28250] = true, [28252] = true,
    [28256] = true, [28257] = true, [28258] = true, [28259] = true, [28260] = true,

    [28655] = true, [28656] = true, [28657] = true, [28658] = true, [28659] = true,
    [28660] = true, [28661] = true, [28662] = true, [28663] = true, [28664] = true,
    [28665] = true, [28666] = true, [28667] = true, [28668] = true, [28669] = true,
    [28816] = true, [28817] = true, [28818] = true,

    [28280] = true,
}

local RUNE_POUCHES = {
    [28896] = true,
    [28897] = true,
    [28898] = true,
    [28899] = true,
    [28900] = true,
    [28901] = true,
    [28902] = true,
    [28903] = true
}

local ALLOWED_RUNES = {
    [2261] = true,
    [2262] = true,
    [2265] = true,
    [2266] = true,
    [2268] = true,
    [2269] = true,
    [2271] = true,
    [2273] = true,
    [2274] = true,
    [2277] = true,
    [2278] = true,
    [2279] = true,
    [2285] = true,
    [2286] = true,
    [2287] = true,
    [2288] = true,
    [2289] = true,
    [2290] = true,
    [2291] = true,
    [2292] = true,
    [2293] = true,
    [2295] = true,
    [2301] = true,
    [2302] = true,
    [2303] = true,
    [2304] = true,
    [2305] = true,
    [2308] = true,
    [2310] = true,
    [2311] = true,
    [2313] = true,
    [2315] = true,
    [2316] = true
}

-- Twist of Fate: bencao NATIVA id 6 (data/npc/scripts/Lorietta.lua e
-- outras 10 NPCs de templo ja vendem, so faltava o preco resolver - ver
-- modules_lua_patch.txt). O bit 5 do bitset<6> blessings (id 6 no Lua,
-- ja que a API subtrai 1) JA e tratado do jeito certo em
-- src/player.cpp Player::death() (regra oficial de Tibia):
--   - morreu pra outro player (attackerPlayer existe): so essa bencao e
--     removida, as outras 1-5 ficam intactas.
--   - morreu pra mob: as bencoes 1-5 sao resetadas, mas essa permanece
--     (ela so e "gasta" quando ha fator PvP envolvido).
--   - sem essa bencao: perde tudo, sempre (regra hardcore do servidor).
-- Esse comportamento e 100% automatico no core, chamado logo depois
-- desse onDeath (Creature::onDeath -> dropCorpse (dispara os
-- creaturescripts "death", incluindo esse arquivo) -> death()). Ou seja,
-- aqui so precisamos CONSULTAR hasBlessing(6) pra decidir se protege os
-- ITENS (extensao de vocês, nao existe na wiki oficial) - nao precisa
-- consumir/remover nada manualmente, o motor ja faz isso sozinho.
--
-- Critério usado pra "morreu pra outro player": igual ao que o C++ usa
-- pra decidir se reseta so o bit 5 (attackerPlayer = lastHitCreature),
-- que no Lua e exatamente o parametro `killer` (nao o mostDamageKiller).
local function isPvpKill(killer)
    return killer ~= nil and killer:isPlayer()
end

local function isRunePouch(item)
    return item and RUNE_POUCHES[item:getId()] == true and item:isContainer()
end

local function isAllowedRune(item)
    return item and ALLOWED_RUNES[item:getId()] == true
end

local function isStoreItem(item)
    return item and STORE_ITEMS[item:getId()] == true
end

local function containerHasStoreItem(container)
    if not container or not container:isContainer() then
        return false
    end

    for i = 0, container:getSize() - 1 do
        local item = container:getItem(i)
        if item then
            if isStoreItem(item) then
                return true
            end

            if item:isContainer() and containerHasStoreItem(item) then
                return true
            end
        end
    end

    return false
end

local function moveItemSafe(item, destination)
    if not item or not destination then
        return false
    end

    if not item:moveTo(destination) then
        item:remove()
        return false
    end

    return true
end

local function moveRunesFromRunePouchToCorpse(runePouch, corpse)
    if not runePouch or not runePouch:isContainer() or not corpse then
        return 0
    end

    local movedRunes = 0

    for i = runePouch:getSize() - 1, 0, -1 do
        local item = runePouch:getItem(i)

        if item and isAllowedRune(item) then
            if moveItemSafe(item, corpse) then
                movedRunes = movedRunes + 1
            end
        end
    end

    return movedRunes
end

local function dropRunesFromRunePouchesInside(item, corpse)
    if not item or not corpse then
        return 0
    end

    local movedRunes = 0

    if isRunePouch(item) then
        movedRunes = movedRunes + moveRunesFromRunePouchToCorpse(item, corpse)
        return movedRunes
    end

    if item:isContainer() then
        for i = item:getSize() - 1, 0, -1 do
            local insideItem = item:getItem(i)

            if insideItem then
                movedRunes = movedRunes + dropRunesFromRunePouchesInside(insideItem, corpse)
            end
        end
    end

    return movedRunes
end

-- Puxa recursivamente todo item de store que tiver dentro de `container`
-- (em qualquer nivel) e move (nunca clona) cada um direto pra
-- `safeDestination`, que fica com o player. Depois dessa chamada,
-- `container` e tudo que ainda estiver dentro dele nao tem mais nenhum
-- item de store - pode ir inteiro pro corpo sem risco de levar junto (e
-- sem risco de "proteger" loot normal so porque tinha um item de store
-- misturado).
local function pullStoreItemsOut(container, safeDestination)
    if not container or not container:isContainer() then
        return
    end

    for i = container:getSize() - 1, 0, -1 do
        local item = container:getItem(i)

        if item then
            if isStoreItem(item) then
                moveItemSafe(item, safeDestination)
            elseif item:isContainer() then
                pullStoreItemsOut(item, safeDestination)
            end
        end
    end
end

-- FIX (dupe do Sauron Backpack + exploit de "enche a bag de item de store
-- pra ela nunca dropar"):
--   - versao com clone: criava um item NOVO com o mesmo id pra carregar o
--     loot extraido, e so apagava o container original se ele ficasse
--     100% vazio - se sobrava item de store dentro, original E clone
--     coexistiam = dupe.
--   - versao "protege o container inteiro se tiver QUALQUER item de store
--     dentro": resolvia o dupe mas abria exploit - so encher a bag de
--     loot bom e colocar 1 item de store barato junto pra ela nunca mais
--     dropar nada.
--
-- Essa versao faz a separacao de verdade: primeiro PUXA (move, nunca
-- clona) cada item de store de dentro do container aninhado pra fora, de
-- volta pro container de fora (que fica com o player). Só depois disso o
-- container aninhado - ja sem nenhum item de store dentro, com o objeto
-- ORIGINAL, nunca um clone - vai inteiro pro corpo, com todo o resto do
-- loot normal dele intacto. So o item de store especifico fica protegido,
-- nao a bag inteira.
local function extractNonStoreLootFromContainer(sourceContainer, lootContainer)
    local hasLoot = false

    if not sourceContainer or not sourceContainer:isContainer() then
        return false
    end

    for i = sourceContainer:getSize() - 1, 0, -1 do
        local item = sourceContainer:getItem(i)

        if item then
            if isStoreItem(item) then
                -- Item store fica com o player.
            elseif item:isContainer() then
                pullStoreItemsOut(item, sourceContainer)

                if moveItemSafe(item, lootContainer) then
                    hasLoot = true
                end
            else
                if moveItemSafe(item, lootContainer) then
                    hasLoot = true
                end
            end
        end
    end

    return hasLoot
end

local function dropStoreContainerAsCommonBackpack(storeContainer, corpse)
    local commonBackpack = Game.createItem(COMMON_BACKPACK_ID, 1)
    if not commonBackpack then
        return false
    end

    local hasLoot = extractNonStoreLootFromContainer(storeContainer, commonBackpack)

    if hasLoot then
        if not moveItemSafe(commonBackpack, corpse) then
            return false
        end
    else
        commonBackpack:remove()
    end

    return true
end

local function isProtectedStoreItem(item)
    if not item then
        return false
    end

    if isStoreItem(item) then
        return true
    end

    if item:isContainer() and containerHasStoreItem(item) then
        return true
    end

    return false
end

function onDeath(player, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
    if player:hasFlag(PlayerFlag_NotGenerateLoot) then
        return true
    end

    -- Sacred Ward (Henricus): protecao total single-use, diferente da bless
    -- comum - ninguem perde nada, nem itens equipados, independente de
    -- skull ou de usar Amulet of Loss. Consumida na primeira morte: zera a
    -- storage aqui mesmo, no exato momento em que ela e usada, pra nao
    -- precisar resetar em login.lua nem em nenhum outro lugar separado.
    if player:getStorageValue(7824521) == 1 then
        player:setStorageValue(7824521, 0)
        return true
    end

    local isRedOrBlack = table.contains({SKULL_RED, SKULL_BLACK}, player:getSkull())

    -- Twist of Fate: se o player tem a bencao 6 e morreu pra outro
    -- player, ele nao perde nenhum item equipado nessa morte. A bencao
    -- em si e removida sozinha pelo motor logo em seguida (ver
    -- comentario acima da funcao isPvpKill) - nao mexemos em storage
    -- nem em hasBlessing/removeBlessing aqui.
    local twistOfFateProtectsItems = player:hasBlessing(6) and isPvpKill(killer)

    local amulet = player:getSlotItem(CONST_SLOT_NECKLACE)
    local hasAol = false

    if amulet and amulet:getId() == ITEM_AMULETOFLOSS and not isRedOrBlack then
        hasAol = true
        player:removeItem(ITEM_AMULETOFLOSS, 1, -1, false)
    end

    if not hasAol and not twistOfFateProtectsItems then
        for slot = CONST_SLOT_HEAD, CONST_SLOT_AMMO do
            local item = player:getSlotItem(slot)

            if item then
                dropRunesFromRunePouchesInside(item, corpse)

                if item:isContainer() and isStoreItem(item) then
                    dropStoreContainerAsCommonBackpack(item, corpse)

                elseif item:isContainer() and containerHasStoreItem(item) then
                    dropStoreContainerAsCommonBackpack(item, corpse)

                elseif isStoreItem(item) then
                    -- Item store equipado fica com o player.

                elseif isRedOrBlack then
                    moveItemSafe(item, corpse)

                else
                    if item:isContainer() then
                        moveItemSafe(item, corpse)
                    elseif math.random(100) <= ITEM_DROP_CHANCE then
                        moveItemSafe(item, corpse)
                    end
                end
            end
        end
    end

    if not player:getSlotItem(CONST_SLOT_BACKPACK) and not hasAol and not twistOfFateProtectsItems then
        player:addItem(ITEM_BAG, 1, false, CONST_SLOT_BACKPACK)
    end

    return true
end