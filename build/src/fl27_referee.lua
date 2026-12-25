--=============================================================================
-- FL27 Dynamic & Drunk Referee Engine v1.0 | By Emre Cakir
-- Standalone Native FL27 Judge Hook + Live Foul/Card/Bias/Drunk Controller
--
-- COMPATIBILITY:
--   - Designed to run alongside cleaned ec27.lua v2.1 (referee stripped).
--   - Uses exclusive native Judge RVAs (0x5B7DB9, 0x5B776F, 0x3F716B4).
--   - 100% compatible with handball.lua, RealAddedTime.lua, MatchFocus.lua,
--     TVReplayCamera.lua, and fl27_world_archive.lua.
--   - Requires: luajit.ext.enabled = 1 in sider.ini
--
-- SIDER OVERLAY CONTROLS (Space -> press 1 until FL27 Referee Engine v1.0):
--   [6]       : Cycle Referee Mode (AUTO / REALISTIC / RUTHLESS / BLIND /
--               HOME_BIAS / AWAY_BIAS / TIPSY / DRUNK / CUSTOM)
--   [7]       : Re-Roll Match Referee / Trigger Instant Drunk Mood Swing
--   [9] / [0] : Previous / Next Parameter
--   [-] / [+] : Decrease / Increase Value (live update on native gates!)
--   [8]       : Reset Current Mode Defaults
--   [ENTER]   : Save Settings to modules\fl27_referee.ini
--=============================================================================

local m = { version = "1.0" }
local _ffi = ffi

if _ffi and not _ffi._fr1_cdef then
    _ffi.cdef[[
        uint8_t* _fr_gmh(const char* name) __asm__("GetModuleHandleA");
        uint8_t* _fr_va(void* address, size_t size, uint32_t kind, uint32_t protection) __asm__("VirtualAlloc");
        int      _fr_vf(void* address, size_t size, uint32_t kind) __asm__("VirtualFree");
        int      _fr_vp(void* address, size_t size, uint32_t protection, uint32_t* old) __asm__("VirtualProtect");
        void*    _fr_gcp(void) __asm__("GetCurrentProcess");
        int      _fr_fic(void* process, const void* address, uint64_t size) __asm__("FlushInstructionCache");
        uint8_t  _fr_raft(uint32_t* table, uint32_t count, uint64_t base) __asm__("RtlAddFunctionTable");
        uint8_t  _fr_rdft(uint32_t* table) __asm__("RtlDeleteFunctionTable");
        uint32_t _fr_gtc(void) __asm__("GetTickCount");
    ]]
    _ffi._fr1_cdef = true
end

-- ============================================================================
-- Native FL27 Judge Hook Constants (Verified from FL27 EXE)
-- ============================================================================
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

-- ============================================================================
-- Referee Modes & Parameter Profiles
-- Native Gate Scale (1..79):
--   Lower  = STRICTER (more fouls & cards called)
--   Higher = BLINDER  (more tackles ignored / lenient)
--   h40 / a40 = Home / Away foul & yellow contact gate (stock = 40)
--   h60 / a60 = Home / Away severe / red contact gate  (stock = 60)
-- ============================================================================
local MODES = {
    "AUTO",
    "REALISTIC",
    "RUTHLESS",
    "BLIND",
    "HOME_BIAS",
    "AWAY_BIAS",
    "TIPSY",
    "DRUNK",
    "CUSTOM",
}

local MODE_DESC = {
    AUTO      = "Random match ref (50% Real / 15% Ruthless / 15% Blind / 10% Tipsy / 10% Biased)",
    REALISTIC = "Balanced modern referee (fair fouls & cards)",
    RUTHLESS  = "Card-happy strict referee (every hard tackle = card)",
    BLIND     = "Classic English ref (lets heavy tackles slide)",
    HOME_BIAS = "Rigged for HOME (blind to home fouls, ruthless on away!)",
    AWAY_BIAS = "Rigged for AWAY (ruthless on home, blind to away fouls!)",
    TIPSY     = "Slightly drunk: mood wobbles mildly every ~18s during match",
    DRUNK     = "TOTALLY DRUNK: wild live mood swings (Blind -> Red Maniac -> Biased!)",
    CUSTOM    = "Manual fine-tuning for all foul, card & Home/Away gates",
}

local MODE_DEFAULTS = {
    REALISTIC = { foul_thresh = 0.33, yellow = 1050, red = 1000, sev = 110, h40 = 40, a40 = 40, h60 = 60, a60 = 60 },
    RUTHLESS  = { foul_thresh = 0.22, yellow = 1550, red = 1500, sev = 125, h40 = 28, a40 = 28, h60 = 42, a60 = 42 },
    BLIND     = { foul_thresh = 0.52, yellow = 680,  red = 720,  sev = 90,  h40 = 58, a40 = 58, h60 = 66, a60 = 66 },
    HOME_BIAS = { foul_thresh = 0.34, yellow = 1250, red = 1250, sev = 115, h40 = 65, a40 = 22, h60 = 70, a60 = 34 },
    AWAY_BIAS = { foul_thresh = 0.34, yellow = 1250, red = 1250, sev = 115, h40 = 22, a40 = 65, h60 = 34, a60 = 70 },
    TIPSY     = { foul_thresh = 0.35, yellow = 1150, red = 1300, sev = 115, h40 = 42, a40 = 42, h60 = 55, a60 = 55 },
    DRUNK     = { foul_thresh = 0.30, yellow = 1400, red = 1850, sev = 135, h40 = 40, a40 = 40, h60 = 45, a60 = 45 },
    CUSTOM    = { foul_thresh = 0.33, yellow = 1050, red = 1000, sev = 110, h40 = 40, a40 = 40, h60 = 60, a60 = 60 },
}

local DRUNK_MOODS = {
    { name = "BLACKOUT BLIND (Sees Nothing!)", h40 = 72, a40 = 72, h60 = 76, a60 = 76 },
    { name = "RED CARD MANIAC (Furious!)",     h40 = 14, a40 = 14, h60 = 20, a60 = 20 },
    { name = "DRUNK HOME FAN (Loves Home!)",   h40 = 72, a40 = 16, h60 = 75, a60 = 24 },
    { name = "DRUNK AWAY FAN (Loves Away!)",   h40 = 16, a40 = 72, h60 = 24, a60 = 75 },
    { name = "DOUBLE VISION (Random Chaos)",   random_chaos = true },
}

local CFG = {
    mode           = "AUTO",
    foul_thresh    = 0.330,
    yellow_prob    = 1050,
    red_prob       = 1000,
    foul_severity  = 110,
    h40            = 40,
    a40            = 40,
    h60            = 60,
    a60            = 60,
    drunk_interval = 12, -- seconds between live mood swings in DRUNK mode (TIPSY uses 1.5x)
}

local UI_PROPS = {
    { key = "foul_thresh",    label = "Foul Threshold",       step = 0.02, min = 0.05, max = 1.20, fmt = "%.3f", affects_ini = true },
    { key = "yellow_prob",    label = "Yellow Card Prob",     step = 25,   min = 100,  max = 3000, is_int = true, affects_ini = true },
    { key = "red_prob",       label = "Red Card Prob",        step = 25,   min = 100,  max = 3000, is_int = true, affects_ini = true },
    { key = "foul_severity",  label = "Foul Severity Mult",   step = 5,    min = 40,   max = 250,  is_int = true, affects_ini = true },
    { key = "h40",            label = "Home Foul Gate (40)",  step = 2,    min = 8,    max = 78,   is_int = true, is_gate = true },
    { key = "a40",            label = "Away Foul Gate (40)",  step = 2,    min = 8,    max = 78,   is_int = true, is_gate = true },
    { key = "h60",            label = "Home Card Gate (60)",  step = 2,    min = 8,    max = 78,   is_int = true, is_gate = true },
    { key = "a60",            label = "Away Card Gate (60)",  step = 2,    min = 8,    max = 78,   is_int = true, is_gate = true },
    { key = "drunk_interval", label = "Drunk Swing (sec)",    step = 2,    min = 4,    max = 60,   is_int = true, is_timing = true },
}

local S = {
    ini_path = "",
    native_active = false,
    native_msg = "Not initialized",
    ledger = nil,
    base = 0,
    serial = 0,
    current_match = nil,
    mode_idx = 1,
    active_type = "REALISTIC",
    live_mood = "Normal",
    cur_h40 = 40, cur_a40 = 40, cur_h60 = 60, cur_a60 = 60,
    last_swing_time = 0,
    swing_count = 0,
    sel_idx = 1,
    last_key_time = 0,
    info = "READY",
    rng_state = 123456789,
}

-- ============================================================================
-- Helpers & Deterministic-Free Fast RNG (No external DLLs required)
-- ============================================================================
local function clamp_int(v, lo, hi)
    local n = math.floor(v + 0.5)
    if n < lo then return lo elseif n > hi then return hi end
    return n
end

local function clamp_f(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

local function rng_seed()
    local ticks = _ffi and tonumber(_ffi.C._fr_gtc()) or 0
    local s = (os.time() * 1103515245 + ticks * 12345 + math.floor(os.clock() * 100000)) % 2147483647
    if s <= 0 then s = 987654321 end
    S.rng_state = s
end

local function rng_u32()
    -- Park-Miller + Weyl mix (pure Lua 53-bit float safe)
    S.rng_state = (S.rng_state * 48271) % 2147483647
    return S.rng_state
end

local function rng_unit()
    return (rng_u32() - 0.5) / 2147483646.0
end

local function rng_range(lo, hi)
    return lo + math.floor(rng_unit() * (hi - lo + 1))
end

local function rng_normal()
    local u1 = clamp_f(rng_unit(), 0.0001, 0.9999)
    local u2 = rng_unit()
    return math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2)
end

-- ============================================================================
-- Native FL27 Judge Hook Installation (Exact Preflight + Safe Rollback)
-- ============================================================================
local function ref_i32(v) return memory.pack("i32", v) end
local function ref_u64(v) return memory.pack("u64", v) end
local function ref_ptr(a) return _ffi.cast("void*", _ffi.cast("uintptr_t", a)) end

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
            return false, string.format("site already hooked or mismatch at RVA 0x%X (clean ec27.lua?)", spec[1])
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
        if dist < -2147483648 or dist > 2147483647 then return nil, "relay out of range" end
        sites[#sites + 1] = {
            address = addr, original = orig,
            patch = "\xe9" .. ref_i32(dist) .. string.rep("\x90", #orig - 5),
        }
    end
    return blob, sites, table_offset, #entries
end

local function ref_protect(addr, len, mode, old)
    return _ffi.C._fr_vp(ref_ptr(addr), len, mode, old) ~= 0
end

local function ref_flush(addr, len)
    return _ffi.C._fr_fic(_ffi.C._fr_gcp(), ref_ptr(addr), len) ~= 0
end

local function ref_put(addr, val)
    _ffi.copy(ref_ptr(addr), val, #val)
    return _ffi.string(ref_ptr(addr), #val) == val
end

local function ref_write_site(site, data)
    local old = _ffi.new("uint32_t[1]")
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
        local res = _ffi.C._fr_va(ref_ptr(addr), REF_CODE_BYTES, 0x3000, 0x04)
        if res ~= nil then return tonumber(_ffi.cast("uintptr_t", res)) end
    end
    return nil
end

local function ref_release(addr)
    if addr then _ffi.C._fr_vf(ref_ptr(addr), 0, 0x8000) end
end

local function ref_activate(base)
    if S.native_active then return true, "already active" end
    local ok, msg = ref_preflight(base)
    if not ok then return false, msg end

    local alloc = _ffi.C._fr_va(nil, REF_LEDGER_BYTES, 0x3000, 0x04)
    if alloc == nil then return false, "ledger alloc failed" end
    local ledger = tonumber(_ffi.cast("uintptr_t", alloc))
    local code = ref_alloc_near(base)
    if not code then ref_release(ledger); return false, "near alloc failed" end

    local blob, sites, tbl_off, unw_cnt = ref_build(base, code, ledger)
    if not blob then
        ref_release(code); ref_release(ledger)
        return false, tostring(sites)
    end
    if #blob > REF_CODE_BYTES or not ref_put(code, blob)
        or not ref_protect(code, REF_CODE_BYTES, 0x20, _ffi.new("uint32_t[1]"))
        or not ref_flush(code, #blob) then
        ref_release(code); ref_release(ledger)
        return false, "relay prep failed"
    end

    local fn_tbl = _ffi.cast("uint32_t*", _ffi.cast("uintptr_t", code + tbl_off))
    if _ffi.C._fr_raft(fn_tbl, unw_cnt, base) == 0 then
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
        if rb and _ffi.C._fr_rdft(fn_tbl) ~= 0 then ref_release(code); ref_release(ledger) end
        return false, err .. "; rollback=" .. tostring(rb)
    end

    S.native_active = true
    S.ledger = ledger
    return true, "Native FL27 Judge Engine ACTIVE"
end

-- ============================================================================
-- Native Gate Writer (Supports Live Mid-Match Updates without Breaking Bind!)
-- ============================================================================
local function push_native_gates(h40, a40, h60, a60, reset_binding)
    h40 = clamp_int(h40, 1, 79)
    a40 = clamp_int(a40, 1, 79)
    h60 = clamp_int(h60, 1, 79)
    a60 = clamp_int(a60, 1, 79)
    S.cur_h40, S.cur_a40, S.cur_h60, S.cur_a60 = h40, a40, h60, a60

    if not S.native_active or not S.ledger then return end
    local gates_ptr = _ffi.cast("uint64_t*", _ffi.cast("uintptr_t", S.ledger + REF_MATCH_GATES))
    if reset_binding then
        local bind_ptr = _ffi.cast("uint64_t*", _ffi.cast("uintptr_t", S.ledger + REF_MATCH_BINDING))
        gates_ptr[0] = 0
        bind_ptr[0] = 0
    end
    S.serial = (S.serial % 65535) + 1
    gates_ptr[0] = S.serial * 4294967296 + h40 + a40 * 256 + h60 * 65536 + a60 * 16777216
end

local function clear_native_gates()
    if not S.native_active or not S.ledger then return end
    _ffi.cast("uint64_t*", _ffi.cast("uintptr_t", S.ledger + REF_MATCH_GATES))[0] = 0
    _ffi.cast("uint64_t*", _ffi.cast("uintptr_t", S.ledger + REF_MATCH_BINDING))[0] = 0
end

-- ============================================================================
-- INI Load / Save (modules\fl27_referee.ini)
-- ============================================================================
local function load_mode_defaults(mode_name)
    local d = MODE_DEFAULTS[mode_name] or MODE_DEFAULTS.REALISTIC
    CFG.foul_thresh   = d.foul_thresh
    CFG.yellow_prob   = d.yellow
    CFG.red_prob      = d.red
    CFG.foul_severity = d.sev
    CFG.h40           = d.h40
    CFG.a40           = d.a40
    CFG.h60           = d.h60
    CFG.a60           = d.a60
end

local function save_ini()
    if S.ini_path == "" then return false end
    local f = io.open(S.ini_path, "wb")
    if not f then return false end
    local lines = {
        "; FL27 Dynamic & Drunk Referee Engine v" .. m.version .. " (By Emre Cakir)",
        "mode = " .. CFG.mode,
        string.format("foul_thresh = %.3f", CFG.foul_thresh),
        string.format("yellow_prob = %d", clamp_int(CFG.yellow_prob, 100, 3000)),
        string.format("red_prob = %d", clamp_int(CFG.red_prob, 100, 3000)),
        string.format("foul_severity = %d", clamp_int(CFG.foul_severity, 40, 250)),
        string.format("h40 = %d", clamp_int(CFG.h40, 8, 78)),
        string.format("a40 = %d", clamp_int(CFG.a40, 8, 78)),
        string.format("h60 = %d", clamp_int(CFG.h60, 8, 78)),
        string.format("a60 = %d", clamp_int(CFG.a60, 8, 78)),
        string.format("drunk_interval = %d", clamp_int(CFG.drunk_interval, 4, 60)),
    }
    f:write(table.concat(lines, "\r\n") .. "\r\n")
    f:close()
    return true
end

local function load_ini()
    if S.ini_path == "" then return end
    local f = io.open(S.ini_path, "r")
    if not f then return end
    for ln in f:lines() do
        local k, v = ln:match("^%s*([%w_]+)%s*=%s*([%w_%-%.]+)")
        if k and v then
            if k == "mode" then
                for i, nm in ipairs(MODES) do
                    if nm == v then CFG.mode = nm; S.mode_idx = i; break end
                end
            elseif CFG[k] ~= nil then
                local n = tonumber(v)
                if n then CFG[k] = n end
            end
        end
    end
    f:close()
    CFG.foul_thresh    = clamp_f(CFG.foul_thresh, 0.05, 1.20)
    CFG.yellow_prob    = clamp_int(CFG.yellow_prob, 100, 3000)
    CFG.red_prob       = clamp_int(CFG.red_prob, 100, 3000)
    CFG.foul_severity  = clamp_int(CFG.foul_severity, 40, 250)
    CFG.h40            = clamp_int(CFG.h40, 8, 78)
    CFG.a40            = clamp_int(CFG.a40, 8, 78)
    CFG.h60            = clamp_int(CFG.h60, 8, 78)
    CFG.a60            = clamp_int(CFG.a60, 8, 78)
    CFG.drunk_interval = clamp_int(CFG.drunk_interval, 4, 60)
end

-- ============================================================================
-- Referee Personality & Live Drunk Mood Generator
-- ============================================================================
local function trigger_drunk_swing(reset_binding)
    local rt = S.active_type
    local h40, a40, h60, a60
    if rt == "DRUNK" then
        local idx = rng_range(1, #DRUNK_MOODS)
        local mood = DRUNK_MOODS[idx]
        S.live_mood = mood.name
        if mood.random_chaos then
            h40 = rng_range(12, 74)
            a40 = rng_range(12, 74)
            h60 = rng_range(16, 76)
            a60 = rng_range(16, 76)
        else
            h40 = clamp_int(mood.h40 + rng_range(-4, 4), 10, 78)
            a40 = clamp_int(mood.a40 + rng_range(-4, 4), 10, 78)
            h60 = clamp_int(mood.h60 + rng_range(-4, 4), 14, 78)
            a60 = clamp_int(mood.a60 + rng_range(-4, 4), 14, 78)
        end
    else
        -- TIPSY: milder unpredictable shifts
        local roll = rng_unit()
        if roll < 0.25 then
            S.live_mood = "Tipsy: Missed Whistle"
            h40, a40, h60, a60 = rng_range(52, 66), rng_range(52, 66), rng_range(58, 72), rng_range(58, 72)
        elseif roll < 0.50 then
            S.live_mood = "Tipsy: Overreacting!"
            h40, a40, h60, a60 = rng_range(22, 32), rng_range(22, 32), rng_range(30, 44), rng_range(30, 44)
        elseif roll < 0.70 then
            S.live_mood = "Tipsy: Confused Bias"
            local fav_home = (rng_unit() < 0.5)
            h40 = fav_home and rng_range(52, 64) or rng_range(26, 36)
            a40 = fav_home and rng_range(26, 36) or rng_range(52, 64)
            h60 = fav_home and rng_range(58, 68) or rng_range(36, 48)
            a60 = fav_home and rng_range(36, 48) or rng_range(58, 68)
        else
            S.live_mood = "Tipsy: Almost Sober"
            h40, a40, h60, a60 = rng_range(36, 44), rng_range(36, 44), rng_range(54, 64), rng_range(54, 64)
        end
    end
    S.swing_count = S.swing_count + 1
    S.last_swing_time = os.clock()
    push_native_gates(h40, a40, h60, a60, reset_binding)
    log(string.format("[fl27_referee] Live Mood Swing #%d (%s -> %s) | Gates %d/%d | %d/%d",
        S.swing_count, rt, S.live_mood, S.cur_h40, S.cur_a40, S.cur_h60, S.cur_a60))
end

local function roll_match_referee(home, away, reset_binding)
    if CFG.mode == "AUTO" then
        local p = rng_unit()
        if     p < 0.50 then S.active_type = "REALISTIC"
        elseif p < 0.65 then S.active_type = "RUTHLESS"
        elseif p < 0.80 then S.active_type = "BLIND"
        elseif p < 0.90 then S.active_type = "TIPSY"
        elseif p < 0.95 then S.active_type = "HOME_BIAS"
        else                 S.active_type = "AWAY_BIAS"
        end
    else
        S.active_type = CFG.mode
    end

    S.swing_count = 0
    S.last_swing_time = os.clock()

    if S.active_type == "DRUNK" or S.active_type == "TIPSY" then
        trigger_drunk_swing(reset_binding)
        return
    end

    local h40, a40, h60, a60
    if S.active_type == "CUSTOM" then
        S.live_mood = "Manual Custom Gates"
        h40, a40, h60, a60 = CFG.h40, CFG.a40, CFG.h60, CFG.a60
    elseif S.active_type == "REALISTIC" then
        S.live_mood = "Balanced Match Control"
        local z1, z2 = rng_normal(), rng_normal()
        local s = 0.05 * z1
        h40 = clamp_int(40 * (1 + s) - z2 * 1.2, 34, 46)
        a40 = clamp_int(40 * (1 + s) + z2 * 1.2, 34, 46)
        h60 = clamp_int(60 * (1 + s) - z2 * 1.5, 54, 66)
        a60 = clamp_int(60 * (1 + s) + z2 * 1.5, 54, 66)
    elseif S.active_type == "RUTHLESS" then
        S.live_mood = "Zero Tolerance (Strict)"
        local z1, z2 = rng_normal(), rng_normal()
        local s = 0.04 * z1
        h40 = clamp_int(28 * (1 + s) - z2 * 1.4, 20, 34)
        a40 = clamp_int(28 * (1 + s) + z2 * 1.4, 20, 34)
        h60 = clamp_int(42 * (1 + s) - z2 * 1.8, 32, 50)
        a60 = clamp_int(42 * (1 + s) + z2 * 1.8, 32, 50)
    elseif S.active_type == "BLIND" then
        S.live_mood = "Play On (Very Lenient)"
        local z1, z2 = rng_normal(), rng_normal()
        h40 = clamp_int(58 + z1 * 3.0 - z2 * 2.5, 48, 70)
        a40 = clamp_int(58 + z1 * 3.0 + z2 * 2.5, 48, 70)
        h60 = clamp_int(66 + z1 * 3.0 - z2 * 2.0, 56, 76)
        a60 = clamp_int(66 + z1 * 3.0 + z2 * 2.0, 56, 76)
    elseif S.active_type == "HOME_BIAS" then
        S.live_mood = "12th Man for HOME!"
        h40 = rng_range(60, 72)
        a40 = rng_range(18, 28)
        h60 = rng_range(66, 76)
        a60 = rng_range(28, 40)
    else -- AWAY_BIAS
        S.live_mood = "12th Man for AWAY!"
        h40 = rng_range(18, 28)
        a40 = rng_range(60, 72)
        h60 = rng_range(28, 40)
        a60 = rng_range(66, 76)
    end

    push_native_gates(h40, a40, h60, a60, reset_binding)
    log(string.format("[fl27_referee] Match Ref=%s (mode=%s) | H=%d A=%d | Gates 40=%d/%d 60=%d/%d",
        S.active_type, CFG.mode, home or 0, away or 0, S.cur_h40, S.cur_a40, S.cur_h60, S.cur_a60))
end

-- ============================================================================
-- Sider Callbacks
-- ============================================================================
function m.set_teams(ctx, home, away)
    if type(home) ~= "number" or type(away) ~= "number"
        or home < 0 or home >= 0x1ffff or away < 0 or away >= 0x1ffff then
        clear_native_gates()
        S.current_match = nil
        return
    end
    if S.current_match and S.current_match.home == home and S.current_match.away == away
        and S.current_match.id == ctx.match_id and S.current_match.leg == ctx.match_leg then
        return
    end
    S.current_match = { home = home, away = away, id = ctx.match_id, leg = ctx.match_leg }
    roll_match_referee(home, away, true)
end

function m.set_match_settings(ctx, settings)
    if not settings or ctx.is_simulated_match then return end
    local d = (CFG.mode == "CUSTOM") and {
        foul_thresh = CFG.foul_thresh,
        yellow      = CFG.yellow_prob,
        red         = CFG.red_prob,
        sev         = CFG.foul_severity,
    } or (MODE_DEFAULTS[S.active_type] or MODE_DEFAULTS.REALISTIC)

    settings.foul_threshold           = d.foul_thresh
    settings.yellow_card_prob         = clamp_int(d.yellow, 100, 3000)
    settings.red_card_prob            = clamp_int(d.red, 100, 3000)
    settings.foul_severity_multiplier = clamp_int(d.sev, 40, 250)
end

function m.display_frame(ctx)
    if not S.current_match or not S.native_active then return end
    if S.active_type ~= "DRUNK" and S.active_type ~= "TIPSY" then return end
    local now = os.clock()
    local interval = (S.active_type == "DRUNK") and CFG.drunk_interval or math.floor(CFG.drunk_interval * 1.6)
    if (now - S.last_swing_time) >= interval then
        -- Live mid-match swing: do NOT reset match binding (reset_binding = false)
        trigger_drunk_swing(false)
    end
end

local function fmt_val(p)
    local v = CFG[p.key]
    if p.is_int then
        return string.format("%d", clamp_int(v, p.min, p.max))
    end
    return string.format(p.fmt, v)
end

function m.overlay_on(ctx)
    local p = UI_PROPS[S.sel_idx]
    local d = (CFG.mode == "CUSTOM") and CFG or (MODE_DEFAULTS[S.active_type] or MODE_DEFAULTS.REALISTIC)
    local act_thresh = (CFG.mode == "CUSTOM") and CFG.foul_thresh or d.foul_thresh
    local act_yel    = (CFG.mode == "CUSTOM") and CFG.yellow_prob or d.yellow
    local act_red    = (CFG.mode == "CUSTOM") and CFG.red_prob    or d.red
    local act_sev    = (CFG.mode == "CUSTOM") and CFG.foul_severity or d.sev

    local o = {}
    o[#o + 1] = "================================================================================"
    o[#o + 1] = "   FL27 DYNAMIC & DRUNK REFEREE ENGINE v" .. m.version .. "  |  By Emre Cakir"
    o[#o + 1] = "================================================================================"
    o[#o + 1] = string.format(" ENGINE STATUS : %s  |  MSG: %s", S.native_active and "NATIVE HOOK ACTIVE" or "INI FALLBACK", S.info)
    o[#o + 1] = string.format(" SELECTED MODE : %-12s -> %s", CFG.mode, MODE_DESC[CFG.mode] or "")
    o[#o + 1] = string.format(" MATCH REFEREE : %-12s |  LIVE MOOD: %s", S.active_type, S.live_mood)
    o[#o + 1] = string.format(" NATIVE GATES  : Foul(40) Home=%2d / Away=%2d  |  Card(60) Home=%2d / Away=%2d",
        S.cur_h40, S.cur_a40, S.cur_h60, S.cur_a60)
    o[#o + 1] = string.format(" MATCH PARAMS  : Thresh=%.3f | Yellow=%d | Red=%d | Severity=%d  (Swings: %d)",
        act_thresh, act_yel, act_red, act_sev, S.swing_count)
    o[#o + 1] = "--------------------------------------------------------------------------------"
    o[#o + 1] = string.format(" >> EDIT [%d/%d]: %-22s =  %s", S.sel_idx, #UI_PROPS, p.label, fmt_val(p))
    o[#o + 1] = "    (Note: Lower Gate = STRICTER ref  |  Higher Gate = BLINDER ref, range 8..78)"
    o[#o + 1] = "--------------------------------------------------------------------------------"
    o[#o + 1] = " [6] Cycle Mode  | [7] Re-Roll / Drunk Swing Now | [9]/[0] Select Param"
    o[#o + 1] = " [-]/[+] Adjust  | [8] Reset Mode Defaults       | [ENTER] Save INI"
    o[#o + 1] = "================================================================================"
    return table.concat(o, "\n")
end

function m.key_down(ctx, vkey)
    local now = os.clock()
    if (now - S.last_key_time) < 0.12 then return end
    S.last_key_time = now

    if vkey == 0x36 then -- [6] Cycle Mode
        S.mode_idx = (S.mode_idx % #MODES) + 1
        CFG.mode = MODES[S.mode_idx]
        if CFG.mode ~= "AUTO" and CFG.mode ~= "CUSTOM" then
            load_mode_defaults(CFG.mode)
        end
        roll_match_referee(S.current_match and S.current_match.home or 0,
                           S.current_match and S.current_match.away or 0, false)
        save_ini()
        S.info = "MODE -> " .. CFG.mode .. " (" .. S.active_type .. ")"
    elseif vkey == 0x37 then -- [7] Instant Re-Roll / Drunk Mood Swing
        if S.active_type == "DRUNK" or S.active_type == "TIPSY" then
            trigger_drunk_swing(false)
            S.info = "MOOD SWING -> " .. S.live_mood
        else
            roll_match_referee(S.current_match and S.current_match.home or 0,
                               S.current_match and S.current_match.away or 0, false)
            S.info = "RE-ROLLED -> " .. S.active_type
        end
    elseif vkey == 0x38 then -- [8] Reset Current Mode Defaults
        local base_mode = (CFG.mode == "AUTO") and "REALISTIC" or CFG.mode
        load_mode_defaults(base_mode)
        CFG.drunk_interval = 12
        roll_match_referee(S.current_match and S.current_match.home or 0,
                           S.current_match and S.current_match.away or 0, false)
        save_ini()
        S.info = "DEFAULTS RESTORED"
    elseif vkey == 0x39 then -- [9] Prev Param
        S.sel_idx = ((S.sel_idx - 2) % #UI_PROPS) + 1
    elseif vkey == 0x30 then -- [0] Next Param
        S.sel_idx = (S.sel_idx % #UI_PROPS) + 1
    elseif vkey == 0xBD or vkey == 0xBB or vkey == 0x64 or vkey == 0x66 then -- [-]/[+] or NUM4/NUM6
        local p = UI_PROPS[S.sel_idx]
        local dir = (vkey == 0xBB or vkey == 0x66) and 1 or -1
        if p.is_int then
            CFG[p.key] = clamp_int(CFG[p.key] + dir * p.step, p.min, p.max)
        else
            CFG[p.key] = clamp_f(CFG[p.key] + dir * p.step, p.min, p.max)
        end
        if not p.is_timing then
            CFG.mode = "CUSTOM"
            S.mode_idx = #MODES
            S.active_type = "CUSTOM"
            S.live_mood = "Manual Custom Gates"
            push_native_gates(CFG.h40, CFG.a40, CFG.h60, CFG.a60, false)
        end
        S.info = "EDITED " .. p.label .. " = " .. fmt_val(p)
    elseif vkey == 0x0D then -- [ENTER] Save INI
        if save_ini() then
            S.info = "SAVED TO fl27_referee.ini"
        else
            S.info = "ERROR SAVING INI"
        end
    end
end

function m.init(ctx)
    if not _ffi then
        S.native_msg = "LuaJIT FFI disabled (enable luajit.ext.enabled = 1)"
        log("[fl27_referee] " .. S.native_msg)
        return
    end
    rng_seed()

    local sd = (ctx.sider_dir or ""):gsub("/", "\\")
    if sd ~= "" and sd:sub(-1) ~= "\\" then sd = sd .. "\\" end
    S.ini_path = sd .. "modules\\fl27_referee.ini"
    load_ini()

    local image = _ffi.C._fr_gmh(nil)
    if image ~= nil then
        S.base = tonumber(_ffi.cast("uintptr_t", image))
        local ok, msg = ref_activate(S.base)
        S.native_msg = tostring(msg)
        S.info = ok and "NATIVE READY" or ("FALLBACK: " .. S.native_msg)
        log("[fl27_referee v" .. m.version .. "] " .. (ok and "ACTIVE: " or "FALLBACK: ") .. S.native_msg)
    end

    roll_match_referee(0, 0, true)

    ctx.register("set_teams", m.set_teams)
    ctx.register("set_match_settings", m.set_match_settings)
    ctx.register("display_frame", m.display_frame)
    ctx.register("overlay_on", m.overlay_on)
    ctx.register("key_down", m.key_down)
end

return m
