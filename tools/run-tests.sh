#!/bin/sh
# SPDX-FileCopyrightText: 2026 Kmux contributors
# SPDX-License-Identifier: CC0-1.0
#
# Runs CTest on a private session bus, in a private XDG_RUNTIME_DIR, with the
# offscreen platform. Arguments go to ctest, for example:
#
#   tools/run-tests.sh --test-dir build --output-on-failure
#
# The tests start Kmux windows that activate desktop portals on their bus. A
# private bus alone is not enough: xdg-document-portal mounts its FUSE file
# system at $XDG_RUNTIME_DIR/doc, and one started for the tests in the user's
# runtime directory takes the user's mount with it when the bus goes away,
# after which no Flatpak application starts. On the user's own bus the tests
# would also meet the running Kmux.

set -eu

runtime_dir=$(mktemp -d "${TMPDIR:-/tmp}/kmux-test-XXXXXX")
# Never recurse into a FUSE mount a portal may have left behind.
trap 'mountpoint -q "$runtime_dir/doc" || rm -rf "$runtime_dir"' EXIT

XDG_RUNTIME_DIR=$runtime_dir QT_QPA_PLATFORM=offscreen \
    dbus-run-session -- ctest "$@"
