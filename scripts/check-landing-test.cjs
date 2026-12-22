// Standalone Node test; no packages, network, credentials, or application runtime.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const { test } = require('node:test');
const path = require('node:path');
const root = path.join(__dirname, '..');
const source = fs.readFileSync(path.join(root, 'docs/landing.js'), 'utf8');
const base = 'https://github.com/JUANWANG-BUAA/ginkgo/releases/';
function release(version, checksum) {
  const tag = `android-v${version}`;
  const apk = `Ginkgo-${version}-android-arm64.apk`;
  return {
    tag_name: tag, draft: false, published_at: version.includes('beta.6') ? '2026-11-01T16:41:41Z' : '2026-10-31T00:00:00Z',
    html_url: `${base}tag/${tag}`,
    assets: [apk, checksum === 'sidecar' ? `${apk}.sha256` : checksum].filter(Boolean).map(name => ({ name, size: 1, browser_download_url: `${base}download/${tag}/${name}` })),
  };
}
async function run(payload, failure = false) {
  const state = new Map();
  const document = {
    querySelector: () => null, getElementById: () => null, addEventListener: () => {},
    querySelectorAll: selector => {
      if (!state.has(selector)) state.set(selector, { href: 'static-fallback', textContent: 'static-version' });
      return [state.get(selector)];
    },
  };
  const context = { document, URL, AbortController, setTimeout, clearTimeout, fetch: async () => {
    if (failure) throw new Error('synthetic offline');
    return { ok: true, json: async () => payload };
  } };
  vm.runInNewContext(source.replace('void updateReleaseLinks();', 'globalThis.finished = updateReleaseLinks();'), context);
  await context.finished;
  return state;
}
test('latest Android with its own APK sidecar is not skipped for an older checksums.txt release', async () => {
  const latest = release('0.1.0-beta.6', 'sidecar');
  const state = await run([latest, release('0.1.0-beta.4', 'checksums.txt')]);
  assert.equal(state.get('[data-android-version]').textContent, '0.1.0-beta.6');
  assert.equal(state.get('[data-android-checksums]').href, latest.assets[1].browser_download_url);
});
test('an unrelated sidecar does not validate a newer Android release', async () => {
  const state = await run([release('0.1.0-beta.6', 'other.apk.sha256'), release('0.1.0-beta.4', 'checksums.txt')]);
  assert.equal(state.get('[data-android-version]').textContent, '0.1.0-beta.4');
});
test('an untrusted checksum URL does not validate a newer Android release', async () => {
  const latest = release('0.1.0-beta.6', 'sidecar');
  latest.assets[1].browser_download_url = 'https://untrusted.example/checksums.txt';
  const state = await run([latest, release('0.1.0-beta.4', 'checksums.txt')]);
  assert.equal(state.get('[data-android-version]').textContent, '0.1.0-beta.4');
});
test('API failure keeps static links without inventing a version', async () => {
  const state = await run([], true);
  assert.equal(state.has('[data-download-apk]'), false);
});
test('static Android fallback points to the selected APK sidecar', () => {
  const html = fs.readFileSync(path.join(root, 'docs/index.html'), 'utf8');
  const apk = html.match(/data-download-apk href="([^"]+)"/)[1];
  const checksum = html.match(/data-android-checksums href="([^"]+)"/)[1];
  assert.equal(checksum, `${apk}.sha256`);
});
function desktopRelease(version) {
  const tag = `desktop-v${version}`;
  const assets = [
    `Ginkgo-${version}-macos-universal.dmg`,
    `Ginkgo-${version}-windows-x64-setup.exe`,
    `Ginkgo-${version}-windows-x64.zip`,
    'checksums.txt',
  ];
  return {
    tag_name: tag,
    draft: false,
    published_at: '2026-12-07T04:00:00Z',
    html_url: `${base}tag/${tag}`,
    assets: assets.map((name) => ({
      name,
      size: 1,
      browser_download_url: `${base}download/${tag}/${name}`,
    })),
  };
}
test('desktop release updates macOS DMG and Windows EXE/ZIP without colliding with Android or macOS zip', async () => {
  const android = release('0.1.0-beta.12', 'sidecar');
  const desktop = desktopRelease('0.1.0-beta.12');
  const state = await run([desktop, android]);
  assert.equal(state.get('[data-macos-version]').textContent, '0.1.0-beta.12');
  assert.equal(state.get('[data-windows-version]').textContent, '0.1.0-beta.12');
  assert.equal(state.get('[data-android-version]').textContent, '0.1.0-beta.12');
  assert.equal(state.get('[data-download-dmg]').href, desktop.assets[0].browser_download_url);
  assert.equal(
    state.get('[data-download-dmg-proxy]').href,
    `https://gh-proxy.com/${desktop.assets[0].browser_download_url}`,
  );
  assert.equal(state.get('[data-download-windows]').href, desktop.assets[1].browser_download_url);
  assert.equal(state.get('[data-download-windows-zip]').href, desktop.assets[2].browser_download_url);
  assert.equal(state.get('[data-macos-checksums]').href, desktop.assets[3].browser_download_url);
  assert.equal(state.get('[data-windows-checksums]').href, desktop.assets[3].browser_download_url);
  assert.equal(state.has('[data-download-zip]'), false);
});
test('untrusted desktop release HTML URL is ignored for macOS and Windows', async () => {
  const desktop = desktopRelease('0.1.0-beta.12');
  desktop.html_url = 'https://untrusted.example/releases/tag/desktop-v0.1.0-beta.12';
  const state = await run([desktop]);
  assert.equal(state.has('[data-download-dmg]'), false);
  assert.equal(state.has('[data-download-windows]'), false);
});
test('a partial desktop upload cannot mix versions or replace the static links', async () => {
  const partial = desktopRelease('0.1.0-beta.14');
  partial.assets.pop();
  const state = await run([partial]);
  assert.equal(state.has('[data-download-dmg]'), false);
  assert.equal(state.has('[data-download-windows]'), false);
  assert.equal(state.has('[data-download-windows-zip]'), false);
});
test('a checksum from another tag cannot validate a new APK', async () => {
  const latest = release('0.1.0-beta.6', 'sidecar');
  latest.assets[1].browser_download_url = release('0.1.0-beta.4', 'sidecar').assets[1].browser_download_url;
  const state = await run([latest]);
  assert.equal(state.has('[data-download-apk]'), false);
});
test('static desktop fallback pairs all three downloads with the same release', () => {
  const html = fs.readFileSync(path.join(root, 'docs/index.html'), 'utf8');
  const url = key => html.match(new RegExp('data-' + key + ' href="([^"]+)"'))[1];
  const tag = url('macos-release').split('/').pop();
  assert.equal(url('windows-release'), base + 'tag/' + tag);
  const desktop = desktopRelease(tag.slice('desktop-v'.length));
  ['download-dmg', 'download-windows', 'download-windows-zip', 'macos-checksums', 'windows-checksums']
    .forEach((key, index) => assert.equal(url(key), desktop.assets[Math.min(index, 3)].browser_download_url));
});
