#!/usr/bin/env python3
"""Turn fl27_world_archive.lua (v1.2, original scanner) into the embedded EC27 archive engine.
The RAM scanner itself is NOT touched: every change is an asserted, exact-text replacement."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))


def rep(s, old, new, count=1):
    assert s.count(old) == count, 'patch anchor not found %d time(s): %r (found %d)' % (count, old[:70], s.count(old))
    return s.replace(old, new)


def patch_archive(src):
    s = src
    core = open(os.path.join(HERE, 'archive_core.lua.in'), encoding='utf-8').read().replace('\r\n', '\n')

    s = rep(s, 'local _m = { version = "1.2" }', 'local _m = { version = "1.3" }')

    # 1. the core (career gate, sealing, scheduler helpers) goes right before the scanner
    s = rep(s, 'local function _scan_and_save(manual)\n', core + '\nlocal function _scan_and_save(manual)\n')

    # 2. throttle: configurable minimum gap (2 s in late season, 15 s otherwise)
    s = rep(s, 'if not manual and (now - _S.last_ts) < 15 then return end',
            'if not manual and (now - _S.last_ts) < (_S.min_gap or 15) then return end')

    # 3. status codes (translated by the suite overlay)
    s = rep(s, 'if manual then _S.status = "Master League memory not active yet (load a ML save first)" end',
            '_S.code = "no_ml"; if manual then _S.status = "Master League memory not active yet (load a ML save first)" end')
    s = rep(s, 'if manual then _S.status = "ML date unavailable (enter Master League menu first)" end',
            '_S.code = "no_date"; if manual then _S.status = "ML date unavailable (enter Master League menu first)" end')
    s = rep(s, 'if manual then _S.status = "Event table not found in RAM" end',
            '_S.code = "no_events"; if manual then _S.status = "Event table not found in RAM" end')

    # 3b. world check: only trust a world this scanner understands (no silent wrong data for other setups)
    s = rep(s, '''local function _tn(id)
    local nm = _DB[id] or _S.tn[id]
''', '''local function _tn(id)
    local nm
    if _S.foreign_names then nm = (_S.tn_mem and _S.tn_mem[id]) or _S.tn[id] or _DB[id]
    else nm = _DB[id] or _S.tn[id] end
''')
    s = rep(s, '''                        if not _DB[id] then _S.tn[id] = _cn(nm) end
''', '''                        _S.tn_mem = _S.tn_mem or {}
                        _S.tn_mem[id] = _cn(nm)
                        if not _DB[id] then _S.tn[id] = _cn(nm) end
''')
    s = rep(s, '''    if seen_any then _S.tml = true; _S.tm_st = st end
end
''', '''    if seen_any then _S.tml = true; _S.tm_st = st end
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
''')
    s = rep(s, '''    local total_valid, empty_chunks, ei_off = 0, 0, 0
''', '''    local total_valid, empty_chunks, ei_off = 0, 0, 0
    local n_ri, n_map, unk = 0, 0, {}
''')
    s = rep(s, '''                if ri > 0 then
                    local comp = _REG_TO_COMP[ri] or _REG_TO_COMP[ri % 1024]
                    if comp then
''', '''                if ri > 0 then
                    local comp = _REG_TO_COMP[ri] or _REG_TO_COMP[ri % 1024]
                    n_ri = n_ri + 1
                    if comp then n_map = n_map + 1 else unk[ri] = (unk[ri] or 0) + 1 end
                    if comp then
''')
    s = rep(s, '''    local gdate_str = string.format("%04d-%02d-%02d", y, m, d)
    local saved_str''', '''    _S.n_ri, _S.n_map = n_ri, n_map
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
    local saved_str''')

    # 4. the career gate, right after the played matches are sorted (before the matches json is built)
    s = rep(s, '''    table.sort(all_played, function(x, y2)
        if x.sd ~= y2.sd then return x.sd < y2.sd end
        return x.eid < y2.eid
    end)
    local mp = {}
''', '''    table.sort(all_played, function(x, y2)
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
''')

    # 5. writes: legacy root files (active career view) + the career's own folder
    s = rep(s, '''    local saved_season = _write_file(_S.out_dir, fname, table.concat(parts))
    local saved_matches = _write_file(_S.out_dir, mname, table.concat(mp))
''', '''    mp[1] = (mp[1]:gsub('"clubs":{$', gtag .. mtag .. '"clubs":{'))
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
''')
    s = rep(s, '        _S.status = string.format("OK! Saved %s + %s (%d comps, %d played matches)", fname, saved_matches and mname or "NO-MATCHES", c_count, p_sum)\n',
            '        _S.status = string.format("OK! Saved %s + %s (%d comps, %d played matches)", fname, saved_matches and mname or "NO-MATCHES", c_count, p_sum)\n        _S.code = "ok"\n        _S.scan_dk = y * 10000 + m * 100 + d\n')
    s = rep(s, '        _S.status = "ERROR: Cannot write to " .. _S.out_dir .. " or " .. _S.sd\n',
            '        _S.status = "ERROR: Cannot write to " .. _S.out_dir .. " or " .. _S.sd\n        _S.code = "err_write"\n')

    # 6. events: match flag, timer, api
    s = rep(s, '''function _m.after_set_conditions(ctx)
    if _S.auto then _scan_and_save(false) end
end

function _m.context_reset(ctx)
    if _S.auto then _scan_and_save(false) end
end
''', '''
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
''')

    # 7. init: registry path + timer registration
    s = rep(s, '    _S.out_dir = _S.sd .. "content\\\\world-archive"\n',
            '    _S.out_dir = _S.sd .. "content\\\\world-archive"\n    _REGF = _S.out_dir .. "\\\\careers\\\\careers.dat"\n')
    s = rep(s, '    ctx.register("context_reset", _m.context_reset)\n',
            '    ctx.register("context_reset", _m.context_reset)\n    ctx.register("display_frame", _m.display_frame)\n    ctx.register("set_teams", _m.set_teams)\n')

    assert s.rstrip().endswith('return _m')
    s = s.rstrip()[:-len('return _m')] + 'return _m, _S, _api\n'
    return s
