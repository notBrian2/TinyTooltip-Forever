
local LibEvent = LibStub:GetLibrary("LibEvent.7000")

local YOU = YOU
local NONE = NONE
local EMPTY = EMPTY
local TARGET = TARGET
local TOOLTIP_UPDATE_TIME = TOOLTIP_UPDATE_TIME or 0.2

local addon = TinyTooltip
local compat = select(2, ...).compat
local nosecret = compat.nosecret

local function GetTargetString(unit)
    if (not UnitExists(unit) or addon:IsUnitRestricted(unit)) then return end
    local name = compat.UnitNameAndRealm(unit)
    local icon = addon:GetRaidIcon(unit) or ""
    if nosecret(UnitIsUnit(unit, "player")) then
        return format("|cffff3333>>%s<<|r", strupper(YOU))
    elseif UnitIsPlayer(unit) then
        local class = select(2, UnitClass(unit))
        local colorCode = select(4, GetClassColor(class))
        return format("%s|c%s%s|r", icon, colorCode, name)
    elseif UnitIsOtherPlayersPet(unit) then
        return format("%s|cff%s<%s>|r", icon, addon:GetHexColor(GameTooltip_UnitColor(unit)), name)
    else
        return format("%s|cff%s[%s]|r", icon, addon:GetHexColor(GameTooltip_UnitColor(unit)), name)
    end
end

-- True when the tooltip shows the mouseover unit (not an item or spell while a unit is moused over)
local function ShowsMouseover(tip)
    if (tip.tinyRestrictedUnit) then
        if (tip.tinyRestrictedUnit == "mouseover") then return true end
        -- hovering a unit frame also makes its unit the mouseover, so a hidden answer counts as yes
        local same = UnitIsUnit(tip.tinyRestrictedUnit, "mouseover")
        return compat.issecret(same) or same
    end
    local unit = select(2, tip:GetUnit())
    if (not unit or compat.issecret(unit)) then return false end
    return unit == "mouseover" or nosecret(UnitIsUnit(unit, "mouseover"))
end

-- Experimental: the target's name is hidden from addons, but a font string can still show it. The
-- line can't be found by its text afterwards, so tip.tinyTargetLine remembers which one it is.
local function ShowRestrictedTarget(tip)
    local unit = "mouseovertarget"
    local ok, name = pcall(compat.UnitNameAndRealm, unit)
    if (not ok or not name) then name = UnitName(unit) end
    if (not name) then return end
    local r, g, b = addon:GetRestrictedColor(UnitIsPlayer(unit) and "class" or "reaction", unit)
    local index = tip.tinyTargetLine or select(2, addon:FindLine(tip, "^"..TARGET..":"))
    if (not index) then
        tip:AddLine(" ")
        index = tip:NumLines()
    end
    tip.tinyTargetLine = index
    local line = _G[tip:GetName() .. "TextLeft" .. index]
    line:SetFormattedText("|cffffd200%s:|r %s", TARGET, name)
    if (r) then line:SetTextColor(r, g, b) end
    tip:Show()
end

-- Text that was hidden once makes the line read as hidden from then on; ClearText undoes that, so
-- the next tooltip's line can be read again.
local function ForgetTargetLine(tip)
    local index = tip.tinyTargetLine
    if (not index) then return end
    tip.tinyTargetLine = nil
    local line = _G[tip:GetName() .. "TextLeft" .. index]
    if (line and line.ClearText) then line:ClearText() end
end

LibEvent:attachTrigger("tooltip:cleared, tooltip:hide", function(self, tip)
    if (tip.tinyTargetLine) then addon:TryRestricted(ForgetTargetLine, tip) end
end)

local function UpdateTargetLine(tip)
    if (not UnitExists("mouseover")) then return end
    local experimental = addon:StylesRestricted()
    if (addon:IsUnitRestricted("mouseover") and not experimental) then return end
    if (not ShowsMouseover(tip)) then return end
    if (addon.db.unit.player.showTarget and UnitIsPlayer("mouseover"))
        or (addon.db.unit.npc.showTarget and not UnitIsPlayer("mouseover")) then
        if (experimental and UnitExists("mouseovertarget") and addon:IsUnitRestricted("mouseovertarget")) then
            addon:TryRestricted(ShowRestrictedTarget, tip)
            return
        end
        local text = GetTargetString("mouseovertarget")
        if (tip.tinyTargetLine) then
            -- the hidden target is gone or changed to one that can be read: reuse its line
            local shown = _G[tip:GetName() .. "TextLeft" .. tip.tinyTargetLine]
            shown:SetTextColor(1, 0.82, 0)
            shown:SetText(text and format("%s: %s", TARGET, text) or nil)
            tip:Show()
            return
        end
        local line = addon:FindLine(tip, "^"..TARGET..":")
        if (line and not text) then
            addon:HideLine(tip, "^"..TARGET..":")
            tip:Show()
        elseif (not line and text) then
            tip:AddLine(format("%s: %s", TARGET, text))
            tip:Show()
        elseif (line) then
            line:SetFormattedText("%s: %s", TARGET, text)
        end
    end
end

-- The timer only follows target changes. The line is also added whenever the tooltip
-- is rebuilt (below), because unit frames that refresh the tooltip on their own timer
-- would otherwise wipe it until the next tick, making it flicker.
GameTooltip:HookScript("OnUpdate", function(self, elapsed)
    self.updateElapsed = (self.updateElapsed or 0) + elapsed
    if (self.updateElapsed >= TOOLTIP_UPDATE_TIME) then
        self.updateElapsed = 0
        UpdateTargetLine(self)
    end
end)


-- Targeted By

local function GetTargetByString(mouseover, num, tip)
    local count, prefix = 0, IsInRaid() and "raid" or "party"
    local roleIcon, colorCode, name
    local first = true
    local isPlayer = UnitIsPlayer(mouseover)
    for i = 1, num do
        if nosecret(UnitIsUnit(mouseover, prefix..i.."target")) and not nosecret(UnitIsUnit(prefix..i, "player"))
          and not addon:IsUnitRestricted(prefix..i) then
            count = count + 1
            if (isPlayer or prefix == "party") then
                if (first) then
                    tip:AddLine(format("%s:", addon.L and addon.L.TargetBy or "Targeted By"))
                    first = false
                end
                roleIcon  = addon:GetRoleIcon(prefix..i) or ""
                colorCode = select(4,GetClassColor(select(2,UnitClass(prefix..i))))
                name      = compat.UnitNameAndRealm(prefix..i)
                tip:AddLine("   " .. roleIcon .. " |c" .. colorCode .. name .. "|r")
            end
        end
    end
    if (count > 0 and not isPlayer and prefix ~= "party") then
        return format("|cff33ffff%s|r", count)
    end
end

LibEvent:attachTrigger("tooltip:unit", function(self, tip, unit)
    if (unit == "mouseover" or nosecret(UnitIsUnit(unit, "mouseover"))) then
        if (tip == GameTooltip) then UpdateTargetLine(tip) end
        local num = GetNumGroupMembers()
        if (num >= 1) and
          ((addon.db.unit.player.showTargetBy and UnitIsPlayer("mouseover"))
          or (addon.db.unit.npc.showTargetBy and not UnitIsPlayer("mouseover"))) then
            local text = GetTargetByString("mouseover", num, tip)
            if (text) then
                tip:AddLine(format("%s: %s", addon.L and addon.L.TargetBy or "Targeted By", text), nil, nil, nil, true)
            end
        end
    end
end)

LibEvent:attachTrigger("tooltip:unit:restricted", function(self, tip)
    if (tip == GameTooltip) then addon:TryRestricted(UpdateTargetLine, tip) end
end)
