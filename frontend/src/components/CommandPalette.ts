import { t, LanguageCode, CurrencyCode, setLanguage, setCurrency } from '../utils/i18n';
import { setTheme, getStoredTheme } from '../utils/theme';
import { FocusTrap } from '../utils/accessibility';
import { toast } from './Toast';

export interface CommandItem {
  id: string;
  category: string;
  label: string;
  shortcut?: string;
  action: () => void;
}

export class CommandPalette {
  private overlay: HTMLElement;
  private focusTrap: FocusTrap;
  private items: CommandItem[] = [];
  private selectedIndex: number = 0;
  private onStateChange: () => void;

  constructor(onStateChange: () => void) {
    this.onStateChange = onStateChange;

    this.overlay = document.createElement('div');
    this.overlay.className = 'modal-overlay';
    this.overlay.setAttribute('role', 'dialog');
    this.overlay.setAttribute('aria-modal', 'true');
    this.overlay.setAttribute('aria-label', 'Palette de commandes');

    const dialog = document.createElement('div');
    dialog.className = 'modal-dialog';
    dialog.style.maxWidth = '640px';
    dialog.style.padding = '1.25rem';
    dialog.style.borderRadius = 'var(--radius-xl)';

    this.overlay.appendChild(dialog);
    document.body.appendChild(this.overlay);

    this.focusTrap = new FocusTrap(dialog);
    this.initGlobalShortcut();
  }

  private initGlobalShortcut(): void {
    window.addEventListener('keydown', (e) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        this.open();
      }
    });
  }

  public open(): void {
    this.buildItems();
    this.selectedIndex = 0;
    this.renderContent();

    this.overlay.classList.add('open');
    this.focusTrap.activate();
    document.addEventListener('keydown', this.handleKeyDown);

    const input = this.overlay.querySelector<HTMLInputElement>('input');
    if (input) input.focus();
  }

  public close(): void {
    this.overlay.classList.remove('open');
    this.focusTrap.deactivate();
    document.removeEventListener('keydown', this.handleKeyDown);
  }

  private buildItems(): void {
    this.items = [
      // Languages
      { id: 'lang-fr', category: '🌐 Langues / Languages', label: 'Passer en Français (FR)', action: () => this.selectLanguage('fr') },
      { id: 'lang-en', category: '🌐 Langues / Languages', label: 'Switch to English (EN)', action: () => this.selectLanguage('en') },
      { id: 'lang-es', category: '🌐 Langues / Languages', label: 'Cambiar a Español (ES)', action: () => this.selectLanguage('es') },
      { id: 'lang-ar', category: '🌐 Langues / Languages', label: 'التبديل إلى العربية (AR RTL)', action: () => this.selectLanguage('ar') },

      // Currencies
      { id: 'curr-eur', category: '💱 Devises / Currencies', label: 'Devise: Euro (€ EUR)', action: () => this.selectCurrency('EUR') },
      { id: 'curr-usd', category: '💱 Devises / Currencies', label: 'Currency: US Dollar ($ USD)', action: () => this.selectCurrency('USD') },
      { id: 'curr-gbp', category: '💱 Devises / Currencies', label: 'Currency: British Pound (£ GBP)', action: () => this.selectCurrency('GBP') },
      { id: 'curr-jpy', category: '💱 Devises / Currencies', label: 'Currency: Japanese Yen (¥ JPY)', action: () => this.selectCurrency('JPY') },
      { id: 'curr-aed', category: '💱 Devises / Currencies', label: 'Currency: UAE Dirham (AED)', action: () => this.selectCurrency('AED') },

      // Navigation Pages
      { id: 'nav-home', category: '🚀 Navigation', label: 'Aller à l\'Accueil', action: () => this.navigate('home') },
      { id: 'nav-feed', category: '🚀 Navigation', label: 'Aller au Feed & Catalogue', action: () => this.navigate('feed') },
      { id: 'nav-live', category: '🚀 Navigation', label: 'Aller au Live Stream Studio', action: () => this.navigate('live') },
      { id: 'nav-auctions', category: '🚀 Navigation', label: 'Aller aux Enchères Live (Anti-Sniping)', action: () => this.navigate('auctions') },
      { id: 'nav-messages', category: '🚀 Navigation', label: 'Aller à la Messagerie Super-Sociale', action: () => this.navigate('messages') },
      { id: 'nav-aichat', category: '🚀 Navigation', label: 'Aller à l\'Assistant AI', action: () => this.navigate('aichat') },
      { id: 'nav-dons', category: '🚀 Navigation', label: 'Aller aux Dons & Impact Social', action: () => this.navigate('dons') },
      { id: 'nav-wallet', category: '🚀 Navigation', label: 'Aller au Portefeuille Sécurisé', action: () => this.navigate('wallet') },
      { id: 'nav-arch', category: '🚀 Navigation', label: 'Aller à l\'Architecture Scale 10M+', action: () => this.navigate('architecture') },

      // Themes
      { id: 'theme-toggle', category: '🎨 Apparence / Theme', label: `Basculer Thème (Actuel: ${getStoredTheme().toUpperCase()})`, action: () => {
        const next = getStoredTheme() === 'dark' ? 'light' : 'dark';
        setTheme(next);
        toast.show(`Thème mis à jour : ${next.toUpperCase()}`, 'info');
        this.close();
        this.onStateChange();
      }}
    ];
  }

  private navigate(tab: string): void {
    this.close();
    (window as any).navigateToTab?.(tab);
  }

  private selectLanguage(lang: LanguageCode): void {
    setLanguage(lang);
    toast.show(`Langue modifiée : ${lang.toUpperCase()}`, 'success');
    this.close();
    this.onStateChange();
  }

  private selectCurrency(curr: CurrencyCode): void {
    setCurrency(curr);
    toast.show(`Devise internationale : ${curr}`, 'success');
    this.close();
    this.onStateChange();
  }

  private renderContent(filter: string = ''): void {
    const dialog = this.overlay.querySelector('.modal-dialog');
    if (!dialog) return;

    const filtered = this.items.filter(item =>
      item.label.toLowerCase().includes(filter.toLowerCase()) ||
      item.category.toLowerCase().includes(filter.toLowerCase())
    );

    const translations = t();

    dialog.innerHTML = `
      <div style="display:flex; align-items:center; gap:0.75rem; border-bottom:1px solid var(--border-subtle); padding-bottom:0.75rem; margin-bottom:1rem;">
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <circle cx="11" cy="11" r="8"></circle>
          <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
        </svg>
        <input type="text" placeholder="${translations.commandPalettePlaceholder}" style="width:100%; background:transparent; border:none; color:var(--text-primary); font-size:1.1rem; outline:none;" value="${filter}">
        <span style="font-size:0.75rem; background:var(--bg-muted); padding:0.25rem 0.5rem; border-radius:var(--radius-sm); color:var(--text-tertiary);">ESC</span>
      </div>

      <div class="command-list" style="max-height:320px; overflow-y:auto; display:flex; flex-direction:column; gap:0.25rem;">
        ${filtered.length === 0 ? `<div style="padding:1rem; text-align:center; color:var(--text-tertiary);">Aucune commande trouvée</div>` : ''}
        ${filtered.map((item, idx) => `
          <button type="button" class="command-item ${idx === this.selectedIndex ? 'selected' : ''}" data-index="${idx}" style="
            display:flex; align-items:center; justify-content:space-between; width:100%; padding:0.75rem 1rem; border-radius:var(--radius-md); border:none; background:${idx === this.selectedIndex ? 'var(--color-primary-light)' : 'transparent'}; color:${idx === this.selectedIndex ? 'var(--color-primary)' : 'var(--text-primary)'}; font-size:0.95rem; cursor:pointer; text-align:left;
          ">
            <span>${item.label}</span>
            <span style="font-size:0.75rem; opacity:0.6;">${item.category}</span>
          </button>
        `).join('')}
      </div>

      <div style="margin-top:1rem; pt-0.5rem; border-top:1px solid var(--border-subtle); font-size:0.75rem; color:var(--text-tertiary); display:flex; justify-content:space-between;">
        <span>↑↓ Naviguer • Enter Sélectionner</span>
        <span>${translations.commandPaletteHint}</span>
      </div>
    `;

    // Add click listeners to items
    const buttons = dialog.querySelectorAll<HTMLButtonElement>('.command-item');
    buttons.forEach((btn, i) => {
      btn.addEventListener('click', () => {
        filtered[i].action();
      });
    });

    // Handle input filtering
    const input = dialog.querySelector<HTMLInputElement>('input');
    if (input) {
      input.addEventListener('input', (e) => {
        const val = (e.target as HTMLInputElement).value;
        this.selectedIndex = 0;
        this.renderContent(val);
        const newInput = this.overlay.querySelector<HTMLInputElement>('input');
        if (newInput) {
          newInput.value = val;
          newInput.focus();
        }
      });
    }
  }

  private handleKeyDown = (e: KeyboardEvent): void => {
    if (e.key === 'Escape') {
      this.close();
      return;
    }

    const filtered = this.items;
    if (e.key === 'ArrowDown') {
      e.preventDefault();
      this.selectedIndex = (this.selectedIndex + 1) % filtered.length;
      this.renderContent();
    } else if (e.key === 'ArrowUp') {
      e.preventDefault();
      this.selectedIndex = (this.selectedIndex - 1 + filtered.length) % filtered.length;
      this.renderContent();
    } else if (e.key === 'Enter') {
      e.preventDefault();
      if (filtered[this.selectedIndex]) {
        filtered[this.selectedIndex].action();
      }
    }
  };
}
