#!/usr/bin/env node
/**
 * KaloLens v1.4 Comprehensive Automated QA & Audit Suite
 * Covers: Static JSON integrity, 10 clinical/edge-case profiles, Belly-Fat scoring & portion/multi-item math,
 * Swift syntax & Zero-Database compliance, iOS build config, and v1.4 Calm Botanical Wellness features.
 */
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import vm from "node:vm";

const ROOT = "/home/antigravity/KaloLens";
const RES = path.join(ROOT, "KaloLens/Resources");
const SWIFT_DIR = path.join(ROOT, "KaloLens");
const PREVIEW_HTML = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/9cdc6406-0f23-4622-8263-13acc0b32fab/kalolens_ios_preview.html";

const results = [];
let passed = 0;
let failed = 0;

function test(id, category, name, fn) {
  const t0 = performance.now();
  try {
    fn();
    const ms = (performance.now() - t0).toFixed(1);
    console.log(`  [PASS] ${id} (${ms}ms) ${name}`);
    results.push({ id, category, name, status: "PASS", ms, error: null });
    passed++;
  } catch (err) {
    const ms = (performance.now() - t0).toFixed(1);
    console.error(`  [FAIL] ${id} (${ms}ms) ${name}\n         -> ${err.message}`);
    results.push({ id, category, name, status: "FAIL", ms, error: err.message });
    failed++;
  }
}

console.log("=== KaloLens v1.4 Comprehensive Automated QA Suite ===\n");

// ---------------------------------------------------------------------------
// 1. STATIC JSON DATASETS INTEGRITY
// ---------------------------------------------------------------------------
console.log("1. Dataset Statik JSON (Read-Only Bundle):");
const foods = JSON.parse(fs.readFileSync(path.join(RES, "foods_nutrition_id.json"), "utf8"));
const diets = JSON.parse(fs.readFileSync(path.join(RES, "diet_plans_static.json"), "utf8"));
const ibwRef = JSON.parse(fs.readFileSync(path.join(RES, "ideal_weight_reference.json"), "utf8"));

test("TC-DATA-01", "Data Statik", "foods_nutrition_id.json memuat >= 80 menu Indonesia unik tanpa null & kalori wajar", () => {
  assert.ok(Array.isArray(foods) && foods.length >= 80, `Jumlah makanan: ${foods.length}`);
  const ids = new Set();
  for (const f of foods) {
    assert.ok(f.id && !ids.has(f.id), `Duplicate/missing id: ${f.id}`);
    ids.add(f.id);
    assert.ok(f.name_id && f.category && f.serving_label && f.belly_fat_note && f.smart_swap, `Incomplete text on ${f.id}`);
    assert.ok(Array.isArray(f.ml_labels) && f.ml_labels.length >= 1, `Missing ml_labels on ${f.id}`);
    assert.ok(["green", "yellow", "red"].includes(f.belly_fat_rating), `Invalid rating on ${f.id}`);
    for (const k of ["serving_grams", "calories", "protein_g", "carbs_g", "fat_g", "fiber_g", "sugar_g", "sodium_mg"]) {
      assert.ok(typeof f[k] === "number" && Number.isFinite(f[k]) && f[k] >= 0, `Invalid ${k} on ${f.id}`);
    }
    // Sanity check: Atwater calories approx (4P + 4C + 9F) should not wildly contradict listed calories
    const estAtwater = f.protein_g * 4 + f.carbs_g * 4 + f.fat_g * 9;
    if (f.calories > 50) {
      assert.ok(Math.abs(f.calories - estAtwater) <= Math.max(95, f.calories * 0.35), `Macro-kcal drift on ${f.id}: cal=${f.calories}, est=${estAtwater.toFixed(1)}`);
    }
  }
});

test("TC-DATA-02", "Data Statik", "diet_plans_static.json lengkap 6 bracket (1300-2300) x 7 hari x 4 slot dalam toleransi ±5%", () => {
  assert.equal(diets.brackets.length, 6);
  const expectedTargets = [1300, 1500, 1700, 1900, 2100, 2300];
  diets.brackets.forEach((b, i) => {
    assert.equal(b.target_calories, expectedTargets[i]);
    assert.equal(b.days.length, 7);
    for (const d of b.days) {
      assert.equal(d.meals.length, 4);
      const sum = d.meals.reduce((acc, m) => acc + m.calories, 0);
      assert.equal(sum, d.total_calories);
      assert.ok(Math.abs(sum - b.target_calories) <= b.target_calories * 0.05, `Bracket ${b.target_calories} Day ${d.day} sum=${sum}`);
      for (const m of d.meals) {
        assert.ok(m.slot && m.time_hint && m.menu && m.calories > 0 && m.protein_g > 0);
      }
    }
  });
});

test("TC-DATA-03", "Data Statik", "Panduan Anti-Buncit (>=4) & Smart Swaps (>=10) memiliki kalkulasi hemat kalori presisi", () => {
  assert.ok(diets.anti_buncit_guides.length >= 4);
  assert.ok(diets.smart_swaps.length >= 10);
  for (const s of diets.smart_swaps) {
    assert.equal(s.saved_kcal, s.avoid_kcal - s.choose_kcal, `Saved kcal mismatch on ${s.id}`);
    assert.ok(s.saved_kcal > 0, `Non-positive savings on ${s.id}`);
  }
});

test("TC-DATA-04", "Data Statik", "ideal_weight_reference.json valid 8 kelompok AKG 2019, WHO Asia, Kemenkes, Lansia & Gallagher", () => {
  assert.equal(ibwRef.akg_2019_reference.length, 8);
  assert.equal(ibwRef.waist_limit_cm.male, 90);
  assert.equal(ibwRef.waist_limit_cm.female, 80);
  assert.equal(ibwRef.whtr_ideal_max, 0.5);
  assert.equal(ibwRef.bmi_standards.adult_who_asia.normal_max, 22.9);
  assert.equal(ibwRef.bmi_standards.adult_kemenkes.normal_max, 25.0);
  assert.equal(ibwRef.bmi_standards.elderly_65_plus.optimal_min, 23.0);
  assert.equal(ibwRef.bmi_standards.elderly_65_plus.optimal_max, 27.0);
  assert.equal(ibwRef.body_fat_healthy_pct.male.length, 3);
  assert.equal(ibwRef.body_fat_healthy_pct.female.length, 3);
});

test("TC-DATA-05", "Data Statik", "Ukuran total seluruh aset JSON statik < 200 KB (ringan untuk .ipa)", () => {
  const totalBytes = ["foods_nutrition_id.json", "diet_plans_static.json", "ideal_weight_reference.json"]
    .reduce((acc, f) => acc + fs.statSync(path.join(RES, f)).size, 0);
  assert.ok(totalBytes < 200 * 1024, `Total JSON bytes too large: ${totalBytes}`);
});

// ---------------------------------------------------------------------------
// 2. CLINICAL CALCULATOR, AGE GUARDRAILS & EDGE CASES
// ---------------------------------------------------------------------------
console.log("\n2. Kalkulator Medis, Guardrail Usia & Edge Cases:");
const htmlText = fs.readFileSync(PREVIEW_HTML, "utf8");
const scriptMatch = htmlText.match(/<script>([\s\S]*?)<\/script>/);
assert.ok(scriptMatch, "Inline script not found in preview HTML");
const scriptBody = scriptMatch[1];
const pureSnippet = scriptBody.slice(0, scriptBody.indexOf("// ==================== RATING HELPERS"));
const sandbox = { Math, Number, String, Array, Set, Object, Date };
vm.createContext(sandbox);
vm.runInContext(pureSnippet + "\n;this.state = state; this.FOODS = FOODS;", sandbox);

test("TC-CALC-01", "Kalkulator Medis", "Remaja 16 th -> Mode Pertumbuhan (nonaktifkan defisit agresif)", () => {
  const ev = sandbox.computeProfileEval({ sex: "male", age: 16, height: 168, weight: 65, waist: 80, activity: 1.55, goal: "moderate" });
  assert.equal(ev.ageMode, "growth");
  assert.equal(ev.targetCalories, Math.round(ev.tdee / 10) * 10);
});

test("TC-CALC-02", "Kalkulator Medis", "Pria Dewasa 30 th (170cm, 80kg, perut 96cm) -> Risiko Viseral Tinggi & Broca 63.0 kg", () => {
  const ev = sandbox.computeProfileEval({ sex: "male", age: 30, height: 170, weight: 80, waist: 96, activity: 1.375, goal: "moderate" });
  assert.equal(ev.ageMode, "adult");
  assert.equal(ev.highVisceral, true);
  assert.ok(ev.whtr > 0.56);
  assert.equal(Number(ev.broca.toFixed(1)), 63.0);
  assert.equal(Number(ev.idealMin.toFixed(1)), 53.5);
  assert.equal(Number(ev.idealMax.toFixed(1)), 66.2);
  assert.ok(ev.targetCalories >= 1500);
});

test("TC-CALC-03", "Kalkulator Medis", "Wanita Dewasa Kecil 28 th (150cm, 46kg, sedentari) -> Safety Floor 1.200 kkal aktif", () => {
  const ev = sandbox.computeProfileEval({ sex: "female", age: 28, height: 150, weight: 46, waist: 70, activity: 1.2, goal: "moderate" });
  assert.equal(ev.ageMode, "adult");
  assert.equal(ev.safetyFloor, true);
  assert.equal(ev.targetCalories, 1200);
  assert.equal(ev.highVisceral, false);
});

test("TC-CALC-04", "Kalkulator Medis", "Pria Dewasa Kecil (155cm, 50kg, sedentari) -> Safety Floor 1.500 kkal & Broca TB<160 = 55kg", () => {
  const ev = sandbox.computeProfileEval({ sex: "male", age: 35, height: 155, weight: 50, waist: 74, activity: 1.2, goal: "moderate" });
  assert.equal(ev.safetyFloor, true);
  assert.equal(ev.targetCalories, 1500);
  assert.equal(Number(ev.broca.toFixed(1)), 55.0); // TB < 160 uses TB - 100
});

test("TC-CALC-05", "Kalkulator Medis", "Wanita TB < 150cm (145cm) -> Aturan khusus Broca = TB - 100 (45.0 kg)", () => {
  const ev = sandbox.computeProfileEval({ sex: "female", age: 30, height: 145, weight: 46, waist: 68, activity: 1.375, goal: "maintenance" });
  assert.equal(Number(ev.broca.toFixed(1)), 45.0);
});

test("TC-CALC-06", "Kalkulator Medis", "Pria 52 th -> Rentang Lemak Tubuh Sehat Gallagher 40-59 th (11%–21%)", () => {
  const ev = sandbox.computeProfileEval({ sex: "male", age: 52, height: 172, weight: 78, waist: 91, activity: 1.375, goal: "mild" });
  assert.equal(ev.bfRange, "11%–21%");
});

test("TC-CALC-07", "Kalkulator Medis", "Lansia 70 th (157cm, 60kg) -> Mode Lansia (IMT Optimal 23–27 & Proteksi Otot)", () => {
  const ev = sandbox.computeProfileEval({ sex: "female", age: 70, height: 157, weight: 60, waist: 78, activity: 1.375, goal: "moderate" });
  assert.equal(ev.ageMode, "elderly");
  assert.equal(ev.bmiStatusWHO, "Optimal Lansia");
  assert.equal(ev.bfRange, "24%–35%");
});

test("TC-CALC-08", "Kalkulator Medis", "Underweight (175cm, 50kg, IMT 16.3) -> Guardrail nonaktifkan defisit kalori", () => {
  const ev = sandbox.computeProfileEval({ sex: "male", age: 25, height: 175, weight: 50, waist: 68, activity: 1.375, goal: "moderate" });
  assert.equal(ev.isUnderweight, true);
  assert.equal(ev.targetCalories, Math.round(ev.tdee / 10) * 10);
});

test("TC-CALC-09", "Kalkulator Medis", "Anggaran kalori per waktu makan (25%/35%/10%/30%) jumlahnya ~100% target harian", () => {
  const ev = sandbox.computeProfileEval({ sex: "male", age: 30, height: 170, weight: 76, waist: 92, activity: 1.375, goal: "moderate" });
  const mealSum = ev.mealBudget.b + ev.mealBudget.l + ev.mealBudget.s + ev.mealBudget.d;
  assert.ok(Math.abs(mealSum - ev.targetCalories) <= 5, `Meal budget sum=${mealSum} vs target=${ev.targetCalories}`);
  assert.equal(Number(ev.waterLiters.toFixed(2)), 2.66); // 76 * 35ml = 2.66L
});

test("TC-SCORE-01", "Skor & Porsi", "Skor Deterministik Ramah Perut Buncit (Hijau / Kuning / Merah) & Multi-Item kombinasi", () => {
  assert.equal(sandbox.evalBellyRating(195, 31, 5.2, 0.4, 3, 380), "green");
  assert.equal(sandbox.evalBellyRating(720, 26, 34, 3.5, 5, 1150), "red");
  assert.equal(sandbox.evalBellyRating(260, 5.5, 10.5, 0, 28, 110), "red"); // >15g sugar
  assert.equal(sandbox.evalBellyRating(390, 8, 15, 2, 7, 1070), "red"); // >900mg sodium
  assert.equal(sandbox.evalBellyRating(245, 13, 20, 0.3, 0.8, 360), "yellow");
  // Multi-item: Ayam Bakar (195) + Nasi Putih (130) + Sayur Bayam (75) = 400 kkal, 37.2P, 6.3F, 4.2Fib, 5.6Sug, 662Na -> green!
  assert.equal(sandbox.evalBellyRating(400, 37.2, 6.3, 4.2, 5.6, 662), "green");
});

// ---------------------------------------------------------------------------
// 3. SWIFT CODEBASE STATIC AUDIT, ZERO-DB & BUILD CONFIG
// ---------------------------------------------------------------------------
console.log("\n3. Audit Kode Swift iOS, Kepatuhan Zero-DB & Build .ipa:");
function walkSwift(dir) {
  let out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out = out.concat(walkSwift(full));
    else if (entry.name.endsWith(".swift")) out.push(full);
  }
  return out;
}

const swiftFiles = walkSwift(SWIFT_DIR);
const testSwiftFiles = walkSwift(path.join(ROOT, "KaloLensTests"));

test("TC-SWIFT-01", "Audit Swift", "Seluruh 17 file Swift (16 app + 1 unit test) memiliki sintaks kurung/string seimbang", () => {
  assert.ok(swiftFiles.length >= 16, `Expected >=16 app Swift files, found ${swiftFiles.length}`);
  assert.ok(testSwiftFiles.length >= 1, "Unit test Swift file missing");
  for (const file of [...swiftFiles, ...testSwiftFiles]) {
    const src = fs.readFileSync(file, "utf8");
    const stack = [];
    let i = 0;
    while (i < src.length) {
      const ch = src[i];
      const next = src[i + 1];
      const inString = stack.length > 0 && stack[stack.length - 1] === "STR";
      if (!inString && ch === "/" && next === "/") { while (i < src.length && src[i] !== "\n") i++; continue; }
      if (!inString && ch === "/" && next === "*") { i += 2; while (i < src.length - 1 && !(src[i] === "*" && src[i + 1] === "/")) i++; i += 2; continue; }
      if (inString) {
        if (ch === "\\") { if (next === "(") { stack.push("INTERP"); i += 2; continue; } i += 2; continue; }
        if (ch === '"') stack.pop();
        i++; continue;
      }
      if (ch === '"') stack.push("STR");
      else if (ch === "{") stack.push("{");
      else if (ch === "}") assert.equal(stack.pop(), "{", `Unexpected '}' in ${path.basename(file)}@${i}`);
      else if (ch === "(") stack.push("(");
      else if (ch === ")") { const top = stack.pop(); assert.ok(top === "(" || top === "INTERP", `Unexpected ')' in ${path.basename(file)}@${i}`); }
      i++;
    }
    assert.equal(stack.length, 0, `Unclosed delimiter(s) in ${path.basename(file)}: ${stack.join(",")}`);
  }
});

test("TC-PRIV-01", "Zero-DB & Privasi", "0 import CoreData/SwiftData/SQLite/Realm & 0 tulis disk/UserDefaults/PhotoLibrary", () => {
  const forbidden = [
    /\bimport\s+CoreData\b/,
    /\bimport\s+SwiftData\b/,
    /\bimport\s+SQLite3?\b/,
    /\bimport\s+Realm\b/,
    /UserDefaults\.standard\.set/,
    /UIImageWriteToSavedPhotosAlbum/,
    /\.write\(to:/,
    /FileManager\.default\.createFile/
  ];
  for (const file of swiftFiles) {
    const src = fs.readFileSync(file, "utf8");
    for (const rx of forbidden) {
      assert.ok(!rx.test(src), `Pelanggaran Zero-DB di ${path.basename(file)}: ${rx}`);
    }
  }
});

test("TC-PRIV-02", "Zero-DB & Privasi", "Preview HTML tidak memakai localStorage / sessionStorage / indexedDB", () => {
  assert.ok(!/\blocalStorage\b|\bsessionStorage\b|\bindexedDB\b/.test(scriptBody), "Browser storage detected in Zero-DB preview");
});

test("TC-BUILD-01", "Konfigurasi .ipa", "Info.plist, project.yml, dan build-ipa.yml valid & lengkap untuk kompilasi iOS 16+", () => {
  const plist = fs.readFileSync(path.join(SWIFT_DIR, "Info.plist"), "utf8");
  assert.ok(plist.includes("NSCameraUsageDescription") && plist.includes("NSPhotoLibraryUsageDescription"));
  const proj = fs.readFileSync(path.join(ROOT, "project.yml"), "utf8");
  assert.ok(proj.includes('iOS: "16.0"') && proj.includes("KaloLensTests"));
  const ci = fs.readFileSync(path.join(ROOT, ".github/workflows/build-ipa.yml"), "utf8");
  assert.ok(ci.includes("KaloLens-unsigned.ipa") && ci.includes("xcodebuild test"));
});

test("TC-UI-01", "UI/UX v1.4", "Komponen Calm Botanical Wellness v1.4 lengkap di SwiftUI & sintaks JS Preview 100% bebas error", () => {
  new vm.Script(scriptBody);
  assert.ok(htmlText.includes("tailwindcss.min.js"));
  assert.ok(htmlText.includes("var(--background") && htmlText.includes("var(--card"));
  for (const id of [
    "bmiArcSvg", "macroRingsGrid", "scannerOverlay", "centerScanFab", "mealCardsList",
    "quickFilterGrid", "scannerIngredientStrip", "scoreArcProgress", "fourPillarsGrid",
    "waterModal", "fastingArcProgress", "toggleFastingBtn"
  ]) {
    assert.ok(htmlText.includes(id), `Preview element #${id} missing`);
  }
  const dsSwift = fs.readFileSync(path.join(SWIFT_DIR, "Components/MinimalDesignSystem.swift"), "utf8");
  for (const sym of [
    "KaloTheme", "EditorialHeader", "InlineMacroStrip", "MiniMacroRingTile", "SegmentedBMIGauge",
    "SquircleArcReticle", "DockedCenterFABTabBar", "HolisticScoreArcGauge", "PillarMiniRingButton", "FastingMilestoneRing"
  ]) {
    assert.ok(dsSwift.includes(sym), `SwiftUI symbol ${sym} missing`);
  }
  const targetSwift = fs.readFileSync(path.join(SWIFT_DIR, "Views/TargetAndSessionView.swift"), "utf8");
  assert.ok(targetSwift.includes("QuickWaterLogSheet"), "QuickWaterLogSheet missing in SwiftUI");
  const storeSwift = fs.readFileSync(path.join(SWIFT_DIR, "ViewModels/SessionStore.swift"), "utf8");
  assert.ok(storeSwift.includes("enum FastingPlan") && storeSwift.includes("func antiBuncitScore"), "v1.4 SessionStore symbols missing");
});

// ---------------------------------------------------------------------------
// 4. KALOLENS v1.4 FASTIC-INSPIRED FEATURE LOGIC & CSS COMPLIANCE
// ---------------------------------------------------------------------------
console.log("\n4. Validasi Fitur Baru KaloLens v1.4 (Skor Holistik, Hidrasi, Puasa & CSS):");

test("TC-V14-01", "Fitur v1.4", "Skor Anti-Buncit Holistik (0–100) responsif & monotonik saat makan sehat, minum air, & puasa", () => {
  const ev = sandbox.computeProfileEval(sandbox.state.profile);
  // Reset sandbox state
  sandbox.state.sessionMeals = [];
  sandbox.state.waterLiters = 0;
  sandbox.state.fastingActive = false;
  sandbox.state.fastingStartedAt = null;
  sandbox.state.fastingOffsetSec = 0;

  const base = sandbox.computeAntiBuncitScore(ev);
  assert.ok(base.score >= 0 && base.score <= 100, `Base score out of bounds: ${base.score}`);

  // Add green high-protein meal -> score must rise
  sandbox.state.sessionMeals.push({ cal: 195, pro: 31, rating: "green" });
  const afterMeal = sandbox.computeAntiBuncitScore(ev);
  assert.ok(afterMeal.score > base.score, `Expected score > ${base.score} after green meal, got ${afterMeal.score}`);

  // Add 1.5L water -> score must rise further
  sandbox.state.waterLiters = 1.5;
  const afterWater = sandbox.computeAntiBuncitScore(ev);
  assert.ok(afterWater.score > afterMeal.score, `Expected score > ${afterMeal.score} after water, got ${afterWater.score}`);

  // Start fasting (12h elapsed) -> score must rise further
  sandbox.state.fastingActive = true;
  sandbox.state.fastingStartedAt = Date.now();
  sandbox.state.fastingOffsetSec = 12 * 3600;
  const afterFast = sandbox.computeAntiBuncitScore(ev);
  assert.ok(afterFast.score > afterWater.score && afterFast.score <= 100, `Expected score > ${afterWater.score}, got ${afterFast.score}`);

  // Extreme calorie overage -> score must drop gracefully, stay >= 0
  sandbox.state.sessionMeals.push({ cal: 3500, pro: 10, rating: "red" }, { cal: 2000, pro: 5, rating: "red" });
  const over = sandbox.computeAntiBuncitScore(ev);
  assert.ok(over.score < afterFast.score && over.score >= 0, `Expected over-calorie drop, got ${over.score}`);
});

test("TC-V14-02", "Fitur v1.4", "Timer Puasa (12:12 / 14:10 / 16:8) & transisi 4 fase metabolisme + format jam HH:MM:SS", () => {
  sandbox.state.fastingPlanHours = 16;
  sandbox.state.fastingActive = false;
  assert.equal(sandbox.getFastingStats().stage, "Jendela Makan Aktif");
  assert.equal(sandbox.formatClock(16 * 3600), "16:00:00");
  assert.equal(sandbox.formatClock(3661), "01:01:01");

  sandbox.state.fastingActive = true;
  sandbox.state.fastingStartedAt = Date.now();
  sandbox.state.fastingOffsetSec = 2 * 3600;
  assert.ok(sandbox.getFastingStats().stage.includes("Fase 1"));
  sandbox.state.fastingOffsetSec = 8 * 3600;
  assert.ok(sandbox.getFastingStats().stage.includes("Fase 2"));
  sandbox.state.fastingOffsetSec = 13 * 3600;
  assert.ok(sandbox.getFastingStats().stage.includes("Fase 3"));
  sandbox.state.fastingOffsetSec = 16 * 3600 + 60;
  const done = sandbox.getFastingStats();
  assert.ok(done.stage.includes("Fase 4"));
  assert.equal(done.remaining, 0);
  assert.equal(done.progress, 1);
});

test("TC-V14-03", "Fitur v1.4", "Progres Hidrasi terhitung akurat terhadap target 35 ml x BB dan ter-clamp [0, 1]", () => {
  const ev = sandbox.computeProfileEval({ sex: "male", age: 30, height: 170, weight: 80, waist: 92, activity: 1.375, goal: "moderate" });
  assert.equal(Number(ev.waterLiters.toFixed(2)), 2.8);
  sandbox.state.waterLiters = 1.4;
  assert.equal(Number(sandbox.computeAntiBuncitScore(ev).waterProg.toFixed(2)), 0.5);
  sandbox.state.waterLiters = 5.0;
  assert.equal(sandbox.computeAntiBuncitScore(ev).waterProg, 1);
});

test("TC-V14-04", "Fitur v1.4", "Strip Chip Komponen Bahan Scanner valid untuk menu unggulan & fallback seluruh katalog", () => {
  for (const id of ["ayam_bakar_dada", "nasi_padang_rendang", "gado_gado", "es_kopi_susu_gula_aren"]) {
    const f = sandbox.FOODS.find(x => x.id === id);
    assert.ok(f, `Food ${id} missing in preview`);
    const chips = sandbox.getDetectedIngredients(f);
    assert.equal(chips.length, 4, `Expected 4 ingredient chips for ${id}`);
    chips.forEach(([emoji, label]) => {
      assert.ok(emoji && label && label.length > 1, `Invalid chip on ${id}`);
    });
  }
  // Generic fallback food
  const generic = sandbox.FOODS.find(x => x.id === "telur_rebus");
  const gChips = sandbox.getDetectedIngredients(generic);
  assert.equal(gChips.length, 4);
});

test("TC-V14-05", "CSS & Theming", "Preview HTML patuh aturan tema host (tanpa :root override), modal opaque, & inline SVG favicon", () => {
  const styleMatch = htmlText.match(/<style>([\s\S]*?)<\/style>/);
  assert.ok(styleMatch, "<style> block missing");
  assert.ok(!/:root\s*\{/.test(styleMatch[1]), "Forbidden :root color override found in <style>");
  assert.ok(styleMatch[1].includes(".modal-sheet") && styleMatch[1].includes("var(--background, #f6f8f7)"));
  assert.ok(styleMatch[1].includes(".bottom-dock-bar") && styleMatch[1].includes("var(--card, #ffffff)"));
  assert.ok(htmlText.includes('rel="icon" type="image/svg+xml" href="data:image/svg+xml'), "Inline SVG favicon missing");
});

console.log(`\n=== RINGKASAN AUTOMATED QA v1.4: ${passed} LULUS, ${failed} GAGAL (TOTAL ${passed + failed}) ===`);
fs.writeFileSync(
  "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/9cdc6406-0f23-4622-8263-13acc0b32fab/scratch/qa_unit_results.json",
  JSON.stringify({ version: "1.4", passed, failed, total: passed + failed, results }, null, 2)
);
process.exit(failed > 0 ? 1 : 0);
