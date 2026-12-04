local CODE_GAMESTORE = 102
local GAME_STORE = nil
local OUTFIT_SEX_MAP = nil

DAILY_BOOST_PRICES = {
    [0] = 30,
    [1] = 60,
    [2] = 90,
    [3] = 250
}

DAILY_BOOST_MAX_USES = 4
DAILY_BOOST_DURATION = 60 * 60

local LoginEvent = CreatureEvent("GameStoreLogin")

function LoginEvent.onLogin(player)
    player:registerEvent("GameStoreExtended")
    return true
end

function gameStoreInitialize()
    GAME_STORE = {
        categories = {},
        offers = {}
    }

    loadOutfitSexMap()

    db.query([[CREATE TABLE IF NOT EXISTS `player_name_history` (
        `id` INT NOT NULL AUTO_INCREMENT,
        `player_id` INT NOT NULL,
        `old_name` VARCHAR(255) NOT NULL,
        `new_name` VARCHAR(255) NOT NULL,
        `changed_at` INT NOT NULL,
        PRIMARY KEY (`id`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8;]])

    addCategory("Battlepass", "Ative o Premium Battlepass direto por aqui.", "image", "images/battlepass.png")
    addItem("Battlepass", "Battlepass Premium", "Ativa o Premium Battlepass na sua conta. Voce recebe as recompensas premium de todos os niveis que ja completou. Isso nao da um item fisico.", 28084, 1, 500, battlepassPremiumCallback)


    addCategory("Best Sellers", "Itens mais vendidos.", "image", "images/store-coin-default.png")
    addItem("Best Sellers", "Yalahar Access", "Esse scroll da acesso a toda quest de yalahar ate a parte da batalha contra o Azerus. A batalha voce tera quer ir em 3 jogadores no minimo e matar o boss pra ter acesso a sala de recompensas", 28947, 1, 500);
    addItem("Best Sellers", "Blood Brothers Access", "Somente level 120+. Esse scroll da acesso a toda quest Blood Brothers ate a parte da batalha contra os Vampiros. Com esse acesso voce so precisa matar o Arthei", 28948, 1, 200);
    

    addItem("Best Sellers", "Backpack Organizer", "Desbloqueia a janela do Backpack Organizer (Ctrl+clique em uma backpack). Itens comprados de NPCs ou runas/flechas conjuradas sao organizados automaticamente em backpacks por categoria. Isso nao da um item fisico.", 1988, 1, 120, backpackOrganizerAccessCallback)
    addItem("Best Sellers", "Loot Collector", "Coleta todo item EXCETO gold coins que voce escolher no sistema e voce pode escolher uma backpack para coletar esse item, comeca com 3 slots e pode chegar ate 15 slots", 28922, 1, 500);
    addItem("Best Sellers", "Evil My Project Doll", "Use no slot de municao para gerar luz em um raio de 10 sqm + 1 de life leech + 1 de critical hit. Este item NAO expira.", 28924, 1, 500);
    addItem("Best Sellers", "Sangria Backpack", "32 slots de capacidade + 1 de critical, + 1 de life + 1 de mana leech", 28920, 1, 500);
    addItem("Best Sellers", "Teleport Cube", "ESTE ITEM E SOULBOUND! Item infinito! Usando este cubo voce pode se teleportar para uma cidade ou para sua casa, apenas sem estar em battle", 28432, 1, 150)
    addItem("Best Sellers", "Premium (30 dias)", "Premium da Outfits Premium, permite comprar casas, converter gold ao clicar com o botao direito e usar o 'bring me to'", 28167, 1, 250);
    addItem("Best Sellers", "Rune Pouch", "Tendo este item, toda runa passa a empilhar ate 100 cargas, comeca com 3 slots e voce pode fazer upgrade ate 10 slots usando o item Rune Slot Plus encontrado na loja ou com o NPC Comerciante Ambulante no My Project Hall", 28896, 1, 200);
    addItem("Best Sellers", "Barbarian Test access", "Usando este pergaminho voce recebe acesso ao Barbarian Test 3, pode viajar com Buddel, se tornar Cidadao de Svargrond e ter acesso as Arenas", 28909, 1, 150);
    addItem("Best Sellers", "Blessings", "Usando este item voce recebe as 5 blessings, voce pode usar o item apenas UMA vez e ele vai desaparecer. AS BLESSINGS SO PROTEGEM LEVEL E SKILLS", 28423, 1, 250);
    addItem("Best Sellers", "Debit Card", "Tendo este item, toda compra e cobrada do seu Bank Balance", 27634, 1, 150);
    addItem("Best Sellers", "Extra Task Slot", "Desbloqueia permanentemente um 3o slot de task ativa simultanea para este personagem. Isso nao da um item fisico.", 28921, 1, 250, extraTaskSlotCallback)
    addItem("Best Sellers", "My Project Chocolate's Bar", "ESTE ITEM E SOULBOUND! Item infinito, fica com a barriga cheia por 20 minutos cada vez que voce come", 6574, 1, 100);
    
    addCategory("Global Boosts", "Todos os boosts globais", "image", "images/boosts.png")
    addItem("Global Boosts", "Global Loot Boost", "Use para boostar o aumento de LOOT de TODO servidor em 20% por 10 minutos", 28333, 1, 30);
    addItem("Global Boosts", "Global Pk Monsters Boost", "Use para boostar o aumento de CHANCE de MONSTRO PK de TODO servidor em 20% por 10 minutos", 28334, 1, 75);
    addItem("Global Boosts", "Global Skill Boost", "Use para boostar o aumento de TREINO de SKILLS de TODO servidor em 20% por 10 minutos", 28332, 1, 10);
    addItem("Global Boosts", "Global XP Boost", "Use para boostar a XP de TODO servidor em 20% por 10 minutos", 28331, 1, 10);
 
    addCategory("House Furniture", "Diversos moveis para sua casa.", "image", "images/Furniture.png")
    addCategory("House Furniture - Regen", "Estatuas de regeneracao para sua casa.", "image", "images/Furniture.png", true)
    addCategory("House Furniture - Beds", "Camas para sua casa.", "image", "images/Furniture.png", true)
    addCategory("House Furniture - Decorations", "Decoracoes para casa.", "image", "images/Furniture.png", true)
    addCategory("House Furniture - Floors", "Pisos, tapetes e tapecarias.", "image", "images/Furniture.png", true)
    addCategory("House Furniture - Furniture", "Moveis e utilidades para casa.", "image", "images/Furniture.png", true)
    addCategory("House Furniture - Plants", "Plantas e decoracoes naturais.", "image", "images/Furniture.png", true)
 
    addItem("House Furniture - Regen", "Statue of The Sentinel of Hatred", "This statue makes every character inside the house to regen 1mp/30sec. It acumulates with other Regeneration Statues.", 28933, 1, 400);
    addItem("House Furniture - Regen", "Statue of The Sentinel of the Eternal Sun", "This statue makes every character inside the house to regen 1mp/45sec. It acumulates with other Regeneration Statues.", 28934, 1, 400);

    addItem("House Furniture - Beds", "Blue Bed Kit", "Personalize suas camas", 7907, 1, 30, nil, 1754, 1755, -4)
    addItem("House Furniture - Beds", "Canopy Bed Kit", "Personalize suas camas", 20252, 1, 30, nil, 20197, 20198, -10)
    addItem("House Furniture - Beds", "Green Bed Kit", "Personalize suas camas", 7904, 1, 30, nil, 7811, 7812, -12)
    addItem("House Furniture - Beds", "Red Bed Kit", "Personalize suas camas", 7906, 1, 30, nil, 7815, 7816, -12)
    addItem("House Furniture - Beds", "Yellow Bed Kit", "Personalize suas camas", 7905, 1, 30, nil, 7819, 7820, -2)

    --addItem("House Furniture - Decorations", "Bonfire", "This statue makes the buyer gain +1% exp while the statue is in the house.", 28960, 1, 300, nil, 28958);
    addItem("House Furniture - Decorations", "Adventurer Doll", "Decoracao", 28747, 1, 20);
    addItem("House Furniture - Decorations", "Angel", "Decoracao", 28857, 1, 20, nil, 28826);
    addItem("House Furniture - Decorations", "Angry Baby Demon", "Decoracao", 28242, 1, 20);
    addItem("House Furniture - Decorations", "Argentina Flag", "Decoracao", 28645, 1, 20);
    addItem("House Furniture - Decorations", "Assassin Doll", "Decoracao", 28748, 1, 20);
    addItem("House Furniture - Decorations", "Australia Flag", "Decoracao", 28633, 1, 20);
    addItem("House Furniture - Decorations", "Bat King", "Decoracao", 28847, 1, 20, nil, 28760);
    addItem("House Furniture - Decorations", "Bear's Head Doll", "Decoracao", 28648, 1, 20);
    addItem("House Furniture - Decorations", "Beholder Baloon", "Decoracao", 28879, 1, 20, nil, 28794);
    addItem("House Furniture - Decorations", "Black Cross", "Decoracao", 28850, 1, 20, nil, 28777);
    addItem("House Furniture - Decorations", "Black Mage", "Decoracao", 28859, 1, 20, nil, 28828);
    addItem("House Furniture - Decorations", "Blue Baloon", "Decoracao", 28785, 1, 20);
    addItem("House Furniture - Decorations", "Blue Flag", "Decoracao", 28619, 1, 20);
    addItem("House Furniture - Decorations", "Bored Baby Demon", "Decoracao", 28244, 1, 20);
    addItem("House Furniture - Decorations", "Brasil Flag", "Decoracao", 28237, 1, 20);
    addItem("House Furniture - Decorations", "Cameroon Flag", "Decoracao", 28641, 1, 20);
    addItem("House Furniture - Decorations", "Colored Baloons", "Decoracao", 28878, 1, 20, nil, 28793);
    addItem("House Furniture - Decorations", "Costa Rica Flag", "Decoracao", 28638, 1, 20);
    addItem("House Furniture - Decorations", "Crazy Blue Demon Doll", "Decoracao", 28725, 1, 20);
    addItem("House Furniture - Decorations", "Crazy Green Demon Doll", "Decoracao", 28727, 1, 20);
    addItem("House Furniture - Decorations", "Crazy Yellow Demon Doll", "Decoracao", 28726, 1, 20);
    addItem("House Furniture - Decorations", "Crocodile Trophy Emblem", "Decoracao", 28593, 1, 20);
    addItem("House Furniture - Decorations", "Crying Green Demon Doll", "Decoracao", 28724, 1, 20);
    addItem("House Furniture - Decorations", "Crying Yellow Demon Doll", "Decoracao", 28723, 1, 20);
    addItem("House Furniture - Decorations", "Cyan Baloon", "Decoracao", 28791, 1, 20);
    addItem("House Furniture - Decorations", "Cyclops Baloon", "Decoracao", 28880, 1, 20, nil, 28795);
    addItem("House Furniture - Decorations", "Demon Doll", "Decoracao", 28653, 1, 20);
    addItem("House Furniture - Decorations", "Demonic Doll", "Decoracao", 28651, 1, 20);
    addItem("House Furniture - Decorations", "Denmark Flag", "Decoracao", 28635, 1, 20);
    addItem("House Furniture - Decorations", "Dragon Statue", "Decoracao", 28860, 1, 20, nil, 28829);
    addItem("House Furniture - Decorations", "Ethiopia Flag", "Decoracao", 28631, 1, 20);
    addItem("House Furniture - Decorations", "Ferumbras", "Decoracao", 28858, 1, 20, nil, 28827);
    addItem("House Furniture - Decorations", "Ferumbras Flag", "Decoracao", 28625, 1, 20);
    addItem("House Furniture - Decorations", "Fire Camp", "Decoracao", 28846, 1, 20, nil, 28734);
    addItem("House Furniture - Decorations", "France Flag", "Decoracao", 28628, 1, 20);
    addItem("House Furniture - Decorations", "Frankstein Doll", "Decoracao", 28650, 1, 20);
    addItem("House Furniture - Decorations", "Gamemaster Doll", "Decoracao", 28241, 1, 20);
    addItem("House Furniture - Decorations", "Gelid Flag", "Decoracao", 28624, 1, 20);
    addItem("House Furniture - Decorations", "Germany Flag", "Decoracao", 28634, 1, 20);
    addItem("House Furniture - Decorations", "Ghana Flag", "Decoracao", 28642, 1, 20);
    addItem("House Furniture - Decorations", "Golden Outfit", "Decoracao", 28843, 1, 20, nil, 28730);
    addItem("House Furniture - Decorations", "Greece Flag", "Decoracao", 28630, 1, 20);
    addItem("House Furniture - Decorations", "Green Baloon", "Decoracao", 28786, 1, 20);
    addItem("House Furniture - Decorations", "Green Blood Herb", "Decoracao", 28236, 1, 20);
    addItem("House Furniture - Decorations", "Happy Baby Demon", "Decoracao", 28243, 1, 20);
    addItem("House Furniture - Decorations", "Honduras Flag", "Decoracao", 28640, 1, 20);
    addItem("House Furniture - Decorations", "Hydra Baloon", "Decoracao", 28882, 1, 20, nil, 28797);
    addItem("House Furniture - Decorations", "Hydra Doll", "Decoracao", 28679, 1, 20);
    addItem("House Furniture - Decorations", "Italy Flag", "Decoracao", 28639, 1, 20);
    addItem("House Furniture - Decorations", "Japanese Flag", "Decoracao", 28626, 1, 20);
    addItem("House Furniture - Decorations", "King Baloon", "Decoracao", 28884, 1, 20, nil, 28799);
    addItem("House Furniture - Decorations", "King Burned", "Decoracao", 28853, 1, 20, nil, 28780);
    addItem("House Furniture - Decorations", "King Crown", "Decoracao", 28240, 1, 20);
    addItem("House Furniture - Decorations", "King Crucified", "Decoracao", 28854, 1, 20, nil, 28781);
    addItem("House Furniture - Decorations", "King Doll", "Decoracao", 28749, 1, 20);
    addItem("House Furniture - Decorations", "King Tibianus Doll", "Decoracao", 28678, 1, 20);
    addItem("House Furniture - Decorations", "Kingdom Flag", "Decoracao", 28618, 1, 20);
    addItem("House Furniture - Decorations", "Knight Doll", "Decoracao", 28745, 1, 20);
    addItem("House Furniture - Decorations", "Lizard Doll", "Decoracao", 28810, 1, 20);
    addItem("House Furniture - Decorations", "Mexico Flag", "Decoracao", 28238, 1, 20);
    addItem("House Furniture - Decorations", "Midnight Panther Doll", "Decoracao", 28263, 1, 20);
    addItem("House Furniture - Decorations", "Netherlands Flag", "Decoracao", 28644, 1, 20);
    addItem("House Furniture - Decorations", "New Zealand Flag", "Decoracao", 28637, 1, 20);
    addItem("House Furniture - Decorations", "Nigeria Flag", "Decoracao", 28629, 1, 20);
    addItem("House Furniture - Decorations", "Old Demon", "Decoracao", 28849, 1, 20, nil, 28762);
    addItem("House Furniture - Decorations", "Orange Baloon", "Decoracao", 28787, 1, 20);
    addItem("House Furniture - Decorations", "Orc Baloon", "Decoracao", 28883, 1, 20, nil, 28798);
    addItem("House Furniture - Decorations", "Phanter Trophy Emblem", "Decoracao", 28594, 1, 20);
    addItem("House Furniture - Decorations", "Phoenix Doll", "Decoracao", 28722, 1, 20);
    addItem("House Furniture - Decorations", "Phoenix Flag", "Decoracao", 28622, 1, 20);
    addItem("House Furniture - Decorations", "Pink Baloon", "Decoracao", 28788, 1, 20);
    addItem("House Furniture - Decorations", "Portugal Flag", "Decoracao", 28632, 1, 20);
    addItem("House Furniture - Decorations", "Purple Baloon", "Decoracao", 28789, 1, 20);
    addItem("House Furniture - Decorations", "Purple Blood Herb", "Decoracao", 28235, 1, 20);
    addItem("House Furniture - Decorations", "Queen Baloon", "Decoracao", 28885, 1, 20, nil, 28800);
    addItem("House Furniture - Decorations", "Raccoon Doll", "Decoracao", 28652, 1, 20);
    addItem("House Furniture - Decorations", "Red Baloon", "Decoracao", 28790, 1, 20);
    addItem("House Furniture - Decorations", "Red Flag", "Decoracao", 28623, 1, 20);
    addItem("House Furniture - Decorations", "Ripped Flag", "Decoracao", 28620, 1, 20);
    addItem("House Furniture - Decorations", "Rock Sword", "Decoracao", 28856, 1, 20, nil, 28825);
    addItem("House Furniture - Decorations", "Rotworm Baloon", "Decoracao", 28886, 1, 20, nil, 28806);
    addItem("House Furniture - Decorations", "Russian Flag", "Decoracao", 28636, 1, 20);
    addItem("House Furniture - Decorations", "Skull Banjo", "Decoracao", 28680, 1, 20);
    addItem("House Furniture - Decorations", "South Africa Flag", "Decoracao", 28627, 1, 20);
    addItem("House Furniture - Decorations", "Spain Flag", "Decoracao", 28643, 1, 20);
    addItem("House Furniture - Decorations", "Strange Crucified", "Decoracao", 28851, 1, 20, nil, 28778);
    addItem("House Furniture - Decorations", "Swords Flag", "Decoracao", 28621, 1, 20);
    addItem("House Furniture - Decorations", "Tamed Polar Bear", "Decoracao", 28266, 1, 20);
    addItem("House Furniture - Decorations", "Tiger Trophy Emblem", "Decoracao", 28592, 1, 20);
    addItem("House Furniture - Decorations", "Torture Instrument", "Decoracao", 28855, 1, 20, nil, 28824);
    addItem("House Furniture - Decorations", "Uruguay Flag", "Decoracao", 28646, 1, 20);
    addItem("House Furniture - Decorations", "Usa Flag", "Decoracao", 28239, 1, 20);
    addItem("House Furniture - Decorations", "Vampire Doll", "Decoracao", 28649, 1, 20);
    addItem("House Furniture - Decorations", "Viking Baloon", "Decoracao", 28881, 1, 20, nil, 28796);
    addItem("House Furniture - Decorations", "Viking Doll", "Decoracao", 28746, 1, 20);
    addItem("House Furniture - Decorations", "Warrior", "Decoracao", 28848, 1, 20, nil, 28761);
    addItem("House Furniture - Decorations", "Weapon Flag", "Decoracao", 28617, 1, 20);
    addItem("House Furniture - Decorations", "White Blood Herb", "Decoracao", 28234, 1, 20);
    addItem("House Furniture - Decorations", "White Cross", "Decoracao", 28852, 1, 20, nil, 28779);
    addItem("House Furniture - Decorations", "Wind Toy", "Decoracao", 28845, 1, 20, nil, 28733);
    addItem("House Furniture - Decorations", "Yellow Baloon", "Decoracao", 28792, 1, 20);
    addItem("House Furniture - Decorations", "Yellow Blood Herb", "Decoracao", 28233, 1, 20);
    addItem("House Furniture - Floors", "Anniversary Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28669, 1, 10);
    addItem("House Furniture - Floors", "Artic Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28246, 1, 10);
    addItem("House Furniture - Floors", "Blue Star Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28252, 1, 10);
    addItem("House Furniture - Floors", "Chrome Blue Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28817, 1, 10);
    addItem("House Furniture - Floors", "Dark Amethyst Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28660, 1, 10);
    addItem("House Furniture - Floors", "Dark Wooden Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28249, 1, 10);
    addItem("House Furniture - Floors", "Demon Tapestry", "Itens para esconder o piso principal ou usar como decoracao para casas", 28259, 1, 10);
    addItem("House Furniture - Floors", "Dirt Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28272, 1, 10);
    addItem("House Furniture - Floors", "Dragon Lord Tapestry", "Itens para esconder o piso principal ou usar como decoracao para casas", 28257, 1, 10);
    addItem("House Furniture - Floors", "Dragon Tapestry", "Itens para esconder o piso principal ou usar como decoracao para casas", 28256, 1, 10);
    addItem("House Furniture - Floors", "Fire Tapestry", "Itens para esconder o piso principal ou usar como decoracao para casas", 28258, 1, 10);
    addItem("House Furniture - Floors", "Golden Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28819, 1, 10);
    addItem("House Furniture - Floors", "Grass Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28268, 1, 10);
    addItem("House Furniture - Floors", "Green Quadriculated Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28667, 1, 10);
    addItem("House Furniture - Floors", "Mountain Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28273, 1, 10);
    addItem("House Furniture - Floors", "Muddy Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28269, 1, 10);
    addItem("House Furniture - Floors", "Old Stone Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28818, 1, 10);
    addItem("House Furniture - Floors", "Ornamented Green Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28662, 1, 10);
    addItem("House Furniture - Floors", "Ornamented Red Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28661, 1, 10);
    addItem("House Furniture - Floors", "Orshabaal Tapestry", "Itens para esconder o piso principal ou usar como decoracao para casas", 28260, 1, 10);
    addItem("House Furniture - Floors", "Purpleric Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28247, 1, 10);
    addItem("House Furniture - Floors", "Quadriculated Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28663, 1, 10);
    addItem("House Furniture - Floors", "Red Flower Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28664, 1, 10);
    addItem("House Furniture - Floors", "Red Square Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28665, 1, 10);
    addItem("House Furniture - Floors", "Rusty White Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28250, 1, 10);
    addItem("House Furniture - Floors", "Rusty Wooden Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28248, 1, 10);
    addItem("House Furniture - Floors", "Sandstone Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28271, 1, 10);
    addItem("House Furniture - Floors", "Skull Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28666, 1, 10);
    addItem("House Furniture - Floors", "Space Blue Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28816, 1, 10);
    addItem("House Furniture - Floors", "Stone Cobra Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28659, 1, 10);
    addItem("House Furniture - Floors", "Stone Devil Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28658, 1, 10);
    addItem("House Furniture - Floors", "Stone Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28245, 1, 10);
    addItem("House Furniture - Floors", "Stone Flower Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28656, 1, 10);
    addItem("House Furniture - Floors", "Stone Skull Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28655, 1, 10);
    addItem("House Furniture - Floors", "Stone Symbol Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28657, 1, 10);
    addItem("House Furniture - Floors", "Strange Symbol Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28668, 1, 10);
    addItem("House Furniture - Floors", "Water Floor", "Itens para esconder o piso principal ou usar como decoracao para casas", 28585, 1, 10);
    addItem("House Furniture - Furniture", "10x House Coins", "Usado para comprar casas, voce tambem pode usar gold coins, isso e so uma forma mais facil", 28058, 10, 500);
    addItem("House Furniture - Furniture", "1x House Coin", "Usado para comprar casas, voce tambem pode usar gold coins, isso e so uma forma mais facil", 28058, 1, 55);
    addItem("House Furniture - Furniture", "Armor Rack", "Kit de casa", 6114, 1, 30, nil, 6111);
    addItem("House Furniture - Furniture", "Bamboo Drawer", "Kit de casa", 3921, 1, 30, nil, 3832);
    addItem("House Furniture - Furniture", "Bamboo Table", "Kit de casa", 3914, 1, 30, nil, 3809);
    addItem("House Furniture - Furniture", "Big Table", "Kit de casa", 3911, 1, 30, nil, 1614);
    addItem("House Furniture - Furniture", "Birdcage", "Kit de casa", 3922, 1, 30, nil, 2095);
    addItem("House Furniture - Furniture", "Bookcase", "Kit de casa", 6373, 1, 30, nil, 6371);
    addItem("House Furniture - Furniture", "Bronze Box", "Container de casa Vol:20", 28287, 1, 50);
    addItem("House Furniture - Furniture", "Cake Cabinet", "Kit de casa", 16099, 1, 30, nil, 16098);
    addItem("House Furniture - Furniture", "Chimney", "Kit de casa", 8692, 1, 30, nil, 8688);
    addItem("House Furniture - Furniture", "Container Vol:10", "Container de casa Vol:10", 20255, 1, 30, nil, 20297)
    addItem("House Furniture - Furniture", "Container Vol:7", "Container de casa Vol:7", 6373, 1, 30, nil, 6371);
    addItem("House Furniture - Furniture", "Container Vol:8", "Container de casa Vol:8", 20254, 1, 30, nil, 20295)
    addItem("House Furniture - Furniture", "Crystal Table", "Kit de casa", 9974, 1, 30, nil, 9975);
    addItem("House Furniture - Furniture", "Demon Fountain", "Kit de casa", 28540, 1, 30, nil, 28613);
    addItem("House Furniture - Furniture", "Dragon Statue", "Kit de casa", 11133, 1, 30, nil, 11129);
    addItem("House Furniture - Furniture", "Dragon Throne", "Kit de casa", 11205, 1, 30, nil, 11203);
    addItem("House Furniture - Furniture", "Drawer", "Kit de casa", 3915, 1, 30, nil, 1716);
    addItem("House Furniture - Furniture", "Dresser", "Kit de casa", 3916, 1, 30, nil, 1724);
    addItem("House Furniture - Furniture", "Easel", "Kit de casa", 16075, 1, 30, nil, 16020);
    addItem("House Furniture - Furniture", "Flame Pillar", "Kit de casa", 28533, 1, 30, nil, 28583);
    addItem("House Furniture - Furniture", "Gelid Pillar", "Kit de casa", 28534, 1, 30, nil, 28584);
    addItem("House Furniture - Furniture", "Globe", "Kit de casa", 3923, 1, 30, nil, 2098);
    addItem("House Furniture - Furniture", "Golden Box", "Container de casa Vol:30", 28285, 1, 100);
    addItem("House Furniture - Furniture", "Green Cushioned Chair", "Kit de casa", 3902, 1, 30, nil, 1670);
    addItem("House Furniture - Furniture", "Home Mailbox", "Utilidade para casa", 28274, 1, 100);
    addItem("House Furniture - Furniture", "Indoor Plant", "Kit de casa", 3937, 1, 30, nil, 2101);
    addItem("House Furniture - Furniture", "Ivory Chair", "Kit de casa", 3907, 1, 30, nil, 3817);
    addItem("House Furniture - Furniture", "Large Amphora", "Kit de casa", 3931, 1, 30, nil, 2034);
    addItem("House Furniture - Furniture", "Lava Bench", "Kit de casa", 28543, 1, 30, nil, 28603);
    addItem("House Furniture - Furniture", "Lava Chair", "Kit de casa", 28542, 1, 30, nil, 28601);
    addItem("House Furniture - Furniture", "Lava Trunk", "Kit de casa", 28535, 1, 30, nil, 28605);
    addItem("House Furniture - Furniture", "Lava Wardrobe", "Kit de casa", 28536, 1, 30, nil, 28607);
    addItem("House Furniture - Furniture", "Lizard Weapon Rack", "Kit de casa", 11126, 1, 30, nil, 11127);
    addItem("House Furniture - Furniture", "Locker", "Kit de casa", 3917, 1, 30, nil, 1732);
    addItem("House Furniture - Furniture", "Mystery Book", "Kit de casa", 28532, 1, 30, nil, 28582);
    addItem("House Furniture - Furniture", "Mystery Jail", "Kit de casa", 28539, 1, 30, nil, 28612);
    addItem("House Furniture - Furniture", "Ornate Home Mailbox", "Utilidade para casa", 28275, 1, 300);
    addItem("House Furniture - Furniture", "Pendulum Clock", "Kit de casa", 3927, 1, 30, nil, 1728);
    addItem("House Furniture - Furniture", "Red Cushioned Chair", "Kit de casa", 3901, 1, 30, nil, 1666);
    addItem("House Furniture - Furniture", "Ritual Table", "Kit de casa", 28531, 1, 30, nil, 28581);
    addItem("House Furniture - Furniture", "Rocking Chair", "Kit de casa", 3904, 1, 30, nil, 1674);
    addItem("House Furniture - Furniture", "Rocking Horse", "Kit de casa", 3926, 1, 30, nil, 2117);
    addItem("House Furniture - Furniture", "Round Table", "Kit de casa", 14328, 1, 30, nil, 1616);
    addItem("House Furniture - Furniture", "Silver Box", "Container de casa Vol:25", 28286, 1, 80);
    addItem("House Furniture - Furniture", "Sofa", "Kits de casa", 3905, 1, 30, nil, 1658);
    addItem("House Furniture - Furniture", "Square Table", "Kit de casa", 14329, 1, 30, nil, 1615);
    addItem("House Furniture - Furniture", "Stone Table", "Kit de casa", 3912, 1, 30, nil, 3806);
    addItem("House Furniture - Furniture", "Table Lamp", "Kit de casa", 3924, 1, 30, nil, 2064);
    addItem("House Furniture - Furniture", "Telescope", "Kit de casa", 3925, 1, 30, nil, 2582);
    addItem("House Furniture - Furniture", "Trunk", "Kit de casa", 3920, 1, 30, nil, 1750);
    addItem("House Furniture - Furniture", "Tusk Chair", "Kit de casa", 3906, 1, 30, nil, 3813);
    addItem("House Furniture - Furniture", "Tusk Table", "Kit de casa", 3913, 1, 30, nil, 3807);
    addItem("House Furniture - Furniture", "Venorean Drawer", "Kit de casa", 20257, 1, 30, nil, 20299);
    addItem("House Furniture - Furniture", "Weapon Rack", "Kit de casa", 6115, 1, 30, nil, 6109);
    addItem("House Furniture - Furniture", "Wooden Chair", "Kit de casa", 28544, 1, 30, nil, 28561);
    addItem("House Furniture - Furniture", "Wooden Table", "Kit de casa", 28545, 1, 30, nil, 28565);
    addItem("House Furniture - Furniture", "Wooden Wardrobe", "Kit de casa", 28546, 1, 30, nil, 28566);
    addItem("House Furniture - Plants", "Blue Tree", "Planta decorativa", 28836, 1, 30, nil, 28702);
    addItem("House Furniture - Plants", "Blue Witches' Cauldron Flower", "Planta decorativa", 28530, 1, 30, nil, 28578);
    addItem("House Furniture - Plants", "Bright Tree", "Planta decorativa", 28867, 1, 30, nil, 28693);
    addItem("House Furniture - Plants", "Cameleon Tree", "Planta decorativa", 28875, 1, 30, nil, 28752);
    addItem("House Furniture - Plants", "Chill Nettle Shrub", "Planta decorativa", 28527, 1, 30, nil, 28575);
    addItem("House Furniture - Plants", "Cormayan Beech", "Planta decorativa", 28524, 1, 30, nil, 28572);
    addItem("House Furniture - Plants", "Crazy Tree", "Planta decorativa", 28864, 1, 30, nil, 28690);
    addItem("House Furniture - Plants", "Cyan Tree", "Planta decorativa", 28839, 1, 30, nil, 28765);
    addItem("House Furniture - Plants", "Dead Tree", "Planta decorativa", 28841, 1, 30, nil, 28771);
    addItem("House Furniture - Plants", "Eat Fly Cameleon Tree", "Planta decorativa", 28876, 1, 30, nil, 28753);
    addItem("House Furniture - Plants", "Home Palm Tree", "Planta decorativa", 28861, 1, 30, nil, 28682);
    addItem("House Furniture - Plants", "House Plant", "Planta decorativa", 28863, 1, 30, nil, 28684);
    addItem("House Furniture - Plants", "Kapok Tree", "Planta decorativa", 28523, 1, 30, nil, 28571);
    addItem("House Furniture - Plants", "Mango Tree", "Gera de 3 a 7 mangas a cada 20 min", 28225, 1, 50, nil, 28228);
    addItem("House Furniture - Plants", "Mary Jane Tree", "Planta decorativa", 28869, 1, 30, nil, 28698);
    addItem("House Furniture - Plants", "Moon Tree", "Planta decorativa", 28842, 1, 30, nil, 28775);
    addItem("House Furniture - Plants", "Old Tree", "Planta decorativa", 28865, 1, 30, nil, 28691);
    addItem("House Furniture - Plants", "Orange Cactus Tree", "Planta decorativa", 28868, 1, 30, nil, 28697);
    addItem("House Furniture - Plants", "Overgrown Floor Lamp", "Planta decorativa, voce pode girar clicando com o botao direito nela", 28522, 1, 50, nil, 28568);
    addItem("House Furniture - Plants", "Overgrown Floor Lamp Lit", "Planta decorativa, voce pode girar clicando com o botao direito nela", 28521, 1, 30, nil, 28567);
    addItem("House Furniture - Plants", "Pink Tree", "Planta decorativa", 28838, 1, 30, nil, 28764);
    addItem("House Furniture - Plants", "Plant", "Planta decorativa", 3937, 1, 30, nil, 2101);
    addItem("House Furniture - Plants", "Purple Mary Tree", "Planta decorativa", 28870, 1, 30, nil, 28699);
    addItem("House Furniture - Plants", "Red Berry Tree", "Planta decorativa", 28862, 1, 30, nil, 28683);
    addItem("House Furniture - Plants", "Red Desert Tree", "Planta decorativa", 28873, 1, 30, nil, 28703);
    addItem("House Furniture - Plants", "Red Mary Tree", "Planta decorativa", 28871, 1, 30, nil, 28700);
    addItem("House Furniture - Plants", "Sad Tree", "Planta decorativa", 28866, 1, 30, nil, 28692);
    addItem("House Furniture - Plants", "Sloth Tree", "Planta decorativa", 28541, 1, 50, nil, 28614);
    addItem("House Furniture - Plants", "Spotted Jungle Orchid", "Planta decorativa", 28529, 1, 30, nil, 28577);
    addItem("House Furniture - Plants", "Strange Tree", "Planta decorativa", 28840, 1, 30, nil, 28767);
    addItem("House Furniture - Plants", "Sycamore Tree", "Planta decorativa", 28525, 1, 30, nil, 28573);
    addItem("House Furniture - Plants", "Toucan Tree", "Planta decorativa", 28874, 1, 30, nil, 28751);
    addItem("House Furniture - Plants", "Umbrella Fern", "Planta decorativa", 28528, 1, 30, nil, 28576);
    addItem("House Furniture - Plants", "Vanduran Tuft Palm", "Planta decorativa", 28526, 1, 30, nil, 28574);
    addItem("House Furniture - Plants", "Walking Cameleon Tree", "Planta decorativa", 28877, 1, 30, nil, 28754);
    addItem("House Furniture - Plants", "Yellow Mary Tree", "Planta decorativa", 28872, 1, 30, nil, 28701);
    addItem("House Furniture - Plants", "Yellow Tree", "Planta decorativa", 28837, 1, 30, nil, 28763);
 
    addCategory("Individual Boosts", "Pocoes e Buffs.", "image", "images/buffs.png")    
    addDirectBoost("Individual Boosts", "1h boost exp", "O boost comeca assim que voce compra. Use !exp para checar o tempo. Aumenta sua experiencia em 20% por 1h. Precos diarios: 30, 60, 90, 250 pontos.", 28408, 6000, 6100, 6101)
    addDirectBoost("Individual Boosts", "1h boost skill", "O boost comeca assim que voce compra. Use !skill para checar o tempo. Aumenta suas skills em 20% por 1h. Precos diarios: 30, 60, 90, 250 pontos.", 28410, 6001, 6110, 6111)
 
    addCategory("Outfits Female", "Contem todos os addons possiveis.", "image", "images/Outfits.png")
    addOutfit("Outfits Female", "Aura Ignea", "Bonus: +2 de Dano de Fogo", {mount = 0, type = 568, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 568, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 100)
    addOutfit("Outfits Female", "Aurora Sagrada", "Bonus: +3 de Protecao Fisica", {mount = 0, type = 571, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 572, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 300)
    addOutfit("Outfits Female", "Bladeborn", "Bonus: +2 de Sword Fighting e +1 de Dano Fisico", {mount = 0, type = 666, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 667, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 200)
    addOutfit("Outfits Female", "Great Knight", "Bonus: +3 axe e + 1hp/15s", {mount = 0, type = 669, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 669, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, 300)
    
    addCategory("Produtos Legacy", "Contem todos os addons.", "image", "images/Outfits.png")
    addItem("Produtos Legacy", "Runemaker Backpack", "32 slots de capacidade + 3 regen cada 15 segundos, FUNCIONA DENTRO DE CASAS", 28954, 1, 300)
    addItem("Produtos Legacy", "Celestial Guardian Statue", "This statue makes every character inside the house to regen 3mp/20sec. It acumulates with other Regeneration Statues.", 28959, 1, 300, nil, 28955);

    addOutfit("Produtos Legacy", "Celestial One", "Bonus: +2 de Mana Regen e +1 de Life Regen a cada 5 segundos", {mount = 0, type = 671, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 671, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 500)
    addOutfit("Produtos Legacy", "Doomcaster", "Bonus: +2 de Dano de Fogo, Gelo e Morte, +2 de Magic Level (apenas Sorcerer/Druid) e +1 de Mana Leech", {mount = 0, type = 674, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 674, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
    addOutfit("Produtos Legacy", "Guts", "Bonus: +3 de Protecao Fisica, +1 de Life Regen a cada 5 segundos, +2 de Sword/Club/Axe/Fist Fighting e +1 de Life Leech", {mount = 0, type = 675, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 675, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
    addOutfit("Produtos Legacy", "Blood Queen", "Bonus: +2 Critical Hit", {mount = 0, type = 629, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 538, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 1000)
    addOutfit("Produtos Legacy", "Blood King", "Bonus: +2 Critical Hit", {mount = 0, type = 630, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 568, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 1000)
    addOutfit("Produtos Legacy", "Golden King", "Male and Female / Bonus: +2 All Skills", {mount = 0, type = 616, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 616, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 1000)
    addOutfit("Produtos Legacy", "Demon King", "Male and Female / Bonus: +1 All Skills", {mount = 0, type = 615, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 615, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
    addOutfit("Produtos Legacy", "Royal Paladin", "Male and Female / Bonus: +2 Distance", {mount = 0, type = 617, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 617, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 500)
    addOutfit("Produtos Legacy", "The Holy Hunter", "Bonus: +3 de Chance Critica, +2 de Dano Base no Exori Con, +2 de Distance Fighting, +2 de Mana Regen a cada 10 segundos. (Unissex - Male e Female podem usar)", {mount = 0, type = 687, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 687, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
    addOutfit("Produtos Legacy", "Nature's Chosen", "Bonus: +3 de Chance Critica, +2 de Dano Base no Frigo Hur, +2 de Magic Level, +3 de Mana Regen a cada 10 segundos. (Unissex - Male e Female podem usar)", {mount = 0, type = 688, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 688, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
    addOutfit("Produtos Legacy", "God's Champion", "Bonus: +3 de Chance Critica, +2 de Dano Base no Exori, +2 de Sword/Club/Axe Fighting, +2 de Mana Regen a cada 10 segundos. (Unissex - Male e Female podem usar)", {mount = 0, type = 689, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 689, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
    addOutfit("Produtos Legacy", "Divine Ascendant", "Bonus: +3 de Chance Critica, +2 de Dano Base no Exori Pug, +2 de Fist Fighting, +2 de Mana Regen a cada 10 segundos. (Unissex - Male e Female podem usar)", {mount = 0, type = 690, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 690, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
    addOutfit("Produtos Legacy", "The Arcane God", "Bonus: +3 de Chance Critica, +2 de Dano Base no Mort Hur, +2 de Magic Level, +3 de Mana Regen a cada 10 segundos. (Unissex - Male e Female podem usar)", {mount = 0, type = 691, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 691, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 750)
       
    addCategory("Outfits Male", "Contem todos os addons.", "image", "images/Outfits.png")
    addOutfit("Outfits Male", "Mana Seraph", "Bonus: 2 de mana a cada 15s e +1 de critico, FUNCIONA DENTRO DE CASAS", {mount = 0, type = 697, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 697, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 300)
    addOutfit("Outfits Male", "Alquimista", "Bonus: +1 de Magic Level", {mount = 0, type = 538, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 538, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 150)
    addOutfit("Outfits Male", "Ancient Sorcerer", "Bonus: Sem bonus", {mount = 0, type = 480, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 480, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 30)
    addOutfit("Outfits Male", "Arcanjo Caido", "Bonus: +3 de Dano de Gelo", {mount = 0, type = 573, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 573, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 100)
    addOutfit("Outfits Male", "Archer", "Bonus: +2 de Distance Fighting e +1 de Dano Fisico", {mount = 0, type = 670, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 670, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 200)
    addOutfit("Outfits Male", "Aura Ignea", "Bonus: +2 de Dano de Fogo", {mount = 0, type = 568, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 568, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 100)
    addOutfit("Outfits Male", "Aurora Sagrada", "Bonus: +3 de Protecao Fisica", {mount = 0, type = 571, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 572, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 300)
    addOutfit("Outfits Male", "Bladeborn", "Bonus: +2 de Sword Fighting e +1 de Dano Fisico", {mount = 0, type = 666, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 667, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 200)
    addOutfit("Outfits Male", "Demon", "Bonus: +1 em Todas as Skills", {mount = 0, type = 487, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 487, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 500)
    addOutfit("Outfits Male", "Dwarf", "Bonus: Sem bonus", {mount = 0, type = 506, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 506, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, 50)
    addOutfit("Outfits Male", "Great Knight", "Bonus: +3 axe e + 1hp/15s", {mount = 0, type = 669, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 669, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, 300)
    addOutfit("Outfits Male", "Old Man", "Bonus: +1 de Magic Level", {mount = 0, type = 180, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 180, addons = 0, head = 114, body = 114, legs = 114, feet = 114}, 50)
    addOutfit("Outfits Male", "Panic", "Bonus: +2 de Dano de Morte", {mount = 0, type = 672, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, {mount = 0, type = 672, addons = 3, head = 114, body = 114, legs = 114, feet = 114}, 200)

    addCategory("My Project Items", "Itens e extras My Project.", "image", "images/myprojectitems.png")
    addCategory("My Project Items - Backpacks", "Backpacks.", "image", "images/item_25537_.png", true)
    addCategory("My Project Items - Cassino", "Itens do Cassino.", "image", "images/casino.png", true)
    addCategory("My Project Items - Chests", "Baus e chaves My Project.", "image", "images/chest.png", true)
    addCategory("My Project Items - Customs", "Itens customizados My Project.", "image", "images/myprojectitems.png", true)
    addCategory("My Project Items - Elemental Potions", "Pocoes e Buffs.", "image", "images/buffs.png", true)
    addCategory("My Project Items - Items", "Ferramentas, Scripts e Outros.", "image", "images/item_25537_.png", true)
 
    addItem("My Project Items - Backpacks", "Druid Backpack", "32 slots de capacidade + 1 de magic level + 1% de resistencia a gelo + 1mp a cada 3s", 28404, 1, 250)
    addItem("My Project Items - Backpacks", "Icy Backpack", "32 slots de capacidade + 1 em todas as skills + 4% de resistencia a gelo + 1hp a cada 3s", 28916, 1, 250)
    addItem("My Project Items - Backpacks", "Knight Backpack", "32 slots de capacidade + 1 de skill axe, club e sword + 1% de resistencia fisica + 1mp a cada 3s", 28401, 1, 250)
    addItem("My Project Items - Backpacks", "Monk Backpack", "32 slots de capacidade + 1 de skill fist + 1 de magic level + 1mp a cada 3s", 28406, 1, 250)
    addItem("My Project Items - Backpacks", "Paladin Backpack", "32 slots de capacidade + 1 de skill distance + 1% de resistencia fisica + 1mp a cada 3s", 28402, 1, 250)
    addItem("My Project Items - Backpacks", "My Project Backpack", "32 slots de capacidade + 5 de speed", 28196, 1, 50)
    addItem("My Project Items - Backpacks", "Sangria Backpack", "32 slots de capacidade + 1 de critical, + 1 de life + 1 de mana leech", 28920, 1, 500);
    addItem("My Project Items - Backpacks", "Sorcerer Backpack", "32 slots de capacidade + 1 de magic level + 1% de resistencia a death + 1mp a cada 3s", 28403, 1, 250)

    addItem("My Project Items - Cassino", "1x Roulette Coin", "Usado para jogar na Roleta do Cassino", 28057, 1, 250)
    addItem("My Project Items - Cassino", "10x Roulette Coins", "Usado para jogar na Roleta do Cassino - 10% de desconto nesta oferta", 28057, 10, 2250)
    addItem("My Project Items - Cassino", "10x Slot Coins", "Usado para jogar na Slot Machine do Cassino - 20% de desconto nesta oferta", 28369, 10, 180)
    addItem("My Project Items - Cassino", "1x Slot Coin", "Usado para jogar na Slot Machine do Cassino", 28369, 1, 20)
    addItem("My Project Items - Cassino", "100x Slot Coins", "Usado para jogar na Slot Machine do Cassino - 30% de desconto nesta oferta", 28369, 100, 1600)

    addItem("My Project Items - Chests", "Common Chest", "Informacoes estao no site", 28377, 1, 150)
    addItem("My Project Items - Chests", "Common Key", "Usada para abrir Common Chests", 28379, 1, 50)
    addItem("My Project Items - Chests", "Epic Chest", "Informacoes estao no site", 28383, 1, 400)
    addItem("My Project Items - Chests", "Epic Key", "Usada para abrir Epic Chests", 28385, 1, 200)
    addItem("My Project Items - Chests", "Legendary Chest", "Informacoes estao no site", 28386, 1, 900)
    addItem("My Project Items - Chests", "Legendary Key", "Usada para abrir Legendary Chests", 28388, 1, 350)
    addItem("My Project Items - Chests", "Rare Chest", "Informacoes estao no site", 28380, 1, 250)
    addItem("My Project Items - Chests", "Rare Key", "Usada para abrir Rare Chests", 28382, 1, 100)

    addItem("My Project Items - Customs", "Gold Pouch", "Use para dar autoloot no gold e ter +3% de loot", 28165, 1, 350)
    addItem("My Project Items - Customs", "Backpack Organizer", "Desbloqueia a janela do Backpack Organizer (Ctrl+clique em uma backpack). Itens comprados de NPCs ou runas/flechas conjuradas sao organizados automaticamente em backpacks por categoria. Isso nao da um item fisico.", 1988, 1, 120, backpackOrganizerAccessCallback)
    addItem("My Project Items - Customs", "Debit Card", "Toda compra em NPCs e debitada do seu Bank Balance", 27634, 1, 150)
    addItem("My Project Items - Customs", "Craft Hammer", "This hammer never breaks, is used to break rarity items and transform into gems", 28918, 1, 50);
    addItem("My Project Items - Customs", "Evil My Project Doll", "Use no slot de municao para gerar luz em um raio de 10 sqm + 1 de life leech + 1 de critical hit. Este item NAO expira.", 28924, 1, 500);
    addItem("My Project Items - Customs", "Loot Collector", "Coleta todo item que voce escolher no sistema e voce pode escolher uma backpack para coletar esse item, comeca com 3 slots e pode chegar ate 15 slots", 28922, 1, 500);
    addItem("My Project Items - Customs", "Paladin Quiver", "Pode ser usado no slot de shield enquanto estiver usando crossbow ou bow (distance fighting +2). Pesa 18.00 oz.", 28177, 1, 200)
    addItem("My Project Items - Customs", "My Project Chocolate's Bar", "ESTE ITEM E SOULBOUND! Item infinito, fica com a barriga cheia por 20 minutos cada vez que voce come", 6574, 1, 100)
    addItem("My Project Items - Customs", "My Project Doll", "Use no slot de municao para gerar luz em um raio de 10 sqm. Este item NAO expira.", 28281, 1, 100)
    addItem("My Project Items - Customs", "My Project Pix", "Usando este item, todo o gold que voce esta carregando na backpack ou no inventario sera depositado no seu Bank Balance", 28911, 1, 250)
    addItem("My Project Items - Customs", "Rune Pouch", "Tendo este item, toda runa passa a empilhar ate 100 cargas, comeca com 3 slots e voce pode fazer upgrade ate 10 slots usando o item Rune Slot Plus encontrado na loja ou com o NPC Comerciante Ambulante no My Project Hall", 28896, 1, 200)
    addItem("My Project Items - Customs", "Rune Slot Plus", "Usando este item em uma Rune Pouch voce pode fazer upgrade dos slots dela ate 10 slots", 28904, 1, 60)
    addItem("My Project Items - Customs", "Global Depot Access", "Usando este item, todos os seus depots vao compartilhar os mesmos itens", 28905, 1, 250)

    addItem("My Project Items - Elemental Potions", "Death Potion", "Use esta pocao para aumentar em 10% seu dano de death por 1h", 28389, 1, 50)
    addItem("My Project Items - Elemental Potions", "Energy Potion", "Use esta pocao para aumentar em 10% seu dano de energy por 1h", 28390, 1, 50)
    addItem("My Project Items - Elemental Potions", "Flame Potion", "Use esta pocao para aumentar em 10% seu dano de fogo por 1h", 28391, 1, 50)
    addItem("My Project Items - Elemental Potions", "Frozen Potion", "Use esta pocao para aumentar em 10% seu dano de gelo por 1h", 28392, 1, 50)
    addItem("My Project Items - Elemental Potions", "Physical Potion", "Use esta pocao para aumentar em 10% seu dano fisico por 1h", 28393, 1, 50)

    addItem("My Project Items - Items", "Amulet of loss", "PROTEGE SEUS ITENS DE CAIREM QUANDO VOCE MORRE", 2173, 1, 500)
    addItem("My Project Items - Items", "Bail Key", "Use para sair da Prisao.", 28335, 1, 500)
    addItem("My Project Items - Items", "Blessings", "Usando este item voce recebe as 5 blessings, voce pode usar o item apenas UMA vez e ele vai desaparecer. AS BLESSINGS SO PROTEGEM LEVEL E SKILLS", 28423, 1, 250)
    addItem("My Project Items - Items", "Blue Pocket Knife", "Rope, Shovel, Spoon, Machete, Knife e Pick", 10515, 1, 50)
    addItem("My Project Items - Items", "Ceremonial Ankh", "Informacoes de Bless", 6561, 1, 50)
    addItem("My Project Items - Items", "Dice", "Para o cassino", 5797, 1, 200)
    addItem("My Project Items - Items", "Elvenhair Rope", "Elvenhair Rope", 28229, 1, 20)
    addItem("My Project Items - Items", "Light Shovel", "Light Shovel", 5710, 1, 20)
    addItem("My Project Items - Items", "Mysterious Bag", "Abra e tenha a chance de ganhar varios itens diferentes dependendo da sua sorte", 28192, 1, 35)
    addItem("My Project Items - Items", "Mysterious Bag", "Abra e tenha a chance de ganhar varios itens diferentes dependendo da sua sorte", 28192, 100, 3000)
    addItem("My Project Items - Items", "Pink Pocket Knife", "Rope, Shovel, Spoon, Machete, Knife e Pick", 10513, 1, 50)
    addItem("My Project Items - Items", "Red Pocket Knife", "Rope, Shovel, Spoon, Machete, Knife e Pick", 10511, 1, 50)
    
    addCategory("Premium and Coins", "Premium e Coins.", "image", "images/premium.png")
    addItem("Premium and Coins", "My Project Coin", "My Project Coin, cada uma da 10 pontos", 28160, 1, 12);
    addItem("Premium and Coins", "My Project Coins", "10x My Project Coins, cada uma da 10 pontos", 28160, 10, 110);
    addItem("Premium and Coins", "My Project Coins", "100x My Project Coins, cada uma da 10 pontos", 28160, 100, 1000);
    addItem("Premium and Coins", "Premium (30 dias)", "Premium da Outfits Premium, permite comprar casas, converter gold ao clicar com o botao direito e usar o 'bring me to'", 28167, 1, 250);
    addItem("Premium and Coins", "Premium (60 dias)", "Premium da Outfits Premium, permite comprar casas, converter gold ao clicar com o botao direito e usar o 'bring me to'", 28168, 1, 450);
    addItem("Premium and Coins", "Premium (90 dias)", "Premium da Outfits Premium, permite comprar casas, converter gold ao clicar com o botao direito e usar o 'bring me to'", 28169, 1, 650);
    addItem("Premium and Coins", "Name Change", "Troca o nome do personagem. So funciona em Protection Zone. Depois da compra o personagem desloga para aplicar o novo nome.", 2599, 1, 250, nameChangeCallback)
    addItem("Premium and Coins", "Sex Change", "Troca o sexo do personagem. Voce mantem outfits e addons no sexo oposto. Mage male com addons vira Summoner female. So funciona em Protection Zone.", 6095, 1, 150, sexChangeCallback)
    addItem("Best Sellers", "Name Change", "Troca o nome do personagem. So funciona em Protection Zone. Depois da compra o personagem desloga para aplicar o novo nome.", 2599, 1, 250, nameChangeCallback)
    addItem("Best Sellers", "Sex Change", "Troca o sexo do personagem. Voce mantem outfits e addons no sexo oposto. Mage male com addons vira Summoner female. So funciona em Protection Zone.", 6095, 1, 150, sexChangeCallback) 
    addCategory("Quest Access", "Acesso a NPCs.", "image", "images/Scrolls.png")
    addItem("Quest Access", "Inquisition Access", "Esse scroll da acesso a Demon Forge para atirar holy water na magic wall.", 25521, 1, 250);
    addItem("Quest Access", "Yalahar Access", "Esse scroll da acesso a toda quest de yalahar ate a parte da batalha contra o Azerus. A batalha voce tera quer ir em 3 jogadores no minimo e matar o boss pra ter acesso a sala de recompensas", 28947, 1, 500);
    addItem("Quest Access", "Blood Brothers Access", "Somente level 120+. Esse scroll da acesso a toda quest Blood Brothers ate a parte da batalha contra os Vampiros. Com esse acesso voce so precisa matar o Arthei", 28948, 1, 200);
    addItem("Quest Access", "Barbarian Test access", "Usando este pergaminho voce recebe acesso ao Barbarian Test 3, pode viajar com Buddel, se tornar Cidadao de Svargrond e ter acesso as Arenas", 28909, 1, 150);
    addItem("Quest Access", "Blue Djinn", "Acesso completo ao Blue Djinn, voce pode ter os dois djinns no mesmo char. Level 40", 28161, 1, 250);
    addItem("Quest Access", "Green Djinn", "Acesso completo ao Blue Djinn, voce pode ter os dois djinns no mesmo char. Level 40", 28162, 1, 250);
    addItem("Quest Access", "Ice Islands Full Access", "Usando este pergaminho voce recebe acesso a todas as quests das Ice Islands, ESTE ACESSO NAO INCLUI O ACESSO AO BARBARIAN TEST", 28910, 1, 350);
    addItem("Quest Access", "Postman and Rashid", "Acesso completo ao Postman e Rashid", 28163, 1, 500);
 
    addCategory("Tasks Upgrade", "Upgrades para o sistema de Task.", "image", "images/task.png")
    addItem("Tasks Upgrade", "Extra Task Slot", "Desbloqueia permanentemente um 3o slot de task ativa simultanea para este personagem. Isso nao da um item fisico.", 28921, 1, 250, extraTaskSlotCallback)
 
    addCategory("Training", "Dummy e Armas de Exercicio", "image", "images/training.png")
    addItem("Training", "Exercise Axe", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 27745, 1, 100, exerciseWeaponCallback)
    addItem("Training", "Exercise Bow", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 27747, 1, 100, exerciseWeaponCallback)
    addItem("Training", "Exercise Club", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 27746, 1, 100, exerciseWeaponCallback)
    addItem("Training", "Exercise My Project Dummy", "Use o pacote dentro da sua casa para criar o dummy", 28184, 1, 250, nil, 27750);
    addItem("Training", "Exercise Rod", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 27748, 1, 100, exerciseWeaponCallback)
    addItem("Training", "Exercise Shield", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 27760, 1, 100, exerciseWeaponCallback)
    addItem("Training", "Exercise Sword", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 27744, 1, 100, exerciseWeaponCallback)
    addItem("Training", "Exercise Wand", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 27749, 1, 100, exerciseWeaponCallback)
    addItem("Training", "Exercise Wraps", "Possui 14400 cargas e treina 0.5x em relacao ao treino normal", 28459, 1, 100, exerciseWeaponCallback)
end

local ExtendedEvent = CreatureEvent("GameStoreExtended")

function ExtendedEvent.onExtendedOpcode(player, opcode, buffer)
    if opcode == CODE_GAMESTORE then
        if not GAME_STORE then
            gameStoreInitialize()
            addEvent(refreshPlayersPoints, 10 * 1000)
        end

        local status, json_data = pcall(function()
            return json.decode(buffer)
        end)

        if not status then
            return
        end

        local action = json_data.action
        local data = json_data.data

        if not action or not data then
            return
        end

        if action == "fetch" then
            gameStoreFetch(player)
        elseif action == "purchase" then
            gameStorePurchase(player, data)
        elseif action == "gift" then
            gameStorePurchaseGift(player, data)
        elseif action == "transfer" then
            handleTransfer(player, data.targetName, data.amount)
        end
    end
end

local storeLocks = {}

local function lockStore(accountId)
    if storeLocks[accountId] then
        return false
    end

    storeLocks[accountId] = true
    return true
end

local function unlockStore(accountId)
    storeLocks[accountId] = nil
end

local function debitStorePoints(accountId, price)
    accountId = tonumber(accountId)
    price = math.floor(tonumber(price) or 0)

    if not accountId or accountId <= 0 or price <= 0 then
        return false
    end

    local currentPoints = 0
    local resultId = db.storeQuery("SELECT `premium_points` FROM `accounts` WHERE `id` = " .. accountId .. " LIMIT 1")

    if resultId ~= false then
        currentPoints = result.getDataInt(resultId, "premium_points")
        result.free(resultId)
    end

    if currentPoints < price then
        return false
    end

    return syncAccountRemovePremiumPoints(accountId, price)
end

local function refundStorePoints(accountId, price)
    accountId = tonumber(accountId)
    price = math.floor(tonumber(price) or 0)

    if not accountId or accountId <= 0 or price <= 0 then
        return false
    end

    return syncAccountAddPremiumPoints(accountId, price)
end

function getTodayNumber()
    return tonumber(os.date("%Y%m%d"))
end

function getPlayerDailyBoostUses(player, dayStorage, usesStorage)
    if not player or not dayStorage or not usesStorage then
        return 0
    end

    local today = getTodayNumber()
    local storedDay = tonumber(player:getStorageValue(dayStorage)) or -1

    if storedDay ~= today then
        player:setStorageValue(dayStorage, today)
        player:setStorageValue(usesStorage, 0)
        return 0
    end

    local uses = tonumber(player:getStorageValue(usesStorage)) or 0

    if uses < 0 then
        uses = 0
    end

    return uses
end

function getDirectBoostPrice(player, offer)
    if not offer or not offer.data then
        return offer and offer.price or 0
    end

    local uses = getPlayerDailyBoostUses(player, offer.data.dayStorage, offer.data.usesStorage)
    uses = tonumber(uses) or 0

    if uses >= DAILY_BOOST_MAX_USES then
        return nil
    end

    return DAILY_BOOST_PRICES[uses] or offer.price or 0
end

function handleTransfer(player, targetName, amount)
    local aid = player:getAccountId()

    if not lockStore(aid) then
        return errorMsg(player, "Please wait, your previous store action is still being processed.")
    end

    local ok = pcall(function()
        if not targetName or targetName == "" then
            return errorMsg(player, "Please specify a valid target name.")
        end

        amount = tonumber(amount)

        if not amount or amount <= 0 then
            return errorMsg(player, "The transfer amount must be greater than 0.")
        end

        amount = math.floor(amount)

        local resultId = db.storeQuery("SELECT account_id FROM players WHERE name = " .. db.escapeString(targetName))
        if not resultId then
            return errorMsg(player, "Target player does not exist.")
        end

        local targetAccountId = result.getDataInt(resultId, "account_id")
        result.free(resultId)

        if targetAccountId == aid then
            return errorMsg(player, "You cannot transfer points to yourself.")
        end

        if not debitStorePoints(aid, amount) then
            return errorMsg(player, "You do not have enough points to complete this transfer.")
        end

        local recipientQuery = syncAccountAddPremiumPoints(targetAccountId, amount)

        if not recipientQuery then
            refundStorePoints(aid, amount)
            return errorMsg(player, "Failed to add points to recipient.")
        end

        gameStoreUpdatePoints(player)
        infoMsg(player, "You have successfully transferred " .. amount .. " points to " .. targetName .. "!")

        local targetPlayer = Player(targetName)
        if targetPlayer then
            gameStoreUpdatePoints(targetPlayer)
            infoMsg(targetPlayer, player:getName() .. " has transferred " .. amount .. " points to you!")
        end
    end)

    unlockStore(aid)

    if not ok then
        return errorMsg(player, "Store error. Contact admin.")
    end
end

function buildGameStoreOfferData(player, offer)
    local price = tonumber(offer.price) or 0

    if offer.dynamicPrice then
        local dynamicPrice = getDirectBoostPrice(player, offer)

        if dynamicPrice then
            price = tonumber(dynamicPrice) or 0
        else
            price = 0
        end
    end

    local data = {
        type = offer.type,
        title = offer.title,
        description = offer.description,
        price = price
    }

    if offer.count then
        data.count = offer.count
    end

    if offer.clientId then
        data.clientId = offer.clientId
    end

    if offer.clientId2 then
        data.clientId2 = offer.clientId2
    end

    if offer.previewOffsetY then
        data.previewOffsetY = offer.previewOffsetY
    end

    if offer.shaderName then
        data.shaderName = offer.shaderName
    end

    if offer.limitKey and offer.saleLimit then
        local sold = getLimitedOfferSold(offer.limitKey)
        data.limitKey = offer.limitKey
        data.saleLimit = offer.saleLimit
        data.sold = sold
        data.remaining = math.max(offer.saleLimit - sold, 0)
    end

    if offer.dynamicPrice then
        local uses = 0

        if offer.data and offer.data.dayStorage and offer.data.usesStorage then
            uses = getPlayerDailyBoostUses(player, offer.data.dayStorage, offer.data.usesStorage)
        end

        uses = tonumber(uses) or 0

        data.dynamicPrice = true
        data.usedToday = uses
        data.maxDailyUses = DAILY_BOOST_MAX_USES

        if uses >= DAILY_BOOST_MAX_USES then
            data.sold = DAILY_BOOST_MAX_USES
            data.saleLimit = DAILY_BOOST_MAX_USES
            data.remaining = 0
        end
    end

    if offer.endTime then
        data.endTime = offer.endTime
    end

    if player:getSex() == PLAYERSEX_MALE then
        if offer.outfitMale then
            data.outfit = offer.outfitMale
        end
    else
        if offer.outfitFemale then
            data.outfit = offer.outfitFemale
        end
    end

    if offer.data then
        data.data = offer.data
    end

    return data
end

function gameStoreFetch(player)
    local categories = {}

    for _, category in ipairs(GAME_STORE.categories) do
        if not category.hidden then
            table.insert(categories, {
                title = category.title,
                description = category.description,
                iconType = category.iconType,
                iconData = category.iconData
            })
        end
    end

    player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
        action = "fetchBase",
        data = {
            categories = categories,
            url = DONATION_URL,
            serverTime = os.time()
        }
    }))

    for category, offersTable in pairs(GAME_STORE.offers) do
        local chunkSize = 20
        local totalOffers = #offersTable

        player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
            action = "clearOffers",
            data = {
                category = category
            }
        }))

        for i = 1, totalOffers, chunkSize do
            local offers = {}

            for j = i, math.min(i + chunkSize - 1, totalOffers) do
                local ok, offerData = pcall(buildGameStoreOfferData, player, offersTable[j])
                if ok and offerData then
                    table.insert(offers, offerData)
                end
            end

            player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
                action = "fetchOffers",
                data = {
                    category = category,
                    offers = offers
                }
            }))
        end
    end

    gameStoreUpdatePoints(player)
    gameStoreUpdateHistory(player)
end

function gameStoreRefreshCategory(playerId, category)
    local player = Player(playerId)
    if not player then
        return
    end

    local offersTable = GAME_STORE.offers[category]
    if not offersTable then
        return
    end

    player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
        action = "clearOffers",
        data = {
            category = category
        }
    }))

    local offers = {}

    for i = 1, #offersTable do
        local ok, offerData = pcall(buildGameStoreOfferData, player, offersTable[i])
        if ok and offerData then
            table.insert(offers, offerData)
        end
    end

    player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
        action = "fetchOffers",
        data = {
            category = category,
            offers = offers
        }
    }))
end

function gameStoreUpdatePoints(player)
    if type(player) == "number" then
        player = Player(player)
    end

    if not player then
        return
    end

    player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
        action = "points",
        data = getPoints(player)
    }))
end

function gameStoreUpdateHistory(player)
    if type(player) == "number" then
        player = Player(player)
    end

    if not player then
        return
    end

    local history = {}
    local resultId = db.storeQuery("SELECT * FROM shop_history WHERE account = " .. player:getAccountId() .. " order by id DESC")

    if resultId ~= false then
        repeat
            local desc = "Bought " .. result.getDataString(resultId, "title")
            local count = result.getDataInt(resultId, "count")

            if count > 0 then
                desc = desc .. " (x" .. count .. ")"
            end

            local target = result.getDataString(resultId, "target")

            if target ~= "" then
                desc = desc .. " on " .. result.getDataString(resultId, "date") .. " for " .. target .. " for " .. result.getDataInt(resultId, "price") .. " points."
            else
                desc = desc .. " on " .. result.getDataString(resultId, "date") .. " for " .. result.getDataInt(resultId, "price") .. " points."
            end

            table.insert(history, desc)
        until not result.next(resultId)

        result.free(resultId)
    end

    player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
        action = "history",
        data = history
    }))
end

function gameStorePurchase(player, offer)
    local aid = player:getAccountId()

    if not lockStore(aid) then
        return errorMsg(player, "Please wait, your previous purchase is still being processed.")
    end

    local ok = pcall(function()
        local offers = GAME_STORE.offers[offer.category]
        if not offers then
            return errorMsg(player, "Something went wrong, try again or contact server admin [#1]!")
        end

        for i = 1, #offers do
            local serverOffer = offers[i]

            if serverOffer.title == offer.title then
                local validOffer = true

                if not serverOffer.dynamicPrice and tonumber(serverOffer.price) ~= tonumber(offer.price) then
                    validOffer = false
                end

                if validOffer then
                    local callback = serverOffer.callback

                    if not callback then
                        return errorMsg(player, "Something went wrong, try again or contact server admin [#2]!")
                    end

                    local price = serverOffer.price

                    if serverOffer.dynamicPrice then
                        price = getDirectBoostPrice(player, serverOffer)

                        if not price then
                            addEvent(gameStoreRefreshCategory, 100, player:getId(), offer.category)
                            return errorMsg(player, "You already used the maximum amount of this boost today.")
                        end

                        if tonumber(offer.price) ~= tonumber(price) then
                            addEvent(gameStoreRefreshCategory, 100, player:getId(), offer.category)
                            return errorMsg(player, "The price of this offer has changed. Please try again.")
                        end
                    end

                    price = math.floor(tonumber(price) or 0)

                    if price <= 0 then
                        return errorMsg(player, "This offer is not available.")
                    end

                    if not debitStorePoints(aid, price) then
                        gameStoreUpdatePoints(player)
                        return errorMsg(player, "You don't have enough points!")
                    end

                    local status, message = callback(player, serverOffer, offer)
                    if status ~= true then
                        refundStorePoints(aid, price)
                        return errorMsg(player, message or status or "Something went wrong, try again or contact server admin [#3]!")
                    end

                    local escapeTitle = db.escapeString(serverOffer.title)
                    local escapePrice = db.escapeString(price)
                    local escapeCount = serverOffer.count and db.escapeString(serverOffer.count) or 0

                    db.asyncQuery(
                        "INSERT INTO shop_history VALUES (NULL, '" ..
                            aid .. "', '" .. player:getGuid() .. "', NOW(), " ..
                            escapeTitle .. ", " .. escapePrice .. ", " .. escapeCount .. ", NULL)"
                    )

                    addEvent(gameStoreUpdateHistory, 1000, player:getId())
                    addEvent(gameStoreUpdatePoints, 1000, player:getId())
                    addEvent(gameStoreRefreshCategory, 500, player:getId(), offer.category)

                    return infoMsg(player, "You've bought " .. serverOffer.title .. "!", true)
                end
            end
        end

        return errorMsg(player, "Something went wrong, try again or contact server admin [#4]!")
    end)

    unlockStore(aid)

    if not ok then
        return errorMsg(player, "Store error. Contact admin.")
    end
end

function gameStorePurchaseGift(player, offer)
    local aid = player:getAccountId()

    if not lockStore(aid) then
        return errorMsg(player, "Please wait, your previous purchase is still being processed.")
    end

    local ok = pcall(function()
        local offers = GAME_STORE.offers[offer.category]
        if not offers then
            return errorMsg(player, "Something went wrong, try again or contact server admin [#1]!")
        end

        if not offer.target then
            return errorMsg(player, "Target player not found!")
        end

        for i = 1, #offers do
            local serverOffer = offers[i]

            if serverOffer.title == offer.title then
                if serverOffer.dynamicPrice then
                    return errorMsg(player, "This offer cannot be gifted.")
                end

                local validOffer = true

                if tonumber(serverOffer.price) ~= tonumber(offer.price) then
                    validOffer = false
                end

                if validOffer then
                    local callback = serverOffer.callback

                    if not callback then
                        return errorMsg(player, "Something went wrong, try again or contact server admin [#2]!")
                    end

                    if serverOffer.title == "Name Change" or serverOffer.title == "Sex Change"
                        or callback == nameChangeCallback or callback == sexChangeCallback then
                        return errorMsg(player, "This offer cannot be gifted.")
                    end

                    local targetPlayer = Player(offer.target)
                    if not targetPlayer then
                        return errorMsg(player, "Target player not found!")
                    end

                    local price = math.floor(tonumber(serverOffer.price) or 0)

                    if price <= 0 then
                        return errorMsg(player, "This offer is not available.")
                    end

                    if not debitStorePoints(aid, price) then
                        return errorMsg(player, "You don't have enough points!")
                    end

                    local status, message = callback(targetPlayer, serverOffer, offer)
                    if status ~= true then
                        refundStorePoints(aid, price)
                        return errorMsg(player, message or status or "Something went wrong, try again or contact server admin [#3]!")
                    end

                    local escapeTitle = db.escapeString(serverOffer.title)
                    local escapePrice = db.escapeString(price)
                    local escapeCount = serverOffer.count and db.escapeString(serverOffer.count) or 0
                    local escapeTarget = db.escapeString(targetPlayer:getName())

                    db.asyncQuery(
                        "INSERT INTO shop_history VALUES (NULL, '" ..
                            aid .. "', '" .. player:getGuid() .. "', NOW(), " ..
                            escapeTitle .. ", " .. escapePrice .. ", " .. escapeCount .. ", " .. escapeTarget .. ")"
                    )

                    addEvent(gameStoreUpdateHistory, 1000, player:getId())
                    addEvent(gameStoreUpdatePoints, 1000, player:getId())
                    addEvent(gameStoreRefreshCategory, 500, player:getId(), offer.category)
                    addEvent(gameStoreRefreshCategory, 500, targetPlayer:getId(), offer.category)

                    return infoMsg(player, "You've bought " .. serverOffer.title .. " for " .. targetPlayer:getName() .. "!", true)
                end
            end
        end

        return errorMsg(player, "Something went wrong, try again or contact server admin [#4]!")
    end)

    unlockStore(aid)

    if not ok then
        return errorMsg(player, "Store error. Contact admin.")
    end
end

function getPoints(player)
    local points = 0
    local resultId = db.storeQuery("SELECT premium_points FROM accounts WHERE id = " .. player:getAccountId())

    if resultId ~= false then
        points = result.getDataInt(resultId, "premium_points")
        result.free(resultId)
    end

    return points
end

function errorMsg(player, msg)
    player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
        action = "msg",
        data = {
            type = "error",
            msg = msg
        }
    }))
end

function infoMsg(player, msg, close)
    if not close then
        close = false
    end

    player:sendExtendedOpcode(CODE_GAMESTORE, json.encode({
        action = "msg",
        data = {
            type = "info",
            msg = msg,
            close = close
        }
    }))
end

function addCategory(title, description, iconType, iconData, hidden)
    if iconType == "item" then
        iconData = ItemType(iconData):getClientId()
    elseif iconType == "image" then
        iconData = iconData
    end

    table.insert(GAME_STORE.categories, {
        title = title,
        description = description,
        iconType = iconType,
        iconData = iconData,
        hidden = hidden == true
    })
end

function addItem(category, title, description, itemId, count, price, callback, displayItemId, displayItemId2, previewOffsetY)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        callback = defaultItemCallback
    end

    table.insert(GAME_STORE.offers[category], {
        type = "item",
        title = title,
        description = description,
        itemId = itemId,
        count = count,
        price = price,
        clientId = ItemType(displayItemId or itemId):getClientId(),
        clientId2 = displayItemId2 and ItemType(displayItemId2):getClientId() or nil,
        previewOffsetY = previewOffsetY or 0,
        callback = callback
    })
end

function addDirectBoost(category, title, description, displayItemId, boostStorage, dayStorage, usesStorage)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    table.insert(GAME_STORE.offers[category], {
        type = "item",
        title = title,
        description = description,
        itemId = displayItemId,
        count = 1,
        price = DAILY_BOOST_PRICES[0],
        dynamicPrice = true,
        clientId = ItemType(displayItemId):getClientId(),
        callback = directBoostCallback,
        data = {
            boostStorage = boostStorage,
            dayStorage = dayStorage,
            usesStorage = usesStorage,
            duration = DAILY_BOOST_DURATION
        }
    })
end

function addTimedItem(category, title, description, itemId, count, price, endTime, callback, displayItemId)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        callback = defaultItemCallback
    end

    table.insert(GAME_STORE.offers[category], {
        type = "item",
        title = title,
        description = description,
        itemId = itemId,
        count = count,
        price = price,
        endTime = endTime,
        clientId = ItemType(displayItemId or itemId):getClientId(),
        callback = callback
    })
end

function addLimitedItem(category, title, description, itemId, count, price, limitKey, saleLimit, endTime, displayItemId)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    db.query(
        "INSERT INTO shop_limited_sales (offer_key, sold, sale_limit) VALUES (" ..
        db.escapeString(limitKey) .. ", 0, " .. saleLimit .. ") " ..
        "ON DUPLICATE KEY UPDATE sale_limit = " .. saleLimit
    )

    table.insert(GAME_STORE.offers[category], {
        type = "item",
        title = title,
        description = description,
        itemId = itemId,
        count = count,
        price = price,
        limitKey = limitKey,
        saleLimit = saleLimit,
        endTime = endTime,
        clientId = ItemType(displayItemId or itemId):getClientId(),
        callback = limitedItemCallback
    })
end

function getLimitedOfferSold(limitKey)
    local sold = 0
    local resultId = db.storeQuery("SELECT sold FROM shop_limited_sales WHERE offer_key = " .. db.escapeString(limitKey))

    if resultId ~= false then
        sold = result.getDataInt(resultId, "sold")
        result.free(resultId)
    end

    return sold
end

function getLimitedOfferRemaining(limitKey, saleLimit)
    local sold = getLimitedOfferSold(limitKey)
    local remaining = saleLimit - sold

    if remaining < 0 then
        remaining = 0
    end

    return remaining
end

function getLastAffectedRows()
    local affected = 0
    local resultId = db.storeQuery("SELECT ROW_COUNT() AS affected")

    if resultId ~= false then
        affected = result.getDataInt(resultId, "affected")
        result.free(resultId)
    end

    return affected
end

function limitedItemCallback(player, offer)
    if not offer.limitKey or not offer.saleLimit then
        return false, "Limited offer is misconfigured."
    end

    local remaining = getLimitedOfferRemaining(offer.limitKey, offer.saleLimit)
    if remaining <= 0 then
        return false, "This limited offer is sold out."
    end

    local weight = ItemType(offer.itemId):getWeight(offer.count)
    if player:getFreeCapacity() < weight then
        return false, "This item is too heavy for you!"
    end

    local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
    if not backpack then
        return false, "You don't have enough space in backpack."
    end

    local slots = backpack:getEmptySlots(true)
    if slots <= 0 then
        return false, "You don't have enough space in backpack."
    end

    local reserveQuery = db.query(
        "UPDATE shop_limited_sales SET sold = sold + 1 WHERE offer_key = " ..
        db.escapeString(offer.limitKey) ..
        " AND sold < sale_limit"
    )

    if not reserveQuery then
        return false, "This limited offer is sold out."
    end

    local affected = getLastAffectedRows()
    if affected <= 0 then
        return false, "This limited offer is sold out."
    end

    local item = player:addItem(offer.itemId, offer.count, false)
    if item then
        return true
    end

    db.query(
        "UPDATE shop_limited_sales SET sold = GREATEST(sold - 1, 0) WHERE offer_key = " ..
        db.escapeString(offer.limitKey)
    )

    return false, "Something went wrong, item couldn't be added."
end

function addOutfit(category, title, description, outfitMale, outfitFemale, price, callback)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        callback = defaultOutfitCallback
    end

    table.insert(GAME_STORE.offers[category], {
        type = "outfit",
        title = title,
        description = description,
        outfitMale = outfitMale,
        outfitFemale = outfitFemale,
        price = price,
        callback = callback
    })
end

function addMount(category, title, description, mountId, clientId, price, callback)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        callback = defaultMountCallback
    end

    table.insert(GAME_STORE.offers[category], {
        type = "mount",
        title = title,
        description = description,
        mount = mountId,
        clientId = clientId,
        price = price,
        callback = callback
    })
end

function addWing(category, title, description, wingId, clientId, price, callback)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        callback = defaultWingsCallback
    end

    table.insert(GAME_STORE.offers[category], {
        type = "wing",
        title = title,
        description = description,
        wing = wingId,
        clientId = clientId,
        price = price,
        callback = callback
    })
end

function addAura(category, title, description, auraId, clientId, price, callback)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        callback = defaultAurasCallback
    end

    table.insert(GAME_STORE.offers[category], {
        type = "aura",
        title = title,
        description = description,
        aura = auraId,
        clientId = clientId,
        price = price,
        callback = callback
    })
end

function addShader(category, title, description, shaderId, shaderName, price, callback)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        callback = defaultShadersCallback
    end

    table.insert(GAME_STORE.offers[category], {
        type = "shader",
        title = title,
        description = description,
        shader = shaderId,
        shaderName = shaderName,
        price = price,
        callback = callback
    })
end

function addCustom(category, type, title, description, data, count, price, callback)
    if not GAME_STORE.offers[category] then
        GAME_STORE.offers[category] = {}
    end

    if not callback then
        error("[Game Store] addCustom " .. title .. " without callback")
        return
    end

    table.insert(GAME_STORE.offers[category], {
        type = type,
        title = title,
        description = description,
        data = data,
        price = price,
        count = count,
        callback = callback
    })
end

function exerciseWeaponCallback(player, offer)
    local charges = 14400
    local item = Game.createItem(offer.itemId, 1)

    if not item then
        return false, "Something went wrong, item couldn't be created."
    end

    item:setAttribute(ITEM_ATTRIBUTE_CHARGES, charges)

    local result = player:addItemEx(item, true)
    if result ~= RETURNVALUE_NOERROR then
        item:remove()
        return false, "You don't have enough space in backpack."
    end

    return true
end

function directBoostCallback(player, offer)
    if not offer or not offer.data then
        return false, "Boost offer is misconfigured."
    end

    local uses = getPlayerDailyBoostUses(player, offer.data.dayStorage, offer.data.usesStorage)
    uses = tonumber(uses) or 0

    if uses >= DAILY_BOOST_MAX_USES then
        return false, "You already used the maximum amount of this boost today."
    end

    local now = os.time()
    local currentEnd = tonumber(player:getStorageValue(offer.data.boostStorage)) or -1

    if currentEnd < now then
        currentEnd = now
    end

    local duration = tonumber(offer.data.duration) or DAILY_BOOST_DURATION
    local newEnd = currentEnd + duration

    player:setStorageValue(offer.data.boostStorage, newEnd)
    player:setStorageValue(offer.data.usesStorage, uses + 1)

    return true
end

function battlepassPremiumCallback(player, offer)
	if player:hasBattlepassPremium() then
		return false, "You already have Premium Battlepass."
	end

	local accountId = player:getAccountId()
	syncAccountAddPremiumPoints(accountId, offer.price)

	player:buyBattlepassPremium()

	if not player:hasBattlepassPremium() then
		return false, "You do not have enough Premium Points to buy the Premium Battlepass."
	end

	return true
end

-- Slot extra de tasks: nao entrega item fisico, apenas seta a storage
-- que faz Player:getActiveTasksLimit() (em tasks.lua) retornar 3 em vez de 2.
function nameChangeCallback(player, offer, extra)
    if not player then
        return false, "Player not found."
    end

    local tile = Tile(player:getPosition())
    if not tile or not tile:hasFlag(TILESTATE_PROTECTIONZONE) then
        return false, "You can change name only in Protection Zone."
    end

    if player:isPzLocked() then
        return false, "You cannot change name while PZ locked."
    end

    local newName = extra and extra.newName
    if not newName or newName == "" then
        return false, "You must enter a name."
    end

    local check = Game.canChangeToName(newName)
    if not check.ability then
        return false, check.reason or "This name cannot be used."
    end

    local oldName = player:getName()
    local guid = player:getGuid()

    db.query("INSERT INTO `player_name_history` (`player_id`, `old_name`, `new_name`, `changed_at`) VALUES (" ..
        guid .. ", " .. db.escapeString(oldName) .. ", " .. db.escapeString(newName) .. ", " .. os.time() .. ")")
    db.query("UPDATE `players` SET `name` = " .. db.escapeString(newName) .. " WHERE `id` = " .. guid)

    player:save()
    addEvent(function(playerId)
        local p = Player(playerId)
        if p then
            p:remove()
        end
    end, 100, player:getId())

    return true
end

function loadOutfitSexMap()
    OUTFIT_SEX_MAP = {
        byLook = {},
        pairs = {}
    }

    local file = io.open("data/XML/outfits.xml", "r")
    if not file then
        print("[GameStore] Failed to open data/XML/outfits.xml for sex change map.")
        return
    end

    local xml = file:read("*a")
    file:close()

    local byName = {}

    for tag in xml:gmatch("<outfit%s+([^>]+)/?>") do
        local typ = tonumber(tag:match('type%s*=%s*"(%d+)"'))
        local lookType = tonumber(tag:match('looktype%s*=%s*"(%d+)"'))
        local name = tag:match('name%s*=%s*"([^"]+)"')
        local enabled = tag:match('enabled%s*=%s*"([^"]+)"')

        if enabled and enabled:lower() == "no" then
            lookType = nil
        end

        if typ and lookType and name then
            local entry = byName[name]
            if not entry then
                entry = {}
                byName[name] = entry
            end
            entry[typ] = lookType
        end
    end

    for _, entry in pairs(byName) do
        local femaleLook = entry[PLAYERSEX_FEMALE]
        local maleLook = entry[PLAYERSEX_MALE]
        if femaleLook and maleLook then
            table.insert(OUTFIT_SEX_MAP.pairs, { female = femaleLook, male = maleLook })
            OUTFIT_SEX_MAP.byLook[femaleLook] = maleLook
            OUTFIT_SEX_MAP.byLook[maleLook] = femaleLook
        end
    end
end

local MAGE_MALE = 130
local MAGE_FEMALE = 138
local SUMMONER_MALE = 133
local SUMMONER_FEMALE = 141

local function getOwnedOutfitAddons(player, lookType)
    local addons = 0
    if player:hasOutfit(lookType, 1) then
        addons = addons + 1
    end
    if player:hasOutfit(lookType, 2) then
        addons = addons + 2
    end
    return addons
end

local function getMageSummonerTargetLook(fromLook, defaultToLook, addons)
    if addons <= 0 then
        return defaultToLook
    end

    if fromLook == MAGE_MALE then
        return SUMMONER_FEMALE
    elseif fromLook == SUMMONER_FEMALE then
        return MAGE_MALE
    elseif fromLook == SUMMONER_MALE then
        return MAGE_FEMALE
    elseif fromLook == MAGE_FEMALE then
        return SUMMONER_MALE
    end

    return defaultToLook
end

function sexChangeCallback(player, offer)
    if not player then
        return false, "Player not found."
    end

    local tile = Tile(player:getPosition())
    if not tile or not tile:hasFlag(TILESTATE_PROTECTIONZONE) then
        return false, "You can change sex only in Protection Zone."
    end

    if player:isPzLocked() then
        return false, "You cannot change sex while PZ locked."
    end

    if not OUTFIT_SEX_MAP then
        loadOutfitSexMap()
    end

    local currentSex = player:getSex()
    local targetSex = currentSex == PLAYERSEX_FEMALE and PLAYERSEX_MALE or PLAYERSEX_FEMALE
    local currentOutfit = player:getOutfit()

    for i = 1, #OUTFIT_SEX_MAP.pairs do
        local pair = OUTFIT_SEX_MAP.pairs[i]
        local fromLook = currentSex == PLAYERSEX_FEMALE and pair.female or pair.male
        local toLook = currentSex == PLAYERSEX_FEMALE and pair.male or pair.female

        local addons = getOwnedOutfitAddons(player, fromLook)
        local ownsBase = player:hasOutfit(fromLook)
        local targetLook = getMageSummonerTargetLook(fromLook, toLook, addons)

        if ownsBase or addons > 0 then
            player:addOutfit(targetLook)
            if addons > 0 then
                player:addOutfitAddon(targetLook, addons)
            end
        end
    end

    local mappedLook = getMageSummonerTargetLook(
        currentOutfit.lookType,
        OUTFIT_SEX_MAP.byLook[currentOutfit.lookType],
        currentOutfit.lookAddons or 0
    )
    local newOutfit = {
        lookType = mappedLook or (targetSex == PLAYERSEX_FEMALE and 136 or 128),
        lookHead = currentOutfit.lookHead or 0,
        lookBody = currentOutfit.lookBody or 0,
        lookLegs = currentOutfit.lookLegs or 0,
        lookFeet = currentOutfit.lookFeet or 0,
        lookAddons = currentOutfit.lookAddons or 0
    }

    player:setSex(targetSex)
    player:setOutfit(newOutfit)
    player:save()
    return true
end

function extraTaskSlotCallback(player, offer)
    if player:hasExtraTaskSlot() then
        return false, "You already own the extra task slot."
    end

    local success, message = player:buyExtraTaskSlot()

    if not success then
        return false, message or "Something went wrong, try again or contact server admin."
    end

    return true
end

-- Backpack Organizer System: nao entrega item fisico, apenas seta a storage
-- que libera a janela do Backpack Organizer (Ctrl+click numa backpack).
function backpackOrganizerAccessCallback(player, offer)
    if player:getStorageValue(63781) >= 1 then
        return false, "You already own the Backpack Organizer System."
    end

    player:setStorageValue(63781, 1)
    return true
end

function defaultItemCallback(player, offer)
    local weight = ItemType(offer.itemId):getWeight(offer.count)
    if player:getFreeCapacity() < weight then
        return false, "This item is too heavy for you!"
    end

    local item = player:getSlotItem(CONST_SLOT_BACKPACK)
    if not item then
        return false, "You don't have enough space in backpack."
    end

    local slots = item:getEmptySlots(true)
    if slots <= 0 then
        return false, "You don't have enough space in backpack."
    end

    if player:addItem(offer.itemId, offer.count, false) then
        return true
    end

    return false, "Something went wrong, item couldn't be added."
end

function defaultOutfitCallback(player, offer)
    if offer.outfitMale.addons > 0 then
        if player:hasOutfit(offer.outfitMale.type, offer.outfitMale.addons) then
            return false, "You already have this outfit."
        end
    else
        if player:hasOutfit(offer.outfitMale.type) then
            return false, "You already have this outfit."
        end
    end

    if offer.outfitFemale.addons > 0 then
        if player:hasOutfit(offer.outfitFemale.type, offer.outfitFemale.addons) then
            return false, "You already have this outfit."
        end
    else
        if player:hasOutfit(offer.outfitFemale.type) then
            return false, "You already have this outfit."
        end
    end

    if offer.outfitMale.addons > 0 then
        player:addOutfitAddon(offer.outfitMale.type, offer.outfitMale.addons)
    else
        player:addOutfit(offer.outfitMale.type)
    end

    if offer.outfitFemale.addons > 0 then
        player:addOutfitAddon(offer.outfitFemale.type, offer.outfitFemale.addons)
    else
        player:addOutfit(offer.outfitFemale.type)
    end

    return true
end

function defaultMountCallback(player, offer)
    if player:hasMount(offer.mount) then
        return false, "You already have this mount."
    end

    player:addMount(offer.mount)
    return true
end

function defaultWingsCallback(player, offer)
    if player:hasWing(offer.wing) then
        return false, "You already have this wing."
    end

    player:addWings(offer.wing)
    return true
end

function defaultAurasCallback(player, offer)
    if player:hasAura(offer.aura) then
        return false, "You already have this aura."
    end

    player:addAura(offer.aura)
    return true
end

function defaultShadersCallback(player, offer)
    if player:hasShader(offer.shaderName) then
        return false, "You already have this shader."
    end

    local success = player:addShader(offer.shaderName)
    if success then
        return true
    end

    return false, "Failed to add shader."
end

function withdrawCallback(player, offer)
    local points = getPoints(player)

    if points <= 0 then
        return false, "You don't have any premium points to withdraw!"
    end

    local itemCount = points
    local weight = ItemType(2160):getWeight(itemCount)

    if player:getFreeCapacity() < weight then
        return false, "This item is too heavy for you!"
    end

    local item = player:getSlotItem(CONST_SLOT_BACKPACK)
    if not item then
        return false, "You don't have enough space in backpack."
    end

    local slots = item:getEmptySlots(true)
    if slots <= 0 then
        return false, "You don't have enough space in backpack."
    end

    if player:addItem(2160, itemCount, false) then
        syncAccountSetPremiumPoints(player:getAccountId(), 0)
        return true
    end

    return false, "Something went wrong, items couldn't be added."
end

function refreshPlayersPoints()
    local ok, err = pcall(function()
        for _, p in ipairs(Game.getPlayers()) do
            if p:getIp() > 0 then
                gameStoreUpdatePoints(p)
            end
        end
    end)

    if not ok then
        print("[GameStore] refreshPlayersPoints error: " .. tostring(err))
    end

    addEvent(refreshPlayersPoints, 3 * 1000) -- reagendamento SEMPRE acontece, erro ou não
end

LoginEvent:type("login")
LoginEvent:register()
ExtendedEvent:type("extendedopcode")
ExtendedEvent:register()