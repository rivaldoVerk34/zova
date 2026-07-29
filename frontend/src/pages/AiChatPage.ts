import { createButton } from '../components/Button';
import { createInput } from '../components/Input';
import { aiAssistantService } from '../services/aiAssistantService';

export function renderAiChatPage(): HTMLElement {
  const container = document.createElement('div');
  container.className = 'card';
  container.style.display = 'flex';
  container.style.flexDirection = 'column';
  container.style.height = '600px';
  container.style.padding = '1.5rem';

  container.innerHTML = `
    <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:1rem; border-bottom:1px solid var(--border-subtle); padding-bottom:0.75rem;">
      <div style="display:flex; align-items:center; gap:0.75rem;">
        <div style="width:40px; height:40px; border-radius:50%; background:linear-gradient(135deg, var(--color-primary), var(--color-accent)); display:flex; align-items:center; justify-content:center; color:#fff; font-weight:700;">AI</div>
        <div>
          <h2 style="font-size:var(--font-size-lg);">Assistant Intelligent ZOVA AI</h2>
          <div style="font-size:0.75rem; color:var(--color-success); display:flex; align-items:center; gap:0.25rem;">
            <span class="badge-pulse-dot" style="width:6px; height:6px;"></span> En ligne 24/7
          </div>
        </div>
      </div>
    </div>

    <!-- Message History Area -->
    <div id="ai-chat-history" style="flex:1; overflow-y:auto; display:flex; flex-direction:column; gap:1rem; padding:0.5rem; margin-bottom:1rem;"></div>

    <!-- Quick Prompts Pills -->
    <div style="display:flex; gap:0.5rem; overflow-x:auto; margin-bottom:1rem; padding-bottom:0.25rem;" id="quick-prompts"></div>

    <!-- Input Bar -->
    <div style="display:flex; gap:0.75rem; align-items:center;" id="ai-input-bar"></div>
  `;

  const historyEl = container.querySelector('#ai-chat-history') as HTMLElement;
  const promptsEl = container.querySelector('#quick-prompts') as HTMLElement;
  const inputBarEl = container.querySelector('#ai-input-bar') as HTMLElement;

  const renderMessages = () => {
    if (!historyEl) return;
    historyEl.innerHTML = '';
    const msgs = aiAssistantService.getMessages();

    msgs.forEach((m) => {
      const bubble = document.createElement('div');
      const isUser = m.sender === 'user';

      bubble.style.maxWidth = '75%';
      bubble.style.alignSelf = isUser ? 'flex-end' : 'flex-start';
      bubble.style.padding = '0.75rem 1rem';
      bubble.style.borderRadius = 'var(--radius-lg)';
      bubble.style.fontSize = '0.9rem';
      bubble.style.lineHeight = '1.5';

      if (isUser) {
        bubble.style.backgroundColor = 'var(--color-primary)';
        bubble.style.color = '#fff';
      } else {
        bubble.style.backgroundColor = 'var(--bg-muted)';
        bubble.style.color = 'var(--text-primary)';
        bubble.style.border = '1px solid var(--border-subtle)';
      }

      bubble.innerHTML = m.text.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>');
      historyEl.appendChild(bubble);
    });

    historyEl.scrollTop = historyEl.scrollHeight;
  };

  renderMessages();

  // Quick prompt pills
  const prompts = [
    '💰 Combien ai-je sur mon portefeuille ?',
    '🌳 Comment faire un don pour la reforestation ?',
    '🛍 Quels sont les produits populaires ?'
  ];

  prompts.forEach((p) => {
    const pill = createButton({
      label: p,
      variant: 'outline',
      size: 'sm',
      onClick: async () => {
        await aiAssistantService.sendMessage(p);
        renderMessages();
      }
    });
    promptsEl.appendChild(pill);
  });

  let userText = '';
  const textInput = createInput({
    id: 'ai-user-text',
    label: '',
    placeholder: 'Posez votre question à l\'assistant AI...',
    onChange: (val) => userText = val
  });
  textInput.style.flex = '1';
  inputBarEl.appendChild(textInput);

  const sendBtn = createButton({
    label: 'Envoyer',
    variant: 'primary',
    size: 'md',
    onClick: async () => {
      if (!userText.trim()) return;
      const current = userText;
      userText = '';
      const inputEl = container.querySelector<HTMLInputElement>('#ai-user-text');
      if (inputEl) inputEl.value = '';

      await aiAssistantService.sendMessage(current);
      renderMessages();
    }
  });
  inputBarEl.appendChild(sendBtn);

  return container;
}
