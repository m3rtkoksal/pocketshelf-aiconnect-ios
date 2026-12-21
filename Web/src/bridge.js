/**
 * Talks to PocketShelf through WKScriptMessageHandlerWithReply.
 * In a desktop preview, `nativeBridge()` is null and the page uses the in-memory shelf.
 */

export function nativeBridge() {
  const handler = globalThis.webkit?.messageHandlers?.pocketShelf;
  if (!handler || typeof handler.postMessage !== 'function') {
    return null;
  }
  return handler;
}

export function createRequest(type, extras = {}) {
  return {
    id: extras.id ?? crypto.randomUUID(),
    type,
    name: extras.name,
    arguments: extras.arguments ?? {},
    message: extras.message,
  };
}

export async function postToNative(request) {
  const handler = nativeBridge();
  if (!handler) {
    throw new Error('The native PocketShelf bridge is not available.');
  }
  const reply = await handler.postMessage(request);
  if (!reply || typeof reply !== 'object') {
    throw new Error('The native bridge returned an empty reply.');
  }
  if (reply.ok !== true) {
    throw new Error(typeof reply.error === 'string' ? reply.error : 'The native bridge rejected the request.');
  }
  return reply.result;
}
