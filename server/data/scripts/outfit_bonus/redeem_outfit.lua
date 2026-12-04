local SupporterRedeemLogin = CreatureEvent("SupporterRedeemLogin")

local function applyAddon(player, looktype, addons)
    looktype = tonumber(looktype) or 0
    addons = tonumber(addons) or 0

    if looktype <= 0 then
        return false
    end

    if addons > 0 then
        player:addOutfitAddon(looktype, addons)
    else
        player:addOutfit(looktype)
    end

    return true
end

function SupporterRedeemLogin.onLogin(player)
    local playerGuid = player:getGuid()

    local resultId = db.storeQuery(
        "SELECT id, looktype, addons FROM supporter_redeem_outfits_pending WHERE player_id = " ..
        playerGuid ..
        " AND status = 0 ORDER BY id ASC"
    )

    if not resultId then
        return true
    end

    local delivered = 0

    repeat
        local id = result.getDataInt(resultId, "id")
        local looktype = result.getDataInt(resultId, "looktype")
        local addons = result.getDataInt(resultId, "addons")

        if applyAddon(player, looktype, addons) then
            db.query(
                "UPDATE supporter_redeem_outfits_pending SET status = 1, delivered_at = NOW() WHERE id = " ..
                id
            )

            delivered = delivered + 1
        end
    until not result.next(resultId)

    result.free(resultId)

    if delivered > 0 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your Supporter Package outfits have been unlocked.")
    end

    return true
end

SupporterRedeemLogin:type("login")
SupporterRedeemLogin:register()