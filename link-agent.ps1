<#
.SYNOPSIS
    Links personal rules and skills from this repository to an AI agent's user folder or a project directory.

.DESCRIPTION
    Creates links from this repository's rules/ and skills/ folders into the target AI agent's
    user configuration folder (default) or into a specific project directory when ProjectDir is given.

.PARAMETER Agent
    Name of the AI agent: claude, gemini, antigravity, copilot, codex, cursor, windsurf, agents.

.PARAMETER ProjectDir
    Optional path to a project directory. When provided, links rules and skills into that project
    instead of the agent's global user folder.

.PARAMETER Force
    Back up and replace existing non-link files or directories at the destination.

.PARAMETER DryRun
    Show what links would be created without modifying the filesystem.

.PARAMETER List
    List all supported AI agents and their user/project target paths.

.EXAMPLE
    .\link-agent.ps1 claude

.EXAMPLE
    .\link-agent.ps1 gemini C:\Projects\MyApp

.EXAMPLE
    .\link-agent.ps1 claude . -Force
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Agent,

    [Parameter(Position = 1)]
    [string]$ProjectDir,

    [switch]$Force,
    [switch]$DryRun,
    [switch]$List
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Join-PathParts {
    param([string[]]$Parts)
    $sep = [System.IO.Path]::DirectorySeparatorChar
    $cleaned = for ($i = 0; $i -lt $Parts.Count; $i++) {
        if ($i -eq 0) {
            $Parts[$i].TrimEnd('\', '/')
        } else {
            $Parts[$i].Trim('\', '/')
        }
    }
    return $cleaned -join $sep
}

function Get-AgentConfigs {
    param([string]$BaseDir, [bool]$IsProject)

    if ($IsProject) {
        return @{
            claude = @{
                RulesMode = 'dir'
                RulesExt  = '.md'
                RulesPath = Join-PathParts @($BaseDir, '.claude', 'rules')
                SkillsDir = Join-PathParts @($BaseDir, '.claude', 'skills')
            }
            gemini = @{
                RulesMode = 'file'
                RulesPath = Join-PathParts @($BaseDir, 'GEMINI.md')
                SkillsDir = Join-PathParts @($BaseDir, '.gemini', 'skills')
            }
            antigravity = @{
                RulesMode = 'file'
                RulesPath = Join-PathParts @($BaseDir, 'GEMINI.md')
                SkillsDir = Join-PathParts @($BaseDir, '.agents', 'skills')
            }
            copilot = @{
                RulesMode = 'file'
                RulesPath = Join-PathParts @($BaseDir, '.github', 'copilot-instructions.md')
                SkillsDir = Join-PathParts @($BaseDir, '.github', 'skills')
            }
            codex = @{
                RulesMode = 'file'
                RulesPath = Join-PathParts @($BaseDir, 'AGENTS.md')
                SkillsDir = Join-PathParts @($BaseDir, '.agents', 'skills')
            }
            cursor = @{
                RulesMode = 'dir'
                RulesExt  = '.mdc'
                RulesPath = Join-PathParts @($BaseDir, '.cursor', 'rules')
                SkillsDir = Join-PathParts @($BaseDir, '.cursor', 'skills')
            }
            windsurf = @{
                RulesMode = 'dir'
                RulesExt  = '.md'
                RulesPath = Join-PathParts @($BaseDir, '.windsurf', 'rules')
                SkillsDir = Join-PathParts @($BaseDir, '.windsurf', 'skills')
            }
            agents = @{
                RulesMode = 'file'
                RulesPath = Join-PathParts @($BaseDir, 'AGENTS.md')
                SkillsDir = Join-PathParts @($BaseDir, '.agents', 'skills')
            }
        }
    }

    return @{
        claude = @{
            RulesMode = 'dir'
            RulesExt  = '.md'
            RulesPath = Join-PathParts @($BaseDir, '.claude', 'rules')
            SkillsDir = Join-PathParts @($BaseDir, '.claude', 'skills')
        }
        gemini = @{
            RulesMode = 'file'
            RulesPath = Join-PathParts @($BaseDir, '.gemini', 'GEMINI.md')
            SkillsDir = Join-PathParts @($BaseDir, '.gemini', 'skills')
        }
        antigravity = @{
            RulesMode = 'file'
            RulesPath = Join-PathParts @($BaseDir, '.gemini', 'GEMINI.md')
            SkillsDir = Join-PathParts @($BaseDir, '.gemini', 'config', 'skills')
        }
        copilot = @{
            RulesMode = 'file'
            RulesPath = Join-PathParts @($BaseDir, '.copilot', 'copilot-instructions.md')
            SkillsDir = Join-PathParts @($BaseDir, '.copilot', 'skills')
        }
        codex = @{
            RulesMode = 'file'
            RulesPath = Join-PathParts @($BaseDir, '.codex', 'AGENTS.md')
            SkillsDir = Join-PathParts @($BaseDir, '.codex', 'skills')
        }
        cursor = @{
            RulesMode = 'dir'
            RulesExt  = '.mdc'
            RulesPath = Join-PathParts @($BaseDir, '.cursor', 'rules')
            SkillsDir = Join-PathParts @($BaseDir, '.cursor', 'skills')
        }
        windsurf = @{
            RulesMode = 'file'
            RulesPath = Join-PathParts @($BaseDir, '.codeium', 'windsurf', 'memories', 'global_rules.md')
            SkillsDir = Join-PathParts @($BaseDir, '.codeium', 'windsurf', 'skills')
        }
        agents = @{
            RulesMode = 'file'
            RulesPath = Join-PathParts @($BaseDir, '.agents', 'rules.md')
            SkillsDir = Join-PathParts @($BaseDir, '.agents', 'skills')
        }
    }
}

function Show-SupportedAgents {
    $userConfigs = Get-AgentConfigs -BaseDir '~' -IsProject $false
    $projConfigs = Get-AgentConfigs -BaseDir '<project>' -IsProject $true
    $names = $userConfigs.Keys | Sort-Object

    Write-Host "Supported AI agents:"
    foreach ($name in $names) {
        $u = $userConfigs[$name]
        $p = $projConfigs[$name]
        Write-Host ""
        Write-Host "  $name"
        Write-Host "    User rules:    $($u.RulesPath)"
        Write-Host "    User skills:   $($u.SkillsDir)"
        Write-Host "    Proj rules:    $($p.RulesPath)"
        Write-Host "    Proj skills:   $($p.SkillsDir)"
    }
}

function Test-IsLink {
    param([System.IO.FileSystemInfo]$Item)
    $isReparse = [bool]($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
    $linkType = $null
    if ($Item.PSObject.Properties['LinkType']) {
        $linkType = $Item.LinkType
    }
    return $isReparse -or ($linkType -in @('SymbolicLink', 'Junction', 'HardLink'))
}

function Ensure-Directory {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        return
    }
    if ($DryRun) {
        Write-Host "[DRY-RUN] mkdir $Path"
        return
    }
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
}

function New-SafeLink {
    param(
        [string]$Source,
        [string]$Destination
    )

    $sourceItem = Get-Item -LiteralPath $Source -Force
    $isDir = $sourceItem.PSIsContainer
    $parentDir = Split-Path -Path $Destination -Parent

    if ($DryRun) {
        Write-Host "[DRY-RUN] $Destination -> $Source"
        return
    }

    Ensure-Directory -Path $parentDir

    $existing = Get-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        if (Test-IsLink -Item $existing) {
            if ($existing.PSIsContainer) {
                [System.IO.Directory]::Delete($Destination)
            } else {
                [System.IO.File]::Delete($Destination)
            }
        } elseif ($Force) {
            $timestamp = Get-Date -Format 'yyyyMMddHHmmss'
            $backupPath = "$Destination.bak.$timestamp"
            Move-Item -LiteralPath $Destination -Destination $backupPath
            Write-Host "Backed up existing path to $backupPath"
        } else {
            Write-Warning "Skipping existing path (use -Force to back up and replace): $Destination"
            return
        }
    }

    try {
        New-Item -ItemType SymbolicLink -Path $Destination -Target $Source -ErrorAction Stop | Out-Null
        Write-Host "Linked [symlink]: $Destination -> $Source"
    } catch {
        if ($isDir) {
            try {
                New-Item -ItemType Junction -Path $Destination -Target $Source -ErrorAction Stop | Out-Null
                Write-Host "Linked [junction]: $Destination -> $Source"
                return
            } catch {
                throw "Failed to link directory '$Destination' -> '$Source'. Enable Windows Developer Mode or run as Administrator. Details: $($_.Exception.Message)"
            }
        } else {
            try {
                New-Item -ItemType HardLink -Path $Destination -Target $Source -ErrorAction Stop | Out-Null
                Write-Host "Linked [hardlink]: $Destination -> $Source"
                return
            } catch {
                throw "Failed to link file '$Destination' -> '$Source'. Enable Windows Developer Mode or run as Administrator. Details: $($_.Exception.Message)"
            }
        }
    }
}

if ($List) {
    Show-SupportedAgents
    exit 0
}

if ([string]::IsNullOrWhiteSpace($Agent)) {
    Write-Host "Usage: .\link-agent.ps1 <agent> [projectDir] [-Force] [-DryRun] [-List]"
    Write-Host "Run '.\link-agent.ps1 -List' to see supported agents."
    exit 1
}

$agentKey = $Agent.Trim().ToLowerInvariant()
$isProject = -not [string]::IsNullOrWhiteSpace($ProjectDir)

if ($isProject) {
    if (-not (Test-Path -LiteralPath $ProjectDir -PathType Container)) {
        Write-Error "Project directory does not exist: $ProjectDir"
        exit 1
    }
    $targetBase = (Resolve-Path -LiteralPath $ProjectDir).Path
} else {
    $targetBase = $HOME
}

$configs = Get-AgentConfigs -BaseDir $targetBase -IsProject $isProject
if (-not $configs.ContainsKey($agentKey)) {
    $supported = ($configs.Keys | Sort-Object) -join ', '
    Write-Error "Unknown agent '$Agent'. Supported agents: $supported"
    exit 1
}

$config = $configs[$agentKey]
$repoRoot = $PSScriptRoot
$rulesSourceDir = Join-PathParts @($repoRoot, 'rules')
$skillsSourceDir = Join-PathParts @($repoRoot, 'skills')

$scopeLabel = if ($isProject) { "project ($targetBase)" } else { "user ($targetBase)" }
Write-Host "Linking rules and skills for '$agentKey' into $scopeLabel..."

# Link rules
if (Test-Path -LiteralPath $rulesSourceDir -PathType Container) {
    $ruleFiles = @(Get-ChildItem -LiteralPath $rulesSourceDir -File -Filter '*.md' | Sort-Object Name)
    if ($ruleFiles.Count -eq 0) {
        Write-Host "No .md files found in $rulesSourceDir."
    } elseif ($config.RulesMode -eq 'dir') {
        Ensure-Directory -Path $config.RulesPath
        foreach ($file in $ruleFiles) {
            $destName = if ($config.RulesExt -eq '.md') {
                $file.Name
            } else {
                "$($file.BaseName)$($config.RulesExt)"
            }
            $destFile = Join-PathParts @($config.RulesPath, $destName)
            New-SafeLink -Source $file.FullName -Destination $destFile
        }
    } else {
        $primaryRule = $ruleFiles | Where-Object { $_.Name -ieq 'rules.md' } | Select-Object -First 1
        if ($null -eq $primaryRule) {
            $primaryRule = $ruleFiles[0]
        }
        New-SafeLink -Source $primaryRule.FullName -Destination $config.RulesPath
        if ($ruleFiles.Count -gt 1) {
            Write-Warning "'$agentKey' uses a single rules file ($($config.RulesPath)); only '$($primaryRule.Name)' was linked."
        }
    }
} else {
    Write-Warning "Rules directory not found: $rulesSourceDir"
}

# Link skills
if (Test-Path -LiteralPath $skillsSourceDir -PathType Container) {
    Ensure-Directory -Path $config.SkillsDir
    $skillFolders = @(Get-ChildItem -LiteralPath $skillsSourceDir -Directory | Where-Object { -not $_.Name.StartsWith('.') } | Sort-Object Name)
    if ($skillFolders.Count -eq 0) {
        Write-Host "No skill folders found in $skillsSourceDir yet (ensured $($config.SkillsDir) exists)."
    } else {
        foreach ($folder in $skillFolders) {
            $destSkill = Join-PathParts @($config.SkillsDir, $folder.Name)
            New-SafeLink -Source $folder.FullName -Destination $destSkill
        }
    }
} else {
    Write-Warning "Skills directory not found: $skillsSourceDir"
}

Write-Host "Done."
