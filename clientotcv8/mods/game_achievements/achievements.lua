local CODE = 120
local ui = {}
local categoryWidgets = {}
local state = {
  achievements = {},
  currentFilter = "all",
  statusFilter = "all",
  mode = "achievements",
  searchQuery = "",
  cooldownUntil = 0,
  selected = nil
}

local LIST_TITLES = {
  all = "Achievements",
  kills = "Kills",
  donations = "Donations",
  level = "Level",
  quests = "Quests",
  craft = "Craft",
  tasks = "Tasks",
  special = "PK Monsters",
  trading = "NPC",
  titles = "Titles"
}



local function rw(id)
  if not ui.window then return nil end
  return ui.window:recursiveGetChildById(id)
end

local function sendPacket(action, data)
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(CODE, json.encode({ action = action, data = data or {} }))
  end
end

local function destroyWindow()
  if ui.window then
    ui.window:destroy()
    ui.window = nil
  end
end

local function normalize(text)
  return tostring(text or ""):lower()
end

local function isOnCooldown()
  return state.cooldownUntil and state.cooldownUntil > os.time()
end

local function matchesSearch(ach, query)
  if query == "" then return true end
  local hay = normalize(ach.title) .. " " .. normalize(ach.description) .. " " .. normalize(ach.requirement)
  return hay:find(query, 1, true) ~= nil
end

local function passesFilter(ach)
  if state.mode == "titles" then
    return ach.unlocked and matchesSearch(ach, state.searchQuery)
  end
  if state.currentFilter ~= "all" and ach.category ~= state.currentFilter then
    return false
  end
  if state.statusFilter == "progress" and ach.unlocked then
    return false
  end
  if state.statusFilter == "done" and not ach.unlocked then
    return false
  end
  return matchesSearch(ach, state.searchQuery)
end

local function progressOf(ach)
  local target = ach.target or 1
  if target <= 0 then return 0 end
  return math.min(100, math.floor((ach.current / target) * 100))
end

local function updateCooldownLabel()
  local lbl = rw("cooldownLabel")
  if not lbl then return end
  if isOnCooldown() then
    lbl:setText("Title change cooldown: " .. os.date("%d/%m %H:%M", state.cooldownUntil))
    lbl:setColor("#ff8855")
  else
    lbl:setText("You can change your title now")
    lbl:setColor("#55ff88")
  end
end

local function setDetail(ach)
  local title = rw("detailTitle")
  local desc = rw("detailDesc")
  local barBg = rw("progressBarBg")
  local fill = barBg and barBg:getChildById("progressBarFill")
  local prog = rw("detailProgress")
  local selectBtn = rw("selectButton")

  if not ach then
    if title then title:setText("Choose an achievement") end
    if desc then desc:setText("") end
    if prog then prog:setText("") end
    if fill then fill:setWidth(1) end
    if selectBtn then
      selectBtn:setEnabled(false)
      selectBtn:setText("Select")
    end
    return
  end

  local pct = progressOf(ach)
  if title then title:setText(ach.title) end
  if desc then
    if ach.unlocked then
      desc:setText(ach.description or "Completed")
    else
      desc:setText(ach.requirement or ach.description or "")
    end
  end
  if prog then
    prog:setText(string.format("%d / %d  (%d%%)", ach.current or 0, ach.target or 1, pct))
  end
  if fill and barBg then
    local w = math.floor(barBg:getWidth() * (pct / 100))
    if w < 1 then w = 1 end
    fill:setWidth(w)
    if ach.unlocked then
      fill:setBackgroundColor("#55ff88")
    elseif pct >= 80 then
      fill:setBackgroundColor("#66dd88")
    else
      fill:setBackgroundColor("#5599ff")
    end
  end

  if selectBtn then
    if ach.id == "none" or ach.unlocked then
      local using = ach.showcased or (ach.id == "none" and ach.showcased)
      selectBtn:setText(using and "Using" or "Use Title")
      selectBtn:setEnabled(not using and not isOnCooldown())
    else
      selectBtn:setText("Select")
      selectBtn:setEnabled(false)
    end
  end
end

local function highlightCategories()
  for _, w in ipairs(categoryWidgets) do
    local on = false
    local kind = w:getId()
    if state.mode == "titles" then
      on = kind == "catTitles"
    elseif kind == "statusProgress" then
      on = state.statusFilter == "progress"
    elseif kind == "statusDone" then
      on = state.statusFilter == "done"
    elseif kind == "catAll" then
      on = state.currentFilter == "all" and state.statusFilter == "all"
    else
      local cat = w.cat
      on = state.currentFilter == cat and state.statusFilter == "all"
    end
    w:setOn(on)
  end
end

local function selectRow(widget, ach)
  state.selected = ach
  if ui.scroll then
    for _, child in ipairs(ui.scroll:getChildren()) do
      child:setChecked(child == widget)
      if child == widget then
        child:focus()
      end
    end
  end
  setDetail(ach)
end

local function fillRow(widget, ach)
  local title = widget:getChildById("titleLabel")
  local pctLabel = widget:getChildById("percentLabel")
  local pct = progressOf(ach)

  title:setText(ach.title)

  if ach.id == "none" then
    pctLabel:setText("")
    title:setColor("#e6e6e6")
  elseif ach.unlocked then
    pctLabel:setText("DONE")
    pctLabel:setColor("#55ff88")
    title:setColor("#c8c8c8")
  else
    pctLabel:setText(pct .. "%")
    pctLabel:setColor(pct >= 80 and "#66dd88" or "#aaaaaa")
    title:setColor("#e6e6e6")
  end

  widget.onFocusChange = function(w, focused)
    if focused then
      selectRow(w, ach)
    end
  end
  widget.onClick = function()
    selectRow(widget, ach)
  end
  widget.onDoubleClick = function()
    selectRow(widget, ach)
    if ach.unlocked or ach.id == "none" then
      sendPacket("achievementsSetShowcase", { achievementId = ach.id })
    end
  end
end

local function sortPending(list)
  table.sort(list, function(a, b)
    local pa = progressOf(a)
    local pb = progressOf(b)
    if pa ~= pb then return pa > pb end
    return (a.target or 0) < (b.target or 0)
  end)
end

local function isAnyShowcased(list)
  for _, ach in ipairs(list) do
    if ach.showcased then return true end
  end
  return false
end

local function rebuildList()
  if not ui.window or not ui.scroll then return end
  ui.scroll:destroyChildren()
  state.selected = nil

  local unlockedCount, totalCount = 0, 0
  local pending, done, finished = {}, {}, {}

  for _, ach in ipairs(state.achievements) do
    totalCount = totalCount + 1
    if ach.unlocked then
      unlockedCount = unlockedCount + 1
      finished[#finished + 1] = ach
    end
    if passesFilter(ach) then
      if ach.unlocked then
        done[#done + 1] = ach
      else
        pending[#pending + 1] = ach
      end
    end
  end

  local listTitle = rw("listTitle")
  local header = rw("headerLabel")
  if state.mode == "titles" then
    if listTitle then listTitle:setText("Titles") end
    if header then header:setText("Select a title") end
    local anyShowcased = isAnyShowcased(finished)
    local none = { id = "none", title = "None", unlocked = true, showcased = not anyShowcased, current = 1, target = 1, description = "Hide your title." }
    local noneRow = g_ui.createWidget("AchievementListRow", ui.scroll)
    fillRow(noneRow, none)
    table.sort(finished, function(a, b)
      if a.showcased ~= b.showcased then return a.showcased end
      return a.title < b.title
    end)
    for _, ach in ipairs(finished) do
      if matchesSearch(ach, state.searchQuery) then
        local row = g_ui.createWidget("AchievementListRow", ui.scroll)
        fillRow(row, ach)
      end
    end
  else
    if listTitle then listTitle:setText(LIST_TITLES[state.currentFilter] or "Achievements") end
    if header then header:setText("Select an achievement") end
    sortPending(pending)
    table.sort(done, function(a, b) return a.title < b.title end)
    for _, ach in ipairs(pending) do
      local row = g_ui.createWidget("AchievementListRow", ui.scroll)
      fillRow(row, ach)
    end
    for _, ach in ipairs(done) do
      local row = g_ui.createWidget("AchievementListRow", ui.scroll)
      fillRow(row, ach)
    end
  end

  local summary = rw("summaryLabel")
  if summary then
    summary:setText(string.format("%d / %d unlocked", unlockedCount, totalCount))
  end

  setDetail(nil)
  updateCooldownLabel()
  highlightCategories()

  local first = ui.scroll:getChildByIndex(1)
  if first then
    first:focus()
  end
end

local CATEGORY_BY_ID = {
  catAll = { mode = "achievements", filter = "all", status = "all" },
  statusProgress = { mode = "achievements", filter = "all", status = "progress" },
  statusDone = { mode = "achievements", filter = "all", status = "done" },
  catKills = { mode = "achievements", filter = "kills", status = "all" },
  catDonations = { mode = "achievements", filter = "donations", status = "all" },
  catLevel = { mode = "achievements", filter = "level", status = "all" },
  catQuests = { mode = "achievements", filter = "quests", status = "all" },
  catCraft = { mode = "achievements", filter = "craft", status = "all" },
  catTasks = { mode = "achievements", filter = "tasks", status = "all" },
  catSpecial = { mode = "achievements", filter = "special", status = "all" },
  catNpc = { mode = "achievements", filter = "trading", status = "all" },
  catTitles = { mode = "titles", filter = "all", status = "all" }
}

local function onCategoryClick(widget)
  local cfg = CATEGORY_BY_ID[widget:getId()]
  if not cfg then return end
  state.mode = cfg.mode
  state.currentFilter = cfg.filter
  state.statusFilter = cfg.status
  rebuildList()
end

function openWindow()
  destroyWindow()
  ui.window = g_ui.displayUI("achievements")
  if not ui.window then return end

  ui.scroll = rw("achievementsScroll")

  categoryWidgets = {}
  local ids = {
    "catAll", "statusProgress", "statusDone",
    "catKills", "catDonations", "catLevel", "catQuests",
    "catCraft", "catTasks", "catSpecial", "catNpc", "catTitles"
  }
  local labels = {
    catAll = "All",
    statusProgress = "In Progress",
    statusDone = "Completed",
    catKills = "Kills",
    catDonations = "Donations",
    catLevel = "Level",
    catQuests = "Quests",
    catCraft = "Craft",
    catTasks = "Tasks",
    catSpecial = "PK Monsters",
    catNpc = "NPC",
    catTitles = "Titles"
  }
  for _, id in ipairs(ids) do
    local w = rw(id)
    if w then
      if labels[id] then w:setText(labels[id]) end
      categoryWidgets[#categoryWidgets + 1] = w
      w.onClick = function() onCategoryClick(w) end
    end
  end

  local search = rw("searchEdit")
  if search then
    search:setText("")
    search.onTextChange = function(_, text)
      state.searchQuery = normalize(text)
      rebuildList()
    end
  end

  local selectBtn = rw("selectButton")
  if selectBtn then
    selectBtn.onClick = function()
      if state.selected and (state.selected.unlocked or state.selected.id == "none") then
        sendPacket("achievementsSetShowcase", { achievementId = state.selected.id })
      end
    end
  end

  state.currentFilter = "all"
  state.statusFilter = "all"
  state.mode = "achievements"
  state.searchQuery = ""
  state.selected = nil

  local catPanel = rw("categoryPanel")
  if catPanel then
    catPanel:raise()
  end

  ui.window:show()
  ui.window:raise()
  ui.window:focus()
  sendPacket("achievementsOpen", {})
end

function toggle()
  if ui.window and ui.window:isVisible() then
    destroyWindow()
    sendPacket("achievementsClose", {})
  else
    openWindow()
  end
end

local function onExtendedOpcode(protocol, code, buffer)
  if code ~= CODE then return end
  local ok, packet = pcall(function() return json.decode(buffer) end)
  if not ok or not packet then return end

  if packet.action == "achievementsError" then
    displayErrorBox("Achievements", packet.data.message or "Unknown error.")
  elseif packet.action == "achievementsState" then
    state.achievements = packet.data.achievements or {}
    state.cooldownUntil = tonumber(packet.data.cooldownUntil) or 0
    rebuildList()
  end
end

function onGameEnd()
  destroyWindow()
end

function init()
  ProtocolGame.registerExtendedOpcode(CODE, onExtendedOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(CODE, onExtendedOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })
  destroyWindow()
end

modules.game_achievements = {
  toggle = toggle,
  openWindow = openWindow
}
