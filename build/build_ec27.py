#!/usr/bin/env python3
"""Compose EC27.lua = host + embedded referee engine + embedded realism engine (originals, not rewritten)."""
import sys, re, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from archive_patch import patch_archive
A = sys.argv[1]   # dir with the original files
out = sys.argv[2]
rd = lambda p: open(p, encoding='utf-8-sig').read().replace('\r\n', '\n')

ref = rd(f'{A}/fl27_referee.lua')
a = 'S.ini_path = sd .. "modules\\\\fl27_referee.ini"'
assert ref.count(a) == 1, 'referee ini path line not found'
ref = ref.replace(a, 'S.ini_path = ""  -- EC27 Suite: referee presets live in ec27_Profiles.ini / ec27_Settings.ini')
assert ref.rstrip().endswith('return m')
ref = ref.rstrip()[:-len('return m')] + '''return {
    m = m, CFG = CFG, S = S, MODES = MODES, MODE_DESC = MODE_DESC, MODE_DEFAULTS = MODE_DEFAULTS, UI_PROPS = UI_PROPS,
    roll = roll_match_referee, drunk = trigger_drunk_swing, load_defaults = load_mode_defaults,
    clamp_int = clamp_int, clamp_f = clamp_f,
}
'''

rs = rd(f'{A}/realism-score.lua')
assert rs.rstrip().endswith('return _m')
rs = rs.rstrip()[:-len('return _m')] + 'return _m, _S, _sy\n'

ar = patch_archive(rd(f'{A}/fl27_world_archive.lua'))
host = rd('host.lua.in')
assert host.count('--@@REFEREE@@') == 1 and host.count('--@@REALISM@@') == 1 and host.count('--@@ARCHIVE@@') == 1
host = host.replace('--@@REFEREE@@', ref).replace('--@@REALISM@@', rs).replace('--@@ARCHIVE@@', ar)
assert host.count('--@@I18N@@') == 1
host = host.replace('--@@I18N@@', rd('i18n.lua.in'))
open(out, 'w', encoding='utf-8', newline='').write(host.replace('\n', '\r\n'))
print('built', out, len(host), 'chars')
