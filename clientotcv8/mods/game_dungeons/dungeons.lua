Dungeons = {}

local dungeonWindow = nil
local rewardsWindow = nil
local infoWindow = nil

local DUNGEON_OPCODE = 147

local lastCooldownRemaining = 0
local lastDailyCount = 0
local lastDailyLimit = 5

local DIFFICULTY_COLORS = {
    ["Easy"] = "#3ddc3d",
    ["Medium"] = "#e8d94a",
    ["Hard"] = "#e8944a",
    ["Very Hard"] = "#e85a4a",
    ["Ultra Hard"] = "#c04ae8",
}

local function buildHowItWorksText(durationMinutes)
    return
    "A dungeon dura " .. (durationMinutes or 15) .. " minutos - se nao finalizar nesse tempo, todos que estiverem la dentro sao teleportados pra fora.\n\n" ..
    "Cooldown de 2 horas entre entradas.\n\n" ..
    "Limite diario de 5 entradas por jogador.\n\n" ..
    "Todo dia, apos o server save, voce comeca com 3 entradas gratis.\n\n" ..
    "A morte dentro da dungeon nao tem nenhuma protecao, voce perdera level, skills e itens normalmente.\n\n" ..
    "Entradas extras sao conseguidas atraves de drops de monstros PK.\n\n" ..
    "Cada jogador extra aumenta em 15% o poder dos monstros, ou seja, 2 jogadores aumenta 15%, 3 jogadores aumenta 45%, etc.\n\n" ..
    "Os mobs comuns tem xp e forca menores que os originais (versao enfraquecida), mas desenvolveram poderes especiais perigosos - cuidado com as waves.\n\n" ..
    "O boss tem a forca media de 5 monstros daquele tipo, alem de mecanicas adicionais e waves muito poderosas.\n\n" ..
    "Um contador de kills e um temporizador aparecem no topo da tela durante a dungeon, pra voce se orientar melhor."
end

local dungeonsData = {
    {
        id = 1,
        name = "Minotaur Madness",
        image = "/images/dungeons/dungeonmap1",
        available = true,
        difficulty = "Easy",
        starIcon = "star_green",
        starCount = 1,
        requiredLevel = 30,
        minPlayers = 1,
        maxPlayers = 5,
        monsters = "Dungeon Minotaur, Dungeon Minotaur Guard, Dungeon Minotaur Mage, Dungeon Minotaur Archer, Minotaur King (boss)",
        mobCount = "~150 Minotaurs em media",
        puzzle = "Labirinto: existem posicoes amaldicoadas escondidas pelo caminho. Pisar em uma te teleporta de volta pro inicio.",
        bossMechanic = "Minotaur King fica invulneravel ao chegar em 50% de vida e invoca um Dungeon Crystal. Destrua o cristal para poder ataca-lo de novo.",
        rewards = {
            { id = 3043, count = 1, name = "Crystal Coin" },
            { id = 26269, count = 1, name = "Dungeon Ticket" },
            { id = 25713, count = 5, name = "Slot Coin" },
            { id = 25752, count = 1, name = "Exp Boost (1h)" },
            { id = 25754, count = 1, name = "Skill Boost (1h)" },
            { id = 3370, count = 1, name = "Knight Armor" },
            { id = 3371, count = 1, name = "Knight Legs" },
            { id = 3357, count = 1, name = "Plate Armor" },
            { id = 3557, count = 1, name = "Plate Legs" },
            { id = 3320, count = 1, name = "Fire Axe" },
            { id = 26288, count = 1, name = "Greater Healing Gem" },
            { id = 26289, count = 1, name = "Sacred Healing Gem" },
            { id = 26290, count = 1, name = "Healing Gem" },
            { id = 25798, count = 1, name = "Traditional Sai" },
            { id = 3070, count = 1, name = "Moonlight Rod" },
            { id = 3075, count = 1, name = "Wand of Dragon Breath" },
            { id = 10387, count = 1, name = "Zaoan Legs" },
            { id = 10386, count = 1, name = "Zaoan Shoes" },
            { id = 8043, count = 1, name = "Focus Cape" },
        },
    },
    {
        id = 2,
        name = "Forgotten Heros",
        image = "/images/dungeons/dungeonmap2",
        available = true,
        difficulty = "Medium",
        starIcon = "star_yellow",
        starCount = 2,
        requiredLevel = 60,
        minPlayers = 1,
        maxPlayers = 5,
        monsters = "Forgotten Hero, Forgotten Monk, Forgotten Priestess, Dungeon Crystal (puzzle), Soulless Hero (boss), Soulless Priestess (invocados)",
        mobCount = "~80 Heros em media",
        puzzle = "4 Dungeon Crystal bloqueiam corredores estreitos no caminho. Precisa destruir todos para conseguir passar.",
        bossMechanic = "Soulless Hero nunca fica invulneravel, mas invoca 4 Soulless Priestess aos 60% e aos 20% de vida. Enquanto alguma estiver viva, ele se cura com o tempo - mate as priestess rapido.",
        rewards = {
            { id = 3043, count = 3, name = "Crystal Coin" },
            { id = 26269, count = 1, name = "Dungeon Ticket" },
            { id = 25713, count = 5, name = "Slot Coin" },
            { id = 25752, count = 1, name = "Exp Boost (1h)" },
            { id = 25754, count = 1, name = "Skill Boost (1h)" },
            { id = 3381, count = 1, name = "Crown Armor" },
            { id = 26283, count = 1, name = "Fury Gem" },
            { id = 26284, count = 1, name = "Death Gem" },
            { id = 26285, count = 1, name = "Earth Gem" },
            { id = 26286, count = 1, name = "Light Gem" },
            { id = 26287, count = 1, name = "Might Gem" },
            { id = 3382, count = 1, name = "Crown Legs" },
            { id = 3419, count = 1, name = "Crown Shield" },
            { id = 3072, count = 1, name = "Wand of Decay" },
            { id = 3069, count = 1, name = "Necrotic Rod" },
            { id = 25800, count = 1, name = "Pair of Iron Fists" },
            { id = 3567, count = 1, name = "Blue Robe" },
            { id = 3386, count = 1, name = "Dragon Scale Mail" },
            { id = 8063, count = 1, name = "Paladin Armor" },
        },
    },
    {
        id = 3,
        name = "Savage Natures",
        image = "/images/dungeons/dungeonmap3",
        available = true,
        difficulty = "Hard",
        starIcon = "star_orange",
        starCount = 3,
        requiredLevel = 90,
        minPlayers = 1,
        maxPlayers = 5,
        monsters = "Savage Hydra, Savage Spawn, Dungeon Crystal (fase do boss), Unconquerable Hydra (boss)",
        mobCount = "~50 Hydras em media",
        puzzle = "Nasce 1 barril por jogador que entrou. Leve todos ate as marcacoes da sala final para liberar o teleporte do boss.",
        bossMechanic = "Unconquerable Hydra fica invulneravel ao chegar em 50% de vida e invoca 4 Dungeon Crystal. Destrua todos os cristais para poder ataca-la de novo.",
        rewards = {
            { id = 3043, count = 5, name = "Crystal Coin" },
            { id = 26269, count = 1, name = "Dungeon Ticket" },
            { id = 25713, count = 5, name = "Slot Coin" },
            { id = 25752, count = 1, name = "Exp Boost (1h)" },
            { id = 25754, count = 1, name = "Skill Boost (1h)" },
            { id = 3360, count = 1, name = "Golden Armor" },
            { id = 26281, count = 1, name = "Vitality Gem" },
            { id = 26282, count = 1, name = "Essence Gem" },
            { id = 16118, count = 1, name = "Glacial Rod" },
            { id = 16115, count = 1, name = "Wand of Everblazing" },
            { id = 8094, count = 1, name = "Wand of Voodoo" },
            { id = 8082, count = 1, name = "Underworld Rod" },
            { id = 3364, count = 1, name = "Golden Legs" },
            { id = 14247, count = 1, name = "Ornate Crossbow" },
        },
    },
    {
        id = 4,
        name = "The Sealed Knowledge",
        image = "/images/dungeons/dungeonmap4",
        available = true,
        difficulty = "Very Hard",
        starIcon = "star_orange",
        starCount = 4,
        requiredLevel = 120,
        minPlayers = 1,
        maxPlayers = 5,
        durationMinutes = 30, -- essa dungeon e de 30 minutos, nao 15
        monsters = "Madness Warlock, Lunatic Infernalist, Corrupted Yalahari (guardiao da sala do boss)",
        mobCount = "~70 cultistas em media",
        puzzle = "O Corrupted Yalahari (~15 mil de vida) guarda a sala do boss - ao morrer, abre um teleporte onde caiu. Mas so e possivel atravessar esse teleporte depois de tambem derrotar 80% dos mobs comuns da sala.",
        bossMechanic = "Insane Zarabustor nasce invulneravel: destrua o Dark Knowledge Book para poder ataca-lo. O livro renasce sozinho a cada 3 minutos, mesmo que voce nao tenha destruido o anterior. A cada 2 minutos o boss tambem invoca de 2 a 4 Lunatic Infernalist, independente do livro.",
        rewards = {
            { id = 3043, count = 7, name = "Crystal Coin" },
            { id = 26269, count = 1, name = "Dungeon Ticket" },
            { id = 26288, count = 1, name = "Greater Healing Gem" },
            { id = 26289, count = 1, name = "Sacred Healing Gem" },
            { id = 26290, count = 1, name = "Healing Gem" },
            { id = 26283, count = 1, name = "Fury Gem" },
            { id = 26284, count = 1, name = "Death Gem" },
            { id = 26285, count = 1, name = "Earth Gem" },
            { id = 26286, count = 1, name = "Light Gem" },
            { id = 26287, count = 1, name = "Might Gem" },
            { id = 8102, count = 1, name = "Emerald Sword" },
            { id = 8096, count = 1, name = "Hellforged Axe" },
            { id = 8100, count = 1, name = "Obsidian Truncheon" },
            { id = 8026, count = 1, name = "Warsinger Bow" },
            { id = 8090, count = 1, name = "Spellbook of Dark Mysteries" },
        },
    },
    {
        id = 5,
        name = "Flesh Feast",
        image = "/images/dungeons/dungeonmap5",
        available = true,
        difficulty = "Ultra Hard",
        starIcon = "star_orange",
        starCount = 5,
        lastStarIcon = "star_red", -- ultima estrela usa o icone vermelho dedicado
        requiredLevel = 150,
        minPlayers = 1,
        maxPlayers = 5,
        durationMinutes = 30, -- essa dungeon e de 30 minutos, nao 15
        monsters = "Hungry Dark Torturer, Voracious Destroyer, Insatiable Fury",
        mobCount = "~70 criaturas em media",
        puzzle = "As criaturas dropam Putrid Meat. Cada jogador precisa depositar 5 no bazin de entrada para poder acessar a sala do boss.",
        bossMechanic = "The Hungry Abyss nasce invulneravel e invoca 2 servos. Mate-os, pegue a Rotten Meat que eles dropam e alimente os 2 bazins da sala pra deixa-lo vulneravel. Apos 2 minutos ele invoca novamente e o ciclo se repete - e um x1 brabo entre boss e grupo.",
        rewards = {
            { id = 3043, count = 10, name = "Crystal Coin" },
            { id = 26269, count = 2, name = "Dungeon Ticket" },
            { id = 26288, count = 1, name = "Greater Healing Gem" },
            { id = 26289, count = 1, name = "Sacred Healing Gem" },
            { id = 26290, count = 1, name = "Healing Gem" },
            { id = 26283, count = 1, name = "Fury Gem" },
            { id = 26284, count = 1, name = "Death Gem" },
            { id = 26285, count = 1, name = "Earth Gem" },
            { id = 26286, count = 1, name = "Light Gem" },
            { id = 26287, count = 1, name = "Might Gem" },
            { id = 8060, count = 1, name = "Master Archer's Armor" },
            { id = 8053, count = 1, name = "Fireborn Giant Armor" },
            { id = 8062, count = 1, name = "Robe of the Underworld" },
            { id = 10385, count = 1, name = "Zaoan Helmet" },
            { id = 26297, count = 1, name = "Merudri Nanbando" },
            { id = 16104, count = 1, name = "Gill Gugel" },
            { id = 25039, count = 1, name = "Feast Quiver" },
        },
    },
    { id = 6, name = "Dungeon 6", image = "", available = false },
}

local function formatCooldown(seconds)
    if not seconds or seconds <= 0 then
        return "2h"
    end

    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)

    if hours > 0 then
        return hours .. "h " .. minutes .. "m"
    end

    return minutes .. "m"
end

-- lastStarIcon (opcional): nome de um icone diferente usado SOMENTE na
-- ultima estrela renderizada, pra destacar a dungeon de tier mais alto
-- (ex: "star_red" na 5a estrela da Ultra Hard)
local function fillStars(panel, iconName, count, lastStarIcon)
    panel:destroyChildren()
    for i = 1, (count or 0) do
        local star = g_ui.createWidget('UIWidget', panel)
        local icon = (i == count and lastStarIcon) or iconName or 'star_green'
        star:setImageSource('/images/dungeons/' .. icon .. '.png')
        star:setWidth(14)
        star:setHeight(14)
    end
end

function Dungeons.init()
    connect(g_game, { onGameStart = Dungeons.onGameStart, onGameEnd = Dungeons.onGameEnd })
    if g_game.isOnline() then
        Dungeons.onGameStart()
    end
end

function Dungeons.terminate()
    disconnect(g_game, { onGameStart = Dungeons.onGameStart, onGameEnd = Dungeons.onGameEnd })
    Dungeons.closeRewards()
    Dungeons.closeInfo()
    if dungeonWindow then
        dungeonWindow:destroy()
        dungeonWindow = nil
    end
end

function Dungeons.onGameStart()
    local protocol = g_game.getProtocolGame()
    if protocol then
        protocol:registerExtendedOpcode(DUNGEON_OPCODE, Dungeons.onExtendedOpcode)
    end
end

function Dungeons.onGameEnd()
    Dungeons.closeRewards()
    Dungeons.closeInfo()
    Dungeons.toggle(false)
end

-- "open|cooldownRemaining|dailyCount|dailyLimit" - manda os 3
-- numeros junto com o open, sem precisar de um pedido separado
function Dungeons.onExtendedOpcode(protocol, opcode, buffer)
    if opcode ~= DUNGEON_OPCODE then
        return
    end

    local parts = string.split(buffer, "|")
    if parts[1] ~= "open" then
        return
    end

    lastCooldownRemaining = tonumber(parts[2]) or 0
    lastDailyCount = tonumber(parts[3]) or 0
    lastDailyLimit = tonumber(parts[4]) or 5

    Dungeons.toggle(true)
end

function Dungeons.toggle(show)
    if show == nil then
        show = not (dungeonWindow and dungeonWindow:isVisible())
    end

    if not dungeonWindow then
        dungeonWindow = g_ui.displayUI('dungeons')

        local rootSize = rootWidget:getSize()
        local windowSize = dungeonWindow:getSize()
        local x = math.floor((rootSize.width - windowSize.width) / 2)
        local y = math.floor((rootSize.height - windowSize.height) / 2)
        dungeonWindow:setPosition({ x = x, y = y })
    end

    if show then
        Dungeons.fillCards() -- atualiza cooldown/limite diario toda vez que abre
        dungeonWindow:setVisible(true)
        dungeonWindow:raise()
        dungeonWindow:focus()
    else
        dungeonWindow:setVisible(false)
        Dungeons.closeRewards()
        Dungeons.closeInfo()
    end
end

function Dungeons.fillCards()
    local cardsPanel = dungeonWindow:recursiveGetChildById('cardsPanel')
    cardsPanel:destroyChildren()

    local row1 = g_ui.createWidget('DungeonCardRow', cardsPanel)
    local row2 = g_ui.createWidget('DungeonCardRow', cardsPanel)

    for index, dungeon in ipairs(dungeonsData) do
        local parentRow = index <= 3 and row1 or row2
        local card = g_ui.createWidget('DungeonCard', parentRow)

        local mapFrame = card:getChildById('mapFrame')
        local mapImage = mapFrame:getChildById('mapImage')
        local lockIcon = mapFrame:getChildById('lockIcon')
        local infoButton = mapFrame:getChildById('infoButton')

        local nameLabel = card:getChildById('nameLabel')
        local soonTag = card:getChildById('soonTag')

        local difficultyLabel = card:recursiveGetChildById('difficultyLabel')
        local starsPanel = card:recursiveGetChildById('starsPanel')
        local levelLabel = card:recursiveGetChildById('levelLabel')
        local playersLabel = card:recursiveGetChildById('playersLabel')
        local cooldownLabel = card:recursiveGetChildById('cooldownLabel')
        local dailyLimitLabel = card:recursiveGetChildById('dailyLimitLabel')
        local difficultyRow = card:getChildById('difficultyRow')
        local levelRow = card:getChildById('levelRow')
        local playersRow = card:getChildById('playersRow')
        local cooldownRow = card:getChildById('cooldownRow')
        local dailyLimitRow = card:getChildById('dailyLimitRow')
        local rewardsButton = card:getChildById('rewardsButton')
        local joinButton = card:getChildById('joinButton')

        nameLabel:setText(dungeon.name)

        if dungeon.available then
            mapImage:setVisible(true)
            mapImage:setImageSource(dungeon.image)
            lockIcon:setVisible(false)
            infoButton:setVisible(true)

            nameLabel:setVisible(true)
            soonTag:setVisible(false)

            local color = DIFFICULTY_COLORS[dungeon.difficulty] or "#ffd700"
            difficultyLabel:setText("Difficulty: " .. dungeon.difficulty)
            difficultyLabel:setColor(color)
            difficultyRow:setVisible(true)
            fillStars(starsPanel, dungeon.starIcon, dungeon.starCount, dungeon.lastStarIcon)

            levelRow:setVisible(true)
            levelLabel:setText("Level: " .. dungeon.requiredLevel)

            playersRow:setVisible(true)
            playersLabel:setText(dungeon.minPlayers .. " - " .. dungeon.maxPlayers .. " Players")

            cooldownRow:setVisible(true)
            cooldownLabel:setText("Cooldown: 2h")

            dailyLimitRow:setVisible(true)
            dailyLimitLabel:setText("Limite diario: 5")

            rewardsButton:setVisible(true)
            rewardsButton.onClick = function()
                Dungeons.openRewards(dungeon)
            end

            joinButton:setVisible(true)
            joinButton.onClick = function()
                Dungeons.join(dungeon.id)
            end

            infoButton.onClick = function()
                Dungeons.openInfo(dungeon)
            end
        else
            mapImage:setVisible(false)
            lockIcon:setVisible(true)
            infoButton:setVisible(false)

            nameLabel:setVisible(false)
            soonTag:setVisible(true)

            difficultyRow:setVisible(false)
            levelRow:setVisible(false)
            playersRow:setVisible(false)
            cooldownRow:setVisible(false)
            dailyLimitRow:setVisible(false)
            rewardsButton:setVisible(false)
            joinButton:setVisible(false)
        end
    end
end

function Dungeons.join(dungeonId)
    local protocol = g_game.getProtocolGame()
    if not protocol then
        return
    end

    protocol:sendExtendedOpcode(DUNGEON_OPCODE, "join|" .. dungeonId)
    Dungeons.toggle(false)
end

-- ------------------------------------------------------------
-- Janela de rewards (botao "Rewards" do card)
-- ------------------------------------------------------------
function Dungeons.openRewards(dungeon)
    Dungeons.closeRewards()

    rewardsWindow = g_ui.createWidget('DungeonRewardsWindow', rootWidget)
    rewardsWindow:raise()
    rewardsWindow:focus()

    local rootSize = rootWidget:getSize()
    local windowSize = rewardsWindow:getSize()
    rewardsWindow:setPosition({
        x = math.floor((rootSize.width - windowSize.width) / 2),
        y = math.floor((rootSize.height - windowSize.height) / 2),
    })

    local title = rewardsWindow:getChildById('rewardsTitle')
    if title then
        title:setText(dungeon.name .. " Rewards")
    end

    local rows = {
        rewardsWindow:getChildById('rewardsRow1'),
        rewardsWindow:getChildById('rewardsRow2'),
        rewardsWindow:getChildById('rewardsRow3'),
    }

    for _, row in ipairs(rows) do
        row:destroyChildren()
    end

    local rewardsList = dungeon.rewards or {}
    for index, reward in ipairs(rewardsList) do
        local rowIndex = math.ceil(index / 10)
        local row = rows[rowIndex]
        if row then
            local itemWidget = g_ui.createWidget('DungeonRewardItem', row)
            itemWidget:setItemId(reward.id)
            itemWidget:setItemCount(reward.count or 1)
            itemWidget:setTooltip(reward.name or '')
        end
    end
end

function Dungeons.closeRewards()
    if rewardsWindow then
        rewardsWindow:destroy()
        rewardsWindow = nil
    end
end

-- ------------------------------------------------------------
-- Janela de info (botao "?" do card) - monstros/puzzle/boss
-- ------------------------------------------------------------
function Dungeons.openInfo(dungeon)
    Dungeons.closeInfo()

    infoWindow = g_ui.createWidget('DungeonInfoWindow', rootWidget)
    infoWindow:raise()
    infoWindow:focus()

    local rootSize = rootWidget:getSize()
    local windowSize = infoWindow:getSize()
    infoWindow:setPosition({
        x = math.floor((rootSize.width - windowSize.width) / 2),
        y = math.floor((rootSize.height - windowSize.height) / 2),
    })

    local title = infoWindow:getChildById('infoTitle')
    if title then
        title:setText(dungeon.name .. " - Info")
    end

    local monsters = infoWindow:getChildById('infoMonsters')
    if monsters then
        monsters:setText(dungeon.monsters or '-')
    end

    local mobCount = infoWindow:getChildById('infoMobCount')
    if mobCount then
        mobCount:setText(dungeon.mobCount or '-')
    end

    local puzzle = infoWindow:getChildById('infoPuzzle')
    if puzzle then
        puzzle:setText(dungeon.puzzle or '-')
    end

    local boss = infoWindow:getChildById('infoBoss')
    if boss then
        boss:setText(dungeon.bossMechanic or '-')
    end

    local how = infoWindow:getChildById('infoHow')
    if how then
        how:setText(buildHowItWorksText(dungeon.durationMinutes or 15))
    end
end

function Dungeons.closeInfo()
    if infoWindow then
        infoWindow:destroy()
        infoWindow = nil
    end
end