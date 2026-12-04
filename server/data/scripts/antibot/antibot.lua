local OPCODE = 74

local Event = CreatureEvent("AntiBotCaptcha")

-- =========================================================
-- STORAGES DO SISTEMA ANTIBOT
-- =========================================================

local storageCaptchaPos   = 900101 -- Posição correta do captcha
local storageCaptchaToken = 900102 -- Token correto do captcha
local storageCaptchaTime  = 900103 -- Tempo do captcha
local storageFails        = 900003 -- Quantidade de falhas/warnings

-- =========================================================
-- CONFIGURAÇÃO DE PRISÃO
-- =========================================================

local storagePrison = 5605857 -- Storage que marca até quando o player está preso

-- Posição para onde o player vai quando falhar muitas vezes.
-- MUDE AQUI a posição da prisão.
local PRISON_POSITION = Position(33160, 32426, 7)

-- Tempo de prisão.
-- 365 dias reais.
local PRISON_TIME_SECONDS = 365 * 24 * 60 * 60

-- Quantidade de falhas necessárias para prender.
-- MUDE AQUI se quiser prender com 5, 7, 10 etc.
local MAX_FAILS_TO_PRISON = 5

-- =========================================================
-- CONFIGURAÇÃO DE LOG
-- =========================================================

local LOG_DIR = "/home/myproject/data/scripts/antibot/logs"

-- =========================================================
-- MENSAGENS
-- =========================================================

local MESSAGE_CAPTCHA_OK = "Confirmed Captcha!"
local MESSAGE_CAPTCHA_TIMEOUT = "You did not answer the Captcha!"
local MESSAGE_CAPTCHA_WRONG = "Wrong Captcha!"
local MESSAGE_PRISON = "You failed 5 times! Now you are arrested."

-- =========================================================
-- FUNÇÕES AUXILIARES
-- =========================================================

local function sanitizeLogFileName(name)
	name = tostring(name or "unknown")

	-- Remove caracteres problemáticos para nome de arquivo.
	name = name:gsub("[/\\:%*%?\"<>|]", "_")
	name = name:gsub("%s+", "_")

	if name == "" then
		name = "unknown"
	end

	return name
end

local function logAntiBot(player, eventType, reason, fails)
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
		"[%s] player=%s | account=%d | guid=%d | event=%s | fails=%d/%d | reason=%s | prison_until=%s | ip=%s\n",
		os.date("%Y-%m-%d %H:%M:%S"),
		playerName,
		player:getAccountId(),
		player:getGuid(),
		tostring(eventType),
		tonumber(fails) or 0,
		MAX_FAILS_TO_PRISON,
		tostring(reason),
		prisonUntilText,
		ip
	)

	file:write(line)
	file:close()
end

local function getFails(player)
	local fails = player:getStorageValue(storageFails)

	if fails < 0 then
		fails = 0
	end

	return fails
end

local function setFails(player, fails)
	player:setStorageValue(storageFails, fails)
end

local function clearCaptcha(player)
	player:setStorageValue(storageCaptchaPos, -1)
	player:setStorageValue(storageCaptchaToken, -1)
	player:setStorageValue(storageCaptchaTime, -1)
end

local function hasCaptchaActive(player)
	local currentPos = player:getStorageValue(storageCaptchaPos)
	local currentToken = player:getStorageValue(storageCaptchaToken)

	return currentPos > 0 and currentToken > 0
end

local function sendToPrison(player)
	local prisonUntil = os.time() + PRISON_TIME_SECONDS

	player:setStorageValue(storagePrison, prisonUntil)
	player:teleportTo(PRISON_POSITION)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

	logAntiBot(
		player,
		"prison",
		"Player reached " .. MAX_FAILS_TO_PRISON .. " captcha warnings and was sent to prison.",
		MAX_FAILS_TO_PRISON
	)

	setFails(player, 0)
	clearCaptcha(player)

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, MESSAGE_PRISON)
end

local function addFail(player, reasonMessage)
	local fails = getFails(player) + 1

	setFails(player, fails)
	clearCaptcha(player)

	logAntiBot(
		player,
		"captcha_fail",
		reasonMessage,
		fails
	)

	if fails >= MAX_FAILS_TO_PRISON then
		sendToPrison(player)
		return
	end

	player:sendTextMessage(
		MESSAGE_STATUS_WARNING,
		reasonMessage .. " (" .. fails .. "/" .. MAX_FAILS_TO_PRISON .. " warnings)"
	)
end

-- =========================================================
-- RECEBE A RESPOSTA DO CLIENT
-- =========================================================

function Event.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= OPCODE then
		return
	end

	if not player then
		return
	end

	-- Se não tem captcha ativo, ignora qualquer resposta antiga/maliciosa.
	if not hasCaptchaActive(player) then
		return
	end

	local parts = buffer:split("|")

	local index  = tonumber(parts[1])
	local token  = tostring(parts[2])
	local action = tostring(parts[3])

	local correctIndex = player:getStorageValue(storageCaptchaPos)
	local correctToken = tostring(player:getStorageValue(storageCaptchaToken))

	-- =====================================================
	-- TIMEOUT
	-- =====================================================
	-- O client deve mandar algo como:
	-- index|token|timeout
	--
	-- Exemplo:
	-- 55|123456|timeout

	if action == "timeout" then
		addFail(player, MESSAGE_CAPTCHA_TIMEOUT)
		return
	end

	-- =====================================================
	-- CLICK
	-- =====================================================
	-- O client deve mandar algo como:
	-- index|token|click
	--
	-- Exemplo correto:
	-- 55|123456|click

	if action == "click" then
		if index == correctIndex and token == correctToken then
			setFails(player, 0)
			clearCaptcha(player)

			player:sendTextMessage(MESSAGE_INFO_DESCR, MESSAGE_CAPTCHA_OK)
			return
		end

		addFail(player, MESSAGE_CAPTCHA_WRONG)
		return
	end
end

Event:register()