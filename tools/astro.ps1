# Astronomical helpers (ASCII only): Sun/Moon longitude (Meeus), tithi, sunrise for Riga, moon phases.
$script:DEG = [Math]::PI / 180.0
$script:RIGA_LAT = 56.9496
$script:RIGA_LON = 24.1052
$script:RIGA_TZ = [TimeZoneInfo]::FindSystemTimeZoneById("FLE Standard Time")

function Norm360([double]$x) { $r = $x % 360.0; if ($r -lt 0) { $r += 360.0 }; return $r }

function Get-JD([DateTime]$utc) {
  # Julian Day (UT) from a UTC DateTime
  return ($utc - [DateTime]::new(2000, 1, 1, 12, 0, 0, [DateTimeKind]::Utc)).TotalDays + 2451545.0
}

# Moon periodic terms: D, M, M', F, coefficient (1e-6 deg)
$script:MOON_TERMS = @(
  @(0,0,1,0,6288774),@(2,0,-1,0,1274027),@(2,0,0,0,658314),@(0,0,2,0,213618),@(0,1,0,0,-185116),
  @(0,0,0,2,-114332),@(2,0,-2,0,58793),@(2,-1,-1,0,57066),@(2,0,1,0,53322),@(2,-1,0,0,45758),
  @(0,1,-1,0,-40923),@(1,0,0,0,-34720),@(0,1,1,0,-30383),@(2,0,0,-2,15327),@(0,0,1,2,-12528),
  @(0,0,1,-2,10980),@(4,0,-1,0,10675),@(0,0,3,0,10034),@(4,0,-2,0,8548),@(2,1,-1,0,-7888),
  @(2,1,0,0,-6766),@(1,0,-1,0,-5163),@(1,1,0,0,4987),@(2,-1,1,0,4036),@(2,0,2,0,3994),
  @(4,0,0,0,3861),@(2,0,-3,0,3665),@(0,1,-2,0,-2689),@(2,0,-1,2,-2602),@(2,-1,-2,0,2390),
  @(1,0,1,0,-2348),@(2,-2,0,0,2236),@(0,1,2,0,-2120),@(0,2,0,0,-2069),@(2,-2,-1,0,2048),
  @(2,0,1,-2,-1773),@(2,0,0,2,-1595),@(4,-1,-1,0,1215),@(0,0,2,2,-1110),@(3,0,-1,0,-892),
  @(2,1,1,0,-810),@(4,-1,-2,0,759),@(0,2,-1,0,-713),@(2,2,-1,0,-700),@(2,1,-2,0,691),
  @(2,-1,0,-2,596),@(4,0,1,0,549),@(0,0,4,0,537),@(4,-1,0,0,520),@(1,0,-2,0,-487),
  @(2,1,0,-2,-399),@(0,0,2,-2,-381),@(1,1,1,0,351),@(3,0,-2,0,-340),@(4,0,-3,0,330),
  @(2,-1,2,0,327),@(0,2,1,0,-323),@(1,1,-1,0,299),@(2,0,3,0,294)
)

function Get-Elongation([DateTime]$utc) {
  # Moon longitude minus apparent Sun longitude (deg, 0..360). Nutation cancels out.
  $jdTT = (Get-JD $utc) + 70.0 / 86400.0
  $T = ($jdTT - 2451545.0) / 36525.0
  $T2 = $T * $T; $T3 = $T2 * $T; $T4 = $T3 * $T
  $Lp = 218.3164477 + 481267.88123421 * $T - 0.0015786 * $T2 + $T3 / 538841.0 - $T4 / 65194000.0
  $D  = 297.8501921 + 445267.1114034 * $T - 0.0018819 * $T2 + $T3 / 545868.0 - $T4 / 113065000.0
  $M  = 357.5291092 + 35999.0502909 * $T - 0.0001536 * $T2 + $T3 / 24490000.0
  $Mp = 134.9633964 + 477198.8675055 * $T + 0.0087414 * $T2 + $T3 / 69699.0 - $T4 / 14712000.0
  $F  = 93.2720950 + 483202.0175233 * $T - 0.0036539 * $T2 - $T3 / 3526000.0 + $T4 / 863310000.0
  $E = 1.0 - 0.002516 * $T - 0.0000074 * $T2
  $A1 = 119.75 + 131.849 * $T
  $A2 = 53.09 + 479264.290 * $T
  $sum = 0.0
  foreach ($term in $script:MOON_TERMS) {
    $arg = ($term[0] * $D + $term[1] * $M + $term[2] * $Mp + $term[3] * $F) * $script:DEG
    $c = [double]$term[4]
    $am = [Math]::Abs($term[1])
    if ($am -eq 1) { $c *= $E } elseif ($am -eq 2) { $c *= $E * $E }
    $sum += $c * [Math]::Sin($arg)
  }
  $sum += 3958.0 * [Math]::Sin($A1 * $script:DEG) + 1962.0 * [Math]::Sin(($Lp - $F) * $script:DEG) + 318.0 * [Math]::Sin($A2 * $script:DEG)
  $moonLon = $Lp + $sum / 1000000.0

  $L0 = 280.46646 + 36000.76983 * $T + 0.0003032 * $T2
  $Ms = (357.52911 + 35999.05029 * $T - 0.0001537 * $T2) * $script:DEG
  $C = (1.914602 - 0.004817 * $T - 0.000014 * $T2) * [Math]::Sin($Ms) + (0.019993 - 0.000101 * $T) * [Math]::Sin(2 * $Ms) + 0.000289 * [Math]::Sin(3 * $Ms)
  $sunLon = $L0 + $C - 0.00569
  return (Norm360 ($moonLon - $sunLon))
}

function Get-Tithi([DateTime]$utc) { return [int][Math]::Floor((Get-Elongation $utc) / 12.0) + 1 }

function Get-SunriseUtc([DateTime]$localDate) {
  # NOAA approximation (+-2 min). $localDate = calendar date in Riga.
  $doy = $localDate.DayOfYear
  $daysInYear = if ([DateTime]::IsLeapYear($localDate.Year)) { 366 } else { 365 }
  $g = 2 * [Math]::PI / $daysInYear * ($doy - 1 + (7 - 12) / 24.0)
  $eqt = 229.18 * (0.000075 + 0.001868 * [Math]::Cos($g) - 0.032077 * [Math]::Sin($g) - 0.014615 * [Math]::Cos(2 * $g) - 0.040849 * [Math]::Sin(2 * $g))
  $decl = 0.006918 - 0.399912 * [Math]::Cos($g) + 0.070257 * [Math]::Sin($g) - 0.006758 * [Math]::Cos(2 * $g) + 0.000907 * [Math]::Sin(2 * $g) - 0.002697 * [Math]::Cos(3 * $g) + 0.00148 * [Math]::Sin(3 * $g)
  $lat = $script:RIGA_LAT * $script:DEG
  $cosHa = [Math]::Cos(90.833 * $script:DEG) / ([Math]::Cos($lat) * [Math]::Cos($decl)) - [Math]::Tan($lat) * [Math]::Tan($decl)
  $cosHa = [Math]::Max(-1.0, [Math]::Min(1.0, $cosHa))
  $haDeg = [Math]::Acos($cosHa) / $script:DEG
  $minutesUtc = 720 - 4 * ($script:RIGA_LON + $haDeg) - $eqt
  $base = [DateTime]::new($localDate.Year, $localDate.Month, $localDate.Day, 0, 0, 0, [DateTimeKind]::Utc)
  return $base.AddMinutes($minutesUtc)
}

function ConvertTo-Riga([DateTime]$utc) { return [TimeZoneInfo]::ConvertTimeFromUtc($utc, $script:RIGA_TZ) }

function Get-EkadashiList([DateTime]$fromLocal, [DateTime]$toLocal) {
  # Ekadashi = calendar day whose Riga sunrise falls in tithi 11 (Shukla) or 26 (Krishna).
  # If the tithi is skipped between two sunrises (kshaya), the preceding day is used.
  $res = New-Object System.Collections.ArrayList
  $prevTithi = $null; $prevDay = $null
  $d = $fromLocal.Date
  while ($d -le $toLocal.Date) {
    $sr = Get-SunriseUtc $d
    $ti = Get-Tithi $sr
    foreach ($target in @(11, 26)) {
      $hit = $null
      if ($ti -eq $target -and $prevTithi -ne $target) { $hit = $d }
      elseif ($null -ne $prevTithi -and $prevTithi -lt $target -and $ti -gt $target -and ($ti - $prevTithi) -lt 5) { $hit = $prevDay }
      if ($null -ne $hit) {
        $next = $hit.AddDays(1)
        $paranaSr = ConvertTo-Riga (Get-SunriseUtc $next)
        [void]$res.Add([pscustomobject]@{
          Date = $hit
          Paksha = $(if ($target -eq 11) { "shukla" } else { "krishna" })
          ParanaDate = $next
          ParanaSunrise = $paranaSr.ToString("HH:mm")
        })
      }
    }
    $prevTithi = $ti; $prevDay = $d
    $d = $d.AddDays(1)
  }
  return $res
}

function Get-MoonPhases([DateTime]$fromUtc, [DateTime]$toUtc) {
  # Returns new (0 deg) and full (180 deg) moons, refined by bisection to ~1 minute.
  $res = New-Object System.Collections.ArrayList
  $t = $fromUtc
  $prevE = Get-Elongation $t
  while ($t -lt $toUtc) {
    $t2 = $t.AddHours(6)
    $e2 = Get-Elongation $t2
    foreach ($target in @(0.0, 180.0)) {
      $a = (Norm360 ($prevE - $target + 180.0)) - 180.0
      $b = (Norm360 ($e2 - $target + 180.0)) - 180.0
      if ($a -lt 0 -and $b -ge 0) {
        $lo = $t; $hi = $t2
        for ($i = 0; $i -lt 20; $i++) {
          $mid = $lo.AddTicks([long](($hi - $lo).Ticks / 2))
          $m = (Norm360 ((Get-Elongation $mid) - $target + 180.0)) - 180.0
          if ($m -lt 0) { $lo = $mid } else { $hi = $mid }
        }
        [void]$res.Add([pscustomobject]@{ Utc = $hi; Type = $(if ($target -eq 0.0) { "new" } else { "full" }) })
      }
    }
    $t = $t2; $prevE = $e2
  }
  return $res
}
