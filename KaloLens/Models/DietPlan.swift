import Foundation

struct DietPlanBundle: Codable {
    let brackets: [CalorieBracket]
    let antiBuncitGuides: [AntiBuncitGuide]
    let smartSwaps: [SmartSwap]

    enum CodingKeys: String, CodingKey {
        case brackets
        case antiBuncitGuides = "anti_buncit_guides"
        case smartSwaps = "smart_swaps"
    }
}

struct CalorieBracket: Identifiable, Codable, Hashable {
    var id: Int { targetCalories }
    let targetCalories: Int
    let label: String
    let portionGuide: String
    let macroSummary: MacroSummary
    let days: [DietDay]

    enum CodingKeys: String, CodingKey {
        case targetCalories = "target_calories"
        case label
        case portionGuide = "portion_guide"
        case macroSummary = "macro_summary"
        case days
    }
}

struct MacroSummary: Codable, Hashable {
    let proteinG: Int
    let carbsG: Int
    let fatG: Int
    let fiberG: Int

    enum CodingKeys: String, CodingKey {
        case proteinG = "protein_g"
        case carbsG = "carbs_g"
        case fatG = "fat_g"
        case fiberG = "fiber_g"
    }
}

struct DietDay: Identifiable, Codable, Hashable {
    var id: Int { day }
    let day: Int
    let theme: String
    let totalCalories: Int
    let meals: [DietMeal]

    enum CodingKeys: String, CodingKey {
        case day
        case theme
        case totalCalories = "total_calories"
        case meals
    }
}

struct DietMeal: Identifiable, Codable, Hashable {
    var id: String { "\(slot)-\(timeHint)" }
    let slot: String
    let timeHint: String
    let menu: String
    let calories: Int
    let proteinG: Int
    let fiberG: Int

    enum CodingKeys: String, CodingKey {
        case slot
        case timeHint = "time_hint"
        case menu
        case calories
        case proteinG = "protein_g"
        case fiberG = "fiber_g"
    }
}

struct AntiBuncitGuide: Identifiable, Codable, Hashable {
    let id: String
    let icon: String
    let title: String
    let summary: String
    let bullets: [String]
}

struct SmartSwap: Identifiable, Codable, Hashable {
    let id: String
    let avoidName: String
    let avoidKcal: Int
    let chooseName: String
    let chooseKcal: Int
    let savedKcal: Int
    let reason: String

    enum CodingKeys: String, CodingKey {
        case id
        case avoidName = "avoid_name"
        case avoidKcal = "avoid_kcal"
        case chooseName = "choose_name"
        case chooseKcal = "choose_kcal"
        case savedKcal = "saved_kcal"
        case reason
    }
}
