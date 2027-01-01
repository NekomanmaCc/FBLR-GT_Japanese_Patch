# FAST BEAT LOOP RACER GT 日本語化パッチ
# https://github.com/NekomanmaCc/FBLR-GT_Japanese_Patch  (License: WTFPL / 同梱フォントは OFL-1.1)
# ------------------------------------------------------------------
# ゲームのデータは含みません。同梱の jpfont\ にあるのは、Noto Sans CJK JP
# (SIL Open Font License 1.1) から作った日本語フォント画像と定義ファイルです。
#
# 変更内容:
#  1. Main.exe : 1バイト (ファイル位置 0x493EB5, 0x90 -> 0x8C)
#     言語「English」に割り当てられたテキストを ssxtxt_en.bin から
#     ssxtxt_jp.bin (ゲームに同梱済みの日本語テキスト) に切り替える。
#  2. Data\002\0025.dpc : 末尾に日本語フォント(28ファイル)を追記
#     (アーカイブの形式に合わせて全バイトをビット反転して書き込む)
#  3. Data\002\data.lpc : 英語フォント 30e / 48eAll の28エントリが
#     追記したデータを指すように、サイズと位置を書き換える
#
# 実行前に3ファイルの SHA-1 を確認し、想定と違えば何もしません。
# 元のファイルは *.jp_orig として保存し、-Restore で戻せます。

param(
    [string]$GameDir = $PSScriptRoot,
    [string]$FontDir = (Join-Path $PSScriptRoot 'jpfont'),
    [switch]$Restore
)
$ErrorActionPreference = 'Stop'

$Targets = @(
    @{ Rel = 'Main.exe';            Orig = '4D98DAAB5FBAB71E8ABFFF493AFF6C52037ECA57'; New = '199D7FD3979311A0298F9F9782DD8A920CF814B0' },
    @{ Rel = 'Data\002\data.lpc';   Orig = 'ADB87A6F944EA2B62D72C36954CB7680EEF08BDE'; New = 'BE816757093B143C1A6EE49AD8FA28DD81DE38A1' },
    @{ Rel = 'Data\002\0025.dpc';   Orig = '9E2628EEBAB0001486D697984D87FFA5C2CC584F'; New = '183DE1A91C50A2E3378F82F707D97581AF55B676' }
)
# アーカイブ内 ID と差し替えるファイル
$Fonts = @(
    @(181, '30e.fnt'),
    @(182, '30e_0.dds'),
    @(183, '30e_1.dds'),
    @(184, '30e_2.dds'),
    @(185, '30e_3.dds'),
    @(186, '30e_4.dds'),
    @(187, '30e_5.dds'),
    @(188, '30e_6.dds'),
    @(189, '30e_7.dds'),
    @(218, '48eAll.fnt'),
    @(219, '48eAll_00.dds'),
    @(220, '48eAll_01.dds'),
    @(221, '48eAll_02.dds'),
    @(222, '48eAll_03.dds'),
    @(223, '48eAll_04.dds'),
    @(224, '48eAll_05.dds'),
    @(225, '48eAll_06.dds'),
    @(226, '48eAll_07.dds'),
    @(227, '48eAll_08.dds'),
    @(228, '48eAll_09.dds'),
    @(229, '48eAll_10.dds'),
    @(230, '48eAll_11.dds'),
    @(231, '48eAll_12.dds'),
    @(232, '48eAll_13.dds'),
    @(233, '48eAll_14.dds'),
    @(234, '48eAll_15.dds'),
    @(235, '48eAll_16.dds'),
    @(236, '48eAll_17.dds')
)
$ExeOffset = 0x493EB5
$ExeBefore = [byte[]](0x8B,0x0D,0x90,0x54,0xA2,0x00)

function Get-Sha1([string]$p) { (Get-FileHash -Algorithm SHA1 -LiteralPath $p).Hash.ToUpper() }

Add-Type -TypeDefinition @"
public static class FblrXor {
    // アーカイブの暗号化 = 全バイトのビット反転 (0xFF との XOR)
    public static byte[] Flip(byte[] b) {
        byte[] r = new byte[b.Length];
        for (int i = 0; i < b.Length; i++) r[i] = (byte)(b[i] ^ 0xFF);
        return r;
    }
}
"@

foreach ($t in $Targets) { $t.Path = Join-Path $GameDir $t.Rel; $t.Bak = $t.Path + '.jp_orig' }

if ($Restore) {
    foreach ($t in $Targets) {
        if (-not (Test-Path -LiteralPath $t.Bak)) { Write-Host "バックアップがありません: $($t.Bak)"; exit 1 }
        if ((Get-Sha1 $t.Bak) -ne $t.Orig) { Write-Host "バックアップの内容が想定と違います: $($t.Bak)"; exit 1 }
    }
    foreach ($t in $Targets) { Copy-Item -LiteralPath $t.Bak -Destination $t.Path -Force }
    Write-Host '元に戻しました。'
    exit 0
}

foreach ($t in $Targets) {
    if (-not (Test-Path -LiteralPath $t.Path)) { Write-Host "見つかりません: $($t.Path)"; Write-Host 'Main.exe があるフォルダにこのパッチ一式を置いて実行してください。'; exit 1 }
}
$state = @($Targets | ForEach-Object { $h = Get-Sha1 $_.Path; if ($h -eq $_.New) { 'new' } elseif ($h -eq $_.Orig) { 'orig' } else { 'other' } })
if (($state | Where-Object { $_ -ne 'new' }).Count -eq 0) { Write-Host '既にパッチ適用済みです。'; exit 0 }
if (($state | Where-Object { $_ -ne 'orig' }).Count -ne 0) {
    for ($i = 0; $i -lt $Targets.Count; $i++) { Write-Host ("{0} : {1}" -f $Targets[$i].Rel, $state[$i]) }
    Write-Host 'ゲームのファイルが想定したバージョンと違うため、何もせず終了します。'
    Write-Host '(Steam の「ゲームファイルの整合性を確認」で元に戻してから再度実行してください)'
    exit 1
}
foreach ($f in $Fonts) { if (-not (Test-Path -LiteralPath (Join-Path $FontDir $f[1]))) { Write-Host "フォントファイルがありません: $($f[1])"; exit 1 } }

# バックアップ
foreach ($t in $Targets) { if (-not (Test-Path -LiteralPath $t.Bak)) { Copy-Item -LiteralPath $t.Path -Destination $t.Bak } }

# 作業はすべて一時ファイルで行い、最後に検証してから置き換える
$exe = [IO.File]::ReadAllBytes($Targets[0].Path)
for ($i = 0; $i -lt 6; $i++) { if ($exe[$ExeOffset + $i] -ne $ExeBefore[$i]) { throw 'Main.exe の書き換え位置の内容が想定と違います' } }
$exe[$ExeOffset + 2] = 0x8C

$lpc = [IO.File]::ReadAllBytes($Targets[1].Path)
$dpcStream = New-Object IO.MemoryStream
$orig25 = [IO.File]::ReadAllBytes($Targets[2].Path)
$dpcStream.Write($orig25, 0, $orig25.Length)
$count = [int](($lpc.Length - 16) / 24)
foreach ($f in $Fonts) {
    $id = [uint32]$f[0]
    $data = [IO.File]::ReadAllBytes((Join-Path $FontDir $f[1]))
    $offset = [uint64]$dpcStream.Length
    $enc = [FblrXor]::Flip($data)
    $dpcStream.Write($enc, 0, $enc.Length)
    $found = $false
    for ($k = 0; $k -lt $count; $k++) {
        $b = 16 + 24 * $k
        if ([BitConverter]::ToUInt32($lpc, $b) -eq $id) {
            [BitConverter]::GetBytes([uint32]$data.Length).CopyTo($lpc, $b + 4)   # サイズ
            [BitConverter]::GetBytes([uint32]25).CopyTo($lpc, $b + 8)             # 0025.dpc
            [BitConverter]::GetBytes([uint32]0).CopyTo($lpc, $b + 12)
            [BitConverter]::GetBytes($offset).CopyTo($lpc, $b + 16)              # 位置
            $found = $true; break
        }
    }
    if (-not $found) { throw "data.lpc に ID $id がありません" }
}

$newData = @($exe, $lpc, $dpcStream.ToArray())
for ($i = 0; $i -lt 3; $i++) {
    $tmp = $Targets[$i].Path + '.jp_tmp'
    [IO.File]::WriteAllBytes($tmp, $newData[$i])
    if ((Get-Sha1 $tmp) -ne $Targets[$i].New) {
        Get-ChildItem -LiteralPath (Split-Path $tmp) -Filter '*.jp_tmp' | Remove-Item
        Write-Host "検証に失敗しました ($($Targets[$i].Rel))。元のファイルは変更していません。"
        exit 1
    }
}
for ($i = 0; $i -lt 3; $i++) { Move-Item -LiteralPath ($Targets[$i].Path + '.jp_tmp') -Destination $Targets[$i].Path -Force }

Write-Host '日本語化パッチを適用しました。'
Write-Host 'ゲームのオプション → Language で「English」を選ぶと日本語で表示されます。'
Write-Host '元に戻すには restore.bat を実行してください。'
