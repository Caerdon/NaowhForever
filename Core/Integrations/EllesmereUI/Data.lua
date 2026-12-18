-- Data.lua: which EllesmereUI setting takes which palette color, and the switches that let it show.
local ns = _G.NaowhForever
local E = ns.EUI

local FULL = 1
local BAG_TINT = 0.7
local WINDOW_OPACITY = 0.97
local MENU_BUTTON_OPACITY = 0.85

local PLAYER_FRAME = "^addons%.EllesmereUIUnitFrames%.player%."
local TARGET_FRAME = "^addons%.EllesmereUIUnitFrames%.target%."
local RESOURCE_BARS = "^addons%.EllesmereUIResourceBars%."

E.DEFAULT_SCOPE = "all"

local BAGS = "^addons%.EllesmereUIBags%."
local ACCOUNT_WIDE = "^account%."

E.SCOPES = {
    { key = "all", name = ns.L("Everything"), skip = {},
        text = ns.L("Colors every part: frames, bars, nameplates, action bars, chat, windows, tooltips, menus and bags.") },
    { key = "notarget", name = ns.L("All but the target frame"), skip = { TARGET_FRAME },
        text = ns.L("Colors everything except the target frame, which keeps EllesmereUI's own colors.") },
    { key = "noframes", name = ns.L("All but your frame and the target frame"), skip = { PLAYER_FRAME, TARGET_FRAME },
        text = ns.L("Colors everything except your frame and the target frame, which keep EllesmereUI's own colors.") },
    { key = "nohud", name = ns.L("All but both frames and the resource bars"),
        skip = { PLAYER_FRAME, TARGET_FRAME, RESOURCE_BARS },
        text = ns.L("Colors everything except your frame, the target frame and the resource bars (swing timer, your cast bar, health, power and class bars).") },
    { key = "extras", name = ns.L("For NaowhUI users"), skip = {}, only = { ACCOUNT_WIDE, BAGS },
        text = ns.L("Colors only the windows, tooltips, menus and bags. Your frames, bars and everything else stay as your profile has them.") },
}

E.COLORS = {
    ["addons.EllesmereUIActionBars.bars.MainBar.shapeBorderColor"] = "slot",
    ["addons.EllesmereUIActionBars.bars.RepBar.customColor"] = "fill",
    ["addons.EllesmereUIActionBars.cooldownEdgeColor"] = "accent",
    ["addons.EllesmereUIActionBars.highlightCustomColor"] = "accent",
    ["addons.EllesmereUIActionBars.procGlowColor"] = "accent",
    ["addons.EllesmereUIActionBars.pushedCustomColor"] = "accent",
    ["addons.EllesmereUIActionBars.slotBgColor"] = "bg",

    ["addons.EllesmereUIAuraBuffReminders.display.glowColor"] = "accent",

    ["addons.EllesmereUIBags.bagBgColor"] = { "bg", BAG_TINT },
    ["addons.EllesmereUIBags.bagSlotBgColor"] = { "slotLit", FULL },

    ["addons.EllesmereUIChat.chat.bg[RGB]"] = "bg",
    ["addons.EllesmereUIChat.chat.tabFontColorActive"] = "accent",

    ["addons.EllesmereUICooldownManager.cdmBars.bars.1.pandemicGlowColor"] = "accent",
    ["addons.EllesmereUICooldownManager.cdmBars.bars.3.pandemicGlowColor"] = "accent",

    ["addons.EllesmereUIDamageMeters.dm.barBg[RGB]"] = "bg",
    ["addons.EllesmereUIDamageMeters.dm.border[RGB]"] = "bg",
    ["addons.EllesmereUIDamageMeters.dm.hdrBgColor"] = "bg",
    ["addons.EllesmereUIDamageMeters.dm.iconBorder[RGB]"] = "bg",

    ["addons.EllesmereUINameplates.castNameColor"] = "accent",
    ["addons.EllesmereUINameplates.castTargetColor"] = "accent",
    ["addons.EllesmereUINameplates.hoverColor"] = "accentDeep",
    ["addons.EllesmereUINameplates.importantCastGlowColor"] = "accent",
    ["addons.EllesmereUINameplates.targetGlowColor"] = "accent",

    ["addons.EllesmereUIQuestTracker.questTracker.focus[RGB]"] = "text",
    ["addons.EllesmereUIQuestTracker.questTracker.title[RGB]"] = "accent",

    ["addons.EllesmereUIRaidFrames.bm2.specs.allspecs.inds.1.durationTextColor"] = "text",
    ["addons.EllesmereUIRaidFrames.bm2.specs.allspecs.inds.1.stacksTextColor"] = "text",
    ["addons.EllesmereUIRaidFrames.hoverBorderColor"] = "accentDeep",
    ["addons.EllesmereUIRaidFrames.missingBuffsGlow[RGB]"] = "accent",
    ["addons.EllesmereUIRaidFrames.party_nameCustomColor"] = "text",
    ["addons.EllesmereUIRaidFrames.targetBorderColor"] = "accent",

    ["addons.EllesmereUIResourceBars.castBar.bg[RGB]"] = "bg",
    ["addons.EllesmereUIResourceBars.castBar.fill[RGB]"] = "accentDeep",
    ["addons.EllesmereUIResourceBars.castBar.gradient[RGB]"] = "accent",
    ["addons.EllesmereUIResourceBars.primary.fill[RGB]"] = "accent",
    ["addons.EllesmereUIResourceBars.primary.powerCostColor"] = "accentDeep",
    ["addons.EllesmereUIResourceBars.secondary.fill[RGB]"] = "res2",
    ["addons.EllesmereUIResourceBars.swingTimer.mh[RGB]"] = "swing1",
    ["addons.EllesmereUIResourceBars.swingTimer.oh[RGB]"] = "swing2",
    ["addons.EllesmereUIResourceBars.swingTimer.queue[RGB]"] = "swing3",
    ["addons.EllesmereUIResourceBars.swingTimer.queueCleave[RGB]"] = "swing4",
    ["addons.EllesmereUIResourceBars.swingTimer.r[RGB]"] = "alt",

    ["addons.EllesmereUIUnitFrames.boss.bossHoverBorderColor"] = "accent",
    ["addons.EllesmereUIUnitFrames.boss.customPowerFillColor"] = "power",
    ["addons.EllesmereUIUnitFrames.boss.leftTextColor[RGB]"] = "accent",
    ["addons.EllesmereUIUnitFrames.focus.highlightColor"] = "accent",
    ["addons.EllesmereUIUnitFrames.pet.customFillColor"] = "fill",
    ["addons.EllesmereUIUnitFrames.player.absorbColor"] = "text",
    ["addons.EllesmereUIUnitFrames.player.customBgColor"] = "bg",
    ["addons.EllesmereUIUnitFrames.player.customFillColor"] = "fill",
    ["addons.EllesmereUIUnitFrames.player.customPowerFillColor"] = "power",
    ["addons.EllesmereUIUnitFrames.player.detachedPortraitBorderColor"] = "accent",
    ["addons.EllesmereUIUnitFrames.player.extraTextColor[RGB]"] = "text",
    ["addons.EllesmereUIUnitFrames.player.highlightColor"] = "accent",
    ["addons.EllesmereUIUnitFrames.player.leftTextColor[RGB]"] = "text",
    ["addons.EllesmereUIUnitFrames.player.powerTextColor"] = "text",
    ["addons.EllesmereUIUnitFrames.player.rightTextColor[RGB]"] = "text",
    ["addons.EllesmereUIUnitFrames.target.customBgColor"] = "bg",
    ["addons.EllesmereUIUnitFrames.target.customFillColor"] = "fill",
    ["addons.EllesmereUIUnitFrames.target.customPowerFillColor"] = "power",
    ["addons.EllesmereUIUnitFrames.target.detachedPortraitBorderColor"] = "accent",
    ["addons.EllesmereUIUnitFrames.target.extraTextColor[RGB]"] = "text",
    ["addons.EllesmereUIUnitFrames.target.highlightColor"] = "accent",
    ["addons.EllesmereUIUnitFrames.target.leftTextColor[RGB]"] = "text",
    ["addons.EllesmereUIUnitFrames.target.powerTextColor"] = "text",
    ["addons.EllesmereUIUnitFrames.target.rightTextColor[RGB]"] = "text",
    ["addons.EllesmereUIUnitFrames.targettarget.customFillColor"] = "fill",

    ["profile.chatBubbles.bgColor"] = "bg",
    ["profile.chatBubbles.borderColor"] = { "accent", FULL },
    ["profile.chatBubbles.textColor"] = "text",
    ["profile.euiAccent.custom"] = "accentDeep",

    ["account.accentColor"] = "accent",
    ["account.blizzWinAccentBar.color"] = "accent",
    ["account.blizzWinBarFill.color"] = "accent",
    ["account.blizzWinLinks.color"] = "accent",
    ["account.blizzWindowModernDefault"] = { "bg", WINDOW_OPACITY },
    ["account.popupMenuBorderColor"] = "accent",
    ["account.popupMenuButtonBackgroundColor"] = { "bg", MENU_BUTTON_OPACITY },
    ["account.popupMenuButtonBorderColor"] = "accent",
    ["account.popupMenuButtonTextColor"] = "text",
    ["account.tooltipBgColor"] = "bg",
    ["account.tooltipBorderColor"] = "accent",
}

E.GROUPS = {
    {
        key = "castbars",
        colors = {
            ["addons.EllesmereUIUnitFrames.target.castbarFillColor"] = "castbar",
            ["addons.EllesmereUIUnitFrames.focus.castbarFillColor"] = "castbar",
            ["addons.EllesmereUIUnitFrames.boss.castbarFillColor"] = "castbar",
            ["addons.EllesmereUINameplates.castBar"] = "castbar",
            ["addons.EllesmereUIUnitFrames.target.castBgColor"] = "bgDeep",
            ["addons.EllesmereUIUnitFrames.focus.castBgColor"] = "bgDeep",
            ["addons.EllesmereUIUnitFrames.boss.castBgColor"] = "bgDeep",
            ["addons.EllesmereUINameplates.castBgColor"] = "bgDeep",
            ["addons.EllesmereUIResourceBars.castBar.fill[RGB]"] = "castbar",
        },
    },
    {
        key = "backgrounds",
        colors = {
            ["addons.EllesmereUIUnitFrames.focus.customBgColor"] = "bgDeep",
            ["addons.EllesmereUIUnitFrames.boss.customBgColor"] = "bgDeep",
            ["addons.EllesmereUIUnitFrames.targettarget.customBgColor"] = "bgDeep",
            ["addons.EllesmereUINameplates.bgColor"] = "bgDeep",
            ["addons.EllesmereUIRaidFrames.customBgColor"] = "bgDeep",
            ["addons.EllesmereUIRaidFrames.partyTargetCustomBgColor"] = "bgDeep",
            ["addons.EllesmereUIRaidFrames.party_customBgColor"] = "bgDeep",
            ["addons.EllesmereUIRaidFrames.party_powerBgColor"] = "bgDeep",
            ["addons.EllesmereUIRaidFrames.topNameBarBgColor"] = "bgDeep",
            ["addons.EllesmereUIDamageMeters.dm.spellHistory.bg[RGB]"] = "bgDeep",
            ["addons.EllesmereUIResourceBars.primary.bg[RGB]"] = "bgDeep",
            ["addons.EllesmereUIResourceBars.health.bg[RGB]"] = "bgDeep",
        },
    },
    {
        key = "absorb",
        colors = {
            ["addons.EllesmereUIUnitFrames.player.absorbColor"] = "absorb",
            ["addons.EllesmereUIUnitFrames.target.absorbColor"] = "absorb",
            ["addons.EllesmereUIRaidFrames.party_absorbColor"] = "absorb",
        },
    },
    {
        key = "glows",
        switches = { ["addons.EllesmereUICooldownManager.cdmBars.bars.*.pandemicGlowMode"] = "custom" },
        colors = {
            ["addons.EllesmereUICooldownManager.cdmBars.bars.*.pandemicGlowColor"] = { "glow", create = true },
            ["addons.EllesmereUICooldownManager.tbbStylePresets.*.style.pandemicGlowColor"] = "glow",
            ["addons.EllesmereUICooldownManager.spec.*.mappings.*.glowColor"] = "glow",
        },
    },
    {
        key = "borders",
        switches = { ["addons.EllesmereUIChat.chat.panelBorderColorMode"] = "custom" },
        colors = {
            ["addons.EllesmereUIChat.chat.panelBorderColor"] = "border",
            ["addons.EllesmereUIChat.chat.innerBorderColor"] = "border",
            ["addons.EllesmereUICooldownManager.cdmBars.bars.*.border[RGB]"] = "border",
            ["addons.EllesmereUIUnitFrames.target.powerBorderColor"] = "border",
            ["addons.EllesmereUIRaidFrames.bmIndicators.*.*.indBorderColor"] = "border",
        },
    },
    {
        key = "misc",
        switches = { ["addons.EllesmereUIResourceBars.health.customColored"] = true },
        colors = {
            ["addons.EllesmereUIResourceBars.health.fill[RGB]"] = "healthAlt",
            ["addons.EllesmereUIResourceBars.primary.gradient[RGB]"] = "accentDeep",
            ["addons.EllesmereUIDamageMeters.dm.spellHistory.barColor"] = "accentDeep",
        },
    },
    {
        key = "targeting",
        switches = { ["addons.EllesmereUINameplates.targetArrowClassColor"] = false },
        colors = {
            ["addons.EllesmereUINameplates.targetArrowColor"] = "accent",
            ["addons.EllesmereUINameplates.targetHighlightColor"] = "accent",
            ["addons.EllesmereUINameplates.targetBorderColor"] = "accent",
            ["addons.EllesmereUINameplates.targetOverlayColor"] = "bgDeep",
            ["addons.EllesmereUINameplates.focusOverlayColor"] = "bgDeep",
        },
    },
}

E.SWITCHES = {
    ["addons.EllesmereUIUnitFrames.player.healthClassColored"] = false,
    ["addons.EllesmereUIUnitFrames.target.healthClassColored"] = false,
    ["addons.EllesmereUIUnitFrames.targettarget.healthClassColored"] = false,
    ["addons.EllesmereUIUnitFrames.player.powerPercentPowerColor"] = false,
    ["addons.EllesmereUIUnitFrames.target.powerPercentPowerColor"] = false,
    ["addons.EllesmereUIUnitFrames.boss.powerPercentPowerColor"] = false,
    ["addons.EllesmereUIUnitFrames.target.powerPercentTextPowerColor"] = false,
    ["addons.EllesmereUIUnitFrames.player.detachedPortraitClassColor"] = false,
    ["addons.EllesmereUIUnitFrames.target.detachedPortraitClassColor"] = false,
    ["addons.EllesmereUIUnitFrames.boss.leftTextClassColor"] = false,
    ["addons.EllesmereUIResourceBars.primary.customColored"] = true,
    ["addons.EllesmereUIResourceBars.secondary.classColored"] = false,
    ["addons.EllesmereUIResourceBars.secondary.resourceColored"] = false,
    ["addons.EllesmereUINameplates.castTargetClassColor"] = false,
    ["addons.EllesmereUINameplates.importantCastGlowColorMode"] = "custom",
    ["addons.EllesmereUIAuraBuffReminders.display.glowColorMode"] = "custom",
    ["addons.EllesmereUIActionBars.bars.RepBar.colorMode"] = "custom",
    ["addons.EllesmereUIChat.chat.panelBorderColorMode"] = "accent",
    ["addons.EllesmereUIChat.chat.tabFontColorMode"] = "accent",
    ["addons.EllesmereUIChat.chat.tabFontColorActiveMode"] = "custom",
    ["addons.EllesmereUIDamageMeters.dm.barColorUseAccent"] = true,
    ["addons.EllesmereUIDamageMeters.dm.hdrTextUseAccent"] = true,
    ["addons.EllesmereUIMinimap.minimap.useClassColor"] = true,
    ["addons.EllesmereUIMinimap.minimap.fpsUseAccent"] = true,
    ["account.blizzWindowBackground"] = "custom",
}

local HORIZONTAL = "HORIZONTAL"

E.GRADIENT = {
    colors = {
        ["addons.EllesmereUIChat.chat.bg[RGB]"] = "bgTint",
        ["addons.EllesmereUIChat.chat.bgGradientColor"] = "bg",
        ["addons.EllesmereUIResourceBars.health.bg[RGB]"] = "bgDeepTint",
        ["addons.EllesmereUIResourceBars.health.bgGradientColor"] = "bgDeep",
        ["addons.EllesmereUIResourceBars.primary.bg[RGB]"] = "bgDeepTint",
        ["addons.EllesmereUIResourceBars.primary.bgGradientColor"] = "bgDeep",
        ["addons.EllesmereUINameplates.bgColor"] = "bgDeepTint",
        ["addons.EllesmereUINameplates.bgGradientColor"] = "bgDeep",
    },
    switches = {
        ["addons.EllesmereUIChat.chat.bgGradientEnabled"] = true,
        ["addons.EllesmereUIChat.chat.bgGradientDir"] = HORIZONTAL,
        ["addons.EllesmereUIResourceBars.health.bgGradientEnabled"] = true,
        ["addons.EllesmereUIResourceBars.health.bgGradientDir"] = HORIZONTAL,
        ["addons.EllesmereUIResourceBars.primary.bgGradientEnabled"] = true,
        ["addons.EllesmereUIResourceBars.primary.bgGradientDir"] = HORIZONTAL,
        ["addons.EllesmereUINameplates.bgGradientEnabled"] = true,
        ["addons.EllesmereUINameplates.bgGradientDir"] = HORIZONTAL,
    },
}

E.RICH_WINDOWS = {
    colors = { ["account.blizzWindowModernDefault"] = { "windowBg", WINDOW_OPACITY } },
}
