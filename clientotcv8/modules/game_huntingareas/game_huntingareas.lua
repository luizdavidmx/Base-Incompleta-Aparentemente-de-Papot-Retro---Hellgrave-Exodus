huntingAreasWindow = nil
huntingAreasButton = nil
huntListPanel = nil
huntingMinimap = nil
recommendedLevelLabel = nil
descriptionLabel = nil
mapLoaded = false
huntListRadio = nil
sortButtonsRadio = nil
buttonSortName = nil
buttonSortLevel = nil
buttonOnlyCustom = nil
onlyCustom = false

local HuntingAreas = {
	{
		Description = "Bugs, Slimes, Poison Spiders, Rotworms",
		Name = "Carlin Manhole",
		RecommendedLevel = 8,
		Custom = false,
		Position = {
			z = 7,
			x = 32467,
			y = 32232
		}
	},
	{
		Description = "Trolls",
		Name = "Dwarf Bridge Trolls",
		RecommendedLevel = 8,
		Custom = false,
		Position = {
			z = 7,
			x = 32657,
			y = 31964
		}
	},
	{
		Description = "Rats, Cave Rats",
		Name = "Thais Manhole",
		RecommendedLevel = 8,
		Custom = false,
		Position = {
			z = 7,
			x = 32370,
			y = 32213
		}
	},
	{
		Description = "Rotworms",
		Name = "Fibula Rotworms",
		RecommendedLevel = 10,
		Custom = false,
		Position = {
			z = 9,
			x = 32173,
			y = 32428
		}
	},
	{
		Description = "Wasps",
		Name = "Ab' Dendriel Wasps",
		RecommendedLevel = 10,
		Custom = false,
		Position = {
			z = 7,
			x = 32603,
			y = 31703
		}
	},
	{
		Description = "Trolls",
		Name = "Ab'Dendriel Trolls",
		RecommendedLevel = 10,
		Custom = false,
		Position = {
			z = 9,
			x = 32659,
			y = 31638
		}
	},
	{
		Description = "Trolls, Goblins",
		Name = "Edron Trolls",
		RecommendedLevel = 10,
		Custom = false,
		Position = {
			z = 7,
			x = 33116,
			y = 31780
		}
	},
	{
		Description = "Trolls",
		Name = "Carlin Trolls",
		RecommendedLevel = 10,
		Custom = false,
		Position = {
			z = 7,
			x = 32404,
			y = 31789
		}
	},
	{
		Description = "Trolls, Goblins",
		Name = "Edron Goblins",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33107,
			y = 31848
		}
	},
	{
		Description = "Rotworms",
		Name = "Darashia Northwest Rotworms",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33032,
			y = 32372
		}
	},
	{
		Description = "Rotworms",
		Name = "Darashia West Rotworms",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33133,
			y = 32432
		}
	},
	{
		Description = "Rotworms",
		Name = "Darashia North Rotworms",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33225,
			y = 32300
		}
	},
	{
		Description = "Rotworms",
		Name = "Darashia East Rotworms",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33309,
			y = 32329
		}
	},
	{
		Description = "Larvas",
		Name = "Larva 4",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33257,
			y = 32742
		}
	},
	{
		Description = "Larvas",
		Name = "Larva 1",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33072,
			y = 32760
		}
	},
	{
		Description = "Larvas",
		Name = "Larva 3",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33164,
			y = 32684
		}
	},
	{
		Description = "Larvas",
		Name = "Larva 2",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33161,
			y = 32598
		}
	},
	{
		Description = "Larvas, Snakes, Skeletons, Scarabs, Ghouls, Vampires, Undeads and more",
		Name = "Peninsula Tomb",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33027,
			y = 32869
		}
	},
	{
		Description = "Skeletons, Ghouls, Larvas",
		Name = "Tar Tombs",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33233,
			y = 32704
		}
	},
	{
		Description = "Frost Trolls",
		Name = "Folda Frost Trolls",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32003,
			y = 31570
		}
	},
	{
		Description = "Goblins",
		Name = "Hills Goblins",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32600,
			y = 31784
		}
	},
	{
		Description = "Wild Warriors",
		Name = "Outlaw Camp",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32638,
			y = 32288
		}
	},
	{
		Description = "Swamp Trolls",
		Name = "Venore Swamp Trolls",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32934,
			y = 32215
		}
	},
	{
		Description = "Amazons, Valkyries",
		Name = "Carlin Amazon Camp",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32421,
			y = 31592
		}
	},
	{
		Description = "Dwarfs, Rotworms, Dwarf Guards, Dwarf Soldiers",
		Name = "Dwarf Cave 1",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32545,
			y = 31907
		}
	},
	{
		Description = "Dwarfs, Rotworms, Dwarf Guards, Dwarf Soldiers",
		Name = "Dwarf Cave 2",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32538,
			y = 31911
		}
	},
	{
		Description = "Dwarfs, Rotworms, Dwarf Guards, Dwarf Soldiers",
		Name = "Dwarf Cave 3",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32540,
			y = 31940
		}
	},
	{
		Description = "Dwarfs, Rotworms, Dwarf Guards, Dwarf Soldiers",
		Name = "Dwarf Cave 4",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32520,
			y = 31965
		}
	},
	{
		Description = "Dwarfs, Rotworms, Dwarf Guards, Dwarf Soldiers",
		Name = "Dwarf Cave 5",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32496,
			y = 31974
		}
	},
	{
		Description = "Dwarfs, Rotworms, Dwarf Guards, Dwarf Soldiers",
		Name = "Dwarf Cave 6",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32550,
			y = 31987
		}
	},
	{
		Description = "Amazons, Valkyries, Valkyrie Warriors",
		Name = "Carlin Amazon Tower",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32356,
			y = 31639
		}
	},
	{
		Description = "Amazons, Valkyries, Witches",
		Name = "Venore Amazon Camp",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 32844,
			y = 31926
		}
	},
	{
		Description = "Ghouls, Skeletons, Necromancers",
		Name = "Ghoul Mountain",
		RecommendedLevel = 15,
		Custom = false,
		Position = {
			z = 7,
			x = 33197,
			y = 31694
		}
	},
	{
		Description = "Minotaurs, Minotaurs Archer, Minotaurs Guard",
		Name = "Lost Minotaurs",
		RecommendedLevel = 20,
		Custom = false,
		Position = {
			z = 7,
			x = 32489,
			y = 31964
		}
	},
	{
		Description = "Orcs, Minotaurs, Minotaurs Guard, Orcs Warrior",
		Name = "Ab'Dendriel Castle 1",
		RecommendedLevel = 20,
		Custom = false,
		Position = {
			z = 7,
			x = 32579,
			y = 31679
		}
	},
	{
		Description = "Dworcs",
		Name = "Tiquanda Dworcs",
		RecommendedLevel = 20,
		Custom = false,
		Position = {
			z = 7,
			x = 32677,
			y = 32871
		}
	},
	{
		Description = "Tortoises, Crocodiles",
		Name = "Tortoise and Crocodiles",
		RecommendedLevel = 20,
		Custom = true,
		Position = {
			z = 8,
			x = 32615,
			y = 32722
		}
	},
	{
		Description = "Tarantulas, Poison Spiders, Centipedes",
		Name = "Tarantulas Cave",
		RecommendedLevel = 20,
		Custom = true,
		Position = {
			z = 8,
			x = 32687,
			y = 32785
		}
	},
	{
		Description = "Beholders, Skeletons, Demon Skeletons",
		Name = "Beholder Storm",
		RecommendedLevel = 20,
		Custom = false,
		Position = {
			z = 9,
			x = 32190,
			y = 32448
		}
	},
	{
		Description = "Minotaurs, Minotaurs Archer, Minotaurs Guard, Minotaur Mages, War Minotaurs",
		Name = "Minotaur Fortress",
		RecommendedLevel = 20,
		Custom = false,
		Position = {
			z = 7,
			x = 33303,
			y = 32286
		}
	},
	{
		Description = "Cyclops",
		Name = "Mount Sternum",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 7,
			x = 32461,
			y = 32079
		}
	},
	{
		Description = "Orcs Berserker, Hunter, Minotaur Guards, Dragons",
		Name = "Ab'Dendriel Castle 2",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 7,
			x = 32598,
			y = 31651
		}
	},
	{
		Description = "Larvas, Scarabs",
		Name = "Scarab 1",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 8,
			x = 33254,
			y = 32747
		}
	},
	{
		Description = "Larvas, Scarabs",
		Name = "Desert West Cave 2",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 8,
			x = 33076,
			y = 32755
		}
	},
	{
		Description = "Larvas, Scarabs",
		Name = "Scarab 2",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 8,
			x = 33164,
			y = 32684
		}
	},
	{
		Description = "Larvas, Scarabs",
		Name = "Desert North Cave 2",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 8,
			x = 33156,
			y = 32606
		}
	},
	{
		Description = "Skeletons, Ghouls, Larvas, Crypt Shamblers, Stalkers",
		Name = "Oasis Tomb",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 7,
			x = 33133,
			y = 32640
		}
	},
	{
		Description = "Skeletons, Ghouls, Larvas, Crypt Shamblers, Stalkers",
		Name = "Montain Tomb",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 7,
			x = 33133,
			y = 32568
		}
	},
	{
		Description = "Skeletons, Ghouls, Larvas, Crypt Shamblers, Ghosts",
		Name = "Stone Tomb",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 7,
			x = 33282,
			y = 32743
		}
	},
	{
		Description = "Cyclops",
		Name = "Thais South Cyclops",
		RecommendedLevel = 25,
		Custom = false,
		Position = {
			z = 7,
			x = 32373,
			y = 32407
		}
	},
	{
		Description = "Ghouls, Skeletons, Demon Skeletons, Giant Spiders",
		Name = "Ghostland",
		RecommendedLevel = 30,
		Custom = false,
		Position = {
			z = 7,
			x = 32212,
			y = 31825
		}
	},
	{
		Description = "Elfs, Elfs Scout, Elfs Arcanist",
		Name = "Elven Village",
		RecommendedLevel = 35,
		Custom = false,
		Position = {
			z = 7,
			x = 33095,
			y = 32144
		}
	},
	{
		Description = "Orcs Spearman, Orcs Warrior, Orcs Shaman, Orcs Berserker",
		Name = "Edron Orcs",
		RecommendedLevel = 35,
		Custom = false,
		Position = {
			z = 7,
			x = 33172,
			y = 31900
		}
	},
	{
		Description = "Cyclops, Dwarf Guards, Minotaur Guards",
		Name = "Cyclopolis",
		RecommendedLevel = 35,
		Custom = false,
		Position = {
			z = 7,
			x = 33251,
			y = 31698
		}
	},
	{
		Description = "Lizards Templar, Lizard Snakecharmer, Lizard Sentinel ",
		Name = "Tiquanda Lizards",
		RecommendedLevel = 35,
		Custom = false,
		Position = {
			z = 7,
			x = 32969,
			y = 32823
		}
	},
	{
		Description = "Vampires",
		Name = "Drefia Vampire Hell",
		RecommendedLevel = 35,
		Custom = false,
		Position = {
			z = 12,
			x = 33022,
			y = 32449
		}
	},
	{
		Description = "Dragons, Dragon Lords",
		Name = "Fibula Dragons",
		RecommendedLevel = 40,
		Custom = false,
		Position = {
			z = 10,
			x = 32278,
			y = 32463
		}
	},
	{
		Description = "Dragons, Dragon Lords",
		Name = "Darashia Dragon Lair",
		RecommendedLevel = 40,
		Custom = true,
		Position = {
			z = 7,
			x = 33266,
			y = 32279
		}
	},
	{
		Description = "Ancients Scarab, Larvas, Scarabs",
		Name = "Desert East Cave 3",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 10,
			x = 33249,
			y = 32812
		}
	},
	{
		Description = "Ancients Scarab, Larvas, Scarabs",
		Name = "Desert West Cave 3",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 10,
			x = 33050,
			y = 32776
		}
	},
	{
		Description = "Ancients Scarab, Larvas, Scarabs",
		Name = "Desert Middle Cave 3",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 10,
			x = 33064,
			y = 32652
		}
	},
	{
		Description = "Ancients Scarab, Larvas, Scarabs",
		Name = "Desert North Cave 3",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 10,
			x = 33230,
			y = 32534
		}
	},
	{
		Description = "Heros, Bonebeasts, Necromancers.",
		Name = "Edron Necro/Heroes Cave",
		RecommendedLevel = 60,
		Custom = false,
		Position = {
			z = 7,
			x = 33221,
			y = 31656
		}
	},
	{
		Description = "Djinns",
		Name = "Green Djinns Tower",
		RecommendedLevel = 70,
		Custom = false,
		Position = {
			z = 6,
			x = 33038,
			y = 32623
		}
	},
	{
		Description = "Djinns",
		Name = "Blue Djinns Tower",
		RecommendedLevel = 70,
		Custom = false,
		Position = {
			z = 7,
			x = 33100,
			y = 32520
		}
	},
	{
		Description = "Orcs, Orcs Berserker, Orcs Leader, Orcs Warlord",
		Name = "Orc Fortress",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 7,
			x = 32873,
			y = 31772
		}
	},
	{
		Description = "Assassins, Dark Monks, Witches",
		Name = "Dark Cathedral",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 9,
			x = 32614,
			y = 32427
		}
	},
	{
		Description = "Kongras, Sibangs, Melkins",
		Name = "Port Hope Apes",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 7,
			x = 32793,
			y = 32562
		}
	},
	{
		Description = "Necromancers, Demon Skeletons",
		Name = "Drefia Necromancers",
		RecommendedLevel = 45,
		Custom = false,
		Position = {
			z = 10,
			x = 33019,
			y = 32433
		}
	},
	{
		Description = "Black Knight, Beholders, Scorpions",
		Name = "Black Knight Quest",
		RecommendedLevel = 50,
		Custom = false,
		Position = {
			z = 12,
			x = 32874,
			y = 31942
		}
	},
	{
		Description = "Banshees, Ghosts, Demon Skeletons",
		Name = "Banshee Quest",
		RecommendedLevel = 60,
		Custom = false,
		Position = {
			z = 15,
			x = 32185,
			y = 31938
		}
	},
	{
		Description = "Dragons, Dragon Lords",
		Name = "Ankrahmun South Dragon Lair",
		RecommendedLevel = 60,
		Custom = false,
		Position = {
			z = 6,
			x = 33061,
			y = 32728
		}
	},
	{
		Description = "Dragons, Dragon Lords",
		Name = "Ankrahmun Center Dragon Lair",
		RecommendedLevel = 60,
		Custom = false,
		Position = {
			z = 6,
			x = 33082,
			y = 32682
		}
	},
	{
		Description = "Dragons, Dragon Lords",
		Name = "Ankrahmun North Dragon Lair",
		RecommendedLevel = 60,
		Custom = false,
		Position = {
			z = 6,
			x = 33115,
			y = 32601
		}
	},
	{
		Description = "Dragons, Dragons Lord",
		Name = "Edron Dragons",
		RecommendedLevel = 60,
		Custom = false,
		Position = {
			z = 7,
			x = 33097,
			y = 31702
		}
	},
	{
		Description = "Dragons, Dragon Lords",
		Name = "Venore Dragon Lair",
		RecommendedLevel = 60,
		Custom = false,
		Position = {
			z = 7,
			x = 32798,
			y = 32152
		}
	},
	{
		Description = "Dragon Lords",
		Name = "Dragon Lord Hell",
		RecommendedLevel = 60,
		Custom = true,
		Position = {
			z = 7,
			x = 33055,
			y = 32678
		}
	},
	{
		Description = "Dragon Lords",
		Name = "Dragon Lord Extended",
		RecommendedLevel = 60,
		Custom = true,
		Position = {
			z = 4,
			x = 33112,
			y = 32596
		}
	},
	{
		Description = "Heroes, Bonebeasts and Necromancers",
		Name = "Hero Cave",
		RecommendedLevel = 60,
		Custom = true,
		Position = {
			z = 7,
			x = 33223,
			y = 31649
		}
	},
	{
		Description = "Dragons and Dragon Lords",
		Name = "Dragon Border Lair",
		RecommendedLevel = 60,
		Custom = true,
		Position = {
			z = 4,
			x = 33166,
			y = 32557
		}
	},
	{
		Description = "Green Djinns, Elder Beholders, Bonebeasts, Melkins",
		Name = "Banuta Djins",
		RecommendedLevel = 70,
		Custom = false,
		Position = {
			z = 10,
			x = 32831,
			y = 32543
		}
	},
	{
		Description = "Hydras",
		Name = "Port Hope Extended Hydras",
		RecommendedLevel = 75,
		Custom = true,
		Position = {
			z = 8,
			x = 32947,
			y = 32700
		}
	},
	{
		Description = "Hydras",
		Name = "Port Hope North Hydras",
		RecommendedLevel = 75,
		Custom = false,
		Position = {
			z = 4,
			x = 32986,
			y = 32632
		}
	},
	{
		Description = "Hydras",
		Name = "Port Hope South Hydras",
		RecommendedLevel = 75,
		Custom = false,
		Position = {
			z = 7,
			x = 32986,
			y = 32682
		}
	},
	{
		Description = "Behemoths",
		Name = "Cyclopolis Behemoths",
		RecommendedLevel = 75,
		Custom = false,
		Position = {
			z = 13,
			x = 33285,
			y = 31698
		}
	},
	{
		Description = "Dragon Lords, Dragons",
		Name = "POI Dragon Lords",
		RecommendedLevel = 85,
		Custom = false,
		Position = {
			z = 11,
			x = 32815,
			y = 32334
		}
	},
	{
		Description = "Frost Dragons",
		Name = "Frost Dragon Lair Folda",
		RecommendedLevel = 85,
		Custom = true,
		Position = {
			z = 8,
			x = 32083,
			y = 31523
		}
	},
	{
		Description = "Serpent Spawns, Hydras, Bonebeasts, Giant Spiders",
		Name = "Banuta Hydras",
		RecommendedLevel = 100,
		Custom = false,
		Position = {
			z = 11,
			x = 32878,
			y = 32628
		}
	},
	{
		Description = "Warlocks",
		Name = "Demona",
		RecommendedLevel = 100,
		Custom = false,
		Position = {
			z = 15,
			x = 32479,
			y = 31710
		}
	},
	{
		Description = "Demons",
		Name = "Demon Helmet Quest",
		RecommendedLevel = 100,
		Custom = false,
		Position = {
			z = 13,
			x = 33211,
			y = 31638
		}
	},
	
}
local LevelBackgroundColors = {
	["120-500"] = "#800000",
	["100-119"] = "#FF0000",
	["1-7"] = "#00FF00",
	["8-29"] = "#006600",
	["60-99"] = "#FF9900",
	["30-59"] = "#FFFF00"
}
local levelColors = {}

for k, v in pairs(LevelBackgroundColors) do
	local split = string.explode(k, "-")

	for i = tonumber(split[1]), tonumber(split[2]) do
		levelColors[i] = v
	end
end

function init()
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})

	huntingAreasButton = modules.client_topmenu.addRightGameToggleButton("huntingAreasButton", tr("Hunting Guide"), "/images/topbuttons/inventory", toggle, 14)

	huntingAreasButton:setOn(false)

	huntingAreasWindow = g_ui.displayUI("game_huntingareas")

	huntingAreasWindow:setVisible(huntingAreasButton:isOn())

	huntListPanel = huntingAreasWindow:getChildById("huntListPanel")
	huntingMinimap = huntingAreasWindow:getChildById("huntingMinimap")
	recommendedLevelLabel = huntingAreasWindow:recursiveGetChildById("recommendedLevelLabel")
	descriptionLabel = huntingAreasWindow:recursiveGetChildById("descriptionLabel")
	buttonSortName = huntingAreasWindow:getChildById("buttonSortName")
	buttonSortLevel = huntingAreasWindow:getChildById("buttonSortLevel")
	buttonOnlyCustom = huntingAreasWindow:getChildById("buttonOnlyCustom")
	sortButtonsRadio = UIRadioGroup.create()

	sortButtonsRadio:addWidget(buttonSortName)
	sortButtonsRadio:addWidget(buttonSortLevel)
	connect(sortButtonsRadio, {
		onSelectionChange = function(self, selectedWidget, previousSelectedWidget)
			if selectedWidget == buttonSortName then
				table.sort(HuntingAreas, function(a, b)
					return a.Name < b.Name
				end)
				loadHuntingAreas()
			elseif selectedWidget == buttonSortLevel then
				table.sort(HuntingAreas, function(a, b)
					return a.RecommendedLevel < b.RecommendedLevel
				end)
				loadHuntingAreas()
			end
		end
	})
	sortButtonsRadio:selectWidget(buttonSortName)
end

function terminate()
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})
	huntingAreasWindow:destroy()
	huntingAreasButton:destroy()
	huntListRadio:destroy()
	sortButtonsRadio:destroy()
end

function toggle()
	if huntingAreasButton:isOn() then
		huntingAreasWindow:hide()
		huntingAreasButton:setOn(false)
	else
		huntingAreasWindow:show()
		huntingAreasWindow:focus()
		huntingAreasButton:setOn(true)
	end
end

function table.copy(t, out)
	out = out or {}

	if type(t) ~= "table" then
		return false
	end

	for i, x in pairs(t) do
		if type(x) == "table" then
			out[i] = {}

			table.copy(t[i], out[i])
		else
			out[i] = x
		end
	end

	return out
end

function loadHuntingAreas()
	huntListPanel:destroyChildren()

	if huntListRadio then
		huntListRadio:destroy()
	end

	huntListRadio = UIRadioGroup.create()

	for k, hunt in pairs(HuntingAreas) do
		if not onlyCustom or hunt.Custom then
			local widget = g_ui.createWidget("HuntListButton", huntListPanel)
			local nameLabel = widget:getChildById("nameLabel")
			local recommendedLevelPanel = widget:getChildById("recommendedLevelPanel")
			local recommendedLevelPanelLabel = recommendedLevelPanel:getChildById("recommendedLevelPanelLabel")

			if levelColors[hunt.RecommendedLevel] then
				recommendedLevelPanel:setBackgroundColor(levelColors[hunt.RecommendedLevel])
			end

			nameLabel:setText(hunt.Name)
			recommendedLevelPanelLabel:setText(tostring(hunt.RecommendedLevel) .. "+")

			widget.hunt = hunt

			huntListRadio:addWidget(widget)
		end
	end

	local firstWidget = huntListRadio:getFirstWidget()

	if firstWidget then
		huntListRadio:selectWidget(firstWidget)
		setHuntingArea(firstWidget.hunt)
	end

	connect(huntListRadio, {
		onSelectionChange = function(self, selectedWidget, previousSelectedWidget)
			setHuntingArea(selectedWidget.hunt)
		end
	})
end

function setHuntingArea(hunt)
	recommendedLevelLabel:setText(tostring(hunt.RecommendedLevel) .. "+")
	descriptionLabel:setText(hunt.Description)
	updateMapPosition(table.copy(hunt.Position))
end

function loadMap()
	local tibiaMinimapFile = "/minimap.otmm"

	if g_resources.fileExists(tibiaMinimapFile) then
		g_minimap.loadOtmm(tibiaMinimapFile)
	end
end

function saveMap()
	local tibiaMinimapFile = "/minimap.otmm"

	g_minimap.saveOtmm(tibiaMinimapFile)
end

function updateMapPosition(pos)
	huntingMinimap:setCameraPosition(pos)
	huntingMinimap:setCrossPosition(pos)
end

function onGameStart()
	huntingAreasButton:show()

	local player = g_game.getLocalPlayer()

	if player then
		addEvent(function()
			updateMapPosition(player:getPosition())
		end)
	end
end

function onGameEnd()
	if huntingAreasButton:isOn() then
		huntingAreasWindow:hide()
	end

	huntingAreasButton:setOn(false)
	huntingAreasButton:hide()
end
