/**
 * Accessibility Helper: Focus Trap Manager for Modals and Dialogs
 * Enforces WCAG 2.1 Focus Management standards.
 */

export class FocusTrap {
  private element: HTMLElement;
  private firstFocusable: HTMLElement | null = null;
  private lastFocusable: HTMLElement | null = null;
  private previousActiveElement: HTMLElement | null = null;

  constructor(element: HTMLElement) {
    this.element = element;
  }

  public activate(): void {
    this.previousActiveElement = document.activeElement as HTMLElement;
    this.updateFocusableElements();

    if (this.firstFocusable) {
      this.firstFocusable.focus();
    }

    this.element.addEventListener('keydown', this.handleKeyDown);
  }

  public deactivate(): void {
    this.element.removeEventListener('keydown', this.handleKeyDown);
    if (this.previousActiveElement && typeof this.previousActiveElement.focus === 'function') {
      this.previousActiveElement.focus();
    }
  }

  private updateFocusableElements(): void {
    const focusableSelectors = 'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])';
    const focusables = Array.from(this.element.querySelectorAll<HTMLElement>(focusableSelectors))
      .filter((el) => !el.hasAttribute('disabled') && el.offsetParent !== null);

    this.firstFocusable = focusables[0] || null;
    this.lastFocusable = focusables[focusables.length - 1] || null;
  }

  private handleKeyDown = (event: KeyboardEvent): void => {
    if (event.key !== 'Tab') return;

    this.updateFocusableElements();

    if (event.shiftKey) {
      if (document.activeElement === this.firstFocusable) {
        event.preventDefault();
        this.lastFocusable?.focus();
      }
    } else {
      if (document.activeElement === this.lastFocusable) {
        event.preventDefault();
        this.firstFocusable?.focus();
      }
    }
  };
}
