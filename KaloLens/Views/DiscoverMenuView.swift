import SwiftUI

/// Tab 1 — Jelajah Menu Indonesia (v1.4 Calm Botanical Wellness)
/// Combines Fastic 3x2 Icon-First Quick Filter Grid + 4-Column Inline Macro Cards + Quick Status Pills.
struct DiscoverMenuView: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.colorScheme) private var scheme

    let onOpenScanner: () -> Void
    let onOpenDietPlan: () -> Void

    @State private var query: String = ""
    @State private var activeFilter: String = "Semua"
    @State private var selectedFood: FoodItem? = nil

    private struct QuickFilterTile: Identifiable {
        let id: String
        let title: String
        let icon: String
        let tint: Color
    }

    private let quickFilterTiles: [QuickFilterTile] = [
        QuickFilterTile(id: "Ramah Perut", title: "Ramah Perut", icon: "leaf.fill", tint: KaloTheme.emerald),
        QuickFilterTile(id: "Tinggi Protein", title: "Tinggi Protein", icon: "bolt.heart.fill", tint: KaloTheme.steelBlue),
        QuickFilterTile(id: "Rendah Gula", title: "Rendah Gula", icon: "drop.triangle.fill", tint: KaloTheme.tealFasting),
        QuickFilterTile(id: "Lauk Protein", title: "Lauk Lokal", icon: "flame.fill", tint: KaloTheme.warmAmber),
        QuickFilterTile(id: "Makanan Lengkap", title: "Piring Lengkap", icon: "fork.knife", tint: KaloTheme.softPlum),
        QuickFilterTile(id: "Minuman", title: "Minuman", icon: "cup.and.saucer.fill", tint: KaloTheme.skyWater)
    ]

    private var filteredFoods: [FoodItem] {
        store.foodCatalog.filter { item in
            let matchesFilter: Bool
            switch activeFilter {
            case "Semua": matchesFilter = true
            case "Ramah Perut": matchesFilter = item.bellyFatRating == .green
            case "Tinggi Protein": matchesFilter = item.proteinG >= 15
            case "Rendah Gula": matchesFilter = item.sugarG <= 5
            default: matchesFilter = item.category == activeFilter
            }
            let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = q.isEmpty
                || item.nameID.lowercased().contains(q)
                || item.category.lowercased().contains(q)
            return matchesFilter && matchesQuery
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Calm Header + Mini Holistic Score & Remaining Calorie Pills
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Jelajah Menu")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                            Text("Katalog statik 100% lokal")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(KaloTheme.emerald)
                            Text("\(store.antiBuncitScore())")
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(KaloTheme.warmSand(scheme), in: Capsule())

                        HStack(spacing: 5) {
                            Circle()
                                .fill(store.remainingCalories >= 0 ? KaloTheme.emerald : KaloTheme.coralRed)
                                .frame(width: 7, height: 7)
                            Text("\(store.remainingCalories) kkal")
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(KaloTheme.card(scheme), in: Capsule())
                        .overlay(Capsule().strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))
                    }

                    // Search Row + Quick Scan [ ] Square-Rounded Jade Button
                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            TextField("Cari nasi padang, ayam bakar, kopi...", text: $query)
                                .font(.subheadline)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(KaloTheme.card(scheme), in: Capsule())
                        .overlay(Capsule().strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            onOpenScanner()
                        } label: {
                            Image(systemName: "viewfinder")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(KaloTheme.emerald)
                                .frame(width: 44, height: 44)
                                .background(KaloTheme.card(scheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))
                        }
                        .accessibilityLabel("Scan Cepat Kamera")
                    }

                    // Featured Soft Sage-Mint Anti-Buncit Banner
                    featuredAntiBuncitBanner

                    // Fastic-Inspired 3x2 Icon-First Quick Filters Grid
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Filter Cepat")
                                .font(.subheadline.weight(.bold))
                            Spacer()
                            if activeFilter != "Semua" {
                                Button("Tampilkan Semua") {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        activeFilter = "Semua"
                                    }
                                }
                                .font(.caption.weight(.bold))
                                .foregroundStyle(KaloTheme.emerald)
                            }
                        }

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8)
                            ],
                            spacing: 8
                        ) {
                            ForEach(quickFilterTiles) { tile in
                                let active = activeFilter == tile.id
                                Button {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        activeFilter = active ? "Semua" : tile.id
                                    }
                                    UISelectionFeedbackGenerator().selectionChanged()
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: tile.icon)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundStyle(active ? .white : tile.tint)
                                            .frame(width: 32, height: 32)
                                            .background(active ? KaloTheme.emerald : tile.tint.opacity(0.12), in: Circle())
                                        Text(tile.title)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(active ? .white : .primary)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.85)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 6)
                                    .background(active ? KaloTheme.deepPine : KaloTheme.card(scheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(active ? KaloTheme.emerald : KaloTheme.hairline(scheme), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // 4-Column Inline Macro Meal Cards
                    HStack {
                        Text("Katalog Makanan Indonesia")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(filteredFoods.count) menu")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }

                    LazyVStack(spacing: 12) {
                        ForEach(filteredFoods) { item in
                            Button {
                                selectedFood = item
                            } label: {
                                mealCard(item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 105)
            }
            .background(KaloTheme.canvas(scheme).ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(item: $selectedFood) { food in
                FoodResultSheet(
                    thumbnail: nil,
                    predictions: [FoodPrediction(food: food, confidence: 1.0)],
                    lowConfidenceWarning: false,
                    usedCloudBYOK: false,
                    cloudCustomNote: nil
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
        }
    }

    private var featuredAntiBuncitBanner: some View {
        let lunchBudget = store.evaluation.mealBudget.lunch
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Label("Rekomendasi Anti-Buncit", systemImage: "sparkles")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(KaloTheme.emerald)

                Text("Menu Siang Tinggi Protein")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)

                Text("Sesuai target defisit \(store.evaluation.targetCalories) kkal & lingkar perut Anda")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    onOpenDietPlan()
                } label: {
                    Text("Lihat Diet 7 Hari")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(KaloTheme.deepPine, in: Capsule())
                }
                .padding(.top, 4)
            }

            Spacer(minLength: 4)

            VStack(spacing: 6) {
                Text("~\(lunchBudget) kkal")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(KaloTheme.emerald)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(KaloTheme.card(scheme), in: Capsule())
                    .shadow(color: .black.opacity(0.06), radius: 6, y: 2)

                ZStack {
                    Circle()
                        .fill(KaloTheme.emerald.opacity(0.16))
                        .frame(width: 72, height: 72)
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(KaloTheme.emerald)
                }
            }
        }
        .padding(16)
        .background(KaloTheme.sageBannerGradient(scheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(KaloTheme.emerald.opacity(0.18), lineWidth: 1)
        )
    }

    private func mealCard(_ item: FoodItem) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(item.bellyFatRating.color.opacity(0.11))
                    .frame(width: 78, height: 78)
                    .overlay {
                        VStack(spacing: 4) {
                            Image(systemName: iconForCategory(item.category))
                                .font(.title2)
                                .foregroundStyle(item.bellyFatRating.color)
                            Text("\(Int(item.servingGrams))g")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                    }

                Circle()
                    .fill(item.bellyFatRating.color)
                    .frame(width: 9, height: 9)
                    .padding(7)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    Text(item.nameID)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }

                Text(item.bellyFatNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                InlineMacroStrip(
                    calories: Int(item.calories),
                    proteinG: item.proteinG,
                    carbsG: item.carbsG,
                    fatG: item.fatG,
                    accentColor: item.bellyFatRating.color
                )
                .padding(.top, 2)

                HStack(spacing: 8) {
                    Text(item.bellyFatRating.labelID)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(item.bellyFatRating.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(item.bellyFatRating.color.opacity(0.12), in: Capsule())

                    Text("Serat \(String(format: "%.1f", item.fiberG))g")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .bentoCard(cornerRadius: 20, padding: 14)
    }

    private func iconForCategory(_ cat: String) -> String {
        switch cat {
        case "Lauk Protein": return "flame.fill"
        case "Makanan Pokok": return "takeoutbag.and.cup.and.straw.fill"
        case "Sayur & Buah": return "leaf.fill"
        case "Minuman": return "cup.and.saucer.fill"
        case "Camilan": return "sparkles"
        default: return "fork.knife"
        }
    }
}
