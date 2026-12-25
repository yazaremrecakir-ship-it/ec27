"""End-to-end test of the patched archive engine against a FAKE game memory (no real game needed):
real scanner code + career gate + timer, driven through the same events Sider would call."""
import lupa.luajit21 as lj, os, shutil, json, sys
from archive_patch import patch_archive
l = lj.LuaRuntime(unpack_returned_tuples=True, encoding='utf-8')
src = patch_archive(open('src/fl27_world_archive.lua', encoding='utf-8-sig').read().replace('\r\n', '\n'))
base = os.path.abspath('simeng'); shutil.rmtree(base, ignore_errors=True); os.makedirs(base)
lua = r'''
local BASE, SRC = ...
local rawopen = io.open
io.open = function(p, m) p = p:gsub("\\", "/"); local dir = p:match("^(.*)/[^/]*$")
    if dir and m:find("w") then os.execute("mkdir -p '" .. dir .. "'") end; return rawopen(p, m) end
local LOGS = {}
function log(s) LOGS[#LOGS + 1] = s end

-- ---------------- fake game memory ----------------
local BS = 0x140000000
local G  = 21719648                      -- CPY signature offset
local SIG = "\072\139\005\169\243\036\002\195"
local INS_DISP = 0x0224F3A9
local OW = 0x200000000                   -- owner object
local ST = 0x300000000                   -- state object (the "Master League" state)
local DT, EV = 0x1642A1C, 0xE9FF08       -- native layout offsets
local EVS = 596
local DATE = { y = 2026, m = 7, d = 1 }
local EVT = {}                           -- event index -> {ri, played, mon, day, h, a, gh, ga}
local NEV = 0
local function w32(v) v = v % 4294967296; return string.char(v % 256, math.floor(v / 256) % 256, math.floor(v / 65536) % 256, math.floor(v / 16777216) % 256) end
local function w64(v) return w32(v) .. w32(math.floor(v / 4294967296)) end
local function ev_rec(i)
    local e = EVT[i]
    local b = {}
    for k = 1, EVS do b[k] = 0 end
    local function put(o, s) for k = 1, #s do b[o + k] = s:byte(k) end end
    put(0, w32(i))
    if e then
        put(4, w32(e.ri + (e.played and 1073741824 or 0)))
        b[11] = e.mon; b[12] = e.day
        put(20, w32(e.h * 16384)); put(24, w32(e.a * 16384))
        b[29] = e.gh; b[32] = e.ga
    else
        put(0, w32(0))
    end
    local t = {}
    for k = 1, EVS, 64 do t[#t + 1] = string.char(unpack(b, k, math.min(k + 63, EVS))) end
    return table.concat(t)
end
local function readmem(a, n)
    local out
    if a >= BS + G and a + n <= BS + G + 8 then out = SIG:sub(a - (BS + G) + 1, a - (BS + G) + n)
    elseif a == BS + G + 7 + INS_DISP and n == 8 then out = w64(OW)
    elseif a == OW + 0x48 and n == 8 then out = w64(ST)
    elseif a == ST + DT + 8 and n == 4 then out = string.char(DATE.y % 256, math.floor(DATE.y / 256), DATE.m, DATE.d)
    elseif a >= ST + EV and a < ST + EV + 13000 * EVS then
        local first = math.floor((a - (ST + EV)) / EVS); local cnt = math.floor(n / EVS)
        if (a - (ST + EV)) % EVS == 0 and n % EVS == 0 then
            local t = {}
            for i = first, first + cnt - 1 do
                if i <= NEV then t[#t + 1] = ev_rec(i) else t[#t + 1] = string.rep("\0", EVS) end
            end
            out = table.concat(t)
        end
    end
    if not out then out = string.rep("\0", n) end
    return out
end
ffi = {
    cdef = function() end,
    new = function(t, n) if t:find("size_t") then return { [0] = 0 } else return { s = "" } end end,
    cast = function(t, v) return v end,
    string = function(buf, n) return buf.s end,
    C = {
        _wa11_gmh = function() return BS end, _wa11_gcp = function() return 1 end,
        _wa11_rpm = function(p, addr, buf, n, got) buf.s = readmem(addr, n); got[0] = n; return 1 end,
        _wa11_mkdirA = function(p) os.execute("mkdir -p '" .. p:gsub("\\", "/") .. "'") end,
        _wa11_mkdirW = function() end, _wa11_mb2wc = function() return 0 end,
    },
}
local f = assert(loadstring(SRC))
local m, S, api = f()
local handlers = {}
local ctx = { sider_dir = BASE .. "/", register = function(ev, fn) handlers[ev] = fn end }
m.init(ctx)

-- ---------------- helpers to drive a Master League ----------------
local function make_league(seed)         -- 20-team Premier League, double round robin, 38 match days
    EVT = {}; NEV = 0
    local teams = {}
    for i = 1, 20 do teams[i] = 100 + i end
    local idx = 0
    for md = 1, 38 do
        for k = 1, 10 do
            idx = idx + 1
            local h, a = teams[(k + md) % 20 + 1], teams[(k * 3 + md * 7 + seed) % 20 + 1]
            if h == a then a = teams[(k * 3 + md * 7 + seed + 1) % 20 + 1] end
            local day = 8 + (md - 1) * 7                  -- one match day per week from 8 Aug
            local mon = 8 + math.floor(day / 31); local dd = day % 31 + 1
            local yr_m = mon > 12 and mon - 12 or mon
            EVT[idx] = { ri = 17, played = false, mon = yr_m, day = dd, h = h, a = a, gh = 0, ga = 0, md = md, seed = seed }
        end
    end
    NEV = idx
end
local function play_until(md_done, seed)
    for i = 1, NEV do
        local e = EVT[i]
        e.played = e.md <= md_done
        if e.played then e.gh = (i * 7 + e.seed) % 5; e.ga = (i * 3 + e.seed) % 4 end
    end
end
local function tick(n) for _ = 1, (n or 120) do m.display_frame(ctx) end end
local function code() return S.code end
local R = {}
local function rec(name, cond, info) R[#R + 1] = { name, cond and true or false, tostring(info) } end

-- 1. not in a Master League yet (date unreadable) -> nothing happens
DATE = { y = 0, m = 0, d = 0 }
tick()
rec("no ML -> idle", S.code == nil, S.code)

-- 2. a career starts: first days of the season, few matches -> waits
make_league(1); DATE = { y = 2026, m = 8, d = 9 }; play_until(1, 1)
S.last_ts = 0; tick()
rec("early season waits for fingerprint", S.code == "wait_fp", S.code)

-- 3. a week later enough matches -> c1 recorded
DATE = { y = 2026, m = 9, d = 20 }; play_until(6, 1)
S.last_ts = 0; tick()
rec("timer scan writes c1", S.code == "ok", S.code)
-- 4. same date again: no re-scan (still ok, no new write)
local ts1 = S.last_ts
tick()
rec("same date is not rescanned", S.last_ts == ts1, "")
-- 5. match flag blocks timer; after_set_conditions scans at match start
S.in_match = true; DATE = { y = 2026, m = 9, d = 27 }; play_until(7, 1); S.last_ts = 0
tick()
rec("timer idle while a match runs", S.last_ts == 0, S.last_ts)
S.in_match = false
handlers.context_reset(ctx)
rec("context_reset scans after the match", S.code == "ok" and S.last_ts > 0, S.code)
-- 6. simulate far ahead in the menus (timer only)
for _, dd in ipairs({ { 2026, 12, 20, 16 }, { 2027, 3, 14, 28 }, { 2027, 6, 22, 38 } }) do
    DATE = { y = dd[1], m = dd[2], d = dd[3] }; play_until(dd[4], 1); S.last_ts = 0; tick()
end
local reg = api.reg()
local c1 = reg.careers["c1"]
rec("late season marks complete", c1 and c1.seasons["2026/27"] and c1.seasons["2026/27"].complete, c1 and c1.last_dkey)
-- 7. next season: new league content -> c1 continues, 2026/27 sealed
make_league(2); DATE = { y = 2027, m = 10, d = 2 }; play_until(7, 2); S.last_ts = 0; tick()
rec("new season continues c1 + seals the past", reg.careers["c1"].seasons["2027/28"] and reg.careers["c1"].seasons["2026/27"].sealed, S.code)
-- 8. loading an old save inside the sealed season is ignored
make_league(1); DATE = { y = 2027, m = 2, d = 14 }; play_until(26, 1); S.last_ts = 0; S.scan_dk = nil; tick()
rec("old save in a sealed season is ignored", S.code == "sealed", S.code)
-- 9. a brand-new Master League (different results) starts c2
make_league(5); DATE = { y = 2026, m = 9, d = 20 }; play_until(6, 5); S.last_ts = 0; S.scan_dk = nil; tick()
rec("different Master League becomes c2", S.code == "ok" and reg.active == "c2", tostring(reg.active) .. "/" .. tostring(S.code))
-- 10. manual scan works through the api
api.scan_now()
rec("manual scan", S.code == "ok" or S.code == "older", S.code)
-- 10b. the player's own matches: one really played (many frames), one simulated (few frames)
DATE = { y = 2026, m = 9, d = 27 }; play_until(7, 5)
handlers.set_teams(ctx, 101, 102); handlers.after_set_conditions(ctx)
for _ = 1, 3700 do m.display_frame(ctx) end
S.last_ts = 0; handlers.context_reset(ctx)
DATE = { y = 2026, m = 9, d = 28 }
handlers.set_teams(ctx, 103, 104); handlers.after_set_conditions(ctx)
for _ = 1, 40 do m.display_frame(ctx) end
S.last_ts = 0; handlers.context_reset(ctx)
local mf = io.open(BASE .. "/content/world-archive/careers/" .. api.reg().active .. "/mine.dat", "rb")
local mtxt = mf and mf:read("*a") or ""
if mf then mf:close() end
rec("mine.dat has the played match", mtxt:find("2026%-09%-27|101|102|1|", 1) ~= nil, mtxt:gsub("\n", " ; "))
rec("mine.dat has the simulated match", mtxt:find("2026%-09%-28|103|104|0|", 1) ~= nil, "")
local jf = io.open(BASE .. "/content/world-archive/matches_2026_27.json", "rb")
local jt = jf and jf:read("*a") or ""
if jf then jf:close() end
rec("matches json carries mine[]", jt:find('"mine":%[%["2026%-09%-27",101,102,1%]', 1) ~= nil, jt:match('"mine":%b[]') or "none")
-- 11. a world this scanner does not understand (unknown competitions) -> nothing is written
local before = api.reg().active
make_league(9); for i = 1, NEV do EVT[i].ri = 1500 end
DATE = { y = 2026, m = 9, d = 25 }; play_until(6, 9); S.last_ts = 0; S.scan_dk = nil; S.min_gap = 0
local nfiles_before = 0
m.key_down(ctx, 0)
tick()
api.scan_now()
rec("unknown world is refused", S.code == "foreign", S.code)
rec("refusal does not touch the registry", api.reg().active == before, tostring(api.reg().active))
local fmt = {}
for _, line in ipairs(LOGS) do if line:find("EC27 archive") or line:find("fl27_world_archive") then fmt[#fmt + 1] = line end end
return R, table.concat(fmt, "\n")
'''
res, logs = l.execute(lua, base, src)
fail = 0
for k in range(1, len(res) + 1):
    n, ok, info = res[k][1], res[k][2], res[k][3]
    print(('PASS' if ok else 'FAIL'), n, '->', info); fail += (not ok)
print('--- engine log (tail) ---'); print('\n'.join(logs.split('\n')[-6:]))
wa = base + '/content/world-archive'
for root, ds, fs in os.walk(wa):
    for f in sorted(fs):
        p = os.path.join(root, f); print(os.path.relpath(p, base), os.path.getsize(p))
for p in ('careers/index.json',):
    json.load(open(wa + '/' + p, encoding='utf-8'))
for f in os.listdir(wa + '/careers/c1'):
    if f.endswith('.json'):
        d = json.load(open(wa + '/careers/c1/' + f, encoding='utf-8'))
        print(f, 'career=', d.get('career'), 'complete=', d.get('complete'), 'game_date=', d.get('game_date'), 'matches=', len(d.get('matches', [])) if 'matches' in d else '-')
print('index:', json.load(open(wa + '/careers/index.json'))['careers'][0]['seasons'])
sys.exit(1 if fail else 0)
