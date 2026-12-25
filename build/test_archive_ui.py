"""Whole suite (EC27.lua) with fake game memory: record a few seasons, then render the ARCHIVE page in 4 languages x 2 charsets."""
import lupa.luajit21 as lj, os, sys, shutil
l = lj.LuaRuntime(unpack_returned_tuples=True, encoding='utf-8')
base = os.path.abspath('simui'); shutil.rmtree(base, ignore_errors=True); os.makedirs(base + '/modules')
shutil.copy('sim/modules/ec27_Profiles.ini', base + '/modules/ec27_Profiles.ini')
open(base + '/modules/ec27_Settings.ini', 'w').write('active_profile=PREMIER_LEAGUE\nrealism=0\nlang=en\ncharset=ascii\nengine_tempo=0\nengine_referee=0\nengine_realism=0\nengine_archive=1\n')
for f in ('ec27_Profiles.ini', 'ec27_Settings.ini'):
    p = base + '/modules\\' + f
    if os.path.lexists(p): os.remove(p)
    os.symlink(base + '/modules/' + f, p)
fake = open('fakemem.lua.in', encoding='utf-8').read()
lua = r'''
local BASE, SHOW = ...
local rawopen = io.open
io.open = function(p, m) p = p:gsub("\\", "/"); local dir = p:match("^(.*)/[^/]*$")
    if dir and m:find("w") then os.execute("mkdir -p '" .. dir .. "'") end; return rawopen(p, m) end
local LOGS = {}
function log(s) LOGS[#LOGS + 1] = s end
''' + fake + r'''
local LF = loadfile
for _, n in ipairs({'setmetatable','getmetatable','pcall','xpcall','rawget','rawset','rawequal','require','package','load','loadstring','loadfile','dofile','select','next','coroutine','debug','collectgarbage'}) do _G[n] = nil end
local tc = 0
os.clock = function() tc = tc + 1 return tc end
memory = { search_process = function() return nil end, read = function() return "\0\0\0\0\0\0\0\0" end, write = function() end, pack = function() return "" end, unpack = function() return 0 end }
match = { stats = function() return nil end }
local reg = {}
local ctx = { sider_dir = BASE .. "/", register = function(ev, fn) reg[ev] = fn end }
local m = assert(LF(BASE .. "/../EC27.lua"))()
m.init(ctx)
local evs = {}
for k in pairs(reg) do evs[#evs + 1] = k end table.sort(evs)
print("events:", table.concat(evs, ","))
for i = 1, #LOGS do if LOGS[i]:find("EC27 Suite") then print("LOG", LOGS[i]) end end
local NOW = 1800000000
os.time = function() return NOW end
local function tick() NOW = NOW + 30; for _ = 1, 120 do reg.display_frame(ctx) end end
-- two seasons recorded through the real timer path (dispatchers)
make_league(1); DATE = { y = 2026, m = 9, d = 20 }; play_until(6, 1); tick()
DATE = { y = 2027, m = 6, d = 22 }; play_until(38, 1); tick()
make_league(2); DATE = { y = 2027, m = 10, d = 2 }; play_until(7, 2); tick()
local K = function(v) reg.key_down(ctx, v) end
local bad = 0
for _ = 1, 3 do K(0x63) end            -- page 4
for li = 1, 4 do
  for cs = 1, 2 do
    local s = reg.overlay_on(ctx)
    local w
    for line in s:gmatch("[^\n]+") do
      local n = #(line:gsub("[\128-\191]", ""))
      if not w then w = n elseif n ~= w then bad = bad + 1; print("WIDTH MISMATCH", n, w, line) end
    end
    if SHOW == "1" and cs == 1 then print(s) end
    K(0x6E)
  end
  K(0x6F)
end
print("mismatches:", bad)
-- keys on the archive page
K(0x65); print("after NUM5:", reg.overlay_on(ctx):match("[^\n]*ENGINE[^\n]*") or reg.overlay_on(ctx):match("[^\n]*MOTOR[^\n]*"))
K(0x65)
K(0x68)
print("after NUM8 status line:", reg.overlay_on(ctx):match("[^\n]*STATE[^\n]*") or "?")
return bad
'''
bad = l.execute(lua, base, sys.argv[1] if len(sys.argv) > 1 else "0")
sys.exit(1 if bad else 0)
