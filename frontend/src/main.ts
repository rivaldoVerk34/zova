import './styles/tokens.css';
import './styles/base.css';
import './styles/components.css';

import { initTheme, setTheme, getStoredTheme } from './utils/theme';
import {
  t,
  getStoredLanguage,
  setLanguage,
  getStoredCurrency,
  setCurrency,
  formatPrice,
  LanguageCode,
  CurrencyCode
} from './utils/i18n';
import { fetchProducts } from './services/mockApi';
import { ViewState } from './types';
import { createButton } from './components/Button';
import { createInput } from './components/Input';
import { createBadge } from './components/Badge';
import { createSkeletonCard } from './components/Skeleton';
import { createEmptyState } from './components/EmptyState';
import { createErrorState } from './components/ErrorState';
import { Modal } from './components/Modal';
import { toast } from './components/Toast';
import { CommandPalette } from './components/CommandPalette';
import { authService } from './services/authService';
import { openAuthModal } from './components/AuthModal';

import { tontineService } from './services/tontineService';
import { visualSearchService } from './services/visualSearchService';

// Pages
import { renderHomeHero } from './pages/HomeHero';
import { renderLivePage } from './pages/LivePage';
import { renderAuctionsPage } from './pages/AuctionsPage';
import { renderMessagesPage } from './pages/MessagesPage';
import { renderAiChatPage } from './pages/AiChatPage';
import { renderDonationsPage } from './pages/DonationsPage';
import { renderWalletPage } from './pages/WalletPage';

type NavTab = 'home' | 'feed' | 'live' | 'auctions' | 'messages' | 'aichat' | 'dons' | 'wallet' | 'architecture' | 'components';

class App {
  private currentTab: NavTab = 'home';
  private currentViewState: ViewState = 'success';
  private searchQuery: string = '';
  private appRoot: HTMLElement;
  private commandPalette: CommandPalette;

  constructor() {
    this.appRoot = document.getElementById('app') || document.body;
    initTheme();
    setLanguage(getStoredLanguage());

    (window as any).navigateToTab = (tab: NavTab) => {
      this.currentTab = tab;
      this.render();
    };

    authService.subscribe(() => this.render());
    this.commandPalette = new CommandPalette(() => this.render());
    this.render();
  }

  private render(): void {
    this.appRoot.innerHTML = '';

    const container = document.createElement('div');
    container.className = 'app-container';

    // Header Bar with Auth status
    container.appendChild(this.createHeader());

    // Internationalization Bar
    container.appendChild(this.createI18nBar());

    // Navigation Tabs
    container.appendChild(this.createTabs());

    // Tab Content Area
    const contentArea = document.createElement('main');
    contentArea.id = 'main-content';

    switch (this.currentTab) {
      case 'home':
        contentArea.appendChild(renderHomeHero((tab) => {
          this.currentTab = tab as NavTab;
          this.render();
        }));
        break;
      case 'feed':
        contentArea.appendChild(this.renderFeedTab());
        break;
      case 'live':
        contentArea.appendChild(renderLivePage());
        break;
      case 'auctions':
        contentArea.appendChild(renderAuctionsPage());
        break;
      case 'messages':
        contentArea.appendChild(renderMessagesPage());
        break;
      case 'aichat':
        contentArea.appendChild(renderAiChatPage());
        break;
      case 'dons':
        contentArea.appendChild(renderDonationsPage());
        break;
      case 'wallet':
        contentArea.appendChild(renderWalletPage());
        break;
      case 'architecture':
        contentArea.appendChild(this.renderArchitectureTab());
        break;
      case 'components':
        contentArea.appendChild(this.renderComponentPlaygroundTab());
        break;
    }

    container.appendChild(contentArea);
    this.appRoot.appendChild(container);
  }

  private createHeader(): HTMLElement {
    const translations = t();
    const header = document.createElement('header');
    header.className = 'header-bar';

    const brand = document.createElement('div');
    brand.className = 'brand-title';
    brand.style.cursor = 'pointer';
    brand.addEventListener('click', () => {
      this.currentTab = 'home';
      this.render();
    });

    brand.innerHTML = `
      <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
        <polygon points="12 2 2 7 12 12 22 7 12 2"></polygon>
        <polyline points="2 17 12 22 22 17"></polyline>
        <polyline points="2 12 12 17 22 12"></polyline>
      </svg>
      <div>
        <div style="line-height:1.1;">${translations.appName}</div>
        <div style="font-size:0.7rem; color:var(--text-tertiary); font-weight:400;">${translations.tagline}</div>
      </div>
    `;

    const controls = document.createElement('div');
    controls.style.display = 'flex';
    controls.style.alignItems = 'center';
    controls.style.gap = '0.75rem';

    // Cmd + K Command Palette Trigger Button
    const cmdBtn = createButton({
      label: 'Ctrl + K',
      variant: 'secondary',
      size: 'sm',
      iconLeft: '🔍',
      onClick: () => this.commandPalette.open()
    });

    // Theme Switcher Button
    const themeBtn = createButton({
      label: `${translations.themeToggle}: ${getStoredTheme().toUpperCase()}`,
      variant: 'outline',
      size: 'sm',
      onClick: () => {
        const nextTheme = getStoredTheme() === 'dark' ? 'light' : 'dark';
        setTheme(nextTheme);
        toast.show(`Thème : ${nextTheme.toUpperCase()}`, 'info');
        this.render();
      }
    });

    controls.appendChild(cmdBtn);
    controls.appendChild(themeBtn);

    // Auth Buttons / User Avatar Menu
    const authState = authService.getState();
    if (authState.isAuthenticated && authState.user) {
      const userBox = document.createElement('div');
      userBox.style.display = 'flex';
      userBox.style.alignItems = 'center';
      userBox.style.gap = '0.5rem';

      const avatar = document.createElement('img');
      avatar.src = authState.user.avatarUrl;
      avatar.alt = authState.user.fullName;
      avatar.style.width = '36px';
      avatar.style.height = '36px';
      avatar.style.borderRadius = '50%';
      avatar.style.objectFit = 'cover';
      avatar.style.border = '2px solid var(--color-primary)';

      const balanceBadge = document.createElement('span');
      balanceBadge.className = 'badge badge-success';
      balanceBadge.textContent = formatPrice(authState.user.walletBalance);
      balanceBadge.style.cursor = 'pointer';
      balanceBadge.addEventListener('click', () => {
        this.currentTab = 'wallet';
        this.render();
      });

      const logoutBtn = createButton({
        label: 'Déconnexion',
        variant: 'ghost',
        size: 'sm',
        onClick: () => {
          authService.logout();
          toast.show('Déconnecté avec succès.', 'info');
        }
      });

      userBox.appendChild(avatar);
      userBox.appendChild(balanceBadge);
      userBox.appendChild(logoutBtn);
      controls.appendChild(userBox);
    } else {
      const loginBtn = createButton({
        label: 'Connexion',
        variant: 'secondary',
        size: 'sm',
        onClick: () => openAuthModal('login', () => this.render())
      });
      const registerBtn = createButton({
        label: 'Inscription (+150€)',
        variant: 'primary',
        size: 'sm',
        onClick: () => openAuthModal('register', () => this.render())
      });
      controls.appendChild(loginBtn);
      controls.appendChild(registerBtn);
    }

    header.appendChild(brand);
    header.appendChild(controls);

    return header;
  }

  private createI18nBar(): HTMLElement {
    const translations = t();
    const bar = document.createElement('div');
    bar.style.display = 'flex';
    bar.style.alignItems = 'center';
    bar.style.justifyContent = 'space-between';
    bar.style.flexWrap = 'wrap';
    bar.style.gap = '1rem';
    bar.style.padding = '0.75rem 1.25rem';
    bar.style.backgroundColor = 'var(--glass-bg)';
    bar.style.backdropFilter = 'var(--glass-blur)';
    bar.style.border = '1px solid var(--glass-border)';
    bar.style.borderRadius = 'var(--radius-md)';
    bar.style.marginBottom = '1.5rem';

    // Language Select
    const langGroup = document.createElement('div');
    langGroup.style.display = 'flex';
    langGroup.style.alignItems = 'center';
    langGroup.style.gap = '0.5rem';
    langGroup.innerHTML = `<span style="font-size:0.85rem; font-weight:600; color:var(--text-secondary);">🌐 ${translations.langSelect} :</span>`;

    const langs: Array<{ code: LanguageCode; label: string }> = [
      { code: 'fr', label: 'Français' },
      { code: 'en', label: 'English' },
      { code: 'es', label: 'Español' },
      { code: 'ar', label: 'العربية (RTL)' },
      { code: 'fon', label: 'Fon (🇧🇯)' },
      { code: 'yoruba', label: 'Yorùbá (🇳🇬)' },
      { code: 'wolof', label: 'Wolof (🇸🇳)' },
      { code: 'swahili', label: 'Swahili (🇰🇪)' },
      { code: 'lingala', label: 'Lingála (🇨🇩)' }
    ];

    langs.forEach((l) => {
      const btn = createButton({
        label: l.label,
        variant: getStoredLanguage() === l.code ? 'primary' : 'ghost',
        size: 'sm',
        onClick: () => {
          setLanguage(l.code);
          toast.show(`Langue : ${l.label}`, 'success');
          this.render();
        }
      });
      langGroup.appendChild(btn);
    });

    // Currency Select
    const currGroup = document.createElement('div');
    currGroup.style.display = 'flex';
    currGroup.style.alignItems = 'center';
    currGroup.style.gap = '0.5rem';
    currGroup.innerHTML = `<span style="font-size:0.85rem; font-weight:600; color:var(--text-secondary);">💱 ${translations.currencySelect} :</span>`;

    const currs: CurrencyCode[] = ['EUR', 'USD', 'XOF', 'NGN', 'KES', 'GBP', 'AED'];
    currs.forEach((c) => {
      const btn = createButton({
        label: c,
        variant: getStoredCurrency() === c ? 'primary' : 'ghost',
        size: 'sm',
        onClick: () => {
          setCurrency(c);
          toast.show(`Devise : ${c}`, 'success');
          this.render();
        }
      });
      currGroup.appendChild(btn);
    });

    bar.appendChild(langGroup);
    bar.appendChild(currGroup);
    return bar;
  }

  private createTabs(): HTMLElement {
    const nav = document.createElement('nav');
    nav.className = 'tab-group';
    nav.setAttribute('aria-label', 'Navigation principale');

    const tabs: Array<{ id: NavTab; label: string }> = [
      { id: 'home', label: '🏠 Accueil' },
      { id: 'feed', label: '🛍 Feed & Reels' },
      { id: 'live', label: '🔴 Live Stream' },
      { id: 'auctions', label: '🔨 Enchères Live' },
      { id: 'messages', label: '💬 Messagerie' },
      { id: 'aichat', label: '🤖 Assistant AI' },
      { id: 'dons', label: '💚 Dons & Causes' },
      { id: 'wallet', label: '💳 Portefeuille' },
      { id: 'architecture', label: '🏗 Infra 10M+' },
      { id: 'components', label: '🧩 UI System' }
    ];

    tabs.forEach((tab) => {
      const btn = document.createElement('button');
      btn.className = `tab-btn ${this.currentTab === tab.id ? 'active' : ''}`;
      btn.textContent = tab.label;
      btn.setAttribute('role', 'tab');
      btn.setAttribute('aria-selected', this.currentTab === tab.id ? 'true' : 'false');
      btn.addEventListener('click', () => {
        this.currentTab = tab.id;
        this.render();
      });
      nav.appendChild(btn);
    });

    return nav;
  }

  // --- CATALOGUE FEED & UI STATES ---
  private renderFeedTab(): HTMLElement {
    const translations = t();
    const section = document.createElement('section');

    const stateBar = document.createElement('div');
    stateBar.className = 'card';
    stateBar.style.marginBottom = '1.5rem';
    stateBar.style.display = 'flex';
    stateBar.style.flexWrap = 'wrap';
    stateBar.style.alignItems = 'center';
    stateBar.style.justifyContent = 'space-between';
    stateBar.style.gap = '1rem';

    const label = document.createElement('div');
    label.innerHTML = `<strong>Contrôleur d'États Produit :</strong> <span style="color:var(--text-secondary); font-size:0.875rem;">Simulez les réponses de l'API Catalogue</span>`;
    stateBar.appendChild(label);

    const btnGroup = document.createElement('div');
    btnGroup.style.display = 'flex';
    btnGroup.style.gap = '0.5rem';

    const states: Array<{ state: ViewState; label: string; variant: any }> = [
      { state: 'success', label: translations.stateSuccess, variant: 'primary' },
      { state: 'loading', label: translations.stateLoading, variant: 'secondary' },
      { state: 'empty', label: translations.stateEmpty, variant: 'outline' },
      { state: 'error', label: translations.stateError, variant: 'danger' }
    ];

    states.forEach((item) => {
      const btn = createButton({
        label: item.label,
        variant: this.currentViewState === item.state ? item.variant : 'ghost',
        size: 'sm',
        onClick: () => {
          this.currentViewState = item.state;
          this.render();
        }
      });
      btnGroup.appendChild(btn);
    });

    stateBar.appendChild(btnGroup);
    section.appendChild(stateBar);

    const searchRow = document.createElement('div');
    searchRow.style.display = 'flex';
    searchRow.style.gap = '0.75rem';
    searchRow.style.alignItems = 'flex-end';
    searchRow.style.marginBottom = '1.5rem';

    const searchWrapper = createInput({
      id: 'product-search',
      label: 'Recherche Produits',
      placeholder: translations.searchPlaceholder,
      value: this.searchQuery,
      onChange: (val) => {
        this.searchQuery = val;
        this.updateFeedGrid(gridContainer);
      }
    });
    searchWrapper.style.flex = '1';

    const vsBtn = createButton({
      label: 'Recherche Visuelle IA 📷',
      variant: 'secondary',
      size: 'md',
      onClick: async () => {
        toast.show('Analyse IA de l\'image en cours...', 'info');
        const results = await visualSearchService.analyzeImageAndSearch('sample.jpg');
        toast.show(`${results.length} produits similaires trouvés à des prix imbattables !`, 'success');
      }
    });

    searchRow.appendChild(searchWrapper);
    searchRow.appendChild(vsBtn);
    section.appendChild(searchRow);

    const gridContainer = document.createElement('div');
    gridContainer.id = 'grid-container';
    this.updateFeedGrid(gridContainer);
    section.appendChild(gridContainer);

    return section;
  }

  private async updateFeedGrid(container: HTMLElement): Promise<void> {
    const translations = t();
    container.innerHTML = '';

    if (this.currentViewState === 'loading') {
      const grid = document.createElement('div');
      grid.className = 'product-grid';
      for (let i = 0; i < 4; i++) {
        grid.appendChild(createSkeletonCard());
      }
      container.appendChild(grid);
      return;
    }

    const response = await fetchProducts(this.currentViewState, this.searchQuery);

    if (!response.success || response.error) {
      const errorState = createErrorState({
        title: translations.errorTitle,
        errorMessage: response.error?.message || 'Erreur inconnue',
        errorCode: response.error?.code,
        onRetry: () => {
          this.currentViewState = 'success';
          toast.show('Connexion au microservice rétablie !', 'info');
          this.render();
        }
      });
      container.appendChild(errorState);
      return;
    }

    const items = response.data || [];

    if (items.length === 0) {
      const emptyState = createEmptyState({
        title: translations.emptyTitle,
        description: translations.emptyDesc,
        actionLabel: 'Réinitialiser',
        onAction: () => {
          this.searchQuery = '';
          this.currentViewState = 'success';
          this.render();
        }
      });
      container.appendChild(emptyState);
      return;
    }

    const grid = document.createElement('div');
    grid.className = 'product-grid';

    items.forEach((prod) => {
      const card = document.createElement('article');
      card.className = 'card card-interactive';

      const statusMap = {
        in_stock: { label: translations.inStock, variant: 'success' },
        low_stock: { label: translations.lowStock, variant: 'warning' },
        out_of_stock: { label: translations.outOfStock, variant: 'error' }
      } as const;

      const currentStatus = statusMap[prod.status];

      card.innerHTML = `
        <div style="position:relative; width:100%; height:180px; overflow:hidden; border-radius:var(--radius-md); margin-bottom:1rem;">
          <img src="${prod.imageUrl}" alt="${prod.title}" style="width:100%; height:100%; object-fit:cover;" loading="lazy">
          <div style="position:absolute; top:8px; right:8px;">
            ${createBadge({ label: currentStatus.label, variant: currentStatus.variant, pulse: prod.status === 'low_stock' }).outerHTML}
          </div>
        </div>
        <div style="font-size:var(--font-size-xs); color:var(--text-tertiary); text-transform:uppercase; font-weight:600; margin-bottom:0.25rem; display:flex; justify-content:space-between; align-items:center;">
          <span>${prod.category}</span>
          <span style="color:var(--color-success); font-weight:700;">📹 Vérifié Vrai</span>
        </div>
        <h3 style="font-size:var(--font-size-lg); margin-bottom:0.5rem; color:var(--text-primary);">${prod.title}</h3>
        <p style="font-size:var(--font-size-sm); color:var(--text-secondary); margin-bottom:1rem; line-height:1.4; height:40px; overflow:hidden;">
          ${prod.description}
        </p>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:1rem;">
          <span style="font-size:var(--font-size-xl); font-weight:700; color:var(--color-primary);">${formatPrice(prod.price)}</span>
          <span style="font-size:var(--font-size-sm); color:var(--color-warning);">★ ${prod.rating} / 5</span>
        </div>

        <div style="margin-bottom:0.75rem; font-size:0.75rem; background:var(--bg-muted); padding:0.4rem 0.6rem; border-radius:var(--radius-sm); color:var(--color-success); display:flex; align-items:center; gap:0.4rem;">
          🔒 Escrow : Argent bloqué jusqu'à livraison confirmée
        </div>
      `;

      const buyBtn = createButton({
        label: prod.status === 'out_of_stock' ? translations.outOfStockBtn : translations.orderBtn,
        variant: prod.status === 'out_of_stock' ? 'secondary' : 'primary',
        size: 'md',
        isDisabled: prod.status === 'out_of_stock',
        onClick: () => {
          let isTontine = false;
          const modalBody = document.createElement('div');
          modalBody.innerHTML = `
            <p>Valider votre commande en ligne pour :</p>
            <strong style="color:var(--color-primary); font-size:1.1rem; display:block; margin:0.5rem 0;">${prod.title}</strong>
            <p style="color:var(--text-secondary); font-size:0.9rem; margin-bottom:1rem;">Montant total : <strong>${formatPrice(prod.price)}</strong></p>

            <div style="background:var(--bg-muted); border:1px solid var(--border-subtle); padding:0.85rem; border-radius:var(--radius-md); margin-bottom:1rem;">
              <div style="font-size:0.8rem; font-weight:700; color:var(--color-success); margin-bottom:0.25rem;">
                🔒 Protection Séquestre Escrow Active
              </div>
              <div style="font-size:0.75rem; color:var(--text-secondary);">
                Votre paiement reste bloqué en toute sécurité et ne sera transféré au vendeur qu'après scan du QR code de livraison.
              </div>
            </div>

            <div style="border-top:1px solid var(--border-subtle); pt:0.75rem; margin-top:0.75rem;">
              <div style="font-size:0.85rem; font-weight:700; margin-bottom:0.5rem;">Mode de Paiement Préféré :</div>
              <div style="display:flex; flex-direction:column; gap:0.5rem;" id="payment-choices"></div>
            </div>
          `;

          const choicesEl = modalBody.querySelector('#payment-choices');
          if (choicesEl) {
            const btnDirect = createButton({
              label: `💳 Paiement Direct (${formatPrice(prod.price)})`,
              variant: 'primary',
              size: 'sm',
              onClick: () => {
                isTontine = false;
                toast.show('Option Paiement Direct sélectionnée', 'info');
              }
            });

            const btnTontine = createButton({
              label: `👥 ${translations.tontineLabel} (${formatPrice(prod.price / 4)}/mois)`,
              variant: 'success',
              size: 'sm',
              onClick: () => {
                isTontine = true;
                const group = tontineService.joinTontine(`Tontine pour ${prod.title}`, Math.round(prod.price / 4));
                toast.show(`Rejoint le groupe ${group.name} avec succès !`, 'success');
              }
            });

            choicesEl.appendChild(btnDirect);
            choicesEl.appendChild(btnTontine);
          }

          new Modal({
            title: translations.orderBtn,
            content: modalBody,
            confirmLabel: 'Confirmer la Commande',
            cancelLabel: 'Annuler',
            onConfirm: () => {
              toast.show(isTontine ? 'Commande Tontine activée !' : translations.orderSuccessToast, 'success');
            }
          }).open();
        }
      });
      buyBtn.style.width = '100%';
      card.appendChild(buyBtn);

      grid.appendChild(card);
    });

    container.appendChild(grid);
  }

  // --- SYSTEM ARCHITECTURE ---
  private renderArchitectureTab(): HTMLElement {
    const container = document.createElement('div');
    const card = document.createElement('div');
    card.className = 'card';
    card.style.marginBottom = '2rem';

    card.innerHTML = `
      <h2 style="font-size:var(--font-size-2xl); margin-bottom:1rem;">Infrastructure Mondiale 10M+ Users & Scalabilité</h2>
      <p style="color:var(--text-secondary); margin-bottom:1.5rem; line-height:1.6;">
        Conçue pour supporter un trafic mondial massif (Europe, Amériques, Asie-Pacifique, MENA) avec <strong>99.99% de disponibilité</strong> et distribution Anycast CDN à faible latence.
      </p>

      <div style="display:grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap:1rem; margin-bottom:2rem;">
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">SLA DISPONIBILITÉ GLOBALE</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-success);">99.99 %</div>
        </div>
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">LATENCE P99 EDGE</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-info);">&lt; 45 ms</div>
        </div>
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">HIT RATIO CACHE (L2/L3)</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-primary);">94.2 %</div>
        </div>
        <div style="background:var(--bg-muted); padding:1rem; border-radius:var(--radius-md);">
          <div style="font-size:0.75rem; color:var(--text-tertiary); font-weight:600;">CAPACITÉ MAX PEAK</div>
          <div style="font-size:1.5rem; font-weight:700; color:var(--color-warning);">50k RPS</div>
        </div>
      </div>

      <h3 style="font-size:var(--font-size-lg); margin-bottom:0.75rem;">Schéma Réseau Multi-Régions</h3>
      <pre style="background:var(--bg-app); border:1px solid var(--border-subtle); padding:1.25rem; border-radius:var(--radius-md); font-family:monospace; font-size:0.85rem; color:var(--color-primary); overflow-x:auto; line-height:1.5;">
[Client Web/Mobile] ---> [Cloudflare Anycast Global CDN L2]
                                   |
                     [Kong API Gateway + WAF Edge]
                                   |
                  +----------------+----------------+
                  |                                 |
         [Microservices K8s]             [WebSocket Realtime Gateway]
         - Auth (JWT RS256)              - Redis Pub/Sub Adapter
         - User & Profile                - Multi-region Socket Engine
         - Social Feed & Media
         - Order & Payments
                  |
     +------------+------------+--------------------+
     |                         |                    |
[PostgreSQL 16 DB]     [Redis 7 Cluster L3]  [Apache Kafka Events]
(Sharded + Replicas)   (Hot Keys & Sessions)  (Async Queue Workers)
      </pre>
    `;

    container.appendChild(card);
    return container;
  }

  // --- DESIGN SYSTEM ---
  private renderComponentPlaygroundTab(): HTMLElement {
    const container = document.createElement('div');
    const card = document.createElement('div');
    card.className = 'card';

    card.innerHTML = `
      <h2 style="font-size:var(--font-size-2xl); margin-bottom:1rem;">Bibliothèque d'Ergonomie & Composants UI</h2>
      <p style="color:var(--text-secondary); margin-bottom:2rem;">
        Composants réutilisables ultra-modernes respectant les normes d'ergonomie et d'accessibilité WCAG 2.1 AAA.
      </p>
    `;

    const btnSection = document.createElement('div');
    btnSection.style.marginBottom = '2rem';
    btnSection.innerHTML = `<h3 style="font-size:var(--font-size-lg); margin-bottom:1rem;">1. Boutons (Variants & Tailles)</h3>`;

    const btnRow = document.createElement('div');
    btnRow.style.display = 'flex';
    btnRow.style.flexWrap = 'wrap';
    btnRow.style.gap = '0.75rem';

    btnRow.appendChild(createButton({ label: 'Primary Button', variant: 'primary', onClick: () => toast.show('Clic Primary !', 'info') }));
    btnRow.appendChild(createButton({ label: 'Secondary Button', variant: 'secondary', onClick: () => toast.show('Clic Secondary !', 'info') }));
    btnRow.appendChild(createButton({ label: 'Outline Button', variant: 'outline', onClick: () => toast.show('Clic Outline !', 'info') }));
    btnRow.appendChild(createButton({ label: 'Danger Button', variant: 'danger', onClick: () => toast.show('Clic Danger !', 'error') }));
    btnRow.appendChild(createButton({ label: 'Loading State', variant: 'primary', isLoading: true }));
    btnRow.appendChild(createButton({ label: 'Disabled Button', variant: 'primary', isDisabled: true }));

    btnSection.appendChild(btnRow);
    card.appendChild(btnSection);

    container.appendChild(card);
    return container;
  }
}

// Instantiate App
new App();
