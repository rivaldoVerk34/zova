import { createButton } from './Button';

export interface EmptyStateProps {
  title: string;
  description: string;
  actionLabel?: string;
  onAction?: () => void;
  iconSvg?: string;
}

export function createEmptyState(props: EmptyStateProps): HTMLElement {
  const container = document.createElement('div');
  container.className = 'state-container';
  container.setAttribute('role', 'region');
  container.setAttribute('aria-label', props.title);

  const iconWrapper = document.createElement('div');
  iconWrapper.className = 'state-icon-wrapper';
  iconWrapper.innerHTML = props.iconSvg || `
    <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
      <path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"></path>
      <polyline points="3.27 6.96 12 12.01 20.73 6.96"></polyline>
      <line x1="12" y1="22.08" x2="12" y2="12"></line>
    </svg>
  `;
  container.appendChild(iconWrapper);

  const title = document.createElement('h3');
  title.className = 'state-title';
  title.textContent = props.title;
  container.appendChild(title);

  const desc = document.createElement('p');
  desc.className = 'state-description';
  desc.textContent = props.description;
  container.appendChild(desc);

  if (props.actionLabel && props.onAction) {
    const btn = createButton({
      label: props.actionLabel,
      variant: 'primary',
      size: 'md',
      onClick: props.onAction
    });
    container.appendChild(btn);
  }

  return container;
}
