QuestItemLog = QuestItemLog or {}

QuestItemLog.config = {
    enabled = true,

    logDir = "data/auditoria_logs/quests",

    -- true = um arquivo por dia (2026-09-21.txt) | false = tudo num arquivo so
    dailyFile = true,
    singleFileName = "quest_items.txt",

    -- Qualquer script cujo caminho contenha um desses trechos conta como quest
    questPaths = {
        "/quests/",
        "/quest/",
    },

    -- Arquivos avulsos que tambem devem logar (trecho do caminho)
    extraFiles = {
        "myproject_customs/mystic_bag.lua",
        "myproject_customs/bags.lua",
        "chests_myproject/key_chest.lua",
    },

    -- Arquivos que NUNCA logam, mesmo estando numa pasta de quest
    ignoreFiles = {
    },

    -- Nome da raridade quando o valor salvo no item e numerico
    -- mesmos tiers usados em item:applyRarity(tier)
    rarityNames = {
        [1] = "Common",
        [2] = "Rare",
        [3] = "Epic",
        [4] = "Legendary",
    },

    maxStackDepth = 25,
}

local cfg = QuestItemLog.config

-- ============================================================
-- Deteccao de origem (pilha de chamadas)
-- ============================================================

local function containsAny(str, list)
    for _, pattern in ipairs(list) do
        if str:find(pattern, 1, true) then
            return true
        end
    end
    return false
end

function QuestItemLog.findQuestSource()
    if not debug or not debug.getinfo then
        return nil
    end

    for level = 2, cfg.maxStackDepth do
        local info = debug.getinfo(level, "S")
        if not info then
            break
        end

        local src = info.source
        if src and src:sub(1, 1) == "@" then
            src = src:sub(2):gsub("\\", "/")
            if not containsAny(src, cfg.ignoreFiles)
                and (containsAny(src, cfg.questPaths) or containsAny(src, cfg.extraFiles)) then
                return src
            end
        end
    end
    return nil
end

-- ============================================================
-- Descricao de itens / raridade
-- ============================================================

local RARITY_GETTERS = {"getRarity", "getRarityLevel", "getRarityId", "getRarityTier"}

function QuestItemLog.getRarity(item)
    local ok, value = pcall(function()
        for _, getter in ipairs(RARITY_GETTERS) do
            if item[getter] then
                return item[getter](item)
            end
        end
        if item.getCustomAttribute then
            return item:getCustomAttribute("rarity")
        end
        return nil
    end)

    if not ok or value == nil or value == 0 or value == "" then
        return nil
    end

    if type(value) == "number" then
        return cfg.rarityNames[value] or ("Raridade " .. value)
    end
    return tostring(value)
end

local function describeItem(item, parentName)
    local count = 1
    pcall(function() count = math.max(1, item:getCount()) end)

    local text = string.format("Item: %dx %s (ID %d) | Raridade: %s",
        count, item:getName(), item:getId(), QuestItemLog.getRarity(item) or "nenhuma")

    if parentName then
        text = text .. " | Dentro de: " .. parentName
    end
    return text
end

local function collectLines(item, lines, parentName)
    lines[#lines + 1] = describeItem(item, parentName)

    local isContainer = false
    pcall(function() isContainer = item:isContainer() end)
    if not isContainer then
        return
    end

    local size = 0
    pcall(function() size = item:getSize() end)
    local myName = item:getName()
    for i = size - 1, 0, -1 do
        local child = item:getItem(i)
        if child then
            collectLines(child, lines, myName)
        end
    end
end

-- Recebe item (userdata) ou tabela de itens, devolve lista de linhas
function QuestItemLog.buildLines(items)
    if type(items) == "userdata" then
        items = {items}
    end

    local lines = {}
    if type(items) == "table" then
        for _, item in ipairs(items) do
            if item then
                collectLines(item, lines, nil)
            end
        end
    end
    return lines
end

-- ============================================================
-- Escrita no arquivo
-- ============================================================

local function worldName()
    local ok, name = pcall(configManager.getString, configKeys.SERVER_NAME)
    return (ok and name) or "?"
end

local function playerInfo(player)
    local ip = "?"
    pcall(function() ip = Game.convertIpToString(player:getIp()) end)

    local pos = player:getPosition()
    return string.format("%s (GUID %d, Conta %d, IP %s) | Pos: %d,%d,%d",
        player:getName(), player:getGuid(), player:getAccountId(), ip, pos.x, pos.y, pos.z)
end

-- logDir opcional: permite outros sistemas (dungeons etc.) gravarem
-- em pasta propria usando a mesma formatacao
function QuestItemLog.write(text, logDir)
    local dir = logDir or cfg.logDir
    if dir:sub(-1) ~= "/" then
        dir = dir .. "/"
    end
    local fileName = cfg.dailyFile and (os.date("%Y-%m-%d") .. ".txt") or cfg.singleFileName
    local path = dir .. fileName

    local file = io.open(path, "a")
    if not file then
        print("[QuestItemLog] ERRO: nao foi possivel abrir " .. path .. " - a pasta existe?")
        return false
    end

    file:write(text)
    file:close()
    return true
end

function QuestItemLog.writeLines(player, lines, source, status, logDir)
    if not player or #lines == 0 then
        return
    end

    local header = string.format("[%s] [%s] %s", os.date("%d/%m/%Y %H:%M:%S"), worldName(), playerInfo(player))
    local footer = " | Origem: " .. (source or "manual") .. (status and (" | " .. status) or "")

    local out = {}
    for _, line in ipairs(lines) do
        out[#out + 1] = header .. " | " .. line .. footer .. "\n"
    end
    QuestItemLog.write(table.concat(out), logDir)
end

-- API manual
function QuestItemLog.log(player, items, source, logDir)
    if not cfg.enabled then
        return
    end
    local ok, err = pcall(function()
        QuestItemLog.writeLines(player, QuestItemLog.buildLines(items), source or "manual", nil, logDir)
    end)
    if not ok then
        print("[QuestItemLog] " .. tostring(err))
    end
end

local function safe(fn)
    local ok, err = pcall(fn)
    if not ok then
        print("[QuestItemLog] " .. tostring(err))
    end
end

function QuestItemLog.getOwner(container)
    local ok, owner = pcall(function()
        local top = container:getTopParent()
        return top and Player(top) or nil
    end)
    return ok and owner or nil
end

-- ============================================================
-- Hooks (guardam os originais uma vez so, reload nao duplica)
-- ============================================================

if not QuestItemLog._orig then
    QuestItemLog._orig = {
        playerAddItem = Player.addItem,
        playerAddItemEx = Player.addItemEx,
        containerAddItem = Container and Container.addItem,
        containerAddItemEx = Container and Container.addItemEx,
    }
end

local orig = QuestItemLog._orig

-- player:addItem(itemId, count, ...)
function Player.addItem(self, ...)
    local source = cfg.enabled and QuestItemLog.findQuestSource()
    local itemId, count = ...
    local result = orig.playerAddItem(self, ...)

    if source then
        safe(function()
            if result then
                QuestItemLog.writeLines(self, QuestItemLog.buildLines(result), source)
            else
                QuestItemLog.writeLines(self,
                    {string.format("Item: %sx %s", tostring(count or 1), tostring(itemId))},
                    source, "ENTREGA FALHOU (sem cap/espaco?)")
            end
        end)
    end
    return result
end

-- player:addItemEx(item, ...)
-- descreve ANTES de entregar: item stackavel pode ser fundido e liberado
function Player.addItemEx(self, ...)
    local source = cfg.enabled and QuestItemLog.findQuestSource()
    local item = ...
    local lines
    if source then
        safe(function() lines = QuestItemLog.buildLines(item) end)
    end

    local ret = orig.playerAddItemEx(self, ...)

    if source and lines then
        safe(function()
            if ret == RETURNVALUE_NOERROR then
                QuestItemLog.writeLines(self, lines, source)
            else
                QuestItemLog.writeLines(self, lines, source, "ENTREGA FALHOU (ret " .. tostring(ret) .. ")")
            end
        end)
    end
    return ret
end

-- container:addItem(...) - so loga se o container estiver com um player
-- (bag solta sendo montada antes do addItemEx nao loga duplicado)
if orig.containerAddItem then
    function Container.addItem(self, ...)
        local source = cfg.enabled and QuestItemLog.findQuestSource()
        local result = orig.containerAddItem(self, ...)

        if source and result then
            safe(function()
                local owner = QuestItemLog.getOwner(self)
                if owner then
                    QuestItemLog.writeLines(owner, QuestItemLog.buildLines(result), source)
                end
            end)
        end
        return result
    end
end

if orig.containerAddItemEx then
    function Container.addItemEx(self, ...)
        local source = cfg.enabled and QuestItemLog.findQuestSource()
        local item = ...
        local owner, lines
        if source then
            safe(function()
                owner = QuestItemLog.getOwner(self)
                if owner then
                    lines = QuestItemLog.buildLines(item)
                end
            end)
        end

        local ret = orig.containerAddItemEx(self, ...)

        if owner and lines and ret == RETURNVALUE_NOERROR then
            safe(function() QuestItemLog.writeLines(owner, lines, source) end)
        end
        return ret
    end
end

print(">> QuestItemLog carregado (" ..
    ((debug and debug.getinfo) and "interceptacao automatica ativa" or "SEM debug lib: apenas modo manual") .. ")")