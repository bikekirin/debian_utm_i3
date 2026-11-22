# Debian 13 ARM64 + i3 セットアップ & リカバリーガイド

Debian 13 (Trixie) ARM64 を最小構成でインストールした環境（UTM / Apple Silicon 等）向けの、i3 ウィンドウマネージャ、日本語入力環境、ターミナル、dotfiles（設定ファイル）のセットアップおよびリカバリー（復元）ガイドです。

> **Note**: このガイドにおける `Mod` キーは i3 の修飾キー（通常は `Super` / `Windows` / `Command` キー）を指します。

---

## 双方向シンボリックリンクによる dotfiles 管理

本リポジトリでは、設定ファイル（dotfiles）の実体を `~/debian_utm_i3/home/hito/` で一元管理し、ユーザーのホームディレクトリ（`~`）へ**シンボリックリンク**で接続します。

### 双方向リンクのメリット
- **即時反映**: ホーム側の設定（例: `~/.config/i3/config`）を編集すると、リポジトリ内の実体が直接更新されます。
- **Git連携**: リポジトリ側で `git diff` や `git commit` を行うだけで、最新の変更をそのままバージョン管理・プッシュできます。
- **手軽な同期**: 別のマシンや再インストール時にも、リポジトリを clone してリンクを張るだけで全く同じ環境を即座に復元できます。

---

## 管理されている設定ファイル（リンク対象一覧）

本リポジトリの `home/` ディレクトリ配下に、以下の個人設定ファイルが管理されています。

| ホーム側（シンボリックリンク） | リポジトリ内（実体） | 説明 |
| :--- | :--- | :--- |
| `~/.xinitrc` | `~/debian_utm_i3/home/hito/.xinitrc` | `startx` 起動スクリプト |
| `~/.xsession` | `~/debian_utm_i3/home/hito/.xsession` | Xセッション起動スクリプト（i3起動・UTM自然スクロール等） |
| `~/.zprofile` | `~/debian_utm_i3/home/hito/.zprofile` | Zsh ログイン時設定（tty1 での i3/X 自動起動） |
| `~/.zshrc` | `~/debian_utm_i3/home/hito/.zshrc` | Zsh プロンプト・補完・キーバインド設定 |
| `~/.bash_profile` | `~/debian_utm_i3/home/hito/.bash_profile` | Bash ログイン時設定（tty1 での i3/X 自動起動） |
| `~/.gitconfig` | `~/debian_utm_i3/home/hito/.gitconfig` | Git 共通設定 |
| `~/.config/i3/config` | `~/debian_utm_i3/home/hito/.config/i3/config` | i3 ウィンドウマネージャ設定 |
| `~/.config/wezterm/` | `~/debian_utm_i3/home/hito/.config/wezterm/` | WezTerm 設定（`wezterm.lua`, `keybinds.lua`） |
| `~/.config/nvim/` | `~/debian_utm_i3/home/hito/.config/nvim/` | Neovim 設定（`init.lua`, `lazy-lock.json`） |
| `~/.config/fcitx5/` | `~/debian_utm_i3/home/hito/.config/fcitx5/` | Fcitx5 日本語入力設定（キーバインド・プロファイル等） |
| `~/.config/Thunar/` | `~/debian_utm_i3/home/hito/.config/Thunar/` | ファイルマネージャ Thunar 設定（ショートカット・カスタムアクション） |
| `~/.config/xfce4/` | `~/debian_utm_i3/home/hito/.config/xfce4/` | Thunar 挙動設定 |
| `~/.config/mimeapps.list` | `~/debian_utm_i3/home/hito/.config/mimeapps.list` | デフォルトアプリ関連付け |
| `~/.config/user-dirs.*` | `~/debian_utm_i3/home/hito/.config/user-dirs.*` | XDG ユーザーディレクトリ定義 |

---

## 1. まとめてセットアップ & 双方向リンク（推奨）

本リポジトリのルートで `setup.sh` を実行すると、必要な Debian パッケージのインストールから設定ファイル（dotfiles）の双方向シンボリックリンク作成までを全自動で行います。

```sh
chmod +x setup.sh
./setup.sh
```

### WezTerm も一緒に導入する場合
Flathub 経由で ARM64 版 WezTerm をインストールし、設定も併せてリンクします：

```sh
./setup.sh --with-wezterm
```

---

## 2. 設定ファイルの双方向リンク（リカバリー）のみ行う場合

パッケージのインストールは不要で、本リポジトリの設定ファイルをホームディレクトリへ双方向シンボリックリンクで接続したい場合は、`--restore-only` オプションを使用します。

```sh
./setup.sh --restore-only
```

- 現在のログインユーザー（`$USER`）または `home/hito/` 配下のファイルが自動検出され、`$HOME` 配下へシンボリックリンクが作成されます。
- すでに同一リンクが接続されているファイルは自動でスキップされます。
- 差分がある既存ファイルが存在する場合は、上書き前に自動的にバックアップされます。

### バックアップの仕様
リンク作成時に同名の既存通常ファイルがある場合、対象ファイルは以下のディレクトリにタイムスタンプ付きで自動退避されます：
```sh
~/.config/debian-i3-setup/backups/
```

※ もしシンボリックリンクではなく実体コピーを行いたい場合は、`./setup.sh --restore-only --copy` を指定できます。

---

## 3. 手動で双方向リンクを設定する場合

スクリプトを使わず手動でシンボリックリンクを作成する場合は、以下のコマンドを実行してください。

```sh
REPO_DIR="$HOME/debian_utm_i3/home/hito"

# 各種設定ファイルのシンボリックリンク作成
ln -sf "$REPO_DIR/.xinitrc" ~/.xinitrc
ln -sf "$REPO_DIR/.xsession" ~/.xsession
ln -sf "$REPO_DIR/.zprofile" ~/.zprofile
ln -sf "$REPO_DIR/.zshrc" ~/.zshrc
ln -sf "$REPO_DIR/.bash_profile" ~/.bash_profile
ln -sf "$REPO_DIR/.gitconfig" ~/.gitconfig

# .config 配下のディレクトリ作成とリンク
mkdir -p ~/.config/i3 ~/.config/wezterm ~/.config/nvim ~/.config/fcitx5/conf ~/.config/Thunar ~/.config/xfce4/xfconf/xfce-perchannel-xml

ln -sf "$REPO_DIR/.config/i3/config" ~/.config/i3/config
ln -sf "$REPO_DIR/.config/wezterm/wezterm.lua" ~/.config/wezterm/wezterm.lua
ln -sf "$REPO_DIR/.config/wezterm/keybinds.lua" ~/.config/wezterm/keybinds.lua
ln -sf "$REPO_DIR/.config/nvim/init.lua" ~/.config/nvim/init.lua
ln -sf "$REPO_DIR/.config/nvim/lazy-lock.json" ~/.config/nvim/lazy-lock.json
ln -sf "$REPO_DIR/.config/fcitx5/config" ~/.config/fcitx5/config
ln -sf "$REPO_DIR/.config/fcitx5/profile" ~/.config/fcitx5/profile
ln -sf "$REPO_DIR/.config/fcitx5/conf/notifications.conf" ~/.config/fcitx5/conf/notifications.conf
ln -sf "$REPO_DIR/.config/Thunar/accels.scm" ~/.config/Thunar/accels.scm
ln -sf "$REPO_DIR/.config/Thunar/uca.xml" ~/.config/Thunar/uca.xml
ln -sf "$REPO_DIR/.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml" ~/.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml
ln -sf "$REPO_DIR/.config/mimeapps.list" ~/.config/mimeapps.list
ln -sf "$REPO_DIR/.config/user-dirs.dirs" ~/.config/user-dirs.dirs
ln -sf "$REPO_DIR/.config/user-dirs.locale" ~/.config/user-dirs.locale

# 実行権限の確認
chmod 755 "$REPO_DIR/.xsession"
```

---

## 4. 手動で環境構築する場合の手順

スクリプトを使用せず、手動でステップごとに導入する場合の手順です。

### 4.1 必要パッケージのインストール
```sh
sudo apt update
sudo apt install -y \
  xorg xinit i3 i3status dmenu xterm firefox-esr \
  thunar neovim xinput im-config \
  fcitx5-mozc fcitx5-frontend-gtk3 fcitx5-frontend-qt5 \
  fonts-noto-cjk
```

### 4.2 日本語入力 (Fcitx5 + Mozc) の有効化
```sh
im-config -n fcitx5
```
設定画面を開いて確認・追加する場合：
```sh
fcitx5-config-qt
```

### 4.3 UTM仮想マウスの自然スクロール設定
UTM 環境でトラックパッド/マウスのスクロール方向を自然スクロール（OS標準）にするスクリプトを作成します：

`~/.local/bin/natural-scroll.sh`:
```sh
#!/bin/sh
sleep 3
for device in "QEMU QEMU USB Tablet" "QEMU QEMU USB Mouse"; do
    if xinput list --name-only 2>/dev/null | grep -Fxq "$device"; then
        xinput set-prop "$device" "libinput Natural Scrolling Enabled" 1 2>/dev/null || true
    fi
done
```
実行権限を付与：
```sh
chmod +x ~/.local/bin/natural-scroll.sh
```

### 4.4 WezTerm (Flatpak) のインストール（任意）
```sh
sudo apt install -y flatpak
flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y flathub org.wezfurlong.wezterm

# コマンド呼び出しラッパー作成
mkdir -p ~/.local/bin
cat <<'EOF' > ~/.local/bin/wezterm
#!/bin/sh
exec flatpak run org.wezfurlong.wezterm "$@"
EOF
chmod +x ~/.local/bin/wezterm
```

---

## 5. 起動と動作確認

1. いったんログアウトします（または再起動）。
2. tty1 への自動ログイン設定を行っている場合、ログイン時に `~/.zprofile`（または `~/.bash_profile`）から自動的に `startx` が呼び出され、i3wm が起動します。
   - 手動起動する場合:
     ```sh
     startx
     ```
3. `Ctrl + Space` または `全角/半角` キーで Mozc による日本語入力ができることを確認します。
4. ターミナル起動：
   - デフォルト: `Mod + Enter`
   - WezTerm: `Mod + d` を押して `wezterm` を入力

---

## 補足: 自動ログインと i3wm の自動起動について

### tty1 自動ログイン (systemd)
`/etc/systemd/system/getty@tty1.service.d/override.conf` に以下を設定：
```ini
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin <ユーザー名> --noclear %I $TERM
```

### i3wm 自動起動
ログインシェル（Zsh）の起動時スクリプト `~/.zprofile` にて、tty1 かつ DISPLAY 未設定の場合にのみ `startx` を実行するように設定されています：
```sh
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec startx
fi
```
