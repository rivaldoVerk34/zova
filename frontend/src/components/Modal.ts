import { FocusTrap } from '../utils/accessibility';
import { createButton } from './Button';

export interface ModalProps {
  title: string;
  content: HTMLElement | string;
  confirmLabel?: string;
  cancelLabel?: string;
  onConfirm?: () => void;
  onClose?: () => void;
}

export class Modal {
  private overlay: HTMLElement;
  private dialog: HTMLElement;
  private focusTrap: FocusTrap;
  private onCloseCallback?: () => void;

  constructor(props: ModalProps) {
    this.onCloseCallback = props.onClose;

    this.overlay = document.createElement('div');
    this.overlay.className = 'modal-overlay';
    this.overlay.setAttribute('role', 'dialog');
    this.overlay.setAttribute('aria-modal', 'true');
    this.overlay.setAttribute('aria-labelledby', 'modal-title');

    this.dialog = document.createElement('div');
    this.dialog.className = 'modal-dialog';

    // Header
    const header = document.createElement('div');
    header.style.display = 'flex';
    header.style.alignItems = 'center';
    header.style.justifyContent = 'space-between';
    header.style.marginBottom = '1rem';

    const title = document.createElement('h3');
    title.id = 'modal-title';
    title.style.fontSize = 'var(--font-size-xl)';
    title.textContent = props.title;
    header.appendChild(title);

    const closeBtn = createButton({
      label: '×',
      variant: 'ghost',
      size: 'sm',
      ariaLabel: 'Fermer la boîte de dialogue',
      onClick: () => this.close()
    });
    header.appendChild(closeBtn);
    this.dialog.appendChild(header);

    // Body
    const body = document.createElement('div');
    body.style.marginBottom = '1.5rem';
    if (typeof props.content === 'string') {
      body.innerHTML = props.content;
    } else {
      body.appendChild(props.content);
    }
    this.dialog.appendChild(body);

    // Footer
    if (props.confirmLabel || props.cancelLabel) {
      const footer = document.createElement('div');
      footer.style.display = 'flex';
      footer.style.justifyContent = 'flex-end';
      footer.style.gap = '0.75rem';

      if (props.cancelLabel) {
        const cancelBtn = createButton({
          label: props.cancelLabel,
          variant: 'secondary',
          size: 'md',
          onClick: () => this.close()
        });
        footer.appendChild(cancelBtn);
      }

      if (props.confirmLabel && props.onConfirm) {
        const confirmBtn = createButton({
          label: props.confirmLabel,
          variant: 'primary',
          size: 'md',
          onClick: () => {
            props.onConfirm?.();
            this.close();
          }
        });
        footer.appendChild(confirmBtn);
      }
      this.dialog.appendChild(footer);
    }

    this.overlay.appendChild(this.dialog);
    document.body.appendChild(this.overlay);

    this.focusTrap = new FocusTrap(this.dialog);

    // Close on overlay click
    this.overlay.addEventListener('click', (e) => {
      if (e.target === this.overlay) this.close();
    });

    // Close on ESC key
    document.addEventListener('keydown', this.handleKeyDown);
  }

  public open(): void {
    requestAnimationFrame(() => {
      this.overlay.classList.add('open');
      this.focusTrap.activate();
    });
  }

  public close(): void {
    this.overlay.classList.remove('open');
    this.focusTrap.deactivate();
    document.removeEventListener('keydown', this.handleKeyDown);
    setTimeout(() => {
      this.overlay.remove();
      this.onCloseCallback?.();
    }, 200);
  }

  private handleKeyDown = (event: KeyboardEvent): void => {
    if (event.key === 'Escape') {
      this.close();
    }
  };
}
