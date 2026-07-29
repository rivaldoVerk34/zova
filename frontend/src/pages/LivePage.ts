import { createButton } from '../components/Button';
import { walletService } from '../services/walletService';
import { toast } from '../components/Toast';

export function renderLivePage(): HTMLElement {
  const container = document.createElement('div');
  container.className = 'card';
  container.style.padding = '1.5rem';

  container.innerHTML = `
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
  `;

  const tipActions = container.querySelector('#tip-actions');
  if (tipActions) {
    const coAchatBtn = createButton({
      label: '👥 Co-Achat Live (-35%)',
      variant: 'success',
      size: 'sm',
      onClick: () => {
        toast.show('🎉 Groupe de Co-Achat rejoint ! Prix de gros 122,85 € débloqué pour vous et 2 autres spectateurs !', 'success');
        const chat = container.querySelector('#chat-messages');
        if (chat) {
          chat.innerHTML += `<div style="background:rgba(16,185,129,0.15); padding:0.4rem; border-radius:var(--radius-sm); color:var(--color-success);"><strong>Vous:</strong> A débloqué le Co-Achat Groupé Live (122,85 €) ! 👥</div>`;
        }
      }
    });

    const gift5Btn = createButton({
      label: 'Envoyer Cadeau (5€)',
      variant: 'primary',
      size: 'sm',
      iconLeft: '🎁',
      onClick: () => {
        const ok = walletService.deduct(5, 'Cadeau envoyé au streamer Elena', 'gift', 'Elena Vance');
        if (ok) {
          toast.show('Cadeau 5€ envoyé avec succès au streamer !', 'success');
          const chat = container.querySelector('#chat-messages');
          if (chat) {
            chat.innerHTML += `<div style="background:var(--color-primary-light); padding:0.4rem; border-radius:var(--radius-sm); color:var(--color-primary);"><strong>Vous:</strong> A envoyé un Cadeau 🎁 (5,00 €) !</div>`;
          }
        } else {
          toast.show('Solde insuffisant dans votre portefeuille.', 'error');
        }
      }
    });

    tipActions.appendChild(coAchatBtn);
    tipActions.appendChild(gift5Btn);
  }

  return container;
}
