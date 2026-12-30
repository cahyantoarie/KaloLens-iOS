import SwiftUI

struct FoodResultSheet: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    let thumbnail: UIImage?
    let predictions: [FoodPrediction]
    let lowConfidenceWarning: Bool
    let usedCloudBYOK: Bool
    let cloudCustomNote: String?

    @State private var selectedFood: FoodItem
    @State private var portionMultiplier: Double = 1.0
    @State private var sideItems: [(food: FoodItem, multiplier: Double)] = []
    @State private var showManualOverride = false
    @State private var showAddSidePicker = false

    private let presets: [(label: String, value: Double)] = [
        ("0.5x", 0.5), ("1x", 1.0), ("1.5x", 1.5), ("2x", 2.0)
    ]

    init(
        thumbnail: UIImage?,
        predictions: [FoodPrediction],
        lowConfidenceWarning: Bool,
        usedCloudBYOK: Bool,
        cloudCustomNote: String?
    ) {
        self.thumbnail = thumbnail
        self.predictions = predictions
        self.lowConfidenceWarning = lowConfidenceWarning
        self.usedCloudBYOK = usedCloudBYOK
        self.cloudCustomNote = cloudCustomNote
        let fallback = FoodItem(
            id: "nasi_putih", mlLabels: ["rice"], nameID: "Nasi Putih",
            category: "Makanan Pokok", servingLabel: "1 centong (100g)", servingGrams: 100,
            calories: 130, proteinG: 2.7, carbsG: 28, fatG: 0.3, fiberG: 0.4, sugarG: 0.1, sodiumMg: 2,
            bellyFatRating: .yellow, bellyFatNote: "Kontrol porsi nasi.", smartSwap: "Tambah sayur & protein."
        )
        _selectedFood = State(initialValue: predictions.first?.food ?? fallback)
    }

    private var combinedNutrition: ScaledNutrition {
        var list = [selectedFood.scaled(by: portionMultiplier)]
        for side in sideItems {
            list.append(side.food.scaled(by: side.multiplier))
        }
        return ScaledNutrition.combine(list)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard

                    if lowConfidenceWarning {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(KaloTheme.warmAmber)
                            Text("Foto kurang jelas (<40% yakin). Pilih kandidat di bawah atau ketuk 'Ganti Menu'.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(KaloTheme.warmAmber.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    if predictions.count > 1 {
                        candidateChips
                    }

                    heroCalorieAndMacroRings
                    portionControlCard
                    multiItemPlateSection
                    antiBuncitAdviceCard

                    Text("Estimasi nutrisi ±15–25% bergantung cara masak & minyak. Foto hanya diproses di RAM dan tidak disimpan.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                }
                .padding(18)
            }
            .background(KaloTheme.canvas(scheme).ignoresSafeArea())
            .navigationTitle("Analisis Nutrisi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Tutup") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ganti Menu") { showManualOverride = true }
                        .font(.subheadline.weight(.semibold))
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 10) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Cek Saja")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(KaloTheme.card(scheme), in: Capsule())
                            .overlay(Capsule().strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))
                    }
                    .foregroundStyle(.primary)

                    Button {
                        let extraNames = sideItems.map(\.food.nameID)
                        let title = extraNames.isEmpty
                            ? selectedFood.nameID
                            : "\(selectedFood.nameID) + \(extraNames.joined(separator: ", "))"
                        let subtitle = String(format: "%.1fx porsi (%.0fg)", portionMultiplier, combinedNutrition.grams)
                        store.addMeal(title: title, subtitle: subtitle, nutrition: combinedNutrition)
                        dismiss()
                    } label: {
                        Label("Tambah ke Sesi", systemImage: "plus")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(KaloTheme.emerald, in: Capsule())
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
            }
            .sheet(isPresented: $showManualOverride) {
                FoodCatalogSearchView { picked in
                    selectedFood = picked
                    portionMultiplier = 1.0
                    showManualOverride = false
                }
            }
            .sheet(isPresented: $showAddSidePicker) {
                FoodCatalogSearchView { picked in
                    withAnimation(.spring()) {
                        sideItems.append((food: picked, multiplier: 1.0))
                    }
                    showAddSidePicker = false
                }
            }
        }
    }

    private var headerCard: some View {
        HStack(spacing: 14) {
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(combinedNutrition.rating.color.opacity(0.12))
                    .frame(width: 72, height: 72)
                    .overlay {
                        Image(systemName: "fork.knife.circle.fill")
                            .font(.title)
                            .foregroundStyle(combinedNutrition.rating.color)
                    }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(combinedNutrition.rating.color)
                            .frame(width: 7, height: 7)
                        Text(combinedNutrition.rating.labelID)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(combinedNutrition.rating.color)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(combinedNutrition.rating.color.opacity(0.12), in: Capsule())

                    if usedCloudBYOK {
                        Text("Vision AI")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(KaloTheme.steelBlue)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(KaloTheme.steelBlue.opacity(0.12), in: Capsule())
                    }
                }

                Text(selectedFood.nameID)
                    .font(.title3.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(selectedFood.servingLabel) • \(selectedFood.category)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .bentoCard(cornerRadius: 22, padding: 14)
    }

    private var candidateChips: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Kandidat Teratas")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(predictions) { pred in
                        let isSelected = pred.food.id == selectedFood.id
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedFood = pred.food
                            }
                            UISelectionFeedbackGenerator().selectionChanged()
                        } label: {
                            Text("\(pred.food.nameID) • \(Int(pred.confidence * 100))%")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(isSelected ? KaloTheme.emerald : KaloTheme.card(scheme), in: Capsule())
                                .overlay(Capsule().strokeBorder(isSelected ? .clear : KaloTheme.hairline(scheme), lineWidth: 1))
                                .foregroundStyle(isSelected ? .white : .primary)
                        }
                    }
                }
            }
        }
    }

    private var heroCalorieAndMacroRings: some View {
        let eval = store.evaluation
        return VStack(spacing: 12) {
            HStack(alignment: .lastTextBaseline) {
                Text("\(Int(combinedNutrition.calories.rounded()))")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("kkal")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(combinedNutrition.grams.rounded())) g")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(KaloTheme.elevated(scheme), in: Capsule())
            }
            .bentoCard(cornerRadius: 22, padding: 16)

            // 3-Tile Macro Mini-Ring Bento (Lean AI pattern)
            HStack(spacing: 10) {
                MiniMacroRingTile(
                    title: "Protein",
                    valueText: "\(Int(combinedNutrition.proteinG.rounded()))g",
                    subtitle: "\(Int(min(100, (combinedNutrition.proteinG / max(1, Double(eval.proteinTargetG))) * 100)))% target",
                    progress: combinedNutrition.proteinG / max(1, Double(eval.proteinTargetG)),
                    tint: KaloTheme.steelBlue
                )
                MiniMacroRingTile(
                    title: "Karbo",
                    valueText: "\(Int(combinedNutrition.carbsG.rounded()))g",
                    subtitle: "\(Int(min(100, (combinedNutrition.carbsG / max(1, Double(eval.carbsTargetG))) * 100)))% target",
                    progress: combinedNutrition.carbsG / max(1, Double(eval.carbsTargetG)),
                    tint: KaloTheme.warmAmber
                )
                MiniMacroRingTile(
                    title: "Lemak",
                    valueText: "\(Int(combinedNutrition.fatG.rounded()))g",
                    subtitle: "\(Int(min(100, (combinedNutrition.fatG / max(1, Double(eval.fatTargetG))) * 100)))% target",
                    progress: combinedNutrition.fatG / max(1, Double(eval.fatTargetG)),
                    tint: KaloTheme.softPlum
                )
            }

            HStack(spacing: 12) {
                Label("Serat \(String(format: "%.1f", combinedNutrition.fiberG))g", systemImage: "leaf.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KaloTheme.sageGreen)
                Spacer()
                Label("Gula \(String(format: "%.1f", combinedNutrition.sugarG))g", systemImage: "cube.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(combinedNutrition.sugarG > 15 ? KaloTheme.coralRed : .secondary)
                Spacer()
                Label("Na \(Int(combinedNutrition.sodiumMg.rounded()))mg", systemImage: "drop.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(combinedNutrition.sodiumMg > 900 ? KaloTheme.coralRed : .secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(KaloTheme.card(scheme), in: Capsule())
            .overlay(Capsule().strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))
        }
    }

    private var portionControlCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Ukuran Porsi")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text(String(format: "%.2gx", portionMultiplier))
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(KaloTheme.emerald)
            }

            HStack(spacing: 8) {
                ForEach(presets, id: \.value) { preset in
                    let active = abs(portionMultiplier - preset.value) < 0.05
                    Button {
                        withAnimation(.spring(response: 0.25)) {
                            portionMultiplier = preset.value
                        }
                        UISelectionFeedbackGenerator().selectionChanged()
                    } label: {
                        Text(preset.label)
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(active ? KaloTheme.emerald : KaloTheme.elevated(scheme), in: Capsule())
                            .foregroundStyle(active ? .white : .primary)
                    }
                }
            }

            Slider(value: $portionMultiplier, in: 0.25...2.5, step: 0.25)
                .tint(KaloTheme.emerald)
        }
        .bentoCard(cornerRadius: 22, padding: 16)
    }

    private var multiItemPlateSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Komposisi Piring")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Button {
                    showAddSidePicker = true
                } label: {
                    Label("Tambah Lauk", systemImage: "plus")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(KaloTheme.emerald.opacity(0.14), in: Capsule())
                        .foregroundStyle(KaloTheme.emerald)
                }
            }

            if sideItems.isEmpty {
                Text("Tambahkan nasi, sayur, atau minuman untuk menghitung 1 kali makan sekaligus.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(sideItems.enumerated()), id: \.offset) { idx, item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.food.nameID)
                                .font(.subheadline.weight(.semibold))
                            Text("\(Int(item.food.calories * item.multiplier)) kkal • \(item.food.servingLabel)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            _ = withAnimation { sideItems.remove(at: idx) }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(KaloTheme.elevated(scheme))
                    )
                }
            }
        }
        .bentoCard(cornerRadius: 22, padding: 16)
    }

    private var antiBuncitAdviceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(combinedNutrition.rating.color)
                    .frame(width: 8, height: 8)
                Text("Analisis Anti-Perut Buncit")
                    .font(.subheadline.weight(.bold))
            }

            Text(cloudCustomNote ?? selectedFood.bellyFatNote)
                .font(.subheadline)
                .foregroundStyle(.primary)

            Divider()

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(KaloTheme.emerald)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Smart Swap")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(KaloTheme.emerald)
                    Text(selectedFood.smartSwap)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .bentoCard(cornerRadius: 22, padding: 16)
    }
}
