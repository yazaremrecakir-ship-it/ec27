--=============================================================================
-- EC 27 SUPER VERSION 1.0  |  EC27 Gameplay Studio by Emre Cakir
--
-- ONE module that replaces four:
--   * ec27.lua            (EC27 GamePlay v2.1 - live tuning, league profiles, match tempo)
--   * fl27_referee.lua    (FL27 Dynamic & Drunk Referee Engine v1.0 - native judge hook)
--   * realism-score.lua   (Realistic Score v1.2 - realistic scores for the other matches)
--   * fl27_world_archive.lua (EC27 World Archive v1.3 - Master League seasons recorded automatically,
--                              one folder per career, finished seasons are sealed)
-- The engines are embedded below UNCHANGED (their original code is kept as it was;
-- only the ini path / overlay / key handling is routed through this suite).
--
-- Needs in sider.ini:  luajit.ext.enabled = 1   and   match-stats.enabled = 1
--
-- SIDER OVERLAY (Space -> press 1 until "EC27 Gameplay Suite"):
--   NUM1 / NUM3      previous / next page  (GAMEPLAY | REFEREE | SYSTEM | ARCHIVE)
--   NUM7 / NUM9      previous / next league profile
--   NUM8 / NUM2      select parameter          NUM4 / NUM6   change value
--   ENTER            apply + save              NUM0          reload ini files
--   REFEREE page:    NUM5 cycle mode, NUM+ re-roll / drunk swing, NUM- reset mode defaults
--   NUM*             Realistic Score ON / OFF
--   ARCHIVE page:    NUM8 scan now, NUM5 auto-save ON / OFF
--=============================================================================

local m = {}
m.version = "1.0"
m.title = "EC27 Gameplay Suite"

local ffi_ = ffi

--=============================================================================
-- [A] EMBEDDED ENGINE 1: Referee (fl27_referee.lua v1.0, original code)
--=============================================================================
local function __referee_engine()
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
    S.ini_path = ""  -- EC27 Suite: referee presets live in ec27_Profiles.ini / ec27_Settings.ini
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

return {
    m = m, CFG = CFG, S = S, MODES = MODES, MODE_DESC = MODE_DESC, MODE_DEFAULTS = MODE_DEFAULTS, UI_PROPS = UI_PROPS,
    roll = roll_match_referee, drunk = trigger_drunk_swing, load_defaults = load_mode_defaults,
    clamp_int = clamp_int, clamp_f = clamp_f,
}

end

--=============================================================================
-- [B] EMBEDDED ENGINE 2: Realistic Score (realism-score.lua v1.2, original code)
--=============================================================================
local function __realism_engine()
local _A = "EmreCakir"
local _V = "1.2"
local _H = 998468534
local _T = {
"6D5DB9667234D558",
"5D701481DF76BB",
"5A414CD3FE9B1DC43AC7CACD102B72",
"A3D4684E1BBCE694955E6EDC1A",
table.concat({"0B0969CBF66BC4A77E27D6E3985A4EFF029556304DF38A4A5D63272B8FEF01299D6C9BB40757EC0975F258C6CBCAFEB42D02","015C0C11CDA8DC5F35C47D6F71359150B1DF50CF91B15EB6EB90ECB877AA7AF75D4F6B598D9E329A1DF86D0C54AFD16C59E3","530C42E376A00791E8ACBBBF26F6C9DEA4422C1421B3836D2057E3CF21A8052556175672B2BC4B4541AFF46582A183EC4C78","81231CBE55842400A75E74561308E6A2A24C72461A792579D5826198D35A5C7C6EBDE5EA5C10CD778967028553B5FD150EED","FD1F2B7919A7B7B34389ABC62D589493EFD57CF9490772DED40EFFF0CF92B0675214928C1DDBB009C9C797AD95C0D2EE358F","5B36D6A3BB0A70412B17CEE5212F51C30D79B2A3E9ADA8F46068E3792511A22CEBA9C08F8B910E50176F83AF5347548E4E64","962BFA8526305A2DD6798B443660385B9E43AED9FFFD46CE506C14BF6987E7A7CB170150C9B78C53F12DF0E28525E1865FFE","A6C7FC016DD430322DAA069178B90F4A3D9D9053A4DF5E80677B7FF66041A73260FE4978986994CDF3707B4A3F9E5691C776","2649D8505EFA8FF4EAD5090A84DE6BE1B651EAFBA1218C53BDD8355784A4EE67C6072AA958BD59DE66071727F0532AE9D905","35EAB192EB335027F74547C74762430E8832731844060F032F05FD6742007F365AA94A51168FB291F6D8297BC06F0AF1B2A6","51C7762BFAD9A68D778345EC63A345F980E1A9B3E5BDF5C8CEECBF52A09F2C1ECE3850D17CF08698D3ED97F682C60998B6D7","7E4C671DC93C641F253D7C92002861BFF3A0862F7D7302E9F057252E64759D72A330C32BE53F5F3FD23E7F88D7C3BC76DC03","D989D5B59CCF024ACA"}),
"F045959733CB",
"293E2D",
"234718DB953F8765",
"23FEB7E046",
"0DE396B58C907E0D",
"0C8B3186B106EC07405D492895B2FB",
"025970D3E82EE85B7AF4FA2F443D8B43CA9EDA959027AF568B8C70EF7368EDF33E4A",
"1A2BBC28EE41E3A091C8",
"0DF907674C7EC6CAE9",
"F2CD3AC29852DD5C2FFCE5",
"F9957910CCCED4A075",
"DC69B85EF8F0D2F0A62F921DB1E668500C21EFD923FD0E78930A",
"D137F7AB2F18CE44E1C6436B4979E7A11997D315",
"B7FB29F121",
table.concat({"B3887AF2AF1FC4B067AB5779A742F34AE8700A7D2F47E716EFB07EA3DFD10D9F01FAE27DC08B3A89B9C54FE6710C020E156E","300830D245F17556C8EDFFDFC5A01E"}),
"A856B93FEC42725682412556181F9AA728E3D2B3D3FB70A3D49D83FE45267C55A365D16BF65EE8",
"9D24F88C1D6FBC57DBD8BA8704570FFF6E1FECDB80C4EB35116E7664377BD78A",
table.concat({"92F237DA5A9269FEF76F9D7DC830C056A5A061EC2C8686C9E76436AFE6C042F7314543314EC36A8CD361E987C06964B13C33","C99C69928352D352C11C6B1E2886DD55"}),
"87C0762791BA655231064D9169C557A4E44E6E44883B1464794938FF95BE6CCB90B431",
"7C8EB574C3E7AF538B9DCE9D10F8C00538C132817EFF87A0CD2E83682F27D146321D04D679C7B2C2D552CC433DD60643",
"715CF4C200095CF9A634C896CED1796729300B6A22C21530AB0D7DC1D4A071AB127B29C4",
"5D6A215B2484A743E6CB5F9B7F5FFC669C83",
"523860A85BACA397216110A32EEA8CBEE0EF6E",
"1A145E004FD44AA274F88FA9E623DC68",
"0FE29DF7DDA946306CCC409D6ABD96935E",
"388C1176B8FE637DB04EF1754638F7CACF249F78724583FD317B471EE729",
"F42B7792EF3456DAC7ECD18CC8E9AD",
"E9F95A1A3D5E39",
"DEC79967768635747D324B8BFB1DB7D18B",
"FFBE0E9F95A464B9A5A6E0C0CC97382393F81251",
"CDB61C0BDA99313FB11868F553EEC8801366D6D1D30D20D332C8561531553D604353B43A50",
"F6608B4603EE49740ED71AA907CC61D313DA53052ACFAE9E939F532D1EA17ABC1F",
"B2FF956C621845C030",
"A7CDD4EA943A46E79706AAEC",
"9D9B184FA938207F9B812EBB521A08DE313AF8",
"E5AEA68934A558DC28",
"C87DE5DC69C7652864E1D414B97371DDAF6C830E",
"C04E23349BF16775908A83195F",
"B4225D86CB305EC9D61446181C",
"B5F793D109415E1D0EB4",
"A6B4E60B38775880",
"7671",
"6A585DAC86B94322C0",
"75DE9DB4F0A5472D04C26F4A6EFB4C318195AB826C2C5E64A68E873B0F8E73C2ABFC551ADA233810109A11591A",
"6AACDC0227CD43813F5821511D86DC89C50973AA0CEDE2E936486FE7C2D6DE3C51543236FE85D601F40A171EC1246D6CCF06",
table.concat({"5F7A1B4F5EF53FD579EFD258CB106CE1097D5599C3B51F75C667BA3F62D150C504CA15D7EE74779AF267BE5142A93688EB6F","CF18605F45519AEAEF51E3D3F8C493F06E73D3022D8D90F5798E2F4EF856032074"}),
"46845BDF885D3A",
"42528836BC",
"2411B46CDC8BDF04F4D9E147BFD210D9B88A924078FEC1",
"33B217843B942D24634B9775863C9B51204A9E871D729472D0AACD4E",
"30BC53",
"3098946C952B"
}
local _bs = 47291
for _i = 1, #_A do _bs = (_bs * 25173 + _A:byte(_i) * 131 + 13849) % 65536 end
for _i = 1, #_V do _bs = (_bs * 25173 + _V:byte(_i) * 257 + 13849) % 65536 end
local _C = {}
local function _D(_idx)
    if _C[_idx] then return _C[_idx] end
    local _hx = _T[_idx]
    local _s = (_bs + _idx * 997) % 65536
    local _o, _n = {}, 0
    for _i = 1, #_hx, 2 do
        _s = (_s * 25173 + 13849) % 65536
        local _k = math.floor(_s / 256)
        local _b = (tonumber(_hx:sub(_i, _i + 1), 16) - _k) % 256
        _n = _n + 1
        _o[_n] = string.char(_b)
    end
    local _r = table.concat(_o)
    _C[_idx] = _r
    return _r
end
local _h1, _h2 = 1, 0
for _i = 1, #_A do _h1 = (_h1 + _A:byte(_i)) % 65521; _h2 = (_h2 + _h1) % 65521 end
for _i = 1, #_V do _h1 = (_h1 + _V:byte(_i)) % 65521; _h2 = (_h2 + _h1) % 65521 end
for _j = 1, #_T do
    local _s = _D(_j)
    for _i = 1, #_s do _h1 = (_h1 + _s:byte(_i)) % 65521; _h2 = (_h2 + _h1) % 65521 end
end
if (_h2 * 65536 + _h1) ~= _H or _D(48) ~= _A then
    return { init = function() log("[Realistic Score] Integrity check failed.") end }
end
local _m = { version = _V }
local _ffi, _mem, _mt = ffi, memory, match
if _ffi and not _ffi._ec_rs12_cdef then
    _ffi.cdef[[
        void* _ec12_gmh(const char*) __asm__("GetModuleHandleA");
        void* _ec12_gcp(void) __asm__("GetCurrentProcess");
        int _ec12_rpm(void*, const void*, void*, size_t, size_t*) __asm__("ReadProcessMemory");
    ]]
    _ffi._ec_rs12_cdef = true
end
local _DB = {
[1]="Ireland",[2]="Northern Ireland",[3]="Scotland",[4]="Wales",[5]="England",[6]="Portugal",
[7]="Spain",[8]="France",[9]="Belgium",[10]="Netherlands",[11]="Switzerland",[12]="Italy",
[13]="Czech Republic",[14]="Germany",[15]="Denmark",[16]="Norway",[17]="Sweden",[18]="Finland",
[19]="Poland",[20]="Slovakia",[21]="Austria",[22]="Hungary",[23]="Slovenia",[24]="Croatia",
[26]="Romania",[27]="Bulgaria",[28]="Greece",[29]="Turkey",[30]="Ukraine",[31]="Russia",
[32]="Morocco",[33]="Tunisia",[34]="Egypt",[35]="Nigeria",[36]="Cameroon",[37]="South Africa",
[38]="Senegal",[39]="United States",[40]="Mexico",[41]="Jamaica",[42]="Costa Rica",[43]="Honduras",
[44]="Colombia",[45]="Brazil",[46]="Peru",[47]="Chile",[48]="Paraguay",[49]="Uruguay",
[50]="Argentina",[51]="Ecuador",[52]="Japan",[53]="South Korea",[54]="China",[55]="Iran",
[56]="Saudi Arabia",[57]="Australia",[59]="Latvia",[100]="Manchester United",[101]="Arsenal FC",[102]="Chelsea FC",
[103]="Liverpool FC",[104]="Leeds United",[105]="West Ham United",[106]="Newcastle United",[107]="Aston Villa FC",[108]="FC Barcelona",
[109]="Real Madrid CF",[110]="Valencia CF",[111]="Deportivo La Coruna",[112]="AS Monaco",[113]="Olympique Marseille",[114]="Paris Saint-Germain",
[116]="Ajax Amsterdam",[117]="Feyenoord Rotterdam",[118]="PSV Eindhoven",[119]="Inter Milan",[120]="Juventus FC",[121]="AC Milan",
[122]="SS Lazio",[123]="Parma Calcio",[124]="ACF Fiorentina",[125]="AS Roma",[126]="Borussia Dortmund",[127]="Bayern Munchen",
[128]="Bayer 04 Leverkusen",[129]="Hamburger SV",[130]="Galatasaray SK",[131]="Celtic FC",[132]="Rangers FC",[133]="Olympiakos Piraeus",
[134]="Dynamo Kyiv",[135]="Spartak Moskva",[136]="Vasco da Gama",[137]="SE Palmeiras",[138]="CA River Plate",[139]="CA Boca Juniors",
[140]="ML Default Europe",[146]="Kashima Antlers",[147]="Urawa Red Diamonds",[148]="JEF United Chiba",[149]="Kashiwa Reysol",[150]="FC Tokyo",
[151]="Tokyo Verdy",[152]="Yokohama F. Marinos",[153]="Shimizu S-Pulse",[155]="Nagoya Grampus",[156]="Kyoto Sanga",[157]="Gamba Osaka",
[158]="Vissel Kobe",[159]="Sanfrecce Hiroshima",[161]="Mito Hollyhock",[163]="Kawasaki Frontale",[168]="Cerezo Osaka",[169]="Avispa Fukuoka",
[172]="Atletico Madrid",[173]="Manchester City",[174]="RSC Anderlecht",[175]="AC Sparta Prague",[176]="Blackburn Rovers",[177]="Everton FC",
[178]="Fulham FC",[179]="Tottenham Hotspur",[180]="AJ Auxerre",[181]="Olympique Lyonnais",[182]="RC Lens",[184]="FC Schalke 04",
[185]="SV Werder Bremen",[186]="Bologna FC",[190]="Udinese Calcio",[191]="SL Benfica",[192]="FC Porto",[193]="Sporting CP",
[194]="Real Betis",[195]="Celta de Vigo",[196]="Real Sociedad",[197]="Fenerbahce SK",[198]="Panathinaikos FC",[199]="Zalgiris Vilnius",
[200]="Ceres Negros",[201]="Birmingham City",[202]="Bolton Wanderers",[203]="Charlton Athletic",[205]="Middlesbrough FC",[207]="Southampton FC",
[208]="Wolverhampton Wanderers",[211]="EA Guingamp",[212]="Le Mans FC",[213]="LOSC Lille",[215]="Montpellier HSC",[216]="FC Nantes",
[217]="OGC Nice",[218]="Stade Rennais FC",[219]="FC Sochaux-Montbeliard",[221]="Toulouse FC",[225]="Borussia Monchengladbach",[226]="Eintracht Frankfurt",
[227]="SC Freiburg",[231]="VfB Stuttgart",[234]="Atalanta BC",[235]="FC Empoli",[237]="Modena FC",[238]="Palermo FC",
[240]="UC Sampdoria",[242]="AZ Alkmaar",[243]="ADO Den Haag",[244]="FC Groningen",[245]="SC Heerenveen",[247]="NEC Nijmegen",
[250]="FC Twente",[251]="FC Utrecht",[255]="Willem II Tilburg",[256]="PEC Zwolle",[258]="Athletic Bilbao",[259]="RCD Espanyol",
[260]="Malaga CF",[261]="RCD Mallorca",[263]="CA Osasuna",[264]="Racing Santander",[265]="Sevilla FC",[266]="Real Valladolid",
[267]="Villarreal CF",[269]="Club Brugge KV",[270]="AEK Athens",[271]="Lokomotiv Moskva",[272]="FK Partizan",[273]="Besiktas JK",
[274]="Cruzeiro EC",[295]="Beijing Guoan",[297]="Qingdao Hainiu",[304]="Wuhan Three Towns",[314]="Chengdu Rongcheng",[317]="Ascoli Calcio",
[320]="Cagliari Calcio",[323]="Genoa CFC",[327]="SSC Napoli",[333]="Torino FC",[336]="Hellas Verona",[337]="LR Vicenza",
[338]="SC Cambuur",[344]="Excelsior Rotterdam",[345]="Fortuna Sittard",[346]="Go Ahead Eagles",[351]="Sparta Rotterdam",[352]="SC Telstar",
[357]="UD Almeria",[359]="Cordoba CF",[361]="Elche CF",[362]="Getafe CF",[363]="Sporting Gijon",[364]="UD Las Palmas",
[366]="Levante UD",[370]="Rayo Vallecano",[377]="Brighton & Hove Albion",[378]="Burnley FC",[379]="Cardiff City",[382]="Crystal Palace FC",
[383]="Derby County",[386]="Ipswich Town",[387]="Millwall FC",[388]="Norwich City",[389]="Nottingham Forest",[395]="Stoke City",
[396]="Sunderland AFC",[398]="Watford FC",[399]="West Bromwich Albion",[403]="Angers SCO",[407]="Clermont Foot 63",[412]="Stade Lavallois",
[413]="AC Le Havre",[414]="FC Lorient",[415]="AS Nancy Lorraine",[418]="AS Saint-Etienne",[420]="ESTAC Troyes",[436]="FSV Mainz 05",
[899]="Zamora FC",[900]="Rainmakers Classics",[901]="Fireblast Classics",[902]="Warmstorm Classics",[903]="Powerball Classics",[904]="Wildcats Classics",
[905]="Screambeem Classics",[906]="Meanmachine Classics",[907]="Predators Classics",[908]="Thunderstrike Classics",[909]="Monsters Classics",[910]="Titans Classics",
[1001]="Afghanistan",[1002]="Bahrain",[1003]="Bangladesh",[1006]="Cambodia",[1007]="Hong Kong",[1008]="India",
[1010]="Iraq",[1011]="Jordan",[1012]="North Korea",[1013]="Kuwait",[1015]="Lebanon",[1017]="Malaysia",
[1020]="Myanmar",[1021]="Nepal",[1022]="Oman",[1023]="Pakistan",[1025]="Philippines",[1026]="Qatar",
[1027]="Singapore",[1029]="Syria",[1031]="Thailand",[1032]="United Arab Emirates",[1033]="Vietnam",[1034]="Yemen",
[1036]="Tajikistan",[1040]="Algeria",[1041]="Angola",[1042]="Benin",[1044]="Burkina Faso",[1046]="Cabo Verde",
[1050]="Congo DR",[1051]="Cote D'Ivoire",[1056]="Gabon",[1058]="Ghana",[1059]="Guinea",[1061]="Kenya",
[1065]="Madagascar",[1067]="Mali",[1080]="Tanzania",[1081]="Togo",[1082]="Uganda",[1083]="Zambia",
[1084]="Zimbabwe",[1087]="Congo",[1099]="Canada",[1104]="El Salvador",[1107]="Guatemala",[1108]="Haiti",
[1113]="Panama",[1118]="Trinidad and Tobago",[1124]="Curacao",[1128]="Bolivia",[1129]="Venezuela",[1141]="New Zealand",
[1164]="Israel",[1165]="Albania",[1166]="Andorra",[1167]="Armenia",[1168]="Azerbaijan",[1169]="Belarus",
[1170]="Bosnia and Herzegovina",[1171]="Cyprus",[1172]="Estonia",[1173]="Faroe Islands",[1174]="Georgia",[1175]="Iceland",
[1176]="Kazakhstan",[1177]="Liechtenstein",[1178]="Lithuania",[1179]="Luxembourg",[1180]="North Macedonia",[1181]="Malta",
[1182]="Moldova",[1183]="San Marino",[1184]="Uzbekistan",[1195]="KRC Genk",[1196]="KAA Gent",[1197]="Standard Liege",
[1200]="KV Mechelen",[1203]="GNK Dinamo Zagreb",[1207]="FC Kobenhavn",[1208]="FC Nordsjaelland",[1212]="PAOK Thessaloniki",[1216]="FCSB",
[1217]="CSKA Moskva",[1218]="Zenit St. Petersburg",[1219]="Aberdeen FC",[1220]="Dundee United",[1221]="Heart of Midlothian",[1222]="Hibernian FC",
[1223]="FK Crvena Zvezda",[1230]="Genclerbirligi SK",[1232]="Shakhtar Donetsk",[1236]="Argentinos Juniors",[1237]="Racing Club",[1238]="Estudiantes de la Plata",
[1239]="Gimnasia La Plata",[1240]="CA Independiente",[1241]="Newell's Old Boys",[1242]="CA Rosario Central",[1243]="CA San Lorenzo",[1244]="CA Velez Sarsfield",
[1245]="Atletico Mineiro",[1246]="Botafogo",[1247]="SC Corinthians",[1248]="CR Flamengo",[1249]="Fluminense FC",[1250]="Gremio",
[1252]="SC Internacional",[1254]="Santos FC",[1255]="Sao Paulo FC",[1256]="CSD Colo Colo",[1257]="America de Cali",[1258]="Millonarios FC",
[1260]="Club Cerro Porteno",[1261]="Olimpia Asuncion",[1262]="Club Nacional",[1263]="CA Penarol",[1264]="Club America",[1265]="Cruz Azul",
[1327]="Queens Park Rangers",[1328]="Dijon FCO",[1329]="Stade Brestois",[1330]="Stade de Reims",[1348]="Al Shabab Club",[1349]="Al Ahli SFC",
[1350]="Al Ittihad Club",[1362]="Cesena FC",[1489]="Al Hilal SFC",[1550]="Serbia",[1551]="Montenegro",[1586]="RB Salzburg",
[1589]="Hull City",[1702]="Malmo FF",[1706]="FC Basel 1893",[1733]="HJK Helsinki",[1753]="Dinamo Moskva",[1756]="Legia Warszawa",
[1760]="Bristol City",[1765]="Granada CF",[1778]="CF Monterrey",[1782]="Tigres UANL",[1804]="Vitoria Sport Clube",[1832]="Brondby IF",
[1881]="Fagiano Okayama",[1902]="Al Ettifaq FC",[1907]="LDU Quito",[1909]="Swansea City",[1919]="US Sassuolo",[1922]="CA Huracan",
[1926]="Club Atletico Tigre",[1927]="CA Banfield",[1929]="Club Atletico Lanus",[1930]="Athletico Paranaense",[1931]="Coritiba FC",[1933]="Goias EC",
[1935]="Clube Nautico",[1936]="Sport Recife",[1937]="EC Vitoria",[1941]="Rubin Kazan",[1944]="CD Nacional",[1945]="Trabzonspor",
[1948]="Aris Thessaloniki",[1950]="BSC Young Boys",[1974]="Sporting Braga",[1976]="CS Maritimo",[1979]="Rio Ave FC",[1985]="Kilmarnock FC",
[1986]="Motherwell FC",[1987]="St. Mirren FC",[1995]="Istanbul Basaksehir FK",[2009]="Cercle Brugge",[2010]="RSC Charleroi",[2013]="KV Kortrijk",
[2019]="Zulte Waregem",[2020]="Asteras Tripolis",[2024]="APO Levadiakos",[2025]="OFI Crete",[2066]="AC Horsens",[2067]="Aarhus GF",
[2069]="FC Midtjylland",[2070]="Odense Boldklub",[2071]="Randers FC",[2078]="LASK Linz",[2081]="SK Sturm Graz",[2092]="FC RFS",
[2126]="Lech Poznan",[2185]="Omonia Nicosia",[2187]="Girona FC",[2191]="Universidad Catolica",[2192]="Audax Italiano",[2193]="Atletico Nacional",
[2194]="Cucuta Deportivo",[2195]="Boyaca Chico FC",[2198]="Club Libertad",[2208]="CD Everton",[2209]="Universidad de Chile",[2210]="Independiente Medellin",
[2215]="Universitario de Deportes",[2216]="Sporting Cristal",[2229]="FK Rostov",[2283]="Bolivar La Paz",[2284]="Once Caldas",[2285]="Junior FC",
[2287]="Club Alianza Lima",[2320]="Calcio Padova",[2361]="Deportes Tolima",[2365]="St. Johnstone FC",[2372]="Machida Zelvia",[2373]="V-Varen Nagasaki",
[2375]="Ferencvaros TC",[2380]="FC Arouca",[2383]="GD Estoril Praia",[2387]="Gil Vicente FC",[2388]="Moreirense FC",[2391]="CD Santa Clara",
[2450]="America Mineiro",[2451]="Atletico Goianiense",[2452]="Avai FC",[2453]="EC Bahia",[2454]="Ceara SC",[2459]="Red Bull Bragantino",
[2460]="Criciuma EC",[2465]="AA Ponte Preta",[2468]="Vila Nova FC",[2469]="ML Default Latinamerica",[2502]="The Strongest",[2506]="Clube de Regatas Brasil",
[2517]="SS Juve Stabia",[2523]="CE Sabadell FC",[2525]="HNK Hajduk Split",[2536]="Club Atletico Belgrano",[2538]="Club Atletico Union",[2541]="CD O'Higgins",
[2544]="Deportes La Serena",[2545]="Huachipato FC",[2546]="Union La Calera",[2548]="CD Palestino",[2551]="Universidad de Concepcion",[2553]="CD Cobresal",
[2555]="Volos NPS",[2556]="Panetolikos FC",[2559]="Atromitos Athens",[2576]="Al Fateh SC",[2577]="Al Nassr FC",[2580]="Al Taawoun FC",
[2618]="FK Krasnodar",[2621]="Dundee FC",[2625]="Kasimpasa SK",[2650]="Deportivo Cali",[2651]="Deportivo Pasto",[2653]="Rionegro Aguilas",
[2654]="Internacional de Bogota",[2657]="Independiente Santa Fe",[2658]="Barcelona SC",[2659]="Independiente Del Valle",[2696]="ML Default Asia",[2699]="CD Nublense",
[2707]="Coquimbo Unido",[2709]="Deportes Concepcion",[2717]="CA Aldosivi",[2719]="Atletico Tucuman",[2722]="Defensa y Justicia",[2726]="Independiente Rivadavia",
[2727]="Instituto AC Cordoba",[2730]="CA Sarmiento",[3095]="RAAL La Louviere",[4071]="AFC Bournemouth",[4082]="Academico Viseu",[4092]="Qingdao West Coast",
[4094]="Shanghai Port",[4108]="Chapecoense",[4123]="FC Metz",[4124]="FC Augsburg",[4126]="TSG 1899 Hoffenheim",[4137]="FC Koln",
[4140]="FC Union Berlin",[4141]="US Avellino",[4143]="Krylya Sovetov Samara",[4145]="Deportivo Alaves",[4146]="SD Eibar",[4147]="CD Tenerife",
[4148]="Chicago Fire FC",[4150]="Colorado Rapids",[4151]="Columbus Crew",[4152]="DC United",[4153]="FC Dallas",[4154]="Houston Dynamo FC",
[4155]="Los Angeles Galaxy",[4156]="CF Montreal",[4157]="New England Revolution",[4158]="New York RB",[4159]="Philadelphia Union",[4160]="Portland Timbers",
[4161]="Real Salt Lake",[4162]="San Jose Earthquakes",[4163]="Seattle Sounders",[4164]="Sporting Kansas City",[4165]="Toronto FC",[4166]="Vancouver Whitecaps",
[4168]="Shandong Taishan",[4180]="Brentford FC",[4183]="Coventry City",[4192]="Preston North End",[4194]="Sheffield United",[4201]="US Boulogne",
[4206]="USL Dunkerque",[4211]="Paris FC",[4212]="Red Star FC",[4213]="RC Strasbourg Alsace",[4218]="Carrarese Calcio",[4219]="Como 1907",
[4220]="US Cremonese",[4228]="FC Sudtirol",[4229]="Venezia FC",[4230]="Virtus Entella",[4232]="Benevento Calcio",[4233]="US Catanzaro",
[4234]="Frosinone Calcio",[4237]="US Lecce",[4241]="Pisa Sporting Club",[4247]="Burgos CF",[4249]="RC Celta Fortuna",[4260]="Real Oviedo",
[4272]="CD Leganes",[4276]="Sociedad B",[4302]="Albacete Balompie",[4308]="Cadiz CF",[4324]="SC Paderborn 07",[4326]="FK Qarabag",
[4344]="Slovan Bratislava",[4347]="FC Sheriff Tiraspol",[4355]="Ludogorets Razgrad",[4365]="Portsmouth FC",[4370]="Grenoble Foot 38",[4372]="Rodez AF",
[4377]="SS Arezzo",[4379]="Mantova 1911",[4395]="CD Castellon",[4914]="AC Monza",[4965]="FC Lugano",[4971]="The Old Boys",
[4988]="CD Eldense",[4995]="Central Cordoba SDE",[4997]="Gimnasia de Mendoza",[5010]="RB Leipzig",[5028]="FC Famalicao",[5046]="Club Atletico Talleres",
[5048]="Londrina EC",[5061]="New York City",[5062]="Orlando City",[5063]="Minnesota United FC",[5072]="St. Louis CITY SC",[5099]="Pau FC",
[5129]="World Selection",[5137]="EC Juventude",[5139]="Botafogo FC",[5142]="Cuiaba EC",[5143]="Fortaleza EC",[5145]="Clube do Remo",
[5168]="Chongqing Tonglianglong",[5171]="Henan FC",[5173]="Shanghai Shenhua",[5175]="Tianjin Jinmen Tiger",[5180]="Zhejiang FC",[5181]="Liaoning Tieren",
[5184]="Shenzhen Peng City",[5185]="Yunnan Yukun",[5189]="Slavia Prague",[5191]="Royal Antwerp FC",[5194]="Sint-Truiden VV",[5195]="SK Beveren",
[5196]="Akhmat Grozny",[5202]="Alanyaspor",[5203]="Goztepe SK",[5204]="Konyaspor",[5207]="Alianza FC",[5208]="Atletico Bucaramanga",
[5210]="Jaguares de Cordoba",[5217]="Oud-Heverlee Leuven",[5220]="Union Saint Gilloise",[5221]="KVC Westerlo",[5224]="Lyngby Boldklub",[5225]="Silkeborg IF",
[5226]="Sonderjyske Fodbold",[5237]="Viborg FF",[5242]="Molde FK",[5249]="Viking FK",[5253]="FK Bodo/Glimt",[5269]="Jagiellonia Bialystok",
[5288]="Rakow Czestochowa",[5295]="Baltika Kaliningrad",[5297]="Fakel Voronezh",[5300]="Rodina Moscow",[5301]="FC Orenburg",[5317]="Falkirk FC",
[5325]="IF Elfsborg",[5353]="Erzurumspor FK",[5354]="Caykur Rizespor",[5356]="Gaziantep FK",[5361]="Samsunspor",[5366]="Deportivo Riestra",
[5370]="Deportivo Pereira",[5371]="Fortaleza CEIF",[5373]="Llaneros FC",[5422]="Lommel SK",[5433]="Operario PR",[5439]="Gibraltar",
[5440]="Kosovo",[5454]="CA Platense",[5458]="SD Aucas",[5586]="Dalian Yingbo",[5624]="Lincoln City",[5633]="Casa Pia AC",
[5644]="FC Andorra",[5657]="CA Barracas Central",[5659]="Estudiantes de Rio Cuarto",[5685]="FC Annecy",[5736]="Atlanta United FC",[5737]="FC Cincinnati",
[5738]="Inter Miami CF",[5739]="Nashville SC",[5740]="Austin FC",[5741]="Los Angeles FC",[5750]="Indonesia",[5751]="Kyrgyzstan",
[5757]="Palestine",[5767]="Mirassol FC",[5768]="Gremio Novorizontino",[5820]="Eyupspor",[5821]="Kocaelispor",[5832]="Charlotte FC",
[5844]="Estrela da Amadora",[5845]="FC Alverca",[5895]="AD Ceuta FC",[5911]="Sao Bernardo FC",[5962]="Corum FK",[5973]="Athletic Club",
[5980]="Deportes Limache",[5987]="Somalia",[5988]="Laos",[6051]="Brunei Darussalam",[6061]="Botswana",[6069]="Wrexham AFC",
[6081]="Amed SK",[6084]="San Diego FC",[9000]="Al Hazem SC",[9001]="Pafos FC",[9002]="Al Riyadh SC",[9003]="Al Diriyah FC",
[9004]="NEOM SC",[9005]="Al Faisaly FC",[9006]="Abha Club",[9007]="Al Khaleej Club",[9008]="Iraklis Thessaloniki",[9009]="SV Elversberg",
[9010]="Al Kholood Club",[9011]="Sabah FK",[9012]="Al Qadsiah FC",[9014]="Al Fayha FC",[9015]="Dinamo Makhachkala",[9016]="Akron Tolyatti",
[9019]="Kalamata FC",[9020]="AE Kifisia",[9029]="El Ahly Cairo",[9030]="Wydad Casablanca",[9033]="Esperance Tunis",[65815]="Jeonbuk Hyundai Motors",
[66871]="Al Ain FC",[66877]="Sepahan SC",[66882]="Al Rayyan SC",[66895]="Pakhtakor Tashkent",[67024]="Al Gharafa SC",[67029]="Buriram United",
[67112]="Esteghlal FC",[67114]="Sydney FC",[68138]="Tractor FC",[69651]="Tampines Rovers",[69706]="Al Shorta SC",[69707]="Al Kuwait SC",
[69709]="Al Sadd SC",[69710]="Ulsan HD FC",[69714]="FC Nasaf Qarshi",[70477]="BG Pathum United",[70481]="PERSIB Bandung",[70484]="Johor Darul Ta'zim",
[70487]="Persepolis FC",[70490]="Al Wehdat SC",[70930]="True Bangkok United",[70937]="Port FC",[71134]="Lion City Sailors",[71135]="FC Istiqlol Dushanbe",
[71212]="Sharjah FC",[71448]="Daejeon Hana Citizen",[71450]="Gwangju FC",[71574]="Mohun Bagan Super Giant",[71576]="Al Hussein SC",[71577]="Selangor FC",
[71580]="Nam Dinh FC"
}
local _K = {
    rva = 0x1332D25, evs = 596, evm = 13000, trc = 0x690, ms = 24, pp = 12,
    b = {
        { n = _D(7), g = 21719648, d = _D(8),  ow = 0x3705E10 },
        { n = _D(9), g = 21742928, d = _D(10), ow = 0x3714240 },
    },
    l = {
        n = { dt = 0x1642A1C, ev = 0xE9FF08,  tm = 0xADF4BC,  nt = 0xD0BCEC,  mt = 2400, mev = 13000, u32 = false },
        c = { dt = 0x19115E4, ev = 0x1F7CF10, tm = 0x193F170, nt = 0x4877320, mt = 2400, mev = 13000, u32 = false },
    },
}
local _MD = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }
local function _dd(m1, d1, m2, d2)
    if not m1 or not m2 or m1 < 1 or m1 > 12 or m2 < 1 or m2 > 12 then return 999 end
    local a = (_MD[m1] or 0) + (d1 or 0)
    local b = (_MD[m2] or 0) + (d2 or 0)
    local df = math.abs(a - b)
    if df > 180 then df = 365 - df end
    return df
end
local _S = {
    sd = "", bs = 0, bd = nil, ly = nil, hk = false, en = true, cv = nil, da = nil, eb = nil,
    tn = {}, tmb = nil, tml = false, tm_st = 0, sq = {}, sql = false, sq_blk = 0, sq_m = -1, im = false, sc = false, sc_ko = false,
    hi = 0, ai = 0, ti = 0, mr = 0, lm = -1, uh = 0, ua = 0, pr = 0,
    sm = {}, em = {}, tl = {}, il = false, bt = {}, gt = {}, tr = {}, bp = {}, vm = 0, pg = 1, tpg = 1, tc = 0,
    mm = 0, md = 0, lg_txt = "", diag = "",
}
local function _u16(v) return string.char(v % 256, math.floor(v / 256) % 256) end
local function _u32(v) return string.char(v % 256, math.floor(v / 256) % 256, math.floor(v / 65536) % 256, math.floor(v / 16777216) % 256) end
local function _u64(v) return _u32(v % 4294967296) .. _u32(math.floor(v / 4294967296)) end
local function _r16(s, o) local a, b = s:byte(o, o + 1); if not a then return 0 end; return a + b * 256 end
local function _r32(s, o) local a, b, c, d = s:byte(o, o + 3); if not a then return 0 end; return a + b * 256 + c * 65536 + d * 16777216 end
local function _i32(s, o) local v = _r32(s, o); if v >= 2147483648 then v = v - 4294967296 end; return v end
local function _r64(s, o) return _r32(s, o) + _r32(s, o + 4) * 4294967296 end
local function _rm(ad, ln)
    if not ad or ad < 0x10000 then return nil end
    local bf, gt = _ffi.new(_D(13), ln), _ffi.new(_D(14))
    if _ffi.C._ec12_rpm(_ffi.C._ec12_gcp(), _ffi.cast(_D(15), ad), bf, ln, gt) == 0 then return nil end
    if tonumber(gt[0]) < ln then return nil end
    return _ffi.string(bf, ln)
end
local function _rp(ad)
    local s = _rm(ad, 8); if not s then return nil end
    local v = _r64(s, 1); if v < 0x10000 or v > 0x7FFFFFFFFFFF then return nil end
    return v
end
local function _dt(rw)
    if rw == 4294967295 or rw == 0 then return nil end
    local t = math.floor(rw / 16384); if t > 0 and t < 262144 then return t end
    return nil
end
local function _cn(nm)
    if not nm then return "" end
    local s = nm:gsub("%s*%(%s*%u%u%s*%)%s*$", ""):gsub("^%(%s*%u%u%u%s*%)%s*", "")
    return s ~= "" and s or nm
end
local function _tn(id) local nm = _DB[id] or _S.tn[id]; if nm and nm ~= "" then return nm end; return _D(19) .. tostring(id) end
local function _hex(s)
    if not s then return "nil" end
    local t = {}
    for i = 1, math.min(#s, 16) do t[i] = string.format("%02X", s:byte(i)) end
    return table.concat(t, "")
end
local function _st()
    if not _S.bd or _S.bs == 0 then return nil end
    local si = _S.bs + _S.bd.g
    local ins = _rm(si, 7); if not ins then return nil end
    local ow = _rp(si + 7 + _i32(ins, 4)); if not ow then return nil end
    return _rp(ow + 0x48)
end
local function _lsq(st_in, cm_in)
    if not _S.bd or _S.bs == 0 then return end
    local blk = st_in
    if not blk then
        local ow = _S.bd.ow and _rp(_S.bs + _S.bd.ow) or nil
        blk = (ow and _rp(ow + 0x48)) or _st()
    end
    if not blk then return end
    local cur_m = cm_in or 0
    if _S.sql and _S.sq_blk == blk and (cur_m == 0 or _S.sq_m == cur_m) then return end
    local rec_sz, chunk_n = 0x17C, 2000
    local max_pl = 30001
    if _S.ly and _S.ly.tm and _S.ly.tm > 0xADF4BC then
        local calc = math.floor(_S.ly.tm / rec_sz)
        if calc > max_pl then max_pl = math.min(calc, 150000) end
    end
    local sq, found, clubs = {}, 0, 0
    local bi = 0
    while bi < max_pl do
        local take = math.min(chunk_n, max_pl - bi)
        local ch = _rm(blk + bi * rec_sz, take * rec_sz)
        if not ch and take > 256 then
            take = 256
            ch = _rm(blk + bi * rec_sz, take * rec_sz)
        end
        if not ch then break end
        for j = 0, take - 1 do
            local bo = j * rec_sz + 1
            local pid = _r32(ch, bo + 0x30)
            if pid > 0 and pid < 0x10000000 then
                local tid = _dt(_r32(ch, bo + 0x164))
                if tid then
                    local nm = ch:sub(bo + 0x38, bo + 0x38 + 45):match("^([^%z]+)")
                    if not nm or #nm < 2 or nm:find("[%c]") then
                        nm = ch:sub(bo + 0x66, bo + 0x66 + 17):match("^([^%z]+)")
                    end
                    if nm and #nm >= 2 and not nm:find("[%c]") then
                        local ls = sq[tid]
                        if not ls then ls = {}; sq[tid] = ls; clubs = clubs + 1 end
                        ls[#ls + 1] = nm
                        found = found + 1
                    end
                end
            end
        end
        bi = bi + take
    end
    if found > 50 then
        _S.sq = sq; _S.sql = true; _S.sq_blk = blk; _S.sq_m = cur_m
        log(string.format("[Realistic Score v%s] Squads loaded: %d players / %d clubs (slots=%d)", _V, found, clubs, max_pl))
    end
end
local function _pick_scorer(tid)
    local ls = _S.sq[tid]
    if not ls or #ls == 0 then
        return "Player #" .. tostring(math.random(7, 11))
    end
    local n = #ls
    if n >= 11 then
        local lo = math.min(6, n - 3)
        local hi = math.min(n, 20)
        if math.random(1, 100) <= 82 then return ls[math.random(lo, hi)]
        else return ls[math.random(3, hi)] end
    elseif n > 3 then
        return ls[math.random(2, n)]
    end
    return ls[math.random(1, n)]
end
-- Probe multiple slot ranges of a candidate event-table base address
local function _probe_eb(addr)
    if not addr or addr < 0x100000 then return 0 end
    local spots = { 1, 100, 1000, 5000, 15000, 35000, 65000, 95000 }
    local best = 0
    for _, base_i in ipairs(spots) do
        local buf = _rm(addr + base_i * _K.evs, 16 * _K.evs)
        if buf then
            local h32, h16 = 0, 0
            for k = 0, 15 do
                local idx = base_i + k
                local of = k * _K.evs + 1
                if _r32(buf, of) == idx then h32 = h32 + 1 end
                if idx < 65536 and _r16(buf, of) == idx then h16 = h16 + 1 end
            end
            if h32 >= 4 and (h32 + 100) > best then best = h32 + 100 end
            if h16 >= 4 and h16 > best then best = h16 end
            if best >= 108 then return best end
        end
    end
    return best
end
-- Fast C-speed fingerprint scan inside a memory region to locate the exact (home, away, date) event record
local function _find_eb_in_range(start_addr, total_bytes, cm, cd, hi, ai)
    if not start_addr or start_addr < 0x100000 or not cm or cm < 1 or not cd or cd < 1 or hi <= 0 or ai <= 0 then
        return nil, nil
    end
    local needle = string.char(cm, cd)
    local step = 2097152 -- 2 MB chunks
    local ov = 64
    local off = 0
    while off < total_bytes do
        local ln = math.min(step + ov, total_bytes - off)
        local ch = _rm(start_addr + off, ln)
        if ch then
            local pos = 11
            while true do
                local p = ch:find(needle, pos, true)
                if not p or p + 18 > #ch then break end
                local of = p - 10 -- 1-based offset of ev+0
                local h = _dt(_r32(ch, of + 20))
                local a = _dt(_r32(ch, of + 24))
                if (h == hi and a == ai) or (h == ai and a == hi) then
                    local rec_addr = start_addr + off + (of - 1)
                    local e32 = _r32(ch, of)
                    local e16 = _r16(ch, of)
                    local eid = nil
                    if e32 < 200000 then
                        local nx = _rm(rec_addr + _K.evs, 4)
                        local pv = _rm(rec_addr - _K.evs, 4)
                        if (nx and _r32(nx, 1) == e32 + 1) or (pv and e32 > 0 and _r32(pv, 1) == e32 - 1) then
                            eid = e32
                        end
                    end
                    if not eid and e16 < 65535 then
                        local nx = _rm(rec_addr + _K.evs, 2)
                        local pv = _rm(rec_addr - _K.evs, 2)
                        if (nx and _r16(nx, 1) == e16 + 1) or (pv and e16 > 0 and _r16(pv, 1) == e16 - 1) then
                            eid = e16
                        end
                    end
                    if eid then
                        local base_eb = rec_addr - eid * _K.evs
                        if base_eb > 0x100000 then
                            return base_eb, eid
                        end
                    end
                end
                pos = p + 1
            end
        end
        off = off + step
    end
    return nil, nil
end
local function _deb(cm, cd)
    local st = _st()
    local cands = {}
    -- 1. Hook-captured real pointer from game's simulation loop
    if _S.hk and _S.da then
        local rc = _rm(_S.da + 0x18, 12)
        if rc then
            local lr, le = _r64(rc, 1), _r32(rc, 9)
            if lr > 0x100000 and le < 200000 then
                local ca = lr - le * _K.evs
                if ca > 0x100000 then cands[#cands + 1] = { addr = ca, tag = "hook" } end
            end
        end
    end
    -- 2. Previously validated eb
    if _S.eb and _S.eb > 0x100000 then
        cands[#cands + 1] = { addr = _S.eb, tag = "prev" }
    end
    -- 3. Dynamic / detected layout offset from st (and small deltas in case of instruction field offset)
    if st and _S.ly and _S.ly.ev then
        cands[#cands + 1] = { addr = st + _S.ly.ev, tag = "ly" }
        local ptr = _rp(st + _S.ly.ev)
        if ptr then cands[#cands + 1] = { addr = ptr, tag = "ly_ptr" } end
    end
    -- 4. Known static offsets (cap & normal)
    if st then
        cands[#cands + 1] = { addr = st + 0x1F7CF10, tag = "cap" }
        cands[#cands + 1] = { addr = st + 0xE9FF08,  tag = "norm" }
    end
    local best_addr, best_sc, best_tag = nil, 0, "none"
    for _, c in ipairs(cands) do
        local sc = _probe_eb(c.addr)
        if sc > best_sc then
            best_addr, best_sc, best_tag = c.addr, sc, c.tag
        end
    end
    if best_addr then
        _S.eb = best_addr
        return best_addr, st, best_tag
    end
    -- 5. Fallback fingerprint search for user's match inside st (around ly.ev first, then broad st)
    if st and cm and cm > 0 and cd and cd > 0 and _S.hi > 0 and _S.ai > 0 then
        if _S.ly and _S.ly.ev then
            local feb, feid = _find_eb_in_range(st + _S.ly.ev, 80000000, cm, cd, _S.hi, _S.ai)
            if feb then
                _S.eb = feb
                log(string.format("[Realistic Score v%s] Auto-located events near ly.ev: off=0x%x (eid=%d)", _V, feb - st, feid))
                return feb, st, "scan_ly"
            end
        end
        local feb, feid = _find_eb_in_range(st + 0x00800000, 0x0B000000, cm, cd, _S.hi, _S.ai)
        if feb then
            _S.eb = feb
            log(string.format("[Realistic Score v%s] Auto-located events in st: off=0x%x (eid=%d)", _V, feb - st, feid))
            return feb, st, "scan_st"
        end
    end
    if st and _S.ly then
        _S.eb = st + _S.ly.ev
        return _S.eb, st, "fallback"
    end
    return _S.eb, st, "nil"
end
local function _read_date(st)
    if not st then return 0, 0, 0, "nil" end
    local offs = {}
    if _S.ly and _S.ly.dt then offs[#offs + 1] = { o = _S.ly.dt, t = "ly" } end
    offs[#offs + 1] = { o = 0x19115E4, t = "cap" }
    offs[#offs + 1] = { o = 0x1642A1C, t = "norm" }
    for _, item in ipairs(offs) do
        local db = _rm(st + item.o + 8, 4)
        if db then
            local y, m, d = _r16(db, 1), db:byte(3), db:byte(4)
            if y >= 2018 and y <= 2099 and m >= 1 and m <= 12 and d >= 1 and d <= 31 then
                return y, m, d, item.t
            end
        end
    end
    return 0, 0, 0, "none"
end
local function _load_cpk_roots()
    local roots, seen = {}, {}
    local function add(r)
        if not r or r == "" then return end
        r = r:gsub("/", "\\"):gsub("^%.\\", _S.sd)
        if not r:match("^%a:\\") and not r:match("^\\\\") then r = _S.sd .. r end
        if r:sub(-1) ~= "\\" then r = r .. "\\" end
        local k = r:lower()
        if not seen[k] then seen[k] = true; roots[#roots + 1] = r end
    end
    local ini = io.open(_S.sd .. "sider.ini", "r")
    if ini then
        for ln in ini:lines() do
            local rt = ln:match('^%s*cpk%.root%s*=%s*"([^"]+)"')
            if rt then add(rt) end
        end
        ini:close()
    end
    return roots
end
local function _lfn()
    local added = 0
    -- 1. Text team lists (e.g. LiveRoundGoals teams_fl27.txt / teams.txt if present)
    for _, tp in ipairs({
        _S.sd .. "modules\\LiveRoundGoals\\teams_fl27.txt",
        _S.sd .. "modules\\LiveRoundGoals\\teams.txt",
    }) do
        local tf = io.open(tp, "r")
        if tf then
            for ln in tf:lines() do
                ln = ln:gsub("^\239\187\191", ""):gsub("\r$", "")
                if not ln:match("^%s*[#;]") then
                    local ids, nm = ln:match("^%s*(%d+)%s*[=,\t]%s*(.+)%s*$")
                    if not ids then ids, nm = ln:match("^%s*(%d+)%s+(.+)%s*$") end
                    if ids and nm then
                        nm = nm:gsub('^"(.-)"$', "%1"):gsub("^%s+", ""):gsub("%s+$", "")
                        local id = tonumber(ids)
                        if id and id > 0 and nm ~= "" and not _DB[id] and not _S.tn[id] then
                            _S.tn[id] = _cn(nm); added = added + 1
                        end
                    end
                end
            end
            tf:close()
        end
    end
    -- 2. Uncompressed Team.bin in livecpk roots (0x5FC record size, +0x08 uint32 tid, +0x170 name)
    local roots = _load_cpk_roots()
    local tb_rec = 0x5FC
    for _, rt in ipairs(roots) do
        local f = io.open(rt .. "common\\etc\\pesdb\\Team.bin", "rb")
        if f then
            local data = f:read("*a")
            f:close()
            if data and #data >= tb_rec and data:sub(4, 8) ~= "WESYS" then
                local cnt = math.floor(#data / tb_rec)
                for i = 0, cnt - 1 do
                    local of = i * tb_rec + 1
                    local id = _r32(data, of + 0x08)
                    if id > 0 and id < 262144 and not _DB[id] and not _S.tn[id] then
                        local nm = data:sub(of + 0x170, of + 0x170 + 63):match("^([^%z]+)")
                        if nm and #nm >= 2 and not nm:find("[%c]") then
                            _S.tn[id] = _cn(nm); added = added + 1
                        end
                    end
                end
            end
        end
    end
    -- 3. Kit-server map.txt fallback
    for _, mp in ipairs({ _S.sd .. _D(17), _S.sd .. _D(18) }) do
        local f = io.open(mp, "r")
        if f then
            for ln in f:lines() do
                local ids, rn = ln:match('^%s*(%d+)%s*,%s*"?([^"\r\n]+)"?')
                if ids and rn then
                    local id = tonumber(ids)
                    if id and id > 0 and not _DB[id] and not _S.tn[id] then
                        local nm = (rn:match("[^\\/]+$") or rn):gsub("^%s+", ""):gsub("%s+$", "")
                        if nm ~= "" then _S.tn[id] = _cn(nm); added = added + 1 end
                    end
                end
            end
            f:close()
        end
    end
    if added > 0 then
        log(string.format("[Realistic Score v%s] Extra team names loaded from disk: +%d", _V, added))
    end
end
local function _valid_tname(nm)
    return nm and #nm >= 3 and #nm <= 68 and not nm:find("[%c]") and nm:match("[%a%d]") ~= nil
end
local function _probe_tm(addr)
    if not addr or addr < 0x100000 then return 0 end
    local hits = 0
    for _, base_i in ipairs({ 0, 20, 80 }) do
        local ck = _rm(addr + base_i * _K.trc, 10 * _K.trc)
        if ck then
            for i = 0, 9 do
                local bo = i * _K.trc + 1
                local ri = _r32(ck, bo + 8)
                if ri > 0 and ri ~= 4294967295 then
                    local nm = ck:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
                    if _valid_tname(nm) then hits = hits + 1 end
                end
            end
        end
    end
    return hits
end
local function _find_tm_in_st(st)
    if not st or st < 0x100000 then return nil end
    local anchors = {
        { s = "Borussia Dortmund", id = 126 },
        { s = "Real Madrid",       id = 109 },
        { s = "Manchester United", id = 100 },
        { s = "Arsenal",           id = 101 },
    }
    local step, ov, off, total = 2097152, 2048, 0x00800000, 0x09000000
    while off < total do
        local ln = math.min(step + ov, total - off)
        local ch = _rm(st + off, ln)
        if ch then
            for _, an in ipairs(anchors) do
                local pos = 0x13D
                while true do
                    local p = ch:find(an.s, pos, true)
                    if not p then break end
                    local bo = p - 0x13C
                    if bo >= 1 then
                        local ri = _r32(ch, bo + 8)
                        local ok_id = (ri == an.id) or (_dt(ri) == an.id)
                        if ok_id then
                            local rec = st + off + (bo - 1)
                            local nx = _rm(rec + _K.trc, _K.trc)
                            local pv = _rm(rec - _K.trc, _K.trc)
                            local nx_nm = nx and nx:sub(0x13D, 0x13D + 69):match("^([^%z]+)") or nil
                            local pv_nm = pv and pv:sub(0x13D, 0x13D + 69):match("^([^%z]+)") or nil
                            if _valid_tname(nx_nm) or _valid_tname(pv_nm) then
                                local cur, first, gap = rec, rec, 0
                                while cur - _K.trc >= st and gap < 8 do
                                    cur = cur - _K.trc
                                    local b = _rm(cur, _K.trc)
                                    local nm = b and b:sub(0x13D, 0x13D + 69):match("^([^%z]+)") or nil
                                    local r2 = b and _r32(b, 9) or 0
                                    if r2 > 0 and r2 ~= 4294967295 and _valid_tname(nm) then
                                        first = cur; gap = 0
                                    else
                                        gap = gap + 1
                                    end
                                end
                                return first
                            end
                        end
                    end
                    pos = p + 1
                end
            end
        end
        off = off + step
    end
    return nil
end
local function _lrt(st)
    if not st or not _S.ly then return end
    if _S.tml and _S.tm_st == st then return end
    local cands = {}
    if _S.tmb and _S.tmb > 0x100000 then cands[#cands + 1] = { a = _S.tmb, t = "prev" } end
    if _S.ly.tm then
        cands[#cands + 1] = { a = st + _S.ly.tm, t = "ly" }
        local ptr = _rp(st + _S.ly.tm)
        if ptr then cands[#cands + 1] = { a = ptr, t = "ly_ptr" } end
    end
    cands[#cands + 1] = { a = st + 0x193F170, t = "cap" }
    cands[#cands + 1] = { a = st + 0xADF4BC,  t = "norm" }
    local tmb, best_h, tm_src = nil, 0, "none"
    for _, c in ipairs(cands) do
        local h = _probe_tm(c.a)
        if h > best_h then tmb, best_h, tm_src = c.a, h, c.t end
    end
    if not tmb or best_h < 4 then
        local found_tm = _find_tm_in_st(st)
        if found_tm then tmb, tm_src = found_tm, "scan_st" end
    end
    if not tmb then return end
    _S.tmb = tmb
    -- Detect whether +0x08 stores plain uint32 team_id or shifted (team_id << 14)
    local plain_c, shift_c = 0, 0
    local sample = _rm(tmb, 80 * _K.trc)
    if sample then
        local scnt = math.floor(#sample / _K.trc)
        for i = 0, scnt - 1 do
            local bo = i * _K.trc + 1
            local ri = _r32(sample, bo + 8)
            local nm = sample:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
            if ri > 0 and ri ~= 4294967295 and _valid_tname(nm) then
                if ri >= 262144 then shift_c = shift_c + 1 else plain_c = plain_c + 1 end
            end
        end
    end
    local is_shifted = (shift_c > plain_c)
    local nb = _S.ly.nt and _rm(st + _S.ly.nt, 4) or nil
    local nt = nb and _r32(nb, 1) or 0
    local mx = (nt >= 500 and nt <= 16000) and nt or math.max(_S.ly.mt or 2400, 8000)
    local added, empty_chunks, seen_any = 0, 0, false
    for si = 0, mx - 1, 300 do
        local ck = _rm(tmb + si * _K.trc, math.min(300, mx - si) * _K.trc)
        if not ck then break end
        local got_in = 0
        for i = 0, math.floor(#ck / _K.trc) - 1 do
            local bo = i * _K.trc + 1
            local ri = _r32(ck, bo + 8)
            if ri > 0 and ri ~= 4294967295 then
                local id
                if is_shifted then id = _dt(ri)
                else id = (ri < 262144) and ri or _dt(ri) end
                if id and id > 0 and id < 262144 then
                    local nm = ck:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
                    if nm and #nm >= 2 and not nm:find("[%c]") then
                        got_in = got_in + 1
                        if not _DB[id] then
                            _S.tn[id] = _cn(nm)
                            added = added + 1
                        end
                    end
                end
            end
        end
        if got_in > 0 then
            seen_any = true; empty_chunks = 0
        elseif seen_any then
            empty_chunks = empty_chunks + 1
            if empty_chunks >= 3 then break end
        end
    end
    if added > 0 or seen_any then
        _S.tml = true; _S.tm_st = st
        log(string.format("[Realistic Score v%s] Teams loaded from RAM (%s, %s): +%d extra clubs",
            _V, tm_src, is_shifted and "shifted" or "plain", added))
    end
end
local function _ste(tb)
    local ls = {}
    for id, r in pairs(tb) do ls[#ls + 1] = { id = id, p = r.p, pts = r.pts, w = r.w, d = r.d, l = r.l, gf = r.gf, ga = r.ga, gd = r.gf - r.ga } end
    table.sort(ls, function(a, b)
        if a.pts ~= b.pts then return a.pts > b.pts end
        if a.gd ~= b.gd then return a.gd > b.gd end
        if a.gf ~= b.gf then return a.gf > b.gf end
        if a.w ~= b.w then return a.w > b.w end
        return a.id < b.id
    end)
    local po = {}; for i, it in ipairs(ls) do po[it.id] = i end
    return po, ls
end
local function _ar(tb, h, a, gh, ga)
    if not h or not a or not tb[h] or not tb[a] then return end
    local rh, ra = tb[h], tb[a]
    rh.p = rh.p + 1; ra.p = ra.p + 1
    rh.gf = rh.gf + gh; rh.ga = rh.ga + ga; ra.gf = ra.gf + ga; ra.ga = ra.ga + gh
    if gh > ga then rh.pts = rh.pts + 3; rh.w = rh.w + 1; ra.l = ra.l + 1
    elseif gh < ga then ra.pts = ra.pts + 3; ra.w = ra.w + 1; rh.l = rh.l + 1
    else rh.pts = rh.pts + 1; ra.pts = ra.pts + 1; rh.d = rh.d + 1; ra.d = ra.d + 1 end
end
local function _rbp()
    _S.bp = {}
    for _, gt in pairs(_S.gt) do
        local gp = _ste(gt)
        for id, p in pairs(gp) do _S.bp[id] = p; _S.bt[id] = gt[id] end
    end
end
local function _cls(uf)
    if not _S.il then return nil, nil end
    local mr, cp, ms = _S.tr[_S.hi], {}, nil
    for rt, gt in pairs(_S.gt) do
        local lv = {}
        for id, r in pairs(gt) do lv[id] = { p = r.p, pts = r.pts, w = r.w, d = r.d, l = r.l, gf = r.gf, ga = r.ga } end
        if _S.hi > 0 and _S.ai > 0 and lv[_S.hi] and lv[_S.ai] then _ar(lv, _S.hi, _S.ai, _S.uh, _S.ua) end
        for _, sm in ipairs(_S.sm) do
            if lv[sm.h] and lv[sm.a] then _ar(lv, sm.h, sm.a, uf and sm.fh or sm.hs, uf and sm.fa or sm.as) end
        end
        for _, em in ipairs(_S.em) do
            if lv[em.h] and lv[em.a] then _ar(lv, em.h, em.a, uf and em.fh or em.hs, uf and em.fa or em.as) end
        end
        local gp, sr = _ste(lv)
        for id, p in pairs(gp) do cp[id] = p end
        if rt == mr then ms = sr end
    end
    return cp, ms
end
local function _ts(id)
    local r = _S.bt[id]
    if r and r.p >= 2 then
        local s = 0.20 + (r.pts / (r.p * 3.0)) * 0.60 + math.max(-0.20, math.min(0.20, ((r.gf - r.ga) / r.p) * 0.08))
        return math.max(0.08, math.min(0.95, s))
    end
    return 0.25 + math.random() * 0.55
end
local function _poi(lm)
    local L, k, p = math.exp(-lm), 0, 1.0
    repeat k = k + 1; p = p * math.random() until p <= L or k >= 15
    return k - 1
end
local function _sim(hi, ai, nd)
    local gp = (_ts(hi) - _ts(ai)) + 0.08
    local lh, la = 1.24 * math.exp(gp * 0.85), 1.04 * math.exp(-gp * 0.85)
    local ag, rb = math.abs(gp), math.random()
    if ag >= 0.50 and rb < 0.045 then
        local ex = 1.1 + math.random() * 1.4
        if gp > 0 then lh = lh + ex; la = la * 0.80 else la = la + ex; lh = lh * 0.80 end
    elseif ag >= 0.32 and rb < 0.030 then
        local ex = 0.8 + math.random() * 0.9
        if gp > 0 then lh = lh + ex else la = la + ex end
    elseif rb < 0.015 then lh = lh + 1.0; la = la + 1.0 end
    local hs, as = math.min(10, _poi(math.max(0.25, math.min(lh, 4.6)))), math.min(10, _poi(math.max(0.25, math.min(la, 4.6))))
    if (hs - as) >= 5 and hs >= 6 and math.random() < 0.03 then hs = math.min(10, hs + math.random(1, 2))
    elseif (as - hs) >= 5 and as >= 6 and math.random() < 0.03 then as = math.min(10, as + math.random(1, 2)) end
    if nd and hs == as then
        if math.random() <= (0.50 + gp * 0.35) then hs = math.min(10, hs + 1) else as = math.min(10, as + 1) end
    end
    return hs, as
end
local function _sy() if _S.hk and _S.da then _mem.write(_S.da + 0x10, _u32(_S.en and 1 or 0)) end end
local function _ws()
    if not _S.hk or not _S.da then return end
    local al = {}
    for _, sm in ipairs(_S.sm) do if sm.eid >= 0 and sm.eid < 65536 and #al < _K.ms then al[#al + 1] = sm end end
    for _, em in ipairs(_S.em) do if em.eid >= 0 and em.eid < 65536 and #al < _K.ms then al[#al + 1] = em end end
    local n, bf = math.min(#al, _K.ms), {}
    for i = 1, n do local it = al[i]; bf[i] = _u16(it.eid) .. string.char(it.fh % 256, it.fa % 256) .. _u32(0) end
    _mem.write(_S.da + 0x14, _u32(0))
    if n > 0 then _mem.write(_S.da + 0x40, table.concat(bf)) end
    _mem.write(_S.da + 0x14, _u32(n))
end
local function _bsg(all_ev, mr, um, cm, cd)
    _S.il, _S.bt, _S.gt, _S.tr, _S.bp = false, {}, {}, {}, {}
    if um == 0 or um == 1 then return end
    local br, pa = mr % 1024, {}
    local function uf(x)
        local r = x; while pa[r] and pa[r] ~= r do r = pa[r] end
        local c = x; while c ~= r do local nx = pa[c]; pa[c] = r; c = nx end
        return r
    end
    local function uu(a, b)
        if not pa[a] then pa[a] = a end; if not pa[b] then pa[b] = b end
        local ra, rb = uf(a), uf(b); if ra ~= rb then if ra < rb then pa[rb] = ra else pa[ra] = rb end end
    end
    local evs = {}
    for _, ev in ipairs(all_ev) do
        local ri = ev.rid
        if ri == mr or (br > 0 and (ri % 1024) == br) then
            uu(ev.h, ev.a)
            evs[#evs + 1] = ev
        end
    end
    for id in pairs(pa) do
        local rt = uf(id); if not _S.gt[rt] then _S.gt[rt] = {} end
        _S.gt[rt][id] = { p = 0, pts = 0, w = 0, d = 0, l = 0, gf = 0, ga = 0 }; _S.tr[id] = rt
    end
    local mrt, mm = (_S.hi > 0 and pa[_S.hi]) and uf(_S.hi) or nil, 0
    for _, ev in ipairs(evs) do
        local rt = uf(ev.h); local gt = _S.gt[rt]
        if rt == mrt then mm = mm + 1 end
        local is_user_today = (ev.me == cm and ev.di == cd) and ((ev.h == _S.hi and ev.a == _S.ai) or (ev.h == _S.ai and ev.a == _S.hi))
        if gt and ev.pl and not is_user_today and ev.gh and ev.ga and ev.gh < 50 and ev.ga < 50 then
            _ar(gt, ev.h, ev.a, ev.gh, ev.ga)
        end
    end
    local mgt = (mrt and _S.gt[mrt]) or {}
    local nc = 0; for _ in pairs(mgt) do nc = nc + 1 end
    _S.tc = 0
    if nc >= 3 and nc <= 48 and mm >= nc then _S.il = true; _S.tc = nc; _rbp() else _S.gt = {} end
end
local function _sm()
    _S.sm, _S.em, _S.tl, _S.pg, _S.tpg, _S.lg_txt, _S.diag = {}, {}, {}, 1, 1, "", ""
    if _S.hk and _S.da then _mem.write(_S.da + 0x14, _u32(0)) end
    local st0 = _st()
    local ca, cm, cd, dt_src = _read_date(st0)
    local eb, st, eb_src = _deb(cm, cd)
    if not eb then
        _S.diag = string.format("eb=nil st=%s", tostring(st))
        log(string.format(_D(49), _D(11), _V, _A, tostring(st)))
        return
    end
    if st then _lrt(st) end
    _lsq(st, cm)
    local max_ev = (_S.ly and _S.ly.mev) or _K.evm
    local me, mr, mm, md, mo, fe, fr, fm, fd, fo, fd_dist
    local cs, all_ev = {}, {}
    local read_any, chunk_n, empty_after_found, ei_off, total_valid = false, 2048, 0, 0, 0
    while ei_off < max_ev do
        local take = math.min(chunk_n, max_ev - ei_off)
        local ch = _rm(eb + ei_off * _K.evs, take * _K.evs)
        if not ch and take > 256 then
            take = 256
            ch = _rm(eb + ei_off * _K.evs, take * _K.evs)
        end
        if not ch then break end
        read_any = true
        local valid_in = 0
        for k = 0, take - 1 do
            local ei = ei_off + k
            local of = k * _K.evs + 1
            local id_chk = (ei >= 65536) and _r32(ch, of) or _r16(ch, of)
            if id_chk == ei then
                valid_in = valid_in + 1
                local pk = _r32(ch, of + 4); local ri = pk % 65536
                local pl = (math.floor(pk / 1073741824) % 2) == 1
                local mdv = math.floor(pk / 268435456) % 4
                local mes, dia = ch:byte(of + 10), ch:byte(of + 11)
                local h, a = _dt(_r32(ch, of + 20)), _dt(_r32(ch, of + 24))
                if h and a then
                    local gh, ga = ch:byte(of + 28) or 0, ch:byte(of + 31) or 0
                    all_ev[#all_ev + 1] = { rid = ri, h = h, a = a, pl = pl, me = mes, di = dia, gh = gh, ga = ga }
                    if not pl then
                        if (h == _S.hi and a == _S.ai) or (h == _S.ai and a == _S.hi) then
                            local exact = (h == _S.hi and a == _S.ai)
                            local dist = (cm > 0 and cd > 0) and _dd(cm, cd, mes, dia) or 999
                            if dist == 0 and exact then
                                me, mr, mm, md, mo = ei, ri, mes, dia, mdv
                            elseif not me and dist <= 1 then
                                me, mr, mm, md, mo = ei, ri, mes, dia, mdv
                            else
                                local score = dist * 2 + (exact and 0 or 1)
                                if not fr or score < fd_dist then
                                    fe, fr, fm, fd, fo, fd_dist = ei, ri, mes, dia, mdv, score
                                end
                            end
                        end
                        cs[#cs + 1] = { eid = ei, rid = ri, mes = mes, dia = dia, h = h, a = a, mo = mdv }
                    elseif h == _S.hi and a == _S.ai and cm > 0 and mes == cm and dia == cd and not mr then
                        me, mr, mm, md, mo = ei, ri, mes, dia, mdv
                    end
                end
            end
        end
        total_valid = total_valid + valid_in
        ei_off = ei_off + take
        if total_valid > 0 then
            if valid_in == 0 then
                empty_after_found = empty_after_found + 1
                if ei_off >= _K.evm and empty_after_found >= 6 then break end
            else
                empty_after_found = 0
            end
        end
    end
    if not read_any then
        _S.diag = string.format("eb=0x%x (%s) unreadable", eb, eb_src)
        log(string.format(_D(50), _D(11), _V, _A, eb))
        return
    end
    if not mr and fr then me, mr, mm, md, mo = fe, fr, fm, fd, fo end
    if not mr and cm > 0 and cd > 0 and _S.ti > 0 then me, mr, mm, md, mo = -1, _S.ti, cm, cd, 2 end
    if not mr then
        _S.diag = string.format("src=%s(%s) ev=%d cs=%d d=%02d/%02d tid=%d", eb_src, dt_src, total_valid, #cs, cd, cm, _S.ti)
        log(string.format(_D(51), _D(11), _V, _A, cd, cm, ca, _S.ti, _S.hi, _S.ai, #cs))
        return
    end
    _S.mr, _S.mm, _S.md = mr or 0, mm or 0, md or 0
    _bsg(all_ev, mr, mo or 2, mm, md)
    local br, ra, used = mr % 1024, {}, {}
    for _, c in ipairs(cs) do
        if c.eid ~= me and c.mes == mm and c.dia == md and c.h ~= _S.hi and c.a ~= _S.hi and c.h ~= _S.ai and c.a ~= _S.ai then
            local same_comp = (c.rid == mr) or (br > 0 and (c.rid % 1024) == br)
            if same_comp and not used[c.h] and not used[c.a] then
                used[c.h] = true
                used[c.a] = true
                ra[#ra + 1] = c
            end
        end
    end
    table.sort(ra, function(a, b) return a.eid < b.eid end)
    for ix, c in ipairs(ra) do
        local fh, fa = _sim(c.h, c.a, (not _S.il) and (c.mo == 2))
        if ix <= 20 then
            local mi = #_S.sm + 1
            _S.sm[mi] = { eid = c.eid, h = c.h, a = c.a, hs = 0, as = 0, fh = fh, fa = fa, lg = -10, mes = c.mes, dia = c.dia, lsc = "" }
            for _ = 1, fh do _S.tl[#_S.tl + 1] = { mi = mi, mn = math.random(2, 89), sd = 0, fr = false, sc = _pick_scorer(c.h) } end
            for _ = 1, fa do _S.tl[#_S.tl + 1] = { mi = mi, mn = math.random(2, 89), sd = 1, fr = false, sc = _pick_scorer(c.a) } end
        elseif #_S.em < 4 then
            local ei_idx = #_S.em + 1
            _S.em[ei_idx] = { eid = c.eid, h = c.h, a = c.a, hs = 0, as = 0, fh = fh, fa = fa }
            for _ = 1, fh do _S.tl[#_S.tl + 1] = { emi = ei_idx, mn = math.random(2, 89), sd = 0, fr = false } end
            for _ = 1, fa do _S.tl[#_S.tl + 1] = { emi = ei_idx, mn = math.random(2, 89), sd = 1, fr = false } end
        end
    end
    table.sort(_S.tl, function(x, y) return x.mn < y.mn end)
    _ws()
    if #_S.sm == 0 then
        local hdr = _hex(_rm(eb, 8))
        _S.diag = string.format("src=%s(%s) ev=%d cs=%d mr=%d d=%02d/%02d h8=%s", eb_src, dt_src, total_valid, #cs, mr, md or 0, mm or 0, hdr)
        log(string.format("[Realistic Score v%s] Diag: st=0x%x eb=0x%x off=0x%x b0=%s ins_ev=%s",
            _V, st or 0, eb or 0, (st and eb) and (eb - st) or 0, _hex(_rm(eb, 16)), _hex(_rm(_S.bs + 0xB0BED8, 16))))
    end
    log(string.format("[Realistic Score v%s] Scan (%s): ev=%d cs=%d date=%02d/%02d rid=%d matches=%d", _V, eb_src, total_valid, #cs, md or 0, mm or 0, mr, #_S.sm))
end
local function _ih()
    local sp, sq, mg, jp = _D(2), _D(3), _D(1), _D(6)
    local si = _S.bs + _K.rva
    if _mem.read(si - #sp, #sp) ~= sp then
        local fd = _mem.search_process(sp .. sq)
        if not fd then log(string.format(_D(21), _D(11), _A)); return false end
        si = tonumber(_ffi.cast(_D(16), fd)) + #sp
    end
    local cu = _mem.read(si, 15)
    if cu:sub(1, 6) == jp then
        local oc = _r64(cu, 7); local od = oc + 0x300
        if _mem.read(od + 8, 8) == mg then
            _S.cv, _S.da, _S.hk = oc, od, true
            _sy(); _mem.write(_S.da + 0x14, _u32(0))
            log(string.format(_D(22), _D(11), _V, _A))
            return true
        end
        log(string.format(_D(23), _D(11), _A)); return false
    end
    if cu ~= sq then log(string.format(_D(24), _D(11), _A, si)); return false end
    local cv = tonumber(_ffi.cast(_D(16), _mem.allocate_codecave(0x500)))
    local da = cv + 0x300
    _mem.write(da, string.rep("\000", 0x180))
    _mem.write(da, _u32((os.time() % 0x7FFFFFFF) + 73129) .. _u32(0) .. mg .. _u32(1) .. _u32(0))
    _mem.write(da + 0x100, _D(12))
    _mem.write(cv, _D(4) .. _u64(da) .. _D(5) .. sq .. jp .. _u64(si + 15))
    _mem.write(si, jp .. _u64(cv) .. "\144")
    _S.cv, _S.da, _S.hk = cv, da, true
    log(string.format(_D(25), _D(11), _V, _A, si, cv))
    return true
end
function _m.set_teams(ctx, h, a)
    _S.hi, _S.ai, _S.ti = h or ctx.home_team or 0, a or ctx.away_team or 0, ctx.tournament_id or 0
    _S.im, _S.sc, _S.sc_ko, _S.lm, _S.uh, _S.ua, _S.pr = true, false, false, -1, 0, 0, 0
    _S.sm, _S.em, _S.tl, _S.pg, _S.tpg, _S.lg_txt, _S.diag = {}, {}, {}, 1, 1, "", ""
    if _S.hk and _S.da then _mem.write(_S.da + 0x14, _u32(0)) end
end
function _m.after_set_conditions(ctx)
    _S.ti = ctx.tournament_id or _S.ti
    _S.hi = _S.hi > 0 and _S.hi or (ctx.home_team or 0)
    _S.ai = _S.ai > 0 and _S.ai or (ctx.away_team or 0)
    if not _S.sc and _S.hi > 0 and _S.ai > 0 then _S.sc = true; _sm() end
end
local function _on_live_goal(sm, g)
    local sc = g.sc or "Player"
    local pg = 0
    for _, prev in ipairs(_S.tl) do
        if prev.fr and prev.mi == g.mi and prev.sd == g.sd and prev.sc == sc then pg = pg + 1 end
    end
    local dsc = sc
    if pg >= 3 then dsc = sc .. " (HAT-TRICK!)"
    elseif pg == 2 then dsc = sc .. " (BRACE)" end
    _S.lg_txt = string.format("LAST GOAL (%d'): %s %d - %d %s  (%s)", g.mn, _tn(sm.h), sm.hs, sm.as, _tn(sm.a), dsc)
end
function _m.display_frame(ctx)
    if ctx.home_team and ctx.home_team > 0 and _S.hi == 0 then _S.hi, _S.ai, _S.ti = ctx.home_team, ctx.away_team or 0, ctx.tournament_id or _S.ti end
    local st = _mt and _mt.stats and _mt.stats()
    if not st or not st.period or st.period < 1 then return end
    _S.im, _S.pr = true, st.period or 0
    if not _S.sc and (st.clock_minutes or 0) >= 0 then
        _S.sc = true; _S.sc_ko = true; _sm()
    elseif _S.sc and not _S.sc_ko and #_S.sm == 0 and (st.clock_minutes or 0) >= 0 then
        _S.sc_ko = true; _sm()
    end
    _S.uh, _S.ua = tonumber(st.home_score) or 0, tonumber(st.away_score) or 0
    local cm = math.floor(st.clock_minutes or -1)
    if cm > _S.lm and cm <= 125 then
        local skip_pop = (_S.lm < 0 and cm > 5)
        _S.lm = cm
        for _, g in ipairs(_S.tl) do
            if not g.fr and g.mn <= cm then
                g.fr = true
                if g.mi then
                    local sm = _S.sm[g.mi]
                    if sm then
                        if g.sd == 0 then sm.hs = sm.hs + 1 else sm.as = sm.as + 1 end
                        sm.lg = g.mn
                        sm.lsc = g.sc or ""
                        if _S.en and not (skip_pop and g.mn < cm - 1) then
                            _on_live_goal(sm, g)
                        end
                    end
                elseif g.emi then
                    local em = _S.em[g.emi]
                    if em then if g.sd == 0 then em.hs = em.hs + 1 else em.as = em.as + 1 end end
                end
            end
        end
    end
end
function _m.context_reset(ctx)
    _S.im, _S.sc, _S.sc_ko, _S.lm, _S.uh, _S.ua, _S.pr = false, false, false, -1, 0, 0, 0
    _S.lg_txt, _S.diag = "", ""
end
local function _tpp(n) return (n and n > 20) and 18 or 20 end
local function _pad_r(s, w)
    s = s or ""
    if #s > w then return s:sub(1, w - 1) .. "." end
    return s .. string.rep(" ", w - #s)
end
local function _pad_l(s, w)
    s = s or ""
    if #s > w then return s:sub(1, w - 1) .. "." end
    return string.rep(" ", w - #s) .. s
end
local function _fmt_match(h, hs, as, a, tag, hw, aw)
    return "  " .. _pad_l(h, hw) .. string.format("  %2d - %-2d  ", hs, as) .. _pad_r(a, aw) .. (tag or "")
end
local function _fmt_rank(i, r, is_u, nw)
    local mk = is_u and ">" or " "
    return string.format("%s%2d. %s  %3d  %2d  %+3d", mk, i, _pad_r(_tn(r.id), nw), r.pts, r.p, r.gd)
end
local function _merge_cols(left, right, lw, sep)
    local out, n = {}, math.max(#left, #right)
    for i = 1, n do
        local l = left[i] or ""
        local r = right[i] or ""
        if r ~= "" then
            out[#out + 1] = _pad_r(l, lw) .. sep .. r
        else
            out[#out + 1] = l
        end
    end
    return out
end
function _m.overlay_on(ctx)
    local stt = _S.en and "ON" or "OFF"
    local cm = math.max(0, _S.lm)
    local ft = (cm >= 90 and _S.pr >= 2)
    local ck = ft and "FT" or (cm .. "'")
    local ls = nil
    if _S.im and _S.il then local _; _, ls = _cls(ft) end
    if ls then _S.tc = #ls end
    local tp = math.max(1, math.ceil(#_S.sm / _K.pp))
    if _S.pg > tp then _S.pg = 1 end
    local tpp = _tpp(ls and #ls or _S.tc)
    local ttp = math.max(1, math.ceil((ls and #ls or _S.tc) / tpp))
    if _S.tpg > ttp then _S.tpg = 1 end

    local o = { string.format("Realistic Score v%s (Live Score) | by %s", _V, _A) }
    local ctrl = string.format("Status: %s [9]  |  Today's Match", stt)
    if _S.il then
        ctrl = ctrl .. "  |  " .. (_S.vm == 1 and "[7] Dashboard" or "[7] Full Table")
    end
    if _S.vm == 0 then
        if _S.il and ttp > 1 then
            ctrl = ctrl .. string.format("  |  [8] Table %d/%d", _S.tpg, ttp)
        elseif tp > 1 then
            ctrl = ctrl .. string.format("  |  [8] Page %d/%d", _S.pg, tp)
        end
    end
    o[#o + 1] = ctrl

    if not _S.im then
        return table.concat(o, "\n")
    end

    local sep_line = string.rep("-", 116)
    o[#o + 1] = sep_line

    -- VIEW 1: FULL TABLE (All teams side-by-side in 2 columns: e.g. 1-18 Left | 19-36 Right)
    if _S.vm == 1 and _S.il and ls then
        local nw = 26
        local hdr = "  #  " .. _pad_r("CLUB", nw) .. "  PTS   P   GD"
        local bar = string.rep("-", #hdr)
        local n = #ls
        if n >= 10 then
            local half = math.ceil(n / 2)
            local L = { string.format("LIVE STANDINGS (%s)  [1-%d / %d]", ck, half, n), hdr, bar }
            local R = { string.format("LIVE STANDINGS (%s)  [%d-%d / %d]", ck, half + 1, n, n), hdr, bar }
            for i = 1, half do
                local r = ls[i]
                L[#L + 1] = _fmt_rank(i, r, (r.id == _S.hi or r.id == _S.ai), nw)
            end
            for i = half + 1, n do
                local r = ls[i]
                R[#R + 1] = _fmt_rank(i, r, (r.id == _S.hi or r.id == _S.ai), nw)
            end
            local rows = _merge_cols(L, R, #hdr + 2, "   |   ")
            for _, ln in ipairs(rows) do o[#o + 1] = ln end
        else
            o[#o + 1] = string.format("LIVE STANDINGS (%s)", ck)
            o[#o + 1] = hdr
            o[#o + 1] = bar
            for i = 1, n do
                local r = ls[i]
                o[#o + 1] = _fmt_rank(i, r, (r.id == _S.hi or r.id == _S.ai), nw)
            end
        end
        return table.concat(o, "\n")
    end

    -- VIEW 0A: LEAGUE SPLIT DASHBOARD (Matches on Left | Full Standings on Right)
    if _S.il and ls then
        local LW, nw = 64, 24
        local L, R = {}, {}

        -- Left Column: Your Match + Last Goal + Today's Matches
        L[#L + 1] = string.format("YOUR MATCH  (%s)", ck)
        L[#L + 1] = string.rep("-", LW - 2)
        L[#L + 1] = _fmt_match(_tn(_S.hi), _S.uh, _S.ua, _tn(_S.ai), "", 21, 21)
        if _S.lg_txt ~= "" then
            L[#L + 1] = ""
            L[#L + 1] = ">> " .. _pad_r(_S.lg_txt, LW - 4)
        end
        L[#L + 1] = ""
        L[#L + 1] = string.format("TODAY'S MATCHES  (%s)", ck)
        L[#L + 1] = string.rep("-", LW - 2)
        if #_S.sm == 0 then
            L[#L + 1] = "  No other fixtures today."
            if _S.diag ~= "" then L[#L + 1] = "  [Diag: " .. _S.diag .. "]" end
        else
            local si = (_S.pg - 1) * _K.pp + 1
            for i = si, math.min(#_S.sm, si + _K.pp - 1) do
                local sm = _S.sm[i]
                local hs, as = ft and sm.fh or sm.hs, ft and sm.fa or sm.as
                local tag = ""
                if not ft and sm.lg >= 0 and (cm - sm.lg) <= 4 and sm.lsc ~= "" then
                    tag = " *GOAL*"
                elseif math.abs(hs - as) >= 4 then
                    tag = " [BIG]"
                end
                L[#L + 1] = _fmt_match(_tn(sm.h), hs, as, _tn(sm.a), tag, 21, 21)
            end
        end

        -- Right Column: Live Standings (all 18/20 teams at once, or 1-18 / 19-36 for 36-team leagues)
        local rsi = (_S.tpg - 1) * tpp + 1
        local rei = math.min(#ls, rsi + tpp - 1)
        if ttp > 1 then
            R[#R + 1] = string.format("LIVE STANDINGS  (%s)  [%d-%d / %d]", ck, rsi, rei, #ls)
        else
            R[#R + 1] = string.format("LIVE STANDINGS  (%s)", ck)
        end
        local rhdr = "  #  " .. _pad_r("CLUB", nw) .. "  PTS   P   GD"
        R[#R + 1] = rhdr
        R[#R + 1] = string.rep("-", #rhdr)
        local user_shown = false
        for i = rsi, rei do
            local r = ls[i]
            local is_u = (r.id == _S.hi or r.id == _S.ai)
            if r.id == _S.hi then user_shown = true end
            R[#R + 1] = _fmt_rank(i, r, is_u, nw)
        end
        if not user_shown then
            for i = 1, #ls do
                local r = ls[i]
                if r.id == _S.hi then
                    R[#R + 1] = "  ..."
                    R[#R + 1] = _fmt_rank(i, r, true, nw)
                    break
                end
            end
        end

        local rows = _merge_cols(L, R, LW, "  |  ")
        for _, ln in ipairs(rows) do o[#o + 1] = ln end
        return table.concat(o, "\n")
    end

    -- VIEW 0B: CUP / KNOCKOUT (Wide 2-Column Spread Matches)
    o[#o + 1] = string.format("YOUR MATCH (%s)  |  %s  %d - %d  %s", ck, _tn(_S.hi), _S.uh, _S.ua, _tn(_S.ai))
    if _S.lg_txt ~= "" then o[#o + 1] = ">> " .. _S.lg_txt end
    o[#o + 1] = ""
    if #_S.sm == 0 then
        o[#o + 1] = "TODAY'S MATCH: No other fixtures today."
        if _S.diag ~= "" then o[#o + 1] = "[Diag: " .. _S.diag .. "]" end
        return table.concat(o, "\n")
    end
    o[#o + 1] = string.format("TODAY'S MATCHES  (%s)", ck)
    local L, R = {}, {}
    local half = math.ceil(#_S.sm / 2)
    for i = 1, #_S.sm do
        local sm = _S.sm[i]
        local hs, as = ft and sm.fh or sm.hs, ft and sm.fa or sm.as
        local tag = ""
        if not ft and sm.lg >= 0 and (cm - sm.lg) <= 4 and sm.lsc ~= "" then
            tag = " *GOAL*"
        elseif math.abs(hs - as) >= 4 then
            tag = " [BIG]"
        end
        local row = _fmt_match(_tn(sm.h), hs, as, _tn(sm.a), tag, 21, 21)
        if i <= half then L[#L + 1] = row else R[#R + 1] = row end
    end
    local rows = _merge_cols(L, R, 63, "  |  ")
    for _, ln in ipairs(rows) do o[#o + 1] = ln end
    return table.concat(o, "\n")
end
function _m.key_down(ctx, vk)
    if vk == 0x39 then _S.en = not _S.en; _sy()
    elseif vk == 0x37 and _S.il then _S.vm = (_S.vm == 0) and 1 or 0
    elseif vk == 0x38 then
        if _S.il and _S.tc > 20 then
            local tpp = _tpp(_S.tc)
            local ttp = math.max(1, math.ceil(_S.tc / tpp))
            _S.tpg = (_S.tpg % ttp) + 1
        elseif #_S.sm > _K.pp then
            local tp = math.max(1, math.ceil(#_S.sm / _K.pp))
            _S.pg = (_S.pg % tp) + 1
        end
    end
end
function _m.init(ctx)
    if not _mem or not _ffi then log(string.format(_D(26), _D(11), _A)); return end
    _S.sd = ctx.sider_dir or ""
    _S.bs = tonumber(_ffi.cast(_D(16), _ffi.C._ec12_gmh(nil)))
    math.randomseed(os.time() + 1907)
    for _, b in ipairs(_K.b) do if _rm(_S.bs + b.g, #b.d) == b.d then _S.bd = b; break end end
    if _S.bd then
        local function ru32(va) local b = _rm(va, 4); return b and _r32(b, 1) or nil end
        local d1, d2 = ru32(_S.bs + 0xAEDE84), ru32(_S.bs + 0xAED7B4)
        local ic = (d1 == 0x19115E4) or (d2 == 0x19115E4)
        if ic then
            _S.ly = _K.l.c
            log(string.format(_D(55), _D(11), _V, _A, _S.bd.n, _D(56)))
        elseif _S.bd.n == _D(7) and d2 and d2 > 0x1642A1C and d2 < 0x20000000 then
            local c_ev  = ru32(_S.bs + 0xB0BEDE)
            local c_tm  = ru32(_S.bs + 0x8E17D0)
            local c_ntm = ru32(_S.bs + 0xADEFDE)
            local c_mev = ru32(_S.bs + 0xB0BEC7)
            local u32_b = _rm(_S.bs + 0x1332E53, 2)
            local is_u32 = (u32_b == "\139\011")
            if c_ev and c_tm and c_ntm and c_ev > 0xE9FF08 and c_ev < 0x20000000 then
                local mev = (c_mev and c_mev >= 13000 and c_mev <= 200000) and c_mev or 131000
                _S.ly = { dt = d2, ev = c_ev, tm = c_tm, nt = c_ntm, mt = 8000, mev = mev, u32 = is_u32 }
                log(string.format("[Realistic Score v%s] Build: %s (fl26caps dynamic: dt=0x%x ev=0x%x mev=%d u32=%s)", _V, _S.bd.n, d2, c_ev, mev, tostring(is_u32)))
            else
                _S.ly = _K.l.n
                log(string.format(_D(55), _D(11), _V, _A, _S.bd.n, _D(57)))
            end
        else
            _S.ly = _K.l.n
            log(string.format(_D(55), _D(11), _V, _A, _S.bd.n, _D(57)))
        end
    end
    _lfn(); _ih()
    ctx.register(_D(41), _m.set_teams)
    ctx.register(_D(42), _m.after_set_conditions)
    ctx.register(_D(43), _m.display_frame)
    ctx.register(_D(44), _m.context_reset)
    ctx.register(_D(45), _m.overlay_on)
    ctx.register(_D(46), _m.key_down)
end
return _m, _S, _sy

end

--=============================================================================
-- [B2] EMBEDDED ENGINE 3: EC27 World Archive (fl27_world_archive.lua v1.3 = v1.2 scanner + career gate)
--=============================================================================
local function __archive_engine()
-- fl27_world_archive.lua v1.2 | by Emre Cakir
-- Background World League, Cup & Career Match Archive for FL 2027 / PES 2021 (Sider 7 + FL26 Mod Studio)
-- 100% Read-Only RAM scanner (no EXE hooks, zero crash/conflict risk).
-- Saves per-season snapshots to: SiderAddons\content\world-archive\
--   1) season_YYYY_YY.json  -> League standings, cup champions, finals (148 competitions)
--   2) matches_YYYY_YY.json -> Every played match (date, comp, home, away, score) for Career App import
-- Keys (when FL27 World Archive overlay is open):
--   [8] or [Numpad 8] or [F8] = Scan & Save Now
--   [9] or [Numpad 9]         = Auto-Save ON/OFF

local _m = { version = "1.3" }
local _ffi = ffi

if _ffi and not _ffi._fl27_wa11_cdef then
    _ffi.cdef[[
        void* _wa11_gmh(const char*) __asm__("GetModuleHandleA");
        void* _wa11_gcp(void) __asm__("GetCurrentProcess");
        int   _wa11_rpm(void*, const void*, void*, size_t, size_t*) __asm__("ReadProcessMemory");
        int   _wa11_mkdirA(const char*, void*) __asm__("CreateDirectoryA");
        int   _wa11_mkdirW(const uint16_t*, void*) __asm__("CreateDirectoryW");
        int   _wa11_mb2wc(unsigned int, unsigned long, const char*, int, uint16_t*, int) __asm__("MultiByteToWideChar");
    ]]
    _ffi._fl27_wa11_cdef = true
end

local _DB = {
[1]="Ireland",[2]="Northern Ireland",[3]="Scotland",[4]="Wales",[5]="England",[6]="Portugal",
[7]="Spain",[8]="France",[9]="Belgium",[10]="Netherlands",[11]="Switzerland",[12]="Italy",
[13]="Czech Republic",[14]="Germany",[15]="Denmark",[16]="Norway",[17]="Sweden",[18]="Finland",
[19]="Poland",[20]="Slovakia",[21]="Austria",[22]="Hungary",[23]="Slovenia",[24]="Croatia",
[26]="Romania",[27]="Bulgaria",[28]="Greece",[29]="Turkey",[30]="Ukraine",[31]="Russia",
[32]="Morocco",[33]="Tunisia",[34]="Egypt",[35]="Nigeria",[36]="Cameroon",[37]="South Africa",
[38]="Senegal",[39]="United States",[40]="Mexico",[41]="Jamaica",[42]="Costa Rica",[43]="Honduras",
[44]="Colombia",[45]="Brazil",[46]="Peru",[47]="Chile",[48]="Paraguay",[49]="Uruguay",
[50]="Argentina",[51]="Ecuador",[52]="Japan",[53]="South Korea",[54]="China",[55]="Iran",
[56]="Saudi Arabia",[57]="Australia",[59]="Latvia",[100]="Manchester United",[101]="Arsenal FC",[102]="Chelsea FC",
[103]="Liverpool FC",[104]="Leeds United",[105]="West Ham United",[106]="Newcastle United",[107]="Aston Villa FC",[108]="FC Barcelona",
[109]="Real Madrid CF",[110]="Valencia CF",[111]="Deportivo La Coruna",[112]="AS Monaco",[113]="Olympique Marseille",[114]="Paris Saint-Germain",
[116]="Ajax Amsterdam",[117]="Feyenoord Rotterdam",[118]="PSV Eindhoven",[119]="Inter Milan",[120]="Juventus FC",[121]="AC Milan",
[122]="SS Lazio",[123]="Parma Calcio",[124]="ACF Fiorentina",[125]="AS Roma",[126]="Borussia Dortmund",[127]="Bayern Munchen",
[128]="Bayer 04 Leverkusen",[129]="Hamburger SV",[130]="Galatasaray SK",[131]="Celtic FC",[132]="Rangers FC",[133]="Olympiakos Piraeus",
[134]="Dynamo Kyiv",[135]="Spartak Moskva",[136]="Vasco da Gama",[137]="SE Palmeiras",[138]="CA River Plate",[139]="CA Boca Juniors",
[140]="ML Default Europe",[146]="Kashima Antlers",[147]="Urawa Red Diamonds",[148]="JEF United Chiba",[149]="Kashiwa Reysol",[150]="FC Tokyo",
[151]="Tokyo Verdy",[152]="Yokohama F. Marinos",[153]="Shimizu S-Pulse",[155]="Nagoya Grampus",[156]="Kyoto Sanga",[157]="Gamba Osaka",
[158]="Vissel Kobe",[159]="Sanfrecce Hiroshima",[161]="Mito Hollyhock",[163]="Kawasaki Frontale",[168]="Cerezo Osaka",[169]="Avispa Fukuoka",
[172]="Atletico Madrid",[173]="Manchester City",[174]="RSC Anderlecht",[175]="AC Sparta Prague",[176]="Blackburn Rovers",[177]="Everton FC",
[178]="Fulham FC",[179]="Tottenham Hotspur",[180]="AJ Auxerre",[181]="Olympique Lyonnais",[182]="RC Lens",[184]="FC Schalke 04",
[185]="SV Werder Bremen",[186]="Bologna FC",[190]="Udinese Calcio",[191]="SL Benfica",[192]="FC Porto",[193]="Sporting CP",
[194]="Real Betis",[195]="Celta de Vigo",[196]="Real Sociedad",[197]="Fenerbahce SK",[198]="Panathinaikos FC",[199]="Zalgiris Vilnius",
[200]="Ceres Negros",[201]="Birmingham City",[202]="Bolton Wanderers",[203]="Charlton Athletic",[205]="Middlesbrough FC",[207]="Southampton FC",
[208]="Wolverhampton Wanderers",[211]="EA Guingamp",[212]="Le Mans FC",[213]="LOSC Lille",[215]="Montpellier HSC",[216]="FC Nantes",
[217]="OGC Nice",[218]="Stade Rennais FC",[219]="FC Sochaux-Montbeliard",[221]="Toulouse FC",[225]="Borussia Monchengladbach",[226]="Eintracht Frankfurt",
[227]="SC Freiburg",[231]="VfB Stuttgart",[234]="Atalanta BC",[235]="FC Empoli",[237]="Modena FC",[238]="Palermo FC",
[240]="UC Sampdoria",[242]="AZ Alkmaar",[243]="ADO Den Haag",[244]="FC Groningen",[245]="SC Heerenveen",[247]="NEC Nijmegen",
[250]="FC Twente",[251]="FC Utrecht",[255]="Willem II Tilburg",[256]="PEC Zwolle",[258]="Athletic Bilbao",[259]="RCD Espanyol",
[260]="Malaga CF",[261]="RCD Mallorca",[263]="CA Osasuna",[264]="Racing Santander",[265]="Sevilla FC",[266]="Real Valladolid",
[267]="Villarreal CF",[269]="Club Brugge KV",[270]="AEK Athens",[271]="Lokomotiv Moskva",[272]="FK Partizan",[273]="Besiktas JK",
[274]="Cruzeiro EC",[295]="Beijing Guoan",[297]="Qingdao Hainiu",[304]="Wuhan Three Towns",[314]="Chengdu Rongcheng",[317]="Ascoli Calcio",
[320]="Cagliari Calcio",[323]="Genoa CFC",[327]="SSC Napoli",[333]="Torino FC",[336]="Hellas Verona",[337]="LR Vicenza",
[338]="SC Cambuur",[344]="Excelsior Rotterdam",[345]="Fortuna Sittard",[346]="Go Ahead Eagles",[351]="Sparta Rotterdam",[352]="SC Telstar",
[357]="UD Almeria",[359]="Cordoba CF",[361]="Elche CF",[362]="Getafe CF",[363]="Sporting Gijon",[364]="UD Las Palmas",
[366]="Levante UD",[370]="Rayo Vallecano",[377]="Brighton & Hove Albion",[378]="Burnley FC",[379]="Cardiff City",[382]="Crystal Palace FC",
[383]="Derby County",[386]="Ipswich Town",[387]="Millwall FC",[388]="Norwich City",[389]="Nottingham Forest",[395]="Stoke City",
[396]="Sunderland AFC",[398]="Watford FC",[399]="West Bromwich Albion",[403]="Angers SCO",[407]="Clermont Foot 63",[412]="Stade Lavallois",
[413]="AC Le Havre",[414]="FC Lorient",[415]="AS Nancy Lorraine",[418]="AS Saint-Etienne",[420]="ESTAC Troyes",[436]="FSV Mainz 05",
[899]="Zamora FC",[900]="Rainmakers Classics",[901]="Fireblast Classics",[902]="Warmstorm Classics",[903]="Powerball Classics",[904]="Wildcats Classics",
[905]="Screambeem Classics",[906]="Meanmachine Classics",[907]="Predators Classics",[908]="Thunderstrike Classics",[909]="Monsters Classics",[910]="Titans Classics",
[1001]="Afghanistan",[1002]="Bahrain",[1003]="Bangladesh",[1006]="Cambodia",[1007]="Hong Kong",[1008]="India",
[1010]="Iraq",[1011]="Jordan",[1012]="North Korea",[1013]="Kuwait",[1015]="Lebanon",[1017]="Malaysia",
[1020]="Myanmar",[1021]="Nepal",[1022]="Oman",[1023]="Pakistan",[1025]="Philippines",[1026]="Qatar",
[1027]="Singapore",[1029]="Syria",[1031]="Thailand",[1032]="United Arab Emirates",[1033]="Vietnam",[1034]="Yemen",
[1036]="Tajikistan",[1040]="Algeria",[1041]="Angola",[1042]="Benin",[1044]="Burkina Faso",[1046]="Cabo Verde",
[1050]="Congo DR",[1051]="Cote D'Ivoire",[1056]="Gabon",[1058]="Ghana",[1059]="Guinea",[1061]="Kenya",
[1065]="Madagascar",[1067]="Mali",[1080]="Tanzania",[1081]="Togo",[1082]="Uganda",[1083]="Zambia",
[1084]="Zimbabwe",[1087]="Congo",[1099]="Canada",[1104]="El Salvador",[1107]="Guatemala",[1108]="Haiti",
[1113]="Panama",[1118]="Trinidad and Tobago",[1124]="Curacao",[1128]="Bolivia",[1129]="Venezuela",[1141]="New Zealand",
[1164]="Israel",[1165]="Albania",[1166]="Andorra",[1167]="Armenia",[1168]="Azerbaijan",[1169]="Belarus",
[1170]="Bosnia and Herzegovina",[1171]="Cyprus",[1172]="Estonia",[1173]="Faroe Islands",[1174]="Georgia",[1175]="Iceland",
[1176]="Kazakhstan",[1177]="Liechtenstein",[1178]="Lithuania",[1179]="Luxembourg",[1180]="North Macedonia",[1181]="Malta",
[1182]="Moldova",[1183]="San Marino",[1184]="Uzbekistan",[1195]="KRC Genk",[1196]="KAA Gent",[1197]="Standard Liege",
[1200]="KV Mechelen",[1203]="GNK Dinamo Zagreb",[1207]="FC Kobenhavn",[1208]="FC Nordsjaelland",[1212]="PAOK Thessaloniki",[1216]="FCSB",
[1217]="CSKA Moskva",[1218]="Zenit St. Petersburg",[1219]="Aberdeen FC",[1220]="Dundee United",[1221]="Heart of Midlothian",[1222]="Hibernian FC",
[1223]="FK Crvena Zvezda",[1230]="Genclerbirligi SK",[1232]="Shakhtar Donetsk",[1236]="Argentinos Juniors",[1237]="Racing Club",[1238]="Estudiantes de la Plata",
[1239]="Gimnasia La Plata",[1240]="CA Independiente",[1241]="Newell's Old Boys",[1242]="CA Rosario Central",[1243]="CA San Lorenzo",[1244]="CA Velez Sarsfield",
[1245]="Atletico Mineiro",[1246]="Botafogo",[1247]="SC Corinthians",[1248]="CR Flamengo",[1249]="Fluminense FC",[1250]="Gremio",
[1252]="SC Internacional",[1254]="Santos FC",[1255]="Sao Paulo FC",[1256]="CSD Colo Colo",[1257]="America de Cali",[1258]="Millonarios FC",
[1260]="Club Cerro Porteno",[1261]="Olimpia Asuncion",[1262]="Club Nacional",[1263]="CA Penarol",[1264]="Club America",[1265]="Cruz Azul",
[1327]="Queens Park Rangers",[1328]="Dijon FCO",[1329]="Stade Brestois",[1330]="Stade de Reims",[1348]="Al Shabab Club",[1349]="Al Ahli SFC",
[1350]="Al Ittihad Club",[1362]="Cesena FC",[1489]="Al Hilal SFC",[1550]="Serbia",[1551]="Montenegro",[1586]="RB Salzburg",
[1589]="Hull City",[1702]="Malmo FF",[1706]="FC Basel 1893",[1733]="HJK Helsinki",[1753]="Dinamo Moskva",[1756]="Legia Warszawa",
[1760]="Bristol City",[1765]="Granada CF",[1778]="CF Monterrey",[1782]="Tigres UANL",[1804]="Vitoria Sport Clube",[1832]="Brondby IF",
[1881]="Fagiano Okayama",[1902]="Al Ettifaq FC",[1907]="LDU Quito",[1909]="Swansea City",[1919]="US Sassuolo",[1922]="CA Huracan",
[1926]="Club Atletico Tigre",[1927]="CA Banfield",[1929]="Club Atletico Lanus",[1930]="Athletico Paranaense",[1931]="Coritiba FC",[1933]="Goias EC",
[1935]="Clube Nautico",[1936]="Sport Recife",[1937]="EC Vitoria",[1941]="Rubin Kazan",[1944]="CD Nacional",[1945]="Trabzonspor",
[1948]="Aris Thessaloniki",[1950]="BSC Young Boys",[1974]="Sporting Braga",[1976]="CS Maritimo",[1979]="Rio Ave FC",[1985]="Kilmarnock FC",
[1986]="Motherwell FC",[1987]="St. Mirren FC",[1995]="Istanbul Basaksehir FK",[2009]="Cercle Brugge",[2010]="RSC Charleroi",[2013]="KV Kortrijk",
[2019]="Zulte Waregem",[2020]="Asteras Tripolis",[2024]="APO Levadiakos",[2025]="OFI Crete",[2066]="AC Horsens",[2067]="Aarhus GF",
[2069]="FC Midtjylland",[2070]="Odense Boldklub",[2071]="Randers FC",[2078]="LASK Linz",[2081]="SK Sturm Graz",[2092]="FC RFS",
[2126]="Lech Poznan",[2185]="Omonia Nicosia",[2187]="Girona FC",[2191]="Universidad Catolica",[2192]="Audax Italiano",[2193]="Atletico Nacional",
[2194]="Cucuta Deportivo",[2195]="Boyaca Chico FC",[2198]="Club Libertad",[2208]="CD Everton",[2209]="Universidad de Chile",[2210]="Independiente Medellin",
[2215]="Universitario de Deportes",[2216]="Sporting Cristal",[2229]="FK Rostov",[2283]="Bolivar La Paz",[2284]="Once Caldas",[2285]="Junior FC",
[2287]="Club Alianza Lima",[2320]="Calcio Padova",[2361]="Deportes Tolima",[2365]="St. Johnstone FC",[2372]="Machida Zelvia",[2373]="V-Varen Nagasaki",
[2375]="Ferencvaros TC",[2380]="FC Arouca",[2383]="GD Estoril Praia",[2387]="Gil Vicente FC",[2388]="Moreirense FC",[2391]="CD Santa Clara",
[2450]="America Mineiro",[2451]="Atletico Goianiense",[2452]="Avai FC",[2453]="EC Bahia",[2454]="Ceara SC",[2459]="Red Bull Bragantino",
[2460]="Criciuma EC",[2465]="AA Ponte Preta",[2468]="Vila Nova FC",[2469]="ML Default Latinamerica",[2502]="The Strongest",[2506]="Clube de Regatas Brasil",
[2517]="SS Juve Stabia",[2523]="CE Sabadell FC",[2525]="HNK Hajduk Split",[2536]="Club Atletico Belgrano",[2538]="Club Atletico Union",[2541]="CD O'Higgins",
[2544]="Deportes La Serena",[2545]="Huachipato FC",[2546]="Union La Calera",[2548]="CD Palestino",[2551]="Universidad de Concepcion",[2553]="CD Cobresal",
[2555]="Volos NPS",[2556]="Panetolikos FC",[2559]="Atromitos Athens",[2576]="Al Fateh SC",[2577]="Al Nassr FC",[2580]="Al Taawoun FC",
[2618]="FK Krasnodar",[2621]="Dundee FC",[2625]="Kasimpasa SK",[2650]="Deportivo Cali",[2651]="Deportivo Pasto",[2653]="Rionegro Aguilas",
[2654]="Internacional de Bogota",[2657]="Independiente Santa Fe",[2658]="Barcelona SC",[2659]="Independiente Del Valle",[2696]="ML Default Asia",[2699]="CD Nublense",
[2707]="Coquimbo Unido",[2709]="Deportes Concepcion",[2717]="CA Aldosivi",[2719]="Atletico Tucuman",[2722]="Defensa y Justicia",[2726]="Independiente Rivadavia",
[2727]="Instituto AC Cordoba",[2730]="CA Sarmiento",[3095]="RAAL La Louviere",[4071]="AFC Bournemouth",[4082]="Academico Viseu",[4092]="Qingdao West Coast",
[4094]="Shanghai Port",[4108]="Chapecoense",[4123]="FC Metz",[4124]="FC Augsburg",[4126]="TSG 1899 Hoffenheim",[4137]="FC Koln",
[4140]="FC Union Berlin",[4141]="US Avellino",[4143]="Krylya Sovetov Samara",[4145]="Deportivo Alaves",[4146]="SD Eibar",[4147]="CD Tenerife",
[4148]="Chicago Fire FC",[4150]="Colorado Rapids",[4151]="Columbus Crew",[4152]="DC United",[4153]="FC Dallas",[4154]="Houston Dynamo FC",
[4155]="Los Angeles Galaxy",[4156]="CF Montreal",[4157]="New England Revolution",[4158]="New York RB",[4159]="Philadelphia Union",[4160]="Portland Timbers",
[4161]="Real Salt Lake",[4162]="San Jose Earthquakes",[4163]="Seattle Sounders",[4164]="Sporting Kansas City",[4165]="Toronto FC",[4166]="Vancouver Whitecaps",
[4168]="Shandong Taishan",[4180]="Brentford FC",[4183]="Coventry City",[4192]="Preston North End",[4194]="Sheffield United",[4201]="US Boulogne",
[4206]="USL Dunkerque",[4211]="Paris FC",[4212]="Red Star FC",[4213]="RC Strasbourg Alsace",[4218]="Carrarese Calcio",[4219]="Como 1907",
[4220]="US Cremonese",[4228]="FC Sudtirol",[4229]="Venezia FC",[4230]="Virtus Entella",[4232]="Benevento Calcio",[4233]="US Catanzaro",
[4234]="Frosinone Calcio",[4237]="US Lecce",[4241]="Pisa Sporting Club",[4247]="Burgos CF",[4249]="RC Celta Fortuna",[4260]="Real Oviedo",
[4272]="CD Leganes",[4276]="Sociedad B",[4302]="Albacete Balompie",[4308]="Cadiz CF",[4324]="SC Paderborn 07",[4326]="FK Qarabag",
[4344]="Slovan Bratislava",[4347]="FC Sheriff Tiraspol",[4355]="Ludogorets Razgrad",[4365]="Portsmouth FC",[4370]="Grenoble Foot 38",[4372]="Rodez AF",
[4377]="SS Arezzo",[4379]="Mantova 1911",[4395]="CD Castellon",[4914]="AC Monza",[4965]="FC Lugano",[4971]="The Old Boys",
[4988]="CD Eldense",[4995]="Central Cordoba SDE",[4997]="Gimnasia de Mendoza",[5010]="RB Leipzig",[5028]="FC Famalicao",[5046]="Club Atletico Talleres",
[5048]="Londrina EC",[5061]="New York City",[5062]="Orlando City",[5063]="Minnesota United FC",[5072]="St. Louis CITY SC",[5099]="Pau FC",
[5129]="World Selection",[5137]="EC Juventude",[5139]="Botafogo FC",[5142]="Cuiaba EC",[5143]="Fortaleza EC",[5145]="Clube do Remo",
[5168]="Chongqing Tonglianglong",[5171]="Henan FC",[5173]="Shanghai Shenhua",[5175]="Tianjin Jinmen Tiger",[5180]="Zhejiang FC",[5181]="Liaoning Tieren",
[5184]="Shenzhen Peng City",[5185]="Yunnan Yukun",[5189]="Slavia Prague",[5191]="Royal Antwerp FC",[5194]="Sint-Truiden VV",[5195]="SK Beveren",
[5196]="Akhmat Grozny",[5202]="Alanyaspor",[5203]="Goztepe SK",[5204]="Konyaspor",[5207]="Alianza FC",[5208]="Atletico Bucaramanga",
[5210]="Jaguares de Cordoba",[5217]="Oud-Heverlee Leuven",[5220]="Union Saint Gilloise",[5221]="KVC Westerlo",[5224]="Lyngby Boldklub",[5225]="Silkeborg IF",
[5226]="Sonderjyske Fodbold",[5237]="Viborg FF",[5242]="Molde FK",[5249]="Viking FK",[5253]="FK Bodo/Glimt",[5269]="Jagiellonia Bialystok",
[5288]="Rakow Czestochowa",[5295]="Baltika Kaliningrad",[5297]="Fakel Voronezh",[5300]="Rodina Moscow",[5301]="FC Orenburg",[5317]="Falkirk FC",
[5325]="IF Elfsborg",[5353]="Erzurumspor FK",[5354]="Caykur Rizespor",[5356]="Gaziantep FK",[5361]="Samsunspor",[5366]="Deportivo Riestra",
[5370]="Deportivo Pereira",[5371]="Fortaleza CEIF",[5373]="Llaneros FC",[5422]="Lommel SK",[5433]="Operario PR",[5439]="Gibraltar",
[5440]="Kosovo",[5454]="CA Platense",[5458]="SD Aucas",[5586]="Dalian Yingbo",[5624]="Lincoln City",[5633]="Casa Pia AC",
[5644]="FC Andorra",[5657]="CA Barracas Central",[5659]="Estudiantes de Rio Cuarto",[5685]="FC Annecy",[5736]="Atlanta United FC",[5737]="FC Cincinnati",
[5738]="Inter Miami CF",[5739]="Nashville SC",[5740]="Austin FC",[5741]="Los Angeles FC",[5750]="Indonesia",[5751]="Kyrgyzstan",
[5757]="Palestine",[5767]="Mirassol FC",[5768]="Gremio Novorizontino",[5820]="Eyupspor",[5821]="Kocaelispor",[5832]="Charlotte FC",
[5844]="Estrela da Amadora",[5845]="FC Alverca",[5895]="AD Ceuta FC",[5911]="Sao Bernardo FC",[5962]="Corum FK",[5973]="Athletic Club",
[5980]="Deportes Limache",[5987]="Somalia",[5988]="Laos",[6051]="Brunei Darussalam",[6061]="Botswana",[6069]="Wrexham AFC",
[6081]="Amed SK",[6084]="San Diego FC",[9000]="Al Hazem SC",[9001]="Pafos FC",[9002]="Al Riyadh SC",[9003]="Al Diriyah FC",
[9004]="NEOM SC",[9005]="Al Faisaly FC",[9006]="Abha Club",[9007]="Al Khaleej Club",[9008]="Iraklis Thessaloniki",[9009]="SV Elversberg",
[9010]="Al Kholood Club",[9011]="Sabah FK",[9012]="Al Qadsiah FC",[9014]="Al Fayha FC",[9015]="Dinamo Makhachkala",[9016]="Akron Tolyatti",
[9019]="Kalamata FC",[9020]="AE Kifisia",[9029]="El Ahly Cairo",[9030]="Wydad Casablanca",[9033]="Esperance Tunis",[65815]="Jeonbuk Hyundai Motors",
[66871]="Al Ain FC",[66877]="Sepahan SC",[66882]="Al Rayyan SC",[66895]="Pakhtakor Tashkent",[67024]="Al Gharafa SC",[67029]="Buriram United",
[67112]="Esteghlal FC",[67114]="Sydney FC",[68138]="Tractor FC",[69651]="Tampines Rovers",[69706]="Al Shorta SC",[69707]="Al Kuwait SC",
[69709]="Al Sadd SC",[69710]="Ulsan HD FC",[69714]="FC Nasaf Qarshi",[70477]="BG Pathum United",[70481]="PERSIB Bandung",[70484]="Johor Darul Ta'zim",
[70487]="Persepolis FC",[70490]="Al Wehdat SC",[70930]="True Bangkok United",[70937]="Port FC",[71134]="Lion City Sailors",[71135]="FC Istiqlol Dushanbe",
[71212]="Sharjah FC",[71448]="Daejeon Hana Citizen",[71450]="Gwangju FC",[71574]="Mohun Bagan Super Giant",[71576]="Al Hussein SC",[71577]="Selangor FC",
[71580]="Nam Dinh FC"
}

local _COMPS = {
  { id=1, kind="cup", cat="intl", name="FIFA Club World Cup", regs={1} },
  { id=2, kind="cup", cat="intl", name="UEFA Champions League", regs={2,3,4,256,257} },
  { id=3, kind="cup", cat="intl", name="UEFA Europa League", regs={5,6,188,258,259} },
  { id=4, kind="cup", cat="intl", name="UEFA Super Cup", regs={7} },
  { id=5, kind="cup", cat="intl", name="Copa Libertadores", regs={8,9,10} },
  { id=8, kind="cup", cat="intl", name="AFC Champions League", regs={15,16} },
  { id=9, kind="league", cat="uefa_fl27", name="Premier League", regs={17} },
  { id=10, kind="league", cat="uefa_fl27", name="Serie A TIM", regs={18} },
  { id=11, kind="league", cat="uefa_fl27", name="LaLiga", regs={19} },
  { id=12, kind="league", cat="uefa_fl27", name="Ligue 1", regs={20} },
  { id=13, kind="league", cat="uefa_fl27", name="Eredivisie", regs={21} },
  { id=14, kind="league", cat="uefa_fl27", name="Liga Portugal Betclic", regs={22} },
  { id=15, kind="cup", cat="dom_cups", name="FA Cup", regs={23} },
  { id=16, kind="cup", cat="dom_cups", name="Coppa Italia", regs={24} },
  { id=17, kind="cup", cat="dom_cups", name="Copa del Rey", regs={25} },
  { id=18, kind="cup", cat="dom_cups", name="Coupe de France", regs={26} },
  { id=19, kind="cup", cat="dom_cups", name="KNVB Cup", regs={27} },
  { id=20, kind="cup", cat="dom_cups", name="Ta\\u00e7a de Portugal", regs={28} },
  { id=21, kind="league", cat="world_fl27", name="Brasileir\\u00e3o S\\u00e9rie A", regs={29} },
  { id=22, kind="league", cat="world_fl27", name="Liga Profesional de F\\u00fatbol", regs={30} },
  { id=23, kind="league", cat="world_fl27", name="Liga de Primera", regs={67} },
  { id=24, kind="cup", cat="dom_cups", name="Copa do Brasil", regs={31} },
  { id=27, kind="cup", cat="intl", name="FIFA World Cup", regs={34,35} },
  { id=33, kind="cup", cat="intl", name="UEFA EURO", regs={41,42} },
  { id=34, kind="cup", cat="intl", name="Copa America", regs={43,104} },
  { id=35, kind="cup", cat="intl", name="AFC Asian Cup", regs={44,45} },
  { id=36, kind="cup", cat="intl", name="Africa Cup of Nations", regs={46} },
  { id=39, kind="league", cat="uefa_fl27", name="Bundesliga", regs={50} },
  { id=40, kind="league", cat="world_fl27", name="Major League Soccer", regs={51,166,167} },
  { id=41, kind="league", cat="world_fl27", name="J1 League", regs={52} },
  { id=42, kind="cup", cat="dom_cups", name="DFB Pokal", regs={53} },
  { id=43, kind="cup", cat="dom_cups", name="US Open Cup", regs={54} },
  { id=44, kind="cup", cat="dom_cups", name="The Emperor's Cup", regs={55} },
  { id=49, kind="cup", cat="dom_cups", name="Copa Argentina AXION", regs={59} },
  { id=56, kind="cup", cat="dom_cups", name="Copa Chile", regs={68} },
  { id=66, kind="league", cat="uefa_fl27", name="EFL Championship", regs={79} },
  { id=67, kind="league", cat="uefa_fl27", name="LaLiga 2", regs={80} },
  { id=68, kind="league", cat="uefa_fl27", name="Ligue 2 BKT", regs={81} },
  { id=69, kind="league", cat="uefa_fl27", name="Serie BKT", regs={82} },
  { id=73, kind="cup", cat="dom_cups", name="FA Community Shield", regs={86} },
  { id=74, kind="cup", cat="dom_cups", name="Supercopa de Espa\\u00f1a", regs={87} },
  { id=75, kind="cup", cat="dom_cups", name="Troph\\u00e9e des Champions", regs={88} },
  { id=76, kind="cup", cat="dom_cups", name="Supercoppa Italiana", regs={89} },
  { id=77, kind="cup", cat="dom_cups", name="Johan Cruyff Shield", regs={90} },
  { id=78, kind="cup", cat="dom_cups", name="Superta\\u00e7a C\\u00e2ndido de Oliveira", regs={91} },
  { id=79, kind="cup", cat="dom_cups", name="Supercopa Argentina", regs={92} },
  { id=82, kind="cup", cat="dom_cups", name="DFL Supercup", regs={95} },
  { id=84, kind="cup", cat="dom_cups", name="Fuji Xerox Super Cup", regs={97} },
  { id=90, kind="league", cat="world_fl27", name="Brasileir\\u00e3o S\\u00e9rie B", regs={163} },
  { id=111, kind="league", cat="uefa_fl27", name="Jupiler Pro League", regs={115} },
  { id=112, kind="cup", cat="dom_cups", name="Belgian Croky Cup", regs={122} },
  { id=113, kind="cup", cat="dom_cups", name="Pro League Supercup", regs={128} },
  { id=114, kind="league", cat="uefa_fl27", name="Mir Russian Premier Liga", regs={116} },
  { id=115, kind="cup", cat="dom_cups", name="Russian Cup", regs={123} },
  { id=116, kind="cup", cat="dom_cups", name="Russian Supercup", regs={129} },
  { id=117, kind="league", cat="uefa_fl27", name="Super League Greece", regs={117} },
  { id=118, kind="cup", cat="dom_cups", name="Kypello Elladas", regs={124} },
  { id=119, kind="league", cat="uefa_fl27", name="Trendyol S\\u00fcper Lig", regs={118} },
  { id=120, kind="cup", cat="dom_cups", name="Turkish Cup", regs={125} },
  { id=121, kind="cup", cat="dom_cups", name="TFF S\\u00fcper Kupa", regs={130} },
  { id=122, kind="league", cat="world_fl27", name="Liga BetPlay DIMAYOR", regs={119,160,161,168,169} },
  { id=123, kind="cup", cat="dom_cups", name="Copa BetPlay Dimayor", regs={126} },
  { id=124, kind="cup", cat="dom_cups", name="Superliga BetPlay", regs={131} },
  { id=125, kind="league", cat="world_fl27", name="CFA Super League", regs={120} },
  { id=126, kind="cup", cat="dom_cups", name="Chinese FA Cup", regs={127} },
  { id=127, kind="cup", cat="dom_cups", name="Chinese FA Super Cup", regs={132} },
  { id=128, kind="league", cat="uefa_fl27", name="3F Superliga", regs={141,147,148,149,150,151,175} },
  { id=129, kind="cup", cat="dom_cups", name="Danish Cup", regs={142} },
  { id=137, kind="league", cat="uefa_fl27", name="Scottish Premiership", regs={133,134,135,136} },
  { id=138, kind="cup", cat="dom_cups", name="Scottish Cup", regs={137} },
  { id=139, kind="league", cat="world_fl27", name="Saudi Pro League", regs={162} },
  { id=140, kind="cup", cat="dom_cups", name="King's Cup", regs={164} },
  { id=141, kind="cup", cat="dom_cups", name="Saudi Super Cup", regs={165} },
  { id=174, kind="cup", cat="intl", name="UEFA Conference League", regs={186,187,189,260,261} },
  { id=512, kind="cup", cat="intl", name="Copa Sudamericana", regs={614,621,622,630} },
  { id=521, kind="cup", cat="intl", name="Recopa Sudamericana", regs={628} },
  { id=515, kind="cup", cat="intl", name="AFC Champions League Two", regs={619,620} },
  { id=513, kind="cup", cat="intl", name="CAF Champions League", regs={615,616,705} },
  { id=514, kind="cup", cat="intl", name="CAF Confederation Cup", regs={617,618,706} },
  { id=520, kind="cup", cat="intl", name="CAF Super Cup", regs={627} },
  { id=517, kind="cup", cat="intl", name="CONCACAF Champions Cup", regs={623,707} },
  { id=518, kind="cup", cat="intl", name="OFC Champions League", regs={624,703,708} },
  { id=239, kind="league", cat="uefa_new", name="Swiss Super League", regs={249,916,917,918} },
  { id=240, kind="league", cat="uefa_new", name="Nik\\u00e9 liga", regs={246,913,914,915} },
  { id=242, kind="league", cat="uefa_new", name="SuperLiga Srbije", regs={245,910,911,912} },
  { id=243, kind="league", cat="uefa_new", name="Liga 2 Rom\\u00e2nia", regs={410,906,907,908,909} },
  { id=244, kind="league", cat="uefa_new", name="SuperLiga Rom\\u00e2niei", regs={244,903,904,905} },
  { id=245, kind="league", cat="uefa_new", name="\\u00d6sterreichische Bundesliga", regs={232,890,891,892} },
  { id=251, kind="league", cat="uefa_new", name="1. division", regs={363,900,901,902} },
  { id=253, kind="league", cat="uefa_new", name="Cypriot First Division", regs={236,897,898,899} },
  { id=254, kind="league", cat="uefa_new", name="Parva Liga", regs={234,893,894,895,896} },
  { id=265, kind="league", cat="uefa_new", name="EFL League One", regs={365} },
  { id=266, kind="league", cat="uefa_new", name="EFL League Two", regs={366} },
  { id=271, kind="league", cat="uefa_new", name="Veikkausliiga", regs={371} },
  { id=275, kind="league", cat="uefa_new", name="2. Bundesliga", regs={375} },
  { id=283, kind="league", cat="uefa_new", name="Super League 2", regs={383} },
  { id=286, kind="league", cat="uefa_new", name="Besta deild karla", regs={385} },
  { id=288, kind="league", cat="uefa_new", name="League of Ireland Premier Division", regs={239} },
  { id=290, kind="league", cat="uefa_new", name="Azerbaijan Premier League", regs={233} },
  { id=295, kind="league", cat="uefa_new", name="Kazakhstan Premier League", regs={392} },
  { id=297, kind="league", cat="uefa_new", name="Virsl\\u012bga", regs={394} },
  { id=302, kind="league", cat="uefa_new", name="Super Liga Moldova", regs={241} },
  { id=304, kind="league", cat="uefa_new", name="Eerste Divisie", regs={400} },
  { id=305, kind="league", cat="uefa_new", name="Tweede Divisie", regs={401} },
  { id=307, kind="league", cat="uefa_new", name="2. Liga", regs={351} },
  { id=308, kind="league", cat="uefa_new", name="Eliteserien", regs={242} },
  { id=309, kind="league", cat="uefa_new", name="1. divisjon", regs={404} },
  { id=311, kind="league", cat="uefa_new", name="Ekstraklasa", regs={243} },
  { id=314, kind="league", cat="uefa_new", name="Liga Portugal 2", regs={408} },
  { id=318, kind="league", cat="uefa_new", name="Russian First League", regs={411} },
  { id=320, kind="league", cat="uefa_new", name="Scottish Championship", regs={413} },
  { id=326, kind="league", cat="uefa_new", name="PrvaLiga", regs={247} },
  { id=329, kind="league", cat="uefa_new", name="Allsvenskan", regs={248} },
  { id=330, kind="league", cat="uefa_new", name="Superettan", regs={419} },
  { id=335, kind="league", cat="uefa_new", name="TFF 1. Lig", regs={423} },
  { id=337, kind="league", cat="uefa_new", name="Ukrainian Premier League", regs={250} },
  { id=453, kind="cup", cat="dom_cups", name="\\u00d6FB-Cup", regs={555} },
  { id=454, kind="cup", cat="dom_cups", name="Azerbaijan Cup", regs={556} },
  { id=458, kind="cup", cat="dom_cups", name="Kupa na Bulgaria", regs={560} },
  { id=459, kind="cup", cat="dom_cups", name="Superkupa na Bulgaria", regs={561} },
  { id=461, kind="cup", cat="dom_cups", name="Kypello Kyprou", regs={563} },
  { id=462, kind="cup", cat="dom_cups", name="Cypriot Super Cup", regs={564} },
  { id=468, kind="cup", cat="dom_cups", name="Suomen Cup", regs={570} },
  { id=474, kind="cup", cat="dom_cups", name="Icelandic Cup", regs={576} },
  { id=475, kind="cup", cat="dom_cups", name="Icelandic Super Cup", regs={577} },
  { id=476, kind="cup", cat="dom_cups", name="FAI Cup", regs={578} },
  { id=477, kind="cup", cat="dom_cups", name="President of Ireland's Cup", regs={579} },
  { id=480, kind="cup", cat="dom_cups", name="Kazakhstan Cup", regs={582} },
  { id=481, kind="cup", cat="dom_cups", name="Kazakhstan Super Cup", regs={583} },
  { id=484, kind="cup", cat="dom_cups", name="Latvian Cup", regs={586} },
  { id=490, kind="cup", cat="dom_cups", name="Moldovan Cup", regs={592} },
  { id=491, kind="cup", cat="dom_cups", name="Moldovan Super Cup", regs={593} },
  { id=495, kind="cup", cat="dom_cups", name="Norwegian Cup", regs={597} },
  { id=496, kind="cup", cat="dom_cups", name="Puchar Polski", regs={598} },
  { id=497, kind="cup", cat="dom_cups", name="Superpuchar Polski", regs={599} },
  { id=498, kind="cup", cat="dom_cups", name="Cupa Rom\\u00e2niei", regs={600} },
  { id=499, kind="cup", cat="dom_cups", name="Supercupa Rom\\u00e2niei", regs={601} },
  { id=502, kind="cup", cat="dom_cups", name="Kup Srbije", regs={604} },
  { id=503, kind="cup", cat="dom_cups", name="Slovnaft Cup", regs={605} },
  { id=504, kind="cup", cat="dom_cups", name="Pokal Slovenije", regs={606} },
  { id=505, kind="cup", cat="dom_cups", name="Svenska Cupen", regs={607} },
  { id=506, kind="cup", cat="dom_cups", name="Schweizer Cup", regs={608} },
  { id=507, kind="cup", cat="dom_cups", name="Ukrainian Cup", regs={609} },
  { id=508, kind="cup", cat="dom_cups", name="Ukrainian Super Cup", regs={610} },
  { id=510, kind="cup", cat="dom_cups", name="Supercopa do Brasil", regs={612} },
  { id=511, kind="cup", cat="dom_cups", name="Supercopa de Chile", regs={613} },
  { id=547, kind="league", cat="uefa_new", name="2. SNL", regs={432} },
  { id=770, kind="cup", cat="dom_cups", name="EFL Cup (Carabao Cup)", regs={712} },
}

local _REG_TO_COMP = {}
for _, c in ipairs(_COMPS) do
    for _, r in ipairs(c.regs) do
        _REG_TO_COMP[r] = c
    end
end

local _K = {
    evs = 596, evm = 13000, trc = 0x690,
    b = {
        { n = "CPY",   g = 21719648, d = "\072\139\005\169\243\036\002\195" },
        { n = "Steam", g = 21742928, d = "\072\139\005\233\124\037\002\195" },
    },
    l = {
        n = { dt = 0x1642A1C, ev = 0xE9FF08,  tm = 0xADF4BC,  nt = 0xD0BCEC,  mt = 2400, mev = 13000, dyn = false },
        c = { dt = 0x19115E4, ev = 0x1F7CF10, tm = 0x193F170, nt = 0x4877320, mt = 2400, mev = 13000, dyn = false },
    },
}

local _S = {
    sd = "", out_dir = "", bs = 0, bd = nil, ly = nil, eb = nil,
    tn = {}, tmb = nil, tml = false, tm_st = 0,
    auto = true, last_ts = 0, last_season = "", last_date = "",
    last_file = "", last_comps = 0, last_played = 0, last_done = 0,
    status = "Ready (in Master League press [8], [Numpad 8] or [F8])",
}

local _MD = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }
local function _sday(m, d)
    if not m or m < 1 or m > 12 then return 0 end
    local doy = (_MD[m] or 0) + (d or 0)
    if m >= 7 then return doy - 181 else return doy + 184 end
end

local function _r16(s, o) local a, b = s:byte(o, o + 1); if not a then return 0 end; return a + b * 256 end
local function _r32(s, o) local a, b, c, d = s:byte(o, o + 3); if not a then return 0 end; return a + b * 256 + c * 65536 + d * 16777216 end
local function _i32(s, o) local v = _r32(s, o); if v >= 2147483648 then v = v - 4294967296 end; return v end
local function _r64(s, o) return _r32(s, o) + _r32(s, o + 4) * 4294967296 end

local function _rm(ad, ln)
    if not _ffi or not ad or ad < 0x10000 then return nil end
    local bf, gt = _ffi.new("uint8_t[?]", ln), _ffi.new("size_t[1]")
    if _ffi.C._wa11_rpm(_ffi.C._wa11_gcp(), _ffi.cast("const void*", ad), bf, ln, gt) == 0 then return nil end
    if tonumber(gt[0]) < ln then return nil end
    return _ffi.string(bf, ln)
end

local function _rp(ad)
    local s = _rm(ad, 8); if not s then return nil end
    local v = _r64(s, 1); if v < 0x10000 or v > 0x7FFFFFFFFFFF then return nil end
    return v
end

local function _mkdir(path)
    if not _ffi or not path or path == "" then return end
    local n = _ffi.C._wa11_mb2wc(65001, 0, path, -1, nil, 0)
    if n > 0 then
        local w = _ffi.new("uint16_t[?]", n)
        _ffi.C._wa11_mb2wc(65001, 0, path, -1, w, n)
        _ffi.C._wa11_mkdirW(w, nil)
    end
    _ffi.C._wa11_mkdirA(path, nil)
end

local function _dt(rw)
    if rw == 4294967295 or rw == 0 then return nil end
    local t = math.floor(rw / 16384)
    if t > 0 and t < 262144 then return t end
    return nil
end

local function _cn(nm)
    if not nm then return "" end
    local s = nm:gsub("%s*%(%s*%u%u%s*%)%s*$", ""):gsub("^%(%s*%u%u%u%s*%)%s*", "")
    return s ~= "" and s or nm
end

local function _tn(id)
    local nm
    if _S.foreign_names then nm = (_S.tn_mem and _S.tn_mem[id]) or _S.tn[id] or _DB[id]
    else nm = _DB[id] or _S.tn[id] end
    if nm and nm ~= "" then return nm end
    return "Club " .. tostring(id)
end

local function _jstr(s)
    if not s then return '""' end
    local out = s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\r', ''):gsub('\n', ' ')
    out = out:gsub('[%z\1-\31]', '')
    return '"' .. out .. '"'
end

local function _jraw(s)
    if not s then return '""' end
    return '"' .. s .. '"'
end

local function _detect_layout()
    if not _S.bd or _S.bs == 0 then return end
    local function ru32(va) local b = _rm(va, 4); return b and _r32(b, 1) or nil end
    local d1, d2 = ru32(_S.bs + 0xAEDE84), ru32(_S.bs + 0xAED7B4)
    local ic = (d1 == 0x19115E4) or (d2 == 0x19115E4)
    if ic then
        _S.ly = _K.l.c
    elseif _S.bd.n == "CPY" and d2 and d2 > 0x1642A1C and d2 < 0x20000000 then
        local c_ev  = ru32(_S.bs + 0xB0BEDE)
        local c_tm  = ru32(_S.bs + 0x8E17D0)
        local c_ntm = ru32(_S.bs + 0xADEFDE)
        local c_mev = ru32(_S.bs + 0xB0BEC7)
        if c_ev and c_tm and c_ntm and c_ev > 0xE9FF08 and c_ev < 0x20000000 then
            local mev = (c_mev and c_mev >= 13000 and c_mev <= 200000) and c_mev or 131000
            _S.ly = { dt = d2, ev = c_ev, tm = c_tm, nt = c_ntm, mt = 8000, mev = mev, dyn = true }
            return
        end
        _S.ly = _K.l.n
    else
        _S.ly = _K.l.n
    end
end

local function _st()
    if not _S.bd or _S.bs == 0 then return nil end
    local si = _S.bs + _S.bd.g
    local ins = _rm(si, 7); if not ins then return nil end
    local ow = _rp(si + 7 + _i32(ins, 4)); if not ow then return nil end
    return _rp(ow + 0x48)
end

local function _read_date(st)
    if not st then return 0, 0, 0 end
    local offs = {}
    if _S.ly and _S.ly.dt then offs[#offs + 1] = _S.ly.dt end
    offs[#offs + 1] = 0x19115E4
    offs[#offs + 1] = 0x1642A1C
    for _, o in ipairs(offs) do
        local db = _rm(st + o + 8, 4)
        if db then
            local y, m, d = _r16(db, 1), db:byte(3), db:byte(4)
            if y >= 2018 and y <= 2099 and m >= 1 and m <= 12 and d >= 1 and d <= 31 then
                return y, m, d
            end
        end
    end
    return 0, 0, 0
end

local function _probe_eb(addr)
    if not addr or addr < 0x100000 then return 0 end
    local spots = { 1, 100, 1000, 5000, 15000, 35000, 65000, 95000 }
    local best = 0
    for _, base_i in ipairs(spots) do
        local buf = _rm(addr + base_i * _K.evs, 16 * _K.evs)
        if buf then
            local h32, h16 = 0, 0
            for k = 0, 15 do
                local idx = base_i + k
                local of = k * _K.evs + 1
                if _r32(buf, of) == idx then h32 = h32 + 1 end
                if idx < 65536 and _r16(buf, of) == idx then h16 = h16 + 1 end
            end
            if h32 >= 4 and (h32 + 100) > best then best = h32 + 100 end
            if h16 >= 4 and h16 > best then best = h16 end
            if best >= 108 then return best end
        end
    end
    return best
end

local function _deb(st)
    local cands = {}
    if _S.eb and _S.eb > 0x100000 then cands[#cands + 1] = _S.eb end
    if st and _S.ly and _S.ly.ev then
        cands[#cands + 1] = st + _S.ly.ev
        local ptr = _rp(st + _S.ly.ev)
        if ptr then cands[#cands + 1] = ptr end
    end
    if st then
        cands[#cands + 1] = st + 0x1F7CF10
        cands[#cands + 1] = st + 0xE9FF08
    end
    local best_addr, best_sc = nil, 0
    for _, a in ipairs(cands) do
        local sc = _probe_eb(a)
        if sc > best_sc then best_addr, best_sc = a, sc end
    end
    if best_addr then _S.eb = best_addr; return best_addr end
    if st and _S.ly then _S.eb = st + _S.ly.ev; return _S.eb end
    return _S.eb
end

local function _valid_tname(nm)
    return nm and #nm >= 3 and #nm <= 68 and not nm:find("[%c]") and nm:match("[%a%d]") ~= nil
end

local function _probe_tm(addr)
    if not addr or addr < 0x100000 then return 0 end
    local hits = 0
    for _, bi in ipairs({ 0, 20, 80 }) do
        local ck = _rm(addr + bi * _K.trc, 10 * _K.trc)
        if ck then
            for i = 0, 9 do
                local bo = i * _K.trc + 1
                local ri = _r32(ck, bo + 8)
                if ri > 0 and ri ~= 4294967295 then
                    local nm = ck:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
                    if _valid_tname(nm) then hits = hits + 1 end
                end
            end
        end
    end
    return hits
end

local function _lrt(st)
    if not st or not _S.ly then return end
    if _S.tml and _S.tm_st == st then return end
    local cands = {}
    if _S.tmb and _S.tmb > 0x100000 then cands[#cands + 1] = _S.tmb end
    if _S.ly.tm then
        cands[#cands + 1] = st + _S.ly.tm
        local ptr = _rp(st + _S.ly.tm)
        if ptr then cands[#cands + 1] = ptr end
    end
    cands[#cands + 1] = st + 0x193F170
    cands[#cands + 1] = st + 0xADF4BC
    local tmb, best_h = nil, 0
    for _, a in ipairs(cands) do
        local h = _probe_tm(a)
        if h > best_h then tmb, best_h = a, h end
    end
    if not tmb or best_h < 4 then return end
    _S.tmb = tmb
    local plain_c, shift_c = 0, 0
    local sample = _rm(tmb, 80 * _K.trc)
    if sample then
        for i = 0, math.floor(#sample / _K.trc) - 1 do
            local bo = i * _K.trc + 1
            local ri = _r32(sample, bo + 8)
            local nm = sample:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
            if ri > 0 and ri ~= 4294967295 and _valid_tname(nm) then
                if ri >= 262144 then shift_c = shift_c + 1 else plain_c = plain_c + 1 end
            end
        end
    end
    local is_shifted = (shift_c > plain_c)
    local nb = _S.ly.nt and _rm(st + _S.ly.nt, 4) or nil
    local nt = nb and _r32(nb, 1) or 0
    local mx = (nt >= 500 and nt <= 16000) and nt or math.max(_S.ly.mt or 2400, 8000)
    local empty_chunks, seen_any = 0, false
    for si = 0, mx - 1, 300 do
        local ck = _rm(tmb + si * _K.trc, math.min(300, mx - si) * _K.trc)
        if not ck then break end
        local got_in = 0
        for i = 0, math.floor(#ck / _K.trc) - 1 do
            local bo = i * _K.trc + 1
            local ri = _r32(ck, bo + 8)
            if ri > 0 and ri ~= 4294967295 then
                local id = is_shifted and _dt(ri) or ((ri < 262144) and ri or _dt(ri))
                if id and id > 0 and id < 262144 then
                    local nm = ck:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
                    if nm and #nm >= 2 and not nm:find("[%c]") then
                        got_in = got_in + 1
                        _S.tn_mem = _S.tn_mem or {}
                        _S.tn_mem[id] = _cn(nm)
                        if not _DB[id] then _S.tn[id] = _cn(nm) end
                    end
                end
            end
        end
        if got_in > 0 then seen_any = true; empty_chunks = 0
        elseif seen_any then
            empty_chunks = empty_chunks + 1
            if empty_chunks >= 3 then break end
        end
    end
    if seen_any then _S.tml = true; _S.tm_st = st end
    -- built-in club names vs the names the game itself holds: a different world has different names for the same ids
    local function nrm(x) return (x:lower():gsub("[^%w]", "")) end
    local cmp, bad = 0, 0
    for id, mn in pairs(_S.tn_mem or {}) do
        local sn = _DB[id]
        if sn then
            local a, b = nrm(sn), nrm(mn)
            if a ~= "" and b ~= "" then
                cmp = cmp + 1
                if a ~= b and not a:find(b, 1, true) and not b:find(a, 1, true) then bad = bad + 1 end
            end
        end
    end
    local fo = (cmp >= 40 and bad * 100 > cmp * 30)
    if fo ~= (_S.foreign_names or false) or _S.nm_logged ~= true then
        _S.nm_logged = true
        log(string.format("[EC27 archive] club-name check: compared=%d different=%d -> %s", cmp, bad, fo and "using the game's own names" or "built-in names OK"))
    end
    _S.foreign_names = fo
end

local function _lfn()
    local ini = io.open(_S.sd .. "sider.ini", "r")
    if ini then
        local seen = {}
        for ln in ini:lines() do
            local rt = ln:match('^%s*cpk%.root%s*=%s*"([^"]+)"')
            if rt then
                rt = rt:gsub("/", "\\"):gsub("^%.\\", _S.sd)
                if not rt:match("^%a:\\") and not rt:match("^\\\\") then rt = _S.sd .. rt end
                if rt:sub(-1) ~= "\\" then rt = rt .. "\\" end
                local k = rt:lower()
                if not seen[k] then
                    seen[k] = true
                    local f = io.open(rt .. "common\\etc\\pesdb\\Team.bin", "rb")
                    if f then
                        local data = f:read("*a"); f:close()
                        local rec = 0x5FC
                        if data and #data >= rec and data:sub(4, 8) ~= "WESYS" then
                            for i = 0, math.floor(#data / rec) - 1 do
                                local of = i * rec + 1
                                local id = _r32(data, of + 0x08)
                                if id > 0 and id < 262144 and not _DB[id] and not _S.tn[id] then
                                    local nm = data:sub(of + 0x170, of + 0x170 + 63):match("^([^%z]+)")
                                    if nm and #nm >= 2 and not nm:find("[%c]") then _S.tn[id] = _cn(nm) end
                                end
                            end
                        end
                    end
                end
            end
        end
        ini:close()
    end
    for _, mp in ipairs({ _S.sd .. "content\\kit-server\\map.txt", _S.sd .. "content\\kits\\map.txt" }) do
        local f = io.open(mp, "r")
        if f then
            for ln in f:lines() do
                local ids, rn = ln:match('^%s*(%d+)%s*,%s*"?([^"\r\n]+)"?')
                if ids and rn then
                    local id = tonumber(ids)
                    if id and id > 0 and not _DB[id] and not _S.tn[id] then
                        local nm = (rn:match("[^\\/]+$") or rn):gsub("^%s+", ""):gsub("%s+$", "")
                        if nm ~= "" then _S.tn[id] = _cn(nm) end
                    end
                end
            end
            f:close()
        end
    end
end

local function _ensure_row(tb, id)
    local r = tb[id]
    if not r then
        r = { id = id, p = 0, w = 0, d = 0, l = 0, gf = 0, ga = 0, pts = 0 }
        tb[id] = r
    end
    return r
end

local function _add_res(tb, h, a, gh, ga)
    local rh, ra = _ensure_row(tb, h), _ensure_row(tb, a)
    rh.p = rh.p + 1; ra.p = ra.p + 1
    rh.gf = rh.gf + gh; rh.ga = rh.ga + ga
    ra.gf = ra.gf + ga; ra.ga = ra.ga + gh
    if gh > ga then rh.pts = rh.pts + 3; rh.w = rh.w + 1; ra.l = ra.l + 1
    elseif gh < ga then ra.pts = ra.pts + 3; ra.w = ra.w + 1; rh.l = rh.l + 1
    else rh.pts = rh.pts + 1; ra.pts = ra.pts + 1; rh.d = rh.d + 1; ra.d = ra.d + 1 end
end

local function _sort_table(tb)
    local ls = {}
    for _, r in pairs(tb) do
        r.gd = r.gf - r.ga
        ls[#ls + 1] = r
    end
    table.sort(ls, function(a, b)
        if a.pts ~= b.pts then return a.pts > b.pts end
        if a.gd ~= b.gd then return a.gd > b.gd end
        if a.gf ~= b.gf then return a.gf > b.gf end
        if a.w ~= b.w then return a.w > b.w end
        return a.id < b.id
    end)
    return ls
end

local function _season_info(y, m)
    local sy = (m >= 7) and y or (y - 1)
    local label = string.format("%d/%02d", sy, (sy + 1) % 100)
    local fname = string.format("season_%d_%02d.json", sy, (sy + 1) % 100)
    local mname = string.format("matches_%d_%02d.json", sy, (sy + 1) % 100)
    return label, fname, mname, sy
end

local function _fmt_date(sy, m, d)
    local yr = (m >= 7) and sy or (sy + 1)
    return string.format("%04d-%02d-%02d", yr, m or 1, d or 1)
end

local function _write_file(dir, fname, content)
    _mkdir(_S.sd .. "content")
    _mkdir(dir)
    local p1 = dir .. "\\" .. fname
    local f = io.open(p1, "wb")
    if f then
        f:write(content)
        f:close()
        return p1
    end
    local p2 = _S.sd .. fname
    local f2 = io.open(p2, "wb")
    if f2 then
        f2:write(content)
        f2:close()
        return p2
    end
    return nil
end

--------------------------------------------------------------------------------
-- EC27 ARCHIVE CORE (added by the EC27 Suite around the original scanner)
--   * career gate : every Master League career gets its own folder (careers\cN\)
--   * sealing     : a finished season is never rewritten ("the past stays in the past")
--   * guard       : an older save (earlier game date) never overwrites newer data
--   * scheduler   : scans on every game-date change (also while simulating in the menus)
--   * index       : careers\careers.dat (engine state) + careers\index.json (for the Hub / Studio)
-- Sider's Lua has no pcall/setmetatable/select -> plain code only.
--------------------------------------------------------------------------------
local _REGF = ""      -- careers.dat path (set in init)
local _REG = nil      -- registry: { careers = { id -> career }, order = { ids }, active = id, n = counter }

local function _dkey(y, m, d) return y * 10000 + m * 100 + d end
local function _dkey_str(dk)
    if not dk or dk <= 0 then return "" end
    return string.format("%04d-%02d-%02d", math.floor(dk / 10000), math.floor(dk / 100) % 100, dk % 100)
end
local function _lbl(sy) return string.format("%d/%02d", sy, (sy + 1) % 100) end
local function _prev_lbl(sy) return string.format("%d/%02d", sy - 1, sy % 100) end

local function _reg_load()
    if _REG then return _REG end
    _REG = { careers = {}, order = {}, active = nil, n = 0 }
    local f = (_REGF ~= "") and io.open(_REGF, "rb") or nil
    if f then
        local txt = f:read("*a") or ""
        f:close()
        for line in txt:gmatch("[^\r\n]+") do
            local t = {}
            for v in (line .. "|"):gmatch("([^|]*)|") do t[#t + 1] = v end
            if t[1] == "C" and t[2] and t[2] ~= "" then
                local c = { id = t[2], created = tonumber(t[3]) or 0, since = tonumber(t[4]) or 0,
                            last_season = t[5] or "", last_dkey = tonumber(t[6]) or 0, last_scan = tonumber(t[7]) or 0,
                            amb = (t[8] == "1"), seasons = {}, sorder = {} }
                _REG.careers[c.id] = c
                _REG.order[#_REG.order + 1] = c.id
                local n = tonumber(c.id:sub(2)) or 0
                if n > _REG.n then _REG.n = n end
            elseif t[1] == "S" and t[2] and _REG.careers[t[2]] and t[3] then
                local c = _REG.careers[t[2]]
                c.seasons[t[3]] = { fp = t[4] or "", first = tonumber(t[5]) or 0, last = tonumber(t[6]) or 0,
                                    sealed = (t[7] == "1"), complete = (t[8] == "1"),
                                    played = tonumber(t[9]) or 0, comps = tonumber(t[10]) or 0, sy = tonumber(t[11]) or 0 }
                c.sorder[#c.sorder + 1] = t[3]
            elseif t[1] == "A" and t[2] then
                _REG.active = t[2]
            end
        end
    end
    return _REG
end

local function _reg_save()
    local R = _REG
    if not R or _REGF == "" then return false end
    local o = {}
    for _, id in ipairs(R.order) do
        local c = R.careers[id]
        o[#o + 1] = table.concat({ "C", c.id, c.created, c.since, c.last_season, c.last_dkey, c.last_scan, c.amb and "1" or "0" }, "|")
        for _, lb in ipairs(c.sorder) do
            local s = c.seasons[lb]
            o[#o + 1] = table.concat({ "S", c.id, lb, s.fp, s.first, s.last, s.sealed and "1" or "0", s.complete and "1" or "0",
                                       s.played, s.comps, s.sy }, "|")
        end
    end
    if R.active then o[#o + 1] = "A|" .. R.active end
    -- keep the previous registry as a backup before replacing it
    local old = io.open(_REGF, "rb")
    if old then
        local t = old:read("*a")
        old:close()
        local b = io.open(_REGF .. ".bak", "wb")
        if b then b:write(t or ""); b:close() end
    end
    local f = io.open(_REGF, "wb")
    if not f then return false end
    f:write(table.concat(o, "\n"), "\n")
    f:close()
    return true
end

-- fingerprint of a career's season (v2): the results of the first two match days already in the past, taken
-- ONLY from the big European leagues that run for the whole season (August to May). Leagues that follow the
-- calendar year (Americas, Asia, Nordics ...) are cleared and restarted by the game at New Year, which used to
-- change the old all-competitions fingerprint in the middle of a season. "q" marks the v3 format (order-independent).
-- Different Master League careers play out differently, so the fingerprint tells them apart; a reload of
-- the same career gives the same fingerprint. nil = not enough matches played yet.
local _ANCHOR = nil
local function _is_anchor(cid)
    if not _ANCHOR then
        _ANCHOR = {}
        if _COMPS then
            for _, c in ipairs(_COMPS) do
                if c.kind == "league" and c.cat == "uefa_fl27" then _ANCHOR[c.id] = true end
            end
        end
    end
    return _ANCHOR[cid] == true
end

local function _fingerprint(played, today_sd)
    -- v3 ("d"): order-independent. The order of matches inside one day differs between the menu and a match
    -- (the game re-indexes its event table), so every match is hashed on its own and the hashes are summed.
    local h, n, nd, lastsd = 0, 0, 0, -1
    for i = 1, #played do
        local p = played[i]
        if p.sd >= today_sd then break end
        if _is_anchor(p.cid) then
            if p.sd ~= lastsd then
                nd = nd + 1
                lastsd = p.sd
                if nd > 2 then break end
            end
            local x = (p.cid * 1000003 + p.h * 10007 + p.a * 101 + p.gh * 13 + p.ga) % 4294967291
            x = (x * 40503 + 12345) % 4294967291
            h = (h + x) % 4294967291
            n = n + 1
        end
    end
    if n < 6 then return nil end
    return string.format("q%08x", h)
end

-- returns career (accepted) or nil, code, career
local function _gate(sy, y, m, d, played, nplayed, ncomps)
    local R = _reg_load()
    local lbl = _lbl(sy)
    local dk = _dkey(y, m, d)
    local sd_today = _sday(m, d)
    local fp = _fingerprint(played, sd_today)
    if not fp then return nil, "wait_fp" end

    local cur = nil
    for _, id in ipairs(R.order) do
        local s = R.careers[id].seasons[lbl]
        if s and s.fp == fp then cur = R.careers[id]; break end
    end
    local amb = false
    if not cur then
        -- a career registered with an older (v1/v2) fingerprint continues here: upgrade its fingerprint
        local leg = {}
        for _, id in ipairs(R.order) do
            local c = R.careers[id]
            local s0 = c.seasons[lbl]
            if s0 and s0.fp:sub(1, 1) ~= "q" and not s0.sealed and dk >= (s0.last or 0) then leg[#leg + 1] = c end
        end
        if #leg >= 1 then
            table.sort(leg, function(a, b) return a.last_scan > b.last_scan end)
            cur = leg[1]
            cur.seasons[lbl].fp = fp
            amb = (#leg > 1)
        end
    end
    if not cur then
        -- a new season of a known career: the career that finished the previous season
        local pl = _prev_lbl(sy)
        local cand = {}
        for _, id in ipairs(R.order) do
            local c = R.careers[id]
            if c.seasons[pl] and not c.seasons[lbl] and dk >= (c.seasons[pl].last or 0) then cand[#cand + 1] = c end
        end
        if #cand >= 1 then
            table.sort(cand, function(a, b) return a.last_scan > b.last_scan end)
            cur = cand[1]
            amb = (#cand > 1)
        end
    end
    local now = os.time()
    if not cur then
        R.n = R.n + 1
        local id = "c" .. tostring(R.n)
        cur = { id = id, created = now, since = dk, last_season = lbl, last_dkey = dk, last_scan = now,
                amb = false, seasons = {}, sorder = {} }
        R.careers[id] = cur
        R.order[#R.order + 1] = id
    end
    local s = cur.seasons[lbl]
    if s then
        if s.sealed then return nil, "sealed", cur end
        if dk < s.last then return nil, "older", cur end
    else
        for _, lb in ipairs(cur.sorder) do cur.seasons[lb].sealed = true end   -- the past stays in the past
        s = { fp = fp, first = dk, last = dk, sealed = false, complete = false, played = 0, comps = 0, sy = sy }
        cur.seasons[lbl] = s
        cur.sorder[#cur.sorder + 1] = lbl
    end
    s.last = dk
    s.played = nplayed
    s.comps = ncomps
    if sd_today >= 355 then s.complete = true end      -- 20 June or later: the season is over
    if amb then cur.amb = true end
    cur.last_season = lbl
    cur.last_dkey = dk
    cur.last_scan = now
    R.active = cur.id
    return cur
end

local function _career_dir(id)
    _mkdir(_S.sd .. "content")
    _mkdir(_S.out_dir)
    _mkdir(_S.out_dir .. "\\careers")
    local d = _S.out_dir .. "\\careers\\" .. id
    _mkdir(d)
    return d
end


-- ---------------------------------------------------------------- the player's own matches (mine.dat)
-- One line per match: date|homeId|awayId|played(1/0)|frames|seconds. "played" = really played, 0 = simulated.
local function _mine_path(id) return _S.out_dir .. "\\careers\\" .. id .. "\\mine.dat" end

local function _mine_load(id)
    _S.mine = _S.mine or {}
    if _S.mine[id] then return _S.mine[id] end
    local L = { rec = {}, key = {} }
    local f = io.open(_mine_path(id), "rb")
    if f then
        local txt = f:read("*a") or ""
        f:close()
        for line in txt:gmatch("[^\r\n]+") do
            local d, h, a, p, fr, sc = line:match("^(%d%d%d%d%-%d%d%-%d%d)|(%d+)|(%d+)|([01])|(%d+)|(%d+)$")
            if d then
                local r = { d = d, h = tonumber(h), a = tonumber(a), p = tonumber(p), fr = tonumber(fr), sc = tonumber(sc) }
                L.rec[#L.rec + 1] = r
                L.key[d .. "|" .. h .. "|" .. a] = r
            end
        end
    end
    _S.mine[id] = L
    return L
end

local function _mine_flush(id)
    local pend = _S.mine_pending
    if not pend or #pend == 0 then return end
    local L = _mine_load(id)
    for _, r in ipairs(pend) do
        local k = r.d .. "|" .. r.h .. "|" .. r.a
        local old = L.key[k]
        if old then
            old.p, old.fr, old.sc = r.p, r.fr, r.sc          -- the same match again (reloaded save): newest wins
        else
            L.rec[#L.rec + 1] = r
            L.key[k] = r
        end
    end
    _S.mine_pending = {}
    local o = {}
    for _, r in ipairs(L.rec) do
        o[#o + 1] = string.format("%s|%d|%d|%d|%d|%d", r.d, r.h, r.a, r.p, r.fr or 0, r.sc or 0)
    end
    local f = io.open(_mine_path(id), "wb")
    if f then f:write(table.concat(o, "\n"), "\n"); f:close() end
end

local function _mine_json(id)
    local L = _mine_load(id)
    local t = {}
    for _, r in ipairs(L.rec) do t[#t + 1] = string.format('[%s,%d,%d,%d]', _jstr(r.d), r.h, r.a, r.p) end
    return '"mine":[' .. table.concat(t, ",") .. '],'
end

local function _write_index()
    local R = _REG
    if not R then return end
    local o = { '{"version":1,"engine":"EC27 Archive","active":' .. _jstr(R.active or "") .. ',"careers":[' }
    for i, id in ipairs(R.order) do
        local c = R.careers[id]
        if i > 1 then o[#o + 1] = "," end
        o[#o + 1] = string.format('{"id":%s,"tracking_since":%s,"last_season":%s,"last_game_date":%s,"ambiguous":%s,"seasons":[',
            _jstr(c.id), _jstr(_dkey_str(c.since)), _jstr(c.last_season), _jstr(_dkey_str(c.last_dkey)), c.amb and "true" or "false")
        for j, lb in ipairs(c.sorder) do
            local s = c.seasons[lb]
            if j > 1 then o[#o + 1] = "," end
            local tag = string.format("%d_%02d", s.sy, (s.sy + 1) % 100)
            o[#o + 1] = string.format('{"label":%s,"first":%s,"last":%s,"sealed":%s,"complete":%s,"played":%d,"comps":%d,"season_file":%s,"matches_file":%s}',
                _jstr(lb), _jstr(_dkey_str(s.first)), _jstr(_dkey_str(s.last)), s.sealed and "true" or "false",
                s.complete and "true" or "false", s.played, s.comps, _jstr("season_" .. tag .. ".json"), _jstr("matches_" .. tag .. ".json"))
        end
        o[#o + 1] = "]}"
    end
    o[#o + 1] = "]}"
    local f = io.open(_S.out_dir .. "\\careers\\index.json", "wb")
    if f then f:write(table.concat(o)); f:close() end
end

local function _in_late_season(m, d)
    local sd = _sday(m, d)
    return sd >= 330 or sd <= 8        -- from 1 June to 8 July: scan every date change
end


local function _scan_and_save(manual)
    local now = os.time()
    if not manual and (now - _S.last_ts) < (_S.min_gap or 15) then return end
    if not _S.ly or not _S.ly.dyn then _detect_layout() end
    local st = _st()
    if not st then
        _S.code = "no_ml"; if manual then _S.status = "Master League memory not active yet (load a ML save first)" end
        return
    end
    local y, m, d = _read_date(st)
    if y == 0 then
        _S.code = "no_date"; if manual then _S.status = "ML date unavailable (enter Master League menu first)" end
        return
    end
    local eb = _deb(st)
    if not eb then
        _S.code = "no_events"; if manual then _S.status = "Event table not found in RAM" end
        return
    end
    _lrt(st)

    local season_lbl, fname, mname, sy = _season_info(y, m)
    local max_ev = (_S.ly and _S.ly.mev) or _K.evm
    local buckets = {}
    local all_played = {}
    local seen_clubs = {}
    local seen_comps = {}
    local total_valid, empty_chunks, ei_off = 0, 0, 0
    local n_ri, n_map, unk = 0, 0, {}

    while ei_off < max_ev do
        local take = math.min(2048, max_ev - ei_off)
        local ch = _rm(eb + ei_off * _K.evs, take * _K.evs)
        if not ch and take > 256 then
            take = 256
            ch = _rm(eb + ei_off * _K.evs, take * _K.evs)
        end
        if not ch then break end
        local valid_in = 0
        for k = 0, take - 1 do
            local ei = ei_off + k
            local of = k * _K.evs + 1
            local id_chk = (ei >= 65536) and _r32(ch, of) or _r16(ch, of)
            if id_chk == ei then
                valid_in = valid_in + 1
                local pk = _r32(ch, of + 4)
                local ri = pk % 65536
                if ri > 0 then
                    local comp = _REG_TO_COMP[ri] or _REG_TO_COMP[ri % 1024]
                    n_ri = n_ri + 1
                    if comp then n_map = n_map + 1 else unk[ri] = (unk[ri] or 0) + 1 end
                    if comp then
                        local h, a = _dt(_r32(ch, of + 20)), _dt(_r32(ch, of + 24))
                        if h and a then
                            local pl = (math.floor(pk / 1073741824) % 2) == 1
                            local mes, dia = ch:byte(of + 10) or 0, ch:byte(of + 11) or 0
                            local gh, ga = ch:byte(of + 28) or 0, ch:byte(of + 31) or 0
                            local bk = buckets[comp.id]
                            if not bk then
                                bk = { comp = comp, total = 0, played = 0, tb = {}, by_rid = {}, matches = {} }
                                buckets[comp.id] = bk
                            end
                            bk.total = bk.total + 1
                            if comp.kind == "league" then
                                _ensure_row(bk.tb, h)
                                _ensure_row(bk.tb, a)
                            end
                            if pl and gh < 50 and ga < 50 then
                                bk.played = bk.played + 1
                                seen_clubs[h] = true
                                seen_clubs[a] = true
                                seen_comps[comp.id] = comp
                                all_played[#all_played + 1] = {
                                    cid = comp.id, sd = _sday(mes, dia), eid = ei,
                                    m = mes, d = dia, h = h, a = a, gh = gh, ga = ga
                                }
                                if comp.kind == "league" then
                                    _add_res(bk.tb, h, a, gh, ga)
                                else
                                    local rtb = bk.by_rid[ri]
                                    if not rtb then rtb = { tb = {}, cnt = 0 }; bk.by_rid[ri] = rtb end
                                    rtb.cnt = rtb.cnt + 1
                                    _add_res(rtb.tb, h, a, gh, ga)
                                    bk.matches[#bk.matches + 1] = {
                                        eid = ei, rid = ri, m = mes, d = dia, sd = _sday(mes, dia),
                                        h = h, a = a, gh = gh, ga = ga
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end
        total_valid = total_valid + valid_in
        ei_off = ei_off + take
        if total_valid > 0 then
            if valid_in == 0 then
                empty_chunks = empty_chunks + 1
                if ei_off >= _K.evm and empty_chunks >= 6 then break end
            else
                empty_chunks = 0
            end
        end
    end

    _S.n_ri, _S.n_map = n_ri, n_map
    if not _S.world_logged then
        _S.world_logged = true
        local lst = {}
        for r, c in pairs(unk) do lst[#lst + 1] = { r = r, c = c } end
        table.sort(lst, function(a, b) return a.c > b.c end)
        local t = {}
        for i = 1, math.min(6, #lst) do t[#t + 1] = lst[i].r .. "x" .. lst[i].c end
        log(string.format("[EC27 archive] world check: events with a competition=%d recognised=%d | top unknown regions: %s", n_ri, n_map, table.concat(t, " ")))
    end
    if n_ri >= 300 and n_map * 10 < n_ri then
        _S.code = "foreign"
        _S.status = "Not saved (unrecognised world)"
        return
    end

    local gdate_str = string.format("%04d-%02d-%02d", y, m, d)
    local saved_str = os.date("%Y-%m-%d %H:%M:%S")
    local parts = {}
    parts[#parts + 1] = '{'
    parts[#parts + 1] = '"season":' .. _jstr(season_lbl) .. ','
    parts[#parts + 1] = '"game_date":' .. _jstr(gdate_str) .. ','
    parts[#parts + 1] = '"saved_at":' .. _jstr(saved_str) .. ','
    parts[#parts + 1] = '"competitions":['

    local c_count, p_sum, done_cnt = 0, 0, 0
    local first_c = true
    for _, comp in ipairs(_COMPS) do
        local bk = buckets[comp.id]
        if bk and bk.total > 0 then
            c_count = c_count + 1
            p_sum = p_sum + bk.played
            local done = (bk.played >= bk.total)
            if done then done_cnt = done_cnt + 1 end
            local status = done and "completed" or "in_progress"
            local champ, runner, final_score, final_date, needs_rev = "", "", "", "", false
            local tbl_list = nil
            local recent = nil

            if comp.kind == "league" then
                tbl_list = _sort_table(bk.tb)
                if bk.played > 0 and #tbl_list >= 1 then
                    champ = _tn(tbl_list[1].id)
                    if #tbl_list >= 2 then runner = _tn(tbl_list[2].id) end
                end
            else
                local best_rtb, best_cnt = nil, 0
                for _, rtb in pairs(bk.by_rid) do
                    local tc = 0; for _ in pairs(rtb.tb) do tc = tc + 1 end
                    if tc >= 16 and rtb.cnt >= 24 and rtb.cnt > best_cnt then
                        best_rtb, best_cnt = rtb, rtb.cnt
                    end
                end
                if best_rtb then tbl_list = _sort_table(best_rtb.tb) end

                if #bk.matches > 0 then
                    table.sort(bk.matches, function(x, y2)
                        if x.sd ~= y2.sd then return x.sd < y2.sd end
                        return x.eid < y2.eid
                    end)
                    local fm = bk.matches[#bk.matches]
                    if done or (bk.total == 1 and bk.played == 1) then
                        final_score = string.format("%d - %d", fm.gh, fm.ga)
                        final_date = _fmt_date(sy, fm.m, fm.d)
                        if fm.gh > fm.ga then
                            champ, runner = _tn(fm.h), _tn(fm.a)
                        elseif fm.ga > fm.gh then
                            champ, runner = _tn(fm.a), _tn(fm.h)
                        else
                            champ = _tn(fm.h) .. " / " .. _tn(fm.a) .. " (Penalties)"
                            runner = ""
                            needs_rev = true
                        end
                    end
                    recent = {}
                    local rstart = math.max(1, #bk.matches - 15)
                    for i = #bk.matches, rstart, -1 do
                        recent[#recent + 1] = bk.matches[i]
                    end
                end
            end

            if not first_c then parts[#parts + 1] = ',' end
            first_c = false
            local cp = {}
            cp[#cp + 1] = '{'
            cp[#cp + 1] = '"cid":' .. tostring(comp.id) .. ','
            cp[#cp + 1] = '"name":' .. _jraw(comp.name) .. ','
            cp[#cp + 1] = '"kind":' .. _jstr(comp.kind) .. ','
            cp[#cp + 1] = '"cat":' .. _jstr(comp.cat) .. ','
            cp[#cp + 1] = '"status":' .. _jstr(status) .. ','
            cp[#cp + 1] = '"total_matches":' .. tostring(bk.total) .. ','
            cp[#cp + 1] = '"played_matches":' .. tostring(bk.played) .. ','
            cp[#cp + 1] = '"champion":' .. _jstr(champ) .. ','
            cp[#cp + 1] = '"runner_up":' .. _jstr(runner) .. ','
            cp[#cp + 1] = '"final_score":' .. _jstr(final_score) .. ','
            cp[#cp + 1] = '"final_date":' .. _jstr(final_date) .. ','
            cp[#cp + 1] = '"needs_review":' .. (needs_rev and "true" or "false") .. ','

            cp[#cp + 1] = '"table":['
            if tbl_list then
                for i, r in ipairs(tbl_list) do
                    if i > 1 then cp[#cp + 1] = ',' end
                    cp[#cp + 1] = string.format('{"rank":%d,"id":%d,"club":%s,"p":%d,"w":%d,"d":%d,"l":%d,"gf":%d,"ga":%d,"gd":%d,"pts":%d}',
                        i, r.id, _jstr(_tn(r.id)), r.p, r.w, r.d, r.l, r.gf, r.ga, r.gd, r.pts)
                end
            end
            cp[#cp + 1] = '],'

            cp[#cp + 1] = '"matches":['
            if recent then
                for i, rm in ipairs(recent) do
                    if i > 1 then cp[#cp + 1] = ',' end
                    cp[#cp + 1] = string.format('{"date":%s,"home":%s,"away":%s,"hg":%d,"ag":%d}',
                        _jstr(_fmt_date(sy, rm.m, rm.d)), _jstr(_tn(rm.h)), _jstr(_tn(rm.a)), rm.gh, rm.ga)
                end
            end
            cp[#cp + 1] = ']}'
            parts[#parts + 1] = table.concat(cp)
        end
    end
    parts[#parts + 1] = ']}'

    table.sort(all_played, function(x, y2)
        if x.sd ~= y2.sd then return x.sd < y2.sd end
        return x.eid < y2.eid
    end)
    local gcur, gcode = _gate(sy, y, m, d, all_played, p_sum, c_count)
    if not gcur then
        _S.code = gcode
        _S.status = "Not saved (" .. tostring(gcode) .. ")"
        return
    end
    _career_dir(gcur.id)
    _mine_flush(gcur.id)
    local mtag = _mine_json(gcur.id)
    local gse = gcur.seasons[season_lbl]
    local gtag = '"career":' .. _jstr(gcur.id) .. ',"complete":' .. ((gse and gse.complete) and "true" or "false") .. ','
    parts[2] = parts[2] .. gtag
    local mp = {}
    mp[#mp + 1] = '{"season":' .. _jstr(season_lbl) .. ',"game_date":' .. _jstr(gdate_str) .. ',"saved_at":' .. _jstr(saved_str) .. ',"clubs":{'
    local first_cl = true
    for cid_k in pairs(seen_clubs) do
        if not first_cl then mp[#mp + 1] = ',' end
        first_cl = false
        mp[#mp + 1] = '"' .. tostring(cid_k) .. '":' .. _jstr(_tn(cid_k))
    end
    mp[#mp + 1] = '},"comps":{'
    local first_cm = true
    for cm_id, cm_obj in pairs(seen_comps) do
        if not first_cm then mp[#mp + 1] = ',' end
        first_cm = false
        mp[#mp + 1] = '"' .. tostring(cm_id) .. '":{"name":' .. _jraw(cm_obj.name) .. ',"kind":' .. _jstr(cm_obj.kind) .. ',"cat":' .. _jstr(cm_obj.cat) .. '}'
    end
    mp[#mp + 1] = '},"matches":['
    for i, pm in ipairs(all_played) do
        if i > 1 then mp[#mp + 1] = ',' end
        mp[#mp + 1] = string.format('[%d,"%s",%d,%d,%d,%d]',
            pm.cid, _fmt_date(sy, pm.m, pm.d), pm.h, pm.a, pm.gh, pm.ga)
    end
    mp[#mp + 1] = ']}'

    mp[1] = (mp[1]:gsub('"clubs":{$', gtag .. mtag .. '"clubs":{'))
    local sjson, mjson = table.concat(parts), table.concat(mp)
    local saved_season = _write_file(_S.out_dir, fname, sjson)
    local saved_matches = _write_file(_S.out_dir, mname, mjson)
    local cdir = _career_dir(gcur.id)
    if cdir then
        _write_file(cdir, fname, sjson)
        _write_file(cdir, mname, mjson)
    end
    if saved_season then
        _reg_save()
        _write_index()
    end

    if saved_season then
        _S.last_ts = now
        _S.last_season = season_lbl
        _S.last_date = string.format("%02d.%02d.%04d", d, m, y)
        _S.last_file = saved_season
        _S.last_comps = c_count
        _S.last_played = p_sum
        _S.last_done = done_cnt
        _S.status = string.format("OK! Saved %s + %s (%d comps, %d played matches)", fname, saved_matches and mname or "NO-MATCHES", c_count, p_sum)
        _S.code = "ok"
        _S.scan_dk = y * 10000 + m * 100 + d
        log(string.format("[fl27_world_archive] %s -> %s", _S.status, saved_season))
    else
        _S.status = "ERROR: Cannot write to " .. _S.out_dir .. " or " .. _S.sd
        _S.code = "err_write"
        log("[fl27_world_archive] " .. _S.status)
    end
end


local function _diag(reason)
    if _S.dlast ~= reason and (_S.dcount or 0) < 40 then
        _S.dlast = reason
        _S.dcount = (_S.dcount or 0) + 1
        log("[EC27 archive] timer: " .. reason)
    end
end

-- Which two teams are about to play (the match the player starts, plays or simulates)
function _m.set_teams(ctx, home, away)
    _S.mteams = { tonumber(home), tonumber(away) }
end

function _m.after_set_conditions(ctx)
    _S.in_match = true
    _S.in_match_t = os.time()
    _S.mstart = os.time()
    _S.mframes = 0
    _S.mdate = ""
    local sty = _st()
    if sty then
        local yy, mm, dd = _read_date(sty)
        if yy > 0 then _S.mdate = _dkey_str(_dkey(yy, mm, dd)) end
    end
    _S.min_gap = 15
    if _S.auto then _scan_and_save(false) end
end

-- A match the player really played shows thousands of frames, a simulated one only a handful.
-- The record goes to the career's mine.dat (see _mine_flush); the Hub uses it to leave simulated matches out.
local function _finish_my_match()
    local t = _S.mteams
    if not _S.in_match or not t then return end
    local fr, secs = _S.mframes or 0, os.time() - (_S.mstart or os.time())
    local played = (fr >= 3600) and 1 or 0
    if t[1] and t[2] and (_S.mdate or "") ~= "" then
        _S.mine_pending = _S.mine_pending or {}
        if #_S.mine_pending < 60 then
            _S.mine_pending[#_S.mine_pending + 1] = { d = _S.mdate, h = t[1], a = t[2], p = played, fr = fr, sc = secs }
        end
    end
    log(string.format("[EC27 archive] your match %s teams %s-%s frames=%d secs=%d -> %s", tostring(_S.mdate), tostring(t[1]), tostring(t[2]),
        fr, secs, played == 1 and "played" or "simulated"))
    _S.mteams = nil
end

function _m.context_reset(ctx)
    _finish_my_match()
    _S.in_match = false
    _S.min_gap = 15
    if _S.auto then _scan_and_save(false) end
end

-- EC27 timer: look at the game date about every 2 seconds; scan when the date changed (also while the
-- player simulates in the menus). Never while a match is running.
function _m.display_frame(ctx)
    if _S.in_match then _S.mframes = (_S.mframes or 0) + 1 end
    _S.tick = (_S.tick or 0) + 1
    if _S.tick < 120 then return end
    _S.tick = 0
    if not _S.auto then _diag("auto-save off"); return end
    if not _S.bd then _diag("game build not recognised"); return end
    local now = os.time()
    if _S.in_match then
        if now - (_S.in_match_t or now) > 1500 then _S.in_match = false else _diag("waiting (match running)"); return end
    end
    local st = _st()
    if not st then _diag("no Master League state"); return end
    local y, m, d = _read_date(st)
    if y == 0 then _diag("date unreadable"); return end
    local dk = _dkey(y, m, d)
    if dk == _S.scan_dk then _diag("idle (date " .. _dkey_str(dk) .. " already saved)"); return end
    local late = _in_late_season(m, d)
    if (now - (_S.last_ts or 0)) < (late and 2 or 15) then _diag("waiting (min gap)"); return end
    _diag("scanning date " .. _dkey_str(dk))
    _S.scan_dk = dk
    _S.min_gap = late and 2 or 15
    if not _S.timer_seen then
        _S.timer_seen = true
        log("[EC27 archive] date timer active (first date seen " .. _dkey_str(dk) .. ")")
    end
    _scan_and_save(false)
end

local _api = {
    scan_now = function() _S.status = "Scanning RAM..."; _S.min_gap = 0; _scan_and_save(true) end,
    toggle_auto = function() _S.auto = not _S.auto; return _S.auto end,
    reg = function() return _reg_load() end,
    dkey_str = _dkey_str,
}

function _m.overlay_on(ctx)
    local o = {}
    o[#o + 1] = string.format("FL27 World Archive v%s by Emre Cakir  |  Auto-Save: %s [9]  |  [8 / Num8 / F8] Scan & Save", _m.version, _S.auto and "ON" or "OFF")
    o[#o + 1] = "-----------------------------------------------------------------------------------------"
    o[#o + 1] = "Tracked: FL27 Stock Leagues/Cups + UEFA Mod Studio + Intl Cups (" .. tostring(#_COMPS) .. " comps + Match Log)"
    o[#o + 1] = "Season : " .. (_S.last_season ~= "" and (_S.last_season .. "  (ML Date: " .. _S.last_date .. ")") or "-")
    o[#o + 1] = "Status : " .. _S.status
    o[#o + 1] = "Folder : " .. (_S.last_file ~= "" and _S.last_file or _S.out_dir)
    return table.concat(o, "\n")
end

function _m.key_down(ctx, vk)
    if vk == 0x39 or vk == 0x69 then
        _S.auto = not _S.auto
    elseif vk == 0x38 or vk == 0x68 or vk == 0x77 then
        _S.status = "Scanning RAM..."
        _scan_and_save(true)
    end
end

function _m.init(ctx)
    if not _ffi then log("[fl27_world_archive] Global ffi unavailable (enable luajit.ext.enabled = 1)"); return end
    _S.sd = (ctx.sider_dir or ""):gsub("/", "\\")
    if _S.sd ~= "" and _S.sd:sub(-1) ~= "\\" then _S.sd = _S.sd .. "\\" end
    _S.out_dir = _S.sd .. "content\\world-archive"
    _REGF = _S.out_dir .. "\\careers\\careers.dat"
    _S.bs = tonumber(_ffi.cast("uintptr_t", _ffi.C._wa11_gmh(nil)))
    for _, b in ipairs(_K.b) do
        if _rm(_S.bs + b.g, #b.d) == b.d then _S.bd = b; break end
    end
    _detect_layout()
    _lfn()
    ctx.register("after_set_conditions", _m.after_set_conditions)
    ctx.register("context_reset", _m.context_reset)
    ctx.register("display_frame", _m.display_frame)
    ctx.register("set_teams", _m.set_teams)
    ctx.register("overlay_on", _m.overlay_on)
    ctx.register("key_down", _m.key_down)
    log(string.format("[fl27_world_archive v%s] Loaded: %d comps ready -> %s (dyn=%s)",
        _m.version, #_COMPS, _S.out_dir, tostring(_S.ly and _S.ly.dyn)))
end

return _m, _S, _api

end

--=============================================================================
-- [C] SUITE (EC27 GamePlay v2.1 logic + pages, ini handling, bridges)
--=============================================================================
--------------------------------------------------------------------------------
-- i18n: TR / EN / ES / RU  (ec27_Settings.ini: lang=tr|en|es|ru, charset=ascii|utf8)
-- Keys in the ini files stay English; only what the overlay displays is translated.
-- charset=ascii folds accents / Cyrillic to plain Latin (safe for any overlay font).
-- NOTE: Sider's Lua has no setmetatable/select/pcall -> plain tables only.
--------------------------------------------------------------------------------
local LANGS = { "tr", "en", "es", "ru" }
local lang = "en"
local charset = "ascii"
local D   -- display filter (defined below): folds to ASCII when charset=ascii

local STR = {}
STR.en = {
    ready = "SYSTEM READY", tabs_help = "NUM1/NUM3 = page",
    p1 = "GAMEPLAY", p2 = "REFEREE", p3 = "SYSTEM", p4 = "ARCHIVE",
    ar_na = "EC27 archive engine is off (engine_archive=0 in ec27_Settings.ini)",
    ar_engine = "ENGINE",
    ar_auto = "AUTO-SAVE",
    ar_nobuild = "game build not recognised (archive paused)",
    ar_career = "CAREER",
    ar_since = "since",
    ar_season = "SEASON",
    ar_last = "LAST SAVE",
    ar_status = "STATE",
    ar_none = "none yet - enter a Master League",
    ar_seasons = "SEASONS",
    ar_sealed = "sealed",
    ar_live = "live",
    ar_complete = "complete",
    ar_comps = "comps",
    ar_matches = "matches",
    ar_c_idle = "ready",
    ar_c_ok = "saved",
    ar_c_no_ml = "Master League not active",
    ar_c_no_date = "date unavailable (open a Master League menu)",
    ar_c_no_events = "match table not found",
    ar_c_err_write = "cannot write the archive folder",
    ar_c_wait_fp = "waiting for the first match days of the season",
    ar_c_older = "older state ignored (the past stays in the past)",
    ar_c_sealed = "season is sealed (the past stays in the past)",
    ar_c_foreign = "world not recognised - nothing is written (safety)",
    ar_note1 = "Finished seasons are never rewritten (the past stays in the past).",
    ar_note2 = "Recording starts the day you start; every career gets its own folder.",
    ar_k1 = "NUM8 scan now | NUM5 auto-save on/off | NUM1/NUM3 page",
    ar_k2 = "files: content\\world-archive\\careers\\<career>   (index.json lists all careers)",
    ar_scanned = "ARCHIVE SCAN DONE",
    active = "ACTIVE", preview = "PREVIEW", realism = "REALISM", referee = "REFEREE", status = "STATUS",
    on = "ON", off = "OFF",
    col1 = "TEMPO / BALL / ERRORS / GK / INJURY", col2 = "PHYSICS / STAMINA / AI",
    help1 = "NUM7/NUM9 profile | NUM8/NUM2 select | NUM4/NUM6 change | * = unsaved",
    help2 = "ENTER apply + save | NUM0 reload ini | NUM* realism on/off | NUM/ language | NUM. charset",
    ref_na = "Referee engine not available.",
    ref_mode = "MODE", ref_match = "THIS MATCH", ref_mood = "LIVE MOOD", ref_swings = "swings",
    ref_gates = "GATES", ref_foul = "Foul H/A", ref_card = "Card H/A", ref_gates_hint = "lower = stricter, 8..78",
    ref_engine = "ENGINE", ref_native = "NATIVE JUDGE HOOK ACTIVE", ref_fallback = "FALLBACK - ",
    ref_saved = "SAVED AS", ref_this_preset = "(this preset)", ref_global = "global default (ec27_Settings.ini)",
    ref_help1 = "NUM8/NUM2 select | NUM4/NUM6 adjust | NUM5 cycle mode | NUM+ re-roll / swing",
    ref_help2 = "NUM- reset mode defaults | ENTER save to this preset",
    sys_engines = "ENGINES", sys_gameplay = "Gameplay", sys_tempo_hook = "tempo hook", sys_speed_patch = "speed patch",
    ok = "OK", not_found = "NOT FOUND", sys_referee = "Referee", sys_native_active = "native judge hook ACTIVE",
    sys_fallback = "fallback - ", sys_realism = "Realism", hook_active = "HOOK ACTIVE", hook_inactive = "HOOK INACTIVE",
    hook_disabled = "disabled (integrity)", unknown_build = "unknown build",
    sys_files = "FILES", sys_f1 = "modules\\ec27_Profiles.ini  (presets: gameplay, advanced, referee)",
    sys_f2 = "modules\\ec27_Settings.ini  (active preset, realism, language, default referee)",
    sys_presets = "PRESETS", sys_loaded = "loaded", sys_active = "active",
    sys_keys = "KEYS", sys_k1 = "NUM1/NUM3 page | NUM7/NUM9 preset | NUM8/NUM2 select | NUM4/NUM6 value",
    sys_k2 = "ENTER apply+save | NUM0 reload | NUM* realism | NUM5/NUM+/NUM- referee | NUM/ language",
    sys_embedded = "EMBEDDED", lang_name = "LANGUAGE", charset_name = "CHARSET",
    i_apply = "PRESS [ENTER] TO APPLY: ", i_reload = "DATABASE RELOADED", i_saved = "APPLIED & SAVED: ",
    i_err = "ERROR WRITING INI FILES", i_realism = "REALISM ", i_adjusted = "ADJUSTED: ", i_unsaved = " (UNSAVED)",
    i_editing = "EDITING...", i_lang = "LANGUAGE: ", i_charset = "CHARSET: ",
    cs_ascii = "ASCII (safe)", cs_utf8 = "UTF-8 (native letters)",
    ["m_AUTO"] = "Random match ref (50% Real / 15% Ruthless / 15% Blind / 10% Shaky / 10% Biased)",
    ["m_REALISTIC"] = "Balanced modern referee (fair fouls & cards)",
    ["m_RUTHLESS"] = "Card-happy strict referee (every hard tackle = card)",
    ["m_BLIND"] = "Classic English ref (lets heavy tackles slide)",
    ["m_HOME_BIAS"] = "Rigged for HOME (blind to home fouls, ruthless on away!)",
    ["m_AWAY_BIAS"] = "Rigged for AWAY (ruthless on home, blind to away fouls!)",
    ["m_TIPSY"] = "Shaky ref: loses his nerve now and then, mood wobbles mildly every ~18s",
    ["m_DRUNK"] = "BAD REF: a truly awful referee, wild live mood swings (Blind -> Red Maniac -> Biased!)",
    ["m_CUSTOM"] = "Manual fine-tuning for all foul, card & Home/Away gates",
    -- gameplay parameter names (<= 15 chars)
    e1 = "Match Tempo", e11 = "Ball Frict", e12 = "Ball Bounce", e2 = "1st Touch Err", e6 = "Pl. Pass Err",
    e7 = "CPU Pass Err", e8 = "Pl. Shot Err", e9 = "CPU Shot Err", e10 = "Shot Power", e13 = "GK Reaction",
    e21 = "Injury Prob", DfTackleAccuracy = "ADV: Tackl Acc", DfAggression = "ADV: Aggress",
    ObSupportDistance = "ADV: Supp Dist", e3 = "Pl. Inertia", e4 = "Phys Contact", e5 = "Shield Stren",
    e22 = "Sprint Touch", e23 = "Dribble Frict", e14 = "Stamina Loss", e15 = "Dash Stamina", e16 = "CPU Pressing",
    e17 = "Def Line Hght", e18 = "AI React Time", e19 = "AI Skills", DfSurround = "ADV: Surround",
    ObDribbleFocus = "ADV: Drib Foc", ObSkillUseRate = "ADV: Skill Use",
    -- referee parameter labels (<= 22 chars)
    foul_thresh = "Foul Threshold", yellow_prob = "Yellow Card Prob", red_prob = "Red Card Prob",
    foul_severity = "Foul Severity Mult", h40 = "Home Foul Gate (40)", a40 = "Away Foul Gate (40)",
    h60 = "Home Card Gate (60)", a60 = "Away Card Gate (60)", drunk_interval = "Bad Ref Swing (sec)",
}

STR.tr = {
    ready = "SISTEM HAZIR", tabs_help = "NUM1/NUM3 = sayfa",
    p1 = "OYUN", p2 = "HAKEM", p3 = "SISTEM", p4 = "ARSIV",
    ar_na = "EC27 arsiv motoru kapali (ec27_Settings.ini: engine_archive=0)",
    ar_engine = "MOTOR",
    ar_auto = "OTO-KAYIT",
    ar_nobuild = "oyun surumu taninmadi (arsiv duraklatildi)",
    ar_career = "KARIYER",
    ar_since = "basi",
    ar_season = "SEZON",
    ar_last = "SON KAYIT",
    ar_status = "DURUM",
    ar_none = "henuz yok - bir Master Lig'e gir",
    ar_seasons = "SEZONLAR",
    ar_sealed = "muhurlu",
    ar_live = "canli",
    ar_complete = "tamam",
    ar_comps = "lig/kupa",
    ar_matches = "mac",
    ar_c_idle = "hazir",
    ar_c_ok = "kaydedildi",
    ar_c_no_ml = "Master Lig aktif degil",
    ar_c_no_date = "tarih okunamadi (Master Lig menusunu ac)",
    ar_c_no_events = "mac tablosu bulunamadi",
    ar_c_err_write = "arsiv klasorune yazilamadi",
    ar_c_wait_fp = "sezonun ilk mac gunleri bekleniyor",
    ar_c_older = "eski durum yok sayildi (gecmis gecmiste kalir)",
    ar_c_sealed = "sezon muhurlu (gecmis gecmiste kalir)",
    ar_c_foreign = "dunya taninmadi - guvenlik icin yazilmadi",
    ar_note1 = "Biten sezonlar yeniden yazilmaz (gecmis gecmiste kalir).",
    ar_note2 = "Kayit basladigin gunden tutulur; her kariyerin kendi klasoru var.",
    ar_k1 = "NUM8 simdi tara | NUM5 oto-kayit ac/kapa | NUM1/NUM3 sayfa",
    ar_k2 = "dosyalar: content\\world-archive\\careers\\<kariyer>   (index.json tum kariyerleri listeler)",
    ar_scanned = "ARSIV TARAMASI BITTI",
    active = "AKTIF", preview = "ONIZLEME", realism = "GERCEKCILIK", referee = "HAKEM", status = "DURUM",
    on = "ACIK", off = "KAPALI",
    col1 = "TEMPO / TOP / HATALAR / KALECI / SAKATLIK", col2 = "FIZIK / KONDISYON / YZ",
    help1 = "NUM7/NUM9 profil | NUM8/NUM2 sec | NUM4/NUM6 degistir | * = kaydedilmedi",
    help2 = "ENTER uygula + kaydet | NUM0 ini yenile | NUM* gerçekçilik | NUM/ dil | NUM. karakter",
    ref_na = "Hakem motoru kullanilamiyor.",
    ref_mode = "MOD", ref_match = "BU MAC", ref_mood = "ANLIK RUH HALI", ref_swings = "degisim",
    ref_gates = "ESIKLER", ref_foul = "Faul E/D", ref_card = "Kart E/D", ref_gates_hint = "dusuk = daha siki, 8..78",
    ref_engine = "MOTOR", ref_native = "YEREL HAKEM KANCASI AKTIF", ref_fallback = "YEDEK MOD - ",
    ref_saved = "KAYIT YERI", ref_this_preset = "(bu on ayar)", ref_global = "genel varsayilan (ec27_Settings.ini)",
    ref_help1 = "NUM8/NUM2 sec | NUM4/NUM6 ayarla | NUM5 mod degistir | NUM+ yeniden zar / dalgalanma",
    ref_help2 = "NUM- mod varsayilanlari | ENTER bu on ayara kaydet",
    sys_engines = "MOTORLAR", sys_gameplay = "Oyun", sys_tempo_hook = "tempo kancasi", sys_speed_patch = "hiz yamasi",
    ok = "TAMAM", not_found = "BULUNAMADI", sys_referee = "Hakem", sys_native_active = "yerel hakem kancasi AKTIF",
    sys_fallback = "yedek mod - ", sys_realism = "Gercekcilik", hook_active = "KANCA AKTIF", hook_inactive = "KANCA PASIF",
    hook_disabled = "devre disi (butunluk)", unknown_build = "bilinmeyen surum",
    sys_files = "DOSYALAR", sys_f1 = "modules\\ec27_Profiles.ini  (on ayarlar: oyun, gelismis, hakem)",
    sys_f2 = "modules\\ec27_Settings.ini  (aktif on ayar, gercekcilik, dil, varsayilan hakem)",
    sys_presets = "ON AYARLAR", sys_loaded = "yuklu", sys_active = "aktif",
    sys_keys = "TUSLAR", sys_k1 = "NUM1/NUM3 sayfa | NUM7/NUM9 on ayar | NUM8/NUM2 sec | NUM4/NUM6 deger",
    sys_k2 = "ENTER uygula+kaydet | NUM0 yenile | NUM* gercekcilik | NUM5/NUM+/NUM- hakem | NUM/ dil",
    sys_embedded = "GOMULU", lang_name = "DIL", charset_name = "KARAKTER",
    i_apply = "UYGULAMAK ICIN [ENTER]: ", i_reload = "VERITABANI YENILENDI", i_saved = "UYGULANDI VE KAYDEDILDI: ",
    i_err = "INI DOSYALARI YAZILAMADI", i_realism = "GERCEKCILIK ", i_adjusted = "AYARLANDI: ", i_unsaved = " (KAYDEDILMEDI)",
    i_editing = "DUZENLENIYOR...", i_lang = "DIL: ", i_charset = "KARAKTER: ",
    cs_ascii = "ASCII (guvenli)", cs_utf8 = "UTF-8 (Turkce harfler)",
    ["m_AUTO"] = "Rastgele mac hakemi (%50 Gercekci / %15 Acimasiz / %15 Kor / %10 Kararsiz / %10 Taraf tutan)",
    ["m_REALISTIC"] = "Dengeli modern hakem (adil faul ve kartlar)",
    ["m_RUTHLESS"] = "Kart seven siki hakem (her sert mudahale = kart)",
    ["m_BLIND"] = "Klasik Ingiliz hakemi (sert mudahaleleri gecirir)",
    ["m_HOME_BIAS"] = "EV SAHIBI lehine (ic saha faullerini gormez, deplasmana acimasiz!)",
    ["m_AWAY_BIAS"] = "DEPLASMAN lehine (ev sahibine acimasiz, deplasman faullerini gormez!)",
    ["m_TIPSY"] = "Kararsiz hakem: arada elleri titrer, ruh hali ~18 sn'de bir hafifce dalgalanir",
    ["m_DRUNK"] = "KOTU HAKEM: tam bir felaket, ani ruh hali degisimleri (Kor -> Kirmizi Manyak -> Taraftar!)",
    ["m_CUSTOM"] = "Tum faul, kart ve Ev/Deplasman esikleri icin elle ince ayar",
    e1 = "Mac Temposu", e11 = "Top Surtunme", e12 = "Top Siçrama", e2 = "Ilk Dokunus Hata", e6 = "Oy. Pas Hata",
    e7 = "CPU Pas Hata", e8 = "Oy. Sut Hata", e9 = "CPU Sut Hata", e10 = "Sut Gucu", e13 = "Kaleci Refleks",
    e21 = "Sakatlik Orani", DfTackleAccuracy = "GLS: Mudahale", DfAggression = "GLS: Agresiflik",
    ObSupportDistance = "GLS: Destek Mes", e3 = "Oyuncu Atalet", e4 = "Fiziksel Temas", e5 = "Top Koruma",
    e22 = "Kosu Dokunus", e23 = "Dripling Surt.", e14 = "Kondisyon Kaybi", e15 = "Sprint Kondis.", e16 = "CPU Pres",
    e17 = "Defans Hatti", e18 = "YZ Tepki Suresi", e19 = "YZ Beceri", DfSurround = "GLS: Cevreleme",
    ObDribbleFocus = "GLS: Dripling Odak", ObSkillUseRate = "GLS: Beceri Kullanim",
    foul_thresh = "Faul Esigi", yellow_prob = "Sari Kart Olasiligi", red_prob = "Kirmizi Kart Olasiligi",
    foul_severity = "Faul Siddet Carpani", h40 = "Ev Faul Esigi (40)", a40 = "Dep. Faul Esigi (40)",
    h60 = "Ev Kart Esigi (60)", a60 = "Dep. Kart Esigi (60)", drunk_interval = "Kotu Hakem Dalga (sn)",
}

STR.es = {
    ready = "SISTEMA LISTO", tabs_help = "NUM1/NUM3 = pagina",
    p1 = "JUEGO", p2 = "ARBITRO", p3 = "SISTEMA", p4 = "ARCHIVO",
    ar_na = "El motor de archivo EC27 esta desactivado (engine_archive=0 en ec27_Settings.ini)",
    ar_engine = "MOTOR",
    ar_auto = "AUTOGUARDADO",
    ar_nobuild = "version del juego no reconocida (archivo en pausa)",
    ar_career = "CARRERA",
    ar_since = "desde",
    ar_season = "TEMPORADA",
    ar_last = "GUARDADO",
    ar_status = "ESTADO",
    ar_none = "aun nada - entra en una Master League",
    ar_seasons = "TEMPORADAS",
    ar_sealed = "sellada",
    ar_live = "en curso",
    ar_complete = "completa",
    ar_comps = "comp.",
    ar_matches = "partidos",
    ar_c_idle = "listo",
    ar_c_ok = "guardado",
    ar_c_no_ml = "Master League no activa",
    ar_c_no_date = "fecha no disponible (abre un menu de Master League)",
    ar_c_no_events = "tabla de partidos no encontrada",
    ar_c_err_write = "no se puede escribir en la carpeta del archivo",
    ar_c_wait_fp = "esperando los primeros dias de partidos de la temporada",
    ar_c_older = "estado antiguo ignorado (el pasado queda en el pasado)",
    ar_c_sealed = "temporada sellada (el pasado queda en el pasado)",
    ar_c_foreign = "mundo no reconocido - no se escribe nada (seguridad)",
    ar_note1 = "Las temporadas terminadas no se reescriben (el pasado queda en el pasado).",
    ar_note2 = "El registro empieza el dia que empiezas; cada carrera tiene su carpeta.",
    ar_k1 = "NUM8 escanear ya | NUM5 autoguardado on/off | NUM1/NUM3 pagina",
    ar_k2 = "archivos: content\\world-archive\\careers\\<carrera>   (index.json lista todas las carreras)",
    ar_scanned = "ESCANEO DEL ARCHIVO LISTO",
    active = "ACTIVO", preview = "VISTA PREVIA", realism = "REALISMO", referee = "ARBITRO", status = "ESTADO",
    on = "SI", off = "NO",
    col1 = "RITMO / BALON / ERRORES / PORTERO / LESIONES", col2 = "FISICA / RESISTENCIA / IA",
    help1 = "NUM7/NUM9 perfil | NUM8/NUM2 elegir | NUM4/NUM6 cambiar | * = sin guardar",
    help2 = "ENTER aplicar + guardar | NUM0 recargar ini | NUM* realismo | NUM/ idioma | NUM. caracteres",
    ref_na = "Motor de arbitro no disponible.",
    ref_mode = "MODO", ref_match = "ESTE PARTIDO", ref_mood = "HUMOR ACTUAL", ref_swings = "cambios",
    ref_gates = "UMBRALES", ref_foul = "Falta L/V", ref_card = "Tarjeta L/V", ref_gates_hint = "menor = mas estricto, 8..78",
    ref_engine = "MOTOR", ref_native = "GANCHO NATIVO DEL ARBITRO ACTIVO", ref_fallback = "RESPALDO - ",
    ref_saved = "GUARDADO EN", ref_this_preset = "(este perfil)", ref_global = "valor global (ec27_Settings.ini)",
    ref_help1 = "NUM8/NUM2 elegir | NUM4/NUM6 ajustar | NUM5 cambiar modo | NUM+ nuevo sorteo / vaiven",
    ref_help2 = "NUM- valores del modo | ENTER guardar en este perfil",
    sys_engines = "MOTORES", sys_gameplay = "Juego", sys_tempo_hook = "gancho de ritmo", sys_speed_patch = "parche de velocidad",
    ok = "OK", not_found = "NO ENCONTRADO", sys_referee = "Arbitro", sys_native_active = "gancho nativo ACTIVO",
    sys_fallback = "respaldo - ", sys_realism = "Realismo", hook_active = "GANCHO ACTIVO", hook_inactive = "GANCHO INACTIVO",
    hook_disabled = "desactivado (integridad)", unknown_build = "version desconocida",
    sys_files = "ARCHIVOS", sys_f1 = "modules\\ec27_Profiles.ini  (perfiles: juego, avanzado, arbitro)",
    sys_f2 = "modules\\ec27_Settings.ini  (perfil activo, realismo, idioma, arbitro por defecto)",
    sys_presets = "PERFILES", sys_loaded = "cargados", sys_active = "activo",
    sys_keys = "TECLAS", sys_k1 = "NUM1/NUM3 pagina | NUM7/NUM9 perfil | NUM8/NUM2 elegir | NUM4/NUM6 valor",
    sys_k2 = "ENTER aplicar+guardar | NUM0 recargar | NUM* realismo | NUM5/NUM+/NUM- arbitro | NUM/ idioma",
    sys_embedded = "INTEGRADO", lang_name = "IDIOMA", charset_name = "CARACTERES",
    i_apply = "PULSA [ENTER] PARA APLICAR: ", i_reload = "BASE DE DATOS RECARGADA", i_saved = "APLICADO Y GUARDADO: ",
    i_err = "ERROR AL ESCRIBIR LOS INI", i_realism = "REALISMO ", i_adjusted = "AJUSTADO: ", i_unsaved = " (SIN GUARDAR)",
    i_editing = "EDITANDO...", i_lang = "IDIOMA: ", i_charset = "CARACTERES: ",
    cs_ascii = "ASCII (seguro)", cs_utf8 = "UTF-8 (letras nativas)",
    ["m_AUTO"] = "Arbitro aleatorio por partido (50% Realista / 15% Implacable / 15% Ciego / 10% Dudoso / 10% Parcial)",
    ["m_REALISTIC"] = "Arbitro moderno equilibrado (faltas y tarjetas justas)",
    ["m_RUTHLESS"] = "Arbitro estricto amigo de las tarjetas (cada entrada fuerte = tarjeta)",
    ["m_BLIND"] = "Arbitro ingles clasico (deja pasar las entradas duras)",
    ["m_HOME_BIAS"] = "Amanado para el LOCAL (no ve sus faltas, implacable con el visitante!)",
    ["m_AWAY_BIAS"] = "Amanado para el VISITANTE (implacable con el local, no ve sus faltas!)",
    ["m_TIPSY"] = "Arbitro dudoso: pierde el pulso a ratos, el humor oscila suavemente cada ~18 s",
    ["m_DRUNK"] = "ARBITRO PESIMO: un desastre, cambios de humor salvajes (Ciego -> Maniaco de rojas -> Parcial!)",
    ["m_CUSTOM"] = "Ajuste manual de todos los umbrales de falta, tarjeta y Local/Visitante",
    e1 = "Ritmo partido", e11 = "Friccion balon", e12 = "Bote balon", e2 = "Error control", e6 = "Error pase jug.",
    e7 = "Error pase CPU", e8 = "Error tiro jug.", e9 = "Error tiro CPU", e10 = "Potencia tiro", e13 = "Reflejos POR",
    e21 = "Prob. lesion", DfTackleAccuracy = "AVZ: Entrada", DfAggression = "AVZ: Agresiv.",
    ObSupportDistance = "AVZ: Dist. apoyo", e3 = "Inercia jugador", e4 = "Contacto fisico", e5 = "Proteccion balon",
    e22 = "Toque sprint", e23 = "Friccion regate", e14 = "Perdida resist.", e15 = "Resist. sprint", e16 = "Presion CPU",
    e17 = "Linea defensiva", e18 = "Reaccion IA", e19 = "Habilidad IA", DfSurround = "AVZ: Cerco",
    ObDribbleFocus = "AVZ: Foco regate", ObSkillUseRate = "AVZ: Uso habil.",
    foul_thresh = "Umbral de falta", yellow_prob = "Prob. amarilla", red_prob = "Prob. roja",
    foul_severity = "Mult. severidad", h40 = "Umbral falta Loc (40)", a40 = "Umbral falta Vis (40)",
    h60 = "Umbral tarj. Loc (60)", a60 = "Umbral tarj. Vis (60)", drunk_interval = "Vaiven arbitro malo (s)",
}

STR.ru = {
    ready = "СИСТЕМА ГОТОВА", tabs_help = "NUM1/NUM3 = страница",
    p1 = "ИГРА", p2 = "СУДЬЯ", p3 = "СИСТЕМА", p4 = "АРХИВ",
    ar_na = "Движок архива EC27 выключен (engine_archive=0 в ec27_Settings.ini)",
    ar_engine = "ДВИЖОК",
    ar_auto = "АВТОСОХР.",
    ar_nobuild = "версия игры не распознана (архив на паузе)",
    ar_career = "КАРЬЕРА",
    ar_since = "с",
    ar_season = "СЕЗОН",
    ar_last = "ПОСЛ. СОХР.",
    ar_status = "СОСТОЯНИЕ",
    ar_none = "пока нет - зайди в Мастер-лигу",
    ar_seasons = "СЕЗОНЫ",
    ar_sealed = "закрыт",
    ar_live = "идет",
    ar_complete = "завершен",
    ar_comps = "турн.",
    ar_matches = "матчей",
    ar_c_idle = "готово",
    ar_c_ok = "сохранено",
    ar_c_no_ml = "Мастер-лига не активна",
    ar_c_no_date = "дата недоступна (открой меню Мастер-лиги)",
    ar_c_no_events = "таблица матчей не найдена",
    ar_c_err_write = "нельзя записать в папку архива",
    ar_c_wait_fp = "ждем первые игровые дни сезона",
    ar_c_older = "старое состояние пропущено (прошлое остается в прошлом)",
    ar_c_sealed = "сезон закрыт (прошлое остается в прошлом)",
    ar_c_foreign = "мир не распознан - ничего не записывается (безопасность)",
    ar_note1 = "Завершенные сезоны не перезаписываются (прошлое остается в прошлом).",
    ar_note2 = "Запись идет с дня старта; у каждой карьеры своя папка.",
    ar_k1 = "NUM8 сканировать | NUM5 автосохранение вкл/выкл | NUM1/NUM3 страница",
    ar_k2 = "файлы: content\\world-archive\\careers\\<карьера>   (index.json - список карьер)",
    ar_scanned = "СКАН АРХИВА ЗАВЕРШЕН",
    active = "АКТИВНЫЙ", preview = "ПРОСМОТР", realism = "РЕАЛИЗМ", referee = "СУДЬЯ", status = "СТАТУС",
    on = "ВКЛ", off = "ВЫКЛ",
    col1 = "ТЕМП / МЯЧ / ОШИБКИ / ВРАТАРЬ / ТРАВМЫ", col2 = "ФИЗИКА / ВЫНОСЛИВОСТЬ / ИИ",
    help1 = "NUM7/NUM9 профиль | NUM8/NUM2 выбор | NUM4/NUM6 изменить | * = не сохранено",
    help2 = "ENTER применить + сохранить | NUM0 перечитать ini | NUM* реализм | NUM/ язык | NUM. символы",
    ref_na = "Модуль судьи недоступен.",
    ref_mode = "РЕЖИМ", ref_match = "ЭТОТ МАТЧ", ref_mood = "НАСТРОЕНИЕ", ref_swings = "перепады",
    ref_gates = "ПОРОГИ", ref_foul = "Фол Д/Г", ref_card = "Карт. Д/Г", ref_gates_hint = "меньше = строже, 8..78",
    ref_engine = "ДВИЖОК", ref_native = "НАТИВНЫЙ ХУК СУДЬИ АКТИВЕН", ref_fallback = "РЕЗЕРВ - ",
    ref_saved = "СОХРАНЕНО В", ref_this_preset = "(этот профиль)", ref_global = "общий по умолчанию (ec27_Settings.ini)",
    ref_help1 = "NUM8/NUM2 выбор | NUM4/NUM6 правка | NUM5 режим | NUM+ новый бросок / перепад",
    ref_help2 = "NUM- сброс режима | ENTER сохранить в этот профиль",
    sys_engines = "ДВИЖКИ", sys_gameplay = "Игра", sys_tempo_hook = "хук темпа", sys_speed_patch = "патч скорости",
    ok = "ОК", not_found = "НЕ НАЙДЕН", sys_referee = "Судья", sys_native_active = "нативный хук АКТИВЕН",
    sys_fallback = "резерв - ", sys_realism = "Реализм", hook_active = "ХУК АКТИВЕН", hook_inactive = "ХУК НЕАКТИВЕН",
    hook_disabled = "отключен (целостность)", unknown_build = "неизвестная сборка",
    sys_files = "ФАЙЛЫ", sys_f1 = "modules\\ec27_Profiles.ini  (профили: игра, расширенные, судья)",
    sys_f2 = "modules\\ec27_Settings.ini  (активный профиль, реализм, язык, судья по умолчанию)",
    sys_presets = "ПРОФИЛИ", sys_loaded = "загружено", sys_active = "активный",
    sys_keys = "КЛАВИШИ", sys_k1 = "NUM1/NUM3 страница | NUM7/NUM9 профиль | NUM8/NUM2 выбор | NUM4/NUM6 значение",
    sys_k2 = "ENTER применить+сохранить | NUM0 перечитать | NUM* реализм | NUM5/NUM+/NUM- судья | NUM/ язык",
    sys_embedded = "ВСТРОЕНО", lang_name = "ЯЗЫК", charset_name = "СИМВОЛЫ",
    i_apply = "НАЖМИТЕ [ENTER] ЧТОБЫ ПРИМЕНИТЬ: ", i_reload = "БАЗА ПЕРЕЗАГРУЖЕНА", i_saved = "ПРИМЕНЕНО И СОХРАНЕНО: ",
    i_err = "ОШИБКА ЗАПИСИ INI", i_realism = "РЕАЛИЗМ ", i_adjusted = "ИЗМЕНЕНО: ", i_unsaved = " (НЕ СОХРАНЕНО)",
    i_editing = "РЕДАКТИРОВАНИЕ...", i_lang = "ЯЗЫК: ", i_charset = "СИМВОЛЫ: ",
    cs_ascii = "ASCII (безопасно)", cs_utf8 = "UTF-8 (родные буквы)",
    ["m_AUTO"] = "Случайный судья на матч (50% Реалист / 15% Беспощадный / 15% Слепой / 10% Неуверенный / 10% Пристрастный)",
    ["m_REALISTIC"] = "Сбалансированный современный судья (честные фолы и карточки)",
    ["m_RUTHLESS"] = "Строгий любитель карточек (каждый жесткий подкат = карточка)",
    ["m_BLIND"] = "Классический английский судья (пропускает жесткие подкаты)",
    ["m_HOME_BIAS"] = "В пользу ХОЗЯЕВ (не видит фолы хозяев, беспощаден к гостям!)",
    ["m_AWAY_BIAS"] = "В пользу ГОСТЕЙ (беспощаден к хозяевам, не видит фолы гостей!)",
    ["m_TIPSY"] = "Неуверенный судья: теряет хватку, настроение слабо колеблется каждые ~18 с",
    ["m_DRUNK"] = "ПЛОХОЙ СУДЬЯ: ужасный арбитр, дикие перепады настроения (Слепой -> Красный маньяк -> Пристрастный!)",
    ["m_CUSTOM"] = "Ручная тонкая настройка порогов фолов, карточек и Дом/Гости",
    e1 = "Темп матча", e11 = "Трение мяча", e12 = "Отскок мяча", e2 = "Ошибка приема", e6 = "Ошибка паса",
    e7 = "Ошибка паса ИИ", e8 = "Ошибка удара", e9 = "Ошибка удара ИИ", e10 = "Сила удара", e13 = "Реакция вратаря",
    e21 = "Вер. травмы", DfTackleAccuracy = "ДОП: Отбор", DfAggression = "ДОП: Агрессия",
    ObSupportDistance = "ДОП: Дист. опоры", e3 = "Инерция игрока", e4 = "Контакт", e5 = "Прикрытие мяча",
    e22 = "Касание в спринте", e23 = "Трение дриблинга", e14 = "Потеря сил", e15 = "Сил на рывок", e16 = "Прессинг ИИ",
    e17 = "Линия защиты", e18 = "Реакция ИИ", e19 = "Навыки ИИ", DfSurround = "ДОП: Окружение",
    ObDribbleFocus = "ДОП: Фокус дриб.", ObSkillUseRate = "ДОП: Частота финтов",
    foul_thresh = "Порог фола", yellow_prob = "Вер. желтой", red_prob = "Вер. красной",
    foul_severity = "Множитель строгости", h40 = "Порог фола Хоз (40)", a40 = "Порог фола Гост (40)",
    h60 = "Порог карт. Хоз (60)", a60 = "Порог карт. Гост (60)", drunk_interval = "Перепад плохого (с)",
}

-- moods produced by the referee engine (English source strings)
local MOOD_TR = {
    ["BLACKOUT BLIND (Sees Nothing!)"] = { tr = "TAM KOR (Hicbir sey gormuyor!)", es = "CIEGO TOTAL (No ve nada!)", ru = "ПОЛНОСТЬЮ СЛЕП (Ничего не видит!)" },
    ["RED CARD MANIAC (Furious!)"] = { tr = "KIRMIZI KART MANYAGI (Ofkeli!)", es = "MANIACO DE ROJAS (Furioso!)", ru = "МАНЬЯК КРАСНЫХ (В ярости!)" },
    ["DRUNK HOME FAN (Loves Home!)"] = { en = "HOME FAN IN A BLACK (Loves Home!)", tr = "EV TARAFTARI HAKEM (Ev sahibini kayiriyor!)", es = "HINCHA DEL LOCAL (Favorece al local!)", ru = "БОЛЕЛЬЩИК ХОЗЯЕВ (Тянет за хозяев!)" },
    ["DRUNK AWAY FAN (Loves Away!)"] = { en = "AWAY FAN IN A BLACK (Loves Away!)", tr = "DEPLASMAN TARAFTARI HAKEM (Konugu kayiriyor!)", es = "HINCHA DEL VISITANTE (Favorece al visitante!)", ru = "БОЛЕЛЬЩИК ГОСТЕЙ (Тянет за гостей!)" },
    ["DOUBLE VISION (Random Chaos)"] = { en = "LOST THE PLOT (Random Chaos)", tr = "ISLERI KARISTIRDI (Rastgele kaos)", es = "PERDIO EL HILO (Caos aleatorio)", ru = "ПОТЕРЯЛ НИТЬ (Случайный хаос)" },
    ["Normal"] = { tr = "Normal", es = "Normal", ru = "Нормальный" },
    ["Tipsy: Missed Whistle"] = { en = "Shaky: Missed Whistle", tr = "Kararsiz: Duduk kacti", es = "Dudoso: Silbato perdido", ru = "Неуверенный: Пропустил свисток" },
    ["Tipsy: Overreacting!"] = { en = "Shaky: Overreacting!", tr = "Kararsiz: Abartiyor!", es = "Dudoso: Exagera!", ru = "Неуверенный: Перебарщивает!" },
    ["Tipsy: Confused Bias"] = { en = "Shaky: Confused Bias", tr = "Kararsiz: Sasirmis taraf", es = "Dudoso: Sesgo confuso", ru = "Неуверенный: Путает стороны" },
    ["Tipsy: Almost Sober"] = { en = "Shaky: Almost Back to Normal", tr = "Kararsiz: Neredeyse toparladi", es = "Dudoso: Casi recuperado", ru = "Неуверенный: Почти пришел в себя" },
    ["Manual Custom Gates"] = { tr = "Elle ozel esikler", es = "Umbrales manuales", ru = "Ручные пороги" },
    ["Balanced Match Control"] = { tr = "Dengeli mac kontrolu", es = "Control equilibrado", ru = "Сбалансированный контроль" },
    ["Zero Tolerance (Strict)"] = { tr = "Sifir tolerans (Siki)", es = "Tolerancia cero (Estricto)", ru = "Ноль терпимости (Строгий)" },
    ["Play On (Very Lenient)"] = { tr = "Oyun devam (Cok toleransli)", es = "Siga el juego (Muy permisivo)", ru = "Играть дальше (Очень мягкий)" },
}


-- display names of referee modes (ini keys stay AUTO/REALISTIC/.../DRUNK for compatibility)
local MODE_NAME = {
    en = { AUTO = "AUTO", REALISTIC = "REALISTIC", RUTHLESS = "RUTHLESS", BLIND = "BLIND", HOME_BIAS = "HOME BIAS", AWAY_BIAS = "AWAY BIAS", TIPSY = "SHAKY REF", DRUNK = "BAD REF", CUSTOM = "CUSTOM" },
    tr = { AUTO = "OTOMATIK", REALISTIC = "GERCEKCI", RUTHLESS = "ACIMASIZ", BLIND = "KOR", HOME_BIAS = "EV LEHINE", AWAY_BIAS = "DEP. LEHINE", TIPSY = "KARARSIZ HAKEM", DRUNK = "KOTU HAKEM", CUSTOM = "OZEL" },
    es = { AUTO = "AUTO", REALISTIC = "REALISTA", RUTHLESS = "IMPLACABLE", BLIND = "CIEGO", HOME_BIAS = "PRO LOCAL", AWAY_BIAS = "PRO VISITA", TIPSY = "ARBITRO DUDOSO", DRUNK = "ARBITRO PESIMO", CUSTOM = "PERSONAL." },
    ru = { AUTO = "АВТО", REALISTIC = "РЕАЛИСТ", RUTHLESS = "БЕСПОЩАДНЫЙ", BLIND = "СЛЕПОЙ", HOME_BIAS = "ЗА ХОЗЯЕВ", AWAY_BIAS = "ЗА ГОСТЕЙ", TIPSY = "НЕУВЕРЕННЫЙ СУДЬЯ", DRUNK = "ПЛОХОЙ СУДЬЯ", CUSTOM = "СВОЙ" },
}

local function T(k)
    local t = STR[lang] or STR.en
    return D(t[k] or STR.en[k] or k)
end

local function mode_name(mode)
    local t = MODE_NAME[lang] or MODE_NAME.en
    return D(t[mode] or mode)
end

local function mood_t(s)
    local e = MOOD_TR[s]
    if e and e[lang] then return D(e[lang]) end
    if lang == "en" and e and e.en then return D(e.en) end
    return s
end

-- translate the referee engine's English status line (S.info)
local function ref_info_t(s)
    s = tostring(s or "")
    local function names(x)
        return (x:gsub("[A-Z_]+", function(w) if MODE_NAME.en[w] then return mode_name(w) end end))
    end
    if lang == "en" then return names(s) end
    local pre = {
        { "MODE -> ", { tr = "MOD -> ", es = "MODO -> ", ru = "РЕЖИМ -> " } },
        { "MOOD SWING -> ", { tr = "RUH HALI -> ", es = "CAMBIO DE HUMOR -> ", ru = "ПЕРЕПАД -> " } },
        { "RE-ROLLED -> ", { tr = "YENIDEN ZAR -> ", es = "NUEVO SORTEO -> ", ru = "НОВЫЙ БРОСОК -> " } },
        { "EDITED ", { tr = "DUZENLENDI ", es = "EDITADO ", ru = "ИЗМЕНЕНО " } },
        { "FALLBACK: ", { tr = "YEDEK MOD: ", es = "RESPALDO: ", ru = "РЕЗЕРВ: " } },
    }
    for i = 1, #pre do
        local p = pre[i][1]
        if s:sub(1, #p) == p then return D(pre[i][2][lang]) .. names(s:sub(#p + 1)) end
    end
    local whole = {
        ["DEFAULTS RESTORED"] = { tr = "VARSAYILANLAR GERI YUKLENDI", es = "VALORES RESTAURADOS", ru = "ЗНАЧЕНИЯ ВОССТАНОВЛЕНЫ" },
        ["SAVED TO fl27_referee.ini"] = { tr = "KAYDEDILDI", es = "GUARDADO", ru = "СОХРАНЕНО" },
        ["ERROR SAVING INI"] = { tr = "INI KAYIT HATASI", es = "ERROR AL GUARDAR INI", ru = "ОШИБКА ЗАПИСИ INI" },
        ["NATIVE READY"] = { tr = "YEREL KANCA HAZIR", es = "GANCHO NATIVO LISTO", ru = "НАТИВНЫЙ ХУК ГОТОВ" },
    }
    if whole[s] then return D(whole[s][lang]) end
    return s
end

--------------------------------------------------------------------------------
-- UTF-8 helpers (display width = characters, not bytes) + ASCII folding
--------------------------------------------------------------------------------
local function ulen(s)
    local t = tostring(s):gsub("[\128-\191]", "")
    return #t
end

local function upad(s, w)
    s = tostring(s)
    local n = ulen(s)
    if n == w then return s end
    if n < w then return s .. string.rep(" ", w - n) end
    local out, c = {}, 0
    for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        c = c + 1
        if c > w then break end
        out[c] = ch
    end
    return table.concat(out)
end

local FOLD = {
    ["ç"] = "c", ["Ç"] = "C", ["ş"] = "s", ["Ş"] = "S", ["ğ"] = "g", ["Ğ"] = "G", ["ı"] = "i", ["İ"] = "I",
    ["ö"] = "o", ["Ö"] = "O", ["ü"] = "u", ["Ü"] = "U",
    ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n", ["Á"] = "A", ["É"] = "E",
    ["Í"] = "I", ["Ó"] = "O", ["Ú"] = "U", ["Ñ"] = "N", ["¿"] = "?", ["¡"] = "!",
    ["А"] = "A", ["Б"] = "B", ["В"] = "V", ["Г"] = "G", ["Д"] = "D", ["Е"] = "E", ["Ё"] = "E", ["Ж"] = "ZH",
    ["З"] = "Z", ["И"] = "I", ["Й"] = "Y", ["К"] = "K", ["Л"] = "L", ["М"] = "M", ["Н"] = "N", ["О"] = "O",
    ["П"] = "P", ["Р"] = "R", ["С"] = "S", ["Т"] = "T", ["У"] = "U", ["Ф"] = "F", ["Х"] = "KH", ["Ц"] = "TS",
    ["Ч"] = "CH", ["Ш"] = "SH", ["Щ"] = "SCH", ["Ъ"] = "", ["Ы"] = "Y", ["Ь"] = "", ["Э"] = "E", ["Ю"] = "YU", ["Я"] = "YA",
    ["а"] = "a", ["б"] = "b", ["в"] = "v", ["г"] = "g", ["д"] = "d", ["е"] = "e", ["ё"] = "e", ["ж"] = "zh",
    ["з"] = "z", ["и"] = "i", ["й"] = "y", ["к"] = "k", ["л"] = "l", ["м"] = "m", ["н"] = "n", ["о"] = "o",
    ["п"] = "p", ["р"] = "r", ["с"] = "s", ["т"] = "t", ["у"] = "u", ["ф"] = "f", ["х"] = "kh", ["ц"] = "ts",
    ["ч"] = "ch", ["ш"] = "sh", ["щ"] = "sch", ["ъ"] = "", ["ы"] = "y", ["ь"] = "", ["э"] = "e", ["ю"] = "yu", ["я"] = "ya",
}
local function fold(s)
    return (s:gsub("[\194-\244][\128-\191]*", function(ch) return FOLD[ch] or "?" end))
end

D = function(s)
    s = tostring(s)
    if charset == "ascii" then return fold(s) end
    return s
end

local function valid_lang(l)
    for i = 1, #LANGS do if LANGS[i] == l then return true end end
    return false
end


local profiles_file = ""
local config_file = ""

local profiles = {}
local profile_names = {}
local current_idx = 1
local selected_profile = "DEFAULT"
local saved_profile = "DEFAULT"
local infoText = ""
local last_key_time = 0
local edit_idx = 1
local page = 1                 -- 1 GAMEPLAY, 2 REFEREE, 3 SYSTEM, 4 ARCHIVE
local dirty = {}               -- unsaved gameplay edits (key -> true)
local ref_dirty = false
local realism_on = true
local ev_on = { display_frame = true, set_match_settings = true, overlay = true, key_down = true, engine_events = true, frame_wrapper = true, tempo_write = true }
local eng = { tempo = true, referee = true, realism = true, archive = true }  -- engine switches (ec27_Settings.ini: engine_*)
local frame_mode = 0   -- ev_frame_mode: 0 wrapper loop | 1 direct m.display_frame | 2 direct empty | 3 wrapper single call
local global_ref = {}          -- referee defaults from ec27_Settings.ini
local frame_count = 0

-- TEMPO MEMORY POINTERS
local object_addr
local game_speed_addr
local tempo_hook_ok = false
local speed_patch_ok = false

local R = nil                  -- referee API
local RS = nil                 -- realism API
local A = nil                  -- archive API { m, S, api }
local handlers = {}            -- captured event handlers: handlers[event] = { fn, fn, ... }

local PAGES = { "p1", "p2", "p3", "p4" }   -- translated via T()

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

local REF_KEYS = { "mode", "foul_thresh", "yellow_prob", "red_prob", "foul_severity",
                   "h40", "a40", "h60", "a60", "drunk_interval" }

--------------------------------------------------------------------------------
-- helpers
--------------------------------------------------------------------------------
local function pad(s, w)
    s = tostring(s)
    if #s >= w then return s:sub(1, w) end
    return s .. string.rep(" ", w - #s)
end

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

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
    if not ev_on.tempo_write then return end
    game_speed_addr = get_game_speed_addr()
    if game_speed_addr and tempo_val then
        local value = speed_value_from_game_speed(tempo_val)
        memory.write(game_speed_addr, memory.pack("d", value))
    end
end

--------------------------------------------------------------------------------
-- ini files  (ec27_Profiles.ini = presets, ec27_Settings.ini = global settings)
-- Presets:  [NAME] e1..e23   [NAME_ADV] Df*/Ob*   [NAME_REF] referee (optional)
--------------------------------------------------------------------------------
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
            if not string.match(current_section, "_ADV$") and not string.match(current_section, "_REF$") then
                table.insert(p_names, current_section)
            end
        elseif current_section then
            local k, v = string.match(line, "^%s*([%w_]+)%s*=%s*(.-)%s*$")
            if k and v and v ~= "" and k ~= "e24" and k ~= "e25" and k ~= "e26" and k ~= "e27" then
                if string.match(current_section, "_REF$") and k == "mode" then
                    t[current_section][k] = v
                else
                    t[current_section][k] = tonumber(v) or v
                end
            end
        end
    end
    f:close()

    if #p_names == 0 then table.insert(p_names, "DEFAULT") t.DEFAULT = {} end
    return t, p_names
end

local function snapshot_ref()
    local c = {}
    if R then for _, k in ipairs(REF_KEYS) do c[k] = R.CFG[k] end end
    return c
end

local function save_all_profiles()
    local f = io.open(profiles_file, "w")
    if not f then return false end
    f:write("; EC 27 Super Version 1.0 - league presets (By Emre Cakir)\n")
    f:write("; [NAME] gameplay | [NAME_ADV] advanced AI | [NAME_REF] referee (optional, otherwise ec27_Settings.ini)\n\n")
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

        local rf = profiles[name .. "_REF"]
        if rf and rf.mode then
            f:write(string.format("[%s_REF]\n", name))
            f:write(string.format("mode = %s\n", tostring(rf.mode)))
            f:write(string.format("foul_thresh = %.3f\n", tonumber(rf.foul_thresh) or 0.33))
            f:write(string.format("yellow_prob = %d\n", math.floor((tonumber(rf.yellow_prob) or 1050) + 0.5)))
            f:write(string.format("red_prob = %d\n", math.floor((tonumber(rf.red_prob) or 1000) + 0.5)))
            f:write(string.format("foul_severity = %d\n", math.floor((tonumber(rf.foul_severity) or 110) + 0.5)))
            f:write(string.format("h40 = %d\n", math.floor((tonumber(rf.h40) or 40) + 0.5)))
            f:write(string.format("a40 = %d\n", math.floor((tonumber(rf.a40) or 40) + 0.5)))
            f:write(string.format("h60 = %d\n", math.floor((tonumber(rf.h60) or 60) + 0.5)))
            f:write(string.format("a60 = %d\n", math.floor((tonumber(rf.a60) or 60) + 0.5)))
            f:write(string.format("drunk_interval = %d\n", math.floor((tonumber(rf.drunk_interval) or 12) + 0.5)))
            f:write("\n")
        end
    end
    f:close()
    return true
end

local function load_config()
    local f = io.open(config_file, "r")
    local prof = "PREMIER_LEAGUE"
    local rl = true
    local gref = {}
    if f then
        local content = f:read("*a")
        f:close()
        if content then
            local profile = string.match(content, "active_profile%s*=%s*([^\r\n]+)")
            if profile then
                profile = trim(profile)
                if profile ~= "" then prof = profile end
            end
            local r = string.match(content, "realism%s*=%s*(%d)")
            if r then rl = (r ~= "0") end
            local lg = string.match(content, "\nlang%s*=%s*(%a+)")
            if lg and valid_lang(lg:lower()) then lang = lg:lower() end
            local cs = string.match(content, "\ncharset%s*=%s*(%a+)")
            if cs and (cs:lower() == "utf8" or cs:lower() == "ascii") then charset = cs:lower() end
            for k, _ in pairs(ev_on) do
                local e = string.match(content, "ev_" .. k .. "%s*=%s*(%d)")
                if e then ev_on[k] = (e ~= "0") end
            end
            local fm = string.match(content, "ev_frame_mode%s*=%s*(%d)")
            if fm then frame_mode = tonumber(fm) end
            for _, k in ipairs({ "tempo", "referee", "realism", "archive" }) do
                local e = string.match(content, "engine_" .. k .. "%s*=%s*(%d)")
                if e then eng[k] = (e ~= "0") end
            end
            for _, k in ipairs(REF_KEYS) do
                local v = string.match(content, "ref_" .. k .. "%s*=%s*([^\r\n]+)")
                if v then
                    v = trim(v)
                    gref[k] = (k == "mode") and v or tonumber(v)
                end
            end
        end
    end
    return prof, rl, gref
end

local function save_config()
    local f = io.open(config_file, "w")
    if not f then return false end
    f:write("; EC 27 Super Version 1.0 - global settings (By Emre Cakir)\n")
    f:write("active_profile=" .. saved_profile .. "\n")
    f:write("realism=" .. (realism_on and "1" or "0") .. "\n")
    f:write("; overlay language: tr | en | es | ru   (NUM/ switches in game)\n")
    f:write("lang=" .. lang .. "\n")
    f:write("; overlay characters: ascii (safe, plain letters) | utf8 (native letters, needs a font that has them)  (NUM. switches in game)\n")
    f:write("charset=" .. charset .. "\n")
    f:write("; engine switches (1 = on, 0 = off) - for troubleshooting\n")
    f:write("engine_tempo=" .. (eng.tempo and "1" or "0") .. "\n")
    f:write("engine_referee=" .. (eng.referee and "1" or "0") .. "\n")
    f:write("engine_realism=" .. (eng.realism and "1" or "0") .. "\n")
    f:write("engine_archive=" .. (eng.archive and "1" or "0") .. "\n")
    f:write("; event switches (troubleshooting)\n")
    f:write("ev_frame_mode=" .. tostring(frame_mode) .. "\n")
    for _, k in ipairs({ "display_frame", "set_match_settings", "overlay", "key_down", "engine_events", "frame_wrapper", "tempo_write" }) do
        f:write("ev_" .. k .. "=" .. (ev_on[k] and "1" or "0") .. "\n")
    end
    f:write("; default referee (used by presets that have no [NAME_REF] section)\n")
    local g = global_ref
    f:write("ref_mode=" .. tostring(g.mode or "AUTO") .. "\n")
    f:write(string.format("ref_foul_thresh=%.3f\n", tonumber(g.foul_thresh) or 0.33))
    f:write(string.format("ref_yellow_prob=%d\n", math.floor((tonumber(g.yellow_prob) or 1050) + 0.5)))
    f:write(string.format("ref_red_prob=%d\n", math.floor((tonumber(g.red_prob) or 1000) + 0.5)))
    f:write(string.format("ref_foul_severity=%d\n", math.floor((tonumber(g.foul_severity) or 110) + 0.5)))
    f:write(string.format("ref_h40=%d\n", math.floor((tonumber(g.h40) or 40) + 0.5)))
    f:write(string.format("ref_a40=%d\n", math.floor((tonumber(g.a40) or 40) + 0.5)))
    f:write(string.format("ref_h60=%d\n", math.floor((tonumber(g.h60) or 60) + 0.5)))
    f:write(string.format("ref_a60=%d\n", math.floor((tonumber(g.a60) or 60) + 0.5)))
    f:write(string.format("ref_drunk_interval=%d\n", math.floor((tonumber(g.drunk_interval) or 12) + 0.5)))
    f:close()
    return true
end

--------------------------------------------------------------------------------
-- referee bridge
--------------------------------------------------------------------------------
local function mode_index(name)
    for i, nm in ipairs(R.MODES) do if nm == name then return i end end
    return nil
end

-- copy a referee preset (profile's [NAME_REF] or the global default) into the referee engine
local function load_ref_into_cfg(profile)
    if not R then return end
    local src = profiles[profile .. "_REF"] or global_ref or {}
    for _, k in ipairs(REF_KEYS) do
        local v = src[k]
        if v ~= nil then
            if k == "mode" then
                local i = mode_index(v)
                if i then R.CFG.mode = v; R.S.mode_idx = i end
            elseif tonumber(v) then
                R.CFG[k] = tonumber(v)
            end
        end
    end
    -- non-custom modes take their numbers from the referee engine's own mode table
    if R.CFG.mode ~= "AUTO" and R.CFG.mode ~= "CUSTOM" then R.load_defaults(R.CFG.mode) end
end

--------------------------------------------------------------------------------
-- gameplay (EC27 v2.1 logic, unchanged mapping)
--------------------------------------------------------------------------------
local function gameplay_set_match_settings(ctx, settings)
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

--------------------------------------------------------------------------------
-- overlay
--------------------------------------------------------------------------------
local W = 88
local function bar(ch) return "+" .. string.rep(ch or "-", W - 2) .. "+" end
local function row(s) return "| " .. upad(s, W - 4) .. " |" end

local function fmt_gp(val) return string.format("%7.3f", val) end

local function header(out)
    out[#out + 1] = bar("=")
    local left, right = "EC 27 SUPER VERSION  " .. m.version, "EC27 Gameplay Studio by Emre Cakir"
    out[#out + 1] = row(left .. string.rep(" ", W - 4 - #left - #right) .. right)
    out[#out + 1] = bar("-")
    local tabs = {}
    for i, key in ipairs(PAGES) do
        local nm = T(key)
        if i == page then tabs[#tabs + 1] = "[ " .. i .. " " .. nm .. " ]"
        else tabs[#tabs + 1] = "  " .. i .. " " .. nm .. "  " end
    end
    out[#out + 1] = row(table.concat(tabs, " ") .. string.rep(" ", 4) .. T("tabs_help") .. "  |  " .. lang:upper() .. "/" .. charset:upper())
    out[#out + 1] = bar("-")
    local rf_txt = R and (mode_name(R.CFG.mode) .. (R.S.active_type ~= R.CFG.mode and (" > " .. mode_name(R.S.active_type)) or "")) or "n/a"
    out[#out + 1] = row(upad(T("active") .. ": " .. D(saved_profile), 32) .. upad(T("preview") .. ": " .. D(selected_profile), 38) .. T("realism") .. ": " .. (realism_on and T("on") or T("off")))
    out[#out + 1] = row(upad(T("referee") .. ": " .. rf_txt, 46) .. T("status") .. ": " .. (infoText ~= "" and infoText or T("ready")))
    out[#out + 1] = bar("-")
end

local function page_gameplay(out)
    local p = profiles[selected_profile] or {}
    local adv_p = profiles[selected_profile .. "_ADV"] or {}
    local half = math.ceil(#param_list / 2)
    out[#out + 1] = row(upad("  " .. T("col1"), 46) .. "|   " .. T("col2"))
    out[#out + 1] = bar("-")
    for i = 1, half do
        local item1 = param_list[i]
        local mk1 = (i == edit_idx) and ">" or " "
        local ds1 = dirty[selected_profile .. item1.key] and "*" or " "
        local val1 = item1.is_adv and (adv_p[item1.key] or 0) or (p[item1.key] or 0)
        local s1 = mk1 .. " " .. upad(T(item1.key), 18) .. " " .. fmt_gp(val1) .. " " .. ds1
        local s2 = ""
        local idx2 = i + half
        local item2 = param_list[idx2]
        if item2 then
            local mk2 = (idx2 == edit_idx) and ">" or " "
            local ds2 = dirty[selected_profile .. item2.key] and "*" or " "
            local val2 = item2.is_adv and (adv_p[item2.key] or 0) or (p[item2.key] or 0)
            s2 = mk2 .. " " .. upad(T(item2.key), 18) .. " " .. fmt_gp(val2) .. " " .. ds2
        end
        out[#out + 1] = row(upad(s1, 46) .. "| " .. s2)
    end
    out[#out + 1] = bar("-")
    out[#out + 1] = row(T("help1"))
    out[#out + 1] = row(T("help2"))
end

local function ref_fmt(p)
    local v = R.CFG[p.key]
    if p.is_int then return string.format("%d", R.clamp_int(v, p.min, p.max)) end
    return string.format(p.fmt, v)
end

local function page_referee(out)
    if not R then out[#out + 1] = row(T("ref_na")); return end
    local S, C = R.S, R.CFG
    out[#out + 1] = row(upad(T("ref_mode"), 12) .. ": " .. mode_name(C.mode))
    out[#out + 1] = row("              " .. T("m_" .. C.mode))
    out[#out + 1] = row(upad(T("ref_match"), 12) .. ": " .. upad(mode_name(S.active_type), 14) .. " " .. T("ref_mood") .. ": " .. mood_t(S.live_mood) .. "   (" .. T("ref_swings") .. ": " .. tostring(S.swing_count) .. ")")
    out[#out + 1] = row(upad(T("ref_gates"), 12) .. ": " .. T("ref_foul") .. " " .. string.format("%2d/%2d", S.cur_h40, S.cur_a40) ..
        "   " .. T("ref_card") .. " " .. string.format("%2d/%2d", S.cur_h60, S.cur_a60) .. "   (" .. T("ref_gates_hint") .. ")")
    out[#out + 1] = row(upad(T("ref_engine"), 12) .. ": " .. (S.native_active and T("ref_native") or (T("ref_fallback") .. D(tostring(S.native_msg):sub(1, 50)))))
    out[#out + 1] = row(upad(T("ref_saved"), 12) .. ": " .. (profiles[selected_profile .. "_REF"] and ("[" .. D(selected_profile) .. "_REF] " .. T("ref_this_preset")) or T("ref_global")))
    out[#out + 1] = bar("-")
    for i, p in ipairs(R.UI_PROPS) do
        local mk = (i == S.sel_idx) and ">" or " "
        out[#out + 1] = row(mk .. " " .. upad(T(p.key), 26) .. string.format("%9s", ref_fmt(p)))
    end
    out[#out + 1] = bar("-")
    out[#out + 1] = row(T("ref_help1"))
    out[#out + 1] = row(T("ref_help2"))
end

local function page_archive(out)
    if not A or not A.S then out[#out + 1] = row(T("ar_na")); return end
    local S = A.S
    local reg = A.api.reg()
    local c = reg.active and reg.careers[reg.active] or nil
    local build = S.bd and (T("ok") .. " (" .. tostring(S.bd.n) .. ")") or T("ar_nobuild")
    out[#out + 1] = row(upad(T("ar_engine"), 13) .. ": " .. build .. "   " .. T("ar_auto") .. ": " .. (S.auto and T("on") or T("off")))
    if c then
        out[#out + 1] = row(upad(T("ar_career"), 13) .. ": " .. c.id .. (c.amb and " (?)" or "") .. "   " .. T("ar_since") .. " " .. A.api.dkey_str(c.since) ..
            "   " .. T("ar_season") .. ": " .. c.last_season .. "   " .. A.api.dkey_str(c.last_dkey))
    else
        out[#out + 1] = row(upad(T("ar_career"), 13) .. ": " .. T("ar_none"))
    end
    local last = (S.last_ts and S.last_ts > 0) and os.date("%Y-%m-%d %H:%M", S.last_ts) or "-"
    local code = S.code or "idle"
    out[#out + 1] = row(upad(T("ar_last"), 13) .. ": " .. last .. "   " .. T("ar_status") .. ": " .. T("ar_c_" .. code))
    out[#out + 1] = bar("-")
    out[#out + 1] = row(T("ar_seasons"))
    local shown = 0
    if c then
        for i = #c.sorder, 1, -1 do
            local lb = c.sorder[i]
            local se = c.seasons[lb]
            local st = se.sealed and T("ar_sealed") or (se.complete and T("ar_complete") or T("ar_live"))
            out[#out + 1] = row("  " .. upad(lb, 9) .. upad(st, 11) .. upad(se.comps .. " " .. T("ar_comps"), 14) ..
                upad(se.played .. " " .. T("ar_matches"), 18) .. A.api.dkey_str(se.first) .. " > " .. A.api.dkey_str(se.last))
            shown = shown + 1
            if shown >= 5 then break end
        end
    end
    for _ = shown + 1, 5 do out[#out + 1] = row("") end
    out[#out + 1] = bar("-")
    out[#out + 1] = row(T("ar_note1"))
    out[#out + 1] = row(T("ar_note2"))
    out[#out + 1] = row(T("ar_k1"))
    out[#out + 1] = row(T("ar_k2"))
end

local function page_system(out)
    local rs_hk, rs_build = "n/a", "n/a"
    if RS and RS.S then
        rs_hk = RS.S.hk and T("hook_active") or T("hook_inactive")
        rs_build = (RS.S.bd and RS.S.bd.n) and tostring(RS.S.bd.n) or T("unknown_build")
    elseif RS then rs_hk = T("hook_disabled") end
    local okt, nft = T("ok"), T("not_found")
    out[#out + 1] = row(T("sys_engines"))
    out[#out + 1] = row("  " .. upad(T("sys_gameplay"), 12) .. ": " .. T("sys_tempo_hook") .. " " .. (tempo_hook_ok and okt or nft) .. " | " .. T("sys_speed_patch") .. " " .. (speed_patch_ok and okt or nft))
    out[#out + 1] = row("  " .. upad(T("sys_referee"), 12) .. ": " .. ((R and R.S.native_active) and T("sys_native_active") or (T("sys_fallback") .. D(tostring(R and R.S.native_msg or "n/a"):sub(1, 50)))))
    out[#out + 1] = row("  " .. upad(T("sys_realism"), 12) .. ": " .. (realism_on and T("on") or T("off")) .. " | " .. rs_hk .. " | " .. rs_build)
    out[#out + 1] = bar("-")
    out[#out + 1] = row(upad(T("sys_files"), 11) .. " " .. T("sys_f1"))
    out[#out + 1] = row(string.rep(" ", 12) .. T("sys_f2"))
    out[#out + 1] = row(upad(T("sys_presets"), 11) .. ": " .. #profile_names .. " " .. T("sys_loaded") .. " | " .. T("sys_active") .. ": " .. D(saved_profile))
    out[#out + 1] = row(upad(T("lang_name"), 11) .. ": " .. lang:upper() .. "   (tr / en / es / ru, NUM/)   " .. T("charset_name") .. ": " .. T(charset == "ascii" and "cs_ascii" or "cs_utf8") .. "   (NUM.)")
    out[#out + 1] = bar("-")
    out[#out + 1] = row(upad(T("sys_keys"), 11) .. " " .. T("sys_k1"))
    out[#out + 1] = row(string.rep(" ", 12) .. T("sys_k2"))
    out[#out + 1] = row(upad(T("sys_embedded"), 11) .. " EC27 GamePlay 2.1 + Referee 1.0 + Realistic Score 1.2 + EC27 Archive 1.3")
end

function m.overlay_on(ctx)
    W = (lang == "ru") and 112 or ((lang == "es") and 104 or 94)
    local out = {}
    header(out)
    if page == 1 then page_gameplay(out)
    elseif page == 2 then page_referee(out)
    elseif page == 3 then page_system(out)
    else page_archive(out) end
    out[#out + 1] = bar("=")
    local txt = table.concat(out, "\n")
    return txt
end

--------------------------------------------------------------------------------
-- keys
--------------------------------------------------------------------------------
local function select_profile(delta)
    current_idx = ((current_idx - 1 + delta) % #profile_names) + 1
    selected_profile = profile_names[current_idx]
    load_ref_into_cfg(selected_profile)
    ref_dirty = false
    infoText = T("i_apply") .. D(selected_profile)
end

local function reload_all()
    profiles, profile_names = load_profiles()
    selected_profile = saved_profile
    current_idx = 1
    for i, name in ipairs(profile_names) do
        if name == saved_profile then current_idx = i break end
    end
    dirty = {}
    ref_dirty = false
    load_ref_into_cfg(selected_profile)
    infoText = T("i_reload")
end

local function apply_and_save()
    saved_profile = selected_profile
    if R and (ref_dirty or profiles[saved_profile .. "_REF"]) then
        profiles[saved_profile .. "_REF"] = snapshot_ref()
    end
    local prof_saved = save_all_profiles()
    local conf_saved = save_config()
    dirty = {}
    ref_dirty = false
    if R then
        load_ref_into_cfg(saved_profile)
        R.roll(R.S.current_match and R.S.current_match.home or 0, R.S.current_match and R.S.current_match.away or 0, false)
    end
    if prof_saved and conf_saved then
        infoText = T("i_saved") .. D(saved_profile)
    else
        infoText = T("i_err")
    end
end

local function toggle_realism()
    realism_on = not realism_on
    if RS and RS.S then
        RS.S.en = realism_on
        if RS.sy then RS.sy() end
    end
    save_config()
    infoText = T("i_realism") .. (realism_on and T("on") or T("off"))
end

local function adjust_param(dir)
    local p = profiles[selected_profile]
    local item = param_list[edit_idx]
    if item.is_adv then
        if not profiles[selected_profile .. "_ADV"] then profiles[selected_profile .. "_ADV"] = {} end
        local adv_p = profiles[selected_profile .. "_ADV"]
        adv_p[item.key] = (adv_p[item.key] or 0) + dir * item.step
    else
        p[item.key] = (p[item.key] or 0) + dir * item.step
        if item.key == "e1" then apply_tempo(p[item.key]) end
    end
    dirty[selected_profile .. item.key] = true
    infoText = T("i_adjusted") .. T(item.key) .. T("i_unsaved")
end

function m.key_down(ctx, vkey)
    local now = os.clock()
    if now - last_key_time < 0.15 then return end
    last_key_time = now

    -- global keys
    if vkey == 0x61 then page = ((page - 2) % #PAGES) + 1; return end        -- NUM1
    if vkey == 0x63 then page = (page % #PAGES) + 1; return end              -- NUM3
    if vkey == 0x67 and #profile_names > 0 then select_profile(-1); return end   -- NUM7
    if vkey == 0x69 and #profile_names > 0 then select_profile(1); return end    -- NUM9
    if vkey == 0x0D then apply_and_save(); return end                         -- ENTER
    if vkey == 0x60 then reload_all(); return end                             -- NUM0
    if vkey == 0x6A then toggle_realism(); return end                         -- NUM*
    if vkey == 0x6F then                                                      -- NUM/  language
        local idx = 1
        for i = 1, #LANGS do if LANGS[i] == lang then idx = i end end
        lang = LANGS[(idx % #LANGS) + 1]
        save_config()
        infoText = T("i_lang") .. lang:upper()
        return
    end
    if vkey == 0x6E then                                                      -- NUM.  charset
        charset = (charset == "ascii") and "utf8" or "ascii"
        save_config()
        infoText = T("i_charset") .. T(charset == "ascii" and "cs_ascii" or "cs_utf8")
        return
    end

    if page == 1 then
        if vkey == 0x68 then
            edit_idx = edit_idx > 1 and edit_idx - 1 or #param_list
        elseif vkey == 0x65 or vkey == 0x62 then
            edit_idx = edit_idx < #param_list and edit_idx + 1 or 1
        elseif vkey == 0x64 then adjust_param(-1)
        elseif vkey == 0x66 then adjust_param(1) end
        if vkey == 0x68 or vkey == 0x65 or vkey == 0x62 then infoText = T("i_editing") end
    elseif page == 4 and A then
        if vkey == 0x68 then                                                  -- NUM8  scan now
            A.api.scan_now()
            infoText = T("ar_scanned")
        elseif vkey == 0x65 then                                              -- NUM5  auto-save on/off
            local on = A.api.toggle_auto()
            infoText = T("ar_auto") .. ": " .. (on and T("on") or T("off"))
        end
    elseif page == 2 and R then
        -- map the suite's numpad keys to the referee engine's own key codes
        local map = { [0x68] = 0x39, [0x62] = 0x30, [0x64] = 0x64, [0x66] = 0x66,
                      [0x65] = 0x36, [0x6B] = 0x37, [0x6D] = 0x38 }
        local rk = map[vkey]
        if rk then
            R.S.last_key_time = 0
            R.m.key_down(ctx, rk)
            if vkey == 0x64 or vkey == 0x66 or vkey == 0x65 or vkey == 0x6D then ref_dirty = true end
            infoText = ref_info_t(R.S.info or "REFEREE")
        end
    end
end

--------------------------------------------------------------------------------
-- event dispatch
--------------------------------------------------------------------------------
local function add_handler(ev, fn)
    if not handlers[ev] then handlers[ev] = {} end
    table.insert(handlers[ev], fn)
end

local function make_proxy(ctx)
    local drop = { overlay_on = true, key_down = true }
    local capture = {}
    -- NOTE: Sider's Lua has no setmetatable -> plain table with copied fields
    local proxy = {}
    local fields = { "sider_dir", "home_team", "away_team", "is_simulated_match", "match_id", "match_leg", "tournament_id" }
    for i = 1, #fields do proxy[fields[i]] = ctx[fields[i]] end
    proxy.register = function(ev, fn)
        if not drop[ev] then capture[#capture + 1] = { ev, fn } end
    end
    return proxy, capture
end

local function host_display_frame(ctx)
    frame_count = frame_count + 1
    if frame_count >= 60 then
        frame_count = 0
        local v = profiles[saved_profile]
        if v and v.e1 then
            apply_tempo(v.e1)
        end
    end
end

local function host_set_match_settings(ctx, settings)
    gameplay_set_match_settings(ctx, settings)
end

-- IMPORTANT (found by live testing): Sider only runs handlers that are real fields of the module
-- table (m.display_frame etc.). Anonymous closures passed to ctx.register crash the game.
-- So each event gets a named dispatcher on `m` that calls every captured handler in order.
local function dispatch(ev, c, a, b, d, e)
    local list = handlers[ev]
    if list then
        for i = 1, #list do list[i](c, a, b, d, e) end
    end
end
function m.display_frame(ctx) dispatch("display_frame", ctx) end
function m.set_match_settings(ctx, settings) dispatch("set_match_settings", ctx, settings) end
function m.set_teams(ctx, home, away) dispatch("set_teams", ctx, home, away) end
function m.after_set_conditions(ctx, a, b, d) dispatch("after_set_conditions", ctx, a, b, d) end
function m.context_reset(ctx) dispatch("context_reset", ctx) end
local DISPATCHERS = { display_frame = true, set_match_settings = true, set_teams = true,
                      after_set_conditions = true, context_reset = true }

function m.init(ctx)
    profiles_file = ctx.sider_dir .. "modules\\ec27_Profiles.ini"
    config_file = ctx.sider_dir .. "modules\\ec27_Settings.ini"

    saved_profile, realism_on, global_ref = load_config()

    -- EC27 tempo hook + speed patch (original v2.1 code)
    if eng.tempo then
        local pattern1 = "\xf2\x0f\x5e\xce\x48\x8b\x01\xff\x50\x30"
        local loc1 = memory.search_process(pattern1)
        if loc1 then
            local signed_offset = memory.unpack("i32", memory.read(loc1 - 4, 4))
            object_addr = loc1 + signed_offset
            tempo_hook_ok = true
        end
        local pattern2 = "\x41\x0f\x28\xc9\xf2\x0f\x5e\xc8\xf2\x0f\x11\x4e\x38"
        local loc2 = memory.search_process(pattern2)
        if loc2 then memory.write(loc2 + 8, "\x90\x90\x90\x90\x90"); speed_patch_ok = true end
    end

    profiles, profile_names = load_profiles()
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

    -- embedded engines: referee first (its native judge hook), then the realism engine
    local proxy, capture = make_proxy(ctx)
    local ref_mod = eng.referee and __referee_engine() or nil
    if ref_mod and ref_mod.m then
        R = ref_mod
        ref_mod.m.init(proxy)
    end
    local rs_m, rs_S, rs_sy
    if eng.realism then rs_m, rs_S, rs_sy = __realism_engine() end
    if rs_m then
        RS = { m = rs_m, S = rs_S, sy = rs_sy }
        if rs_m.init then rs_m.init(proxy) end
        if rs_S then
            rs_S.en = realism_on
            if rs_sy then rs_sy() end
        end
    end
    local ar_m, ar_S, ar_api
    if eng.archive then ar_m, ar_S, ar_api = __archive_engine() end
    if ar_m then
        A = { m = ar_m, S = ar_S, api = ar_api }
        if ar_m.init then ar_m.init(proxy) end
    end
    for _, c in ipairs(capture) do add_handler(c[1], c[2]) end

    if R then
        load_ref_into_cfg(saved_profile)
        R.roll(0, 0, true)
    end

    -- host handlers (gameplay) + dispatchers
    add_handler("display_frame", host_display_frame)
    add_handler("set_match_settings", host_set_match_settings)
    for ev, list in pairs(handlers) do
        local key = (ev == "display_frame" or ev == "set_match_settings") and ev or "engine_events"
        if not DISPATCHERS[ev] then
            log("[EC27 Suite] WARNING: embedded engine registered unsupported event '" .. tostring(ev) .. "' (ignored)")
        elseif ev_on[key] then
            ctx.register(ev, m[ev])
        end
    end
    if ev_on.overlay then ctx.register("overlay_on", m.overlay_on) end
    if ev_on.key_down then ctx.register("key_down", m.key_down) end

    infoText = T("ready")
    log(string.format("[EC27 Super Version %s] events: frame=%s match=%s overlay=%s keys=%s", m.version,
        tostring(ev_on.display_frame), tostring(ev_on.set_match_settings), tostring(ev_on.overlay), tostring(ev_on.key_down)))
    log(string.format("[EC27 Super Version %s] ready | preset=%s | tempo=%s | referee=%s | realism=%s | archive=%s",
        m.version, saved_profile,
        eng.tempo and ((tempo_hook_ok and "hook" or "nohook") .. "/" .. (speed_patch_ok and "patch" or "nopatch")) or "DISABLED",
        (not eng.referee) and "DISABLED" or ((R and R.S.native_active) and "native" or "fallback"),
        (not eng.realism) and "DISABLED" or ((RS and RS.S and RS.S.hk) and "hooked" or "off"),
        (not eng.archive) and "DISABLED" or ((A and A.S and A.S.bd) and ("on/" .. tostring(A.S.bd.n)) or "no-build")))
end

return m
