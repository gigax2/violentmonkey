<template>
  <div ref="$el" class="tab tab-settings" :data-show-advanced="settings.showAdvanced">
    <h1 v-text="i18n('labelSettings')"></h1>
    <section>
      <span v-tooltip="i18n('labelGmDownloadViaApiHint')">
        <setting-check
          v-model="dlApi"
          :name="kGmDownloadViaApi" :label="i18n('labelGmDownloadViaApi')"
          :data-needs-grant="!store.downloads && dlApi && !granting ? 1 : 0"
          @click="requestDownloadsPermission"
        />
        <button class="ml-1" v-text="i18n('labelGrantPermission')"
                @click="requestDownloadsPermission()" />
      </span>
      <div>
        <setting-check name="pageMenuCommands" :label="i18n('labelPageMenuCommands')"/>
      </div>
      <span v-tooltip="i18n('labelHttpOnlyCookieHint')">
        <setting-check :name="kGmCookieHttpOnly">
          <span>{{
            i18n('labelHttpOnlyCookie')
          }} <ruby v-text="i18n('labelScriptOptionRequired')" class="inline-block"/></span>
        </setting-check>
      </span>
    </section>
    <section class="mb-1c">
      <h3 v-text="i18n('optionPopup')"/>
      <settings-popup/>
    </section>
    <section class="mb-1c">
      <h3 v-text="i18n('optionUpdate')"/>
      <div class="ml-2c flex flex-col">
        <label>
          <span v-text="i18n('labelUpdateSchedule')"/>
          <select class="ml-1" :value="updateMode" @change="onUpdateModeChange">
            <option value="disabled" v-text="i18n('labelUpdateDisabled')"/>
            <option value="daily" v-text="i18n('labelUpdateDaily')"/>
            <option value="custom" v-text="i18n('labelUpdateCustom')"/>
          </select>
        </label>
        <setting-cron v-if="updateMode === 'custom'" :name="kUpdateCron"/>
        <setting-check :name="kUpdateEnabledScriptsOnly"
                       :label="i18n('labelEnabledScriptsOnly')" />
      </div>
      <div class="ml-2c flex flex-col">
        <setting-check name="notifyUpdates" :label="i18n('labelNotifyUpdates')" />
        <setting-check name="notifyUpdatesGlobal" :label="i18n('labelNotifyUpdatesGlobal')" />
      </div>
      <div class="ml-2c flex flex-col">
        <!-- fork: save + validity check of the GitHub token -->
        <div class="vm-github-save">
          <label>
            <span>GitHub token for private repos</span>
            <input type="password" class="ml-1" autocomplete="off" spellcheck="false"
                   placeholder="ghp_… or github_pat_…" v-model="githubDraft"
                   @input="githubStatus = null" @keydown.enter.prevent="saveGithubToken">
          </label>
          <button class="ml-1" @click="saveGithubToken" :disabled="githubChecking"
                  v-text="githubDraft.trim() === githubToken ? 'Check' : 'Save'"/>
        </div>
        <span v-if="githubStatus" :class="githubStatus.cls" v-text="githubStatus.text"/>
        <small class="vm-github-hint">Sent only to GitHub (raw.githubusercontent.com and
          api.github.com) when installing or updating scripts (incl. @require/@resource) and on Check.
          Needs read access to repository contents. Not included in exports.</small>
      </div>
    </section>
    <section class="mb-2c">
      <h3 v-text="i18n('labelBackupMaintenance')" :class="{bright: store.isEmpty === 1}"/>
      <vm-import></vm-import>
      <vm-export></vm-export>
      <hr>
      <vm-maintenance/>
    </section>
    <vm-sync></vm-sync>
    <vm-mcp/>
    <details v-for="(obj, key) in {showAdvanced: settings}" :key :open="obj[key]">
      <summary class="h3" @click.prevent="obj[key] = !obj[key]">
        <h2 v-text="i18n('labelAdvanced')" class="inline-block"/>
      </summary>
      <section class="mb-1c">
        <div>
          <label>
            <locale-group i18n-key="optionUiTheme">
              <select v-for="opt in ['uiTheme']" v-model="settings[opt]" :key="opt">
                <option v-for="(title, value) in items[opt]" :key="value"
                        :value v-text="title" />
              </select>
            </locale-group>
          </label>
        </div>
        <div class="ml-2c flex flex-col">
          <label>
            <span v-text="i18n('labelInjectionMode')"></span>
            <select v-for="opt in ['defaultInjectInto']" v-model="settings[opt]" :key="opt">
              <option v-for="(_, mode) in items[opt]" :key="mode" v-text="mode" />
            </select>
            <a class="ml-1" :href="VM_DOCS_INJECT_INTO" v-bind="EXTERNAL_LINK_PROPS" v-text="i18n('learnInjectionMode')"/>
          </label>
          <span v-tooltip.start="i18n('labelXhrInjectHint')">
            <setting-check name="xhrInject">
              <span v-text="i18n('labelXhrInject', '<page>')"/>
              <ruby v-text="i18n('labelXhrInjectNote')" class="ml-1 inline-block"/>
            </setting-check>
          </span>
          <span v-tooltip.start="i18n('labelFastInjectHint')">
            <setting-check name="ffInject" :label="i18n('labelFastInject', '<page>')"
                           :disabled="!CAN_FAST_INJECT"/>
          </span>
          <span v-tooltip.start="i18n('labelFirefoxPatchCspHint', ['<page>', '<wrappedJSObject>'])">
            <setting-check name="ffCsp" :label="i18n('labelFirefoxPatchCsp')"/>
          </span>
        </div>
        <div class="flex flex-col" style="align-items: flex-start">
          <locale-group i18n-key="labelExposeStatus">
            <setting-check v-for="([key, host]) in expose" :key="host"
                           :name="`expose.${key}`" class="ml-2 mr-1c">
              <span v-text="host" />
              <a :href="`https://${host}`" v-bind="EXTERNAL_LINK_PROPS">&nearr;</a>
            </setting-check>
          </locale-group>
        </div>
        <setting-check name="helpForLocalFile" :label="i18n('helpForLocalFile')"/>
      </section>

      <vm-editor />

      <section>
        <h3 v-text="i18n('labelScriptTemplate')"/>
        <p>
          <!-- eslint-disable-next-line vue/no-v-text-v-html-on-component -->
          <component v-for="(str, i) in i18n('descScriptTemplate').split(/<(\S+?)>/)" v-text="str"
                     :key="i" :is="i % 2 ? 'code' : 'span'"
          /> <vm-date-info/><!--DANGER! Using the same line to preserve the space-->
        </p>
        <setting-text :name="kScriptTemplate" has-reset/>
      </section>

      <vm-blacklist />

      <section>
        <h3 v-text="i18n('labelCustomCSS')"/>
        <p v-html="i18n('descCustomCSS')"/>
        <setting-text name="customCSS"/>
      </section>
    </details>
  </div>
</template>

<script>
import { i18n } from '@/common';
import browser from '@/common/browser';
import { KNOWN_INJECT_INTO, VM_DOCS_INJECT_INTO } from '@/common/consts';
import options from '@/common/options';
import {
  kGmCookieHttpOnly, kGmDownloadViaApi, kScriptTemplate, kUpdateCron, kUpdateEnabledScriptsOnly,
} from '@/common/options-defaults';
import { keyboardService } from '@/common/keyboard';
import { EXTERNAL_LINK_PROPS, focusMe, getActiveElement } from '@/common/ui';
import { hookSettingsForUI } from '@/common/ui/util';
import { store } from '@/options/utils';

const items = {
  defaultInjectInto: { ...KNOWN_INJECT_INTO },
  showAdvanced: value => value,
  uiTheme: {
    '': i18n('optionUiThemeAuto'),
    dark: i18n('optionUiThemeDark'),
    light: i18n('optionUiThemeLight'),
  },
  xhrInject: value => value,
  [kGmDownloadViaApi]: value => value,
};
const ctrlS = () => getActiveElement().dispatchEvent(new Event('ctrl-s'));
const CAN_FAST_INJECT = __.MV3 || browser.contentScripts;
</script>

<script setup>
import { noop } from '@/common';
import { onActivated, onDeactivated, reactive, ref, watch } from 'vue';
import { vTooltip } from '@/common/ui/tooltip';
import LocaleGroup from '@/common/ui/locale-group';
import SettingCheck from '@/common/ui/setting-check';
import SettingCron from '@/common/ui/setting-cron.vue';
import SettingsPopup from '@/common/ui/settings-popup.vue';
import SettingText from '@/common/ui/setting-text';
import VmImport from './vm-import';
import VmExport from './vm-export';
import VmMaintenance from './vm-maintenance';
import VmSync from './vm-sync';
import VmMcp from './vm-mcp';
import VmEditor from './vm-editor';
import VmBlacklist from './vm-blacklist';
import VmDateInfo from './vm-date-info';
import { kbdTypable } from '@/common/keyboard';
import hookSetting from '@/common/hook-setting';
import { sendCmdDirectly } from '@/common/messaging';
import { DEFAULT_UPDATE_CRON, kGithubToken } from '@/common/options-defaults';

const $el = ref();
const dlApi = ref();
const granting = ref();
const settings = reactive({});
const expose = ref();
const updateMode = ref('disabled');
const githubToken = ref('');
const githubDraft = ref('');
const githubChecking = ref(false);
const githubStatus = ref();
let revokers;

onActivated(() => {
  focusMe($el.value);
  revokers = [
    keyboardService.register('ctrlcmd-KeyS', ctrlS, { condition: kbdTypable }),
    ...hookSettingsForUI(items, settings, watch, 50),
    hookSetting(kGithubToken, value => { githubToken.value = githubDraft.value = value || ''; }),
    hookSetting(kUpdateCron, value => {
      const schedule = value || '';
      updateMode.value = !schedule ? 'disabled'
        : schedule === DEFAULT_UPDATE_CRON ? 'daily' : 'custom';
    }),
  ];
  expose.value = Object.keys(options.get(EXPOSE)).map(k => [k, decodeURIComponent(k)]);
  // TODO: find out why using @click on <setting-check> fires twice
});
onDeactivated(() => {
  revokers.forEach(r => r());
  revokers = null;
});
// fork: saves the token, then asks GitHub whether it is valid
async function saveGithubToken() {
  const token = githubDraft.value.trim();
  githubDraft.value = token;
  if (token !== githubToken.value) {
    githubToken.value = token;
    options.set(kGithubToken, token);
  }
  if (!token) {
    githubStatus.value = { text: 'Saved (no token).', cls: '' };
    return;
  }
  githubChecking.value = true;
  githubStatus.value = { text: 'Checking…', cls: '' };
  githubStatus.value = await checkGithubToken(token);
  githubChecking.value = false;
}
async function checkGithubToken(token) {
  let res;
  try {
    res = await fetch('https://api.github.com/user', {
      cache: 'no-store',
      headers: {
        Authorization: `Bearer ${token}`,
        Accept: 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    });
  } catch (e) {
    return { text: `Saved, but GitHub could not be reached (${e.message || e}).`, cls: 'vm-github-warn' };
  }
  if (res.status === 401) {
    return { text: 'Saved, but GitHub rejects this token (wrong, expired or revoked).', cls: 'vm-github-bad' };
  }
  if (!res.ok) {
    return { text: `Saved, but GitHub answered HTTP ${res.status}.`, cls: 'vm-github-warn' };
  }
  const { login } = await res.json().catch(() => ({}));
  const exp = res.headers.get('github-authentication-token-expiration');
  return {
    text: `Saved. Token is valid${login ? ` for ${login}` : ''}${
      exp ? `, expires ${exp.slice(0, 10)}` : ''
    }.`,
    cls: 'vm-github-ok',
  };
}
function onUpdateModeChange({ target: { value } }) {
  updateMode.value = value;
  if (value === 'disabled') options.set(kUpdateCron, '');
  else if (value === 'daily') options.set(kUpdateCron, DEFAULT_UPDATE_CRON);
}
async function requestDownloadsPermission(evt) {
  if (evt ? evt.target.checked : dlApi.value) {
    granting.value = true;
    const dl = store.downloads ||= await browser.permissions.request({
      permissions: ['downloads'],
    }).catch(noop);
    granting.value = false;
    if (!__.MV3 && !browser.permissions.onAdded) {
      sendCmdDirectly('SetPermissions', { downloads: dl });
    }
  }
}
</script>

<style>
@import '../../vars.css';

.tab-settings {
  overflow-y: auto;
  input[type="number"] {
    width: 3.5em;
    padding-left: .25em;
  }
  h1 {
    margin-top: 0;
  }
  .vm-github-save {
    display: flex;
    align-items: center;
  }
  .vm-github-ok { color: #2a9d3a; }
  .vm-github-warn { color: #c98a00; }
  .vm-github-bad { color: #d33; }
  .vm-github-hint {
    opacity: .7;
    max-width: 40em;
  }
  summary.h3 {
    cursor: pointer;
    margin-bottom: calc($tabPadTopY / 2) !important;
    padding-left: calc($tabPadX / 2);
    > * {
      margin: 0;
    }
    user-select: none;
    &:focus > *,
    &:hover > * {
      text-decoration: underline;
    }
  }
  [open] .h3 {
    margin-top: $tabPadTopY !important;
  }
  ruby {
    color: var(--fill-8);
  }
  .icon {
    width: 16px;
    height: 16px;
    fill: var(--fg);
  }
  section {
    display: flex;
    flex-flow: column;
    > .flex-col > *,
    > :not(h3):not([class*="flex"]):not(.setting-text) {
      align-self: flex-start;
    }
  }
  [data-needs-grant="1"] {
    text-decoration: line-through;
  }
  [data-needs-grant="0"] + button {
    display: none;
  }
}
</style>
