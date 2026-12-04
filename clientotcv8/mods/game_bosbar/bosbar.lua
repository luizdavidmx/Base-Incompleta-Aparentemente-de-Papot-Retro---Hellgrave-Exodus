local OPCODE = 61
local window, creatureBarHP, creatureHP, creatureName = nil
local focusedbos = 0
local focusedMob = 0
local createRetryEvent = nil

bosBarEnabled = true

local bosNames = {
	"Morgaroth",
	"Bloody Boss",
	"Infernal Beast",
	"Frozen Beast",
	"Orshabaal",
	"Ghazbaran",
	"Ferumbras",
	"Hellgorak",
	"King of Sea",
	"Venomous Magic Toad",
	"King Stormrider",
	"Prince of Inferno",
	"Ushuriel"
}

local function checkbosName(name)
	if not name or name == "" then
		return false
	end

	name = name:lower()
	for _, bosName in ipairs(bosNames) do
		if name == bosName:lower() then
			return true
		end
	end
	return false
end

function init()
	connect(g_game, {
		onGameStart = create,
		onGameEnd = destroy,
		onAttackingCreatureChange = onAttackingCreatureChange
	})
	connect(Creature, {
		onHealthPercentChange = onHealthPercentChange,
		onDisappear = onCreatureDisappear
	})

	if g_game.isOnline() then
		create()
	end
end

function terminate()
	disconnect(g_game, {
		onGameStart = create,
		onGameEnd = destroy,
		onAttackingCreatureChange = onAttackingCreatureChange
	})
	disconnect(Creature, {
		onHealthPercentChange = onHealthPercentChange,
		onDisappear = onCreatureDisappear
	})
	destroy()
end

function create()
	if window then
		window:hide()
		return
	end

	if createRetryEvent then
		removeEvent(createRetryEvent)
		createRetryEvent = nil
	end

	local gameInterface = modules.game_interface
	if not gameInterface or not gameInterface.getMapPanel then
		createRetryEvent = scheduleEvent(create, 200)
		return
	end

	local mapPanel = gameInterface.getMapPanel()
	if not mapPanel then
		createRetryEvent = scheduleEvent(create, 200)
		return
	end

	window = g_ui.loadUI("bosbar", mapPanel)
	if not window then
		return
	end

	window:hide()

	creatureBarHP = window:recursiveGetChildById("creatureBarHP")
	creatureName = window:recursiveGetChildById("creatureName")
	creatureHP = window:recursiveGetChildById("creatureHP")
	creatureOutfit = window:recursiveGetChildById("outfitBorder")
	creatureSpecial = window:recursiveGetChildById("special")
end

function destroy()
	if createRetryEvent then
		removeEvent(createRetryEvent)
		createRetryEvent = nil
	end

	if window then
		window:destroy()
	end

	window = nil
	creatureBarHP = nil
	creatureHP = nil
	creatureOutfit = nil
	creatureName = nil
	creatureSpecial = nil
	focusedbos = 0
	focusedMob = 0
end

function hide()
	focusedbos = 0
	focusedMob = 0

	if window then
		window:hide()
	end
end

function setEnabled(value)
	bosBarEnabled = value
	if not bosBarEnabled then
		hide()
	end
end

local function showCreatureBar(creature)
	if not bosBarEnabled or not creature or not window then
		return
	end

	if creatureHP then
		creatureHP:setText(creature:getHealthPercent() .. "%")
	end
	if creatureSpecial then
		creatureSpecial:setPercent(creature:getHealthPercent())
	end
	if creatureName then
		creatureName:setText(creature:getName())
	end

	focusedMob = creature:getId()
	window:show()
end

function onAttackingCreatureChange(creature, oldCreature)
	if not bosBarEnabled then
		hide()
		return
	end

	if creature and checkbosName(creature:getName()) then
		showCreatureBar(creature)
	else
		hide()
	end
end

function onCreatureDisappear(creature)
	if not creature then
		return
	end

	if creature:getId() == focusedMob or creature:getId() == focusedbos then
		hide()
	end
end

function onHealthPercentChange(creature, health)
	if not bosBarEnabled then
		return
	end

	if not creature or not window then
		return
	end

	if focusedbos == creature:getId() or focusedMob == creature:getId() then
		if creatureHP then
			creatureHP:setText(health .. "%")
		end
		if creatureSpecial then
			creatureSpecial:setPercent(health)
		end
	end
end
