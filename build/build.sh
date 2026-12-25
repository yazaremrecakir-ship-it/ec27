#!/bin/sh
# Builds ../ec27.lua from the original engines in src/ + host/i18n/archive sources, then runs the tests.
set -e
cd "$(dirname "$0")"
python3 build_ec27.py src EC27.lua
for t in test_archive_core test_archive_engine test_archive_ui; do python3 $t.py > /dev/null && echo "$t OK"; done
cp EC27.lua ../ec27.lua
