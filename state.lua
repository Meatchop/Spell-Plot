local _, ns = ...

local State = {}
ns.State = State

local math_max = math.max
local math_min = math.min

local CR_HIT_MELEE   = _G.CR_HIT_MELEE   or 6
local CR_HIT_RANGED  = _G.CR_HIT_RANGED  or 7
local CR_HIT_SPELL   = _G.CR_HIT_SPELL   or 8
local CR_HASTE_MELEE = _G.CR_HASTE_MELEE or 18
local CR_HASTE_RANGED= _G.CR_HASTE_RANGED or 19
local CR_HASTE_SPELL = _G.CR_HASTE_SPELL or 20

-- Standard normalized weapon speeds by WoW item subclass ID
local NORM_SPEED_BY_SUBCLASS = {
    [0]  = 2.4, -- 1H Axe
    [1]  = 3.3, -- 2H Axe
    [2]  = 2.8, -- Bow
    [3]  = 2.8, -- Gun
    [4]  = 2.4, -- 1H Mace
    [5]  = 3.3, -- 2H Mace
    [6]  = 3.3, -- Polearm
    [7]  = 2.4, -- 1H Sword
    [8]  = 3.3, -- 2H Sword
    [10] = 3.3, -- Staff
    [13] = 2.4, -- Fist
    [15] = 1.7, -- Dagger
    [18] = 2.8, -- Crossbow
}

local TWO_HAND_SUBCLASSES = {
    [1] = true, [5] = true, [6] = true, [8] = true, [10] = true,
}

-- Standard WoW Forever heavy-armor NPC curve by target level (1..63).
-- Default +3 Boss target uses target_level = player_level + 3.
local NPC_ARMOR_BY_LVL = {
    20, 21, 46, 82, 126, 180, 245, 322, 412, 518,
    545, 580, 615, 650, 685, 721, 756, 791, 826, 861,
    897, 932, 967, 1002, 1037, 1072, 1108, 1142, 1177, 1212,
    1247, 1283, 1317, 1353, 1388, 1423, 1458, 1493, 1529, 1980,
    2050, 2131, 2224, 2327, 2441, 2566, 2701, 2847, 3003, 3018,
    3073, 3128, 3183, 3238, 3293, 3348, 3403, 3458, 3512, 3566,
    3622, 3677, 3731,
}

function State.GetNPCArmor(lvl)
    local idx = math_max(1, math_min(#NPC_ARMOR_BY_LVL, math.floor((lvl or 63) + 0.5)))
    return NPC_ARMOR_BY_LVL[idx] or 3731
end

-- Shapeshift / persistent form aura IDs on WoW Forever (checked out of combat only).
local AURA_BEAR        = 5487
local AURA_DIRE_BEAR   = 9634
local AURA_CAT         = 768
local AURA_MOONKIN     = 24858
local AURA_TIGERS_FURY = 5217

-- Temporary 0-cost or instant-cast procs that would skew live API cost/cast fallbacks if held while opening /splot.
local SKIP_COST_AURAS = {
    16870,  -- Druid Omen of Clarity
    12536,  -- Mage Clearcasting
    400573, -- Mage Arcane Blast stacking cost debuff
    16246,  -- Shaman Clearcasting
    14751,  -- Priest Inner Focus
}
local SKIP_CAST_AURAS = {
    17116,  -- Druid Nature's Swiftness
    16886,  -- Druid Nature's Grace
    408255, -- Druid Eclipse (Starfire cast reduction)
    437063, -- Paladin Infusion of Light (Holy Light cast reduction)
    16188,  -- Shaman Nature's Swiftness
    12043,  -- Mage Presence of Mind
}

local cached_snapshot = nil

local function is_secret(val)
    return _G.issecretvalue and _G.issecretvalue(val) or false
end

local function safe_num(val, fallback)
    if val == nil or is_secret(val) or type(val) ~= "number" or val ~= val then
        return fallback or 0
    end
    return val
end

local function is_combat_restricted()
    if InCombatLockdown and InCombatLockdown() then
        return true
    end
    if C_Secrets then
        if C_Secrets.ShouldUnitStatsBeSecret and C_Secrets.ShouldUnitStatsBeSecret() then
            return true
        end
        if C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then
            return true
        end
    end
    return false
end

local function has_player_aura(spell_id)
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spell_id)
        if ok and aura ~= nil and not is_secret(aura) then
            return true
        end
    end
    return false
end

local function read_talents(class_mod)
    local ranks = {}
    if not class_mod or not class_mod.talents then
        return ranks
    end
    if not C_ClassTalents or not C_Traits then
        return ranks
    end
    local config_id = C_ClassTalents.GetActiveConfigID()
    if not config_id then
        return ranks
    end
    for key, node_id in pairs(class_mod.talents) do
        local info = C_Traits.GetNodeInfo(config_id, node_id)
        ranks[key] = (info and info.currentRank) or 0
    end
    return ranks
end

local function read_equipped_weapon_info(slot)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
    if not link then
        return nil
    end

    local item_class, subclass = nil, nil
    local get_instant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    if get_instant then
        local ok, _, _, _, _, _, ic, sc = pcall(get_instant, link)
        if ok then
            if ic and not is_secret(ic) then item_class = ic end
            if sc and not is_secret(sc) then subclass = sc end
        end
    end

    local dps = nil
    local get_stats = (C_Item and C_Item.GetItemStats) or _G.GetItemStats
    if get_stats then
        local ok, stats = pcall(get_stats, link)
        if ok and type(stats) == "table" and stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT then
            dps = safe_num(stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT, nil)
        end
    end

    local wmin, wmax, wspeed = nil, nil, nil
    if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
        local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
        if ok and data and type(data.lines) == "table" then
            for _, line in ipairs(data.lines) do
                local left, right = line.leftText, line.rightText
                if left and right and not is_secret(left) and not is_secret(right) then
                    local lo, hi = left:match("(%d+)%s*%-%s*(%d+)")
                    local sp_i, sp_f = right:match("(%d+)[.,](%d+)")
                    if lo and hi and sp_i and sp_f then
                        wmin = tonumber(lo)
                        wmax = tonumber(hi)
                        wspeed = tonumber(sp_i .. "." .. sp_f)
                        break
                    end
                end
            end
        end
    end

    return {
        item_class = item_class,
        subclass = subclass,
        dps = dps,
        min = wmin,
        max = wmax,
        speed = wspeed,
        norm_speed = (subclass and NORM_SPEED_BY_SUBCLASS[subclass]) or (slot == 18 and 2.8 or 2.4),
        is_dagger = (item_class == 2 and subclass == 15),
        is_2h = (item_class == 2 and subclass and TWO_HAND_SUBCLASSES[subclass]) or false,
        is_shield = (item_class == 4 and subclass == 6),
    }
end

local function has_any_aura(list)
    for _, sid in ipairs(list) do
        if has_player_aura(sid) then return true end
    end
    return false
end

local function read_live_spell_cache(class_mod)
    local cache = {}
    if not class_mod or not class_mod.spells then
        return cache
    end
    local skip_cost = has_any_aura(SKIP_COST_AURAS)
    local skip_cast = has_any_aura(SKIP_CAST_AURAS)

    for _, spell in ipairs(class_mod.spells) do
        if spell.ranks then
            for _, r in ipairs(spell.ranks) do
                local sid = r.id
                local entry = {}

                if (not skip_cast) and C_Spell and C_Spell.GetSpellInfo then
                    local info = C_Spell.GetSpellInfo(sid)
                    if info and info.castTime and not is_secret(info.castTime) then
                        -- Hunter instant ranged shots report negative castTime (-1000000 ms); clamp to 0.
                        entry.cast_time = math_max(0, info.castTime / 1000.0)
                    end
                end

                if (not skip_cost) and C_Spell and C_Spell.GetSpellPowerCost then
                    local costs = C_Spell.GetSpellPowerCost(sid)
                    if type(costs) == "table" then
                        for _, c in ipairs(costs) do
                            if c.type == spell.power_type and c.cost and not is_secret(c.cost) then
                                entry.cost = c.cost
                                break
                            end
                        end
                    end
                end

                cache[sid] = entry
            end
        end
    end

    return cache
end

function State.IsCombatRestricted()
    return is_combat_restricted()
end

-- Returns the cached pre-combat character snapshot.
-- Never reads unit stats, auras, or live spell APIs during combat.
function State.GetSnapshot(force_refresh)
    if is_combat_restricted() then
        return cached_snapshot
    end
    if cached_snapshot and not force_refresh then
        return cached_snapshot
    end

    local class_mod = ns.GetClassModule()
    local level = math_max(1, safe_num(UnitLevel("player"), 60))
    local target_level = level + 3
    local target_armor = NPC_ARMOR_BY_LVL[math_min(target_level, #NPC_ARMOR_BY_LVL)] or 3731

    local _, str = UnitStat("player", 1)
    local _, agi = UnitStat("player", 2)
    local _, sta = UnitStat("player", 3)
    local _, int = UnitStat("player", 4)
    local _, spi = UnitStat("player", 5)

    local spell_power = {}
    local spell_crit = {}
    for s = 2, 7 do
        spell_power[s] = safe_num(GetSpellBonusDamage and GetSpellBonusDamage(s), 0)
        spell_crit[s] = 0.01 * safe_num(GetSpellCritChance and GetSpellCritChance(s), 0)
    end

    local healing_power = safe_num(GetSpellBonusHealing and GetSpellBonusHealing(), 0)
    local api_spell_hit = 0.01 * safe_num(GetSpellHitModifier and GetSpellHitModifier(), 0)
    local spell_hit_rating = safe_num(GetCombatRating and GetCombatRating(CR_HIT_SPELL), 0)
    local melee_hit_rating = safe_num(GetCombatRating and GetCombatRating(CR_HIT_MELEE), 0)
    local ranged_hit_rating = safe_num(GetCombatRating and GetCombatRating(CR_HIT_RANGED), 0)
    local spell_haste_rating = safe_num(GetCombatRating and GetCombatRating(CR_HASTE_SPELL), 0)
    local melee_haste_rating = safe_num(GetCombatRating and GetCombatRating(CR_HASTE_MELEE), 0)
    local ranged_haste_rating = safe_num(GetCombatRating and GetCombatRating(CR_HASTE_RANGED), 0)

    local max_mana = safe_num(UnitPowerMax and UnitPowerMax("player", 0), 0)
    local block_value = safe_num(GetShieldBlock and GetShieldBlock(), 0)
    local has_pet = (UnitExists and UnitExists("pet") and (not UnitIsDead or not UnitIsDead("pet"))) and true or false

    local ap_base, ap_pos, ap_neg = UnitAttackPower("player")
    local raw_ap = safe_num(ap_base, 0) + safe_num(ap_pos, 0) + safe_num(ap_neg, 0)

    local rap_base, rap_pos, rap_neg = 0, 0, 0
    if UnitRangedAttackPower then
        rap_base, rap_pos, rap_neg = UnitRangedAttackPower("player")
    end
    local raw_rap = safe_num(rap_base, 0) + safe_num(rap_pos, 0) + safe_num(rap_neg, 0)

    local u_min, u_max, u_oh_min, u_oh_max, _, _, u_mod = UnitDamage("player")
    u_min = safe_num(u_min, 1)
    u_max = safe_num(u_max, 1)
    u_oh_min = safe_num(u_oh_min, 0)
    u_oh_max = safe_num(u_oh_max, 0)
    u_mod = safe_num(u_mod, 1)
    if u_mod <= 0 then u_mod = 1 end

    local swing_mh_raw, swing_oh_raw = 2.0, 0
    if UnitAttackSpeed then
        swing_mh_raw, swing_oh_raw = UnitAttackSpeed("player")
    end
    local swing_mh = safe_num(swing_mh_raw, 2.0)
    local swing_oh = safe_num(swing_oh_raw, 0)
    if swing_mh <= 0 then swing_mh = 2.0 end
    if swing_oh < 0 then swing_oh = 0 end

    local melee_crit = 0.01 * safe_num(GetCritChance and GetCritChance(), 0)
    local ranged_crit = 0.01 * safe_num(GetRangedCritChance and GetRangedCritChance(), 0)
    local expertise_val = 0
    if GetExpertise then
        local exp_mh = GetExpertise()
        expertise_val = 0.01 * safe_num(exp_mh, 0)
    end

    local in_bear = has_player_aura(AURA_DIRE_BEAR) or has_player_aura(AURA_BEAR)
    local in_dire_bear = has_player_aura(AURA_DIRE_BEAR)
    local in_cat = has_player_aura(AURA_CAT)
    local in_moonkin = has_player_aura(AURA_MOONKIN)
    local has_tigers_fury = has_player_aura(AURA_TIGERS_FURY)

    local watched_auras = {}
    if class_mod and class_mod.auras then
        for key, sid in pairs(class_mod.auras) do
            watched_auras[key] = has_player_aura(sid)
        end
    end

    local talents = read_talents(class_mod)

    -- Estimate form-specific AP cleanly so viewing Druid Rage/Energy tabs from Caster form works smoothly.
    local bear_form_ap = (level >= 40) and (120 + 3 * math_max(0, level - 40)) or (30 + 3 * math_max(0, level - 10))
    local cat_form_ap = 12 + 2 * math_max(0, level - 6) + safe_num(agi, 0)

    local caster_ap = raw_ap
    if in_bear then
        caster_ap = math_max(0, raw_ap - bear_form_ap)
    elseif in_cat then
        caster_ap = math_max(0, raw_ap - cat_form_ap)
    end

    local bear_ap = in_bear and raw_ap or (caster_ap + bear_form_ap)
    local cat_ap = in_cat and raw_ap or (caster_ap + cat_form_ap)

    local melee_haste = 1.0 + 0.01 * melee_haste_rating / 10.0
    local ranged_haste = 1.0 + 0.01 * ranged_haste_rating / 10.0

    -- Equipped MH weapon stats (used by Warrior/Rogue/Paladin/Shaman weapon attacks & Druid feral paw scaling)
    local mh_info = read_equipped_weapon_info(16)
    local wpn_dps = mh_info and mh_info.dps
    local mh_speed = (mh_info and mh_info.speed and mh_info.speed > 0) and mh_info.speed or (swing_mh * melee_haste)
    local mh_base_avg
    if mh_info and mh_info.min and mh_info.max then
        mh_base_avg = 0.5 * (mh_info.min + mh_info.max)
        if (not wpn_dps or wpn_dps <= 0) and mh_speed > 0 then
            wpn_dps = mh_base_avg / mh_speed
        end
    elseif wpn_dps and wpn_dps > 0 then
        mh_base_avg = wpn_dps * mh_speed
    else
        local raw_avg = (0.5 * (u_min + u_max)) / u_mod
        local unbuffed_hit = math_max(1, raw_avg - (raw_ap * mh_speed / 14.0))
        mh_base_avg = unbuffed_hit
        wpn_dps = unbuffed_hit / math_max(0.5, mh_speed)
    end

    -- Equipped Off-hand weapon / shield stats (Warrior/Rogue dual-wield & Protection shield checks)
    local oh_info = read_equipped_weapon_info(17)
    local has_shield = (oh_info and oh_info.is_shield) or (block_value > 0)
    local has_oh_weapon = (swing_oh > 0) or (oh_info and oh_info.item_class == 2) or false
    local oh_speed = (oh_info and oh_info.speed and oh_info.speed > 0) and oh_info.speed or (swing_oh > 0 and (swing_oh * melee_haste) or 0)
    local oh_base_avg = 0
    if has_oh_weapon then
        if oh_info and oh_info.min and oh_info.max then
            oh_base_avg = 0.5 * (oh_info.min + oh_info.max)
        elseif oh_info and oh_info.dps and oh_info.dps > 0 and oh_speed > 0 then
            oh_base_avg = oh_info.dps * oh_speed
        elseif u_oh_max > 0 then
            oh_base_avg = math_max(0, (0.5 * (u_oh_min + u_oh_max)) / (0.5 * u_mod) - (raw_ap * oh_speed / 14.0))
        end
    end

    local shapeshift_form = safe_num(GetShapeshiftForm and GetShapeshiftForm(), 0)

    -- Equipped Ranged weapon stats (Hunter)
    local rng_info = read_equipped_weapon_info(18)
    local rng_speed = (rng_info and rng_info.speed and rng_info.speed > 0) and rng_info.speed or 2.8
    local rng_base_avg = 0
    if rng_info and rng_info.min and rng_info.max then
        rng_base_avg = 0.5 * (rng_info.min + rng_info.max)
    elseif rng_info and rng_info.dps and rng_info.dps > 0 then
        rng_base_avg = rng_info.dps * rng_speed
    elseif UnitRangedDamage then
        local r_spd, r_min, r_max, _, _, r_mod = UnitRangedDamage("player")
        r_spd = safe_num(r_spd, 2.8)
        r_min = safe_num(r_min, 0)
        r_max = safe_num(r_max, 0)
        r_mod = safe_num(r_mod, 1)
        if r_mod <= 0 then r_mod = 1 end
        if r_spd > 0 then rng_speed = r_spd * ranged_haste end
        rng_base_avg = math_max(0, (0.5 * (r_min + r_max)) / r_mod - (raw_rap * rng_speed / 14.0))
    end

    local snap = {
        level = level,
        player_class = ns.GetPlayerClass(),
        strength = safe_num(str, 0),
        agility = safe_num(agi, 0),
        stamina = safe_num(sta, 0),
        intellect = safe_num(int, 0),
        spirit = safe_num(spi, 0),
        max_mana = max_mana,
        block_value = block_value,
        has_pet = has_pet,

        healing_power = healing_power,
        spell_power = spell_power,
        spell_crit = spell_crit,
        -- Forever cr_scaling = 1: 10 rating = 1% hit or haste
        spell_hit = api_spell_hit + 0.01 * spell_hit_rating / 10.0,
        melee_hit = 0.01 * melee_hit_rating / 10.0,
        ranged_hit = 0.01 * ranged_hit_rating / 10.0,
        melee_crit = melee_crit,
        ranged_crit = ranged_crit,
        expertise = expertise_val,
        spell_haste = 1.0 + 0.01 * spell_haste_rating / 10.0,
        haste_delta_mul = 1.0,
        melee_haste = melee_haste,
        ranged_haste = ranged_haste,

        ap = raw_ap,
        rap = raw_rap,
        bear_ap = bear_ap,
        cat_ap = cat_ap,
        wpn_dps = wpn_dps,
        mh_base_avg = mh_base_avg,
        mh_speed = mh_speed,
        mh_norm_speed = (mh_info and mh_info.norm_speed) or 2.4,
        mh_is_dagger = (mh_info and mh_info.is_dagger) or false,
        mh_is_2h = (mh_info and mh_info.is_2h) or false,
        mh_subclass = mh_info and mh_info.subclass or nil,
        has_oh_weapon = has_oh_weapon,
        has_shield = has_shield,
        oh_base_avg = oh_base_avg,
        oh_speed = oh_speed,
        oh_norm_speed = (oh_info and oh_info.norm_speed) or 2.4,
        oh_is_dagger = (oh_info and oh_info.is_dagger) or false,
        oh_subclass = oh_info and oh_info.subclass or nil,
        ranged_base_avg = rng_base_avg,
        ranged_speed = rng_speed,
        ranged_norm_speed = 2.8,
        ranged_subclass = rng_info and rng_info.subclass or nil,
        shapeshift_form = shapeshift_form,
        bear_paw_base = wpn_dps * 2.5,
        cat_paw_base = wpn_dps * 1.0,
        bear_speed = 2.5,
        cat_speed = 1.0,

        in_bear = in_bear,
        in_dire_bear = in_dire_bear,
        in_cat = in_cat,
        in_moonkin = in_moonkin,
        has_tigers_fury = has_tigers_fury,
        auras = watched_auras,

        -- Default +3 Boss target (overridden non-destructively via State.ApplySettings)
        target_level_diff = 3,
        target_level = target_level,
        target_defense = target_level * 5,
        target_base_armor = target_armor,
        target_armor = target_armor,
        target_armor_mode = "none",
        target_block_value = math.floor(target_level * 0.5),
        target_res = 0,

        talents = talents,
        live_spells = read_live_spell_cache(class_mod),
        captured_at = GetTime and GetTime() or 0,
    }

    cached_snapshot = snap
    return snap
end

-- Returns a non-destructive view of base_snap with target-level, raid target debuffs, and manual stat deltas applied.
-- Never mutates the cached pre-combat snapshot.
function State.ApplySettings(base_snap, tab_def, target_level_diff, deltas, target_opts)
    if not base_snap then
        return nil
    end
    local is_heal = (tab_def and tab_def.is_heal) and true or false
    local diff = is_heal and 3 or ns.ClampTargetLevelDiff(target_level_diff)
    local armor_mode = (not is_heal and target_opts and target_opts.armor_mode) and ns.NormalizeArmorMode(target_opts.armor_mode) or "none"
    local with_hm = (not is_heal and target_opts and target_opts.hunters_mark == true) or false

    local has_deltas = false
    if type(deltas) == "table" then
        for _, v in pairs(deltas) do
            if v and v ~= 0 then
                has_deltas = true
                break
            end
        end
    end

    if diff == (base_snap.target_level_diff or 3) and armor_mode == "none" and not with_hm and not has_deltas then
        return base_snap
    end

    local snap = {}
    for k, v in pairs(base_snap) do
        snap[k] = v
    end

    -- Apply configurable target level (+0 to +3 Boss) and raid armor shred
    local tlvl = (base_snap.level or 60) + diff
    local base_armor = State.GetNPCArmor(tlvl)
    local eff_armor = base_armor
    if armor_mode == "full" then
        eff_armor = 0
    elseif armor_mode == "sunder_ff" then
        eff_armor = math_max(0, base_armor - (ns.ARMOR_SHRED_SUNDER_FF or 2755))
    end
    snap.target_level_diff = diff
    snap.target_level = tlvl
    snap.target_defense = tlvl * 5
    snap.target_base_armor = base_armor
    snap.target_armor = eff_armor
    snap.target_armor_mode = armor_mode
    snap.target_block_value = math.floor(tlvl * 0.5)

    if has_deltas then
        local d_heal = deltas.heal_power or 0
        if d_heal ~= 0 then
            snap.healing_power = math_max(0, (base_snap.healing_power or 0) + d_heal)
        end

        local d_sp = deltas.spell_power or 0
        if d_sp ~= 0 and base_snap.spell_power then
            local sp_copy = {}
            for s, v in pairs(base_snap.spell_power) do
                sp_copy[s] = math_max(0, (v or 0) + d_sp)
            end
            snap.spell_power = sp_copy
        end

        local d_ap = deltas.attack_power or 0
        if d_ap ~= 0 then
            snap.ap = math_max(0, (base_snap.ap or 0) + d_ap)
            snap.rap = math_max(0, (base_snap.rap or 0) + d_ap)
            snap.bear_ap = math_max(0, (base_snap.bear_ap or 0) + d_ap)
            snap.cat_ap = math_max(0, (base_snap.cat_ap or 0) + d_ap)
        end

        local d_crit = (deltas.crit or 0) * 0.01
        if d_crit ~= 0 then
            if base_snap.spell_crit then
                local sc_copy = {}
                for s, v in pairs(base_snap.spell_crit) do
                    sc_copy[s] = (v or 0) + d_crit
                end
                snap.spell_crit = sc_copy
            end
            snap.melee_crit = (base_snap.melee_crit or 0) + d_crit
            snap.ranged_crit = (base_snap.ranged_crit or 0) + d_crit
        end

        local d_hit = (deltas.hit or 0) * 0.01
        if d_hit ~= 0 then
            snap.spell_hit = (base_snap.spell_hit or 0) + d_hit
            snap.melee_hit = (base_snap.melee_hit or 0) + d_hit
            snap.ranged_hit = (base_snap.ranged_hit or 0) + d_hit
        end

        local d_haste = deltas.haste or 0
        if d_haste ~= 0 then
            local h_mul = math_max(0.25, math_min(4.0, 1.0 + d_haste * 0.01))
            snap.haste_delta_mul = h_mul
            snap.melee_haste = (base_snap.melee_haste or 1.0) * h_mul
            snap.ranged_haste = (base_snap.ranged_haste or 1.0) * h_mul
        end
    end

    -- Raid target debuff: Hunter's Mark (+90 Ranged AP only, leaving Melee AP untouched)
    if with_hm then
        snap.rap = (snap.rap or 0) + (ns.HUNTERS_MARK_RAP or 90)
    end

    return snap
end

function State.Invalidate()
    if not is_combat_restricted() then
        cached_snapshot = nil
    end
end
