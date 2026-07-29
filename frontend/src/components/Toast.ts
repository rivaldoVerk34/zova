export type ToastType = 'success' | 'error' | 'info' | 'warning';

class ToastManager {
  private container: HTMLElement;

  constructor() {
    this.container = document.createElement('div');
    this.container.className = 'toast-container';
    this.container.setAttribute('aria-live', 'polite');
    this.container.setAttribute('aria-atomic', 'true');
    document.body.appendChild(this.container);
  }

  public show(message: string, type: ToastType = 'info', durationMs: number = 4000): void {
    const toast = document.createElement('div');
    toast.className = `toast toast-${type}`;

    const iconMap: Record<ToastType, string> = {
      success: '✓',
      error: '✕',
      warning: '⚠',
      info: 'ℹ'
    };

    toast.innerHTML = `
      <span class="badge badge-${type}" style="border-radius:50%; width:24px; height:24px; display:inline-flex; align-items:center; justify-content:center;">${iconMap[type]}</span>
      <div style="flex: 1; font-size: var(--font-size-sm);">${message}</div>
    `;

    this.container.appendChild(toast);

    setTimeout(() => {
      toast.style.opacity = '0';
      toast.style.transform = 'translateX(100%)';
      toast.style.transition = 'all 0.3s ease';
      setTimeout(() => toast.remove(), 300);
    }, durationMs);
  }
}

export const toast = new ToastManager();
