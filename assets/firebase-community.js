/* ==========================================================================
   Nedaudz vairāk gaismas — Firebase Auth & Cloud Firestore Community Module
   Supports: LV / EN / RU real-time Experiences, Comments, Resonate & Waitlist
   Uses official Firebase Modular SDK v11 via gstatic CDN (zero build step).
   ========================================================================== */

import { initializeApp } from "https://www.gstatic.com/firebasejs/11.0.2/firebase-app.js";
import {
  getAuth,
  onAuthStateChanged,
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  sendPasswordResetEmail,
  signOut,
  updateProfile
} from "https://www.gstatic.com/firebasejs/11.0.2/firebase-auth.js";
import {
  getFirestore,
  collection,
  addDoc,
  doc,
  updateDoc,
  deleteDoc,
  onSnapshot,
  query,
  orderBy,
  limit,
  serverTimestamp,
  arrayUnion,
  arrayRemove,
  increment
} from "https://www.gstatic.com/firebasejs/11.0.2/firebase-firestore.js";

const cfg = window.NVG_CONFIG && window.NVG_CONFIG.firebaseConfig;
if (!cfg || !cfg.apiKey) {
  console.warn("Firebase config missing in assets/site-config.js");
} else {
  const app = initializeApp(cfg);
  const auth = getAuth(app);
  const db = getFirestore(app);
  const LANG = (document.documentElement.getAttribute("lang") || "lv").slice(0, 2).toLowerCase();

  const I18N = {
    lv: {
      signedOutTitle: "Pieslēdzies vai izveido kontu",
      signedOutNote: "Lasīt pieredzes un komentārus var ikviens. Lai publicētu savu pieredzi, komentētu vai nospiestu „Rezonē”, nepieciešams bezmaksas konts.",
      tabLogin: "Ieiet",
      tabRegister: "Reģistrēties",
      namePh: "Tavs vārds (redzams citiem)",
      emailPh: "E-pasts",
      passPh: "Parole (min. 6 simboli)",
      btnLogin: "Ieiet kontā",
      btnRegister: "Izveidot kontu",
      btnReset: "Aizmirsi paroli?",
      btnLogout: "Iziet",
      signedInAs: "Pieslēdzies kā:",
      postHeading: "Publicēt kopīgo pieredzi vai jautājumu",
      postBtn: "Publicēt visiem",
      loginRequired: "Pieslēdzies augstāk, lai publicētu pieredzi vai komentāru.",
      resetSent: "Paroles atjaunošanas saite nosūtīta uz e-pastu!",
      needEmail: "Ievadi savu e-pasta adresi.",
      postedOk: "✓ Publicēts! Redzams visiem kopienas dalībniekiem.",
      emptyFeed: "Vēl nav neviena kopiena ieraksta. Esi pirmais!",
      resonate: "✦ Rezonē",
      comments: "Komentāri",
      commentPh: "Uzraksti komentāru vai atbildi...",
      commentBtn: "Komentēt",
      deleteBtn: "Dzēst",
      confirmDel: "Vai tiešām dzēst?",
      waitlistOk: "✓ Pieteikums saglabāts mūsu drošajā datubāzē! Paldies!"
    },
    en: {
      signedOutTitle: "Sign in or create an account",
      signedOutNote: "Anyone can read shared experiences and comments. To post, comment, or resonate, create a free account.",
      tabLogin: "Sign in",
      tabRegister: "Register",
      namePh: "Your name (public)",
      emailPh: "Email address",
      passPh: "Password (min. 6 chars)",
      btnLogin: "Sign in",
      btnRegister: "Create account",
      btnReset: "Forgot password?",
      btnLogout: "Sign out",
      signedInAs: "Signed in as:",
      postHeading: "Share an experience or question",
      postBtn: "Publish to community",
      loginRequired: "Please sign in above to post or comment.",
      resetSent: "Password reset email sent!",
      needEmail: "Enter your email address first.",
      postedOk: "✓ Published! Visible to everyone in real time.",
      emptyFeed: "No community posts yet. Be the first to share!",
      resonate: "✦ Resonates",
      comments: "Comments",
      commentPh: "Write a comment or reply...",
      commentBtn: "Reply",
      deleteBtn: "Delete",
      confirmDel: "Delete this item?",
      waitlistOk: "✓ Saved securely to the priority list! Thank you!"
    },
    ru: {
      signedOutTitle: "Войдите или создайте аккаунт",
      signedOutNote: "Читать опыт и комментарии могут все. Чтобы публиковать, комментировать и ставить «Откликается», создайте бесплатный аккаунт.",
      tabLogin: "Войти",
      tabRegister: "Регистрация",
      namePh: "Ваше имя (видно всем)",
      emailPh: "Электронная почта",
      passPh: "Пароль (мин. 6 символов)",
      btnLogin: "Войти",
      btnRegister: "Создать аккаунт",
      btnReset: "Забыли пароль?",
      btnLogout: "Выйти",
      signedInAs: "Вы вошли как:",
      postHeading: "Опубликовать опыт или вопрос",
      postBtn: "Опубликовать для всех",
      loginRequired: "Войдите выше, чтобы публиковать или комментировать.",
      resetSent: "Письмо для сброса пароля отправлено!",
      needEmail: "Сначала введите адрес электронной почты.",
      postedOk: "✓ Опубликовано! Видно всем участникам.",
      emptyFeed: "Пока нет записей сообщества. Будьте первым!",
      resonate: "✦ Откликается",
      comments: "Комментарии",
      commentPh: "Напишите комментарий или ответ...",
      commentBtn: "Отправить",
      deleteBtn: "Удалить",
      confirmDel: "Удалить эту запись?",
      waitlistOk: "✓ Заявка сохранена! Спасибо!"
    }
  };

  const T = I18N[LANG] || I18N.lv;
  const esc = (s) => String(s || "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

  function friendlyErr(err) {
    const code = (err && err.code) || "";
    if (code === "auth/invalid-credential" || code === "auth/wrong-password" || code === "auth/user-not-found") return "Nepareizs e-pasts vai parole / Invalid email or password.";
    if (code === "auth/email-already-in-use") return "Šis e-pasts jau ir reģistrēts / Email already registered.";
    if (code === "auth/weak-password") return "Parolei jābūt vismaz 6 simboliem / Password must be at least 6 characters.";
    if (code === "permission-denied") return "Piekļuve liegta — lūdzu, pieslēdzies kontā / Please sign in.";
    return (err && err.message) || "Error";
  }

  let currentUser = null;

  // --- Community Page (pieredzes.html) ---
  const expForm = document.getElementById("expForm");
  const feedEl = document.getElementById("userExpList");

  if (expForm && feedEl) {
    // Inject Auth Card right above the experience form
    const authCard = document.createElement("div");
    authCard.className = "card";
    authCard.id = "fbAuthCard";
    authCard.style.marginBottom = "24px";
    expForm.closest(".grid-2").parentNode.insertBefore(authCard, expForm.closest(".grid-2"));

    const formNote = expForm.parentNode.querySelector("p");
    const submitBtn = expForm.querySelector('button[type="submit"]');
    const authorInput = document.getElementById("expAuthor");

    const statusMsg = document.createElement("p");
    statusMsg.style.cssText = "color:var(--accent);font-weight:700;margin:10px 0 0";
    expForm.appendChild(statusMsg);

    function renderAuth(user) {
      if (user) {
        const display = user.displayName || user.email.split("@")[0];
        authCard.innerHTML = `
          <div style="display:flex;justify-content:space-between;align-items:center;gap:14px;flex-wrap:wrap">
            <div>
              <span class="badge">✓ Firebase</span>
              <strong style="margin-left:8px">${esc(T.signedInAs)} ${esc(display)}</strong>
              <small style="color:var(--text-muted);display:block">${esc(user.email)}</small>
            </div>
            <button type="button" id="fbLogoutBtn" class="btn btn-ghost">${esc(T.btnLogout)}</button>
          </div>`;
        authCard.querySelector("#fbLogoutBtn").addEventListener("click", () => signOut(auth));
        if (authorInput && !authorInput.value) authorInput.value = display;
        if (submitBtn) submitBtn.disabled = false;
        if (formNote) formNote.textContent = T.postHeading;
      } else {
        authCard.innerHTML = `
          <h2 style="margin-top:0">${esc(T.signedOutTitle)}</h2>
          <p style="color:var(--text-muted);margin-top:0">${esc(T.signedOutNote)}</p>
          <div style="display:flex;gap:8px;margin-bottom:14px">
            <button type="button" id="fbTabLogin" class="btn btn-primary" style="padding:8px 16px">${esc(T.tabLogin)}</button>
            <button type="button" id="fbTabReg" class="btn btn-ghost" style="padding:8px 16px">${esc(T.tabRegister)}</button>
          </div>
          <form id="fbAuthForm" class="form-grid" style="max-width:460px">
            <div id="fbNameWrap" style="display:none"><input id="fbName" placeholder="${esc(T.namePh)}"></div>
            <div><input id="fbEmail" type="email" required placeholder="${esc(T.emailPh)}"></div>
            <div><input id="fbPass" type="password" required minlength="6" placeholder="${esc(T.passPh)}"></div>
            <div style="display:flex;gap:10px;align-items:center;flex-wrap:wrap">
              <button type="submit" id="fbSubmitAuth" class="btn btn-primary">${esc(T.btnLogin)}</button>
              <button type="button" id="fbResetBtn" class="share-btn">${esc(T.btnReset)}</button>
            </div>
            <p id="fbAuthMsg" style="margin:0;color:var(--accent);font-size:0.9rem;font-weight:600"></p>
          </form>`;
        let mode = "login";
        const tabL = authCard.querySelector("#fbTabLogin");
        const tabR = authCard.querySelector("#fbTabReg");
        const nameW = authCard.querySelector("#fbNameWrap");
        const subA = authCard.querySelector("#fbSubmitAuth");
        const msgA = authCard.querySelector("#fbAuthMsg");

        tabL.addEventListener("click", () => {
          mode = "login";
          tabL.className = "btn btn-primary";
          tabR.className = "btn btn-ghost";
          nameW.style.display = "none";
          subA.textContent = T.btnLogin;
          msgA.textContent = "";
        });
        tabR.addEventListener("click", () => {
          mode = "register";
          tabR.className = "btn btn-primary";
          tabL.className = "btn btn-ghost";
          nameW.style.display = "block";
          subA.textContent = T.btnRegister;
          msgA.textContent = "";
        });
        authCard.querySelector("#fbResetBtn").addEventListener("click", async () => {
          const email = authCard.querySelector("#fbEmail").value.trim();
          if (!email) { msgA.textContent = T.needEmail; return; }
          try {
            await sendPasswordResetEmail(auth, email);
            msgA.textContent = T.resetSent;
          } catch (e) { msgA.textContent = friendlyErr(e); }
        });
        authCard.querySelector("#fbAuthForm").addEventListener("submit", async (e) => {
          e.preventDefault();
          const email = authCard.querySelector("#fbEmail").value.trim();
          const pass = authCard.querySelector("#fbPass").value;
          const name = authCard.querySelector("#fbName").value.trim();
          msgA.textContent = "...";
          try {
            if (mode === "register") {
              const cred = await createUserWithEmailAndPassword(auth, email, pass);
              if (name) await updateProfile(cred.user, { displayName: name });
            } else {
              await signInWithEmailAndPassword(auth, email, pass);
            }
          } catch (err) { msgA.textContent = friendlyErr(err); }
        });
        if (submitBtn) submitBtn.disabled = true;
        if (formNote) formNote.textContent = T.loginRequired;
      }
    }

    // Intercept form submission in capture phase so localStorage fallback does not duplicate
    expForm.addEventListener("submit", async (e) => {
      e.preventDefault();
      e.stopImmediatePropagation();
      if (!currentUser) { statusMsg.textContent = T.loginRequired; return; }
      const author = (document.getElementById("expAuthor").value.trim() || currentUser.displayName || currentUser.email.split("@")[0]).slice(0, 60);
      const type = document.getElementById("expType").value;
      const text = document.getElementById("expText").value.trim();
      if (text.length < 3) return;
      submitBtn.disabled = true;
      try {
        await addDoc(collection(db, "experiences"), {
          author,
          authorUid: currentUser.uid,
          type,
          text,
          lang: LANG,
          resonateCount: 0,
          resonateUids: [],
          commentCount: 0,
          createdAt: serverTimestamp()
        });
        document.getElementById("expText").value = "";
        statusMsg.textContent = T.postedOk;
      } catch (err) {
        statusMsg.textContent = friendlyErr(err);
      } finally {
        submitBtn.disabled = !currentUser;
      }
    }, true);

    const openCommentUnsubs = {};
    let latestDocs = [];

    function renderFeed() {
      if (!latestDocs.length) {
        feedEl.innerHTML = `<div class="card"><p style="margin:0;color:var(--text-muted)">${esc(T.emptyFeed)}</p></div>`;
        return;
      }
      feedEl.innerHTML = latestDocs.map((d) => {
        const dt = d.createdAt && d.createdAt.toDate ? d.createdAt.toDate().toISOString().slice(0, 10) : "";
        const liked = currentUser && Array.isArray(d.resonateUids) && d.resonateUids.includes(currentUser.uid);
        const canDel = currentUser && d.authorUid === currentUser.uid;
        return `
          <article class="card" data-exp-id="${esc(d.id)}">
            <div style="display:flex;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-bottom:8px">
              <strong>${esc(d.author)}</strong>
              <span class="badge">${esc(d.type)}</span>
            </div>
            <p style="margin:0 0 12px;white-space:pre-line">${esc(d.text)}</p>
            <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap">
              <div style="display:flex;gap:8px;flex-wrap:wrap">
                <button class="share-btn fb-resonate" type="button" data-id="${esc(d.id)}" style="${liked ? "border-color:var(--accent);color:var(--accent)" : ""}">${esc(T.resonate)} (${d.resonateCount || 0})</button>
                <button class="share-btn fb-toggle-comments" type="button" data-id="${esc(d.id)}">💬 ${esc(T.comments)} (${d.commentCount || 0})</button>
                ${canDel ? `<button class="share-btn fb-del-exp" type="button" data-id="${esc(d.id)}">${esc(T.deleteBtn)}</button>` : ""}
              </div>
              <small style="color:var(--text-muted)">${esc(dt)} ${d.lang ? "• " + esc(d.lang.toUpperCase()) : ""}</small>
            </div>
            <div class="fb-comments-box" id="comments-${esc(d.id)}" style="display:none;margin-top:14px;padding-top:12px;border-top:1px solid var(--border)">
              <div class="fb-comments-list" style="display:grid;gap:8px;margin-bottom:10px"></div>
              <form class="fb-comment-form" data-id="${esc(d.id)}" style="display:flex;gap:8px;flex-wrap:wrap">
                <input class="fb-comment-input" required placeholder="${esc(T.commentPh)}" style="flex:1;min-width:180px">
                <button type="submit" class="btn btn-primary" style="padding:8px 14px">${esc(T.commentBtn)}</button>
              </form>
            </div>
          </article>`;
      }).join("");

      feedEl.querySelectorAll(".fb-resonate").forEach((btn) => {
        btn.addEventListener("click", async () => {
          if (!currentUser) { alert(T.loginRequired); return; }
          const id = btn.dataset.id;
          const item = latestDocs.find((x) => x.id === id);
          if (!item) return;
          const liked = Array.isArray(item.resonateUids) && item.resonateUids.includes(currentUser.uid);
          try {
            await updateDoc(doc(db, "experiences", id), {
              resonateUids: liked ? arrayRemove(currentUser.uid) : arrayUnion(currentUser.uid),
              resonateCount: increment(liked ? -1 : 1)
            });
          } catch (err) { alert(friendlyErr(err)); }
        });
      });

      feedEl.querySelectorAll(".fb-del-exp").forEach((btn) => {
        btn.addEventListener("click", async () => {
          if (!confirm(T.confirmDel)) return;
          try { await deleteDoc(doc(db, "experiences", btn.dataset.id)); }
          catch (err) { alert(friendlyErr(err)); }
        });
      });

      feedEl.querySelectorAll(".fb-toggle-comments").forEach((btn) => {
        btn.addEventListener("click", () => {
          const id = btn.dataset.id;
          const box = document.getElementById("comments-" + id);
          const show = box.style.display === "none";
          box.style.display = show ? "block" : "none";
          if (show && !openCommentUnsubs[id]) {
            const listEl = box.querySelector(".fb-comments-list");
            const cq = query(collection(db, "experiences", id, "comments"), orderBy("createdAt", "asc"));
            openCommentUnsubs[id] = onSnapshot(cq, (snap) => {
              listEl.innerHTML = snap.docs.map((cd) => {
                const c = cd.data();
                const dt = c.createdAt && c.createdAt.toDate ? c.createdAt.toDate().toISOString().slice(0, 10) : "";
                const canD = currentUser && c.authorUid === currentUser.uid;
                return `<div style="padding:10px 12px;border-radius:10px;background:rgba(163,255,62,0.06);border:1px solid var(--border)">
                  <div style="display:flex;justify-content:space-between;gap:8px;font-size:0.85rem">
                    <strong>${esc(c.author)}</strong>
                    <span style="color:var(--text-muted)">${esc(dt)} ${canD ? `<button type="button" class="share-btn fb-del-c" data-exp="${esc(id)}" data-cid="${esc(cd.id)}" style="padding:1px 7px;font-size:0.72rem">${esc(T.deleteBtn)}</button>` : ""}</span>
                  </div>
                  <p style="margin:4px 0 0;font-size:0.94rem">${esc(c.text)}</p>
                </div>`;
              }).join("");
              listEl.querySelectorAll(".fb-del-c").forEach((dbtn) => {
                dbtn.addEventListener("click", async () => {
                  try {
                    await deleteDoc(doc(db, "experiences", dbtn.dataset.exp, "comments", dbtn.dataset.cid));
                    await updateDoc(doc(db, "experiences", dbtn.dataset.exp), { commentCount: increment(-1) });
                  } catch (err) { alert(friendlyErr(err)); }
                });
              });
            });
          }
        });
      });

      feedEl.querySelectorAll(".fb-comment-form").forEach((cf) => {
        cf.addEventListener("submit", async (e) => {
          e.preventDefault();
          if (!currentUser) { alert(T.loginRequired); return; }
          const id = cf.dataset.id;
          const inp = cf.querySelector(".fb-comment-input");
          const txt = inp.value.trim();
          if (!txt) return;
          try {
            await addDoc(collection(db, "experiences", id, "comments"), {
              author: currentUser.displayName || currentUser.email.split("@")[0],
              authorUid: currentUser.uid,
              text: txt,
              createdAt: serverTimestamp()
            });
            await updateDoc(doc(db, "experiences", id), { commentCount: increment(1) });
            inp.value = "";
          } catch (err) { alert(friendlyErr(err)); }
        });
      });
    }

    onAuthStateChanged(auth, (user) => {
      currentUser = user;
      renderAuth(user);
      renderFeed();
    });

    const expQuery = query(collection(db, "experiences"), orderBy("createdAt", "desc"), limit(50));
    onSnapshot(expQuery, (snap) => {
      latestDocs = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      renderFeed();
    });
  }

  // --- Course Waitlist Form (kurss.html -> Firestore write-only collection) ---
  const wlForm = document.getElementById("mailtoCourseForm");
  if (wlForm) {
    wlForm.addEventListener("submit", async (e) => {
      e.preventDefault();
      e.stopImmediatePropagation();
      const msg = document.getElementById("waitlistMsg");
      const name = document.getElementById("wlName").value.trim();
      const email = document.getElementById("wlEmail").value.trim();
      const plan = document.getElementById("wlPlan").value;
      const question = document.getElementById("wlQuestion").value.trim();
      try {
        await addDoc(collection(db, "waitlist"), {
          name,
          email,
          plan,
          question,
          lang: LANG,
          createdAt: serverTimestamp()
        });
        wlForm.reset();
        if (msg) msg.textContent = T.waitlistOk;
      } catch (err) {
        if (msg) msg.textContent = friendlyErr(err);
      }
    }, true);
  }
}
