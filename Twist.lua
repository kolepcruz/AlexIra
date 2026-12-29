local _, addon = ...
local L, public = addon.L, addon.Public

-- One-button seal twist macro. Each profile lists the seals to twist, in
-- order. The first one is the seal to start the fight in: out of combat the
-- macro casts it, and once it is up the macro goes on with the profile's
-- order, so every press casts the seal to swap to. Crusader, Wisdom and Light
-- only need one hit per fight, since their debuff is refreshed after that:
-- they are in the first lap only, and the laps after it loop the other seals.
-- Justice stays in the loop. The indicator says when to swap; for those three
-- it is after their hit. Macros can only change out of combat; in combat the
-- macro keeps the order it had.
-- A strip under the indicator draws the order as a small state machine and
-- marks the seal that is up and the one the macro casts next.

local twist = {}
addon.twist = twist

local profiles = { "boss", "pve", "pvp" }
local profileNames = { boss = "PROFILE_BOSS", pve = "PROFILE_PVE", pvp = "PROFILE_PVP" }
local maxSeals = 3
local macroName, macroIcon = "AlexIraTwist", 134400

local macroLimit = 255

local solid = "Interface\\Buttons\\WHITE8X8"
local iconSize = 22
-- A check for a hit, a question mark for a swing with an unknown result.
local markHit = "Interface\\RaidFrame\\ReadyCheck-Ready"
local markSwung = "Interface\\RaidFrame\\ReadyCheck-Waiting"

local db
local profile, encounterActive = "pve", false
local macrosReady, macroWarned, lastBody, auraPending = false, false, nil, false
local strip, optionsPanel
-- The order the macro was written for, with how far the fight is in it, and
-- the one-hit seals that have swung at the target in this fight: "hit" when
-- the swing is known to have landed, "swung" when that cannot be told.
local plan
local landed = {}
local swapSound = 23287 -- the default swap alert

function addon.InitializeTwistSettings(saved)
    local settings = type(saved.twist) == "table" and saved.twist or {}
    settings.macro = settings.macro ~= false
    settings.showSequence = settings.showSequence ~= false
    settings.profiles = type(settings.profiles) == "table" and settings.profiles or {}
    for _, id in ipairs(profiles) do
        local list = type(settings.profiles[id]) == "table" and settings.profiles[id] or {}
        local seals = {}
        for index = 1, maxSeals do
            local entry = list[index]
            -- Builds before 0.7.0 was released stored { seal = id, hits = n }.
            if type(entry) == "table" then entry = entry.seal end
            local seal = addon.sealByCast[entry]
            seals[index] = seal and seal.spell or 0
        end
        settings.profiles[id] = seals
    end
    for _, key in ipairs({ "enabled", "summary", "sound", "position", "profile" }) do settings[key] = nil end
    saved.twist = settings
    db = settings
end

local function Locked()
    return public(InCombatLockdown()) ~= false
end

local function Order(id)
    local list = {}
    for _, spell in ipairs(db.profiles[id]) do
        local seal = spell ~= 0 and addon.sealByCast[spell]
        -- The same seal twice in a row is not a swap; keep one.
        if seal and list[#list] ~= seal then list[#list + 1] = seal end
    end
    if #list > 1 and list[#list] == list[1] then list[#list] = nil end
    return #list >= 2 and list or nil
end

local function Detect()
    local _, instanceType = IsInInstance()
    instanceType = public(instanceType)
    if instanceType == "pvp" or instanceType == "arena" then return "pvp" end
    if public(UnitIsPlayer("target")) == true and public(UnitCanAttack("player", "target")) == true then
        return "pvp"
    end
    if encounterActive or public(UnitExists("boss1")) == true then return "boss" end
    if public(UnitLevel("target")) == -1 or public(UnitClassification("target")) == "worldboss" then
        return "boss"
    end
    return "pve"
end

-- Out of combat the profile follows the target and zone. In combat it stays
-- the one the macro was written for.
local function CurrentProfile()
    if not Locked() then profile = Detect() end
    return profile
end

local function SealKnown(seal)
    for _, spell in ipairs(seal.ranks) do
        local ok, known = pcall(IsPlayerSpell, spell)
        if not ok then return true end
        if public(known) == true then return true end
    end
    return false
end

local function Notice(text)
    -- Printed in chat when the macro is pressed without a usable order.
    return "/run DEFAULT_CHAT_FRAME:AddMessage(\"AlexIra: " .. (text:gsub("\"", "'")) .. "\")"
end

local function IndexOf(list, seal)
    for index, entry in ipairs(list) do
        if entry == seal then return index end
    end
end

-- The macro has two /castsequence lines. The opening holds the first lap up
-- to its last one-hit seal and then null, which keeps it idle for the rest of
-- the fight. The loop holds the rest of the first lap and then the seals that
-- are not one-hit, round and round. Seals share the global cooldown, so each
-- press casts from one line only. reset=combat starts both over after a fight.
-- A /castsequence keeps its place between presses, also out of combat, and the
-- same line comes back when the macro is rewritten. So the sequences only run
-- in combat; out of combat a plain /cast casts the next seal and leaves them
-- at their start.
local function BuildPlan(id)
    local list = Order(id)
    if not list then return nil end
    -- With the first seal up, the first lap starts at the second one.
    local first = {}
    for index = addon.GetActiveSeal() == list[1] and 2 or 1, #list do first[#first + 1] = list[index] end
    local last = 0
    for index, seal in ipairs(first) do
        if seal.judgeOnce then last = index end
    end
    local opening, cycle, loop = {}, {}, {}
    for index = 1, last do opening[index] = first[index] end
    for _, seal in ipairs(list) do
        if not seal.judgeOnce then cycle[#cycle + 1] = seal end
    end
    local start = first[last + 1] and IndexOf(cycle, first[last + 1]) or 1
    for offset = 0, #cycle - 1 do loop[#loop + 1] = cycle[(start - 1 + offset) % #cycle + 1] end
    return { list = list, cycle = cycle, opening = opening, loop = loop, step = 1, turn = 1 }
end

local function NextSeal()
    return plan and (plan.opening[plan.step] or plan.loop[plan.turn])
end
twist.NextSeal = NextSeal

local function Names(seals)
    local names = {}
    for index, seal in ipairs(seals) do names[index] = public(C_Spell.GetSpellName(seal.spell)) end
    return names
end

local function MacroBody()
    if not plan then return Notice(L.TWIST_INVALID) end
    for _, seal in ipairs(plan.list) do
        if not public(C_Spell.GetSpellName(seal.spell)) or not SealKnown(seal) then
            return Notice(string.format(L.TWIST_MACRO_UNKNOWN, addon.SealName(seal)))
        end
    end
    local lines = { "#showtooltip", "/cast [nocombat] " .. Names({ NextSeal() })[1] }
    if #plan.opening > 0 then
        local names = Names(plan.opening)
        names[#names + 1] = "null"
        lines[#lines + 1] = "/castsequence [combat] reset=combat " .. table.concat(names, ", ")
    end
    if #plan.loop == 1 then
        lines[#lines + 1] = "/cast [combat] " .. Names(plan.loop)[1]
    elseif #plan.loop > 1 then
        lines[#lines + 1] = "/castsequence [combat] reset=combat " .. table.concat(Names(plan.loop), ", ")
    end
    if #plan.opening > 0 then
        -- Once the opening reaches its null, a bare #showtooltip has no spell
        -- to show. Name the seals instead.
        local first, loop = Names({ NextSeal() })[1], Names(plan.loop)[1]
        lines[1] = "#showtooltip " .. (loop and "[nocombat] " .. first .. "; " .. loop or first)
        if #table.concat(lines, "\n") > macroLimit then lines[1] = "#showtooltip " .. (loop or first) end
    end
    return table.concat(lines, "\n")
end

-- Out of combat the order follows the profile and the seal that is up.
local function Replan()
    if not Locked() then plan = BuildPlan(CurrentProfile()) end
end

function twist.Update()
    if not db or Locked() then return end
    Replan()
    if not db.macro or not macrosReady then return end
    local body = MacroBody()
    local index = GetMacroIndexByName(macroName)
    if not index or index == 0 then
        local ok, created = pcall(CreateMacro, macroName, macroIcon, body, true)
        if not ok or not created or created == 0 then
            if not macroWarned then
                macroWarned = true
                DEFAULT_CHAT_FRAME:AddMessage("AlexIra: " .. L.TWIST_MACRO_FULL)
            end
            return
        end
    elseif body ~= lastBody then
        if GetMacroBody(index) ~= body and not pcall(EditMacro, index, macroName, macroIcon, body) then return end
    end
    lastBody = body
end

function twist.PickupMacro()
    if Locked() then return end
    macrosReady = true
    twist.Update()
    local index = GetMacroIndexByName(macroName)
    if index and index > 0 then PickupMacro(index) end
end

-- Called from Core.lua after the player casts a seal. In combat the macro's
-- lines move on as it casts their seals.
function addon.TwistOnSealCast()
    local seal = addon.GetActiveSeal()
    if plan and seal and Locked() then
        if plan.opening[plan.step] == seal then
            plan.step = plan.step + 1
        elseif not plan.opening[plan.step] and plan.loop[plan.turn] == seal then
            plan.turn = plan.turn % #plan.loop + 1
        end
    end
    twist.Update()
end

-- Called from Core.lua after a swing. After a one-hit seal's swing, it is time
-- to swap; a sound says so. On a shared target the swing may have missed.
function addon.TwistOnHit(seal, confirmed)
    if not seal or not seal.judgeOnce or landed[seal] == "hit" then return end
    local first = not landed[seal]
    landed[seal] = confirmed and "hit" or "swung"
    if not first or not plan or not IndexOf(plan.list, seal) or seal ~= addon.GetActiveSeal() then return end
    local choice = seal.echo and addon.db.sounds[seal.echo][addon.SwapAt(seal)] or 0
    addon.PlaySoundChoice(choice ~= 0 and choice or swapSound)
end

-- Called from Tracker.lua when an Echo gains stacks. Reaching the seal's swap
-- count always plays a sound while twisting, even with no sound chosen for it.
function addon.NotifyStacks(seal, count, previous)
    local swapAt = addon.SwapAt(seal)
    if previous < swapAt and count >= swapAt and plan and IndexOf(plan.list, seal)
        and seal == addon.GetActiveSeal() then
        local choice = addon.db.sounds[seal.echo][swapAt]
        addon.PlaySoundChoice(choice ~= 0 and choice or swapSound)
        return
    end
    addon.PlayAlert(seal, count)
end

-- State machine strip ---------------------------------------------------------

local function Node(size)
    local node = CreateFrame("Frame", nil, strip, "BackdropTemplate")
    node:SetSize(size + 4, size + 4)
    node:SetBackdrop({ edgeFile = solid, edgeSize = 2 })
    node.icon = node:CreateTexture(nil, "ARTWORK")
    node.icon:SetPoint("TOPLEFT", 2, -2)
    node.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    node.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    -- Marks a one-hit seal that has swung at the target in this fight.
    node.check = node:CreateTexture(nil, "OVERLAY")
    node.check:SetTexture(markHit)
    node.check:SetSize(size * 0.6, size * 0.6)
    node.check:SetPoint("BOTTOMRIGHT", 3, -3)
    node.check:Hide()
    return node
end

local function Arrow()
    local arrow = strip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    arrow:SetText("»")
    arrow:SetTextColor(0.85, 0.72, 0.45)
    return arrow
end

local function BuildStrip()
    strip = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    strip:SetHeight(iconSize + 14)
    strip:SetBackdrop({ bgFile = solid, edgeFile = solid, edgeSize = 1 })
    strip:SetBackdropBorderColor(0.48, 0.37, 0.21)
    strip.label = strip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    strip.label:SetPoint("LEFT", 8, 0)
    strip.nodes, strip.arrows = {}, {}
    for index = 1, maxSeals do
        strip.nodes[index] = Node(iconSize)
        strip.arrows[index] = Arrow()
    end
    -- A faded copy of the first seal shows where the order loops back.
    strip.loop = Node(iconSize - 6)
    strip.loop:SetAlpha(0.45)
    strip.loop:SetBackdropBorderColor(0.30, 0.25, 0.18)
    strip:Hide()
end

-- The profile's order, then a faded copy of the seal the loop starts over at.
local function LayoutStrip(list, cycle, id)
    strip.label:SetText(L[profileNames[id]])
    local x = 8 + strip.label:GetStringWidth() + 8
    local loops = #cycle > 0
    local complete = true
    for index, node in ipairs(strip.nodes) do
        local arrow = strip.arrows[index]
        local seal = list[index]
        local arrowShown = seal ~= nil and (index < #list or loops)
        node:SetShown(seal ~= nil)
        arrow:SetShown(arrowShown)
        if seal then
            complete = addon.SetSealIcon(node.icon, seal) and complete
            node:SetPoint("LEFT", x, 0)
            x = x + iconSize + 4 + 4
        end
        if arrowShown then
            arrow:SetPoint("LEFT", x, 0)
            x = x + arrow:GetStringWidth() + 4
        end
    end
    strip.loop:SetShown(loops)
    if loops then
        complete = addon.SetSealIcon(strip.loop.icon, cycle[1]) and complete
        strip.loop:SetPoint("LEFT", x, 0)
        x = x + iconSize - 2
    else
        x = x - 4
    end
    strip:SetWidth(x + 8)
    return complete
end

local function RenderStrip(now)
    local id = CurrentProfile()
    Replan()
    local list = db.showSequence and plan and plan.list
    local active = addon.GetActiveSeal()
    local configuring = optionsPanel and optionsPanel:IsVisible()
    if not list or not (IndexOf(list, active) or Locked() or configuring) then
        strip:Hide()
        return
    end

    local anchor = addon.IndicatorBottom()
    if anchor and anchor ~= strip.anchor then
        strip.anchor = anchor
        strip:ClearAllPoints()
        strip:SetPoint("TOP", anchor, "BOTTOM", 0, -4)
    end
    local spells = {}
    for index, seal in ipairs(list) do spells[index] = seal.spell end
    local key = id .. ":" .. table.concat(spells, ",")
    if key ~= strip.key then
        -- A missing icon leaves the key empty, so the next pass tries again.
        strip.key = LayoutStrip(list, plan.cycle, id) and key or nil
    end

    local current = IndexOf(list, active)
    local nextIndex = IndexOf(list, NextSeal())
    local tracker = addon.tracker
    -- Time to swap: enough Echo stacks, or a one-hit seal after its swing.
    local ready = current and (tracker.seal == active and tracker.count >= addon.SwapAt(active)
        or active.judgeOnce and landed[active])
    for index, node in ipairs(strip.nodes) do
        local seal = list[index]
        local mark = seal and seal.judgeOnce and landed[seal]
        if mark then node.check:SetTexture(mark == "hit" and markHit or markSwung) end
        node.check:SetShown(mark ~= nil and mark ~= false)
        if index == current then
            node:SetAlpha(1)
            node:SetBackdropBorderColor(1, 0.78, 0.36, 1)
        elseif index == nextIndex then
            -- Pulse the next seal when it is time to swap.
            local pulse = ready and 0.55 + 0.45 * math.sin(now * 9) or 0.75
            node:SetAlpha(ready and 1 or 0.85)
            node:SetBackdropBorderColor(1, 1, 1, pulse)
        else
            node:SetAlpha(0.4)
            node:SetBackdropBorderColor(0.30, 0.25, 0.18, 1)
        end
    end
    strip:SetBackdropColor(0.17, 0.18, 0.19, addon.db.backgroundOpacity / 10)
    strip:Show()
end

local function OnEvent(_, event)
    if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" then
        -- The next fight needs the one-hit seals again.
        landed = {}
    end
    if event == "ENCOUNTER_START" then
        encounterActive = true
    elseif event == "ENCOUNTER_END" then
        encounterActive = false
    elseif event == "UPDATE_MACROS" then
        macrosReady = true
    elseif event == "PLAYER_ENTERING_WORLD" and not macrosReady then
        -- Macros may load after login; do not create a duplicate before then.
        C_Timer.After(2, function()
            macrosReady = true
            twist.Update()
        end)
        return
    elseif event == "UNIT_AURA" then
        -- Core.lua reads the seal aura on the same event; update after it.
        if auraPending or Locked() then return end
        auraPending = true
        C_Timer.After(0, function()
            auraPending = false
            twist.Update()
        end)
        return
    end
    twist.Update()
end

function addon.CreateTwistSection(panel, top)
    local ui = addon.ui
    optionsPanel = panel
    ui.Label(panel, "GameFontNormal", L.TWIST_SECTION, 24, top)
    local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", 196, top + 9)
    ui.Label(panel, "GameFontHighlight", L.TWIST_MACRO, 227, top - 1)
    check:SetChecked(db.macro)
    check:SetScript("OnClick", function(self)
        db.macro = self:GetChecked() == true
        twist.Update()
    end)
    local pickup = ui.Button(panel, L.TWIST_PICKUP, 140, 382, top + 5, twist.PickupMacro)
    pickup:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.TWIST_SECTION)
        GameTooltip:AddLine(L.TWIST_PICKUP_TIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    pickup:SetScript("OnLeave", function() GameTooltip:Hide() end)

    for row, id in ipairs(profiles) do
        local y = top - 24 - (row - 1) * 30
        ui.Label(panel, "GameFontHighlight", L[profileNames[id]], 24, y - 6)
        for slot = 1, maxSeals do
            local dropdown = ui.Dropdown(panel, 140, 70 + (slot - 1) * 150, y)
            dropdown:SetupMenu(function(_, menu)
                local list = db.profiles[id]
                local function Selected(value) return list[slot] == value end
                local function Choose(value)
                    list[slot] = value
                    twist.Update()
                end
                menu:CreateRadio(L.TWIST_NONE, Selected, Choose, 0)
                for _, seal in ipairs(addon.seals) do
                    menu:CreateRadio(addon.SealName(seal), Selected, Choose, seal.spell)
                end
            end)
        end
    end

    local show = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    show:SetPoint("TOPLEFT", 21, top - 24 - #profiles * 30 + 2)
    ui.Label(panel, "GameFontHighlight", L.SEQUENCE_SHOW, 52, top - 24 - #profiles * 30 - 8)
    show:SetChecked(db.showSequence)
    show:SetScript("OnClick", function(self)
        db.showSequence = self:GetChecked() == true
    end)

    BuildStrip()
    local accumulated = 0
    strip.driver = CreateFrame("Frame")
    strip.driver:SetScript("OnUpdate", function(_, elapsed)
        accumulated = accumulated + elapsed
        if accumulated < 0.05 then return end
        accumulated = 0
        local before = profile
        RenderStrip(GetTime())
        -- A profile change without an event, such as a boss frame appearing.
        if profile ~= before then twist.Update() end
    end)

    local events = CreateFrame("Frame")
    for _, name in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
        "PLAYER_TARGET_CHANGED", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_START", "ENCOUNTER_END", "UPDATE_MACROS" }) do
        if C_EventUtils.IsEventValid(name) then events:RegisterEvent(name) end
    end
    events:RegisterUnitEvent("UNIT_AURA", "player")
    events:SetScript("OnEvent", OnEvent)
end
