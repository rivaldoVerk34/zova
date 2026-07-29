(function(){const e=document.createElement("link").relList;if(e&&e.supports&&e.supports("modulepreload"))return;for(const r of document.querySelectorAll('link[rel="modulepreload"]'))i(r);new MutationObserver(r=>{for(const n of r)if(n.type==="childList")for(const o of n.addedNodes)o.tagName==="LINK"&&o.rel==="modulepreload"&&i(o)}).observe(document,{childList:!0,subtree:!0});function t(r){const n={};return r.integrity&&(n.integrity=r.integrity),r.referrerPolicy&&(n.referrerPolicy=r.referrerPolicy),r.crossOrigin==="use-credentials"?n.credentials="include":r.crossOrigin==="anonymous"?n.credentials="omit":n.credentials="same-origin",n}function i(r){if(r.ep)return;r.ep=!0;const n=t(r);fetch(r.href,n)}})();const G="zova_theme_preference";function L(){return localStorage.getItem(G)||"system"}function V(a){localStorage.setItem(G,a),$(a)}function $(a){const e=document.documentElement;if(a==="system"){const t=window.matchMedia("(prefers-color-scheme: dark)").matches;e.setAttribute("data-theme",t?"dark":"light")}else e.setAttribute("data-theme",a)}function ee(){const a=L();$(a),window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change",()=>{L()==="system"&&$("system")})}const x={appName:"ZOVA Global",tagline:"Social Commerce & Tontine Digitale Communautaire",searchPlaceholder:"Rechercher un produit, marque ou catégorie (Ctrl+K)...",feedTitle:"🛍 Feed Produit & Live Commerce",architectureTitle:"🏗 Infrastructure Scalable (10M+)",componentsTitle:"🧩 Design System & Ergonomie",themeToggle:"Thème",langSelect:"Langue",currencySelect:"Devise",inStock:"En Stock",lowStock:"Stock Limité",outOfStock:"Rupture",orderBtn:"Acheter maintenant",outOfStockBtn:"Indisponible",orderSuccessToast:"Commande validée avec succès !",commandPalettePlaceholder:"Que souhaitez-vous faire ? (Naviguer, Changer de langue, Thème...)",commandPaletteHint:"Appuyez sur Échap pour fermer",liveFeedControl:"Contrôleur d'États & Ergonomie Live",stateSuccess:"Données Live",stateLoading:"Squelette / Loading",stateEmpty:"Liste Vide",stateError:"Erreur Réseau (503)",emptyTitle:"Aucun produit disponible",emptyDesc:"Aucun résultat ne correspond à votre recherche actuelle.",errorTitle:"Connexion au microservice interrompue",retryBtn:"Rétablir la connexion",currencyLabel:"Devise principale",tontineLabel:"Payer par Tontine Digitale (4x sans frais)",escrowLabel:"🔒 Argent Sécurisé en Séquestre",relaisLabel:"📍 Point Relais Quartier",coAchatLabel:"👥 Co-Achat Groupé (-30%)"},te={fr:x,en:{...x,tagline:"Social Commerce & Community Digital Tontine",searchPlaceholder:"Search product, brand or category (Ctrl+K)...",feedTitle:"🛍 Product Feed & Live Commerce",orderBtn:"Buy Now",outOfStockBtn:"Unavailable",orderSuccessToast:"Order confirmed successfully!",tontineLabel:"Pay via Digital Tontine (4 installments)",escrowLabel:"🔒 Funds Held in Escrow",relaisLabel:"📍 Local Neighborhood Pickup",coAchatLabel:"👥 Group Buying Discount (-30%)"},es:{...x,tagline:"Comercio Social y Tontina Digital Comunitaria",orderBtn:"Comprar Ahora",tontineLabel:"Pagar con Tontina Digital",escrowLabel:"🔒 Fondos en Depósito de Garantía",relaisLabel:"📍 Punto de Recogida Barrio",coAchatLabel:"👥 Compra Grupal (-30%)"},ar:{...x,appName:"ZOVA التجارة العالمية",tagline:"التجارة الاجتماعية والجمعية الرقمية المباشرة",searchPlaceholder:"ابحث عن منتج أو علامة تجارية (Ctrl+K)...",orderBtn:"اشترِ الآن",tontineLabel:"الدفع عبر الجمعية الرقمية (التونتين)",escrowLabel:"🔒 أموالك محمية في حساب الضمان",relaisLabel:"📍 نقطة استلام حي قريبة",coAchatLabel:"👥 شراء جماعي مخصم (-30%)"},fon:{...x,appName:"ZOVA Fon",tagline:"Nu axɔ̀ ɖɔ gbé ji kpo Tontine ɖagbe kpo",searchPlaceholder:"Ba nu e a jlo na xɔ̀ e...",orderBtn:"Xɔ̀ din víví",tontineLabel:"Su kpo Tontine Digitale kpo (Azan 4)",escrowLabel:"🔒 Akwɛ to we glɔ (Escrow)",relaisLabel:"📍 Fi e a na yí nu te mɛ",coAchatLabel:"👥 Xɔ̀ mɛ gégé kpo (-30%)"},yoruba:{...x,appName:"ZOVA Yoruba",tagline:"Oja lori ayelujara ati Egbe Tontine ti Agbegbe",searchPlaceholder:"Waworan awon oja ati ami...",orderBtn:"Rajesinu nisisiyi",tontineLabel:"San pẹlu Tontine Digitale",escrowLabel:"🔒 Owo wa ni Aabo Escrow",relaisLabel:"📍 Oji ti Agbegbe",coAchatLabel:"👥 Ra papo pẹlu awọn miiran (-30%)"},wolof:{...x,appName:"ZOVA Wolof",tagline:"Jënd ak njaay ci internet ak Tontine bu yomb",searchPlaceholder:"Wër lu nga bëgg jënd...",orderBtn:"Jënd ko leegi",tontineLabel:"Feyal ci Tontine Digitale",escrowLabel:"🔒 Khaliss bi mo ngi aartu ci Escrow",relaisLabel:"📍 Barab bu jege fi nga dëkk",coAchatLabel:"👥 Jëndandoo mbolo (-30%)"},swahili:{...x,appName:"ZOVA Swahili",tagline:"Biashara ya Mtandaoni na Tontine ya Kidijitali",searchPlaceholder:"Tafuta bidhaa au kitengo...",orderBtn:"Nunua Sasa",tontineLabel:"Lipa kwa Tontine ya Kidijitali",escrowLabel:"🔒 Pesa Zimehifadhiwa kwa Salama",relaisLabel:"📍 Kituo cha Utoaji cha Mtaani",coAchatLabel:"👥 Nunua kwa Pamoja (-30%)"},lingala:{...x,appName:"ZOVA Lingala",tagline:"Sombela mpe teka na internet na Tontine ya sika",searchPlaceholder:"Luka eloko olingi kosomba...",orderBtn:"Somba Sikoyo",tontineLabel:"Futa na Tontine Digitale",escrowLabel:"🔒 Mbongo eza kobatela malamamu (Escrow)",relaisLabel:"📍 Esika ya kozwa biloko pene na ndako",coAchatLabel:"👥 Somba na bato ebele (-30%)"}},R={EUR:{symbol:"€",rate:1,locale:"fr-FR"},USD:{symbol:"$",rate:1.09,locale:"en-US"},GBP:{symbol:"£",rate:.85,locale:"en-GB"},JPY:{symbol:"¥",rate:165.5,locale:"ja-JP"},AED:{symbol:"AED",rate:4.01,locale:"ar-AE"},XOF:{symbol:"FCFA",rate:655.95,locale:"fr-BJ"},NGN:{symbol:"₦",rate:1650,locale:"en-NG"},KES:{symbol:"KSh",rate:140,locale:"sw-KE"}},K="zova_i18n_lang",W="zova_i18n_currency";function N(){return localStorage.getItem(K)||"fr"}function q(a){localStorage.setItem(K,a),document.documentElement.setAttribute("lang",a),a==="ar"?document.documentElement.setAttribute("dir","rtl"):document.documentElement.setAttribute("dir","ltr")}function J(){return localStorage.getItem(W)||"EUR"}function Y(a){localStorage.setItem(W,a)}function T(){return te[N()]||x}function C(a){const e=J(),t=R[e]||R.EUR,i=a*t.rate;return new Intl.NumberFormat(t.locale,{style:"currency",currency:e}).format(i)}const ie=[{id:"prod_101",title:"Casque Audio Sans Fil Pro Studio",category:"Électronique",price:249.99,rating:4.8,stock:45,status:"in_stock",imageUrl:"https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500&auto=format&fit=crop&q=80",description:"Réduction de bruit active hybride ANC, 40 heures d'autonomie, son HD sans perte."},{id:"prod_102",title:"Montre Connectée Ultra Fit X",category:"Wearables",price:199,rating:4.6,stock:8,status:"low_stock",imageUrl:"https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=500&auto=format&fit=crop&q=80",description:"Capteur cardiaque PPG avancé, étanche 50m, écran OLED Always-On."},{id:"prod_103",title:"Objectif Photo 85mm F/1.4 Art",category:"Photo & Vidéo",price:899,rating:4.9,stock:0,status:"out_of_stock",imageUrl:"https://images.unsplash.com/photo-1617005082133-548c4dd27f35?w=500&auto=format&fit=crop&q=80",description:"Bokeh d'exception, piqué haute résolution pour portraits professionnels."},{id:"prod_104",title:"Clavier Mécanique RGB Wireless",category:"Informatique",price:149.5,rating:4.7,stock:120,status:"in_stock",imageUrl:"https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=500&auto=format&fit=crop&q=80",description:"Switches hotswap tactiles, châssis en aluminium anodisé, rétroéclairage per-key."}];async function ae(a,e=""){if(await new Promise(i=>setTimeout(i,400)),a==="error")return{success:!1,error:{code:"API_GATEWAY_TIMEOUT",message:"Impossible de joindre le microservice Catalogue (HTTP 503). Service temporairement indisponible.",details:"Circuit Breaker OPEN after 5 failed consecutive retries."},meta:{timestamp:new Date().toISOString(),request_id:`req_${Math.random().toString(36).substring(2,9)}`}};if(a==="empty")return{success:!0,data:[],meta:{timestamp:new Date().toISOString(),request_id:`req_${Math.random().toString(36).substring(2,9)}`}};let t=ie;if(e.trim().length>0){const i=e.toLowerCase();t=t.filter(r=>r.title.toLowerCase().includes(i)||r.category.toLowerCase().includes(i))}return{success:!0,data:t,meta:{timestamp:new Date().toISOString(),request_id:`req_${Math.random().toString(36).substring(2,9)}`}}}function u(a){const e=document.createElement("button");e.type="button",a.id&&(e.id=a.id);const t=a.variant||"primary",i=a.size||"md";return e.className=`btn btn-${t} btn-${i}`,(a.isDisabled||a.isLoading)&&(e.disabled=!0),a.ariaLabel&&e.setAttribute("aria-label",a.ariaLabel),a.isLoading?(e.setAttribute("aria-busy","true"),e.innerHTML=`
      <span class="badge-pulse-dot" aria-hidden="true"></span>
      <span>${a.label}</span>
    `):e.innerHTML=`
      ${a.iconLeft?`<span class="btn-icon-left" aria-hidden="true">${a.iconLeft}</span>`:""}
      <span>${a.label}</span>
      ${a.iconRight?`<span class="btn-icon-right" aria-hidden="true">${a.iconRight}</span>`:""}
    `,a.onClick&&e.addEventListener("click",a.onClick),e}function E(a){const e=document.createElement("div");e.className="input-wrapper";const t=`label-${a.id}`,i=`helper-${a.id}`,r=`error-${a.id}`,n=document.createElement("label");n.id=t,n.htmlFor=a.id,n.className="input-label",n.textContent=a.label+(a.isRequired?" *":""),e.appendChild(n);const o=document.createElement("div");o.className="input-container";const s=document.createElement("input");s.id=a.id,s.type=a.type||"text",s.className=`input-field ${a.error?"input-field--error":""}`,s.placeholder=a.placeholder||"",s.value=a.value||"",s.disabled=!!a.isDisabled,a.isRequired&&(s.required=!0);const c=[];if(a.helperText&&c.push(i),a.error&&(c.push(r),s.setAttribute("aria-invalid","true")),c.length>0&&s.setAttribute("aria-describedby",c.join(" ")),a.onChange&&s.addEventListener("input",l=>{const m=l.target.value;a.onChange?.(m)}),o.appendChild(s),e.appendChild(o),a.error){const l=document.createElement("span");l.id=r,l.className="input-helper input-helper--error",l.setAttribute("role","alert"),l.textContent=a.error,e.appendChild(l)}else if(a.helperText){const l=document.createElement("span");l.id=i,l.className="input-helper",l.textContent=a.helperText,e.appendChild(l)}return e}function re(a){const e=document.createElement("span"),t=a.variant||"neutral";if(e.className=`badge badge-${t}`,a.pulse){const r=document.createElement("span");r.className="badge-pulse-dot",r.setAttribute("aria-hidden","true"),e.appendChild(r)}const i=document.createElement("span");return i.textContent=a.label,e.appendChild(i),e}function ne(){const a=document.createElement("div");return a.className="card",a.setAttribute("aria-hidden","true"),a.innerHTML=`
    <div class="skeleton" style="height: 180px; width: 100%; margin-bottom: 1rem;"></div>
    <div class="skeleton" style="height: 20px; width: 70%; margin-bottom: 0.5rem;"></div>
    <div class="skeleton" style="height: 14px; width: 40%; margin-bottom: 1rem;"></div>
    <div class="skeleton" style="height: 36px; width: 100%;"></div>
  `,a}function se(a){const e=document.createElement("div");e.className="state-container",e.setAttribute("role","region"),e.setAttribute("aria-label",a.title);const t=document.createElement("div");t.className="state-icon-wrapper",t.innerHTML=a.iconSvg||`
    <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
      <path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"></path>
      <polyline points="3.27 6.96 12 12.01 20.73 6.96"></polyline>
      <line x1="12" y1="22.08" x2="12" y2="12"></line>
    </svg>
  `,e.appendChild(t);const i=document.createElement("h3");i.className="state-title",i.textContent=a.title,e.appendChild(i);const r=document.createElement("p");if(r.className="state-description",r.textContent=a.description,e.appendChild(r),a.actionLabel&&a.onAction){const n=u({label:a.actionLabel,variant:"primary",size:"md",onClick:a.onAction});e.appendChild(n)}return e}function oe(a){const e=document.createElement("div");e.className="state-container",e.style.borderColor="var(--color-error)",e.style.backgroundColor="var(--color-error-bg)",e.setAttribute("role","alert");const t=document.createElement("div");t.className="state-icon-wrapper",t.style.backgroundColor="rgba(239, 68, 68, 0.2)",t.style.color="var(--color-error)",t.innerHTML=`
    <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
      <circle cx="12" cy="12" r="10"></circle>
      <line x1="12" y1="8" x2="12" y2="12"></line>
      <line x1="12" y1="16" x2="12.01" y2="16"></line>
    </svg>
  `,e.appendChild(t);const i=document.createElement("h3");i.className="state-title",i.textContent=a.title||"Une erreur est survenue",e.appendChild(i);const r=document.createElement("p");if(r.className="state-description",r.textContent=a.errorMessage,e.appendChild(r),a.errorCode){const n=document.createElement("span");n.className="badge badge-error",n.style.marginBottom="1.25rem",n.textContent=`CODE: ${a.errorCode}`,e.appendChild(n)}if(a.onRetry){const n=u({label:"Réessayer la connexion",variant:"danger",size:"md",onClick:a.onRetry});e.appendChild(n)}return e}class Q{element;firstFocusable=null;lastFocusable=null;previousActiveElement=null;constructor(e){this.element=e}activate(){this.previousActiveElement=document.activeElement,this.updateFocusableElements(),this.firstFocusable&&this.firstFocusable.focus(),this.element.addEventListener("keydown",this.handleKeyDown)}deactivate(){this.element.removeEventListener("keydown",this.handleKeyDown),this.previousActiveElement&&typeof this.previousActiveElement.focus=="function"&&this.previousActiveElement.focus()}updateFocusableElements(){const t=Array.from(this.element.querySelectorAll('button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])')).filter(i=>!i.hasAttribute("disabled")&&i.offsetParent!==null);this.firstFocusable=t[0]||null,this.lastFocusable=t[t.length-1]||null}handleKeyDown=e=>{e.key==="Tab"&&(this.updateFocusableElements(),e.shiftKey?document.activeElement===this.firstFocusable&&(e.preventDefault(),this.lastFocusable?.focus()):document.activeElement===this.lastFocusable&&(e.preventDefault(),this.firstFocusable?.focus()))}}class P{overlay;dialog;focusTrap;onCloseCallback;constructor(e){this.onCloseCallback=e.onClose,this.overlay=document.createElement("div"),this.overlay.className="modal-overlay",this.overlay.setAttribute("role","dialog"),this.overlay.setAttribute("aria-modal","true"),this.overlay.setAttribute("aria-labelledby","modal-title"),this.dialog=document.createElement("div"),this.dialog.className="modal-dialog";const t=document.createElement("div");t.style.display="flex",t.style.alignItems="center",t.style.justifyContent="space-between",t.style.marginBottom="1rem";const i=document.createElement("h3");i.id="modal-title",i.style.fontSize="var(--font-size-xl)",i.textContent=e.title,t.appendChild(i);const r=u({label:"×",variant:"ghost",size:"sm",ariaLabel:"Fermer la boîte de dialogue",onClick:()=>this.close()});t.appendChild(r),this.dialog.appendChild(t);const n=document.createElement("div");if(n.style.marginBottom="1.5rem",typeof e.content=="string"?n.innerHTML=e.content:n.appendChild(e.content),this.dialog.appendChild(n),e.confirmLabel||e.cancelLabel){const o=document.createElement("div");if(o.style.display="flex",o.style.justifyContent="flex-end",o.style.gap="0.75rem",e.cancelLabel){const s=u({label:e.cancelLabel,variant:"secondary",size:"md",onClick:()=>this.close()});o.appendChild(s)}if(e.confirmLabel&&e.onConfirm){const s=u({label:e.confirmLabel,variant:"primary",size:"md",onClick:()=>{e.onConfirm?.(),this.close()}});o.appendChild(s)}this.dialog.appendChild(o)}this.overlay.appendChild(this.dialog),document.body.appendChild(this.overlay),this.focusTrap=new Q(this.dialog),this.overlay.addEventListener("click",o=>{o.target===this.overlay&&this.close()}),document.addEventListener("keydown",this.handleKeyDown)}open(){requestAnimationFrame(()=>{this.overlay.classList.add("open"),this.focusTrap.activate()})}close(){this.overlay.classList.remove("open"),this.focusTrap.deactivate(),document.removeEventListener("keydown",this.handleKeyDown),setTimeout(()=>{this.overlay.remove(),this.onCloseCallback?.()},200)}handleKeyDown=e=>{e.key==="Escape"&&this.close()}}class le{container;constructor(){this.container=document.createElement("div"),this.container.className="toast-container",this.container.setAttribute("aria-live","polite"),this.container.setAttribute("aria-atomic","true"),document.body.appendChild(this.container)}show(e,t="info",i=4e3){const r=document.createElement("div");r.className=`toast toast-${t}`;const n={success:"✓",error:"✕",warning:"⚠",info:"ℹ"};r.innerHTML=`
      <span class="badge badge-${t}" style="border-radius:50%; width:24px; height:24px; display:inline-flex; align-items:center; justify-content:center;">${n[t]}</span>
      <div style="flex: 1; font-size: var(--font-size-sm);">${e}</div>
    `,this.container.appendChild(r),setTimeout(()=>{r.style.opacity="0",r.style.transform="translateX(100%)",r.style.transition="all 0.3s ease",setTimeout(()=>r.remove(),300)},i)}}const p=new le;class ce{overlay;focusTrap;items=[];selectedIndex=0;onStateChange;constructor(e){this.onStateChange=e,this.overlay=document.createElement("div"),this.overlay.className="modal-overlay",this.overlay.setAttribute("role","dialog"),this.overlay.setAttribute("aria-modal","true"),this.overlay.setAttribute("aria-label","Palette de commandes");const t=document.createElement("div");t.className="modal-dialog",t.style.maxWidth="640px",t.style.padding="1.25rem",t.style.borderRadius="var(--radius-xl)",this.overlay.appendChild(t),document.body.appendChild(this.overlay),this.focusTrap=new Q(t),this.initGlobalShortcut()}initGlobalShortcut(){window.addEventListener("keydown",e=>{(e.metaKey||e.ctrlKey)&&e.key.toLowerCase()==="k"&&(e.preventDefault(),this.open())})}open(){this.buildItems(),this.selectedIndex=0,this.renderContent(),this.overlay.classList.add("open"),this.focusTrap.activate(),document.addEventListener("keydown",this.handleKeyDown);const e=this.overlay.querySelector("input");e&&e.focus()}close(){this.overlay.classList.remove("open"),this.focusTrap.deactivate(),document.removeEventListener("keydown",this.handleKeyDown)}buildItems(){this.items=[{id:"lang-fr",category:"🌐 Langues / Languages",label:"Passer en Français (FR)",action:()=>this.selectLanguage("fr")},{id:"lang-en",category:"🌐 Langues / Languages",label:"Switch to English (EN)",action:()=>this.selectLanguage("en")},{id:"lang-es",category:"🌐 Langues / Languages",label:"Cambiar a Español (ES)",action:()=>this.selectLanguage("es")},{id:"lang-ar",category:"🌐 Langues / Languages",label:"التبديل إلى العربية (AR RTL)",action:()=>this.selectLanguage("ar")},{id:"curr-eur",category:"💱 Devises / Currencies",label:"Devise: Euro (€ EUR)",action:()=>this.selectCurrency("EUR")},{id:"curr-usd",category:"💱 Devises / Currencies",label:"Currency: US Dollar ($ USD)",action:()=>this.selectCurrency("USD")},{id:"curr-gbp",category:"💱 Devises / Currencies",label:"Currency: British Pound (£ GBP)",action:()=>this.selectCurrency("GBP")},{id:"curr-jpy",category:"💱 Devises / Currencies",label:"Currency: Japanese Yen (¥ JPY)",action:()=>this.selectCurrency("JPY")},{id:"curr-aed",category:"💱 Devises / Currencies",label:"Currency: UAE Dirham (AED)",action:()=>this.selectCurrency("AED")},{id:"nav-home",category:"🚀 Navigation",label:"Aller à l'Accueil",action:()=>this.navigate("home")},{id:"nav-feed",category:"🚀 Navigation",label:"Aller au Feed & Catalogue",action:()=>this.navigate("feed")},{id:"nav-live",category:"🚀 Navigation",label:"Aller au Live Stream Studio",action:()=>this.navigate("live")},{id:"nav-auctions",category:"🚀 Navigation",label:"Aller aux Enchères Live (Anti-Sniping)",action:()=>this.navigate("auctions")},{id:"nav-messages",category:"🚀 Navigation",label:"Aller à la Messagerie Super-Sociale",action:()=>this.navigate("messages")},{id:"nav-aichat",category:"🚀 Navigation",label:"Aller à l'Assistant AI",action:()=>this.navigate("aichat")},{id:"nav-dons",category:"🚀 Navigation",label:"Aller aux Dons & Impact Social",action:()=>this.navigate("dons")},{id:"nav-wallet",category:"🚀 Navigation",label:"Aller au Portefeuille Sécurisé",action:()=>this.navigate("wallet")},{id:"nav-arch",category:"🚀 Navigation",label:"Aller à l'Architecture Scale 10M+",action:()=>this.navigate("architecture")},{id:"theme-toggle",category:"🎨 Apparence / Theme",label:`Basculer Thème (Actuel: ${L().toUpperCase()})`,action:()=>{const e=L()==="dark"?"light":"dark";V(e),p.show(`Thème mis à jour : ${e.toUpperCase()}`,"info"),this.close(),this.onStateChange()}}]}navigate(e){this.close(),window.navigateToTab?.(e)}selectLanguage(e){q(e),p.show(`Langue modifiée : ${e.toUpperCase()}`,"success"),this.close(),this.onStateChange()}selectCurrency(e){Y(e),p.show(`Devise internationale : ${e}`,"success"),this.close(),this.onStateChange()}renderContent(e=""){const t=this.overlay.querySelector(".modal-dialog");if(!t)return;const i=this.items.filter(s=>s.label.toLowerCase().includes(e.toLowerCase())||s.category.toLowerCase().includes(e.toLowerCase())),r=T();t.innerHTML=`
      <div style="display:flex; align-items:center; gap:0.75rem; border-bottom:1px solid var(--border-subtle); padding-bottom:0.75rem; margin-bottom:1rem;">
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <circle cx="11" cy="11" r="8"></circle>
          <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
        </svg>
        <input type="text" placeholder="${r.commandPalettePlaceholder}" style="width:100%; background:transparent; border:none; color:var(--text-primary); font-size:1.1rem; outline:none;" value="${e}">
        <span style="font-size:0.75rem; background:var(--bg-muted); padding:0.25rem 0.5rem; border-radius:var(--radius-sm); color:var(--text-tertiary);">ESC</span>
      </div>

      <div class="command-list" style="max-height:320px; overflow-y:auto; display:flex; flex-direction:column; gap:0.25rem;">
        ${i.length===0?'<div style="padding:1rem; text-align:center; color:var(--text-tertiary);">Aucune commande trouvée</div>':""}
        ${i.map((s,c)=>`
          <button type="button" class="command-item ${c===this.selectedIndex?"selected":""}" data-index="${c}" style="
            display:flex; align-items:center; justify-content:space-between; width:100%; padding:0.75rem 1rem; border-radius:var(--radius-md); border:none; background:${c===this.selectedIndex?"var(--color-primary-light)":"transparent"}; color:${c===this.selectedIndex?"var(--color-primary)":"var(--text-primary)"}; font-size:0.95rem; cursor:pointer; text-align:left;
          ">
            <span>${s.label}</span>
            <span style="font-size:0.75rem; opacity:0.6;">${s.category}</span>
          </button>
        `).join("")}
      </div>

      <div style="margin-top:1rem; pt-0.5rem; border-top:1px solid var(--border-subtle); font-size:0.75rem; color:var(--text-tertiary); display:flex; justify-content:space-between;">
        <span>↑↓ Naviguer • Enter Sélectionner</span>
        <span>${r.commandPaletteHint}</span>
      </div>
    `,t.querySelectorAll(".command-item").forEach((s,c)=>{s.addEventListener("click",()=>{i[c].action()})});const o=t.querySelector("input");o&&o.addEventListener("input",s=>{const c=s.target.value;this.selectedIndex=0,this.renderContent(c);const l=this.overlay.querySelector("input");l&&(l.value=c,l.focus())})}handleKeyDown=e=>{if(e.key==="Escape"){this.close();return}const t=this.items;e.key==="ArrowDown"?(e.preventDefault(),this.selectedIndex=(this.selectedIndex+1)%t.length,this.renderContent()):e.key==="ArrowUp"?(e.preventDefault(),this.selectedIndex=(this.selectedIndex-1+t.length)%t.length,this.renderContent()):e.key==="Enter"&&(e.preventDefault(),t[this.selectedIndex]&&t[this.selectedIndex].action())}}const _="zova_auth_state",O={id:"usr_demo_88",email:"alex.dev@zova.app",fullName:"Alex Vance",avatarUrl:"https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80",role:"user",walletBalance:250,currency:"EUR"};class de{state;listeners=[];constructor(){const e=localStorage.getItem(_);if(e)try{this.state=JSON.parse(e)}catch{this.state={isAuthenticated:!0,user:O,token:"jwt_mock_token_initial"}}else this.state={isAuthenticated:!0,user:O,token:"jwt_mock_token_initial"},this.saveState()}getState(){return this.state}subscribe(e){return this.listeners.push(e),()=>{this.listeners=this.listeners.filter(t=>t!==e)}}notify(){this.saveState(),this.listeners.forEach(e=>e(this.state))}saveState(){localStorage.setItem(_,JSON.stringify(this.state))}async login(e,t){if(await new Promise(r=>setTimeout(r,400)),!e||!t)return{success:!1,error:"Veuillez remplir l'adresse email et le mot de passe."};if(t.length<4)return{success:!1,error:"Le mot de passe doit contenir au moins 4 caractères."};const i={id:`usr_${Math.random().toString(36).substring(2,9)}`,email:e,fullName:e.split("@")[0].toUpperCase(),avatarUrl:"https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150&auto=format&fit=crop&q=80",role:"user",walletBalance:250,currency:"EUR"};return this.state={isAuthenticated:!0,user:i,token:`jwt_token_${Date.now()}`},this.notify(),{success:!0}}async register(e,t,i){if(await new Promise(n=>setTimeout(n,500)),!e||!t||!i)return{success:!1,error:"Tous les champs sont obligatoires."};if(!t.includes("@"))return{success:!1,error:"Adresse email invalide."};const r={id:`usr_${Math.random().toString(36).substring(2,9)}`,email:t,fullName:e,avatarUrl:`https://api.dicebear.com/7.x/avataaars/svg?seed=${encodeURIComponent(e)}`,role:"user",walletBalance:150,currency:"EUR"};return this.state={isAuthenticated:!0,user:r,token:`jwt_token_new_${Date.now()}`},this.notify(),{success:!0}}logout(){this.state={isAuthenticated:!1,user:null,token:null},this.notify()}updateBalance(e){this.state.user&&(this.state.user.walletBalance=e,this.notify())}}const w=new de;function B(a="login",e){let t=a;const i=document.createElement("div");i.style.display="flex",i.style.flexDirection="column",i.style.gap="1rem";const r=o=>{i.innerHTML="";const s=document.createElement("div");s.style.display="flex",s.style.gap="0.5rem",s.style.marginBottom="0.5rem",s.style.backgroundColor="var(--bg-muted)",s.style.padding="0.25rem",s.style.borderRadius="var(--radius-md)";const c=u({label:"Connexion",variant:t==="login"?"primary":"ghost",size:"sm",onClick:()=>{t="login",r(o)}});c.style.flex="1";const l=u({label:"Inscription",variant:t==="register"?"primary":"ghost",size:"sm",onClick:()=>{t="register",r(o)}});l.style.flex="1",s.appendChild(c),s.appendChild(l),i.appendChild(s);let m="",d="",h="";if(t==="register"){const v=E({id:"reg-name",label:"Nom Complet",placeholder:"Ex: Marie Curie",isRequired:!0,onChange:f=>m=f});i.appendChild(v)}const y=E({id:"auth-email",label:"Adresse Email",type:"email",placeholder:"nom@exemple.com",isRequired:!0,onChange:v=>d=v});i.appendChild(y);const S=E({id:"auth-password",label:"Mot de passe",type:"password",placeholder:"••••••••",isRequired:!0,onChange:v=>h=v});i.appendChild(S);const b=document.createElement("div");b.style.color="var(--color-error)",b.style.fontSize="0.85rem",b.style.display="none",i.appendChild(b);const g=u({label:t==="login"?"Se Connecter":"Créer un Compte (+150€ Offerts)",variant:"primary",size:"lg",onClick:async()=>{g.disabled=!0,b.style.display="none";let v;t==="login"?v=await w.login(d,h):v=await w.register(m,d,h),v.success?(p.show(t==="login"?"Connexion réussie !":"Compte créé avec 150€ de bonus !","success"),o.close(),e?.()):(b.textContent=v.error||"Erreur d'authentification",b.style.display="block",g.disabled=!1)}});g.style.width="100%",g.style.marginTop="0.5rem",i.appendChild(g)},n=new P({title:a==="login"?"Espace Sécurisé Connexion":"Création de Compte Global",content:i});r(n),n.open()}class me{activeTontines=[{id:"tontine-1",name:"Tontine Entrepreneurs Cotonou & Lagos",targetAmount:800,contributionAmount:200,frequency:"weekly",totalMembers:4,currentCycle:2,members:[{name:"Koffi A.",avatar:"https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80",hasPaid:!0,turnPosition:1},{name:"Vous (Acheteur)",avatar:"https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80",hasPaid:!0,turnPosition:2},{name:"Amina Diallo",avatar:"https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80",hasPaid:!0,turnPosition:3},{name:"Chinedu O.",avatar:"https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80",hasPaid:!1,turnPosition:4}]}];getGroups(){return this.activeTontines}joinTontine(e,t){const i={id:"tontine-"+Date.now(),name:e,targetAmount:t*4,contributionAmount:t,frequency:"monthly",totalMembers:4,currentCycle:1,members:[{name:"Vous (Acheteur)",avatar:"https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80",hasPaid:!0,turnPosition:1},{name:"Mamadou K.",avatar:"https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80",hasPaid:!0,turnPosition:2},{name:"Grace N.",avatar:"https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80",hasPaid:!1,turnPosition:3},{name:"Idrissa B.",avatar:"https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80",hasPaid:!1,turnPosition:4}]};return this.activeTontines.push(i),i}}const ue=new me;class pe{async analyzeImageAndSearch(e){return await new Promise(t=>setTimeout(t,1200)),[{title:"Casque ANC Studio Pro V3 (Équivalent Similaire)",matchedSimilarity:98.4,originalPrice:249,zovaPrice:169,savingsPercent:32,imageUrl:"https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&auto=format&fit=crop&q=80",sellerName:"TechStore Direct (Vérifié 📹)",badgeVerified:!0},{title:"Montre Chronographe Titane Édition Limitée",matchedSimilarity:94.1,originalPrice:1450,zovaPrice:1100,savingsPercent:24,imageUrl:"https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=400&auto=format&fit=crop&q=80",sellerName:"Horlogerie Luxe Afrique",badgeVerified:!0}]}}const he=new pe;function ge(a){const e=document.createElement("div");e.className="hero-section";const t=w.getState().isAuthenticated;e.innerHTML=`
    <div style="text-align:center; padding: 3.5rem 1rem; max-width:860px; margin:0 auto;">
      <div class="badge badge-info" style="margin-bottom:1rem; padding:0.4rem 1rem; font-size:0.85rem;">
        ⚡ Plateforme Social Commerce & Impact Social Nouvelle Génération
      </div>

      <h1 style="font-size: clamp(2rem, 5vw, 3.5rem); font-weight:800; letter-spacing:-0.03em; margin-bottom:1.25rem; line-height:1.15; background: linear-gradient(135deg, var(--text-primary) 30%, var(--color-primary) 70%, var(--color-accent) 100%); -webkit-background-clip: text; -webkit-text-fill-color: transparent;">
        Révolutionner le Commerce Mondial & l'Impact Social
      </h1>

      <p style="font-size:1.15rem; color:var(--text-secondary); margin-bottom:2.25rem; line-height:1.6; max-width:720px; margin-left:auto; margin-right:auto;">
        Rejoignez des millions d'utilisateurs à travers le monde. Achetez en live streaming, faites des dons immuables aux causes qui vous tiennent à cœur, et gérez vos actifs via un portefeuille sécurisé ultra-rapide.
      </p>

      <div style="display:flex; align-items:center; justify-content:center; gap:1rem; flex-wrap:wrap; margin-bottom:3rem;" id="hero-actions"></div>

      <!-- Stats Grid -->
      <div style="display:grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap:1.25rem; background:var(--glass-bg); backdrop-filter:var(--glass-blur); border:1px solid var(--glass-border); padding:1.5rem; border-radius:var(--radius-xl); box-shadow:var(--glass-shadow);">
        <div>
          <div style="font-size:2rem; font-weight:800; color:var(--color-primary);">10,000,000+</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Utilisateurs Actifs</div>
        </div>
        <div>
          <div style="font-size:2rem; font-weight:800; color:var(--color-success);">2.4M €</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Dons Reversés aux ONGs</div>
        </div>
        <div>
          <div style="font-size:2rem; font-weight:800; color:var(--color-warning);">45 ms</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Latence Réseau P99</div>
        </div>
        <div>
          <div style="font-size:2rem; font-weight:800; color:var(--color-accent);">99.99 %</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Disponibilité Système</div>
        </div>
      </div>
    </div>
  `;const i=e.querySelector("#hero-actions");if(i)if(t){const r=u({label:"Explorer le Feed Live",variant:"primary",size:"lg",iconLeft:"🛍",onClick:()=>a("feed")}),n=u({label:"Accéder à mon Portefeuille",variant:"secondary",size:"lg",iconLeft:"💳",onClick:()=>a("wallet")});i.appendChild(r),i.appendChild(n)}else{const r=u({label:"Créer un Compte Gratuit (+150€ Bonus)",variant:"primary",size:"lg",iconLeft:"🚀",onClick:()=>B("register")}),n=u({label:"Se Connecter",variant:"outline",size:"lg",onClick:()=>B("login")});i.appendChild(r),i.appendChild(n)}return e}const H="zova_wallet_transactions",j=[{id:"tx_101",type:"deposit",amount:250,description:"Rechargement de compte par Carte Bancaire",status:"completed",timestamp:new Date(Date.now()-36e5*24).toISOString()},{id:"tx_102",type:"donation",amount:25,description:"Don à la campagne Reforestation Amazone",status:"completed",timestamp:new Date(Date.now()-36e5*12).toISOString(),recipient:"ONG Earth Re-Green"}];class ve{transactions=[];constructor(){const e=localStorage.getItem(H);if(e)try{this.transactions=JSON.parse(e)}catch{this.transactions=j}else this.transactions=j,this.save()}save(){localStorage.setItem(H,JSON.stringify(this.transactions))}getTransactions(){return this.transactions}topUp(e){if(e<=0)return!1;const t=w.getState().user;if(!t)return!1;const i={id:`tx_${Math.random().toString(36).substring(2,9)}`,type:"deposit",amount:e,description:"Rechargement de portefeuille sécurisé",status:"completed",timestamp:new Date().toISOString()};return this.transactions.unshift(i),this.save(),w.updateBalance(t.walletBalance+e),!0}deduct(e,t,i,r){const n=w.getState().user;if(!n||n.walletBalance<e)return!1;const o={id:`tx_${Math.random().toString(36).substring(2,9)}`,type:i,amount:e,description:t,status:"completed",timestamp:new Date().toISOString(),recipient:r};return this.transactions.unshift(o),this.save(),w.updateBalance(n.walletBalance-e),!0}}const z=new ve;function fe(){const a=document.createElement("div");a.className="card",a.style.padding="1.5rem",a.innerHTML=`
    <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:1rem; flex-wrap:wrap; gap:1rem;">
      <div>
        <div style="display:flex; align-items:center; gap:0.5rem;">
          <span class="badge badge-error" style="border-radius:var(--radius-full); padding:0.2rem 0.6rem;">🔴 LIVE DIRECT</span>
          <h2 style="font-size:var(--font-size-xl);">Studio High-Tech Live & Tipping</h2>
        </div>
        <p style="color:var(--text-secondary); font-size:0.9rem;">Présenté par <strong>Elena Vance</strong> • 14 250 spectateurs en direct</p>
      </div>
      <div id="tip-actions" style="display:flex; gap:0.5rem;"></div>
    </div>

    <div style="display:grid; grid-template-columns: 2fr 1fr; gap:1.5rem; min-height:420px;" class="live-grid">
      <!-- Player Simulation -->
      <div style="position:relative; background:#000; border-radius:var(--radius-lg); overflow:hidden; display:flex; align-items:center; justify-content:center;">
        <img src="https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=1000&auto=format&fit=crop&q=80" style="width:100%; height:100%; object-fit:cover; opacity:0.85;" alt="Live video stream">
        <div style="position:absolute; bottom:16px; left:16px; background:rgba(0,0,0,0.65); backdrop-filter:blur(8px); padding:0.75rem 1rem; border-radius:var(--radius-md); color:#fff;">
          <div style="font-weight:700;">Casque Studio ANC Ultra HD - Offre Découverte</div>
          <div style="font-size:0.85rem; color:#4ade80;">Prix Spécial Live : 189,00 € (-25%)</div>
        </div>
      </div>

      <!-- Live Chat Container -->
      <div style="display:flex; flex-direction:column; background:var(--bg-muted); border-radius:var(--radius-lg); padding:1rem;">
        <div style="font-weight:700; font-size:0.9rem; margin-bottom:0.75rem; border-bottom:1px solid var(--border-subtle); padding-bottom:0.5rem;">
          💬 Chat WebSocket Temps Réel
        </div>
        <div id="chat-messages" style="flex:1; overflow-y:auto; display:flex; flex-direction:column; gap:0.5rem; max-height:300px; font-size:0.85rem;">
          <div><strong style="color:var(--color-primary);">Marc_99:</strong> Wouah la réduction est folle ! 🔥</div>
          <div><strong style="color:var(--color-accent);">Sophie_Paris:</strong> Est-ce compatible avec iOS et Android ?</div>
          <div><strong style="color:var(--color-success);">Elena (Streamer):</strong> Oui Sophie ! Connexion Bluetooth 5.3 multipoint.</div>
        </div>
      </div>
    </div>
  `;const e=a.querySelector("#tip-actions");if(e){const t=u({label:"👥 Co-Achat Live (-35%)",variant:"success",size:"sm",onClick:()=>{p.show("🎉 Groupe de Co-Achat rejoint ! Prix de gros 122,85 € débloqué pour vous et 2 autres spectateurs !","success");const r=a.querySelector("#chat-messages");r&&(r.innerHTML+='<div style="background:rgba(16,185,129,0.15); padding:0.4rem; border-radius:var(--radius-sm); color:var(--color-success);"><strong>Vous:</strong> A débloqué le Co-Achat Groupé Live (122,85 €) ! 👥</div>')}}),i=u({label:"Envoyer Cadeau (5€)",variant:"primary",size:"sm",iconLeft:"🎁",onClick:()=>{if(z.deduct(5,"Cadeau envoyé au streamer Elena","gift","Elena Vance")){p.show("Cadeau 5€ envoyé avec succès au streamer !","success");const n=a.querySelector("#chat-messages");n&&(n.innerHTML+='<div style="background:var(--color-primary-light); padding:0.4rem; border-radius:var(--radius-sm); color:var(--color-primary);"><strong>Vous:</strong> A envoyé un Cadeau 🎁 (5,00 €) !</div>')}else p.show("Solde insuffisant dans votre portefeuille.","error")}});e.appendChild(t),e.appendChild(i)}return a}class ye{auctions=[{id:"auc-1",title:"Sneakers Off-White Limited Edition #042",description:"Édition collector rare signée avec certificat d'authenticité NFT.",currentBid:420,minBidIncrement:10,highestBidder:"Alexandre_Paris",totalBids:28,endTime:Date.now()+1e3*60*15+45*1e3,imageUrl:"https://images.unsplash.com/photo-1552346154-21d32810aba3?w=800&auto=format&fit=crop&q=80",category:"Streetwear & Collector",sellerName:"SneakerVault Studio",sellerAvatar:"https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80",status:"live"},{id:"auc-2",title:"Montre Chronographe Automatique Titanium",description:"Boîtier titane grade 5, mouvement suisse automatique 72h réserve de marche.",currentBid:1250,minBidIncrement:50,highestBidder:"Sophie_Geneve",totalBids:41,endTime:Date.now()+1e3*60*42+10*1e3,imageUrl:"https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800&auto=format&fit=crop&q=80",category:"Horlogerie Luxe",sellerName:"Timepiece Heritage",sellerAvatar:"https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80",status:"live"},{id:"auc-3",title:"Appareil Photo Mirrorless 8K + Objectif 50mm f/1.2",description:"Kit pro prêt pour le cinéma et le live streaming haut de gamme.",currentBid:2890,minBidIncrement:100,highestBidder:"Lucas_Studio",totalBids:64,endTime:Date.now()+1e3*60*4+18*1e3,imageUrl:"https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=800&auto=format&fit=crop&q=80",category:"Tech & Photo",sellerName:"ProCamera Tech",sellerAvatar:"https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80",status:"live"}];bidHistories={"auc-1":[{bidder:"Alexandre_Paris",amount:420,timestamp:Date.now()-1e3*45},{bidder:"Claire_M",amount:410,timestamp:Date.now()-1e3*120},{bidder:"Marc_K",amount:390,timestamp:Date.now()-1e3*300}],"auc-2":[{bidder:"Sophie_Geneve",amount:1250,timestamp:Date.now()-1e3*90},{bidder:"Jean_Luxe",amount:1200,timestamp:Date.now()-1e3*240}],"auc-3":[{bidder:"Lucas_Studio",amount:2890,timestamp:Date.now()-1e3*30},{bidder:"VideoMaker_99",amount:2790,timestamp:Date.now()-1e3*180}]};listeners=[];getAuctions(){return this.auctions}getAuctionById(e){return this.auctions.find(t=>t.id===e)}getHistory(e){return this.bidHistories[e]||[]}placeBid(e,t,i){const r=this.getAuctionById(e);return r?r.status==="ended"||r.endTime<=Date.now()?{success:!1,message:"Cette enchère est terminée !"}:t<=r.currentBid?{success:!1,message:`L'enchère doit être supérieure à ${r.currentBid} €`}:(r.currentBid=t,r.highestBidder=i,r.totalBids+=1,r.endTime-Date.now()<30*1e3&&(r.endTime+=30*1e3),this.bidHistories[e]||(this.bidHistories[e]=[]),this.bidHistories[e].unshift({bidder:i,amount:t,timestamp:Date.now()}),this.notify(),{success:!0,message:`Surenchère de ${t} € validée avec succès !`}):{success:!1,message:"Enchère introuvable."}}subscribe(e){return this.listeners.push(e),()=>{this.listeners=this.listeners.filter(t=>t!==e)}}notify(){this.listeners.forEach(e=>e())}}const M=new ye;function be(){const a=document.createElement("div");a.innerHTML=`
    <!-- Header Banner -->
    <div class="card" style="margin-bottom:1.5rem; background: linear-gradient(135deg, rgba(239,68,68,0.1), rgba(245,158,11,0.1)); border-color:var(--color-danger);">
      <div style="display:flex; align-items:center; justify-content:space-between; flex-wrap:wrap; gap:1rem;">
        <div>
          <div style="display:flex; align-items:center; gap:0.5rem; margin-bottom:0.25rem;">
            <span class="badge badge-error" style="animation: pulse 1.5s infinite;">🔨 ENCHÈRES LIVE TEMPS RÉEL</span>
            <span style="font-size:0.8rem; color:var(--text-tertiary);">Anti-Sniping Protocol Active</span>
          </div>
          <h2 style="font-size:var(--font-size-2xl);">Le Marketplace des Enchères Directes</h2>
          <p style="color:var(--text-secondary); font-size:0.9rem; max-width:640px;">
            Enchérissez en direct sur des pièces uniques, produits rares et vêtements collector. Chaque enchère en fin de chrono prolonge le temps pour garantir une compétition équitable.
          </p>
        </div>
      </div>
    </div>

    <!-- Auctions Grid -->
    <div style="display:grid; grid-template-columns: repeat(auto-fill, minmax(340px, 1fr)); gap:1.5rem;" id="auctions-grid"></div>
  `;const e=a.querySelector("#auctions-grid");if(!e)return a;const t=()=>{e.innerHTML="",M.getAuctions().forEach(n=>{const o=document.createElement("article");o.className="card card-interactive",o.style.display="flex",o.style.flexDirection="column";const s=Math.max(0,n.endTime-Date.now()),c=Math.floor(s/6e4),l=Math.floor(s%6e4/1e3),m=`${c.toString().padStart(2,"0")}:${l.toString().padStart(2,"0")}`,d=M.getHistory(n.id);o.innerHTML=`
        <div style="position:relative; height:200px; overflow:hidden; border-radius:var(--radius-md); margin-bottom:1rem;">
          <img src="${n.imageUrl}" alt="${n.title}" style="width:100%; height:100%; object-fit:cover;">
          <div style="position:absolute; top:10px; right:10px; background:rgba(0,0,0,0.75); backdrop-filter:blur(8px); padding:0.4rem 0.75rem; border-radius:var(--radius-full); color:#fff; font-weight:700; font-family:monospace; font-size:0.9rem; display:flex; align-items:center; gap:0.4rem;">
            ⏳ <span class="timer-display">${m}</span>
          </div>
          <div style="position:absolute; bottom:10px; left:10px; background:rgba(0,0,0,0.65); backdrop-filter:blur(6px); padding:0.3rem 0.6rem; border-radius:var(--radius-md); color:#fff; font-size:0.75rem; display:flex; align-items:center; gap:0.4rem;">
            <img src="${n.sellerAvatar}" style="width:20px; height:20px; border-radius:50%; object-fit:cover;"> ${n.sellerName}
          </div>
        </div>

        <div style="font-size:0.75rem; color:var(--color-primary); font-weight:700; text-transform:uppercase; margin-bottom:0.25rem;">
          ${n.category} • ${n.totalBids} surenchères
        </div>
        <h3 style="font-size:var(--font-size-lg); margin-bottom:0.5rem; height:48px; overflow:hidden;">${n.title}</h3>
        <p style="font-size:0.85rem; color:var(--text-secondary); margin-bottom:1rem; height:40px; overflow:hidden; line-height:1.4;">
          ${n.description}
        </p>

        <!-- Current Bid Box -->
        <div style="background:var(--bg-muted); border:1px solid var(--border-subtle); padding:0.85rem; border-radius:var(--radius-md); margin-bottom:1rem; display:flex; justify-content:space-between; align-items:center;">
          <div>
            <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">ENCHÈRE ACTUELLE</div>
            <div style="font-size:1.5rem; font-weight:800; color:var(--color-success);">${C(n.currentBid)}</div>
          </div>
          <div style="text-align:right;">
            <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">MEILLEUR ENCHÉRISSEUR</div>
            <div style="font-weight:700; font-size:0.9rem; color:var(--color-primary);">👑 ${n.highestBidder}</div>
          </div>
        </div>

        <!-- Quick Bidding Buttons -->
        <div style="display:flex; gap:0.5rem; margin-bottom:1rem;" class="bid-presets"></div>

        <!-- Recent Bid History -->
        <div style="margin-top:auto; font-size:0.75rem; border-top:1px solid var(--border-subtle); pt:0.5rem;">
          <div style="font-weight:700; color:var(--text-tertiary); margin-bottom:0.4rem;">Dernières Surenchères :</div>
          <div style="display:flex; flex-direction:column; gap:0.25rem;">
            ${d.slice(0,2).map(y=>`
              <div style="display:flex; justify-content:space-between; color:var(--text-secondary);">
                <span>${y.bidder}</span>
                <span style="font-weight:600; color:var(--text-primary);">${C(y.amount)}</span>
              </div>
            `).join("")}
          </div>
        </div>
      `;const h=o.querySelector(".bid-presets");h&&[n.minBidIncrement,n.minBidIncrement*2,n.minBidIncrement*5].forEach(y=>{const S=n.currentBid+y,b=u({label:`+${y}€ (${S}€)`,variant:"primary",size:"sm",onClick:()=>{const g=M.placeBid(n.id,S,"Vous");g.success?(p.show(g.message,"success"),t()):p.show(g.message,"error")}});b.style.flex="1",h.appendChild(b)}),e.appendChild(o)})};t();const i=setInterval(()=>{if(!document.body.contains(a)){clearInterval(i);return}const r=a.querySelectorAll(".timer-display"),n=M.getAuctions();r.forEach((o,s)=>{if(n[s]){const c=Math.max(0,n[s].endTime-Date.now()),l=Math.floor(c/6e4),m=Math.floor(c%6e4/1e3);o.textContent=`${l.toString().padStart(2,"0")}:${m.toString().padStart(2,"0")}`}})},1e3);return a}class Ce{conversations=[{id:"conv-1",participantName:"Elena Vance (Creator Studio)",participantAvatar:"https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80",isOnline:!0,unreadCount:2,lastMessage:"Merci pour le cadeau durant le Live ! 🎁",lastTimestamp:Date.now()-1e3*60*5},{id:"conv-2",participantName:"ProCamera Store Official",participantAvatar:"https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80",isOnline:!1,unreadCount:0,lastMessage:"Votre commande #ZV-9841 est expédiée ! 🚚",lastTimestamp:Date.now()-1e3*60*60*3},{id:"conv-3",participantName:"Alexandre_Paris",participantAvatar:"https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80",isOnline:!0,unreadCount:0,lastMessage:"Tu as vu l'enchère sur les sneakers Off-White ?",lastTimestamp:Date.now()-1e3*60*60*12}];messagesMap={"conv-1":[{id:"msg-101",senderId:"elena",senderName:"Elena Vance",senderAvatar:"https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80",text:"Bonjour ! Merci beaucoup d'avoir rejoint mon Live Shopping aujourd'hui.",timestamp:Date.now()-1e3*60*20,isMe:!1},{id:"msg-102",senderId:"me",senderName:"Vous",senderAvatar:"https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80",text:"Super présentation du casque ANC ! J'ai adoré la démo.",timestamp:Date.now()-1e3*60*15,isMe:!0},{id:"msg-103",senderId:"elena",senderName:"Elena Vance",senderAvatar:"https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80",text:"Merci pour le cadeau durant le Live ! 🎁 N'hésite pas si tu as des questions.",timestamp:Date.now()-1e3*60*5,isMe:!1,productAttachment:{title:"Casque Studio ANC Ultra HD",price:189,imageUrl:"https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&auto=format&fit=crop&q=80"}}]};listeners=[];getConversations(){return this.conversations}getMessages(e){return this.messagesMap[e]||[]}sendMessage(e,t,i){this.messagesMap[e]||(this.messagesMap[e]=[]);const r={id:"msg-"+Date.now(),senderId:"me",senderName:"Vous",senderAvatar:"https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80",text:t,timestamp:Date.now(),isMe:!0,tipAmount:i};this.messagesMap[e].push(r);const n=this.conversations.find(o=>o.id===e);n&&(n.lastMessage=t,n.lastTimestamp=Date.now()),this.notify()}subscribe(e){return this.listeners.push(e),()=>{this.listeners=this.listeners.filter(t=>t!==e)}}notify(){this.listeners.forEach(e=>e())}}const k=new Ce;function we(){const a=document.createElement("div");a.className="card",a.style.padding="0",a.style.overflow="hidden",a.style.display="grid",a.style.gridTemplateColumns="300px 1fr",a.style.minHeight="620px";let e="conv-1";const t=document.createElement("div");t.style.borderRight="1px solid var(--border-subtle)",t.style.backgroundColor="var(--bg-surface)",t.style.display="flex",t.style.flexDirection="column",t.innerHTML=`
    <div style="padding:1rem; border-bottom:1px solid var(--border-subtle); display:flex; align-items:center; justify-content:space-between;">
      <h3 style="font-size:var(--font-size-md); font-weight:700;">💬 Messages & DMs</h3>
      <span class="badge badge-info" style="font-size:0.75rem;">En ligne</span>
    </div>
    <div id="conv-list" style="flex:1; overflow-y:auto; display:flex; flex-direction:column;"></div>
  `;const i=document.createElement("div");i.style.display="flex",i.style.flexDirection="column",i.style.backgroundColor="var(--bg-app)";const r=()=>{i.innerHTML="";const o=k.getConversations(),s=o.find(g=>g.id===e)||o[0],c=k.getMessages(e),l=document.createElement("div");l.style.padding="0.85rem 1.25rem",l.style.borderBottom="1px solid var(--border-subtle)",l.style.backgroundColor="var(--bg-surface)",l.style.display="flex",l.style.alignItems="center",l.style.justifyContent="space-between",l.innerHTML=`
      <div style="display:flex; align-items:center; gap:0.75rem;">
        <div style="position:relative;">
          <img src="${s.participantAvatar}" style="width:40px; height:40px; border-radius:50%; object-fit:cover;">
          ${s.isOnline?'<span style="position:absolute; bottom:0; right:0; width:10px; height:10px; background:var(--color-success); border:2px solid var(--bg-surface); border-radius:50%;"></span>':""}
        </div>
        <div>
          <div style="font-weight:700; font-size:0.95rem;">${s.participantName}</div>
          <div style="font-size:0.75rem; color:${s.isOnline?"var(--color-success)":"var(--text-tertiary)"};">
            ${s.isOnline?"En ligne actuellement":"Hors ligne"}
          </div>
        </div>
      </div>
      <div id="chat-header-actions" style="display:flex; gap:0.5rem;"></div>
    `;const m=l.querySelector("#chat-header-actions");if(m){const g=u({label:"Envoyer Pourboire (€)",variant:"success",size:"sm",iconLeft:"💸",onClick:()=>{let v=10;const f=document.createElement("div"),A=E({id:"tip-in-chat",label:`Envoyer un pourboire direct à ${s.participantName}`,type:"number",value:"10",onChange:I=>v=parseFloat(I)||0});f.appendChild(A),new P({title:"Micro-Transaction Direct Chat",content:f,confirmLabel:"Envoyer Fonds",cancelLabel:"Annuler",onConfirm:()=>{z.deduct(v,`Pourboire envoyé à ${s.participantName}`,"gift",s.participantName)?(k.sendMessage(e,`💸 A envoyé un pourboire de ${C(v)} !`,v),p.show(`Pourboire de ${v}€ envoyé avec succès !`,"success"),r()):p.show("Solde insuffisant dans votre portefeuille.","error")}}).open()}});m.appendChild(g)}i.appendChild(l);const d=document.createElement("div");d.style.flex="1",d.style.overflowY="auto",d.style.padding="1.25rem",d.style.display="flex",d.style.flexDirection="column",d.style.gap="1rem",c.forEach(g=>{const v=document.createElement("div");v.style.maxWidth="70%",v.style.alignSelf=g.isMe?"flex-end":"flex-start",v.style.display="flex",v.style.flexDirection="column",v.style.gap="0.4rem";const f=document.createElement("div");f.style.padding="0.75rem 1rem",f.style.borderRadius="var(--radius-lg)",f.style.fontSize="0.9rem",f.style.lineHeight="1.4",g.isMe?(f.style.backgroundColor="var(--color-primary)",f.style.color="#fff"):(f.style.backgroundColor="var(--bg-surface)",f.style.color="var(--text-primary)",f.style.border="1px solid var(--border-subtle)"),f.innerHTML=`<div>${g.text}</div>`,g.productAttachment&&(f.innerHTML+=`
          <div style="margin-top:0.5rem; background:rgba(0,0,0,0.15); padding:0.5rem; border-radius:var(--radius-md); display:flex; align-items:center; gap:0.5rem;">
            <img src="${g.productAttachment.imageUrl}" style="width:40px; height:40px; border-radius:var(--radius-sm); object-fit:cover;">
            <div>
              <div style="font-weight:700; font-size:0.8rem;">${g.productAttachment.title}</div>
              <div style="font-size:0.75rem; color:#4ade80;">${C(g.productAttachment.price)}</div>
            </div>
          </div>
        `);const A=document.createElement("div");A.style.fontSize="0.7rem",A.style.color="var(--text-tertiary)",A.style.alignSelf=g.isMe?"flex-end":"flex-start",A.textContent=new Date(g.timestamp).toLocaleTimeString([],{hour:"2-digit",minute:"2-digit"}),v.appendChild(f),v.appendChild(A),d.appendChild(v)}),i.appendChild(d);const h=document.createElement("div");h.style.padding="1rem",h.style.backgroundColor="var(--bg-surface)",h.style.borderTop="1px solid var(--border-subtle)",h.style.display="flex",h.style.gap="0.75rem",h.style.alignItems="center";let y="";const S=E({id:"chat-msg-input",label:"",placeholder:"Écrire un message en direct...",onChange:g=>y=g});S.style.flex="1";const b=u({label:"Envoyer",variant:"primary",size:"md",onClick:()=>{y.trim()&&(k.sendMessage(e,y),y="",r(),n())}});h.appendChild(S),h.appendChild(b),i.appendChild(h)},n=()=>{const o=t.querySelector("#conv-list");if(!o)return;o.innerHTML="",k.getConversations().forEach(c=>{const l=document.createElement("button");l.type="button",l.style.display="flex",l.style.alignItems="center",l.style.gap="0.75rem",l.style.padding="0.85rem 1rem",l.style.border="none",l.style.borderBottom="1px solid var(--border-subtle)",l.style.backgroundColor=c.id===e?"var(--color-primary-light)":"transparent",l.style.cursor="pointer",l.style.textAlign="left",l.style.width="100%",l.innerHTML=`
        <div style="position:relative;">
          <img src="${c.participantAvatar}" style="width:42px; height:42px; border-radius:50%; object-fit:cover;">
          ${c.isOnline?'<span style="position:absolute; bottom:0; right:0; width:10px; height:10px; background:var(--color-success); border:2px solid var(--bg-surface); border-radius:50%;"></span>':""}
        </div>
        <div style="flex:1; overflow:hidden;">
          <div style="display:flex; justify-content:space-between; align-items:center;">
            <span style="font-weight:700; font-size:0.85rem; color:var(--text-primary); text-overflow:ellipsis; overflow:hidden; white-space:nowrap;">${c.participantName}</span>
          </div>
          <div style="font-size:0.75rem; color:var(--text-secondary); text-overflow:ellipsis; overflow:hidden; white-space:nowrap;">
            ${c.lastMessage}
          </div>
        </div>
      `,l.addEventListener("click",()=>{e=c.id,n(),r()}),o.appendChild(l)})};return n(),r(),a.appendChild(t),a.appendChild(i),a}class xe{messages=[{id:"msg_1",sender:"assistant",text:"Bonjour ! Je suis ZOVA AI, votre assistant intelligent. Comment puis-je vous aider aujourd'hui ? (Questions sur le portefeuille, les dons, les produits ou l'infrastructure ?)",timestamp:new Date().toISOString()}];getMessages(){return this.messages}async sendMessage(e){const t={id:`msg_${Date.now()}`,sender:"user",text:e,timestamp:new Date().toISOString()};this.messages.push(t),await new Promise(o=>setTimeout(o,600));let i="Je comprends votre demande ! Notre plateforme utilise une architecture distribuée capable d'exécuter des transactions sécurisées instantanées. Souhaitez-vous explorer notre catalogue ou recharger votre portefeuille ?";const r=e.toLowerCase();r.includes("solde")||r.includes("portefeuille")||r.includes("argent")||r.includes("wallet")?i="Vous pouvez consulter et recharger votre portefeuille dans l'onglet **Portefeuille**. Toutes vos transactions sont protégées par le chiffrement AES-256 et les verrous distribués Redis !":r.includes("don")||r.includes("association")||r.includes("cause")?i="Dans l'onglet **Dons & Causes**, vous trouverez nos campagnes actives (Reforestation, Éducation, Eau Potable). Vos dons sont directement enregistrés dans un registre auditatoire immuable.":r.includes("live")||r.includes("stream")||r.includes("direct")?i="L'onglet **Live Direct** vous permet de suivre des livestreams en temps réel, d'interagir avec le chat WebSocket et d'envoyer des cadeaux ou dons aux créateurs !":(r.includes("bonjour")||r.includes("salut")||r.includes("hello"))&&(i="Ravi de vous voir ! Je suis disponible 24/7 pour vous guider à travers toutes les fonctionnalités révolutionnaires de ZOVA Global.");const n={id:`msg_ai_${Date.now()}`,sender:"assistant",text:i,timestamp:new Date().toISOString()};return this.messages.push(n),n}}const D=new xe;function Se(){const a=document.createElement("div");a.className="card",a.style.display="flex",a.style.flexDirection="column",a.style.height="600px",a.style.padding="1.5rem",a.innerHTML=`
    <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:1rem; border-bottom:1px solid var(--border-subtle); padding-bottom:0.75rem;">
      <div style="display:flex; align-items:center; gap:0.75rem;">
        <div style="width:40px; height:40px; border-radius:50%; background:linear-gradient(135deg, var(--color-primary), var(--color-accent)); display:flex; align-items:center; justify-content:center; color:#fff; font-weight:700;">AI</div>
        <div>
          <h2 style="font-size:var(--font-size-lg);">Assistant Intelligent ZOVA AI</h2>
          <div style="font-size:0.75rem; color:var(--color-success); display:flex; align-items:center; gap:0.25rem;">
            <span class="badge-pulse-dot" style="width:6px; height:6px;"></span> En ligne 24/7
          </div>
        </div>
      </div>
    </div>

    <!-- Message History Area -->
    <div id="ai-chat-history" style="flex:1; overflow-y:auto; display:flex; flex-direction:column; gap:1rem; padding:0.5rem; margin-bottom:1rem;"></div>

    <!-- Quick Prompts Pills -->
    <div style="display:flex; gap:0.5rem; overflow-x:auto; margin-bottom:1rem; padding-bottom:0.25rem;" id="quick-prompts"></div>

    <!-- Input Bar -->
    <div style="display:flex; gap:0.75rem; align-items:center;" id="ai-input-bar"></div>
  `;const e=a.querySelector("#ai-chat-history"),t=a.querySelector("#quick-prompts"),i=a.querySelector("#ai-input-bar"),r=()=>{if(!e)return;e.innerHTML="",D.getMessages().forEach(m=>{const d=document.createElement("div"),h=m.sender==="user";d.style.maxWidth="75%",d.style.alignSelf=h?"flex-end":"flex-start",d.style.padding="0.75rem 1rem",d.style.borderRadius="var(--radius-lg)",d.style.fontSize="0.9rem",d.style.lineHeight="1.5",h?(d.style.backgroundColor="var(--color-primary)",d.style.color="#fff"):(d.style.backgroundColor="var(--bg-muted)",d.style.color="var(--text-primary)",d.style.border="1px solid var(--border-subtle)"),d.innerHTML=m.text.replace(/\*\*(.*?)\*\*/g,"<strong>$1</strong>"),e.appendChild(d)}),e.scrollTop=e.scrollHeight};r(),["💰 Combien ai-je sur mon portefeuille ?","🌳 Comment faire un don pour la reforestation ?","🛍 Quels sont les produits populaires ?"].forEach(l=>{const m=u({label:l,variant:"outline",size:"sm",onClick:async()=>{await D.sendMessage(l),r()}});t.appendChild(m)});let o="";const s=E({id:"ai-user-text",label:"",placeholder:"Posez votre question à l'assistant AI...",onChange:l=>o=l});s.style.flex="1",i.appendChild(s);const c=u({label:"Envoyer",variant:"primary",size:"md",onClick:async()=>{if(!o.trim())return;const l=o;o="";const m=a.querySelector("#ai-user-text");m&&(m.value=""),await D.sendMessage(l),r()}});return i.appendChild(c),a}const Ee=[{id:"camp_1",title:"Reforestation Massive de l'Amazonie",organization:"ONG Earth Re-Green Global",targetAmount:5e4,raisedAmount:34250,donorsCount:1420,category:"Environnement",imageUrl:"https://images.unsplash.com/photo-1511497584788-876761c1298b?w=600&auto=format&fit=crop&q=80",description:"Objectif : Planter 100 000 arbres pour restaurer la biodiversité et combattre le réchauffement climatique."},{id:"camp_2",title:"Accès à l'Eau Potable en Zone Rurale",organization:"Water For All Foundation",targetAmount:3e4,raisedAmount:21400,donorsCount:890,category:"Santé & Humanitaire",imageUrl:"https://images.unsplash.com/photo-1541544741938-0af808871cc0?w=600&auto=format&fit=crop&q=80",description:"Construction de puits solaires et de stations de purification d'eau pour 15 villages."},{id:"camp_3",title:"Éducation Numérique pour la Jeunesse",organization:"Global Tech Education Fund",targetAmount:25e3,raisedAmount:18900,donorsCount:650,category:"Éducation",imageUrl:"https://images.unsplash.com/photo-1509062522246-3755977927d7?w=600&auto=format&fit=crop&q=80",description:"Fourniture de tablettes, ordinateurs et formations en programmation aux écoles défavorisées."}];class Ae{campaigns=Ee;getCampaigns(){return this.campaigns}makeDonation(e,t){const i=this.campaigns.find(n=>n.id===e);return i?z.deduct(t,`Don pour ${i.title}`,"donation",i.organization)?(i.raisedAmount+=t,i.donorsCount+=1,{success:!0}):{success:!1,error:"Solde insuffisant dans votre portefeuille pour effectuer ce don."}:{success:!1,error:"Campagne introuvable."}}}const U=new Ae;function Z(){const a=document.createElement("div"),e=U.getCampaigns();a.innerHTML=`
    <div class="card" style="margin-bottom:1.5rem; background: linear-gradient(135deg, rgba(16,185,129,0.1), rgba(99,102,241,0.05)); border-color:var(--color-success);">
      <div style="display:flex; align-items:center; gap:0.75rem; margin-bottom:0.5rem;">
        <span style="font-size:1.75rem;">🌍</span>
        <h2 style="font-size:var(--font-size-xl);">Plateforme d'Impact Social & Dons Transparents</h2>
      </div>
      <p style="color:var(--text-secondary); max-width:720px; line-height:1.5;">
        Chaque don effectué sur ZOVA est immédiatement consigné dans un registre immuable et transféré directement aux ONGs partenaires vérifiées.
      </p>
    </div>

    <div style="display:grid; grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); gap:1.5rem;" id="donations-grid"></div>
  `;const t=a.querySelector("#donations-grid");return t&&e.forEach(i=>{const r=Math.min(100,Math.round(i.raisedAmount/i.targetAmount*100)),n=document.createElement("article");n.className="card card-interactive",n.innerHTML=`
        <div style="height:180px; overflow:hidden; border-radius:var(--radius-md); margin-bottom:1rem;">
          <img src="${i.imageUrl}" alt="${i.title}" style="width:100%; height:100%; object-fit:cover;">
        </div>
        <div style="font-size:0.75rem; color:var(--color-success); font-weight:700; text-transform:uppercase; margin-bottom:0.25rem;">
          ${i.category} • ${i.organization}
        </div>
        <h3 style="font-size:var(--font-size-lg); margin-bottom:0.5rem;">${i.title}</h3>
        <p style="font-size:0.85rem; color:var(--text-secondary); margin-bottom:1rem; height:45px; overflow:hidden; line-height:1.4;">
          ${i.description}
        </p>

        <!-- Progress Bar -->
        <div style="margin-bottom:1rem;">
          <div style="display:flex; justify-content:space-between; font-size:0.85rem; margin-bottom:0.25rem;">
            <strong>${C(i.raisedAmount)}</strong>
            <span style="color:var(--text-tertiary);">Objectif : ${C(i.targetAmount)} (${r}%)</span>
          </div>
          <div style="width:100%; height:8px; background:var(--bg-muted); border-radius:var(--radius-full); overflow:hidden;">
            <div style="width:${r}%; height:100%; background:var(--color-success); transition:width 0.5s ease;"></div>
          </div>
          <div style="font-size:0.75rem; color:var(--text-tertiary); margin-top:0.25rem;">
            ❤️ ${i.donorsCount} donateurs généreux
          </div>
        </div>
      `;const o=u({label:"Faire un Don",variant:"success",size:"md",iconLeft:"💚",onClick:()=>{let s=25;const c=document.createElement("div");c.innerHTML=`
            <p style="margin-bottom:1rem;">Choisissez le montant de votre don pour <strong>${i.title}</strong> :</p>
            <div style="display:flex; gap:0.5rem; margin-bottom:1rem;" id="amount-presets"></div>
          `;const l=c.querySelector("#amount-presets");l&&[10,25,50,100].forEach(m=>{const d=u({label:`${m} €`,variant:s===m?"primary":"outline",size:"sm",onClick:()=>{s=m,c.querySelectorAll("button").forEach(h=>h.className="btn btn-outline btn-sm"),d.className="btn btn-primary btn-sm"}});l.appendChild(d)}),new P({title:`Soutenir ${i.organization}`,content:c,confirmLabel:"Confirmer le Don",cancelLabel:"Annuler",onConfirm:()=>{const m=U.makeDonation(i.id,s);m.success?(p.show(`Merci ! Don de ${s}€ effectué avec succès.`,"success"),a.parentNode?.replaceChild(Z(),a)):p.show(m.error||"Erreur lors du don","error")}}).open()}});o.style.width="100%",n.appendChild(o),t.appendChild(n)}),a}class Le{tiers=[{name:"Bronze",badge:"🥉",commissionPct:5,minSalesRequired:0,color:"#cd7f32"},{name:"Argent",badge:"🥈",commissionPct:8,minSalesRequired:10,color:"#c0c0c0"},{name:"Or",badge:"🥇",commissionPct:12,minSalesRequired:50,color:"#ffd700"},{name:"Diamant",badge:"💎",commissionPct:15,minSalesRequired:200,color:"#38bdf8"}];getCurrentStatus(e=24){let t=this.tiers[0],i=this.tiers[1];for(let o=this.tiers.length-1;o>=0;o--)if(e>=this.tiers[o].minSalesRequired){t=this.tiers[o],i=this.tiers[o+1]||this.tiers[o];break}const r=Math.max(0,i.minSalesRequired-e),n=i.minSalesRequired===t.minSalesRequired?100:Math.min(100,Math.round((e-t.minSalesRequired)/(i.minSalesRequired-t.minSalesRequired)*100));return{currentSales:e,currentTier:t,nextTier:i,salesNeeded:r,progressPercent:n}}getPredictiveInsights(){return[{title:"⚡ Créneau de Vente Optimal",description:"L'IA indique que 68% de vos abonnés achètent le Vendredi entre 18h et 21h."},{title:"🔥 Alerte Rupture de Stock Prédictive",description:'Le produit "Casque Studio ANC" sera en rupture dans 48h selon les tendances actuelles.'}]}}const F=new Le;function X(){const a=document.createElement("div"),e=w.getState().user,t=z.getTransactions(),i=F.getCurrentStatus(24),r=F.getPredictiveInsights();a.innerHTML=`
    <!-- Wallet Overview Header Card -->
    <div class="card" style="margin-bottom:1.5rem; background: linear-gradient(135deg, var(--bg-surface-elevated), var(--bg-surface)); border-color:var(--color-primary);">
      <div style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:1rem;">
        <div>
          <div style="font-size:0.85rem; color:var(--text-tertiary); font-weight:600; text-transform:uppercase;">
            Portefeuille Sécurisé Global
          </div>
          <div style="font-size:2.5rem; font-weight:800; color:var(--color-primary); margin:0.25rem 0;">
            ${C(e?.walletBalance||0)}
          </div>
          <div style="font-size:0.85rem; color:var(--color-success); font-weight:500;">
            ✓ Compte Vérifié • Chiffrement AES-256
          </div>
        </div>

        <div id="wallet-topup-actions" style="display:flex; gap:0.75rem;"></div>
      </div>
    </div>

    <!-- Ambassador Tiers Gamification Card -->
    <div class="card" style="margin-bottom:1.5rem; border-color:${i.currentTier.color};">
      <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:0.75rem; flex-wrap:wrap;">
        <div style="display:flex; align-items:center; gap:0.5rem;">
          <span style="font-size:1.75rem;">${i.currentTier.badge}</span>
          <div>
            <h3 style="font-size:var(--font-size-lg);">Programme Ambassadeur : Palier ${i.currentTier.name}</h3>
            <div style="font-size:0.8rem; color:var(--text-secondary);">Commission actuelle : <strong>${i.currentTier.commissionPct}%</strong> sur toutes vos ventes</div>
          </div>
        </div>
        <div style="font-size:0.85rem; font-weight:700; color:var(--color-primary);">
          Prochain palier : ${i.nextTier.badge} ${i.nextTier.name} (${i.nextTier.commissionPct}%)
        </div>
      </div>

      <div style="margin-bottom:0.5rem;">
        <div style="width:100%; height:10px; background:var(--bg-muted); border-radius:var(--radius-full); overflow:hidden;">
          <div style="width:${i.progressPercent}%; height:100%; background:${i.currentTier.color}; transition:width 0.5s ease;"></div>
        </div>
        <div style="font-size:0.75rem; color:var(--text-tertiary); margin-top:0.35rem; display:flex; justify-content:space-between;">
          <span>${i.currentSales} ventes effectuées</span>
          <span>Encore ${i.salesNeeded} ventes pour atteindre ${i.nextTier.name} !</span>
        </div>
      </div>
    </div>

    <!-- AI Predictive Insights Section -->
    <div class="card" style="margin-bottom:1.5rem; background: linear-gradient(135deg, rgba(99,102,241,0.08), rgba(168,85,247,0.08)); border-color:var(--color-accent);">
      <h3 style="font-size:var(--font-size-md); margin-bottom:0.75rem; display:flex; align-items:center; gap:0.5rem;">
        🤖 Insights IA Prédictifs Vendeur
      </h3>
      <div style="display:grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap:1rem;">
        ${r.map(s=>`
          <div style="background:var(--bg-surface); padding:0.85rem; border-radius:var(--radius-md); border:1px solid var(--border-subtle);">
            <div style="font-weight:700; font-size:0.85rem; margin-bottom:0.25rem; color:var(--color-primary);">${s.title}</div>
            <div style="font-size:0.8rem; color:var(--text-secondary); line-height:1.4;">${s.description}</div>
          </div>
        `).join("")}
      </div>
    </div>

    <!-- Transaction Ledger History -->
    <div class="card">
      <h3 style="font-size:var(--font-size-lg); margin-bottom:1rem;">Historique des Transactions (Ledger Audit)</h3>
      <div id="transaction-list" style="display:flex; flex-direction:column; gap:0.75rem;"></div>
    </div>
  `;const n=a.querySelector("#wallet-topup-actions");if(n){const s=u({label:"Recharger Solde",variant:"primary",size:"md",iconLeft:"💳",onClick:()=>{let c=100;const l=document.createElement("div"),m=E({id:"topup-amt",label:"Montant du rechargement (€)",type:"number",value:"100",onChange:d=>c=parseFloat(d)||0});l.appendChild(m),new P({title:"Rechargement de Portefeuille par CB / Mobile Money",content:l,confirmLabel:"Payer & Recharger",cancelLabel:"Annuler",onConfirm:()=>{c>0&&(z.topUp(c),p.show(`Solde rechargé de ${c}€ avec succès !`,"success"),a.parentNode?.replaceChild(X(),a))}}).open()}});n.appendChild(s)}const o=a.querySelector("#transaction-list");return o&&(t.length===0?o.innerHTML='<div style="color:var(--text-tertiary); text-align:center; padding:1.5rem;">Aucune transaction enregistrée.</div>':t.forEach(s=>{const c=document.createElement("div");c.style.display="flex",c.style.alignItems="center",c.style.justifyContent="space-between",c.style.padding="0.75rem 1rem",c.style.backgroundColor="var(--bg-muted)",c.style.borderRadius="var(--radius-md)";const l=s.type==="deposit";c.innerHTML=`
          <div>
            <div style="font-weight:600; font-size:0.95rem;">${s.description}</div>
            <div style="font-size:0.75rem; color:var(--text-tertiary);">${new Date(s.timestamp).toLocaleString()} ${s.recipient?`• Destinataire : ${s.recipient}`:""}</div>
          </div>
          <div style="font-weight:700; font-size:1.1rem; color:${l?"var(--color-success)":"var(--text-primary)"};">
            ${l?"+":"-"}${C(s.amount)}
          </div>
        `,o.appendChild(c)})),a}class ke{currentTab="home";currentViewState="success";searchQuery="";appRoot;commandPalette;constructor(){this.appRoot=document.getElementById("app")||document.body,ee(),q(N()),window.navigateToTab=e=>{this.currentTab=e,this.render()},w.subscribe(()=>this.render()),this.commandPalette=new ce(()=>this.render()),this.render()}render(){this.appRoot.innerHTML="";const e=document.createElement("div");e.className="app-container",e.appendChild(this.createHeader()),e.appendChild(this.createI18nBar()),e.appendChild(this.createTabs());const t=document.createElement("main");switch(t.id="main-content",this.currentTab){case"home":t.appendChild(ge(i=>{this.currentTab=i,this.render()}));break;case"feed":t.appendChild(this.renderFeedTab());break;case"live":t.appendChild(fe());break;case"auctions":t.appendChild(be());break;case"messages":t.appendChild(we());break;case"aichat":t.appendChild(Se());break;case"dons":t.appendChild(Z());break;case"wallet":t.appendChild(X());break;case"architecture":t.appendChild(this.renderArchitectureTab());break;case"components":t.appendChild(this.renderComponentPlaygroundTab());break}e.appendChild(t),this.appRoot.appendChild(e)}createHeader(){const e=T(),t=document.createElement("header");t.className="header-bar";const i=document.createElement("div");i.className="brand-title",i.style.cursor="pointer",i.addEventListener("click",()=>{this.currentTab="home",this.render()}),i.innerHTML=`
      <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
        <polygon points="12 2 2 7 12 12 22 7 12 2"></polygon>
        <polyline points="2 17 12 22 22 17"></polyline>
        <polyline points="2 12 12 17 22 12"></polyline>
      </svg>
      <div>
        <div style="line-height:1.1;">${e.appName}</div>
        <div style="font-size:0.7rem; color:var(--text-tertiary); font-weight:400;">${e.tagline}</div>
      </div>
    `;const r=document.createElement("div");r.style.display="flex",r.style.alignItems="center",r.style.gap="0.75rem";const n=u({label:"Ctrl + K",variant:"secondary",size:"sm",iconLeft:"🔍",onClick:()=>this.commandPalette.open()}),o=u({label:`${e.themeToggle}: ${L().toUpperCase()}`,variant:"outline",size:"sm",onClick:()=>{const c=L()==="dark"?"light":"dark";V(c),p.show(`Thème : ${c.toUpperCase()}`,"info"),this.render()}});r.appendChild(n),r.appendChild(o);const s=w.getState();if(s.isAuthenticated&&s.user){const c=document.createElement("div");c.style.display="flex",c.style.alignItems="center",c.style.gap="0.5rem";const l=document.createElement("img");l.src=s.user.avatarUrl,l.alt=s.user.fullName,l.style.width="36px",l.style.height="36px",l.style.borderRadius="50%",l.style.objectFit="cover",l.style.border="2px solid var(--color-primary)";const m=document.createElement("span");m.className="badge badge-success",m.textContent=C(s.user.walletBalance),m.style.cursor="pointer",m.addEventListener("click",()=>{this.currentTab="wallet",this.render()});const d=u({label:"Déconnexion",variant:"ghost",size:"sm",onClick:()=>{w.logout(),p.show("Déconnecté avec succès.","info")}});c.appendChild(l),c.appendChild(m),c.appendChild(d),r.appendChild(c)}else{const c=u({label:"Connexion",variant:"secondary",size:"sm",onClick:()=>B("login",()=>this.render())}),l=u({label:"Inscription (+150€)",variant:"primary",size:"sm",onClick:()=>B("register",()=>this.render())});r.appendChild(c),r.appendChild(l)}return t.appendChild(i),t.appendChild(r),t}createI18nBar(){const e=T(),t=document.createElement("div");t.style.display="flex",t.style.alignItems="center",t.style.justifyContent="space-between",t.style.flexWrap="wrap",t.style.gap="1rem",t.style.padding="0.75rem 1.25rem",t.style.backgroundColor="var(--glass-bg)",t.style.backdropFilter="var(--glass-blur)",t.style.border="1px solid var(--glass-border)",t.style.borderRadius="var(--radius-md)",t.style.marginBottom="1.5rem";const i=document.createElement("div");i.style.display="flex",i.style.alignItems="center",i.style.gap="0.5rem",i.innerHTML=`<span style="font-size:0.85rem; font-weight:600; color:var(--text-secondary);">🌐 ${e.langSelect} :</span>`,[{code:"fr",label:"Français"},{code:"en",label:"English"},{code:"es",label:"Español"},{code:"ar",label:"العربية (RTL)"},{code:"fon",label:"Fon (🇧🇯)"},{code:"yoruba",label:"Yorùbá (🇳🇬)"},{code:"wolof",label:"Wolof (🇸🇳)"},{code:"swahili",label:"Swahili (🇰🇪)"},{code:"lingala",label:"Lingála (🇨🇩)"}].forEach(s=>{const c=u({label:s.label,variant:N()===s.code?"primary":"ghost",size:"sm",onClick:()=>{q(s.code),p.show(`Langue : ${s.label}`,"success"),this.render()}});i.appendChild(c)});const n=document.createElement("div");return n.style.display="flex",n.style.alignItems="center",n.style.gap="0.5rem",n.innerHTML=`<span style="font-size:0.85rem; font-weight:600; color:var(--text-secondary);">💱 ${e.currencySelect} :</span>`,["EUR","USD","XOF","NGN","KES","GBP","AED"].forEach(s=>{const c=u({label:s,variant:J()===s?"primary":"ghost",size:"sm",onClick:()=>{Y(s),p.show(`Devise : ${s}`,"success"),this.render()}});n.appendChild(c)}),t.appendChild(i),t.appendChild(n),t}createTabs(){const e=document.createElement("nav");return e.className="tab-group",e.setAttribute("aria-label","Navigation principale"),[{id:"home",label:"🏠 Accueil"},{id:"feed",label:"🛍 Feed & Reels"},{id:"live",label:"🔴 Live Stream"},{id:"auctions",label:"🔨 Enchères Live"},{id:"messages",label:"💬 Messagerie"},{id:"aichat",label:"🤖 Assistant AI"},{id:"dons",label:"💚 Dons & Causes"},{id:"wallet",label:"💳 Portefeuille"},{id:"architecture",label:"🏗 Infra 10M+"},{id:"components",label:"🧩 UI System"}].forEach(i=>{const r=document.createElement("button");r.className=`tab-btn ${this.currentTab===i.id?"active":""}`,r.textContent=i.label,r.setAttribute("role","tab"),r.setAttribute("aria-selected",this.currentTab===i.id?"true":"false"),r.addEventListener("click",()=>{this.currentTab=i.id,this.render()}),e.appendChild(r)}),e}renderFeedTab(){const e=T(),t=document.createElement("section"),i=document.createElement("div");i.className="card",i.style.marginBottom="1.5rem",i.style.display="flex",i.style.flexWrap="wrap",i.style.alignItems="center",i.style.justifyContent="space-between",i.style.gap="1rem";const r=document.createElement("div");r.innerHTML=`<strong>Contrôleur d'États Produit :</strong> <span style="color:var(--text-secondary); font-size:0.875rem;">Simulez les réponses de l'API Catalogue</span>`,i.appendChild(r);const n=document.createElement("div");n.style.display="flex",n.style.gap="0.5rem",[{state:"success",label:e.stateSuccess,variant:"primary"},{state:"loading",label:e.stateLoading,variant:"secondary"},{state:"empty",label:e.stateEmpty,variant:"outline"},{state:"error",label:e.stateError,variant:"danger"}].forEach(d=>{const h=u({label:d.label,variant:this.currentViewState===d.state?d.variant:"ghost",size:"sm",onClick:()=>{this.currentViewState=d.state,this.render()}});n.appendChild(h)}),i.appendChild(n),t.appendChild(i);const s=document.createElement("div");s.style.display="flex",s.style.gap="0.75rem",s.style.alignItems="flex-end",s.style.marginBottom="1.5rem";const c=E({id:"product-search",label:"Recherche Produits",placeholder:e.searchPlaceholder,value:this.searchQuery,onChange:d=>{this.searchQuery=d,this.updateFeedGrid(m)}});c.style.flex="1";const l=u({label:"Recherche Visuelle IA 📷",variant:"secondary",size:"md",onClick:async()=>{p.show("Analyse IA de l'image en cours...","info");const d=await he.analyzeImageAndSearch("sample.jpg");p.show(`${d.length} produits similaires trouvés à des prix imbattables !`,"success")}});s.appendChild(c),s.appendChild(l),t.appendChild(s);const m=document.createElement("div");return m.id="grid-container",this.updateFeedGrid(m),t.appendChild(m),t}async updateFeedGrid(e){const t=T();if(e.innerHTML="",this.currentViewState==="loading"){const o=document.createElement("div");o.className="product-grid";for(let s=0;s<4;s++)o.appendChild(ne());e.appendChild(o);return}const i=await ae(this.currentViewState,this.searchQuery);if(!i.success||i.error){const o=oe({title:t.errorTitle,errorMessage:i.error?.message||"Erreur inconnue",errorCode:i.error?.code,onRetry:()=>{this.currentViewState="success",p.show("Connexion au microservice rétablie !","info"),this.render()}});e.appendChild(o);return}const r=i.data||[];if(r.length===0){const o=se({title:t.emptyTitle,description:t.emptyDesc,actionLabel:"Réinitialiser",onAction:()=>{this.searchQuery="",this.currentViewState="success",this.render()}});e.appendChild(o);return}const n=document.createElement("div");n.className="product-grid",r.forEach(o=>{const s=document.createElement("article");s.className="card card-interactive";const l={in_stock:{label:t.inStock,variant:"success"},low_stock:{label:t.lowStock,variant:"warning"},out_of_stock:{label:t.outOfStock,variant:"error"}}[o.status];s.innerHTML=`
        <div style="position:relative; width:100%; height:180px; overflow:hidden; border-radius:var(--radius-md); margin-bottom:1rem;">
          <img src="${o.imageUrl}" alt="${o.title}" style="width:100%; height:100%; object-fit:cover;" loading="lazy">
          <div style="position:absolute; top:8px; right:8px;">
            ${re({label:l.label,variant:l.variant,pulse:o.status==="low_stock"}).outerHTML}
          </div>
        </div>
        <div style="font-size:var(--font-size-xs); color:var(--text-tertiary); text-transform:uppercase; font-weight:600; margin-bottom:0.25rem; display:flex; justify-content:space-between; align-items:center;">
          <span>${o.category}</span>
          <span style="color:var(--color-success); font-weight:700;">📹 Vérifié Vrai</span>
        </div>
        <h3 style="font-size:var(--font-size-lg); margin-bottom:0.5rem; color:var(--text-primary);">${o.title}</h3>
        <p style="font-size:var(--font-size-sm); color:var(--text-secondary); margin-bottom:1rem; line-height:1.4; height:40px; overflow:hidden;">
          ${o.description}
        </p>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:1rem;">
          <span style="font-size:var(--font-size-xl); font-weight:700; color:var(--color-primary);">${C(o.price)}</span>
          <span style="font-size:var(--font-size-sm); color:var(--color-warning);">★ ${o.rating} / 5</span>
        </div>

        <div style="margin-bottom:0.75rem; font-size:0.75rem; background:var(--bg-muted); padding:0.4rem 0.6rem; border-radius:var(--radius-sm); color:var(--color-success); display:flex; align-items:center; gap:0.4rem;">
          🔒 Escrow : Argent bloqué jusqu'à livraison confirmée
        </div>
      `;const m=u({label:o.status==="out_of_stock"?t.outOfStockBtn:t.orderBtn,variant:o.status==="out_of_stock"?"secondary":"primary",size:"md",isDisabled:o.status==="out_of_stock",onClick:()=>{let d=!1;const h=document.createElement("div");h.innerHTML=`
            <p>Valider votre commande en ligne pour :</p>
            <strong style="color:var(--color-primary); font-size:1.1rem; display:block; margin:0.5rem 0;">${o.title}</strong>
            <p style="color:var(--text-secondary); font-size:0.9rem; margin-bottom:1rem;">Montant total : <strong>${C(o.price)}</strong></p>

            <div style="background:var(--bg-muted); border:1px solid var(--border-subtle); padding:0.85rem; border-radius:var(--radius-md); margin-bottom:1rem;">
              <div style="font-size:0.8rem; font-weight:700; color:var(--color-success); margin-bottom:0.25rem;">
                🔒 Protection Séquestre Escrow Active
              </div>
              <div style="font-size:0.75rem; color:var(--text-secondary);">
                Votre paiement reste bloqué en toute sécurité et ne sera transféré au vendeur qu'après scan du QR code de livraison.
              </div>
            </div>

            <div style="border-top:1px solid var(--border-subtle); pt:0.75rem; margin-top:0.75rem;">
              <div style="font-size:0.85rem; font-weight:700; margin-bottom:0.5rem;">Mode de Paiement Préféré :</div>
              <div style="display:flex; flex-direction:column; gap:0.5rem;" id="payment-choices"></div>
            </div>
          `;const y=h.querySelector("#payment-choices");if(y){const S=u({label:`💳 Paiement Direct (${C(o.price)})`,variant:"primary",size:"sm",onClick:()=>{d=!1,p.show("Option Paiement Direct sélectionnée","info")}}),b=u({label:`👥 ${t.tontineLabel} (${C(o.price/4)}/mois)`,variant:"success",size:"sm",onClick:()=>{d=!0;const g=ue.joinTontine(`Tontine pour ${o.title}`,Math.round(o.price/4));p.show(`Rejoint le groupe ${g.name} avec succès !`,"success")}});y.appendChild(S),y.appendChild(b)}new P({title:t.orderBtn,content:h,confirmLabel:"Confirmer la Commande",cancelLabel:"Annuler",onConfirm:()=>{p.show(d?"Commande Tontine activée !":t.orderSuccessToast,"success")}}).open()}});m.style.width="100%",s.appendChild(m),n.appendChild(s)}),e.appendChild(n)}renderArchitectureTab(){const e=document.createElement("div"),t=document.createElement("div");return t.className="card",t.style.marginBottom="2rem",t.innerHTML=`
      <h2 style="font-size:var(--font-size-2xl); margin-bottom:1rem;">Infrastructure Mondiale 10M+ Users & Scalabilité</h2>
      <p style="color:var(--text-secondary); margin-bottom:1.5rem; line-height:1.6;">
        Conçue pour supporter un trafic mondial massif (Europe, Amériques, Asie-Pacifique, MENA) avec <strong>99.99% de disponibilité</strong> et distribution Anycast CDN à faible latence.
      </p>

      <div style="display:grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap:1rem; margin-bottom:2rem;">
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">SLA DISPONIBILITÉ GLOBALE</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-success);">99.99 %</div>
        </div>
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">LATENCE P99 EDGE</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-info);">&lt; 45 ms</div>
        </div>
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">HIT RATIO CACHE (L2/L3)</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-primary);">94.2 %</div>
        </div>
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">CAPACITÉ MAX PEAK</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-warning);">50k RPS</div>
        </div>
      </div>

      <h3 style="font-size:var(--font-size-lg); margin-bottom:0.75rem;">Schéma Réseau Multi-Régions</h3>
      <pre style="background:var(--bg-app); border:1px solid var(--border-subtle); padding:1.25rem; border-radius:var(--radius-md); font-family:monospace; font-size:0.85rem; color:var(--color-primary); overflow-x:auto; line-height:1.5;">
[Client Web/Mobile] ---> [Cloudflare Anycast Global CDN L2]
                                   |
                     [Kong API Gateway + WAF Edge]
                                   |
                  +----------------+----------------+
                  |                                 |
         [Microservices K8s]             [WebSocket Realtime Gateway]
         - Auth (JWT RS256)              - Redis Pub/Sub Adapter
         - User & Profile                - Multi-region Socket Engine
         - Social Feed & Media
         - Order & Payments
                  |
     +------------+------------+--------------------+
     |                         |                    |
[PostgreSQL 16 DB]     [Redis 7 Cluster L3]  [Apache Kafka Events]
(Sharded + Replicas)   (Hot Keys & Sessions)  (Async Queue Workers)
      </pre>
    `,e.appendChild(t),e}renderComponentPlaygroundTab(){const e=document.createElement("div"),t=document.createElement("div");t.className="card",t.innerHTML=`
      <h2 style="font-size:var(--font-size-2xl); margin-bottom:1rem;">Bibliothèque d'Ergonomie & Composants UI</h2>
      <p style="color:var(--text-secondary); margin-bottom:2rem;">
        Composants réutilisables ultra-modernes respectant les normes d'ergonomie et d'accessibilité WCAG 2.1 AAA.
      </p>
    `;const i=document.createElement("div");i.style.marginBottom="2rem",i.innerHTML='<h3 style="font-size:var(--font-size-lg); margin-bottom:1rem;">1. Boutons (Variants & Tailles)</h3>';const r=document.createElement("div");return r.style.display="flex",r.style.flexWrap="wrap",r.style.gap="0.75rem",r.appendChild(u({label:"Primary Button",variant:"primary",onClick:()=>p.show("Clic Primary !","info")})),r.appendChild(u({label:"Secondary Button",variant:"secondary",onClick:()=>p.show("Clic Secondary !","info")})),r.appendChild(u({label:"Outline Button",variant:"outline",onClick:()=>p.show("Clic Outline !","info")})),r.appendChild(u({label:"Danger Button",variant:"danger",onClick:()=>p.show("Clic Danger !","error")})),r.appendChild(u({label:"Loading State",variant:"primary",isLoading:!0})),r.appendChild(u({label:"Disabled Button",variant:"primary",isDisabled:!0})),i.appendChild(r),t.appendChild(i),e.appendChild(t),e}}new ke;
//# sourceMappingURL=index-DLKA0UiR.js.map
