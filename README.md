# FAST BEAT LOOP RACER GT 日本語化パッチ

Steam 版 [FAST BEAT LOOP RACER GT | 環狀賽車GT](https://store.steampowered.com/app/633110/) (AppID 633110) を日本語で遊べるようにする非公式パッチです。

このゲームは発売当初 (2018年5月) は日本語に対応していましたが、2018年6月の更新で日本語の処理と日本語フォントが取り除かれ、英語と中国語しか選べなくなりました。ただし **日本語のテキスト自体はゲームの中に残っています**。このパッチは、そのテキストを再び読み込ませ、足りない日本語フォントを補います。

![生成した日本語フォントの表示例](docs/images/font_preview.png)

> [!IMPORTANT]
> このリポジトリにゲームのデータ (テキスト・実行ファイル・アーカイブ) は含まれていません。パッチは、あなたの PC にインストールされたゲームのファイルをその場で書き換えます。

## 状態

| 項目 | 状態 |
|---|---|
| パッチのバージョン | 0.1.0 |
| 対象バージョン | Steam 版の現行版 (2018年6月29日ビルドの Main.exe) |
| Windows での適用 (`patch.bat`) | 確認済み |
| ゲーム内での日本語表示 | 確認済み |
| パッチの処理 (適用・二重適用の検出・復元・別バージョンの拒否) | PowerShell 7 で確認済み |

動作の報告は Issue で受け付けています。

## 使い方

1. [Releases](../../releases) から `FBLR-GT_Japanese_Patch-*.zip` をダウンロードして展開します。
2. 中身 (`patch.bat`, `restore.bat`, `apply_jp_patch.ps1`, `jpfont` フォルダ) を、ゲームのフォルダ (`Main.exe` があるフォルダ) にコピーします。
   - 例: `C:\Program Files (x86)\Steam\steamapps\common\Fast Beat Loop Racer`
   - Steam で「管理 → ローカルファイルを閲覧」から開けます。
3. `patch.bat` をダブルクリックします。
4. ゲームを起動し、オプションの **Language で「English」** を選びます。

### 元に戻す

`restore.bat` をダブルクリックします。Steam の「ゲームファイルの整合性を確認」でも元に戻ります。

## パッチの内容

| ファイル | 変更 |
|---|---|
| `Main.exe` | 1バイト (位置 `0x493EB5`: `0x90` → `0x8C`)。言語「English」で読むテキストを `ssxtxt_en.bin` から `ssxtxt_jp.bin` に切り替える |
| `Data\002\0025.dpc` | 末尾に日本語フォント 28 ファイル (約 53MB) を追記 |
| `Data\002\data.lpc` | 英語フォント `30e` / `48eAll` の 28 エントリが、追記したデータを指すよう書き換え |

- 書き換える前に 3 ファイルの SHA-1 を確認し、想定と違えば何もしません。
- 書き換えた結果も SHA-1 で確認してから置き換えます。
- 元のファイルは `*.jp_orig` として保存されます。

詳しくは [docs/FORMAT.md](docs/FORMAT.md) と [docs/INVESTIGATION.md](docs/INVESTIGATION.md) を参照してください。

## 既知の制限

- メニュー上の言語の表記は「English」のままです (中国語はそのまま選べます)。
- タイトルロゴなど、画像に描かれた文字は英語のままです (ゲームに日本語版の画像は残っていません)。
- 文字の見た目は当時の日本語フォントではなく、Noto Sans CJK JP です。
- 収録文字は ASCII、かな、全角記号、JIS 第1水準漢字、ゲームの日本語テキストで使われる全文字 (計 3,621 文字) です。
- ゲームの更新や整合性チェックでパッチは外れます。そのときは `patch.bat` を再実行してください。

## リポジトリの構成

```
patch/              配布物 (リリース zip の中身)
  apply_jp_patch.ps1  パッチ本体
  patch.bat / restore.bat
  jpfont/             生成した日本語フォント (OFL-1.1)
tools/
  fblr_extract.ps1    ゲームのアーカイブからデータを取り出す (読み取り専用)
  makefont.py         jpfont/ を生成する
  preview_font.py     フォントの表示確認用の画像を作る
  build_release.py    リリース zip を作る
docs/
  FORMAT.md           ファイル形式
  INVESTIGATION.md    調査の経緯
  FUTURE_RESTORE.md   将来、日本語テキストが削除された場合の復元方法
```

## ライセンス

- このリポジトリのスクリプト・ドキュメント: [WTFPL](LICENSE)
- `patch/jpfont/` のフォント: Noto Sans CJK から生成した派生物のため [SIL Open Font License 1.1](patch/jpfont/OFL.txt)

FAST BEAT LOOP RACER GT の権利は各権利者に帰属します。本パッチは非公式のもので、開発元・販売元とは関係ありません。自己責任でご利用ください。
