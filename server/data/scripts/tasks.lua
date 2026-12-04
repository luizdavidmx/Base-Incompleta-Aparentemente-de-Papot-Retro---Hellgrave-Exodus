local RewardType = {
  Points = 1,
  Experience = 2,
  Gold = 3,
  Item = 4,
  Storage = 5,
  Teleport = 6
}

local Config = {
  TasksOpCode = 110,

  StoragePoints = 87613,

  StorageSlot = 87614, -- 87615 - 87625 reserved
  StorageKillsSelected = 87626, -- 87627 - 87637 reserved
  StorageKillsCurrent = 87638, -- 87639 - 87649 reserved

  -- Fração das kills.
  -- 100 = 1 kill
  -- 50 = 0.5 kill
  -- 25 = 0.25 kill
  StorageKillsRemainder = 87650, -- 87651 - 87660 reserved

  StorageExtraTaskSlot = 87661, -- Indica se o player comprou o slot extra de task (0/1)

  -- Cooldown por task (indexado por taskId, não por slot)
  CooldownTime = 6 * 60 * 60, -- 12 horas em segundos
  StorageCooldownBase = 87700, -- 87700 - 87899 reservado (suporta até 200 tasks)

  ActiveTasksLimit = 2, -- Limite base, sem compra do slot extra
  MaxTasksLimit = 3,    -- Limite máximo possível (base + slot extra comprado)

  RecommendedLevelRange = 10,

  RequiredKills = {
    Min = 300,
    Max = 1500
  },

  KillsForBonus = 30,

  PointsIncrease = 10,
  ExperienceIncrease = 11,
  GoldIncrease = 11,

  Party = {
    Enabled = true,
    Range = 8
  },

  Ranks = {
    [5] = "Huntsman",
    [15] = "Ranger",
    [30] = "Big Game Hunter",
    [45] = "Trophy Hunter",
    [60] = "Pro Hunter",
    [75] = "Elite Hunter"
  },

  Tasks = {
    --[[
      {
        RaceName = "Trolls", -- Name of the task
        Level = 8, -- Recommended level for this task (see RecommendedLevelRange)
        Monsters = {"Troll", "Troll Champion"}, -- List of monsters that count for the task, case-sensitive
        Rewards = {
           -- Adds rank points
 -- Gives experience
          {Type = RewardType.Gold, BaseValue = 500} -- Gives gold coins to bank
          {Type = RewardType.Item, Id = 2353, Amount = 1}, -- Rewards with 1 Burning Heart item
          {Type = RewardType.Storage, Key = 1234, Value = 1, Description = "Access to new hunting area"}, -- Sets storage 1234 with value 1
          {Type = RewardType.Teleport, Position = Position(1000, 1000, 7), Description = "Troll Boss fight"} -- Teleports to Position when task is completed
        }
      },
    ]]
    {
      RaceName = "Rats",
      Level = 8,
      Monsters = {"Rat", "Cave Rat"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1000},
        {Type = RewardType.Gold, BaseValue = 500},
        {Type = RewardType.Storage, Key = 89021, Value = 1, Description = "Access to the boss: Alfa Rat"},
      }
    },
    {
      RaceName = "Snakes",
      Level = 8,
      Monsters = {"Snake"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1200},
        {Type = RewardType.Gold, BaseValue = 600},
      }
    },
    {
      RaceName = "Wolves",
      Level = 8,
      Monsters = {"Wolf", "Winter Wolf"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1200},
        {Type = RewardType.Gold, BaseValue = 600},
        {Type = RewardType.Storage, Key = 89030, Value = 1, Description = "Access to the boss: Alfa Wolf"},
      }
    },
    {
      RaceName = "Bugs",
      Level = 8,
      Monsters = {"Bug"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1200},
        {Type = RewardType.Gold, BaseValue = 600},
      }
    },
    {
      RaceName = "Wasps",
      Level = 8,
      Monsters = {"Wasp"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1300},
        {Type = RewardType.Gold, BaseValue = 500},
        {Type = RewardType.Storage, Key = 89029, Value = 1, Description = "Access to the boss: Alfa Wasp"},
      }
    },
    {
      RaceName = "Goblins",
      Level = 8,
      Monsters = {"Goblin"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1300},
        {Type = RewardType.Gold, BaseValue = 500},
        {Type = RewardType.Storage, Key = 89013, Value = 1, Description = "Access to the boss: Alfa Goblin"},
      }
    },
    {
      RaceName = "Trolls",
      Level = 8,
      Monsters = {"Troll", "Frost Troll", "Swamp Troll"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2500},
        {Type = RewardType.Gold, BaseValue = 1000},
        {Type = RewardType.Storage, Key = 89025, Value = 1, Description = "Access to the boss: Alfa Troll"},
      }
    },
    {
      RaceName = "Scorpions",
      Level = 8,
      Monsters = {"Scorpion"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2500},
        {Type = RewardType.Gold, BaseValue = 500},
      }
    },
    {
      RaceName = "Larvas",
      Level = 8,
      Monsters = {"Larva"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2300},
        {Type = RewardType.Gold, BaseValue = 1200},
        {Type = RewardType.Storage, Key = 89017, Value = 1, Description = "Access to the boss: Alfa Larva"},
      }
    },
    {
      RaceName = "Dwarves",
      Level = 8,
      Monsters = {"Dwarf"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2300},
        {Type = RewardType.Gold, BaseValue = 1200},
        {Type = RewardType.Storage, Key = 89010, Value = 1, Description = "Access to the boss: Alfa Dwarf"},
      }
    },
    {
      RaceName = "Elves",
      Level = 8,
      Monsters = {"Elf"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1500},
        {Type = RewardType.Gold, BaseValue = 500},
        {Type = RewardType.Storage, Key = 89011, Value = 1, Description = "Access to the boss: Alfa Elf"},
      }
    },
    {
      RaceName = "Amazons",
      Level = 8,
      Monsters = {"Amazon"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2500},
        {Type = RewardType.Gold, BaseValue = 1000},
      }
    },
    {
      RaceName = "Valkyries",
      Level = 8,
      Monsters = {"Valkyrie"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 3100},
        {Type = RewardType.Gold, BaseValue = 2000},
        {Type = RewardType.Storage, Key = 89026, Value = 1, Description = "Access to the boss: Alfa Valkyrie"},
      }
    },
    {
      RaceName = "Skeletons",
      Level = 8,
      Monsters = {"Skeleton"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2500},
        {Type = RewardType.Gold, BaseValue = 1200},
      }
    },
    {
      RaceName = "Rotworms",
      Level = 8,
      Monsters = {"Rotworm"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 3000},
        {Type = RewardType.Gold, BaseValue = 1800},
        {Type = RewardType.Storage, Key = 89022, Value = 1, Description = "Access to the boss: Alfa Rotworm"},
      }
    },
    {
      RaceName = "Small Spiders",
      Level = 8,
      Monsters = {"Spider", "Poison Spider"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 1500},
        {Type = RewardType.Gold, BaseValue = 750},
      }
    },
    {
      RaceName = "Orcs",
      Level = 12,
      Monsters = {"Orc", "Orc Spearman", "Orc Shaman", "Orc Warrior", "Orc Rider"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 3200},
        {Type = RewardType.Gold, BaseValue = 1800},
      }
    },
    {
      RaceName = "Minotaurs",
      Level = 12,
      Monsters = {"Minotaur", "Minotaur Archer", "Minotaur Mage", "Minotaur Guard"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 3500},
        {Type = RewardType.Gold, BaseValue = 2000},
        {Type = RewardType.Storage, Key = 89019, Value = 1, Description = "Access to the boss: Alfa Minotaur"},
      }
    },
    {
      RaceName = "Out Laws",
      Level = 20,
      Monsters = {"Bandit", "Smuggler", "Assassin", "Wild Warrior"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 3500},
        {Type = RewardType.Gold, BaseValue = 2000},
      }
    },
    {
      RaceName = "Slimes",
      Level = 25,
      Monsters = {"Slime"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 5500},
        {Type = RewardType.Gold, BaseValue = 3200},
      }
    },
    {
      RaceName = "Crocodiles",
      Level = 25,
      Monsters = {"Crocodile"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 4800},
        {Type = RewardType.Gold, BaseValue = 2500},
      }
    },
    {
      RaceName = "Ghoul",
      Level = 25,
      Monsters = {"Ghoul"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 6000},
        {Type = RewardType.Gold, BaseValue = 2500},
      }
    },
    {
      RaceName = "Tortoises", -- 89024
      Level = 35,
      Monsters = {"Tortoise", "Thornback Tortoise"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 6500},
        {Type = RewardType.Gold, BaseValue = 3000},
        {Type = RewardType.Storage, Key = 89024, Value = 1, Description = "Access to the boss: Alfa Tortoise"},
      }
    },
    {
      RaceName = "Lizards",
      Level = 40,
      Monsters = {"Lizard Sentinel", "Lizard Templar", "Lizard Snakecharmer"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 12000},
        {Type = RewardType.Gold, BaseValue = 3000},
      }
    },
    {
      RaceName = "Apes",
      Level = 40,
      Monsters = {"Kongra", "Sibang", "Merlkin"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 12000},
        {Type = RewardType.Gold, BaseValue = 3000},
      }
    },
    {
      RaceName = "Cyclopses",
      Level = 40,
      Monsters = {"Cyclops", "Cyclops Drone", "Cyclops Smith"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 10000},
        {Type = RewardType.Gold, BaseValue = 3000},
        {Type = RewardType.Storage, Key = 89004, Value = 1, Description = "Access to the boss: Alfa Cyclops"},
      }
    },
    {
      RaceName = "High Orcs",
      Level = 40,
      Monsters = {"Orc Leader", "Orc Berserker", "Orc Warlord"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 13000},
        {Type = RewardType.Gold, BaseValue = 3500},
        {Type = RewardType.Storage, Key = 89014, Value = 1, Description = "Access to the boss: Alfa High Warlord"},
      }
    },
    {
      RaceName = "High Dwarves",
      Level = 40,
      Monsters = {"Dwarf Soldier", "Dwarf Guard", "Dwarf Geomancer"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 11000},
        {Type = RewardType.Gold, BaseValue = 3000},
      }
    },
    {
      RaceName = "Elves High",
      Level = 40,
      Monsters = {"Elf Scout", "Elf Arcanist"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 7000},
        {Type = RewardType.Gold, BaseValue = 3800},
        {Type = RewardType.Storage, Key = 89012, Value = 1, Description = "Access to the boss: Alfa Elf Arcanist"},
      }
    },
    {
      RaceName = "Scarabs",
      Level = 40,
      Monsters = {"Scarab"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 9000},
        {Type = RewardType.Gold, BaseValue = 7000},
      }
    },
    {
      RaceName = "Demon Skeletons",
      Level = 40,
      Monsters = {"Demon Skeleton"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 14000},
        {Type = RewardType.Gold, BaseValue = 4500},
      }
    },
    {
      RaceName = "Necromancers",
      Level = 50,
      Monsters = {"Necromancer"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 20000},
        {Type = RewardType.Gold, BaseValue = 8000},
        {Type = RewardType.Storage, Key = 89020, Value = 1, Description = "Access to the boss: Alfa Necromancer"},
      }
    },
    {
      RaceName = "Bonebeasts",
      Level = 50,
      Monsters = {"Bonebeast"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 20000},
        {Type = RewardType.Gold, BaseValue = 7000},
      }
    },
    {
      RaceName = "Vampires",
      Level = 50,
      Monsters = {"Vampire"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 20000},
        {Type = RewardType.Gold, BaseValue = 7000},
        {Type = RewardType.Storage, Key = 89027, Value = 1, Description = "Access to the boss: Alfa Vampire"},
      }
    },
    {
      RaceName = "Liches",
      Level = 60,
      Monsters = {"Lich"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 30000},
        {Type = RewardType.Gold, BaseValue = 10000},
      }
    },
    {
      RaceName = "Banshes",
      Level = 60,
      Monsters = {"Banshee"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 35000},
        {Type = RewardType.Gold, BaseValue = 10000},
      }
    },
    {
      RaceName = "Ancient Scarabs",
      Level = 60,
      Monsters = {"Ancient Scarab"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 40000},
        {Type = RewardType.Gold, BaseValue = 13000},
        {Type = RewardType.Storage, Key = 89001, Value = 1, Description = "Access to the boss: Alfa Ancient Scarab"},
      }
    },
    {
      RaceName = "Dragons",
      Level = 60,
      Monsters = {"Dragon"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 30000},
        {Type = RewardType.Gold, BaseValue = 9000},
      }
    },
    {
      RaceName = "Giant Spiders",
      Level = 60,
      Monsters = {"Giant Spider"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 25000},
        {Type = RewardType.Gold, BaseValue = 8000},
      }
    },
    {
      RaceName = "Dragon Lords",
      Level = 70,
      Monsters = {"Dragon Lord"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 60000},
        {Type = RewardType.Gold, BaseValue = 15000},
        {Type = RewardType.Storage, Key = 89009, Value = 1, Description = "Access to the boss: Alfa Dragon Lord"},
      }
    },
    {
      RaceName = "Heroes",
      Level = 70,
      Monsters = {"Hero"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 35000},
        {Type = RewardType.Gold, BaseValue = 10000},
      }
    },
    {
      RaceName = "Hydras",
      Level = 70,
      Monsters = {"Hydra"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 70000},
        {Type = RewardType.Gold, BaseValue = 16000},
        {Type = RewardType.Storage, Key = 89015, Value = 1, Description = "Access to the boss: Alfa Hydra"},
      }
    },
    {
      RaceName = "Frost Dragons",
      Level = 70,
      Monsters = {"Frost Dragon"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 75000},
        {Type = RewardType.Gold, BaseValue = 17000},
      }
    },
    {
      RaceName = "Serpent Spawn",
      Level = 80,
      Monsters = {"Serpent Spawn"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 110000},
        {Type = RewardType.Gold, BaseValue = 25000},
        {Type = RewardType.Storage, Key = 89007, Value = 1, Description = "Access to the boss: Alfa Serpent Spawn"},
      }
    },
    {
      RaceName = "Behemoths",
      Level = 80,
      Monsters = {"Behemoth"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 120000},
        {Type = RewardType.Gold, BaseValue = 25000},
      }
    },
    {
      RaceName = "Warlocks",
      Level = 80,
      Monsters = {"Warlock"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 90000},
        {Type = RewardType.Gold, BaseValue = 18000},
        {Type = RewardType.Storage, Key = 89028, Value = 1, Description = "Access to the boss: Alfa Warlock"},
      }
    },
    {
      RaceName = "Demons",
      Level = 100,
      Monsters = {"Demon"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 150000},
        {Type = RewardType.Gold, BaseValue = 28000},
        {Type = RewardType.Storage, Key = 89006, Value = 1, Description = "Access to the boss: Alfa Demon"},
      }
    },
    {
      RaceName = "Barbarians",
      Level = 40,
      Monsters = {"Barbarian Bloodwalker", "Barbarian Brutetamer", "Barbarian Headsplitter", "Barbarian Skullhunter"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 12000},
        {Type = RewardType.Gold, BaseValue = 3000},
        {Type = RewardType.Storage, Key = 89002, Value = 1, Description = "Access to the boss: Alfa Barbarian"},
      }
    },
    {
      RaceName = "Blue Djinn",
      Level = 40,
      Monsters = {"Blue Djinn"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 10000},
        {Type = RewardType.Gold, BaseValue = 3000},
        {Type = RewardType.Storage, Key = 89003, Value = 1, Description = "Access to the boss: Alfa Blue Djinn"},
      }
    },
    {
      RaceName = "Green Djinn",
      Level = 40,
      Monsters = {"Green Djinn", "Efreet"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 10000},
        {Type = RewardType.Gold, BaseValue = 3000},
        {Type = RewardType.Storage, Key = 89008, Value = 1, Description = "Access to the boss: Alfa Green Djinn"},
      }
    },
    {
      RaceName = "Dark Torturer",
      Level = 150,
      Monsters = {"Dark Torturer"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 200000},
        {Type = RewardType.Gold, BaseValue = 30000},
        {Type = RewardType.Storage, Key = 89005, Value = 1, Description = "Access to the boss: Alfa Dark Torturer"},
      }
    },
    {
      RaceName = "Ice Witch",
      Level = 50,
      Monsters = {"Ice Witch"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 25000},
        {Type = RewardType.Gold, BaseValue = 10000},
        {Type = RewardType.Storage, Key = 89016, Value = 1, Description = "Access to the boss: Alfa Ice Witch"},
      }
    },
    {
      RaceName = "Mammoth",
      Level = 20,
      Monsters = {"Mammoth"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 8000},
        {Type = RewardType.Gold, BaseValue = 1000},
        {Type = RewardType.Storage, Key = 89018, Value = 1, Description = "Access to the boss: Alfa Mammoth"},
      }
    },
    {
      RaceName = "Tarantula",
      Level = 40,
      Monsters = {"Tarantula"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 10000},
        {Type = RewardType.Gold, BaseValue = 1500},
        {Type = RewardType.Storage, Key = 89023, Value = 1, Description = "Access to the boss: Alfa Tarantula"},
      }
    },
    {
      RaceName = "Mutated Rat",
      Level = 20,
      Monsters = {"Mutated Rat"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 4000},
        {Type = RewardType.Gold, BaseValue = 1000},
      }
    },
    {
      RaceName = "Mutated Bat",
      Level = 20,
      Monsters = {"Mutated Bat"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 4000},
        {Type = RewardType.Gold, BaseValue = 1000},
      }
    },
    {
      RaceName = "Mutated Tiger",
      Level = 45,
      Monsters = {"Mutated Tiger"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 9000},
        {Type = RewardType.Gold, BaseValue = 2500},
      }
    },
    {
      RaceName = "Mutated Human",
      Level = 55,
      Monsters = {"Mutated Human"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 15000},
        {Type = RewardType.Gold, BaseValue = 4000},
      }
    },
    {
      RaceName = "Yalahari",
      Level = 50,
      Monsters = {"Yalahari"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 12000},
        {Type = RewardType.Gold, BaseValue = 3500},
      }
    },
    {
      RaceName = "Gang Member",
      Level = 20,
      Monsters = {"Gang Member"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 4500},
        {Type = RewardType.Gold, BaseValue = 1500},
      }
    },
    {
      RaceName = "Carrion Worm",
      Level = 30,
      Monsters = {"Carrion Worm"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 6000},
        {Type = RewardType.Gold, BaseValue = 2000},
      }
    },
    {
      RaceName = "Nomad",
      Level = 60,
      Monsters = {"Nomad"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 22000},
        {Type = RewardType.Gold, BaseValue = 6000},
      }
    },
    {
      RaceName = "Grim Reaper",
      Level = 100,
      Monsters = {"Grim Reaper"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 160000},
        {Type = RewardType.Gold, BaseValue = 28000},
      }
    },
    {
      RaceName = "Hellspawn",
      Level = 70,
      Monsters = {"Hellspawn"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 60000},
        {Type = RewardType.Gold, BaseValue = 15000},
      }
    },
    {
      RaceName = "Crazed Beggar",
      Level = 15,
      Monsters = {"Crazed Beggar"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2500},
        {Type = RewardType.Gold, BaseValue = 800},
      }
    },
    {
      RaceName = "Wyrm",
      Level = 60,
      Monsters = {"Wyrm"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 28000},
        {Type = RewardType.Gold, BaseValue = 8500},
      }
    },
 
    -- ===== NOVAS TASKS (segunda leva - lista completa/atualizada) =====
 
    {
      RaceName = "Zombie",
      Level = 15,
      Monsters = {"Zombie"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 2500},
        {Type = RewardType.Gold, BaseValue = 800},
      }
    },
    {
      RaceName = "Bog Raider",
      Level = 25,
      Monsters = {"Bog Raider"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 5000},
        {Type = RewardType.Gold, BaseValue = 2500},
      }
    },
    {
      RaceName = "Gladiator",
      Level = 45,
      Monsters = {"Gladiator"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 10000},
        {Type = RewardType.Gold, BaseValue = 3000},
      }
    },
    {
      RaceName = "Undead Gladiator",
      Level = 55,
      Monsters = {"Undead Gladiator"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 16000},
        {Type = RewardType.Gold, BaseValue = 4500},
      }
    },
    {
      RaceName = "Braindeath",
      Level = 50,
      Monsters = {"Braindeath"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 14000},
        {Type = RewardType.Gold, BaseValue = 4000},
      }
    },
    {
      -- Task única cobrindo a família Quara inteira, no mesmo padrão das
      -- outras tasks de família (Orcs, Minotaurs, Barbarians, etc), já que
      -- você listou "QUARAS" separado dos 5 tipos individuais. Se na
      -- verdade você quer 5 tasks separadas (uma por tipo), me fala que eu
      -- desmembro.
      RaceName = "Quaras",
      Level = 50,
      Monsters = {"Quara Predator", "Quara Constrictor", "Quara Hydromancer", "Quara Mantassin", "Quara Pincher"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 13000},
        {Type = RewardType.Gold, BaseValue = 4000},
      }
    },
    {
      RaceName = "Acid Blob",
      Level = 75,
      Monsters = {"Acid Blob"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 65000},
        {Type = RewardType.Gold, BaseValue = 16000},
      }
    },
    {
      RaceName = "Death Blob",
      Level = 78,
      Monsters = {"Death Blob"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 70000},
        {Type = RewardType.Gold, BaseValue = 17000},
      }
    },
    {
      RaceName = "Mercury Blob",
      Level = 80,
      Monsters = {"Mercury Blob"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 75000},
        {Type = RewardType.Gold, BaseValue = 17500},
      }
    },
    {
      RaceName = "Nightmare",
      Level = 75,
      Monsters = {"Nightmare"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 65000},
        {Type = RewardType.Gold, BaseValue = 16000},
      }
    },
    {
      RaceName = "Nightmare Scion",
      Level = 90,
      Monsters = {"Nightmare Scion"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 100000},
        {Type = RewardType.Gold, BaseValue = 20000},
      }
    },
    {
      RaceName = "Destroyer",
      Level = 80,
      Monsters = {"Destroyer"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 90000},
        {Type = RewardType.Gold, BaseValue = 18000},
      }
    },
    {
      RaceName = "Defiler",
      Level = 100,
      Monsters = {"Defiler"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 130000},
        {Type = RewardType.Gold, BaseValue = 25000},
      }
    },
    {
      RaceName = "Plaguesmith",
      Level = 110,
      Monsters = {"Plaguesmith"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 170000},
        {Type = RewardType.Gold, BaseValue = 30000},
      }
    },
    {
      RaceName = "War Golem",
      Level = 90,
      Monsters = {"War Golem"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 100000},
        {Type = RewardType.Gold, BaseValue = 20000},
      }
    },
    {
      RaceName = "Worker Golem",
      Level = 85,
      Monsters = {"Worker Golem"},
      Rewards = {
        
        {Type = RewardType.Experience, BaseValue = 90000},
        {Type = RewardType.Gold, BaseValue = 18500},
      }
    },

    -- ===== NOVAS TASKS (Yalahar / Svargrond) =====

    {
      RaceName = "Bat",
      Level = 10,
      Monsters = {"Bat"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 2000},
        {Type = RewardType.Gold, BaseValue = 600},
      }
    },
    {
      RaceName = "Silver Rabbit",
      Level = 8,
      Monsters = {"Silver Rabbit"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 1500},
        {Type = RewardType.Gold, BaseValue = 500},
      }
    },
    {
      RaceName = "Husky",
      Level = 15,
      Monsters = {"Husky"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 2500},
        {Type = RewardType.Gold, BaseValue = 800},
      }
    },
    {
      RaceName = "Dark Apprentice",
      Level = 20,
      Monsters = {"Dark Apprentice"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 4000},
        {Type = RewardType.Gold, BaseValue = 1200},
      }
    },
    {
      RaceName = "Mad Scientist",
      Level = 20,
      Monsters = {"Mad Scientist"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 4200},
        {Type = RewardType.Gold, BaseValue = 1300},
      }
    },
    {
      RaceName = "Ghost",
      Level = 35,
      Monsters = {"Ghost"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 7000},
        {Type = RewardType.Gold, BaseValue = 2000},
      }
    },
    {
      RaceName = "Dark Magician",
      Level = 35,
      Monsters = {"Dark Magician"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 8000},
        {Type = RewardType.Gold, BaseValue = 2200},
      }
    },
    {
      RaceName = "Nightstalker",
      Level = 45,
      Monsters = {"Nightstalker"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 9500},
        {Type = RewardType.Gold, BaseValue = 2600},
      }
    },
    {
      RaceName = "Vampire Bride",
      Level = 55,
      Monsters = {"Vampire Bride"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 15000},
        {Type = RewardType.Gold, BaseValue = 4000},
      }
    },
    {
      RaceName = "Damaged Worker Golem",
      Level = 45,
      Monsters = {"Damaged Worker Golem"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 9000},
        {Type = RewardType.Gold, BaseValue = 2500},
      }
    },
    {
      RaceName = "Ice Golem",
      Level = 40,
      Monsters = {"Ice Golem"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 9000},
        {Type = RewardType.Gold, BaseValue = 2500},
      }
    },
    {
      RaceName = "Crystal Spider",
      Level = 45,
      Monsters = {"Crystal Spider"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 9500},
        {Type = RewardType.Gold, BaseValue = 2700},
      }
    },
    {
      RaceName = "Quara Predator Scout",
      Level = 40,
      Monsters = {"Quara Predator Scout"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 8000},
        {Type = RewardType.Gold, BaseValue = 2200},
      }
    },
    {
      RaceName = "Quara Constrictor Scout",
      Level = 35,
      Monsters = {"Quara Constrictor Scout"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 7000},
        {Type = RewardType.Gold, BaseValue = 2000},
      }
    },
    {
      RaceName = "Quara Hydromancer Scout",
      Level = 45,
      Monsters = {"Quara Hydromancer Scout"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 9500},
        {Type = RewardType.Gold, BaseValue = 2700},
      }
    },
    {
      RaceName = "Quara Mantassin Scout",
      Level = 40,
      Monsters = {"Quara Mantassin Scout"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 8000},
        {Type = RewardType.Gold, BaseValue = 2200},
      }
    },
    {
      RaceName = "Quara Pincher Scout",
      Level = 40,
      Monsters = {"Quara Pincher Scout"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 8000},
        {Type = RewardType.Gold, BaseValue = 2200},
      }
    },
    {
      RaceName = "Mummy",
      Level = 35,
      Monsters = {"Mummy"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 7500},
        {Type = RewardType.Gold, BaseValue = 2100},
      }
    },
    {
      RaceName = "Crypt Shambler",
      Level = 40,
      Monsters = {"Crypt Shambler"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 8500},
        {Type = RewardType.Gold, BaseValue = 2300},
      }
    },
    {
      RaceName = "Gargoyle",
      Level = 35,
      Monsters = {"Gargoyle"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 7500},
        {Type = RewardType.Gold, BaseValue = 2100},
      }
    },
    {
      RaceName = "Lost Soul",
      Level = 80,
      Monsters = {"Lost Soul"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 100000},
        {Type = RewardType.Gold, BaseValue = 22000},
      }
    },
    {
      RaceName = "Infernalist",
      Level = 75,
      Monsters = {"Infernalist"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 70000},
        {Type = RewardType.Gold, BaseValue = 16000},
      }
    },
    {
      RaceName = "Frost Giant",
      Level = 65,
      Monsters = {"Frost Giant"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 45000},
        {Type = RewardType.Gold, BaseValue = 12000},
      }
    },
    {
      RaceName = "Frost Giantess",
      Level = 65,
      Monsters = {"Frost Giantess"},
      Rewards = {
        {Type = RewardType.Experience, BaseValue = 42000},
        {Type = RewardType.Gold, BaseValue = 11000},
      }
    },
  }
}

local Cache = {}

local StartupEvent = GlobalEvent("TasksStartUp")

function StartupEvent.onStartup()
  Cache.Ranks = {}

  local ordered = {}

  for key, _ in pairs(Config.Ranks) do
    table.insert(ordered, key)
  end

  table.sort(ordered)

  local firstRank = ordered[1]

  if firstRank then
    for k = 0, firstRank - 1 do
      Cache.Ranks[k] = Config.Ranks[firstRank]
    end

    for i = 1, #ordered do
      local from = ordered[i]
      local to = i == #ordered and ordered[i] or ordered[i + 1] - 1

      for k = from, to do
        Cache.Ranks[k] = Config.Ranks[from]
      end

      Cache.LastRank = from
    end
  end

  Cache.Tasks = {}

  for id, task in ipairs(Config.Tasks) do
    for _, name in ipairs(task.Monsters) do
      Cache.Tasks[name] = id
    end
  end

  for _, task in ipairs(Config.Tasks) do
    if not task.Outfits then
      task.Outfits = {}

      for _, monster in ipairs(task.Monsters) do
        local monsterType = MonsterType(monster)

        if monsterType then
          table.insert(task.Outfits, monsterType:getOutfitOTC())
        end
      end
    end
  end

  return true
end

local LoginEvent = CreatureEvent("TasksLogin")

function LoginEvent.onLogin(player)
  player:registerEvent("TasksExtended")
  player:registerEvent("TasksKill")
  player:sendTasksData()
  return true
end

local ExtendedEvent = CreatureEvent("TasksExtended")

function ExtendedEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= Config.TasksOpCode then
    return true
  end

  local status, json_data = pcall(function()
    return json.decode(buffer)
  end)

  if not status then
    return false
  end

  local action = json_data.action
  local data = json_data.data

  if action == "start" then
    player:startNewTask(data.taskId, data.kills)
  elseif action == "cancel" then
    player:cancelTask(data)
  elseif action == "toggleTask" then
    player:sendTasksData()
  end

  return true
end

function Player:openTasksList()
  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "open"
  }))
end

function Player:closeTasksList()
  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "close"
  }))
end

-- Formata segundos em "Xh Ymin" / "Ymin" para mensagens ao player
function Player:formatCooldownTime(seconds)
  seconds = math.max(0, math.floor(seconds))

  local hours = math.floor(seconds / 3600)
  local minutes = math.floor((seconds % 3600) / 60)

  if hours > 0 then
    return hours .. "h " .. minutes .. "min"
  end

  return minutes .. "min"
end

-- Retorna quantos segundos faltam para a task voltar a ficar disponível (0 = liberada)
function Player:getTaskCooldownRemaining(taskId)
  local expiresAt = self:getStorageValue(Config.StorageCooldownBase + taskId)

  if expiresAt <= 0 then
    return 0
  end

  local remaining = expiresAt - os.time()

  return remaining > 0 and remaining or 0
end

-- Aplica o cooldown de 12h para a task (chamado ao completar)
function Player:setTaskCooldown(taskId)
  self:setStorageValue(Config.StorageCooldownBase + taskId, os.time() + Config.CooldownTime)
  self:sendTaskCooldownUpdate(taskId)
end

function Player:sendTaskCooldownUpdate(taskId)
  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "cooldown",
    data = {
      taskId = taskId,
      remaining = self:getTaskCooldownRemaining(taskId)
    }
  }))
end

function Player:sendTasksData()
  local config = {
    kills = Config.RequiredKills,
    bonus = Config.KillsForBonus,
    range = Config.RecommendedLevelRange,
    points = Config.PointsIncrease,
    exp = Config.ExperienceIncrease,
    gold = Config.GoldIncrease
  }

  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "config",
    data = config
  }))

  local tasks = {}

  for _, task in ipairs(Config.Tasks) do
    local taskData = {
      name = task.RaceName,
      lvl = task.Level,
      mobs = task.Monsters,
      outfits = task.Outfits,
      rewards = {}
    }

    for _, reward in ipairs(task.Rewards) do
      if reward.Type == RewardType.Points or reward.Type == RewardType.Experience or reward.Type == RewardType.Gold then
        table.insert(taskData.rewards, {
          type = reward.Type,
          value = reward.BaseValue
        })
      elseif reward.Type == RewardType.Item then
        table.insert(taskData.rewards, {
          type = reward.Type,
          name = ItemType(reward.Id):getName(),
          amount = reward.Amount
        })
      elseif reward.Type == RewardType.Storage or reward.Type == RewardType.Teleport then
        table.insert(taskData.rewards, {
          type = reward.Type,
          desc = reward.Description
        })
      end
    end

    table.insert(tasks, taskData)
  end

  local buffer = json.encode({
    action = "tasks",
    data = tasks
  })

  local parts = {}

  for i = 1, #buffer, 8191 do
    parts[#parts + 1] = buffer:sub(i, i + 8191 - 1)
  end

  if #parts == 1 then
    self:sendExtendedOpcode(Config.TasksOpCode, buffer)
  else
    self:sendExtendedOpcode(Config.TasksOpCode, "S" .. parts[1])

    for i = 2, #parts - 1 do
      self:sendExtendedOpcode(Config.TasksOpCode, "P" .. parts[i])
    end

    self:sendExtendedOpcode(Config.TasksOpCode, "E" .. parts[#parts])
  end

  local active = {}

  for slot = 1, self:getActiveTasksLimit() do
    local taskId = self:getTaskIdBySlot(slot)

    if taskId ~= 0 then
      local requiredKills = self:getTaskRequiredKills(slot)
      local kills = self:getTaskKills(slot)
      local killsDecimal = self:getTaskKillsDecimal(slot)

      table.insert(active, {
        kills = kills,
        killsDecimal = killsDecimal,
        required = requiredKills,
        slot = slot,
        taskId = taskId
      })
    end
  end

  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "active",
    data = active
  }))

  -- Envia todas as tasks que estão em cooldown para esse player
  local cooldowns = {}

  for id, _ in ipairs(Config.Tasks) do
    local remaining = self:getTaskCooldownRemaining(id)

    if remaining > 0 then
      table.insert(cooldowns, {taskId = id, remaining = remaining})
    end
  end

  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "cooldowns",
    data = cooldowns
  }))

  self:sendTasksPointsUpdate()
end

function Player:sendTaskUpdate(taskId)
  local update = {}

  local slot = self:getSlotByTaskId(taskId)

  if not slot then
    update.status = 2
    update.taskId = taskId
  else
    local requiredKills = self:getTaskRequiredKills(slot)
    local kills = self:getTaskKills(slot)
    local killsDecimal = self:getTaskKillsDecimal(slot)

    if kills < requiredKills then
      update.status = 1
      update.kills = kills
      update.killsDecimal = killsDecimal
      update.required = requiredKills
      update.taskId = taskId
    else
      update.status = 2
      update.taskId = taskId
    end
  end

  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "update",
    data = update
  }))
end

function Player:sendTasksPointsUpdate()
  self:sendExtendedOpcode(Config.TasksOpCode, json.encode({
    action = "points",
    data = self:getTasksPoints()
  }))
end

function Player:startNewTask(taskId, kills)
  local task = Config.Tasks[taskId]

  if not task then
    return
  end

  local cooldown = self:getTaskCooldownRemaining(taskId)

  if cooldown > 0 then
    self:popupFYI("Você precisa esperar mais " .. self:formatCooldownTime(cooldown) .. " para pegar a task de " .. task.RaceName .. " novamente.")
    return
  end

  local slot = self:getFreeTaskSlot()

  if not slot then
    self:popupFYI("You can't accept more tasks.")
    return
  end

  if self:getSlotByTaskId(taskId) then
    self:popupFYI("You already have this task active.")
    return
  end

  kills = tonumber(kills) or Config.RequiredKills.Min
  kills = math.max(kills, Config.RequiredKills.Min)
  kills = math.min(kills, Config.RequiredKills.Max)

  self:setStorageValue(Config.StorageSlot + slot, taskId)
  self:setStorageValue(Config.StorageKillsCurrent + slot, 0)
  self:setStorageValue(Config.StorageKillsSelected + slot, kills)
  self:setStorageValue(Config.StorageKillsRemainder + slot, 0)

  self:sendTaskUpdate(taskId)
end

function Player:cancelTask(taskId)
  local task = Config.Tasks[taskId]

  if not task then
    return
  end

  local slot = self:getSlotByTaskId(taskId)

  if slot then
    self:setStorageValue(Config.StorageSlot + slot, -1)
    self:setStorageValue(Config.StorageKillsCurrent + slot, -1)
    self:setStorageValue(Config.StorageKillsSelected + slot, -1)
    self:setStorageValue(Config.StorageKillsRemainder + slot, -1)

    self:sendTaskUpdate(taskId)
  end
end

local KillEvent = CreatureEvent("TasksKill")

local function getTaskPartyReceivers(player, taskId)
  local receivers = {}
  local added = {}

  local function addReceiver(member)
    if not member or not member:isPlayer() then
      return
    end

    local guid = member:getGuid()

    if added[guid] then
      return
    end

    if member:getSlotByTaskId(taskId) then
      added[guid] = true
      table.insert(receivers, member)
    end
  end

  if not Config.Party.Enabled then
    addReceiver(player)
    return receivers
  end

  local party = player:getParty()

  if not party then
    addReceiver(player)
    return receivers
  end

  local killerPos = player:getPosition()

  local function isInRange(member)
    if Config.Party.Range == 0 then
      return true
    end

    local memberPos = member:getPosition()

    return memberPos.z == killerPos.z and memberPos:getDistance(killerPos) <= Config.Party.Range
  end

  local leader = party:getLeader()

  if leader and isInRange(leader) then
    addReceiver(leader)
  end

  for _, member in ipairs(party:getMembers()) do
    if member and isInRange(member) then
      addReceiver(member)
    end
  end

  return receivers
end

function KillEvent.onKill(player, target)
  if not player or not target then
    return true
  end

  if not player:isCreature() or not target:isMonster() or target:getMaster() then
    return true
  end

  local targetName = target:getName()

  if not targetName then
    return true
  end

  local taskId = Cache and Cache.Tasks and Cache.Tasks[targetName]

  if not taskId then
    return true
  end

  local task = Config and Config.Tasks and Config.Tasks[taskId]

  if not task then
    return true
  end

  local receivers = getTaskPartyReceivers(player, taskId)
  local count = #receivers

  if count == 0 then
    return true
  end

  local killValue = 100

  if count == 1 then
    killValue = 100
  elseif count == 2 then
    killValue = 50
  elseif count == 4 then
    killValue = 25
  else
    player:taskProcessKill(taskId, 100)
    return true
  end

  for _, receiver in ipairs(receivers) do
    receiver:taskProcessKill(taskId, killValue)
  end

  return true
end

function Player:taskProcessKill(taskId, killValue)
  local slot = self:getSlotByTaskId(taskId)

  if not slot then
    return
  end

  self:addTaskKill(slot, killValue)

  local requiredKills = self:getTaskRequiredKills(slot)
  local kills = self:getTaskKills(slot)
  local task = Config.Tasks[taskId]

  if not task then
    return
  end

  local decimalKills = self:getTaskKillsDecimal(slot)
  local displayKills = self:formatTaskKills(decimalKills)

  if kills >= requiredKills then
    self:setStorageValue(Config.StorageSlot + slot, -1)
    self:setStorageValue(Config.StorageKillsCurrent + slot, -1)
    self:setStorageValue(Config.StorageKillsSelected + slot, -1)
    self:setStorageValue(Config.StorageKillsRemainder + slot, -1)

    -- Ativa o cooldown de 12h para essa task específica
    self:setTaskCooldown(taskId)

    for _, reward in ipairs(task.Rewards) do
      self:addTaskReward(self, reward, requiredKills)
    end

    Achievements.onTaskComplete(self) -- <<< ACHIEVEMENTS

    self:sendTextMessage(
      MESSAGE_STATUS_CONSOLE_BLUE,
      "[Task Status] You have finished " .. task.RaceName .. " task!"
    )
  else
    self:sendTextMessage(
      MESSAGE_STATUS_CONSOLE_BLUE,
      "[Task Status] You killed " .. displayKills .. "/" .. requiredKills .. " " .. task.RaceName .. "."
    )
  end

  self:sendTaskUpdate(taskId)
end

function Player:addTaskReward(player, reward, requiredKills)
  -- FIX: antes usava "+ 0.5" (arredondamento), o que liberava o bônus de 110%
  -- prematuramente (a partir da metade do marco, ex: 150 kills com KillsForBonus=100
  -- ao invés de exigir os 200 completos). Agora usa floor puro: o bônus só é
  -- concedido exatamente nos múltiplos de Config.KillsForBonus.
  local bonus = math.floor(math.max(0, requiredKills - Config.RequiredKills.Min) / Config.KillsForBonus)

  if reward.Type == RewardType.Points then
    bonus = bonus * Config.PointsIncrease

    local value = reward.BaseValue + math.floor((reward.BaseValue * bonus / 100) + 0.5)

    player:addTasksPoints(value)
    player:sendTextMessage(
      MESSAGE_STATUS_CONSOLE_BLUE,
      "[Task Reward] Tasks Points +" .. value .. ", you have now " .. player:getTasksPoints() .. " tasks points."
    )

  elseif reward.Type == RewardType.Experience then
    bonus = bonus * Config.ExperienceIncrease

    local value = reward.BaseValue + math.floor((reward.BaseValue * bonus / 100) + 0.5)

    player:addExperience(value, true)
    player:sendTextMessage(
      MESSAGE_STATUS_CONSOLE_BLUE,
      "[Task Reward] Experience +" .. value .. "."
    )

  elseif reward.Type == RewardType.Gold then
    bonus = bonus * Config.GoldIncrease

    local value = reward.BaseValue + math.floor((reward.BaseValue * bonus / 100) + 0.5)

    player:setBankBalance(player:getBankBalance() + value)
    player:sendTextMessage(
      MESSAGE_STATUS_CONSOLE_BLUE,
      "[Task Reward] " .. value .. " gold added to your bank."
    )

  elseif reward.Type == RewardType.Item then
    local itemType = ItemType(reward.Id)

    if not itemType then
      player:sendTextMessage(
        MESSAGE_STATUS_CONSOLE_BLUE,
        "[Task Reward] Failed to give item reward."
      )
      return
    end

    local itemWeight = itemType:getWeight(reward.Amount)
    local playerCap = player:getFreeCapacity()

    if playerCap >= itemWeight then
      player:addItem(reward.Id, reward.Amount)

      player:sendTextMessage(
        MESSAGE_STATUS_CONSOLE_BLUE,
        "[Task Reward] " .. reward.Amount .. "x " .. itemType:getName() .. "."
      )
    else
      local depotChest = player:getDepotChest(player:getTown():getId(), true)

      if depotChest then
        local addedItem = depotChest:addItem(reward.Id, reward.Amount)

        if addedItem then
          player:sendTextMessage(
            MESSAGE_STATUS_CONSOLE_BLUE,
            "[Task Reward] Low capacity, sending " .. reward.Amount .. "x " .. itemType:getName() .. " to your depot."
          )
        else
          player:sendTextMessage(
            MESSAGE_STATUS_WARNING,
            "[Task Reward] Your depot is full! Trying mailbox."
          )

          local mailbox = player:getMailbox()

          if mailbox then
            local mailItem = mailbox:addItem(reward.Id, reward.Amount)

            if mailItem then
              player:sendTextMessage(
                MESSAGE_STATUS_CONSOLE_BLUE,
                "[Task Reward] Items sent to your mailbox."
              )
            else
              player:sendTextMessage(
                MESSAGE_STATUS_WARNING,
                "[Task Reward] Mailbox is full too! Contact an administrator."
              )
            end
          else
            player:sendTextMessage(
              MESSAGE_STATUS_WARNING,
              "[Task Reward] No mailbox found. Item could not be delivered."
            )
          end
        end
      else
        player:sendTextMessage(
          MESSAGE_STATUS_WARNING,
          "[Task Reward] Depot not found! Contact an administrator."
        )
      end
    end

  elseif reward.Type == RewardType.Storage then
    if player:getStorageValue(reward.Key) ~= reward.Value then
      player:setStorageValue(reward.Key, reward.Value)

      player:sendTextMessage(
        MESSAGE_STATUS_CONSOLE_BLUE,
        '[Task Reward] You have been granted "' .. reward.Description .. '".'
      )
    end

  elseif reward.Type == RewardType.Teleport then
    if reward.Position then
      player:teleportTo(reward.Position)
      player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

      player:sendTextMessage(
        MESSAGE_STATUS_CONSOLE_BLUE,
        '[Task Reward] You have been teleported: "' .. reward.Description .. '".'
      )
    else
      player:sendTextMessage(
        MESSAGE_STATUS_WARNING,
        "[Task Reward] Invalid teleport position."
      )
    end

  else
    player:sendTextMessage(
      MESSAGE_INFO_DESCR,
      "[Task Reward] Invalid reward type."
    )
  end
end

function Player:getActiveTasksLimit()
  local limit = Config.ActiveTasksLimit

  if self:getStorageValue(Config.StorageExtraTaskSlot) > 0 then
    limit = limit + 1
  end

  return math.min(limit, Config.MaxTasksLimit)
end

function Player:hasExtraTaskSlot()
  return self:getStorageValue(Config.StorageExtraTaskSlot) > 0
end

function Player:buyExtraTaskSlot()
  if self:hasExtraTaskSlot() then
    return false, "You already own the extra task slot."
  end

  self:setStorageValue(Config.StorageExtraTaskSlot, 1)
  self:sendTasksData()

  return true
end

function Player:getTaskIdBySlot(slot)
  return math.max(0, self:getStorageValue(Config.StorageSlot + slot))
end

function Player:getSlotByTaskId(taskId)
  for i = 1, self:getActiveTasksLimit() do
    local slotTask = self:getTaskIdBySlot(i)

    if taskId == slotTask then
      return i
    end
  end

  return nil
end

function Player:getTaskKills(slot)
  return math.max(0, self:getStorageValue(Config.StorageKillsCurrent + slot))
end

function Player:getTaskKillRemainder(slot)
  return math.max(0, self:getStorageValue(Config.StorageKillsRemainder + slot))
end

function Player:getTaskKillsDecimal(slot)
  local kills = self:getTaskKills(slot)
  local remainder = self:getTaskKillRemainder(slot)

  return kills + (remainder / 100)
end

function Player:formatTaskKills(value)
  value = tonumber(value) or 0

  if value % 1 == 0 then
    return tostring(math.floor(value))
  end

  return string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "")
end

function Player:getTaskRequiredKills(slot)
  return math.max(0, self:getStorageValue(Config.StorageKillsSelected + slot))
end

function Player:addTaskKill(slot, killValue)
  killValue = tonumber(killValue) or 100

  local currentKills = self:getTaskKills(slot)
  local currentRemainder = self:getTaskKillRemainder(slot)

  local total = currentRemainder + killValue
  local fullKills = math.floor(total / 100)
  local newRemainder = total % 100

  if fullKills > 0 then
    self:setStorageValue(Config.StorageKillsCurrent + slot, currentKills + fullKills)
  end

  self:setStorageValue(Config.StorageKillsRemainder + slot, newRemainder)
end

function Player:addTasksPoints(points)
  self:setStorageValue(Config.StoragePoints, self:getTasksPoints() + points)
  self:sendTasksPointsUpdate()
end

function Player:getTasksPoints()
  return math.max(0, self:getStorageValue(Config.StoragePoints))
end

function Player:getTasksRank()
  local rank = self:getTasksPoints()

  if not Cache.LastRank then
    return ""
  end

  if rank >= Cache.LastRank then
    return Cache.Ranks[Cache.LastRank]
  end

  return Cache.Ranks[rank]
end

function Player:getFreeTaskSlot()
  for i = 1, self:getActiveTasksLimit() do
    if self:getTaskIdBySlot(i) == 0 then
      return i
    end
  end

  return nil
end

function MonsterType:getOutfitOTC()
  local outfit = self:outfit()

  return {
    type = outfit.lookType,
    auxType = outfit.lookTypeEx,
    head = outfit.lookHead,
    body = outfit.lookBody,
    legs = outfit.lookLegs,
    feet = outfit.lookFeet,
    addons = outfit.lookAddons,
    mount = outfit.lookMount
  }
end

LoginEvent:type("login")
LoginEvent:register()

ExtendedEvent:type("extendedopcode")
ExtendedEvent:register()

KillEvent:type("kill")
KillEvent:register()

StartupEvent:type("startup")
StartupEvent:register()