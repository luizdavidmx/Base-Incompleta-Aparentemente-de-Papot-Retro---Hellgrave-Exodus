local DONATION_OPCODE = 8
local REFERRAL_OPCODE = 16

local ui = {}
local pendingLevels = {}
local pendingTotal = 0
local lastDonation = nil
local lastReferral = nil

function init()
  ProtocolGame.registerExtendedOpcode(DONATION_OPCODE, onDonationOpcode)
  ProtocolGame.registerExtendedOpcode(REFERRAL_OPCODE, onReferralOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(DONATION_OPCODE, onDonationOpcode)
  ProtocolGame.unregisterExtendedOpcode(REFERRAL_OPCODE, onReferralOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })
  destroyWindow()
end

function onGameEnd()
  pendingLevels = {}
  pendingTotal = 0
  lastDonation = nil
  lastReferral = nil
  destroyWindow()
end

function destroyWindow()
  if ui.window then
    ui.window:destroy()
    ui.window = nil
  end
end

function toggle()
  if ui.window and ui.window:isVisible() then
    ui.window:hide()
  else
    openWindow()
  end
end

local function centerMainWindow()
  if not ui.window then
    return
  end
  local rootSize = rootWidget:getSize()
  local windowSize = ui.window:getSize()
  ui.window:setPosition({
    x = math.floor((rootSize.width - windowSize.width) / 2),
    y = math.floor((rootSize.height - windowSize.height) / 2)
  })
end

function openWindow()
  if ui.window then
    ui.window:destroy()
    ui.window = nil
  end

  ui.window = g_ui.displayUI("game_prizes")
  ui.window:raise()
  ui.window:focus()
  centerMainWindow()

  ui.donationScroll = ui.window:recursiveGetChildById("donationScroll")
  ui.donationHScroll = ui.window:recursiveGetChildById("donationHScroll")
  ui.referralScroll = ui.window:recursiveGetChildById("referralScroll")
  ui.referralHScroll = ui.window:recursiveGetChildById("referralHScroll")
  ui.donatedHeader = ui.window:recursiveGetChildById("donatedHeader")
  ui.referralHeader = ui.window:recursiveGetChildById("referralHeader")

  if lastDonation then
    updateDonationUI(lastDonation)
  end
  if lastReferral then
    updateReferralUI(lastReferral)
  end

  requestInfo()
end

function requestInfo()
  pendingLevels = {}
  pendingTotal = 0
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(DONATION_OPCODE, json.encode({ action = "requestInfo" }))
    proto:sendExtendedOpcode(REFERRAL_OPCODE, json.encode({ action = "requestInfo" }))
  end
end

local function safeGetNumber(tbl, key)
  if not tbl then
    return 0
  end
  return tonumber(tbl[key]) or 0
end

local function sendClaim(opcode, level)
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(opcode, json.encode({
      action = "collectReward",
      data = { level = level }
    }))
  end
end

local function fillTrack(scroll, hScroll, levels, opcode, titleFn, infoFn)
  if not scroll then
    return
  end

  local oldScrollValue = 0
  if hScroll then
    oldScrollValue = hScroll:getValue()
  end

  scroll:destroyChildren()

  for i, lvl in ipairs(levels or {}) do
    local cont = g_ui.createWidget("PrizeRewardContainer", scroll)
    local label = cont:getChildById("id")
    label:setText(titleFn(lvl))

    local freePanel = cont:getChildById("freeReward")
    local rewardsPanel = freePanel:getChildById("rewards")
    rewardsPanel:destroyChildren()

    local canClaim = lvl.claimable and not lvl.claimed
    local prevClaimed = true
    if i > 1 then
      prevClaimed = levels[i - 1] and levels[i - 1].claimed
    end
    if not prevClaimed then
      canClaim = false
    end

    local function attachClaimClick(widget)
      if canClaim then
        widget.onClick = function()
          sendClaim(opcode, i)
        end
      end
    end

    local rewards = lvl.reward
    if type(rewards) ~= "table" then
      rewards = { rewards }
    end

    for _, reward in ipairs(rewards) do
      if reward and reward.id then
        local created = g_ui.createWidget("PrizeItem", rewardsPanel)
        created:setItemId(reward.id)
        created:setItemCount(reward.amount or 1)
        attachClaimClick(created)
      end
    end

    if lvl.outfit then
      local outfitWidget = g_ui.createWidget("PrizeOutfit", rewardsPanel)
      outfitWidget:setOutfit(lvl.outfit)
      attachClaimClick(outfitWidget)
    end

    local prog = cont:getChildById("progressBar")
    local bar = prog:getChildById("bar")
    local pct = tonumber(lvl.percent) or 0
    local px = math.floor((pct / 100) * prog:getWidth())
    if px < 1 and pct > 0 then
      px = 1
    end
    bar:setWidth(px)

    local infoLbl = cont:getChildById("infoLabel")
    if lvl.claimed then
      infoLbl:setText("Received")
      infoLbl:setColor("#00ff00")
    else
      infoLbl:setColor("#ffffff")
      infoLbl:setText(infoFn(lvl))
    end

    local btn = cont:getChildById("claimButton")
    btn:setEnabled(canClaim)
    if canClaim then
      btn:setColor("#00ff00")
      btn.onClick = function()
        sendClaim(opcode, i)
      end
    else
      btn:setColor("#888888")
      btn.onClick = nil
    end

    local lock = freePanel:getChildById("lockOverlay")
    local disabledOverlay = freePanel:getChildById("disabled")
    if not prevClaimed then
      lock:setVisible(true)
      if disabledOverlay then
        disabledOverlay:setVisible(true)
      end
    else
      lock:setVisible(false)
      if disabledOverlay then
        disabledOverlay:setVisible(not canClaim)
      end
    end

    if lvl.claimed then
      local bg = freePanel:getChildById("background")
      if bg then
        bg:show()
      end
      if disabledOverlay then
        disabledOverlay:setVisible(true)
      end
    end
  end

  scheduleEvent(function()
    if hScroll then
      hScroll:setValue(oldScrollValue)
    end
  end, 10)
end

function updateDonationUI(info)
  lastDonation = info
  if not ui.window then
    return
  end
  if not info or not info.levels then
    return
  end

  local totalDonated = safeGetNumber(info, "total")
  if ui.donatedHeader then
    ui.donatedHeader:setText("Donated: R$ " .. totalDonated)
  end

  fillTrack(ui.donationScroll, ui.donationHScroll, info.levels, DONATION_OPCODE,
    function(lvl)
      return (lvl.required or 0) .. " R$"
    end,
    function(lvl)
      return "Goal: R$ " .. (lvl.required or 0)
    end)
end

function updateReferralUI(info)
  lastReferral = info
  if not ui.window then
    return
  end
  if not info or not info.levels then
    return
  end

  local totalEarned = safeGetNumber(info, "total")
  local referralCount = safeGetNumber(info, "referrals")
  if ui.referralHeader then
    ui.referralHeader:setText("Referral: R$ " .. totalEarned .. "  |  Guests: " .. referralCount)
  end

  fillTrack(ui.referralScroll, ui.referralHScroll, info.levels, REFERRAL_OPCODE,
    function(lvl)
      return (lvl.required or 0) .. " Earns"
    end,
    function()
      return "Guests: " .. referralCount
    end)
end

function onDonationOpcode(proto, opcode, buffer)
  if opcode ~= DONATION_OPCODE then
    return
  end

  local ok, data = pcall(json.decode, buffer)
  if not ok or not data then
    return
  end

  if data.action == "DonationGoalsStart" then
    pendingLevels = {}
    pendingTotal = safeGetNumber(data.data, "total")
  elseif data.action == "DonationGoalsChunk" then
    local chunkData = data.data or {}
    local startIndex = tonumber(chunkData.startIndex) or (#pendingLevels + 1)
    for idx, lvl in ipairs(chunkData.levels or {}) do
      pendingLevels[startIndex + idx - 1] = lvl
    end
  elseif data.action == "DonationGoalsEnd" then
    updateDonationUI({
      total = pendingTotal,
      levels = pendingLevels
    })
  elseif data.action == "DonationGoalsInformation" then
    updateDonationUI(data.data)
  end
end

function onReferralOpcode(proto, opcode, buffer)
  if opcode ~= REFERRAL_OPCODE then
    return
  end

  local ok, data = pcall(json.decode, buffer)
  if ok and data and data.action == "ReferralGoalsInformation" then
    updateReferralUI(data.data)
  end
end

modules.game_prizes = {
  toggle = toggle,
  openWindow = openWindow
}
