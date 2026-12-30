import SwiftUI

struct FoodCatalogSearchView: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.dismiss) private var dismiss

    let onSelect: (FoodItem) -> Void

    @State private var query: String = ""
    @State private var selectedCategory: String = "Semua"
    @State private var ratingFilter: BellyFatRating? = nil

    private var categories: [String] {
        let unique = Array(Set(store.foodCatalog.map(\.category))).sorted()
        return ["Semua"] + unique
    }

    private var filteredFoods: [FoodItem] {
        store.foodCatalog.filter { item in
            let matchesCategory = (selectedCategory == "Semua") || item.category == selectedCategory
            let matchesRating = (ratingFilter == nil) || item.bellyFatRating == ratingFilter
            let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = q.isEmpty
                || item.nameID.lowercased().contains(q)
                || item.category.lowercased().contains(q)
                || item.mlLabels.contains(where: { $0.lowercased().contains(q) })
            return matchesCategory && matchesRating && matchesQuery
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { cat in
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    selectedCategory = cat
                                }
                            } label: {
                                Text(cat)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(selectedCategory == cat ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
                                    .foregroundStyle(selectedCategory == cat ? .white : .primary)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }

                HStack(spacing: 8) {
                    ratingChip(title: "Semua Skor", rating: nil)
                    ratingChip(title: "Ramah", rating: .green)
                    ratingChip(title: "Kontrol", rating: .yellow)
                    ratingChip(title: "Waspada", rating: .red)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                List(filteredFoods) { item in
                    Button {
                        onSelect(item)
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(item.bellyFatRating.color)
                                .frame(width: 10, height: 10)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.nameID)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("\(item.servingLabel) • P \(Int(item.proteinG))g • K \(Int(item.carbsG))g • L \(Int(item.fatG))g")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(Int(item.calories)) kkal")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(.primary)
                                Text(item.bellyFatRating.shortLabel)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(item.bellyFatRating.color)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Katalog Makanan (\(filteredFoods.count))")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "Cari nasi padang, ayam bakar, kopi...")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Tutup") { dismiss() }
                }
            }
        }
    }

    private func ratingChip(title: String, rating: BellyFatRating?) -> some View {
        let isSelected = ratingFilter == rating
        let tint = rating?.color ?? Color.accentColor
        return Button {
            withAnimation { ratingFilter = rating }
        } label: {
            Text(title)
                .font(.caption2.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(isSelected ? tint.opacity(0.2) : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                .foregroundStyle(isSelected ? tint : .secondary)
        }
    }
}
