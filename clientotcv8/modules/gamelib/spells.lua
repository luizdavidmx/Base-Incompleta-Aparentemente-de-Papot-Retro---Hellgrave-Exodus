SpelllistSettings = {
  ['Default'] = {
    iconFile = '/images/game/spells/defaultspells',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {
      'Animate Dead',
      'Berserk',
      'Cancel Invisibility',
      'Challenge',
      'Chameleon',
      'Conjure Arrow',
      'Conjure Bolt',
      'Divine Caldera',
      'Death Strike',
      'Conjure Explosive Arrow',
      'Conjure Poisoned Arrow',
      'Conjure Power Bolt',
      'Convince Creature',
      'Creature Illusion',
      'Cure Poison',
      'Cure Poison Rune',
      'Desintegrate',
      'Destroy Field',
      'Enchant Staff',
      'Energy Beam',
      'Energy Field',
      'Energy Strike',
      'Energy Wall',
      'Energy Wave',
      'Energybomb',
      'Explosion',
      'Find Person',
      'Fire Field',
      'Fire Wall',
      'Fire Wave',
      'Fireball',
      'Firebomb',
      'Flame Strike',
      'Food',
      'Great Energy Beam',
      'Great Fireball',
      'Great Light',
      'Haste',
      'Heal Friend',
      'Intense Healing',
      'Intense Healing Rune',
      'Invisibility',
      'Ice Wave',
      'Levitate',
      'Light',
      'Light Healing',
      'Light Magic Missile',
      'Magic Rope',
      'Magic Shield',
      'Magic Wall',
      'Mass Healing',
      'Paralyze',
      'Poison Bomb',
      'Poison Field',
      'Poison Storm',
      'Poison Wall',
      'Rage of the Skies',
      'Soulfire',
      'Strong Haste',
      'Sudden Death',
      'Summon Creature',
      'Ultimate Healing',
      'Ultimate Healing Rune',
      'Ultimate Light',
      'Wild Growth',

      'Swift Jab',
      'Double Jab',
      'Lesser Mystic Repulse',
      'Mystic Repulse',
      'Flurry of Blows',
      'Devastating Knockout',
      'Sweeping Takedown',
      'Mass Spirit Mend',
      'Focus Harmony',
      'Focus Serenity'
    }
  },

  ['MonkSwiftJab'] = {
    iconFile = '/images/monk/swift_jab',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Swift Jab'}
  },

  ['MonkDoubleJab'] = {
    iconFile = '/images/monk/double_jab',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Double Jab'}
  },

  ['MonkLesserMysticRepulse'] = {
    iconFile = '/images/monk/lesser_mystic_repulse',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Lesser Mystic Repulse'}
  },

  ['MonkMysticRepulse'] = {
    iconFile = '/images/monk/mystic_repulse',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Mystic Repulse'}
  },

  ['MonkFlurryOfBlows'] = {
    iconFile = '/images/monk/flurry_of_blows',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Flurry of Blows'}
  },

  ['MonkDevastatingKnockout'] = {
    iconFile = '/images/monk/devastating_knockout',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Devastating Knockout'}
  },

  ['MonkSweepingTakedown'] = {
    iconFile = '/images/monk/sweeping_takedown',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Sweeping Takedown'}
  },

  ['MonkMassSpiritMend'] = {
    iconFile = '/images/monk/mass_spirit_mend',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Mass Spirit Mend'}
  },

  ['MonkFocusHarmony'] = {
    iconFile = '/images/monk/focus_harmony',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Focus Harmony'}
  },

  ['MonkFocusSerenity'] = {
    iconFile = '/images/monk/focus_serenity',
    iconSize = {width = 32, height = 32},
    spellListWidth = 210,
    spellWindowWidth = 550,
    spellOrder = {'Focus Serenity'}
  }
}

SpellInfo = {
  ['Default'] = {
    ['Death Strike'] =             {id = 87,  words = 'exori mort',            exhaustion = 1800,  premium = true,  type = 'Instant', icon = 'deathstrike',            mana = 20,     level = 16, soul = 0, group = {[1] = 1800},               vocations = {1, 5}},
    ['Flame Strike'] =             {id = 89,  words = 'exori flam',            exhaustion = 1800,  premium = true,  type = 'Instant', icon = 'flamestrike',            mana = 20,     level = 14, soul = 0, group = {[1] = 1800},               vocations = {1, 2, 5, 6}},
    ['Energy Strike'] =            {id = 88,  words = 'exori vis',             exhaustion = 1800,  premium = true,  type = 'Instant', icon = 'energystrike',           mana = 20,     level = 12, soul = 0, group = {[1] = 1800},               vocations = {1, 2, 5, 6}},
    ['Whirlwind Throw'] =          {id = 107, words = 'exori hur',             exhaustion = 1800,  premium = true,  type = 'Instant', icon = 'whirlwindthrow',         mana = 40,     level = 28, soul = 0, group = {[1] = 1800},               vocations = {4, 8}},
    ['Fire Wave'] =                {id = 19,  words = 'exevo flam hur',        exhaustion = 1800,  premium = false, type = 'Instant', icon = 'firewave',               mana = 25,     level = 18, soul = 0, group = {[1] = 1800},               vocations = {1, 5}},
    ['Ethereal Spear'] =           {id = 111, words = 'exori con',             exhaustion = 1800,  premium = true,  type = 'Instant', icon = 'etherealspear',          mana = 25,     level = 23, soul = 0, group = {[1] = 1800},               vocations = {3, 7}},
    ['Energy Beam'] =              {id = 22,  words = 'exevo vis lux',         exhaustion = 1800,  premium = false, type = 'Instant', icon = 'energybeam',             mana = 40,     level = 23, soul = 0, group = {[1] = 1800},               vocations = {1, 5}},
    ['Great Energy Beam'] =        {id = 23,  words = 'exevo gran vis lux',    exhaustion = 1800,  premium = false, type = 'Instant', icon = 'greatenergybeam',        mana = 110,    level = 29, soul = 0, group = {[1] = 1800},               vocations = {1, 5}},
    --['Groundshaker'] =             {id = 106, words = 'exori mas',             exhaustion = 8000,  premium = true,  type = 'Instant', icon = 'groundshaker',           mana = 160,    level = 33, soul = 0, group = {[1] = 2000},               vocations = {4, 8}},
    ['Berserk'] =                  {id = 80,  words = 'exori',                 exhaustion = 1800,  premium = true,  type = 'Instant', icon = 'berserk',                 mana = '35%',  manaPercent = 35, level = 35, soul = 0, group = {[1] = 1800},               vocations = {4, 8}},
    -- ['Brutal Strike'] =            {id = 61,  words = 'exori ico',             exhaustion = 6000,  premium = true,  type = 'Instant', icon = 'brutalstrike',           mana = 30,     level = 16, soul = 0, group = {[1] = 2000},               vocations = {4, 8}},
    -- ['Front Sweep'] =              {id = 59,  words = 'exori min',             exhaustion = 6000,  premium = true,  type = 'Instant', icon = 'frontsweep',             mana = 200,    level = 70, soul = 0, group = {[1] = 2000},               vocations = {4, 8}},
    -- ['Lightning'] =                {id = 149, words = 'exori amp vis',         exhaustion = 8000,  premium = true,  type = 'Instant', icon = 'lightning',              mana = 60,     level = 55, soul = 0, group = {[1] = 2000, [4] = 8000},   vocations = {1, 5}},
    ['Energy Wave'] =              {id = 13,  words = 'exevo mort hur',         exhaustion = 1800,  premium = false, type = 'Instant', icon = 'energywave',             mana = 170,    level = 38, soul = 0, group = {[1] = 1800},               vocations = {1, 5}},
    ['Rage of the Skies'] =        {id = 119, words = 'exevo gran mas vis',    exhaustion = 1800, premium = true,  type = 'Instant', icon = 'rageoftheskies',         mana = 600,    level = 55, soul = 0, group = {[1] = 1800},               vocations = {1, 5}},
    --['Fierce Berserk'] =           {id = 105, words = 'exori gran',            exhaustion = 6000,  premium = true,  type = 'Instant', icon = 'fierceberserk',          mana = 340,    level = 90, soul = 0, group = {[1] = 2000},               vocations = {4, 8}},
    -- ['Hells Core'] =               {id = 24,  words = 'exevo gran mas flam',   exhaustion = 40000, premium = true,  type = 'Instant', icon = 'hellscore',              mana = 1100,   level = 60, soul = 0, group = {[1] = 4000},               vocations = {1, 5}},
    -- ['Holy Flash'] =               {id = 143, words = 'utori san',             exhaustion = 40000, premium = true,  type = 'Instant', icon = 'holyflash',              mana = 30,     level = 70, soul = 0, group = {[1] = 2000},               vocations = {3, 7}},
    -- ['Divine Missile'] =           {id = 122, words = 'exori san',             exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'divinemissile',          mana = 20,     level = 40, soul = 0, group = {[1] = 2000},               vocations = {3, 7}},
    ['Divine Caldera'] =           {id = 124, words = 'exevo mas san',         exhaustion = 1800,  premium = true,  type = 'Instant', icon = 'divinecaldera',          mana = 160,    level = 50, soul = 0, group = {[1] = 1800},               vocations = {3, 7}},
    -- ['Physical Strike'] =          {id = 148, words = 'exori moe ico',         exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'physicalstrike',         mana = 20,     level = 16, soul = 0, group = {[1] = 2000},               vocations = {2, 6}},
    -- ['Eternal Winter'] =           {id = 118, words = 'exevo gran mas frigo',  exhaustion = 40000, premium = true,  type = 'Instant', icon = 'eternalwinter',          mana = 1050,   level = 60, soul = 0, group = {[1] = 4000},               vocations = {2, 6}},
    -- ['Ice Strike'] =               {id = 112, words = 'exori frigo',           exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'icestrike',              mana = 20,     level = 15, soul = 0, group = {[1] = 2000},               vocations = {1, 5, 2, 6}},
    -- ['Strong Ice Strike'] =        {id = 152, words = 'exori gran frigo',      exhaustion = 8000,  premium = true,  type = 'Instant', icon = 'strongicestrike',        mana = 60,     level = 80, soul = 0, group = {[1] = 2000, [4] = 8000},   vocations = {2, 6}},
    -- ['Ultimate Ice Strike'] =      {id = 156, words = 'exori max frigo',       exhaustion = 30000, premium = true,  type = 'Instant', icon = 'ultimateicestrike',      mana = 100,    level = 100,soul = 0, group = {[1] = 4000},               vocations = {2, 6}},
    ['Ice Wave'] =                 {id = 121, words = 'exevo frigo hur',       exhaustion = 1800,  premium = false, type = 'Instant', icon = 'icewave',                mana = 25,     level = 18, soul = 0, group = {[1] = 1800},               vocations = {2, 6}},
    -- ['Strong Ice Wave'] =          {id = 43,  words = 'exevo gran frigo hur',  exhaustion = 8000,  premium = true,  type = 'Instant', icon = 'strongicewave',          mana = 170,    level = 40, soul = 0, group = {[1] = 2000},               vocations = {2, 6}},
    --['Envenom'] =                  {id = 142, words = 'utori pox',             exhaustion = 40000, premium = true,  type = 'Instant', icon = 'envenom',                mana = 30,     level = 50, soul = 0, group = {[1] = 2000},               vocations = {2, 6}},
    -- ['Terra Strike'] =             {id = 113, words = 'exori tera',            exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'terrastrike',            mana = 20,     level = 13, soul = 0, group = {[1] = 2000},               vocations = {1, 5, 2, 6}},
    -- ['Strong Terra Strike'] =      {id = 153, words = 'exori gran tera',       exhaustion = 8000,  premium = true,  type = 'Instant', icon = 'strongterrastrike',      mana = 60,     level = 70, soul = 0, group = {[1] = 2000, [4] = 8000},   vocations = {2, 6}},
    -- ['Ultimate Terra Strike'] =    {id = 157, words = 'exori max tera',        exhaustion = 30000, premium = true,  type = 'Instant', icon = 'ultimateterrastrike',    mana = 100,    level = 90, soul = 0, group = {[1] = 4000},               vocations = {2, 6}},
    -- ['Terra Wave'] =               {id = 120, words = 'exevo tera hur',        exhaustion = 4000,  premium = false, type = 'Instant', icon = 'terrawave',              mana = 210,    level = 38, soul = 0, group = {[1] = 2000},               vocations = {2, 6}},
    ['Poison Storm'] =          {id = 56,  words = 'exevo gran mas pox',   exhaustion = 1800, premium = true,  type = 'Instant', icon = 'wrathofnature',          mana = 600,    level = 55, soul = 0, group = {[1] = 1800},               vocations = {2, 6}},
    ['Light Healing'] =            {id = 1,   words = 'exura',                 exhaustion = 1000,  premium = false, type = 'Instant', icon = 'lighthealing',           mana = 20,     level = 9,  soul = 0, group = {[2] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}},
    -- ['Wound Cleansing'] =          {id = 123, words = 'exura ico',             exhaustion = 1000,  premium = false, type = 'Instant', icon = 'woundcleansing',         mana = 40,     level = 10, soul = 0, group = {[2] = 1000},               vocations = {4, 8}},
    -- ['Intense Wound Cleansing'] =  {id = 158, words = 'exura gran ico',        exhaustion = 600000,premium = true,  type = 'Instant', icon = 'intensewoundcleansing',  mana = 200,    level = 80, soul = 0, group = {[2] = 1000},               vocations = {4, 8}},
    -- ['Cure Bleeding'] =            {id = 144, words = 'exana kor',             exhaustion = 6000,  premium = true,  type = 'Instant', icon = 'curebleeding',           mana = 30,     level = 30, soul = 0, group = {[2] = 1000},               vocations = {4, 8}},
    -- ['Cure Electrification'] =     {id = 146, words = 'exana vis',             exhaustion = 6000,  premium = true,  type = 'Instant', icon = 'curseelectrification',   mana = 30,     level = 22, soul = 0, group = {[2] = 1000},               vocations = {2, 6}},
    ['Cure Poison'] =              {id = 29,  words = 'exana pox',             exhaustion = 1000,  premium = false, type = 'Instant', icon = 'curepoison',             mana = 30,     level = 10, soul = 0, group = {[2] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}},
    -- ['Cure Burning'] =             {id = 145, words = 'exana flam',            exhaustion = 6000,  premium = true,  type = 'Instant', icon = 'cureburning',            mana = 30,     level = 30, soul = 0, group = {[2] = 1000},               vocations = {2, 6}},
    -- ['Cure Curse'] =               {id = 147, words = 'exana mort',            exhaustion = 6000,  premium = true,  type = 'Instant', icon = 'curecurse',              mana = 40,     level = 80, soul = 0, group = {[2] = 1000},               vocations = {3, 7}},
    -- ['Recovery'] =                 {id = 159, words = 'utura',                 exhaustion = 60000, premium = true,  type = 'Instant', icon = 'recovery',               mana = 75,     level = 50, soul = 0, group = {[2] = 1000},               vocations = {4, 8, 3, 7}},
    -- ['Intense Recovery'] =         {id = 160, words = 'utura gran',            exhaustion = 60000, premium = true,  type = 'Instant', icon = 'intenserecovery',        mana = 165,    level = 100,soul = 0, group = {[2] = 1000},               vocations = {4, 8, 3, 7}},
    -- ['Salvation'] =                {id = 36,  words = 'exura gran san',        exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'salvation',              mana = 210,    level = 60, soul = 0, group = {[2] = 1000},               vocations = {3, 7}},
    ['Intense Healing'] =          {id = 2,   words = 'exura gran',            exhaustion = 1000,  premium = false, type = 'Instant', icon = 'intensehealing',         mana = 70,     level = 20, soul = 0, group = {[2] = 1000},               vocations = {1, 2, 3, 5, 6, 7, 9, 10}},
    ['Heal Friend'] =              {id = 84,  words = 'exura sio',             exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'healfriend',             mana = 140,    level = 18, soul = 0, group = {[2] = 1000},               vocations = {2, 6}, parameter = true},
    ['Ultimate Healing'] =         {id = 3,   words = 'exura vita',            exhaustion = 1000,  premium = false, type = 'Instant', icon = 'ultimatehealing',        mana = 160,    level = 30, soul = 0, group = {[2] = 1000},               vocations = {1, 2, 5, 6}},
    ['Mass Healing'] =             {id = 82,  words = 'exura gran mas res',    exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'masshealing',            mana = 150,    level = 36, soul = 0, group = {[2] = 1000},               vocations = {2, 6}},
    -- ['Divine Healing'] =           {id = 125, words = 'exura san',             exhaustion = 1000,  premium = false, type = 'Instant', icon = 'divinehealing',          mana = 160,    level = 35, soul = 0, group = {[2] = 1000},               vocations = {3, 7}},
    ['Light'] =                    {id = 10,  words = 'utevo lux',             exhaustion = 1000,  premium = false, type = 'Instant', icon = 'light',                  mana = 20,     level = 8,  soul = 0, group = {[3] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}},
    ['Find Person'] =              {id = 20,  words = 'exiva',                 exhaustion = 1000,  premium = false, type = 'Instant', icon = 'findperson',             mana = 20,     level = 8,  soul = 0, group = {[3] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, parameter = true},
    ['Magic Rope'] =               {id = 76,  words = 'exani tera',            exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'magicrope',              mana = 20,     level = 9,  soul = 0, group = {[3] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}},
    ['Levitate'] =                 {id = 81,  words = 'exani hur',             exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'levitate',               mana = 50,     level = 12, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, parameter = true},
    ['Great Light'] =              {id = 11,  words = 'utevo gran lux',        exhaustion = 1000,  premium = false, type = 'Instant', icon = 'greatlight',             mana = 60,     level = 13, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}},
    ['Magic Shield'] =             {id = 44,  words = 'utamo vita',            exhaustion = 1000,  premium = false, type = 'Instant', icon = 'magicshield',            mana = 50,     level = 14, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Haste'] =                    {id = 6,   words = 'utani hur',             exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'haste',                  mana = 60,     level = 14, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}},
    -- ['Charge'] =                   {id = 131, words = 'utani tempo hur',       exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'charge',                 mana = 100,    level = 25, soul = 0, group = {[3] = 2000},               vocations = {4, 8}},
    -- ['Swift Foot'] =               {id = 134, words = 'utamo tempo san',       exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'swiftfoot',              mana = 400,    level = 55, soul = 0, group = {[1] = 10000, [3] = 2000},  vocations = {3, 7}},
    ['Challenge'] =                {id = 93,  words = 'exeta res',             exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'challenge',              mana = 30,     level = 20, soul = 0, group = {[3] = 1000},               vocations = {8}},
    ['Strong Haste'] =             {id = 39,  words = 'utani gran hur',        exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'stronghaste',            mana = 100,    level = 20, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 5, 6, 9, 10}},
    ['Creature Illusion'] =        {id = 38,  words = 'utevo res ina',         exhaustion = 1000,  premium = false, type = 'Instant', icon = 'creatureillusion',       mana = 100,    level = 23, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 5, 6}, parameter = true},
    ['Ultimate Light'] =           {id = 75,  words = 'utevo vis lux',         exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'ultimatelight',          mana = 140,    level = 26, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Cancel Invisibility'] =      {id = 90,  words = 'exana ina',             exhaustion = 1000,  premium = true,  type = 'Instant', icon = 'cancelinvisibility',     mana = 200,    level = 26, soul = 0, group = {[3] = 1000},               vocations = {3, 7}},
    ['Invisibility'] =             {id = 45,  words = 'utana vid',             exhaustion = 1000,  premium = false, type = 'Instant', icon = 'invisible',              mana = 440,    level = 35, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    -- ['Sharpshooter'] =             {id = 135, words = 'utito tempo san',       exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'sharpshooter',           mana = 450,    level = 60, soul = 0, group = {[2] = 10000, [3] = 10000}, vocations = {3, 7}},
    -- ['Protector'] =                {id = 132, words = 'utamo tempo',           exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'protector',              mana = 200,    level = 55, soul = 0, group = {[1] = 10000, [3] = 2000},  vocations = {4, 8}},
    -- ['Blood Rage'] =               {id = 133, words = 'utito tempo',           exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'bloodrage',              mana = 290,    level = 60, soul = 0, group = {[3] = 2000},               vocations = {4, 8}},
    -- ['Train Party'] =              {id = 126, words = 'utito mas sio',         exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'trainparty',             mana = 'Var.', level = 32, soul = 0, group = {[3] = 2000},               vocations = {8}},
    -- ['Protect Party'] =            {id = 127, words = 'utamo mas sio',         exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'protectparty',           mana = 'Var.', level = 32, soul = 0, group = {[3] = 2000},               vocations = {7}},
    -- ['Heal Party'] =               {id = 128, words = 'utura mas sio',         exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'healparty',              mana = 'Var.', level = 32, soul = 0, group = {[3] = 2000},               vocations = {6}},
    -- ['Enchant Party'] =            {id = 129, words = 'utori mas sio',         exhaustion = 2000,  premium = true,  type = 'Instant', icon = 'enchantparty',           mana = 'Var.', level = 32, soul = 0, group = {[3] = 2000},               vocations = {5}},
    ['Summon Creature'] =          {id = 9,   words = 'utevo res',             exhaustion = 1000,  premium = false, type = 'Instant', icon = 'summoncreature',         mana = 'Var.', level = 25, soul = 0, group = {[3] = 1000},               vocations = {1, 2, 5, 6}, parameter = true},
    ['Conjure Arrow'] =            {id = 51,  words = 'exevo con',             exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'conjurearrow',           mana = 100,    level = 13, soul = 1, group = {[3] = 1000},               vocations = {3, 7}},
    ['Food'] =                     {id = 42,  words = 'exevo pan',             exhaustion = 1000,  premium = false, type = 'Instant', icon = 'food',                   mana = 120,    level = 14, soul = 1, group = {[3] = 1000},               vocations = {2, 6}},
    ['Conjure Poisoned Arrow'] =   {id = 48,  words = 'exevo con pox',         exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'poisonedarrow',          mana = 130,    level = 16, soul = 2, group = {[3] = 1000},               vocations = {3, 7}},
    ['Conjure Bolt'] =             {id = 79,  words = 'exevo con mort',        exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'conjurebolt',            mana = 140,    level = 17, soul = 2, group = {[3] = 1000},               vocations = {3, 7}},
    --['Conjure Sniper Arrow'] =     {id = 108, words = 'exevo con hur',         exhaustion = 2000,  premium = false, type = 'Conjure', icon = 'sniperarrow',            mana = 160,    level = 24, soul = 3, group = {[3] = 2000},               vocations = {3, 7}},
    ['Conjure Explosive Arrow'] =  {id = 49,  words = 'exevo con flam',        exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'explosivearrow',         mana = 290,    level = 25, soul = 3, group = {[3] = 1000},               vocations = {3, 7}},
    --['Conjure Piercing Bolt'] =    {id = 109, words = 'exevo con grav',        exhaustion = 2000,  premium = false, type = 'Conjure', icon = 'piercingbolt',           mana = 180,    level = 33, soul = 3, group = {[3] = 2000},               vocations = {3, 7}},
    ['Enchant Staff'] =            {id = 92,  words = 'exeta vis',             exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'enchantstaff',           mana = 80,     level = 41, soul = 0, group = {[3] = 1000},               vocations = {5}},
    --['Enchant Spear'] =            {id = 110, words = 'exeta con',             exhaustion = 2000,  premium = false, type = 'Conjure', icon = 'enchantspear',           mana = 350,    level = 45, soul = 3, group = {[3] = 2000},               vocations = {3, 7}},
    ['Conjure Power Bolt'] =       {id = 95,  words = 'exevo con vis',         exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'powerbolt',              mana = 800,    level = 59, soul = 3, group = {[3] = 1000},               vocations = {7}},
    ['Poison Field'] =             {id = 26,  words = 'adevo grav pox',        exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'poisonfield',            mana = 200,    level = 14, soul = 1, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Light Magic Missile'] =      {id = 7,   words = 'adori',                 exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'lightmagicmissile',      mana = 120,    level = 15, soul = 1, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Fire Field'] =               {id = 25,  words = 'adevo grav flam',       exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'firefield',              mana = 240,    level = 15, soul = 1, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Fireball'] =                 {id = 15,  words = 'adori flam',            exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'fireball',               mana = 460,    level = 27, soul = 3, group = {[3] = 1000},               vocations = {1, 5, 2, 6}},
    ['Energy Field'] =             {id = 27,  words = 'adevo grav vis',        exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'energyfield',            mana = 320,    level = 18, soul = 2, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Great Fireball'] =           {id = 16,  words = 'adori gran flam',       exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'greatfireball',          mana = 530,    level = 30, soul = 3, group = {[3] = 1000},               vocations = {1, 5, 2, 6}},
    ['Poison Bomb'] =              {id = 91,  words = 'adevo mas pox',         exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'poisonbomb',             mana = 520,    level = 25, soul = 2, group = {[3] = 1000},               vocations = {2, 6}},
    ['Firebomb'] =                 {id = 17,  words = 'adevo mas flam',        exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'firebomb',               mana = 600,    level = 27, soul = 3, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Soulfire'] =                 {id = 50,  words = 'adevo res flam',        exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'soulfire',               mana = 600,    level = 27, soul = 3, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Poison Wall'] =              {id = 32,  words = 'adevo mas grav pox',    exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'poisonwall',             mana = 640,    level = 29, soul = 3, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Explosion'] =                {id = 18,  words = 'adevo mas hur',         exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'explosion',              mana = 570,    level = 31, soul = 3, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Fire Wall'] =                {id = 28,  words = 'adevo mas grav flam',   exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'firewall',               mana = 780,    level = 33, soul = 3, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Energybomb'] =               {id = 55,  words = 'adevo mas vis',         exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'energybomb',             mana = 880,    level = 37, soul = 5, group = {[3] = 1000},               vocations = {1, 5}},
    ['Energy Wall'] =              {id = 33,  words = 'adevo mas grav vis',    exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'energywall',             mana = 1000,   level = 41, soul = 5, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Sudden Death'] =             {id = 21,  words = 'adori vita vis',        exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'suddendeath',            mana = 985,    level = 45, soul = 5, group = {[3] = 1000},               vocations = {1, 5}},
    ['Cure Poison Rune'] =         {id = 31,  words = 'adana pox',             exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'antidote',               mana = 200,    level = 15, soul = 1, group = {[3] = 1000},               vocations = {2, 6}},
    ['Intense Healing Rune'] =     {id = 4,   words = 'adura gran',            exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'intensehealingrune',     mana = 240,    level = 15, soul = 2, group = {[3] = 1000},               vocations = {2, 6}},
    ['Ultimate Healing Rune'] =    {id = 5,   words = 'adura vita',            exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'ultimatehealingrune',    mana = 400,    level = 24, soul = 3, group = {[3] = 1000},               vocations = {2, 6}},
    ['Convince Creature'] =        {id = 12,  words = 'adeta sio',             exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'convincecreature',       mana = 200,    level = 16, soul = 3, group = {[3] = 1000},               vocations = {2, 6}},
    ['Animate Dead'] =             {id = 83,  words = 'adana mort',            exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'animatedead',            mana = 600,    level = 27, soul = 5, group = {[3] = 1000},               vocations = {1, 2, 5, 6}},
    ['Chameleon'] =                {id = 14,  words = 'adevo ina',             exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'chameleon',              mana = 600,    level = 27, soul = 2, group = {[3] = 1000},               vocations = {2, 6}},
    ['Destroy Field'] =            {id = 30,  words = 'adito grav',            exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'destroyfield',           mana = 120,    level = 17, soul = 2, group = {[3] = 1000},               vocations = {1, 2, 3, 5, 6, 7}},
    ['Desintegrate'] =             {id = 78,  words = 'adito tera',            exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'desintegrate',           mana = 200,    level = 21, soul = 3, group = {[3] = 1000},               vocations = {1, 2, 3, 5, 6, 7}},
    ['Magic Wall'] =               {id = 86,  words = 'adevo grav tera',       exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'magicwall',              mana = 750,    level = 32, soul = 5, group = {[3] = 1000},               vocations = {1, 5}},
    ['Wild Growth'] =              {id = 94,  words = 'adevo grav vita',       exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'wildgrowth',             mana = 600,    level = 27, soul = 5, group = {[3] = 1000},               vocations = {2, 6}},
    ['Paralyze'] =                 {id = 54,  words = 'adana ani',             exhaustion = 1000,  premium = false, type = 'Conjure', icon = 'paralyze',               mana = 1400,   level = 54, soul = 3, group = {[3] = 1000},               vocations = {2, 6}},
    -- ['Icicle'] =                   {id = 114, words = 'adori frigo',           exhaustion = 2000,  premium = false, type = 'Conjure', icon = 'icicle',                 mana = 460,    level = 28, soul = 3, group = {[3] = 2000},               vocations = {2, 6}},
    -- ['Avalanche'] =                {id = 115, words = 'adori mas frigo',       exhaustion = 2000,  premium = false, type = 'Conjure', icon = 'avalanche',              mana = 530,    level = 30, soul = 3, group = {[3] = 2000},               vocations = {2, 6}},
    -- ['Stone Shower'] =             {id = 116, words = 'adori mas tera',        exhaustion = 2000,  premium = false, type = 'Conjure', icon = 'stoneshower',            mana = 430,    level = 28, soul = 3, group = {[3] = 2000},               vocations = {2, 6}},
    -- ['Holy Missile'] =             {id = 130, words = 'adori san',             exhaustion = 2000,  premium = false, type = 'Conjure', icon = 'holymissile',            mana = 350,    level = 27, soul = 3, group = {[3] = 2000},               vocations = {3, 7}}
  },

  ['MonkSwiftJab'] = {
    ['Swift Jab'] = {
      id = 201,
      words = 'exori infir pug',
      exhaustion = 1800,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/swift_jab',
      clip = '0 0 32 32',
      mana = 3,
      level = 1,
      soul = 0,
      group = {[1] = 1800},
      vocations = {9, 10}
    }
  },

  ['MonkDoubleJab'] = {
    ['Double Jab'] = {
      id = 202,
      words = 'exori pug',
      exhaustion = 1800,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/double_jab',
      clip = '0 0 32 32',
      mana = 30,
      level = 3,
      soul = 0,
      group = {[1] = 1800},
      vocations = {9, 10}
    }
  },

  ['MonkLesserMysticRepulse'] = {
    ['Lesser Mystic Repulse'] = {
      id = 203,
      words = 'exori infir amp pug',
      exhaustion = 1800,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/lesser_mystic_repulse',
      clip = '0 0 32 32',
      mana = 30,
      level = 4,
      soul = 0,
      group = {[1] = 2000},
      vocations = {9, 10}
    }
  },

  ['MonkMysticRepulse'] = {
    ['Mystic Repulse'] = {
      id = 204,
      words = 'exori amp pug',
      exhaustion = 1800,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/mystic_repulse',
      clip = '0 0 32 32',
      mana = 150,
      level = 145,
      soul = 0,
      group = {[1] = 2000},
      vocations = {9, 10}
    }
  },

  ['MonkFlurryOfBlows'] = {
    ['Flurry of Blows'] = {
      id = 205,
      words = 'exori mas pug',
      exhaustion = 1800,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/flurry_of_blows',
      clip = '0 0 32 32',
      mana = 110,
      level = 5,
      soul = 0,
      group = {[1] = 4000},
      vocations = {9, 10}
    }
  },

  ['MonkDevastatingKnockout'] = {
    ['Devastating Knockout'] = {
      id = 206,
      words = 'exori gran nia',
      exhaustion = 1800,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/devastating_knockout',
      clip = '0 0 32 32',
      mana = 210,
      level = 6,
      soul = 0,
      group = {[1] = 6000},
      vocations = {9, 10}
    }
  },

  ['MonkSweepingTakedown'] = {
    ['Sweeping Takedown'] = {
      id = 207,
      words = 'exori mas nia',
      exhaustion = 1800,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/sweeping_takedown',
      clip = '0 0 32 32',
      mana = 75,
      level = 4,
      soul = 0,
      group = {[1] = 6000},
      vocations = {9, 10}
    }
  },

  ['MonkMassSpiritMend'] = {
    ['Mass Spirit Mend'] = {
      id = 208,
      words = 'exura mas nia',
      exhaustion = 1000,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/mass_spirit_mend',
      clip = '0 0 32 32',
      mana = 250,
      level = 5,
      soul = 0,
      group = {[2] = 2000},
      vocations = {9, 10}
    }
  },

  ['MonkFocusHarmony'] = {
    ['Focus Harmony'] = {
      id = 209,
      words = 'utevo nia',
      exhaustion = 1000,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/focus_harmony',
      clip = '0 0 32 32',
      mana = 500,
      level = 6,
      soul = 0,
      group = {[3] = 2000},
      vocations = {9, 10}
    }
  },

  ['MonkFocusSerenity'] = {
    ['Focus Serenity'] = {
      id = 210,
      words = 'utamo tio',
      exhaustion = 1000,
      premium = false,
      type = 'Instant',
      icon = 1,
      image = '/images/monk/focus_serenity',
      clip = '0 0 32 32',
      mana = 500,
      level = 6,
      soul = 0,
      group = {[3] = 2000},
      vocations = {9, 10}
    }
  }--[[,

  ['Sample'] = {
    ['Wind Walk'] =                {id = 1, words = 'windwalk',        description = 'Run at enormous speed.',          exhaustion = 2000,  premium = false, type = 'Instant', icon = 1,  mana = 50,     level = 10, soul = 0, group = {[3] = 2000}, vocations = {1, 2}},
    ['Fire Breath'] =              {id = 2, words = 'firebreath',      description = 'A strong firewave.',              exhaustion = 2000,  premium = false, type = 'Instant', icon = 2,  mana = 350,    level = 27, soul = 0, group = {[1] = 2000}, vocations = {4, 8}},
    ['Moonglaives'] =              {id = 3, words = 'moonglaives',     description = 'Throw moonglaives around you.',   exhaustion = 2000,  premium = false, type = 'Instant', icon = 3,  mana = 90,     level = 55, soul = 0, group = {[1] = 2000}, vocations = {3, 7}},
    ['Critical Strike'] =          {id = 4, words = 'criticalstrike',  description = 'Land a critical strike.',         exhaustion = 2000,  premium = false, type = 'Instant', icon = 4,  mana = 350,    level = 27, soul = 0, group = {[1] = 2000}, vocations = {3, 4, 7, 8}},
    ['Firefly'] =                  {id = 5, words = 'firefly',         description = 'Summon a angry firefly',          exhaustion = 2000,  premium = false, type = 'Instant', icon = 5,  mana = 350,    level = 27, soul = 0, group = {[1] = 2000}, vocations = {1, 2, 5, 6}}
  }]]
}

SpellIcons = {
  ['summonsorcererfamiliar']    = {130, 173},
  ['summondruidfamiliar']       = {129, 172},
  ['summonpaladinfamiliar']     = {127, 171},
  ['summonknightfamiliar']      = {128, 170},
  ['exposeweakness']            = {134, 106},
  ['sapstrenght']               = {135, 105},
  ['restoration']               = {137, 103},
  ['fairwoundcleansing']        = {132, 102},
  ['chivalrouschallange']       = {131, 101},
  ["naturesembrace"]            = {138, 101},
  ['divinedazzle']              = {139, 101},
  ['greatfirewave']             = {136, 100},
  ['conjurewandofdarkness']     = {133, 92},
  ['intensewoundcleansing']     = {4, 158},
  ['ultimateterrastrike']       = {37, 157},
  ['ultimateicestrike']         = {34, 156},
  ['ultimateenergystrike']      = {31, 155},
  ['ultimateflamestrike']       = {28, 154},
  ['strongterrastrike']         = {36, 153},
  ['strongicestrike']           = {33, 152},
  ['strongenergystrike']        = {30, 151},
  ['strongflamestrike']         = {27, 150},
  ['physicalstrike']            = {17, 148},
  ['curecurse']                 = {11, 147},
  ['curseelectrification']      = {14, 146},
  ['cureburning']               = {13, 145},
  ['curebleeding']              = {12, 144},
  ['holyflash']                 = {53, 143},
  ['envenom']                   = {58, 142},
  ['inflictwound']              = {57, 141},
  ['swiftfoot']                 = {119, 134},
  ['bloodrage']                 = {96, 133},
  ['holymissile']               = {76, 130},
  ['enchantparty']              = {113, 129},
  ['healparty']                 = {126, 128},
  ['protectparty']              = {123, 127},
  ['trainparty']                = {120, 126},
  ['divinehealing']             = {2, 125},
  ['divinecaldera']             = {40, 124},
  ['woundcleansing']            = {3, 123},
  ['divinemissile']             = {39, 122},
  ['icewave']                   = {45, 121},
  ['terrawave']                 = {47, 120},
  ['rageoftheskies']            = {52, 119},
  ['eternalwinter']             = {50, 118},
  ['stoneshower']               = {65, 116},
  ['terrastrike']               = {35, 113},
  ['icestrike']                 = {32, 112},
  ['etherealspear']             = {18, 111},
  ['enchantspear']              = {104, 110},
  ['piercingbolt']              = {110, 109},
  ['sniperarrow']               = {112, 108},
  ['whirlwindthrow']            = {19, 107},
  ['groundshaker']              = {25, 106},
  ['fierceberserk']             = {22, 105},
  ['powerbolt']                 = {108, 95},
  ['wildgrowth']                = {61, 94},
  ['challenge']                 = {97, 93},
  ['enchantstaff']              = {103, 92},
  ['poisonbomb']                = {70, 91},
  ['cancelinvisibility']        = {95, 90},
  ['flamestrike']               = {26, 89},
  ['energystrike']              = {29, 88},
  ['deathstrike']               = {38, 87},
  ['magicwall']                 = {72, 86},
  ['healfriend']                = {8, 84},
  ['animatedead']               = {93, 83},
  ['masshealing']               = {9, 82},
  ['levitate']                  = {125, 81},
  ['berserk']                   = {21, 80},
  ['conjurebolt']               = {107, 79},
  ['desintegrate']              = {88, 78},
  ['magicrope']                 = {105, 76},
  ['ultimatelight']             = {115, 75},
  ['brutalstrike']              = {23, 61},
  ['frontsweep']                = {20, 59},
  ['strongetherealspear']       = {59, 57},
  ['wrathofnature']             = {48, 56},
  ['energybomb']                = {86, 55},
  ['paralyze']                  = {71, 54},
  ['conjurearrow']              = {106, 51},
  ['soulfire']                  = {67, 50},
  ['explosivearrow']            = {109, 49},
  ['poisonedarrow']             = {111, 48},
  ['invisible']                 = {94, 45},
  ['magicshield']               = {124, 44},
  ['strongicewave']             = {46, 43},
  ['food']                      = {99, 42},
  ['stronghaste']               = {102, 39},
  ['creatureillusion']          = {100, 38},
  ['energywall']                = {84, 33},
  ['poisonwall']                = {68, 32},
  ['antidote']                  = {10, 31},
  ['destroyfield']              = {87, 30},
  ['curepoison']                = {10, 29},
  ['firewall']                  = {80, 28},
  ['energyfield']               = {85, 27},
  ['poisonfield']               = {69, 26},
  ['firefield']                 = {81, 25},
  ['hellscore']                 = {49, 24},
  ['greatenergybeam']           = {42, 23},
  ['energybeam']                = {41, 22},
  ['suddendeath']               = {64, 21},
  ['findperson']                = {114, 20},
  ['firewave']                  = {44, 19},
  ['explosion']                 = {83, 18},
  ['firebomb']                  = {82, 17},
  ['greatfireball']             = {78, 16},
  ['fireball']                  = {79, 15},
  ['chameleon']                 = {91, 14},
  ['energywave']                = {43, 13},
  ['convincecreature']          = {90, 12},
  ['greatlight']                = {116, 11},
  ['light']                     = {117, 10},
  ['summoncreature']            = {118, 9},
  ['heavymagicmissile']         = {77, 8},
  ['lightmagicmissile']         = {73, 7},
  ['haste']                     = {101, 6},
  ['ultimatehealingrune']       = {62, 5},
  ['intensehealingrune']        = {74, 4},
  ['ultimatehealing']           = {1, 3},
  ['intensehealing']            = {7, 2},
  ['lighthealing']              = {6, 1},
}

VocationNames = {
  [1] = 'Sorcerer',
  [2] = 'Druid',
  [3] = 'Paladin',
  [4] = 'Knight',
  [5] = 'Master Sorcerer',
  [6] = 'Elder Druid',
  [7] = 'Royal Paladin',
  [8] = 'Elite Knight',
  [9] = 'Monk',
  [10] = 'Exalted Monk'
}

SpellGroups = {
  [1] = 'Attack',
  [2] = 'Healing',
  [3] = 'Support',
  [4] = 'Special',
  [5] = 'Cripple'
}

Spells = {}

function Spells.getClientId(spellName)
  local profile = Spells.getSpellProfileByName(spellName)
  if not profile then
    return nil
  end

  local id = SpellInfo[profile][spellName].icon
  if not tonumber(id) and SpellIcons[id] then
    return SpellIcons[id][1]
  end

  return tonumber(id)
end

function Spells.getServerId(spellName)
  local profile = Spells.getSpellProfileByName(spellName)
  if not profile then
    return nil
  end

  local id = SpellInfo[profile][spellName].icon
  if not tonumber(id) and SpellIcons[id] then
    return SpellIcons[id][2]
  end

  return tonumber(id)
end

function Spells.getSpellByName(name)
  local profile = Spells.getSpellProfileByName(name)
  if not profile then
    return nil
  end

  return SpellInfo[profile][name]
end

function Spells.getSpellByWords(words)
  local words = words:lower():trim()
  for profile,data in pairs(SpellInfo) do
    for k,spell in pairs(data) do
      if spell.words == words then
        return spell, profile, k
      end
    end
  end
  return nil
end

function Spells.getSpellByIcon(iconId)
  for profile,data in pairs(SpellInfo) do
    for k,spell in pairs(data) do
      if spell.id == iconId then
        return spell, profile, k
      end
    end
  end
  return nil
end

function Spells.getSpellIconIds()
  local ids = {}
  for profile,data in pairs(SpellInfo) do
    for k,spell in pairs(data) do
      table.insert(ids, spell.id)
    end
  end
  return ids
end

function Spells.getSpellProfileById(id)
  for profile,data in pairs(SpellInfo) do
    for k,spell in pairs(data) do
      if spell.id == id then
        return profile
      end
    end
  end
  return nil
end

function Spells.getSpellProfileByWords(words)
  for profile,data in pairs(SpellInfo) do
    for k,spell in pairs(data) do
      if spell.words == words then
        return profile
      end
    end
  end
  return nil
end

function Spells.getSpellProfileByName(spellName)
  for profile,data in pairs(SpellInfo) do
    if table.findbykey(data, spellName:trim(), true) then
      return profile
    end
  end
  return nil
end

function Spells.getSpellsByVocationId(vocId)
  local spells = {}
  for profile,data in pairs(SpellInfo) do
    for k,spell in pairs(data) do
      if table.contains(spell.vocations, vocId) then
        table.insert(spells, spell)
      end
    end
  end
  return spells
end

function Spells.filterSpellsByGroups(spells, groups)
  local filtered = {}
  for v,spell in pairs(spells) do
    local spellGroups = Spells.getGroupIds(spell)
    if table.equals(spellGroups, groups) then
      table.insert(filtered, spell)
    end
  end
  return filtered
end

function Spells.getGroupIds(spell)
  local groups = {}
  for k,_ in pairs(spell.group) do
    table.insert(groups, k)
  end
  return groups
end

function Spells.getImageClip(id, profile)
  return (((id-1)%12)*SpelllistSettings[profile].iconSize.width) .. ' ' 
    .. ((math.ceil(id/12)-1)*SpelllistSettings[profile].iconSize.height) .. ' ' 
    .. SpelllistSettings[profile].iconSize.width .. ' ' 
    .. SpelllistSettings[profile].iconSize.height
end