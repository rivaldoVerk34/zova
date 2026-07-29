import { auctionService } from '../services/auctionService';
import { createButton } from '../components/Button';
import { formatPrice } from '../utils/i18n';
import { toast } from '../components/Toast';

export function renderAuctionsPage(): HTMLElement {
  const container = document.createElement('div');

  container.innerHTML = `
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
  `;

  const grid = container.querySelector('#auctions-grid');
  if (!grid) return container;

  const renderGrid = () => {
    grid.innerHTML = '';
    const items = auctionService.getAuctions();

    items.forEach((auc) => {
      const card = document.createElement('article');
      card.className = 'card card-interactive';
      card.style.display = 'flex';
      card.style.flexDirection = 'column';

      const timeLeftMs = Math.max(0, auc.endTime - Date.now());
      const mins = Math.floor(timeLeftMs / 60000);
      const secs = Math.floor((timeLeftMs % 60000) / 1000);
      const timeStr = `${mins.toString().padStart(2, '0')}:${secs.toString().padStart(2, '0')}`;

      const history = auctionService.getHistory(auc.id);

      card.innerHTML = `
        <div style="position:relative; height:200px; overflow:hidden; border-radius:var(--radius-md); margin-bottom:1rem;">
          <img src="${auc.imageUrl}" alt="${auc.title}" style="width:100%; height:100%; object-fit:cover;">
          <div style="position:absolute; top:10px; right:10px; background:rgba(0,0,0,0.75); backdrop-filter:blur(8px); padding:0.4rem 0.75rem; border-radius:var(--radius-full); color:#fff; font-weight:700; font-family:monospace; font-size:0.9rem; display:flex; align-items:center; gap:0.4rem;">
            ⏳ <span class="timer-display">${timeStr}</span>
          </div>
          <div style="position:absolute; bottom:10px; left:10px; background:rgba(0,0,0,0.65); backdrop-filter:blur(6px); padding:0.3rem 0.6rem; border-radius:var(--radius-md); color:#fff; font-size:0.75rem; display:flex; align-items:center; gap:0.4rem;">
            <img src="${auc.sellerAvatar}" style="width:20px; height:20px; border-radius:50%; object-fit:cover;"> ${auc.sellerName}
          </div>
        </div>

        <div style="font-size:0.75rem; color:var(--color-primary); font-weight:700; text-transform:uppercase; margin-bottom:0.25rem;">
          ${auc.category} • ${auc.totalBids} surenchères
        </div>
        <h3 style="font-size:var(--font-size-lg); margin-bottom:0.5rem; height:48px; overflow:hidden;">${auc.title}</h3>
        <p style="font-size:0.85rem; color:var(--text-secondary); margin-bottom:1rem; height:40px; overflow:hidden; line-height:1.4;">
          ${auc.description}
        </p>

        <!-- Current Bid Box -->
        <div style="background:var(--bg-muted); border:1px solid var(--border-subtle); padding:0.85rem; border-radius:var(--radius-md); margin-bottom:1rem; display:flex; justify-content:space-between; align-items:center;">
          <div>
            <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">ENCHÈRE ACTUELLE</div>
            <div style="font-size:1.5rem; font-weight:800; color:var(--color-success);">${formatPrice(auc.currentBid)}</div>
          </div>
          <div style="text-align:right;">
            <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">MEILLEUR ENCHÉRISSEUR</div>
            <div style="font-weight:700; font-size:0.9rem; color:var(--color-primary);">👑 ${auc.highestBidder}</div>
          </div>
        </div>

        <!-- Quick Bidding Buttons -->
        <div style="display:flex; gap:0.5rem; margin-bottom:1rem;" class="bid-presets"></div>

        <!-- Recent Bid History -->
        <div style="margin-top:auto; font-size:0.75rem; border-top:1px solid var(--border-subtle); pt:0.5rem;">
          <div style="font-weight:700; color:var(--text-tertiary); margin-bottom:0.4rem;">Dernières Surenchères :</div>
          <div style="display:flex; flex-direction:column; gap:0.25rem;">
            ${history.slice(0, 2).map(h => `
              <div style="display:flex; justify-content:space-between; color:var(--text-secondary);">
                <span>${h.bidder}</span>
                <span style="font-weight:600; color:var(--text-primary);">${formatPrice(h.amount)}</span>
              </div>
            `).join('')}
          </div>
        </div>
      `;

      // Quick Bid Buttons logic
      const presetsContainer = card.querySelector('.bid-presets');
      if (presetsContainer) {
        [auc.minBidIncrement, auc.minBidIncrement * 2, auc.minBidIncrement * 5].forEach((inc) => {
          const nextBid = auc.currentBid + inc;
          const btn = createButton({
            label: `+${inc}€ (${nextBid}€)`,
            variant: 'primary',
            size: 'sm',
            onClick: () => {
              const res = auctionService.placeBid(auc.id, nextBid, 'Vous');
              if (res.success) {
                toast.show(res.message, 'success');
                renderGrid();
              } else {
                toast.show(res.message, 'error');
              }
            }
          });
          btn.style.flex = '1';
          presetsContainer.appendChild(btn);
        });
      }

      grid.appendChild(card);
    });
  };

  renderGrid();

  // Timer auto update every second
  const timerInterval = setInterval(() => {
    if (!document.body.contains(container)) {
      clearInterval(timerInterval);
      return;
    }
    const timerElements = container.querySelectorAll('.timer-display');
    const items = auctionService.getAuctions();
    timerElements.forEach((el, idx) => {
      if (items[idx]) {
        const timeLeftMs = Math.max(0, items[idx].endTime - Date.now());
        const mins = Math.floor(timeLeftMs / 60000);
        const secs = Math.floor((timeLeftMs % 60000) / 1000);
        el.textContent = `${mins.toString().padStart(2, '0')}:${secs.toString().padStart(2, '0')}`;
      }
    });
  }, 1000);

  return container;
}
