
--local doubleSkill = Action()


--function doubleSkill.onUse(player, item)
 --   local playerStorage = player:getStorageValue(6001)
  --  if player:getStorageValue(6001) < os.time() then
  --      player:setStorageValue(6001, os.time() + 3600)
  --      player:sendTextMessage(MESSAGE_INFO_DESCR, "You have received 1 hour of +50% Skills, type: !skill to show the remaining time.")
  --      item:remove(1)
  --  elseif player:getStorageValue(6001) > os.time() then
  --      player:setStorageValue(6001, playerStorage + 3600)
 ---       player:sendTextMessage(MESSAGE_INFO_DESCR, "You added +1 hour of +50% Skills, type: !skill to show the remaining time.")
  --      item:remove(1)
 --   end
--end

--doubleSkill:id(28326)
--doubleSkill:register()

