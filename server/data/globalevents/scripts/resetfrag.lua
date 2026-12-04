function onStartup()
	-- !frags antigo (storage 10010). Open PvP usa player_killers e nao deve zerar no restart.
	db.query("UPDATE player_storage SET value = 0 WHERE `key` = 10010")
	print("[Frag Reset] Storage !frags (10010) zerado. Open PvP frags em player_killers permanecem.")
	return true
end
