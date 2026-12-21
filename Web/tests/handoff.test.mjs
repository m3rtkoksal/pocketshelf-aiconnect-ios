import { test } from 'node:test';
import assert from 'node:assert/strict';
import { safariLink as sdkSafariLink, walletAppLink as sdkWalletAppLink } from '@tensorpass/aiconnect';
import { safariLink, walletAppLink, walletInstallUrl } from '../src/handoff.js';

const PAGE = 'https://shop.example/books?q=sea&lang=fr#top';

test('safariLink matches @tensorpass/aiconnect safariLink', () => {
  assert.equal(safariLink(PAGE), sdkSafariLink(PAGE));
  assert.equal(safariLink(PAGE), 'x-safari-https://shop.example/books?q=sea&lang=fr#top');
  assert.equal(safariLink('http://127.0.0.1:4173/'), 'x-safari-http://127.0.0.1:4173/');
  assert.equal(safariLink('file:///index.html'), null);
  assert.equal(sdkSafariLink('file:///index.html'), null);
});

test('walletAppLink matches @tensorpass/aiconnect walletAppLink', () => {
  assert.equal(walletAppLink(PAGE), sdkWalletAppLink(PAGE));
  assert.equal(
    walletAppLink(PAGE),
    `https://tensorpass.app/open?url=${encodeURIComponent(PAGE)}`,
  );
});

test('wallet install page is the AI Connect wallet URL', () => {
  assert.equal(walletInstallUrl(), 'https://tensorpass.app/wallet');
});
