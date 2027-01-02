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
assert.match(html, /alliance-travel-offline-v8/, 'Readiness check must use current offline cache version');
assert.match(sw, /alliance-travel-offline-v8/, 'Main service worker cache version must be current');
assert.match(sw, /upload\.wikimedia\.org/, 'Preparation photos must be eligible for offline caching');
assert.match(html, /Ablution_Kettle_1\.jpg[\s\S]*Perfume_Bottles\.JPG[\s\S]*Ihram_for_umrah\.JPG/, 'Preparation photos must be included in offline cache requests');
assert.match(html, /data-sw-cache-failed/, 'Offline cache acknowledgement must expose failed asset count');
assert.match(html, /صور المراحل المحفوظة/, 'Readiness screen must report the number of photos actually cached');
assert.match(html, /photoMatches\.filter\(Boolean\)\.length/, 'Readiness screen must count cached photos from Cache Storage');
assert.match(offlineSw, /alliance-travel-offline-v8/, 'Offline package service worker cache version must be current');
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
assert.match(html, /function assistantFindContext/);
assert.match(html, /class="prep-journey"/);
assert.equal((html.match(/class="prep-step /g) || []).length, 3, 'Stage 1 must have exactly three visual preparation accordions');
assert.match(html, /name="prep-journey-step" open/);
assert.match(html, /class="prep-image-slot"/);
assert.match(html, /class="prep-step check-row /, 'Checklist rows must retain the existing syncStage1UI hook');
assert.match(html, /\.stage-panel:has\(\.prep-journey\)>\.stage-photo\{display:none!important\}/, 'Hide the old stage photo only on the redesigned screen');
assert.match(html, /\.stage-panel:has\(\.prep-journey\)/);
assert.match(html, /function assistantQuestionIntent/);
assert.match(html, /intentAdjustment/);

// Exercise real local language normalization with representative Darija and Arabizi.
const normalizeMatch = html.match(/function assistantNormalize\(s\) \{([\s\S]*?)\n      \}\n      function assistantTokens/);
assert.ok(normalizeMatch, 'Expected the complete assistant normalizer');
const normalizeSandbox = {};
new vm.Script('function assistantNormalize(s) {' + normalizeMatch[1] + '\n}').runInNewContext(normalizeSandbox);
assert.match(normalizeSandbox.assistantNormalize('kifach nroh'), /كيف تنقل/);
assert.match(normalizeSandbox.assistantNormalize('rani t3ebt bezaf'), /راني تعب كثير/);
assert.match(normalizeSandbox.assistantNormalize('فاتني الميقات'), /تجاوز ميقات/);
assert.match(normalizeSandbox.assistantNormalize('نسيت عدد الاشواط'), /نسيان عدد الاشواط/);

// The context helper must retrieve the latest answerable topic, skipping unknown replies.
const contextMatch = html.match(/function assistantFindContext\(\) \{[\s\S]*?\n      \}/);
assert.ok(contextMatch, 'Expected assistant context retrieval');
const contextSandbox = { assistantHistory: [
  { q: 'كيف أبدأ الطواف؟', item: { stage: 2 }, stage: 2 },
  { q: 'سؤال غير معروف', item: null },
] };
new vm.Script(contextMatch[0] + '\nthis.foundContext = assistantFindContext();').runInNewContext(contextSandbox);
assert.equal(contextSandbox.foundContext.q, 'كيف أبدأ الطواف؟');

assert.match(html, /contextualFollow/);
assert.match(html, /assistantFindContext\(\)/);
assert.match(html, /ضياع المجموعة/);
assert.match(html, /نسيان عدد الاشواط/);
assert.match(html, /تجاوز الميقات/);
assert.match(html, /تعب شديد/);

// Distinguish the user's requested answer type to reduce near-topic false matches.
const intentMatch = html.match(/function assistantQuestionIntent\(value\) \{[\s\S]*?\n      \}/);
assert.ok(intentMatch, 'Expected question intent classifier');
const intentSandbox = { assistantNormalize: value => String(value || '').toLowerCase() };
new vm.Script(intentMatch[0] + '\nthis.questionIntent = assistantQuestionIntent;').runInNewContext(intentSandbox);
assert.equal(intentSandbox.questionIntent('قداه من شوط في الطواف'), 'count');
assert.equal(intentSandbox.questionIntent('وقتاش نبدا الطواف'), 'time');
assert.equal(intentSandbox.questionIntent('وين نلقى زمزم'), 'place');
assert.equal(intentSandbox.questionIntent('كيف نبدأ السعي'), 'method');
assert.equal(intentSandbox.questionIntent('هل يجوز لي كذا'), 'ruling');
assert.equal(intentSandbox.questionIntent('وش نقول في الطواف'), 'words');


// Stage meters must be driven by the five real Umrah progress states.
const meterFunction = (html.match(/function getStageMeterData\(\) \{([\s\S]*?)\n      \}/) || [])[1] || '';
assert.ok(meterFunction, 'Expected a stage meter data function');
assert.equal((meterFunction.match(/\{stage:[1-5],/g) || []).length, 5, 'Expected exactly five stage meter definitions');
for (const field of ['ihramChecklist', 'talbiyahCount', 'tawafRound', 'maqamPrayed', 'zamzamDrunk', 'saiLap', 'halqConfirmed', 'umrahCompleted']) {
  assert.ok(meterFunction.includes(field), 'Stage meters must read real progress field: ' + field);
}
const progressFunction = (html.match(/function updateProgressUI\(\) \{([\s\S]*?)\n      \}/) || [])[1] || '';
assert.match(progressFunction, /renderStageMeters\(meterData\)/, 'Progress refresh must render the five stage meters');

// FoldSend is a local UI animation; it must resolve through the local assistant.
const foldSendFunction = (html.match(/function assistantRunFoldSend\(question\)\s*\{([\s\S]*?)\n      \}/) || [])[1] || '';
assert.ok(foldSendFunction, 'Expected the FoldSend interaction');
for (const state of ["'fold'", "'wait'", "'fly'", "'done'", "'error'"]) {
  assert.ok(foldSendFunction.includes(state), 'FoldSend must include state ' + state);
}
assert.match(foldSendFunction, /assistantAnswer\(question\)/, 'FoldSend must call the local assistant');

console.log('Alliance Travel static validation passed.');
console.log('Inline scripts:', scripts.length);
console.log('Quiz questions: 20+; audio texts: 30+; stage photos: 5; Western digits only.');
