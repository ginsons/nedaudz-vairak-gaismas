$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$htmls = Get-ChildItem -Recurse -Path $root -Filter "*.html"
$issues = New-Object System.Collections.ArrayList
$titles = @{}
$descs = @{}
$jsonLdOk = 0
$linkCount = 0

foreach ($f in $htmls) {
  $rel = $f.FullName.Substring($root.Length + 1).Replace('\','/')
  $txt = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)

  # Exactly one H1 per page
  $h1s = ([regex]::Matches($txt, '<h1[\s>]')).Count
  if ($h1s -ne 1) { [void]$issues.Add("H1($h1s): $rel") }

  # Unique title & meta description
  $mT = [regex]::Match($txt, '<title>(.*?)</title>')
  if (-not $mT.Success) { [void]$issues.Add("NO TITLE: $rel") }
  else {
    $tv = $mT.Groups[1].Value
    if ($titles.ContainsKey($tv)) { [void]$issues.Add("DUP TITLE: $rel == $($titles[$tv])") }
    else { $titles[$tv] = $rel }
  }
  $mD = [regex]::Match($txt, '<meta name="description" content="(.*?)">')
  if (-not $mD.Success) { [void]$issues.Add("NO DESC: $rel") }
  else {
    $dv = $mD.Groups[1].Value
    if ($descs.ContainsKey($dv)) { [void]$issues.Add("DUP DESC: $rel == $($descs[$dv])") }
    else { $descs[$dv] = $rel }
  }

  # Canonical & hreflang tags
  foreach ($tok in @('rel="canonical"', 'hreflang="lv"', 'hreflang="en"', 'hreflang="ru"', 'hreflang="x-default"')) {
    if (-not $txt.Contains($tok)) { [void]$issues.Add("MISSING $tok : $rel") }
  }

  # Valid JSON-LD structured data
  foreach ($m in [regex]::Matches($txt, '<script type="application/ld\+json">(.*?)</script>')) {
    try { $null = $m.Groups[1].Value | ConvertFrom-Json; $jsonLdOk++ }
    catch { [void]$issues.Add("BAD JSON-LD: $rel -> $_") }
  }

  # No AdSense slots on restricted pages (course, shop, legal, breathing timer)
  if ($rel -match '(kurss|veikals|privatuma-politika|lietosanas-noteikumi|par-projektu|kontakti|garigas-prakses)\.html$') {
    if ($txt.Contains('data-ad-slot-key')) { [void]$issues.Add("AD ON RESTRICTED PAGE: $rel") }
  }

  # Local href/src existence
  foreach ($lm in [regex]::Matches($txt, '(?:href|src)="([^"]+)"')) {
    $u = $lm.Groups[1].Value
    if ($u -match '^(https?:|mailto:|tel:|#|javascript:)') { continue }
    $u = ($u -split '#')[0]
    $u = ($u -split '\?')[0]
    if (-not $u) { continue }
    $linkCount++
    $target = [IO.Path]::GetFullPath((Join-Path $f.DirectoryName $u))
    if (-not (Test-Path $target)) { [void]$issues.Add("BROKEN LINK in $rel -> $u") }
  }
}

# Sitemap XML check
$sm = [xml][IO.File]::ReadAllText((Join-Path $root "sitemap.xml"), [Text.Encoding]::UTF8)
$smCount = $sm.urlset.url.Count

# Check ru.json and en.json for leftover Latvian diacritics outside brandSub
$lvRegex = '[\u0100\u0101\u010C\u010D\u0112\u0113\u0122\u0123\u012A\u012B\u0136\u0137\u013B\u013C\u0145\u0146\u0160\u0161\u016A\u016B\u017D\u017E]'
$enRaw = ([IO.File]::ReadAllText((Join-Path $root "data\en.json"), [Text.Encoding]::UTF8)) -replace 'Nedaudz vair\u0101k gaismas',''
$ruRaw = ([IO.File]::ReadAllText((Join-Path $root "data\ru.json"), [Text.Encoding]::UTF8)) -replace 'Nedaudz vair\u0101k gaismas',''
$lvInEn = ([regex]::Matches($enRaw, $lvRegex)).Count
$lvInRu = ([regex]::Matches($ruRaw, $lvRegex)).Count

Write-Output "AUDIT SUMMARY:"
Write-Output "  HTML files checked: $($htmls.Count)"
Write-Output "  Unique titles: $($titles.Count) | Unique descriptions: $($descs.Count)"
Write-Output "  Valid JSON-LD blocks: $jsonLdOk"
Write-Output "  Internal links checked: $linkCount"
Write-Output "  Sitemap URLs: $smCount"
Write-Output "  Leftover LV diacritics -> en.json: $lvInEn | ru.json: $lvInRu"
Write-Output "  Total issues: $($issues.Count)"
if ($issues.Count -gt 0) {
  $issues | Select-Object -First 30
}
