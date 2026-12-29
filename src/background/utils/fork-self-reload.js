/*
 * Fork: self-reload for an unpacked install that a local updater replaces on disk.
 * The release build bakes its tag into __.FORK_RELEASE and ships the same tag in
 * fork-release.txt. If the file on disk differs, newer files were copied over this
 * running copy, so the extension reloads itself to pick them up as a whole.
 */
const FILE = 'fork-release.txt';
const ALARM = 'forkSelfReload';
const PERIOD_MIN = 10;
// A store adds update_url when it installs an extension. Such a copy is updated by the store, never on disk.
const isActive = () => __.FORK_RELEASE && !chrome.runtime.getManifest().update_url;

export async function checkForkRelease() {
  if (!isActive()) return;
  let onDisk;
  try {
    const res = await fetch(chrome.runtime.getURL(FILE), { cache: 'no-store' });
    onDisk = res.ok && (await res.text()).trim();
  } catch {
    return; // the updater may be in the middle of copying
  }
  if (onDisk && onDisk !== __.FORK_RELEASE) {
    console.info(`Fork release changed on disk: ${__.FORK_RELEASE} -> ${onDisk}, reloading`);
    chrome.runtime.reload();
  }
}

export function initForkSelfReload() {
  if (!isActive()) return;
  chrome.alarms.onAlarm.addListener(({ name }) => name === ALARM && checkForkRelease());
  checkForkRelease();
  // Delayed so that clearAll() in on-installed.js doesn't remove it right after an install
  setTimeout(async () => {
    if (!await chrome.alarms.get(ALARM)) {
      chrome.alarms.create(ALARM, { periodInMinutes: PERIOD_MIN });
    }
  }, 10e3);
}
