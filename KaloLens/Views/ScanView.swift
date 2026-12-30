import SwiftUI
import PhotosUI

/// Live AI Food Scanner (v1.4 Calm Botanical Wellness)
/// Combines Fastic-inspired detected ingredient chips above viewfinder + Squircle-Arc Jade Reticle + 6-row frosted panel.
struct ScanView: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = CameraManager()

    @State private var pickerItem: PhotosPickerItem?
    @State private var isAnalyzing = false
    @State private var capturedPreview: UIImage?
    @State private var analysisResult: VisionAnalysisResult?
    @State private var showFullEditorSheet = false
    @State private var showCatalogSearch = false

    private var activePrediction: FoodPrediction? {
        analysisResult?.predictions.first
    }

    private var activeFood: FoodItem? {
        activePrediction?.food ?? store.foodCatalog.first(where: { $0.id == "ayam_bakar_dada" })
    }

    private func detectedIngredients(for food: FoodItem?) -> [(icon: String, label: String)] {
        guard let food else { return [] }
        switch food.id {
        case "ayam_bakar_dada":
            return [("flame.fill", "Dada Ayam"), ("leaf.fill", "Lalapan"), ("sparkles", "Kecap Tipis"), ("bolt.heart.fill", "31g Protein")]
        case "nasi_padang_rendang":
            return [("takeoutbag.fill", "Nasi Putih"), ("flame.fill", "Rendang"), ("drop.fill", "Kuah Santan"), ("leaf.fill", "Daun Singkong")]
        case "gado_gado":
            return [("leaf.fill", "Sayur Rebus"), ("circle.fill", "Telur"), ("drop.fill", "Bumbu Kacang"), ("sparkles", "Serat 8.5g")]
        case "es_kopi_susu_gula_aren":
            return [("cup.and.saucer.fill", "Espresso"), ("drop.fill", "Susu Cair"), ("cube.fill", "Gula Aren 28g"), ("snowflake", "Es Batu")]
        default:
            return [
                ("fork.knife", food.category),
                ("bolt.heart.fill", "P \(Int(food.proteinG.rounded()))g"),
                ("leaf.fill", "Serat \(String(format: "%.1f", food.fiberG))g"),
                ("cube.fill", "Gula \(String(format: "%.1f", food.sugarG))g")
            ]
        }
    }

    var body: some View {
        ZStack {
            cameraLayer
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Circular Translucent Controls (Close & Mode Badge)
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.black.opacity(0.45), in: Circle())
                            .overlay(Circle().strokeBorder(.white.opacity(0.16), lineWidth: 1))
                    }

                    Spacer()

                    Text(isAnalyzing ? "Mendeteksi..." : (activePrediction != nil ? "Terdeteksi • RAM" : "Siap Scan • RAM"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(KaloTheme.emerald, in: Capsule())

                    Spacer()

                    Button {
                        showCatalogSearch = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.black.opacity(0.45), in: Circle())
                            .overlay(Circle().strokeBorder(.white.opacity(0.16), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)

                // Fastic-Inspired Horizontal Detected Ingredient Chips Strip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(detectedIngredients(for: activeFood).enumerated()), id: \.offset) { _, chip in
                            HStack(spacing: 6) {
                                Image(systemName: chip.icon)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(KaloTheme.emerald)
                                Text(chip.label)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.primary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                        }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.top, 14)

                Spacer()

                // 4-Segment Squircle-Arc Jade Reticle
                SquircleArcReticle()
                    .frame(width: 224, height: 224)

                Spacer()

                // Inline Dark Frosted 6-Row Key-Value Breakdown Panel
                inlineFrostedAnalysisPanel
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)

                // Black Bottom Camera Dock: Gallery — Center Jade-on-White Shutter — Catalog (Zero-DB)
                bottomCameraDock
            }
        }
        .onAppear { camera.configureIfNeeded() }
        .onDisappear { camera.stopSession() }
        .onChange(of: pickerItem) { newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await processImageInRAM(image)
                }
                pickerItem = nil
            }
        }
        .sheet(isPresented: $showFullEditorSheet) {
            if let result = analysisResult {
                FoodResultSheet(
                    thumbnail: capturedPreview,
                    predictions: result.predictions,
                    lowConfidenceWarning: result.lowConfidenceWarning,
                    usedCloudBYOK: result.usedCloudBYOK,
                    cloudCustomNote: result.cloudCustomNote
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showCatalogSearch) {
            FoodCatalogSearchView { pickedFood in
                showCatalogSearch = false
                analysisResult = VisionAnalysisResult(
                    predictions: [FoodPrediction(food: pickedFood, confidence: 1.0)],
                    usedCloudBYOK: false,
                    lowConfidenceWarning: false,
                    cloudCustomNote: nil
                )
                capturedPreview = nil
            }
        }
    }

    private var inlineFrostedAnalysisPanel: some View {
        let food = activeFood
        let confPct = Int(((activePrediction?.confidence ?? 0.94) * 100).rounded())

        return VStack(spacing: 0) {
            if let food {
                HStack {
                    Text(food.nameID)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    Text(food.bellyFatRating.shortLabel)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(food.bellyFatRating.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(food.bellyFatRating.color.opacity(0.18), in: Capsule())
                }
                .padding(.bottom, 10)

                keyValueRow(icon: "flame.fill", iconColor: KaloTheme.brightJade, label: "Kalori", value: "\(Int(food.calories)) kkal")
                dividerLine
                keyValueRow(icon: "bolt.heart.fill", iconColor: KaloTheme.steelBlue, label: "Protein", value: "\(Int(food.proteinG.rounded())) g")
                dividerLine
                keyValueRow(icon: "leaf.fill", iconColor: KaloTheme.warmAmber, label: "Karbohidrat", value: "\(Int(food.carbsG.rounded())) g")
                dividerLine
                keyValueRow(icon: "drop.fill", iconColor: KaloTheme.softPlum, label: "Lemak", value: "\(Int(food.fatG.rounded())) g")
                dividerLine
                keyValueRow(icon: "sparkles", iconColor: KaloTheme.sageGreen, label: "Serat / Gula", value: "\(String(format: "%.1f", food.fiberG))g / \(String(format: "%.1f", food.sugarG))g")
                dividerLine

                HStack {
                    Label("Keyakinan AI", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    HStack(spacing: 6) {
                        Text("\(confPct)%")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(KaloTheme.brightJade)
                    }
                }
                .padding(.vertical, 8)

                Button {
                    if analysisResult == nil {
                        analysisResult = VisionAnalysisResult(
                            predictions: [FoodPrediction(food: food, confidence: 0.94)],
                            usedCloudBYOK: false,
                            lowConfidenceWarning: false,
                            cloudCustomNote: nil
                        )
                    }
                    showFullEditorSheet = true
                } label: {
                    Text("Atur Porsi & Tambah ke Sesi")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(KaloTheme.emerald, in: Capsule())
                }
                .padding(.top, 8)
            }
        }
        .padding(16)
        .background(.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func keyValueRow(icon: String, iconColor: Color, label: String, value: String) -> some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(iconColor)
                    .frame(width: 16)
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer()
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.vertical, 7)
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(.white.opacity(0.08))
            .frame(height: 1)
    }

    private var bottomCameraDock: some View {
        HStack(alignment: .center) {
            PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                VStack(spacing: 5) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.10), in: Circle())
                    Text("Galeri")
                        .font(.caption2)
                }
                .foregroundStyle(.white.opacity(0.85))
            }

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                if camera.isSessionRunning {
                    camera.capturePhotoInMemory { image in
                        guard let image else { return }
                        Task { await processImageInRAM(image) }
                    }
                } else {
                    showCatalogSearch = true
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(.white)
                        .frame(width: 68, height: 68)
                        .shadow(color: KaloTheme.brightJade.opacity(0.4), radius: 12)
                    Image(systemName: "camera.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(KaloTheme.emerald)
                }
            }
            .accessibilityLabel("Jepret Foto Makanan")

            Spacer()

            Button {
                showCatalogSearch = true
            } label: {
                VStack(spacing: 5) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.10), in: Circle())
                    Text("Katalog")
                        .font(.caption2)
                }
                .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(.horizontal, 34)
        .padding(.top, 14)
        .padding(.bottom, 26)
        .background(Color.black)
    }

    @ViewBuilder
    private var cameraLayer: some View {
        if camera.authorizationStatus == .authorized && !camera.isUnavailable {
            CameraPreviewRepresentable(session: camera.session)
                .overlay(Color.black.opacity(0.22))
        } else {
            ZStack {
                Color(red: 0.043, green: 0.055, blue: 0.051)
                RadialGradient(
                    colors: [KaloTheme.emerald.opacity(0.22), .clear],
                    center: .center,
                    startRadius: 20,
                    endRadius: 260
                )
            }
        }
    }

    private func processImageInRAM(_ image: UIImage) async {
        withAnimation { isAnalyzing = true }
        let endpoint = store.byokEnabled ? URL(string: store.byokEndpointString) : nil
        let key = store.byokEnabled ? store.byokAPIKey : nil

        let result = await store.analyzer.analyze(
            image: image,
            catalog: store.foodCatalog,
            byokEndpoint: endpoint,
            byokAPIKey: key
        )

        capturedPreview = image
        analysisResult = result
        withAnimation { isAnalyzing = false }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
