# FAST BEAT LOOP RACER GT データ確認ツール (読み取り専用)
# ゲームのファイルには一切書き込みません。取り出したデータは -OutDir に保存します。
#
# 準備: このファイルをゲームフォルダ (Main.exe がある場所) に置き、そこで PowerShell を開いて
#   Set-ExecutionPolicy -Scope Process Bypass
# を実行します (この PowerShell ウィンドウの間だけ有効)。
#
# 使い方の例:
#   .\fblr_extract.ps1 -List                       # 全エントリの一覧を index_XXX.csv に出力
#   .\fblr_extract.ps1 -Group 002 -Id 150          # 002 の ID 150 (DefaultConfig.csv) を取り出す
#   .\fblr_extract.ps1 -Group 002 -Id 296,297,298  # 言語別テキスト3つを取り出す
#   .\fblr_extract.ps1 -Group 002 -Id 298 -Text    # テキスト表を読める形 (txt) にも変換

param(
    [string]$GameDir = $PSScriptRoot,
    [string]$OutDir  = (Join-Path $PSScriptRoot 'extracted'),
    [string[]]$Group = @('001','002','003'),
    [int[]]$Id,
    [switch]$List,
    [switch]$Text
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Read-Index([string]$g) {
    $lpc = [IO.File]::ReadAllBytes((Join-Path $GameDir "Data\$g\data.lpc"))
    $magic = [Text.Encoding]::ASCII.GetString($lpc, 0, 4)
    if ($magic -ne 'DDDP') { throw "data.lpc の形式が想定外です ($magic)" }
    $n = [int](($lpc.Length - 16) / 24)
    for ($i = 0; $i -lt $n; $i++) {
        $b = 16 + 24 * $i
        [pscustomobject]@{
            Id     = [BitConverter]::ToUInt32($lpc, $b)
            Size   = [BitConverter]::ToUInt32($lpc, $b + 4)
            Dpc    = [BitConverter]::ToUInt32($lpc, $b + 8)
            Offset = [BitConverter]::ToUInt64($lpc, $b + 16)
        }
    }
}

function Read-Entry([string]$g, $e) {
    $path = Join-Path $GameDir ("Data\{0}\{1:D4}.dpc" -f $g, $e.Dpc)
    $fs = [IO.File]::OpenRead($path)
    try {
        $buf = New-Object byte[] $e.Size
        [void]$fs.Seek([long]$e.Offset, 'Begin')
        $read = 0
        while ($read -lt $buf.Length) { $r = $fs.Read($buf, $read, $buf.Length - $read); if ($r -le 0) { break }; $read += $r }
    } finally { $fs.Close() }
    for ($i = 0; $i -lt $buf.Length; $i++) { $buf[$i] = $buf[$i] -bxor 0xFF }   # 復号 = 全バイトのビット反転
    return ,$buf
}

function Guess-Ext([byte[]]$d) {
    $h = [Text.Encoding]::ASCII.GetString($d, 0, [Math]::Min(16, $d.Length))
    if ($h.StartsWith('DDS '))      { return '.dds' }
    if ($h.StartsWith('RIFF'))      { return '.wav' }
    if ($h.StartsWith('DXBC'))      { return '.dxbc' }
    if ($h.StartsWith('BM'))        { return '.bmp' }
    if ($h.Substring(1).StartsWith('PNG')) { return '.png' }
    if ($h.StartsWith('<?xml'))     { return '.xml' }
    if ($h.StartsWith('CSVBIN'))    { return '.csvbin' }
    if ($h.StartsWith('//') -or $h.StartsWith('<<-')) { return '.csv' }
    if ($h.StartsWith('xsi '))      { return '.xsi' }
    return '.bin'
}

function Test-TextTable([byte[]]$d) {
    if ($d.Length -lt 12) { return $false }
    $n = [BitConverter]::ToUInt32($d, 0)
    if ($n -eq 0 -or (4 + 8 * [long]$n) -ge $d.Length) { return $false }
    for ($i = 0; $i -lt $n; $i++) {
        $lo  = [BitConverter]::ToUInt32($d, 4 + 8 * $i)
        $off = [BitConverter]::ToUInt32($d, 8 + 8 * $i)
        if ($lo -lt (4 + 8 * $n) -or $lo -ge $d.Length) { return $false }
        if ($off -lt (4 + 8 * $n) -or $off -ge $d.Length) { return $false }
    }
    return $true
}

function Convert-TextTable([byte[]]$d, [string]$outPath) {
    # 形式: [件数 u32] + 件数 x [ラベル名の位置 u32, 本文の位置 u32]
    #       + ラベル名 (ASCII, 0終端) + 本文 (UTF-16LE, 0終端)
    $n = [BitConverter]::ToUInt32($d, 0)
    $sb = New-Object Text.StringBuilder
    for ($i = 0; $i -lt $n; $i++) {
        $lo  = [int][BitConverter]::ToUInt32($d, 4 + 8 * $i)
        $off = [int][BitConverter]::ToUInt32($d, 8 + 8 * $i)
        $le = $lo; while ($le -lt $d.Length -and $d[$le] -ne 0) { $le++ }
        $lab = [Text.Encoding]::ASCII.GetString($d, $lo, $le - $lo)
        $end = $off
        while ($end + 1 -lt $d.Length -and ($d[$end] -ne 0 -or $d[$end + 1] -ne 0)) { $end += 2 }
        $s = [Text.Encoding]::Unicode.GetString($d, $off, $end - $off)
        [void]$sb.AppendLine(('[{0}] {1}' -f $lab, ($s -replace "`r?`n", ' / ')))
    }
    [IO.File]::WriteAllText($outPath, $sb.ToString(), (New-Object Text.UTF8Encoding $true))
}

foreach ($g in $Group) {
    $idx = @(Read-Index $g)
    if ($List) {
        $rows = foreach ($e in $idx) {
            $p = Join-Path $GameDir ("Data\{0}\{1:D4}.dpc" -f $g, $e.Dpc)
            $head = ''
            if ($e.Size -gt 0 -and (Test-Path -LiteralPath $p)) {
                $fs = [IO.File]::OpenRead($p); [void]$fs.Seek([long]$e.Offset, 'Begin')
                $hb = New-Object byte[] ([Math]::Min(16, $e.Size)); [void]$fs.Read($hb, 0, $hb.Length); $fs.Close()
                for ($i = 0; $i -lt $hb.Length; $i++) { $hb[$i] = $hb[$i] -bxor 0xFF }
                $head = Guess-Ext $hb
            }
            [pscustomobject]@{ Id = $e.Id; Type = $head; Size = $e.Size; Dpc = ('{0:D4}.dpc' -f $e.Dpc); Offset = $e.Offset }
        }
        $csv = Join-Path $OutDir "index_$g.csv"
        $rows | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $csv
        Write-Host "$g : $($idx.Count) 件 -> $csv"
    }
    if ($Id) {
        foreach ($want in $Id) {
            $e = $idx | Where-Object { $_.Id -eq $want } | Select-Object -First 1
            if (-not $e) { Write-Host "$g に ID $want はありません"; continue }
            $d = Read-Entry $g $e
            $out = Join-Path $OutDir ('{0}_{1:D5}{2}' -f $g, $want, (Guess-Ext $d))
            [IO.File]::WriteAllBytes($out, $d)
            Write-Host "取り出し: $out ($($e.Size) バイト)"
            if ($Text -and (Test-TextTable $d)) {
                $t = [IO.Path]::ChangeExtension($out, '.txt')
                Convert-TextTable $d $t
                Write-Host "  テキスト変換: $t"
            }
        }
    }
}
