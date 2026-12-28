# home-manager

home-manager + nix-darwin によるモノレポ構成。Linux (CachyOS) と macOS (MacBook) を単一リポジトリで管理する。

## 構成

| ホスト | OS | アーキテクチャ | エントリ |
|---|---|---|---|
| Linux desktop | CachyOS (non-NixOS) | x86_64-linux | `homeConfigurations."mince"` |
| MacBook | macOS | aarch64-darwin | `darwinConfigurations."mince-mac"` |

## セットアップ

### Linux

Nix と mise 2026.12 以降を事前にインストールする。Linux では home-manager が `/usr/bin/mise` を参照する。

```bash
# home-manager のインストール（初回のみ）
nix run home-manager -- init --flake '.#mince'

# 適用
home-manager switch --flake '.#mince'
```

#### 新規マシンでのセットアップ（一度きり）

新しい Linux デスクトップでは次のタスクだけを実行する。`proxmox-*` では実行しない。

```bash
mise run setup-linux-dotfiles
```

タスクは `home-manager switch`、iNiR のインストール、`dotfiles_new` の配置の順に進む。iNiR が niri の `config.d/*.kdl` を書き換えるため、最後に `mise dot apply` で `common` と `linux` を配置し、`mise bootstrap repos apply` で ghostty-shaders を取得する。

衝突で止まったら `/mnt/development/dotfiles_new` で `mise dot apply --dry-run` を実行し、対象を確認する。home-manager の管理を優先し、管理対象が重複したら `dotfiles_new` 側の設定を見直す。`--force` で一括上書きしない。解決後は iNiR を再インストールせず、同じディレクトリで次を実行する。

```bash
mise dot apply
mise dot apply  # 初回に作成した ~/.config/shelley を 0700 にする
mise bootstrap repos apply
mise run mise-dot-status
```

`/etc` 配下に置く pacman フックも home-manager の管轄外なので、`linux-system/pacman-hooks/` で管理し、次のタスクで設置する。`nvidia-utils` を更新したときに、Nix 側の NVIDIA ドライバーとのバージョンのずれを警告する。

```bash
mise run setup-linux-pacman-hooks   # sudo で /etc/pacman.d/hooks と /usr/local/bin に設置
```

### macOS

#### 初回セットアップ

```bash
# 1. Nix のインストール（Determinate Systems 推奨）
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install

# 2. nix-darwin のインストール
nix run nix-darwin -- switch --flake '.#mince-mac'

# 3. 以降は darwin-rebuild を使用
sudo darwin-rebuild switch --flake '.#mince-mac'
```

## 適用コマンド

[mise](https://mise.jdx.dev/) のタスクランナーを使うと簡単に実行できる。

```bash
# macOS
mise run switch-mac   # 設定を適用
mise run update-mac   # flake を更新して適用
mise run check-mac    # ビルドして差分を表示（適用しない）

# Linux
mise run switch-linux  # 設定を適用
mise run update-linux  # flake を更新して適用

# Linux 新規マシンのみ（一度きり）
mise run setup-linux-dotfiles   # home-manager switch → iNiR → mise dot で配置
mise run setup-linux-pacman-hooks   # pacman フックの設置
```

mise を使わない場合:

```bash
# Linux
home-manager switch --flake '.#mince'

# macOS
sudo darwin-rebuild switch --flake '.#mince-mac'
```

### nh

[nh](https://github.com/nix-community/nh) を `programs.nh` で導入している。`NH_FLAKE` にこのリポジトリのパスが入るので、どのディレクトリからでも flake の指定なしで実行できる。

```bash
# Linux
nh home switch   # 設定を適用
nh home build    # ビルドのみ。適用前の差分を確認できる

# macOS
nh darwin switch -H mince-mac

# 共通
nh clean user --keep 20 --dry   # 削除対象の確認のみ
nh search <パッケージ名>          # nixpkgs を検索
```

`nh clean user --keep 20 --no-gcroots` が週1回自動で実行される。Linux は systemd user timer、macOS は launchd agent で動く。

## AI Agent Skills

このリポジトリには AI エージェント Claude 向けの管理スキルが含まれています。
[APM (Agent Package Manager)](https://github.com/microsoft/apm) を使用して、プロジェクトスキルとしてインストールできます。

```bash
# スキルのインストール（初回および更新時）
apm install
```

これにより、`.claude/skills/` にこのリポジトリ専用の管理ガイドが配置され、エージェントがリポジトリの構造やルールを理解できるようになります。

## ディレクトリ構成

```
.
├── flake.nix
├── flake.lock
├── nix-darwin/              # nix-darwin システム設定 (macOS 専用)
│   ├── default.nix
│   └── homebrew.nix
├── home/                    # home-manager ユーザー設定
│   ├── common.nix           # 全環境共通シェル・CLI ツール設定
│   ├── linux.nix            # Linux 固有
│   └── darwin.nix           # macOS 固有
├── linux-system/            # home-manager 管轄外のシステムファイル (Linux)
│   └── pacman-hooks/
└── modules/
    ├── agent-skills.nix     # 共通（Linux は flake.nix 経由、macOS は darwin.nix 経由で有効化）
    ├── antigravity-cli.nix  # 共通
    ├── cage.nix             # 共通
    ├── claude.nix           # 共通
    ├── guard-and-guide.nix  # 共通
    ├── hunk.nix             # 共通
    ├── macskk.nix           # macOS 固有
    ├── plamo-translate.nix  # macOS 固有
    ├── tmux.nix             # 共通
    ├── yaskkserv2.nix       # Linux / macOS 個別 import（common.nix 経由ではない）
    └── niri/                # Linux Wayland 環境（niri 本体・iNiR の設定は dotfiles_new / iNiR 側が管理）
        ├── xremap.nix
        ├── clock-rs.nix
        ├── zen-browser.nix
        └── arto.nix
```

## モジュール

| モジュール | common | linux | darwin |
|---|---|---|---|
| `agent-skills.nix` | ✅ | | |
| `antigravity-cli.nix` | ✅ | | |
| `cage.nix` | ✅ | | |
| `claude.nix` | ✅ | | |
| `guard-and-guide.nix` | ✅ | | |
| `hunk.nix` | ✅ | | |
| `tmux.nix` | ✅ | | |
| `yaskkserv2.nix` | | ✅ | ✅ |
| `macskk.nix` | | | ✅ |
| `plamo-translate.nix` | | | ✅ |
| `niri/xremap.nix` | | ✅ | |
| `niri/clock-rs.nix` | | ✅ | |
| `niri/zen-browser.nix` | | ✅ | |
| `niri/arto.nix` | | ✅ | |
