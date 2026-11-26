import { createButton } from '../components/Button';
import { walletService } from '../services/walletService';
import { authService } from '../services/authService';
import { formatPrice } from '../utils/i18n';
import { Modal } from '../components/Modal';
import { createInput } from '../components/Input';
import { toast } from '../components/Toast';
import { ambassadorService } from '../services/ambassadorService';

export function renderWalletPage(): HTMLElement {
  const container = document.createElement('div');
  const user = authService.getState().user;
  const ambassadorStatus = ambassadorService.getCurrentStatus(24);
  const insights = ambassadorService.getPredictiveInsights();

  container.innerHTML = `
    <!-- Wallet Overview Header Card -->
    <div class="card" style="margin-bottom:1.5rem; background: linear-gradient(135deg, var(--bg-surface-elevated), var(--bg-surface)); border-color:var(--color-primary);">
      <div style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:1rem;">
        <div>
          <div style="font-size:0.85rem; color:var(--text-tertiary); font-weight:600; text-transform:uppercase;">
            Portefeuille Sécurisé Global (XOF / EUR)
          </div>
          <div id="wallet-balance-display" style="font-size:2.5rem; font-weight:800; color:var(--color-primary); margin:0.25rem 0;">
            ${formatPrice(user?.walletBalance || 0)}
          </div>
          <div style="font-size:0.85rem; color:var(--color-success); font-weight:500;">
            ✓ Compte Vérifié • Séquestre P2P Actif • Chiffrement Bancaire
          </div>
        </div>

        <div id="wallet-topup-actions" style="display:flex; gap:0.75rem; flex-wrap:wrap;"></div>
      </div>
    </div>

    <!-- Ambassador Tiers Gamification Card -->
    <div class="card" style="margin-bottom:1.5rem; border-color:${ambassadorStatus.currentTier.color};">
      <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:0.75rem; flex-wrap:wrap;">
        <div style="display:flex; align-items:center; gap:0.5rem;">
          <span style="font-size:1.75rem;">${ambassadorStatus.currentTier.badge}</span>
          <div>
            <h3 style="font-size:var(--font-size-lg);">Programme Ambassadeur : Palier ${ambassadorStatus.currentTier.name}</h3>
            <div style="font-size:0.8rem; color:var(--text-secondary);">Commission actuelle : <strong>${ambassadorStatus.currentTier.commissionPct}%</strong> sur toutes vos ventes</div>
          </div>
        </div>
        <div style="font-size:0.85rem; font-weight:700; color:var(--color-primary);">
          Prochain palier : ${ambassadorStatus.nextTier.badge} ${ambassadorStatus.nextTier.name} (${ambassadorStatus.nextTier.commissionPct}%)
        </div>
      </div>

      <div style="margin-bottom:0.5rem;">
        <div style="width:100%; height:10px; background:var(--bg-muted); border-radius:var(--radius-full); overflow:hidden;">
          <div style="width:${ambassadorStatus.progressPercent}%; height:100%; background:${ambassadorStatus.currentTier.color}; transition:width 0.5s ease;"></div>
        </div>
        <div style="font-size:0.75rem; color:var(--text-tertiary); margin-top:0.35rem; display:flex; justify-content:space-between;">
          <span>${ambassadorStatus.currentSales} ventes effectuées</span>
          <span>Encore ${ambassadorStatus.salesNeeded} ventes pour atteindre ${ambassadorStatus.nextTier.name} !</span>
        </div>
      </div>
    </div>

    <!-- AI Predictive Insights Section -->
    <div class="card" style="margin-bottom:1.5rem; background: linear-gradient(135deg, rgba(99,102,241,0.08), rgba(168,85,247,0.08)); border-color:var(--color-accent);">
      <h3 style="font-size:var(--font-size-md); margin-bottom:0.75rem; display:flex; align-items:center; gap:0.5rem;">
        🤖 Insights IA Prédictifs Vendeur
      </h3>
      <div style="display:grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap:1rem;">
        ${insights.map(i => `
          <div style="background:var(--bg-surface); padding:0.85rem; border-radius:var(--radius-md); border:1px solid var(--border-subtle);">
            <div style="font-weight:700; font-size:0.85rem; margin-bottom:0.25rem; color:var(--color-primary);">${i.title}</div>
            <div style="font-size:0.8rem; color:var(--text-secondary); line-height:1.4;">${i.description}</div>
          </div>
        `).join('')}
      </div>
    </div>

    <!-- Transaction Ledger History -->
    <div class="card">
      <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:1rem;">
        <h3 style="font-size:var(--font-size-lg); margin:0;">Historique des Transactions (Ledger Audit)</h3>
        <span id="sync-status" style="font-size:0.75rem; color:var(--text-tertiary);">Synchronisation...</span>
      </div>
      <div id="transaction-list" style="display:flex; flex-direction:column; gap:0.75rem;"></div>
    </div>
  `;

  // Rendu de la liste des transactions
  const renderTransactions = (txs: ReturnType<typeof walletService.getTransactions>) => {
    const txList = container.querySelector('#transaction-list');
    if (!txList) return;
    txList.innerHTML = '';

    if (txs.length === 0) {
      txList.innerHTML = `<div style="color:var(--text-tertiary); text-align:center; padding:1.5rem;">Aucune transaction enregistrée.</div>`;
      return;
    }

    txs.forEach((tx) => {
      const item = document.createElement('div');
      item.style.display = 'flex';
      item.style.alignItems = 'center';
      item.style.justifyContent = 'space-between';
      item.style.padding = '0.75rem 1rem';
      item.style.backgroundColor = 'var(--bg-muted)';
      item.style.borderRadius = 'var(--radius-md)';

      const isPositive = tx.type === 'deposit' || (tx.type as string) === 'escrow_release' || (tx.type as string) === 'payout';

      item.innerHTML = `
        <div>
          <div style="font-weight:600; font-size:0.95rem;">${tx.description || tx.type}</div>
          <div style="font-size:0.75rem; color:var(--text-tertiary);">
            ${new Date(tx.timestamp).toLocaleString()} 
            ${tx.recipient ? `• Destinataire : ${tx.recipient}` : ''}
            • <span style="text-transform:uppercase; color:${tx.status === 'completed' ? 'var(--color-success)' : 'var(--text-tertiary)'};">${tx.status}</span>
          </div>
        </div>
        <div style="font-weight:700; font-size:1.1rem; color:${isPositive ? 'var(--color-success)' : 'var(--text-primary)'};">
          ${isPositive ? '+' : '-'}${formatPrice(tx.amount)}
        </div>
      `;
      txList.appendChild(item);
    });
  };

  // Chargement initial depuis le cache
  renderTransactions(walletService.getTransactions());

  // Synchronisation avec l'API backend en temps réel
  walletService.fetchWallet().then((res) => {
    const balanceElem = container.querySelector('#wallet-balance-display');
    if (balanceElem) {
      balanceElem.textContent = formatPrice(res.balance);
    }
    const syncStatus = container.querySelector<HTMLElement>('#sync-status');
    if (syncStatus) {
      syncStatus.textContent = '✓ À jour';
      syncStatus.style.color = 'var(--color-success)';
    }
    renderTransactions(res.transactions);
  }).catch(() => {
    const syncStatus = container.querySelector<HTMLElement>('#sync-status');
    if (syncStatus) {
      syncStatus.textContent = 'Mode local / hors-ligne';
    }
  });

  const topupActions = container.querySelector('#wallet-topup-actions');
  if (topupActions) {
    // Bouton 1: Retrait vers Mobile Money ou Banque
    const withdrawBtn = createButton({
      label: 'Retirer des Fonds',
      variant: 'secondary',
      size: 'md',
      iconLeft: '💸',
      onClick: () => {
        let withdrawAmount = 25;
        let methodId = '';
        const modalContent = document.createElement('div');
        modalContent.style.display = 'flex';
        modalContent.style.flexDirection = 'column';
        modalContent.style.gap = '0.75rem';

        const amountInput = createInput({
          id: 'withdraw-amt',
          label: 'Montant à retirer (€ / FCFA équiv.)',
          type: 'number',
          value: '25',
          onChange: (v) => withdrawAmount = parseFloat(v) || 0
        });

        const methodInput = createInput({
          id: 'withdraw-method',
          label: 'ID Méthode de paiement (UUID)',
          type: 'text',
          placeholder: 'ex: uuid-mobile-money-ou-compte-bancaire',
          onChange: (v) => methodId = v.trim()
        });

        const feeNotice = document.createElement('div');
        feeNotice.style.fontSize = '0.8rem';
        feeNotice.style.color = 'var(--text-secondary)';
        feeNotice.innerHTML = 'Frais de retrait plateforme standard : <strong>1.5%</strong>. Traitement sous 24h.';

        modalContent.appendChild(amountInput);
        modalContent.appendChild(methodInput);
        modalContent.appendChild(feeNotice);

        new Modal({
          title: 'Demande de Retrait Sécurisé',
          content: modalContent,
          confirmLabel: 'Confirmer le Retrait',
          cancelLabel: 'Annuler',
          onConfirm: async () => {
            if (withdrawAmount <= 0) {
              toast.show('Veuillez entrer un montant valide supérieur à 0.', 'error');
              return;
            }
            if (!methodId) {
              toast.show('Veuillez renseigner votre méthode de paiement.', 'error');
              return;
            }

            const res = await walletService.withdraw(withdrawAmount, methodId);
            if (res.success) {
              toast.show(res.message || 'Demande de retrait enregistrée avec succès !', 'success');
              container.parentNode?.replaceChild(renderWalletPage(), container);
            } else {
              toast.show(res.message || 'Erreur lors du retrait.', 'error');
            }
          }
        }).open();
      }
    });

    // Bouton 2: Recharger / Achat Coins
    const topupBtn = createButton({
      label: 'Recharger Solde',
      variant: 'primary',
      size: 'md',
      iconLeft: '💳',
      onClick: () => {
        let amountToAdd = 100;
        const modalContent = document.createElement('div');

        const input = createInput({
          id: 'topup-amt',
          label: 'Montant du rechargement (€)',
          type: 'number',
          value: '100',
          onChange: (v) => amountToAdd = parseFloat(v) || 0
        });
        modalContent.appendChild(input);

        new Modal({
          title: 'Rechargement de Portefeuille par CB / Mobile Money',
          content: modalContent,
          confirmLabel: 'Payer & Recharger',
          cancelLabel: 'Annuler',
          onConfirm: () => {
            if (amountToAdd > 0) {
              walletService.topUp(amountToAdd);
              toast.show(`Solde rechargé de ${amountToAdd}€ avec succès !`, 'success');
              container.parentNode?.replaceChild(renderWalletPage(), container);
            }
          }
        }).open();
      }
    });

    topupActions.appendChild(withdrawBtn);
    topupActions.appendChild(topupBtn);
  }

  return container;
}
