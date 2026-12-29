local _, addon = ...

addon.maxStacks = 3
addon.echoDuration = 15
addon.talent = 1310735

addon.styles = {
    { id = "wings", name = "STYLE_WINGS" },
    { id = "simple", name = "STYLE_SIMPLE" },
    { id = "relic", name = "STYLE_RELIC" },
    { id = "glass", name = "STYLE_GLASS" },
    { id = "phoenix", name = "STYLE_PHOENIX" },
    { id = "hammer", name = "STYLE_HAMMER" },
    { id = "prism", name = "STYLE_PRISM" },
    { id = "lantern", name = "STYLE_LANTERN" },
    { id = "constellation", name = "STYLE_CONSTELLATION" },
}

-- swapAt: default Echo stacks for the swap alert; maxStacks when not set.
-- judgeOnce: the judgement's debuff stays on the target and is refreshed after
-- that, so the seal is judged once per fight. Justice must be judged again.
addon.seals = {
    { spell = 20375, echo = 1311703, name = "SEAL_COMMAND", color = { 1, 0.72, 0.25 },
        ranks = { 20375, 20915, 20918, 20919, 20920 } },
    { spell = 20154, echo = 1311704, name = "SEAL_RIGHTEOUSNESS", color = { 1, 0.88, 0.50 }, swapAt = 1,
        ranks = { 20154, 20287, 20288, 20289, 20290, 20291, 20292, 20293 } },
    { spell = 20166, echo = 1328206, name = "SEAL_WISDOM", color = { 0.43, 0.72, 1 }, judgeOnce = true,
        ranks = { 20166, 20356, 20357, 20358 } },
    { spell = 20165, echo = 1328198, name = "SEAL_LIGHT", color = { 0.43, 0.88, 0.65 }, judgeOnce = true,
        ranks = { 20165, 20347, 20348, 20349, 20350 } },
    { spell = 20164, echo = 1311705, name = "SEAL_JUSTICE", color = { 0.76, 0.62, 1 },
        ranks = { 20164 } },
    { spell = 20418, echo = 1311701, name = "SEAL_FURY", color = { 1, 0.46, 0.39 },
        ranks = { 20418, 20419, 20420, 20421, 20422, 20423 } },
    { spell = 21082, name = "SEAL_CRUSADER", color = { 0.95, 0.55, 0.30 }, judgeOnce = true,
        ranks = { 21082, 20162, 20305, 20306, 20307, 20308 } },
}

local procSound = 23287 -- SOUNDKIT.UI_POWER_AURA_GENERIC
local mediaPath = "Interface\\AddOns\\AlexIra\\Media\\Sounds\\"
addon.volumeStep = 20
addon.sounds = {
    { id = 0, name = "SOUND_NONE" },
    { id = procSound, name = "SOUND_PROC_BOOSTED", file = "ProcChime.ogg" },
    { id = "proc-native", name = "SOUND_PROC_NATIVE", kit = procSound },
    { id = 8959, name = "SOUND_RAID_WARNING" },
    { id = 12197, name = "SOUND_BOSS_ALERT" },
    { id = 37666, name = "SOUND_BOSS_WHISPER" },
    { id = 8960, name = "SOUND_READY_CHECK" },
    { id = 25477, name = "SOUND_BATTLE_COUNTDOWN" },
    { id = 25478, name = "SOUND_BATTLE_START" },
    { id = 36609, name = "SOUND_PET_BATTLE_QUEUE" },
    { id = 12867, name = "SOUND_ALARM" },
    { id = 18871, name = "SOUND_ALARM_2" },
    { id = 12889, name = "SOUND_ALARM_3" },
    { id = 3175, name = "SOUND_MAP_PING" },
    { id = 23404, name = "SOUND_QUEST_COMPLETE" },
    { id = 31578, name = "SOUND_EPIC_LOOT" },
    { id = 31581, name = "SOUND_BONUS_REWARD" },
    { id = 28814, name = "SOUND_TRAP_READY" },
    { id = 43936, name = "SOUND_QUEST_PROGRESS" },
    { id = 18019, name = "SOUND_BNET_TOAST" },
    { id = 880, name = "SOUND_GROUP_INVITE" },
    { id = 829, name = "SOUND_SPELLBOOK" },
    { id = 120, name = "SOUND_COINS" },
    { id = "rubber-duck", name = "SOUND_RUBBER_DUCK", file = "RubberDuck.ogg" },
    { id = "clown-horn", name = "SOUND_CLOWN_HORN", file = "ClownHorn.ogg" },
    { id = "boing", name = "SOUND_BOING", file = "Boing.ogg" },
    { id = "chicken", name = "SOUND_CHICKEN", file = "Chicken.ogg" },
    { id = "cartoon-fail", name = "SOUND_CARTOON_FAIL", file = "CartoonFail.ogg" },
    { id = "coin-8-bit", name = "SOUND_COIN_8_BIT", file = "Coin8Bit.ogg" },
    { id = "holy-bell", name = "SOUND_HOLY_BELL", file = "HolyBell.ogg" },
    { id = "trumpet", name = "SOUND_TRUMPET", file = "Trumpet.ogg" },
}

local soundByID, sealByCast, sealByEcho = {}, {}, {}
for _, sound in ipairs(addon.sounds) do
    soundByID[sound.id] = sound
end
for _, seal in ipairs(addon.seals) do
    for _, spell in ipairs(seal.ranks) do
        sealByCast[spell] = seal
    end
    if seal.echo then
        sealByEcho[seal.echo] = seal
    end
end
addon.sealByCast, addon.sealByEcho = sealByCast, sealByEcho

function addon.Public(value)
    if not issecretvalue or not issecretvalue(value) then
        return value
    end
end

-- Whether the game hides this seal's Echo from addon code right now. Without
-- an answer it counts as hidden.
function addon.EchoHidden(seal)
    if not issecretvalue then return false end
    if not C_Secrets then return true end
    local check, argument = C_Secrets.ShouldSpellAuraBeSecret, seal.echo
    if not check or not argument then check, argument = C_Secrets.ShouldAurasBeSecret, nil end
    if not check then return true end
    local ok, hidden = pcall(check, argument)
    return not ok or addon.Public(hidden) ~= false
end

-- Sets the seal's icon. Returns false when the client has no icon yet, so the
-- caller can try again instead of keeping the question mark.
function addon.SetSealIcon(texture, seal)
    local icon = addon.Public((C_Spell.GetSpellTexture(seal.spell)))
    texture:SetTexture(icon or 134400)
    return icon ~= nil
end

-- Echo stacks at which it is time to change from this seal to the next.
function addon.SwapAt(seal)
    return seal.echo and addon.db.swapAt[seal.echo] or addon.maxStacks
end

function addon.SealName(seal)
    -- The client's spell name is authoritative when it is in the addon's language.
    if addon.languageIsClient then
        local name = addon.Public(C_Spell.GetSpellName(seal.spell))
        if name then return name end
    end
    return addon.L[seal.name]
end

function addon.InitializeSettings()
    -- The language is shared by every character on the account.
    AlexIraAccountDB = type(AlexIraAccountDB) == "table" and AlexIraAccountDB or {}
    if not addon.locales[AlexIraAccountDB.language] then AlexIraAccountDB.language = "en" end
    addon.SetLanguage(AlexIraAccountDB.language)
    addon.account = AlexIraAccountDB

    AlexIraDB = type(AlexIraDB) == "table" and AlexIraDB or {}
    local styleID = "wings"
    for _, style in ipairs(addon.styles) do
        if style.id == AlexIraDB.indicatorStyle then
            styleID = style.id
            break
        end
    end
    AlexIraDB.indicatorStyle = styleID
    local opacity = AlexIraDB.backgroundOpacity
    AlexIraDB.backgroundOpacity = type(opacity) == "number" and opacity >= 1 and opacity <= 10
        and math.floor(opacity + 0.5) or 6
    AlexIraDB.showSwingTimer = AlexIraDB.showSwingTimer ~= false
    local swingPosition = AlexIraDB.swingTimerPosition
    AlexIraDB.swingTimerPosition = (swingPosition == "below" or swingPosition == "free") and swingPosition or "above"
    AlexIraDB.swingTimerThickness = AlexIraDB.swingTimerThickness == "thin" and "thin" or "thick"
    AlexIraDB.showBuffDisplay = AlexIraDB.showBuffDisplay == true
    AlexIraDB.showPrismSeal = AlexIraDB.showPrismSeal ~= false
    AlexIraDB.prismTrafficColors = AlexIraDB.prismTrafficColors ~= false
    local prismEffect = AlexIraDB.prismEffect
    AlexIraDB.prismEffect = (prismEffect == "wings" or prismEffect == "none") and prismEffect or "fire"
    AlexIraDB.preferBuffCount = AlexIraDB.preferBuffCount ~= false
    AlexIraDB.instantMaxAlert = nil -- removed in 0.8.0
    AlexIraDB.swapAt = type(AlexIraDB.swapAt) == "table" and AlexIraDB.swapAt or {}
    for echo, seal in pairs(sealByEcho) do
        local count = AlexIraDB.swapAt[echo]
        if count ~= 1 and count ~= 2 and count ~= 3 then
            AlexIraDB.swapAt[echo] = seal.swapAt or addon.maxStacks
        end
    end
    local volume = AlexIraDB.alertVolume
    local step = addon.volumeStep
    AlexIraDB.alertVolume = type(volume) == "number" and volume >= 0 and volume <= 100
        and math.floor(volume / step + 0.5) * step or 100
    AlexIraDB.sounds = type(AlexIraDB.sounds) == "table" and AlexIraDB.sounds or {}
    for echo in pairs(sealByEcho) do
        local choices = AlexIraDB.sounds[echo]
        choices = type(choices) == "table" and choices or {}
        for count = 1, addon.maxStacks do
            if not soundByID[choices[count]] then
                choices[count] = count == AlexIraDB.swapAt[echo] and procSound or 0
            end
        end
        AlexIraDB.sounds[echo] = choices
    end
    addon.db = AlexIraDB
    if addon.InitializeTwistSettings then addon.InitializeTwistSettings(AlexIraDB) end
end

-- Without C_Sound.PlaySound, game sounds cannot be scaled and play at the
-- game's own volume. The options panel tells the player when that happens.
addon.kitVolumeSupported = C_Sound ~= nil and C_Sound.PlaySound ~= nil

local function PlayKit(kit, volume)
    if addon.kitVolumeSupported then
        local ok, played = pcall(C_Sound.PlaySound, kit, "Master", false, false, nil, volume / 100)
        if ok then return played end
        addon.kitVolumeSupported = false
    end
    return PlaySound(kit, "Master")
end

function addon.PlayAlert(seal, count)
    return addon.PlaySoundChoice(addon.db.sounds[seal.echo][count])
end

function addon.PlaySoundChoice(id)
    local volume = addon.db.alertVolume
    if volume == 0 then return end
    local sound = soundByID[id]
    if not sound or id == 0 then return end

    local kit = sound.kit or (type(id) == "number" and id)
    local played = kit and PlayKit(kit, volume)
    if sound.file then
        -- PlaySoundFile has no gain parameter. Lower levels use pre-scaled audio.
        local folder = volume < 100 and volume .. "\\" or ""
        return PlaySoundFile(mediaPath .. folder .. sound.file, "Master") or played
    end
    return played
end
