#!/bin/sh
export PATH="$HOME/.local/bin:$PATH"
xinput set-prop "QEMU QEMU USB Tablet" "libinput Natural Scrolling Enabled" 1 2>/dev/null || true
xinput set-prop "QEMU QEMU USB Mouse" "libinput Natural Scrolling Enabled" 1 2>/dev/null || true
exec i3
