// ============================================================
// ZOVA Frontend — src/components/AuthModal.ts
// Modal connexion / inscription connectée au vrai backend.
// ============================================================

import { Modal }           from './Modal';
import { createInput }     from './Input';
import { createButton }    from './Button';
import { authService }     from '../services/authService';
import { toast }           from './Toast';

export function openAuthModal(mode: 'login' | 'register' = 'login', onSuccess?: () => void): void {
  let activeTab = mode;

  const container = document.createElement('div');
  container.style.display        = 'flex';
  container.style.flexDirection  = 'column';
  container.style.gap            = '1rem';

  const renderForm = (modalInstance: Modal) => {
    container.innerHTML = '';

    // ── Tab switcher ────────────────────────────────────────
    const tabNav = document.createElement('div');
    tabNav.style.cssText = `
      display:flex; gap:0.5rem; margin-bottom:0.5rem;
      background:var(--bg-muted); padding:0.25rem;
      border-radius:var(--radius-md);
    `;

    const loginTabBtn = createButton({
      label: 'Connexion',
      variant: activeTab === 'login' ? 'primary' : 'ghost',
      size: 'sm',
      onClick: () => { activeTab = 'login'; renderForm(modalInstance); }
    });
    loginTabBtn.style.flex = '1';

    const registerTabBtn = createButton({
      label: 'Inscription',
      variant: activeTab === 'register' ? 'primary' : 'ghost',
      size: 'sm',
      onClick: () => { activeTab = 'register'; renderForm(modalInstance); }
    });
    registerTabBtn.style.flex = '1';
    tabNav.appendChild(loginTabBtn);
    tabNav.appendChild(registerTabBtn);
    container.appendChild(tabNav);

    // ── Variables formulaire ────────────────────────────────
    let username    = '';
    let email       = '';
    let password    = '';
    let phone       = '';
    let acceptTerms = false;

    // ── Champs ──────────────────────────────────────────────
    if (activeTab === 'register') {
      const usernameInput = createInput({
        id: 'reg-username',
        label: 'Pseudo (nom d\'utilisateur)',
        placeholder: 'Ex: marie_curie',
        isRequired: true,
        onChange: (v) => username = v,
      });
      container.appendChild(usernameInput);
    }

    // Connexion : identifier (email ou téléphone)
    const identifierInput = createInput({
      id: 'auth-email',
      label: activeTab === 'login' ? 'Email ou téléphone' : 'Adresse Email',
      type: activeTab === 'login' ? 'text' : 'email',
      placeholder: activeTab === 'login' ? 'nom@exemple.com ou +22961234567' : 'nom@exemple.com',
      isRequired: true,
      onChange: (v) => { email = v; },
    });
    container.appendChild(identifierInput);

    if (activeTab === 'register') {
      const phoneInput = createInput({
        id: 'reg-phone',
        label: 'Téléphone (optionnel, format international)',
        type: 'text',
        placeholder: '+22961234567',
        onChange: (v) => phone = v,
      });
      container.appendChild(phoneInput);
    }

    const passInput = createInput({
      id: 'auth-password',
      label: 'Mot de passe',
      type: 'password',
      placeholder: activeTab === 'register' ? 'Min. 8 car., 1 Majuscule, 1 chiffre' : '••••••••',
      isRequired: true,
      onChange: (v) => password = v,
    });
    container.appendChild(passInput);

    // ── Exigences mot de passe (inscription) ────────────────
    if (activeTab === 'register') {
      const pwHint = document.createElement('div');
      pwHint.style.cssText = `font-size:0.78rem; color:var(--text-secondary); margin-top:-0.5rem; line-height:1.5;`;
      pwHint.textContent = '🔒 8 caractères min. · 1 majuscule · 1 minuscule · 1 chiffre';
      container.appendChild(pwHint);

      // Case CGU
      const termsRow = document.createElement('label');
      termsRow.style.cssText = `display:flex; align-items:flex-start; gap:0.5rem; font-size:0.84rem; color:var(--text-secondary); cursor:pointer;`;
      const cb = document.createElement('input');
      cb.type = 'checkbox';
      cb.style.marginTop = '0.15rem';
      cb.onchange = () => { acceptTerms = cb.checked; };
      termsRow.appendChild(cb);
      const termsText = document.createElement('span');
      termsText.innerHTML = `J'accepte les <a href="/legal/terms" target="_blank" style="color:var(--color-primary);">Conditions d'utilisation</a> et la <a href="/legal/privacy" target="_blank" style="color:var(--color-primary);">Politique de confidentialité</a> de ZOVA`;
      termsRow.appendChild(termsText);
      container.appendChild(termsRow);
    }

    // ── Boîte d'erreur ──────────────────────────────────────
    const errorBox = document.createElement('div');
    errorBox.style.cssText = `
      display:none; padding:0.75rem 1rem; border-radius:var(--radius-md);
      background:rgba(239,68,68,0.12); border:1px solid rgba(239,68,68,0.3);
      color:var(--color-error); font-size:0.85rem; line-height:1.4;
    `;
    container.appendChild(errorBox);

    const showError = (msg: string) => {
      errorBox.textContent   = msg;
      errorBox.style.display = 'block';
    };

    // ── Bouton submit ────────────────────────────────────────
    const submitLabel = activeTab === 'login' ? 'Se Connecter' : 'Créer mon Compte';
    const submitBtn = createButton({
      label: submitLabel,
      variant: 'primary',
      size: 'lg',
      onClick: async () => {
        errorBox.style.display = 'none';

        // Validation côté client rapide
        if (activeTab === 'register' && !acceptTerms) {
          showError('Veuillez accepter les Conditions d\'utilisation pour continuer.');
          return;
        }

        submitBtn.disabled = true;
        submitBtn.textContent = activeTab === 'login' ? 'Connexion…' : 'Création…';

        let res: { success: boolean; error?: string };

        if (activeTab === 'login') {
          res = await authService.login(email, password);
        } else {
          res = await authService.register(username, email, password, phone || undefined);
        }

        if (res.success) {
          const msg = activeTab === 'login'
            ? 'Connexion réussie ! Bienvenue sur ZOVA.'
            : 'Compte créé avec succès ! Bienvenue sur ZOVA.';
          toast.show(msg, 'success');
          modalInstance.close();
          onSuccess?.();
        } else {
          showError(res.error ?? 'Erreur d\'authentification.');
          submitBtn.textContent  = submitLabel;
          submitBtn.disabled     = false;
        }
      },
    });
    submitBtn.style.width     = '100%';
    submitBtn.style.marginTop = '0.25rem';
    container.appendChild(submitBtn);

    // ── Lien mot de passe oublié (connexion) ─────────────────
    if (activeTab === 'login') {
      const forgotLink = document.createElement('div');
      forgotLink.style.cssText = `text-align:right; font-size:0.82rem;`;
      forgotLink.innerHTML = `<a href="/auth/forgot-password" style="color:var(--color-primary);">Mot de passe oublié ?</a>`;
      container.appendChild(forgotLink);
    }
  };

  const modal = new Modal({
    title: mode === 'login' ? 'Connexion à ZOVA' : 'Créer un Compte ZOVA',
    content: container,
  });

  renderForm(modal);
  modal.open();
}
