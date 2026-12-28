
-- One-time notice for 1.1.5: the instance/battleground tooltips are experimental.
-- Shown once per account (BigTipDB.notice115), then never again.

local addon = TinyTooltip
local L = addon.L

local URL = "https://www.curseforge.com/wow/addons/tinytooltip-forever"

local function CreateNotice()
    local f = CreateFrame("Frame", "TinyTooltipNotice", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(440, 270)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOP", 0, -16)
    f.title:SetText("TinyTooltip 1.1.5")

    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetPoint("TOP", f.title, "BOTTOM", 0, -12)
    f.text:SetWidth(400)
    f.text:SetJustifyH("LEFT")
    f.text:SetText(L["notice.text"])
    f:SetHeight(max(240, f.text:GetStringHeight() + 135))  -- translations differ in length

    -- an edit box, so the address can be copied
    f.link = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    f.link:SetSize(390, 20)
    f.link:SetPoint("BOTTOM", 0, 50)
    f.link:SetAutoFocus(false)
    f.link:SetText(URL)
    f.link:SetCursorPosition(0)
    f.link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    f.link:SetScript("OnTextChanged", function(self, userInput)
        if (userInput) then self:SetText(URL); self:HighlightText() end
    end)
    f.link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local function Close()
        BigTipDB.notice115 = true
        f:Hide()
    end
    f.ok = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.ok:SetSize(130, 24)
    f.ok:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 16)
    f.ok:SetText(OKAY or "Okay")
    f.ok:SetScript("OnClick", Close)

    f.settings = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.settings:SetSize(130, 24)
    f.settings:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 16)
    f.settings:SetText(SETTINGS or "Settings")
    f.settings:SetScript("OnClick", function()
        Close()
        addon:OpenGeneralOptions()
    end)
    return f
end

-- Its own event frame: LibEvent is shared with other addons and stops at the first error.
-- In combat (a relog mid-fight) the notice waits until the fight is over.
local watcher = CreateFrame("Frame")
local function ShowNotice()
    if (BigTipDB.notice115 or addon.notice) then return end
    if (InCombatLockdown()) then
        watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    addon.notice = CreateNotice()
    addon.notice:Show()
end
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if (event == "PLAYER_ENTERING_WORLD") then
        C_Timer.After(3, ShowNotice)
    else
        ShowNotice()
    end
end)
