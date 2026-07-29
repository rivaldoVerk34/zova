import { ButtonProps } from '../types';

export function createButton(props: ButtonProps): HTMLButtonElement {
  const button = document.createElement('button');
  button.type = 'button';
  
  if (props.id) button.id = props.id;
  
  const variant = props.variant || 'primary';
  const size = props.size || 'md';
  
  button.className = `btn btn-${variant} btn-${size}`;

  if (props.isDisabled || props.isLoading) {
    button.disabled = true;
  }

  if (props.ariaLabel) {
    button.setAttribute('aria-label', props.ariaLabel);
  }

  if (props.isLoading) {
    button.setAttribute('aria-busy', 'true');
    button.innerHTML = `
      <span class="badge-pulse-dot" aria-hidden="true"></span>
      <span>${props.label}</span>
    `;
  } else {
    button.innerHTML = `
      ${props.iconLeft ? `<span class="btn-icon-left" aria-hidden="true">${props.iconLeft}</span>` : ''}
      <span>${props.label}</span>
      ${props.iconRight ? `<span class="btn-icon-right" aria-hidden="true">${props.iconRight}</span>` : ''}
    `;
  }

  if (props.onClick) {
    button.addEventListener('click', props.onClick);
  }

  return button;
}
