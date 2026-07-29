import { Modal } from './Modal';
import { createInput } from './Input';
import { createButton } from './Button';
import { authService } from '../services/authService';
import { toast } from './Toast';

export function openAuthModal(mode: 'login' | 'register' = 'login', onSuccess?: () => void): void {
  let activeTab = mode;

  const container = document.createElement('div');
  container.style.display = 'flex';
  container.style.flexDirection = 'column';
  container.style.gap = '1rem';

  const renderForm = (modalInstance: Modal) => {
    container.innerHTML = '';

    // Switcher bar
    const tabNav = document.createElement('div');
    tabNav.style.display = 'flex';
    tabNav.style.gap = '0.5rem';
    tabNav.style.marginBottom = '0.5rem';
    tabNav.style.backgroundColor = 'var(--bg-muted)';
    tabNav.style.padding = '0.25rem';
    tabNav.style.borderRadius = 'var(--radius-md)';

    const loginTabBtn = createButton({
      label: 'Connexion',
      variant: activeTab === 'login' ? 'primary' : 'ghost',
      size: 'sm',
      onClick: () => {
        activeTab = 'login';
        renderForm(modalInstance);
      }
    });
    loginTabBtn.style.flex = '1';

    const registerTabBtn = createButton({
      label: 'Inscription',
      variant: activeTab === 'register' ? 'primary' : 'ghost',
      size: 'sm',
      onClick: () => {
        activeTab = 'register';
        renderForm(modalInstance);
      }
    });
    registerTabBtn.style.flex = '1';

    tabNav.appendChild(loginTabBtn);
    tabNav.appendChild(registerTabBtn);
    container.appendChild(tabNav);

    let fullName = '';
    let email = '';
    let password = '';

    if (activeTab === 'register') {
      const nameInput = createInput({
        id: 'reg-name',
        label: 'Nom Complet',
        placeholder: 'Ex: Marie Curie',
        isRequired: true,
        onChange: (v) => fullName = v
      });
      container.appendChild(nameInput);
    }

    const emailInput = createInput({
      id: 'auth-email',
      label: 'Adresse Email',
      type: 'email',
      placeholder: 'nom@exemple.com',
      isRequired: true,
      onChange: (v) => email = v
    });
    container.appendChild(emailInput);

    const passInput = createInput({
      id: 'auth-password',
      label: 'Mot de passe',
      type: 'password',
      placeholder: '••••••••',
      isRequired: true,
      onChange: (v) => password = v
    });
    container.appendChild(passInput);

    const errorBox = document.createElement('div');
    errorBox.style.color = 'var(--color-error)';
    errorBox.style.fontSize = '0.85rem';
    errorBox.style.display = 'none';
    container.appendChild(errorBox);

    const submitBtn = createButton({
      label: activeTab === 'login' ? 'Se Connecter' : 'Créer un Compte (+150€ Offerts)',
      variant: 'primary',
      size: 'lg',
      onClick: async () => {
        submitBtn.disabled = true;
        errorBox.style.display = 'none';

        let res;
        if (activeTab === 'login') {
          res = await authService.login(email, password);
        } else {
          res = await authService.register(fullName, email, password);
        }

        if (res.success) {
          toast.show(activeTab === 'login' ? 'Connexion réussie !' : 'Compte créé avec 150€ de bonus !', 'success');
          modalInstance.close();
          onSuccess?.();
        } else {
          errorBox.textContent = res.error || 'Erreur d\'authentification';
          errorBox.style.display = 'block';
          submitBtn.disabled = false;
        }
      }
    });
    submitBtn.style.width = '100%';
    submitBtn.style.marginTop = '0.5rem';
    container.appendChild(submitBtn);
  };

  const modal = new Modal({
    title: mode === 'login' ? 'Espace Sécurisé Connexion' : 'Création de Compte Global',
    content: container
  });

  renderForm(modal);
  modal.open();
}
