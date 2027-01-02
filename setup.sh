#!/bin/sh
# Debian 13 ARM64 + startx/i3 first-time setup & recovery helper.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WITH_WEZTERM=0
RESTORE_ONLY=0
SKIP_RESTORE=0
WITH_AUTOLOGIN=0
WITH_LIGHTDM=0
USE_SYMLINK=1 # デフォルトで双方向シンボリックリンクを使用

for arg in "$@"; do
    case "$arg" in
        --with-wezterm) WITH_WEZTERM=1 ;;
        --autologin|--with-autologin) WITH_AUTOLOGIN=1 ;;
        --with-lightdm) WITH_LIGHTDM=1 ;;
        --restore-only|--restore) RESTORE_ONLY=1 ;;
        --skip-restore) SKIP_RESTORE=1 ;;
        --copy) USE_SYMLINK=0 ;;
        --symlink) USE_SYMLINK=1 ;;
        -h|--help)
            cat <<'EOF'
使い方: ./setup.sh [オプション]

一般ユーザーで実行してください。Debian 13 ARM64向けです。
  --with-wezterm  FlatpakとFlathub版WezTermもインストールします。
  --autologin     tty1で現在の一般ユーザーを自動ログインさせます。
  --with-lightdm  LightDMを入れ、ユーザー名表示・tty1自動ログイン無効化・startx無効化・portal/waybar設定を行います（--autologinとは併用不可）。
  --restore-only  パッケージのインストールをスキップし、設定ファイルのリンク（リカバリー）のみ実行します（--with-weztermとは併用不可）。
  --copy          シンボリックリンクではなく実体コピーを行います（デフォルトはシンボリックリンク）。
  --symlink       ホームディレクトリとリポジトリファイルを双方向シンボリックリンクで接続します（デフォルト）。
  --skip-restore  設定ファイルのリンク・書き戻しをスキップします。
EOF
            exit 0
            ;;
        *) echo "不明なオプション: $arg" >&2; exit 2 ;;
    esac
done

if [ "$WITH_LIGHTDM" -eq 1 ] && [ "$WITH_AUTOLOGIN" -eq 1 ]; then
    echo "--with-lightdm と --autologin は併用できません。" >&2
    exit 2
fi

if [ "$RESTORE_ONLY" -eq 1 ] && [ "$WITH_WEZTERM" -eq 1 ]; then
    echo "--restore-only と --with-wezterm は併用できません。" >&2
    echo "--restore-only はパッケージを入れないため、WezTermはインストールされません。" >&2
    echo "再インストール時は ./setup.sh --with-wezterm --with-lightdm を実行してください。" >&2
    exit 2
fi

if [ "$RESTORE_ONLY" -eq 1 ] && [ "$SKIP_RESTORE" -eq 1 ]; then
    echo "--restore-only と --skip-restore は併用できません。" >&2
    exit 2
fi

if [ "$(id -u)" -eq 0 ]; then
    echo "rootではなく、普段ログインする一般ユーザーで実行してください。" >&2
    exit 1
fi

BACKUP_DIR="$HOME/.config/debian-i3-setup/backups"
mkdir -p "$BACKUP_DIR"

backup_file() {
    file=$1
    if [ -e "$file" ] || [ -L "$file" ]; then
        stamp=$(date '+%Y%m%d-%H%M%S')
        rel_path="${file#$HOME/}"
        safe_name=$(echo "$rel_path" | tr '/' '_')
        cp -a "$file" "$BACKUP_DIR/${safe_name}.${stamp}.bak"
        echo "  バックアップ: $file -> $BACKUP_DIR/${safe_name}.${stamp}.bak"
    fi
}

find_dotfiles_dir() {
    if [ -d "$SCRIPT_DIR/home/$USER" ]; then
        echo "$SCRIPT_DIR/home/$USER"
    elif [ -d "$SCRIPT_DIR/home/hito" ]; then
        echo "$SCRIPT_DIR/home/hito"
    elif [ -d "$SCRIPT_DIR/home" ] && [ -d "$SCRIPT_DIR/home/.config" ]; then
        echo "$SCRIPT_DIR/home"
    else
        echo ""
    fi
}

restore_dotfiles() {
    src_dir=$(find_dotfiles_dir)
    if [ -z "$src_dir" ] || [ ! -d "$src_dir" ]; then
        echo "注意: 書き戻し対象の dotfiles ディレクトリが見つかりません。スキップします。"
        return 0
    fi

    echo "=========================================="
    if [ "$USE_SYMLINK" -eq 1 ]; then
        echo "設定ファイルをシンボリックリンクで接続します (双方向同期)"
    else
        echo "設定ファイルをコピーします"
    fi
    echo "ソース (実体): $src_dir"
    echo "ターゲット:     $HOME"
    echo "=========================================="

    find "$src_dir" -type f | sort | while IFS= read -r src_file; do
        rel_path="${src_file#$src_dir/}"
        target_file="$HOME/$rel_path"

        # シンボリックリンクモード
        if [ "$USE_SYMLINK" -eq 1 ]; then
            # 既に正しいリンク先を指している場合はスキップ
            if [ -L "$target_file" ] && [ "$(readlink -f "$target_file" 2>/dev/null)" = "$(readlink -f "$src_file" 2>/dev/null)" ]; then
                echo "  既にリンク済み (スキップ): $rel_path"
                continue
            fi

            # 既存の通常ファイルや別リンクがある場合はバックアップして削除
            if [ -e "$target_file" ] || [ -L "$target_file" ]; then
                backup_file "$target_file"
                rm -rf "$target_file"
            fi

            mkdir -p "$(dirname "$target_file")"
            ln -s "$src_file" "$target_file"
            echo "  リンク作成: ~/$rel_path -> $src_file"

        # コピーモード (--copy 指定時)
        else
            if [ -f "$target_file" ] && cmp -s "$src_file" "$target_file"; then
                echo "  変更なし (スキップ): $rel_path"
                continue
            fi

            backup_file "$target_file"
            mkdir -p "$(dirname "$target_file")"
            cp -a "$src_file" "$target_file"
            echo "  コピー完了: $rel_path"

            case "$rel_path" in
                .xsession|.xinitrc|.icewm/startup|*.sh)
                    chmod 755 "$target_file"
                    ;;
                *)
                    chmod 644 "$target_file" 2>/dev/null || true
                    ;;
            esac
        fi
    done

    # セッション保存・復元スクリプトは実行権限が必要
    # （シンボリックリンク配置では権限が付け直されないため）
    for s in session-save.sh session-restore.sh; do
        if [ -f "$HOME/.local/bin/$s" ]; then
            chmod 755 "$HOME/.local/bin/$s"
        fi
    done
    # IceWMのstartupも実行権限が必要（home/hito/.icewm/startupをリンク配置）
    if [ -f "$HOME/.icewm/startup" ]; then
        chmod 755 "$HOME/.icewm/startup"
    fi

    echo "設定ファイルの反映が完了しました。"
}

configure_autologin() {
    if [ ! -x /sbin/agetty ]; then
        echo "注意: /sbin/agetty が見つからないため、自動ログインを設定できません。"
        return 1
    fi

    override_dir="/etc/systemd/system/getty@tty1.service.d"
    override_file="$override_dir/override.conf"

    echo "tty1の自動ログインを設定します..."
    sudo mkdir -p "$override_dir"
    sudo tee "$override_file" >/dev/null <<EOF
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin $USER --noclear %I \$TERM
EOF
    sudo systemctl daemon-reload
    echo "  tty1で $USER を自動ログインするよう設定しました。再起動後に適用されます。"
}

configure_lightdm() {
    echo "LightDMを設定します..."
    sudo apt-get install -y lightdm lightdm-gtk-greeter accountsservice upower xdg-desktop-portal xdg-desktop-portal-gtk
    sudo apt-mark manual accountsservice upower
    sudo mkdir -p /etc/lightdm/lightdm.conf.d
    printf '[Seat:*]\ngreeter-hide-users=false\ngreeter-show-manual-login=false\n' | sudo tee /etc/lightdm/lightdm.conf.d/50-show-user.conf >/dev/null
    override_file="/etc/systemd/system/getty@tty1.service.d/override.conf"
    if [ -f "$override_file" ]; then
        sudo mv "$override_file" "$override_file.bak"
        sudo systemctl daemon-reload
        echo "  tty1自動ログインを無効化しました（override.conf.bakに退避）。"
    fi
    for profile in "$HOME/.zprofile" "$HOME/.bash_profile"; do
        if [ -f "$profile" ] && [ ! -L "$profile" ]; then
            cp -n "$profile" "$profile.bak" 2>/dev/null || true
            sed -i 's/^    exec startx/    # exec startx/' "$profile"
        fi
    done
    portal_conf="$HOME/.config/xdg-desktop-portal/portals.conf"
    if [ ! -e "$portal_conf" ] && [ ! -L "$portal_conf" ]; then
        mkdir -p "$(dirname "$portal_conf")"
        printf '[preferred]\ndefault=gtk\n' > "$portal_conf"
    fi
    systemctl --user mask waybar.service 2>/dev/null || echo "  注意: waybar.serviceをmaskできませんでした。ログイン後に systemctl --user mask waybar.service を実行してください。"
    echo "  LightDM設定が完了しました。再起動後、ユーザー名が表示され、i3/IceWM/niriを選んでログインできます。"
    echo "  注意: GNOME/gdm3/xdg-desktop-portal-gnomeは自動では消しません。残っている場合はREADMEの手順で確認してから削除してください。"
}

# --restore-only が指定された場合はリンク/書き戻しのみ実行
if [ "$RESTORE_ONLY" -eq 1 ]; then
    restore_dotfiles
    if [ "$WITH_AUTOLOGIN" -eq 1 ]; then
        configure_autologin
    fi
    if [ "$WITH_LIGHTDM" -eq 1 ]; then
        configure_lightdm
    fi
    echo ""
    echo "リカバリー処理が完了しました。"
    echo "既存設定のバックアップ先: $BACKUP_DIR/"
    exit 0
fi

# 環境チェック (OS & アーキテクチャ)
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

if [ "$WITH_AUTOLOGIN" -eq 1 ]; then
    configure_autologin
fi

PACKAGES="xorg xinit i3 i3status dmenu dex xss-lock i3lock icewm network-manager-applet pulseaudio-utils psmisc xterm firefox-esr thunar neovim zsh zsh-autosuggestions zsh-syntax-highlighting git curl ripgrep xinput im-config fcitx5-mozc fcitx5-frontend-gtk3 fcitx5-frontend-qt5 fonts-noto-cjk fonts-noto-color-emoji pipx xdotool x11-utils xdg-user-dirs conky-all xfce4-terminal pcmanfm geany wmctrl"
if [ "$WITH_WEZTERM" -eq 1 ]; then
    PACKAGES="$PACKAGES flatpak"
fi

echo "必要なDebianパッケージをインストールします..."
sudo apt-get update
# Intentional word splitting: PACKAGES is a whitespace-separated apt package list.
# shellcheck disable=SC2086
sudo apt-get install -y $PACKAGES
pipx install i3-resurrect || pipx upgrade i3-resurrect

# ホームの標準フォルダ名を英語にする（Desktop/Downloads等）。
# 既存の日本語フォルダは移動・削除されないため、中身は必要に応じて手動で移すこと。
# リンク配置済みの場合は、リンク先のリポジトリ内ファイルを書き換えないよう
# リンクだけ外してから実行する（通常はこの後のrestore_dotfilesでリンクが張り直される）。
echo "ホームの標準フォルダ名を英語にします..."
for user_dirs_file in "$HOME/.config/user-dirs.dirs" "$HOME/.config/user-dirs.locale"; do
    if [ -L "$user_dirs_file" ]; then
        rm "$user_dirs_file"
    fi
done
LANG=C xdg-user-dirs-update --force

# デフォルトシェルを Zsh に変更
if command -v zsh >/dev/null 2>&1; then
    ZSH_PATH="$(command -v zsh)"
    CURRENT_SHELL="$(getent passwd "$USER" 2>/dev/null | cut -d: -f7 || echo "${SHELL:-}")"
    if [ "$CURRENT_SHELL" != "$ZSH_PATH" ]; then
        echo "ログインシェルを $ZSH_PATH に変更します..."
        if chsh -s "$ZSH_PATH" "$USER" 2>/dev/null || sudo chsh -s "$ZSH_PATH" "$USER" 2>/dev/null; then
            echo "  ログインシェルを $ZSH_PATH に変更しました。"
        else
            echo "  注意: chsh に失敗しました。手動で 'chsh -s $ZSH_PATH' を実行してください。"
        fi
    fi
fi

# 設定ファイル (dotfiles) のリンク/書き戻し
if [ "$SKIP_RESTORE" -eq 0 ]; then
    restore_dotfiles
fi

if [ "$WITH_LIGHTDM" -eq 1 ]; then
    configure_lightdm
fi

# フォールバック: .xinitrc が存在しない場合のみ生成
if [ ! -f "$HOME/.xinitrc" ] && [ ! -L "$HOME/.xinitrc" ]; then
    cat > "$HOME/.xinitrc" <<'EOF'
#!/bin/sh
exec /etc/X11/Xsession
EOF
    chmod 644 "$HOME/.xinitrc"
fi

# フォールバック: .xsession が存在しない場合のみ生成
if [ ! -f "$HOME/.xsession" ] && [ ! -L "$HOME/.xsession" ]; then
    cat > "$HOME/.xsession" <<'EOF'
#!/bin/sh
exec i3
EOF
    chmod 755 "$HOME/.xsession"
fi

# PATH設定 (.xsessionrc) の更新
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

# UTM用 自然スクロールスクリプトの作成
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

# i3設定に自然スクロール自動起動を追加
I3_CONFIG="$HOME/.config/i3/config"
if [ -f "$I3_CONFIG" ]; then
    if ! grep -q "natural-scroll.sh" "$I3_CONFIG"; then
        backup_file "$I3_CONFIG"
        TMP_FILE=$(mktemp)
        sed '/^# >>> debian-i3-setup natural scrolling >>>$/,/^# <<< debian-i3-setup natural scrolling <<<$/{d;}' "$I3_CONFIG" > "$TMP_FILE"
        cat >> "$TMP_FILE" <<'EOF'

# >>> debian-i3-setup natural scrolling >>>
exec --no-startup-id ~/.local/bin/natural-scroll.sh
# <<< debian-i3-setup natural scrolling <<<
EOF
        mv "$TMP_FILE" "$I3_CONFIG"
    fi
fi

# im-config で Fcitx5 を有効化
im-config -n fcitx5

# WezTerm のインストール (指定時)
if [ "$WITH_WEZTERM" -eq 1 ]; then
    echo "Flathubをユーザー用に登録し、WezTermをインストールします..."
    flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    flatpak install --user --assumeyes flathub org.wezfurlong.wezterm
    cat > "$HOME/.local/bin/wezterm" <<'EOF'
#!/bin/sh
exec flatpak run org.wezfurlong.wezterm "$@"
EOF
    chmod 755 "$HOME/.local/bin/wezterm"
fi

# CLI ツール (GitHub Copilot CLI / Antigravity CLI) のインストール
echo "GitHub Copilot CLI をインストールします..."
curl -fsSL https://gh.io/copilot-install | bash

echo "Antigravity CLI をインストールします..."
curl -fsSL https://antigravity.google/cli/install.sh | bash

cat <<'EOF'

セットアップ & 双方向リンクが完了しました。

次の手順:
  1. いったんログアウトし、再ログインしてください（--with-lightdm 指定時はLightDMでi3/niriを選んでログインします）。
  2. ターミナル（WezTerm）の起動:
       Mod + Return （i3 標準キーバインド）
  3. Neovim の初回起動:
       nvim
     ※ 初回起動時に lazy.nvim によりプラグイン（Telescope, lualine 等）が自動導入されます。
  4. Fcitx5の設定画面を開き、入力メソッドとしてMozcが設定されていることを確認してください:
       fcitx5-config-qt
  5. 入力欄でCtrl+Spaceまたは全角/半角キーを押して日本語入力を確認します。

既存の設定ファイルのバックアップ先:
  ~/.config/debian-i3-setup/backups/

ホームディレクトリの設定ファイルを編集すると、リポジトリ内の実体（~/debian_utm_i3/home/）にも即座に反映されます。
EOF
