local function setStoredOutfit(player, storedLookType, storedLookAddons, storedLookWings, storedLookAura, storedLookShader)
    local playerOutfit = player:getOutfit()
    
    if storedLookType > 0 then
        playerOutfit.lookType = storedLookType
    end
    if storedLookAddons > 0 then
        playerOutfit.lookAddons = storedLookAddons
    end
    if storedLookWings > 0 then
        playerOutfit.lookWings = storedLookWings
    end
    if storedLookAura > 0 then
        playerOutfit.lookAura = storedLookAura
    end
    if storedLookShader > 0 then
        playerOutfit.lookShader = storedLookShader
    end
    
    player:setOutfit(playerOutfit)
end

local events = {
    'TutorialCockroach',
    'ElementalSpheresOverlords',
    'BigfootBurdenVersperoth',
    'BigfootBurdenWarzone',
    'BigfootBurdenWeeper',
    'BigfootBurdenWiggler',
    'SvargrondArenaKill',
    'NewFrontierShardOfCorruption',
    'NewFrontierTirecz',
    'ServiceOfYalaharDiseasedTrio',
    'ServiceOfYalaharAzerus',
    'ServiceOfYalaharQuaraLeaders',
    'BloodBrothersBossKill',
    'InquisitionBosses',
    'InquisitionUngreez',
    'KillingInTheNameOfKills',
    'MastersVoiceServants',
    'SecretServiceBlackKnight',
    'ThievesGuildNomad',
    'WotELizardMagistratus',
    'WotELizardNoble',
    'WotEKeeper',
    'WotEBosses',
    'WotEZalamon',
    'PlayerDeath',
    'AdvanceSave',
    'AdvanceRookgaard',
    'PythiusTheRotten',
    'DropLoot'
}

-- SISTEMA DE BATTLEPASS RESET POR SEASON
local STORAGE_BATTLEPASS_SEASON = 1005231 -- storage que guarda qual season o player ja resetou
local CURRENT_BATTLEPASS_SEASON = 3 -- muda esse valor toda vez que uma nova temporada comecar

function onLogin(player)
    local playerId = player:getGuid()
    local serverName = configManager.getString(configKeys.SERVER_NAME)
    local loginStr = "Welcome to " .. serverName .. "!"
    
    if player:getLastLoginSaved() <= 0 then
        loginStr = loginStr .. " Please choose your outfit."
        player:sendOutfitWindow()

        local startStorageKey = 110000
        local endStorageKey = 110200
        local resetStorage = false

        for storageKey = startStorageKey, endStorageKey do
            if player:getStorageValue(storageKey) == -1 then
                resetStorage = true
                break
            end
        end

        if resetStorage then
            for storageKey = startStorageKey, endStorageKey do
                player:setStorageValue(storageKey, 0)
            end
        end
    else
        loginStr = string.format("Your last visit in %s: %s.", serverName, os.date("%d %b %Y %X", player:getLastLoginSaved()))
    end
    
    player:sendTextMessage(MESSAGE_STATUS_DEFAULT, loginStr)

    -- MENSAGEM DE PATCH NOTES / CLIENT
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "[PATCH NOTES] Confira as novidades e correcoes do dia no Discord/site antes de jogar.")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "[ATENCAO] E necessario atualizar o client para evitar bugs visuais, erros de sprites ou problemas ao jogar.")
    --player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "[DOUBLE REGEN EVENT] Server Save de 11/09 - Server Save de 14/09")

    -- SISTEMA DE ENVIAR MENSAGEM EM RED PRA GUILD TODA QUANDO LOGIN
    local guild = player:getGuild()
    if not guild then
        player:loadCustomGuild()
        guild = player:getGuild()
    end

    if guild then
        local motd = guild:getMotd()
        if motd and motd ~= "" then
            player:sendTextMessage(MESSAGE_STATUS_CONSOLE_RED, "[" .. guild:getName() .. "] " .. motd)
        end
    end
    -- SISTEMA DE ENVIAR MENSAGEM EM RED PRA GUILD TODA QUANDO LOGIN

    local ghostStatus = player:getStorageValue(2321)

    if ghostStatus == 1 then
        player:setGhostMode(true)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You are invisible (Ghost mode active).")
    elseif ghostStatus == -1 then
        player:setGhostMode(false)
    end
    
    local resultId = db.storeQuery("SELECT wings_id, shader_id, aura_id FROM players WHERE id = " .. playerId)
    if resultId ~= false then
        local wingsId = result.getDataInt(resultId, "wings_id")
        local shaderId = result.getDataInt(resultId, "shader_id")
        local auraId = result.getDataInt(resultId, "aura_id")
        result.free(resultId)

        local outfit = player:getOutfit()
        outfit.lookWings = wingsId or outfit.lookWings
        outfit.lookShader = shaderId or outfit.lookShader
        outfit.lookAura = auraId or outfit.lookAura
        player:setOutfit(outfit)
    end
    
    local storedLookType = player:getStorageValue(709919)
    local storedLookAddons = player:getStorageValue(709920)
    local storedLookWings = player:getStorageValue(709921)
    local storedLookAura = player:getStorageValue(709922)
    local storedLookShader = player:getStorageValue(709923)

    if storedLookType > 0 or storedLookAddons > 0 or storedLookWings > 0 or storedLookAura > 0 or storedLookShader > 0 then
        setStoredOutfit(player, storedLookType, storedLookAddons, storedLookWings, storedLookAura, storedLookShader)
    end

    for i = 1, #events do
        player:registerEvent(events[i])
    end
	
    if player:getStorageValue(STORAGEVALUE_EVENTS) >= 1 then
        player:teleportTo(player:getTown():getTemplePosition())
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        player:setStorageValue(STORAGEVALUE_EVENTS, 0)
    end

    if Game.getStorageValue(GlobalStorage.FuryGates, 9710) == 1 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Fury Gate is on Venore Today.')
    elseif Game.getStorageValue(GlobalStorage.FuryGates, 9711) == 2 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Fury Gate is on Abdendriel Today.')
    elseif Game.getStorageValue(GlobalStorage.FuryGates, 9712) == 3 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Fury Gate is on Thais Today.')
    elseif Game.getStorageValue(GlobalStorage.FuryGates, 9713) == 4 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Fury Gate is on Carlin Today.')
    elseif Game.getStorageValue(GlobalStorage.FuryGates, 9714) == 5 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Fury Gate is on Edron Today.')
    elseif Game.getStorageValue(GlobalStorage.FuryGates, 9716) == 6 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Fury Gate is on Kazordoon Today.')
    elseif Game.getStorageValue(GlobalStorage.FuryGates, 9715) == 7 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Fury Gate is on Darashia Today.')
    end
    
    if Game.getStorageValue(30048) == 1 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Azure Portal is at north of Thais Today.')
    elseif Game.getStorageValue(30048) == 2 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Azure Portal is at north est of Roshamuul Today.')
    elseif Game.getStorageValue(30048) == 3 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Azure Portal is at west of Darashia Today.')
    elseif Game.getStorageValue(30048) == 4 then 
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, 'Azure Portal is at south west of Svargrond Today.')
    end

    -- red skull system
    if player:getStorageValue(10010) >= 5 then
        local redSkullEndTime = player:getStorageValue(10011)
        if redSkullEndTime > 0 and os.time() >= redSkullEndTime then
            if player:getSkull() == SKULL_RED then
                player:setSkull(SKULL_NONE)
                player:sendTextMessage(MESSAGE_INFO_DESCR, "Your red skull has been removed, check !frags if you still have frags on to not get red again.")
            end
            player:setStorageValue(10011, -1)
        end
    end

    --WARZONE 1
	local warzoneCenter = Position(33007, 31458, 7) -- Centro da Warzone
	local exitPosition = Position(32356, 32175, 9) -- Para onde os jogadores vão ser teleportados
	local rangeX, rangeY = 71, 54 -- Alcance da área da Warzone
	local playerPos = player:getPosition()
	if math.abs(playerPos.x - warzoneCenter.x) <= rangeX and math.abs(playerPos.y - warzoneCenter.y) <= rangeY and playerPos.z == warzoneCenter.z then
    	player:teleportTo(exitPosition)
    	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You were removed from the Warzone.")
    	exitPosition:sendMagicEffect(CONST_ME_TELEPORT)
	end

	--WARZONE 2
	local warzone2Center = Position(33130, 31522, 7) -- Centro da Warzone
	local exit2Position = Position(32356, 32175, 9) -- Para onde os jogadores vão ser teleportados
	local range2X, range2Y = 71, 54 -- Alcance da área da Warzone
	local playerPos = player:getPosition()
	if math.abs(playerPos.x - warzone2Center.x) <= range2X and math.abs(playerPos.y - warzone2Center.y) <= range2Y and playerPos.z == warzone2Center.z then
    	player:teleportTo(exit2Position)
    	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You were removed from the Warzone.")
    	exitPosition:sendMagicEffect(CONST_ME_TELEPORT)
	end

	--WARZONE 3
	local warzone3Center = Position(33323, 31443, 7) -- Centro da Warzone
	local exit3Position = Position(32356, 32175, 9) -- Para onde os jogadores vão ser teleportados
	local range3X, range3Y = 71, 54 -- Alcance da área da Warzone
	local playerPos = player:getPosition()
	if math.abs(playerPos.x - warzone3Center.x) <= range3X and math.abs(playerPos.y - warzone3Center.y) <= range3Y and playerPos.z == warzone3Center.z then
    	player:teleportTo(exit3Position)
    	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You were removed from the Warzone.")
    	exitPosition:sendMagicEffect(CONST_ME_TELEPORT)
	end

    -- SISTEMA DE BATTLEPASS RESET POR SEASON --
    local storedSeason = player:getStorageValue(STORAGE_BATTLEPASS_SEASON)

	if storedSeason ~= CURRENT_BATTLEPASS_SEASON then
		if storedSeason == -1 then
			-- Primeiro login apos essa atualizacao (nunca teve season registrada):
			-- so marca a season atual, sem resetar progresso existente
			player:setStorageValue(STORAGE_BATTLEPASS_SEASON, CURRENT_BATTLEPASS_SEASON)
		else
			-- A season mudou desde o ultimo login = reseta
			player:resetBattlepass()
			player:setStorageValue(STORAGE_BATTLEPASS_SEASON, CURRENT_BATTLEPASS_SEASON)
			player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "A new Battlepass season has started! Your previous progress and premium status have been reset.")
		end
	end
    -- SISTEMA DE BATTLEPASS RESET POR SEASON --


    -- INICIO ATRIBUTOS LEECH CRIT

    player:addSpecialSkill(SPECIALSKILL_CRITICALHITCHANCE, 7)
    player:addSpecialSkill(SPECIALSKILL_CRITICALHITAMOUNT, 100)

    player:addSpecialSkill(SPECIALSKILL_LIFELEECHCHANCE, 10)
    player:addSpecialSkill(SPECIALSKILL_LIFELEECHAMOUNT, 100)

    player:addSpecialSkill(SPECIALSKILL_MANALEECHCHANCE, 10)
    player:addSpecialSkill(SPECIALSKILL_MANALEECHAMOUNT, 100)

    --- FINAL ATRIBUTOS LEECH CRIT

    --Channelopen Loot--
	player:openChannel(9)

    -- STORAGE DO CAÇA NIQUEL
    player:setStorageValue(9653002, 0)

    -- LOGS DE IPS IGUAIS
    logPlayerIp(player)


    player:registerEvent("GameStore")
    player:registerEvent("GameExtendedOpcode")
    player:registerEvent("ModalWindowHelper")
    player:registerEvent("PlayerDeath")
    player:registerEvent("DropLoot")
    player:registerEvent("onDeath_randomTierDrops")
    player:registerEvent("graveMiniBossesDeath")
    player:registerEvent("BootedDailyCreature")
    player:registerEvent("BootedDailyBoss")
    player:registerEvent("BoostedCreatureKill")
    player:registerEvent("TaskKill")
    player:registerEvent("AutoLoot")
    player:registerEvent("SummonDeath")
    player:registerEvent("AutoLootGoldPouch")
    player:registerEvent("DonationGoals")
    player:registerEvent("daily_rewards")
    player:registerEvent("BeastKill")
    player:registerEvent("GlobalBoost")
    player:registerEvent("ReferralGoals")
    player:registerEvent("PkMonsters")
    player:registerEvent("AntiBotCaptcha")
    player:registerEvent("SlotModal")
    player:registerEvent("DiceBetModal")
    player:registerEvent("ElementalPotionLogin")
    player:registerEvent("HuntedKill")
    player:registerEvent("HuntedLogin")
    player:registerEvent("HuntedLogout")
    player:registerEvent("HuntedOpcode")
    player:registerEvent("TravelScrollModal")

    player:registerEvent("OutfitBonusLogin")
    
    player:registerEvent("PremiumRegenLogin")
    player:registerEvent("SupporterRedeemLogin")
    player:registerEvent("event_join_window")
    player:registerEvent("MonkLogin")
    player:registerEvent("OfflineTraining")
    player:registerEvent("ZombiePrepareDeath")
    player:registerEvent("FreeForAllPrepareDeath")
    player:registerEvent("DamageZoneBonus")

    -- RANKEADA DE PVP
    player:registerEvent("RankedPvPDeath")
    player:registerEvent("RankedPvPModal")

    player:registerEvent("SvargrondArenaKill")
	
    player:ApplySpeed()

    if player:isUsingOtClient() then
        SpellCosts.send(player)
    end

    return true
end
