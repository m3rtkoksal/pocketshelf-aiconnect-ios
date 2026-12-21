import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRequest } from '../src/bridge.js';
import {
  TOOL_DEFINITIONS,
  createMemoryShelfTools,
  createNativeShelfTools,
  dispatchMemoryTool,
} from '../src/tools.js';

function sampleStore() {
  return {
    items: [
      {
        id: 'a1',
        title: 'Why in-app browsers drop custom schemes',
        kind: 'article',
        source: 'WebKit notes',
        summary: 'WKWebView handoff',
        body: 'x-safari-https://',
        url: 'https://tensorpass.app/docs',
        tags: ['ios', 'aiconnect'],
        isRead: false,
        highlights: [],
        savedAt: '2026-12-01T00:00:00.000Z',
      },
    ],
  };
}

test('tool definitions use the AI Connect ToolSource shape', () => {
  assert.equal(TOOL_DEFINITIONS.length, 6);
  for (const tool of TOOL_DEFINITIONS) {
    assert.equal(typeof tool.name, 'string');
    assert.equal(typeof tool.description, 'string');
    assert.equal(tool.inputSchema.type, 'object');
  }
});

test('memory tools list, search, add, toggle, and highlight', async () => {
  const store = sampleStore();
  const tools = createMemoryShelfTools(store);
  const listed = JSON.parse(await tools.callTool('list_items', { unreadOnly: true }));
  assert.equal(listed.items.length, 1);

  const searched = JSON.parse(await tools.callTool('search_items', { query: 'custom schemes' }));
  assert.equal(searched.items[0].id, 'a1');

  const added = JSON.parse(await tools.callTool('add_item', { title: 'New note', tags: ['Inbox'] }));
  assert.equal(added.title, 'New note');
  assert.deepEqual(added.tags, ['inbox']);

  const updated = JSON.parse(await tools.callTool('set_read_status', { id: 'a1', isRead: true }));
  assert.equal(updated.isRead, true);

  const highlighted = JSON.parse(await tools.callTool('add_highlight', { id: 'a1', text: 'Keep the tap in place.' }));
  assert.deepEqual(highlighted.highlights, ['Keep the tap in place.']);
});

test('unknown tools throw, which AI Connect turns into a Tool error result', async () => {
  const tools = createMemoryShelfTools(sampleStore());
  await assert.rejects(() => tools.callTool('refund_order', {}), /Unknown tool refund_order/);
});

test('native tools forward listTools and callTool through the bridge request shape', async () => {
  const calls = [];
  const tools = createNativeShelfTools(async (request) => {
    calls.push(request);
    if (request.type === 'listTools') {
      return TOOL_DEFINITIONS;
    }
    return JSON.stringify({ id: request.arguments.id, isRead: true });
  }, createRequest);

  const listed = await tools.listTools();
  assert.equal(listed[0].name, 'list_items');
  const result = await tools.callTool('set_read_status', { id: 'a1', isRead: true });
  assert.equal(JSON.parse(result).isRead, true);
  assert.equal(calls[0].type, 'listTools');
  assert.equal(calls[1].type, 'callTool');
  assert.equal(calls[1].name, 'set_read_status');
});

test('dispatchMemoryTool rejects a missing title', () => {
  assert.throws(() => dispatchMemoryTool(sampleStore(), 'add_item', { title: '  ' }), /needs a title/);
});
