#Requires -Version 5.1
<#
.SYNOPSIS
  Raksha OS 5.2 — Windows Bootable NetInstaller USB Creator (~98 MB, zero Rufus required!)

.DESCRIPTION
  Downloads the official SHA-256-verified Debian 13 (Trixie) UEFI Secure-Boot
  signed Graphical NetInstaller (~98 MB) plus the Raksha OS GRUB menu and
  GitHub preseed configuration, and writes a ready-to-boot FAT32 UEFI USB
  installer directly from Windows PowerShell.

  Booting the USB launches the Kali-style Graphical NetInstaller which lets you
  configure Wi-Fi, user account, and partitioning (dual-boot or full disk), and
  automatically provisions Raksha OS 5.2 (KDE, Ash, Sentry, rakshafetch).

.EXAMPLE
  # Seamless one-liner in Windows PowerShell:
  irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.ps1 | iex

.EXAMPLE
  # Using built-in curl.exe from PowerShell or CMD:
  curl.exe -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.ps1 -o make-raksha-netusb.ps1
  powershell -ExecutionPolicy Bypass -File .\make-raksha-netusb.ps1
#>

function Invoke-RakshaNetUSB {
    [CmdletBinding()]
    param(
        [string]$DriveLetter = $env:RAKSHA_USB_DRIVE,
        [string]$OutputFolder = $env:RAKSHA_NETUSB_OUT,
        [string]$RepoRef = $(if ($env:RAKSHA_REPO_REF) { $env:RAKSHA_REPO_REF } else { "main" }),
        [switch]$NoFirmware = $(if ($env:RAKSHA_NO_FIRMWARE -eq "1" -or $env:RAKSHA_NO_FIRMWARE -eq "true") { $true } else { $false }),
        [switch]$SkipBackground
    )

    $ErrorActionPreference = "Stop"
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $DebianBase   = "https://deb.debian.org/debian/dists/trixie/main/installer-amd64/current/images"
    $FirmwareBase = "https://cdimage.debian.org/cdimage/firmware/trixie/current"
    $RawBase      = "https://raw.githubusercontent.com/PasanRS/Raksha-OS/$RepoRef"

    Write-Host ""
    Write-Host "  ██████╗  █████╗ ██╗  ██╗███████╗██╗  ██╗ █████╗      ██████╗ ███████╗" -ForegroundColor Cyan
    Write-Host "  ██╔══██╗██╔══██╗██║ ██╔╝██╔════╝██║  ██║██╔══██╗    ██╔═══██╗██╔════╝" -ForegroundColor Cyan
    Write-Host "  ██████╔╝███████║█████╔╝ ███████╗███████║███████║    ██║   ██║███████╗" -ForegroundColor Cyan
    Write-Host "  ██╔══██╗██╔══██║██╔═██╗ ╚════██║██╔══██║██╔══██║    ██║   ██║╚════██║" -ForegroundColor Cyan
    Write-Host "  ██║  ██║██║  ██║██║  ██╗███████║██║  ██║██║  ██║    ╚██████╔╝███████║" -ForegroundColor Cyan
    Write-Host "  ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝     ╚═════╝ ╚══════╝" -ForegroundColor Cyan
    Write-Host "  Raksha OS 5.2 — Windows UEFI NetInstaller USB Creator (~98 MB, Secure Boot ready)" -ForegroundColor Yellow
    Write-Host "  AWARENESS, NOT PERMISSION." -ForegroundColor DarkGray
    Write-Host ""

    function Write-Info($msg) { Write-Host "[raksha] $msg" -ForegroundColor Cyan }
    function Write-Ok($msg)   { Write-Host "[  ok  ] $msg" -ForegroundColor Green }
    function Write-Warn($msg) { Write-Host "[ warn ] $msg" -ForegroundColor Yellow }

    function Get-RemoteFile {
        param(
            [Parameter(Mandatory)][string]$Url,
            [Parameter(Mandatory)][string]$Destination
        )
        $destDir = Split-Path -Parent $Destination
        if ($destDir -and -not (Test-Path $destDir)) {
            New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        }
        $curlExe = Get-Command "curl.exe" -ErrorAction SilentlyContinue
        if ($curlExe) {
            & $curlExe.Source -fL --retry 4 --retry-delay 2 --progress-bar "$Url" -o "$Destination"
            if ($LASTEXITCODE -ne 0) {
                throw "curl.exe failed downloading $Url (exit code $LASTEXITCODE)"
            }
        } else {
            Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
        }
    }

    function Test-IsAdmin {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($id)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    }

    # ── Select target USB drive or staging folder ────────────────────────────
    $targetRoot = $null

    if ($OutputFolder) {
        if (-not (Test-Path $OutputFolder)) {
            New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null
        }
        $targetRoot = (Resolve-Path $OutputFolder).Path
        Write-Info "Staging NetInstaller files into local folder: $targetRoot"
    } else {
        # Enumerate ONLY removable USB volumes (strictly exclude C:, system, and fixed disks)
        $usbVolumes = @()
        try {
            $usbDisks = Get-Disk | Where-Object { $_.BusType -eq 'USB' -and -not $_.IsSystem -and -not $_.IsBoot }
            foreach ($disk in $usbDisks) {
                $parts = Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter }
                foreach ($p in $parts) {
                    $vol = Get-Volume -DriveLetter $p.DriveLetter -ErrorAction SilentlyContinue
                    if ($vol -and $vol.DriveLetter -ne 'C') {
                        $usbVolumes += [PSCustomObject]@{
                            DriveLetter = "$($vol.DriveLetter):"
                            Label       = if ($vol.FileSystemLabel) { $vol.FileSystemLabel } else { "(no label)" }
                            FileSystem  = $vol.FileSystem
                            SizeGB      = [math]::Round($vol.Size / 1GB, 2)
                            FreeGB      = [math]::Round($vol.SizeRemaining / 1GB, 2)
                            DiskNumber  = $disk.Number
                            Model       = $disk.FriendlyName
                        }
                    }
                }
            }
        } catch {
            # Fallback for restricted environments using WMI/CIM
            $logical = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=2" | Where-Object { $_.DeviceID -ne 'C:' }
            foreach ($d in $logical) {
                $usbVolumes += [PSCustomObject]@{
                    DriveLetter = $d.DeviceID
                    Label       = if ($d.VolumeName) { $d.VolumeName } else { "(no label)" }
                    FileSystem  = $d.FileSystem
                    SizeGB      = [math]::Round($d.Size / 1GB, 2)
                    FreeGB      = [math]::Round($d.FreeSpace / 1GB, 2)
                    DiskNumber  = -1
                    Model       = "Removable USB"
                }
            }
        }

        if ($usbVolumes.Count -eq 0) {
            Write-Warn "No removable USB drives detected."
            Write-Host "  Plug in a FAT32 USB flash drive (>= 256 MB) and re-run this script," -ForegroundColor White
            Write-Host "  or stage files to a local folder with:" -ForegroundColor White
            Write-Host '    $env:RAKSHA_NETUSB_OUT="$HOME\Desktop\raksha-netusb"; irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.ps1 | iex' -ForegroundColor DarkCyan
            return
        }

        Write-Host "Detected removable USB drives:" -ForegroundColor White
        $usbVolumes | Format-Table DriveLetter, Label, FileSystem, SizeGB, FreeGB, Model -AutoSize

        if (-not $DriveLetter) {
            if ($usbVolumes.Count -eq 1) {
                $defaultLetter = $usbVolumes[0].DriveLetter
                $inputLetter = Read-Host "Enter USB drive letter to prepare [default: $defaultLetter]"
                if ([string]::IsNullOrWhiteSpace($inputLetter)) { $DriveLetter = $defaultLetter } else { $DriveLetter = $inputLetter }
            } else {
                $DriveLetter = Read-Host "Enter USB drive letter to prepare (e.g. E:)"
            }
        }

        $cleanLetter = ($DriveLetter.Trim().TrimEnd('\').TrimEnd(':')).ToUpper()
        if ($cleanLetter -eq 'C' -or $cleanLetter.Length -ne 1) {
            throw "Refusing unsafe or invalid drive letter '$DriveLetter'. Only removable USB drives are allowed."
        }

        $selected = $usbVolumes | Where-Object { $_.DriveLetter -eq "${cleanLetter}:" } | Select-Object -First 1
        if (-not $selected) {
            throw "Drive ${cleanLetter}: is NOT a detected removable USB drive. Aborting to protect internal disks."
        }

        $minFreeGB = if ($NoFirmware) { 0.15 } else { 0.65 }
        if ($selected.FreeGB -lt $minFreeGB -and $selected.FileSystem -eq 'FAT32') {
            throw "Drive ${cleanLetter}: needs at least $([math]::Round($minFreeGB * 1024)) MB of free space."
        }

        if ($selected.FileSystem -ne 'FAT32') {
            Write-Warn "Drive ${cleanLetter}: is formatted as $($selected.FileSystem). UEFI firmware requires FAT32 to boot!"
            if ($selected.SizeGB -gt 32) {
                Write-Warn "Windows built-in Format-Volume limits FAT32 to <= 32 GB partitions."
                Write-Host "  Tip: Create a small (e.g. 512 MB or 4 GB) FAT32 partition on your USB in Disk Management, then re-run." -ForegroundColor Yellow
                return
            }
            $confirm = Read-Host "Format USB drive ${cleanLetter}: ($($selected.Model), $($selected.SizeGB) GB) as FAT32? ALL DATA ON ${cleanLetter}: WILL BE ERASED. Type YES to confirm"
            if ($confirm -ne 'YES') {
                Write-Info "Cancelled by user. No changes were made."
                return
            }
            if (-not (Test-IsAdmin)) {
                throw "Formatting ${cleanLetter}: requires an Administrator PowerShell window. Right-click PowerShell -> 'Run as administrator' and re-run (or format ${cleanLetter}: as FAT32 in File Explorer first)."
            }
            Write-Info "Formatting ${cleanLetter}: as FAT32 (RAKSHA-NET)..."
            Format-Volume -DriveLetter $cleanLetter -FileSystem FAT32 -NewFileSystemLabel "RAKSHA-NET" -Confirm:$false | Out-Null
            Write-Ok "Formatted ${cleanLetter}: as FAT32."
        } else {
            Write-Ok "Drive ${cleanLetter}: is already FAT32 — no wipe needed (adding UEFI NetInstaller files cleanly)."
        }

        $targetRoot = "${cleanLetter}:\"
    }

    # ── Download & SHA-256 verify Debian 13 NetInstaller files (~98 MB) ──────
    $stageDir = Join-Path $env:TEMP ("raksha-netusb-" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Path $stageDir -Force | Out-Null

    try {
        Write-Info "Fetching official Debian 13 (Trixie) SHA256SUMS..."
        $sumsFile = Join-Path $stageDir "SHA256SUMS"
        Get-RemoteFile -Url "$DebianBase/SHA256SUMS" -Destination $sumsFile

        $expectedHashes = @{}
        foreach ($line in (Get-Content $sumsFile)) {
            if ($line -match '^([0-9a-fA-F]{64})\s+\./(.+)$') {
                $expectedHashes[$matches[2].Trim()] = $matches[1].ToLower()
            }
        }

        $manifest = @(
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/bootnetx64.efi"; HashKey = "netboot/gtk/debian-installer/amd64/bootnetx64.efi"; Dest = "EFI\BOOT\BOOTX64.EFI";                        Desc = "UEFI Secure Boot Shim (1.0 MB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/grubx64.efi";    HashKey = "netboot/gtk/debian-installer/amd64/grubx64.efi";    Dest = "EFI\BOOT\grubx64.efi";                        Desc = "Signed GRUB2 Bootloader (2.3 MB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/grub/font.pf2";  HashKey = "netboot/gtk/debian-installer/amd64/grub/font.pf2";  Dest = "debian-installer\amd64\grub\font.pf2";        Desc = "GRUB Unicode Font (5 KB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/linux";          HashKey = "netboot/gtk/debian-installer/amd64/linux";          Dest = "debian-installer\amd64\linux";                Desc = "Debian 13 Kernel (12 MB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/initrd.gz";      HashKey = "netboot/gtk/debian-installer/amd64/initrd.gz";      Dest = "debian-installer\amd64\initrd.gz";            Desc = "Graphical NetInstaller Initrd (83 MB)" }
        )

        if (-not $NoFirmware) {
            Write-Info "Fetching official Debian 13 non-free hardware firmware SHA256SUMS..."
            $fwSumsFile = Join-Path $stageDir "FIRMWARE_SHA256SUMS"
            Get-RemoteFile -Url "$FirmwareBase/SHA256SUMS" -Destination $fwSumsFile
            foreach ($line in (Get-Content $fwSumsFile)) {
                if ($line -match '^([0-9a-fA-F]{64})\s+(\S+)$') {
                    $expectedHashes["fw:" + $matches[2].Trim()] = $matches[1].ToLower()
                }
            }
            $manifest += @{
                Url     = "$FirmwareBase/firmware.cpio.gz"
                HashKey = "fw:firmware.cpio.gz"
                Dest    = "debian-installer\amd64\firmware.cpio.gz"
                Desc    = "Official Wi-Fi/Ethernet Hardware Firmware Bundle (~474 MB)"
            }
        }

        $idx = 0
        foreach ($item in $manifest) {
            $idx++
            $key = $item.HashKey
            if (-not $expectedHashes.ContainsKey($key)) {
                throw "Missing expected SHA-256 entry for $key."
            }
            $tmpPath = Join-Path $stageDir ("dl-" + $idx + "-" + (Split-Path -Leaf $item.Dest))
            Write-Info "[$idx/$($manifest.Count)] Downloading $($item.Desc)..."
            Get-RemoteFile -Url $item.Url -Destination $tmpPath

            $actual = (Get-FileHash -Path $tmpPath -Algorithm SHA256).Hash.ToLower()
            $expect = $expectedHashes[$key]
            if ($actual -ne $expect) {
                throw "SHA-256 verification FAILED for $($item.Desc)! Expected $expect, got $actual."
            }
            Write-Ok "Verified SHA-256: $(Split-Path -Leaf $item.Dest)"

            $finalPath = Join-Path $targetRoot $item.Dest
            $finalDir  = Split-Path -Parent $finalPath
            if (-not (Test-Path $finalDir)) {
                New-Item -ItemType Directory -Path $finalDir -Force | Out-Null
            }
            Copy-Item -Path $tmpPath -Destination $finalPath -Force
            Remove-Item -Path $tmpPath -Force -ErrorAction SilentlyContinue
        }

        # ── Download Raksha OS GRUB NetInstaller menu, branding & splash ─────
        Write-Info "Installing Raksha OS Graphical Installer theme & banner overlay (~48 KB)..."
        try {
            $brandingDest = Join-Path $targetRoot "debian-installer\amd64\raksha-branding.cpio.gz"
            Get-RemoteFile -Url "$RawBase/netboot/raksha-branding.cpio.gz" -Destination $brandingDest
            Write-Ok "Installed Raksha OS Graphical Installer branding overlay."
        } catch {
            Write-Warn "Optional Raksha branding overlay skipped."
        }

        Write-Info "Installing Raksha OS GRUB NetInstaller menu (preseed -> GitHub main)..."
        $grubCfgDest = Join-Path $targetRoot "debian-installer\amd64\grub\grub.cfg"
        Get-RemoteFile -Url "$RawBase/netboot/grub.cfg" -Destination $grubCfgDest
        Write-Ok "Installed debian-installer\amd64\grub\grub.cfg"

        if (-not $SkipBackground) {
            try {
                $bgDest = Join-Path $targetRoot "debian-installer\amd64\grub\background.png"
                Get-RemoteFile -Url "$RawBase/overlay/boot/grub/themes/raksha/background-16x9.png" -Destination $bgDest
                Write-Ok "Installed Raksha GRUB splash background."
            } catch {
                Write-Warn "Optional GRUB background skipped (installer will still boot cleanly)."
            }
        }

        Write-Host ""
        Write-Host "══════════════════════════════════════════════════════════════════════" -ForegroundColor Green
        Write-Host "  RAKSHA OS 5.2 BOOTABLE NETINSTALLER USB IS READY! ($targetRoot)" -ForegroundColor Green
        Write-Host "══════════════════════════════════════════════════════════════════════" -ForegroundColor Green
        Write-Host ""
        Write-Host "  Next steps:" -ForegroundColor White
        Write-Host "    1. Safely eject your USB drive (or reboot directly with it plugged in)." -ForegroundColor Gray
        Write-Host "    2. Press your laptop's Boot Menu key (F12 / F8 / ESC / F2 / F11) at power-on." -ForegroundColor Gray
        Write-Host "    3. Select your UEFI USB device (works WITH Secure Boot enabled!)." -ForegroundColor Gray
        Write-Host "    4. Choose 'Raksha OS 5.2 — Graphical NetInstaller' (or Minimal Core)." -ForegroundColor Gray
        Write-Host "    5. Connect Wi-Fi/Ethernet, pick your user & disk partition (dual-boot safe!)," -ForegroundColor Gray
        Write-Host "       and it will pull Raksha OS 5.2 + Ash + Sentry + rakshafetch online!" -ForegroundColor Gray
        Write-Host ""
    } finally {
        if (Test-Path $stageDir) {
            Remove-Item -Path $stageDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

# Auto-run when executed directly or piped via `irm ... | iex`
if ($MyInvocation.InvocationName -ne '.') {
    Invoke-RakshaNetUSB @args
}
