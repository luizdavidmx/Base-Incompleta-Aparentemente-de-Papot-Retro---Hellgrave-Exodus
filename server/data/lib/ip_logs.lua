local ipLogFormat = "[%s] %s entrou no jogo"

local function ipToString(ip)
	if convertIpToString then
		return convertIpToString(ip)
	end

	local b1 = ip % 256
	local b2 = math.floor(ip / 256) % 256
	local b3 = math.floor(ip / 65536) % 256
	local b4 = math.floor(ip / 16777216) % 256

	return b1 .. "." .. b2 .. "." .. b3 .. "." .. b4
end

function logPlayerIp(player)
	if not player then
		return
	end

	local ip = player:getIp()
	if not ip or ip == 0 then
		return
	end

	local file = io.open("data/iplogs/" .. ipToString(ip) .. ".txt", "a")
	if not file then
		return
	end

	io.output(file)
	io.write(ipLogFormat:format(os.date("%d/%m/%Y %H:%M"), player:getName()) .. "\n")
	io.close(file)
end