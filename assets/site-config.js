/* ==========================================================================
   Centrālā vietnes un Google AdSense konfigurācija
   Ievieto savu Google AdSense ID (piem., "ca-pub-1234567890123456"), kad domēns
   ir apstiprināts. Reklāmas tiek ielādētas automātiski pēc GDPR piekrišanas
   tikai atļautajās satura lapās (nekad Kursa lapā, Veikalā vai Taimerī).
   ========================================================================== */
window.NVG_CONFIG = {
  siteUrl: "https://god.richwater.lv",
  contactEmail: "redakcija@nedaudzvairakgaismas.lv",
  telegramUrl: "https://t.me/nedaudzvairakgaismas",
  adsenseClientId: "", // Piemērs: "ca-pub-0000000000000000"
  adsenseSlots: {
    articleTop: "",    // Piemērs: "1234567890" (ja tukšs, izmanto Auto-ads vai responsīvo bloku)
    articleBottom: "", // Piemērs: "2345678901"
    calendarMid: ""    // Piemērs: "3456789012"
  },
  firebaseConfig: {
    apiKey: "AIzaSyCbQi-Xhba-BMHgTcNemyecfaq4TvSzEPQ",
    authDomain: "nedaudz-vairak-gaismas.firebaseapp.com",
    projectId: "nedaudz-vairak-gaismas",
    storageBucket: "nedaudz-vairak-gaismas.firebasestorage.app",
    messagingSenderId: "791131321665",
    appId: "1:791131321665:web:1da5a5427db077cbb99dc0"
  }
};
