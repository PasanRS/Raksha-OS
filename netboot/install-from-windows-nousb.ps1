#Requires -Version 5.1
<#
.SYNOPSIS
  Raksha OS 5.2 — Zero-USB Windows UEFI NetInstaller Setup (Wi-Fi Firmware Bundled, Secure Boot Ready!)

.DESCRIPTION
  Sets up a ONE-TIME UEFI boot entry directly from Windows so your laptop boots
  straight into the Raksha OS 5.2 Graphical NetInstaller on the next restart —
  NO USB stick, NO Rufus, and NO 6 GB ISO download required!

  Includes Debian 13's official non-free hardware firmware overlay
  (`firmware.cpio.gz`, SHA-256 verified) so Intel/Realtek/MediaTek/Qualcomm/Broadcom
  Wi-Fi & Ethernet cards work immediately during installation.

  Safety architecture:
    • Never modifies or replaces Windows Boot Manager ({bootmgr}).
    • Uses UEFI one-time `bootsequence` (BootNext): if you cancel or reboot out
      of the installer, your laptop boots straight back into Windows untouched.
    • Uses Microsoft UEFI CA-signed Debian Shim + signed GRUB2 (works WITH
      Secure Boot enabled).
    • Run with -Cleanup (or $env:RAKSHA_CLEANUP='1') to remove everything cleanly.
    • Pass -NoFirmware (or $env:RAKSHA_NO_FIRMWARE='1') for a smaller ~98 MB
      Ethernet/VM-only download.

.EXAMPLE
  # Run in an Administrator PowerShell window:
  irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/install-from-windows-nousb.ps1 | iex

.EXAMPLE
  # Clean up / undo the zero-USB NetInstaller setup:
  $env:RAKSHA_CLEANUP='1'; irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/install-from-windows-nousb.ps1 | iex
#>

function Invoke-RakshaNoUsbNetInst {
    [CmdletBinding()]
    param(
        [string]$RepoRef = $(if ($env:RAKSHA_REPO_REF) { $env:RAKSHA_REPO_REF } else { "main" }),
        [switch]$Cleanup = $(if ($env:RAKSHA_CLEANUP -eq "1" -or $env:RAKSHA_CLEANUP -eq "true") { $true } else { $false }),
        [switch]$NoFirmware = $(if ($env:RAKSHA_NO_FIRMWARE -eq "1" -or $env:RAKSHA_NO_FIRMWARE -eq "true") { $true } else { $false }),
        [switch]$NoRebootPrompt
    )

    $ErrorActionPreference = "Stop"
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $DebianBase   = "https://deb.debian.org/debian/dists/trixie/main/installer-amd64/current/images"
    $FirmwareBase = "https://cdimage.debian.org/cdimage/firmware/trixie/current"
    $RawBase      = "https://raw.githubusercontent.com/PasanRS/Raksha-OS/$RepoRef"
    $StateDir     = "C:\ProgramData\RakshaNetboot"
    $StateFile    = Join-Path $StateDir "state.json"

    Write-Host ""
    Write-Host "  ██████╗  █████╗ ██╗  ██╗███████╗██╗  ██╗ █████╗      ██████╗ ███████╗" -ForegroundColor Cyan
    Write-Host "  ██╔══██╗██╔══██╗██║ ██╔╝██╔════╝██║  ██║██╔══██╗    ██╔═══██╗██╔════╝" -ForegroundColor Cyan
    Write-Host "  ██████╔╝███████║█████╔╝ ███████╗███████║███████║    ██║   ██║███████╗" -ForegroundColor Cyan
    Write-Host "  ██╔══██╗██╔══██║██╔═██╗ ╚════██║██╔══██║██╔══██║    ██║   ██║╚════██║" -ForegroundColor Cyan
    Write-Host "  ██║  ██║██║  ██║██║  ██╗███████║██║  ██║██║  ██║    ╚██████╔╝███████║" -ForegroundColor Cyan
    Write-Host "  ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝     ╚═════╝ ╚══════╝" -ForegroundColor Cyan
    if ($NoFirmware) {
        Write-Host "  Raksha OS 5.2 — Zero-USB Windows UEFI NetInstaller (~98 MB, No Wi-Fi Firmware)" -ForegroundColor Yellow
    } else {
        Write-Host "  Raksha OS 5.2 — Zero-USB Windows UEFI NetInstaller (~570 MB w/ Full Wi-Fi Firmware)" -ForegroundColor Yellow
    }
    Write-Host "  AWARENESS, NOT PERMISSION." -ForegroundColor DarkGray
    Write-Host ""

    function Write-Info($msg) { Write-Host "[raksha] $msg" -ForegroundColor Cyan }
    function Write-Ok($msg)   { Write-Host "[  ok  ] $msg" -ForegroundColor Green }
    function Write-Warn($msg) { Write-Host "[ warn ] $msg" -ForegroundColor Yellow }

    function Test-IsAdmin {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($id)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    }

    function Get-FreeDriveLetter {
        $used = (Get-PSDrive -PSProvider FileSystem).Name
        foreach ($letter in @('S','T','R','Q','W','Z','Y','X','P','N','M')) {
            if ($used -notcontains $letter) { return $letter }
        }
        throw "No free drive letter available to mount the EFI System Partition."
    }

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

    # ── Prerequisite checks ──────────────────────────────────────────────────
    if (-not (Test-IsAdmin)) {
        Write-Warn "Administrator privileges are required to mount the EFI System Partition and register a one-time UEFI boot entry."
        Write-Host "  Right-click Windows Terminal or PowerShell -> 'Run as administrator', then re-run:" -ForegroundColor White
        Write-Host "    irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/install-from-windows-nousb.ps1 | iex" -ForegroundColor Cyan
        return
    }

    $fwCheck = & bcdedit.exe /enum "{fwbootmgr}" 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "UEFI firmware boot manager ({fwbootmgr}) was not detected. Zero-USB mode requires a UEFI Windows installation; on Legacy BIOS laptops, use make-raksha-netusb.ps1."
    }

    # ── Mount EFI System Partition temporarily ───────────────────────────────
    $espLetter = Get-FreeDriveLetter
    $espMounted = $false
    $stageDir = Join-Path $env:TEMP ("raksha-nousb-" + [Guid]::NewGuid().ToString("N").Substring(0, 8))

    try {
        & mountvol.exe "${espLetter}:" /S | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path "${espLetter}:\EFI")) {
            throw "Failed to mount the Windows EFI System Partition to ${espLetter}:."
        }
        $espMounted = $true
        Write-Ok "Mounted EFI System Partition temporarily at ${espLetter}:"

        # ── Cleanup mode ─────────────────────────────────────────────────────
        if ($Cleanup) {
            Write-Info "Cleaning up Raksha Zero-USB NetInstaller files and UEFI entry..."
            if (Test-Path $StateFile) {
                $st = Get-Content $StateFile -Raw | ConvertFrom-Json
                if ($st.BcdGuid) {
                    & bcdedit.exe /delete $st.BcdGuid /f 2>&1 | Out-Null
                    Write-Ok "Removed UEFI BCD entry $($st.BcdGuid)"
                }
            }
            foreach ($p in @("${espLetter}:\EFI\raksha-netboot", "${espLetter}:\debian-installer")) {
                if (Test-Path $p) {
                    Remove-Item -Path $p -Recurse -Force
                    Write-Ok "Removed $p"
                }
            }
            $rakshaVol = Get-Volume -FileSystemLabel "RAKSHA-NET" -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($rakshaVol) {
                $sizeMB = [math]::Round($rakshaVol.Size / 1MB, 0)
                $confirmDel = Read-Host "Found ${sizeMB} MB staging partition 'RAKSHA-NET'. Delete it? (y/N)"
                if ($confirmDel -match '^[Yy]') {
                    Get-Partition | Where-Object { $_.AccessPaths -contains $rakshaVol.Path -or ($rakshaVol.DriveLetter -and $_.DriveLetter -eq $rakshaVol.DriveLetter) } | Remove-Partition -Confirm:$false
                    Write-Ok "Removed RAKSHA-NET staging partition (you can reclaim the space into C: in Disk Management)."
                }
            }
            if (Test-Path $StateDir) { Remove-Item -Path $StateDir -Recurse -Force }
            Write-Ok "Cleanup complete. Windows boot configuration is untouched."
            return
        }

        # ── Check ESP free space & pick storage layout ───────────────────────
        $neededMB       = if ($NoFirmware) { 125 } else { 650 }
        $partSizeMB     = if ($NoFirmware) { 256 } else { 768 }
        $partSizeBytes  = [int64]$partSizeMB * 1048576

        $espDriveInfo = New-Object System.IO.DriveInfo("${espLetter}:")
        $espFreeMB = [math]::Round($espDriveInfo.AvailableFreeSpace / 1MB, 1)
        Write-Info "EFI System Partition free space: ${espFreeMB} MB (payload requires ~${neededMB} MB)"

        $payloadMode = "esp"
        $payloadRoot = "${espLetter}:\debian-installer\amd64"
        $createdPartition = $false
        $stageDriveLetter = $null

        if ($espFreeMB -lt $neededMB) {
            if ($espFreeMB -lt 6) {
                throw "EFI System Partition has only ${espFreeMB} MB free (need at least 6 MB for signed Shim + GRUB2)."
            }
            $payloadMode = "fat32_part"
            Write-Warn "Your EFI partition has ${espFreeMB} MB free (need ~${neededMB} MB for kernel + ramdisk + Wi-Fi firmware)."
            Write-Info "Solution: Use a tiny ${partSizeMB} MB FAT32 staging partition ('RAKSHA-NET') on disk."
            Write-Info "Only 3.3 MB (signed Shim + GRUB2) goes on your ESP; works even with Secure Boot & BitLocker ON!"

            $existingVol = Get-Volume -FileSystemLabel "RAKSHA-NET" -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($existingVol -and $existingVol.FileSystem -eq "FAT32" -and ($existingVol.Size / 1MB) -ge $neededMB) {
                if (-not $existingVol.DriveLetter) {
                    $stageDriveLetter = Get-FreeDriveLetter
                    Get-Partition | Where-Object { $_.AccessPaths -contains $existingVol.Path } | Set-Partition -NewDriveLetter $stageDriveLetter
                } else {
                    $stageDriveLetter = $existingVol.DriveLetter
                }
                Write-Ok "Reusing existing FAT32 'RAKSHA-NET' staging partition (${stageDriveLetter}:, $([math]::Round($existingVol.Size / 1MB, 0)) MB)."
            } else {
                if ($existingVol) {
                    $oldMB = [math]::Round($existingVol.Size / 1MB, 0)
                    Write-Warn "Found an older ${oldMB} MB 'RAKSHA-NET' partition (too small for the ${neededMB} MB payload with Wi-Fi firmware)."
                    $confirmReplace = Read-Host "Remove the old ${oldMB} MB 'RAKSHA-NET' partition and recreate it as ${partSizeMB} MB? Type YES to continue"
                    if ($confirmReplace -ne "YES") {
                        Write-Info "Cancelled by user. No disk or boot changes were made."
                        return
                    }
                    $oldPart = Get-Partition | Where-Object { $_.AccessPaths -contains $existingVol.Path -or ($existingVol.DriveLetter -and $_.DriveLetter -eq $existingVol.DriveLetter) } | Select-Object -First 1
                    if ($oldPart) {
                        Remove-Partition -InputObject $oldPart -Confirm:$false
                        Write-Ok "Removed old ${oldMB} MB 'RAKSHA-NET' partition."
                        # Reclaim freed space back into C: if adjacent
                        try {
                            $cSuppAfter = Get-PartitionSupportedSize -DriveLetter C
                            $cNow = Get-Partition -DriveLetter C
                            if ($cSuppAfter.SizeMax -gt $cNow.Size) {
                                Resize-Partition -DriveLetter C -Size $cSuppAfter.SizeMax
                                Write-Ok "Reclaimed space cleanly into C: before creating ${partSizeMB} MB partition."
                            }
                        } catch {}
                    }
                } else {
                    $confirm = Read-Host "Shrink C: by ${partSizeMB} MB to create temporary FAT32 'RAKSHA-NET' boot partition? Type YES to continue"
                    if ($confirm -ne "YES") {
                        Write-Info "Cancelled by user. No disk or boot changes were made."
                        return
                    }
                }

                $cPart = Get-Partition -DriveLetter C
                $supported = Get-PartitionSupportedSize -DriveLetter C
                if (($cPart.Size - $supported.SizeMin) -lt ($partSizeBytes + 32MB)) {
                    throw "C: cannot be shrunk by ${partSizeMB} MB right now (free contiguous space too small). Use a USB stick with make-raksha-netusb.ps1 instead."
                }

                $newCSize = $cPart.Size - $partSizeBytes
                Write-Info "Shrinking C: by ${partSizeMB} MB..."
                Resize-Partition -DriveLetter C -Size $newCSize
                $stageDriveLetter = Get-FreeDriveLetter
                Write-Info "Creating ${partSizeMB} MB FAT32 staging partition (${stageDriveLetter}: RAKSHA-NET)..."
                $newPart = New-Partition -DiskNumber $cPart.DiskNumber -UseMaximumSize -DriveLetter $stageDriveLetter
                Format-Volume -Partition $newPart -FileSystem FAT32 -NewFileSystemLabel "RAKSHA-NET" -Confirm:$false | Out-Null
                $createdPartition = $true
                Write-Ok "Created FAT32 staging partition at ${stageDriveLetter}: (RAKSHA-NET)."
            }

            $payloadRoot = "${stageDriveLetter}:\raksha-netboot"
            New-Item -ItemType Directory -Path $payloadRoot -Force | Out-Null
            Set-Content -Path (Join-Path $payloadRoot ".raksha-netboot-root") -Value "raksha-os-5.2-netboot" -Encoding ASCII
        } else {
            Write-Ok "EFI partition has plenty of space (${espFreeMB} MB) — installing directly onto ESP with ZERO disk resizing!"
        }

        # ── Download & SHA-256 verify Debian 13 NetInstaller files ───────────
        New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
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
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/bootnetx64.efi"; HashKey = "netboot/gtk/debian-installer/amd64/bootnetx64.efi"; Dest = "${espLetter}:\EFI\raksha-netboot\bootnetx64.efi";  Desc = "UEFI Secure Boot Shim (1.0 MB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/grubx64.efi";    HashKey = "netboot/gtk/debian-installer/amd64/grubx64.efi";    Dest = "${espLetter}:\EFI\raksha-netboot\grubx64.efi";     Desc = "Signed GRUB2 Bootloader (2.3 MB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/grub/font.pf2";  HashKey = "netboot/gtk/debian-installer/amd64/grub/font.pf2";  Dest = "${espLetter}:\debian-installer\amd64\grub\font.pf2"; Desc = "GRUB Unicode Font (5 KB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/linux";          HashKey = "netboot/gtk/debian-installer/amd64/linux";          Dest = "$payloadRoot\linux";                               Desc = "Debian 13 Kernel (12 MB)" },
            @{ Url = "$DebianBase/netboot/gtk/debian-installer/amd64/initrd.gz";      HashKey = "netboot/gtk/debian-installer/amd64/initrd.gz";      Dest = "$payloadRoot\initrd.gz";                           Desc = "Graphical NetInstaller Initrd (83 MB)" }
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
                Dest    = "$payloadRoot\firmware.cpio.gz"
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

            $destDir = Split-Path -Parent $item.Dest
            if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
            Copy-Item -Path $tmpPath -Destination $item.Dest -Force
            Remove-Item -Path $tmpPath -Force -ErrorAction SilentlyContinue
        }

        # ── Download Raksha OS Graphical Installer branding overlay (~48 KB) ─
        $brandingInstalled = $false
        try {
            $brandingDest = "$payloadRoot\raksha-branding.cpio.gz"
            Write-Info "Downloading Raksha OS Graphical Installer theme & banner overlay (~48 KB)..."
            Get-RemoteFile -Url "$RawBase/netboot/raksha-branding.cpio.gz" -Destination $brandingDest
            $brandingInstalled = $true
            Write-Ok "Installed Raksha OS Graphical Installer branding overlay."
        } catch {
            Write-Warn "Optional Raksha branding overlay skipped (installer will still boot cleanly)."
        }

        # ── Generate Raksha GRUB NetInstaller menu on ESP ────────────────────
        Write-Info "Writing Raksha OS 5.2 NetInstaller GRUB menu..."
        $preseedFull = "$RawBase/netboot/preseed.cfg"
        $preseedMin  = "$RawBase/netboot/preseed-minimal.cfg"

        if ($payloadMode -eq "fat32_part") {
            $rootLookup = @"
insmod part_gpt
insmod fat
search --no-floppy --file --set=netroot /raksha-netboot/.raksha-netboot-root
"@
            $kernelPrefix = '($netroot)/raksha-netboot'
        } else {
            $rootLookup = ""
            $kernelPrefix = "/debian-installer/amd64"
        }

        $initrdParts = @("$kernelPrefix/initrd.gz")
        if (-not $NoFirmware) { $initrdParts += "$kernelPrefix/firmware.cpio.gz" }
        if ($brandingInstalled) { $initrdParts += "$kernelPrefix/raksha-branding.cpio.gz" }
        $initrdLine = "initrd  " + ($initrdParts -join " ")

        $grubCfgContent = @"
# Raksha OS 5.2 (Awakening Edition) - Zero-USB UEFI NetInstaller GRUB Menu
set default=0
set timeout=15

if [ x`$feature_default_font_path = xy ] ; then
    font=unicode
else
    font=`$prefix/font.pf2
fi

if loadfont `$font ; then
    set gfxmode=auto
    set gfxpayload=keep
    insmod efi_gop
    insmod efi_uga
    insmod gfxterm
    insmod png
    terminal_output gfxterm
fi

set menu_color_normal=cyan/black
set menu_color_highlight=white/blue

$rootLookup

menuentry 'Raksha OS 5.2 - Graphical NetInstaller (Full KDE + Ash + Sentry)' {
    set background_color=black
    echo 'Loading Raksha OS 5.2 Graphical NetInstaller kernel...'
    linux   $kernelPrefix/linux vga=788 preseed/url=$preseedFull --- quiet
    echo 'Loading NetInstaller ramdisk & hardware firmware...'
    $initrdLine
}

menuentry 'Raksha OS 5.2 - Minimal Core NetInstaller (Fast CLI + Ash + Sentry)' {
    set background_color=black
    echo 'Loading Raksha OS 5.2 Minimal Core NetInstaller...'
    linux   $kernelPrefix/linux vga=788 preseed/url=$preseedMin --- quiet
    echo 'Loading NetInstaller ramdisk & hardware firmware...'
    $initrdLine
}

menuentry 'Raksha OS 5.2 - Expert Graphical NetInstaller (Full Control)' {
    set background_color=black
    echo 'Loading Raksha OS 5.2 Expert NetInstaller...'
    linux   $kernelPrefix/linux priority=low vga=788 preseed/url=$preseedFull ---
    echo 'Loading NetInstaller ramdisk & hardware firmware...'
    $initrdLine
}

menuentry 'Boot back into Windows (Cancel Install)' {
    chainloader /EFI/Microsoft/Boot/bootmgfw.efi
}

menuentry 'UEFI Firmware Settings (BIOS Setup)' {
    fwsetup
}
"@
        $grubCfgPath = "${espLetter}:\debian-installer\amd64\grub\grub.cfg"
        [System.IO.File]::WriteAllText($grubCfgPath, ($grubCfgContent -replace "`r`n", "`n"), (New-Object System.Text.UTF8Encoding($false)))
        Write-Ok "Wrote $grubCfgPath (UTF-8, LF, no BOM)."

        # ── Register ONE-TIME UEFI Boot Entry (BootNext via bootsequence) ────
        Write-Info "Registering one-time UEFI boot entry ('Raksha OS 5.2 NetInstaller')..."

        if (Test-Path $StateFile) {
            try {
                $prev = Get-Content $StateFile -Raw | ConvertFrom-Json
                if ($prev.BcdGuid) { & bcdedit.exe /delete $prev.BcdGuid /f 2>&1 | Out-Null }
            } catch {}
        }

        $copyOut = (& bcdedit.exe /copy "{bootmgr}" /d "Raksha OS 5.2 NetInstaller") -join " "
        if ($LASTEXITCODE -ne 0 -or $copyOut -notmatch '(\{[0-9a-fA-F-]{36}\})') {
            throw "Failed to create UEFI BCD boot entry: $copyOut"
        }
        $guid = $matches[1]

        & bcdedit.exe /set $guid path "\EFI\raksha-netboot\bootnetx64.efi" | Out-Null
        if ($LASTEXITCODE -ne 0) {
            & bcdedit.exe /delete $guid /f 2>&1 | Out-Null
            throw "Failed to set EFI path on BCD entry $guid."
        }

        & bcdedit.exe /set "{fwbootmgr}" bootsequence $guid | Out-Null
        if ($LASTEXITCODE -ne 0) {
            & bcdedit.exe /delete $guid /f 2>&1 | Out-Null
            throw "Failed to set one-time UEFI bootsequence for $guid."
        }

        New-Item -ItemType Directory -Path $StateDir -Force | Out-Null
        @{
            InstalledAt      = (Get-Date).ToString("o")
            BcdGuid          = $guid
            PayloadMode      = $payloadMode
            FirmwareBundled  = (-not $NoFirmware)
            CreatedPartition = $createdPartition
            RepoRef          = $RepoRef
        } | ConvertTo-Json | Set-Content -Path $StateFile -Encoding UTF8

        Write-Ok "Registered one-time UEFI boot entry $guid (Windows remains default after this boot!)."

        Write-Host ""
        Write-Host "══════════════════════════════════════════════════════════════════════" -ForegroundColor Green
        Write-Host "  RAKSHA OS 5.2 ZERO-USB NETINSTALLER IS ARMED FOR NEXT RESTART!" -ForegroundColor Green
        Write-Host "══════════════════════════════════════════════════════════════════════" -ForegroundColor Green
        Write-Host ""
        Write-Host "  • Wi-Fi & Ethernet firmware pre-loaded (Intel, Realtek, MediaTek, Qualcomm, Broadcom)." -ForegroundColor White
        Write-Host "  • NO USB stick needed — works with UEFI Secure Boot ON." -ForegroundColor White
        Write-Host "  • One-time boot only: if you cancel, Windows boots back normally." -ForegroundColor Gray
        Write-Host "  • IMPORTANT: Use RESTART (not Shut down) so Windows Fast Startup doesn't lock disks." -ForegroundColor Yellow
        Write-Host "  • To undo later from Windows:" -ForegroundColor Gray
        Write-Host "      `$env:RAKSHA_CLEANUP='1'; irm $RawBase/netboot/install-from-windows-nousb.ps1 | iex" -ForegroundColor DarkCyan
        Write-Host ""

        if (-not $NoRebootPrompt) {
            $ans = Read-Host "Restart directly into Raksha OS 5.2 NetInstaller now? (y/N)"
            if ($ans -match '^[Yy]') {
                Write-Info "Restarting in 5 seconds..."
                & shutdown.exe /r /t 5 /c "Booting into Raksha OS 5.2 Graphical NetInstaller (one-time UEFI boot)"
            } else {
                Write-Info "Ready whenever you are — just click Start -> Restart."
            }
        }
    } finally {
        if ($espMounted) {
            & mountvol.exe "${espLetter}:" /D 2>&1 | Out-Null
        }
        if (Test-Path $stageDir) {
            Remove-Item -Path $stageDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    Invoke-RakshaNoUsbNetInst @args
}
