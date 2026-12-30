import SwiftUI

struct DietPlanView: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.colorScheme) private var scheme

    enum SubTab: String, CaseIterable, Identifiable {
        case menu7Days = "Menu 7 Hari"
        case antiBuncit = "Panduan"
        case smartSwaps = "Smart Swaps"
        var id: String { rawValue }
    }

    @State private var activeSubTab: SubTab = .menu7Days
    @State private var selectedDay: Int = 1

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    EditorialHeader(
                        primary: "Diet Plan",
                        muted: "Anti-Perut Buncit",
                        badge: "\(store.selectedBracketCalories) kkal"
                    )

                    bracketHeaderCard

                    // Minimalist Pill Segmented Control
                    HStack(spacing: 4) {
                        ForEach(SubTab.allCases) { tab in
                            let active = activeSubTab == tab
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    activeSubTab = tab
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

                    switch activeSubTab {
                    case .menu7Days:
                        menu7DaysSection
                    case .antiBuncit:
                        antiBuncitGuideSection
                    case .smartSwaps:
                        smartSwapsSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 100) // Space for floating pill tab bar
            }
            .background(KaloTheme.canvas(scheme).ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }

    private var bracketHeaderCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(store.activeBracket?.portionGuide ?? "")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let macros = store.activeBracket?.macroSummary {
                HStack(spacing: 8) {
                    macroChip(label: "Protein", value: "\(macros.proteinG)g", color: KaloTheme.steelBlue)
                    macroChip(label: "Karbo", value: "\(macros.carbsG)g", color: KaloTheme.warmAmber)
                    macroChip(label: "Lemak", value: "\(macros.fatG)g", color: KaloTheme.softPlum)
                    macroChip(label: "Serat", value: "≥\(macros.fiberG)g", color: KaloTheme.sageGreen)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.dietBundle?.brackets ?? []) { bracket in
                        let isSelected = bracket.targetCalories == store.selectedBracketCalories
                        Button {
                            store.selectBracket(bracket.targetCalories)
                            UISelectionFeedbackGenerator().selectionChanged()
                        } label: {
                            Text("\(bracket.targetCalories) kkal")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(isSelected ? KaloTheme.emerald : KaloTheme.elevated(scheme), in: Capsule())
                                .foregroundStyle(isSelected ? .white : .primary)
                        }
                    }
                }
            }
        }
        .bentoCard(cornerRadius: 24, padding: 16)
    }

    private func macroChip(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(color)
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var menu7DaysSection: some View {
        // Minimalist 7-Day Circular Strip (Lean AI / Caltalk pattern)
        HStack(spacing: 6) {
            ForEach(1...7, id: \.self) { day in
                let active = selectedDay == day
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        selectedDay = day
                    }
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    VStack(spacing: 3) {
                        Text("H\(day)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        Circle()
                            .fill(active ? .white : KaloTheme.emerald.opacity(0.4))
                            .frame(width: 4, height: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(active ? Color.primary : KaloTheme.card(scheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(active ? .clear : KaloTheme.hairline(scheme), lineWidth: 1))
                    .foregroundStyle(active ? (scheme == .dark ? .black : .white) : .primary)
                }
            }
        }

        if let dayPlan = store.activeBracket?.days.first(where: { $0.day == selectedDay }) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(dayPlan.theme)
                        .font(.subheadline.weight(.bold))
                    Spacer()
                    Text("~\(dayPlan.totalCalories) kkal")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(KaloTheme.emerald)
                        .monospacedDigit()
                }
                .padding(.horizontal, 4)

                ForEach(dayPlan.meals) { meal in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(meal.slot)
                                .font(.subheadline.weight(.bold))
                            Text(meal.timeHint)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(KaloTheme.elevated(scheme), in: Capsule())
                            Spacer()
                            Text("\(meal.calories) kkal")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(KaloTheme.emerald)
                                .monospacedDigit()
                        }

                        Text(meal.menu)
                            .font(.subheadline)
                            .foregroundStyle(.primary)

                        HStack(spacing: 14) {
                            Label("Protein \(meal.proteinG)g", systemImage: "bolt.heart.fill")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(KaloTheme.steelBlue)
                            Label("Serat \(meal.fiberG)g", systemImage: "leaf.fill")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(KaloTheme.sageGreen)
                        }
                    }
                    .bentoCard(cornerRadius: 20, padding: 15)
                }
            }
        }
    }

    private var antiBuncitGuideSection: some View {
        VStack(spacing: 12) {
            ForEach(store.dietBundle?.antiBuncitGuides ?? []) { guide in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Image(systemName: guide.icon)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(KaloTheme.emerald)
                            .frame(width: 36, height: 36)
                            .background(KaloTheme.emerald.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(guide.title)
                                .font(.subheadline.weight(.bold))
                            Text(guide.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    ForEach(guide.bullets, id: \.self) { bullet in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(KaloTheme.emerald)
                                .frame(width: 5, height: 5)
                                .padding(.top, 6)
                            Text(bullet)
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .bentoCard(cornerRadius: 22, padding: 16)
            }
        }
    }

    private var smartSwapsSection: some View {
        VStack(spacing: 12) {
            ForEach(store.dietBundle?.smartSwaps ?? []) { swap in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("−\(swap.savedKcal) kkal")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(KaloTheme.emerald, in: Capsule())
                        Spacer()
                    }

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("BATASI")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(KaloTheme.coralRed)
                            Text(swap.avoidName)
                                .font(.caption.weight(.semibold))
                            Text("\(swap.avoidKcal) kkal")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(KaloTheme.coralRed.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                        Image(systemName: "arrow.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("PILIH INI")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(KaloTheme.sageGreen)
                            Text(swap.chooseName)
                                .font(.caption.weight(.semibold))
                            Text("\(swap.chooseKcal) kkal")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(KaloTheme.sageGreen.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    Text(swap.reason)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .bentoCard(cornerRadius: 22, padding: 15)
            }
        }
    }
}
