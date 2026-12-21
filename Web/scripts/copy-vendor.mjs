import { copyFile, mkdir } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const dist = join(root, 'node_modules', '@tensorpass', 'aiconnect-elements', 'dist');
const vendor = join(root, 'vendor');

await mkdir(vendor, { recursive: true });
await copyFile(join(dist, 'aiconnect-elements.js'), join(vendor, 'aiconnect-elements.js'));
console.log('Copied @tensorpass/aiconnect-elements dist/aiconnect-elements.js to Web/vendor/');
