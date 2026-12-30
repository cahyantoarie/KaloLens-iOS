import Foundation

enum BiologicalSex: String, CaseIterable, Identifiable {
    case male = "Pria"
    case female = "Wanita"

    var id: String { rawValue }
    var safetyFloorCalories: Double { self == .male ? 1500 : 1200 }
    var waistLimitCm: Double { self == .male ? 90 : 80 }
}

enum ActivityLevel: String, CaseIterable, Identifiable {
    case sedentary = "Sedentari"
    case light = "Ringan"
    case moderate = "Sedang"
    case active = "Aktif"

    var id: String { rawValue }

    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        }
    }

    var descriptionID: String {
        switch self {
        case .sedentary: return "Banyak duduk / kerja meja"
        case .light: return "Jalan kaki / olahraga 1-2x/mg"
        case .moderate: return "Olahraga rutin 3-5x/mg"
        case .active: return "Aktivitas fisik berat / harian"
        }
    }
}

enum DietGoal: String, CaseIterable, Identifiable {
    case antiBellyModerate = "Kecilkan Perut"
    case mildDeficit = "Defisit Ringan"
    case maintenance = "Jaga Sehat"

    var id: String { rawValue }

    var subtitleID: String {
        switch self {
        case .antiBellyModerate: return "Defisit terukur 400-450 kkal"
        case .mildDeficit: return "Defisit halus 250 kkal"
        case .maintenance: return "Pertahankan berat & komposisi"
        }
    }
}

enum AgeAdaptiveMode: Equatable {
    case growthTeen     // < 19 tahun
    case adult          // 19 - 64 tahun
    case elderly        // >= 65 tahun

    var titleID: String {
        switch self {
        case .growthTeen: return "Mode Remaja / Pertumbuhan (<19 th)"
        case .adult: return "Mode Dewasa Optimal (19-64 th)"
        case .elderly: return "Mode Lansia Sehat (≥65 th)"
        }
    }

    var guidanceID: String {
        switch self {
        case .growthTeen:
            return "Usia pertumbuhan tidak dianjurkan defisit kalori ketat. Fokus pada gizi seimbang, protein cukup, dan batasi minuman manis/gorengan."
        case .adult:
            return "Menggunakan standar IMT WHO Asia-Pasifik (18.5-22.9) dan Kemenkes RI (18.5-25.0) untuk kontrol lemak viseral optimal."
        case .elderly:
            return "Rentang IMT optimal lansia bergeser ke 23.0-27.0 untuk melindungi massa otot (cegah sarkopenia). Fokus kecukupan protein & kontrol lingkar perut."
        }
    }
}

struct UserProfile: Equatable {
    var sex: BiologicalSex = .male
    var age: Int = 30
    var heightCm: Double = 170
    var weightKg: Double = 76
    var waistCm: Double? = 92
    var activity: ActivityLevel = .light
    var goal: DietGoal = .antiBellyModerate
}

struct MealBudget: Equatable {
    let breakfast: Int
    let lunch: Int
    let snack: Int
    let dinner: Int
}

struct NutritionEvaluation: Equatable {
    let bmr: Double
    let tdee: Double
    let targetCalories: Int
    let safetyFloorApplied: Bool
    let ageMode: AgeAdaptiveMode
    let isUnderweightGuardActive: Bool

    // Macros
    let proteinTargetG: Int
    let carbsTargetG: Int
    let fatTargetG: Int
    let fiberTargetG: Int
    let sugarLimitG: Int
    let sodiumLimitMg: Int
    let waterTargetLiters: Double
    let mealBudget: MealBudget

    // Ideal Body Weight & Composition
    let bmi: Double
    let bmiStatusWHO: String
    let bmiStatusKemenkes: String
    let idealWeightMinKg: Double
    let idealWeightMaxKg: Double
    let brocaIdealKg: Double
    let weightDeltaToIdealKg: Double // positive = excess above max, negative = below min, 0 = inside range

    // Visceral Fat / Belly
    let whtr: Double?
    let isHighVisceralRisk: Bool?
    let waistFeedback: String?

    // Body Fat & AKG
    let healthyBodyFatRange: BodyFatRange
    let akgGroupLabel: String
    let akgReferenceWeightKg: Double
    let akgReferenceHeightCm: Double
    let akgReferenceEnergyKcal: Int
}
