/**
 * URL formats from tensorpass/aiconnect packages/core/src/walletRoute.ts.
 * safariLink: `x-safari-` + page URL when the page is http or https.
 * walletAppLink: `https://tensorpass.app/open?url=` + encodeURIComponent(pageUrl).
 */

export function safariLink(pageUrl) {
  return /^https?:\/\//.test(pageUrl) ? `x-safari-${pageUrl}` : null;
}

export function walletAppLink(pageUrl) {
  return `https://tensorpass.app/open?url=${encodeURIComponent(pageUrl)}`;
}

export function walletInstallUrl() {
  return 'https://tensorpass.app/wallet';
}
