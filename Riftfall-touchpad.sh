#!/usr/bin/env bash
# Copyright (c) 2026 Blaine Bouvier
# SPDX-License-Identifier: CPAL-1.0
#
# The contents of this file are subject to the Common Public Attribution License Version 1.0
# (the "License"); you may not use this file except in compliance with the License. You may
# obtain a copy of the License at https://opensource.org/license/CPAL-1.0. The License is
# based on the Mozilla Public License Version 1.1 but Sections 14 and 15 have been added to
# cover use of software over a computer network and provide for limited attribution for the
# Original Developer. In addition, Exhibit A has been modified to be consistent with Exhibit
# B.
# Software distributed under the License is distributed on an "AS IS" basis, WITHOUT WARRANTY
# OF ANY KIND, either express or implied. See the License for the specific language governing
# rights and limitations under the License.
# The Original Code is Riftfall.
# The Original Developer is the Initial Developer.
# The Initial Developer of the Original Code is Blaine Bouvier. All portions of the code
# written by Blaine Bouvier are Copyright (c) 2026 Blaine Bouvier. All Rights Reserved.

# Optional GNOME launcher. The normal executable never writes desktop settings.
set -eu
cd -- "$(dirname -- "$0")"
if [[ -x ./Riftfall.x86_64 ]]; then
    game=(./Riftfall.x86_64)
elif [[ -x ./build/Riftfall.x86_64 ]]; then
    game=(./build/Riftfall.x86_64)
elif [[ -f project.godot ]] && command -v godot >/dev/null; then
    game=(godot --path .)
else
    echo "Cannot find Riftfall. Extract the entire Linux archive and check executable permissions." >&2
    exit 1
fi

schema=org.gnome.desktop.peripherals.touchpad
key=disable-while-typing
if [[ ${XDG_CURRENT_DESKTOP:-} != *GNOME* ]] || ! command -v gsettings >/dev/null; then
    echo "GNOME touchpad controls are unavailable. Starting Riftfall normally." >&2
    exec "${game[@]}" "$@"
fi

# A second launcher must not race the first one's restoration.
if [[ -n ${XDG_RUNTIME_DIR:-} ]] && command -v flock >/dev/null; then
    exec 9>"$XDG_RUNTIME_DIR/riftfall-touchpad.lock"
    flock -n 9 || { echo "The Riftfall touchpad launcher is already running." >&2; exit 1; }
fi

previous=$(gsettings get "$schema" "$key" 2>/dev/null || true)
if [[ "$previous" == false ]]; then
    exec "${game[@]}" "$@"
fi
if [[ "$previous" != true || $(gsettings writable "$schema" "$key") != true ]]; then
    echo "Cannot adjust the touchpad on this desktop. Starting Riftfall normally." >&2
    exec "${game[@]}" "$@"
fi

# Preserve an inherited desktop default when dconf can distinguish it from
# a preference explicitly saved by the user.
restore=(set "$schema" "$key" true)
if command -v dconf >/dev/null && value=$(dconf read "/org/gnome/desktop/peripherals/touchpad/$key") && [[ -z "$value" ]]; then
    restore=(reset "$schema" "$key")
fi

restore_touchpad() {
    if ! gsettings "${restore[@]}" || [[ $(gsettings get "$schema" "$key") != true ]]; then
        echo "Restore your touchpad with: gsettings set $schema $key true" >&2
    fi
}
stop_game() {
    if [[ -n ${child:-} ]]; then
        kill -TERM "$child" 2>/dev/null || true
        wait "$child" 2>/dev/null || true
    fi
    exit "$1"
}

trap restore_touchpad EXIT
trap 'stop_game 130' INT
trap 'stop_game 143' TERM
trap 'stop_game 129' HUP
if ! gsettings set "$schema" "$key" false; then
    echo "Could not enable touchpad motion while typing." >&2
fi
"${game[@]}" "$@" 9>&- &
child=$!
wait "$child"
