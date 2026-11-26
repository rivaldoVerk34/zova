import { api } from '../services/api';

export function renderLivePage(): HTMLElement {
  const container = document.createElement('div');
  container.className = 'card';
  container.style.padding = '1.5rem';

  container.innerHTML = `
    <div style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:1rem; margin-bottom:1.5rem;">
      <div>
        <div style="display:flex; align-items:center; gap:0.5rem;">
          <span class="badge badge-danger" style="animation:pulse 2s infinite;">● LIVE</span>
          <h2 style="font-size:var(--font-size-xl);">Diffusions Live Shopping</h2>
        </div>
        <p id="live-subtitle" style="color:var(--text-secondary); font-size:0.9rem;">Chargement des lives en cours…</p>
      </div>
    </div>
    <div id="live-streams-grid" style="display:grid; grid-template-columns:repeat(auto-fill, minmax(280px, 1fr)); gap:1.25rem;"></div>
  `;

  const grid = container.querySelector<HTMLElement>('#live-streams-grid');
  const subtitle = container.querySelector<HTMLElement>('#live-subtitle');

  api.get<{ success?: boolean; data?: any[] }>('/api/v1/live')
    .then((res) => {
      const streams = Array.isArray(res?.data) ? res.data : [];
      if (!grid || !subtitle) return;

      if (streams.length === 0) {
        subtitle.textContent = 'Aucune diffusion en direct pour le moment.';
        grid.innerHTML = `
          <div style="grid-column:1/-1; text-align:center; padding:3rem 1rem; background:var(--bg-muted); border-radius:var(--radius-lg); color:var(--text-secondary);">
            <div style="font-size:2rem; margin-bottom:0.5rem;">📡</div>
            <div style="font-weight:600; color:var(--text-primary); margin-bottom:0.25rem;">Aucun live actif</div>
            <div style="font-size:0.85rem;">Les diffusions Live Shopping des créateurs apparaîtront ici dès leur démarrage.</div>
          </div>
        `;
        return;
      }

      subtitle.textContent = `${streams.length} diffusion(s) en direct`;
      grid.innerHTML = streams.map((s: any) => `
        <div class="card" style="padding:1rem; background:var(--bg-muted); border-radius:var(--radius-lg);">
          <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:0.5rem;">
            <span class="badge badge-danger">● LIVE</span>
            <span style="font-size:0.8rem; color:var(--text-secondary);">${Number(s.viewer_count ?? 0)} spectateurs</span>
          </div>
          <div style="font-weight:700; margin-bottom:0.25rem;">${String(s.title ?? 'Live Shopping')}</div>
          <div style="font-size:0.85rem; color:var(--text-secondary);">Par @${String(s.host_username ?? 'créateur')}</div>
        </div>
      `).join('');
    })
    .catch(() => {
      if (subtitle) subtitle.textContent = 'Impossible de charger les lives en direct.';
    });

  return container;
}
