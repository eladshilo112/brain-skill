<#
.SYNOPSIS
  Install the brain skill and its subagents for Claude Code, Codex, or both.

.DESCRIPTION
  Copies the generated skill folders and the brain-* agent files into the tool homes.
  Before replacing an existing file that differs, the old file is copied byte-exact to
  <home>\backups\brain-<yyyyMMdd-HHmmss>\<same relative path>. The backup folder is always
  new: if that name already exists a numeric suffix is added (brain-<stamp>-1, -2, ...).
  A file named LOCAL.md is never created, overwritten or deleted. Nothing is ever deleted.
  Files are written as UTF-8 without BOM, first to a temporary file in the same folder and
  then moved over the destination, so a failure leaves the original intact.

  Link safety: the target folders themselves (<home>\skills\brain, <home>\agents) may be an
  NTFS junction or a symbolic link; files are copied into the existing folder and the
  folder itself is never removed or recreated. Before anything is written, every planned
  copy is checked: the run stops with an error if a destination file is a symbolic link or
  junction, if any link exists below a target skill folder, or if the backups folder or
  anything inside it is a link.
  Compatible with Windows PowerShell 5.1.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install.ps1
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install.ps1 -Tool claude -BrainModel opus
#>
[CmdletBinding()]
param(
    [ValidateSet('claude', 'codex', 'both')]
    [string]$Tool = 'both',
    [string]$BrainModel = 'inherit',
    [string]$ClaudeHome = '',
    [string]$AgentsHome = '',
    [string]$CodexHome = '',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

$script:Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$script:Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$script:Count = @{ new = 0; replaced = 0; unchanged = 0; backedUp = 0; skipped = 0 }
$script:Plan = New-Object System.Collections.ArrayList
$script:BackupRoots = @{}
$script:ReparseTypeLoaded = $false

function Get-UserHome {
    if ($env:USERPROFILE) { return $env:USERPROFILE }
    return $HOME
}

function Resolve-HomePath([string]$Value, [string]$DefaultLeaf) {
    if ([string]::IsNullOrWhiteSpace($Value)) {
        $Value = Join-Path (Get-UserHome) $DefaultLeaf
    }
    return [System.IO.Path]::GetFullPath($Value).TrimEnd('\', '/')
}

function Test-SameBytes([byte[]]$A, [byte[]]$B) {
    if ($A.Length -ne $B.Length) { return $false }
    for ($i = 0; $i -lt $A.Length; $i++) {
        if ($A[$i] -ne $B[$i]) { return $false }
    }
    return $true
}

function Get-RelativePath([string]$Base, [string]$Path) {
    $baseFull = [System.IO.Path]::GetFullPath($Base).TrimEnd('\', '/') + '\'
    $full = [System.IO.Path]::GetFullPath($Path)
    if (-not $full.StartsWith($baseFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Path '$full' is not inside '$baseFull'"
    }
    return $full.Substring($baseFull.Length)
}

# Returns the attributes of the path itself (a link is not followed), or $null if nothing is there.
function Get-OwnAttributes([string]$Path) {
    try {
        return [System.IO.File]::GetAttributes($Path)
    }
    catch [System.IO.FileNotFoundException] { return $null }
    catch [System.IO.DirectoryNotFoundException] { return $null }
}

function Get-ReparseTag([string]$Path) {
    if (-not $script:ReparseTypeLoaded) {
        $code = @'
using System;
using System.Runtime.InteropServices;
public static class BrainInstallReparse {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct WIN32_FIND_DATAW {
        public uint dwFileAttributes;
        public System.Runtime.InteropServices.ComTypes.FILETIME ftCreationTime;
        public System.Runtime.InteropServices.ComTypes.FILETIME ftLastAccessTime;
        public System.Runtime.InteropServices.ComTypes.FILETIME ftLastWriteTime;
        public uint nFileSizeHigh;
        public uint nFileSizeLow;
        public uint dwReserved0;
        public uint dwReserved1;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string cFileName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string cAlternateFileName;
    }
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern IntPtr FindFirstFileW(string lpFileName, out WIN32_FIND_DATAW lpFindFileData);
    [DllImport("kernel32.dll")]
    private static extern bool FindClose(IntPtr hFindFile);
    public static long GetTag(string path) {
        WIN32_FIND_DATAW data;
        IntPtr h = FindFirstFileW(path, out data);
        if (h == new IntPtr(-1)) { return -1; }
        FindClose(h);
        return (long)data.dwReserved0;
    }
}
'@
        Add-Type -TypeDefinition $code -Language CSharp
        $script:ReparseTypeLoaded = $true
    }
    return [BrainInstallReparse]::GetTag($Path)
}

# A link is a reparse point whose tag is a name surrogate (symbolic link, junction,
# WSL symlink). Cloud-sync placeholders are reparse points too but are ordinary files.
function Test-IsLinkAttr([string]$Path, $Attr) {
    if ($null -eq $Attr) { return $false }
    if (($Attr -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) { return $false }
    $tag = Get-ReparseTag $Path
    if ($tag -lt 0) { return $true }
    return (($tag -band 0x20000000) -ne 0)
}

function Test-IsLink([string]$Path) {
    return (Test-IsLinkAttr $Path (Get-OwnAttributes $Path))
}

# Lists every link below $Dir without following any link.
function Find-LinksBelow([string]$Dir, [System.Collections.ArrayList]$Found) {
    $info = New-Object System.IO.DirectoryInfo($Dir)
    foreach ($entry in $info.GetFileSystemInfos()) {
        if (Test-IsLinkAttr $entry.FullName $entry.Attributes) {
            [void]$Found.Add($entry.FullName)
        }
        elseif (($entry.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0) {
            Find-LinksBelow $entry.FullName $Found
        }
    }
}

function Set-ModelLine([byte[]]$Bytes, [string]$Model) {
    # Rewrite only the first `model:` line inside the YAML frontmatter.
    $text = [System.Text.Encoding]::UTF8.GetString($Bytes)
    $lines = $text.Split([char]10)
    if ($lines.Length -lt 2 -or $lines[0].TrimEnd([char]13) -ne '---') {
        throw 'Claude SKILL.md has no frontmatter; cannot set the model line'
    }
    $done = $false
    for ($i = 1; $i -lt $lines.Length; $i++) {
        $line = $lines[$i].TrimEnd([char]13)
        if ($line -eq '---') { break }
        if ($line -match '^model:') {
            $lines[$i] = 'model: ' + $Model
            $done = $true
            break
        }
    }
    if (-not $done) { throw 'Claude SKILL.md frontmatter has no model line' }
    return $script:Utf8NoBom.GetBytes(($lines -join [string][char]10))
}

function Add-PlannedFile([string]$Source, [string]$Dest, [string]$HomeDir, [string]$ModelOverride) {
    if ([System.IO.Path]::GetFileName($Dest) -ieq 'LOCAL.md') {
        [void]$script:Plan.Add(@{ Skip = $true; Dest = $Dest })
        return
    }
    $newBytes = [System.IO.File]::ReadAllBytes($Source)
    if ($newBytes.Length -ge 3 -and $newBytes[0] -eq 0xEF -and $newBytes[1] -eq 0xBB -and $newBytes[2] -eq 0xBF) {
        $newBytes = [byte[]]$newBytes[3..($newBytes.Length - 1)]
    }
    if ($ModelOverride) { $newBytes = Set-ModelLine $newBytes $ModelOverride }
    [void](Get-RelativePath $HomeDir $Dest)
    [void]$script:Plan.Add(@{ Skip = $false; Dest = $Dest; HomeDir = $HomeDir; Bytes = $newBytes })
}

function Add-PlannedTree([string]$SourceDir, [string]$DestDir, [string]$HomeDir, [string]$ModelOverride) {
    if (-not (Test-Path -LiteralPath $SourceDir -PathType Container)) { throw "Source folder missing: $SourceDir" }
    $files = Get-ChildItem -LiteralPath $SourceDir -Recurse -File | Sort-Object FullName
    foreach ($f in $files) {
        $rel = Get-RelativePath $SourceDir $f.FullName
        $override = ''
        if ($ModelOverride -and $rel -eq 'SKILL.md') { $override = $ModelOverride }
        Add-PlannedFile $f.FullName (Join-Path $DestDir $rel) $HomeDir $override
    }
}

function Add-PlannedAgents([string]$SourceDir, [string]$Pattern, [string]$DestDir, [string]$HomeDir) {
    $files = @(Get-ChildItem -LiteralPath $SourceDir -Filter $Pattern -File | Sort-Object Name)
    if ($files.Count -eq 0) { throw "No agent files matching $Pattern in $SourceDir" }
    foreach ($f in $files) {
        Add-PlannedFile $f.FullName (Join-Path $DestDir $f.Name) $HomeDir ''
    }
}

# Read-only checks over every planned copy. Throws before anything is written.
function Test-Preflight([string[]]$SkillDirs, [string[]]$HomeDirs) {
    $problems = New-Object System.Collections.ArrayList
    foreach ($dir in $SkillDirs) {
        $attr = Get-OwnAttributes $dir
        if ($null -eq $attr) { continue }
        if (($attr -band [System.IO.FileAttributes]::Directory) -eq 0) {
            [void]$problems.Add("target skill folder is not a folder: $dir")
            continue
        }
        $links = New-Object System.Collections.ArrayList
        Find-LinksBelow $dir $links
        foreach ($l in $links) { [void]$problems.Add("link found below the target skill folder: $l") }
    }
    foreach ($item in $script:Plan) {
        if ($item.Skip) { continue }
        $attr = Get-OwnAttributes $item.Dest
        if ($null -eq $attr) { continue }
        if (Test-IsLinkAttr $item.Dest $attr) {
            [void]$problems.Add("destination file is a link: $($item.Dest)")
        }
        elseif (($attr -band [System.IO.FileAttributes]::Directory) -ne 0) {
            [void]$problems.Add("destination is a folder, not a file: $($item.Dest)")
        }
    }
    foreach ($h in ($HomeDirs | Sort-Object -Unique)) {
        $bk = Join-Path $h 'backups'
        $attr = Get-OwnAttributes $bk
        if ($null -eq $attr) { continue }
        if (Test-IsLinkAttr $bk $attr) {
            [void]$problems.Add("backups folder is a link: $bk")
            continue
        }
        if (($attr -band [System.IO.FileAttributes]::Directory) -eq 0) {
            [void]$problems.Add("backups is not a folder: $bk")
            continue
        }
        $links = New-Object System.Collections.ArrayList
        Find-LinksBelow $bk $links
        foreach ($l in $links) { [void]$problems.Add("link found inside the backups folder: $l") }
    }
    if ($problems.Count -gt 0) {
        foreach ($p in $problems) { Write-Host "unsafe    $p" }
        throw "Stopped before writing anything: $($problems.Count) unsafe path(s). Remove or replace the links listed above, then run again."
    }
}

# Creates a new backup folder for this home, never reusing an existing one. A staging
# folder is created and then renamed; the rename fails if the target name already exists.
function Get-BackupRoot([string]$HomeDir) {
    $key = $HomeDir.ToLowerInvariant()
    if ($script:BackupRoots.ContainsKey($key)) { return $script:BackupRoots[$key] }
    $bk = Join-Path $HomeDir 'backups'
    if ($null -eq (Get-OwnAttributes $bk)) { [void][System.IO.Directory]::CreateDirectory($bk) }
    if (Test-IsLink $bk) { throw "backups folder is a link: $bk" }
    $staging = Join-Path $bk ('.brain-staging-' + [guid]::NewGuid().ToString('N'))
    [void][System.IO.Directory]::CreateDirectory($staging)
    $root = $null
    try {
        for ($n = 0; $n -lt 1000; $n++) {
            $name = 'brain-' + $script:Stamp
            if ($n -gt 0) { $name = $name + '-' + $n }
            $candidate = Join-Path $bk $name
            if ($null -ne (Get-OwnAttributes $candidate)) { continue }
            try {
                [System.IO.Directory]::Move($staging, $candidate)
                $root = $candidate
                break
            }
            catch [System.IO.IOException] {
                if ($null -eq (Get-OwnAttributes $candidate)) { throw }
            }
        }
    }
    finally {
        if ($null -eq $root -and [System.IO.Directory]::Exists($staging)) {
            [System.IO.Directory]::Delete($staging, $false)
        }
    }
    if ($null -eq $root) { throw "Could not create a new backup folder under $bk" }
    $script:BackupRoots[$key] = $root
    return $root
}

function Write-NewFile([string]$Path, [byte[]]$Bytes) {
    $fs = New-Object System.IO.FileStream($Path, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    try {
        $fs.Write($Bytes, 0, $Bytes.Length)
        $fs.Flush($true)
    }
    finally { $fs.Dispose() }
}

# Writes to a temporary file in the destination folder, then moves it over the destination.
function Write-Atomic([string]$Dest, [byte[]]$Bytes, [bool]$Exists) {
    $dir = [System.IO.Path]::GetDirectoryName($Dest)
    [void][System.IO.Directory]::CreateDirectory($dir)
    $tmp = Join-Path $dir ('.' + [System.IO.Path]::GetFileName($Dest) + '.brain-tmp-' + [guid]::NewGuid().ToString('N'))
    try {
        Write-NewFile $tmp $Bytes
        if ($Exists) {
            # NullString: a plain $null would reach .NET as an empty path.
            [System.IO.File]::Replace($tmp, $Dest, [System.Management.Automation.Language.NullString]::Value)
        }
        else {
            [System.IO.File]::Move($tmp, $Dest)
        }
    }
    finally {
        if ([System.IO.File]::Exists($tmp)) { [System.IO.File]::Delete($tmp) }
    }
}

function Invoke-PlannedFile($Item) {
    $dest = $Item.Dest
    if ($Item.Skip) {
        Write-Host "skip      $dest (LOCAL.md is never written by the installer)"
        $script:Count.skipped++
        return
    }
    $newBytes = [byte[]]$Item.Bytes
    if ($null -ne (Get-OwnAttributes $dest)) {
        if (Test-IsLink $dest) { throw "destination file became a link: $dest" }
        $oldBytes = [System.IO.File]::ReadAllBytes($dest)
        if (Test-SameBytes $oldBytes $newBytes) {
            Write-Host "unchanged $dest"
            $script:Count.unchanged++
            return
        }
        $rel = Get-RelativePath $Item.HomeDir $dest
        if ($DryRun) {
            $backup = Join-Path (Join-Path (Join-Path $Item.HomeDir 'backups') ('brain-' + $script:Stamp)) $rel
            Write-Host "would back up $dest -> $backup (or a new numbered folder if that one exists)"
            Write-Host "would replace $dest"
        }
        else {
            $backup = Join-Path (Get-BackupRoot $Item.HomeDir) $rel
            [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($backup))
            Write-NewFile $backup $oldBytes
            Write-Host "backup    $dest -> $backup"
            Write-Atomic $dest $newBytes $true
            Write-Host "replace   $dest"
        }
        $script:Count.backedUp++
        $script:Count.replaced++
        return
    }
    if ($DryRun) {
        Write-Host "would install $dest"
    }
    else {
        Write-Atomic $dest $newBytes $false
        Write-Host "install   $dest"
    }
    $script:Count.new++
}

try {
    # Whole-string match, case-sensitive: no newline, space or other character can slip through.
    if ($BrainModel -cnotmatch '\A[A-Za-z0-9][A-Za-z0-9._\[\]-]*\z') {
        throw "BrainModel '$BrainModel' is not a valid model alias or id"
    }
    $repo = Split-Path -Parent $PSScriptRoot
    $ClaudeHome = Resolve-HomePath $ClaudeHome '.claude'
    $AgentsHome = Resolve-HomePath $AgentsHome '.agents'
    $CodexHome = Resolve-HomePath $CodexHome '.codex'

    if ($DryRun) { Write-Host 'Dry run: nothing will be written.' }
    Write-Host "Repository: $repo"

    $skillDirs = @()
    $homeDirs = @()
    if ($Tool -eq 'claude' -or $Tool -eq 'both') {
        Write-Host "Claude Code -> $ClaudeHome (brain model: $BrainModel)"
        $d = Join-Path $ClaudeHome 'skills\brain'
        Add-PlannedTree (Join-Path $repo 'claude\skills\brain') $d $ClaudeHome $BrainModel
        Add-PlannedAgents (Join-Path $repo 'claude\agents') 'brain-*.md' (Join-Path $ClaudeHome 'agents') $ClaudeHome
        $skillDirs += $d
        $homeDirs += $ClaudeHome
    }
    if ($Tool -eq 'codex' -or $Tool -eq 'both') {
        Write-Host "Codex skill -> $AgentsHome ; Codex agents -> $CodexHome"
        $d = Join-Path $AgentsHome 'skills\brain'
        Add-PlannedTree (Join-Path $repo 'codex\skills\brain') $d $AgentsHome ''
        Add-PlannedAgents (Join-Path $repo 'codex\agents') 'brain-*.toml' (Join-Path $CodexHome 'agents') $CodexHome
        $skillDirs += $d
        $homeDirs += $AgentsHome
        $homeDirs += $CodexHome
    }

    Test-Preflight $skillDirs $homeDirs
    foreach ($item in $script:Plan) { Invoke-PlannedFile $item }

    $prefix = ''
    if ($DryRun) { $prefix = 'Dry run summary: ' } else { $prefix = 'Summary: ' }
    Write-Host ($prefix + "$($script:Count.new) new, $($script:Count.replaced) replaced, $($script:Count.unchanged) unchanged, $($script:Count.backedUp) backed up, $($script:Count.skipped) skipped.")
    if ($script:BackupRoots.Count -gt 0) {
        foreach ($r in $script:BackupRoots.Values) { Write-Host "Backups are under $r\" }
    }
    Write-Host 'LOCAL.md files were not touched. Nothing was deleted.'
    exit 0
}
catch {
    Write-Host ("ERROR: " + $_.Exception.Message)
    exit 1
}
