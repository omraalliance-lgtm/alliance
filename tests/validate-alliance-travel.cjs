'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const html = fs.readFileSync('index.html', 'utf8');
const sw = fs.readFileSync('sw.js', 'utf8');
const offlineHtml = fs.readFileSync('alliance-offline-package/index.html', 'utf8');
const offlineSw = fs.readFileSync('alliance-offline-package/sw.js', 'utf8');
const manifest = JSON.parse(fs.readFileSync('manifest.webmanifest', 'utf8'));

const scripts = [];
let cursor = 0;
while ((cursor = html.indexOf('<script', cursor)) !== -1) {
  const start = html.indexOf('>', cursor);
  const end = html.indexOf('</script>', start);
  assert.ok(start !== -1 && end !== -1, 'Inline script tag must be closed');
  const source = html.slice(start + 1, end);
  if (source.trim()) scripts.push(source);
  cursor = end + 9;
}
assert.ok(scripts.length >= 3, 'Expected the app inline scripts to be present');
scripts.forEach((source, index) => new vm.Script(source, { filename: 'index.html:inline-script-' + (index + 1) }));
new vm.Script(sw, { filename: 'sw.js' });
new vm.Script(offlineSw, { filename: 'alliance-offline-package/sw.js' });

assert.equal((html.match(/[٠-٩۰-۹]/g) || []).length, 0, 'Arabic-Indic digits must not appear in the UI source');
assert.match(html, /function toDigits\(num\)[\s\S]{0,260}\['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'\]/, 'Arabic UI number formatter must output Western digits');
assert.equal((html.match(/renderStagePhoto\([1-5]\)/g) || []).length, 5, 'Each of the five Umrah stages must have its own photo');
assert.match(html, /alliance-travel-offline-v4/, 'Readiness check must use current offline cache version');
assert.match(sw, /alliance-travel-offline-v4/, 'Main service worker cache version must be current');
assert.match(offlineSw, /alliance-travel-offline-v4/, 'Offline package service worker cache version must be current');
assert.equal(offlineHtml, html, 'Offline package HTML must match the published app');
assert.equal(offlineSw, sw, 'Offline package service worker must match the published app');
assert.equal(manifest.lang, 'ar');
assert.equal(manifest.dir, 'rtl');

const quizBlock = (html.match(/var offlineQuizQuestions\s*=\s*\[([\s\S]*?)\n\s*\];/) || [])[1] || '';
const audioBlock = (html.match(/var offlineAudioItems\s*=\s*\[([\s\S]*?)\n\s*\];/) || [])[1] || '';
assert.ok((quizBlock.match(/\{q:/g) || []).length >= 20, 'Expected at least 20 quiz questions');
assert.ok((audioBlock.match(/\['/g) || []).length >= 30, 'Expected at least 30 audio texts');
assert.match(html, /assistantBuildQuestionIndex/);
assert.match(html, /function assistantNormalize/);

console.log('Alliance Travel static validation passed.');
console.log('Inline scripts:', scripts.length);
console.log('Quiz questions: 20+; audio texts: 30+; stage photos: 5; Western digits only.');
