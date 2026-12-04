local logFormat = "[%s] %s transferiu %d gold para %s"

function logTransfer(player, receiverName, amount)
	local file = io.open("data/transfers/" .. player:getName() .. ".txt", "a")
	if not file then
		return
	end

	io.output(file)
	io.write(logFormat:format(os.date("%d/%m/%Y %H:%M"), player:getName(), amount, receiverName) .. "\n")
	io.close(file)
end