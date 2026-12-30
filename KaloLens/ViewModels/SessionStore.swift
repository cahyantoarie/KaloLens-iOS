import SwiftUI
import UIKit

/// Intermittent fasting / eating window presets (100% Ephemeral RAM)
enum FastingPlan: Int, CaseIterable, Identifiable {
    case plan12_12 = 12
    case plan14_10 = 14
    case plan16_8 = 16

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .plan12_12: return "12:12"
        case .plan14_10: return "14:10"
        case .plan16_8: return "16:8"
        }
    }

    var subtitleID: String {
        switch self {
        case .plan12_12: return "Pemula (12j puasa)"
        case .plan14_10: return "Ramah Lambung (14j)"
        case .plan16_8: return "Anti-Buncit (16j)"
        }
    }

    var targetDurationSeconds: TimeInterval {
        TimeInterval(rawValue * 3600)
    }
}

/// 100% Ephemeral In-Memory Session Store (v1.4).
/// Zero CoreData, Zero SwiftData, Zero SQLite, Zero UserDefaults persistence.
@MainActor
final class SessionStore: ObservableObject {
    // Static read-only assets loaded from .ipa bundle
    let foodCatalog: [FoodItem]
    let dietBundle: DietPlanBundle?
    let idealWeightReference: IdealWeightReference?
    let analyzer = FoodVisionAnalyzer()

    // Ephemeral user state (lives only in RAM)
    @Published var profile: UserProfile = UserProfile() {
        didSet {
            let eval = NutritionCalculator.evaluate(profile: profile, reference: idealWeightReference)
            evaluation = eval
            if !manualBracketOverride {
                selectedBracketCalories = NutritionCalculator.nearestBracketCalories(for: eval.targetCalories)
            }
        }
    }
    @Published private(set) var evaluation: NutritionEvaluation
    @Published var sessionMeals: [SessionMealEntry] = []
    @Published var selectedBracketCalories: Int = 1700
    @Published var manualBracketOverride: Bool = false

    // v1.4 Ephemeral Hydration & Fasting Window State (100% RAM)
    @Published var waterConsumedLiters: Double = 0.0
    @Published var fastingPlan: FastingPlan = .plan16_8
    @Published var fastingStartDate: Date? = nil

    // Optional Stateless Vision AI (BYOK) kept strictly in RAM for this session
    @Published var byokEnabled: Bool = false
    @Published var byokAPIKey: String = ""
    @Published var byokEndpointString: String = "https://api.openai.com/v1/chat/completions"

    init(bundle: Bundle = .main) {
        let foods = StaticCatalogLoader.loadFoods(from: bundle)
        let diets = StaticCatalogLoader.loadDietPlans(from: bundle)
        let ref = StaticCatalogLoader.loadIdealWeightReference(from: bundle)

        self.foodCatalog = foods
        self.dietBundle = diets
        self.idealWeightReference = ref

        let defaultProfile = UserProfile()
        let initialEval = NutritionCalculator.evaluate(profile: defaultProfile, reference: ref)
        self.profile = defaultProfile
        self.evaluation = initialEval
        self.selectedBracketCalories = NutritionCalculator.nearestBracketCalories(for: initialEval.targetCalories)
    }

    // MARK: - Ephemeral Session Totals
    var totalCaloriesConsumed: Int {
        Int(sessionMeals.reduce(0) { $0 + $1.nutrition.calories }.rounded())
    }

    var remainingCalories: Int {
        evaluation.targetCalories - totalCaloriesConsumed
    }

    var calorieProgress: Double {
        guard evaluation.targetCalories > 0 else { return 0 }
        return min(1.0, Double(totalCaloriesConsumed) / Double(evaluation.targetCalories))
    }

    var totalProteinG: Double { sessionMeals.reduce(0) { $0 + $1.nutrition.proteinG } }
    var totalCarbsG: Double { sessionMeals.reduce(0) { $0 + $1.nutrition.carbsG } }
    var totalFatG: Double { sessionMeals.reduce(0) { $0 + $1.nutrition.fatG } }
    var totalFiberG: Double { sessionMeals.reduce(0) { $0 + $1.nutrition.fiberG } }
    var totalSugarG: Double { sessionMeals.reduce(0) { $0 + $1.nutrition.sugarG } }

    var waterProgress: Double {
        guard evaluation.waterTargetLiters > 0 else { return 0 }
        return min(1.0, waterConsumedLiters / evaluation.waterTargetLiters)
    }

    var isFasting: Bool { fastingStartDate != nil }

    func fastingElapsedSeconds(at now: Date = Date()) -> TimeInterval {
        guard let start = fastingStartDate else { return 0 }
        return max(0, now.timeIntervalSince(start))
    }

    func fastingRemainingSeconds(at now: Date = Date()) -> TimeInterval {
        max(0, fastingPlan.targetDurationSeconds - fastingElapsedSeconds(at: now))
    }

    func fastingProgress(at now: Date = Date()) -> Double {
        guard isFasting else { return 0 }
        return min(1.0, fastingElapsedSeconds(at: now) / fastingPlan.targetDurationSeconds)
    }

    func fastingStageTitle(at now: Date = Date()) -> String {
        guard isFasting else { return "Jendela Makan Aktif" }
        let hours = fastingElapsedSeconds(at: now) / 3600.0
        if hours < 4 { return "Fase 1 · Gula Darah Stabil" }
        if hours < 12 { return "Fase 2 · Insulin Menurun" }
        if hours < 16 { return "Fase 3 · Bakar Lemak Viseral" }
        return "Fase 4 · Pemulihan Sel Optimal"
    }

    /// Deterministic Holistic Anti-Buncit Score (0–100) inspired by Fastic Score (100% RAM)
    func antiBuncitScore(at now: Date = Date()) -> Int {
        // 1. Calorie adherence (30 pts)
        let calPoints: Double
        if totalCaloriesConsumed == 0 {
            calPoints = 18
        } else if totalCaloriesConsumed <= evaluation.targetCalories {
            calPoints = 30
        } else {
            let overRatio = Double(totalCaloriesConsumed - evaluation.targetCalories) / max(1, Double(evaluation.targetCalories))
            calPoints = max(5, 30.0 * (1.0 - overRatio * 1.5))
        }

        // 2. Protein & belly-friendly food quality (30 pts)
        let proteinRatio = min(1.0, totalProteinG / max(1, Double(evaluation.proteinTargetG)))
        let greenCount = sessionMeals.filter { $0.nutrition.rating == .green }.count
        let redCount = sessionMeals.filter { $0.nutrition.rating == .red }.count
        let qualityBase: Double = sessionMeals.isEmpty
            ? 15
            : max(4, min(15, 10 + Double(greenCount) * 3 - Double(redCount) * 4))
        let proteinPoints = proteinRatio * 15.0 + qualityBase

        // 3. Hydration progress (20 pts)
        let waterPoints = waterProgress * 20.0

        // 4. Eating window / fasting discipline (20 pts)
        let fastingPoints: Double = isFasting ? (10.0 + fastingProgress(at: now) * 10.0) : 8.0

        return min(100, max(0, Int((calPoints + proteinPoints + waterPoints + fastingPoints).rounded())))
    }

    func antiBuncitCoachingNote(at now: Date = Date()) -> String {
        let score = antiBuncitScore(at: now)
        if score >= 85 {
            return "Ritme anti-buncit sangat baik — pertahankan protein & hidrasi!"
        } else if score >= 65 {
            return "Langkah bagus! Tambah air minum atau menu tinggi protein untuk skor optimal."
        } else {
            return "Mulai tenang: catat air minum, scan piring Anda, atau aktifkan jendela makan."
        }
    }

    var activeBracket: CalorieBracket? {
        dietBundle?.brackets.first(where: { $0.targetCalories == selectedBracketCalories })
            ?? dietBundle?.brackets.first
    }

    // MARK: - Actions
    func addMeal(title: String, subtitle: String, nutrition: ScaledNutrition) {
        let entry = SessionMealEntry(timestamp: Date(), title: title, subtitle: subtitle, nutrition: nutrition)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            sessionMeals.insert(entry, at: 0)
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func removeMeal(at offsets: IndexSet) {
        withAnimation {
            sessionMeals.remove(atOffsets: offsets)
        }
    }

    func addWater(liters: Double) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            waterConsumedLiters = min(6.0, waterConsumedLiters + liters)
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func subtractWater(liters: Double) {
        withAnimation(.easeInOut(duration: 0.2)) {
            waterConsumedLiters = max(0.0, waterConsumedLiters - liters)
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func toggleFasting() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            if fastingStartDate == nil {
                fastingStartDate = Date()
            } else {
                fastingStartDate = nil
            }
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func resetSession() {
        withAnimation(.easeInOut(duration: 0.25)) {
            sessionMeals.removeAll()
            waterConsumedLiters = 0.0
            fastingStartDate = nil
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func selectBracket(_ kcal: Int) {
        manualBracketOverride = true
        withAnimation(.easeInOut(duration: 0.2)) {
            selectedBracketCalories = kcal
        }
    }

    func formattedSessionSummary() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "id_ID")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        var lines: [String] = [
            "Ringkasan Sesi KaloLens v1.4 (\(formatter.string(from: Date())))",
            "----------------------------------------",
            "Skor Anti-Buncit: \(antiBuncitScore()) / 100 | Hidrasi: \(String(format: "%.2f", waterConsumedLiters)) / \(String(format: "%.1f", evaluation.waterTargetLiters)) L",
            "Target Harian: \(evaluation.targetCalories) kkal (\(profile.goal.rawValue))",
            "IMT: \(String(format: "%.1f", evaluation.bmi)) (\(evaluation.bmiStatusWHO)) | Berat Ideal: \(String(format: "%.1f", evaluation.idealWeightMinKg))-\(String(format: "%.1f", evaluation.idealWeightMaxKg)) kg",
            "Asupan Sesi Ini: \(totalCaloriesConsumed) kkal (Sisa: \(remainingCalories) kkal)",
            "Makro: Protein \(Int(totalProteinG))g | Karbo \(Int(totalCarbsG))g | Lemak \(Int(totalFatG))g | Serat \(Int(totalFiberG))g | Gula \(Int(totalSugarG))g",
            ""
        ]
        if sessionMeals.isEmpty {
            lines.append("Belum ada makanan yang dicatat pada sesi ini.")
        } else {
            lines.append("Daftar Makanan Sesi:")
            for (idx, meal) in sessionMeals.enumerated() {
                lines.append("\(idx + 1). \(meal.title) (\(meal.subtitle)) — \(Int(meal.nutrition.calories.rounded())) kkal [\(meal.nutrition.rating.shortLabel)]")
            }
        }
        lines.append("\n*Mode Statik Zero-DB: Disalin manual dari KaloLens.")
        return lines.joined(separator: "\n")
    }
}
