# Autostart X (i3) on tty1 login
# LightDMを使うため無効化（2026-12-27）。tty1自動ログインに戻す場合はコメントを外す。
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    # exec startx
    :
fi


# Added by Antigravity CLI installer
export PATH="/home/hito/.local/bin:$PATH"
