local OPCODE = 74

-- =========================================================
-- STORAGES DO SISTEMA ANTIBOT JÁ EXISTENTE
-- =========================================================

local storageCaptchaPos   = 900101
local storageCaptchaToken = 900102
local storageCaptchaTime  = 900103
local storageFails        = 900003

-- =========================================================
-- STORAGES APENAS DA TALKACTION MANUAL
-- =========================================================

local storageManualCaptchaToken     = 900104
local storageManualCaptchaStartTime = 900105
local storageManualCaptchaStartFail = 900106

-- =========================================================
-- CONFIG
-- =========================================================

local CAPTCHA_TIME_SECONDS = 60

-- =========================================================
-- FUNÇÕES AUXILIARES
-- =========================================================

local function trim(str)
	return tostring(str or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function splitParam(str, sep)
	local result = {}
	str = tostring(str or "")
	sep = sep or ","

	for part in string.gmatch(str, "([^" .. sep .. "]+)") do
		result[#result + 1] = part
	end

	return result
end

local function getFails(player)
	local fails = player:getStorageValue(storageFails)

	if fails < 0 then
		fails = 0
	end

	return fails
end

local function clearCaptcha(player)
	player:setStorageValue(storageCaptchaPos, -1)
	player:setStorageValue(storageCaptchaToken, -1)
	player:setStorageValue(storageCaptchaTime, -1)
end

local function sendManualCaptcha(staff, target)
	clearCaptcha(target)

	local posIndex = math.random(1, 100)
	local token = math.random(100000, 999999)
	local currentFails = getFails(target)

	target:setStorageValue(storageCaptchaPos, posIndex)
	target:setStorageValue(storageCaptchaToken, token)
	target:setStorageValue(storageCaptchaTime, CAPTCHA_TIME_SECONDS)

	target:setStorageValue(storageManualCaptchaToken, token)
	target:setStorageValue(storageManualCaptchaStartTime, os.time())
	target:setStorageValue(storageManualCaptchaStartFail, currentFails)

	local buffer = posIndex .. "|" .. token .. "|1"

	target:sendExtendedOpcode(OPCODE, buffer)

	target:sendTextMessage(
		MESSAGE_STATUS_WARNING,
		"AntiBot: staff sent you a manual Captcha. Answer it in 1 minute to avoid a warning!"
	)

	staff:sendTextMessage(
		MESSAGE_INFO_DESCR,
		"Manual captcha sent to " .. target:getName() .. ". Check with: /captcha " .. target:getName() .. ", check"
	)

	return true
end

local function checkManualCaptcha(staff, target)
	local manualToken = target:getStorageValue(storageManualCaptchaToken)
	local manualStartTime = target:getStorageValue(storageManualCaptchaStartTime)
	local manualStartFails = target:getStorageValue(storageManualCaptchaStartFail)

	if manualToken <= 0 or manualStartTime <= 0 then
		staff:sendTextMessage(
			MESSAGE_STATUS_WARNING,
			"No manual captcha found for " .. target:getName() .. "."
		)
		return true
	end

	if manualStartFails < 0 then
		manualStartFails = 0
	end

	local currentFails = getFails(target)
	local currentToken = target:getStorageValue(storageCaptchaToken)
	local currentPos = target:getStorageValue(storageCaptchaPos)
	local elapsed = os.time() - manualStartTime

	-- Caso 1: warning aumentou depois do captcha manual.
	if currentFails > manualStartFails then
		staff:sendTextMessage(
			MESSAGE_EVENT_ADVANCE,
			target:getName() ..
			" LEVOU WARNING nesse captcha manual. Warnings antes: " ..
			manualStartFails .. " | agora: " .. currentFails
		)
		return true
	end

	-- Caso 2: o captcha manual ainda está ativo.
	if currentToken == manualToken and currentPos > 0 then
		if elapsed > CAPTCHA_TIME_SECONDS + 10 then
			staff:sendTextMessage(
				MESSAGE_STATUS_WARNING,
				target:getName() ..
				" ainda esta com o captcha manual ativo, mas ja passou do tempo. Provavel que nao respondeu ou o client nao mandou timeout. Tempo: " ..
				elapsed .. "s"
			)
			return true
		end

		staff:sendTextMessage(
			MESSAGE_INFO_DESCR,
			target:getName() ..
			" ainda esta PENDENTE no captcha manual. Tempo: " ..
			elapsed .. "s"
		)
		return true
	end

	-- Caso 3: captcha sumiu e a warning não aumentou.
	staff:sendTextMessage(
		MESSAGE_INFO_DESCR,
		target:getName() ..
		" provavelmente PASSOU no captcha manual. O captcha foi limpo e as warnings nao aumentaram. Warnings: " ..
		currentFails
	)

	return true
end

-- =========================================================
-- COMANDO
-- =========================================================
-- /captcha Player
-- /captcha Player, check
-- =========================================================

function onSay(player, words, param)
	if not player then
		return false
	end

	-- Permissão de staff.
	if player:getGroup():getAccess() == false then
		player:sendCancelMessage("You do not have permission.")
		return false
	end

	param = trim(param)

	if param == "" then
		player:sendTextMessage(
			MESSAGE_STATUS_WARNING,
			"Use: /addcaptcha PlayerName or /addcaptcha PlayerName, check"
		)
		return false
	end

	local params = splitParam(param, ",")
	local targetName = trim(params[1])
	local action = trim(params[2] or ""):lower()

	if targetName == "" then
		player:sendTextMessage(
			MESSAGE_STATUS_WARNING,
			"Use: /captcha PlayerName or /captcha PlayerName, check"
		)
		return false
	end

	local target = Player(targetName)

	if not target then
		player:sendTextMessage(
			MESSAGE_STATUS_WARNING,
			"Player not found or offline: " .. targetName
		)
		return false
	end

	if action == "" then
		sendManualCaptcha(player, target)
		return false
	end

	if action == "check" or action == "status" or action == "ver" then
		checkManualCaptcha(player, target)
		return false
	end

	player:sendTextMessage(
		MESSAGE_STATUS_WARNING,
		"Invalid second parameter. Use: /captcha PlayerName, check"
	)

	return false
end