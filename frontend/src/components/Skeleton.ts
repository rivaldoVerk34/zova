export function createSkeletonCard(): HTMLElement {
  const card = document.createElement('div');
  card.className = 'card';
  card.setAttribute('aria-hidden', 'true');
  card.innerHTML = `
    <div class="skeleton" style="height: 180px; width: 100%; margin-bottom: 1rem;"></div>
    <div class="skeleton" style="height: 20px; width: 70%; margin-bottom: 0.5rem;"></div>
    <div class="skeleton" style="height: 14px; width: 40%; margin-bottom: 1rem;"></div>
    <div class="skeleton" style="height: 36px; width: 100%;"></div>
  `;
  return card;
}
