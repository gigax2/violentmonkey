const fs = require('fs');
const yaml = require('js-yaml');
const { getVersion, isBeta } = require('./version-helper');
const { MV3, isProd } = require('./common');

function getBrowserTargets() {
  const manifest = readManifest();
  const CH = parseInt(manifest.minimum_chrome_version);
  const FF = parseInt(manifest.browser_specific_settings?.gecko.strict_min_version);
  return [
    CH && `Chrome >= ${CH}`,
    FF && `Firefox >= ${FF}`,
  ].filter(Boolean).join(',');
}

function readManifest() {
  const input = fs.readFileSync('src/manifest.yml', 'utf8');
  const data = yaml.load(MV3 ? input.replaceAll('browser_action', 'action') : input);
  if (MV3) Object.assign(data, {
    manifest_version: 3,
    minimum_chrome_version: '135.0', // chrome.userScripts.execute
    background: { service_worker: 'sw.js' },
    browser_specific_settings: undefined,
    content_scripts: undefined,
    incognito: 'split',
    // TODO: use it when it graduates from Canary into Stable
    // message_serialization: 'structured_clone',
    host_permissions: ['<all_urls>'],
    permissions: data.permissions.filter(p => p !== '<all_urls>' && p !== 'webRequestBlocking').concat([
      'alarms',
      'declarativeNetRequestWithHostAccess',
      !isProd && 'declarativeNetRequestFeedback',
      'favicon',
      'identity',
      'offscreen',
      'userScripts',
      'webNavigation',
    ].filter(Boolean)),
  });
  else {
    data.permissions.push('chrome://favicon/');
  }
  return data;
}

function buildManifest(base) {
  const data = base ? { ...base } : readManifest();
  data.version = getVersion();
  if (process.env.TARGET === 'selfHosted') {
    data.browser_specific_settings.gecko.update_url = 'https://raw.githubusercontent.com/violentmonkey/violentmonkey/updates/updates.json';
    if (!MV3) {
      data.update_url = 'https://raw.githubusercontent.com/violentmonkey/violentmonkey/updates/updates-crx.xml';
    }
  }
  if (isBeta()) {
    // Do not support i18n in beta version
    const name = 'Violentmonkey BETA';
    data.name = name;
    data[MV3 ? 'action' : 'browser_action'].default_title = name;
  }
  if (process.env.FORK_CWS) forkStoreManifest(data);
  return data;
}

/**
 * Fork: the private Chrome Web Store item "Gigamonkey" (scripts/fork-release.sh, tools/chrome-web-store).
 * Its own name, so it isn't taken for upstream's store items, and a 4-part version: the store wants
 * a higher one for every upload, while upstream's version (e.g. 2.50.8) stays the same across the
 * fork's releases on it.
 */
function forkStoreManifest(data) {
  const tag = process.env.FORK_RELEASE || '';
  const n = tag.match(/^v\d+\.\d+\.\d+-github\.(\d+)$/)?.[1];
  if (!MV3 || !n) throw new Error('FORK_CWS needs MV3=1 and FORK_RELEASE=vX.Y.Z-github.N');
  const name = 'Gigamonkey';
  data.name = name;
  data.action.default_title = name;
  data.description = 'Unofficial fork of Violentmonkey, the userscript manager.'
    + ' Also installs and updates scripts from your private GitHub repos.';
  data.version = `${data.version}.${n}`;
  data.version_name = tag.slice(1);
  // Only the OAuth sync services use it (Dropbox, Google Drive, OneDrive). They need client IDs that
  // only upstream's builds have, so the fork doesn't offer them.
  data.permissions = data.permissions.filter(p => p !== 'identity');
}

function buildUpdatesList(version, url) {
  const manifest = readManifest();
  const data = {
    addons: {
      [manifest.browser_specific_settings.gecko.id]: {
        updates: [
          {
            version,
            update_link: url,
          },
        ],
      },
    },
  };
  return data;
}

class ListBackgroundScriptsPlugin {
  constructor({ minify } = {}) {
    this.minify = minify;
  }

  apply(compiler) {
    compiler.hooks.afterEmit.tap(this.constructor.name, compilation => {
      const dist = compilation.outputOptions.path;
      const path = `${dist}/manifest.json`;
      const manifest = buildManifest();
      const bgId = 'background/index';
      const bgEntry = compilation.entrypoints.get(bgId);
      const scripts = bgEntry.chunks.flatMap(c => [...c.files]).filter(f => f.endsWith('.js'));
      if (`${manifest.background.scripts}` !== `${scripts}`) {
        manifest.background.scripts = scripts;
        fs.writeFileSync(path,
          JSON.stringify(manifest, null, this.minify ? 0 : 2),
          { encoding: 'utf8' });
      }
    });
  }
}

exports.getBrowserTargets = getBrowserTargets;
exports.readManifest = readManifest;
exports.buildManifest = buildManifest;
exports.buildUpdatesList = buildUpdatesList;
exports.ListBackgroundScriptsPlugin = ListBackgroundScriptsPlugin;
