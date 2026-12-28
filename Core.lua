
-------------------------------------
-- Core Author:M
-------------------------------------

TinyTooltip = {}

local compat = select(2, ...).compat
local nosecret = compat.nosecret
local issecret = compat.issecret

local LibEvent = LibStub:GetLibrary("LibEvent.7000")
local LibMedia = LibStub:GetLibrary("LibSharedMedia-3.0", true)
local LibGS = LibStub:GetLibrary("LibGearScore.1000", true)

local AFK = AFK
local DND = DND
local MALE = MALE
local BOSS = BOSS
local DEAD = DEAD
local ELITE = ELITE
local FEMALE = FEMALE
local TARGET = TARGET
local PLAYER = PLAYER
local RARE = GARRISON_MISSION_RARE
local OFFLINE = FRIENDS_LIST_OFFLINE
local BASE_MOVEMENT_SPEED = BASE_MOVEMENT_SPEED or 7

--BLZ function (Fixed for classic WOW)
local UnitEffectiveLevel = UnitEffectiveLevel or function() end
local UnitGroupRolesAssigned = UnitGroupRolesAssigned or function() end
local UnitIsQuestBoss = UnitIsQuestBoss or function() end
local IsFlying = IsFlying or function() end
local C_BattleNet_GetAccountInfoByGUID = C_BattleNet and C_BattleNet.GetAccountInfoByGUID or function() end


local addon = TinyTooltip
addon.compat = compat

addon.safecolor = function(...)
    local r,g,b,a = ...
    if not r then r = 1 end
    if not g then g = 1 end
    if not b then b = 1 end
    if not a then a = 1 end
    if r<0 then r = 0 end
    if r>1 then r = 1 end
    if g<0 then g = 0 end
    if g>1 then g = 1 end
    if b<0 then b = 0 end
    if b>1 then b = 1 end
    if a<0 then a = 0 end
    if a>1 then a = 1 end
    return r,g,b,a
end

-- language & global vars
addon.L, addon.G = {}, {}
setmetatable(addon.L, {__index = function(_, k) return k end})
setmetatable(addon.G, {__index = function(_, k) return _G[k] or k end})

-- tooltips (skip ones that don't exist on this client, so ipairs sees them all)
addon.tooltips = {}
for _, name in ipairs({"GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "WorldMapTooltip",
                       "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "NamePlateTooltip"}) do
    if (_G[name]) then tinsert(addon.tooltips, _G[name]) end
end

-- 圖標集
addon.icons = {
    Alliance   = "|TInterface\\TargetingFrame\\UI-PVP-ALLIANCE:14:14:0:0:64:64:10:36:2:38|t",
    Horde      = "|TInterface\\TargetingFrame\\UI-PVP-HORDE:14:14:0:0:64:64:4:38:2:36|t",
    Neutral    = "|TInterface\\Timer\\Panda-Logo:14|t",
    pvp        = "|TInterface\\TargetingFrame\\UI-PVP-FFA:14:14:0:0:64:64:10:36:0:38|t",
    class      = "|TInterface\\TargetingFrame\\UI-Classes-Circles:14:14:0:0:256:256:%d:%d:%d:%d|t",
    battlepet  = "|TInterface\\Timer\\Panda-Logo:15|t",
    pettype    = "|TInterface\\TargetingFrame\\PetBadge-%s:14|t",
    questboss  = "|TInterface\\TargetingFrame\\PortraitQuestBadge:0|t",
    friend     = "|TInterface\\AddOns\\TinyTooltip\\texture\\friend:14:14:0:0:32:32:1:30:2:30|t",
    bnetfriend = "|TInterface\\ChatFrame\\UI-ChatIcon-BattleNet:14:14:0:0:32:32:1:30:2:30|t",
    TANK       = "|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:14:14:0:0:64:64:0:19:22:41|t",
    HEALER     = "|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:14:14:0:0:64:64:20:39:1:20|t",
    DAMAGER    = "|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:14:14:0:0:64:64:20:39:22:41|t",
}

-- 背景
addon.bgs = {
    gradual = "Interface\\Buttons\\GreyscaleRamp64",
    dark    = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    alpha   = "Interface\\Tooltips\\UI-Tooltip-Background",
    rock    = "Interface\\FrameGeneral\\UI-Background-Rock",
    marble  = "Interface\\FrameGeneral\\UI-Background-Marble",
}

--配置 (对elements鍵的值进行合并校验,不含factionBig,npcTitle键)
local function AutoValidateElements(src, dst)
    local keys = {}
    for k, v in ipairs(dst) do
        keys[k] = true
        for i = #v, 1, -1 do
            if (not src[v[i]]) then
                tremove(v, i)
            else
                keys[v[i]] = true
            end
        end
    end
    for k, v in pairs(src) do
        if (type(k) ~= "number" and not dst[k]) then
            dst[k] = v
            if (k == "factionBig" or k == "npcTitle") then
            elseif (not keys[k]) then
                tinsert(dst[1], 1, k)
            end
        end
    end
    return dst
end

--字符型数字键转为数字键
function addon:FixNumericKey(t)
    local key
    local tbl = {}
    for k, v in pairs(t) do
        if (type(k) == "string" and string.match(k,"^[1-9]%d*$")) then
            key = tonumber(k)
            t[k] = nil
            tbl[key] = v
        end
    end
    for k, v in pairs(tbl) do
        if (not t[k]) then t[k] = v end
    end
    for k, v in pairs(t) do
        if (type(v) == "table") then
            t[k] = self:FixNumericKey(v)
        end
    end
    return t
end

-- 配置合併
function addon:MergeVariable(src, dst)
    dst.version = src.version
    for k, v in pairs(src) do
        if (dst[k] == nil) then
            dst[k] = v
        elseif (type(dst[k]) == "table" and k~="elements") then
            self:MergeVariable(v, dst[k])
        elseif (type(dst[k]) == "table" and k=="elements") then
            dst[k] = AutoValidateElements(v, dst[k])
        end
    end
    return dst
end

-- 找行
function addon:FindLine(tooltip, keyword)
    local line, text
    for i = 2, tooltip:NumLines() do
        line = _G[tooltip:GetName() .. "TextLeft" .. i]
        text = nosecret(line:GetText()) or ""
        if (strfind(text, keyword)) then
            return line, i, _G[tooltip:GetName() .. "TextRight" .. i]
        end
    end
end

-- 刪行
function addon:HideLine(tooltip, keyword)
    local line, text
    for i = 2, tooltip:NumLines() do
        line = _G[tooltip:GetName() .. "TextLeft" .. i]
        text = nosecret(line:GetText()) or ""
        if (strfind(text, keyword)) then
            line:SetText(nil)
            break
        end
    end
end

-- 刪行
function addon:HideLines(tooltip, number, endNumber)
    endNumber = endNumber or 999
    for i = number, tooltip:NumLines() do
        if (endNumber >= i) then
            _G[tooltip:GetName() .. "TextLeft" .. i]:SetText(nil)
        end
    end
end

-- 取行
function addon:GetLine(tooltip, number)
    local num = tooltip:NumLines()
    if (number > num) then
        tooltip:AddLine(" ")
        return self:GetLine(tooltip, num+1)
    end
    return _G[tooltip:GetName() .. "TextLeft" .. number], _G[tooltip:GetName() .. "TextRight" .. number]
end

-- 顔色
function addon:GetHexColor(color, g, b)
    if (g and b) then
        return ("%02x%02x%02x"):format(color*255, g*255, b*255)
    elseif color.r then
        return ("%02x%02x%02x"):format(color.r*255, color.g*255, color.b*255)
    else
        local r, g, b = unpack(color)
        return ("%02x%02x%02x"):format(r*255, g*255, b*255)
    end
end

-- 顔色
function addon:GetRGBColor(hex)
    if (not hex) then return 1, 1, 1 end
    if (string.match(hex, "^%x%x%x%x%x%x$")) then
        local r = tonumber(strsub(hex,1,2),16) or 255
        local g = tonumber(strsub(hex,3,4),16) or 255
        local b = tonumber(strsub(hex,5,6),16) or 255
        return r/255, g/255, b/255
    end
end

--字體
function addon:GetFont(font, default)
    if (font == "default") then
        font = default
    elseif (font and _G[font]) then
        font = _G[font].GetFont and _G[font]:GetFont()
    elseif(font and LibMedia and LibMedia:IsValid("font", font)) then
        font = LibMedia:Fetch("font", font)
    end
    return font or default
end

--背景
function addon:GetBgFile(bgvalue)
    if (self.bgs[bgvalue]) then
        return self.bgs[bgvalue]
    end
    if (LibMedia) then
        return LibMedia:Fetch("background", bgvalue)
    end
end

--Bar
function addon:GetBarFile(bgvalue)
    if (bgvalue and LibMedia and LibMedia:IsValid("statusbar", bgvalue)) then
        return LibMedia:Fetch("statusbar", bgvalue)
    else
        return bgvalue
    end
end

-- 任務怪
function addon:GetQuestBossIcon(unit)
    if nosecret(UnitIsQuestBoss(unit)) then
        return self.icons.questboss
    end
end

-- PVP圖標
function addon:GetPVPIcon(unit)
    if (nosecret(UnitIsPVPFreeForAll(unit))) then
        return self.icons.pvp
    end
end

-- 角色圖標
function addon:GetRoleIcon(unit)
    local role = nosecret(UnitGroupRolesAssigned(unit))
    if (role) then
        return self.icons[strupper(role)]
    end
end

-- 陣營圖標
function addon:GetFactionIcon(factionGroup)
    return self.icons[factionGroup]
end

-- 標記圖標
function addon:GetRaidIcon(unit)
    local index = nosecret(GetRaidTargetIndex(unit))
    if (index and ICON_LIST[index]) then
        return ICON_LIST[index] .. "0|t"
    end
end

-- 職業圖標
function addon:GetClassIcon(class)
    if (not class or not CLASS_ICON_TCOORDS[strupper(class)]) then return end
    local x1, x2, y1, y2 = unpack(CLASS_ICON_TCOORDS[strupper(class)])
    return format(self.icons.class, x1*256, x2*256, y1*256, y2*256)
end

--好友图标
function addon:GetFriendIcon(unit)
    if (UnitIsPlayer(unit)) then
        local guid = nosecret(UnitGUID(unit))
        if (guid and C_FriendList and nosecret(C_FriendList.IsFriend(guid))) then
            return self.icons.friend
        end
        if (guid and guid~=UnitGUID("player")) then
            local accountInfo = C_BattleNet_GetAccountInfoByGUID(guid)
            if (accountInfo and accountInfo.isFriend) then
                return self.icons.bnetfriend
            end
        end
    end
end

-- 戰寵
function addon:GetBattlePet(unit)
    if (UnitIsWildBattlePet(unit) or UnitIsBattlePetCompanion(unit)) then
        local petType = UnitBattlePetType(unit)
        return self.icons.battlepet, format(self.icons.pettype, PET_TYPE_SUFFIX[petType] or "")
    end
end

-- 移動速度
function addon:GetUnitSpeed(unit)
    local _, speed, flightSpeed, swimSpeed = GetUnitSpeed(unit)
    if (compat.anysecret(speed, flightSpeed, swimSpeed)) then return end
    if (not speed or speed == 0) then return end
    speed = speed/BASE_MOVEMENT_SPEED*100
    swimSpeed = swimSpeed/BASE_MOVEMENT_SPEED*100
	flightSpeed = flightSpeed/BASE_MOVEMENT_SPEED*100
	if (UnitIsOtherPlayersPet(unit)) then
    elseif (nosecret(IsSwimming(unit))) then
		speed = swimSpeed
	elseif (nosecret(IsFlying(unit))) then
		speed = flightSpeed
	end
    return speed+0.5
end

function addon:GetUnitGearscore(unit)
    if (UnitIsPlayer(unit) and UnitIsFriend(unit,"player")) then
        local guid = UnitGUID(unit)
        if guid and LibGS then
            local _, gsdata = LibGS:GetScore(guid)
            if gsdata and gsdata.GearScore and gsdata.GearScore > 0 then
                return gsdata.GearScore
            end
        end
    end
end

-- 頭銜 @param2:true為前綴
function addon:GetTitle(name, pvpName)
    if (not pvpName or not name) then return end
    if (name == pvpName) then return end
    -- plain find: names may contain pattern characters
    local pos = string.find(pvpName, name, 1, true)
    if (not pos) then return end
    local title = strsub(pvpName, 1, pos - 1) .. strsub(pvpName, pos + #name)
    title = title:gsub(",", ""):gsub("，", "")
    title = strtrim(title)
    if (title == "") then return end
    return title, pos ~= 1
end

-- 性別
function addon:GetGender(gender)
    if (gender == 2) then
        return MALE, "male"
    elseif (gender == 3) then
        return FEMALE, "female"
    end
end

-- NPC頭銜
function addon:GetNpcTitle(tip)
    local line, index = self:FindLine(tip, "^"..LEVEL)
    if (not line or index <= 2) then return end
    return self:GetLine(tip, 2)
end

--地區
-- Group members only, also when the unit is "mouseover". Which name the roster uses on Forever
-- (first name, or the display name with the surname) is unconfirmed, so accept either; elsewhere
-- it is "Name" or "Name-Realm".
function addon:GetZone(unit)
    if not IsInGroup() then return end
    local t, i = string.match(unit, "^(%a+)(%d+)$")
    if (i and t == "raid") then
        return select(7, GetRaidRosterInfo(tonumber(i)))
    end
    if not (nosecret(UnitInParty(unit)) or nosecret(UnitInRaid(unit))) then return end
    local name, second = UnitName(unit)
    name, second = nosecret(name), nosecret(second)
    if (not name) then return end
    local other
    if (compat.hasSurnames) then
        other = nosecret((compat.UnitNameAndRealm(unit)))
    elseif (second and second ~= "") then
        other = name .. "-" .. second
    end
    for j = 1, GetNumGroupMembers() do
        local rosterName, _, _, _, _, _, zone = GetRaidRosterInfo(j)
        if (rosterName and (rosterName == name or rosterName == other)) then
            return zone
        end
    end
end

-- True when the game hides this unit's identity from addons (secret values).
-- TinyTooltip then leaves Blizzard's default tooltip untouched.
function addon:IsUnitRestricted(unit)
    if (not unit or issecret(unit)) then return true end
    return compat.anysecret(UnitName(unit)) or compat.anysecret(UnitClass(unit))
        or compat.anysecret(UnitRace(unit)) or issecret(UnitSex(unit))
        or issecret(UnitGUID(unit)) or issecret(UnitPVPName(unit))
        or issecret(UnitCreatureType(unit)) or issecret(UnitIsPlayer(unit))
        or issecret(UnitLevel(unit)) or issecret(UnitReaction(unit, "player"))
end

-- Experimental (general.restrictedTooltips): style a restricted unit's tooltip anyway. Blizzard's
-- lines stay as they are; TinyTooltip only adds what can be shown without reading the hidden values.
function addon:StylesRestricted()
    return self.db.general.restrictedTooltips and true or false
end

-- Runs one experimental step. An error skips that step instead of breaking the tooltip, and is
-- printed once per session so it can be reported.
local reported = false
function addon:TryRestricted(func, ...)
    local ok, err = pcall(func, ...)
    if (ok) then return true end
    if (not reported) then
        reported = true
        if (issecret(err)) then err = "hidden error" end
        print("|cff00ccffTinyTooltip:|r " .. self.L["restricted.error"] .. " " .. tostring(err))
    end
    return false
end

-- The unit on a unit tooltip. Its token comes from the GUID, so for a restricted unit it is secret
-- or missing; then use the token the tooltip was made with, the hovered frame's, or the mouseover.
function addon:GetTooltipUnit(tip)
    local unit = select(2, tip:GetUnit())
    if (unit and not issecret(unit)) then return unit end
    if (tip ~= GameTooltip) then return end
    local info = tip.GetPrimaryTooltipInfo and tip:GetPrimaryTooltipInfo()
    -- a readable GUID without a token is some other unit, not a restricted one
    local guid = info and info.tooltipData and info.tooltipData.guid
    if (guid and not issecret(guid)) then return end
    if (info and nosecret(info.getterName) == "GetUnit") then
        local token = info.getterArgs and nosecret(info.getterArgs[1])
        if (type(token) == "string" and UnitExists(token)) then return token end
    end
    if (UnitExists("mouseover")) then return "mouseover" end
end

-- Colour for a restricted unit: a colour function's name or a hex colour. Returns nil for "default".
-- The class colour can be secret: only pass it on to a colour setter.
function addon:GetRestrictedColor(key, unit)
    if (key == "class") then
        local class = select(2, UnitClass(unit))
        if (not class) then return end
        if (not issecret(class)) then return self.colorfunc.class({ class = class }) end
        local color = C_ClassColor.GetClassColor(class)
        if (color) then return color.r, color.g, color.b end
    elseif (key == "level" or key == "reaction" or key == "selection" or key == "faction") then
        local raw = {
            unit = unit,
            effectiveLevel = nosecret(UnitEffectiveLevel(unit)) or nosecret(UnitLevel(unit)) or 0,
            reaction = nosecret(UnitReaction(unit, "player")),
            factionGroup = nosecret((UnitFactionGroup(unit))),
        }
        local r, g, b = self.colorfunc[key](raw)
        return r, g, b
    elseif (type(key) == "string" and key ~= "default") then
        return self:GetRGBColor(key)
    end
end

-- 全信息
local t = {}
function addon:GetUnitInfo(unit)
    local firstName = UnitName(unit)
    local name, realm = compat.UnitNameAndRealm(unit)
    local pvpName = UnitPVPName(unit)
    local gender = UnitSex(unit)
    local level = UnitLevel(unit)
    local effectiveLevel = UnitEffectiveLevel(unit)
    local raceName, race = UnitRace(unit)
    local className, class = UnitClass(unit)
    local factionGroup, factionName = UnitFactionGroup(unit)
    local reaction = UnitReaction(unit, "player")
    local guildName, guildRank, guildIndex, guildRealm = GetGuildInfo(unit)
    local classif = UnitClassification(unit)
    local role = nosecret(UnitGroupRolesAssigned(unit))

    t.raidIcon     = self:GetRaidIcon(unit)
    t.pvpIcon      = self:GetPVPIcon(unit)
    t.factionIcon  = self:GetFactionIcon(factionGroup)
    t.classIcon    = self:GetClassIcon(class)
    t.roleIcon     = self:GetRoleIcon(unit)
    t.questIcon    = self:GetQuestBossIcon(unit)
    t.friendIcon   = self:GetFriendIcon(unit)
    --t.battlepetIcon = self:GetBattlePet(unit)
    t.factionName  = factionName
    t.role         = role ~= "NONE" and role
    t.name         = name
    t.gender       = self:GetGender(gender)
    -- Forever has no realm in unit names, so don't print the own realm after every player
    t.realm        = realm or (not compat.hasSurnames and GetRealmName()) or nil
    t.levelValue   = level >= 0 and level or "??"
    t.gearScore    = self:GetUnitGearscore(unit)
    t.className    = className
    t.raceName     = raceName
    t.guildName    = guildName
    t.guildRank    = guildRank
    t.guildIndex   = guildName and guildIndex
    t.guildRealm   = guildRealm
    t.statusAFK    = nosecret(UnitIsAFK(unit)) and AFK
    t.statusDND    = nosecret(UnitIsDND(unit)) and DND
    t.statusDC     = not UnitIsConnected(unit) and OFFLINE
    t.reactionName = reaction and _G["FACTION_STANDING_LABEL"..reaction]
    t.creature     = UnitCreatureType(unit)
    t.classifBoss  = (level==-1 or classif == "worldboss") and BOSS
    t.classifElite = classif == "elite" and ELITE
    t.classifRare  = (classif == "rare" or classif == "rareelite") and RARE
    t.isPlayer     = UnitIsPlayer(unit) and PLAYER
    t.moveSpeed    = self:GetUnitSpeed(unit)
    t.zone         = self:GetZone(unit)
    t.unit         = unit                     --unit
    t.level        = level                    --1~123|-1
    t.effectiveLevel = effectiveLevel or level
    t.race         = race                     --nil|NightElf|Troll...
    t.class        = class                    --DRUID|HUNTER...
    t.factionGroup = factionGroup             --Alliance|Horde|Neutral
    t.reaction     = reaction                 --nil|1|2|3|4|5|6|7|8
    t.classif      = classif                  --normal|worldboss|elite|rare|rareelite
    t.title, t.titleIsPrefix = self:GetTitle(name, pvpName)
    -- Forever: the PvP name may carry only the first name ("Private Steven")
    if (not t.title and pvpName and firstName ~= name and not strfind(pvpName, name, 1, true)) then
        t.title, t.titleIsPrefix = self:GetTitle(firstName, pvpName)
    end
    if (t.classifBoss) then t.classifElite = false end
    return t
end

-- Filter
function addon:CheckFilter(config, raw)
    if (self.db.general.altShowAll and (IsAltKeyDown() or IsControlKeyDown())) then return true end
    if (not config.enable) then return end
    if (config.filter == "" or config.filter == "none") then
        return true
    end
    if (config.filter) then
        local key, oppo, func
        key = strsplit(":", config.filter)
        key, oppo = key:gsub("not%s+", "")
        func = self.filterfunc[key]
        if (func) then
            local res = func(raw, select(2,strsplit(":", config.filter)))
            if (oppo > 0) then
                return not res
            else
                return res
            end
        end
    end
    return true
end

-- 格式化數據
function addon:FormatData(value, config, raw)
    local color, wildcard = config.color, config.wildcard
    if (self.colorfunc[color]) then
        color = select(4, self.colorfunc[color](raw))
    end
    if (color == "" or color == "default" or color == "none") then
        return (wildcard):format(value)
    else
        if (type(color)=="table") then color = self:GetHexColor(color) end
        return ("|cff"..color..wildcard.."|r"):format(value)
    end
end

-- 獲取數據
function addon:GetUnitData(unit, elements, raw)
    local data = {}
    local config, name, title
    if (not raw) then
        raw = self:GetUnitInfo(unit)
    end
    for i, v in ipairs(elements) do
        data[i] = {}
        for ii, e in ipairs(v) do
            config = elements[e]
            if (self:CheckFilter(config, raw) and raw[e]) then
                if (e == "name") then name = #data[i]+1 end   --name位置
                if (e == "title") then title = #data[i]+1 end --title位置
                if (config.color and config.wildcard) then
                    if (e == "title" and name == #data[i] and raw.titleIsPrefix) then
                        tinsert(data[i], name, self:FormatData(raw[e], config, raw))
                    elseif (e == "name" and title == #data[i] and not raw.titleIsPrefix) then
                        tinsert(data[i], title, self:FormatData(raw[e], config, raw))
                    else
                        tinsert(data[i], self:FormatData(raw[e], config, raw))
                    end
                else
                    tinsert(data[i], raw[e])
                end
            end
        end
    end
    for i = #data, 1, -1 do
        if (not data[i][1]) then tremove(data, i) end
    end
    return data
end


addon.filterfunc, addon.colorfunc = {}, {}

addon.colorfunc.class = function(raw)
    if (CUSTOM_CLASS_COLORS) then
        local color = CUSTOM_CLASS_COLORS[raw.class]
        if color then
            return color.r, color.g, color.b, addon:GetHexColor(color.r, color.g, color.b)
        end
        return 1, 1, 1, "ffffff"
    end
    local r, g, b = GetClassColor(raw.class)
    return r, g, b, addon:GetHexColor(r, g, b)
end

addon.colorfunc.level = function(raw)
    local level = raw.effectiveLevel > 0 and raw.effectiveLevel or 999
    local getColor = GetCreatureDifficultyColor or GetQuestDifficultyColor or compat.GetDifficultyColor
    local color = getColor(level)
    return color.r, color.g, color.b, addon:GetHexColor(color)
end

addon.colorfunc.reaction = function(raw)
    local color = FACTION_BAR_COLORS[raw.reaction or 4]
    return color.r, color.g, color.b, addon:GetHexColor(color)
end

addon.colorfunc.itemQuality = function(raw)
    local color = ITEM_QUALITY_COLORS[raw.itemQuality or 0]
    return color.r, color.g, color.b, addon:GetHexColor(color)
end

addon.colorfunc.selection = function(raw)
    local r, g, b = UnitSelectionColor(raw.unit)
    return r, g, b, addon:GetHexColor(r, g, b)
end

addon.colorfunc.faction = function(raw)
    if (raw.factionGroup == "Neutral") then
        return 0.9, 0.7, 0, "e5b200"
    elseif (raw.factionGroup == UnitFactionGroup("player")) then
        return 0, 1, 0.2, "00cc33"
    else
        return 1, 0.2, 0, "dd3300"
    end
end

addon.colorfunc.score = function(raw)
    if LibGS then
        local color = LibGS:GetScoreColor(raw.gearScore)
        return color.r, color.g, color.b, addon:GetHexColor(color)
    else
        return 0.1, 0.1, 0.1, "1a1a1a"
    end
end

addon.filterfunc.reaction6 = function(raw, reaction)
    return (raw.reaction or 4) >= 6
end

addon.filterfunc.reaction5 = function(raw, reaction)
    return (raw.reaction or 4) >= 5
end

addon.filterfunc.reaction = function(raw, reaction)
    return (raw.reaction or 4) >= (tonumber(reaction) or 5)
end

addon.filterfunc.inraid = function(raw)
    return IsInRaid()
end

addon.filterfunc.incombat = function(raw)
    return InCombatLockdown()
end

addon.filterfunc.samerealm = function(raw)
    return raw.realm == GetRealmName()
end

-- LE_REALM_RELATION_COALESCED isn't defined on Forever (2 = connected realm)
local REALM_RELATION_COALESCED = LE_REALM_RELATION_COALESCED or 2
addon.filterfunc.samecrossrealm = function(raw)
    return nosecret(UnitRealmRelationship(raw.unit)) ~= REALM_RELATION_COALESCED
end

addon.filterfunc.inpvp = function(raw)
    return select(2, IsInInstance()) == "pvp"
end

addon.filterfunc.inarena = function(raw)
    return select(2, IsInInstance()) == "arena"
end

addon.filterfunc.ininstance = function(raw)
    return IsInInstance()
end

addon.filterfunc.sameguild = function(raw)
    local name, _, _, server = GetGuildInfo("player")
    if (name and name == raw.guildName and server == raw.guildRealm) then
        return true
    end
end

addon.filterfunc.samefaction = function(raw)
    if (raw.factionGroup == UnitFactionGroup("player")) then
        return true
    end
end

LibEvent:attachTrigger("tooltip.scale", function(self, frame, scale)
    frame:SetScale(tonumber(scale) or 1)  -- older versions saved the slider value as a string
end)

-- keep Blizzard's ANCHOR_NONE owner; AnchorCursor (Anchor.lua) moves the tooltip with the cursor
LibEvent:attachTrigger("tooltip.anchor.cursor", function(self, frame, parent)
    if (frame:GetAnchorType() ~= "ANCHOR_NONE") then
        frame:SetOwner(parent, "ANCHOR_NONE")
    end
end)

LibEvent:attachTrigger("tooltip.anchor.cursor.right", function(self, frame, parent, offsetX, offsetY)
    frame:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", tonumber(offsetX) or 30, tonumber(offsetY) or -12)
end)

LibEvent:attachTrigger("tooltip.anchor.static", function(self, frame, parent, offsetX, offsetY, anchorPoint)
    local anchor = select(2, frame:GetPoint())
    -- modern clients anchor the default tooltip to an Edit Mode container, not UIParent
    if (anchor == UIParent or (anchor and (anchor == GameTooltipDefaultContainer or anchor == SharedTooltipDefaultContainer))) then
        frame:ClearAllPoints()
        frame:SetPoint(anchorPoint or "BOTTOMRIGHT", UIParent, anchorPoint or "BOTTOMRIGHT", tonumber(offsetX) or (-CONTAINER_OFFSET_X-13), tonumber(offsetY) or CONTAINER_OFFSET_Y)
    end
end)

-- keep the tooltip in Blizzard's default tooltip area, but pinned by the chosen corner
-- (a top corner hangs down from the area, a bottom corner grows up from it)
LibEvent:attachTrigger("tooltip.anchor.default.corner", function(self, frame, parent, corner)
    local _, relTo = frame:GetPoint(1)
    if (issecret(relTo)) then return end
    relTo = relTo or GameTooltipDefaultContainer or UIParent
    frame:ClearAllPoints()
    frame:SetPoint(corner, relTo, corner, 0, 0)
end)

LibEvent:attachTrigger("tooltip.anchor.none", function(self, frame, parent)
    frame:SetOwner(parent, "ANCHOR_NONE")
    frame:Hide()
end)

LibEvent:attachTrigger("tooltip.style.mask", function(self, frame, boolean)
    LibEvent:trigger("tooltip.style.init", frame)
    frame.style.mask:SetShown(boolean)
end)

LibEvent:attachTrigger("tooltip.style.background", function(self, frame, r, g, b, a)
    LibEvent:trigger("tooltip.style.init", frame)
    local rr, gg, bb, aa = frame.style:GetBackdropColor()
    -- once a secret colour was set, the frame's colour reads as secret from then on: don't compare
    if (compat.anysecret(r, g, b, rr, gg, bb, aa)) then
        if (frame.SetBackdrop) then frame:SetBackdrop(nil) end
        if (r) then frame.style:SetBackdropColor(r, g, b, a or 1) end
        return
    end
    if (rr ~= r or gg ~= g or bb ~= b or aa ~= a) then
        if (frame.SetBackdrop) then frame:SetBackdrop(nil) end
        frame.style:SetBackdropColor(r or rr, g or gg, b or bb, a or aa)
    end
end)

LibEvent:attachTrigger("tooltip.style.bgfile", function(self, frame, bgvalue)
    LibEvent:trigger("tooltip.style.init", frame)
    local bgfile = addon:GetBgFile(bgvalue)
    local backdrop = frame.style:GetBackdrop()
    local r, g, b, a = frame.style:GetBackdropColor()
    local rr, gg, bb, aa = frame.style:GetBackdropBorderColor()
    if (backdrop.bgFile ~= bgfile) then
        backdrop.bgFile = bgfile
        frame.style:SetBackdrop(backdrop)
        frame.style:SetBackdropColor(r, g, b, a)
        frame.style:SetBackdropBorderColor(rr, gg, bb, aa)
    end
end)

LibEvent:attachTrigger("tooltip.style.border.size", function(self, frame, size)
    LibEvent:trigger("tooltip.style.init", frame)
    local backdrop = frame.style:GetBackdrop()
    local r, g, b, a = frame.style:GetBackdropColor()
    if (backdrop.edgeFile == "Interface\\Buttons\\WHITE8X8") then
        backdrop.edgeSize = size
        backdrop.insets.top = size
        backdrop.insets.left = size
        backdrop.insets.right = size
        backdrop.insets.bottom = size
        frame.style:SetBackdrop(backdrop)
        frame.style:SetBackdropColor(r, g, b, a)
        frame.style.inside:SetPoint("TOPLEFT", frame.style, "TOPLEFT", size, -size)
        frame.style.inside:SetPoint("BOTTOMRIGHT", frame.style, "BOTTOMRIGHT", -size, size)
    end
end)

LibEvent:attachTrigger("tooltip.style.border.corner", function(self, frame, corner)
    LibEvent:trigger("tooltip.style.init", frame)
    local backdrop = frame.style:GetBackdrop()
    local r, g, b, a = frame.style:GetBackdropColor()
    if (corner == "angular") then
        backdrop.edgeFile = "Interface\\Buttons\\WHITE8X8"
        backdrop.edgeSize = min(backdrop.edgeSize, 6)
        frame.style.mask:SetPoint("TOPLEFT", 1, -1)
        frame.style.mask:SetPoint("BOTTOMRIGHT", frame.style, "TOPRIGHT", -1, -32)
        frame.style.outside:Show()
        frame.style.inside:Show()
        frame.style.inside:SetPoint("TOPLEFT", frame.style, "TOPLEFT", backdrop.edgeSize, -backdrop.edgeSize)
        frame.style.inside:SetPoint("BOTTOMRIGHT", frame.style, "BOTTOMRIGHT", -backdrop.edgeSize, backdrop.edgeSize)
    elseif (LibMedia and LibMedia:IsValid("border", corner)) then
        backdrop.edgeFile = LibMedia:Fetch("border", corner)
        backdrop.edgeSize = 14
        backdrop.insets.top = 3
        backdrop.insets.left = 3
        backdrop.insets.right = 3
        backdrop.insets.bottom = 3
        frame.style.mask:SetPoint("TOPLEFT", 3, -3)
        frame.style.mask:SetPoint("BOTTOMRIGHT", frame.style, "TOPRIGHT", -3, -32)
        frame.style.inside:Hide()
        frame.style.outside:Hide()
    else
        backdrop.edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border"
        backdrop.edgeSize = 14
        backdrop.insets.top = 3
        backdrop.insets.left = 3
        backdrop.insets.right = 3
        backdrop.insets.bottom = 3
        frame.style.mask:SetPoint("TOPLEFT", 3, -3)
        frame.style.mask:SetPoint("BOTTOMRIGHT", frame.style, "TOPRIGHT", -3, -32)
        frame.style.inside:Hide()
        frame.style.outside:Hide()
    end
    frame.style:SetBackdrop(backdrop)
    frame.style:SetBackdropColor(r, g, b, a)
end)

LibEvent:attachTrigger("tooltip.style.border.color", function(self, frame, r, g, b, a)
    LibEvent:trigger("tooltip.style.init", frame)
    local rr, gg, bb, aa = frame.style:GetBackdropBorderColor()
    if (compat.anysecret(r, g, b, rr, gg, bb, aa)) then
        if (frame.SetBackdrop) then frame:SetBackdrop(nil) end
        if (r) then frame.style:SetBackdropBorderColor(r, g, b, a or 1) end
        return
    end
    if (rr ~= r or gg ~= g or bb ~= b or aa ~= a) then
        if (frame.SetBackdrop) then frame:SetBackdrop(nil) end
        frame.style:SetBackdropBorderColor(r or rr, g or gg, b or bb, a or aa)
    end
end)

local defaultHeaderFont, defaultHeaderSize, defaultHeaderFlag = GameTooltipHeaderText:GetFont()
LibEvent:attachTrigger("tooltip.style.font.header", function(self, frame, fontObject, fontSize, fontFlag)
    local font, size, flag = GameTooltipHeaderText:GetFont()
    if (fontObject == "default" and fontSize == "default" and fontFlag == "default") then
        if (size == defaultHeaderSize and flag == defaultHeaderFlag) then
            return
        end
    end
    font = addon:GetFont(fontObject, defaultHeaderFont)
    if (fontSize == "default") then
        size = defaultHeaderSize
    elseif (type(fontSize) == "number") then
        size = fontSize
    end
    if (fontFlag == "default") then
        flag = defaultHeaderFlag
    else
        flag = fontFlag or flag
    end
    GameTooltipHeaderText:SetFont(font, size, compat.FontFlag(flag))
end)

local defaultBodyFont, defaultBodySize, defaultBodyFlag = GameTooltipText:GetFont()
LibEvent:attachTrigger("tooltip.style.font.body", function(self, frame, fontObject, fontSize, fontFlag)
    local font, size, flag = GameTooltipText:GetFont()
    font = addon:GetFont(fontObject, defaultBodyFont)
    if (fontSize == "default") then
        size = defaultBodySize
    elseif (type(fontSize) == "number") then
        size = fontSize
    end
    if (fontFlag == "default") then
        flag = defaultBodyFlag
    else
        flag = fontFlag or flag
    end
    GameTooltipText:SetFont(font, size, compat.FontFlag(flag))
end)

LibEvent:attachTrigger("tooltip.statusbar.height", function(self, height)
    GameTooltipStatusBar:SetHeight(height or 12)
end)

LibEvent:attachTrigger("tooltip.statusbar.text", function(self, boolean)
    GameTooltipStatusBar.forceHideText = not boolean
end)

LibEvent:attachTrigger("tooltip.statusbar.font", function(self, font, size, flag)
    if (not GameTooltipStatusBar.TextString) then return end
    local origFont, origSize, origFlag = GameTooltipStatusBar.TextString:GetFont()
    font = addon:GetFont(font, NumberFontNormal:GetFont())
    if (flag == "default") then flag = "THINOUTLINE" end
    if (font ~= origFont or size ~= origSize or flag ~= origFlag) then
        GameTooltipStatusBar.TextString:SetFont(font or origFont, size or origSize, compat.FontFlag(flag or origFlag))
    end
end)

LibEvent:attachTrigger("tooltip.statusbar.texture", function(self, bgvalue)
    GameTooltipStatusBar:SetStatusBarTexture(addon:GetBarFile(bgvalue))
end)

LibEvent:attachTrigger("tooltip.statusbar.position", function(self, position, offsetX, offsetY)
    LibEvent:trigger("tooltip.style.init", GameTooltip)
    GameTooltip.style:ClearAllPoints()
    GameTooltipStatusBar:ClearAllPoints()
    local backdrop = GameTooltip.style:GetBackdrop()
    if (not GameTooltipStatusBar:IsShown()) then position = "" end
    if (position == "bottom") then
        local offset = backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border" and 5 or backdrop.edgeSize + 1
        if (not offsetX or offsetX == 0) then offsetX = offset end
        if (not offsetY or offsetY == 0) then offsetY = -offset end
        GameTooltipStatusBar:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", offsetX, 2)
        GameTooltipStatusBar:SetPoint("TOPRIGHT", GameTooltip, "BOTTOMRIGHT", -offsetX, 2)
        GameTooltip.style:SetPoint("TOPLEFT")
        GameTooltip.style:SetPoint("BOTTOMRIGHT", GameTooltipStatusBar, "BOTTOMRIGHT", offsetX, offsetY)
    elseif (position == "top") then
        local offset = backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border" and 4 or backdrop.edgeSize
        if (not offsetX or offsetX == 0) then offsetX = offset end
        if (not offsetY or offsetY == 0) then offsetY = offset end
        GameTooltipStatusBar:SetPoint("BOTTOMLEFT", GameTooltip, "TOPLEFT", offsetX, -4)
        GameTooltipStatusBar:SetPoint("BOTTOMRIGHT", GameTooltip, "TOPRIGHT", -offsetX, -4)
        GameTooltip.style:SetPoint("TOPLEFT", GameTooltipStatusBar, "TOPLEFT", -offsetX, offsetY)
        GameTooltip.style:SetPoint("BOTTOMRIGHT")
    else
        local offset = backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border" and 2 or 0
        GameTooltipStatusBar:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", offset, -1)
        GameTooltipStatusBar:SetPoint("TOPRIGHT", GameTooltip, "BOTTOMRIGHT", -offset, -1)
        GameTooltip.style:SetAllPoints()
    end
end)

LibEvent:attachTrigger("tooltip.style.init", function(self, tip)
    if (not tip or tip.style) then return end
    local backdrop = {
        bgFile   = "Interface\\RaidFrame\\UI-RaidFrame-GroupBg",
        insets   = {left = 3, right = 3, top = 3, bottom = 3},
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
    }
    if tip.SetBackdrop then
        tip:SetBackdrop(nil)
    elseif tip.NineSlice then
        tip.NineSlice:Hide()
    end
    tip.style = CreateFrame("Frame", nil, tip, BackdropTemplateMixin and "BackdropTemplate" or nil)
    tip.style:SetFrameLevel(tip:GetFrameLevel())
    tip.style:SetAllPoints()
    tip.style:SetBackdrop(backdrop)
    tip.style:SetBackdropColor(0, 0, 0, 0.9)
    tip.style:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.8)
    tip.style.inside = CreateFrame("Frame", nil, tip.style, BackdropTemplateMixin and "BackdropTemplate" or nil)
    tip.style.inside:SetBackdrop({edgeSize=1,edgeFile="Interface\\Buttons\\WHITE8X8"})
    tip.style.inside:SetPoint("TOPLEFT", tip.style, "TOPLEFT", 1, -1)
    tip.style.inside:SetPoint("BOTTOMRIGHT", tip.style, "BOTTOMRIGHT", -1, 1)
    tip.style.inside:SetBackdropBorderColor(0.1, 0.1, 0.1, 0.8)
    tip.style.inside:Hide()
    tip.style.outside = CreateFrame("Frame", nil, tip.style, BackdropTemplateMixin and "BackdropTemplate" or nil)
    tip.style.outside:SetBackdrop({edgeSize=1,edgeFile="Interface\\Buttons\\WHITE8X8"})
    tip.style.outside:SetPoint("TOPLEFT", tip.style, "TOPLEFT", -1, 1)
    tip.style.outside:SetPoint("BOTTOMRIGHT", tip.style, "BOTTOMRIGHT", 1, -1)
    tip.style.outside:SetBackdropBorderColor(0, 0, 0, 0.5)
    tip.style.outside:Hide()
    tip.style.mask = tip.style:CreateTexture(nil, "OVERLAY")
    tip.style.mask:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    tip.style.mask:SetPoint("TOPLEFT", 3, -3)
    tip.style.mask:SetPoint("BOTTOMRIGHT", tip.style, "TOPRIGHT", -3, -32)
    tip.style.mask:SetBlendMode("ADD")
    if tip.style.mask.SetGradientAlpha then
        tip.style.mask:SetGradientAlpha("VERTICAL", 0, 0, 0, 0, 0.9, 0.9, 0.9, 0.4)
    else
        local minColor, maxColor = CreateColor(0, 0, 0, 0), CreateColor(0.9, 0.9, 0.9, 0.4)
        tip.style.mask:SetGradient("VERTICAL", minColor, maxColor)
    end
    tip.style.mask:Hide()
    tip:HookScript("OnShow", function(self) LibEvent:trigger("tooltip:show", self) end)
    tip:HookScript("OnHide", function(self) LibEvent:trigger("tooltip:hide", self) end)
    -- unit/item/spell hooks are registered once below via TooltipDataProcessor
    if (tip:HasScript("OnTooltipCleared")) then
        tip:HookScript("OnTooltipCleared", function(self) LibEvent:trigger("tooltip:cleared", self) end)
    end
    if (tip:HasScript("OnTooltipSetQuest")) then
        tip:HookScript("OnTooltipSetQuest", function(self) LibEvent:trigger("tooltip:quest", self) end)
    end
    if (tip == GameTooltip or tip.identity == "diy") then
        tip.GetBackdrop = function(self) return self.style:GetBackdrop() end
        tip.GetBackdropColor = function(self) return self.style:GetBackdropColor() end
        tip.GetBackdropBorderColor = function(self) return self.style:GetBackdropBorderColor() end
        if (not tip.BigFactionIcon) then
            tip.BigFactionIcon = tip:CreateTexture(nil, "OVERLAY")
            tip.BigFactionIcon:SetPoint("TOPRIGHT", tip, "TOPRIGHT", 18, 0)
            tip.BigFactionIcon:SetBlendMode("ADD")
            tip.BigFactionIcon:SetScale(0.24)
            tip.BigFactionIcon:SetAlpha(0.40)
        end
    end
    if (tip.DisableDrawLayer) then
        tip:DisableDrawLayer("BACKGROUND")
    end
    LibEvent:trigger("tooltip:init", tip)
    for _, v in pairs(addon.tooltips) do
        if (tip == v) then return end
    end
    addon.tooltips[#addon.tooltips+1] = tip
end)

-- Tooltip content hooks (OnTooltipSetUnit/Item/Spell no longer exist on this client).
-- Only tooltips TinyTooltip has styled (tip.style) are touched.
local function IsStyled(tip)
    return tip and tip.style and not (tip.IsForbidden and tip:IsForbidden())
end

-- /tt debug: print the next unit tooltip's lines before and after TinyTooltip edits them,
-- and again half a second later, to see the client's default layout.
local function DebugText(v)
    if (v == nil) then return "nil" end
    if (issecret(v)) then return "<secret>" end
    return (tostring(v):gsub("|", "||"))
end

function addon:DumpTooltip(tip, label, data)
    print(format("|cff00ccffTinyTooltip debug (%s): %d lines|r", label, tip:NumLines()))
    for i = 1, tip:NumLines() do
        local left = _G[tip:GetName() .. "TextLeft" .. i]
        local right = _G[tip:GetName() .. "TextRight" .. i]
        print(format("  %d: [%s] [%s]%s", i, DebugText(left:GetText()), DebugText(right and right:GetText()),
            left:IsShown() and "" or " (hidden)"))
    end
    if (data and data.lines) then
        for i, line in ipairs(data.lines) do
            print(format("  data %d: type=%s line=%s [%s]", i, DebugText(line.type), DebugText(line.lineIndex), DebugText(line.leftText)))
        end
    end
end

compat.AddTooltipPostCall("Unit", "OnTooltipSetUnit", function(self, data)
    if (not IsStyled(self) or not self.GetUnit) then return end
    self.tinyUnitRows = nil  -- set again by Unit.lua for unit tooltips TinyTooltip rewrites
    self.tinyRestrictedUnit = nil
    local experimental = addon:StylesRestricted()
    local unit
    if (experimental) then
        addon:TryRestricted(function() unit = addon:GetTooltipUnit(self) end)
    else
        unit = select(2, self:GetUnit())
    end
    local line1 = self:GetName() and _G[self:GetName() .. "TextLeft1"]
    if (not unit or not line1) then return end
    local restricted = addon:IsUnitRestricted(unit) or issecret(line1:GetText())
    if (restricted and not experimental) then return end
    local debug = addon.debugNextUnit and self == GameTooltip
    if (debug) then
        addon.debugNextUnit = false
        if (restricted) then print("|cff00ccffTinyTooltip debug:|r the game hides this unit's details (experimental styling)") end
        print(format("|cff00ccffTinyTooltip debug:|r unit=%s class=[%s] creature=[%s] classif=[%s] LEVEL=[%s] PVP=[%s]",
            DebugText(unit), DebugText(UnitClass(unit)), DebugText(UnitCreatureType(unit)),
            DebugText(UnitClassification(unit)), DebugText(LEVEL), DebugText(PVP)))
        addon:DumpTooltip(self, "default", data)
    end
    if (restricted) then
        self.tinyRestrictedUnit = unit
        LibEvent:trigger("tooltip:unit:restricted", self, unit)
    else
        LibEvent:trigger("tooltip:unit", self, unit)
    end
    if (debug) then
        addon:DumpTooltip(self, "TinyTooltip")
        C_Timer.After(0.5, function() addon:DumpTooltip(self, "0.5s later") end)
    end
end)

compat.AddTooltipPostCall("Item", "OnTooltipSetItem", function(self)
    if (not IsStyled(self) or not self.GetItem) then return end
    local link = nosecret(select(2, self:GetItem()))
    if (not link) then return end
    LibEvent:trigger("tooltip:item", self, link)
end)

compat.AddTooltipPostCall("Spell", "OnTooltipSetSpell", function(self, data)
    if (not IsStyled(self)) then return end
    local id = data and nosecret(data.id)
    LibEvent:trigger("tooltip:spell", self, id)
end)

if (SharedTooltip_SetBackdropStyle) then
    hooksecurefunc("SharedTooltip_SetBackdropStyle", function(self, style, embedded)
        if (self.style) then
            if self.SetBackdrop then
                self:SetBackdrop(nil)
            elseif self.NineSlice then
                self.NineSlice:Hide()
            end
        end
    end)
end

LibEvent:attachTrigger("TINYTOOLTIP_GENERAL_INIT", function(self)
    LibEvent:trigger("tooltip.style.font.header", GameTooltip, addon.db.general.headerFont, addon.db.general.headerFontSize, addon.db.general.headerFontFlag)
    LibEvent:trigger("tooltip.style.font.body", GameTooltip, addon.db.general.bodyFont, addon.db.general.bodyFontSize, addon.db.general.bodyFontFlag)
    LibEvent:trigger("tooltip.statusbar.height", addon.db.general.statusbarHeight)
    LibEvent:trigger("tooltip.statusbar.text", addon.db.general.statusbarText)
    LibEvent:trigger("tooltip.statusbar.font", addon.db.general.statusbarFont, addon.db.general.statusbarFontSize, addon.db.general.statusbarFontFlag)
    LibEvent:trigger("tooltip.statusbar.texture", addon.db.general.statusbarTexture)
    for _, tip in pairs(addon.tooltips) do
        LibEvent:trigger("tooltip.style.init", tip)
        LibEvent:trigger("tooltip.scale", tip, addon.db.general.scale)
        LibEvent:trigger("tooltip.style.mask", tip, addon.db.general.mask)
        LibEvent:trigger("tooltip.style.bgfile", tip, addon.db.general.bgfile)
        LibEvent:trigger("tooltip.style.border.corner", tip, addon.db.general.borderCorner)
        LibEvent:trigger("tooltip.style.border.size", tip, addon.db.general.borderSize)
        LibEvent:trigger("tooltip.style.border.color", tip, unpack(addon.db.general.borderColor))
        LibEvent:trigger("tooltip.style.background", tip, unpack(addon.db.general.background))
    end
end)

hooksecurefunc("GameTooltip_SetDefaultAnchor", function(self, parent)
    LibEvent:trigger("tooltip:anchor", self, parent)
end)

-- Blizzard fades GameTooltip out when the mouse leaves a world object or a unit frame: it stays
-- fully visible for 1 s, then fades for 1 s. Hide it at once unless the Fade Out option is on.
-- Cursor-anchored tooltips are already hidden by then, but FadeOut leaves them flagged as shown
-- (empty) until the next hover; Hide clears that too.
if (GameTooltip.FadeOut) then
    hooksecurefunc(GameTooltip, "FadeOut", function(self)
        if (not addon.db.general.fadeOut) then self:Hide() end
    end)
end

-- tooltip:init
-- tooltip:anchor
-- tooltip:show
-- tooltip:hide
-- tooltip:unit
-- tooltip:item
-- tooltip:spell
-- tooltip:quest
-- tooltip:cleared
