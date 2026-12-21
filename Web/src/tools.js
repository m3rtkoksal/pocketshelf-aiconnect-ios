/**
 * AI Connect ToolSource for a page without an MCP server.
 * Matches the Web Components `tools` property: listTools() and callTool(name, args).
 * Tool names stay in sync with Bridge/MCPToolCatalog.swift.
 */

export const TOOL_DEFINITIONS = [
  {
    name: 'list_items',
    description: 'List PocketShelf items. Optional filters: tag, unreadOnly, kind (article or note).',
    inputSchema: {
      type: 'object',
      properties: {
        tag: { type: 'string', description: 'Keep items that carry this tag.' },
        unreadOnly: { type: 'boolean', description: 'When true, return unread items only.' },
        kind: { type: 'string', enum: ['article', 'note'], description: 'Limit to articles or notes.' },
      },
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'search_items',
    description: 'Search titles, summaries, notes, tags, and highlights.',
    inputSchema: {
      type: 'object',
      properties: {
        query: { type: 'string', description: 'Words to find on the shelf.' },
      },
      required: ['query'],
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'get_item',
    description: 'Read one shelf item by id, including highlights and read status.',
    inputSchema: {
      type: 'object',
      properties: {
        id: { type: 'string', description: "The item's UUID." },
      },
      required: ['id'],
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'add_item',
    description: 'Save a new article or note on the shelf.',
    inputSchema: {
      type: 'object',
      properties: {
        title: { type: 'string', description: 'Title of the article or note.' },
        kind: { type: 'string', enum: ['article', 'note'], description: 'article or note. Defaults to note.' },
        source: { type: 'string', description: 'Where the item came from.' },
        summary: { type: 'string', description: 'One-line summary.' },
        body: { type: 'string', description: 'Full note or article text.' },
        url: { type: 'string', description: 'Optional http(s) URL.' },
        tags: { type: 'array', items: { type: 'string' }, description: 'Tags to attach.' },
      },
      required: ['title'],
    },
    annotations: { readOnlyHint: false },
  },
  {
    name: 'set_read_status',
    description: 'Mark a shelf item read or unread.',
    inputSchema: {
      type: 'object',
      properties: {
        id: { type: 'string', description: "The item's UUID." },
        isRead: { type: 'boolean', description: 'True to mark read, false to mark unread.' },
      },
      required: ['id', 'isRead'],
    },
    annotations: { readOnlyHint: false },
  },
  {
    name: 'add_highlight',
    description: 'Add a highlight to a shelf item.',
    inputSchema: {
      type: 'object',
      properties: {
        id: { type: 'string', description: "The item's UUID." },
        text: { type: 'string', description: 'The highlighted sentence.' },
      },
      required: ['id', 'text'],
    },
    annotations: { readOnlyHint: false },
  },
];

export function createShelfTools({ listTools, callTool }) {
  return {
    async listTools() {
      return listTools();
    },
    async callTool(name, args) {
      const result = await callTool(name, args ?? {});
      return typeof result === 'string' ? result : JSON.stringify(result);
    },
  };
}

export function createNativeShelfTools(postToNative, createRequest) {
  return createShelfTools({
    async listTools() {
      const result = await postToNative(createRequest('listTools'));
      return Array.isArray(result) ? result : TOOL_DEFINITIONS;
    },
    async callTool(name, args) {
      return postToNative(createRequest('callTool', { name, arguments: args }));
    },
  });
}

export function createMemoryShelfTools(store) {
  return createShelfTools({
    async listTools() {
      return TOOL_DEFINITIONS;
    },
    async callTool(name, args) {
      return dispatchMemoryTool(store, name, args);
    },
  });
}

export function dispatchMemoryTool(store, name, args) {
  switch (name) {
    case 'list_items': {
      let items = [...store.items];
      if (args.unreadOnly === true) {
        items = items.filter((item) => !item.isRead);
      }
      if (typeof args.tag === 'string' && args.tag) {
        items = items.filter((item) => item.tags.includes(args.tag));
      }
      if (args.kind === 'article' || args.kind === 'note') {
        items = items.filter((item) => item.kind === args.kind);
      }
      return { items };
    }
    case 'search_items': {
      const query = String(args.query ?? '').toLowerCase();
      if (!query) {
        throw new Error('Missing argument query.');
      }
      const items = store.items.filter((item) => {
        const haystack = [item.title, item.summary, item.source, item.body, ...item.tags, ...item.highlights]
          .join(' ')
          .toLowerCase();
        return haystack.includes(query);
      });
      return { items };
    }
    case 'get_item': {
      const item = store.items.find((entry) => entry.id === args.id);
      if (!item) {
        throw new Error(`No shelf item has id ${args.id}.`);
      }
      return item;
    }
    case 'add_item': {
      const title = String(args.title ?? '').trim();
      if (!title) {
        throw new Error('A shelf item needs a title.');
      }
      const item = {
        id: crypto.randomUUID(),
        title,
        kind: args.kind === 'article' ? 'article' : 'note',
        source: String(args.source ?? 'AI Connect'),
        summary: String(args.summary ?? ''),
        body: String(args.body ?? ''),
        url: args.url ?? null,
        tags: Array.isArray(args.tags) ? args.tags.map((tag) => String(tag).toLowerCase()) : [],
        isRead: false,
        highlights: [],
        savedAt: new Date().toISOString(),
      };
      store.items.unshift(item);
      return item;
    }
    case 'set_read_status': {
      const item = store.items.find((entry) => entry.id === args.id);
      if (!item) {
        throw new Error(`No shelf item has id ${args.id}.`);
      }
      if (typeof args.isRead !== 'boolean') {
        throw new Error('Missing argument isRead.');
      }
      item.isRead = args.isRead;
      return item;
    }
    case 'add_highlight': {
      const item = store.items.find((entry) => entry.id === args.id);
      if (!item) {
        throw new Error(`No shelf item has id ${args.id}.`);
      }
      const text = String(args.text ?? '').trim();
      if (!text) {
        throw new Error('A highlight needs text.');
      }
      if (!item.highlights.includes(text)) {
        item.highlights.push(text);
      }
      return item;
    }
    default:
      throw new Error(`Unknown tool ${name}`);
  }
}
