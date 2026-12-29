# EXT-102: on Windows, SiCE works from a folder with letters outside ASCII, and takes paths in
# UTF-8 or in the local code page.
#   pwsh tests/core/windows/test_ext_102_paths.ps1 <folder with sice.exe and profiles/>
param([Parameter(Mandatory = $true)][string]$Build)
$ErrorActionPreference = 'Stop'
$failed = 0

# Built from character codes, so that the encoding of this script does not matter.
$latin = 'SiCE J' + [char]0x00F6 + 'rg Andr' + [char]0x00E9
$cyrillic = 'SiCE ' + [char]0x0418 + [char]0x0432

function Run([string]$exe, [string]$cwd, [byte[]]$inputBytes) {
  $p = New-Object System.Diagnostics.ProcessStartInfo $exe
  $p.WorkingDirectory = $cwd
  $p.UseShellExecute = $false
  $p.RedirectStandardInput = $true
  $p.RedirectStandardOutput = $true
  $p.StandardOutputEncoding = [Text.Encoding]::UTF8
  $pr = [Diagnostics.Process]::Start($p)
  $out = $pr.StandardOutput.ReadToEndAsync()
  try {
    $pr.StandardInput.BaseStream.Write($inputBytes, 0, $inputBytes.Length)
    $pr.StandardInput.BaseStream.Flush()
    $pr.StandardInput.BaseStream.Close()
  } catch {}
  if (-not $pr.WaitForExit(30000)) { $pr.Kill() }
  return @{ Code = $pr.ExitCode; Text = $out.Result }
}

function Check([string]$name, [bool]$ok, [string]$detail) {
  if ($ok) { Write-Host "PASS: $name" }
  else { Write-Host "FAIL: $name`n$detail"; $script:failed++ }
}

[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$utf8 = New-Object Text.UTF8Encoding $false
$ansi = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::InstalledUICulture.TextInfo.ANSICodePage)

$root = Join-Path ([IO.Path]::GetTempPath()) ('ext102-' + [guid]::NewGuid())
foreach ($folder in @($latin, $cyrillic)) {
  $dir = Join-Path $root $folder
  New-Item -ItemType Directory -Force $dir | Out-Null
  Copy-Item (Join-Path $Build 'sice.exe') $dir
  Copy-Item (Join-Path $Build 'profiles') $dir -Recurse
  $exe = Join-Path $dir 'sice.exe'
  $tal = Join-Path $dir 'profiles\tal.txt'

  $v = & $exe --version
  Check "$folder --version" ($LASTEXITCODE -eq 0 -and "$v" -match '^SiCE ') "exit $LASTEXITCODE"

  $r = Run $exe $root $utf8.GetBytes("uci`nsetoption name Personality value tal`nsetoption name PersonalityFile value $tal`nisready`nquit`n")
  Check "$folder profiles listed and loaded (UTF-8)" `
    ($r.Code -eq 0 -and $r.Text -match 'var tal( |\r|\n)' -and $r.Text -match 'readyok' -and $r.Text -notmatch 'info string error') `
    "exit $($r.Code)`n$($r.Text)"

  if ($folder -eq $latin) {
    $r = Run $exe $root $ansi.GetBytes("uci`nsetoption name PersonalityFile value $tal`nisready`nquit`n")
    Check "$folder path in the ANSI code page" `
      ($r.Code -eq 0 -and $r.Text -match 'readyok' -and $r.Text -notmatch 'info string error') "exit $($r.Code)`n$($r.Text)"
  }
}
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
if ($failed) { exit 1 }
