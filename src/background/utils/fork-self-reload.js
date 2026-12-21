/*
 * Fork: self-reload for an unpacked install that a local updater replaces on disk.
 * The release build bakes its tag into __.FORK_RELEASE and ships the same tag in
 * fork-release.txt. If the file on disk differs, newer files were copied over this
 * running copy, so the extension reloads itself to pick them up as a whole.
 */
const FILE = 'fork-release.txt';
const ALARM = 'forkSelfReload';
const PERIOD_MIN = 10;

export async function checkForkRelease() {
  if (!__.FORK_RELEASE) return;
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
  if (!__.FORK_RELEASE) return;
  chrome.alarms.onAlarm.addListener(({ name }) => name === ALARM && checkForkRelease());
  checkForkRelease();
  // Delayed so that clearAll() in on-installed.js doesn't remove it right after an install
  setTimeout(async () => {
    if (!await chrome.alarms.get(ALARM)) {
      chrome.alarms.create(ALARM, { periodInMinutes: PERIOD_MIN });
    }
  }, 10e3);
}
