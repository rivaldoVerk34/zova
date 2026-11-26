import { createButton } from '../components/Button';
import { openAuthModal } from '../components/AuthModal';
import { authService } from '../services/authService';

export function renderHomeHero(onNavigate: (tab: string) => void): HTMLElement {
  const hero = document.createElement('div');
  hero.className = 'hero-section';

  const isAuth = authService.getState().isAuthenticated;

  hero.innerHTML = `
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
          <div style="font-size:2rem; font-weight:800; color:var(--color-primary);">Social Commerce</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Achats en Live Streaming</div>
        </div>
        <div>
          <div style="font-size:2rem; font-weight:800; color:var(--color-success);">Tontine 22e</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Épargne Collective Numérique</div>
        </div>
        <div>
          <div style="font-size:2rem; font-weight:800; color:var(--color-warning);">Séquestre</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Paiements Sécurisés QR</div>
        </div>
        <div>
          <div style="font-size:2rem; font-weight:800; color:var(--color-accent);">Enchères Live</div>
          <div style="font-size:0.85rem; color:var(--text-secondary); font-weight:500;">Ventes aux Enchères en Temps Réel</div>
        </div>
      </div>
    </div>
  `;

  const actionsContainer = hero.querySelector('#hero-actions');
  if (actionsContainer) {
    if (!isAuth) {
      const registerBtn = createButton({
        label: 'Créer un Compte Gratuit',
        variant: 'primary',
        size: 'lg',
        iconLeft: '🚀',
        onClick: () => openAuthModal('register')
      });
      const loginBtn = createButton({
        label: 'Se Connecter',
        variant: 'outline',
        size: 'lg',
        onClick: () => openAuthModal('login')
      });
      actionsContainer.appendChild(registerBtn);
      actionsContainer.appendChild(loginBtn);
    } else {
      const exploreBtn = createButton({
        label: 'Explorer le Feed Live',
        variant: 'primary',
        size: 'lg',
        iconLeft: '🛍',
        onClick: () => onNavigate('feed')
      });
      const walletBtn = createButton({
        label: 'Accéder à mon Portefeuille',
        variant: 'secondary',
        size: 'lg',
        iconLeft: '💳',
        onClick: () => onNavigate('wallet')
      });
      actionsContainer.appendChild(exploreBtn);
      actionsContainer.appendChild(walletBtn);
    }
  }

  return hero;
}
