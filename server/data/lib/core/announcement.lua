AnnouncementSystem = AnnouncementSystem or {
    OPCODE = 113,

    patchId = 37,

    patchNotes = [[
PATCH NOTES

Novidades em breve.
]]
}


function AnnouncementSystem.sendPatchNotes(player)
    if not player then
        return false
    end

    if not player:isUsingOtClient() then
        return false
    end

    if type(AnnouncementSystem.patchNotes) ~= "string"
        or AnnouncementSystem.patchNotes == "" then
        return false
    end

    local payload = json.encode({
        action = "announce",
        id = AnnouncementSystem.patchId,
        type = 1,
        message = AnnouncementSystem.patchNotes,
        startTime = os.time()
    })

    player:sendExtendedOpcode(
        AnnouncementSystem.OPCODE,
        payload
    )

    return true
end