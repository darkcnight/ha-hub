#!/bin/sh
# Runs the frosted-style tests: node for brightness.js, Qt Quick Test for the QML.
# Uses the Qt 6 qmltestrunner; the one on PATH is Qt 5 and cannot load these files.
set -e
cd "$(dirname "$0")/.."
mkdir -p build/snapshots
node --test tests/js/*.test.js
if ls tests/qml/tst_*.qml >/dev/null 2>&1; then
    QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests/qml
fi
