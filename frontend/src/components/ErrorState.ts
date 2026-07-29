import { createButton } from './Button';

export interface ErrorStateProps {
  title?: string;
  errorMessage: string;
  errorCode?: string;
  onRetry?: () => void;
}

export function createErrorState(props: ErrorStateProps): HTMLElement {
  const container = document.createElement('div');
  container.className = 'state-container';
  container.style.borderColor = 'var(--color-error)';
  container.style.backgroundColor = 'var(--color-error-bg)';
  container.setAttribute('role', 'alert');

  const iconWrapper = document.createElement('div');
  iconWrapper.className = 'state-icon-wrapper';
  iconWrapper.style.backgroundColor = 'rgba(239, 68, 68, 0.2)';
  iconWrapper.style.color = 'var(--color-error)';
  iconWrapper.innerHTML = `
    <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
      <circle cx="12" cy="12" r="10"></circle>
      <line x1="12" y1="8" x2="12" y2="12"></line>
      <line x1="12" y1="16" x2="12.01" y2="16"></line>
    </svg>
  `;
  container.appendChild(iconWrapper);

  const title = document.createElement('h3');
  title.className = 'state-title';
  title.textContent = props.title || 'Une erreur est survenue';
  container.appendChild(title);

  const desc = document.createElement('p');
  desc.className = 'state-description';
  desc.textContent = props.errorMessage;
  container.appendChild(desc);

  if (props.errorCode) {
    const codeTag = document.createElement('span');
    codeTag.className = 'badge badge-error';
    codeTag.style.marginBottom = '1.25rem';
    codeTag.textContent = `CODE: ${props.errorCode}`;
    container.appendChild(codeTag);
  }

  if (props.onRetry) {
    const retryBtn = createButton({
      label: 'Réessayer la connexion',
      variant: 'danger',
      size: 'md',
      onClick: props.onRetry
    });
    container.appendChild(retryBtn);
  }

  return container;
}
