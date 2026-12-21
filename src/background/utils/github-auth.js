import { tryUrl } from '@/common';
import { kGithubToken } from '@/common/options-defaults';
import { getOption } from './options';

const API = 'https://api.github.com';
const RAW_HOST = 'raw.githubusercontent.com';
/** Hosts that receive the token. Only GitHub's own servers, never a redirect target. */
const AUTH_HOSTS = {
  __proto__: null,
  'api.github.com': true,
  [RAW_HOST]: true,
};
const API_VERSION = '2022-11-28';

/**
 * Rewrites a GitHub URL so that it can be fetched with the user's token, and adds the headers.
 * Works for script files in private repos:
 *   raw.githubusercontent.com/OWNER/REPO/REF/PATH
 *   github.com/OWNER/REPO/(raw|blob)/REF/PATH
 *   github.com/OWNER/REPO/releases/download/TAG/FILE
 *   github.com/OWNER/REPO/releases/latest/download/FILE
 * @param {string} url without credentials
 * @param {Object} [headers]
 * @return {Promise<?{url: string, headers: Object}>} null if not a GitHub URL or no token
 */
export async function githubAuth(url, headers) {
  const token = getOption(kGithubToken)?.trim();
  if (!token) return null;
  const u = tryUrl(url);
  if (!u || u.protocol !== 'https:') return null;
  const { hostname } = u;
  const parts = u.pathname.split('/');
  let accept;
  if (hostname === 'github.com' || hostname === 'www.github.com') {
    // ['', owner, repo, kind, ...rest]
    const [, owner, repo, kind, ...rest] = parts;
    if (!owner || !repo) return null;
    if ((kind === 'raw' || kind === 'blob') && rest.length > 1) {
      u.hostname = RAW_HOST;
      u.pathname = ['', owner, repo, ...rest].join('/');
      u.search = '';
    } else if (kind === 'releases') {
      const asset = await findReleaseAsset(token, owner, repo, rest);
      if (!asset) return null;
      u.href = asset;
      accept = 'application/octet-stream';
    } else {
      return null;
    }
  } else if (!AUTH_HOSTS[hostname]) {
    return null;
  }
  if (u.hostname === RAW_HOST) {
    // A temporary token from GitHub's "Raw" button expires, ours doesn't
    u.searchParams.delete('token');
  }
  return {
    url: u.href,
    headers: Object.assign({}, headers,
      { Authorization: `Bearer ${token}` },
      u.hostname !== RAW_HOST && { 'X-GitHub-Api-Version': API_VERSION },
      accept && { Accept: accept }),
  };
}

/**
 * @param {string} token
 * @param {string} owner
 * @param {string} repo
 * @param {string[]} rest - ['download', TAG, FILE] or ['latest', 'download', FILE]
 * @return {Promise<?string>} API URL of the asset
 */
async function findReleaseAsset(token, owner, repo, rest) {
  let release, name;
  if (rest[0] === 'download' && rest.length === 3) {
    release = `tags/${rest[1]}`;
    name = rest[2];
  } else if (rest[0] === 'latest' && rest[1] === 'download' && rest.length === 3) {
    release = 'latest';
    name = rest[2];
  } else {
    return null;
  }
  const res = await fetch(`${API}/repos/${owner}/${repo}/releases/${release}`, {
    headers: {
      Accept: 'application/vnd.github+json',
      Authorization: `Bearer ${token}`,
      'X-GitHub-Api-Version': API_VERSION,
    },
  });
  if (!res.ok) return null;
  name = decodeURIComponent(name);
  const asset = (await res.json()).assets?.find(a => a.name === name);
  return asset?.url || null;
}
