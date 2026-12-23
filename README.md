# Nedaudz vairāk gaismas (LV / EN / RU)

Multilingual static website exploring 9 ancient fasting traditions, 8 spiritual & breathwork practices (with built-in Web Audio neon timer), and an astronomically calculated 2027 Ekadashi & Moon phase calendar (Riga time).

## Structure
- `/` — Latvian (default)
- `/en/` — English
- `/ru/` — Russian
- `/data/*.json` — Content archives
- `/assets/` — Design system (`styles.css`), interactive engine (`app.js`), AdSense/contact config (`site-config.js`), icons & OG image (`og-cover.png`)
- `/tools/astro.ps1` — Astronomical Ekadashi & Moon phase calculator (Riga)
- `/tools/audit.ps1` — Automated SEO, link, Schema.org & AdSense policy check
- `/tools/make_assets.ps1` — PNG OG cover & PWA icon generator
- `build_site.ps1` — Rebuilds all 63 HTML pages + `sitemap.xml`

## Rebuild & Audit
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build_site.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/audit.ps1
```

## Google AdSense Setup
1. Connect your custom domain with HTTPS on GitHub Pages or Cloudflare Pages.
2. Add your publisher ID (`ca-pub-...`) to `assets/site-config.js` and `ads.txt`.
3. Enable Google's certified EU GDPR Consent Message (CMP) inside the AdSense dashboard.
