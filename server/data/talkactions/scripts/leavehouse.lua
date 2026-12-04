local constructionBoxToItem = {
	[3901] = 1666, [3902] = 1670, [3903] = 1652, [3904] = 1674, [3905] = 1658,
	[3906] = 3813, [3907] = 3817, [3908] = 1619, [3909] = 12799, [3910] = 2105,
	[3911] = 1614, [3912] = 3806, [3913] = 3807, [3914] = 3809, [3915] = 1716,
	[3916] = 1724, [3917] = 1732, [3918] = 1775, [3919] = 1774, [3920] = 1750,
	[3921] = 3832, [3922] = 2095, [3923] = 2098, [3924] = 2064, [3925] = 2582,
	[3926] = 2117, [3927] = 1728, [3928] = 1442, [3929] = 1446, [3930] = 1447,
	[3931] = 2034, [3932] = 2604, [3933] = 2080, [3934] = 2084, [3935] = 3821,
	[3936] = 3811, [3937] = 2101, [3938] = 3812, [5086] = 5046, [5087] = 5055,
	[5088] = 5056, [6114] = 6111, [6115] = 6109, [6372] = 6356, [6373] = 6371,
	[8692] = 8688, [9974] = 9975, [11126] = 11127, [11133] = 11129, [11124] = 11125,
	[11205] = 11203, [14328] = 1616, [14329] = 1615, [16075] = 16020, [16099] = 16098,
	[20254] = 20295, [20255] = 20297, [20257] = 20299, [28184] = 27750, [28185] = 27751,
	[28186] = 27753, [28187] = 27755,

	[28521] = 28567,
	[28522] = 28568,
	[28523] = 28571,
	[28524] = 28572,
	[28525] = 28573,
	[28526] = 28574,
	[28527] = 28575,
	[28528] = 28576,
	[28529] = 28577,
	[28530] = 28578,
	[28531] = 28581,
	[28532] = 28582,
	[28533] = 28583,
	[28534] = 28584,
	[28535] = 28605,
	[28536] = 28607,
	[28537] = 28609,
	[28538] = 28610,
	[28539] = 28612,
	[28540] = 28613,
	[28541] = 28614,
	[28542] = 28601,
	[28543] = 28603,
	[28544] = 28561,
	[28545] = 28565,
	[28546] = 28566,

	[28836] = 28702,
	[28837] = 28763,
	[28838] = 28764,
	[28839] = 28765,
	[28840] = 28767,
	[28841] = 28771,
	[28842] = 28775,

	[28845] = 28733,
	[28846] = 28734,
	[28847] = 28760,
	[28848] = 28761,
	[28849] = 28762,
	[28850] = 28777,
	[28851] = 28778,
	[28852] = 28779,
	[28853] = 28780,
	[28854] = 28781,
	[28855] = 28824,
	[28856] = 28825,
	[28857] = 28826,
	[28858] = 28827,
	[28859] = 28828,
	[28860] = 28829,

	[28861] = 28682,
	[28862] = 28683,
	[28863] = 28684,
	[28864] = 28690,
	[28865] = 28691,
	[28866] = 28692,
	[28867] = 28693,
	[28868] = 28697,
	[28869] = 28698,
	[28870] = 28699,
	[28871] = 28700,
	[28872] = 28701,
	[28873] = 28703,
	[28874] = 28751,
	[28875] = 28752,
	[28876] = 28753,
	[28877] = 28754,

	[28878] = 28793,
	[28879] = 28794,
	[28880] = 28795,
	[28881] = 28796,
	[28882] = 28797,
	[28883] = 28798,
	[28884] = 28799,
	[28885] = 28800,
	[28886] = 28806,
	[28550] = 28927,
}

local openedConstructionToBox = {}

for boxId, openedItemId in pairs(constructionBoxToItem) do
	openedConstructionToBox[openedItemId] = boxId
end

local function convertConstructionItemToBox(item)
	if not item then
		return 0
	end

	local converted = 0

	if item.isContainer and item:isContainer() then
		for i = item:getSize() - 1, 0, -1 do
			local insideItem = item:getItem(i)
			if insideItem then
				converted = converted + convertConstructionItemToBox(insideItem)
			end
		end
	end

	local itemId = item:getId()
	local boxId = openedConstructionToBox[itemId]

	if boxId then
		local ok = item:transform(boxId)
		if ok then
			converted = converted + 1
		end
	end

	return converted
end

local function convertHouseConstructionItems(house)
	if not house then
		return 0
	end

	local tiles = house:getTiles()
	if not tiles then
		return 0
	end

	local converted = 0

	for _, tile in ipairs(tiles) do
		local items = tile:getItems()

		if items then
			for _, item in ipairs(items) do
				converted = converted + convertConstructionItemToBox(item)
			end
		end
	end

	return converted
end

function onSay(player, words, param)
	local position = player:getPosition()
	local tile = Tile(position)
	local house = tile and tile:getHouse()

	if not house then
		player:sendCancelMessage("You are not inside a house.")
		position:sendMagicEffect(CONST_ME_POFF)
		return false
	end

	if house:getOwnerGuid() ~= player:getGuid() then
		player:sendCancelMessage("You are not the owner of this house.")
		position:sendMagicEffect(CONST_ME_POFF)
		return false
	end

	local converted = convertHouseConstructionItems(house)

	house:setOwnerGuid(0)

	if converted > 0 then
		player:sendTextMessage(
			MESSAGE_INFO_DESCR,
			"You have successfully left your house. " .. converted .. " construction kit item(s) were packed back into boxes and sent to your depot/inbox."
		)
	else
		player:sendTextMessage(MESSAGE_INFO_DESCR, "You have successfully left your house.")
	end

	position:sendMagicEffect(CONST_ME_POFF)
	return false
end