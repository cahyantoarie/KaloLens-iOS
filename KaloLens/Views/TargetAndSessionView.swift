import SwiftUI
import UIKit

struct TargetAndSessionView: View {
    enum SectionMode {
        case all
        case sessionOnly
        case idealAndProfile
    }

    enum SessionSubTab: String, CaseIterable {
        case score = "Skor Hari Ini"
        case fasting = "Timer Puasa"
    }

    @EnvironmentObject private var store: SessionStore
    @Environment(\.colorScheme) private var scheme

    var sectionMode: SectionMode = .all

    @State private var sessionSubTab: SessionSubTab = .score
    @State private var showCopiedToast = false
    @State private var showAKGModal = false
    @State private var showBYOKSheet = false
    @State private var showWaterSheet = false
    @State private var waistText: String = "92"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        EditorialHeader(
                            primary: sectionMode == .idealAndProfile ? "Berat Ideal" : "Target",
                            muted: sectionMode == .idealAndProfile ? "& Profil Tubuh" : "& Skor Anti-Buncit"
                        )
                        Button {
                            showBYOKSheet = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .frame(width: 40, height: 40)
                                .background(KaloTheme.card(scheme), in: Circle())
                                .overlay(Circle().strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))
                        }
                        .accessibilityLabel("Pengaturan Mode Analisis")
                    }

                    if sectionMode == .all || sectionMode == .sessionOnly {
                        // Fastic-Inspired Top 2-Way Segmented Switcher
                        HStack(spacing: 4) {
                            ForEach(SessionSubTab.allCases, id: \.self) { tab in
                                let active = sessionSubTab == tab
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                        sessionSubTab = tab
                                    }
                                    UISelectionFeedbackGenerator().selectionChanged()
                                } label: {
                                    Text(tab.rawValue)
                                        .font(.caption.weight(.bold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(active ? KaloTheme.emerald : .clear, in: Capsule())
                                        .foregroundStyle(active ? .white : .secondary)
                                }
                            }
                        }
                        .padding(4)
                        .background(KaloTheme.card(scheme), in: Capsule())
                        .overlay(Capsule().strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))

                        if sessionSubTab == .score {
                            holisticScoreHeroCard
                            heroCalorieCard
                            macroRingsBentoRow
                            sessionMealsListCard
                        } else {
                            fastingTimerCard
                        }
                    }

                    if sectionMode == .all || sectionMode == .idealAndProfile {
                        idealBodyWeightCard
                        profileCalculatorCard
                    }
                    zeroDBFooter
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 100)
            }
            .background(KaloTheme.canvas(scheme).ignoresSafeArea())
            .navigationBarHidden(true)
            .overlay(alignment: .bottom) {
                if showCopiedToast {
                    Text("Ringkasan sesi disalin ke Clipboard")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(KaloTheme.deepPine, in: Capsule())
                        .padding(.bottom, 96)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .sheet(isPresented: $showWaterSheet) {
                QuickWaterLogSheet()
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showAKGModal) {
                AKGReferenceModalView(items: store.idealWeightReference?.akg2019Reference ?? [])
            }
            .sheet(isPresented: $showBYOKSheet) {
                BYOKSettingsSheet()
            }
        }
    }

    /// Fastic-Inspired Holistic Anti-Buncit Score Card + 4-Pillar Mini Progress Rings (v1.4)
    private var holisticScoreHeroCard: some View {
        let eval = store.evaluation
        let score = store.antiBuncitScore()
        return VStack(spacing: 16) {
            HolisticScoreArcGauge(
                score: score,
                subtitle: "dari 100 • RAM"
            )

            Text(store.antiBuncitCoachingNote())
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            // 4-Pillar Color-Coded Mini Rings (Calories, Protein, Water, Fasting)
            HStack(spacing: 6) {
                PillarMiniRingButton(
                    title: "Kalori",
                    valueText: "\(store.totalCaloriesConsumed)",
                    icon: "flame.fill",
                    progress: store.calorieProgress,
                    tint: KaloTheme.warmAmber,
                    action: {}
                )
                PillarMiniRingButton(
                    title: "Protein",
                    valueText: "\(Int(store.totalProteinG.rounded()))g",
                    icon: "bolt.heart.fill",
                    progress: store.totalProteinG / max(1, Double(eval.proteinTargetG)),
                    tint: KaloTheme.emerald,
                    action: {}
                )
                PillarMiniRingButton(
                    title: "Air",
                    valueText: String(format: "%.2f L", store.waterConsumedLiters),
                    icon: "drop.fill",
                    progress: store.waterProgress,
                    tint: KaloTheme.skyWater,
                    action: { showWaterSheet = true }
                )
                PillarMiniRingButton(
                    title: "Puasa",
                    valueText: store.isFasting ? store.fastingPlan.label : "Siap",
                    icon: "clock.fill",
                    progress: store.isFasting ? store.fastingProgress() : 0.08,
                    tint: KaloTheme.tealFasting,
                    action: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            sessionSubTab = .fasting
                        }
                    }
                )
            }

            Button {
                showWaterSheet = true
            } label: {
                Label("Catat Air Minum (+0.25 L – 1.0 L)", systemImage: "drop.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(KaloTheme.skyWater)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(KaloTheme.skyWater.opacity(0.11), in: Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .bentoCard(cornerRadius: 24, padding: 18)
    }

    /// Fastic-Inspired Intermittent Fasting & Eating Window Ring Card (100% RAM)
    private var fastingTimerCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let remaining = store.fastingRemainingSeconds(at: now)
            let progress = store.fastingProgress(at: now)
            let clockText = formatDuration(store.isFasting ? remaining : store.fastingPlan.targetDurationSeconds)

            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Jendela Puasa & Makan")
                            .font(.headline.weight(.bold))
                        Text(store.fastingPlan.subtitleID)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("RAM Sesi")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(KaloTheme.emerald)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(KaloTheme.emerald.opacity(0.12), in: Capsule())
                }

                // Plan Selector Pills (12:12 / 14:10 / 16:8)
                HStack(spacing: 8) {
                    ForEach(FastingPlan.allCases) { plan in
                        let active = store.fastingPlan == plan
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                store.fastingPlan = plan
                            }
                            UISelectionFeedbackGenerator().selectionChanged()
                        } label: {
                            Text(plan.label)
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(active ? KaloTheme.deepPine : KaloTheme.warmSand(scheme), in: Capsule())
                                .foregroundStyle(active ? .white : .primary)
                        }
                    }
                }

                FastingMilestoneRing(
                    progress: progress,
                    primaryClock: clockText,
                    topLabel: store.isFasting ? "Tersisa" : "Durasi Target",
                    stageLabel: store.fastingStageTitle(at: now),
                    isFasting: store.isFasting
                )
                .padding(.vertical, 4)

                // 3 Metabolic Phase Legend Pills
                HStack(spacing: 8) {
                    phaseChip(icon: "drop.fill", tint: KaloTheme.skyWater, title: "4j", sub: "Gula Stabil")
                    phaseChip(icon: "flame.fill", tint: KaloTheme.warmAmber, title: "12j", sub: "Bakar Lemak")
                    phaseChip(icon: "sparkles", tint: KaloTheme.emerald, title: "16j", sub: "Pemulihan")
                }

                Button {
                    store.toggleFasting()
                } label: {
                    Text(store.isFasting ? "Akhiri Puasa" : "Mulai Puasa \(store.fastingPlan.label)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(store.isFasting ? KaloTheme.deepPine : KaloTheme.emerald, in: Capsule())
                }
            }
            .bentoCard(cornerRadius: 24, padding: 18)
        }
    }

    private func phaseChip(icon: String, tint: Color, title: String, sub: String) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.bold))
            }
            Text(sub)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(KaloTheme.elevated(scheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    /// Hero Calorie Bento Card
    private var heroCalorieCard: some View {
        let eval = store.evaluation
        return VStack(spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.remainingCalories >= 0 ? "Sisa anggaran kalori" : "Melebihi target")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(abs(store.remainingCalories))")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(store.remainingCalories >= 0 ? .primary : KaloTheme.coralRed)
                        Text("kkal")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    Text("Terpakai \(store.totalCaloriesConsumed) dari \(eval.targetCalories) kkal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(KaloTheme.hairline(scheme), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: store.calorieProgress)
                        .stroke(
                            store.remainingCalories < 0 ? KaloTheme.coralRed : KaloTheme.emerald,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: store.calorieProgress)

                    Text("\(Int(store.calorieProgress * 100))%")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .monospacedDigit()
                }
                .frame(width: 68, height: 68)
            }

            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = store.formattedSessionSummary()
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation { showCopiedToast = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                        withAnimation { showCopiedToast = false }
                    }
                } label: {
                    Label("Salin Ringkasan", systemImage: "doc.on.doc")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(KaloTheme.elevated(scheme), in: Capsule())
                }
                .foregroundStyle(.primary)

                Button {
                    store.resetSession()
                } label: {
                    Label("Reset Sesi", systemImage: "arrow.counterclockwise")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(KaloTheme.coralRed.opacity(0.10), in: Capsule())
                }
                .foregroundStyle(KaloTheme.coralRed)
                .disabled(store.sessionMeals.isEmpty && store.waterConsumedLiters == 0 && !store.isFasting)
            }
        }
        .bentoCard(cornerRadius: 24, padding: 18)
    }

    /// 3-Tile Bento Macro Rings + Serat/Gula hairline pill
    private var macroRingsBentoRow: some View {
        let eval = store.evaluation
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                MiniMacroRingTile(
                    title: "Protein",
                    valueText: "\(Int(store.totalProteinG.rounded()))g",
                    subtitle: "dari \(eval.proteinTargetG)g",
                    progress: store.totalProteinG / max(1, Double(eval.proteinTargetG)),
                    tint: KaloTheme.steelBlue
                )
                MiniMacroRingTile(
                    title: "Karbo",
                    valueText: "\(Int(store.totalCarbsG.rounded()))g",
                    subtitle: "dari \(eval.carbsTargetG)g",
                    progress: store.totalCarbsG / max(1, Double(eval.carbsTargetG)),
                    tint: KaloTheme.warmAmber
                )
                MiniMacroRingTile(
                    title: "Lemak",
                    valueText: "\(Int(store.totalFatG.rounded()))g",
                    subtitle: "dari \(eval.fatTargetG)g",
                    progress: store.totalFatG / max(1, Double(eval.fatTargetG)),
                    tint: KaloTheme.softPlum
                )
            }

            HStack {
                Label("Serat \(Int(store.totalFiberG.rounded())) / \(eval.fiberTargetG)g", systemImage: "leaf.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KaloTheme.sageGreen)
                Spacer()
                Label("Gula \(Int(store.totalSugarG.rounded())) / \(eval.sugarLimitG)g", systemImage: "cube.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(store.totalSugarG > Double(eval.sugarLimitG) ? KaloTheme.coralRed : .secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(KaloTheme.card(scheme), in: Capsule())
            .overlay(Capsule().strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1))
        }
    }

    private var sessionMealsListCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Data Sesi Hari Ini")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text("\(store.sessionMeals.count) item")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            if store.sessionMeals.isEmpty {
                Text("Belum ada makanan dicatat. Tekan tombol kamera di tengah untuk scan atau pilih dari tab Menu.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            } else {
                ForEach(Array(store.sessionMeals.enumerated()), id: \.element.id) { idx, meal in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(meal.nutrition.rating.color)
                            .frame(width: 9, height: 9)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(meal.title)
                                .font(.subheadline.weight(.semibold))
                            HStack(spacing: 6) {
                                Text(meal.nutrition.rating.shortLabel)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(meal.nutrition.rating.color)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(meal.nutrition.rating.color.opacity(0.12), in: Capsule())
                                Text("P \(Int(meal.nutrition.proteinG))g • Serat \(Int(meal.nutrition.fiberG))g")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Text("\(Int(meal.nutrition.calories.rounded())) kkal")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .monospacedDigit()
                        Button {
                            store.removeMeal(at: IndexSet(integer: idx))
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.secondary)
                                .padding(6)
                                .background(KaloTheme.card(scheme), in: Circle())
                        }
                    }
                    .padding(11)
                    .background(KaloTheme.elevated(scheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
        .bentoCard(cornerRadius: 24, padding: 16)
    }

    /// Segmented 180-Degree BMI Gauge + Ideal Weight Bento
    private var idealBodyWeightCard: some View {
        let eval = store.evaluation
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Komposisi & Berat Ideal")
                        .font(.headline.weight(.bold))
                    Text(eval.ageMode.titleID)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(KaloTheme.emerald)
                }
                Spacer()
                Button("Tabel AKG") {
                    showAKGModal = true
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(KaloTheme.warmSand(scheme), in: Capsule())
                .foregroundStyle(.primary)
            }

            SegmentedBMIGauge(
                bmi: eval.bmi,
                statusLabel: eval.bmiStatusWHO,
                isElderly: eval.ageMode == .elderly
            )

            Text("Standar Kemenkes RI: \(eval.bmiStatusKemenkes)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                statBox(
                    title: eval.ageMode == .elderly ? "Optimal Lansia" : "Ideal WHO Asia",
                    value: String(format: "%.1f–%.1f kg", eval.idealWeightMinKg, eval.idealWeightMaxKg),
                    sub: eval.weightDeltaToIdealKg > 0.2
                        ? String(format: "+%.1f kg dari ideal", eval.weightDeltaToIdealKg)
                        : (eval.weightDeltaToIdealKg < -0.2
                           ? String(format: "%.1f kg di bawah", eval.weightDeltaToIdealKg)
                           : "Sudah ideal!")
                )
                statBox(
                    title: "Broca (\(store.profile.sex.rawValue))",
                    value: String(format: "%.1f kg", eval.brocaIdealKg),
                    sub: "Lemak sehat \(eval.healthyBodyFatRange.minPct)%–\(eval.healthyBodyFatRange.maxPct)%"
                )
            }

            if let waistNote = eval.waistFeedback, let isRisk = eval.isHighVisceralRisk {
                HStack(alignment: .top, spacing: 9) {
                    Circle()
                        .fill(isRisk ? KaloTheme.warmAmber : KaloTheme.emerald)
                        .frame(width: 8, height: 8)
                        .padding(.top, 5)
                    Text(waistNote)
                        .font(.caption)
                        .foregroundStyle(.primary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background((isRisk ? KaloTheme.warmAmber : KaloTheme.emerald).opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            Text(eval.ageMode.guidanceID)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .bentoCard(cornerRadius: 24, padding: 18)
    }

    private func statBox(title: String, value: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .monospacedDigit()
            Text(sub)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(KaloTheme.warmSand(scheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var profileCalculatorCard: some View {
        let eval = store.evaluation
        return VStack(alignment: .leading, spacing: 14) {
            Text("Profil Tubuh & Target")
                .font(.headline.weight(.bold))

            Picker("Jenis Kelamin", selection: $store.profile.sex) {
                ForEach(BiologicalSex.allCases) { sex in
                    Text(sex.rawValue).tag(sex)
                }
            }
            .pickerStyle(.segmented)

            Stepper("Usia: **\(store.profile.age) tahun**", value: $store.profile.age, in: 13...85)
                .font(.subheadline)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Tinggi Badan").font(.subheadline)
                    Spacer()
                    Text("\(Int(store.profile.heightCm)) cm").font(.subheadline.weight(.bold)).monospacedDigit()
                }
                Slider(value: $store.profile.heightCm, in: 130...210, step: 1).tint(KaloTheme.emerald)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Berat Badan").font(.subheadline)
                    Spacer()
                    Text("\(Int(store.profile.weightKg)) kg").font(.subheadline.weight(.bold)).monospacedDigit()
                }
                Slider(value: $store.profile.weightKg, in: 35...160, step: 1).tint(KaloTheme.emerald)
            }

            HStack {
                Text("Lingkar Perut (cm)")
                    .font(.subheadline)
                Spacer()
                TextField("cm", text: $waistText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 72)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: waistText) { val in
                        store.profile.waistCm = Double(val.replacingOccurrences(of: ",", with: "."))
                    }
            }

            Picker("Aktivitas Harian", selection: $store.profile.activity) {
                ForEach(ActivityLevel.allCases) { level in
                    Text(level.rawValue).tag(level)
                }
            }
            .pickerStyle(.segmented)

            Picker("Fokus Tujuan", selection: $store.profile.goal) {
                ForEach(DietGoal.allCases) { goal in
                    Text(goal.rawValue).tag(goal)
                }
            }
            .pickerStyle(.segmented)

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("BMR \(Int(eval.bmr.rounded())) • TDEE \(Int(eval.tdee.rounded()))")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                    Text("Pagi \(eval.mealBudget.breakfast) · Siang \(eval.mealBudget.lunch) · Malam \(eval.mealBudget.dinner)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(eval.targetCalories) kkal")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(KaloTheme.emerald)
                        .monospacedDigit()
                    if eval.safetyFloorApplied {
                        Text("Batas aman aktif")
                            .font(.caption2)
                            .foregroundStyle(KaloTheme.warmAmber)
                    }
                }
            }
        }
        .bentoCard(cornerRadius: 24, padding: 18)
    }

    private var zeroDBFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Mode Statik Zero-Database Aktif (100% RAM)", systemImage: "lock.shield.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KaloTheme.emerald)
            Text("Disclaimer: KaloLens adalah aplikasi edukasi kebugaran tanpa database. Estimasi kalori (±15–25%) & berat badan ideal tidak menggantikan konsultasi dokter atau ahli gizi klinis.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
    }
}

/// Fastic-Inspired 2-Tap Hydration Quick-Log Bottom Sheet (Screenshot 9 pattern, 100% RAM)
struct QuickWaterLogSheet: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var selectedPreset: Double = 0.25
    private let presets: [(amount: Double, label: String, icon: String)] = [
        (0.25, "0.25 L", "cup.and.saucer.fill"),
        (0.50, "0.50 L", "drop.circle.fill"),
        (0.75, "0.75 L", "humidity.fill"),
        (1.00, "1.00 L", "drop.fill")
    ]

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("Berapa banyak Anda minum?")
                    .font(.headline.weight(.bold))
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(8)
                        .background(KaloTheme.elevated(scheme), in: Circle())
                }
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tercatat sesi ini")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.2f Liter", store.waterConsumedLiters))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(KaloTheme.skyWater)
                        .monospacedDigit()
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Target harian")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.1f Liter", store.evaluation.waterTargetLiters))
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                }
            }
            .padding(14)
            .background(KaloTheme.elevated(scheme), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            HStack(spacing: 10) {
                ForEach(presets, id: \.amount) { preset in
                    let active = abs(selectedPreset - preset.amount) < 0.01
                    Button {
                        selectedPreset = preset.amount
                        UISelectionFeedbackGenerator().selectionChanged()
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: preset.icon)
                                .font(.title3)
                                .foregroundStyle(KaloTheme.skyWater)
                            Text(preset.label)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            active ? KaloTheme.skyWater.opacity(0.14) : KaloTheme.card(scheme),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(active ? KaloTheme.skyWater : KaloTheme.hairline(scheme), lineWidth: active ? 2 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                Button {
                    store.subtractWater(liters: 0.25)
                } label: {
                    Text("-0.25 L")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(KaloTheme.elevated(scheme), in: Capsule())
                }
                .disabled(store.waterConsumedLiters <= 0)

                Button {
                    store.addWater(liters: selectedPreset)
                    dismiss()
                } label: {
                    Text(String(format: "Tambahkan +%.2f L", selectedPreset))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(KaloTheme.emerald, in: Capsule())
                }
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .background(KaloTheme.canvas(scheme).ignoresSafeArea())
    }
}

struct AKGReferenceModalView: View {
    @Environment(\.dismiss) private var dismiss
    let items: [AKGReferenceItem]

    var body: some View {
        NavigationStack {
            List(items) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.ageGroup)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(KaloTheme.emerald)
                    Text("Pria: \(Int(item.male.weightKg)) kg / \(Int(item.male.heightCm)) cm (\(item.male.energyKcal) kkal)")
                        .font(.caption)
                    Text("Wanita: \(Int(item.female.weightKg)) kg / \(Int(item.female.heightCm)) cm (\(item.female.energyKcal) kkal)")
                        .font(.caption)
                    Text(item.note)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Acuan AKG Kemenkes 2019")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Selesai") { dismiss() }
                }
            }
        }
    }
}

struct BYOKSettingsSheet: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Mode Analisis Foto") {
                    Toggle("Aktifkan Vision AI Stateless (BYOK)", isOn: $store.byokEnabled)
                    Text("Default aplikasi adalah 100% Offline (Apple Vision / Core ML). Aktifkan mode ini hanya jika ingin mengirim foto sementara ke API Vision menggunakan key pribadi Anda. Key hanya disimpan di RAM sesi ini.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if store.byokEnabled {
                    Section("Kredensial Sesi (Hanya di RAM)") {
                        TextField("Endpoint URL", text: $store.byokEndpointString)
                            .keyboardType(.URL)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        SecureField("API Key Pribadi", text: $store.byokAPIKey)
                    }
                }
            }
            .navigationTitle("Pengaturan Analisis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Selesai") { dismiss() }
                }
            }
        }
    }
}
