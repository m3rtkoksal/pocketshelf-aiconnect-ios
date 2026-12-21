import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRequest, nativeBridge, postToNative } from '../src/bridge.js';

test('createRequest fills the typed bridge payload', () => {
  const request = createRequest('callTool', {
    id: 'req-1',
    name: 'list_items',
    arguments: { unreadOnly: true },
  });
  assert.deepEqual(request, {
    id: 'req-1',
    type: 'callTool',
    name: 'list_items',
    arguments: { unreadOnly: true },
    message: undefined,
  });
});

test('nativeBridge is null outside WKWebView', () => {
  assert.equal(nativeBridge(), null);
});

test('postToNative reads the reply handler result', async () => {
  globalThis.webkit = {
    messageHandlers: {
      pocketShelf: {
        async postMessage(request) {
          return { id: request.id, ok: true, result: [{ name: 'list_items' }] };
        },
      },
    },
  };
  const result = await postToNative(createRequest('listTools', { id: 'req-2' }));
  assert.equal(result[0].name, 'list_items');
  delete globalThis.webkit;
});

test('postToNative surfaces a native error reply', async () => {
  globalThis.webkit = {
    messageHandlers: {
      pocketShelf: {
        async postMessage(request) {
          return { id: request.id, ok: false, error: 'Unknown tool refund_order.' };
        },
      },
    },
  };
  await assert.rejects(() => postToNative(createRequest('callTool', { name: 'refund_order' })), /Unknown tool/);
  delete globalThis.webkit;
});
