import SwiftUI

enum BellyFatRating: String, Codable, CaseIterable {
    case green
    case yellow
    case red

    var labelID: String {
        switch self {
        case .green: return "Ramah Perut Buncit"
        case .yellow: return "Wajar • Kontrol Porsi"
        case .red: return "Waspada Pemicu Buncit"
        }
    }

    var shortLabel: String {
        switch self {
        case .green: return "Ramah"
        case .yellow: return "Kontrol Porsi"
        case .red: return "Waspada"
        }
    }

    var iconName: String {
        switch self {
        case .green: return "checkmark.seal.fill"
        case .yellow: return "exclamationmark.circle.fill"
        case .red: return "flame.fill"
        }
    }

    var color: Color {
        switch self {
        case .green: return Color(red: 0.086, green: 0.639, blue: 0.290)  // #16A34A
        case .yellow: return Color(red: 0.851, green: 0.467, blue: 0.024) // #D97706
        case .red: return Color(red: 0.863, green: 0.149, blue: 0.149)    // #DC2626
        }
    }

    /// Deterministic Belly-Fat Rating rule per PRD Section 10.5
    static func evaluate(
        calories: Double,
        proteinG: Double,
        fatG: Double,
        fiberG: Double,
        sugarG: Double,
        sodiumMg: Double
    ) -> BellyFatRating {
        if calories > 550 || sugarG > 15 || fatG > 25 || sodiumMg > 900 {
            return .red
        }
        if calories <= 400 && sugarG <= 8 && (proteinG >= 15 || fiberG >= 5) && fatG <= 14 {
            return .green
        }
        return .yellow
    }
}

struct FoodItem: Identifiable, Codable, Hashable {
    let id: String
    let mlLabels: [String]
    let nameID: String
    let category: String
    let servingLabel: String
    let servingGrams: Double
    let calories: Double
    let proteinG: Double
    let carbsG: Double
    let fatG: Double
    let fiberG: Double
    let sugarG: Double
    let sodiumMg: Double
    let bellyFatRating: BellyFatRating
    let bellyFatNote: String
    let smartSwap: String

    enum CodingKeys: String, CodingKey {
        case id
        case mlLabels = "ml_labels"
        case nameID = "name_id"
        case category
        case servingLabel = "serving_label"
        case servingGrams = "serving_grams"
        case calories
        case proteinG = "protein_g"
        case carbsG = "carbs_g"
        case fatG = "fat_g"
        case fiberG = "fiber_g"
        case sugarG = "sugar_g"
        case sodiumMg = "sodium_mg"
        case bellyFatRating = "belly_fat_rating"
        case bellyFatNote = "belly_fat_note"
        case smartSwap = "smart_swap"
    }

    func scaled(by multiplier: Double) -> ScaledNutrition {
        let factor = max(0.25, multiplier)
        let cal = calories * factor
        let pro = proteinG * factor
        let carb = carbsG * factor
        let fat = fatG * factor
        let fib = fiberG * factor
        let sug = sugarG * factor
        let sod = sodiumMg * factor
        let rating: BellyFatRating = abs(factor - 1.0) < 0.01
            ? bellyFatRating
            : BellyFatRating.evaluate(
                calories: cal,
                proteinG: pro,
                fatG: fat,
                fiberG: fib,
                sugarG: sug,
                sodiumMg: sod
            )
        return ScaledNutrition(
            calories: cal,
            proteinG: pro,
            carbsG: carb,
            fatG: fat,
            fiberG: fib,
            sugarG: sug,
            sodiumMg: sod,
            grams: servingGrams * factor,
            rating: rating
        )
    }
}

struct ScaledNutrition: Equatable {
    let calories: Double
    let proteinG: Double
    let carbsG: Double
    let fatG: Double
    let fiberG: Double
    let sugarG: Double
    let sodiumMg: Double
    let grams: Double
    let rating: BellyFatRating

    static func combine(_ items: [ScaledNutrition]) -> ScaledNutrition {
        let cal = items.reduce(0) { $0 + $1.calories }
        let pro = items.reduce(0) { $0 + $1.proteinG }
        let carb = items.reduce(0) { $0 + $1.carbsG }
        let fat = items.reduce(0) { $0 + $1.fatG }
        let fib = items.reduce(0) { $0 + $1.fiberG }
        let sug = items.reduce(0) { $0 + $1.sugarG }
        let sod = items.reduce(0) { $0 + $1.sodiumMg }
        let grams = items.reduce(0) { $0 + $1.grams }
        let rating = BellyFatRating.evaluate(
            calories: cal,
            proteinG: pro,
            fatG: fat,
            fiberG: fib,
            sugarG: sug,
            sodiumMg: sod
        )
        return ScaledNutrition(
            calories: cal,
            proteinG: pro,
            carbsG: carb,
            fatG: fat,
            fiberG: fib,
            sugarG: sug,
            sodiumMg: sod,
            grams: grams,
            rating: rating
        )
    }
}

struct FoodPrediction: Identifiable, Hashable {
    let id = UUID()
    let food: FoodItem
    let confidence: Double // 0.0 ... 1.0
}

struct SessionMealEntry: Identifiable {
    let id = UUID()
    let timestamp: Date
    let title: String
    let subtitle: String
    let nutrition: ScaledNutrition
}
