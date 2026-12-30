import XCTest
@testable import KaloLens

final class KaloLensTests: XCTestCase {

    private var appBundle: Bundle {
        Bundle(for: SessionStore.self)
    }

    func testStaticJSONDatasetsLoadCleanly() {
        let foods = StaticCatalogLoader.loadFoods(from: appBundle)
        let diets = StaticCatalogLoader.loadDietPlans(from: appBundle)
        let ref = StaticCatalogLoader.loadIdealWeightReference(from: appBundle)

        XCTAssertGreaterThanOrEqual(foods.count, 80, "Katalog makanan Indonesia minimal 80 entri")
        XCTAssertNotNil(diets, "diet_plans_static.json harus valid")
        XCTAssertEqual(diets?.brackets.count, 6, "Harus ada 6 bracket kalori (1300-2300)")
        XCTAssertNotNil(ref, "ideal_weight_reference.json harus valid")
        XCTAssertEqual(ref?.akg2019Reference.count, 8, "Harus ada 8 kelompok umur AKG 2019")
    }

    func testDietPlanBracketsWithinFivePercentTolerance() throws {
        let diets = try XCTUnwrap(StaticCatalogLoader.loadDietPlans(from: appBundle))
        for bracket in diets.brackets {
            XCTAssertEqual(bracket.days.count, 7, "Bracket \(bracket.targetCalories) harus punya 7 hari")
            for day in bracket.days {
                XCTAssertEqual(day.meals.count, 4, "Setiap hari harus punya 4 slot makan")
                let sum = day.meals.reduce(0) { $0 + $1.calories }
                let diff = abs(Double(sum - bracket.targetCalories))
                XCTAssertLessThanOrEqual(diff, Double(bracket.targetCalories) * 0.05,
                                         "Hari \(day.day) bracket \(bracket.targetCalories) di luar toleransi ±5%")
            }
        }
    }

    func testSixClinicalProfilesAndAgeGuardrails() {
        let ref = StaticCatalogLoader.loadIdealWeightReference(from: appBundle)

        // 1. Remaja 16 tahun -> Growth mode (no aggressive deficit)
        let teen = UserProfile(sex: .male, age: 16, heightCm: 168, weightKg: 65, waistCm: 80, activity: .moderate, goal: .antiBellyModerate)
        let teenEval = NutritionCalculator.evaluate(profile: teen, reference: ref)
        XCTAssertEqual(teenEval.ageMode, .growthTeen)
        XCTAssertEqual(teenEval.targetCalories, Int((teenEval.tdee / 10.0).rounded() * 10.0))

        // 2. Pria Dewasa 30 tahun dengan perut buncit (lingkar perut 96 cm)
        let adultMale = UserProfile(sex: .male, age: 30, heightCm: 170, weightKg: 80, waistCm: 96, activity: .light, goal: .antiBellyModerate)
        let maleEval = NutritionCalculator.evaluate(profile: adultMale, reference: ref)
        XCTAssertEqual(maleEval.ageMode, .adult)
        XCTAssertEqual(maleEval.isHighVisceralRisk, true)
        XCTAssertEqual(maleEval.brocaIdealKg, 63.0, accuracy: 0.1)
        XCTAssertGreaterThanOrEqual(maleEval.targetCalories, 1500)

        // 3. Wanita Dewasa 28 tahun kecil (uji safety floor 1200 kkal)
        let smallFemale = UserProfile(sex: .female, age: 28, heightCm: 150, weightKg: 46, waistCm: 70, activity: .sedentary, goal: .antiBellyModerate)
        let femaleEval = NutritionCalculator.evaluate(profile: smallFemale, reference: ref)
        XCTAssertGreaterThanOrEqual(femaleEval.targetCalories, 1200)
        XCTAssertEqual(femaleEval.isHighVisceralRisk, false)

        // 4. Pria 52 tahun (Gallagher 40-59: 11-21%)
        let midMale = UserProfile(sex: .male, age: 52, heightCm: 172, weightKg: 78, waistCm: 91, activity: .light, goal: .mildDeficit)
        let midEval = NutritionCalculator.evaluate(profile: midMale, reference: ref)
        XCTAssertEqual(midEval.healthyBodyFatRange.minPct, 11)
        XCTAssertEqual(midEval.healthyBodyFatRange.maxPct, 21)

        // 5. Lansia 70 tahun -> Elderly mode (IMT optimal 23.0 - 27.0)
        let elderly = UserProfile(sex: .female, age: 70, heightCm: 157, weightKg: 60, waistCm: 78, activity: .light, goal: .antiBellyModerate)
        let elderlyEval = NutritionCalculator.evaluate(profile: elderly, reference: ref)
        XCTAssertEqual(elderlyEval.ageMode, .elderly)
        XCTAssertEqual(elderlyEval.bmiStatusWHO, "Optimal Lansia")

        // 6. Underweight -> Guardrail menonaktifkan defisit
        let underweight = UserProfile(sex: .male, age: 25, heightCm: 175, weightKg: 50, waistCm: 68, activity: .light, goal: .antiBellyModerate)
        let uwEval = NutritionCalculator.evaluate(profile: underweight, reference: ref)
        XCTAssertTrue(uwEval.isUnderweightGuardActive)
    }

    func testDeterministicBellyFatRatingAndPortionScaling() {
        XCTAssertEqual(BellyFatRating.evaluate(calories: 195, proteinG: 31, fatG: 5.2, fiberG: 0.4, sugarG: 3, sodiumMg: 380), .green)
        XCTAssertEqual(BellyFatRating.evaluate(calories: 720, proteinG: 26, fatG: 34, fiberG: 3.5, sugarG: 5, sodiumMg: 1150), .red)
        XCTAssertEqual(BellyFatRating.evaluate(calories: 260, proteinG: 5.5, fatG: 10.5, fiberG: 0, sugarG: 28, sodiumMg: 110), .red)

        let foods = StaticCatalogLoader.loadFoods(from: appBundle)
        if let ayam = foods.first(where: { $0.id == "ayam_bakar_dada" }) {
            let scaled = ayam.scaled(by: 1.5)
            XCTAssertEqual(scaled.calories, ayam.calories * 1.5, accuracy: 0.01)
            XCTAssertEqual(scaled.proteinG, ayam.proteinG * 1.5, accuracy: 0.01)
        }
    }

    func testZeroDatabaseSandboxCompliance() {
        let fm = FileManager.default
        let dirs = [
            fm.urls(for: .documentDirectory, in: .userDomainMask).first,
            fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        ].compactMap { $0 }

        for dir in dirs {
            if let files = try? fm.contentsOfDirectory(atPath: dir.path) {
                let dbFiles = files.filter { $0.hasSuffix(".sqlite") || $0.hasSuffix(".db") || $0.hasSuffix(".realm") }
                XCTAssertTrue(dbFiles.isEmpty, "Tidak boleh ada file database di sandbox: \(dbFiles)")
            }
        }
    }

    @MainActor
    func testV14HolisticScoreHydrationAndFastingInRAM() {
        let store = SessionStore(bundle: appBundle)
        let baseScore = store.antiBuncitScore()
        XCTAssertGreaterThanOrEqual(baseScore, 0)
        XCTAssertLessThanOrEqual(baseScore, 100)

        // Add hydration in RAM
        store.addWater(liters: 1.0)
        XCTAssertEqual(store.waterConsumedLiters, 1.0, accuracy: 0.001)
        let afterWaterScore = store.antiBuncitScore()
        XCTAssertGreaterThan(afterWaterScore, baseScore)

        // Start 16:8 fasting in RAM and verify metabolic stages
        store.fastingPlan = .plan16_8
        store.toggleFasting()
        XCTAssertTrue(store.isFasting)
        let start = store.fastingStartDate ?? Date()
        XCTAssertTrue(store.fastingStageTitle(at: start.addingTimeInterval(2 * 3600)).contains("Fase 1"))
        XCTAssertTrue(store.fastingStageTitle(at: start.addingTimeInterval(13 * 3600)).contains("Fase 3"))

        // Reset session clears all RAM state cleanly
        store.resetSession()
        XCTAssertEqual(store.waterConsumedLiters, 0.0, accuracy: 0.001)
        XCTAssertFalse(store.isFasting)
        XCTAssertTrue(store.sessionMeals.isEmpty)
    }
}
