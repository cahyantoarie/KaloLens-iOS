import Foundation

enum NutritionCalculator {
    /// Evaluates full clinical metrics (BMR, TDEE, safe deficit, age-adaptive IBW, WHtR, Gallagher body fat).
    static func evaluate(profile: UserProfile, reference: IdealWeightReference?) -> NutritionEvaluation {
        let clampedAge = max(13, min(100, profile.age))
        let clampedHeight = max(120, min(220, profile.heightCm))
        let clampedWeight = max(35, min(220, profile.weightKg))

        // 1. Mifflin-St Jeor BMR
        let baseBMR = (10.0 * clampedWeight) + (6.25 * clampedHeight) - (5.0 * Double(clampedAge))
        let bmr = profile.sex == .male ? (baseBMR + 5.0) : (baseBMR - 161.0)
        let tdee = bmr * profile.activity.multiplier

        // 2. Age-Adaptive Mode
        let ageMode: AgeAdaptiveMode
        if clampedAge < 19 {
            ageMode = .growthTeen
        } else if clampedAge >= 65 {
            ageMode = .elderly
        } else {
            ageMode = .adult
        }

        // 3. BMI & Ideal Weight Ranges
        let heightM = clampedHeight / 100.0
        let heightM2 = heightM * heightM
        let bmi = clampedWeight / heightM2

        let whoMinKg = 18.5 * heightM2
        let whoMaxKg = 22.9 * heightM2
        let elderlyMinKg = 23.0 * heightM2
        let elderlyMaxKg = 27.0 * heightM2

        let idealMinKg = (ageMode == .elderly) ? elderlyMinKg : whoMinKg
        let idealMaxKg = (ageMode == .elderly) ? elderlyMaxKg : whoMaxKg

        // Broca Modified (Indonesia standard with short-stature safety rule)
        let brocaBase = clampedHeight - 100.0
        let brocaIdealKg: Double
        if profile.sex == .male {
            brocaIdealKg = clampedHeight < 160 ? brocaBase : brocaBase * 0.90
        } else {
            brocaIdealKg = clampedHeight < 150 ? brocaBase : brocaBase * 0.85
        }

        let deltaToIdeal: Double
        if clampedWeight > idealMaxKg {
            deltaToIdeal = clampedWeight - idealMaxKg
        } else if clampedWeight < idealMinKg {
            deltaToIdeal = clampedWeight - idealMinKg
        } else {
            deltaToIdeal = 0
        }

        let bmiStatusWHO: String
        if ageMode == .elderly {
            if bmi < 23.0 { bmiStatusWHO = "Terlalu Rendah (Risiko Sarkopenia)" }
            else if bmi <= 27.0 { bmiStatusWHO = "Optimal Lansia" }
            else if bmi <= 29.9 { bmiStatusWHO = "Berlebih Ringan" }
            else { bmiStatusWHO = "Obesitas" }
        } else {
            if bmi < 18.5 { bmiStatusWHO = "Kurus (Underweight)" }
            else if bmi <= 22.9 { bmiStatusWHO = "Ideal (WHO Asia)" }
            else if bmi <= 24.9 { bmiStatusWHO = "Berisiko / Gemuk" }
            else { bmiStatusWHO = "Obesitas (WHO Asia)" }
        }

        let bmiStatusKemenkes: String
        if bmi < 17.0 { bmiStatusKemenkes = "Sangat Kurus" }
        else if bmi < 18.5 { bmiStatusKemenkes = "Kurus" }
        else if bmi <= 25.0 { bmiStatusKemenkes = "Normal (Kemenkes)" }
        else if bmi <= 27.0 { bmiStatusKemenkes = "Gemuk" }
        else { bmiStatusKemenkes = "Obesitas" }

        // 4. Safe Calorie Target with Age & Underweight Guardrails
        let isUnderweight = (ageMode == .elderly) ? (bmi < 23.0) : (bmi < 18.5)
        var rawTarget: Double
        if ageMode == .growthTeen || isUnderweight {
            // Protect growth in teens and avoid deficit if already underweight
            rawTarget = tdee
        } else if ageMode == .elderly && bmi <= 27.0 {
            // Protect muscle mass in elderly with healthy BMI
            rawTarget = profile.goal == .maintenance ? tdee : (tdee - 150.0)
        } else {
            switch profile.goal {
            case .antiBellyModerate:
                let twentyPct = tdee * 0.20
                let deficit = min(450.0, twentyPct)
                rawTarget = tdee - deficit
            case .mildDeficit:
                rawTarget = tdee - 250.0
            case .maintenance:
                rawTarget = tdee
            }
        }

        let floor = profile.sex.safetyFloorCalories
        let safetyApplied = rawTarget < floor
        let finalTarget = Int((max(rawTarget, floor) / 10.0).rounded() * 10.0)

        // 5. Macros Anti-Buncit (30% Protein, 42% Carbs, 28% Fat)
        let proteinG = Int(((Double(finalTarget) * 0.30) / 4.0).rounded())
        let carbsG = Int(((Double(finalTarget) * 0.42) / 4.0).rounded())
        let fatG = Int(((Double(finalTarget) * 0.28) / 9.0).rounded())
        let fiberG = max(25, Int((Double(finalTarget) / 60.0).rounded()))
        let waterLiters = (clampedWeight * 35.0) / 1000.0

        // Per-meal calorie budget (25% / 35% / 10% / 30%)
        let mealBudget = MealBudget(
            breakfast: Int((Double(finalTarget) * 0.25).rounded()),
            lunch: Int((Double(finalTarget) * 0.35).rounded()),
            snack: Int((Double(finalTarget) * 0.10).rounded()),
            dinner: Int((Double(finalTarget) * 0.30).rounded())
        )

        // 6. Waist & WHtR Visceral Fat Evaluation
        var whtr: Double? = nil
        var highVisceral: Bool? = nil
        var waistFeedback: String? = nil
        if let waist = profile.waistCm, waist >= 40, waist <= 200 {
            let ratio = waist / clampedHeight
            whtr = ratio
            let limit = profile.sex.waistLimitCm
            let isRisk = waist >= limit || ratio >= 0.50
            highVisceral = isRisk
            if isRisk {
                waistFeedback = "Lingkar perut \(Int(waist)) cm (batas aman \(profile.sex.rawValue.lowercased()) < \(Int(limit)) cm) / WHtR \(String(format: "%.2f", ratio)). Indikasi lemak viseral meningkat — fokus defisit terkontrol, protein & serat tinggi."
            } else {
                waistFeedback = "Lingkar perut \(Int(waist)) cm & WHtR \(String(format: "%.2f", ratio)) berada di zona aman (< 0.50). Pertahankan pola makan bersih!"
            }
        }

        // 7. Gallagher Healthy Body Fat % & AKG 2019 Lookup
        let bfRange = lookupBodyFat(age: clampedAge, sex: profile.sex, reference: reference)
        let akg = lookupAKG(age: clampedAge, sex: profile.sex, reference: reference)

        return NutritionEvaluation(
            bmr: bmr,
            tdee: tdee,
            targetCalories: finalTarget,
            safetyFloorApplied: safetyApplied,
            ageMode: ageMode,
            isUnderweightGuardActive: isUnderweight,
            proteinTargetG: proteinG,
            carbsTargetG: carbsG,
            fatTargetG: fatG,
            fiberTargetG: fiberG,
            sugarLimitG: 25,
            sodiumLimitMg: 2000,
            waterTargetLiters: waterLiters,
            mealBudget: mealBudget,
            bmi: bmi,
            bmiStatusWHO: bmiStatusWHO,
            bmiStatusKemenkes: bmiStatusKemenkes,
            idealWeightMinKg: idealMinKg,
            idealWeightMaxKg: idealMaxKg,
            brocaIdealKg: brocaIdealKg,
            weightDeltaToIdealKg: deltaToIdeal,
            whtr: whtr,
            isHighVisceralRisk: highVisceral,
            waistFeedback: waistFeedback,
            healthyBodyFatRange: bfRange,
            akgGroupLabel: akg.group,
            akgReferenceWeightKg: akg.weight,
            akgReferenceHeightCm: akg.height,
            akgReferenceEnergyKcal: akg.energy
        )
    }

    static func nearestBracketCalories(for target: Int, available: [Int] = [1300, 1500, 1700, 1900, 2100, 2300]) -> Int {
        available.min(by: { abs($0 - target) < abs($1 - target) }) ?? 1700
    }

    private static func lookupBodyFat(age: Int, sex: BiologicalSex, reference: IdealWeightReference?) -> BodyFatRange {
        let list = (sex == .male ? reference?.bodyFatHealthyPct.male : reference?.bodyFatHealthyPct.female) ?? []
        if let found = list.first(where: { age >= $0.ageMin && age <= $0.ageMax }) {
            return found
        }
        // Fallback deterministic Gallagher table
        if sex == .male {
            if age < 40 { return BodyFatRange(ageMin: 20, ageMax: 39, minPct: 8, maxPct: 19) }
            if age < 60 { return BodyFatRange(ageMin: 40, ageMax: 59, minPct: 11, maxPct: 21) }
            return BodyFatRange(ageMin: 60, ageMax: 79, minPct: 13, maxPct: 24)
        } else {
            if age < 40 { return BodyFatRange(ageMin: 20, ageMax: 39, minPct: 21, maxPct: 32) }
            if age < 60 { return BodyFatRange(ageMin: 40, ageMax: 59, minPct: 23, maxPct: 33) }
            return BodyFatRange(ageMin: 60, ageMax: 79, minPct: 24, maxPct: 35)
        }
    }

    private static func lookupAKG(age: Int, sex: BiologicalSex, reference: IdealWeightReference?) -> (group: String, weight: Double, height: Double, energy: Int) {
        if let found = reference?.akg2019Reference.first(where: { age >= $0.ageMin && age <= $0.ageMax }) {
            let m = (sex == .male) ? found.male : found.female
            return (found.ageGroup, m.weightKg, m.heightCm, m.energyKcal)
        }
        return sex == .male ? ("19 - 29 tahun", 60, 168, 2650) : ("19 - 29 tahun", 55, 159, 2250)
    }
}
