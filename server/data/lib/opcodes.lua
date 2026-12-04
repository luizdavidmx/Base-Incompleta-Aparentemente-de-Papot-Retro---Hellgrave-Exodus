Opcodes = {
  Language = 1,
  DonationGoal = 2,
  PersonalStore = 3,
  ToggleTask = 110,
  SpellCosts = 112,
  Announcement = 113,
  PartyMinimap = 114,
  TaskSystemAction = 215,
  ContainerPanel = 133
}

if SpellCosts then
  SpellCosts.OPCODE = Opcodes.SpellCosts
end

if AnnouncementSystem then
  AnnouncementSystem.OPCODE = Opcodes.Announcement
end

if PartyMinimap then
  PartyMinimap.OPCODE = Opcodes.PartyMinimap
end