import Foundation

/// Read-only static bundle loader. Zero database, zero disk writes.
enum StaticCatalogLoader {
    static func loadFoods(from bundle: Bundle = .main) -> [FoodItem] {
        decode(filename: "foods_nutrition_id", as: [FoodItem].self, from: bundle) ?? []
    }

    static func loadDietPlans(from bundle: Bundle = .main) -> DietPlanBundle? {
        decode(filename: "diet_plans_static", as: DietPlanBundle.self, from: bundle)
    }

    static func loadIdealWeightReference(from bundle: Bundle = .main) -> IdealWeightReference? {
        decode(filename: "ideal_weight_reference", as: IdealWeightReference.self, from: bundle)
    }

    private static func decode<T: Decodable>(filename: String, as type: T.Type, from bundle: Bundle) -> T? {
        guard let url = bundle.url(forResource: filename, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
