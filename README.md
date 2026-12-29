# Violentmonkey (fork: GitHub token for private repos)

> **This is a fork** of [violentmonkey/violentmonkey](https://github.com/violentmonkey/violentmonkey) with one addition:
> a **GitHub token for private repos** setting, so scripts can be installed and auto-updated from private GitHub repositories.
> Downloads: [Releases](https://github.com/gigax2/violentmonkey/releases). Also a private Chrome Web Store item, *Gigamonkey* (see below).

## What the fork changes

**Setting:** Options → Settings → Update → *GitHub token for private repos*. Use a classic token with `repo` scope or a fine-grained token with read access to *Contents* of the repos you need.

**Supported URLs** (as `@downloadURL`/`@updateURL`, `@require`, `@resource`, or install links):

| URL | How it is fetched |
| --- | --- |
| `https://raw.githubusercontent.com/OWNER/REPO/REF/PATH` | directly, with the token |
| `https://github.com/OWNER/REPO/raw/REF/PATH` and `/blob/REF/PATH` | rewritten to `raw.githubusercontent.com` |
| `https://github.com/OWNER/REPO/releases/download/TAG/FILE` | asset looked up via the releases API |
| `https://github.com/OWNER/REPO/releases/latest/download/FILE` | latest release looked up via the API |
| `https://api.github.com/...` | directly, with the token |

The stored script URLs stay as written; only the request is rewritten. A temporary `?token=` from GitHub's *Raw* button is dropped in favor of the saved token, so updates keep working after it expires.

**Security**
- The token is sent only to GitHub's servers `raw.githubusercontent.com` and `api.github.com` (`github.com` links are rewritten to one of them), for requests made by the extension itself (installs, update checks, `@require`/`@resource`, the *Check* button). It is never added to `GM_xmlhttpRequest` or exposed to userscripts.
- Release asset downloads redirect to a storage host; the browser drops the `Authorization` header on that cross-origin redirect.
- URLs with their own credentials (`https://user:pass@...`) are left alone.
- The token is left out of backup exports (`Export to zip`).

**Code**
- `src/background/utils/github-auth.js`: URL rewriting and headers.
- `src/background/utils/url.js`: `request()` calls it for every extension download.
- `src/common/options-defaults.js`: `githubToken` option.
- `src/options/views/tab-settings/index.vue`: the settings field.
- `src/options/views/tab-settings/vm-export.vue`: excludes the token from exports.
- `src/background/utils/tab-redirector.js`: opening a `.user.js` link from GitHub's *Raw* button (`github.com/OWNER/REPO/raw/refs/heads/BRANCH/…`) or from a subfolder now shows the install page instead of the plain text.
- `src/background/utils/popup-tracker.js`: fix for an upstream popup crash (`reading 'length'`) on pages without matching scripts after a background restart.

### Automatic updates on Windows (Brave/Edge/Chrome, unpacked)

Edge and Chrome never update an unpacked extension by themselves, so the fork has two parts:

- `tools/windows-updater/`: run `Install.cmd` once. It registers the scheduled task *Violentmonkey GitHub updater* (every 6 hours, catching up after the PC was off), which downloads the latest release's `…-chrome-edge.zip` into the folder Brave/Edge/Chrome loads the unpacked Violentmonkey from (looked up in the browser profile; `Install.ps1 -Target <folder>` to choose) when its tag differs from that folder's `fork-release.txt`. Keep that folder where it is: a different path gives the extension a new ID without your scripts. Log: `%LOCALAPPDATA%\Violentmonkey-GitHub-update.log`.
- `src/background/utils/fork-self-reload.js`: each release build bakes its tag into the service worker and ships it in `fork-release.txt`. The updater copies that file last; at most 10 minutes later (or on the next service worker start) the running extension sees a different tag on disk and calls `chrome.runtime.reload()`, so Edge loads the new files as a whole. Needs Developer mode, which *Load unpacked* requires anyway.

**Build:** `pnpm install`, then `pnpm build:mv3` (Chrome/Edge → `dist-mv3`) or `pnpm build` (Firefox → `dist`).
**Release:** `scripts/fork-release.sh vX.Y.Z-github.N` builds both with the tag baked in and writes the zips to `release/`; attach them to a GitHub release with that tag. The Chrome/Edge zip also holds an empty `.nomedia`: on an Android phone (Vivaldi loads the unzipped folder from Documents) it keeps gallery apps from listing the extension's icons as pictures.

### Chrome Web Store: "Gigamonkey" (private)

The fork is also a private Chrome Web Store item named **Gigamonkey**, which only its trusted testers can see and install. It gets its own name and icon so it can't be taken for upstream's store items. The store updates it by itself, so the Windows updater isn't needed there. `scripts/fork-release.sh` makes its zip too (`…-chrome-web-store.zip`): the Chrome/Edge build with its own name, icon (`src/resources/icon-gigamonkey.svg`) and version `X.Y.Z.N`. It has no `identity` permission and no updater files. Listing texts, privacy answers and upload steps: [`tools/chrome-web-store/`](tools/chrome-web-store/README.md). Privacy policy: [`PRIVACY.md`](PRIVACY.md).

---

[![Chrome Web Store](https://img.shields.io/chrome-web-store/v/jinjaccalgkegednnccohejagnlnfdag.svg)](https://chrome.google.com/webstore/detail/violentmonkey/jinjaccalgkegednnccohejagnlnfdag)
[![Firefox Add-ons](https://img.shields.io/amo/v/violentmonkey.svg)](https://addons.mozilla.org/firefox/addon/violentmonkey)
[![Microsoft Edge Add-on](https://img.shields.io/badge/dynamic/json?label=microsoft%20edge%20add-on&query=%24.version&url=https%3A%2F%2Fmicrosoftedge.microsoft.com%2Faddons%2Fgetproductdetailsbycrxid%2Feeagobfjdenkkddmbclomhiblgggliao)](https://microsoftedge.microsoft.com/addons/detail/eeagobfjdenkkddmbclomhiblgggliao)

Violentmonkey provides userscripts support for browsers.
It works on browsers with [WebExtensions](https://developer.mozilla.org/en-US/Add-ons/WebExtensions) support.

More details can be found [here](https://violentmonkey.github.io/).

Join our Discord server:

[![Discord](https://img.shields.io/discord/995346102003965952?label=discord&logo=discord&logoColor=white&style=for-the-badge)](https://discord.gg/XHtUNSm6Xc)

## Automated Builds for Testers

* [CI workflows](https://github.com/violentmonkey/violentmonkey/actions/workflows/ci.yml) (only for signed-in github.com users)
* [nightly.link latest](https://nightly.link/violentmonkey/violentmonkey/workflows/ci/master?preview) (to download any other build replace `github.com` with `nightly.link` in the artifact URL)

A test build is generated automatically for changes between beta releases. It can be installed as an unpacked extension in Chrome and Chromium-based browsers or as a temporary extension in Firefox. It's likely to have bugs so do an export in Violentmonkey settings first. This zip is available only if you're logged-in on GitHub site. Open an entry in the [CI workflows](https://github.com/violentmonkey/violentmonkey/actions/workflows/ci.yml) table and click the `Violentmonkey-...` link at the bottom to download it.

## Workflows

### Development

Install [Node.js](https://nodejs.org/) and PNPM.
The version of Node.js should match `"node"` key in `package.json`.

``` sh
# Install dependencies
$ pnpm ci

# Watch and compile
$ pnpm dev
```

Then load the extension from 'dist/'.

### Test + lint

``` sh
$ pnpm run ci
```

### Build

To release a new version, we must build the assets and upload them to web stores.

``` sh
# Build for normal releases
$ pnpm build

# Build for self-hosted release that has an update_url
$ pnpm build:selfHosted
```

### Release

See [RELEASE](RELEASE.md) for the release flow.

## Related Projects

- [Violentmonkey for Opera Presto](https://github.com/violentmonkey/violentmonkey-oex)
- [Violentmonkey for Maxthon](https://github.com/violentmonkey/violentmonkey-mx)
