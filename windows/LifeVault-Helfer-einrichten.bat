@echo off
setlocal
title LifeVault-Helfer einrichten
rem LifeVault-Helfer: Damit LifeVault am Windows-PC Ordner, Slicer und den Ender-Druck oeffnen kann.
rem Registriert die Adresse lifevault: nur fuer dich (HKCU), keine Admin-Rechte noetig. Nochmal starten = neu einrichten oder entfernen.
set "LV_SELF=%~f0"
set "LV_DIR=%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText($env:LV_SELF,[Text.Encoding]::UTF8); $a=$s.IndexOf('#'+'#EINRICHTEN'); $b=$s.IndexOf('#'+'#HELFER'); Invoke-Expression $s.Substring($a,$b-$a)"
echo.
pause
exit /b

##EINRICHTEN
$ErrorActionPreference = 'Stop'
$Ziel = Join-Path $env:LOCALAPPDATA 'LifeVault-Helfer'
$Ini = Join-Path $Ziel 'helfer.ini'
$Ps1 = Join-Path $Ziel 'oeffnen.ps1'
$Reg = 'HKCU:\Software\Classes\lifevault'
Write-Host ''
Write-Host '  LifeVault-Helfer' -ForegroundColor Red
Write-Host '  Damit LifeVault am PC Ordner, Slicer und den Ender-Druck öffnen kann.'
Write-Host '  Er öffnet nur Dateien in deinem 3D-Druck-Ordner und löscht oder verschiebt nichts.'
Write-Host ''
if (Test-Path -LiteralPath $Reg) {
  $w = Read-Host '  Der Helfer ist schon eingerichtet. [N]eu einrichten oder [E]ntfernen? (N/E)'
  if ($w -match '^\s*[eE]') {
    Remove-Item -LiteralPath $Reg -Recurse -Force
    if (Test-Path -LiteralPath $Ziel) { Remove-Item -LiteralPath $Ziel -Recurse -Force }
    Write-Host '  Entfernt. LifeVault öffnet am PC jetzt keine Ordner mehr.' -ForegroundColor Green
    return
  }
}

# 1. 3D-Druck-Ordner (derselbe, den du in LifeVault einliest)
$Kand = @()
if ($env:OneDrive) { $Kand += Join-Path $env:OneDrive 'Dokumente\3D-Druck'; $Kand += Join-Path $env:OneDrive 'Documents\3D-Druck' }
$Kand += Join-Path ([Environment]::GetFolderPath('MyDocuments')) '3D-Druck'
$Bib = $Kand | Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -First 1
if ($Bib) {
  Write-Host "  3D-Druck-Ordner: $Bib"
  $w = Read-Host '  Stimmt das? (J/n)'
  if ($w -match '^\s*[nN]') { $Bib = $null }
}
while (-not $Bib) {
  $e = Read-Host '  Pfad zu deinem 3D-Druck-Ordner (im Explorer oben aus der Adresszeile kopieren)'
  $e = "$e".Trim().Trim('"')
  if ($e -and (Test-Path -LiteralPath $e -PathType Container)) { $Bib = (Resolve-Path -LiteralPath $e).ProviderPath }
  else { Write-Host '  Ordner nicht gefunden – nochmal.' -ForegroundColor Yellow }
}
$Bib = $Bib.TrimEnd('\')

# 2. Slicer: Flash Studio (Flashforge), sonst das Standard-Programm für .3mf
$Slicer = ''
$Orte = @()
foreach ($Basis in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path $env:LOCALAPPDATA 'Programs'))) { if ($Basis) { $Orte += Join-Path $Basis 'Flashforge' } }
$Orte = @($Orte | Where-Object { Test-Path -LiteralPath $_ })
foreach ($o in $Orte) {
  $exes = @(Get-ChildItem -LiteralPath $o -Recurse -Filter '*.exe' -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'unins|crash|update|helper|setup|install|elevat|cef|qtweb|report' })
  $exe = $exes | Where-Object { $_.Name -match 'flash' } | Select-Object -First 1
  if (-not $exe) { $exe = $exes | Where-Object { $_.Name -match 'studio|orca|slicer' } | Select-Object -First 1 }
  if ($exe) { $Slicer = $exe.FullName; break }
}

# 3. Ender-Druck über den Raspberry Pi: Pi-Druck-starten.bat (liegt meist neben diesem Helfer)
$Pi = Join-Path $env:LV_DIR 'Pi-Druck-starten.bat'
if (-not (Test-Path -LiteralPath $Pi)) {
  $e = Read-Host '  Pfad zu Pi-Druck-starten.bat (leer lassen = ohne „Am Ender drucken“)'
  $e = "$e".Trim().Trim('"')
  if ($e -and (Test-Path -LiteralPath $e -PathType Leaf)) { $Pi = (Resolve-Path -LiteralPath $e).ProviderPath } else { $Pi = '' }
}

# 4. Helfer ablegen und die Adresse lifevault: für dich registrieren
New-Item -ItemType Directory -Force -Path $Ziel | Out-Null
$s = [IO.File]::ReadAllText($env:LV_SELF, [Text.Encoding]::UTF8)
$h = $s.Substring($s.IndexOf('#' + '#HELFER'))
[IO.File]::WriteAllText($Ps1, $h, (New-Object System.Text.UTF8Encoding($true)))   # mit BOM: Windows PowerShell liest Umlaute sonst falsch
[IO.File]::WriteAllText($Ini, "Bibliothek=$Bib`r`nSlicer=$Slicer`r`nPiDruck=$Pi`r`n", (New-Object System.Text.UTF8Encoding($false)))
$Sys = $env:SystemRoot
$PsExe = Join-Path $Sys 'System32\WindowsPowerShell\v1.0\powershell.exe'
$Start = '"' + $PsExe + '" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $Ps1 + '" "%1"'
if ([Environment]::OSVersion.Version.Build -ge 18362) { $Start = '"' + (Join-Path $Sys 'System32\conhost.exe') + '" --headless ' + $Start }   # ohne aufblitzendes Fenster
New-Item -Path $Reg -Value 'URL:LifeVault-Helfer' -Force | Out-Null   # -Force: vorhandenen Eintrag neu anlegen
New-ItemProperty -LiteralPath $Reg -Name 'URL Protocol' -Value '' -PropertyType String -Force | Out-Null
New-Item -Path "$Reg\shell" | Out-Null
New-Item -Path "$Reg\shell\open" | Out-Null
New-Item -Path "$Reg\shell\open\command" -Value $Start | Out-Null

Write-Host ''
Write-Host '  Eingerichtet.' -ForegroundColor Green
Write-Host "  3D-Druck-Ordner:  $Bib"
if ($Slicer) { Write-Host "  Slicer:           $Slicer" } else { Write-Host '  Slicer:           Standard-Programm für .3mf-Dateien' }
if ($Pi) { Write-Host "  Ender-Druck:      $Pi" } else { Write-Host '  Ender-Druck:      aus (Pi-Druck-starten.bat nicht angegeben)' }
Write-Host ''
Write-Host '  Zum Test öffnet sich jetzt dein 3D-Druck-Ordner.'
Write-Host '  Danach in LifeVault: Werkstatt > 3D-Druck > PC-Helfer > „Ist eingerichtet“.'
Write-Host '  Beim ersten Klick fragt der Browser nach – „Immer erlauben“ anhaken.'
Start-Process 'lifevault:ordner/'

##HELFER – LifeVault-Helfer: öffnet aus LifeVault Ordner, Slicer und den Ender-Druck (Adresse lifevault:<aktion>/<pfad im 3D-Druck-Ordner>)
# Eingerichtet von LifeVault-Helfer-einrichten.bat. Einstellungen in helfer.ini daneben. Öffnet nur, was im 3D-Druck-Ordner liegt.
param([string]$Adresse = '')
$ErrorActionPreference = 'Stop'
function Meldung([string]$Text) {
  Add-Type -AssemblyName System.Windows.Forms
  [void][System.Windows.Forms.MessageBox]::Show($Text, 'LifeVault-Helfer', 'OK', 'Information', 'Button1', 'DefaultDesktopOnly')
}
try {
  $Cfg = @{}
  foreach ($z in [IO.File]::ReadAllLines((Join-Path $PSScriptRoot 'helfer.ini'), [Text.Encoding]::UTF8)) {
    $i = $z.IndexOf('='); if ($i -gt 0) { $Cfg[$z.Substring(0, $i).Trim()] = $z.Substring($i + 1).Trim() }
  }
  $Bib = [IO.Path]::GetFullPath($Cfg['Bibliothek']).TrimEnd('\')
  $m = [regex]::Match($Adresse, '^lifevault:/*(ordner|slicer|drucken)(?:/(.*))?$', 'IgnoreCase')
  if (-not $m.Success) { Meldung "Unbekannte Adresse:`n$Adresse"; return }
  $Aktion = $m.Groups[1].Value.ToLower()
  $Rel = [Uri]::UnescapeDataString($m.Groups[2].Value).Replace('/', '\').Trim('\')
  if ($Rel -match '(^|\\)\.\.(\\|$)' -or $Rel.Contains(':')) { Meldung 'Dieser Pfad ist nicht erlaubt.'; return }
  if ($Rel) { $Voll = [IO.Path]::GetFullPath((Join-Path $Bib $Rel)) } else { $Voll = $Bib }
  if (-not ($Voll -eq $Bib -or $Voll.StartsWith($Bib + '\', [StringComparison]::OrdinalIgnoreCase))) { Meldung 'Der Helfer öffnet nur Dateien im 3D-Druck-Ordner.'; return }
  $IstDatei = Test-Path -LiteralPath $Voll -PathType Leaf
  if (-not ($IstDatei -or (Test-Path -LiteralPath $Voll -PathType Container))) { Meldung "Nicht gefunden:`n$Voll`n`nVielleicht verschoben oder umbenannt? In LifeVault neu einlesen."; return }
  if ($Aktion -eq 'ordner') {
    if ($IstDatei) { Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,"' + $Voll + '"') }
    else { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $Voll + '"') }
  }
  elseif ($Aktion -eq 'slicer') {
    if (-not $IstDatei -or $Voll -notmatch '\.(3mf|stl|obj|step|stp)$') { Meldung 'Im Slicer öffnen geht nur mit 3MF-, STL-, OBJ- oder STEP-Dateien.'; return }
    $S = $Cfg['Slicer']
    if ($S -and (Test-Path -LiteralPath $S -PathType Leaf)) { Start-Process -FilePath $S -ArgumentList ('"' + $Voll + '"') }
    else { Start-Process -FilePath $Voll }
  }
  elseif ($Aktion -eq 'drucken') {
    if (-not $IstDatei -or $Voll -notmatch '\.(gcode|gco)$') { Meldung 'Am Ender drucken geht nur mit G-Code-Dateien.'; return }
    $P = $Cfg['PiDruck']
    if (-not $P -or -not (Test-Path -LiteralPath $P -PathType Leaf)) {
      Meldung 'Pi-Druck-starten.bat ist nicht eingerichtet. Starte LifeVault-Helfer-einrichten.bat nochmal und gib den Pfad an. Ich zeige dir die Datei im Ordner.'
      Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,"' + $Voll + '"'); return
    }
    Start-Process -FilePath $P -ArgumentList ('"' + $Voll + '"') -WorkingDirectory ([IO.Path]::GetDirectoryName($P))   # eigenes Fenster: fragt Pi-Passwort und „Druck jetzt starten?“
  }
} catch { Meldung ("Das hat nicht geklappt:`n" + $_.Exception.Message) }
