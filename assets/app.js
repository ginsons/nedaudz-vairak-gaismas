/* ==========================================================================
   Nedaudz vairāk gaismas — Multilingual Core Engine (LV / EN / RU)
   Includes: Google Consent Mode v2 + Dynamic AdSense Loader, Timers, SOS,
   Electrolytes, Quiz + PNG Card Export, Sortable Tables, Glossary, Archive JSON
   ========================================================================== */

(function () {
  const THEME_KEY = "nvg_theme";
  const CONSENT_KEY = "nvg_cookie_consent_v2";
  const FAST_KEY = "nvg_active_fast";
  const WAITLIST_KEY = "nvg_waitlist";
  const EXP_KEY = "nvg_experiences_v2";
  const EKADASI_JOIN_KEY = "nvg_ekadasi_joined";
  const NOTES_KEY = "nvg_notes";

  const LANG = (document.documentElement.getAttribute("lang") || "lv").slice(0, 2).toLowerCase();

  const I18N = {
    lv: {
      darkLabel: "☾ Neons",
      lightLabel: "☀ Gaišais",
      copied: "Tiešā saite nokopēta!",
      copyPrompt: "Nokopē saiti:",
      ready: "Gatavs",
      fastIdle: "Izvēlies ilgumu un nospied „Sākt”.",
      fastPhases: [
        "0–4h: Gremošanas noslēgums • Mierīga elpa un tīrs ūdens.",
        "4–12h: Glikogēna izsīkšana • Organisms pārslēdzas uz rezervēm.",
        "12–16h: Pāreja uz ketozi • Ieteikums: pastaiga vai Neitrālais Vērotājs.",
        "16–24h: Autofāgijas starts • Šūnu pašattīrīšanās un mentālā skaidrība.",
        "24–48h: Dziļā attīrīšanās • Mauna klusuma stunda un elektrolīti.",
        "48h+: Dziļais atjaunošanās posms • Rūpīgi vēro pašsajūtu un hidratāciju."
      ],
      sosSteps: ["Ieelpo", "Aizturi", "Izelpo", "Pauze"],
      sosDone: "✓ 2 minūtes pabeigtas! Grelīna vilnis pierimst.",
      sosRunning: (p, s) => `${p} (4s) — atlikušas ${s}s`,
      breathModes: {
        inhale: "Ieelpo",
        hold: "Aizturi",
        exhale: "Izelpo",
        pause: "Pauze",
        powerIn: "Dziļa ieelpa",
        freeOut: "Brīva izelpa",
        calm: "Apzinātība",
        silence: "Klusums"
      },
      electroOut: (kg, w, s, m) =>
        `<strong>Orientējošais dienas apjoms (${kg} kg):</strong><br>💧 Ūdens: <strong>${w} L</strong> • 🧂 Dabīgais sāls: <strong>${s} g</strong> • ✨ Magnijs: <strong>${m} mg</strong>`,
      quiz: {
        rhythm: ["Vēdiskā tradīcija (Upavāsa & Ekadaši)", "Ritmisks 24–36h ūdens gavēnis divreiz mēnesī (11. Mēness dienā) kopā ar Neitrālo Vērotāju."],
        focus: ["Senās Grieķijas & Pitagoriešu skola", "Mentālajai skaidrībai un BDNF uzplaukumam — 24h gavēnis kopā ar Trataka koncentrāciju."],
        energy: ["Daoistu tradīcija (Bigu & Orbīta)", "Stabilai iekšējai enerģijai — viegls uzturs bez graudiem, Tummo un Dantian elpošana."],
        silence: ["Tibetas Njungne & Klusuma prakse", "Dziļam restartam — apvieno gavēni ar Mauna klusumu un pilnīgu atpūtu no ekrāniem."],
        label: "✦ Tavs rezultāts:",
        downloadBtn: "⬇ Lejupielādēt rezultāta kartiņu (PNG)"
      },
      ekadasiNext: (d, days) => `Nākamais Ekadaši: ${d} (pēc ${days} d.)`,
      ekadasiJoined: "✓ Pievienots!",
      waitlistThanks: "✓ Paldies! Tavs pieteikums ir saglabāts.",
      contactThanks: "✓ Ziņojums sagatavots! Vari arī rakstīt tieši uz mūsu redakcijas e-pastu.",
      resonate: "✦ Rezonē",
      anon: "Lasītājs",
      archiveSaved: "Arhīva JSON fails lejupielādēts!"
    },
    en: {
      darkLabel: "☾ Neon",
      lightLabel: "☀ Light",
      copied: "Direct link copied!",
      copyPrompt: "Copy link:",
      ready: "Ready",
      fastIdle: "Select target duration and press “Start”.",
      fastPhases: [
        "0–4h: Post-meal transition • Breathe calmly and hydrate with clean water.",
        "4–12h: Glycogen depletion • Metabolism shifts toward internal reserves.",
        "12–16h: Ketosis onset • Recommended: light walk or Neutral Witness.",
        "16–24h: Autophagy activation • Cellular recycling and mental clarity.",
        "24–48h: Deep renewal • Combine with Mauna silence and electrolytes.",
        "48h+: Extended reset • Monitor wellbeing closely and plan gentle refeeding."
      ],
      sosSteps: ["Inhale", "Hold", "Exhale", "Pause"],
      sosDone: "✓ 2 minutes complete! The ghrelin wave is subsiding.",
      sosRunning: (p, s) => `${p} (4s) — ${s}s remaining`,
      breathModes: {
        inhale: "Inhale",
        hold: "Hold",
        exhale: "Exhale",
        pause: "Pause",
        powerIn: "Deep inhale",
        freeOut: "Relaxed exhale",
        calm: "Presence",
        silence: "Stillness"
      },
      electroOut: (kg, w, s, m) =>
        `<strong>Estimated daily baseline (${kg} kg):</strong><br>💧 Water: <strong>${w} L</strong> • 🧂 Natural salt: <strong>${s} g</strong> • ✨ Magnesium: <strong>${m} mg</strong>`,
      quiz: {
        rhythm: ["Vedic Tradition (Upavasa & Ekadashi)", "A rhythmic 24–36h water fast twice a month on the 11th lunar day paired with Neutral Witness practice."],
        focus: ["Ancient Greek & Pythagorean School", "For cognitive sharpness and BDNF support — pair a 24h fast with evening Trataka flame gazing."],
        energy: ["Daoist Tradition (Bigu & Microcosmic Orbit)", "For steady vitality — step away from heavy grains and practice Tummo or Dantian breathing."],
        silence: ["Tibetan Nyungne & Mauna Retreat", "For a profound reset — combine fasting with Mauna silence and an evening break from screens."],
        label: "✦ Your match:",
        downloadBtn: "⬇ Download Neon Result Card (PNG)"
      },
      ekadasiNext: (d, days) => `Next Ekadashi: ${d} (in ${days} days)`,
      ekadasiJoined: "✓ Joined!",
      waitlistThanks: "✓ Thank you! You have been added to the priority list.",
      contactThanks: "✓ Message prepared! You can also write directly to our editorial email.",
      resonate: "✦ Resonates",
      anon: "Reader",
      archiveSaved: "Archive JSON exported!"
    },
    ru: {
      darkLabel: "☾ Неон",
      lightLabel: "☀ Светлый",
      copied: "Прямая ссылка скопирована!",
      copyPrompt: "Скопируйте ссылку:",
      ready: "Готово",
      fastIdle: "Выберите длительность и нажмите «Старт».",
      fastPhases: [
        "0–4ч: Завершение пищеварения • Спокойное дыхание и чистая вода.",
        "4–12ч: Истощение гликогена • Переход организма на внутренние резервы.",
        "12–16ч: Вход в кетоз • Рекомендация: прогулка или Нейтральный Наблюдатель.",
        "16–24ч: Старт аутофагии • Клеточное очищение и ясность ума.",
        "24–48ч: Глубокое обновление • Час тишины Мауна и баланс электролитов.",
        "48ч+: Глубокая перезагрузка • Внимательно следите за самочувствием."
      ],
      sosSteps: ["Вдох", "Задержка", "Выдох", "Пауза"],
      sosDone: "✓ 2 минуты завершены! Волна грелина отступает.",
      sosRunning: (p, s) => `${p} (4с) — осталось ${s}с`,
      breathModes: {
        inhale: "Вдох",
        hold: "Задержка",
        exhale: "Выдох",
        pause: "Пауза",
        powerIn: "Глубокий вдох",
        freeOut: "Свободный выдох",
        calm: "Осознанность",
        silence: "Тишина"
      },
      electroOut: (kg, w, s, m) =>
        `<strong>Ориентировочная суточная норма (${kg} кг):</strong><br>💧 Вода: <strong>${w} л</strong> • 🧂 Натуральная соль: <strong>${s} г</strong> • ✨ Магний: <strong>${m} мг</strong>`,
      quiz: {
        rhythm: ["Ведическая традиция (Упаваса и Экадаши)", "Ритмичное 24–36ч водное голодание дважды в месяц (11-й лунный день) с практикой Наблюдателя."],
        focus: ["Древняя Греция и школа Пифагора", "Для ясности мышления и роста BDNF — 24ч пост в сочетании с вечерней Тратакой."],
        energy: ["Даосская традиция (Бигу и Орбита)", "Для устойчивой внутренней энергии — отказ от тяжёлых злаков, дыхание Туммо и Даньтянь."],
        silence: ["Тибетская Ньюнгне и ретрит тишины", "Для глубокой перезагрузки — соедините пост с безмолвием Мауна и отдыхом от экранов."],
        label: "✦ Ваш результат:",
        downloadBtn: "⬇ Скачать неоновую карточку (PNG)"
      },
      ekadasiNext: (d, days) => `Следующий Экадаши: ${d} (через ${days} дн.)`,
      ekadasiJoined: "✓ Вы в списке!",
      waitlistThanks: "✓ Спасибо! Вы добавлены в список ожидания.",
      contactThanks: "✓ Сообщение подготовлено! Вы также можете написать напрямую в редакцию.",
      resonate: "✦ Откликается",
      anon: "Читатель",
      archiveSaved: "JSON-архив скачан!"
    }
  };

  const T = I18N[LANG] || I18N.lv;

  // --- Google AdSense Loader (activates only when publisher ID is set in assets/site-config.js) ---
  function initAdSense() {
    const cfg = window.NVG_CONFIG || {};
    const client = (cfg.adsenseClientId || "").trim();
    const preview = new URLSearchParams(location.search).get("adpreview") === "1";
    const slots = document.querySelectorAll(".ad-unit");

    // Sync central contact email and Telegram link everywhere
    const emailEl = document.getElementById("contactEmailLink");
    if (emailEl && cfg.contactEmail) {
      emailEl.href = "mailto:" + cfg.contactEmail;
      emailEl.textContent = cfg.contactEmail;
    }
    const tgEl = document.getElementById("telegramLink");
    if (tgEl && cfg.telegramUrl) {
      tgEl.href = cfg.telegramUrl;
    }

    if (!slots.length) return; // Disabled on Course, Shop, Legal pages

    if (preview && !client) {
      slots.forEach((el) => {
        el.classList.add("ad-active");
        el.innerHTML += '<div style="padding:18px;color:var(--accent);font-size:0.85rem">Google AdSense (CLS-safe slot preview)</div>';
      });
      return;
    }
    if (!client) return;

    if (!document.getElementById("nvg-adsense-js")) {
      const s = document.createElement("script");
      s.id = "nvg-adsense-js";
      s.async = true;
      s.crossOrigin = "anonymous";
      s.src = `https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${encodeURIComponent(client)}`;
      document.head.appendChild(s);
    }

    slots.forEach((el) => {
      if (el.dataset.loaded) return;
      el.dataset.loaded = "1";
      el.classList.add("ad-active");
      const slotKey = el.dataset.adSlotKey || "articleTop";
      const slotId = (cfg.adsenseSlots && cfg.adsenseSlots[slotKey]) || "";
      if (slotId) {
        const ins = document.createElement("ins");
        ins.className = "adsbygoogle";
        ins.style.display = "block";
        ins.setAttribute("data-ad-client", client);
        ins.setAttribute("data-ad-slot", slotId);
        ins.setAttribute("data-ad-format", "auto");
        ins.setAttribute("data-full-width-responsive", "true");
        el.appendChild(ins);
        try { (window.adsbygoogle = window.adsbygoogle || []).push({}); } catch (_) {}
      }
    });
  }

  // --- Theme Toggle ---
  function initTheme() {
    const saved = localStorage.getItem(THEME_KEY) || "dark";
    document.documentElement.setAttribute("data-theme", saved);
    const btn = document.getElementById("themeToggle");
    if (!btn) return;
    const updateLabel = (t) => { btn.textContent = t === "dark" ? T.darkLabel : T.lightLabel; };
    updateLabel(saved);
    btn.addEventListener("click", () => {
      const next = document.documentElement.getAttribute("data-theme") === "dark" ? "light" : "dark";
      document.documentElement.setAttribute("data-theme", next);
      localStorage.setItem(THEME_KEY, next);
      updateLabel(next);
    });
  }

  // --- Mobile Menu ---
  function initMenu() {
    const toggle = document.getElementById("menuToggle");
    const nav = document.getElementById("navLinks");
    if (!toggle || !nav) return;
    toggle.addEventListener("click", () => {
      const open = nav.classList.toggle("open");
      toggle.setAttribute("aria-expanded", String(open));
    });
  }

  // --- Copy Link ---
  window.copyCurrentLink = function (hash) {
    const url = window.location.origin + window.location.pathname + (hash || "");
    if (navigator.clipboard) {
      navigator.clipboard.writeText(url).then(() => alert(T.copied));
    } else {
      prompt(T.copyPrompt, url);
    }
  };

  // --- Gentle Web Audio Chime ---
  function playChime(freq = 432, duration = 0.6) {
    try {
      const ctx = new (window.AudioContext || window.webkitAudioContext)();
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = "sine";
      osc.frequency.value = freq;
      gain.gain.setValueAtTime(0.001, ctx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.14, ctx.currentTime + 0.05);
      gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + duration);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start();
      osc.stop(ctx.currentTime + duration);
    } catch (_) {}
  }

  // --- Live Fasting Timer ---
  function initFastTimer() {
    const elDisplay = document.getElementById("fastTimerDisplay");
    if (!elDisplay) return;
    const elPhase = document.getElementById("fastPhaseText");
    const elBar = document.getElementById("fastProgressFill");
    const elTarget = document.getElementById("fastTargetHours");
    const btnStart = document.getElementById("fastStartBtn");
    const btnStop = document.getElementById("fastStopBtn");

    function getPhase(hours) {
      if (hours < 4) return T.fastPhases[0];
      if (hours < 12) return T.fastPhases[1];
      if (hours < 16) return T.fastPhases[2];
      if (hours < 24) return T.fastPhases[3];
      if (hours < 48) return T.fastPhases[4];
      return T.fastPhases[5];
    }

    function tick() {
      const raw = localStorage.getItem(FAST_KEY);
      if (!raw) {
        elDisplay.textContent = "00:00:00";
        elPhase.textContent = T.fastIdle;
        elBar.style.width = "0%";
        return;
      }
      const state = JSON.parse(raw);
      const elapsedSec = Math.max(0, Math.floor((Date.now() - state.start) / 1000));
      const h = Math.floor(elapsedSec / 3600);
      const m = Math.floor((elapsedSec % 3600) / 60);
      const s = elapsedSec % 60;
      elDisplay.textContent = [h, m, s].map((v) => String(v).padStart(2, "0")).join(":");
      elPhase.textContent = getPhase(elapsedSec / 3600);
      const pct = Math.min(100, ((elapsedSec / 3600) / state.targetHours) * 100);
      elBar.style.width = pct.toFixed(1) + "%";
    }

    btnStart.addEventListener("click", () => {
      const targetHours = Number(elTarget.value) || 24;
      localStorage.setItem(FAST_KEY, JSON.stringify({ start: Date.now(), targetHours }));
      playChime(528, 0.5);
      tick();
    });
    btnStop.addEventListener("click", () => {
      localStorage.removeItem(FAST_KEY);
      tick();
    });
    tick();
    setInterval(tick, 1000);
  }

  // --- SOS Modal ---
  function initSOS() {
    const openBtn = document.getElementById("sosOpenBtn");
    const modal = document.getElementById("sosModal");
    const closeBtn = document.getElementById("sosCloseBtn");
    const breathBtn = document.getElementById("sosBreathBtn");
    const status = document.getElementById("sosBreathStatus");
    if (!openBtn || !modal) return;

    let timer = null;
    openBtn.addEventListener("click", () => modal.classList.add("open"));
    closeBtn.addEventListener("click", () => {
      modal.classList.remove("open");
      if (timer) clearInterval(timer);
    });
    modal.addEventListener("click", (e) => {
      if (e.target === modal) {
        modal.classList.remove("open");
        if (timer) clearInterval(timer);
      }
    });

    if (breathBtn) {
      breathBtn.addEventListener("click", () => {
        if (timer) clearInterval(timer);
        let left = 120;
        status.textContent = T.sosRunning(T.sosSteps[0], left);
        playChime(432, 0.4);
        timer = setInterval(() => {
          left--;
          if (left <= 0) {
            clearInterval(timer);
            status.textContent = T.sosDone;
            playChime(528, 0.7);
            return;
          }
          const phase = T.sosSteps[Math.floor((120 - left) / 4) % 4];
          status.textContent = T.sosRunning(phase, left);
        }, 1000);
      });
    }
  }

  // --- Breathing & Meditation Timer ---
  function initBreathTimer() {
    const orb = document.getElementById("breathOrb");
    const label = document.getElementById("breathLabel");
    const modeSel = document.getElementById("breathMode");
    const startBtn = document.getElementById("breathStartBtn");
    const stopBtn = document.getElementById("breathStopBtn");
    const elapsedEl = document.getElementById("breathElapsed");
    if (!orb || !startBtn) return;

    const B = T.breathModes;
    const MODES = {
      box: [
        { name: B.inhale, sec: 4, cls: "inhale", freq: 396 },
        { name: B.hold, sec: 4, cls: "hold", freq: 432 },
        { name: B.exhale, sec: 4, cls: "exhale", freq: 320 },
        { name: B.pause, sec: 4, cls: "", freq: 288 }
      ],
      p478: [
        { name: B.inhale, sec: 4, cls: "inhale", freq: 396 },
        { name: B.hold, sec: 7, cls: "hold", freq: 432 },
        { name: B.exhale, sec: 8, cls: "exhale", freq: 320 }
      ],
      nadi: [
        { name: B.inhale, sec: 4, cls: "inhale", freq: 396 },
        { name: B.hold, sec: 8, cls: "hold", freq: 432 },
        { name: B.exhale, sec: 8, cls: "exhale", freq: 320 }
      ],
      tummo: [
        { name: B.powerIn, sec: 2, cls: "inhale", freq: 480 },
        { name: B.freeOut, sec: 2, cls: "exhale", freq: 360 }
      ],
      free: [
        { name: B.calm, sec: 6, cls: "inhale", freq: 432 },
        { name: B.silence, sec: 6, cls: "exhale", freq: 320 }
      ]
    };

    let interval = null;
    let totalSec = 0;

    function stop() {
      if (interval) clearInterval(interval);
      interval = null;
      orb.className = "breath-orb";
      label.textContent = T.ready;
    }

    startBtn.addEventListener("click", () => {
      stop();
      totalSec = 0;
      const steps = MODES[modeSel.value] || MODES.box;
      let idx = 0;
      let stepLeft = steps[0].sec;

      function apply() {
        const st = steps[idx];
        orb.className = "breath-orb " + st.cls;
        label.textContent = `${st.name} ${stepLeft}s`;
      }
      apply();
      playChime(steps[0].freq, 0.35);

      interval = setInterval(() => {
        totalSec++;
        stepLeft--;
        const m = String(Math.floor(totalSec / 60)).padStart(2, "0");
        const s = String(totalSec % 60).padStart(2, "0");
        elapsedEl.textContent = `${m}:${s}`;
        if (stepLeft <= 0) {
          idx = (idx + 1) % steps.length;
          stepLeft = steps[idx].sec;
          playChime(steps[idx].freq, 0.25);
        }
        apply();
      }, 1000);
    });

    stopBtn.addEventListener("click", stop);
    window.launchPracticeMode = (mode) => {
      modeSel.value = mode;
      document.getElementById("breathTimerSection").scrollIntoView({ behavior: "smooth" });
      startBtn.click();
    };
  }

  // --- Electrolyte Calculator ---
  function initElectrolytes() {
    const form = document.getElementById("electroForm");
    if (!form) return;
    form.addEventListener("submit", (e) => {
      e.preventDefault();
      const kg = Number(document.getElementById("electroWeight").value) || 70;
      const waterL = (kg * 0.035).toFixed(2);
      const saltG = Math.max(2, kg * 0.05).toFixed(1);
      const magMg = Math.round(kg * 4.5);
      document.getElementById("electroResult").innerHTML = T.electroOut(kg, waterL, saltG, magMg);
    });
  }

  // --- 1-Minute Quiz + Downloadable Neon Result Card (PNG) ---
  function initQuiz() {
    const form = document.getElementById("traditionQuiz");
    if (!form) return;

    window.downloadQuizCard = function (title, desc) {
      const canvas = document.createElement("canvas");
      canvas.width = 1080;
      canvas.height = 1350;
      const ctx = canvas.getContext("2d");
      const grad = ctx.createLinearGradient(0, 0, 1080, 1350);
      grad.addColorStop(0, "#040b07");
      grad.addColorStop(0.5, "#0a2214");
      grad.addColorStop(1, "#040b07");
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, 1080, 1350);

      ctx.strokeStyle = "rgba(163,255,62,0.55)";
      ctx.lineWidth = 4;
      ctx.strokeRect(56, 56, 968, 1238);

      ctx.fillStyle = "#a3ff3e";
      ctx.font = "bold 36px Segoe UI, sans-serif";
      ctx.fillText("✦ NEDAUDZ VAIRĀK GAISMAS", 110, 170);

      ctx.fillStyle = "#eefbe8";
      ctx.font = "bold 56px Segoe UI, sans-serif";
      wrapText(ctx, title, 110, 340, 860, 72);

      ctx.fillStyle = "#a6c4ac";
      ctx.font = "36px Segoe UI, sans-serif";
      wrapText(ctx, desc, 110, 560, 860, 54);

      ctx.fillStyle = "#4dff9e";
      ctx.font = "bold 30px Segoe UI, sans-serif";
      ctx.fillText("nedaudzvairakgaismas.lv", 110, 1210);

      const a = document.createElement("a");
      a.href = canvas.toDataURL("image/png");
      a.download = "nedaudz_vairak_gaismas_tradition.png";
      a.click();
    };

    function wrapText(ctx, text, x, y, maxW, lineH) {
      const words = text.split(" ");
      let line = "";
      for (let n = 0; n < words.length; n++) {
        const test = line + words[n] + " ";
        if (ctx.measureText(test).width > maxW && n > 0) {
          ctx.fillText(line, x, y);
          line = words[n] + " ";
          y += lineH;
        } else {
          line = test;
        }
      }
      ctx.fillText(line, x, y);
    }

    form.addEventListener("submit", (e) => {
      e.preventDefault();
      const goal = form.q1.value;
      const time = form.q2.value;
      let key = "rhythm";
      if (goal === "focus") key = "focus";
      else if (goal === "energy") key = "energy";
      else if (goal === "silence" || time === "72") key = "silence";
      const [title, desc] = T.quiz[key];
      const safeT = title.replace(/'/g, "\\'");
      const safeD = desc.replace(/'/g, "\\'");
      document.getElementById("quizResult").innerHTML =
        `<div class="secret-box"><strong>${T.quiz.label} ${title}</strong><br>${desc}<br>` +
        `<button type="button" class="share-btn" style="margin-top:10px" onclick="window.downloadQuizCard('${safeT}','${safeD}')">${T.quiz.downloadBtn}</button></div>`;
    });
  }

  // --- Sortable Tables (Comparison Matrix) ---
  function initSortableTables() {
    document.querySelectorAll("table[data-sortable]").forEach((table) => {
      const headers = table.querySelectorAll("th[data-sort]");
      headers.forEach((th, colIdx) => {
        let asc = true;
        th.addEventListener("click", () => {
          const tbody = table.querySelector("tbody");
          const rows = Array.from(tbody.querySelectorAll("tr"));
          rows.sort((a, b) => {
            const va = a.children[colIdx].textContent.trim();
            const vb = b.children[colIdx].textContent.trim();
            const na = parseFloat(va);
            const nb = parseFloat(vb);
            if (!isNaN(na) && !isNaN(nb)) return asc ? na - nb : nb - na;
            return asc ? va.localeCompare(vb, LANG) : vb.localeCompare(va, LANG);
          });
          asc = !asc;
          rows.forEach((r) => tbody.appendChild(r));
        });
      });
    });
  }

  // --- Glossary Search ---
  function initGlossarySearch() {
    const input = document.getElementById("glossarySearch");
    if (!input) return;
    const cards = Array.from(document.querySelectorAll(".glossary-item"));
    input.addEventListener("input", () => {
      const q = input.value.trim().toLowerCase();
      cards.forEach((c) => {
        c.style.display = c.textContent.toLowerCase().includes(q) ? "" : "none";
      });
    });
  }

  // --- Ekadaši Countdown & .ics Calendar Reminder Download ---
  function initEkadasi() {
    const nextEl = document.getElementById("ekadasiCountdown");
    const icsBtn = document.getElementById("ekadasiIcsBtn");
    if (!nextEl && !icsBtn) return;

    const EK_DATES = [
      "2027-01-03","2027-01-18","2027-02-01","2027-02-17","2027-03-03","2027-03-18",
      "2027-04-02","2027-04-17","2027-05-01","2027-05-17","2027-05-31","2027-06-15",
      "2027-06-29","2027-07-15","2027-07-29","2027-08-13","2027-08-27","2027-09-12",
      "2027-09-26","2027-10-11","2027-10-25","2027-11-10","2027-11-24","2027-12-09","2027-12-23"
    ];
    const now = new Date();
    const todayIso = now.toISOString().slice(0, 10);
    const nextIso = EK_DATES.find((d) => d >= todayIso) || EK_DATES[0];
    const nextDate = new Date(nextIso + "T00:00:00");
    const days = Math.max(0, Math.ceil((nextDate.getTime() - now.getTime()) / 86400000));
    const locale = LANG === "ru" ? "ru-RU" : (LANG === "en" ? "en-US" : "lv-LV");
    const dStr = nextDate.toLocaleDateString(locale, { day: "numeric", month: "long", year: "numeric" });

    if (nextEl) {
      nextEl.textContent = T.ekadasiNext(dStr, days);
    }

    if (icsBtn) {
      icsBtn.addEventListener("click", () => {
        const ymd = nextIso.replace(/-/g, "");
        const nextDay = new Date(nextDate.getTime() + 86400000).toISOString().slice(0, 10).replace(/-/g, "");
        const title = icsBtn.dataset.icsTitle || "Ekadashi";
        const ics = [
          "BEGIN:VCALENDAR",
          "VERSION:2.0",
          "PRODID:-//Nedaudz vairak gaismas//Ekadashi//EN",
          "BEGIN:VEVENT",
          `UID:ekadashi-${ymd}@nedaudzvairakgaismas.lv`,
          `DTSTART;VALUE=DATE:${ymd}`,
          `DTEND;VALUE=DATE:${nextDay}`,
          `SUMMARY:${title}`,
          "DESCRIPTION:https://nedaudzvairakgaismas.lv/ekadasi-kalendars.html",
          "END:VEVENT",
          "END:VCALENDAR"
        ].join("\r\n");
        const blob = new Blob([ics], { type: "text/calendar;charset=utf-8;" });
        const a = document.createElement("a");
        a.href = URL.createObjectURL(blob);
        a.download = `ekadashi-${nextIso}.ics`;
        a.click();
        playChime(528, 0.45);
        icsBtn.textContent = T.ekadasiJoined;
      });
    }
  }

  // --- Course Mailto Form (no fake backend) ---
  function initMailtoCourseForm() {
    const form = document.getElementById("mailtoCourseForm");
    if (!form) return;
    form.addEventListener("submit", (e) => {
      e.preventDefault();
      const email = (window.NVG_CONFIG && window.NVG_CONFIG.contactEmail) || "redakcija@nedaudzvairakgaismas.lv";
      const subject = form.dataset.subject || "Course Waitlist";
      const body =
        `Name: ${document.getElementById("wlName").value.trim()}\n` +
        `Email: ${document.getElementById("wlEmail").value.trim()}\n` +
        `Plan: ${document.getElementById("wlPlan").value}\n` +
        `Language: ${LANG}\n` +
        `Question: ${document.getElementById("wlQuestion").value.trim()}`;
      window.location.href = `mailto:${encodeURIComponent(email)}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
      const msg = document.getElementById("waitlistMsg");
      if (msg) msg.textContent = T.waitlistThanks;
      playChime(528, 0.45);
    });
  }

  // --- Community Experiences (Enhances Pre-rendered Static SEO Cards) ---
  function initExperiences() {
    const form = document.getElementById("expForm");
    const userContainer = document.getElementById("userExpList");
    if (!form || !userContainer) return;

    function getItems() {
      return JSON.parse(localStorage.getItem(EXP_KEY) || "[]");
    }

    function render() {
      const items = getItems();
      userContainer.innerHTML = items.map((it, idx) => `
        <article class="card">
          <div style="display:flex;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-bottom:8px">
            <strong>${it.author.replace(/</g, "&lt;")}</strong>
            <span class="badge">${it.type.replace(/</g, "&lt;")}</span>
          </div>
          <p style="margin:0 0 12px">${it.text.replace(/</g, "&lt;")}</p>
          <div style="display:flex;justify-content:space-between;align-items:center">
            <button class="share-btn" type="button" onclick="window.resonateUserExp(${idx})">${T.resonate} (${it.resonate || 0})</button>
            <small style="color:var(--text-muted)">${it.date}</small>
          </div>
        </article>
      `).join("");
    }

    window.resonateUserExp = (idx) => {
      const items = getItems();
      items[idx].resonate = (items[idx].resonate || 0) + 1;
      localStorage.setItem(EXP_KEY, JSON.stringify(items));
      render();
    };

    form.addEventListener("submit", (e) => {
      e.preventDefault();
      const items = getItems();
      items.unshift({
        author: form.expAuthor.value.trim() || T.anon,
        type: form.expType.value,
        text: form.expText.value.trim(),
        resonate: 1,
        date: new Date().toISOString().slice(0, 10)
      });
      localStorage.setItem(EXP_KEY, JSON.stringify(items));
      form.reset();
      playChime(528, 0.4);
      render();
    });

    render();
  }

  // --- Personal Notes & JSON Archive Export ---
  function initNotes() {
    const area = document.getElementById("personalNotes");
    const exportBtn = document.getElementById("exportArchiveJson");
    if (!area) return;
    area.value = localStorage.getItem(NOTES_KEY) || "";
    area.addEventListener("input", () => localStorage.setItem(NOTES_KEY, area.value));

    if (exportBtn) {
      exportBtn.addEventListener("click", () => {
        const payload = {
          exportedAt: new Date().toISOString(),
          notes: localStorage.getItem(NOTES_KEY) || "",
          activeFast: JSON.parse(localStorage.getItem(FAST_KEY) || "null"),
          experiences: JSON.parse(localStorage.getItem(EXP_KEY) || "[]")
        };
        const blob = new Blob([JSON.stringify(payload, null, 2)], { type: "application/json" });
        const a = document.createElement("a");
        a.href = URL.createObjectURL(blob);
        a.download = "nedaudz_vairak_gaismas_archive.json";
        a.click();
      });
    }
  }

  // --- Contact Form (opens pre-filled email client) ---
  function initContactForm() {
    const form = document.getElementById("contactForm");
    if (!form) return;
    form.addEventListener("submit", (e) => {
      e.preventDefault();
      const email = (window.NVG_CONFIG && window.NVG_CONFIG.contactEmail) || "redakcija@nedaudzvairakgaismas.lv";
      const subject = form.dataset.subject || "Contact";
      const body =
        `Name: ${document.getElementById("ctName").value.trim()}\n` +
        `Email: ${document.getElementById("ctEmail").value.trim()}\n` +
        `Language: ${LANG}\n\n` +
        `${document.getElementById("ctMsg").value.trim()}`;
      window.location.href = `mailto:${encodeURIComponent(email)}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
      const msg = document.getElementById("contactFormMsg");
      if (msg) msg.textContent = T.contactThanks;
      playChime(528, 0.4);
    });
  }

  // --- Register Service Worker ---
  function initSW() {
    if ("serviceWorker" in navigator && location.protocol.startsWith("http")) {
      navigator.serviceWorker.register("/sw.js").catch(() => {});
    }
  }

  document.addEventListener("DOMContentLoaded", () => {
    initTheme();
    initMenu();
    initAdSense();
    initFastTimer();
    initSOS();
    initBreathTimer();
    initElectrolytes();
    initQuiz();
    initSortableTables();
    initGlossarySearch();
    initEkadasi();
    initMailtoCourseForm();
    initExperiences();
    initNotes();
    initContactForm();
    initSW();
  });
})();
