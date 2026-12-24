import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

const root = path.resolve(import.meta.dirname, "..");
const modelSrc = fs.readFileSync(path.join(root, "Model.js"), "utf8");
const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(modelSrc, sandbox);
const Model = sandbox;

// 1. Markup neutralization regression tests (Plugin UI Safety).
assert.equal(
  Model.plainText('<img src="https://example.invalid/tracker">MX Keys\nMini'),
  "img src=\"https://example.invalid/tracker\"MX Keys Mini"
);
assert.equal(Model.plainText("<b>Bad</b> & <script>alert(1)</script>"), "bBad/b scriptalert(1)/script");
assert.ok(!Model.plainText('<img src="x">').includes("<"));
assert.ok(!Model.plainText('<img src="x">').includes(">"));
assert.ok(Model.plainText("A".repeat(120), 20).length <= 20);

// 2. Address suffix and keyboard heuristics.
assert.equal(Model.addressSuffix("d9:fb:6b:91:18:b4"), "18:B4");
assert.equal(Model.isKeyboardDevice({ icon: "input-keyboard", name: "Unknown" }), true);
assert.equal(Model.isKeyboardDevice({ icon: "", name: "MX Keys Mini" }), true);
assert.equal(Model.isKeyboardDevice({ icon: "audio-headset", name: "Studio Headphones" }), false);

// 3. Deterministic BT-001 .. BT-009 evaluation.
const bt001 = Model.evaluateKeyboard(false, false, null);
assert.equal(bt001.code, "BT-001");

const bt002 = Model.evaluateKeyboard(true, false, null);
assert.equal(bt002.code, "BT-002");

const bt004 = Model.evaluateKeyboard(true, true, {
  paired: false, bonded: "false", trusted: true, connected: false, pairing: false
});
assert.equal(bt004.code, "BT-004");
assert.equal(bt004.tone, "warning");
assert.equal(bt004.action, "rescue");

const bt005 = Model.evaluateKeyboard(true, true, {
  paired: true, bonded: "true", trusted: true, connected: false, pairing: false
});
assert.equal(bt005.code, "BT-005");
assert.equal(bt005.action, "connect");

const bt006 = Model.evaluateKeyboard(true, true, {
  paired: true, bonded: "true", trusted: true, connected: true, pairing: false
});
assert.equal(bt006.code, "BT-006");
assert.equal(bt006.tone, "ok");

const bt009 = Model.evaluateKeyboard(true, true, {
  paired: false, bonded: "true", trusted: true, connected: false, pairing: false
});
assert.equal(bt009.code, "BT-009");

// 4. Multi-channel keyboard projection & sorting (BT-004 surfaced first, non-keyboards hidden by default).
const demo = Model.demoSnapshot("bt004");
const kbdOnly = Model.buildRows(true, true, demo.devices, false);
assert.equal(kbdOnly.rows.length, 2);
assert.equal(kbdOnly.hiddenCount, 1);
assert.equal(kbdOnly.rows[0].ruleCode, "BT-004");
assert.equal(kbdOnly.rows[0].suffix, "18:B4");
assert.equal(kbdOnly.rows[1].ruleCode, "BT-006");

const summary = Model.summarizeBar(true, true, kbdOnly.rows);
assert.equal(summary.urgent, true);
assert.equal(summary.warningCount, 1);
assert.equal(summary.connectedCount, 1);

// 5. Catalog parity across all shipped i18n/*.json files.
const i18nDir = path.join(root, "i18n");
const en = JSON.parse(fs.readFileSync(path.join(i18nDir, "en.json"), "utf8"));
const enKeys = Object.keys(en).sort();
for (const file of fs.readdirSync(i18nDir).filter((f) => f.endsWith(".json"))) {
  const cat = JSON.parse(fs.readFileSync(path.join(i18nDir, file), "utf8"));
  assert.deepEqual(Object.keys(cat).sort(), enKeys, `${file} keys must match en.json`);
}

console.log("All omablu-plugin model, safety, and i18n tests passed.");
