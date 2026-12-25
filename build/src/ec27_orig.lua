--=============================================================================
-- EC27 GamePlay v2.1 (Pure Gameplay + Live Edit - Referee Separated)
--=============================================================================

local m = {}
m.version = "EC27 GamePlay v2.1 (Pure Gameplay)"

local profiles_file = ""
local config_file = ""

local profiles = {}
local profile_names = {}
local current_idx = 1
local selected_profile = "DEFAULT"
local saved_profile = "DEFAULT"
local infoText = "SYSTEM READY"
local script_enabled = false
local last_key_time = 0
local edit_idx = 1

-- TEMPO MEMORY POINTERS
local object_addr
local game_speed_addr

local param_list = {
    -- LEFT COLUMN (Tempo, Ball, Errors, GK, Injury, ADV 1)
    {name = "Match Tempo",    key = "e1",  step = 0.05},
    {name = "Ball Frict",     key = "e11", step = 0.01},
    {name = "Ball Bounce",    key = "e12", step = 0.01},
    {name = "1st Touch Err",  key = "e2",  step = 0.01},
    {name = "Pl. Pass Err",   key = "e6",  step = 0.01},
    {name = "CPU Pass Err",   key = "e7",  step = 0.01},
    {name = "Pl. Shot Err",   key = "e8",  step = 0.01},
    {name = "CPU Shot Err",   key = "e9",  step = 0.01},
    {name = "Shot Power",     key = "e10", step = 0.01},
    {name = "GK Reaction",    key = "e13", step = 0.01},
    {name = "Injury Prob",    key = "e21", step = 0.01},
    {name = "ADV: Tackl Acc", key = "DfTackleAccuracy", step = 0.05, is_adv = true},
    {name = "ADV: Aggress",   key = "DfAggression", step = 0.1, is_adv = true},
    {name = "ADV: Supp Dist", key = "ObSupportDistance", step = 0.1, is_adv = true},

    -- RIGHT COLUMN (Physics, Stamina, AI, ADV 2)
    {name = "Pl. Inertia",    key = "e3",  step = 0.01},
    {name = "Phys Contact",   key = "e4",  step = 0.01},
    {name = "Shield Stren",   key = "e5",  step = 0.01},
    {name = "Sprint Touch",   key = "e22", step = 0.01},
    {name = "Dribble Frict",  key = "e23", step = 0.01},
    {name = "Stamina Loss",   key = "e14", step = 0.01},
    {name = "Dash Stamina",   key = "e15", step = 0.01},
    {name = "CPU Pressing",   key = "e16", step = 0.01},
    {name = "Def Line Hght",  key = "e17", step = 0.01},
    {name = "AI React Time",  key = "e18", step = 0.01},
    {name = "AI Skills",      key = "e19", step = 0.01},
    {name = "ADV: Surround",  key = "DfSurround", step = 0.1, is_adv = true},
    {name = "ADV: Drib Foc",  key = "ObDribbleFocus", step = 0.1, is_adv = true},
    {name = "ADV: Skill Use", key = "ObSkillUseRate", step = 0.1, is_adv = true}
}

local function speed_value_from_game_speed(game_speed)
    return 1000000 / (54 + game_speed * 3)
end

local function get_game_speed_addr()
    if not object_addr then return nil end
    local mpointer = memory.unpack("i64", memory.read(object_addr, 8))
    if mpointer == 0 then return nil end
    local loc = mpointer + 0x50
    local mpointer2 = memory.unpack("i64", memory.read(loc, 8))
    if mpointer2 == 0 then return nil end
    return mpointer2 + 0x38
end

local function apply_tempo(tempo_val)
    game_speed_addr = get_game_speed_addr()
    if game_speed_addr and tempo_val then
        local value = speed_value_from_game_speed(tempo_val)
        memory.write(game_speed_addr, memory.pack("d", value))
    end
end

local function load_profiles()
    local t = {}
    local p_names = {}
    local f = io.open(profiles_file, "r")
    if not f then return {DEFAULT = {}}, {"DEFAULT"} end

    local current_section = nil
    for line in f:lines() do
        local section = string.match(line, "^%s*%[([^%]]+)%]")
        if section then
            current_section = section
            t[current_section] = {}
            if not string.match(current_section, "_ADV$") then
                table.insert(p_names, current_section)
            end
        elseif current_section then
            local k, v = string.match(line, "^%s*([%w_]+)%s*=%s*([-%w%d.#]+)")
            if k and v and k ~= "e24" and k ~= "e25" and k ~= "e26" and k ~= "e27" then
                t[current_section][k] = tonumber(v) or v
            end
        end
    end
    f:close()

    if #p_names == 0 then table.insert(p_names, "DEFAULT") t.DEFAULT = {} end
    return t, p_names
end

local function save_all_profiles()
    local f = io.open(profiles_file, "w")
    if not f then return false end
    for _, name in ipairs(profile_names) do
        f:write(string.format("[%s]\n", name))
        local data = profiles[name] or {}

        for _, item in ipairs(param_list) do
            if not item.is_adv then
                local val = tonumber(data[item.key]) or 0
                f:write(string.format("%s = %.3f\n", item.key, val))
            end
        end
        f:write("\n")

        if profiles[name .. "_ADV"] then
            f:write(string.format("[%s_ADV]\n", name))
            for _, item in ipairs(param_list) do
                if item.is_adv then
                    local val = tonumber(profiles[name .. "_ADV"][item.key])
                    if val then
                        f:write(string.format("%s = %.3f\n", item.key, val))
                    end
                end
            end
            f:write("\n")
        end
    end
    f:close()
    return true
end

local function load_config()
    local f = io.open(config_file, "r")
    local prof = "PREMIER_LEAGUE"
    local sc_en = false
    if f then
        local content = f:read("*a")
        f:close()
        if content then
            local profile = string.match(content, "active_profile%s*=%s*([^\r\n]+)")
            if profile then
                profile = profile:gsub("^%s+", ""):gsub("%s+$", "")
                if profile ~= "" then prof = profile end
            end
        end
    end
    return prof, sc_en
end

local function save_config(profile_name, is_script_on)
    local f = io.open(config_file, "w")
    if f then
        f:write("active_profile=" .. profile_name .. "\n")
        f:write("script_enabled=0\n")
        f:close()
        return true
    end
    return false
end

function m.after_set_conditions(ctx)
end

function m.set_match_settings(ctx, settings)
    if not settings or ctx.is_simulated_match then return end
    local v = profiles[saved_profile]
    local adv = profiles[saved_profile .. "_ADV"]
    if not v then return end

    settings.player_trap_error_multiplier = v.e2
    settings.cpu_trap_error_multiplier = v.e2
    settings.player_inertia_multiplier = v.e3
    settings.physical_contact_multiplier = v.e4
    settings.shielding_strength = v.e5
    settings.player_pass_error_multiplier = v.e6
    settings.cpu_pass_error_multiplier = v.e7
    settings.player_shooting_error_multiplier = v.e8
    settings.cpu_shooting_error_multiplier = v.e9
    settings.shot_power_multiplier = v.e10
    settings.ball_friction_coeff = v.e11
    settings.ball_bounce_dampening = v.e12

    if v.e13 then settings.gk_save_reaction_speed = v.e13 end
    if v.e14 then settings.stamina_loss_multiplier = v.e14 end
    if v.e15 then settings.dash_stamina_loss_multiplier = v.e15 end
    if v.e16 then settings.cpu_pressing_level = v.e16 end
    if v.e17 then settings.defensive_line_height = v.e17 end
    if v.e18 then settings.ai_reaction_time_multiplier = v.e18 end
    if v.e19 then
        settings.dribbling_ability_multiplier = v.e19
        settings.ai_skill_move_frequency_multiplier = v.e19
    end
    if v.e21 then settings.injury_prob_multiplier = v.e21 end

    if adv then
        if adv.DfTackleAccuracy then settings.DfTackleAccuracy = adv.DfTackleAccuracy end
        if adv.DfAggression then settings.DfAggression = adv.DfAggression end
        if adv.DfSurround then settings.DfSurround = adv.DfSurround end
        if adv.ObDribbleFocus then settings.ObDribbleFocus = adv.ObDribbleFocus end
        if adv.ObSkillUseRate then settings.ObSkillUseRate = adv.ObSkillUseRate end
        if adv.ObSupportDistance then settings.ObSupportDistance = adv.ObSupportDistance end
    end

    if v.e22 then memory.write(0x143D1A310, memory.pack("f", v.e22)) end
    if v.e23 then memory.write(0x1412F5C10, memory.pack("f", v.e23)) end

    if v.e1 then apply_tempo(v.e1) end
end

local frame_count = 0
function m.display_frame(ctx)
    frame_count = frame_count + 1
    if frame_count >= 60 then
        frame_count = 0
        local v = profiles[saved_profile]
        if v and v.e1 then
            apply_tempo(v.e1)
        end
    end
end

local function format_display_value(val)
    return string.format("%6.3f", val)
end

function m.overlay_on(ctx)
    local p = profiles[selected_profile] or {}
    local adv_p = profiles[selected_profile .. "_ADV"] or {}

    local out = "========================================================================\n"
    out = out .. "      EC27 Gameplay Code v2.1 (PURE GAMEPLAY - NO REFEREE)\n"
    out = out .. "========================================================================\n"
    out = out .. string.format(" ACTIVE MODULE   : %-18s | STATUS: %s\n", saved_profile, infoText)
    out = out .. string.format(" SELECTED MODULE : %-18s | REFEREE: Managed by fl27_referee.lua\n", selected_profile)
    out = out .. "------------------------------------------------------------------------\n"

    local half = math.ceil(#param_list / 2)
    for i = 1, half do
        local idx1 = i
        local item1 = param_list[idx1]
        local prefix1 = (idx1 == edit_idx) and " >>>" or "    "
        local val1 = item1.is_adv and (adv_p[item1.key] or 0) or (p[item1.key] or 0)

        local str1 = string.format("%s %-14s : %-8s", prefix1, item1.name, format_display_value(val1))

        local str2 = ""
        local idx2 = i + half
        local item2 = param_list[idx2]
        if item2 then
            local prefix2 = (idx2 == edit_idx) and " >>>" or "    "
            local val2 = item2.is_adv and (adv_p[item2.key] or 0) or (p[item2.key] or 0)
            str2 = string.format("   ||%s %-14s : %-8s", prefix2, item2.name, format_display_value(val2))
        end
        out = out .. str1 .. str2 .. "\n"
    end

    out = out .. "------------------------------------------------------------------------\n"
    out = out .. " [NUM 7] / [NUM 9] : PREV/NEXT LEAGUE   | [ENTER] : APPLY & SAVE\n"
    out = out .. " [NUM 8] / [NUM 2] : SELECT PARAMETER   | [NUM 0] : RELOAD DB\n"
    out = out .. " [NUM 4] / [NUM 6] : CHANGE VALUE       |\n"
    out = out .. "========================================================================"
    return out
end

function m.key_down(ctx, vkey)
    local now = os.clock()
    if now - last_key_time < 0.15 then return end
    last_key_time = now
    local p = profiles[selected_profile]

    if vkey == 0x67 and #profile_names > 0 then
        current_idx = ((current_idx - 2 + #profile_names) % #profile_names) + 1
        selected_profile = profile_names[current_idx]
        infoText = "PRESS [ENTER] TO APPLY: " .. selected_profile
    elseif vkey == 0x69 and #profile_names > 0 then
        current_idx = (current_idx % #profile_names) + 1
        selected_profile = profile_names[current_idx]
        infoText = "PRESS [ENTER] TO APPLY: " .. selected_profile
    elseif vkey == 0x0D then
        saved_profile = selected_profile
        local prof_saved = save_all_profiles()
        local conf_saved = save_config(saved_profile, false)
        if prof_saved and conf_saved then
            infoText = "APPLIED & SAVED: " .. saved_profile
        end
    elseif vkey == 0x60 then
        profiles, profile_names = load_profiles()
        saved_profile, script_enabled = load_config()
        selected_profile = saved_profile
        current_idx = 1
        for i, name in ipairs(profile_names) do
            if name == saved_profile then current_idx = i break end
        end
        infoText = "DATABASE RELOADED"
    elseif vkey == 0x68 then
        edit_idx = edit_idx > 1 and edit_idx - 1 or #param_list
        infoText = "EDITING..."
    elseif vkey == 0x65 or vkey == 0x62 then
        edit_idx = edit_idx < #param_list and edit_idx + 1 or 1
        infoText = "EDITING..."
    elseif vkey == 0x64 then
        local item = param_list[edit_idx]
        if item.is_adv then
            if not profiles[selected_profile .. "_ADV"] then profiles[selected_profile .. "_ADV"] = {} end
            local adv_p = profiles[selected_profile .. "_ADV"]
            adv_p[item.key] = (adv_p[item.key] or 0) - item.step
        else
            p[item.key] = (p[item.key] or 0) - item.step
            if item.key == "e1" then apply_tempo(p[item.key]) end
        end
        infoText = "ADJUSTED: " .. item.name .. " (UNSAVED)"
    elseif vkey == 0x66 then
        local item = param_list[edit_idx]
        if item.is_adv then
            if not profiles[selected_profile .. "_ADV"] then profiles[selected_profile .. "_ADV"] = {} end
            local adv_p = profiles[selected_profile .. "_ADV"]
            adv_p[item.key] = (adv_p[item.key] or 0) + item.step
        else
            p[item.key] = (p[item.key] or 0) + item.step
            if item.key == "e1" then apply_tempo(p[item.key]) end
        end
        infoText = "ADJUSTED: " .. item.name .. " (UNSAVED)"
    end
end

function m.init(ctx)
    profiles_file = ctx.sider_dir .. "modules\\ec27_Profiles.ini"
    config_file = ctx.sider_dir .. "modules\\ec27_Settings.ini"

    local pattern1 = "\xf2\x0f\x5e\xce\x48\x8b\x01\xff\x50\x30"
    local loc1 = memory.search_process(pattern1)
    if loc1 then
        local signed_offset = memory.unpack("i32", memory.read(loc1 - 4, 4))
        object_addr = loc1 + signed_offset
    end
    local pattern2 = "\x41\x0f\x28\xc9\xf2\x0f\x5e\xc8\xf2\x0f\x11\x4e\x38"
    local loc2 = memory.search_process(pattern2)
    if loc2 then memory.write(loc2 + 8, "\x90\x90\x90\x90\x90") end

    profiles, profile_names = load_profiles()
    saved_profile, script_enabled = load_config()
    selected_profile = saved_profile
    if #profile_names > 0 then
        for i, name in ipairs(profile_names) do
            if name == saved_profile then current_idx = i break end
        end
        if current_idx == 1 and profile_names[1] ~= saved_profile then
            saved_profile = profile_names[1]
            selected_profile = saved_profile
        end
    end

    ctx.register("after_set_conditions", m.after_set_conditions)
    ctx.register("overlay_on", m.overlay_on)
    ctx.register("key_down", m.key_down)
    ctx.register("set_match_settings", m.set_match_settings)
    ctx.register("display_frame", m.display_frame)
end

return m
