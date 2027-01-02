# Debian 13 ARM64 + i3 + WezTerm + Neovim + Zsh 環境構築 & リカバリーガイド

Debian 13 (Trixie) ARM64（UTM / Apple Silicon 等）向けの、i3 / IceWM ウィンドウマネージャ、WezTerm、Neovim、Zsh、日本語入力環境、および dotfiles（設定ファイル）のセットアップとリカバリーガイドです。

> [!NOTE]
> このガイドにおける `Mod` キーは i3 の修飾キー（通常は `Super` / `Windows` / `Command` キー）を指します。

## 再インストールしたら、まずすること

UTMにDebianを再インストールしたら、まずgitを入れて、このリポジトリをcloneします。

```bash
sudo apt update
sudo apt install git
git clone https://github.com/bikekirin/debian_utm_i3
```
再インストール時は、まずフル実行します（`--restore-only` だけではi3/IceWM/niri/WezTermが入らず、default xsessionしか選べません）。
```sh
chmod +x setup.sh
./setup.sh --with-wezterm --with-lightdm
```

cloneできたら、[1. まとめてセットアップ & 双方向リンク（推奨）](#1-まとめてセットアップ--双方向リンク推奨)へ進んでください。

## 目次

- [再インストールしたら、まずすること](#再インストールしたらまずすること)
- [主な特徴と現在の構成](#主な特徴と現在の構成)
- [双方向シンボリックリンクによる dotfiles 管理](#双方向シンボリックリンクによる-dotfiles-管理)
  - [管理されている設定ファイル一覧](#管理されている設定ファイル一覧)
- [1. まとめてセットアップ & 双方向リンク（推奨）](#1-まとめてセットアップ--双方向リンク推奨)
  - [setup.sh のオプション一覧](#setupsh-のオプション一覧)
  - [バックアップの仕様](#バックアップの仕様)
- [2. 設定ファイルの双方向リンク（リカバリー）のみ行う場合](#2-設定ファイルの双方向リンクリカバリーのみ行う場合)
- [3. 各ツールの詳細設定 & キーバインド](#3-各ツールの詳細設定--キーバインド)
  - [3.1 WezTerm](#31-wezterm)
  - [3.2 Neovim](#32-neovim)
  - [3.3 Zsh](#33-zsh)
  - [3.4 i3 ウィンドウマネージャ](#34-i3-ウィンドウマネージャ)
  - [3.5 IceWM ウィンドウマネージャ](#35-icewm-ウィンドウマネージャ)
- [4. 手動セットアップ手順](#4-手動セットアップ手順)
- [5. 起動と動作確認](#5-起動と動作確認)
- [補足: 自動ログインの設定 (systemd)](#補足-自動ログインの設定-systemd)
- [LightDM（i3 / IceWM / niri セッション切り替え）](#lightdmi3--icewm--niri-セッション切り替え)
  - [GNOME / gdm3 の削除（手動）](#gnome--gdm3-の削除手動)
  - [戻し方](#戻し方)
- [niri（Wayland）のインストール](#niriwaylandのインストール)
  - [ショートカット（Mod = Command）](#ショートカットmod--command)

---

## 主な特徴と現在の構成

- **ウィンドウマネージャ (i3wm)**:
  - タイリング型ウィンドウマネージャ。
  - `Mod + Return` でターミナル（WezTerm）を即座に起動。
  - ワークスペース自動割り当て & ログイン時自動起動（WS1: `firefox-esr`, WS2: `wezterm`, WS3: `thunar`）。
  - UTM 仮想環境用の自然スクロール（Natural Scrolling）自動適用。
- **ウィンドウマネージャ (IceWM)**:
  - `setup.sh` のフル実行で `icewm` パッケージをインストールし、LightDMのログイン画面で i3 / IceWM / niri を選べます。
  - 設定は `home/hito/.icewm/startup` で管理し、`~/.icewm/startup` へリンク配置します。起動時にQEMU仮想マウス／タブレットへ自然スクロールを適用し、`firefox-esr` / `wezterm` / `xfce4-terminal` / `pcmanfm` / `geany` / Conkyを自動起動します（Firefoxのワークスペース移動に `wmctrl`、Conkyに `conky-all` と絵文字フォント `fonts-noto-color-emoji` を使います。これらは `setup.sh` のフル実行で基本パッケージとしてインストールされます）。
- **ターミナル (WezTerm)**:
  - Flatpak 版 ARM64 を採用し、タイトルバーなし（`RESIZE`）、背景透過（`0.85`）の洗練された外観。
  - タブバーの Powerline 風矢印装飾、アクティブタブ強調。
  - **Tmux ライクな LEADER キー (`Ctrl + q`)**: ペイン分割、リサイズモード、ペイン選択、Vi 風コピーモード。
  - 日本語 IME（Fcitx5）完全対応。
- **エディタ (Neovim)**:
  - `lazy.nvim` によるプラグイン自動管理（初回起動時に自動ダウンロード）。
  - ファジーファインダー `telescope.nvim`（ファイル検索・`ripgrep` による高速全文検索）。
  - ステータスライン `lualine.nvim`。
  - Leader キー: `Space`。
- **シェル (Zsh)**:
  - Git ブランチ名がリアルタイム表示される見やすい 2 行プロンプト。
  - Debian 公式パッケージ連携による高速な `zsh-autosuggestions`（入力補完予測）と `zsh-syntax-highlighting`（構文ハイライト）。
  - `compinit` による高度なタブ補完、履歴共有（`sharehistory`）。
  - tty1 ログイン時に自動で `startx`（i3wm）を起動する `~/.zprofile` 連携。
- **自動ログイン**:
  - `--autologin` 指定時、tty1 に現在の一般ユーザーで自動ログインします。
  - ログイン後は `~/.zprofile` の設定により、X と i3wm を自動起動できます。
- **日本語入力 (Fcitx5 + Mozc)**:
  - `Ctrl + Space` または `全角/半角` キーで即座に切り替え可能。
- **ホームの標準フォルダ名 (xdg-user-dirs)**:
  - `setup.sh` のフル実行で `xdg-user-dirs` をインストールし、`LANG=C xdg-user-dirs-update --force` で `Desktop` / `Downloads` / `Documents` など英語名のフォルダを作成します。設定は `home/hito/.config/user-dirs.dirs`（英語名）と `user-dirs.locale`（`en_US`）で管理します。
  - 既存の日本語フォルダ（`ダウンロード` など）は移動・削除されません。中身が必要な場合は英語フォルダへ手動で移してください。

---

## 双方向シンボリックリンクによる dotfiles 管理

本リポジトリでは、設定ファイルの実体を `~/debian_utm_i3/home/hito/` で一元管理し、ホームディレクトリ（`~`）へ**シンボリックリンク**で接続します。

- **即時反映**: ホーム側の設定（例: `~/.config/wezterm/wezterm.lua`）を編集すると、リポジトリ内の実体が直接更新されます。
- **Git 連携**: リポジトリ側で `git diff` や `git commit` を行うだけで、最新の変更をそのままバージョン管理・プッシュできます。
- **手軽な同期**: 別のマシンや再インストール時にも、本リポジトリを clone してリンクを張るだけで全く同一の環境を即座に復元できます。

### 管理されている設定ファイル一覧

| ホーム側（シンボリックリンク） | リポジトリ内（実体） | 説明 |
| :--- | :--- | :--- |
| `~/.zprofile` | `home/hito/.zprofile` | Zsh ログイン時設定（tty1 での i3/X 自動起動） |
| `~/.zshrc` | `home/hito/.zshrc` | Zsh プロンプト・補完・プラグイン設定 |
| `~/.bash_profile` | `home/hito/.bash_profile` | Bash ログイン時設定（tty1 での i3/X 自動起動） |
| `~/.xsession` | `home/hito/.xsession` | X セッション起動スクリプト（i3 起動・自然スクロール） |
| `~/.xinitrc` | `home/hito/.xinitrc` | `startx` 起動スクリプト |
| `~/.gitconfig` | `home/hito/.gitconfig` | Git 共通設定 |
| `~/.icewm/startup` | `home/hito/.icewm/startup` | IceWM 起動時設定（QEMU仮想マウスの自然スクロール、アプリとConkyの自動起動） |
| `~/.config/conky/` | `home/hito/.config/conky/` | Conky 設定（アナログ時計・英語カレンダー・伊丹の天気） |
| `~/.config/i3/config` | `home/hito/.config/i3/config` | i3 設定（WezTerm起動、WS自動割り当て・自動起動） |
| `~/.config/wezterm/wezterm.lua` | `home/hito/.config/wezterm/wezterm.lua` | WezTerm メイン設定（外観・透過・タブバー装飾等） |
| `~/.config/wezterm/keybinds.lua` | `home/hito/.config/wezterm/keybinds.lua` | WezTerm キーバインド・キーテーブル（LEADER・ペイン・コピー等） |
| `~/.config/nvim/init.lua` | `home/hito/.config/nvim/init.lua` | Neovim 基本設定・lazy.nvim・Telescope・lualine |
| `~/.config/nvim/lazy-lock.json` | `home/hito/.config/nvim/lazy-lock.json` | Neovim プラグインバージョンロックファイル |
| `~/.config/fcitx5/` | `home/hito/.config/fcitx5/` | Fcitx5 日本語入力設定（設定・プロファイル） |
| `~/.config/Thunar/` | `home/hito/.config/Thunar/` | ファイルマネージャ Thunar 設定（ショートカット等） |
| `~/.config/xfce4/` | `home/hito/.config/xfce4/` | Thunar 挙動設定 |
| `~/.config/mimeapps.list` | `home/hito/.config/mimeapps.list` | デフォルトアプリ関連付け |
| `~/.config/user-dirs.*` | `home/hito/.config/user-dirs.*` | XDG ユーザーディレクトリ定義（英語フォルダ名） |

---

## 1. まとめてセットアップ & 双方向リンク（推奨）

本リポジトリのルートで `setup.sh` を実行すると、必要な Debian パッケージ（Zsh, Neovim, 日本語入力等）のインストール、デフォルトシェルの Zsh 変更、設定ファイルの双方向シンボリックリンク作成、CLI ツール（GitHub Copilot CLI / Antigravity CLI）のインストールまでを全自動で行います。

```sh
chmod +x setup.sh
./setup.sh --with-wezterm
```

tty1 の自動ログインも有効にする場合は、次のようにオプションを追加します。

```sh
./setup.sh --with-wezterm --autologin
```

> [!TIP]
> `--with-wezterm` を指定すると、Flathub から ARM64 版 WezTerm のインストールおよびコマンドラッパー（`~/.local/bin/wezterm`）の配置も同時に行われます。
>
> `--autologin` は tty1 に現在の一般ユーザーでログインする systemd の設定を作成します。共有端末ではセキュリティ上、無効にすることを推奨します。

### setup.sh のオプション一覧

| オプション | 説明 |
| :--- | :--- |
| `--with-wezterm` | Flatpak と Flathub 版 WezTerm をインストールします。 |
| `--autologin` | tty1 に現在の一般ユーザーで自動ログインします（`--with-autologin` と同義）。 |
| `--with-lightdm` | LightDMを入れ、ユーザー名表示、tty1自動ログイン無効化、startx無効化、portal/waybar設定を行います（`--autologin` と併用不可）。 |
| `--restore-only` | パッケージインストールをスキップし、設定ファイルのリンク（リカバリー）のみ実行します（`--with-wezterm`・`--skip-restore` と併用不可。指定するとエラーで止まります）。 |
| `--symlink` | ホームディレクトリとリポジトリファイルを双方向シンボリックリンクで接続します（デフォルト）。 |
| `--copy` | シンボリックリンクではなく実体コピーを行います。 |
| `--skip-restore` | 設定ファイルのリンク・書き戻しをスキップします。 |
| `-h`, `--help` | ヘルプメッセージを表示します。 |

### バックアップの仕様
リンク作成時に同名の既存通常ファイルがある場合、対象ファイルは以下のディレクトリにタイムスタンプ付きで自動退避されます：
```sh
~/.config/debian-i3-setup/backups/
```

---

## 2. 設定ファイルの双方向リンク（リカバリー）のみ行う場合

すでにパッケージがインストール済みで、設定ファイルのリンクのみを復元したい場合は、`--restore-only` を使用します：

```sh
./setup.sh --restore-only
```

> [!WARNING]
> `--restore-only` はパッケージを一切入れません。再インストール直後にこれだけを実行すると、i3もIceWMもniriも無いためLightDMにdefault xsessionしか出ず、ログイン画面に戻ります。`--with-wezterm` を付けてもWezTermは入らないため、その組み合わせはエラーで止まるようにしています。
>
> 再インストール時の正しい順番は次のとおりです。まずフル実行で基本パッケージ・WezTerm・LightDMを入れ、次にniriを手動で追加します（niriの手順は下の「niri（Wayland）のインストール」）。
>
> ```sh
> ./setup.sh --with-wezterm --with-lightdm
> ```

---

## 3. 各ツールの詳細設定 & キーバインド

### 3.1 WezTerm

設定ファイル:
- `~/.config/wezterm/wezterm.lua`: 外観設定、タブ装飾、LEADER 定義
- `~/.config/wezterm/keybinds.lua`: キーバインド、キーテーブル

#### 基本仕様
- **LEADER キー**: `Ctrl + q`（有効時は右上のステータスバーに赤字で `【LEADER】` と表示されます。タイムアウト 2 秒）
- **外観**: タイトルバー非表示 (`RESIZE`)、背景不透明度 `0.85`
- **タブバー**: 三角矢印（Powerline風）の装飾付きタブ。アクティブタブはゴールド色で強調

#### キーバインド一覧

##### ペイン操作（画面分割）
| キー操作 | 機能 |
| :--- | :--- |
| `Leader` → `d` または `Ctrl + Shift + -` | 下にペインを分割（Vertical Split） |
| `Leader` → `r` または `Ctrl + Shift + \` | 右にペインを分割（Horizontal Split） |
| `Leader` → `h` / `j` / `k` / `l` | ペイン移動（左 / 下 / 上 / 右）※Ctrl押下継続可 |
| `Leader` → `x` | 現在のペインを閉じる（確認あり） |
| `Leader` → `z` | 現在のペインの最大化 / 復元トグル |
| `Ctrl + Shift + [` | ペイン番号選択モード |

##### キーテーブル: ペインサイズ調整 (`resize_pane`)
`Leader` → `s` を押すと、右上に `TABLE: resize_pane` と表示され、サイズ調整モードに入ります：
- `h`: 左へリサイズ
- `l`: 右へリサイズ
- `k`: 上へリサイズ
- `j`: 下へリサイズ
- `Enter`: リサイズモードを終了

##### キーテーブル: Vi風コピーモード (`copy_mode`)
`Leader` → `[` を押すとコピーモードに入り、キーボードのみでスクロールバックを移動・選択・コピーできます：
- `h` / `j` / `k` / `l`: カーソル移動
- `w` / `b` / `e`: 単語移動
- `0` / `^` / `$`: 行頭・文字先頭・行末移動
- `Ctrl + b` / `Ctrl + f`: ページアップ / ページダウン
- `v`: セル単位選択開始
- `V`: 行単位選択開始
- `Ctrl + v`: 矩形（ブロック）選択開始
- `y` または `Enter`: クリップボードにコピーしてコピーモード終了
- `q` / `Esc` / `Ctrl + c`: コピーモード終了

##### タブ操作
| キー操作 | 機能 |
| :--- | :--- |
| `Super + t` または `Ctrl + Shift + t` | 新規タブを作成 |
| `Super + w` または `Ctrl + Shift + w` | 現在のタブを閉じる |
| `Ctrl + Tab` | 次のタブへ移動 |
| `Ctrl + Shift + Tab` | 前のタブへ移動 |
| `Leader` → `{` / `}` | 現在のタブを左 / 右へ並び替え |
| `Alt + 1` ～ `9`（または `Super + 1` ～ `9`） | 指定番号のタブへ直接ジャンプ |

##### クリップボード・検索・その他
| キー操作 | 機能 |
| :--- | :--- |
| `Ctrl + Shift + c` / `Super + c` | クリップボードへコピー |
| `Ctrl + Shift + v` / `Super + v` | クリップボードから貼り付け |
| `Ctrl + Shift + f` | ターミナル内文字列検索 |
| `Ctrl + Shift + Space` | QuickSelect（画面内のURLやハッシュを素早くコピー） |
| `Super + p` または `Ctrl + Shift + p` | コマンドパレット表示 |
| `Ctrl + +` / `Ctrl + -` / `Ctrl + 0` | フォント拡大 / 縮小 / リセット |
| `Alt + Enter` | フルスクリーントグル |
| `Ctrl + Shift + r` | WezTerm 設定の即時再読み込み |
| `Leader` → `w` | ワークスペース切り替えランチャー |
| `Leader` → `$` | 現在のワークスペース名変更 |
| `Leader` → `Shift + W` | 新規ワークスペース作成 |

---

### 3.2 Neovim

設定ファイル:
- `~/.config/nvim/init.lua`
- `~/.config/nvim/lazy-lock.json`

#### プラグイン構成
プラグインマネージャとして **[lazy.nvim](https://github.com/folke/lazy.nvim)** を採用しています。初回起動時に自動でインストールが行われます。

1. **`nvim-telescope/telescope.nvim`**: 超高速なファジーファインダー（ファイル検索・全文検索）
   - ※ 全文検索（`live_grep`）のバックエンドとして `ripgrep` が使用されます。
2. **`nvim-lualine/lualine.nvim`**: モード、ブランチ名、ファイル情報等を表示するステータスライン。

#### 基本設定
- 行番号表示 (`number = true`)
- インデント幅 2（スペース 2 文字, `smartindent`）
- 検索ハイライト (`hlsearch`)、スマート大文字小文字検索 (`ignorecase` + `smartcase`)
- 24bit True Color 対応 (`termguicolors = true`)

#### キーバインド
- **Leader キー**: `Space`

| キー操作 | モード | 機能 |
| :--- | :--- | :--- |
| `<Space> + w` | ノーマル | ファイルを保存 (`:w`) |
| `<Space> + q` | ノーマル | Neovim を終了 (`:q`) |
| `<Esc>` | ノーマル | 検索ハイライト表示を解除 (`:nohlsearch`) |
| `<Space> + ff` | ノーマル | **Telescope: ファイル名検索** (`find_files`) |
| `<Space> + fg` | ノーマル | **Telescope: ファイル内全文検索** (`live_grep`) |

---

### 3.3 Zsh

設定ファイル:
- `~/.zshrc`: シェル対話環境設定
- `~/.zprofile`: ログインシェル設定

#### 特徴と機能
- **2 行プロンプト**:
  ```text
  user@host ~/debian_utm_i3 (main)
  > 
  ```
  - 1 行目: ユーザー名、ホスト名、カレントディレクトリ、Git ブランチ名（黄色）
  - 2 行目: 入力行（緑色の `>`）
- **高速プラグイン (Debian 公式パッケージ)**:
  - **`zsh-autosuggestions`**: 過去の履歴に基づいてコマンド入力を薄い灰色でリアルタイム補完提案（右矢印キー等で確定）。
  - **`zsh-syntax-highlighting`**: コマンドの存在確認等をリアルタイムにカラー表示（正しいコマンドは緑、誤りは赤）。
- **強力な補完 (`compinit`)**:
  - `Tab` キーでメニュー選択式の補完を展開。
  - 大文字・小文字を区別しないスマート補完。
  - プロセス番号・シグナル名等のカラー補完。
- **履歴管理**:
  - 履歴数 1,000 件、セッション間即時共有 (`sharehistory`)、重複自動除外 (`histignorealldups`)。
- **キーバインド**: Emacs モード (`bindkey -e`)。
- **環境変数**: `~/.local/bin` を自動で `PATH` に追加。
- **i3 自動起動 (`~/.zprofile`)**: tty1 からログインした際、DISPLAY 未設定なら自動で `startx` を呼び出します。

---

### 3.4 i3 ウィンドウマネージャ

設定ファイル:
- `~/.config/i3/config`

| キー操作 | 機能 |
| :--- | :--- |
| `Mod + Return` | **ターミナル（WezTerm）を起動** |
| `Mod + d` | アプリケーションランチャー（dmenu）起動 |
| `Mod + Shift + q` | フォーカスしているウィンドウを閉じる |
| `Mod + 1` ～ `0` | ワークスペース 1 ～ 10 へ切り替え |
| `Mod + Shift + 1` ～ `0` | ウィンドウを指定ワークスペースへ移動 |
| `Mod + h` / `j` / `k` / `l` | ウィンドウフォーカス移動 |
| `Mod + Shift + e` | i3wm のログアウト |

### 3.5 IceWM ウィンドウマネージャ

設定ファイル:
- `~/.icewm/startup`（実体は `home/hito/.icewm/startup`）

`setup.sh` のフル実行で `icewm` をインストールし、設定ファイルのリンク配置で `~/.icewm/startup` を置いて実行権限（755）を付けます。LightDM使用時はログイン画面で **IceWM** セッションを選んでください。`startup` ではQEMU仮想マウス／タブレットの自然スクロールを有効化し、`firefox-esr` / `wezterm` / `xfce4-terminal` / `pcmanfm` / `geany` / Conkyを自動起動します。自動起動に必要な `xfce4-terminal` / `pcmanfm` / `geany` / `wmctrl` / `conky-all` / `fonts-noto-color-emoji` は、`setup.sh` のフル実行で基本パッケージとしてインストールされます（`--restore-only` では入りません）。

---

## 4. 手動セットアップ手順

スクリプトを使わず手動で環境を構築する場合の手順です。

### 4.1 必要パッケージのインストール
```sh
sudo apt update
sudo apt install -y \
  xorg xinit i3 i3status dmenu dex xss-lock i3lock icewm \
  network-manager-applet pulseaudio-utils psmisc xterm firefox-esr \
  thunar neovim zsh zsh-autosuggestions zsh-syntax-highlighting \
  git curl ripgrep xinput im-config \
  fcitx5-mozc fcitx5-frontend-gtk3 fcitx5-frontend-qt5 \
  fonts-noto-cjk fonts-noto-color-emoji xdg-user-dirs \
  conky-all xfce4-terminal pcmanfm geany wmctrl flatpak
```

ホームの標準フォルダ名を英語にする場合（`setup.sh` のフル実行では自動で行われます）：
```sh
LANG=C xdg-user-dirs-update --force
ls ~/Desktop ~/Downloads ~/Documents
```
既存の日本語フォルダは移動・削除されないため、中身は必要に応じて英語フォルダへ手動で移してください。

### 4.2 デフォルトシェルを Zsh に変更
```sh
chsh -s $(which zsh)
```

### 4.3 WezTerm (Flatpak) のインストール
```sh
flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y flathub org.wezfurlong.wezterm

mkdir -p ~/.local/bin
cat <<'EOF' > ~/.local/bin/wezterm
#!/bin/sh
exec flatpak run org.wezfurlong.wezterm "$@"
EOF
chmod +x ~/.local/bin/wezterm
```

### 4.4 日本語入力 (Fcitx5 + Mozc) の有効化
```sh
im-config -n fcitx5
```

### 4.5 UTM仮想マウスの自然スクロール設定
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
```sh
chmod +x ~/.local/bin/natural-scroll.sh
```

### 4.6 手動で双方向シンボリックリンクを作成
```sh
REPO_DIR="$HOME/debian_utm_i3/home/hito"

# シェル・セッション系
ln -sf "$REPO_DIR/.zprofile" ~/.zprofile
ln -sf "$REPO_DIR/.zshrc" ~/.zshrc
ln -sf "$REPO_DIR/.bash_profile" ~/.bash_profile
ln -sf "$REPO_DIR/.xsession" ~/.xsession
ln -sf "$REPO_DIR/.xinitrc" ~/.xinitrc
ln -sf "$REPO_DIR/.gitconfig" ~/.gitconfig
mkdir -p ~/.icewm
ln -sf "$REPO_DIR/.icewm/startup" ~/.icewm/startup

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
chmod 755 "$REPO_DIR/.xsession" "$REPO_DIR/.icewm/startup"
```

### 4.7 CLI ツールのインストール (GitHub Copilot CLI / Antigravity CLI)
```sh
curl -fsSL https://gh.io/copilot-install | bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

---

## 5. 起動と動作確認

1. いったんログアウト、または再起動します。
2. tty1 自動ログインが有効な場合、ログインと同時に `~/.zprofile` から `startx` が呼び出され、i3wm が自動起動します。
   - 手動で起動する場合:
     ```sh
     startx
     ```
3. **ターミナル起動**: `Mod + Return` で WezTerm が起動することを確認します。
4. **エディタ起動**: ターミナル上で `nvim` を起動し、初回プラグインインストールが行われることを確認します（`<Space> + ff` や `<Space> + fg` を試します）。
5. **日本語入力**: `Ctrl + Space` または `全角/半角` キーで Mozc による日本語入力ができることを確認します。

---

## 補足: 自動ログインの設定 (systemd)

tty1 にログインプロンプトなしで自動ログインさせたい場合は、以下のように systemd の override 設定を行います：

```sh
sudo mkdir -p /etc/systemd/system/getty@tty1.service.d
sudo tee /etc/systemd/system/getty@tty1.service.d/override.conf >/dev/null <<'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin hito --noclear %I $TERM
EOF
sudo systemctl daemon-reload
```

`hito` は自動ログインさせる一般ユーザー名に置き換えてください。設定は tty1 の getty が次に起動したときに適用されます。反映するには再起動してください。

セットアップスクリプトで設定する場合は、次を実行します。

```sh
./setup.sh --autologin
```
---

## LightDM（i3 / IceWM / niri セッション切り替え）

2026-12-27にUTMで確認した構成です。GNOME/gdm3を消し、LightDMでi3とIceWMとniriを選んでログインします。

再インストール時は、まずフル実行します（`--restore-only` だけではi3/IceWM/niri/WezTermが入らず、default xsessionしか選べません）。

```sh
./setup.sh --with-wezterm --with-lightdm
```

そのあと下の手順でniriを追加してください。すでにパッケージが入っている環境でLightDM設定だけやり直す場合は `./setup.sh --restore-only --with-lightdm` でも構いません。

`--with-lightdm` が行うこと:

- `lightdm lightdm-gtk-greeter accountsservice upower xdg-desktop-portal xdg-desktop-portal-gtk` をインストールし、accountsservice/upowerをmanualにします（autoremoveで消えないように）。
- `/etc/lightdm/lightdm.conf.d/50-show-user.conf` に `greeter-hide-users=false` と `greeter-show-manual-login=false` を書き、ログイン画面にユーザー名（hito）を表示します。
- tty1自動ログインの `/etc/systemd/system/getty@tty1.service.d/override.conf` があれば `override.conf.bak` に退避して無効化します（残っていると再起動で勝手にi3が立ち上がります）。
- `~/.zprofile` / `~/.bash_profile` の `exec startx` をコメントアウトします（リポジトリ側もコメント済み。tty1自動ログインに戻す場合はコメントを外してください）。
- `~/.config/xdg-desktop-portal/portals.conf`（`default=gtk`、リポジトリで管理）を配置します。
- `systemctl --user mask waybar.service` でwaybarの二重起動を防ぎます（waybarはniriの `spawn-at-startup` で起動）。

### GNOME / gdm3 の削除（手動）

setup.shは自動では消しません。GNOMEが入っている場合は、LightDMが既定になっていることを確認してから、まずシミュレーションで消えるパッケージを確認してください。

```sh
cat /etc/X11/default-display-manager
sudo apt-get -s purge --auto-remove gnome-session gdm3 gnome-shell gnome-control-center xdg-desktop-portal-gnome
```

問題なければ同じコマンドを `-s` なしで実行します。`xdg-desktop-portal-gnome` が残ると、GNOME削除後にportalがタイムアウトしてwaybarが出なくなることがあります。その場合は上記のとおり削除し、`portals.conf` の `default=gtk` を確認して再起動してください。

### 戻し方

tty1自動ログイン＋startxに戻す場合は、`override.conf.bak` を `override.conf` に戻し、`~/.zprofile` の `exec startx` のコメントを外して再起動します。

---

## niri（Wayland）のインストール

i3 と並行して、スクロール型タイリング Wayland コンポジタ [niri](https://github.com/YaLTeR/niri) を試せます。設定は `home/hito/.config/niri/config.kdl` で管理しています。

### 前提（UTM 側の設定）

VM を止めた状態で、UTM のディスプレイ設定を **virtio-gpu-gl-pci** にし、**3D アクセラレーション**を有効にしてください。これがないとログイン画面から niri セッションが起動しません。

### インストール

Debian 13 には公式の niri パッケージがないため、サードパーティの Omakasui APT リポジトリを使います（個人リポジトリなので、使うかどうかは自己判断で）。

```sh
wget -qO /tmp/omakasui-archive-keyring.deb https://packages.omakasui.org/omakasui-archive-keyring/trixie.deb
sudo dpkg -i /tmp/omakasui-archive-keyring.deb
sudo apt update
sudo apt install -y niri xwayland-satellite xwayland alacritty fuzzel waybar swaylock swayidle xdg-desktop-portal xdg-desktop-portal-gtk
ls /usr/share/wayland-sessions
```

設定ファイルは `setup.sh --restore-only` でリンクされます。手動の場合は:

```sh
mkdir -p ~/.config/niri
cp home/hito/.config/niri/config.kdl ~/.config/niri/
niri validate
```

### 起動と注意点

- LightDMのログイン画面で **niri** セッションを選んでログインします。ユーザー名（hito）は表示されます。
- Mod キーは Command（Super）。ただし `Command+H`（最小化）/ `Command+Q`（終了）/ `Command+O` は macOS 側に取られるため、ウィンドウを閉じるのは `Command+Shift+X`（i3 と同じ）、Overview は `Command+Shift+O` に変更済みです。左の列への移動は `Command+←` を使います。
- マウスのスクロール向きは `mouse` ブロックの `natural-scroll` で調整済みです。
- waybar は `spawn-at-startup` で起動します。systemd の `waybar.service` も有効だとバーが2本出るので、mask してください（disable だけでは再び有効になることがあります）: `systemctl --user mask waybar.service`
- waybar の設定は `home/hito/.config/waybar/` で管理しています（高さ 20）。

### ショートカット（Mod = Command）

| キー | 動作 |
| :--- | :--- |
| `Mod+T` | WezTerm 起動 |
| `Mod+D` | fuzzel（アプリ起動） |
| `Mod+B` | firefox-esr 起動 |
| `Mod+Shift+X` | ウィンドウを閉じる |
| `Mod+Shift+O` | Overview（全体表示） |
| `Mod+H` / `Mod+J` / `Mod+K` / `Mod+L` | フォーカス移動（左/下/上/右） |
| `Mod+Ctrl+H` / `Mod+Ctrl+L` | 列を左/右へ移動 |
| `Mod+Shift+/` | ショートカット一覧表示 |
- 日本語入力（fcitx5）は XDG autostart（`~/.config/autostart/org.fcitx.Fcitx5.desktop`）で起動します。
- niri には i3-resurrect 相当のセッション保存・復元はありません。
