import { messageService } from '../services/messageService';
import { createButton } from '../components/Button';
import { createInput } from '../components/Input';
import { walletService } from '../services/walletService';
import { toast } from '../components/Toast';
import { formatPrice } from '../utils/i18n';
import { Modal } from '../components/Modal';

export function renderMessagesPage(): HTMLElement {
  const container = document.createElement('div');
  container.className = 'card';
  container.style.padding = '0';
  container.style.overflow = 'hidden';
  container.style.display = 'grid';
  container.style.gridTemplateColumns = '300px 1fr';
  container.style.minHeight = '620px';

  let activeConvId = 'conv-1';

  // Left Sidebar: Conversations
  const sidebar = document.createElement('div');
  sidebar.style.borderRight = '1px solid var(--border-subtle)';
  sidebar.style.backgroundColor = 'var(--bg-surface)';
  sidebar.style.display = 'flex';
  sidebar.style.flexDirection = 'column';

  sidebar.innerHTML = `
    <div style="padding:1rem; border-bottom:1px solid var(--border-subtle); display:flex; align-items:center; justify-content:space-between;">
      <h3 style="font-size:var(--font-size-md); font-weight:700;">💬 Messages & DMs</h3>
      <span class="badge badge-info" style="font-size:0.75rem;">En ligne</span>
    </div>
    <div id="conv-list" style="flex:1; overflow-y:auto; display:flex; flex-direction:column;"></div>
  `;

  // Right Chat Window
  const chatWindow = document.createElement('div');
  chatWindow.style.display = 'flex';
  chatWindow.style.flexDirection = 'column';
  chatWindow.style.backgroundColor = 'var(--bg-app)';

  const renderChat = () => {
    chatWindow.innerHTML = '';
    const convs = messageService.getConversations();
    const activeConv = convs.find(c => c.id === activeConvId) || convs[0];
    const messages = messageService.getMessages(activeConvId);

    // Chat Header Bar
    const chatHeader = document.createElement('div');
    chatHeader.style.padding = '0.85rem 1.25rem';
    chatHeader.style.borderBottom = '1px solid var(--border-subtle)';
    chatHeader.style.backgroundColor = 'var(--bg-surface)';
    chatHeader.style.display = 'flex';
    chatHeader.style.alignItems = 'center';
    chatHeader.style.justifyContent = 'space-between';

    chatHeader.innerHTML = `
      <div style="display:flex; align-items:center; gap:0.75rem;">
        <div style="position:relative;">
          <img src="${activeConv.participantAvatar}" style="width:40px; height:40px; border-radius:50%; object-fit:cover;">
          ${activeConv.isOnline ? `<span style="position:absolute; bottom:0; right:0; width:10px; height:10px; background:var(--color-success); border:2px solid var(--bg-surface); border-radius:50%;"></span>` : ''}
        </div>
        <div>
          <div style="font-weight:700; font-size:0.95rem;">${activeConv.participantName}</div>
          <div style="font-size:0.75rem; color:${activeConv.isOnline ? 'var(--color-success)' : 'var(--text-tertiary)'};">
            ${activeConv.isOnline ? 'En ligne actuellement' : 'Hors ligne'}
          </div>
        </div>
      </div>
      <div id="chat-header-actions" style="display:flex; gap:0.5rem;"></div>
    `;

    // Header Actions (Tip Button)
    const headerActions = chatHeader.querySelector('#chat-header-actions');
    if (headerActions) {
      const tipBtn = createButton({
        label: 'Envoyer Pourboire (€)',
        variant: 'success',
        size: 'sm',
        iconLeft: '💸',
        onClick: () => {
          let tipVal = 10;
          const modalContent = document.createElement('div');
          const input = createInput({
            id: 'tip-in-chat',
            label: `Envoyer un pourboire direct à ${activeConv.participantName}`,
            type: 'number',
            value: '10',
            onChange: (v) => tipVal = parseFloat(v) || 0
          });
          modalContent.appendChild(input);

          new Modal({
            title: 'Micro-Transaction Direct Chat',
            content: modalContent,
            confirmLabel: 'Envoyer Fonds',
            cancelLabel: 'Annuler',
            onConfirm: () => {
              const ok = walletService.deduct(tipVal, `Pourboire envoyé à ${activeConv.participantName}`, 'gift', activeConv.participantName);
              if (ok) {
                messageService.sendMessage(activeConvId, `💸 A envoyé un pourboire de ${formatPrice(tipVal)} !`, tipVal);
                toast.show(`Pourboire de ${tipVal}€ envoyé avec succès !`, 'success');
                renderChat();
              } else {
                toast.show('Solde insuffisant dans votre portefeuille.', 'error');
              }
            }
          }).open();
        }
      });
      headerActions.appendChild(tipBtn);
    }

    chatWindow.appendChild(chatHeader);

    // Message Feed Area
    const msgFeed = document.createElement('div');
    msgFeed.style.flex = '1';
    msgFeed.style.overflowY = 'auto';
    msgFeed.style.padding = '1.25rem';
    msgFeed.style.display = 'flex';
    msgFeed.style.flexDirection = 'column';
    msgFeed.style.gap = '1rem';

    messages.forEach((m) => {
      const bubble = document.createElement('div');
      bubble.style.maxWidth = '70%';
      bubble.style.alignSelf = m.isMe ? 'flex-end' : 'flex-start';
      bubble.style.display = 'flex';
      bubble.style.flexDirection = 'column';
      bubble.style.gap = '0.4rem';

      const contentBox = document.createElement('div');
      contentBox.style.padding = '0.75rem 1rem';
      contentBox.style.borderRadius = 'var(--radius-lg)';
      contentBox.style.fontSize = '0.9rem';
      contentBox.style.lineHeight = '1.4';

      if (m.isMe) {
        contentBox.style.backgroundColor = 'var(--color-primary)';
        contentBox.style.color = '#fff';
      } else {
        contentBox.style.backgroundColor = 'var(--bg-surface)';
        contentBox.style.color = 'var(--text-primary)';
        contentBox.style.border = '1px solid var(--border-subtle)';
      }

      contentBox.innerHTML = `<div>${m.text}</div>`;

      // If attached product
      if (m.productAttachment) {
        contentBox.innerHTML += `
          <div style="margin-top:0.5rem; background:rgba(0,0,0,0.15); padding:0.5rem; border-radius:var(--radius-md); display:flex; align-items:center; gap:0.5rem;">
            <img src="${m.productAttachment.imageUrl}" style="width:40px; height:40px; border-radius:var(--radius-sm); object-fit:cover;">
            <div>
              <div style="font-weight:700; font-size:0.8rem;">${m.productAttachment.title}</div>
              <div style="font-size:0.75rem; color:#4ade80;">${formatPrice(m.productAttachment.price)}</div>
            </div>
          </div>
        `;
      }

      const timeLabel = document.createElement('div');
      timeLabel.style.fontSize = '0.7rem';
      timeLabel.style.color = 'var(--text-tertiary)';
      timeLabel.style.alignSelf = m.isMe ? 'flex-end' : 'flex-start';
      timeLabel.textContent = new Date(m.timestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });

      bubble.appendChild(contentBox);
      bubble.appendChild(timeLabel);
      msgFeed.appendChild(bubble);
    });

    chatWindow.appendChild(msgFeed);

    // Input Bar
    const inputBar = document.createElement('div');
    inputBar.style.padding = '1rem';
    inputBar.style.backgroundColor = 'var(--bg-surface)';
    inputBar.style.borderTop = '1px solid var(--border-subtle)';
    inputBar.style.display = 'flex';
    inputBar.style.gap = '0.75rem';
    inputBar.style.alignItems = 'center';

    let typedMsg = '';
    const textInput = createInput({
      id: 'chat-msg-input',
      label: '',
      placeholder: 'Écrire un message en direct...',
      onChange: (v) => typedMsg = v
    });
    textInput.style.flex = '1';

    const sendBtn = createButton({
      label: 'Envoyer',
      variant: 'primary',
      size: 'md',
      onClick: () => {
        if (!typedMsg.trim()) return;
        messageService.sendMessage(activeConvId, typedMsg);
        typedMsg = '';
        renderChat();
        renderSidebar();
      }
    });

    inputBar.appendChild(textInput);
    inputBar.appendChild(sendBtn);
    chatWindow.appendChild(inputBar);
  };

  const renderSidebar = () => {
    const convList = sidebar.querySelector('#conv-list');
    if (!convList) return;
    convList.innerHTML = '';
    const convs = messageService.getConversations();

    convs.forEach((c) => {
      const item = document.createElement('button');
      item.type = 'button';
      item.style.display = 'flex';
      item.style.alignItems = 'center';
      item.style.gap = '0.75rem';
      item.style.padding = '0.85rem 1rem';
      item.style.border = 'none';
      item.style.borderBottom = '1px solid var(--border-subtle)';
      item.style.backgroundColor = c.id === activeConvId ? 'var(--color-primary-light)' : 'transparent';
      item.style.cursor = 'pointer';
      item.style.textAlign = 'left';
      item.style.width = '100%';

      item.innerHTML = `
        <div style="position:relative;">
          <img src="${c.participantAvatar}" style="width:42px; height:42px; border-radius:50%; object-fit:cover;">
          ${c.isOnline ? `<span style="position:absolute; bottom:0; right:0; width:10px; height:10px; background:var(--color-success); border:2px solid var(--bg-surface); border-radius:50%;"></span>` : ''}
        </div>
        <div style="flex:1; overflow:hidden;">
          <div style="display:flex; justify-content:space-between; align-items:center;">
            <span style="font-weight:700; font-size:0.85rem; color:var(--text-primary); text-overflow:ellipsis; overflow:hidden; white-space:nowrap;">${c.participantName}</span>
          </div>
          <div style="font-size:0.75rem; color:var(--text-secondary); text-overflow:ellipsis; overflow:hidden; white-space:nowrap;">
            ${c.lastMessage}
          </div>
        </div>
      `;

      item.addEventListener('click', () => {
        activeConvId = c.id;
        renderSidebar();
        renderChat();
      });

      convList.appendChild(item);
    });
  };

  renderSidebar();
  renderChat();

  container.appendChild(sidebar);
  container.appendChild(chatWindow);

  return container;
}
