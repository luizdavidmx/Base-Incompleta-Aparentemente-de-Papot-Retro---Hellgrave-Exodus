local BOOST_OPCODE = 101
local boosts = {}

local function countBoosts()
    local c = 0
    for _ in pairs(boosts) do
        c = c + 1
    end
    return c
end

local icons = {
  [1] = "/modules/game_globalboost/images/xp.png",
  [2] = "/modules/game_globalboost/images/skill.png",
  [3] = "/modules/game_globalboost/images/loot.png",
  [4] = "/modules/game_globalboost/images/pk.png",
  [5] = "/modules/game_globalboost/images/casino.png",
}

local tooltips = {
  [1] = "XP Boost active",
  [2] = "Skill Boost active",
  [3] = "Loot Boost active",
  [4] = "PK Monsters Boost active",
  [5] = "Cassino Boost active",
}

function init()
  ProtocolGame.registerExtendedOpcode(BOOST_OPCODE, onBoostOpcode)
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(BOOST_OPCODE)
end

function onBoostOpcode(protocol, opcode, buffer)
  local d = string.split(buffer, "|")
  local tipo = tonumber(d[1])
  local ativo = tonumber(d[2])
  local tempo = tonumber(d[3])

  if ativo == 1 then
    showBoost(tipo, tempo)
  else
    hideBoost(tipo)
  end
end

function showBoost(tipo, tempo)
  if boosts[tipo] then
    boosts[tipo].time = tempo
    return
  end

  local parent = modules.game_interface.getMapPanel()
  local widget = g_ui.createWidget("UIWidget", parent)
  widget:setSize({width = 60, height = 75})
  widget:addAnchor(AnchorRight, "parent", AnchorRight)
  widget:setMarginRight(8)

  widget:addAnchor(AnchorTop, "parent", AnchorTop)
  widget:setMarginTop(65 + (countBoosts() * 80))

  local icon = g_ui.createWidget("UIWidget", widget)
  icon:setSize({width = 48, height = 48})
  icon:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
  icon:addAnchor(AnchorTop, "parent", AnchorTop)
  icon:setImageSource(icons[tipo])
  icon:setTooltip(tooltips[tipo])

  local timer = g_ui.createWidget("UILabel", widget)
  timer:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
  timer:addAnchor(AnchorTop, icon:getId(), AnchorBottom)
  timer:setFont("verdana-11px-rounded")
  timer:setColor("yellow")

  boosts[tipo] = { widget = widget, timer = timer, time = tempo }

  updateBoost(tipo)
end

function hideBoost(tipo)
  if not boosts[tipo] then return end

  boosts[tipo].widget:destroy()
  boosts[tipo] = nil

  local i = 0
  for _, b in pairs(boosts) do
    b.widget:setMarginTop(65 + (i * 80))
    i = i + 1
  end
end

function updateBoost(tipo)
  local b = boosts[tipo]
  if not b then return end

  if b.time <= 0 then
    hideBoost(tipo)
    return
  end

  b.timer:setText(os.date("!%H:%M:%S", b.time))
  b.time = b.time - 1

  scheduleEvent(function()
    updateBoost(tipo)
  end, 1000)
end
