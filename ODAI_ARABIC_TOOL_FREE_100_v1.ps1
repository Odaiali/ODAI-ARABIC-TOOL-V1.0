Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$WorkDir = $env:TOOL_DIR
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = (Get-Location).Path }
$WorkDir = $WorkDir.TrimEnd('\')
Set-Location $WorkDir

# Dedicated folders layout:
#   .\adb\     -> engine & localization packages
#   .\scrcpy\  -> mirror engine
#   .\logs\    -> auto-saved operation logs
$AdbDir = Join-Path $WorkDir "adb"
if (-not (Test-Path $AdbDir)) { $AdbDir = $WorkDir }

$ScrcpyDir = Join-Path $WorkDir "scrcpy"
if (-not (Test-Path $ScrcpyDir)) { $ScrcpyDir = $WorkDir }

$LogsDir = Join-Path $WorkDir "logs"
if (-not (Test-Path $LogsDir)) {
    New-Item -ItemType Directory -Path $LogsDir -Force | Out-Null
}

function Resolve-AdbExe {
    $p = Join-Path $AdbDir "adb.exe"
    if (Test-Path $p) { return $p }
    $pRoot = Join-Path $WorkDir "adb.exe"
    if (Test-Path $pRoot) { return $pRoot }
    return "adb.exe"
}

function Resolve-ToolFile($fileName) {
    $pAdb = Join-Path $AdbDir $fileName
    if (Test-Path $pAdb) { return $pAdb }
    $pRoot = Join-Path $WorkDir $fileName
    if (Test-Path $pRoot) { return $pRoot }
    return $pAdb
}

# --- Color Palette (2027 Obsidian & Hyper-Violet Studio Theme) ---
$BgRoot      = [System.Drawing.Color]::FromArgb(9, 9, 15)
$BgSidebar   = [System.Drawing.Color]::FromArgb(14, 14, 24)
$BgCard      = [System.Drawing.Color]::FromArgb(20, 20, 34)
$BgConsole   = [System.Drawing.Color]::FromArgb(11, 11, 19)
$BgInput     = [System.Drawing.Color]::FromArgb(28, 28, 46)
$BorderCol   = [System.Drawing.Color]::FromArgb(46, 46, 74)
$AccentViol  = [System.Drawing.Color]::FromArgb(124, 58, 237)
$AccentTeal  = [System.Drawing.Color]::FromArgb(45, 212, 191)
$AccentRose  = [System.Drawing.Color]::FromArgb(244, 63, 94)
$AccentAmber = [System.Drawing.Color]::FromArgb(251, 191, 36)
$TextMain    = [System.Drawing.Color]::FromArgb(248, 250, 252)
$TextMuted   = [System.Drawing.Color]::FromArgb(148, 163, 184)

# --- Main Form Setup ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "ODAI ARABIC TOOL FREE 100% v9.53"
$form.Size = New-Object System.Drawing.Size(940, 630)
$form.StartPosition = "CenterScreen"
$form.MinimumSize = New-Object System.Drawing.Size(780, 520)
$form.FormBorderStyle = "Sizable"
$form.MaximizeBox = $true
$form.MinimizeBox = $true
$form.BackColor = $BgRoot

# --- Side Tray Notification (Toast / BalloonTip) ---
$script:SideNotify = New-Object System.Windows.Forms.NotifyIcon
$script:SideNotify.Icon = [System.Drawing.SystemIcons]::Information
$script:SideNotify.Visible = $true

function Show-SideNotification([string]$title, [string]$message, [System.Windows.Forms.ToolTipIcon]$iconType = [System.Windows.Forms.ToolTipIcon]::Info, [int]$timeoutMs = 6000) {
    try {
        $cleanTitle = Sanitize-ConsoleOutput $title
        $cleanMsg   = Sanitize-ConsoleOutput $message
        $script:SideNotify.BalloonTipTitle = $cleanTitle
        $script:SideNotify.BalloonTipText  = $cleanMsg
        $script:SideNotify.BalloonTipIcon  = $iconType
        $script:SideNotify.ShowBalloonTip($timeoutMs)
    } catch {}
}

$script:UILang = "ar"
$script:LangDict = @{
    "en" = @{
        "nav"          = "OPERATIONS"
        "btn_install"  = "  01   Direct Arabic"
        "btn_remove"   = "  02   Remove Arabic"
        "btn_uninst"   = "  03   Uninstall Apps"
        "btn_reboot"   = "  04   Reboot Device"
        "btn_mirror"   = "  05   Mirror Screen"
        "btn_stop"     = "STOP OPERATION (FORCE)"
        "folders"      = "QUICK FOLDERS"
        "adb_files"    = "Engine Folder"
        "mirror_files" = "Mirror Folder"
        "logs"         = "Session Logs"
        "dev_title"    = "DEVELOPER"
        "whatsapp"     = "WhatsApp Support"
        "scan_btn"     = "Scan Devices"
        "console_hdr"  = "LIVE OPERATIONS CONSOLE  (AUTO-SAVING)"
        "copy_log"     = "Copy Log"
        "clear_log"    = "Clear"
        "ready_status" = "Status: Ready — Connect device & click Scan"
        "lang_btn"     = "AR / EN"
    }
    "ar" = @{
        "nav"          = "العمليات"
        "btn_install"  = "  01   تعريب مباشر"
        "btn_remove"   = "  02   حذف التعريب"
        "btn_uninst"   = "  03   حذف التطبيقات"
        "btn_reboot"   = "  04   إعادة تشغيل"
        "btn_mirror"   = "  05   عرض الشاشة"
        "btn_stop"     = "إيقاف العملية (إجباري)"
        "folders"      = "مجلدات سريعة"
        "adb_files"    = "مجلد المحرك"
        "mirror_files" = "مجلد العرض"
        "logs"         = "سجل الجلسات"
        "dev_title"    = "المطور"
        "whatsapp"     = "دعم واتساب"
        "scan_btn"     = "فحص الأجهزة"
        "console_hdr"  = "سجل العمليات المباشر (حفظ تلقائي)"
        "copy_log"     = "نسخ السجل"
        "clear_log"    = "مسح"
        "ready_status" = "الحالة: جاهز — صل الجهاز واضغط فحص"
        "lang_btn"     = "EN / AR"
    }
}

function Sanitize-ConsoleOutput([string]$text) {
    if ([string]::IsNullOrWhiteSpace($text)) { return $text }
    $out = $text
    $patterns = @(
        '(?i)\b(adb(\.exe)?|scrcpy(\.exe)?|fastboot(\.exe)?|uiautomator|monkey|cmd\s+overlay|cmd\s+package|cmd\s+locale|cmd\s+notification|pm\s+uninstall|pm\s+clear|pm\s+enable|pm\s+grant|pm\s+path|settings\s+put|settings\s+delete|setprop|getprop|am\s+start|am\s+force-stop|am\s+broadcast|input\s+keyevent|input\s+tap|su\s+-c)\b',
        '(?i)[A-Za-z0-9._-]+\.apk\b',
        '(?i)ABU\s*TORAB\s*_\s*ARBIC\s*_\s*15',
        '(?i)\b(com\.cdma\.s|cdma\.yemen\.tool\.[a-z0-9._-]+|com\.samsung\.High_contrast_theme|com\.samsung\.android\.themestore|com\.samsung\.android\.themecenter|com\.abood\.arabic\.manager|me\.weishu\.kernelsu|df\.root|abood_arabic|abood_frro|ABOOD_Arabic_Framework)\b',
        '(?i)/(data|system|vendor|product|sdcard)/[A-Za-z0-9._/-]+'
    )
    foreach ($pat in $patterns) {
        $out = [regex]::Replace($out, $pat, '[protected]')
    }
    return $out
}

function Apply-UILanguage([string]$lang) {
    if (-not $script:LangDict.ContainsKey($lang)) { $lang = "en" }
    $script:UILang = $lang
    $d = $script:LangDict[$lang]
    $isRtl = ($lang -eq "ar")

    try {
        if (Get-Variable -Name lblNav -Scope Script -ErrorAction SilentlyContinue)           { $lblNav.Text = $d["nav"] }
        if (Get-Variable -Name btnInstall -Scope Script -ErrorAction SilentlyContinue)       { $btnInstall.Text = $d["btn_install"] }
        if (Get-Variable -Name btnRemoveAr -Scope Script -ErrorAction SilentlyContinue)      { $btnRemoveAr.Text = $d["btn_remove"] }
        if (Get-Variable -Name btnUninstall -Scope Script -ErrorAction SilentlyContinue)     { $btnUninstall.Text = $d["btn_uninst"] }
        if (Get-Variable -Name btnReboot -Scope Script -ErrorAction SilentlyContinue)        { $btnReboot.Text = $d["btn_reboot"] }
        if (Get-Variable -Name btnMirror -Scope Script -ErrorAction SilentlyContinue)        { $btnMirror.Text = $d["btn_mirror"] }
        if (Get-Variable -Name btnForceStop -Scope Script -ErrorAction SilentlyContinue)     { $btnForceStop.Text = $d["btn_stop"] }
        if (Get-Variable -Name lblFolderTitle -Scope Script -ErrorAction SilentlyContinue)   { $lblFolderTitle.Text = $d["folders"] }
        if (Get-Variable -Name btnOpenAdb -Scope Script -ErrorAction SilentlyContinue)       { $btnOpenAdb.Text = $d["adb_files"] }
        if (Get-Variable -Name btnOpenScrcpy -Scope Script -ErrorAction SilentlyContinue)    { $btnOpenScrcpy.Text = $d["mirror_files"] }
        if (Get-Variable -Name btnOpenLogs -Scope Script -ErrorAction SilentlyContinue)      { $btnOpenLogs.Text = $d["logs"] }
        if (Get-Variable -Name lblDevTitle -Scope Script -ErrorAction SilentlyContinue)      { $lblDevTitle.Text = $d["dev_title"] }
        if (Get-Variable -Name btnWhatsApp -Scope Script -ErrorAction SilentlyContinue)      { $btnWhatsApp.Text = $d["whatsapp"] }
        if (Get-Variable -Name btnRefresh -Scope Script -ErrorAction SilentlyContinue)       { $btnRefresh.Text = $d["scan_btn"] }
        if (Get-Variable -Name lblConsoleHeader -Scope Script -ErrorAction SilentlyContinue) { $lblConsoleHeader.Text = $d["console_hdr"] }
        if (Get-Variable -Name btnCopy -Scope Script -ErrorAction SilentlyContinue)          { $btnCopy.Text = $d["copy_log"] }
        if (Get-Variable -Name btnClear -Scope Script -ErrorAction SilentlyContinue)         { $btnClear.Text = $d["clear_log"] }
        if (Get-Variable -Name btnLang -Scope Script -ErrorAction SilentlyContinue)          { $btnLang.Text = $d["lang_btn"] }
        if (Get-Variable -Name btnTheme -Scope Script -ErrorAction SilentlyContinue)         { Apply-UITheme $script:UITheme }

        if ((Get-Variable -Name lblStatus -Scope Script -ErrorAction SilentlyContinue) -and ($lblStatus.Text -match "^(Status:|الحالة:).*Ready|صل الجهاز")) {
            $lblStatus.Text = $d["ready_status"]
        }

        $align = if ($isRtl) { [System.Windows.Forms.RightToLeft]::Yes } else { [System.Windows.Forms.RightToLeft]::No }
        if (Get-Variable -Name sidebar -Scope Script -ErrorAction SilentlyContinue)     { $sidebar.RightToLeft = $align }
        if (Get-Variable -Name consoleCard -Scope Script -ErrorAction SilentlyContinue) { $consoleCard.RightToLeft = $align }
        if (Get-Variable -Name txtLog -Scope Script -ErrorAction SilentlyContinue) {
            $txtLog.RightToLeft = $align
            if ($txtLog.TextLength -gt 0) {
                $sStart = $txtLog.SelectionStart
                $sLen   = $txtLog.SelectionLength
                $txtLog.SelectAll()
                $txtLog.SelectionAlignment = if ($isRtl) { [System.Windows.Forms.HorizontalAlignment]::Right } else { [System.Windows.Forms.HorizontalAlignment]::Left }
                $txtLog.Select($sStart, $sLen)
            }
        }
    } catch {}
}

$script:UITheme = "dark"

function Remap-LogColorsForLightMode([bool]$toLight) {
    if (-not $txtLog -or $txtLog.TextLength -eq 0) { return }
    try {
        $origStart = $txtLog.SelectionStart
        $origLen   = $txtLog.SelectionLength
        $maxScan   = [Math]::Min($txtLog.TextLength, 25000)

        $cDark  = [System.Drawing.Color]::FromArgb(15, 23, 42)
        $cSlate = [System.Drawing.Color]::FromArgb(51, 65, 85)
        $cAmber = [System.Drawing.Color]::FromArgb(146, 64, 14)
        $cTeal  = [System.Drawing.Color]::FromArgb(15, 118, 110)
        $cGreen = [System.Drawing.Color]::FromArgb(21, 128, 61)

        $dWhite = [System.Drawing.Color]::FromArgb(248, 250, 252)
        $dGray  = [System.Drawing.Color]::FromArgb(148, 163, 184)
        $dGold  = [System.Drawing.Color]::FromArgb(251, 191, 36)
        $dTurq  = [System.Drawing.Color]::FromArgb(45, 212, 191)
        $dLime  = [System.Drawing.Color]::FromArgb(74, 222, 128)

        $pos = 0
        while ($pos -lt $maxScan) {
            $txtLog.Select($pos, 1)
            $cur = $txtLog.SelectionColor
            $nextPos = $pos + 1
            while ($nextPos -lt $maxScan) {
                $txtLog.Select($nextPos, 1)
                if ($txtLog.SelectionColor.ToArgb() -ne $cur.ToArgb()) { break }
                $nextPos++
            }
            $txtLog.Select($pos, ($nextPos - $pos))
            if ($toLight) {
                if ($cur.R -ge 210 -and $cur.G -ge 210 -and $cur.B -ge 210) { $txtLog.SelectionColor = $cDark }
                elseif ($cur.R -ge 120 -and $cur.G -ge 140 -and $cur.B -ge 160 -and $cur.R -lt 210) { $txtLog.SelectionColor = $cSlate }
                elseif ($cur.R -ge 220 -and $cur.G -ge 170 -and $cur.B -le 80) { $txtLog.SelectionColor = $cAmber }
                elseif ($cur.G -ge 180 -and $cur.B -ge 170 -and $cur.R -le 100) { $txtLog.SelectionColor = $cTeal }
                elseif ($cur.G -ge 190 -and $cur.R -le 120 -and $cur.B -le 120) { $txtLog.SelectionColor = $cGreen }
            } else {
                if ($cur.R -le 30 -and $cur.G -le 35 -and $cur.B -le 55) { $txtLog.SelectionColor = $dWhite }
                elseif ($cur.R -le 80 -and $cur.G -le 95 -and $cur.B -le 115) { $txtLog.SelectionColor = $dGray }
                elseif ($cur.R -ge 130 -and $cur.G -le 80 -and $cur.B -le 30) { $txtLog.SelectionColor = $dGold }
                elseif ($cur.G -le 130 -and $cur.B -le 125 -and $cur.R -le 40) { $txtLog.SelectionColor = $dTurq }
                elseif ($cur.G -le 140 -and $cur.R -le 40 -and $cur.B -le 80) { $txtLog.SelectionColor = $dLime }
            }
            $pos = $nextPos
        }
        $txtLog.Select($origStart, $origLen)
    } catch {}
}

function Set-ControlsTextTheme([System.Windows.Forms.Control]$root, [System.Drawing.Color]$textColor, [System.Drawing.Color]$mutedColor, [bool]$isLight) {
    if (-not $root) { return }
    foreach ($ctrl in $root.Controls) {
        if ($ctrl -is [System.Windows.Forms.Label]) {
            $t = [string]$ctrl.Text
            $fc = $ctrl.ForeColor
            $isBright = ($fc.R -ge 200 -and $fc.G -ge 200 -and $fc.B -ge 200)
            $isDark   = ($fc.R -le 60  -and $fc.G -le 60  -and $fc.B -le 60)

            if ($ctrl.Name -eq "lblDevPhone" -or $t -match "Mobile:|780596161|Not Rooted|غير مرو") {
                $ctrl.ForeColor = if ($isLight) { [System.Drawing.Color]::FromArgb(146, 64, 14) } else { [System.Drawing.Color]::FromArgb(251, 191, 36) }
            } elseif ($t -match "Android|Active|نشط|Ready|جاهز|Connected|متصل") {
                $ctrl.ForeColor = if ($isLight) { [System.Drawing.Color]::FromArgb(15, 118, 110) } else { [System.Drawing.Color]::FromArgb(45, 212, 191) }
            } elseif ($t -match "Error|خطأ|missing|Missing") {
                $ctrl.ForeColor = if ($isLight) { [System.Drawing.Color]::FromArgb(185, 28, 28) } else { [System.Drawing.Color]::FromArgb(244, 63, 94) }
            } elseif ($t -match "^(MODEL|ANDROID|ROOT|DEVELOPER|QUICK|OPERATIONS|DEVICE|LIVE|المطور|مجلدات|العمليات|سجل|الطراز|أندرويد|حالة)") {
                $ctrl.ForeColor = $mutedColor
            } else {
                if ($isLight -and $isBright) { $ctrl.ForeColor = $textColor }
                elseif (-not $isLight -and $isDark) { $ctrl.ForeColor = $textColor }
            }
        } elseif ($ctrl -is [System.Windows.Forms.Button]) {
            if ($ctrl -eq $btnInstall -or $ctrl -eq $btnMirror -or $ctrl -eq $btnRefresh -or $ctrl -eq $btnWhatsApp) { $ctrl.ForeColor = [System.Drawing.Color]::White }
            else { $ctrl.ForeColor = $textColor }
        } elseif ($ctrl -is [System.Windows.Forms.ComboBox] -or $ctrl -is [System.Windows.Forms.TextBox] -or $ctrl -is [System.Windows.Forms.RichTextBox]) {
            if ($ctrl -ne $txtLog) { $ctrl.ForeColor = $textColor }
        }
        if ($ctrl.HasChildren) { Set-ControlsTextTheme $ctrl $textColor $mutedColor $isLight }
    }
}

function Apply-UITheme([string]$mode) {
    if ($mode -ne "light") { $mode = "dark" }
    $script:UITheme = $mode
    $isLight = ($mode -eq "light")

    $rootCol    = if ($isLight) { [System.Drawing.Color]::FromArgb(241, 245, 249) } else { [System.Drawing.Color]::FromArgb(9, 9, 15) }
    $sidebarCol = if ($isLight) { [System.Drawing.Color]::FromArgb(232, 238, 245) } else { [System.Drawing.Color]::FromArgb(14, 14, 24) }
    $cardCol    = if ($isLight) { [System.Drawing.Color]::FromArgb(255, 255, 255) } else { [System.Drawing.Color]::FromArgb(20, 20, 34) }
    $consoleCol = if ($isLight) { [System.Drawing.Color]::FromArgb(255, 255, 255) } else { [System.Drawing.Color]::FromArgb(11, 11, 19) }
    $inputCol   = if ($isLight) { [System.Drawing.Color]::FromArgb(248, 250, 252) } else { [System.Drawing.Color]::FromArgb(28, 28, 46) }
    $textCol    = if ($isLight) { [System.Drawing.Color]::FromArgb(15, 23, 42) }    else { [System.Drawing.Color]::FromArgb(248, 250, 252) }
    $mutedCol   = if ($isLight) { [System.Drawing.Color]::FromArgb(71, 85, 105) }   else { [System.Drawing.Color]::FromArgb(148, 163, 184) }
    $borderNew  = if ($isLight) { [System.Drawing.Color]::FromArgb(148, 163, 184) } else { [System.Drawing.Color]::FromArgb(46, 46, 74) }
    $accentInd  = if ($isLight) { [System.Drawing.Color]::FromArgb(67, 56, 202) }   else { [System.Drawing.Color]::FromArgb(124, 58, 237) }
    $accentTeal = if ($isLight) { [System.Drawing.Color]::FromArgb(15, 118, 110) }  else { [System.Drawing.Color]::FromArgb(45, 212, 191) }
    $amberDark  = if ($isLight) { [System.Drawing.Color]::FromArgb(161, 98, 7) }    else { [System.Drawing.Color]::FromArgb(251, 191, 36) }
    $btnSoft    = if ($isLight) { [System.Drawing.Color]::FromArgb(241, 245, 249) } else { [System.Drawing.Color]::FromArgb(24, 24, 38) }

    $script:BorderCol = $borderNew

    try {
        $form.BackColor = $rootCol; $form.ForeColor = $textCol; $sidebar.BackColor = $sidebarCol
        foreach ($card in @($devCard, $folderCard, $deviceCard, $specCard1, $specCard2, $specCard3, $consoleCard)) {
            if ($card) { $card.BackColor = $cardCol; $card.Invalidate() }
        }
        $txtLog.BackColor = $consoleCol; $txtLog.ForeColor = $textCol; $cmbDevices.BackColor = $inputCol; $cmbDevices.ForeColor = $textCol

        if ($lblDevTitle) { $lblDevTitle.ForeColor = $mutedCol }
        if ($lblDevName)  { $lblDevName.ForeColor = $textCol }
        if ($lblDevPhone) { $lblDevPhone.ForeColor = $amberDark }
        if ($lblFolderTitle) { $lblFolderTitle.ForeColor = $mutedCol }
        if ($lblNav)      { $lblNav.ForeColor = $mutedCol }
        if ($lblBrand)    { $lblBrand.ForeColor = $textCol }
        if ($lblSub)      { $lblSub.ForeColor = $mutedCol }
        if ($lblConsoleHeader) { $lblConsoleHeader.ForeColor = $mutedCol }
        if ($lblPercent)  { $lblPercent.ForeColor = if ($isLight) { $textCol } else { $accentTeal } }

        foreach ($b in @($btnRemoveAr, $btnUninstall, $btnReboot, $btnOpenAdb, $btnOpenScrcpy, $btnOpenLogs, $btnCopy, $btnClear, $btnLang, $btnTheme)) {
            if ($b) { $b.BackColor = $btnSoft; $b.ForeColor = $textCol; $b.FlatAppearance.BorderColor = $borderNew; $b.FlatAppearance.BorderSize = 1 }
        }
        if ($btnWhatsApp) { $btnWhatsApp.BackColor = $accentTeal; $btnWhatsApp.ForeColor = [System.Drawing.Color]::White; $btnWhatsApp.FlatAppearance.BorderSize = 0 }
        if ($btnInstall)  { $btnInstall.BackColor = $accentInd;  $btnInstall.ForeColor = [System.Drawing.Color]::White;  $btnInstall.FlatAppearance.BorderSize = 0 }
        if ($btnMirror)   { $btnMirror.BackColor = $accentTeal;   $btnMirror.ForeColor = [System.Drawing.Color]::White;   $btnMirror.FlatAppearance.BorderSize = 0 }
        if ($btnRefresh)  { $btnRefresh.BackColor = $accentInd;  $btnRefresh.ForeColor = [System.Drawing.Color]::White;  $btnRefresh.FlatAppearance.BorderSize = 0 }

        Remap-LogColorsForLightMode -toLight $isLight
        Set-ControlsTextTheme $form $textCol $mutedCol $isLight

        if ($btnTheme) {
            if ($script:UILang -eq "ar") { $btnTheme.Text = if ($isLight) { "وضع داكن" } else { "وضع نهاري" } }
            else { $btnTheme.Text = if ($isLight) { "Dark Mode" } else { "Light Mode" } }
        }
        $form.Invalidate(); $sidebar.Invalidate()
    } catch {}
}
function Toggle-UITheme { if ($script:UITheme -eq "dark") { Apply-UITheme "light" } else { Apply-UITheme "dark" } }

$form.ForeColor = $TextMain

function New-RoundedPath($rect, $radius) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $radius * 2
    if ($d -le 0 -or $rect.Width -lt $d -or $rect.Height -lt $d) { $path.AddRectangle($rect); return $path }
    $path.AddArc($rect.X, $rect.Y, $d, $d, 180, 90)
    $path.AddArc($rect.Right - $d, $rect.Y, $d, $d, 270, 90)
    $path.AddArc($rect.Right - $d, $rect.Bottom - $d, $d, $d, 0, 90)
    $path.AddArc($rect.X, $rect.Bottom - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function New-Card($x, $y, $w, $h, $radius = 12, $bg = $BgCard) {
    $pnl = New-Object System.Windows.Forms.Panel
    $pnl.Location = New-Object System.Drawing.Point($x, $y); $pnl.Size = New-Object System.Drawing.Size($w, $h); $pnl.BackColor = $bg; $pnl.Tag = $radius
    $pnl.Add_Paint({
        param($s, $e)
        $g = $e.Graphics; $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $rect = New-Object System.Drawing.Rectangle(0, 0, ($s.Width - 1), ($s.Height - 1))
        $path = New-RoundedPath $rect ([int]$s.Tag); $pen = New-Object System.Drawing.Pen($script:BorderCol, 1)
        $g.DrawPath($pen, $path); $pen.Dispose(); $path.Dispose()
    })
    return $pnl
}

function New-StudioBtn($text, $x, $y, $w, $h, $baseColor, $hoverColor, $align = "MiddleCenter", $radius = 8, $fontSize = 9.5) {
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $text; $btn.Location = New-Object System.Drawing.Point($x, $y); $btn.Size = New-Object System.Drawing.Size($w, $h)
    $btn.FlatStyle = "Flat"; $btn.FlatAppearance.BorderSize = 0; $btn.BackColor = $baseColor
    $btn.FlatAppearance.MouseOverBackColor = $hoverColor; $btn.FlatAppearance.MouseDownBackColor = $baseColor
    $btn.ForeColor = $TextMain; $btn.TextAlign = $align
    $btn.Font = New-Object System.Drawing.Font("Segoe UI", $fontSize, [System.Drawing.FontStyle]::Bold)
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand; $btn.Tag = $radius

    $applyReg = {
        param($c)
        $r = [int]$c.Tag; $rect = New-Object System.Drawing.Rectangle(0, 0, $c.Width, $c.Height)
        $p = New-RoundedPath $rect $r; $c.Region = New-Object System.Drawing.Region($p); $p.Dispose()
    }
    $btn.Add_Resize({ param($s, $e) & $applyReg $s }); & $applyReg $btn
    return $btn
}

# ==============================================================================
# LEFT SIDEBAR
# ==============================================================================
$sidebar = New-Object System.Windows.Forms.Panel
$sidebar.Location = New-Object System.Drawing.Point(0, 0); $sidebar.Size = New-Object System.Drawing.Size(250, 600); $sidebar.BackColor = $BgSidebar
$sidebar.Add_Paint({ param($s, $e) $pen = New-Object System.Drawing.Pen($script:BorderCol, 1); $e.Graphics.DrawLine($pen, ($s.Width - 1), 0, ($s.Width - 1), $s.Height); $pen.Dispose() })
$form.Controls.Add($sidebar)

$pnlLogo = New-Object System.Windows.Forms.Panel
$pnlLogo.Location = New-Object System.Drawing.Point(20, 18); $pnlLogo.Size = New-Object System.Drawing.Size(42, 42); $pnlLogo.BackColor = $AccentViol
$pnlLogo.Add_Paint({
    param($s, $e)
    $g = $e.Graphics; $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = "Center"; $sf.LineAlignment = "Center"
    $font = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Bold); $br = New-Object System.Drawing.SolidBrush($TextMain)
    $g.DrawString("OA", $font, $br, [System.Drawing.RectangleF]::new(0, 0, $s.Width, $s.Height), $sf)
    $br.Dispose(); $font.Dispose(); $sf.Dispose()
})
$pLogoPath = New-RoundedPath (New-Object System.Drawing.Rectangle(0, 0, 42, 42)) 10
$pnlLogo.Region = New-Object System.Drawing.Region($pLogoPath); $pLogoPath.Dispose()
$sidebar.Controls.Add($pnlLogo)

$lblBrand = New-Object System.Windows.Forms.Label; $lblBrand.Text = "ODAI ARABIC TOOL FREE 100%"; $lblBrand.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold); $lblBrand.ForeColor = $TextMain; $lblBrand.Location = New-Object System.Drawing.Point(66, 14); $lblBrand.Size = New-Object System.Drawing.Size(180, 34); $sidebar.Controls.Add($lblBrand)
$lblSub   = New-Object System.Windows.Forms.Label; $lblSub.Text = "FREE 100%  •  v9.53"; $lblSub.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold); $lblSub.ForeColor = $AccentTeal; $lblSub.Location = New-Object System.Drawing.Point(67, 48); $lblSub.Size = New-Object System.Drawing.Size(160, 18); $sidebar.Controls.Add($lblSub)
$lblNav   = New-Object System.Windows.Forms.Label; $lblNav.Text = "العمليات"; $lblNav.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold); $lblNav.ForeColor = $TextMuted; $lblNav.Location = New-Object System.Drawing.Point(22, 76); $lblNav.Size = New-Object System.Drawing.Size(200, 18); $sidebar.Controls.Add($lblNav)

$btnInstall   = New-StudioBtn "  01   Direct Arabic"    20 100 210 42 $AccentViol ([System.Drawing.Color]::FromArgb(139, 92, 246)) "MiddleLeft" 10
$btnRemoveAr  = New-StudioBtn "  02   Remove Arabic"    20 148 210 42 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleLeft" 10
$btnUninstall = New-StudioBtn "  03   Uninstall Apps"   20 196 210 42 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleLeft" 10
$btnReboot    = New-StudioBtn "  04   Reboot Device"    20 244 210 42 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleLeft" 10
$btnMirror    = New-StudioBtn "  05   Mirror Screen"    20 292 210 42 ([System.Drawing.Color]::FromArgb(15, 118, 110)) $AccentTeal "MiddleLeft" 10
$btnForceStop = New-StudioBtn "STOP OPERATION (FORCE)"  20 100 210 52 $AccentRose ([System.Drawing.Color]::FromArgb(251, 113, 133)) "MiddleCenter" 10
$btnForceStop.Visible = $false
$sidebar.Controls.AddRange(@($btnInstall, $btnRemoveAr, $btnUninstall, $btnReboot, $btnMirror, $btnForceStop))

$folderCard = New-Card 18 352 214 96 12 $BgCard; $sidebar.Controls.Add($folderCard)
$lblFolderTitle = New-Object System.Windows.Forms.Label; $lblFolderTitle.Text = "مجلدات سريعة"; $lblFolderTitle.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold); $lblFolderTitle.ForeColor = $TextMuted; $lblFolderTitle.Location = New-Object System.Drawing.Point(12, 8); $lblFolderTitle.Size = New-Object System.Drawing.Size(186, 14); $folderCard.Controls.Add($lblFolderTitle)
$btnOpenAdb    = New-StudioBtn "Engine Folder" 12 26 90 28 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleCenter" 7 8.5
$btnOpenScrcpy = New-StudioBtn "Mirror Folder" 112 26 90 28 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleCenter" 7 8.5
$btnOpenLogs   = New-StudioBtn "Session Logs"  12 60 190 28 ([System.Drawing.Color]::FromArgb(28, 42, 62)) ([System.Drawing.Color]::FromArgb(46, 68, 98)) "MiddleCenter" 7 8.5
$folderCard.Controls.AddRange(@($btnOpenAdb, $btnOpenScrcpy, $btnOpenLogs))

$devCard = New-Card 18 430 214 152 12 $BgCard; $sidebar.Controls.Add($devCard)
$lblDevTitle = New-Object System.Windows.Forms.Label; $lblDevTitle.Text = "المطور"; $lblDevTitle.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold); $lblDevTitle.ForeColor = $TextMuted; $lblDevTitle.Location = New-Object System.Drawing.Point(14, 10); $lblDevTitle.Size = New-Object System.Drawing.Size(180, 14); $devCard.Controls.Add($lblDevTitle)
$lblDevName  = New-Object System.Windows.Forms.Label; $lblDevName.Text = "Odai Ali Al-Awdi"; $lblDevName.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold); $lblDevName.ForeColor = $TextMain; $lblDevName.Location = New-Object System.Drawing.Point(14, 26); $lblDevName.Size = New-Object System.Drawing.Size(186, 20); $devCard.Controls.Add($lblDevName)
$lblDevPhone = New-Object System.Windows.Forms.Label; $lblDevPhone.Text = "Mobile: 780596161"; $lblDevPhone.Font = New-Object System.Drawing.Font("Consolas", 9, [System.Drawing.FontStyle]::Bold); $lblDevPhone.ForeColor = $AccentAmber; $lblDevPhone.Location = New-Object System.Drawing.Point(14, 46); $lblDevPhone.Size = New-Object System.Drawing.Size(186, 18); $devCard.Controls.Add($lblDevPhone)
$btnWhatsApp = New-StudioBtn "WhatsApp Support" 14 72 186 30 ([System.Drawing.Color]::FromArgb(13, 148, 136)) $AccentTeal "MiddleCenter" 8; $devCard.Controls.Add($btnWhatsApp)
$btnLang = New-StudioBtn "AR / EN" 14 110 89 30 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleCenter" 8
$btnLang.Add_Click({ if ($script:UILang -eq "en") { Apply-UILanguage "ar" } else { Apply-UILanguage "en" } }); $devCard.Controls.Add($btnLang)
$btnTheme = New-StudioBtn "Light Mode" 109 110 91 30 ([System.Drawing.Color]::FromArgb(38, 38, 66)) ([System.Drawing.Color]::FromArgb(58, 58, 96)) "MiddleCenter" 8
$btnTheme.Add_Click({ Toggle-UITheme }); $devCard.Controls.Add($btnTheme)

# ==============================================================================
# RIGHT MAIN WORKSPACE
# ==============================================================================
$deviceCard = New-Card 268 18 638 58 12; $form.Controls.Add($deviceCard)
$pnlPulse = New-Object System.Windows.Forms.Panel; $pnlPulse.Location = New-Object System.Drawing.Point(16, 23); $pnlPulse.Size = New-Object System.Drawing.Size(12, 12); $pnlPulse.BackColor = $BgCard; $script:PulseColor = $AccentTeal
$pnlPulse.Add_Paint({ param($s, $e) $e.Graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias; $br = New-Object System.Drawing.SolidBrush($script:PulseColor); $e.Graphics.FillEllipse($br, 1, 1, 9, 9); $br.Dispose() }); $deviceCard.Controls.Add($pnlPulse)

$lblDeviceSelect = New-Object System.Windows.Forms.Label; $lblDeviceSelect.Text = "DEVICE (0):"; $lblDeviceSelect.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold); $lblDeviceSelect.ForeColor = $AccentTeal; $lblDeviceSelect.Location = New-Object System.Drawing.Point(34, 15); $lblDeviceSelect.Size = New-Object System.Drawing.Size(80, 28); $lblDeviceSelect.TextAlign = "MiddleLeft"; $deviceCard.Controls.Add($lblDeviceSelect)
$cmbDevices = New-Object System.Windows.Forms.ComboBox; $cmbDevices.Location = New-Object System.Drawing.Point(116, 15); $cmbDevices.Size = New-Object System.Drawing.Size(394, 28); $cmbDevices.DropDownStyle = "DropDownList"; $cmbDevices.BackColor = $BgInput; $cmbDevices.ForeColor = $TextMain; $cmbDevices.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold); [void]$cmbDevices.Items.Add("Click 'Scan' to detect connected devices..."); $cmbDevices.SelectedIndex = 0; $deviceCard.Controls.Add($cmbDevices)
$btnRefresh = New-StudioBtn "Scan Devices" 522 13 104 32 $AccentViol ([System.Drawing.Color]::FromArgb(139, 92, 246)) "MiddleCenter" 8; $deviceCard.Controls.Add($btnRefresh)

$specCard1 = New-Card 268 88 205 54 10; $specCard2 = New-Card 484 88 205 54 10; $specCard3 = New-Card 700 88 206 54 10
$form.Controls.AddRange(@($specCard1, $specCard2, $specCard3))

function New-MetricLabels($parent, $title, $defaultVal, $valColor) {
    $lt = New-Object System.Windows.Forms.Label; $lt.Text = $title; $lt.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold); $lt.ForeColor = $TextMuted; $lt.Location = New-Object System.Drawing.Point(12, 8); $lt.Size = New-Object System.Drawing.Size(180, 14); $parent.Controls.Add($lt)
    $lv = New-Object System.Windows.Forms.Label; $lv.Text = $defaultVal; $lv.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold); $lv.ForeColor = $valColor; $lv.Location = New-Object System.Drawing.Point(12, 24); $lv.Size = New-Object System.Drawing.Size(180, 22); $parent.Controls.Add($lv)
    return $lv
}
$lblMetricModel   = New-MetricLabels $specCard1 "MODEL" "Waiting..." $TextMain
$lblMetricAndroid = New-MetricLabels $specCard2 "ANDROID / SDK" "—" $AccentTeal
$lblMetricRoot    = New-MetricLabels $specCard3 "ROOT STATUS" "—" $AccentAmber

$consoleCard = New-Card 268 154 638 372 12; $form.Controls.Add($consoleCard)
$lblConsoleHeader = New-Object System.Windows.Forms.Label; $lblConsoleHeader.Text = "LIVE OPERATIONS CONSOLE  (AUTO-SAVING)"; $lblConsoleHeader.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold); $lblConsoleHeader.ForeColor = $TextMuted; $lblConsoleHeader.Location = New-Object System.Drawing.Point(16, 12); $lblConsoleHeader.Size = New-Object System.Drawing.Size(340, 18); $consoleCard.Controls.Add($lblConsoleHeader)
$lblTimer = New-Object System.Windows.Forms.Label; $lblTimer.Text = "00:00.0"; $lblTimer.Font = New-Object System.Drawing.Font("Consolas", 9.5, [System.Drawing.FontStyle]::Bold); $lblTimer.ForeColor = $AccentAmber; $lblTimer.Location = New-Object System.Drawing.Point(470, 11); $lblTimer.Size = New-Object System.Drawing.Size(96, 18); $lblTimer.TextAlign = "MiddleRight"; $consoleCard.Controls.Add($lblTimer)

$script:SpinnerAngle = 0; $script:SpinnerActive = $false
$pnlSpinner = New-Object System.Windows.Forms.Panel; $pnlSpinner.Location = New-Object System.Drawing.Point(444, 10); $pnlSpinner.Size = New-Object System.Drawing.Size(20, 20); $pnlSpinner.BackColor = $BgCard; $pnlSpinner.Visible = $false
$pnlSpinner.Add_Paint({
    param($s, $e)
    $g = $e.Graphics; $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $penBg = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(65, 250, 204, 21), 2.5); $g.DrawEllipse($penBg, 2, 2, 15, 15)
    $penArc = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 250, 204, 21), 2.5); $penArc.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $penArc.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawArc($penArc, 2, 2, 15, 15, $script:SpinnerAngle, 110); $penBg.Dispose(); $penArc.Dispose()
}); $consoleCard.Controls.Add($pnlSpinner)

$lblPercent = New-Object System.Windows.Forms.Label; $lblPercent.Text = "0%"; $lblPercent.Font = New-Object System.Drawing.Font("Consolas", 9.5, [System.Drawing.FontStyle]::Bold); $lblPercent.ForeColor = $AccentTeal; $lblPercent.Location = New-Object System.Drawing.Point(570, 11); $lblPercent.Size = New-Object System.Drawing.Size(52, 18); $lblPercent.TextAlign = "MiddleRight"; $consoleCard.Controls.Add($lblPercent)

$script:ProgressValue = 0
$pnlProgressBg = New-Object System.Windows.Forms.Panel; $pnlProgressBg.Location = New-Object System.Drawing.Point(16, 35); $pnlProgressBg.Size = New-Object System.Drawing.Size(606, 8); $pnlProgressBg.BackColor = $BgInput
$pnlProgressBg.Add_Paint({
    param($s, $e)
    if ($script:ProgressValue -gt 0) {
        $fw = [int](($s.Width * $script:ProgressValue) / 100)
        if ($fw -gt 0) { $rect = New-Object System.Drawing.Rectangle(0, 0, $fw, $s.Height); $br = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $AccentViol, $AccentTeal, [System.Drawing.Drawing2D.LinearGradientMode]::Horizontal); $e.Graphics.FillRectangle($br, $rect); $br.Dispose() }
    }
}); $consoleCard.Controls.Add($pnlProgressBg)

$txtLog = New-Object System.Windows.Forms.RichTextBox; $txtLog.Location = New-Object System.Drawing.Point(16, 52); $txtLog.Size = New-Object System.Drawing.Size(606, 304); $txtLog.BackColor = $BgConsole; $txtLog.ForeColor = $TextMain; $txtLog.Font = New-Object System.Drawing.Font("Consolas", 9.5); $txtLog.ReadOnly = $true; $txtLog.BorderStyle = "None"; $consoleCard.Controls.Add($txtLog)

$script:InlineSpinnerActive = $false; $script:InlineSpinnerAngle = 0
$pnlInlineSpinner = New-Object System.Windows.Forms.Panel; $pnlInlineSpinner.Size = New-Object System.Drawing.Size(18, 18); $pnlInlineSpinner.BackColor = $BgConsole; $pnlInlineSpinner.Visible = $false
$pnlInlineSpinner.Add_Paint({
    param($s, $e)
    $g = $e.Graphics; $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $penBg = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(65, 250, 204, 21), 2.2); $g.DrawEllipse($penBg, 2, 2, 13, 13)
    $penArc = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 250, 204, 21), 2.2); $penArc.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $penArc.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawArc($penArc, 2, 2, 13, 13, $script:InlineSpinnerAngle, 115); $penBg.Dispose(); $penArc.Dispose()
}); $consoleCard.Controls.Add($pnlInlineSpinner)

function Update-InlineSpinnerPosition {
    if (-not $script:InlineSpinnerActive) { $pnlInlineSpinner.Visible = $false; return }
    try {
        $text = $txtLog.Text; $lastLineEnd = $text.LastIndexOf("`n")
        if ($lastLineEnd -lt 0) { $lastLineEnd = $text.Length }
        else { $lineBefore = $text.Substring(0, $lastLineEnd).TrimEnd("`r"); $prevNl = $lineBefore.LastIndexOf("`n"); $lastLineEnd = if ($prevNl -ge 0) { $prevNl + $lineBefore.Substring($prevNl + 1).Length } else { $lineBefore.Length } }
        if ($lastLineEnd -lt 0) { $lastLineEnd = 0 }
        $pt = $txtLog.GetPositionFromCharIndex($lastLineEnd); $lineH = [int][Math]::Ceiling($txtLog.Font.GetHeight())
        $x = $txtLog.Left + $pt.X + 10; $y = $txtLog.Top + $pt.Y + [Math]::Max(0, [int](($lineH - $pnlInlineSpinner.Height) / 2))
        $maxX = $txtLog.Left + $txtLog.Width - $pnlInlineSpinner.Width - 6
        if ($x -gt $maxX) { $x = $maxX }
        if ($y -lt $txtLog.Top -or $y -gt ($txtLog.Top + $txtLog.Height - $pnlInlineSpinner.Height)) { $pnlInlineSpinner.Visible = $false; return }
        $pnlInlineSpinner.Location = New-Object System.Drawing.Point($x, $y); $pnlInlineSpinner.Visible = $true; $pnlInlineSpinner.BringToFront()
    } catch {}
}

$lblStatus = New-Object System.Windows.Forms.Label; $lblStatus.Text = "Status: Ready — Connect device & click Scan"; $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold); $lblStatus.ForeColor = $AccentTeal; $lblStatus.Location = New-Object System.Drawing.Point(272, 540); $lblStatus.Size = New-Object System.Drawing.Size(410, 28); $lblStatus.TextAlign = "MiddleLeft"; $form.Controls.Add($lblStatus)
$btnCopy  = New-StudioBtn "Copy Log" 700 538 98 32 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleCenter" 8
$btnClear = New-StudioBtn "Clear"    808 538 98 32 ([System.Drawing.Color]::FromArgb(30, 30, 52)) ([System.Drawing.Color]::FromArgb(46, 46, 78)) "MiddleCenter" 8
$form.Controls.AddRange(@($btnCopy, $btnClear))

function Set-Pulse($color) { $script:PulseColor = $color; $pnlPulse.Invalidate() }

# --- Global State, Auto-Save Log & Live Timer ---
$script:DeviceMap = @{}; $script:SuppressSelectionEvent = $false; $script:AbortRequested = $false
$script:ActiveProcess = $null; $script:MirrorProcess = $null
$script:OpStopwatch = New-Object System.Diagnostics.Stopwatch
$script:CurrentLogFile = Join-Path $LogsDir ("session_" + (Get-Date -Format "yyyyMMdd_HHmmss") + ".txt")

function Append-AutoLog($text) {
    try {
        $stamp = Get-Date -Format "HH:mm:ss"
        $safe = Sanitize-ConsoleOutput $text
        Add-Content -Path $script:CurrentLogFile -Value "[$stamp] $safe" -Encoding UTF8
    } catch {}
}

$uiTimer = New-Object System.Windows.Forms.Timer; $uiTimer.Interval = 100
$uiTimer.Add_Tick({
    if ($script:OpStopwatch.IsRunning) { $ts = $script:OpStopwatch.Elapsed; $lblTimer.Text = ("{0:D2}:{1:D2}.{2:D1}" -f $ts.Minutes, $ts.Seconds, [int]($ts.Milliseconds / 100)) }
    if ($script:SpinnerActive) { $script:SpinnerAngle = ($script:SpinnerAngle + 28) % 360; $pnlSpinner.Invalidate() }
    if ($script:InlineSpinnerActive) { $script:InlineSpinnerAngle = ($script:InlineSpinnerAngle + 32) % 360; Update-InlineSpinnerPosition; $pnlInlineSpinner.Invalidate() }
})

$btnForceStop.Add_Click({
    $script:AbortRequested = $true
    if ($script:ActiveProcess -ne $null) { try { if (-not $script:ActiveProcess.HasExited) { $script:ActiveProcess.Kill() } } catch {} }
    try { Stop-Process -Name "adb" -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Name "scrcpy" -Force -ErrorAction SilentlyContinue } catch {}
    Append-AutoLog "FORCE STOPPED BY USER"
    $lblStatus.Text = "Status: FORCE STOPPED BY USER!"; $lblStatus.ForeColor = $AccentRose; Set-Pulse $AccentRose
    Show-SideNotification "ODAI ARABIC TOOL" "Operation stopped by user." ([System.Windows.Forms.ToolTipIcon]::Warning)
})

function Set-OperationLock($isRunning) {
    if ($isRunning) {
        $script:AbortRequested = $false
        $btnInstall.Visible = $false; $btnRemoveAr.Visible = $false; $btnUninstall.Visible = $false; $btnReboot.Visible = $false; $btnMirror.Visible = $false
        $btnForceStop.Visible = $true; $btnRefresh.Enabled = $false; $cmbDevices.Enabled = $false; $btnCopy.Enabled = $false; $btnClear.Enabled = $false
        $script:OpStopwatch.Reset(); $script:OpStopwatch.Start(); $script:SpinnerActive = $true; $pnlSpinner.Visible = $false; $uiTimer.Start(); Set-Pulse $AccentAmber
    } else {
        $script:OpStopwatch.Stop(); $script:SpinnerActive = $false; $script:InlineSpinnerActive = $false; $pnlSpinner.Visible = $false; $pnlInlineSpinner.Visible = $false; $uiTimer.Stop()
        $btnForceStop.Visible = $false
        $btnInstall.Visible = $true; $btnRemoveAr.Visible = $true; $btnUninstall.Visible = $true; $btnReboot.Visible = $true; $btnMirror.Visible = $true
        $btnRefresh.Enabled = $true; $cmbDevices.Enabled = $true; $btnCopy.Enabled = $true; $btnClear.Enabled = $true; Set-Pulse $AccentTeal
    }
    [System.Windows.Forms.Application]::DoEvents()
}

function Run-ADB-Async($arguments, $timeoutMs = 15000) {
    if ($script:AbortRequested) { return "ABORTED" }
    $adbPath = Resolve-AdbExe

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $adbPath; $psi.Arguments = $arguments; $psi.WorkingDirectory = (Split-Path $adbPath -Parent)
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true

    $proc = New-Object System.Diagnostics.Process; $proc.StartInfo = $psi; [void]$proc.Start(); $script:ActiveProcess = $proc
    $outTask = $proc.StandardOutput.ReadToEndAsync(); $errTask = $proc.StandardError.ReadToEndAsync()

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while (-not $proc.HasExited) {
        [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 20
        if ($script:AbortRequested) { try { $proc.Kill() } catch {}; $script:ActiveProcess = $null; return "ABORTED" }
        if ($sw.ElapsedMilliseconds -gt $timeoutMs) { try { $proc.Kill() } catch {}; $script:ActiveProcess = $null; return "TIMEOUT" }
    }
    [System.Windows.Forms.Application]::DoEvents()
    $out = $outTask.GetAwaiter().GetResult(); $err = $errTask.GetAwaiter().GetResult()
    $proc.Dispose(); $script:ActiveProcess = $null
    $cleanedLines = (($out + "`r`n" + $err) -split "`r?`n") | Where-Object {
        $_ -notmatch "adb server version \(\d+\) doesn't match this client \(\d+\)" -and
        $_ -notmatch "^\* daemon (not running|starting now|started successfully)" -and
        $_ -notmatch "^error: protocol fault"
    }
    return (($cleanedLines -join "`n").Trim())
}

function Sleep-UI($ms) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) { if ($script:AbortRequested) { return }; [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 25 }
}

function Set-Progress($val) {
    if ($val -gt 100) { $val = 100 }; if ($val -lt 0) { $val = 0 }
    $script:ProgressValue = $val; $lblPercent.Text = "$val%"; $pnlProgressBg.Invalidate(); [System.Windows.Forms.Application]::DoEvents()
}

function Localize-LogMessage([string]$msg) {
    if ($script:UILang -ne "ar" -or [string]::IsNullOrWhiteSpace($msg)) { return $msg }
    $map = [ordered]@{
        "=== DEVICE SPECIFICATION REPORT ===" = "=== تقرير مواصفات الجهاز ==="
        "=== [01] SMART ARABIC LOCALIZATION ===" = "=== [01] التعريب الذكي ==="
        "=== [02] REMOVE ARABIC & CLEANUP BY VERSION ===" = "=== [02] حذف التعريب والتنظيف حسب الإصدار ==="
        "=== [03] UNINSTALLING APPLICATIONS ===" = "=== [03] حذف التطبيقات ==="
        "=== [04] REBOOT DEVICE ===" = "=== [04] إعادة تشغيل الجهاز ==="
        "=== [05] SCREEN MIRRORING ===" = "=== [05] عرض الشاشة ==="
        "Connection" = "الاتصال"; "Read Info" = "قراءة المعلومات"; "Manufacturer" = "الشركة المصنعة"; "Model" = "الطراز"
        "Code Name" = "الاسم الرمزي"; "Android Version" = "إصدار أندرويد"; "Baseband" = "النطاق الأساسي"; "Bootloader" = "محمل الإقلاع"
        "Software" = "النظام"; "Security Patch" = "التحديث الأمني"; "Board" = "اللوحة"; "Hardware" = "المعالج/العتاد"
        "CPU Arch" = "معمارية المعالج"; "Warranty Void" = "حالة الضمان"; "Sec CTRL" = "حماية الأمان"; "SELinux" = "وضع SELinux"
        "Root Status" = "حالة الروت"; "SIM Operator" = "المشغل"; "SIM Status" = "الة الشريحة"; "USB Config" = "وضع USB"
        "Service Provider" = "مزود الخدمة"; "Not Rooted" = "غير مروّت"; "Rooted" = "مروّت"; "Connected" = "متصل"; "Ready" = "جاهز"
        "Target Serial" = "الرقم التسلسلي"; "Detected OS" = "النظام المكتشف"; "Mode Selected:" = "الوضع المحدد:"
        "Reboot confirmed. Rebooting in 3 seconds..." = "تم تأكيد إعادة التشغيل. جاري إعادة التشغيل خلال 3 ثوانٍ..."
        "Rebooting in 3..." = "إعادة التشغيل خلال 3..."; "Rebooting in 2..." = "إعادة التشغيل خلال 2..."; "Rebooting in 1..." = "إعادة التشغيل خلال 1..."
        "Reboot command sent!" = "تم إرسال أمر إعادة التشغيل!"; "App cleanup completed!" = "اكتمل حذف التطبيقات!"
    }
    $out = $msg
    foreach ($k in $map.Keys) { if ($out -match [regex]::Escape($k)) { $out = $out -replace [regex]::Escape($k), $map[$k] } }
    $rlm = [char]0x200F
    if ($out -match "^=== ") { $out = "$rlm$out" }
    return $out
}

function Write-Log($msg, $color = "White", $animate = $true) {
    $msg = Sanitize-ConsoleOutput (Localize-LogMessage $msg)
    $txtLog.SelectionStart = $txtLog.TextLength; $txtLog.SelectionLength = 0
    $effColor = $color
    if ($script:UITheme -eq "light") {
        switch ($color.ToLower()) {
            "white" { $effColor = "#0F172A" }; "gray" { $effColor = "#334155" }; "silver" { $effColor = "#334155" }
            "gold" { $effColor = "DarkGoldenrod" }; "turquoise" { $effColor = "Teal" }; "aqua" { $effColor = "Teal" }
            "cyan" { $effColor = "DarkCyan" }; "lime" { $effColor = "ForestGreen" }; "lightgreen" { $effColor = "ForestGreen" }
        }
    }
    $txtLog.SelectionAlignment = if ($script:UILang -eq "ar") { [System.Windows.Forms.HorizontalAlignment]::Right } else { [System.Windows.Forms.HorizontalAlignment]::Left }
    $txtLog.SelectionColor = if ($effColor.StartsWith("#")) { [System.Drawing.ColorTranslator]::FromHtml($effColor) } else { [System.Drawing.Color]::FromName($effColor) }

    if ($animate -and -not [string]::IsNullOrWhiteSpace($msg) -and -not $script:AbortRequested) {
        for ($i = 0; $i -lt $msg.Length; $i += 3) {
            if ($script:AbortRequested) { break }
            $txtLog.AppendText($msg.Substring($i, [Math]::Min(3, $msg.Length - $i))); $txtLog.ScrollToCaret(); [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 6
        }
        $txtLog.AppendText("`r`n")
    } else { $txtLog.AppendText("$msg`r`n") }
    if (-not [string]::IsNullOrWhiteSpace($msg)) { Append-AutoLog $msg }
    $txtLog.ScrollToCaret()
    if ($script:SpinnerActive -and ($msg -match "\.\.\.$" -or $msg -match "^\s*\[\+\]")) { $script:InlineSpinnerActive = $true; Update-InlineSpinnerPosition }
    [System.Windows.Forms.Application]::DoEvents()
}

function Write-InfoLine($label, $value, $valColor = "Turquoise", $extra = "") {
    if ([string]::IsNullOrWhiteSpace($value)) { $value = "Unknown" }
    $value = Sanitize-ConsoleOutput $value
    $paddedLabel = $label.PadRight(18)
    $txtLog.SelectionStart = $txtLog.TextLength; $txtLog.SelectionLength = 0; $txtLog.SelectionColor = $TextMuted; $txtLog.AppendText("  $paddedLabel : ")
    $txtLog.SelectionStart = $txtLog.TextLength; $txtLog.SelectionLength = 0; $txtLog.SelectionColor = [System.Drawing.Color]::FromName($valColor); $txtLog.AppendText($value)
    if (-not [string]::IsNullOrWhiteSpace($extra)) { $txtLog.SelectionStart = $txtLog.TextLength; $txtLog.SelectionLength = 0; $txtLog.SelectionColor = $AccentTeal; $txtLog.AppendText(" $extra") }
    $txtLog.AppendText("`r`n"); Append-AutoLog ("{0} : {1} {2}" -f $paddedLabel.Trim(), $value, $extra).Trim(); $txtLog.ScrollToCaret()
}

function Read-SelectedDeviceInfo {
    $txtLog.Clear(); if ($cmbDevices.SelectedIndex -lt 0) { return }
    $selectedText = $cmbDevices.SelectedItem.ToString()
    if (-not $script:DeviceMap.ContainsKey($selectedText)) {
        Set-Progress 0; $lblMetricModel.Text = "No Device"; $lblMetricAndroid.Text = "—"; $lblMetricRoot.Text = "—"
        Write-Log "  [X] No phone connected. Connect USB and click Scan Devices." "Red" $false
        $lblStatus.Text = "Status: No Device Connected"; $lblStatus.ForeColor = $AccentRose; Set-Pulse $AccentRose; return
    }
    $info = $script:DeviceMap[$selectedText]; $serial = $info.Serial
    if ($info.State -ne "device") {
        Set-Progress 0; $lblMetricModel.Text = $info.State; $lblMetricAndroid.Text = "—"; $lblMetricRoot.Text = "—"
        Write-Log "  [!] Device ($serial) state: $($info.State)." "Orange" $false; return
    }

    Set-Progress 25
    $cmd = "getprop ro.product.brand; echo '===SEP==='; getprop ro.product.model; echo '===SEP==='; getprop ro.product.marketname; echo '===SEP==='; getprop ro.vendor.product.marketname; echo '===SEP==='; getprop ro.product.device; echo '===SEP==='; getprop ro.build.version.release; echo '===SEP==='; getprop ro.build.version.sdk; echo '===SEP==='; getprop gsm.version.baseband; echo '===SEP==='; getprop ro.bootloader; echo '===SEP==='; getprop ro.build.display.id; echo '===SEP==='; getprop ro.build.version.security_patch; echo '===SEP==='; getprop ro.product.board; echo '===SEP==='; getprop ro.hardware; echo '===SEP==='; getprop ro.product.cpu.abi; echo '===SEP==='; getprop ro.boot.warranty_bit; echo '===SEP==='; getprop ro.warranty_bit; echo '===SEP==='; getprop ro.boot.kg.state; echo '===SEP==='; getprop ro.boot.sec_ctrl; echo '===SEP==='; getenforce; echo '===SEP==='; getprop gsm.sim.operator.alpha; echo '===SEP==='; getprop gsm.sim.state; echo '===SEP==='; getprop sys.usb.config; echo '===SEP==='; getprop ril.sales_code; echo '===SEP==='; getprop mdc.omc.config; echo '===SEP==='; getprop ro.csc.sales_code; echo '===SEP==='; which su; echo '===SEP==='; getprop ril.gsm.imei; echo '===SEP==='; service call iphonesubinfo 1"
    $rawAll = Run-ADB-Async "-s $serial shell `"$cmd`"" 8000
    if ($rawAll -eq "TIMEOUT" -or $rawAll -eq "ABORTED") { Set-Progress 0; return }

    Set-Progress 75; $p = $rawAll -split "===SEP==="
    function Val($idx) { if ($idx -lt $p.Count) { return $p[$idx].Trim() }; return "" }

    $brand = (Val 0).ToUpper(); $model = Val 1; $marketName = Val 2
    if ([string]::IsNullOrWhiteSpace($marketName)) { $marketName = Val 3 }; if ([string]::IsNullOrWhiteSpace($marketName)) { $marketName = Val 4 }
    $ver = Val 5; $sdk = Val 6; $baseband = Val 7; if ($baseband -match ",") { $baseband = ($baseband -split ",")[0] }
    $bootloader = Val 8; $software = Val 9; $secPatch = Val 10; $board = (Val 11).ToUpper(); $hardware = Val 12; $cpuArch = Val 13
    $knox = Val 14; if ([string]::IsNullOrWhiteSpace($knox)) { $knox = Val 15 }; $kgState = Val 16; $secCtrl = Val 17; if ([string]::IsNullOrWhiteSpace($secCtrl)) { $secCtrl = "0x0" }
    $selinux = Val 18; $simOp = Val 19; $simState = Val 20; $usbCfg = Val 21
    $csc = Val 23; if ([string]::IsNullOrWhiteSpace($csc)) { $csc = Val 22 }; if ([string]::IsNullOrWhiteSpace($csc)) { $csc = Val 24 }
    $suCheck = Val 25; $isRooted = $false
    if (-not [string]::IsNullOrWhiteSpace($suCheck) -and ($suCheck -notmatch "(?i)(not found|permission denied|no such file|error|===SEP===)")) {
        if ((Run-ADB-Async "-s $serial shell `"su -c 'id -u' 2>/dev/null`"" 3000).Trim() -eq "0") { $isRooted = $true }
    }
    $rootTxt = if ($isRooted) { "Rooted" } else { "Not Rooted" }

    $lblMetricModel.Text = if ([string]::IsNullOrWhiteSpace($model)) { "Unknown" } else { $model }
    $lblMetricAndroid.Text = "Android $ver  (SDK $sdk)"; $lblMetricRoot.Text = $rootTxt; $lblMetricRoot.ForeColor = if ($isRooted) { $AccentTeal } else { $AccentAmber }

    Set-Progress 100; $txtLog.Clear()
    Write-Log "  === DEVICE SPECIFICATION REPORT ===" "MediumPurple" $false
    Write-InfoLine "Connection" "Connected [$serial]" "Turquoise"
    Write-InfoLine "Manufacturer" $brand "White"; Write-InfoLine "Model" $model "White"; Write-InfoLine "Code Name" $marketName "White"
    Write-InfoLine "Android Version" $ver "White"; Write-InfoLine "Baseband" $baseband "White"; Write-InfoLine "Bootloader" $bootloader "White"
    Write-InfoLine "Software" $software "White" "[sdk:$sdk]"; Write-InfoLine "Security Patch" $secPatch "White"; Write-InfoLine "Board" $board "White"
    Write-InfoLine "Hardware" $hardware "White"; Write-InfoLine "CPU Arch" $cpuArch "White"; Write-InfoLine "SELinux" $selinux "White"
    Write-InfoLine "Root Status" $rootTxt $(if ($isRooted) { "Turquoise" } else { "Gold" }); Write-InfoLine "SIM Operator" $simOp "White"; Write-InfoLine "Service Provider" $csc "White"

    $lblStatus.Text = if ($script:UILang -eq "ar") { "الحالة: نشط -> $model (أندرويد $ver)" } else { "Status: Active -> $model (Android $ver)" }
    $lblStatus.ForeColor = $AccentTeal; Set-Pulse $AccentTeal
}

function Refresh-DeviceList {
    $txtLog.Clear(); Set-Progress 15
    if (-not (Test-Path (Resolve-AdbExe))) { Set-Progress 0; Write-Log "  [Error] Localization engine is missing." "Red" $false; return }
    $script:SuppressSelectionEvent = $true
    $prevSerial = if ($cmbDevices.SelectedIndex -ge 0 -and $script:DeviceMap.ContainsKey($cmbDevices.SelectedItem.ToString())) { $script:DeviceMap[$cmbDevices.SelectedItem.ToString()].Serial } else { $null }
    $cmbDevices.Items.Clear(); $script:DeviceMap.Clear()
    $null = Run-ADB-Async "kill-server" 4000; Start-Sleep -Milliseconds 350; $null = Run-ADB-Async "start-server" 6000
    $rawDevices = Run-ADB-Async "devices" 6000
    $lines = $rawDevices -split "`r?`n" | Where-Object { $t = $_.Trim(); $t -match '^[A-Za-z0-9._:-]+\s+(device|offline|unauthorized)$' -and $t -notmatch '^adb(\s|$)' }

    $count = 0; $restoreIndex = 0
    foreach ($line in $lines) {
        $parts = $line.Trim() -split "\s+"
        if ($parts.Count -ge 2) {
            $serial = $parts[0]; $state = $parts[1]
            if ($state -eq "device") {
                $model = (Run-ADB-Async "-s $serial shell getprop ro.product.model" 4000).Trim()
                if ([string]::IsNullOrWhiteSpace($model)) { $model = "Android Device" }
                $display = "$model  [$serial]  -  Ready"
            } elseif ($state -eq "unauthorized") { $display = "Unauthorized  [$serial]  -  Allow on Phone" }
            else { $display = "Offline  [$serial]" }
            $script:DeviceMap[$display] = @{ Serial = $serial; State = $state }
            $idx = $cmbDevices.Items.Add($display)
            if ($prevSerial -and $serial -eq $prevSerial) { $restoreIndex = $idx }
            $count++
        }
    }
    $lblDeviceSelect.Text = "DEVICE ($count):"
    if ($count -eq 0) {
        [void]$cmbDevices.Items.Add("No devices connected"); $cmbDevices.SelectedIndex = 0; Set-Progress 0
        $lblMetricModel.Text = "No Device"; $lblMetricAndroid.Text = "—"; $lblMetricRoot.Text = "—"
        Write-Log "  [X] No phone connected. Connect USB and click Scan Devices." "Red" $false; $script:SuppressSelectionEvent = $false
    } else { $cmbDevices.SelectedIndex = $restoreIndex; $script:SuppressSelectionEvent = $false; Read-SelectedDeviceInfo }
}

function Get-SelectedTarget {
    if ($cmbDevices.SelectedIndex -lt 0) { return $null }
    $selectedText = $cmbDevices.SelectedItem.ToString()
    if (-not $script:DeviceMap.ContainsKey($selectedText)) { Write-Log "  [X] No phone connected." "Red" $false; return $null }
    $info = $script:DeviceMap[$selectedText]
    if ($info.State -ne "device") { Write-Log "  [!] Selected device is not ready." "Orange" $false; return $null }
    return $info.Serial
}

function Tap-PhoneNode($serial, $patternList) {
    if ($script:AbortRequested) { return $false }
    $null = Run-ADB-Async "-s $serial shell uiautomator dump /data/local/tmp/ui.xml" 5000
    $xml = Run-ADB-Async "-s $serial shell cat /data/local/tmp/ui.xml" 4000
    if ([string]::IsNullOrWhiteSpace($xml) -or $xml -eq "TIMEOUT" -or $xml -eq "ABORTED") { return $false }
    foreach ($pat in $patternList) {
        if ($xml -match ('text="[^"]*' + $pat + '[^"]*"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"') -or $xml -match ('content-desc="[^"]*' + $pat + '[^"]*"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"')) {
            $x = [int](([int]$matches[1] + [int]$matches[3]) / 2); $y = [int](([int]$matches[2] + [int]$matches[4]) / 2)
            $null = Run-ADB-Async "-s $serial shell input tap $x $y" 3000; return $true
        }
    }
    return $false
}

function Remove-HelperApps($serial) {
    if ($script:AbortRequested) { return }
    Write-Log "" "White" $false; Write-Log "  [-] Cleaning up temporary system helpers..." "Gold"
    foreach ($pkg in @("com.abood.arabic.manager", "me.weishu.kernelsu", "df.root")) {
        if ($script:AbortRequested) { return }
        $res = Run-ADB-Async "-s $serial shell pm uninstall --user 0 $pkg" 10000
        if ($res -match "Success") { Write-Log "      [OK] Helper removed." "Turquoise" }
    }
}

function Install-And-Activate-Root($serial) {
    if ($script:AbortRequested) { return $false }
    if ((Run-ADB-Async "-s $serial shell `"su -c id`"" 4000) -match "uid=0") { Write-Log "  [OK] Privilege engine active." "Turquoise"; return $true }
    foreach ($f in @("1.apk", "3.apk")) {
        $p = Resolve-ToolFile $f
        if (Test-Path $p) { $null = Run-ADB-Async "-s $serial install -r -g `"$p`"" 40000 }
    }
    $null = Run-ADB-Async "-s $serial shell monkey -p df.root -c android.intent.category.LAUNCHER 1" 6000
    Sleep-UI 2000
    $null = Tap-PhoneNode $serial @("SELECT", "Select"); Sleep-UI 800
    $null = Tap-PhoneNode $serial @("KERNELSU", "KernelSU", "KSU"); Sleep-UI 800
    if (-not (Tap-PhoneNode $serial @("LANCH ROOT", "LAUNCH ROOT", "LAUNCH", "START"))) {
        if ((Run-ADB-Async "-s $serial shell wm size" 3000) -match "(\d+)x(\d+)") {
            $null = Run-ADB-Async "-s $serial shell input tap $([int]([int]$matches[1]/2)) $([int]([int]$matches[2]*0.58))" 3000
        }
    }
    for ($i = 1; $i -le 6; $i++) {
        if ($script:AbortRequested) { return $false }
        if ((Run-ADB-Async "-s $serial shell `"su -c id`"" 4000) -match "uid=0") { Write-Log "  [OK] Privilege verified." "Turquoise"; return $true }
        $null = Tap-PhoneNode $serial @("Grant", "Allow", "Confirm", "Continue"); Sleep-UI 1800
    }
    Write-Log "  [X] Privilege verification failed." "Red"; return $false
}

function Set-ArabicLocale($serial) {
    if ($script:AbortRequested) { return }
    Write-Log "  [+] Applying Arabic primary language..." "Gold"
    $existing = (Run-ADB-Async "-s $serial shell settings get system system_locales" 3000).Trim()
    $fallbackEn = if ($existing -match "en-[A-Za-z]{2}") { $Matches[0] } else { "en-US" }
    foreach ($locList in @("ar-YE,$fallbackEn", "ar-SA,$fallbackEn", "ar,$fallbackEn")) {
        $null = Run-ADB-Async "-s $serial shell settings put system system_locales $locList" 4000
        $null = Run-ADB-Async "-s $serial shell cmd locale set-locales $locList" 4000
    }
    $null = Run-ADB-Async "-s $serial shell am broadcast -a android.intent.action.LOCALE_CHANGED" 4000
}

function Get-DeviceLocaleSnapshot($serial) {
    $sysLocales = (Run-ADB-Async "-s $serial shell settings get system system_locales" 3500).Trim()
    $persistLoc = (Run-ADB-Async "-s $serial shell getprop persist.sys.locale" 3500).Trim()
    $primary = (@($sysLocales, $persistLoc) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and $_ -ne "null" } | Select-Object -First 1)
    return @{ IsArabic = (($primary -match "(?i)^(ar|ar-)") -or ($sysLocales -match "(?i)^ar")); Primary = $primary }
}

function Assert-ArabicLocaleEnforced($serial) {
    if ($script:AbortRequested) { return $false }
    Set-ArabicLocale $serial
    $snap = Get-DeviceLocaleSnapshot $serial
    if ($snap.IsArabic) { Write-Log "  [OK] Arabic language verified." "Turquoise"; return $true }
    $null = Run-ADB-Async "-s $serial shell am start -a android.settings.LOCALE_SETTINGS" 4000
    $retry = [System.Windows.Forms.MessageBox]::Show("Please confirm Arabic as primary language on the phone, then click Retry.", "ODAI ARABIC TOOL", [System.Windows.Forms.MessageBoxButtons]::RetryCancel, [System.Windows.Forms.MessageBoxIcon]::Warning)
    return ($retry -eq [System.Windows.Forms.DialogResult]::Retry)
}

function Install-KeyboardApk($serial) {
    if ($script:AbortRequested) { return }
    $kbApk = Resolve-ToolFile "my2.apk"
    if (Test-Path $kbApk) {
        Write-Log "  [+] Installing Arabic keyboard..." "Gold"
        if ((Run-ADB-Async "-s $serial install -r -g `"$kbApk`"" 45000) -match "Success") { Write-Log "      [OK] Keyboard ready." "Turquoise" }
    }
}

function Test-OperationSupport($serial, $verMajor, $sdkNum, $operationName) {
    $is12to14 = (($verMajor -ge 12 -and $verMajor -le 14) -or ($sdkNum -ge 31 -and $sdkNum -le 34))
    $is15 = (($verMajor -eq 15) -or ($sdkNum -eq 35))
    $is16to17 = (($verMajor -ge 16 -and $verMajor -le 17) -or ($sdkNum -ge 36 -and $sdkNum -le 37))
    if ($is12to14 -or $is15 -or $is16to17) { return @{ Supported = $true } }
    return @{ Supported = $false; Reason = "Unsupported OS version." }
}

# ==============================================================================
# [01] DIRECT ARABIC
# ==============================================================================
$btnInstall.Add_Click({
    Set-OperationLock $true; $txtLog.Clear(); Set-Progress 5
    $serial = Get-SelectedTarget
    if (-not $serial) { Set-Progress 0; Set-OperationLock $false; return }

    $rawVer = (Run-ADB-Async "-s $serial shell getprop ro.build.version.release" 4000).Trim()
    $rawSdk = (Run-ADB-Async "-s $serial shell getprop ro.build.version.sdk" 4000).Trim()
    $verMajor = if ($rawVer -match "^(\d+)") { [int]$matches[1] } else { 0 }
    $sdkNum   = if ($rawSdk -match "^(\d+)") { [int]$matches[1] } else { 0 }

    Write-Log "  === [01] SMART ARABIC LOCALIZATION ===" "MediumPurple"
    Write-Log "  Detected OS : Android $rawVer (SDK $rawSdk)" "Turquoise"

    $sup = Test-OperationSupport $serial $verMajor $sdkNum "Direct Arabic"
    if (-not $sup.Supported) { Write-Log "  [X] $($sup.Reason)" "Red"; Set-Progress 0; Set-OperationLock $false; return }

    # --- PATH A: Android 12 - 14 (UNCHANGED FLOW) ---
    if (($verMajor -ge 12 -and $verMajor -le 14) -or ($sdkNum -ge 31 -and $sdkNum -le 34)) {
        Write-Log "  [*] Mode Selected: Android 12-14" "Gold"; Set-Progress 25
        $apk1214 = Resolve-ToolFile "12-14.apk"
        if (-not (Test-Path $apk1214)) { Write-Log "  [X] Localization package missing." "Red"; Set-Progress 0; Set-OperationLock $false; return }
        if (-not (Assert-ArabicLocaleEnforced $serial)) { Set-Progress 0; Set-OperationLock $false; return }
        Set-Progress 55; Write-Log "  [+] Installing localization package..." "Gold"
        $res = Run-ADB-Async "-s $serial install -r -g `"$apk1214`"" 60000
        if ($script:AbortRequested) { Set-OperationLock $false; return }
        if ($res -match "Success") {
            Set-Progress 80; Write-Log "      [OK] Localization package applied." "Turquoise"
            Install-KeyboardApk $serial; Set-Progress 90; Set-ArabicLocale $serial; Set-Progress 100
            Write-Log "  [OK] Android $rawVer localization completed." "MediumPurple"
            $lblStatus.Text = "Status: Completed (Android $rawVer)"; $lblStatus.ForeColor = $AccentTeal
            Show-SideNotification "ODAI ARABIC TOOL" "Arabic localization completed for Android $rawVer." ([System.Windows.Forms.ToolTipIcon]::Info)
            if ([System.Windows.Forms.MessageBox]::Show("Reboot device now?", "Confirm Reboot", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question) -eq [System.Windows.Forms.DialogResult]::Yes) {
                for ($sec = 3; $sec -ge 1; $sec--) { if ($script:AbortRequested) { Set-OperationLock $false; return }; Write-Log "      Rebooting in $sec..." "Gold" $false; Sleep-UI 1000 }
                $null = Run-ADB-Async "-s $serial reboot" 5000
            }
        } else { Write-Log "  [X] Localization failed." "Red"; Set-Progress 0 }
        Set-OperationLock $false; return
    }

    # --- PATH B: Android 15 (UPDATED MULTI-STAGE + HIDDEN COMMANDS/APKS) ---
    if (($verMajor -eq 15) -or ($sdkNum -eq 35)) {
        Write-Log "  [*] Mode Selected: Android 15 (Dynamic Multi-Stage)" "Gold"; Set-Progress 15
        $android15Packages = @(
            @{ File = "android_1.0.0.apk";         Package = "cdma.yemen.tool.android" },
            @{ File = "settings_1.0.0.apk";        Package = "cdma.yemen.tool.settings" },
            @{ File = "systemui_1.0.0.apk";        Package = "cdma.yemen.tool.systemui" },
            @{ File = "ABU TORAB _ ARBIC _15.apk"; Package = "com.samsung.High_contrast_theme" }
        )
        foreach ($item in $android15Packages) {
            if (-not (Test-Path (Resolve-ToolFile $item.File))) {
                Write-Log "  [X] Required localization assets are missing." "Red"; Set-Progress 0; Set-OperationLock $false; return
            }
        }

        Write-Log "  [PREPARATION] Preparing theme service..." "Gold"
        $null = Run-ADB-Async "-s $serial shell cmd package install-existing --user 0 com.samsung.android.themestore" 10000
        $null = Run-ADB-Async "-s $serial shell am force-stop com.samsung.android.themestore" 5000
        $null = Run-ADB-Async "-s $serial shell am force-stop com.samsung.android.themecenter" 5000
        $null = Run-ADB-Async "-s $serial shell pm enable com.samsung.android.themestore" 5000
        $null = Run-ADB-Async "-s $serial shell pm enable com.samsung.android.themecenter" 5000

        $runStage = {
            param($label)
            Write-Log "  [+] $label" "Gold"
            $donePkgs = @()
            foreach ($item in $android15Packages) {
                if ($script:AbortRequested) { return $false }
                $localApk = Resolve-ToolFile $item.File
                if ((Run-ADB-Async "-s $serial install -r `"$localApk`"" 60000) -match "(?i)Success") { $donePkgs += $item.Package }
                else {
                    foreach ($p in $donePkgs) { $null = Run-ADB-Async "-s $serial shell pm uninstall --user 0 $p" 12000 }
                    return $false
                }
            }
            Write-Log "      [OK] Stage verified." "Turquoise" $false; return $true
        }

        $openThemes = {
            $null = Run-ADB-Async "-s $serial shell am start --user 0 -n com.samsung.android.themestore/.activity.MainActivity" 6000
            $null = Run-ADB-Async "-s $serial shell am start --user 0 -n com.samsung.android.themestore/.ui.main.MainActivity" 6000
        }
        $openMyStuff = {
            $null = Run-ADB-Async "-s $serial shell am start --user 0 -n com.samsung.android.themestore/.activity.ActivityMyDeviceMain" 6000
            $null = Run-ADB-Async "-s $serial shell am start --user 0 -n com.samsung.android.themestore/.ui.myStuff.main.ActivityMyDeviceMain" 6000
        }

        Set-Progress 25; if (-not (& $runStage "Stage 1/3 synchronization...")) { Write-Log "  [X] Synchronization failed." "Red"; Set-Progress 0; Set-OperationLock $false; return }
        Set-Progress 40; Write-Log "  [*] Opening theme interface..." "Gold"; & $openThemes; Sleep-UI 5000
        if ($script:AbortRequested) { Set-OperationLock $false; return }

        Set-Progress 55; if (-not (& $runStage "Stage 2/3 synchronization...")) { Write-Log "  [X] Synchronization failed." "Red"; Set-Progress 0; Set-OperationLock $false; return }
        $null = Run-ADB-Async "-s $serial shell input keyevent 3" 4000; Sleep-UI 3000
        if ($script:AbortRequested) { Set-OperationLock $false; return }

        Set-Progress 70; if (-not (& $runStage "Stage 3/3 synchronization...")) { Write-Log "  [X] Synchronization failed." "Red"; Set-Progress 0; Set-OperationLock $false; return }
        & $openThemes; Sleep-UI 4000; & $openMyStuff

        Set-Progress 82; Write-Log "  [*] Sending phone alert & waiting for manual theme trial..." "Gold"
        $null = Run-ADB-Async "-s $serial shell cmd notification post -S bigtext -t `"ODAI ARABIC TOOL PRO`" odai_theme `"Open My Stuff, select the theme manually, tap Try, and wait until it finishes.`"" 6000
        Show-SideNotification "ODAI ARABIC TOOL" "Complete the theme trial on the phone, then press OK." ([System.Windows.Forms.ToolTipIcon]::Info) 8000

        [void][System.Windows.Forms.MessageBox]::Show("Manual Step Required:`n1. Open My Stuff on your phone.`n2. Select the theme and tap Try.`n3. Wait until finished, then press OK.", "ODAI ARABIC TOOL - Android 15", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)

        Set-Progress 90; Write-Log "  [-] Cleaning temporary localization layers..." "Gold"
        foreach ($item in $android15Packages) { if ($script:AbortRequested) { Set-OperationLock $false; return }; $null = Run-ADB-Async "-s $serial shell pm uninstall --user 0 $($item.Package)" 12000 }

        Set-Progress 96; Write-Log "  [-] Finalizing store cleanup (keeping wallpapers safe)..." "Gold"
        $null = Run-ADB-Async "-s $serial shell am force-stop com.samsung.android.themestore" 5000
        $null = Run-ADB-Async "-s $serial shell pm uninstall --user 0 com.samsung.android.themestore" 12000
        $null = Run-ADB-Async "-s $serial shell am force-stop com.samsung.android.themecenter" 5000

        Set-Progress 100; Write-Log "  [DONE] Android 15 localization completed." "Turquoise"
        $lblStatus.Text = "Status: Android 15 completed"; $lblStatus.ForeColor = $AccentTeal
        Show-SideNotification "ODAI ARABIC TOOL" "Android 15 localization completed successfully." ([System.Windows.Forms.ToolTipIcon]::Info)
        Set-OperationLock $false; return
    }

    # --- PATH C: Android 16 & 17 (UNCHANGED FLOW) ---
    Write-Log "  [*] Mode Selected: Android $rawVer" "Gold"; Set-Progress 15
    if (-not (Install-And-Activate-Root $serial)) { Set-Progress 0; Set-OperationLock $false; return }
    Set-Progress 30; if (-not (Assert-ArabicLocaleEnforced $serial)) { Set-Progress 0; Set-OperationLock $false; return }
    $apk2 = Resolve-ToolFile "2.apk"
    if (-not (Test-Path $apk2)) { Write-Log "  [X] Localization assets missing." "Red"; Set-Progress 0; Set-OperationLock $false; return }

    $tempDir = Join-Path $env:TEMP ("odai_ar_direct_" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($apk2)
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -like "assets/*" -and -not $entry.FullName.EndsWith("/")) {
                $destFile = Join-Path $tempDir ($entry.FullName -replace "/", "\")
                $destFolder = Split-Path $destFile -Parent
                if (-not (Test-Path $destFolder)) { New-Item -ItemType Directory -Path $destFolder -Force | Out-Null }
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $destFile, $true)
            }
        }
        $zip.Dispose()
        Set-Progress 60; Write-Log "  [+] Pushing localization assets..." "Gold"
        $null = Run-ADB-Async "-s $serial shell `"rm -rf /data/local/tmp/abood && mkdir -p /data/local/tmp/abood`"" 5000
        $localAssets = Join-Path $tempDir "assets"
        if (Test-Path $localAssets) { $null = Run-ADB-Async "-s $serial push `"$localAssets\.`" /data/local/tmp/abood/" 20000 }

        Set-Progress 75; Write-Log "  [+] Injecting system overlay..." "Gold"
        $injectScript = @'
MODDIR=/data/adb/modules/abood_arabic
rm -rf $MODDIR
mkdir -p $MODDIR/system/product/overlay
if [ -f /data/local/tmp/abood/system/product/overlay/ABOOD_Arabic_Framework.apk ]; then
    cp -f /data/local/tmp/abood/system/product/overlay/ABOOD_Arabic_Framework.apk $MODDIR/system/product/overlay/ABOOD_Arabic_Framework.apk
    chmod 644 $MODDIR/system/product/overlay/ABOOD_Arabic_Framework.apk
    chcon u:object_r:system_file:s0 $MODDIR/system/product/overlay/ABOOD_Arabic_Framework.apk 2>/dev/null
    pm install -r -g $MODDIR/system/product/overlay/ABOOD_Arabic_Framework.apk >/dev/null 2>&1
fi
if [ -f /data/local/tmp/abood/themepark/abood_frro.bin ]; then
    mkdir -p /data/resource-cache /data/overlays/themepark
    cp -f /data/local/tmp/abood/themepark/abood_frro.bin /data/resource-cache/abood_frro.frro
    cp -f /data/local/tmp/abood/themepark/abood_frro.bin /data/overlays/themepark/abood_frro.bin
    chown system:system /data/resource-cache/abood_frro.frro
    chmod 644 /data/resource-cache/abood_frro.frro
fi
cat << 'EOF' > $MODDIR/module.prop
id=abood_arabic
name=ODAI Arabic System Overlay
version=v1.0
versionCode=1
author=Odai Ali Al-Awdi
description=App-Free Arabic Localization Module
EOF
for ov in $(cmd overlay list 2>/dev/null | grep -iE "abood|frro|arabic" | sed 's/\[.\] //g' | tr -d ' '); do
    cmd overlay enable --user 0 "$ov" >/dev/null 2>&1
    cmd overlay set-priority "$ov" highest >/dev/null 2>&1
done
settings put system system_locales ar-YE
setprop persist.sys.locale ar-YE
am broadcast -a android.intent.action.LOCALE_CHANGED >/dev/null 2>&1
rm -rf /data/local/tmp/abood
'@
        $shFile = Join-Path $tempDir "run_arabic.sh"
        [System.IO.File]::WriteAllText($shFile, ($injectScript -replace "`r`n", "`n"), [System.Text.Encoding]::ASCII)
        $null = Run-ADB-Async "-s $serial push `"$shFile`" /data/local/tmp/run_arabic.sh" 6000
        $null = Run-ADB-Async "-s $serial shell `"su -c 'chmod 755 /data/local/tmp/run_arabic.sh && sh /data/local/tmp/run_arabic.sh && rm -f /data/local/tmp/run_arabic.sh'`"" 20000
    } finally { Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue }

    Set-Progress 85; Install-KeyboardApk $serial; Set-Progress 92; Remove-HelperApps $serial; Set-Progress 100
    Write-Log "  [OK] Android $rawVer localization completed." "MediumPurple"
    $lblStatus.Text = "Status: Completed (Android $rawVer)"; $lblStatus.ForeColor = $AccentTeal
    Show-SideNotification "ODAI ARABIC TOOL" "Arabic localization completed for Android $rawVer." ([System.Windows.Forms.ToolTipIcon]::Info)
    if ([System.Windows.Forms.MessageBox]::Show("Reboot device now?", "Confirm Reboot", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question) -eq [System.Windows.Forms.DialogResult]::Yes) {
        for ($sec = 3; $sec -ge 1; $sec--) { if ($script:AbortRequested) { Set-OperationLock $false; return }; Write-Log "      Rebooting in $sec..." "Gold" $false; Sleep-UI 1000 }
        $null = Run-ADB-Async "-s $serial reboot" 5000
    }
    Set-OperationLock $false
})

# ==============================================================================
# [02] REMOVE ARABIC
# ==============================================================================
$btnRemoveAr.Add_Click({
    Set-OperationLock $true; $txtLog.Clear(); Set-Progress 5
    $serial = Get-SelectedTarget
    if (-not $serial) { Set-Progress 0; Set-OperationLock $false; return }

    $rawVer = (Run-ADB-Async "-s $serial shell getprop ro.build.version.release" 3000).Trim()
    $rawSdk = (Run-ADB-Async "-s $serial shell getprop ro.build.version.sdk" 3000).Trim()
    $verMajor = if ($rawVer -match "^(\d+)") { [int]$matches[1] } else { 0 }
    $sdkNum   = if ($rawSdk -match "^(\d+)") { [int]$matches[1] } else { 0 }

    Write-Log "  === [02] REMOVE ARABIC & CLEANUP BY VERSION ===" "MediumPurple"

    if (($verMajor -ge 12 -and $verMajor -le 14) -or ($sdkNum -ge 31 -and $sdkNum -le 34)) {
        Set-Progress 40; $null = Run-ADB-Async "-s $serial shell pm clear com.cdma.s" 8000; $null = Run-ADB-Async "-s $serial shell pm uninstall --user 0 com.cdma.s" 15000
        $null = Run-ADB-Async "-s $serial shell settings put system system_locales en-US" 5000; $null = Run-ADB-Async "-s $serial shell cmd locale set-locales en-US" 5000
        $null = Run-ADB-Async "-s $serial shell am broadcast -a android.intent.action.LOCALE_CHANGED" 5000
        Set-Progress 100; Write-Log "  [OK] Android 12-14 cleanup completed." "Turquoise"
        Show-SideNotification "ODAI ARABIC TOOL" "Arabic removed for Android $rawVer." ([System.Windows.Forms.ToolTipIcon]::Info)
        Set-OperationLock $false; return
    }

    if (($verMajor -eq 15) -or ($sdkNum -eq 35)) {
        Set-Progress 20; Write-Log "  [1/4] Restoring theme service..." "Gold"
        $null = Run-ADB-Async "-s $serial shell cmd package install-existing --user 0 com.samsung.android.themestore" 10000
        $null = Run-ADB-Async "-s $serial shell pm enable com.samsung.android.themestore" 5000
        $null = Run-ADB-Async "-s $serial shell pm enable com.samsung.android.themecenter" 5000
        Sleep-UI 2000

        [void][System.Windows.Forms.MessageBox]::Show("Switch active theme back to Default on the phone, then click OK.", "ODAI ARABIC TOOL", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)

        Set-Progress 45; Write-Log "  [2/4] Removing localization layers..." "Gold"
        foreach ($pkg in @("cdma.yemen.tool.android", "cdma.yemen.tool.settings", "cdma.yemen.tool.systemui", "com.samsung.High_contrast_theme")) {
            if ($script:AbortRequested) { Set-OperationLock $false; return }
            $null = Run-ADB-Async "-s $serial shell pm uninstall --user 0 $pkg" 15000
        }

        Set-Progress 75; Write-Log "  [3/4] Restoring default locale & cache..." "Gold"
        $null = Run-ADB-Async "-s $serial shell cmd locale set-locales en-US" 6000
        $null = Run-ADB-Async "-s $serial shell settings put system system_locales en-US" 6000
        $null = Run-ADB-Async "-s $serial shell pm clear --user 0 com.samsung.android.themestore" 8000
        $null = Run-ADB-Async "-s $serial shell am broadcast -a android.intent.action.LOCALE_CHANGED" 5000

        Set-Progress 95; Write-Log "  [4/4] Opening theme screens..." "Gold"
        $null = Run-ADB-Async "-s $serial shell am start --user 0 -n com.samsung.android.themestore/.activity.MainActivity" 6000
        $null = Run-ADB-Async "-s $serial shell am start --user 0 -n com.samsung.android.themestore/.ui.myStuff.main.ActivityMyDeviceMain" 6000

        Set-Progress 100; Write-Log "  [OK] Android 15 cleanup completed." "Turquoise"
        Show-SideNotification "ODAI ARABIC TOOL" "Android 15 cleanup completed." ([System.Windows.Forms.ToolTipIcon]::Info)
        Set-OperationLock $false; return
    }

    if (($verMajor -ge 16 -and $verMajor -le 17) -or ($sdkNum -ge 36 -and $sdkNum -le 37)) {
        if (-not (Install-And-Activate-Root $serial)) { Set-Progress 0; Set-OperationLock $false; return }
        Set-Progress 65; Write-Log "  [-] Cleaning system overlays..." "Gold"
        $cleanScript = @'
for m in $(mount | grep -iE "abood|frro|overlay" | awk '{print $3}'); do umount -l "$m" >/dev/null 2>&1; done
rm -rf /data/adb/modules/abood_arabic /data/adb/modules_update/abood_arabic /data/local/tmp/abood
rm -f /data/resource-cache/*abood* /data/resource-cache/*frro* /data/overlays/themepark/*abood* /data/overlays/themepark/*frro*
settings put system system_locales en-US
setprop persist.sys.locale en-US
am broadcast -a android.intent.action.LOCALE_CHANGED >/dev/null 2>&1
'@
        $tempSh = Join-Path $env:TEMP ("odai_clean_" + [Guid]::NewGuid().ToString("N") + ".sh")
        [System.IO.File]::WriteAllText($tempSh, ($cleanScript -replace "`r`n", "`n"), [System.Text.Encoding]::ASCII)
        $null = Run-ADB-Async "-s $serial push `"$tempSh`" /data/local/tmp/clean_arabic.sh" 6000
        $null = Run-ADB-Async "-s $serial shell `"su -c 'chmod 755 /data/local/tmp/clean_arabic.sh && sh /data/local/tmp/clean_arabic.sh && rm -f /data/local/tmp/clean_arabic.sh'`"" 20000
        Remove-Item -Path $tempSh -Force -ErrorAction SilentlyContinue
        Remove-HelperApps $serial; Set-Progress 100; Write-Log "  [OK] Android $rawVer cleanup completed." "Turquoise"
        Show-SideNotification "ODAI ARABIC TOOL" "Arabic removed for Android $rawVer." ([System.Windows.Forms.ToolTipIcon]::Info)
        Set-OperationLock $false; return
    }

    Write-Log "  [X] Unsupported Android version." "Red"; Set-Progress 0; Set-OperationLock $false
})

# --- [03] UNINSTALL APPS ---
$btnUninstall.Add_Click({
    Set-OperationLock $true; $txtLog.Clear(); Set-Progress 20
    $serial = Get-SelectedTarget; if (-not $serial) { Set-Progress 0; Set-OperationLock $false; return }
    Remove-HelperApps $serial; Set-Progress 100; Write-Log "  [OK] App cleanup completed!" "Turquoise"; Set-OperationLock $false
})

# --- [04] REBOOT ---
$btnReboot.Add_Click({
    Set-OperationLock $true; $txtLog.Clear(); Set-Progress 20
    $serial = Get-SelectedTarget; if (-not $serial) { Set-Progress 0; Set-OperationLock $false; return }
    if ([System.Windows.Forms.MessageBox]::Show("Reboot selected device?", "Confirm Reboot", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning) -eq [System.Windows.Forms.DialogResult]::Yes) {
        $null = Run-ADB-Async "-s $serial reboot" 6000; Set-Progress 100; Write-Log "  [OK] Device is rebooting now." "Turquoise"
    }
    Set-OperationLock $false
})

# --- [05] MIRROR SCREEN ---
$btnMirror.Add_Click({
    $serial = Get-SelectedTarget; if (-not $serial) { return }
    $scrcpyPath = Join-Path $ScrcpyDir "scrcpy.exe"
    if (-not (Test-Path $scrcpyPath)) { Write-Log "  [X] Mirror engine not found." "Red"; return }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $scrcpyPath; $psi.Arguments = "-s $serial --window-title `"ODAI Mirror`""; $psi.WorkingDirectory = (Split-Path $scrcpyPath -Parent); $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $script:MirrorProcess = [System.Diagnostics.Process]::Start($psi)
    Write-Log "  [OK] Mirror window opened." "Turquoise" $false
})

# --- Folders, WhatsApp, Copy, Clear, Scan ---
$btnOpenAdb.Add_Click({ Start-Process "explorer.exe" "`"$AdbDir`"" })
$btnOpenScrcpy.Add_Click({ Start-Process "explorer.exe" "`"$ScrcpyDir`"" })
$btnOpenLogs.Add_Click({ Start-Process "explorer.exe" "`"$LogsDir`"" })
$btnWhatsApp.Add_Click({ Start-Process "https://wa.me/967780596161" })
$btnCopy.Add_Click({ if ($txtLog.Text.Trim()) { [System.Windows.Forms.Clipboard]::SetText((Sanitize-ConsoleOutput $txtLog.Text.Trim())) } })
$btnClear.Add_Click({ $txtLog.Clear(); Set-Progress 0; $lblTimer.Text = "00:00.0" })
$cmbDevices.Add_SelectedIndexChanged({ if (-not $script:SuppressSelectionEvent) { Read-SelectedDeviceInfo } })
$btnRefresh.Add_Click({ Set-OperationLock $true; Refresh-DeviceList; Set-OperationLock $false })

$form.Add_Resize({
    $w = $form.ClientSize.Width; $h = $form.ClientSize.Height
    if ($w -lt 700 -or $h -lt 460) { return }
    $sidebarW = 250; $sidebar.Size = New-Object System.Drawing.Size($sidebarW, $h)
    $devCardH = 152; $folderCardH = 96
    $devCardY = [Math]::Max(324, $h - $devCardH - 18); $folderCardY = [Math]::Max(299, $devCardY - $folderCardH - 12)
    $devCard.Location = New-Object System.Drawing.Point(18, $devCardY); $folderCard.Location = New-Object System.Drawing.Point(18, $folderCardY)
    $rightX = $sidebarW + 18; $rightW = [Math]::Max(420, $w - $rightX - 18)
    $deviceCard.Location = New-Object System.Drawing.Point($rightX, 18); $deviceCard.Size = New-Object System.Drawing.Size($rightW, 58)
    $btnRefresh.Location = New-Object System.Drawing.Point(($rightW - 118), 13); $cmbDevices.Size = New-Object System.Drawing.Size([Math]::Max(180, $rightW - 244), 28)
    $gap = 10; $cardW = [Math]::Floor(($rightW - ($gap * 2)) / 3)
    $specCard1.Location = New-Object System.Drawing.Point($rightX, 88); $specCard1.Size = New-Object System.Drawing.Size($cardW, 54)
    $specCard2.Location = New-Object System.Drawing.Point(($rightX + $cardW + $gap), 88); $specCard2.Size = New-Object System.Drawing.Size($cardW, 54)
    $specCard3.Location = New-Object System.Drawing.Point(($rightX + ($cardW + $gap) * 2), 88); $specCard3.Size = New-Object System.Drawing.Size([Math]::Max(100, $rightW - ($cardW + $gap) * 2), 54)
    $bottomY = [Math]::Max(240, $h - 52)
    $btnClear.Location = New-Object System.Drawing.Point(($rightX + $rightW - 98), $bottomY); $btnCopy.Location = New-Object System.Drawing.Point(($rightX + $rightW - 206), $bottomY)
    $lblStatus.Location = New-Object System.Drawing.Point($rightX, ($bottomY + 2)); $lblStatus.Size = New-Object System.Drawing.Size([Math]::Max(180, $rightW - 220), 28)
    $consoleTop = 154; $consoleH = [Math]::Max(140, $bottomY - $consoleTop - 12)
    $consoleCard.Location = New-Object System.Drawing.Point($rightX, $consoleTop); $consoleCard.Size = New-Object System.Drawing.Size($rightW, $consoleH)
    $lblPercent.Location = New-Object System.Drawing.Point(($rightW - 68), 11); $pnlSpinner.Location = New-Object System.Drawing.Point(($rightW - 194), 10)
    $lblTimer.Location = New-Object System.Drawing.Point(($rightW - 168), 11); $pnlProgressBg.Size = New-Object System.Drawing.Size([Math]::Max(120, $rightW - 32), 8)
    $txtLog.Size = New-Object System.Drawing.Size([Math]::Max(120, $rightW - 32), [Math]::Max(80, $consoleH - 68))
    foreach ($c in @($sidebar, $deviceCard, $specCard1, $specCard2, $specCard3, $consoleCard, $folderCard, $devCard, $pnlProgressBg)) { $c.Invalidate() }
})

$form.Add_FormClosing({
    try { $script:SideNotify.Visible = $false; $script:SideNotify.Dispose() } catch {}
})

$form.Add_Shown({
    Write-Log "  === SUPPORTED DEVICES (ODAI ARABIC TOOL FREE 100% 2027) ===" "MediumPurple" $false
    Write-Log "  [OK] Android 12-14 | Android 15 (Dynamic Multi-Stage) | Android 16-17" "Turquoise" $false
})

Apply-UILanguage "en"
[void]$form.ShowDialog()