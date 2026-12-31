---
name: home-manager
description: >
  Configuration expert for THIS home-manager + nix-darwin repository (mincemaker/home-manager).
  USE THIS SKILL for any task touching this repo's code: adding home-manager modules (programs.*, services.*),
  modifying flake.nix inputs or outputs, understanding common.nix vs darwin.nix vs linux.nix structure,
  troubleshooting darwin-rebuild or home-manager switch errors, or asking where something is configured
  in this repo. Do NOT use for general Nix/NixOS questions outside this specific codebase.
---

# Home-Manager Repository Guide

## Directory Structure

```
flake.nix              # Raw outputs; dual-system (macOS darwinSystem + Linux homeManagerConfiguration)
home/
  common.nix           # Shared config — imported by darwin.nix and linux.nix
  darwin.nix           # macOS home-manager entry point
  linux.nix            # Linux (CachyOS x86_64) entry point
modules/               # Custom home-manager modules
  cage.nix             # Example of a module that declares its own programs.* options
  agent-skills.nix
  macskk.nix
  yaskkserv2.nix
  niri/                # Linux-only (Niri compositor + related tools)
nix-darwin/
  default.nix          # macOS system entry (darwinSystem), embeds home-manager
  homebrew.nix         # Homebrew packages
```

## Flake Structure

構成は `flake.nix` と `nix-darwin/default.nix` を読む。どちらの OS も `extraSpecialArgs` で `inputs` を渡す。

## Module Pattern (必須)

```nix
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.<name>;
in {
  options.programs.<name> = {
    enable = lib.mkEnableOption "<description>";
    someOption = lib.mkOption {
      type = lib.types.str;
      default = "value";
      description = "...";
    };
  };

  config = lib.mkIf cfg.enable {
    # pkgs.foo と明示する。with pkgs; は使わない
  };
}
```

## Flake Inputs をモジュールで使う

macOS と Linux のどちらの home-manager モジュールでも、`inputs` を引数で受け取り `inputs.<name>` で参照する。

`zen-browser` などの Linux 専用 inputs は macOS モジュールで参照しない。

## 新モジュール追加手順

1. `modules/<name>.nix` を上記パターンで作成
2. 適切なファイルに import を追加：
   - macOS + Linux 共通 → `home/common.nix`
   - macOS のみ → `home/darwin.nix`
   - Linux のみ → `home/linux.nix`
3. `programs.<name>.enable = true;` で有効化

## パッケージをどこに追加するか

| 対象       | 場所                                  | 注意点                                      |
|------------|---------------------------------------|---------------------------------------------|
| Linux      | `home/linux.nix` の `home.packages`   | `pkgs` 引数が既にある                       |
| Mac CLI    | `nix-darwin/homebrew.nix` の `brews`  | 追加前に既存リストを必ず確認                |
| Mac GUI    | `nix-darwin/homebrew.nix` の `casks`  | 同上                                        |
| 両OS共通   | `home/common.nix` の `home.packages`  | 3 ファイルとも `pkgs` 引数がある            |

## アンチパターン

- nixpkgs パッケージの属性パスを web 調査や推測で決めない。Python パッケージは `python3Packages.foo` として定義されているが、CLI ツールとして `pkgs.foo` というトップレベル属性が別途存在することが多い。必ず `nix search nixpkgs <name>` で実際の属性パスを確認してから使う。
- `with pkgs;` は使わない — 常に `pkgs.foo` と明示
- import を追加し忘れない — モジュールはオプトイン制
- Mac にパッケージを追加する前に必ず `nix-darwin/homebrew.nix` の `brews` / `casks` を確認する — Homebrew 経由で既にインストール済みの可能性がある

## よく使うコマンド

```bash
# nixpkgs パッケージ属性パス確認 (web 調査より確実)
nix search nixpkgs <name>
nix eval nixpkgs#<name>.pname   # 存在確認
nix eval nixpkgs#<name>.meta.mainProgram   # CLI名確認

# macOS 適用
darwin-rebuild switch --flake ~/.config/home-manager#mince-mac

# Linux 適用
home-manager switch --flake ~/.config/home-manager#mince

# 全 inputs 更新
nix flake update

# 単一 input 更新
nix flake update nixpkgs

# 適用せず確認 (macOS)
darwin-rebuild check --flake ~/.config/home-manager#mince-mac
```
