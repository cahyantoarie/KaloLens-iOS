import Foundation

struct IdealWeightReference: Codable {
    let bmiStandards: BMIStandards
    let waistLimitCm: WaistLimit
    let whtrIdealMax: Double
    let akg2019Reference: [AKGReferenceItem]
    let bodyFatHealthyPct: BodyFatBySex

    enum CodingKeys: String, CodingKey {
        case bmiStandards = "bmi_standards"
        case waistLimitCm = "waist_limit_cm"
        case whtrIdealMax = "whtr_ideal_max"
        case akg2019Reference = "akg_2019_reference"
        case bodyFatHealthyPct = "body_fat_healthy_pct"
    }
}

struct BMIStandards: Codable {
    let adultWhoAsia: WHOAsiaBMI
    let adultKemenkes: KemenkesBMI
    let elderly65Plus: ElderlyBMI

    enum CodingKeys: String, CodingKey {
        case adultWhoAsia = "adult_who_asia"
        case adultKemenkes = "adult_kemenkes"
        case elderly65Plus = "elderly_65_plus"
    }
}

struct WHOAsiaBMI: Codable {
    let underweightMax: Double
    let normalMin: Double
    let normalMax: Double
    let overweightMax: Double

    enum CodingKeys: String, CodingKey {
        case underweightMax = "underweight_max"
        case normalMin = "normal_min"
        case normalMax = "normal_max"
        case overweightMax = "overweight_max"
    }
}

struct KemenkesBMI: Codable {
    let severeUnderweightMax: Double
    let underweightMax: Double
    let normalMin: Double
    let normalMax: Double
    let overweightMax: Double

    enum CodingKeys: String, CodingKey {
        case severeUnderweightMax = "severe_underweight_max"
        case underweightMax = "underweight_max"
        case normalMin = "normal_min"
        case normalMax = "normal_max"
        case overweightMax = "overweight_max"
    }
}

struct ElderlyBMI: Codable {
    let optimalMin: Double
    let optimalMax: Double

    enum CodingKeys: String, CodingKey {
        case optimalMin = "optimal_min"
        case optimalMax = "optimal_max"
    }
}

struct WaistLimit: Codable {
    let male: Double
    let female: Double
}

struct AKGReferenceItem: Identifiable, Codable {
    var id: String { ageGroup }
    let ageGroup: String
    let ageMin: Int
    let ageMax: Int
    let male: AKGMetrics
    let female: AKGMetrics
    let appMode: String
    let note: String

    enum CodingKeys: String, CodingKey {
        case ageGroup = "age_group"
        case ageMin = "age_min"
        case ageMax = "age_max"
        case male
        case female
        case appMode = "app_mode"
        case note
    }
}

struct AKGMetrics: Codable {
    let weightKg: Double
    let heightCm: Double
    let energyKcal: Int

    enum CodingKeys: String, CodingKey {
        case weightKg = "weight_kg"
        case heightCm = "height_cm"
        case energyKcal = "energy_kcal"
    }
}

struct BodyFatBySex: Codable {
    let male: [BodyFatRange]
    let female: [BodyFatRange]
}

struct BodyFatRange: Codable, Equatable {
    let ageMin: Int
    let ageMax: Int
    let minPct: Int
    let maxPct: Int

    enum CodingKeys: String, CodingKey {
        case ageMin = "age_min"
        case ageMax = "age_max"
        case minPct = "min_pct"
        case maxPct = "max_pct"
    }
}
