--=============================================================================
-- EC27 GamePlay (Live Edit + 3-Type Dynamic Referee Engine - PC / NUMPAD)
--=============================================================================

local ffi = ffi
local m = {}
m.version = "EC27 GamePlay v2.0 (Full Setup + 3-Type Ref)"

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

-- ============================================================================
-- 3-TYPE REFEREE ENGINE (Native FL27 Judge Hook + Profile Multipliers)
-- Modes: AUTO (65% REALISTIC / 20% RUTHLESS / 15% BLIND), REALISTIC, RUTHLESS, BLIND
-- ============================================================================
local REF_MODES = {"AUTO", "REALISTIC", "RUTHLESS", "BLIND"}
local ref_mode_idx = 1
local ref_mode = "AUTO"
local active_ref_type = "REALISTIC"
local active_ref_gates = "40/40 | 60/60"
local ref_native_active = false
local ref_ledger = nil
local ref_base = 0
local ref_rng = nil
local ref_serial = 0
local ref_current = nil

local REF_CODE_BYTES, REF_LEDGER_BYTES = 0x1000, 0x590
local REF_CONTEXT = 0x36f3dc8
local REF_MATCH_GATES, REF_MATCH_BINDING = 0x580, 0x588
local REF_POINTERS = 0x6f0
local REF_SECTIONS = {
    {0, 0x5b5, 0x3b1afd4, 0x2ebd2c0, "3a765b00f27f5b00c0d2eb02", "2108020008680b0070745b003a765b00a8d2eb02"},
    {0x5c0, 0x6ea, 0x3c9033c, 0x1b952544, "9016f703f616f7034425951b", "0106020006320230"},
}
local REF_THRESHOLD_SITE = 0x3fa8802
local REF_THRESHOLD_BYTES = "66448b3dbeb53004664181f7fc506644893feb0566c7072850"
local REF_SITES = {
    {0x5b7db9, "488b0508c01303", 0x240},
    {0x5b776f, "488b86b8030000", 0},
    {0x3f716b4, "38d9760831c0", 0x5c0},
}

local function ref_bytes(hex)
    return (hex:gsub("%s+", ""):gsub("..", function(pair) return string.char(tonumber(pair, 16)) end))
end

local REF_RELAYS = ref_bytes([[
4889042448895424084c894424104c894c2418807e08000f85f4010000488b842488000000
807801110f85e20100004183fe160f83d80100004183ff160f83ce0100004183fe0b410f93
c04183ff0b410f93c24538d00f84b50100004c8b4c2470418079010d0f85a5010000450fb6
51444183ea024183fa010f8792010000450fb7511c4585d20f8484010000664539511a0f87
79010000488b5424584439ba781400000f8567010000450fb651444439522c0f8558010000
448b82741400004585c00f8448010000488b0520060000488b004885c00f8435010000488b
80700200004885c00f842501000083b86c110000010f851801000083b854150000000f850b
010000443b80981100000f87fe0000004c8b1dde0500004589f241c1e2064d01d3f0410fba
2b000f82e100000041837b04010f85cf00000080ba8c140000010f84c200000041f7410800
8000000f85b4000000493943080f85aa000000493973100f85a0000000493953180f859600
0000453943200f858c00000045397b240f8582000000450fb7511866453953287576450fb7
511c664539532c756a450fb651444538532e755f4c8b92801400004d3953347552448b9288
1400004539533c7545448b9098110000453b53307638450fb7511a66453b532a722c41c743
040200000041c70300000000488b0424488b5424084c8b4424104c8b4c24184c8b1d010500
0041ffe341c70300000000488b0424488b5424084c8b4424104c8b4c2418488b86b8030000
4c8b1dce04000041ffe3cccccccccccccccccccccc4889042448895424084c894424104c89
4c24184183fe160f83310300004183ff160f83270300004183fe0b410f93c04183ff0b410f
93c24538d00f840e0300004c8b4c2470418079010d0f85fe020000450fb651444183ea0241
83fa010f87eb020000450fb7511c4585d20f84dd020000664539511a0f87d2020000488b54
24584439ba781400000f85c0020000450fb651444439522c0f85b1020000448b8274140000
4585c00f84a1020000488b05fc030000488b004885c00f848e020000488b80700200004885
c00f847e02000083b86c110000010f857102000083b854150000000f8564020000443b8098
1100000f87570200004c8b1dba0300004589f241c1e2064d01d3f0410fba2b000f823a0200
0041837b04000f84bc000000493943080f85b2000000493973100f85a8000000493953180f
859e000000453943200f859400000045397b240f858a000000450fb751186645395328757e
450fb7511c664539532c7572450fb651444538532e75674c8b92801400004d395334755a44
8b92881400004539533c754d448b9098110000453b5330724041837b04020f84a10100004c
8b94248800000041807a01110f848601000085ff0f857e010000837c2444000f8573010000
807e08000f8569010000e96c0100004c8b94248800000041807a01100f855901000041f741
08008000000f844b0100004989430849897310498953184589432045897b24458b51184589
5328450fb7511c664589532c450fb651444588532e448b9098110000458953304c8b928014
00004d895334448b92881400004589533c85ff0f85eb000000837c2444000f85e000000080
7e08000f85d600000041ba28000000f74424600008000074254c8b1558020000450fb64201
4183f050450fb6124181f2fc0000004183f8500f858d0000004183ff160f83830000004183
fa2874064183fa3c757783b86c11000001756e83b854150000007565488b15eb0100004c8b
82800500004d85c074524c8b8a880500004d85c975134989c131c0f04c0fb18a8805000075
034c89c84c39c8752e4c3b828005000075254183fa3c750441c1e8104183ff0b720441c1e8
08450fb6c867418d51ff83fa4e77034589ca4438942410010000730a41c7430401000000eb
0841c743040200000041c70300000000488b0424488b5424084c8b4424104c8b4c2418488b
0548010000488b004c8b1d5e01000041ffe3cccccccccccccccccccccc488b442428483b05
54010000740d483b05530100000f85f500000066817c2439506e0f85e80000004183fe160f
83de0000004183ff160f83d40000004183fe0b410f93c04183ff0b410f93c14538c80f84bb
000000440fb6d1488b05d0000000488b004885c00f84a4000000488b80700200004885c00f
84940000004183ff160f838a0000004183fa2874064183fa3c757e83b86c11000001757583
b85415000000756c488b158d0000004c8b82800500004d85c074594c8b8a880500004d85c9
75134989c131c0f04c0fb18a8805000075034c89c84c39c875354c3b8280050000752c4183
fa3c750441c1e8104183ff0b720441c1e808450fb6c867418d51ff83fa4e770a4589ca4138
da7612eb0438d9760c31c04c8b1d5300000041ffe34c8b1d5100000041ffe3cccccccccccc
88776655443322119988776655443322aa99887766554433bbaa998877665544ccbbaa9988
776655ddccbbaa99887766eeddccbbaa998877ffeeddccbbaa998800ffeeddccbbaa991100
ffeeddccbbaa
]])

local function ref_i32(v) return memory.pack("i32", v) end
local function ref_u64(v) return memory.pack("u64", v) end
local function ref_ptr(a) return ffi.cast("void*", a) end
local function ref_clamp(v, lo, hi)
    local n = math.floor(v + 0.5)
    if n < lo then return lo elseif n > hi then return hi end
    return n
end

local function ref_preflight(base)
    if not base or base == 0 or memory.read(base, 2) ~= "MZ" then return false, "invalid image" end
    local offset = memory.unpack("u32", memory.read(base + 0x3c, 4))
    if offset < 0x40 or offset >= 0x1000 then return false, "invalid PE header" end
    local pe = base + offset
    local image_size = memory.unpack("u32", memory.read(pe + 80, 4))
    if memory.read(pe, 6) ~= "PE\0\0\x64\x86"
        or memory.read(pe + 24, 2) ~= "\x0b\x02"
        or image_size < 0x1b95254c or image_size >= 0x60000000
        or memory.read(base + REF_THRESHOLD_SITE, #REF_THRESHOLD_BYTES / 2) ~= ref_bytes(REF_THRESHOLD_BYTES) then
        return false, "unsupported judge/threshold layout"
    end
    for _, sec in ipairs(REF_SECTIONS) do
        if memory.read(base + sec[3], 12) ~= ref_bytes(sec[5])
            or memory.read(base + sec[4], #sec[6] / 2) ~= ref_bytes(sec[6]) then
            return false, "unsupported unwind layout"
        end
    end
    for _, spec in ipairs(REF_SITES) do
        local exp = ref_bytes(spec[2])
        if memory.read(base + spec[1], #exp) ~= exp then
            return false, string.format("judge mismatch at RVA %x", spec[1])
        end
    end
    return true
end

local function ref_build(base, code, ledger)
    local ptrs = {
        base + REF_CONTEXT, ledger, base + 0x5b7776, base + 0x5b77ba, base + 0x5b7dc0,
        base + 0x82b3dc8, base + 0x5b787a, base + 0x5b78e9,
        base + 0x3f716ba, base + 0x3f716c0,
    }
    local targets = {}
    for i, addr in ipairs(ptrs) do targets[i] = ref_u64(addr) end
    local blob = REF_RELAYS:sub(1, REF_POINTERS) .. table.concat(targets)
    local entries = {}
    local reloc = code - base
    for i, sec in ipairs(REF_SECTIONS) do
        entries[i] = ref_i32(reloc + sec[1]) .. ref_i32(reloc + sec[2]) .. ref_i32(reloc + #blob)
        blob = blob .. "\x21\0\0\0" .. ref_bytes(sec[5])
    end
    local table_offset = #blob
    blob = blob .. table.concat(entries)
    local sites = {}
    for _, spec in ipairs(REF_SITES) do
        local addr, orig = base + spec[1], ref_bytes(spec[2])
        local dist = code + spec[3] - addr - 5
        assert(dist >= -2147483648 and dist <= 2147483647, "relay out of range")
        sites[#sites + 1] = {
            address = addr, original = orig,
            patch = "\xe9" .. ref_i32(dist) .. string.rep("\x90", #orig - 5),
        }
    end
    return blob, sites, table_offset, #entries
end

local function ref_protect(addr, len, mode, old)
    return ffi.C.VirtualProtect(ref_ptr(addr), len, mode, old) ~= 0
end
local function ref_flush(addr, len)
    return ffi.C.FlushInstructionCache(ffi.C.GetCurrentProcess(), ref_ptr(addr), len) ~= 0
end
local function ref_put(addr, val)
    ffi.copy(ref_ptr(addr), val, #val)
    return ffi.string(ref_ptr(addr), #val) == val
end
local function ref_write_site(site, data)
    local old = ffi.new("uint32_t[1]")
    if not ref_protect(site.address, #data, 0x40, old) then return false, false end
    site.protection = site.protection or tonumber(old[0])
    local ok = ref_put(site.address, data) and ref_flush(site.address, #data) and ref_protect(site.address, #data, site.protection, old)
    return ok, true
end
local function ref_alloc_near(base)
    local pe = base + memory.unpack("u32", memory.read(base + 0x3c, 4))
    local img_sz = memory.unpack("u32", memory.read(pe + 80, 4))
    local first = math.ceil((base + img_sz) / 0x10000) * 0x10000
    for addr = first, first + 0x10000000 - 1, 0x10000 do
        local res = ffi.C.VirtualAlloc(ref_ptr(addr), REF_CODE_BYTES, 0x3000, 0x04)
        if res ~= nil then return tonumber(ffi.cast("uintptr_t", res)) end
    end
end
local function ref_release(addr)
    if addr then ffi.C.VirtualFree(ref_ptr(addr), 0, 0x8000) end
end

local function ref_activate(base)
    if ref_native_active then return true, "already active", ref_ledger end
    local ok, msg = ref_preflight(base)
    if not ok then return false, msg end
    local alloc = ffi.C.VirtualAlloc(nil, REF_LEDGER_BYTES, 0x3000, 0x04)
    if alloc == nil then return false, "ledger alloc failed" end
    local ledger = tonumber(ffi.cast("uintptr_t", alloc))
    local code = ref_alloc_near(base)
    if not code then ref_release(ledger); return false, "near alloc failed" end
    local blob, sites, tbl_off, unw_cnt = ref_build(base, code, ledger)
    if #blob > REF_CODE_BYTES or not ref_put(code, blob)
        or not ref_protect(code, REF_CODE_BYTES, 0x20, ffi.new("uint32_t[1]"))
        or not ref_flush(code, #blob) then
        ref_release(code); ref_release(ledger)
        return false, "relay prep failed"
    end
    local fn_tbl = ffi.cast("uint32_t*", code + tbl_off)
    if ffi.C.RtlAddFunctionTable(fn_tbl, unw_cnt, base) == 0 then
        ref_release(code); ref_release(ledger)
        return false, "unwind reg failed"
    end
    local done, err = {}, nil
    for _, site in ipairs(sites) do
        if memory.read(site.address, #site.original) ~= site.original then err = "judge changed"; break end
        local chg, att = ref_write_site(site, site.patch)
        if att then done[#done + 1] = site end
        if not chg then err = "relay write failed"; break end
    end
    if err then
        local rb = true
        for i = #done, 1, -1 do rb = ref_write_site(done[i], done[i].original) and rb end
        if rb and ffi.C.RtlDeleteFunctionTable(fn_tbl) ~= 0 then ref_release(code); ref_release(ledger) end
        return false, err .. "; rollback=" .. tostring(rb)
    end
    ref_native_active = true
    ref_ledger = ledger
    return true, "3-Type Referee Engine ready", ledger
end

local function ref_normals(u1, u2)
    local r = math.sqrt(-2 * math.log((u1 + 0.5) / 4294967296))
    local a = 2 * math.pi * (u2 + 0.5) / 4294967296
    return r * math.cos(a), r * math.sin(a)
end

local function ref_roll_match(home, away, info)
    local u1, u2, u3
    if ref_rng then
        local seed = ffi.new("uint32_t[3]")
        if ref_rng.BCryptGenRandom(nil, ffi.cast("uint8_t*", seed), 12, 2) == 0 then
            u1, u2, u3 = tonumber(seed[0]), tonumber(seed[1]), tonumber(seed[2])
        end
    end
    if not u1 then
        u1 = math.random(0, 4294967295)
        u2 = math.random(0, 4294967295)
        u3 = math.random(0, 4294967295)
    end

    if ref_mode == "AUTO" then
        local p = (u3 + 0.5) / 4294967296
        if p < 0.65 then active_ref_type = "REALISTIC"
        elseif p < 0.85 then active_ref_type = "RUTHLESS"
        else active_ref_type = "BLIND" end
    else
        active_ref_type = ref_mode
    end

    local z1, z2 = ref_normals(u1, u2)
    local h40, a40, h60, a60
    if active_ref_type == "REALISTIC" then
        local s = 0.05 * z1
        h40 = ref_clamp(40 * (1 + s) - z2 * 1.2, 34, 46)
        a40 = ref_clamp(40 * (1 + s) + z2 * 1.2, 34, 46)
        h60 = ref_clamp(60 * (1 + s) - z2 * 1.5, 54, 66)
        a60 = ref_clamp(60 * (1 + s) + z2 * 1.5, 54, 66)
    elseif active_ref_type == "RUTHLESS" then
        local s = 0.04 * z1
        h40 = ref_clamp(31 * (1 + s) - z2 * 1.5, 24, 36)
        a40 = ref_clamp(31 * (1 + s) + z2 * 1.5, 24, 36)
        h60 = ref_clamp(46 * (1 + s) - z2 * 2.0, 38, 52)
        a60 = ref_clamp(46 * (1 + s) + z2 * 2.0, 38, 52)
    else -- BLIND / CHAOS
        local bias = z2 * 5.5
        h40 = ref_clamp(53 + z1 * 3.5 - bias, 44, 66)
        a40 = ref_clamp(53 + z1 * 3.5 + bias, 44, 66)
        h60 = ref_clamp(54 + z1 * 4.5 - bias * 0.7, 40, 66)
        a60 = ref_clamp(54 + z1 * 4.5 + bias * 0.7, 40, 66)
    end

    active_ref_gates = string.format("%d/%d | %d/%d", h40, a40, h60, a60)
    if ref_native_active and ref_ledger then
        local bias_ptr = ffi.cast("uint64_t*", ref_ledger + REF_MATCH_GATES)
        local bind_ptr = ffi.cast("uint64_t*", ref_ledger + REF_MATCH_BINDING)
        bias_ptr[0] = 0
        bind_ptr[0] = 0
        ref_serial = ref_serial % 65535 + 1
        bias_ptr[0] = ref_serial * 4294967296 + h40 + a40 * 256 + h60 * 65536 + a60 * 16777216
    end
    log(string.format("[EC27 Ref] %s (mode=%s) | H=%d A=%d | Gates 40=%d/%d 60=%d/%d",
        active_ref_type, ref_mode, home or 0, away or 0, h40, a40, h60, a60))
end

local param_list = {
    -- SOL SÜTUN (Tempo, Top, Hatalar, Kaleci, Hakem, ADV 1)
    {name = "Match Tempo",   key = "e1",  step = 0.05},
    {name = "Ball Frict",    key = "e11", step = 0.01},
    {name = "Ball Bounce",   key = "e12", step = 0.01},
    {name = "1st Touch Err", key = "e2",  step = 0.01},
    {name = "Pl. Pass Err",  key = "e6",  step = 0.01},
    {name = "CPU Pass Err",  key = "e7",  step = 0.01},
    {name = "Pl. Shot Err",  key = "e8",  step = 0.01},
    {name = "CPU Shot Err",  key = "e9",  step = 0.01},
    {name = "Shot Power",    key = "e10", step = 0.01},
    {name = "GK Reaction",   key = "e13", step = 0.01},
    {name = "Injury Prob",   key = "e21", step = 0.01},
    {name = "Foul Thresh",   key = "e24", step = 0.05},
    {name = "Yellow Prob",   key = "e25", step = 10.0, is_int = true},
    {name = "Red Prob",      key = "e26", step = 10.0, is_int = true},
    {name = "Foul Severity", key = "e27", step = 5.0,  is_int = true},
    {name = "ADV: Tackl Acc", key = "DfTackleAccuracy", step = 0.05, is_adv = true},
    {name = "ADV: Aggress",   key = "DfAggression", step = 0.1, is_adv = true},

    -- SAĞ SÜTUN (Fizik, Dayanıklılık, Yapay Zeka, ADV 2)
    {name = "Pl. Inertia",   key = "e3",  step = 0.01},
    {name = "Phys Contact",  key = "e4",  step = 0.01},
    {name = "Shield Stren",  key = "e5",  step = 0.01},
    {name = "Sprint Touch",  key = "e22", step = 0.01},
    {name = "Dribble Frict", key = "e23", step = 0.01},
    {name = "Stamina Loss",  key = "e14", step = 0.01},
    {name = "Dash Stamina",  key = "e15", step = 0.01},
    {name = "CPU Pressing",  key = "e16", step = 0.01},
    {name = "Def Line Hght", key = "e17", step = 0.01},
    {name = "AI React Time", key = "e18", step = 0.01},
    {name = "AI Skills",     key = "e19", step = 0.01},
    {name = "ADV: Supp Dist", key = "ObSupportDistance", step = 0.1, is_adv = true},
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
    if not f then return {DEFAULT={}}, {"DEFAULT"} end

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
            if k and v then t[current_section][k] = tonumber(v) or v end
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
                if item.is_int then
                    f:write(string.format("%s = %d\n", item.key, math.floor(val + 0.5)))
                else
                    f:write(string.format("%s = %.3f\n", item.key, val))
                end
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
    local rmode = "AUTO"
    if f then
        local content = f:read("*a")
        f:close()
        if content then
            local profile = string.match(content, "active_profile%s*=%s*([%w_]+)")
            if profile then prof = profile end
            local rm = string.match(content, "ref_mode%s*=%s*(%a+)")
            if rm then
                for i, nm in ipairs(REF_MODES) do
                    if nm == rm then rmode = rm; ref_mode_idx = i; break end
                end
            end
        end
    end
    return prof, sc_en, rmode
end

local function save_config(profile_name, is_script_on)
    local f = io.open(config_file, "w")
    if f then
        f:write("active_profile=" .. profile_name .. "\n")
        f:write("script_enabled=0\n")
        f:write("ref_mode=" .. ref_mode .. "\n")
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

    -- Apply active 3-Type Referee multipliers on top of league base e24..e27
    local m24, m25, m26, m27 = 1.0, 1.0, 1.0, 1.0
    if active_ref_type == "RUTHLESS" then
        m24, m25, m26, m27 = 0.82, 1.35, 1.45, 1.15
    elseif active_ref_type == "BLIND" then
        m24, m25, m26, m27 = 1.28, 0.72, 1.85, 1.25
    end
    if v.e24 then settings.foul_threshold = v.e24 * m24 end
    if v.e25 then settings.yellow_card_prob = math.floor(v.e25 * m25 + 0.5) end
    if v.e26 then settings.red_card_prob = math.floor(v.e26 * m26 + 0.5) end
    if v.e27 then settings.foul_severity_multiplier = math.floor(v.e27 * m27 + 0.5) end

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

function m.set_teams(ctx, home, away)
    if type(home) ~= "number" or type(away) ~= "number"
        or home < 0 or home >= 0x1ffff or away < 0 or away >= 0x1ffff then
        if ref_native_active and ref_ledger then
            ffi.cast("uint64_t*", ref_ledger + REF_MATCH_GATES)[0] = 0
            ffi.cast("uint64_t*", ref_ledger + REF_MATCH_BINDING)[0] = 0
        end
        ref_current = nil
        return
    end
    if ref_current and ref_current.home == home and ref_current.away == away
        and ref_current.id == ctx.match_id and ref_current.leg == ctx.match_leg then
        return
    end
    ref_current = { home = home, away = away, id = ctx.match_id, leg = ctx.match_leg }
    ref_roll_match(home, away, ctx)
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

local function format_display_value(item, val)
    if item.is_int then
        return string.format("%6d", math.floor(val + 0.5))
    else
        return string.format("%6.3f", val)
    end
end

function m.overlay_on(ctx)
    local p = profiles[selected_profile] or {}
    local adv_p = profiles[selected_profile .. "_ADV"] or {}

    local out = "========================================================================\n"
    out = out .. "      EC27 Gameplay Code v2.0 (PC VERSION + 3-TYPE REFEREE)\n"
    out = out .. "========================================================================\n"
    out = out .. string.format(" ACTIVE MODULE   : %-15s | STATUS: %s\n", saved_profile, infoText)
    out = out .. string.format(" SELECTED MODULE : %-15s | REF MODE: %s\n", selected_profile, ref_mode)
    out = out .. string.format(" MATCH REFEREE   : %-15s | GATES(40|60): %s%s\n",
        active_ref_type, active_ref_gates, ref_native_active and " [NATIVE]" or " [INI]")
    out = out .. "------------------------------------------------------------------------\n"

    local half = math.ceil(#param_list / 2)
    for i = 1, half do
        local idx1 = i
        local item1 = param_list[idx1]
        local prefix1 = (idx1 == edit_idx) and " >>>" or "    "
        local val1 = item1.is_adv and (adv_p[item1.key] or 0) or (p[item1.key] or 0)

        local formatted1 = format_display_value(item1, val1)
        local str1 = string.format("%s %-14s : %-8s", prefix1, item1.name, formatted1)

        local str2 = ""
        local idx2 = i + half
        local item2 = param_list[idx2]
        if item2 then
            local prefix2 = (idx2 == edit_idx) and " >>>" or "    "
            local val2 = item2.is_adv and (adv_p[item2.key] or 0) or (p[item2.key] or 0)
            local formatted2 = format_display_value(item2, val2)
            str2 = string.format("   ||%s %-14s : %-8s", prefix2, item2.name, formatted2)
        end
        out = out .. str1 .. str2 .. "\n"
    end

    out = out .. "------------------------------------------------------------------------\n"
    out = out .. " [NUM 7] / [NUM 9] : PREV/NEXT LEAGUE   | [ENTER] : APPLY & SAVE\n"
    out = out .. " [NUM 8] / [NUM 2] : SELECT PARAMETER   | [NUM 3] : REF MODE (AUTO/3-TYPE)\n"
    out = out .. " [NUM 4] / [NUM 6] : CHANGE VALUE       | [NUM 0] : RELOAD DB\n"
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
    elseif vkey == 0x63 then -- NUM 3: Cycle Referee Mode
        ref_mode_idx = (ref_mode_idx % #REF_MODES) + 1
        ref_mode = REF_MODES[ref_mode_idx]
        save_config(saved_profile, false)
        ref_roll_match(0, 0, ctx)
        infoText = "REF MODE: " .. ref_mode .. " (" .. active_ref_type .. ")"
    elseif vkey == 0x0D then
        saved_profile = selected_profile
        local prof_saved = save_all_profiles()
        local conf_saved = save_config(saved_profile, false)
        if prof_saved and conf_saved then
            infoText = "APPLIED & SAVED: " .. saved_profile
        end
    elseif vkey == 0x60 then
        profiles, profile_names = load_profiles()
        saved_profile, script_enabled, ref_mode = load_config()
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
    if not ffi then error('LuaJIT FFI is disabled.') end
    ffi.cdef[[
        uint8_t* GetModuleHandleA(const char* name);
        uint8_t* VirtualAlloc(void* address, size_t size, uint32_t kind, uint32_t protection);
        int VirtualFree(void* address, size_t size, uint32_t kind);
        int VirtualProtect(void* address, size_t size, uint32_t protection, uint32_t* old);
        void* GetCurrentProcess(void);
        int FlushInstructionCache(void* process, const void* address, uint64_t size);
        uint8_t RtlAddFunctionTable(uint32_t* table, uint32_t count, uint64_t base);
        uint8_t RtlDeleteFunctionTable(uint32_t* table);
        int32_t BCryptGenRandom(void* algorithm, uint8_t* buffer, uint32_t size, uint32_t flags);
    ]]
    math.randomseed(os.time())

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

    -- Initialize Native 3-Type Referee Hook (FL27 Normal)
    local image = ffi.C.GetModuleHandleA(nil)
    if image ~= nil then
        ref_base = tonumber(ffi.cast("uintptr_t", image))
        ref_rng = ffi.load("bcrypt")
        local ok, msg = ref_activate(ref_base)
        log("[EC27 Ref] " .. (ok and "ACTIVE: " or "FALLBACK (INI only): ") .. tostring(msg))
    end

    profiles, profile_names = load_profiles()
    saved_profile, script_enabled, ref_mode = load_config()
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
    ctx.register("set_teams", m.set_teams)
    ctx.register("overlay_on", m.overlay_on)
    ctx.register("key_down", m.key_down)
    ctx.register("set_match_settings", m.set_match_settings)
    ctx.register("display_frame", m.display_frame)
end

return m
