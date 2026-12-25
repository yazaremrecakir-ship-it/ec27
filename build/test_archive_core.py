"""Scenario tests for the archive career gate (pure logic of archive_core.lua.in, with the engine's own _sday)."""
import lupa.luajit21 as lj, os, re, shutil, json, sys
l = lj.LuaRuntime(unpack_returned_tuples=True, encoding='utf-8')
src = open('src/fl27_world_archive.lua', encoding='utf-8-sig').read()
md = re.search(r'local _MD = .*?\nend\n', src, re.S).group(0)           # _MD table + _sday (original code)
core = open('archive_core.lua.in', encoding='utf-8').read()
base = os.path.abspath('simarch')
shutil.rmtree(base, ignore_errors=True)
os.makedirs(base)
lua = r'''
local BASE = ...
local rawopen = io.open
io.open = function(p, m)
    p = p:gsub("\\", "/")
    local dir = p:match("^(.*)/[^/]*$")
    if dir and m:find("w") then os.execute("mkdir -p '" .. dir .. "'") end
    return rawopen(p, m)
end
local _S = { sd = BASE .. "/", out_dir = BASE .. "/content/world-archive" }
local function _jstr(s) return '"' .. s .. '"' end
local _COMPS = { { id = 9, kind = 'league', cat = 'uefa_fl27' }, { id = 400, kind = 'league', cat = 'world_fl27' } }
local function _mkdir(p) os.execute("mkdir -p '" .. p:gsub("\\", "/") .. "'") end
''' + md + core + r'''
_REGF = _S.out_dir .. "\\careers\\careers.dat"

-- build a played-match list: n matches on each of the first two days, plus 'extra' later matches
local function mk(seed, n, extra)
    local t = {}
    local id = 0
    local function add(m, d, k)
        id = id + 1
        t[#t + 1] = { cid = 9, sd = _sday(m, d), eid = id, m = m, d = d, h = 100 + (seed * 7 + k) % 50, a = 200 + (seed * 3 + k * 5) % 50,
                      gh = (seed + k) % 5, ga = (seed * 2 + k) % 4 }
    end
    for k = 1, n do add(7, 17, k) end
    for k = 1, n do add(7, 18, k) end
    for k = 1, extra do add(8, 1 + (k % 20), k + 100) end
    table.sort(t, function(a, b) if a.sd ~= b.sd then return a.sd < b.sd end return a.eid < b.eid end)
    return t
end
local out = {}
local function chk(name, cond, info) out[#out + 1] = { name, cond and true or false, tostring(info) } end

local function try(sy, y, m, d, seed, n, extra)
    local c, code, other = _gate(sy, y, m, d, mk(seed, n, extra), 50, 5)
    return c, code, other
end

-- A: fresh start in 2026/27 (3 Oct 2026)
local c, code = try(2026, 2026, 10, 3, 1, 5, 10)
chk("A fresh career c1", c and c.id == "c1", c and c.id or code)
_reg_save(); _write_index()
-- B: same career, later date
c, code = try(2026, 2026, 10, 10, 1, 5, 20)
chk("B same career c1", c and c.id == "c1", c and c.id or code)
-- C: too few matches -> wait
c, code = try(2026, 2026, 7, 20, 1, 1, 0)
chk("C wait_fp", c == nil and code == "wait_fp", code)
-- E1: older save of the same season -> older
c, code = try(2026, 2026, 9, 1, 1, 5, 5)
chk("E1 older ignored", c == nil and code == "older", code)
-- I: late season complete flag
c, code = try(2026, 2027, 6, 22, 1, 5, 40)
chk("I complete flag", c and c.seasons["2026/27"].complete == true, code)
-- D: next season, new fingerprint -> continuation of c1, previous sealed
c, code = try(2027, 2027, 7, 25, 2, 5, 10)
chk("D continuation c1", c and c.id == "c1" and c.seasons["2027/28"] and c.seasons["2026/27"].sealed, c and c.id or code)
-- E2: back in the sealed 2026/27 -> sealed
c, code = try(2026, 2027, 5, 1, 1, 5, 30)
chk("E2 sealed past", c == nil and code == "sealed", code)
-- F: brand-new career in 2026/27 with another fingerprint
c, code = try(2026, 2026, 9, 20, 9, 5, 10)
chk("F new career c2", c and c.id == "c2", c and c.id or code)
-- F2: c2 continues into 2027/28 (c1 already has 2027/28 -> only c2 is a candidate)
c, code = try(2027, 2027, 7, 30, 11, 5, 10)
chk("F2 c2 continues", c and c.id == "c2" and not c.amb, c and (c.id .. " amb=" .. tostring(c.amb)) or code)
-- F3: c1 keeps its own fingerprint in 2027/28
c, code = try(2027, 2027, 8, 20, 2, 5, 25)
chk("F3 c1 by fingerprint", c and c.id == "c1", c and c.id or code)
-- G: ambiguity: c1 and c2 both finish 2027/28, a third fp in 2028/29 -> picks the most recently scanned, flags it
c, code = try(2028, 2028, 7, 25, 21, 5, 10)
chk("G ambiguous flag", c and c.amb == true, c and (c.id .. " amb=" .. tostring(c.amb)) or code)
local picked = c and c.id
_reg_save(); _write_index()
-- H: reload registry from disk and check it is identical
local before = {}
for _, id in ipairs(_REG.order) do before[#before + 1] = id .. ":" .. #_REG.careers[id].sorder end
_REG = nil
_reg_load()
local after = {}
for _, id in ipairs(_REG.order) do after[#after + 1] = id .. ":" .. #_REG.careers[id].sorder end
chk("H reload identical", table.concat(before, ",") == table.concat(after, ","), table.concat(after, ","))
chk("H active kept", _REG.active == picked, tostring(_REG.active))
-- K: a brand-new career 3 can still be started after reload
c, code = try(2026, 2026, 10, 5, 33, 5, 10)
chk("K new career after reload", c and c.id == "c3", c and c.id or code)
_reg_save(); _write_index()

-- L: calendar-year leagues (cid 400) played early, then purged by the game at New Year: same career, no duplicate
local function mk2(seed, noise)
    local t = mk(seed, 5, 30)
    if noise then
        local id = 900
        for _, dd in ipairs({ 10, 11 }) do
            for k = 1, 8 do
                id = id + 1
                t[#t + 1] = { cid = 400, sd = _sday(7, dd), eid = id, m = 7, d = dd, h = 300 + k, a = 320 + k, gh = k % 3, ga = (k + 1) % 3 }
            end
        end
        table.sort(t, function(a, b) if a.sd ~= b.sd then return a.sd < b.sd end return a.eid < b.eid end)
    end
    return t
end
local nb = #_REG.order
local cA = _gate(2030, 2030, 11, 5, mk2(70, true), 60, 5)
local cB = _gate(2030, 2031, 1, 2, mk2(70, false), 40, 5)
chk("L same career after purge", cA and cB and cA.id == cB.id and #_REG.order == nb + 1, (cA and cA.id or "-") .. "/" .. (cB and cB.id or "-") .. " n=" .. #_REG.order)
-- M: a career saved with the old (v1) fingerprint is adopted and upgraded, not duplicated
_REG.n = _REG.n + 1
local lid = "c" .. _REG.n
_REG.careers[lid] = { id = lid, created = 1, since = 20310301, last_season = "2030/31", last_dkey = 20310301, last_scan = os.time() + 5, amb = false,
    seasons = { ["2030/31"] = { fp = "deadbeef", first = 20310301, last = 20310301, sealed = false, complete = false, played = 1, comps = 1, sy = 2030 } },
    sorder = { "2030/31" } }
_REG.order[#_REG.order + 1] = lid
local cM = _gate(2030, 2031, 3, 10, mk2(80, false), 70, 5)
chk("M v1 career adopted", cM and cM.id == lid and cM.seasons["2030/31"].fp:sub(1, 1) == "q", cM and (cM.id .. " fp=" .. cM.seasons["2030/31"].fp) or "nil")

-- N: the order of matches inside a day (event index) must not change the fingerprint
local function shuf(t, rot)
    local u = {}
    for i = 1, #t do u[i] = t[i] end
    for i = 1, #u do u[i].eid = (u[i].eid * 37 * rot) % 101 end
    table.sort(u, function(a, b) if a.sd ~= b.sd then return a.sd < b.sd end return a.eid < b.eid end)
    return u
end
local nbN = #_REG.order
local pN = {}
do
    local id = 0
    for _, dd in ipairs({ 20, 21 }) do
        for k = 1, 9 do
            id = id + 1
            pN[#pN + 1] = { cid = 9, sd = _sday(8, dd), eid = id, m = 8, d = dd, h = 500 + k, a = 520 + k, gh = k % 4, ga = (k * 3) % 3 }
        end
    end
end
local cN1 = _gate(2030, 2031, 4, 2, shuf(pN, 3), 50, 5)
local cN2 = _gate(2030, 2031, 4, 9, shuf(pN, 19), 55, 5)
chk("N same fp whatever the event order", cN1 and cN2 and cN1.id == cN2.id and #_REG.order == nbN + 1, (cN1 and cN1.id or "-") .. "/" .. (cN2 and cN2.id or "-") .. " n=" .. #_REG.order)

return out
'''
res = l.execute(lua, base)
fail = 0
for k in range(1, len(res) + 1):
    n, ok, info = res[k][1], res[k][2], res[k][3]
    print(('PASS' if ok else 'FAIL'), n, '->', info)
    fail += (not ok)
idx = json.load(open(base + '/content/world-archive/careers/index.json', encoding='utf-8'))
print('index.json ok: careers =', [(c['id'], c['last_season'], len(c['seasons']), c['ambiguous']) for c in idx['careers']], 'active', idx['active'])
print('registry file:\n' + open(base + '/content/world-archive/careers/careers.dat').read())
sys.exit(1 if fail else 0)
