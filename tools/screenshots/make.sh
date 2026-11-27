#!/bin/sh
# Renders the README screenshots from made-up entities (no real Home Assistant needed).
# Needs a desktop session; uses Qt 6's qml runner and your current colour scheme.
set -e
cd "$(dirname "$0")"
mkdir -p ../../docs/screenshots
/usr/lib/qt6/bin/qml demo.qml -- 2 ../../docs/screenshots/tiles.png
/usr/lib/qt6/bin/qml demo.qml -- 1 ../../docs/screenshots/control-centre.png
