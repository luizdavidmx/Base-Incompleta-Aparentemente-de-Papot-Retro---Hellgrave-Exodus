local OPCODE = 74

-- =========================================================
-- STORAGES DO SISTEMA ANTIBOT
-- =========================================================

local storageLastXP       = 900100 -- Guarda a última XP checada do player, dividida por 1000
local storageCaptchaPos   = 900101 -- Guarda a posição correta do captcha
local storageCaptchaTok   = 900102 -- Guarda o token secreto do captcha
local storageCaptchaTime  = 900103 -- Guarda o tempo do captcha em segundos
local storageCaptchaFails = 900003 -- Guarda quantas falhas o player já tomou

-- =========================================================
-- STORAGE DE PRISÃO
-- =========================================================

local storagePrison = 5605857 -- Storage que marca até quando o player está preso

-- Fallback caso hometown dê problema.
local FALLBACK_TEMPLE_POSITION = Position(32369, 32241, 7)

-- =========================================================
-- CONFIGURAÇÃO DE LOG
-- =========================================================

local LOG_DIR = "/home/myproject/data/scripts/antibot/logs"

-- =========================================================
-- CONFIGURAÇÕES PRINCIPAIS
-- =========================================================

-- Tempo aleatório entre uma checagem e outra.
-- Aqui está configurado entre 15 e 40 minutos.
local MIN_RANDOM_CHECK_SECONDS = 15 * 60
local MAX_RANDOM_CHECK_SECONDS = 40 * 60

-- Tempo que o player tem para responder o captcha.
-- Importante: o client também precisa respeitar esse tempo.
local CAPTCHA_TIME_SECONDS = 60

-- Se true, não manda captcha se o player estiver em Protection Zone.
local IGNORE_IF_IN_PROTECTION_ZONE = true

-- Se true, não manda captcha se o player estiver sem battle.
local IGNORE_IF_NOT_IN_BATTLE = true

-- Se true, não abre outro captcha se o player já tiver um captcha ativo.
local IGNORE_IF_CAPTCHA_ALREADY_ACTIVE = true

-- =========================================================
-- CONFIGURAÇÃO DE XP POR LEVEL
-- =========================================================

local XP_REQUIREMENTS_BY_LEVEL = {
	{minLevel = 1,   maxLevel = 30,   requiredXP = 10000},
	{minLevel = 31,  maxLevel = 60,   requiredXP = 20000},
	{minLevel = 61,  maxLevel = 80,   requiredXP = 30000},
	{minLevel = 81,  maxLevel = 100,  requiredXP = 50000},
	{minLevel = 101, maxLevel = 150,  requiredXP = 65000},
	{minLevel = 151, maxLevel = 9999, requiredXP = 80000}
}

-- =========================================================
-- CONTROLE INTERNO DO TEMPO ALEATÓRIO
-- =========================================================

local nextAntiBotCheck = 0

local function getRandomNextCheckTime()
	return os.time() + math.random(MIN_RANDOM_CHECK_SECONDS, MAX_RANDOM_CHECK_SECONDS)
end

-- =========================================================
-- FUNÇÕES DE LOG
-- =========================================================

local function sanitizeLogFileName(name)
	name = tostring(name or "unknown")

	name = name:gsub("[/\\:%*%?\"<>|]", "_")
	name = name:gsub("%s+", "_")

	if name == "" then
		name = "unknown"
	end

	return name
end

local function logAntiBot(player, eventType, reason)
	if not player then
		return
	end

	local playerName = player:getName()
	local fileName = sanitizeLogFileName(playerName) .. ".txt"
	local filePath = LOG_DIR .. "/" .. fileName

	local file = io.open(filePath, "a")
	if not file then
		return
	end

	local prisonUntil = player:getStorageValue(storagePrison)
	local prisonUntilText = "none"

	if prisonUntil and prisonUntil > 0 then
		prisonUntilText = os.date("%Y-%m-%d %H:%M:%S", prisonUntil)
	end

	local ip = "unknown"
	if player.getIp then
		ip = tostring(player:getIp())
	end

	local line = string.format(
		"[%s] player=%s | account=%d | guid=%d | event=%s | reason=%s | prison_until=%s | ip=%s\n",
		os.date("%Y-%m-%d %H:%M:%S"),
		playerName,
		player:getAccountId(),
		player:getGuid(),
		tostring(eventType),
		tostring(reason),
		prisonUntilText,
		ip
	)

	file:write(line)
	file:close()
end

-- =========================================================
-- FUNÇÃO: PEGA POSIÇÃO DO TEMPLO DA HOMETOWN
-- =========================================================

local function getPlayerTemplePosition(player)
	if not player then
		return FALLBACK_TEMPLE_POSITION
	end

	local town = player:getTown()
	if town then
		local templePosition = town:getTemplePosition()
		if templePosition then
			return templePosition
		end
	end

	return FALLBACK_TEMPLE_POSITION
end

-- =========================================================
-- FUNÇÃO: LIBERA PLAYER SE A PRISÃO VENCEU
-- =========================================================

local function checkPrisonExpiration(player)
	if not player then
		return
	end

	local prisonUntil = player:getStorageValue(storagePrison)

	if prisonUntil <= 0 then
		return
	end

	local now = os.time()

	if now < prisonUntil then
		return
	end

	local templePosition = getPlayerTemplePosition(player)

	player:setStorageValue(storagePrison, -1)
	player:setStorageValue(storageCaptchaFails, 0)
	player:setStorageValue(storageCaptchaPos, -1)
	player:setStorageValue(storageCaptchaTok, -1)
	player:setStorageValue(storageCaptchaTime, -1)

	player:teleportTo(templePosition)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

	player:sendTextMessage(
		MESSAGE_EVENT_ADVANCE,
		"Your prison time has expired. You have been released."
	)

	logAntiBot(
		player,
		"prison_released",
		"Prison time expired and player was teleported to hometown temple."
	)
end

-- =========================================================
-- FUNÇÃO: PEGA A XP NECESSÁRIA DE ACORDO COM O LEVEL
-- =========================================================

local function getRequiredXPByLevel(level)
	for i = 1, #XP_REQUIREMENTS_BY_LEVEL do
		local range = XP_REQUIREMENTS_BY_LEVEL[i]

		if level >= range.minLevel and level <= range.maxLevel then
			return range.requiredXP
		end
	end

	return 80000
end

-- =========================================================
-- FUNÇÃO: VERIFICA SE O PLAYER ESTÁ EM PROTECTION ZONE
-- =========================================================

local function isInProtectionZone(player)
	if not player then
		return false
	end

	local tile = player:getTile()
	if not tile then
		return false
	end

	return tile:hasFlag(TILESTATE_PROTECTIONZONE)
end

-- =========================================================
-- FUNÇÃO: VERIFICA SE O PLAYER ESTÁ COM BATTLE
-- =========================================================

local function isInBattle(player)
	if not player then
		return false
	end

	return player:getCondition(CONDITION_INFIGHT) ~= nil
end

-- =========================================================
-- FUNÇÃO: VERIFICA SE JÁ EXISTE UM CAPTCHA ATIVO
-- =========================================================

local function hasCaptchaActive(player)
	if not player then
		return false
	end

	local currentPos = player:getStorageValue(storageCaptchaPos)
	local currentToken = player:getStorageValue(storageCaptchaTok)

	return currentPos > 0 and currentToken > 0
end

-- =========================================================
-- FUNÇÃO: ENVIA CAPTCHA PARA O CLIENT
-- =========================================================

local function sendCaptcha(player)
	if not player then
		return
	end

	if IGNORE_IF_CAPTCHA_ALREADY_ACTIVE and hasCaptchaActive(player) then
		return
	end

	local posIndex = math.random(1, 100)
	local token = tostring(math.random(100000, 999999))

	player:setStorageValue(storageCaptchaPos, posIndex)
	player:setStorageValue(storageCaptchaTok, token)
	player:setStorageValue(storageCaptchaTime, CAPTCHA_TIME_SECONDS)

	local buffer = posIndex .. "|" .. token .. "|1"

	player:sendExtendedOpcode(OPCODE, buffer)
end

-- =========================================================
-- GLOBALEVENT PRINCIPAL
-- =========================================================

local antibot = GlobalEvent("AntiBotXPChecker")

function antibot.onThink(interval)
	local now = os.time()
	local players = Game.getPlayers()

	-- =====================================================
	-- PRIMEIRO: verifica prisão vencida todo minuto.
	-- Isso roda independente do check aleatório de captcha.
	-- =====================================================

	for i = 1, #players do
		local player = players[i]

		if player then
			checkPrisonExpiration(player)
		end
	end

	-- Primeira inicialização do tempo aleatório.
	if nextAntiBotCheck <= 0 then
		nextAntiBotCheck = getRandomNextCheckTime()
		return true
	end

	-- Ainda não chegou no horário aleatório do próximo check.
	if now < nextAntiBotCheck then
		return true
	end

	-- Chegou no horário.
	-- Já agenda o próximo check aleatório entre 15 e 40 minutos.
	nextAntiBotCheck = getRandomNextCheckTime()

	for i = 1, #players do
		local player = players[i]

		if player then
			local currentXP = player:getExperience()

			-- Divide por 1000 para evitar storage com número gigante.
			local scaledXP = math.floor(currentXP / 1000)

			local lastScaled = player:getStorageValue(storageLastXP)

			-- Primeira vez que o sistema vê esse player:
			-- não pune, só salva a XP atual como referência.
			if lastScaled < 0 then
				lastScaled = scaledXP
			end

			local gainedXP = (scaledXP - lastScaled) * 1000

			if gainedXP < 0 then
				gainedXP = 0
			end

			-- Atualiza sempre a última XP checada.
			player:setStorageValue(storageLastXP, scaledXP)

			local level = player:getLevel()
			local requiredXP = getRequiredXPByLevel(level)

			-- Se ganhou XP suficiente para a faixa de level dele, avalia se pode mandar captcha.
			if gainedXP >= requiredXP then
				local canSendCaptcha = true

				-- Evita falso positivo:
				-- se o cara já voltou para o depot/temple/PZ, não manda captcha.
				if IGNORE_IF_IN_PROTECTION_ZONE and isInProtectionZone(player) then
					canSendCaptcha = false
				end

				-- Evita falso positivo:
				-- se o cara não está mais em battle, não manda captcha.
				if canSendCaptcha and IGNORE_IF_NOT_IN_BATTLE and not isInBattle(player) then
					canSendCaptcha = false
				end

				-- Evita abrir dois captchas ao mesmo tempo.
				if canSendCaptcha and IGNORE_IF_CAPTCHA_ALREADY_ACTIVE and hasCaptchaActive(player) then
					canSendCaptcha = false
				end

				if canSendCaptcha then
					player:sendTextMessage(
						MESSAGE_STATUS_WARNING,
						"AntiBot: check the Captcha in 1 minute to not get a Warning!"
					)

					sendCaptcha(player)
				end
			end
		end
	end

	return true
end

-- O script roda a cada 1 minuto.
-- Mas o CHECK REAL é aleatório entre MIN_RANDOM_CHECK_SECONDS e MAX_RANDOM_CHECK_SECONDS.
-- A liberação da prisão vencida também é checada a cada 1 minuto.
antibot:interval(60000)
antibot:register()