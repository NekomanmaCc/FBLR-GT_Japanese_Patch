FAST BEAT LOOP RACER GT 日本語化パッチ
https://github.com/NekomanmaCc/FBLR-GT_Japanese_Patch

■ 使い方
1. この zip の中身 (patch.bat, restore.bat, apply_jp_patch.ps1, jpfont フォルダ) を、
   ゲームのフォルダ (Main.exe があるフォルダ) にコピーします。
   例: C:\Program Files (x86)\Steam\steamapps\common\Fast Beat Loop Racer
   (Steam で「管理 → ローカルファイルを閲覧」から開けます)
2. patch.bat をダブルクリックします。
3. ゲームを起動し、オプションの Language で「English」を選びます。

■ 元に戻す
restore.bat をダブルクリックします (*.jp_orig から復元します)。
Steam の「ゲームファイルの整合性を確認」でも元に戻ります。

■ 変更されるファイル
  Main.exe            1バイト変更
  Data\002\data.lpc    英語フォントの28エントリの位置・サイズを変更
  Data\002\0025.dpc    末尾に日本語フォント (約53MB) を追記
実行前に3ファイルの SHA-1 を確認し、想定と違う場合は何もしません。
書き換え後の SHA-1 も確認してから置き換えます。

■ 既知の制限
・メニュー上の表記は「English」のままです。中国語はそのまま選べます。
・タイトルロゴなど画像に描かれた文字は英語のままです。
・フォントの字形はオリジナルの日本語フォントではなく Noto Sans CJK JP です。
・ゲームの更新や整合性チェックでパッチは外れます。

■ ライセンス
スクリプト: WTFPL (LICENSE.txt)
jpfont フォルダのフォント: SIL Open Font License 1.1 (jpfont\OFL.txt)

FAST BEAT LOOP RACER GT の権利は各権利者に帰属します。
非公式パッチです。開発元・販売元とは関係ありません。自己責任でご利用ください。
