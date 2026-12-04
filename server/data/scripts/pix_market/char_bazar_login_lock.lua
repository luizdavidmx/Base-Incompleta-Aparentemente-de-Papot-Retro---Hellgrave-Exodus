-- =========================================================
-- Bloqueia o login de personagens listados no Char Bazar.
-- Registrar como script classico em creaturescripts.xml, junto
-- dos outros scripts de onLogin (a ordem entre eles nao importa,
-- so precisa rodar antes do player terminar de entrar no mundo -
-- que e como o onLogin classico ja funciona).
--
-- Adicionar em creaturescripts.xml:
-- <event type="login" name="CharBazarLoginLock" script="char_bazar_login_lock.lua"/>
-- E na tag <creaturescript> do player (ou lista global de login
-- scripts), incluir "CharBazarLoginLock" junto dos demais.
-- =========================================================

local charBazarLoginLock = CreatureEvent("CharBazarLoginLock")

function charBazarLoginLock.onLogin(player)
  local resultId = db.storeQuery("SELECT bazar_locked FROM players WHERE id = " .. player:getGuid())
  if resultId ~= false then
    local locked = result.getNumber(resultId, "bazar_locked")
    result.free(resultId)
    if locked == 1 then
      player:sendTextMessage(MESSAGE_STATUS_WARNING, "Este personagem esta anunciado no Char Bazar e nao pode ser acessado. Cancele o anuncio (com outro personagem da conta) pra jogar com ele de novo.")
      return false
    end
  end
  return true
end

charBazarLoginLock:register()