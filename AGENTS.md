# AGENTS.md

AI エージェント (Claude Code, Codex など) がこのリポジトリで作業するときの指示。人間向けの説明は [README.md](README.md)。

## このリポジトリは何か

Steam 版 FAST BEAT LOOP RACER GT (AppID 633110) を日本語化する非公式パッチ。ゲームに残っている日本語テキストを exe から読ませ、削除された日本語フォントを Noto Sans CJK JP から作り直して差し替える。経緯は [docs/INVESTIGATION.md](docs/INVESTIGATION.md)、ファイル形式は [docs/FORMAT.md](docs/FORMAT.md)。

## 絶対に守ること

- **ゲームのデータをリポジトリに入れない。** `Main.exe`、`*.dpc`、`data.lpc`、取り出したテキスト (`ssxtxt_*.bin` / `.txt`)、ゲームの画像・フォント・設定ファイルは著作物。コミット・Issue・ドキュメントへの貼り付けをしない。ドキュメント中の引用は、ラベル名や数値、1 行程度の短い例にとどめる。
- **`patch/jpfont/` は OFL-1.1。** WTFPL に書き換えない。中身を作り直したら `patch/jpfont/OFL.txt` を残す。フォント名に予約名 "Source" を使わない。
- **ハッシュ値は連動している。** `patch/jpfont/` か `apply_jp_patch.ps1` の書き換え処理を変えると、パッチ後の `0025.dpc` / `data.lpc` の SHA-1 が変わる。`$Targets` の `New` の値を必ず更新し、テストで確認する。
- 利用者のゲームファイルを書き換える処理を追加するときは、今の方針 (事前のハッシュ確認 → `*.jp_orig` へのバックアップ → 一時ファイルに書いて検証 → 置き換え) を守る。

## ファイルの約束事

| ファイル | 文字コード | 改行 |
|---|---|---|
| `*.ps1` | UTF-8 **BOM 付き** (Windows PowerShell 5.1 が日本語を正しく読むため) | CRLF |
| `*.bat` | ASCII のみ | CRLF |
| `patch/*.txt`, `patch/jpfont/*.txt` | UTF-8 (README は BOM 付き) | CRLF |
| `*.fnt` | UTF-8 | CRLF (`makefont.py` の出力のまま。変えるとハッシュが変わる) |
| `*.md`, `*.py` | UTF-8 | LF |

`.gitattributes` で固定している。`*.dds` と `*.fnt` はバイナリ扱い。

PowerShell は Windows PowerShell 5.1 でも動く書き方にする (`??`、三項演算子、`-Parallel` などの 7 以降の構文は使わない)。

## よく使うコマンド

```bash
# フォントを作り直す (ゲームから取り出したテキスト表が必要。リポジトリ外に置くこと)
python3 tools/makefont.py --font /path/to/NotoSansCJK-Medium.ttc \
    --text /path/to/ssxtxt_en.bin --text /path/to/ssxtxt_jp.bin --out patch/jpfont

# 表示確認用の画像
python3 tools/preview_font.py --out docs/images/font_preview.png

# リリース zip (dist/ に出力)
python3 tools/build_release.py --version 0.1.0
```

同梱フォントは Pillow 12.3.0 と Noto Sans CJK 2.004 (Debian `fonts-noto-cjk` 1:20230817) で作った。他のバージョンではバイト列が変わる。

## テスト

ゲームのファイルはリポジトリにないので、手元の (リポジトリ外の) コピーで確認する。Linux なら PowerShell 7 (`pwsh`) で動かせる。スクリプト内のパスは `\` 区切りなので、Linux では `Data\002\` を `Data/002/` に置き換えたコピーで実行する。

確認すること:

1. 未パッチの `Main.exe`, `Data/002/data.lpc`, `Data/002/0025.dpc` に適用 → 3 ファイルが `New` のハッシュになる
2. もう一度実行 → 「既にパッチ適用済み」
3. `-Restore` → 元のハッシュに戻る
4. どれか 1 ファイルを変えて実行 → 何もせず終了 (終了コード 1)

可能なら、パッチ後のアーカイブからフォントを取り出して描画し、文字が正しく出ることも確認する。ゲーム内での確認は人間に依頼する。

## 対象バージョンの SHA-1

| ファイル | 未パッチ | パッチ後 |
|---|---|---|
| `Main.exe` | `4D98DAAB5FBAB71E8ABFFF493AFF6C52037ECA57` | `199D7FD3979311A0298F9F9782DD8A920CF814B0` |
| `Data\002\data.lpc` | `ADB87A6F944EA2B62D72C36954CB7680EEF08BDE` | `BE816757093B143C1A6EE49AD8FA28DD81DE38A1` |
| `Data\002\0025.dpc` | `9E2628EEBAB0001486D697984D87FFA5C2CC584F` | `183DE1A91C50A2E3378F82F707D97581AF55B676` |

ゲームが更新されてハッシュが変わったら、[docs/FUTURE_RESTORE.md](docs/FUTURE_RESTORE.md) を参考に、ID・オフセット・exe の書き換え位置を調べ直す。

## ドキュメント

- 利用者向けの文章は日本語。です・ます調で、専門用語には簡単な説明を添える。
- 未確認のことを確認済みのように書かない。README の「状態」表を実態に合わせて更新する。
