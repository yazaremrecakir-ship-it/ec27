# EC 27 Super Version 1.0 - modern installer (no Python needed; PowerShell is built into Windows)
# EC27 Gameplay Studio by Emre Cakir
#   Normal use:   double-click INSTALL.bat   (opens the installer window)
#   Command line: powershell -ExecutionPolicy Bypass -File EC27_Installer.ps1 -Dir "F:\Game\SiderAddons" -Silent [-Uninstall] [-NoStudio] [-Lang tr|en|es|ru] [-KeepOldMods]
param(
    [string]$Dir = "",
    [switch]$Silent,
    [switch]$Uninstall,
    [switch]$NoStudio,
    [switch]$NoFlmarkt,
    [switch]$NoShortcut,
    [switch]$NoBrowser,
    [string]$Lang = "",
    [switch]$KeepOldMods
)
$ErrorActionPreference = "Stop"
# any crash is written to a log (the console window is hidden, so nobody would see it) and shown in a message box
trap {
    try { [System.IO.File]::WriteAllText((Join-Path ([System.IO.Path]::GetTempPath()) "EC27_Installer_error.log"), ($_ | Out-String)) } catch {}
    if (-not $Silent) { try { Add-Type -AssemblyName System.Windows.Forms; [void][System.Windows.Forms.MessageBox]::Show(("EC27 installer error:`n`n" + $_.Exception.Message + "`n`nLog: %TEMP%\EC27_Installer_error.log"), "EC 27 Super Version") } catch {} }
    else { Write-Host ("ERROR: " + $_.Exception.Message) }
    exit 1
}
# windowed mode: hide the black console window that PowerShell opens behind the installer
if (-not $Silent -and $env:OS -eq "Windows_NT") {
    try {
        Add-Type -Namespace EC27 -Name Win -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);'
        $h = [EC27.Win]::GetConsoleWindow(); if ($h -ne [IntPtr]::Zero) { [void][EC27.Win]::ShowWindow($h, 0) }
    } catch {}
}
$VERSION = "1.0"
$MARK = ";EC27-SUITE-DISABLED "
$OLD_MODS = @("fl27_referee.lua", "realism-score.lua", "fl27_world_archive.lua")
$ENGINES = @("tempo", "referee", "realism", "archive")
$EVENTS = @("display_frame", "set_match_settings", "overlay", "key_down", "engine_events", "frame_wrapper", "tempo_write")
$OWN_FILES = @("ec27.lua", "ec27_Profiles.ini", "ec27_Settings.ini")
$Here = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$script:LOG = New-Object System.Collections.ArrayList
function Say([string]$s) { [void]$script:LOG.Add($s); if (-not $script:WebMode) { Write-Host $s } }
$script:WebMode = $false

# ------------------------------------------------------------ text io (keeps BOM + CRLF)
function Read-Ini([string]$path) {
    $raw = [System.IO.File]::ReadAllBytes($path)
    $bom = ($raw.Length -ge 3 -and $raw[0] -eq 0xEF -and $raw[1] -eq 0xBB -and $raw[2] -eq 0xBF)
    $start = 0; if ($bom) { $start = 3 }
    try {
        $strict = New-Object System.Text.UTF8Encoding($false, $true)
        $txt = $strict.GetString($raw, $start, $raw.Length - $start)
    } catch {
        $txt = [System.Text.Encoding]::GetEncoding(1254).GetString($raw, $start, $raw.Length - $start)
    }
    $crlf = $txt.Contains("`r`n")
    $txt = $txt.Replace("`r`n", "`n").Replace("`r", "`n")
    return @{ text = $txt; bom = $bom; crlf = $crlf }
}
function Write-Ini([string]$path, [string]$txt, [bool]$bom, [bool]$crlf) {
    if ($crlf) { $txt = $txt.Replace("`n", "`r`n") }
    $data = $Utf8.GetBytes($txt)
    if ($bom) { $data = [byte[]](0xEF, 0xBB, 0xBF) + $data }
    [System.IO.File]::WriteAllBytes($path, $data)
}
function Parse-Kv([string]$path) {
    $d = @{}
    if (-not (Test-Path -LiteralPath $path)) { return $d }
    $r = Read-Ini $path
    foreach ($ln in $r.text.Split("`n")) {
        $t = $ln.Trim()
        if ($t.Length -eq 0 -or $t[0] -eq ';' -or $t[0] -eq '#') { continue }
        if ($t -match '^(\w+)\s*=\s*(.*?)\s*$') { $d[$Matches[1]] = $Matches[2] }
    }
    return $d
}
function Module-Of([string]$line) {
    if ($line -match '^\s*lua\.module\s*=\s*"([^"]*)"') {
        return ([System.IO.Path]::GetFileName($Matches[1].Replace("\", "/"))).ToLower()
    }
    return $null
}
function Set-Key([System.Collections.ArrayList]$lines, [string]$key, [string]$val) {
    $pat = '^\s*;?\s*' + [regex]::Escape($key) + '\s*='
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match $pat) { $lines[$i] = "$key = $val"; return "set" }
    }
    $lines.Insert(0, "$key = $val")
    return "added"
}

# ------------------------------------------------------------ detection
function Find-Sider {
    $cands = New-Object System.Collections.ArrayList
    foreach ($drv in [System.IO.DriveInfo]::GetDrives()) {
        $root = $drv.Name
        foreach ($sub in @("", "SP Football Life 2027", "Football Life 2027", "FL27", "PES 2021", "Games")) {
            [void]$cands.Add((Join-Path $root $sub))
        }
    }
    $here = (Get-Location).Path
    [void]$cands.Add($here); [void]$cands.Add((Join-Path $here "SiderAddons")); [void]$cands.Add((Split-Path -Parent $here))
    [void]$cands.Add($Here); [void]$cands.Add((Join-Path $Here "SiderAddons")); [void]$cands.Add((Split-Path -Parent $Here))
    foreach ($c in $cands) {
        foreach ($p in @($c, (Join-Path $c "SiderAddons"), (Join-Path $c "sider"))) {
            if ((Test-Path -LiteralPath (Join-Path $p "sider.ini")) -and (Test-Path -LiteralPath (Join-Path $p "modules") -PathType Container)) { return $p }
        }
    }
    return $null
}

# ------------------------------------------------------------ install
function Install-EC27([string]$root, [bool]$keepOld, [string]$lang) {
    $ini = Join-Path $root "sider.ini"
    $mods = Join-Path $root "modules"
    if (-not (Test-Path -LiteralPath $ini)) { throw "sider.ini not found: $ini" }
    New-Item -ItemType Directory -Force -Path $mods | Out-Null
    $bk = Join-Path (Join-Path $root "EC27_Backup") (Get-Date -Format "yyyyMMdd_HHmmss")
    New-Item -ItemType Directory -Force -Path (Join-Path $bk "modules") | Out-Null
    Copy-Item -LiteralPath $ini -Destination (Join-Path $bk "sider.ini")
    foreach ($f in ($OWN_FILES + @("fl27_referee.ini", "fl27_referee.lua", "realism-score.lua", "fl27_world_archive.lua"))) {
        $p = Join-Path $mods $f
        if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination (Join-Path (Join-Path $bk "modules") $f) }
    }
    [System.IO.File]::WriteAllText((Join-Path $bk "backup.json"), ('{"version": "' + $VERSION + '", "time": ' + [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + '}'), $Utf8)
    Say ("Backup -> " + $bk)

    $pl = Join-Path $Here "payload"
    Copy-Item -LiteralPath (Join-Path $pl "ec27.lua") -Destination (Join-Path $mods "ec27.lua") -Force; Say "ec27.lua installed"
    $prof = Join-Path $mods "ec27_Profiles.ini"
    if (Test-Path -LiteralPath $prof) { Say "ec27_Profiles.ini kept (your presets are untouched)" }
    else { Copy-Item -LiteralPath (Join-Path $pl "ec27_Profiles.ini") -Destination $prof; Say "ec27_Profiles.ini default presets installed" }

    # settings (migrate fl27_referee.ini into ref_* keys once)
    $sett = Join-Path $mods "ec27_Settings.ini"
    $cur = Parse-Kv $sett
    $oldRef = Parse-Kv (Join-Path $mods "fl27_referee.ini")
    $map = [ordered]@{ mode = "ref_mode"; foul_thresh = "ref_foul_thresh"; yellow_prob = "ref_yellow_prob"; red_prob = "ref_red_prob";
        foul_severity = "ref_foul_severity"; h40 = "ref_h40"; a40 = "ref_a40"; h60 = "ref_h60"; a60 = "ref_a60"; drunk_interval = "ref_drunk_interval" }
    $new = [ordered]@{ active_profile = ""; realism = "1"; ref_mode = "AUTO"; ref_foul_thresh = "0.330"; ref_yellow_prob = "1050"; ref_red_prob = "1000";
        ref_foul_severity = "110"; ref_h40 = "40"; ref_a40 = "40"; ref_h60 = "60"; ref_a60 = "60"; ref_drunk_interval = "12" }
    foreach ($k in $cur.Keys) { $new[$k] = $cur[$k] }
    $migrated = $false
    $hasRef = $false; foreach ($k in $cur.Keys) { if ($k.StartsWith("ref_")) { $hasRef = $true } }
    if (-not $hasRef) {
        foreach ($o in $map.Keys) { if ($oldRef.ContainsKey($o)) { $new[$map[$o]] = $oldRef[$o]; $migrated = $true } }
    }
    if (-not $cur.ContainsKey("realism")) {
        if (Test-Path -LiteralPath (Join-Path $mods "realism-score.lua")) { $new["realism"] = "1" }
    }
    $lg = "tr"
    if (@("tr", "en", "es", "ru") -contains $lang) { $lg = $lang }
    elseif ($cur.ContainsKey("lang") -and (@("tr", "en", "es", "ru") -contains $cur["lang"])) { $lg = $cur["lang"] }
    $cs = "ascii"; if ($cur.ContainsKey("charset") -and (@("ascii", "utf8") -contains $cur["charset"])) { $cs = $cur["charset"] }
    $b = New-Object System.Text.StringBuilder
    [void]$b.Append("; EC27 Gameplay Suite v$VERSION - global settings (By Emre Cakir)`n")
    [void]$b.Append("active_profile=" + $new["active_profile"] + "`nrealism=" + $new["realism"] + "`n")
    [void]$b.Append("; overlay language: tr | en | es | ru   (NUM/ switches in game)`nlang=$lg`n")
    [void]$b.Append("; overlay characters: ascii (safe) | utf8 (native letters, needs a font that has them)  (NUM. switches in game)`ncharset=$cs`n")
    [void]$b.Append("; engine switches (1 = on, 0 = off) - for troubleshooting`n")
    foreach ($k in $ENGINES) { [void]$b.Append("engine_$k=1`n") }
    foreach ($k in $EVENTS) { [void]$b.Append("ev_$k=1`n") }
    [void]$b.Append("ev_frame_mode=0`n")
    [void]$b.Append("; default referee (used by presets that have no [NAME_REF] section)`n")
    foreach ($k in $new.Keys) { if ($k.StartsWith("ref_")) { [void]$b.Append("$k=" + $new[$k] + "`n") } }
    Write-Ini $sett $b.ToString() $false $true
    $msg = "ec27_Settings.ini written"; if ($migrated) { $msg += " (referee settings migrated from fl27_referee.ini)" }
    Say $msg

    # sider.ini (preserve BOM / CRLF)
    $r = Read-Ini $ini
    $lines = New-Object System.Collections.ArrayList
    foreach ($x in $r.text.Split("`n")) { [void]$lines.Add($x) }
    foreach ($kv in @(@("luajit.ext.enabled", "1"), @("match-stats.enabled", "1"), @("lua.enabled", "1"))) {
        $res = Set-Key $lines $kv[0] $kv[1]; Say ("sider.ini: " + $kv[0] + " = " + $kv[1] + " ($res)")
    }
    $out = New-Object System.Collections.ArrayList
    $have = $false
    foreach ($ln in $lines) {
        $mn = Module-Of $ln
        if ($mn -and ($OLD_MODS -contains $mn) -and -not $keepOld) {
            [void]$out.Add($MARK + $ln.TrimStart()); Say "sider.ini: disabled $mn (embedded in EC27 now)"; continue
        }
        if ($mn -eq "ec27.lua") {
            if ($have) { Say "sider.ini: duplicate ec27.lua line removed"; continue }
            $have = $true
        }
        [void]$out.Add($ln)
    }
    if (-not $have) {
        $idx = -1
        for ($i = 0; $i -lt $out.Count; $i++) { if (Module-Of $out[$i]) { $idx = $i } }
        $entry = 'lua.module = "ec27.lua"'
        if ($idx -ge 0) { $out.Insert($idx + 1, $entry) }
        else {
            while ($out.Count -gt 0 -and $out[$out.Count - 1].Trim() -eq "") { $out.RemoveAt($out.Count - 1) }
            [void]$out.Add(""); [void]$out.Add($entry); [void]$out.Add("")
        }
        Say 'sider.ini: lua.module = "ec27.lua" added'
    }
    Write-Ini $ini (($out.ToArray()) -join "`n") $r.bom $r.crlf
    return $bk
}

function Uninstall-EC27([string]$root) {
    $base = Join-Path $root "EC27_Backup"
    if (-not (Test-Path -LiteralPath $base)) { throw "No backup folder found." }
    $snaps = @(Get-ChildItem -LiteralPath $base -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "sider.ini") } | Sort-Object Name)
    if ($snaps.Count -eq 0) { throw "No backup found." }
    $bk = $snaps[0].FullName          # the OLDEST = state before the first EC27 install
    Copy-Item -LiteralPath (Join-Path $bk "sider.ini") -Destination (Join-Path $root "sider.ini") -Force; Say ("sider.ini restored from " + $snaps[0].Name)
    $mods = Join-Path $root "modules"
    $bm = Join-Path $bk "modules"
    foreach ($f in (Get-ChildItem -LiteralPath $bm -File)) {
        Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $mods $f.Name) -Force; Say ("restored " + $f.Name)
    }
    $rem = Join-Path $base ("removed_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
    foreach ($f in $OWN_FILES) {
        if ((-not (Test-Path -LiteralPath (Join-Path $bm $f))) -and (Test-Path -LiteralPath (Join-Path $mods $f))) {
            New-Item -ItemType Directory -Force -Path $rem | Out-Null
            Move-Item -LiteralPath (Join-Path $mods $f) -Destination (Join-Path $rem $f)
            Say ("moved $f -> " + (Split-Path -Leaf $rem) + " (kept, nothing is deleted)")
        }
    }
    return $bk
}


# ------------------------------------------------------------ Studio (control panel) install / remove
function Studio-Dir { 
    $b = $env:EC27_STUDIO_DIR
    if (-not $b) { $b = Join-Path $(if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { [Environment]::GetFolderPath("LocalApplicationData") }) "EC27_Studio" }
    return $b
}
function Studio-Cfg-Path {
    $base = if ($env:APPDATA) { $env:APPDATA } else { [Environment]::GetFolderPath("ApplicationData") }
    return (Join-Path (Join-Path $base "ECGameplayStudio") "studio_config.json")
}
function Desktop-Link { $d = [Environment]::GetFolderPath("Desktop"); if (-not $d) { return $null }; return (Join-Path $d "EC27 Gameplay Studio.lnk") }

function Install-Studio([string]$root, [string]$lang, [bool]$shortcut) {
    $src = Join-Path $Here "studio"
    $py = Join-Path $Here "runtime\python"
    if (-not (Test-Path -LiteralPath (Join-Path $src "studio.py"))) { throw "studio files missing in the package" }
    $dst = Studio-Dir
    if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Copy-Item -LiteralPath (Join-Path $src "studio.py") -Destination $dst
    Copy-Item -LiteralPath (Join-Path $src "web") -Destination (Join-Path $dst "web") -Recurse
    if (Test-Path -LiteralPath (Join-Path $py "python.exe")) {
        Copy-Item -LiteralPath $py -Destination (Join-Path $dst "python") -Recurse
        Say "Studio: private Python runtime copied (nothing is installed system-wide)"
    } else { Say "Studio: no bundled Python found - the system Python will be used" }
    $bat = "@echo off`r`nchcp 65001 >nul`r`ncd /d `"%~dp0`"`r`nif exist `"%~dp0python\python.exe`" (`"%~dp0python\python.exe`" studio.py) else (where py >nul 2>nul && (py -3 studio.py) || python studio.py)`r`nif errorlevel 1 pause`r`n"
    [System.IO.File]::WriteAllText((Join-Path $dst "EC27_Studio.bat"), $bat, (New-Object System.Text.UTF8Encoding($false)))
    # pre-seed the Studio config so it opens already connected to this Sider folder
    $cp = Studio-Cfg-Path
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $cp) | Out-Null
    $cfg = @{ folder = $root; ui_lang = $(if (@("tr", "en", "es", "ru") -contains $lang) { $lang } else { "tr" }) }
    if (Test-Path -LiteralPath $cp) {
        try { $old = Get-Content -LiteralPath $cp -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($p in $old.PSObject.Properties) { if ($p.Name -ne "folder") { $cfg[$p.Name] = $p.Value } } } catch {}
    }
    [System.IO.File]::WriteAllText($cp, (ConvertTo-Json -InputObject $cfg), $Utf8)
    Say ("Studio installed -> " + $dst)
    if ($shortcut) {
        try {
            $sh = New-Object -ComObject WScript.Shell
            $lp = Desktop-Link; if (-not $lp) { throw "no desktop" }
            $lnk = $sh.CreateShortcut($lp)
            $pw = Join-Path $dst "python\pythonw.exe"
            if (Test-Path -LiteralPath $pw) { $lnk.TargetPath = $pw; $lnk.Arguments = '"' + (Join-Path $dst "studio.py") + '"' }
            else { $lnk.TargetPath = (Join-Path $dst "EC27_Studio.bat"); $lnk.WindowStyle = 7 }
            $lnk.WorkingDirectory = $dst
            $lnk.Description = "EC27 Gameplay Studio by Emre Cakir"
            $lnk.Save()
            Say "Desktop shortcut created: EC27 Gameplay Studio"
        } catch { Say "Desktop shortcut skipped" }
    }
    return $dst
}
function Uninstall-Studio {
    $dst = Studio-Dir
    if (Test-Path -LiteralPath $dst) {
        # stop a running Studio that lives in this folder, then remove our own program folder
        try { Get-Process -Name python -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($dst) } | Stop-Process -Force } catch {}
        try { Remove-Item -LiteralPath $dst -Recurse -Force; Say "Studio removed (your Studio settings and presets are kept)" } catch { Say "Studio folder could not be fully removed (is it running?)" }
    }
    $l = Desktop-Link
    if ($l -and (Test-Path -LiteralPath $l)) { Remove-Item -LiteralPath $l -Force; Say "Desktop shortcut removed" }
}
function Studio-Installed { return (Test-Path -LiteralPath (Join-Path (Studio-Dir) "studio.py")) }
function Ec27-Installed([string]$root) {
    if (-not $root -or -not (Test-Path -LiteralPath (Join-Path $root "sider.ini"))) { return $false }
    $r = Read-Ini (Join-Path $root "sider.ini")
    foreach ($ln in $r.text.Split("`n")) { if ((Module-Of $ln) -eq "ec27.lua") { return $true } }
    return $false
}
function Valid-Sider([string]$p) {
    return ($p -and (Test-Path -LiteralPath (Join-Path $p "sider.ini")) -and (Test-Path -LiteralPath (Join-Path $p "modules") -PathType Container))
}


# ------------------------------------------------------------ FLMarkt (career / transfers / season stats app) install / remove
function Flm-Dir([string]$root) { return (Join-Path (Split-Path -Parent $root.TrimEnd('\', '/')) "FLMarkt") }
function Flm-Zip { return (Join-Path $Here "flmarkt\FLMarkt.zip") }
function Flm-Desktop-Link { $d = [Environment]::GetFolderPath("Desktop"); if (-not $d) { return $null }; return (Join-Path $d "FLMarkt.lnk") }
function Flm-Installed([string]$root) { return (Test-Path -LiteralPath (Join-Path (Flm-Dir $root) "FLMarkt.exe")) }

function Install-FLMarkt([string]$root, [bool]$shortcut) {
    $zip = Flm-Zip
    if (-not (Test-Path -LiteralPath $zip)) { throw "flmarkt\FLMarkt.zip is missing in the package" }
    $dst = Flm-Dir $root
    $parent = Split-Path -Parent $dst
    $ts = Get-Date -Format "yyyyMMdd_HHmmss"
    # an app.html of an earlier FLMarkt is kept in the backup folder before it is replaced
    $oldHtml = Join-Path $dst "_internal\app.html"
    if (Test-Path -LiteralPath $oldHtml) {
        $bk = Join-Path (Join-Path $root "EC27_Backup") $ts
        New-Item -ItemType Directory -Force -Path $bk | Out-Null
        Copy-Item -LiteralPath $oldHtml -Destination (Join-Path $bk "FLMarkt_app.html") -Force
        Say "FLMarkt: previous app.html saved to the backup folder"
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $z = [System.IO.Compression.ZipFile]::OpenRead($zip)
    $n = 0
    try {
        foreach ($e in $z.Entries) {
            if (-not $e.Name) { continue }
            $rel = $e.FullName.Replace("/", [string][IO.Path]::DirectorySeparatorChar)
            $target = Join-Path $parent $rel
            $dir = Split-Path -Parent $target
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $true)
            $n++
        }
    } finally { $z.Dispose() }
    Say ("FLMarkt: " + $n + " files installed -> " + $dst)
    # config.json: keep a valid existing one, otherwise point FLMarkt at this Sider folder's archive
    $arch = Join-Path $root "content\world-archive"
    New-Item -ItemType Directory -Force -Path $arch | Out-Null
    $cfgp = Join-Path $dst "config.json"
    $keep = $false
    if (Test-Path -LiteralPath $cfgp) {
        try { $c = Get-Content -LiteralPath $cfgp -Raw -Encoding UTF8 | ConvertFrom-Json; if ($c.archive_dir -and (Test-Path -LiteralPath ([string]$c.archive_dir))) { $keep = $true } } catch {}
    }
    if ($keep) { Say "FLMarkt: config.json kept" }
    else {
        [System.IO.File]::WriteAllText($cfgp, (ConvertTo-Json -InputObject @{ archive_dir = $arch }), $Utf8)
        Say "FLMarkt: config.json written (archive folder = content\world-archive)"
    }
    [System.IO.File]::WriteAllText((Join-Path $dst ".ec27_installed"), "EC27 Super Version $VERSION`n", $Utf8)
    if ($shortcut) {
        try {
            $lp = Flm-Desktop-Link; if (-not $lp) { throw "no desktop" }
            $sh = New-Object -ComObject WScript.Shell
            $lnk = $sh.CreateShortcut($lp)
            $lnk.TargetPath = (Join-Path $dst "FLMarkt.exe"); $lnk.WorkingDirectory = $dst; $lnk.Description = "FLMarkt - career, transfers and season stats"
            $lnk.Save(); Say "Desktop shortcut created: FLMarkt"
        } catch { Say "FLMarkt desktop shortcut skipped" }
    }
    return $dst
}
function Uninstall-FLMarkt([string]$root) {
    $dst = Flm-Dir $root
    if (-not (Test-Path -LiteralPath $dst)) { return }
    if (-not (Test-Path -LiteralPath (Join-Path $dst ".ec27_installed"))) { Say "FLMarkt: not installed by this installer - left untouched"; return }
    try { Get-Process -Name FLMarkt -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($dst) } | Stop-Process -Force } catch {}
    $rem = Join-Path (Join-Path $root "EC27_Backup") ("removed_" + (Get-Date -Format "yyyyMMdd_HHmmss") + "_FLMarkt")
    New-Item -ItemType Directory -Force -Path $rem | Out-Null
    try { Move-Item -LiteralPath $dst -Destination (Join-Path $rem "FLMarkt"); Say ("FLMarkt moved to " + (Split-Path -Leaf $rem) + " (your data in content\world-archive is untouched)") }
    catch { Say "FLMarkt folder could not be moved (is it running?)" }
    $l = Flm-Desktop-Link
    if ($l -and (Test-Path -LiteralPath $l)) { Remove-Item -LiteralPath $l -Force; Say "FLMarkt desktop shortcut removed" }
}

# ------------------------------------------------------------ one action (shared by CLI and window)
function Do-Install([string]$root, [bool]$withStudio, [bool]$shortcut, [string]$lang, [bool]$keepOld, [bool]$withFlm) {
    $script:LOG.Clear()
    $bk = Install-EC27 $root $keepOld $lang
    $sd = ""
    if ($withStudio) { $sd = Install-Studio $root $lang $shortcut }
    if ($withFlm) { [void](Install-FLMarkt $root $shortcut) }
    return @{ ok = $true; backup = $bk; studio = $sd; log = @($script:LOG.ToArray()) }
}
function Do-Uninstall([string]$root, [bool]$withStudio, [bool]$withFlm) {
    $script:LOG.Clear()
    $bk = ""
    try { $bk = Uninstall-EC27 $root } catch { if (-not $withStudio) { throw } else { Say ("EC27 mod: " + $_.Exception.Message) } }
    if ($withStudio) { Uninstall-Studio }
    if ($withFlm) { Uninstall-FLMarkt $root }
    return @{ ok = $true; backup = $bk; log = @($script:LOG.ToArray()) }
}

# ------------------------------------------------------------ command line mode
if ($Silent -or $Dir) {
    try {
        $root = $Dir; if (-not $root) { $root = Find-Sider }
        if (-not (Valid-Sider $root)) { throw ("sider.ini not found in: " + $root) }
        if ($Uninstall) { [void](Do-Uninstall $root $true (-not $NoFlmarkt)) } else { [void](Do-Install $root (-not $NoStudio) (-not $NoShortcut) $Lang ([bool]$KeepOldMods) (-not $NoFlmarkt)) }
        exit 0
    } catch { Write-Host ("ERROR: " + $_.Exception.Message); exit 1 }
}

# ------------------------------------------------------------ installer window (local page, opened in an app-style browser window)
$script:WebMode = $true
$token = [guid]::NewGuid().ToString("N")
$listener = $null; $port = 0
foreach ($try in 1..30) {
    $port = Get-Random -Minimum 49152 -Maximum 65000
    foreach ($h in @("localhost", "127.0.0.1")) {
        try {
            $l = New-Object System.Net.HttpListener
            $l.Prefixes.Add("http://$h`:$port/")
            $l.Start()
            $listener = $l; $hostName = $h; break
        } catch { try { $l.Close() } catch {} }
    }
    if ($listener) { break }
}
if (-not $listener) { Write-Host "Could not start the local installer page."; exit 1 }
$url = "http://$hostName`:$port/?t=$token"
Write-Host "EC 27 Super Version installer: $url"

function Send([object]$ctx, [int]$code, [string]$type, [byte[]]$bytes) {
    $ctx.Response.StatusCode = $code
    $ctx.Response.ContentType = $type
    $ctx.Response.Headers.Add("Cache-Control", "no-store")
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.OutputStream.Close()
}
function Send-Json([object]$ctx, [object]$obj, [int]$code = 200) {
    Send $ctx $code "application/json; charset=utf-8" ($Utf8.GetBytes((ConvertTo-Json -InputObject $obj -Depth 6 -Compress)))
}
function State-Of([string]$root) {
    return @{
        version = $VERSION
        folder = $root
        valid = [bool](Valid-Sider $root)
        installed = [bool](Ec27-Installed $root)
        studio = [bool](Studio-Installed)
        flmarkt = [bool]($root -and (Flm-Installed $root))
        flmarktBundled = [bool](Test-Path -LiteralPath (Flm-Zip))
        studioDir = (Studio-Dir)
        bundledPython = [bool](Test-Path -LiteralPath (Join-Path $Here "runtime\python\python.exe"))
        lang = $(if ((Get-Culture).TwoLetterISOLanguageName -eq "tr") { "tr" } else { "en" })
    }
}

if (-not $NoBrowser) {
    $opened = $false
    $edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
              "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe") | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
    if ($edge) {
        try { Start-Process -FilePath $edge -ArgumentList @("--app=$url", "--window-size=1000,760") ; $opened = $true } catch {}
    }
    if (-not $opened) { try { Start-Process $url } catch { Write-Host "Open this address in your browser: $url" } }
}

$uiFile = Join-Path $Here "ui\index.html"
$lastPing = Get-Date; $pinged = $false; $startAt = Get-Date
$curRoot = Find-Sider
$stop = $false
while (-not $stop) {
    $ar = $listener.BeginGetContext($null, $null)
    while (-not $ar.AsyncWaitHandle.WaitOne(1000)) {
        $idle = ((Get-Date) - $lastPing).TotalSeconds
        if (($pinged -and $idle -gt 25) -or ((-not $pinged) -and ((Get-Date) - $startAt).TotalSeconds -gt 180)) { $stop = $true; break }
    }
    if ($stop) { break }
    $ctx = $listener.EndGetContext($ar)
    try {
        $req = $ctx.Request
        $path = $req.Url.AbsolutePath
        if ($path -eq "/" -or $path -eq "/index.html") {
            if ($req.QueryString["t"] -ne $token) { Send $ctx 403 "text/plain" ($Utf8.GetBytes("forbidden")); continue }
            Send $ctx 200 "text/html; charset=utf-8" ([System.IO.File]::ReadAllBytes($uiFile)); continue
        }
        if (-not $path.StartsWith("/api/") -or $req.Headers["X-Token"] -ne $token) { Send $ctx 403 "text/plain" ($Utf8.GetBytes("forbidden")); continue }
        $body = $null
        if ($req.HasEntityBody) {
            $sr = New-Object System.IO.StreamReader($req.InputStream, $Utf8)
            $raw = $sr.ReadToEnd(); $sr.Close()
            if ($raw) { $body = $raw | ConvertFrom-Json }
        }
        switch ($path) {
            "/api/ping" { $lastPing = Get-Date; $pinged = $true; Send-Json $ctx @{ ok = $true } }
            "/api/state" { Send-Json $ctx (State-Of $curRoot) }
            "/api/check" { $curRoot = [string]$body.dir; Send-Json $ctx (State-Of $curRoot) }
            "/api/ls" {
                $p = [string]$body.path
                $list = New-Object System.Collections.ArrayList
                $cur = ""; $parent = ""; $hasSider = $false; $err = ""
                try {
                    if (-not $p) {
                        foreach ($dr in [System.IO.DriveInfo]::GetDrives()) {
                            if ($dr.IsReady) {
                                $lbl = ""; try { $lbl = $dr.VolumeLabel } catch {}
                                $nm = $dr.Name; if ($lbl) { $nm = $dr.Name + "  (" + $lbl + ")" }
                                [void]$list.Add(@{ n = $nm; p = $dr.Name; s = [bool](Test-Path -LiteralPath (Join-Path $dr.Name "sider.ini")) })
                            }
                        }
                    } else {
                        $cur = [System.IO.Path]::GetFullPath($p)
                        if (-not [System.IO.Directory]::Exists($cur)) { throw "folder not found" }
                        $pi = [System.IO.Directory]::GetParent($cur)
                        if ($pi) { $parent = $pi.FullName }
                        $hasSider = [bool](Test-Path -LiteralPath (Join-Path $cur "sider.ini"))
                        $names = [System.IO.Directory]::GetDirectories($cur) | Sort-Object
                        foreach ($d in $names) {
                            $n = [System.IO.Path]::GetFileName($d)
                            if ($n.StartsWith('$') -or $n -eq "System Volume Information") { continue }
                            [void]$list.Add(@{ n = $n; p = $d; s = [bool](Test-Path -LiteralPath (Join-Path $d "sider.ini")) })
                            if ($list.Count -ge 600) { break }
                        }
                    }
                } catch { $err = $_.Exception.Message }
                Send-Json $ctx @{ cur = $cur; parent = $parent; hasSider = $hasSider; err = $err; dirs = @($list.ToArray()) }
            }
            "/api/install" {
                try {
                    $curRoot = [string]$body.dir
                    if (-not (Valid-Sider $curRoot)) { throw "sider.ini not found in the chosen folder" }
                    $r = Do-Install $curRoot ([bool]$body.studio) ([bool]$body.shortcut) ([string]$body.lang) $false ([bool]$body.flmarkt)
                    $r.state = State-Of $curRoot
                    Send-Json $ctx $r
                } catch { Send-Json $ctx @{ ok = $false; error = $_.Exception.Message; log = @($script:LOG.ToArray()) } }
            }
            "/api/uninstall" {
                try {
                    $curRoot = [string]$body.dir
                    if (-not (Valid-Sider $curRoot)) { throw "sider.ini not found in the chosen folder" }
                    $r = Do-Uninstall $curRoot ([bool]$body.studio) ([bool]$body.flmarkt)
                    $r.state = State-Of $curRoot
                    Send-Json $ctx $r
                } catch { Send-Json $ctx @{ ok = $false; error = $_.Exception.Message; log = @($script:LOG.ToArray()) } }
            }
            "/api/open_studio" {
                try {
                    $bat = Join-Path (Studio-Dir) "EC27_Studio.bat"
                    if (-not (Test-Path -LiteralPath $bat)) { throw "Studio is not installed" }
                    $pw = Join-Path (Studio-Dir) "python\pythonw.exe"
                    if (Test-Path -LiteralPath $pw) { Start-Process -FilePath $pw -ArgumentList @(('"' + (Join-Path (Studio-Dir) "studio.py") + '"')) -WorkingDirectory (Studio-Dir) }
                    else { Start-Process -FilePath $bat -WorkingDirectory (Studio-Dir) -WindowStyle Minimized }
                    Send-Json $ctx @{ ok = $true }
                } catch { Send-Json $ctx @{ ok = $false; error = $_.Exception.Message } }
            }
            "/api/open_flmarkt" {
                try {
                    $exe = Join-Path (Flm-Dir $curRoot) "FLMarkt.exe"
                    if (-not (Test-Path -LiteralPath $exe)) { throw "FLMarkt is not installed" }
                    Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
                    Send-Json $ctx @{ ok = $true }
                } catch { Send-Json $ctx @{ ok = $false; error = $_.Exception.Message } }
            }
            "/api/exit" { Send-Json $ctx @{ ok = $true }; $stop = $true }
            default { Send-Json $ctx @{ error = "unknown" } 404 }
        }
    } catch {
        try { Send-Json $ctx @{ ok = $false; error = $_.Exception.Message } 500 } catch {}
    }
}
try { $listener.Stop(); $listener.Close() } catch {}
exit 0
