Achievements = Achievements or {}
Achievements.Definitions = {}
Achievements.ById = {}
Achievements.ByStatKey = {}

Achievements.TOTAL_QUEST_COUNT = 100

local function addTierSet(prefix, statKey, category, tiers)
  for _, t in ipairs(tiers) do
    Achievements.Definitions[#Achievements.Definitions + 1] = {
      id = prefix .. "_" .. t.value, statKey = statKey, category = category,
      target = t.value, title = t.title, description = t.description, requirement = t.requirement
    }
  end
end

-- =====================================================
-- KILLS
-- =====================================================
addTierSet("kill", "monsters_killed", "kills", {
  { value = 1,     title = "First Blood",         description = "Killed your first monster.",  requirement = "Kill 1 monster" },
  { value = 10,    title = "Novice Slayer",        description = "Killed 10 monsters.",         requirement = "Kill 10 monsters" },
  { value = 50,    title = "Monster Killer",       description = "Killed 50 monsters.",         requirement = "Kill 50 monsters" },
  { value = 100,   title = "Monster Hunter",       description = "Killed 100 monsters.",        requirement = "Kill 100 monsters" },
  { value = 300,   title = "Monster Slayer",       description = "Killed 300 monsters.",        requirement = "Kill 300 monsters" },
  { value = 500,   title = "Monster Destroyer",    description = "Killed 500 monsters.",        requirement = "Kill 500 monsters" },
  { value = 1000,  title = "Monster Executioner",  description = "Killed 1,000 monsters.",      requirement = "Kill 1,000 monsters" },
  { value = 3000,  title = "Monster Exterminator", description = "Killed 3,000 monsters.",      requirement = "Kill 3,000 monsters" },
  { value = 10000,  title = "Monster Annihilator",  description = "Killed 10,000 monsters.",      requirement = "Kill 10,000 monsters" },
  { value = 100000, title = "Monster Godslayer",    description = "Killed 100,000 monsters.",     requirement = "Kill 100,000 monsters" },
})

-- =====================================================
-- DONATIONS (quantidade de doações)
-- =====================================================
addTierSet("donate_count", "donation_count", "donations", {
  { value = 1,     title = "First Supporter",    description = "Made your first donation.", requirement = "Make 1 donation" },
  { value = 5,    title = "Loyal Supporter",    description = "Made 5 donations.",        requirement = "Make 5 donations" },
  { value = 10,    title = "Dedicated Supporter",description = "Made 10 donations.",        requirement = "Make 10 donations" },
  { value = 20,   title = "Big Supporter",      description = "Made 20 donations.",       requirement = "Make 20 donations" },
  { value = 30,   title = "Elite Supporter",    description = "Made 30 donations.",       requirement = "Make 30 donations" },
  { value = 50,   title = "Premium Supporter",  description = "Made 50 donations.",       requirement = "Make 50 donations" },
  { value = 100,  title = "Donor Legend",       description = "Made 100 donations.",     requirement = "Make 100 donations" },
  { value = 300,  title = "Donor Icon",         description = "Made 300 donations.",     requirement = "Make 300 donations" },
  { value = 500,  title = "Donor Titan",        description = "Made 500 donations.",     requirement = "Make 500 donations" },
  { value = 1000, title = "Donor Immortal",     description = "Made 1,000 donations.",    requirement = "Make 1,000 donations" },
})

-- =====================================================
-- DONATIONS (valor total em R$)
-- =====================================================
addTierSet("donate_value", "donation_value_brl", "donations", {
  { value = 1,     title = "Penny Investor", description = "Donated R$1 in total.",      requirement = "Donate R$1 in total" },
  { value = 10,    title = "Small Investor", description = "Donated R$10 in total.",     requirement = "Donate R$10 in total" },
  { value = 50,    title = "The Investor",       description = "Donated R$50 in total.",     requirement = "Donate R$50 in total" },
  { value = 100,   title = "The Big Investor",   description = "Donated R$100 in total.",    requirement = "Donate R$100 in total" },
  { value = 300,   title = "The Backer",     description = "Donated R$300 in total.",    requirement = "Donate R$300 in total" },
  { value = 500,   title = "The Boss",       description = "Donated R$500 in total.",    requirement = "Donate R$500 in total" },
  { value = 1000,  title = "The Bigger Boss",description = "Donated R$1,000 in total.",  requirement = "Donate R$1,000 in total" },
  { value = 3000,  title = "The Magnate",    description = "Donated R$3,000 in total.",  requirement = "Donate R$3,000 in total" },
  { value = 5000,  title = "The Tycoon",     description = "Donated R$5,000 in total.",  requirement = "Donate R$5,000 in total" },
  { value = 10000, title = "The Emperor",    description = "Donated R$10,000 in total.", requirement = "Donate R$10,000 in total" },
})

-- =====================================================
-- LEVEL (valor absoluto)
-- =====================================================
addTierSet("level", "player_level", "level", {
  { value = 1,     title = "Newcomer",          description = "Reached level 1.",      requirement = "Reach level 1" },
  { value = 10,    title = "Novice",            description = "Reached level 10.",     requirement = "Reach level 10" },
  { value = 30,    title = "Adventurer",        description = "Reached level 30.",     requirement = "Reach level 30" },
  { value = 50,    title = "Grand Adventurer",  description = "Reached level 50.",     requirement = "Reach level 50" },
  { value = 100,   title = "Veteran",           description = "Reached level 100.",    requirement = "Reach level 100" },
  { value = 120,   title = "Elite",             description = "Reached level 120.",    requirement = "Reach level 120" },
  { value = 150,   title = "The Champion",      description = "Reached level 150.",    requirement = "Reach level 150" },
  { value = 200,  title = "Living Legend",     description = "Reached level 200.",  requirement = "Reach level 200" },
  { value = 300,  title = "Mythical Hero",     description = "Reached level 300.",  requirement = "Reach level 300" },
  { value = 500,  title = "God Among Mortals", description = "Reached level 500.",  requirement = "Reach level 500" },
  { value = 1000, title = "Ascended Being",    description = "Reached level 1,000.", requirement = "Reach level 1,000" },
})

-- =====================================================
-- QUESTS
-- =====================================================
addTierSet("quest", "quests_completed", "quests", {
  { value = 1,     title = "Adventurer",     description = "Completed 1 quest.",       requirement = "Complete 1 quest" },
  { value = 2,    title = "Explorer",       description = "Completed 2 quests.",     requirement = "Complete 2 quests" },
  { value = 3,    title = "Pathfinder",     description = "Completed 3 quests.",     requirement = "Complete 3 quests" },
  { value = 5,   title = "Quest Master",   description = "Completed 5 quests.",    requirement = "Complete 5 quests" },
  { value = 10,   title = "Quest Champion", description = "Completed 10 quests.",    requirement = "Complete 10 quests" },
  { value = 20,   title = "Quest Legend",   description = "Completed 20 quests.",    requirement = "Complete 20 quests" },
  { value = 30,  title = "Quest Titan",    description = "Completed 30 quests.",  requirement = "Complete 30 quests" },
  { value = 40,  title = "Quest Deity",    description = "Completed 40 quests.",  requirement = "Complete 40 quests" },
  { value = 50,  title = "Quest Immortal", description = "Completed 50 quests.",  requirement = "Complete 50 quests" },
  { value = 100, title = "Quest Godlike",  description = "Completed 100 quests.", requirement = "Complete 100 quests" },
})
Achievements.Definitions[#Achievements.Definitions + 1] = {
  id = "quest_all", statKey = "quests_completed", category = "quests",
  target = Achievements.TOTAL_QUEST_COUNT, title = "Quests Legend",
  description = "Completed every quest in the game.", requirement = "Complete every quest in the game"
}

-- =====================================================
-- CRAFT (forja) — statKey continua forge_uses, categoria agora é "craft"
-- =====================================================
addTierSet("craft", "forge_uses", "craft", {
  { value = 1,     title = "Forge Apprentice", description = "Used the forge 1 time.",      requirement = "Use the forge 1 time" },
  { value = 10,    title = "Blacksmith",       description = "Used the forge 10 times.",    requirement = "Use the forge 10 times" },
  { value = 50,    title = "Skilled Blacksmith",description = "Used the forge 50 times.",    requirement = "Use the forge 50 times" },
  { value = 100,   title = "Master Blacksmith",description = "Used the forge 100 times.",    requirement = "Use the forge 100 times" },
  { value = 300,   title = "Grand Blacksmith", description = "Used the forge 300 times.",    requirement = "Use the forge 300 times" },
  { value = 500,   title = "Forge Champion",   description = "Used the forge 500 times.",    requirement = "Use the forge 500 times" },
  { value = 1000,  title = "Forge Legend",     description = "Used the forge 1,000 times.",  requirement = "Use the forge 1,000 times" },
  { value = 3000,  title = "Forge Titan",      description = "Used the forge 3,000 times.",  requirement = "Use the forge 3,000 times" },
  { value = 5000,  title = "Forge Deity",      description = "Used the forge 5,000 times.",  requirement = "Use the forge 5,000 times" },
  { value = 10000, title = "Forge Godlike",    description = "Used the forge 10,000 times.", requirement = "Use the forge 10,000 times" },
})

-- =====================================================
-- TASKS
-- =====================================================
addTierSet("task", "tasks_completed", "tasks", {
  { value = 1,     title = "Novice Hunter",    description = "Completed 1 task.",       requirement = "Complete 1 task" },
  { value = 10,    title = "Skilled Hunter",   description = "Completed 10 tasks.",     requirement = "Complete 10 tasks" },
  { value = 50,    title = "Expert Hunter",    description = "Completed 50 tasks.",     requirement = "Complete 50 tasks" },
  { value = 100,   title = "Master Hunter",    description = "Completed 100 tasks.",    requirement = "Complete 100 tasks" },
  { value = 300,   title = "Elite Hunter",     description = "Completed 300 tasks.",    requirement = "Complete 300 tasks" },
  { value = 500,   title = "Champion Hunter",  description = "Completed 500 tasks.",    requirement = "Complete 500 tasks" },
  { value = 1000,  title = "Legendary Hunter", description = "Completed 1,000 tasks.",  requirement = "Complete 1,000 tasks" },
  { value = 3000,  title = "Mythic Hunter",    description = "Completed 3,000 tasks.",  requirement = "Complete 3,000 tasks" },
  { value = 5000,  title = "Hunter Titan",     description = "Completed 5,000 tasks.",  requirement = "Complete 5,000 tasks" },
  { value = 10000, title = "Hunter Godlike",   description = "Completed 10,000 tasks.", requirement = "Complete 10,000 tasks" },
})

-- =====================================================
-- BLIGHTBURN (a mais fraca das especiais, ainda assim mais forte que comum)
-- =====================================================
addTierSet("blightburn", "kills_blightburn", "special", {
  { value = 1,     title = "Blightburn Initiate",     description = "Killed 1 Blightburn creature.",       requirement = "Kill 1 Blightburn creature" },
  { value = 10,    title = "Blightburn Hunter",        description = "Killed 10 Blightburn creatures.",     requirement = "Kill 10 Blightburn creatures" },
  { value = 50,    title = "Blightburn Slayer",        description = "Killed 50 Blightburn creatures.",     requirement = "Kill 50 Blightburn creatures" },
  { value = 100,   title = "Blightburn Destroyer",     description = "Killed 100 Blightburn creatures.",    requirement = "Kill 100 Blightburn creatures" },
  { value = 200,   title = "Blightburn Exterminator",  description = "Killed 200 Blightburn creatures.",    requirement = "Kill 200 Blightburn creatures" },
  { value = 500,   title = "Blightburn Annihilator",   description = "Killed 500 Blightburn creatures.",    requirement = "Kill 500 Blightburn creatures" },
  { value = 1000,  title = "Blightburn Nemesis",       description = "Killed 1,000 Blightburn creatures.",  requirement = "Kill 1,000 Blightburn creatures" },
  { value = 10000, title = "Blightburn Godslayer",     description = "Killed 10,000 Blightburn creatures.", requirement = "Kill 10,000 Blightburn creatures" },
})

-- =====================================================
-- INFERNAL (segunda mais forte)
-- =====================================================
addTierSet("infernal", "kills_infernal", "special", {
  { value = 1,     title = "Infernal Challenger",   description = "Killed 1 Infernal creature.",       requirement = "Kill 1 Infernal creature" },
  { value = 10,    title = "Infernal Hunter",       description = "Killed 10 Infernal creatures.",     requirement = "Kill 10 Infernal creatures" },
  { value = 50,    title = "Infernal Slayer",       description = "Killed 50 Infernal creatures.",     requirement = "Kill 50 Infernal creatures" },
  { value = 100,   title = "Infernal Destroyer",    description = "Killed 100 Infernal creatures.",    requirement = "Kill 100 Infernal creatures" },
  { value = 200,   title = "Infernal Bane",         description = "Killed 200 Infernal creatures.",    requirement = "Kill 200 Infernal creatures" },
  { value = 500,   title = "Infernal Reaper",       description = "Killed 500 Infernal creatures.",    requirement = "Kill 500 Infernal creatures" },
  { value = 1000,  title = "Infernal Conqueror",    description = "Killed 1,000 Infernal creatures.",  requirement = "Kill 1,000 Infernal creatures" },
  { value = 10000, title = "Infernal Overlord",     description = "Killed 10,000 Infernal creatures.", requirement = "Kill 10,000 Infernal creatures" },
})

-- =====================================================
-- DIABOLIC (a mais forte e mais rara de todas)
-- =====================================================
addTierSet("diabolic", "kills_diabolic", "special", {
  { value = 1,     title = "Diabolic Slayer",             description = "Killed 1 Diabolic creature.",       requirement = "Kill 1 Diabolic creature" },
  { value = 10,    title = "Diabolic Reaper",              description = "Killed 10 Diabolic creatures.",     requirement = "Kill 10 Diabolic creatures" },
  { value = 50,    title = "Diabolic Conqueror",           description = "Killed 50 Diabolic creatures.",     requirement = "Kill 50 Diabolic creatures" },
  { value = 100,   title = "Diabolic Vanquisher",          description = "Killed 100 Diabolic creatures.",    requirement = "Kill 100 Diabolic creatures" },
  { value = 200,   title = "Diabolic Doombringer",         description = "Killed 200 Diabolic creatures.",    requirement = "Kill 200 Diabolic creatures" },
  { value = 500,   title = "Diabolic Harbinger of Doom",   description = "Killed 500 Diabolic creatures.",    requirement = "Kill 500 Diabolic creatures" },
  { value = 1000,  title = "Diabolic Apex Predator",       description = "Killed 1,000 Diabolic creatures.",  requirement = "Kill 1,000 Diabolic creatures" },
  { value = 10000, title = "Diabolic World Ender",         description = "Killed 10,000 Diabolic creatures.", requirement = "Kill 10,000 Diabolic creatures" },
})

-- =====================================================
-- GOLD GASTO EM NPC
-- =====================================================
addTierSet("npcgold", "npc_gold_spent", "trading", {
  { value = 100,        title = "Buyer",           description = "Spent 100 gold coins on NPCs.",           requirement = "Spend 100 gold coins on NPCs" },
  { value = 500,        title = "Regular Customer",description = "Spent 500 gold coins on NPCs.",           requirement = "Spend 500 gold coins on NPCs" },
  { value = 1000,       title = "Loyal Customer",  description = "Spent 1,000 gold coins on NPCs.",         requirement = "Spend 1,000 gold coins on NPCs" },
  { value = 10000,      title = "VIP Customer",    description = "Spent 10,000 gold coins on NPCs.",        requirement = "Spend 10,000 gold coins on NPCs" },
  { value = 100000,     title = "Big Spender",     description = "Spent 100,000 gold coins on NPCs.",       requirement = "Spend 100,000 gold coins on NPCs" },
  { value = 1000000,    title = "Grand Investor",  description = "Spent 1,000,000 gold coins on NPCs.",     requirement = "Spend 1,000,000 gold coins on NPCs" },
  { value = 10000000,   title = "Trade Magnate",   description = "Spent 10,000,000 gold coins on NPCs.",    requirement = "Spend 10,000,000 gold coins on NPCs" },
  { value = 100000000,  title = "Trade Emperor",   description = "Spent 100,000,000 gold coins on NPCs.",   requirement = "Spend 100,000,000 gold coins on NPCs" },
  { value = 1000000000, title = "God of Commerce", description = "Spent 1,000,000,000 gold coins on NPCs.", requirement = "Spend 1,000,000,000 gold coins on NPCs" },
})

for _, def in ipairs(Achievements.Definitions) do
  Achievements.ById[def.id] = def
  Achievements.ByStatKey[def.statKey] = Achievements.ByStatKey[def.statKey] or {}
  table.insert(Achievements.ByStatKey[def.statKey], def)
end
for _, list in pairs(Achievements.ByStatKey) do
  table.sort(list, function(a, b) return a.target < b.target end)
end