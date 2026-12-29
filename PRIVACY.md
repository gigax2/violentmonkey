# Privacy policy

This policy covers **Gigamonkey**, the private Chrome Web Store item, and the other builds of the fork [gigax2/violentmonkey](https://github.com/gigax2/violentmonkey). Last updated: 2026-12-29.

Gigamonkey is an unofficial fork of [Violentmonkey](https://github.com/violentmonkey/violentmonkey), the open-source userscript manager. It adds one setting, a GitHub token, so that scripts can be installed and updated from private GitHub repositories. The publisher runs no servers and receives no data from the extension.

## Kept on your device

- Your scripts, their settings and the values they store.
- The extension's settings, including the GitHub token if you enter one.

All of it stays in the browser's storage for the extension. Backups you export leave the token out.

## Sent over the network

Only what a feature you use needs, and only to the places named here:

- **Installing and updating scripts:** each script, and each file it names with `@require`, `@resource` and `@icon`, is downloaded from that address. Updates are checked at the script's update address.
- **GitHub token:** it goes only to GitHub's servers `api.github.com` and `raw.githubusercontent.com`. That happens when a script or one of its files comes from GitHub, and when you press *Check* next to the token. The token never goes to any other site, not even to the address a download redirects to.
- **Sync**, off until you set it up: your scripts and settings go to the service you choose (WebDAV, S3-compatible storage or a GitHub repository), with the credentials you enter for it.
- **Agent connection (MCP)**, off until you approve it: you can approve a program on your own computer (`127.0.0.1`) in the settings. It can then read and change your scripts, and test them in the tabs you allow.
- **Your scripts** can make their own requests, for example with `GM_xmlhttpRequest`. What they send depends on each script, and you choose which scripts to install.

## Never done

- No analytics, ads or tracking.
- No data is sold, or passed to anyone other than the services above.
- No data is used for anything other than the features above.
