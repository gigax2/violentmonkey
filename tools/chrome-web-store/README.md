# Chrome Web Store: Gigamonkey (private item)

The fork is in the Chrome Web Store as **Gigamonkey**, with the visibility *Private*: only trusted testers can see and install it. It has its own name and icon, so the review doesn't take it for upstream's items "Violentmonkey" and "Violentmonkey BETA".

`scripts/fork-release.sh vX.Y.Z-github.N` makes the zip to upload, `release/violentmonkey-github-X.Y.Z-N-chrome-web-store.zip`. It holds the code of the chrome-edge zip, with these changes (see `forkStoreManifest()` in `scripts/manifest-helper.js`):

- name *Gigamonkey*, its own short description, icon `src/resources/icon-gigamonkey.svg`;
- *Gigamonkey* instead of *Violentmonkey* in the texts of its pages, in all languages. The pages say, for example, which extension to look for in chrome://extensions. Script code is left alone, and `GM_info.scriptHandler` stays `Violentmonkey` for scripts that check it;
- version `X.Y.Z.N`, because the store needs a higher version for every upload (`version_name` shows `X.Y.Z-github.N`);
- no `identity` permission: only the OAuth sync services use it (Dropbox, Google Drive, OneDrive), and they need client IDs that only upstream's builds have;
- no `fork-release.txt` or `.nomedia`. The store updates the extension, and `fork-self-reload.js` stays off when the manifest has the `update_url` that the store adds.

## First upload: steps in the developer dashboard

1. https://chrome.google.com/webstore/devconsole: sign in with your Google account and register. Registration costs a one-time fee (it has been US$5). The account needs 2-Step Verification. The developer email can't be changed later.
2. **Account** page: publisher name `gigax2`. Choose *non-trader*, since the extension is free and not sold. Verify the contact email. Add your own Google address as a **trusted tester**.
3. **Add new item**, then upload the `…-chrome-web-store.zip`.
4. Fill in **Store listing**, **Privacy** and **Distribution** with the texts below, plus **Test instructions** if the dashboard shows that tab.
5. **Submit for review**. Review usually takes a few days and can take a few weeks.

## Store listing

Description:

```
Gigamonkey is an unofficial fork of Violentmonkey, the open-source userscript manager (MIT license). The Violentmonkey authors did not make it and do not endorse it.

What it adds: a GitHub token setting (Options > Settings > Update). With it, scripts install and update from private GitHub repositories. That works with raw links, the Raw button, blob links and release downloads, and also for @require and @resource files. The token goes only to GitHub (api.github.com and raw.githubusercontent.com) and is left out of backup exports.

Everything else is Violentmonkey: install scripts from a link or write them in the built-in editor, automatic script updates, menu commands in the popup, the GM_* APIs, backup and sync.

Scripts run through Chrome's userScripts API. After installing, open the extension's Details page and switch on "Allow User Scripts".

Source code: https://github.com/gigax2/violentmonkey
Upstream: https://github.com/violentmonkey/violentmonkey
```

- Category: *Developer Tools*. Language: *English*.
- Store icon: `store-icon-128.png`. Screenshots: `screenshot-1-scripts.png` and `screenshot-2-token.png` (1280×800). Small promo tile (optional): `promo-440x280.png`. All of these are in the PC share, not in the repo.
- Homepage URL: `https://github.com/gigax2/violentmonkey`. Support URL: leave it empty.

## Privacy

Single purpose:

```
Manage and run userscripts that the user installs, including scripts from the user's private GitHub repositories.
```

Permission justifications:

| Permission | Justification |
| --- | --- |
| tabs | Shows which scripts run in the current tab (popup and toolbar badge), and opens the editor, install and settings pages in tabs. |
| webRequest | Gets the matching scripts ready as soon as a page starts loading, so that they can run at document-start. Also watches the requests that userscripts make with GM_xmlhttpRequest (headers, redirects). |
| notifications | Shows GM_notification messages from userscripts, and notices about script updates and errors. |
| storage | Stores the installed scripts, their values and the settings. |
| unlimitedStorage | Scripts and the values they store can grow beyond the default storage quota. |
| clipboardWrite | Lets userscripts copy text with GM_setClipboard. |
| contextMenus | Puts the userscripts' menu commands and the extension's own entries in the right-click menu. |
| cookies | Gives requests from GM_xmlhttpRequest the site's cookies from the right cookie store, as the API promises. |
| publicSuffix | Uses a browser's public-suffix list where the browser has one, for @match/@include rules with .tld. Chrome doesn't offer it, and then a bundled list is used. |
| alarms | Timers in the service worker for automatic script updates, sync and cleanup. |
| declarativeNetRequestWithHostAccess | Sets the request headers that a userscript asks for in GM_xmlhttpRequest (for example Referer, User-Agent, Cookie). Opens .user.js links in the extension's install page instead of as plain text. Hands the matching scripts to a page while it loads, so that they can run at document-start. |
| favicon | Shows site icons in the popup. |
| offscreen | An offscreen document does what a service worker can't: clipboard writes, blob URLs for GM_download, and web workers. |
| userScripts | Runs the scripts that the user installed on the pages they match. This is the extension's purpose. |
| webNavigation | Sees when a tab or frame starts loading a new page, so that the right scripts run in it and the popup shows them. |
| downloads (optional) | Asked for only when the user switches on "Use browser download API": GM_download then saves files with the browser's downloads. |
| Host permission <all_urls> | Userscripts can be written for any site, so the extension needs access to the sites the user's scripts match, and to download scripts from the addresses the user installs them from. |

Are you using remote code? **Yes**:

```
This is a userscript manager. It runs only the scripts that the user installs from addresses they choose or writes in the built-in editor. They run only through the chrome.userScripts API, after the user has switched on "Allow User Scripts". All of the extension's own code is in the package: it doesn't download or run code of its own.
```

Data usage: tick **Authentication information** (the GitHub token, and credentials for a sync service the user sets up). Tick all three certifications.

Privacy policy URL: `https://github.com/gigax2/violentmonkey/blob/github-token-private-repos/PRIVACY.md`

## Distribution

Visibility: **Private**, for trusted testers. Regions: all.

## Test instructions (for the reviewer)

```
1. After installing, open the extension's Details page and switch on "Allow User Scripts". Chrome requires it for the userScripts API.
2. Click the toolbar icon, then "+" to write a new script, or open any .user.js link to install one.
3. The fork's own setting is Options > Settings > Update > "GitHub token for private repos". It needs a personal GitHub token. Without one, the extension works like Violentmonkey.
```

## New versions

Build the release as usual (`scripts/fork-release.sh vX.Y.Z-github.N`). In the dashboard, go to the item's **Package** page, choose *Upload new package* with the new `…-chrome-web-store.zip`, then *Submit for review*. Once the review passes, installed copies update by themselves.
