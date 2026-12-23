# ==========================================================================
# Nedaudz vairak gaismas — Multilingual SEO Static Site Generator v2 (LV/EN/RU)
# Pure ASCII script (reads UTF-8 JSON archives data/lv.json, data/en.json, data/ru.json)
# Features:
#   - Full LV (root), EN (/en/), RU (/ru/) mirrors with hreflang + x-default
#   - Schema.org JSON-LD: WebSite, Organization, BreadcrumbList, Article, FAQPage, HowTo, Course
#   - Pre-rendered astronomical Ekadashi & Moon phase tables for 2027 (Riga time)
#   - Downloadable .ics calendar reminder for next Ekadashi
#   - Google Consent Mode v2 + CLS-safe AdSense slots (only on content pages)
#   - Unique <title>, <meta description>, single <h1>, Open Graph, Twitter Cards
#   - Dynamic sitemap.xml with xhtml:link hreflang alternates, robots.txt, manifest.json, sw.js
# ==========================================================================

$ErrorActionPreference = "Stop"
$ROOT = Split-Path -Parent $MyInvocation.MyCommand.Path
$UTF8 = New-Object System.Text.UTF8Encoding($false)
$SITE_URL = "https://fasting.richwater.lv"
$BUILD_DATE = (Get-Date).ToString("yyyy-MM-dd")

. (Join-Path $ROOT "tools\astro.ps1")

# --- Load Translations ---
$LANG_CODES = @("lv", "en", "ru")
$DATA = @{}
foreach ($lc in $LANG_CODES) {
  $p = Join-Path $ROOT "data\$lc.json"
  if (Test-Path $p) {
    $raw = [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8)
    $DATA[$lc] = $raw | ConvertFrom-Json
  }
}

# --- Compute Astronomical Data for 2027 (Riga Time) ---
$EK_2027 = Get-EkadashiList ([DateTime]::new(2027, 1, 1)) ([DateTime]::new(2027, 12, 31))
$MP_2027 = Get-MoonPhases ([DateTime]::new(2027, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)) ([DateTime]::new(2027, 12, 31, 23, 59, 0, [DateTimeKind]::Utc))

$CULTURES = @{
  "lv" = [Globalization.CultureInfo]::GetCultureInfo("lv-LV")
  "en" = [Globalization.CultureInfo]::GetCultureInfo("en-US")
  "ru" = [Globalization.CultureInfo]::GetCultureInfo("ru-RU")
}

# --- Helpers ---
function Esc([string]$s) {
  if ([string]::IsNullOrEmpty($s)) { return "" }
  return [System.Net.WebUtility]::HtmlEncode($s)
}

function JsonEsc([string]$s) {
  if ([string]::IsNullOrEmpty($s)) { return "" }
  return ($s -replace '\\', '\\' -replace '"', '\"' -replace "`r", '' -replace "`n", ' ')
}

function Write-Utf8([string]$relPath, [string]$content) {
  $full = Join-Path $ROOT $relPath
  $dir = Split-Path -Parent $full
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  [IO.File]::WriteAllText($full, $content, $UTF8)
}

function Lang-Url([string]$lc, [string]$pageRel) {
  $clean = $pageRel.TrimStart('/')
  if ($lc -eq "lv") { return "$SITE_URL/$clean" }
  return "$SITE_URL/$lc/$clean"
}

function Page-File([string]$lc, [string]$pageRel) {
  $clean = $pageRel.TrimStart('/').Replace('/', '\')
  if ($lc -eq "lv") { return $clean }
  return "$lc\$clean"
}

function Rel-To-Root([string]$lc, [string]$pageRel) {
  $depth = 0
  if ($lc -ne "lv") { $depth++ }
  if ($pageRel.Contains("/")) { $depth++ }
  return ("../" * $depth)
}

function Href-To-Page([string]$targetLc, [string]$currentLc, [string]$currentPage, [string]$targetPage) {
  $root = Rel-To-Root $currentLc $currentPage
  if ($targetLc -eq "lv") { return "$root$targetPage" }
  return "$root$targetLc/$targetPage"
}

function Local-FmtDate([DateTime]$dt, [string]$lc) {
  return $dt.ToString("d MMMM yyyy", $CULTURES[$lc])
}

function Local-DayName([DateTime]$dt, [string]$lc) {
  return $dt.ToString("dddd", $CULTURES[$lc])
}

function Reading-Minutes([string[]]$parts) {
  $txt = ($parts -join " ")
  $words = ($txt -split '\s+' | Where-Object { $_ -ne "" }).Count
  return [Math]::Max(3, [int][Math]::Ceiling($words / 180.0))
}

function Ad-Slot([string]$key, [string]$label) {
  return "<div class=`"ad-unit`" data-ad-slot-key=`"$key`" aria-label=`"$(Esc $label)`"><span class=`"ad-label`">$(Esc $label)</span></div>"
}

function Share-Bar($ui, [string]$fullUrl, [string]$title) {
  $eu = [Uri]::EscapeDataString($fullUrl)
  $et = [Uri]::EscapeDataString($title)
  $fbScript = if ($pageRel -eq "pieredzes.html" -or $pageRel -eq "kurss.html") { "`n  <script type=`"module`" src=`"${rel}assets/firebase-community.js`"></script>" } else { "" }
  return @"
    <div class="share-bar">
      <span style="font-size:0.82rem;color:var(--text-muted);align-self:center">$(Esc $ui.shareTitle):</span>
      <button class="share-btn" type="button" onclick="window.copyCurrentLink()">$(Esc $ui.copyLink)</button>
      <a class="share-btn" href="https://t.me/share/url?url=$eu&amp;text=$et" target="_blank" rel="noopener noreferrer">Telegram</a>
      <a class="share-btn" href="https://wa.me/?text=$et%20$eu" target="_blank" rel="noopener noreferrer">WhatsApp</a>
      <a class="share-btn" href="https://www.facebook.com/sharer/sharer.php?u=$eu" target="_blank" rel="noopener noreferrer">Facebook</a>
    </div>
"@
}

function Breadcrumb-Html($ui, [string]$lc, [string]$currentPage, [array]$crumbs) {
  $parts = @()
  $ldItems = @()
  for ($i = 0; $i -lt $crumbs.Count; $i++) {
    $name = $crumbs[$i][0]
    $href = $crumbs[$i][1]
    $abs = $crumbs[$i][2]
    $pos = $i + 1
    if ($i -lt ($crumbs.Count - 1) -and $href -ne "") {
      $parts += "<a href=`"$href`">$(Esc $name)</a>"
    } else {
      $parts += "<span aria-current=`"page`">$(Esc $name)</span>"
    }
    $ldItems += "{`"@type`":`"ListItem`",`"position`":$pos,`"name`":`"$(JsonEsc $name)`",`"item`":`"$(JsonEsc $abs)`"}"
  }
  $sep = "<span class=`"sep`" aria-hidden=`"true`">/</span>"
  $html = "<nav class=`"breadcrumbs`" aria-label=`"$(Esc $ui.breadcrumbLabel)`">" + ($parts -join " $sep ") + "</nav>"
  $ld = "{`"@context`":`"https://schema.org`",`"@type`":`"BreadcrumbList`",`"itemListElement`":[" + ($ldItems -join ",") + "]}"
  return @{ html = $html; ld = $ld }
}

function Page-Shell($d, [string]$lc, [string]$pageRel, [string]$title, [string]$metaDesc, [string]$active, [string]$body, [string[]]$jsonLds = @()) {
  $ui = $d.ui
  $rel = Rel-To-Root $lc $pageRel
  $canonical = Lang-Url $lc $pageRel
  $fullTitle = "$title | $($d.brand)"

  # Alternate hreflang tags (all available languages + x-default)
  $hreflang = @()
  foreach ($alt in $LANG_CODES) {
    if ($DATA.ContainsKey($alt)) {
      $hreflang += "  <link rel=`"alternate`" hreflang=`"$alt`" href=`"$(Lang-Url $alt $pageRel)`">"
    }
  }
  $hreflang += "  <link rel=`"alternate`" hreflang=`"x-default`" href=`"$(Lang-Url 'lv' $pageRel)`">"
  $hreflangHtml = $hreflang -join "`n"

  # Navigation links
  $navDefs = @(
    @("index.html", $ui.nav.home, "home"),
    @("tradicijas/index.html", $ui.nav.tradicijas, "tradicijas"),
    @("garigas-prakses.html", $ui.nav.prakses, "prakses"),
    @("ekadasi-kalendars.html", $ui.nav.ekadasi, "ekadasi"),
    @("glosarijs.html", $ui.nav.glosarijs, "glosarijs"),
    @("pieredzes.html", $ui.nav.pieredzes, "pieredzes"),
    @("veikals.html", $ui.nav.veikals, "veikals")
  )
  $navHtml = ($navDefs | ForEach-Object {
    $href = Href-To-Page $lc $lc $pageRel $_[0]
    $cls = if ($active -eq $_[2]) { "active" } else { "" }
    $cur = if ($active -eq $_[2]) { ' aria-current="page"' } else { "" }
    "<a href=`"$href`" class=`"$cls`"$cur>$(Esc $_[1])</a>"
  }) -join "`n        "
  $courseHref = Href-To-Page $lc $lc $pageRel "kurss.html"
  $cCls = if ($active -eq "kurss") { "active" } else { "" }
  $cCur = if ($active -eq "kurss") { ' aria-current="page"' } else { "" }
  $navHtml += "`n        <a href=`"$courseHref`" class=`"nav-course $cCls`"$cCur>$(Esc $ui.nav.kurss)</a>"

  # Language switcher (real links to matching page in LV / EN / RU)
  $langBtns = ($LANG_CODES | ForEach-Object {
    if ($DATA.ContainsKey($_)) {
      $u = Href-To-Page $_ $lc $pageRel $pageRel
      $cls = if ($_ -eq $lc) { "lang-btn active" } else { "lang-btn" }
      $code = $_.ToUpper()
      "<a href=`"$u`" class=`"$cls`" hreflang=`"$_`" lang=`"$_`" aria-label=`"$code`">$code</a>"
    }
  }) -join "`n        "

  # JSON-LD scripts
  $ldBlocks = ($jsonLds | Where-Object { $_ -and $_.Trim() -ne "" } | ForEach-Object {
    "  <script type=`"application/ld+json`">$_</script>"
  }) -join "`n"

  $homeHref = Href-To-Page $lc $lc $pageRel "index.html"
  $aboutHref = Href-To-Page $lc $lc $pageRel "par-projektu.html"
  $privHref = Href-To-Page $lc $lc $pageRel "privatuma-politika.html"
  $termsHref = Href-To-Page $lc $lc $pageRel "lietosanas-noteikumi.html"
  $contHref = Href-To-Page $lc $lc $pageRel "kontakti.html"

  $et = Esc $fullTitle
  $ed = Esc $metaDesc
  $ogImg = "$SITE_URL/assets/og-cover.png"

  $fbScript = if ($pageRel -eq "pieredzes.html" -or $pageRel -eq "kurss.html") { "`n  <script type=`"module`" src=`"${rel}assets/firebase-community.js`"></script>" } else { "" }
  return @"
<!DOCTYPE html>
<html lang="$lc" data-theme="dark">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>$et</title>
  <meta name="description" content="$ed">
  <meta name="robots" content="index, follow, max-image-preview:large">
  <meta property="og:title" content="$et">
  <meta property="og:description" content="$ed">
  <meta property="og:type" content="website">
  <meta property="og:url" content="$canonical">
  <meta property="og:site_name" content="$(Esc $d.brand)">
  <meta property="og:locale" content="$($d.ogLocale)">
  <meta property="og:image" content="$ogImg">
  <meta property="og:image:type" content="image/png">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="$et">
  <meta name="twitter:description" content="$ed">
  <meta name="twitter:image" content="$ogImg">
  <meta name="theme-color" content="#040b07">
  <link rel="icon" type="image/svg+xml" href="${rel}assets/icon.svg">
  <link rel="icon" type="image/png" sizes="192x192" href="${rel}assets/icon-192.png">
  <link rel="apple-touch-icon" sizes="180x180" href="${rel}assets/apple-touch-icon.png">
  <link rel="canonical" href="$canonical">
$hreflangHtml
  <link rel="manifest" href="${rel}manifest.json">
  <link rel="stylesheet" href="${rel}assets/styles.css">
$ldBlocks
</head>
<body>
  <a class="skip-link" href="#main-content">$(Esc $ui.skip)</a>
  <div class="bg-fx" aria-hidden="true">
    <div class="orb orb-1"></div>
    <div class="orb orb-2"></div>
    <div class="orb orb-3"></div>
  </div>
  <header class="site-header">
    <div class="container header-inner">
      <a href="$homeHref" class="brand"><span class="brand-mark" aria-hidden="true">&#10022;</span><span>$(Esc $d.brand)</span></a>
      <nav class="nav-links" id="navLinks" aria-label="$(Esc $ui.mainNavLabel)">
        $navHtml
      </nav>
      <div class="header-controls">
        $langBtns
        <button class="icon-btn" id="themeToggle" type="button" aria-label="$(Esc $ui.themeLabel)">&#9790;</button>
        <button class="icon-btn menu-toggle" id="menuToggle" type="button" aria-expanded="false" aria-controls="navLinks" aria-label="$(Esc $ui.menuLabel)">&#9776;</button>
      </div>
    </div>
  </header>
  <main class="container" id="main-content">
$body
    <aside class="disclaimer" role="note">
      <strong>$(Esc $ui.disclaimerTitle)</strong> $(Esc $ui.disclaimerText)
    </aside>
  </main>
  <footer class="site-footer">
    <div class="container footer-grid">
      <div><strong>&#10022; $(Esc $d.brand)</strong><br><small style="color:var(--text-muted)">$(Esc $d.brandSub)</small></div>
      <div class="footer-links">
        <a href="$aboutHref">$(Esc $ui.footer.about)</a>
        <a href="$privHref">$(Esc $ui.footer.privacy)</a>
        <a href="$termsHref">$(Esc $ui.footer.terms)</a>
        <a href="$contHref">$(Esc $ui.footer.contact)</a>
        <a href="$privHref#cookies">$(Esc $ui.footer.cookies)</a>
      </div>
      <small style="color:var(--text-muted)">$(Esc $ui.footer.rights)<br>$(if($lc -eq 'en'){'Influencer'}elseif($lc -eq 'ru'){[string]([char]0x0418+[char]0x043D+[char]0x0444+[char]0x043B+[char]0x044E+[char]0x0435+[char]0x043D+[char]0x0441+[char]0x0435+[char]0x0440)}else{'Influenceris'}): <strong>Gints Damalts</strong> &bull; <a href="mailto:info@clipagentstudio.eu" style="color:var(--accent);text-decoration:none">info@clipagentstudio.eu</a></small>
    </div>
  </footer>
  <div class="modal-backdrop" id="sosModal" role="dialog" aria-modal="true" aria-labelledby="sosModalTitle">
    <div class="modal-box">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
        <h3 id="sosModalTitle" style="margin:0">$(Esc $ui.sosTitle)</h3>
        <button class="icon-btn" id="sosCloseBtn" type="button" aria-label="$(Esc $ui.closeLabel)">&#10005;</button>
      </div>
      <p style="color:var(--text-muted)">$(Esc $ui.sosLead)</p>
      <div class="secret-box">
        <strong>1.</strong> $(Esc $ui.sosStep1)<br>
        <strong>2.</strong> $(Esc $ui.sosStep2)<br>
        <strong>3.</strong> $(Esc $ui.sosStep3)
      </div>
      <p id="sosBreathStatus" style="font-weight:700;color:var(--accent)"></p>
      <button class="btn btn-primary" id="sosBreathBtn" type="button">$(Esc $ui.sosStartBtn)</button>
    </div>
  </div>
  <script src="${rel}assets/site-config.js"></script>
  <script src="${rel}assets/app.js"></script>$fbScript
</body>
</html>
"@
}

# --- Generate All Pages for Each Available Language ---
$SITEMAP_PAGES = New-Object System.Collections.ArrayList

function Register-Page([string]$pageRel, [string]$priority = "0.8") {
  if (-not ($SITEMAP_PAGES | Where-Object { $_.path -eq $pageRel })) {
    [void]$SITEMAP_PAGES.Add([pscustomobject]@{ path = $pageRel; priority = $priority })
  }
}

$TOTAL_FILES = 0

foreach ($lc in $LANG_CODES) {
  if (-not $DATA.ContainsKey($lc)) { continue }
  $d = $DATA[$lc]
  $ui = $d.ui

  # Org + WebSite Schema
  $orgLd = "{`"@context`":`"https://schema.org`",`"@type`":`"Organization`",`"name`":`"$(JsonEsc $d.brand)`",`"url`":`"$(Lang-Url $lc 'index.html')`",`"logo`":`"$SITE_URL/assets/icon.svg`"}"
  $siteLd = "{`"@context`":`"https://schema.org`",`"@type`":`"WebSite`",`"name`":`"$(JsonEsc $d.brand)`",`"url`":`"$(Lang-Url $lc 'index.html')`",`"inLanguage`":`"$lc`"}"

  # ---------- 1. HOME ----------
  $h = $d.home
  $timerOpts = ($h.timerOpts | ForEach-Object {
    $sel = if ($_[0] -eq "24") { " selected" } else { "" }
    "<option value=`"$($_[0])`"$sel>$(Esc $_[1])</option>"
  }) -join "`n            "
  $cardMap = @{
    "tradIndex" = "tradicijas/index.html"
    "prakses"   = "garigas-prakses.html"
    "ekadasi"   = "ekadasi-kalendars.html"
    "glosarijs" = "glosarijs.html"
  }
  $homeCards = ($h.cards | ForEach-Object {
    $target = if ($cardMap.ContainsKey($_[0])) { $cardMap[$_[0]] } else { $_[0] }
    $href = Href-To-Page $lc $lc "index.html" $target
    "<a href=`"$href`" class=`"card`" style=`"text-decoration:none;color:inherit`"><span class=`"badge`">$(Esc $_[1])</span><h3 style=`"margin-top:10px`">$(Esc $_[2])</h3><p style=`"color:var(--text-muted);margin:0`">$(Esc $_[3])</p></a>"
  }) -join "`n        "
  $hourlyRows = ($h.hourlyRows | ForEach-Object {
    "<tr><td><strong>$(Esc $_[0])</strong></td><td>$(Esc $_[1])</td><td>$(Esc $_[2])</td></tr>"
  }) -join "`n          "
  $refeedCards = ($h.refeedSteps | ForEach-Object {
    "<div class=`"card`"><span class=`"badge`">$(Esc $_[0])</span><p style=`"margin:10px 0 0;color:var(--text-muted)`">$(Esc $_[1])</p></div>"
  }) -join "`n        "
  $q1Opts = ($h.quizQ1Opts | ForEach-Object { "<option value=`"$($_[0])`">$(Esc $_[1])</option>" }) -join ""
  $q2Opts = ($h.quizQ2Opts | ForEach-Object { "<option value=`"$($_[0])`">$(Esc $_[1])</option>" }) -join ""

  $homeBody = @"
    <section class="hero">
      <div>
        <div class="eyebrow">$(Esc $h.eyebrow)</div>
        <h1>$(Esc $h.h1Before)<span class="gradient-text">$(Esc $h.h1Accent)</span>$(Esc $h.h1After)</h1>
        <p class="lead">$(Esc $h.lead)</p>
        <div class="cta-row">
          <a href="$(Href-To-Page $lc $lc 'index.html' 'tradicijas/index.html')" class="btn btn-primary">$(Esc $h.cta1)</a>
          <a href="$(Href-To-Page $lc $lc 'index.html' 'garigas-prakses.html')" class="btn btn-ghost">$(Esc $h.cta2)</a>
          <button type="button" id="sosOpenBtn" class="btn btn-sos">$(Esc $ui.sosBtn)</button>
        </div>
      </div>
      <div class="card">
        <div class="badge" id="ekadasiCountdown">$(Esc $d.ekadasi.nextLabel)</div>
        <h2 style="margin-top:12px">$(Esc $h.timerTitle)</h2>
        <div class="timer-display" id="fastTimerDisplay">00:00:00</div>
        <p id="fastPhaseText" style="color:var(--text-muted);min-height:44px;margin:0 0 12px"></p>
        <div class="progress-track" style="margin-bottom:14px"><div class="progress-fill" id="fastProgressFill" style="width:0%"></div></div>
        <div style="display:flex;gap:8px;flex-wrap:wrap">
          <select id="fastTargetHours" style="flex:1;min-width:120px" aria-label="$(Esc $h.timerTitle)">
            $timerOpts
          </select>
          <button type="button" id="fastStartBtn" class="btn btn-primary">$(Esc $h.timerStart)</button>
          <button type="button" id="fastStopBtn" class="btn btn-ghost">$(Esc $h.timerStop)</button>
        </div>
      </div>
    </section>

    <section class="section">
      <div class="grid-4">
        $homeCards
      </div>
    </section>

    <section class="section">
      <h2>$(Esc $h.hourlyTitle)</h2>
      <p class="lead">$(Esc $h.hourlyLead)</p>
      <div class="table-wrap">
        <table>
          <thead><tr><th>$(Esc $h.hourlyHeaders[0])</th><th>$(Esc $h.hourlyHeaders[1])</th><th>$(Esc $h.hourlyHeaders[2])</th></tr></thead>
          <tbody>
          $hourlyRows
          </tbody>
        </table>
      </div>
    </section>

    $(Ad-Slot "articleTop" $ui.adLabel)

    <section class="section">
      <h2>$(Esc $h.refeedTitle)</h2>
      <p class="lead">$(Esc $h.refeedLead)</p>
      <div class="grid-3">
        $refeedCards
      </div>
    </section>

    <section class="section grid-2">
      <div class="card">
        <h2>$(Esc $h.electroTitle)</h2>
        <p style="color:var(--text-muted)">$(Esc $h.electroDesc)</p>
        <form id="electroForm" class="form-grid">
          <div><label for="electroWeight">$(Esc $h.electroLabel)</label><input type="number" id="electroWeight" min="35" max="200" value="75"></div>
          <button type="submit" class="btn btn-primary">$(Esc $h.electroBtn)</button>
        </form>
        <div id="electroResult" class="science-box" style="margin-top:14px">$(Esc $h.electroInit)</div>
      </div>
      <div class="card">
        <h2>$(Esc $h.quizTitle)</h2>
        <form id="traditionQuiz" class="form-grid">
          <div><label for="q1">$(Esc $h.quizQ1)</label><select id="q1" name="q1">$q1Opts</select></div>
          <div><label for="q2">$(Esc $h.quizQ2)</label><select id="q2" name="q2">$q2Opts</select></div>
          <button type="submit" class="btn btn-primary">$(Esc $h.quizBtn)</button>
        </form>
        <div id="quizResult"></div>
      </div>
    </section>

    <section class="section card">
      <h2>$(Esc $h.notesTitle)</h2>
      <textarea id="personalNotes" rows="4" aria-label="$(Esc $h.notesTitle)" placeholder="$(Esc $h.notesPlaceholder)"></textarea>
      <div style="margin-top:12px">
        <button type="button" id="exportArchiveJson" class="btn btn-ghost">$(Esc $h.notesExportBtn)</button>
      </div>
    </section>
"@
  Write-Utf8 (Page-File $lc "index.html") (Page-Shell $d $lc "index.html" $h.title $h.metaDesc "home" $homeBody @($orgLd, $siteLd))
  Register-Page "index.html" "1.0"
  $TOTAL_FILES++

  # ---------- 2. TRADITIONS INDEX ----------
  $tm = $d.traditionsMeta
  $bcIdx = Breadcrumb-Html $ui $lc "tradicijas/index.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "tradicijas/index.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ui.nav.tradicijas, "", (Lang-Url $lc "tradicijas/index.html"))
  )
  $tCards = ($d.traditions | ForEach-Object {
    $snip = if ($_.intro.Length -gt 145) { $_.intro.Substring(0, 145) + "..." } else { $_.intro }
    "<a href=`"$($_.slug).html`" class=`"card`" style=`"text-decoration:none;color:inherit`"><span class=`"badge`">$(Esc $tm.articleLabels.tradNum) #$($_.num) &bull; $(Esc $_.era)</span><h3 style=`"margin-top:10px`">$(Esc $_.title)</h3><p style=`"color:var(--text-muted);margin:0`">$(Esc $snip)</p></a>"
  }) -join "`n      "
  $mRows = ($d.traditions | ForEach-Object {
    "<tr><td>$($_.num)</td><td><a href=`"$($_.slug).html`" style=`"color:var(--accent);text-decoration:none`"><strong>$(Esc $_.title)</strong></a></td><td>$(Esc $_.region) ($(Esc $_.era))</td><td>$(Esc $_.duration)</td><td>$(Esc $_.focus)</td></tr>"
  }) -join "`n          "
  $tlItems = ($d.traditions | ForEach-Object {
    "<div class=`"timeline-item`"><span class=`"badge`">$(Esc $_.era)</span> <strong style=`"margin-left:8px`"><a href=`"$($_.slug).html`" style=`"color:var(--text);text-decoration:none`">$(Esc $_.title)</a></strong><p style=`"margin:6px 0 0;color:var(--text-muted)`">$(Esc $_.region) &mdash; $(Esc $_.focus)</p></div>"
  }) -join "`n        "

  $tradIdxBody = @"
    $($bcIdx.html)
    <div class="eyebrow">$(Esc $tm.eyebrow)</div>
    <h1><span class="gradient-text">$(Esc $tm.h1)</span></h1>
    <p class="lead">$(Esc $tm.lead)</p>
    <div class="grid-3">
      $tCards
    </div>
    $(Ad-Slot "articleTop" $ui.adLabel)
    <section class="section">
      <h2>$(Esc $tm.matrixTitle)</h2>
      <div class="table-wrap">
        <table data-sortable="true">
          <thead><tr><th data-sort="num">$(Esc $tm.matrixHeaders[0])</th><th data-sort="txt">$(Esc $tm.matrixHeaders[1])</th><th data-sort="txt">$(Esc $tm.matrixHeaders[2])</th><th data-sort="txt">$(Esc $tm.matrixHeaders[3])</th><th data-sort="txt">$(Esc $tm.matrixHeaders[4])</th></tr></thead>
          <tbody>
          $mRows
          </tbody>
        </table>
      </div>
    </section>
    <section class="section">
      <h2>$(Esc $tm.timelineTitle)</h2>
      <div class="timeline">
        $tlItems
      </div>
    </section>
"@
  Write-Utf8 (Page-File $lc "tradicijas/index.html") (Page-Shell $d $lc "tradicijas/index.html" $tm.title $tm.metaDesc "tradicijas" $tradIdxBody @($bcIdx.ld))
  Register-Page "tradicijas/index.html" "0.9"
  $TOTAL_FILES++

  # ---------- 3. 9 INDIVIDUAL TRADITION ARTICLES ----------
  $al = $tm.articleLabels
  for ($i = 0; $i -lt $d.traditions.Count; $i++) {
    $t = $d.traditions[$i]
    $pageRel = "tradicijas/$($t.slug).html"
    $canon = Lang-Url $lc $pageRel
    $readMin = Reading-Minutes @($t.intro, $t.deepDive, $t.secret, $t.science, ($t.practicalSteps -join " "))
    $readText = $al.readTime -replace '\{0\}', $readMin
    $bc = Breadcrumb-Html $ui $lc $pageRel @(
      @($ui.breadcrumbHome, (Href-To-Page $lc $lc $pageRel "index.html"), (Lang-Url $lc "index.html")),
      @($ui.nav.tradicijas, "index.html", (Lang-Url $lc "tradicijas/index.html")),
      @($t.title, "", $canon)
    )
    $stepsLi = ($t.practicalSteps | ForEach-Object { "<li>$(Esc $_)</li>" }) -join "`n          "
    $pracHref = (Href-To-Page $lc $lc $pageRel "garigas-prakses.html") + "#" + $t.relatedPracticeId
    $prevBtn = if ($i -gt 0) {
      $pt = $d.traditions[$i - 1]
      "<a class=`"btn btn-ghost`" href=`"$($pt.slug).html`">&larr; $(Esc $pt.title)</a>"
    } else {
      "<a class=`"btn btn-ghost`" href=`"index.html`">$(Esc $al.backAll)</a>"
    }
    $nextBtn = if ($i -lt ($d.traditions.Count - 1)) {
      $nt = $d.traditions[$i + 1]
      "<a class=`"btn btn-primary`" href=`"$($nt.slug).html`">$(Esc $nt.title) &rarr;</a>"
    } else {
      "<a class=`"btn btn-primary`" href=`"$(Href-To-Page $lc $lc $pageRel 'garigas-prakses.html')`">$(Esc $al.nextPractices)</a>"
    }
    $relCards = @()
    foreach ($off in @(1, 2, 3)) {
      $rt = $d.traditions[($i + $off) % $d.traditions.Count]
      $relCards += "<a href=`"$($rt.slug).html`" class=`"card`" style=`"padding:16px;text-decoration:none;color:inherit`"><span class=`"badge`">$(Esc $rt.era)</span><h3 style=`"margin-top:8px;font-size:1rem`">$(Esc $rt.title)</h3></a>"
    }
    $relHtml = $relCards -join "`n        "
    $artTitle = if ($t.title.Length -gt 60) { $t.title.Substring(0, 57) + "..." } else { $t.title }
    $artLd = "{`"@context`":`"https://schema.org`",`"@type`":`"Article`",`"headline`":`"$(JsonEsc $t.title)`",`"description`":`"$(JsonEsc $t.metaDesc)`",`"inLanguage`":`"$lc`",`"datePublished`":`"2026-12-23`",`"dateModified`":`"$BUILD_DATE`",`"author`":{`"@type`":`"Organization`",`"name`":`"$(JsonEsc $d.brand)`"},`"publisher`":{`"@type`":`"Organization`",`"name`":`"$(JsonEsc $d.brand)`",`"logo`":{`"@type`":`"ImageObject`",`"url`":`"$SITE_URL/assets/icon.svg`"}},`"mainEntityOfPage`":`"$canon`"}"

    $tBody = @"
    $($bc.html)
    <article class="card">
      <div class="eyebrow">$(Esc $al.tradNum) #$($t.num) $(Esc $al.of9) &bull; $(Esc $t.region)</div>
      <h1>$(Esc $t.title)</h1>
      <div class="article-meta">
        <span>$(Esc $t.era)</span>
        <span>&bull; $(Esc $t.duration)</span>
        <span>&bull; $(Esc $readText)</span>
        <span>&bull; $(Esc $ui.updatedLabel) $BUILD_DATE</span>
      </div>
      <div class="toc-box">
        <strong>$(Esc $ui.tocTitle)</strong>
        <ul class="toc-list">
          <li><a href="#overview">$(Esc $al.tocOverview)</a></li>
          <li><a href="#secret">$(Esc $al.tocSecret)</a></li>
          <li><a href="#science">$(Esc $al.tocScience)</a></li>
          <li><a href="#practice">$(Esc $al.tocPractice)</a></li>
        </ul>
      </div>
      <section id="overview">
        <p class="lead">$(Esc $t.intro)</p>
        <p>$(Esc $t.deepDive)</p>
      </section>
      $(Ad-Slot "articleTop" $ui.adLabel)
      <section id="secret">
        <div class="secret-box"><strong>$(Esc $al.secretLabel)</strong> $(Esc $t.secret)</div>
        <div class="quote-box">$(Esc $t.quote)</div>
      </section>
      <section id="science">
        <div class="science-box"><strong>$(Esc $al.scienceLabel)</strong> $(Esc $t.science)</div>
      </section>
      <section id="practice" style="margin-top:20px">
        <h2>$(Esc $al.practiceHeading)</h2>
        <ol>
          $stepsLi
        </ol>
        <a href="$pracHref" class="btn btn-ghost">$(Esc $al.relatedPracticeBtn)</a>
      </section>
      $(Share-Bar $ui $canon $t.title)
    </article>
    $(Ad-Slot "articleBottom" $ui.adLabel)
    <div style="display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;margin-top:22px">$prevBtn $nextBtn</div>
    <section class="section">
      <h2>$(Esc $al.relatedTitle)</h2>
      <div class="grid-3">
        $relHtml
      </div>
    </section>
"@
    Write-Utf8 (Page-File $lc $pageRel) (Page-Shell $d $lc $pageRel $artTitle $t.metaDesc "tradicijas" $tBody @($bc.ld, $artLd))
    Register-Page $pageRel "0.8"
    $TOTAL_FILES++
  }

  # ---------- 4. SPIRITUAL PRACTICES ----------
  $pm = $d.practicesMeta
  $bcPr = Breadcrumb-Html $ui $lc "garigas-prakses.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "garigas-prakses.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ui.nav.prakses, "", (Lang-Url $lc "garigas-prakses.html"))
  )
  $tModes = ($pm.timerModes | ForEach-Object { "<option value=`"$($_[0])`">$(Esc $_[1])</option>" }) -join "`n          "
  $pracCards = ($d.practices | ForEach-Object {
    $lis = ($_.techs | ForEach-Object { "<li><strong>$(Esc $_[0]):</strong> $(Esc $_[1])</li>" }) -join "`n          "
    $shareUrl = (Lang-Url $lc "garigas-prakses.html") + "#" + $_.id
    @"
      <article class="card" id="$($_.id)">
        <div style="display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap">
          <span class="badge">$(Esc $pm.practiceBadge) #$($_.num)</span>
          <button class="btn btn-ghost" type="button" onclick="window.launchPracticeMode('$($_.mode)')">$(Esc $pm.launchBtn)</button>
        </div>
        <h2 style="margin-top:10px">$(Esc $_.title)</h2>
        <p style="color:var(--text-muted)">$(Esc $_.intro)</p>
        <div class="secret-box"><strong>$(Esc $pm.secretLabel)</strong> $(Esc $_.secret)</div>
        <h3>$(Esc $pm.techHeading)</h3>
        <ol>
          $lis
        </ol>
        <div class="science-box"><strong>$(Esc $pm.synergyLabel)</strong> $(Esc $_.synergy)</div>
        $(Share-Bar $ui $shareUrl $_.title)
      </article>
"@
  }) -join "`n"
  $pracBody = @"
    $($bcPr.html)
    <div class="eyebrow">$(Esc $pm.eyebrow)</div>
    <h1><span class="gradient-text">$(Esc $pm.h1)</span></h1>
    <p class="lead">$(Esc $pm.lead)</p>
    <section class="card" id="breathTimerSection" style="text-align:center;margin-bottom:26px">
      <h2>$(Esc $pm.timerHeading)</h2>
      <div style="max-width:440px;margin:0 auto 10px">
        <select id="breathMode" aria-label="$(Esc $pm.timerHeading)">
          $tModes
        </select>
      </div>
      <div class="breath-orb" id="breathOrb"><span id="breathLabel">&#10022;</span></div>
      <div class="timer-display" id="breathElapsed">00:00</div>
      <div class="cta-row" style="justify-content:center">
        <button class="btn btn-primary" id="breathStartBtn" type="button">$(Esc $pm.startBtn)</button>
        <button class="btn btn-ghost" id="breathStopBtn" type="button">$(Esc $pm.stopBtn)</button>
      </div>
    </section>
    <div class="form-grid" style="gap:20px">
$pracCards
    </div>
"@
  Write-Utf8 (Page-File $lc "garigas-prakses.html") (Page-Shell $d $lc "garigas-prakses.html" $pm.title $pm.metaDesc "prakses" $pracBody @($bcPr.ld))
  Register-Page "garigas-prakses.html" "0.9"
  $TOTAL_FILES++

  # ---------- 5. EKADASHI CALENDAR (Pre-rendered 2027 Astronomical Data) ----------
  $ek = $d.ekadasi
  $bcEk = Breadcrumb-Html $ui $lc "ekadasi-kalendars.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "ekadasi-kalendars.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ui.nav.ekadasi, "", (Lang-Url $lc "ekadasi-kalendars.html"))
  )
  $guideCards = ($ek.guideCards | ForEach-Object {
    "<div class=`"card`"><h3>$(Esc $_[0])</h3><p style=`"margin:0;color:var(--text-muted)`">$(Esc $_[1])</p></div>"
  }) -join "`n      "
  $ekRows = ($EK_2027 | ForEach-Object {
    $dStr = Local-FmtDate $_.Date $lc
    $dayStr = Local-DayName $_.Date $lc
    $phaseStr = if ($_.Paksha -eq "shukla") { $ek.phaseShukla } else { $ek.phaseKrishna }
    $pDateStr = Local-FmtDate $_.ParanaDate $lc
    $paranaTxt = ($ek.paranaFmt -replace '\{0\}', $pDateStr) -replace '\{1\}', $_.ParanaSunrise
    "<tr><td><strong>$(Esc $dStr)</strong></td><td>$(Esc $dayStr)</td><td><span class=`"badge`">$(Esc $phaseStr)</span></td><td>$(Esc $paranaTxt)</td></tr>"
  }) -join "`n          "
  $mpRows = ($MP_2027 | ForEach-Object {
    $riga = ConvertTo-Riga $_.Utc
    $dStr = Local-FmtDate $riga $lc
    $tStr = $riga.ToString("HH:mm")
    $pLbl = if ($_.Type -eq "new") { $ek.newMoon } else { $ek.fullMoon }
    "<tr><td><strong>$(Esc $dStr)</strong></td><td>$(Esc $pLbl)</td><td>$tStr</td></tr>"
  }) -join "`n          "
  $faqHtml = ($ek.faqs | ForEach-Object {
    "<details><summary>$(Esc $_[0])</summary><p style=`"color:var(--text-muted);margin:10px 0 0`">$(Esc $_[1])</p></details>"
  }) -join "`n      "
  $faqLdItems = ($ek.faqs | ForEach-Object {
    "{`"@type`":`"Question`",`"name`":`"$(JsonEsc $_[0])`",`"acceptedAnswer`":{`"@type`":`"Answer`",`"text`":`"$(JsonEsc $_[1])`"}}"
  }) -join ","
  $faqLd = "{`"@context`":`"https://schema.org`",`"@type`":`"FAQPage`",`"mainEntity`":[$faqLdItems]}"

  $ekBody = @"
    $($bcEk.html)
    <div class="eyebrow">$(Esc $ek.eyebrow)</div>
    <h1><span class="gradient-text">$(Esc $ek.h1)</span></h1>
    <p class="lead">$(Esc $ek.lead)</p>
    <div class="card" style="margin-bottom:24px;display:flex;justify-content:space-between;align-items:center;gap:16px;flex-wrap:wrap">
      <div>
        <h2 id="ekadasiCountdown" style="margin:0 0 6px">$(Esc $ek.nextLabel)</h2>
        <p style="margin:0;color:var(--text-muted)">$(Esc $ek.icsNote)</p>
      </div>
      <button class="btn btn-primary" id="ekadasiIcsBtn" type="button" data-ics-title="$(Esc $ek.icsTitle)">$(Esc $ek.icsBtn)</button>
    </div>
    <section class="section">
      <h2>$(Esc $ek.guideTitle)</h2>
      <div class="grid-3">
      $guideCards
      </div>
    </section>
    $(Ad-Slot "calendarMid" $ui.adLabel)
    <section class="section">
      <h2>$(Esc $ek.tableTitle)</h2>
      <div class="table-wrap">
        <table>
          <thead><tr><th>$(Esc $ek.tableHeaders[0])</th><th>$(Esc $ek.tableHeaders[1])</th><th>$(Esc $ek.tableHeaders[2])</th><th>$(Esc $ek.tableHeaders[3])</th></tr></thead>
          <tbody>
          $ekRows
          </tbody>
        </table>
      </div>
      <p style="font-size:0.86rem;color:var(--text-muted);margin-top:10px">$(Esc $ek.calcNote)</p>
    </section>
    <section class="section">
      <h2>$(Esc $ek.moonTitle)</h2>
      <div class="table-wrap">
        <table>
          <thead><tr><th>$(Esc $ek.moonHeaders[0])</th><th>$(Esc $ek.moonHeaders[1])</th><th>$(Esc $ek.moonHeaders[2])</th></tr></thead>
          <tbody>
          $mpRows
          </tbody>
        </table>
      </div>
    </section>
    <section class="section">
      <h2>$(Esc $ek.faqTitle)</h2>
      $faqHtml
    </section>
"@
  Write-Utf8 (Page-File $lc "ekadasi-kalendars.html") (Page-Shell $d $lc "ekadasi-kalendars.html" $ek.title $ek.metaDesc "ekadasi" $ekBody @($bcEk.ld, $faqLd))
  Register-Page "ekadasi-kalendars.html" "0.95"
  $TOTAL_FILES++

  # ---------- 6. GLOSSARY ----------
  $gm = $d.glossaryMeta
  $bcGl = Breadcrumb-Html $ui $lc "glosarijs.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "glosarijs.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ui.nav.glosarijs, "", (Lang-Url $lc "glosarijs.html"))
  )
  $glCards = ($d.glossary | ForEach-Object {
    "<div class=`"card glossary-item`"><h3>$(Esc $_[0])</h3><p style=`"margin:0;color:var(--text-muted)`">$(Esc $_[1])</p></div>"
  }) -join "`n      "
  $glBody = @"
    $($bcGl.html)
    <div class="eyebrow">$(Esc $gm.eyebrow)</div>
    <h1><span class="gradient-text">$(Esc $gm.h1)</span></h1>
    <p class="lead">$(Esc $gm.lead)</p>
    <div style="max-width:500px;margin-bottom:22px">
      <input type="search" id="glossarySearch" aria-label="$(Esc $gm.searchPlaceholder)" placeholder="$(Esc $gm.searchPlaceholder)">
    </div>
    <div class="grid-2">
      $glCards
    </div>
"@
  Write-Utf8 (Page-File $lc "glosarijs.html") (Page-Shell $d $lc "glosarijs.html" $gm.title $gm.metaDesc "glosarijs" $glBody @($bcGl.ld))
  Register-Page "glosarijs.html" "0.8"
  $TOTAL_FILES++

  # ---------- 7. EXPERIENCES ----------
  $ex = $d.experiences
  $bcEx = Breadcrumb-Html $ui $lc "pieredzes.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "pieredzes.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ui.nav.pieredzes, "", (Lang-Url $lc "pieredzes.html"))
  )
  $exTypes = ($ex.types | ForEach-Object { "<option>$(Esc $_)</option>" }) -join ""
  $curCards = ($ex.curated | ForEach-Object {
    "<article class=`"card`"><div style=`"display:flex;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-bottom:8px`"><strong>$(Esc $_[0])</strong><span class=`"badge`">$(Esc $_[1])</span></div><p style=`"margin:0;color:var(--text-muted)`">$(Esc $_[2])</p></article>"
  }) -join "`n      "
  $exBody = @"
    $($bcEx.html)
    <div class="eyebrow">$(Esc $ex.eyebrow)</div>
    <h1><span class="gradient-text">$(Esc $ex.h1)</span></h1>
    <p class="lead">$(Esc $ex.lead)</p>
    <div class="grid-2" style="margin-bottom:28px">
      <div class="card">
        <h2>$(Esc $ex.formTitle)</h2>
        <p style="color:var(--text-muted);font-size:0.9rem">$(Esc $ex.formNote)</p>
        <form id="expForm" class="form-grid">
          <div><label for="expAuthor">$(Esc $ex.authorLabel)</label><input id="expAuthor" required placeholder="$(Esc $ex.authorPh)"></div>
          <div><label for="expType">$(Esc $ex.typeLabel)</label><select id="expType">$exTypes</select></div>
          <div><label for="expText">$(Esc $ex.textLabel)</label><textarea id="expText" rows="4" required placeholder="$(Esc $ex.textPh)"></textarea></div>
          <button type="submit" class="btn btn-primary">$(Esc $ex.submitBtn)</button>
        </form>
      </div>
      <div class="card">
        <span class="badge">$(Esc $ex.tgBadge)</span>
        <h2 style="margin-top:10px">$(Esc $ex.tgTitle)</h2>
        <p style="color:var(--text-muted)">$(Esc $ex.tgDesc)</p>
        <a href="https://t.me/nedaudzvairakgaismas" id="telegramLink" target="_blank" rel="noopener noreferrer" class="btn btn-primary">$(Esc $ex.tgBtn)</a>
      </div>
    </div>
    <section class="section">
      <h2>$(Esc $ex.curatedTitle)</h2>
      <p style="color:var(--text-muted);font-size:0.9rem;margin-top:-6px">$(Esc $ex.curatedNote)</p>
      <div class="grid-2">
      $curCards
      </div>
    </section>
    <section class="section">
      <h2>$(Esc $ex.userTitle)</h2>
      <div class="grid-2" id="userExpList"></div>
    </section>
"@
  Write-Utf8 (Page-File $lc "pieredzes.html") (Page-Shell $d $lc "pieredzes.html" $ex.title $ex.metaDesc "pieredzes" $exBody @($bcEx.ld))
  Register-Page "pieredzes.html" "0.75"
  $TOTAL_FILES++

  # ---------- 8. COURSE (No Ads!) ----------
  $co = $d.course
  $bcCo = Breadcrumb-Html $ui $lc "kurss.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "kurss.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ui.nav.kurss, "", (Lang-Url $lc "kurss.html"))
  )
  $benCards = ($co.benefits | ForEach-Object {
    "<div class=`"card`"><h3>$(Esc $_[0])</h3><p style=`"margin:0;color:var(--text-muted)`">$(Esc $_[1])</p></div>"
  }) -join "`n      "
  $tierCards = @()
  for ($ti = 0; $ti -lt $co.tiers.Count; $ti++) {
    $tr = $co.tiers[$ti]
    $bdr = if ($ti -eq 1) { ' style="border-color:var(--border-strong)"' } else { "" }
    $tierCards += "<div class=`"card`"$bdr><span class=`"badge`">$(Esc $tr[0])</span><h2 style=`"margin-top:10px`">$(Esc $tr[1])</h2><p style=`"color:var(--text-muted);margin:0`">$(Esc $tr[2])</p></div>"
  }
  $tiersHtml = $tierCards -join "`n      "
  $modHtml = @()
  for ($mi = 0; $mi -lt $co.modules.Count; $mi++) {
    $op = if ($mi -eq 0) { " open" } else { "" }
    $modHtml += "<details$op><summary>$(Esc $co.modules[$mi][0])</summary><p style=`"color:var(--text-muted);margin:10px 0 0`">$(Esc $co.modules[$mi][1])</p></details>"
  }
  $coFaqs = ($co.faqs | ForEach-Object {
    "<details><summary>$(Esc $_[0])</summary><p style=`"color:var(--text-muted);margin:10px 0 0`">$(Esc $_[1])</p></details>"
  }) -join "`n        "
  $planOpts = ($co.planOpts | ForEach-Object { "<option>$(Esc $_)</option>" }) -join ""
  $courseLd = "{`"@context`":`"https://schema.org`",`"@type`":`"Course`",`"name`":`"$(JsonEsc $co.h1)`",`"description`":`"$(JsonEsc $co.metaDesc)`",`"inLanguage`":`"$lc`",`"provider`":{`"@type`":`"Organization`",`"name`":`"$(JsonEsc $d.brand)`",`"sameAs`":`"$SITE_URL`"}}"

  $coBody = @"
    $($bcCo.html)
    <div class="eyebrow">$(Esc $co.eyebrow)</div>
    <h1><span class="gradient-text">$(Esc $co.h1)</span></h1>
    <p class="lead">$(Esc $co.lead)</p>
    <div class="grid-3" style="margin-bottom:28px">
      $tiersHtml
    </div>
    <section class="section">
      <h2>$(Esc $co.benefitsTitle)</h2>
      <div class="grid-3">
      $benCards
      </div>
    </section>
    <section class="section grid-2">
      <div class="card">
        <h2>$(Esc $co.modulesTitle)</h2>
        $($modHtml -join "`n        ")
        <h2 style="margin-top:26px">$(Esc $co.faqTitle)</h2>
        $coFaqs
      </div>
      <div class="card">
        <h2>$(Esc $co.formTitle)</h2>
        <p style="color:var(--text-muted)">$(Esc $co.formSub)</p>
        <form id="mailtoCourseForm" class="form-grid" data-subject="$(Esc $co.mailSubject)">
          <div><label for="wlName">$(Esc $co.nameLabel)</label><input id="wlName" required></div>
          <div><label for="wlEmail">$(Esc $co.emailLabel)</label><input id="wlEmail" type="email" required></div>
          <div><label for="wlPlan">$(Esc $co.planLabel)</label><select id="wlPlan">$planOpts</select></div>
          <div><label for="wlQuestion">$(Esc $co.qLabel)</label><textarea id="wlQuestion" rows="3"></textarea></div>
          <button type="submit" class="btn btn-primary">$(Esc $co.submitBtn)</button>
        </form>
        <p id="waitlistMsg" style="color:var(--accent);font-weight:700;margin-top:10px"></p>
      </div>
    </section>
"@
  Write-Utf8 (Page-File $lc "kurss.html") (Page-Shell $d $lc "kurss.html" $co.title $co.metaDesc "kurss" $coBody @($bcCo.ld, $courseLd))
  Register-Page "kurss.html" "0.8"
  $TOTAL_FILES++

  # ---------- 9. SHOP (No Ads!) ----------
  $sh = $d.shop
  $bcSh = Breadcrumb-Html $ui $lc "veikals.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "veikals.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ui.nav.veikals, "", (Lang-Url $lc "veikals.html"))
  )
  $shCards = ($sh.items | ForEach-Object {
    "<div class=`"card`"><span class=`"badge`">$(Esc $_[0])</span><h3 style=`"margin-top:10px`">$(Esc $_[1])</h3><p style=`"color:var(--text-muted)`">$(Esc $_[2])</p><div style=`"display:flex;justify-content:space-between;align-items:center;margin-top:12px`"><strong>$(Esc $_[3])</strong><span class=`"badge`">$(Esc $sh.soonLabel)</span></div></div>"
  }) -join "`n      "
  $shBody = @"
    $($bcSh.html)
    <div class="eyebrow">$(Esc $sh.eyebrow)</div>
    <h1><span class="gradient-text">$(Esc $sh.h1)</span></h1>
    <p class="lead">$(Esc $sh.lead)</p>
    <div class="grid-3">
      $shCards
    </div>
"@
  Write-Utf8 (Page-File $lc "veikals.html") (Page-Shell $d $lc "veikals.html" $sh.title $sh.metaDesc "veikals" $shBody @($bcSh.ld))
  Register-Page "veikals.html" "0.6"
  $TOTAL_FILES++

  # ---------- 10. LEGAL / E-E-A-T FOOTER PAGES ----------
  $legalMap = @(
    @("privatuma-politika.html", $d.legal.privacy),
    @("lietosanas-noteikumi.html", $d.legal.terms),
    @("par-projektu.html", $d.legal.about)
  )
  foreach ($lm in $legalMap) {
    $fname = $lm[0]; $obj = $lm[1]
    $bcL = Breadcrumb-Html $ui $lc $fname @(
      @($ui.breadcrumbHome, (Href-To-Page $lc $lc $fname "index.html"), (Lang-Url $lc "index.html")),
      @($obj.h1, "", (Lang-Url $lc $fname))
    )
    $secs = ($obj.sections | ForEach-Object {
      $idAttr = if ($fname -eq "privatuma-politika.html" -and $_[0] -match "2\.|3\.") { ' id="cookies"' } else { "" }
      "<section$idAttr style=`"margin-top:20px`"><h2>$(Esc $_[0])</h2><p style=`"color:var(--text-muted)`">$(Esc $_[1])</p></section>"
    }) -join "`n      "
    $lBody = @"
    $($bcL.html)
    <article class="card">
      <h1>$(Esc $obj.h1)</h1>
      <div class="article-meta"><span>$(Esc $ui.updatedLabel) $BUILD_DATE</span></div>
      $secs
    </article>
"@
    Write-Utf8 (Page-File $lc $fname) (Page-Shell $d $lc $fname $obj.title $obj.metaDesc "" $lBody @($bcL.ld))
    Register-Page $fname "0.4"
    $TOTAL_FILES++
  }

  # ---------- 11. CONTACT PAGE ----------
  $ct = $d.legal.contact
  $bcCt = Breadcrumb-Html $ui $lc "kontakti.html" @(
    @($ui.breadcrumbHome, (Href-To-Page $lc $lc "kontakti.html" "index.html"), (Lang-Url $lc "index.html")),
    @($ct.h1, "", (Lang-Url $lc "kontakti.html"))
  )
  $ctBody = @"
    $($bcCt.html)
    <div class="grid-2">
      <article class="card">
        <h1>$(Esc $ct.h1)</h1>
        <p class="lead">$(Esc $ct.lead)</p>
        <div class="secret-box">
          <strong>$(Esc $ct.emailLabel)</strong> <a id="contactEmailLink" href="mailto:info@clipagentstudio.eu" style="color:var(--accent)">info@clipagentstudio.eu</a><br>
          <span style="color:var(--text-muted);font-size:0.9rem">$(Esc $ct.hoursLabel)</span>
        </div>
      </article>
      <div class="card">
        <h2>$(Esc $ct.formTitle)</h2>
        <form id="contactForm" class="form-grid" data-subject="$(Esc $ct.mailSubject)">
          <div><label for="ctName">$(Esc $ct.nameField)</label><input id="ctName" required></div>
          <div><label for="ctEmail">$(Esc $ct.emailField)</label><input id="ctEmail" type="email" required></div>
          <div><label for="ctMsg">$(Esc $ct.msgField)</label><textarea id="ctMsg" rows="4" required></textarea></div>
          <button type="submit" class="btn btn-primary">$(Esc $ct.sendBtn)</button>
        </form>
        <p id="contactFormMsg" style="color:var(--accent);font-weight:700;margin-top:10px"></p>
      </div>
    </div>
"@
  Write-Utf8 (Page-File $lc "kontakti.html") (Page-Shell $d $lc "kontakti.html" $ct.title $ct.metaDesc "" $ctBody @($bcCt.ld))
  Register-Page "kontakti.html" "0.4"
  $TOTAL_FILES++
}

# --- PWA Manifest, Service Worker, robots.txt, ads.txt, sitemap.xml ---
$manifest = @"
{
  "name": "Nedaudz vairak gaismas",
  "short_name": "Gaismas",
  "description": "9 ancient fasting traditions, breathing timer and Ekadashi 2027 calendar (LV / EN / RU).",
  "start_url": "/index.html",
  "display": "standalone",
  "background_color": "#040b07",
  "theme_color": "#a3ff3e",
  "lang": "lv",
  "icons": [
    { "src": "/assets/icon-192.png", "sizes": "192x192", "type": "image/png", "purpose": "any maskable" },
    { "src": "/assets/icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any maskable" },
    { "src": "/assets/icon.svg", "sizes": "any", "type": "image/svg+xml" }
  ]
}
"@
Write-Utf8 "manifest.json" $manifest

$sw = @'
const CACHE = 'nvg-v3';
const CORE = ['/', '/index.html', '/assets/styles.css', '/assets/app.js', '/assets/site-config.js', '/assets/icon.svg', '/assets/icon-192.png'];
self.addEventListener('install', e => e.waitUntil(caches.open(CACHE).then(c => c.addAll(CORE))));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k))))));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  e.respondWith(caches.match(e.request).then(r => r || fetch(e.request)));
});
'@
Write-Utf8 "sw.js" $sw

Write-Utf8 "robots.txt" "User-agent: *`nAllow: /`nSitemap: $SITE_URL/sitemap.xml`n"
Write-Utf8 "ads.txt" "# Replace with your Google AdSense publisher line after approval:`n# google.com, pub-0000000000000000, DIRECT, f08c47fec0942fa0`n"

# Multilingual Sitemap with xhtml:link alternates
$smUrls = New-Object System.Collections.ArrayList
foreach ($sp in $SITEMAP_PAGES) {
  $alts = ($LANG_CODES | Where-Object { $DATA.ContainsKey($_) } | ForEach-Object {
    "    <xhtml:link rel=`"alternate`" hreflang=`"$_`" href=`"$(Lang-Url $_ $sp.path)`"/>"
  }) -join "`n"
  $alts += "`n    <xhtml:link rel=`"alternate`" hreflang=`"x-default`" href=`"$(Lang-Url 'lv' $sp.path)`"/>"
  foreach ($lc in $LANG_CODES) {
    if (-not $DATA.ContainsKey($lc)) { continue }
    $loc = Lang-Url $lc $sp.path
    [void]$smUrls.Add("  <url>`n    <loc>$loc</loc>`n    <lastmod>$BUILD_DATE</lastmod>`n    <priority>$($sp.priority)</priority>`n$alts`n  </url>")
  }
}
$sitemap = "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<urlset xmlns=`"http://www.sitemaps.org/schemas/sitemap/0.9`" xmlns:xhtml=`"http://www.w3.org/1999/xhtml`">`n" + ($smUrls -join "`n") + "`n</urlset>`n"
Write-Utf8 "sitemap.xml" $sitemap

$activeLangs = ($LANG_CODES | Where-Object { $DATA.ContainsKey($_) }) -join ","
Write-Output "BUILD OK | Languages: $activeLangs | HTML pages: $TOTAL_FILES | Ekadashi 2027: $($EK_2027.Count) | Moon phases 2027: $($MP_2027.Count)"
