import { createButton } from '../components/Button';
import { donationService } from '../services/donationService';
import { formatPrice } from '../utils/i18n';
import { Modal } from '../components/Modal';
import { toast } from '../components/Toast';

export function renderDonationsPage(): HTMLElement {
  const container = document.createElement('div');
  const campaigns = donationService.getCampaigns();

  container.innerHTML = `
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
  `;

  const grid = container.querySelector('#donations-grid');
  if (grid) {
    campaigns.forEach((camp) => {
      const progressPercent = Math.min(100, Math.round((camp.raisedAmount / camp.targetAmount) * 100));
      const card = document.createElement('article');
      card.className = 'card card-interactive';

      card.innerHTML = `
        <div style="height:180px; overflow:hidden; border-radius:var(--radius-md); margin-bottom:1rem;">
          <img src="${camp.imageUrl}" alt="${camp.title}" style="width:100%; height:100%; object-fit:cover;">
        </div>
        <div style="font-size:0.75rem; color:var(--color-success); font-weight:700; text-transform:uppercase; margin-bottom:0.25rem;">
          ${camp.category} • ${camp.organization}
        </div>
        <h3 style="font-size:var(--font-size-lg); margin-bottom:0.5rem;">${camp.title}</h3>
        <p style="font-size:0.85rem; color:var(--text-secondary); margin-bottom:1rem; height:45px; overflow:hidden; line-height:1.4;">
          ${camp.description}
        </p>

        <!-- Progress Bar -->
        <div style="margin-bottom:1rem;">
          <div style="display:flex; justify-content:space-between; font-size:0.85rem; margin-bottom:0.25rem;">
            <strong>${formatPrice(camp.raisedAmount)}</strong>
            <span style="color:var(--text-tertiary);">Objectif : ${formatPrice(camp.targetAmount)} (${progressPercent}%)</span>
          </div>
          <div style="width:100%; height:8px; background:var(--bg-muted); border-radius:var(--radius-full); overflow:hidden;">
            <div style="width:${progressPercent}%; height:100%; background:var(--color-success); transition:width 0.5s ease;"></div>
          </div>
          <div style="font-size:0.75rem; color:var(--text-tertiary); margin-top:0.25rem;">
            ❤️ ${camp.donorsCount} donateurs généreux
          </div>
        </div>
      `;

      const donateBtn = createButton({
        label: 'Faire un Don',
        variant: 'success',
        size: 'md',
        iconLeft: '💚',
        onClick: () => {
          let selectedAmount = 25;

          const modalContent = document.createElement('div');
          modalContent.innerHTML = `
            <p style="margin-bottom:1rem;">Choisissez le montant de votre don pour <strong>${camp.title}</strong> :</p>
            <div style="display:flex; gap:0.5rem; margin-bottom:1rem;" id="amount-presets"></div>
          `;

          const presetsEl = modalContent.querySelector('#amount-presets');
          if (presetsEl) {
            [10, 25, 50, 100].forEach((amt) => {
              const pBtn = createButton({
                label: `${amt} €`,
                variant: selectedAmount === amt ? 'primary' : 'outline',
                size: 'sm',
                onClick: () => {
                  selectedAmount = amt;
                  modalContent.querySelectorAll('button').forEach(b => b.className = 'btn btn-outline btn-sm');
                  pBtn.className = 'btn btn-primary btn-sm';
                }
              });
              presetsEl.appendChild(pBtn);
            });
          }

          new Modal({
            title: `Soutenir ${camp.organization}`,
            content: modalContent,
            confirmLabel: 'Confirmer le Don',
            cancelLabel: 'Annuler',
            onConfirm: () => {
              const res = donationService.makeDonation(camp.id, selectedAmount);
              if (res.success) {
                toast.show(`Merci ! Don de ${selectedAmount}€ effectué avec succès.`, 'success');
                container.parentNode?.replaceChild(renderDonationsPage(), container);
              } else {
                toast.show(res.error || 'Erreur lors du don', 'error');
              }
            }
          }).open();
        }
      });
      donateBtn.style.width = '100%';
      card.appendChild(donateBtn);

      grid.appendChild(card);
    });
  }

  return container;
}
