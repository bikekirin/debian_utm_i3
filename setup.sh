#!/bin/sh
# Debian 13 ARM64 + startx/i3 first-time setup helper.
set -eu

WITH_WEZTERM=0
for arg in "$@"; do
    case "$arg" in
        --with-wezterm) WITH_WEZTERM=1 ;;
        -h|--help)
            cat <<'EOF'
使い方: ./setup.sh [--with-wezterm]

一般ユーザーで実行してください。Debian 13 ARM64向けです。
  --with-wezterm  FlatpakとFlathub版WezTermもインストールします。
EOF
            exit 0
            ;;
        *) echo "不明なオプション: $arg" >&2; exit 2 ;;
    esac
done

if [ "$(id -u)" -eq 0 ]; then
    echo "rootではなく、普段ログインする一般ユーザーで実行してください。" >&2
    exit 1
fi

if [ ! -r /etc/os-release ]; then
    echo "/etc/os-releaseを読めません。Debian 13上で実行してください。" >&2
    exit 1
fi
. /etc/os-release
if [ "${ID:-}" != debian ] || [ "${VERSION_ID:-}" != 13 ]; then
    echo "このスクリプトはDebian 13向けです。検出: ${PRETTY_NAME:-不明}" >&2
    exit 1
fi
if ! command -v dpkg >/dev/null 2>&1 || [ "$(dpkg --print-architecture)" != arm64 ]; then
    echo "このスクリプトはARM64 (arm64)向けです。" >&2
    exit 1
fi
if ! command -v sudo >/dev/null 2>&1; then
    echo "sudoがありません。sudoを導入するか、READMEの手動手順を使ってください。" >&2
    exit 1
fi

sudo -v

BACKUP_DIR="$HOME/.config/debian-i3-setup/backups"
mkdir -p "$BACKUP_DIR"
backup_file() {
    file=$1
    if [ -e "$file" ] || [ -L "$file" ]; then
        stamp=$(date '+%Y%m%d-%H%M%S')
        base=$(basename "$file")
        cp -a "$file" "$BACKUP_DIR/${base}.${stamp}.bak"
        echo "バックアップ: $file -> $BACKUP_DIR/${base}.${stamp}.bak"
    fi
}

PACKAGES="xorg xinit i3 i3status dmenu xterm firefox-esr thunar neovim xinput im-config fcitx5-mozc fcitx5-frontend-gtk3 fcitx5-frontend-qt5 fonts-noto-cjk"
if [ "$WITH_WEZTERM" -eq 1 ]; then
    PACKAGES="$PACKAGES flatpak"
fi

echo "必要なDebianパッケージをインストールします..."
sudo apt-get update
# Intentional word splitting: PACKAGES is a whitespace-separated apt package list.
# shellcheck disable=SC2086
sudo apt-get install -y $PACKAGES

# Debian Xsession is used so im-config can set up the input-method environment.
backup_file "$HOME/.xinitrc"
cat > "$HOME/.xinitrc" <<'EOF'
#!/bin/sh
exec /etc/X11/Xsession
EOF
chmod 644 "$HOME/.xinitrc"

backup_file "$HOME/.xsession"
cat > "$HOME/.xsession" <<'EOF'
#!/bin/sh
exec i3
EOF
chmod 755 "$HOME/.xsession"

# Preserve user content while replacing only this script's managed block.
XSESSIONRC="$HOME/.xsessionrc"
backup_file "$XSESSIONRC"
TMP_FILE=$(mktemp)
if [ -f "$XSESSIONRC" ]; then
    sed '/^# >>> debian-i3-setup PATH >>>$/,/^# <<< debian-i3-setup PATH <<<$/{d;}' "$XSESSIONRC" > "$TMP_FILE"
fi
cat >> "$TMP_FILE" <<'EOF'
# >>> debian-i3-setup PATH >>>
export PATH="$HOME/.local/bin:$PATH"
# <<< debian-i3-setup PATH <<<
EOF
mv "$TMP_FILE" "$XSESSIONRC"
chmod 644 "$XSESSIONRC"

mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/natural-scroll.sh" <<'EOF'
#!/bin/sh
# UTM's virtual pointer devices may appear shortly after the X session starts.
sleep 3
for device in "QEMU QEMU USB Tablet" "QEMU QEMU USB Mouse"; do
    if xinput list --name-only 2>/dev/null | grep -Fxq "$device"; then
        xinput set-prop "$device" "libinput Natural Scrolling Enabled" 1 2>/dev/null || true
    fi
done
EOF
chmod 755 "$HOME/.local/bin/natural-scroll.sh"

I3_CONFIG="$HOME/.config/i3/config"
if [ -f "$I3_CONFIG" ]; then
    backup_file "$I3_CONFIG"
    TMP_FILE=$(mktemp)
    sed '/^# >>> debian-i3-setup natural scrolling >>>$/,/^# <<< debian-i3-setup natural scrolling <<<$/{d;}' "$I3_CONFIG" > "$TMP_FILE"
    cat >> "$TMP_FILE" <<'EOF'

# >>> debian-i3-setup natural scrolling >>>
exec --no-startup-id ~/.local/bin/natural-scroll.sh
# <<< debian-i3-setup natural scrolling <<<
EOF
    mv "$TMP_FILE" "$I3_CONFIG"
else
    echo "i3設定ファイルがまだありません。初回i3起動後に再実行すると、自然スクロールの自動設定を追加します。"
fi

# Let im-config select Fcitx5 for this user account.
im-config -n fcitx5

if [ "$WITH_WEZTERM" -eq 1 ]; then
    echo "Flathubをユーザー用に登録し、WezTermをインストールします..."
    flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    flatpak install --user --assumeyes flathub org.wezfurlong.wezterm
    cat > "$HOME/.local/bin/wezterm" <<'EOF'
#!/bin/sh
exec flatpak run org.wezfurlong.wezterm "$@"
EOF
    chmod 755 "$HOME/.local/bin/wezterm"
    if [ ! -e "$HOME/.wezterm.lua" ]; then
        cat > "$HOME/.wezterm.lua" <<'EOF'
local wezterm = require 'wezterm'

return {
  font_size = 12.0,
  hide_tab_bar_if_only_one_tab = true,
  use_ime = true,
}
EOF
    fi
fi

cat <<'EOF'

セットアップが完了しました。

次の手順:
  1. いったんログアウトし、startxでi3を起動し直してください。
  2. 初回起動でi3の設定作成画面が出たら画面の指示に従ってください。
  3. Fcitx5の設定画面を開き、入力メソッドとしてMozcを追加してください:
       fcitx5-config-qt
  4. 入力欄でCtrl+Spaceを押して日本語入力を確認します。

既存の設定ファイルのバックアップ先:
  ~/.config/debian-i3-setup/backups/

自然スクロールの設定は、このスクリプトを実行したユーザーのUTM仮想デバイス名に合わせています。
EOF
if [ "$WITH_WEZTERM" -eq 1 ]; then
    cat <<'EOF'

WezTermはMod+Dで「wezterm」と入力して起動できます。
Flatpak版からホーム内のファイルを編集・保存する必要がある場合は、READMEの権限に関する説明を読んでから追加設定を行ってください。
EOF
fi
