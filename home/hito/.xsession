#!/bin/sh
exec i3
xinput set-prop "QEMU QEMU USB Tablet" "libinput Natural Scrolling Enabled" 1
xinput set-prop "QEMU QEMU USB Mouse" "libinput Natural Scrolling Enabled" 1
export PATH="$HOME/.local/bin:$PATH"
