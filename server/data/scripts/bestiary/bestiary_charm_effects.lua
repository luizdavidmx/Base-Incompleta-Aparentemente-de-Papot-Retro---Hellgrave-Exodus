--[[
  Bestiary Charm Effects
  -----------------------
  Efeitos dos charms que NÃO são SpecialSkill nativo do TFS (esses ficam
  direto em bestiary.lua, via player:addSpecialSkill em equipCharm/
  unequipCharm/applyEquippedCharmStats).

  Esse arquivo cobre:
    - Poison / Freeze / Zap / Wound / Divine / Curse (Effect = "proc_damage")
      Chance de Config.CharmProcChance% a cada hit do player contra um
      monstro: causa Value% da vida MÁXIMA do monstro como dano extra do
      CombatType do charm.
    - Dodge (Effect = "dodge_chance")
      Mesma chance de Config.CharmProcChance% a cada ataque de um monstro
      contra o player: se procar, devolve a vida perdida no hit.

  MUDANÇA IMPORTANTE (v2): a versão anterior injetava o dano extra no slot
  de "secondaryDamage/secondaryType" do próprio hit, só aplicando quando
  esse slot estava livre (secondaryDamage == 0). Se o seu servidor já usa
  esse slot pra outra coisa (ex: dano bônus do seu sistema de Rarity/
  Enchantment), o proc nunca rodava - silenciosamente, sem erro. Agora o
  dano/cura é aplicado direto via creature:addHealth(), que é uma API
  garantida e não depende de nenhum slot estar livre nem de como o motor
  trata os valores de retorno do onHealthChange. Os valores de retorno do
  hook NUNCA são mais modificados aqui (sempre devolve os originais) -
  então isso também não interfere em nada que seu combate já fazia antes.

  IMPORTANTE: seu fork de TFS não tem CreatureEvent:type("combat") nem
  "gainexperience" (conferi no luascript.cpp - os tipos válidos são login,
  logout, think, preparedeath, death, kill, advance, modalwindow, textedit,
  healthchange, manachange, extendedopcode). Por isso tudo aqui roda em
  cima de UM ÚNICO hook: CreatureEvent:type("healthchange").

  onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType)
    "creature" = quem está tomando a mudança de vida (o alvo)
    "attacker" = quem causou (pode ser nil - dano de chão, veneno, etc.)

  Reentrância: creature:addHealth() chamado daqui de dentro dispara esse
  mesmo hook de novo, só que com attacker = nil (é assim que addHealth
  funciona internamente). Como os dois blocos abaixo exigem "attacker" com
  isPlayer()/isMonster(), a chamada reentrante nunca bate nas condições de
  novo - não tem loop infinito.
]]

local Config = BestiaryConfig

-- Ligue pra true temporariamente se quiser ver no console do server cada
-- vez que o hook dispara e cada rolagem de chance - útil pra confirmar se
-- o problema é o hook não disparar, ou a chance não bater, ou outra coisa.
-- Volte pra false depois de debugar (spamma o console senão).
local DEBUG = true

local function debugPrint(msg)
  if DEBUG then
    print("[BestiaryCharm] " .. msg)
  end
end

-- Efeito visual + cor do texto flutuante por elemento
local ElementEffects = {
  [COMBAT_EARTHDAMAGE] = CONST_ME_HITBYPOISON,
  [COMBAT_ICEDAMAGE] = CONST_ME_ICEATTACK,
  [COMBAT_ENERGYDAMAGE] = CONST_ME_ENERGYHIT,
  [COMBAT_PHYSICALDAMAGE] = CONST_ME_DRAWBLOOD,
  [COMBAT_HOLYDAMAGE] = CONST_ME_HOLYDAMAGE,
  [COMBAT_DEATHDAMAGE] = CONST_ME_MORTAREA,
}

local ElementColors = {
  [COMBAT_EARTHDAMAGE] = TEXTCOLOR_LIGHTGREEN,
  [COMBAT_ICEDAMAGE] = TEXTCOLOR_SKYBLUE,
  [COMBAT_ENERGYDAMAGE] = TEXTCOLOR_PURPLE,
  [COMBAT_PHYSICALDAMAGE] = TEXTCOLOR_RED,
  [COMBAT_HOLYDAMAGE] = TEXTCOLOR_YELLOW,
  [COMBAT_DEATHDAMAGE] = TEXTCOLOR_DARKRED,
}

local HealthChangeEvent = CreatureEvent("BestiaryCharmHealthChange")

function HealthChangeEvent.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType)
  if primaryDamage >= 0 then
    -- Cura, não interessa pros charms
    return primaryDamage, primaryType, secondaryDamage, secondaryType
  end

  if DEBUG then
    debugPrint(
      "fired: creature=" .. creature:getName() ..
      " attacker=" .. (attacker and attacker:getName() or "nil") ..
      " primaryDamage=" .. primaryDamage
    )
  end

  -- ===== Dodge: o player (creature) está tomando dano de um monstro (attacker) =====
  if attacker and attacker:isMonster() and creature:isPlayer() then
    local dodgeCharms = creature:getActiveCharmsByEffect("dodge_chance")

    if #dodgeCharms > 0 then
      local chance = dodgeCharms[1].ProcChance or Config.CharmProcChance

      debugPrint("Dodge roll, chance=" .. chance .. "%")

      if math.random(100) <= chance then
        local totalDamage = (primaryDamage or 0) + (secondaryDamage or 0)

        if totalDamage < 0 then
          pcall(function()
            creature:addHealth(-totalDamage) -- devolve a vida perdida nesse hit
          end)
        end

        creature:getPosition():sendMagicEffect(CONST_ME_BLOCKHIT)
        creature:sendTextMessage(MESSAGE_STATUS_SMALL, "You dodged the attack!")
        debugPrint("Dodge PROC!")
      end
    end
  end

  -- ===== Poison/Freeze/Zap/Wound/Divine/Curse: o player (attacker) bate no monstro (creature) =====
  if attacker and attacker:isPlayer() and creature:isMonster() then
    local procCharms = attacker:getActiveCharmsByEffect("proc_damage")

    debugPrint("charms elementais ativos: " .. #procCharms)

    for _, charm in ipairs(procCharms) do
      local chance = charm.ProcChance or Config.CharmProcChance

      debugPrint("Rolando " .. charm.Name .. " (chance=" .. chance .. "%)")

      if math.random(100) <= chance then
        local extraDamage = math.floor(creature:getMaxHealth() * charm.Value / 100)

        debugPrint(charm.Name .. " PROC! extraDamage=" .. extraDamage .. " (maxHP=" .. creature:getMaxHealth() .. ")")

        if extraDamage > 0 then
          pcall(function()
            creature:addHealth(-extraDamage)
          end)

          creature:getPosition():sendMagicEffect(ElementEffects[charm.CombatType] or CONST_ME_HITAREA)
          Game.sendAnimatedText(tostring(extraDamage), creature:getPosition(), ElementColors[charm.CombatType] or TEXTCOLOR_WHITE_EXP)
        end

        break -- só 1 proc elemental por hit, mesmo com mais de 1 equipado
      end
    end
  end

  return primaryDamage, primaryType, secondaryDamage, secondaryType
end

HealthChangeEvent:type("healthchange")
HealthChangeEvent:register()

-- Registra o evento acima no login. Fica separado do "BestiaryLogin" de
-- bestiary.lua de propósito, pra este arquivo não depender de ordem de
-- carregamento entre os dois scripts.
local CharmLoginEvent = CreatureEvent("BestiaryCharmLogin")

function CharmLoginEvent.onLogin(player)
  player:registerEvent("BestiaryCharmHealthChange")
  return true
end

CharmLoginEvent:type("login")
CharmLoginEvent:register()