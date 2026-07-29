import { BadgeProps } from '../types';

export function createBadge(props: BadgeProps): HTMLElement {
  const badge = document.createElement('span');
  const variant = props.variant || 'neutral';
  badge.className = `badge badge-${variant}`;

  if (props.pulse) {
    const dot = document.createElement('span');
    dot.className = 'badge-pulse-dot';
    dot.setAttribute('aria-hidden', 'true');
    badge.appendChild(dot);
  }

  const labelSpan = document.createElement('span');
  labelSpan.textContent = props.label;
  badge.appendChild(labelSpan);

  return badge;
}
