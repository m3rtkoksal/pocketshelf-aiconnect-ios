import { createRequest, nativeBridge, postToNative } from './bridge.js';
import { safariLink, walletAppLink, walletInstallUrl } from './handoff.js';
import { createMemoryShelfTools, createNativeShelfTools } from './tools.js';

const memoryStore = {
  items: [
    {
      id: 'preview-piranesi',
      title: 'Piranesi, reread notes',
      kind: 'note',
      source: 'Reading journal',
      summary: 'Preview shelf used when the page is opened outside the iOS app.',
      body: 'The native app replaces this store through the WKScriptMessageHandler bridge.',
      url: null,
      tags: ['reading'],
      isRead: false,
      highlights: [],
      savedAt: new Date().toISOString(),
    },
  ],
};

function bindHandoffLinks() {
  const pageUrl = window.location.href.split('#')[0];
  const safari = document.querySelector('#handoff-safari');
  const app = document.querySelector('#handoff-app');
  const wallet = document.querySelector('#handoff-wallet');
  const safariHref = safariLink(pageUrl);
  if (safari && safariHref) {
    safari.setAttribute('href', safariHref);
  }
  if (app) {
    app.setAttribute('href', walletAppLink(pageUrl));
  }
  if (wallet) {
    wallet.setAttribute('href', walletInstallUrl());
  }
}

async function attachTools() {
  const chat = document.querySelector('aiconnect-chat');
  if (!chat) {
    return;
  }
  if (nativeBridge()) {
    chat.tools = createNativeShelfTools(postToNative, createRequest);
    await postToNative(createRequest('ready'));
  } else {
    chat.tools = createMemoryShelfTools(memoryStore);
  }
}

bindHandoffLinks();
attachTools().catch((error) => {
  const status = document.querySelector('#bridge-status');
  if (status) {
    status.textContent = error instanceof Error ? error.message : String(error);
  }
});
