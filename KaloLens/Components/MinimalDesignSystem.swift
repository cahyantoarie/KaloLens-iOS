import SwiftUI

/// "Calm Botanical Wellness" Design System (PRD v1.4)
/// Elevated synthesis of Fastic (4.9★ App Store) calm score/fasting UX + Botanical Jade iOS minimalism.
enum KaloTheme {
    static let emerald = Color(red: 0.000, green: 0.659, blue: 0.420)    // #00A86B Fresh Botanical Jade
    static let brightJade = Color(red: 0.063, green: 0.725, blue: 0.506) // #10B981 Luminous Jade
    static let deepPine = Color(red: 0.059, green: 0.161, blue: 0.133)   // #0F2922 Deep Pine CTA
    static let skyWater = Color(red: 0.231, green: 0.620, blue: 1.000)   // #3B9EFF Sky Hydration
    static let tealFasting = Color(red: 0.078, green: 0.722, blue: 0.651)// #14B8A6 Fasting Window
    static let steelBlue = Color(red: 0.231, green: 0.510, blue: 0.965)  // #3B82F6
    static let warmAmber = Color(red: 0.961, green: 0.620, blue: 0.043)  // #F59E0B Warm Gold-Amber
    static let softPlum = Color(red: 0.545, green: 0.361, blue: 0.965)   // #8B5CF6
    static let sageGreen = Color(red: 0.086, green: 0.639, blue: 0.290)  // #16A34A
    static let coralRed = Color(red: 0.863, green: 0.149, blue: 0.149)   // #DC2626

    static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.043, green: 0.055, blue: 0.051) // #0B0E0D Deep Obsidian Pine
            : Color(red: 0.965, green: 0.973, blue: 0.969) // #F6F8F7 Soft Botanical Alabaster
    }

    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.075, green: 0.094, blue: 0.086) // #131816
            : Color.white
    }

    static func elevated(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.106, green: 0.133, blue: 0.122) // #1B221F
            : Color(red: 0.953, green: 0.965, blue: 0.961) // #F3F6F5 Cool Mist Tile
    }

    static func warmSand(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.118, green: 0.145, blue: 0.133) // #1E2522
            : Color(red: 0.965, green: 0.957, blue: 0.937) // #F6F4EF Warm Sand Pill
    }

    static func sageBannerGradient(_ scheme: ColorScheme) -> LinearGradient {
        if scheme == .dark {
            return LinearGradient(
                colors: [Color(red: 0.071, green: 0.157, blue: 0.129), Color(red: 0.059, green: 0.122, blue: 0.102)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color(red: 0.910, green: 0.969, blue: 0.941), Color(red: 0.953, green: 0.984, blue: 0.969)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func hairline(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.125, green: 0.165, blue: 0.149) // #202A26
            : Color(red: 0.059, green: 0.161, blue: 0.133).opacity(0.08)
    }
}

struct BentoCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(KaloTheme.card(scheme), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1)
            )
            .shadow(color: scheme == .dark ? .clear : .black.opacity(0.03), radius: 12, x: 0, y: 5)
    }
}

extension View {
    func bentoCard(cornerRadius: CGFloat = 22, padding: CGFloat = 16) -> some View {
        modifier(BentoCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

/// Two-tone editorial header
struct EditorialHeader: View {
    let primary: String
    let muted: String
    var badge: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(primary)
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(muted)
                    .font(.system(size: 25, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let badge {
                Text(badge)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(KaloTheme.emerald)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(KaloTheme.emerald.opacity(0.12), in: Capsule())
            }
        }
    }
}

/// 4-Column Inline Macro Strip (clean tabular layout for meal cards)
struct InlineMacroStrip: View {
    let calories: Int
    let proteinG: Double
    let carbsG: Double
    let fatG: Double
    let accentColor: Color

    var body: some View {
        HStack(spacing: 0) {
            macroCol(value: "\(calories)", unit: "kkal", color: accentColor)
            macroCol(value: "\(Int(proteinG.rounded()))g", unit: "Protein", color: .primary)
            macroCol(value: "\(Int(carbsG.rounded()))g", unit: "Karbo", color: .primary)
            macroCol(value: "\(Int(fatG.rounded()))g", unit: "Lemak", color: .primary)
        }
    }

    private func macroCol(value: String, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .monospacedDigit()
            Text(unit)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Thin-stroke circular progress macro bento tile
struct MiniMacroRingTile: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let valueText: String
    let subtitle: String
    let progress: Double
    let tint: Color

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(tint.opacity(0.14), lineWidth: 5.5)
                Circle()
                    .trim(from: 0, to: min(1.0, max(0.04, progress)))
                    .stroke(tint, style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.45, dampingFraction: 0.82), value: progress)

                Text(valueText)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            .frame(width: 54, height: 54)

            VStack(spacing: 1) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .background(KaloTheme.card(scheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(KaloTheme.hairline(scheme), lineWidth: 1)
        )
    }
}

/// Segmented 180-degree semi-circular BMI gauge
struct SegmentedBMIGauge: View {
    let bmi: Double
    let statusLabel: String
    let isElderly: Bool

    private var normalizedAngle: Double {
        let clamped = min(35.0, max(15.0, bmi))
        return (clamped - 15.0) / 20.0
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .bottom) {
                arcSegment(start: 0.00, end: 0.175, color: KaloTheme.steelBlue)
                arcSegment(start: 0.19, end: isElderly ? 0.39 : 0.395, color: KaloTheme.emerald)
                arcSegment(start: 0.41, end: isElderly ? 0.60 : 0.505, color: isElderly ? KaloTheme.emerald : KaloTheme.warmAmber)
                arcSegment(start: isElderly ? 0.615 : 0.52, end: 1.00, color: KaloTheme.coralRed)

                GeometryReader { geo in
                    let radius = min(geo.size.width / 2, geo.size.height) - 10
                    let center = CGPoint(x: geo.size.width / 2, y: geo.size.height - 6)
                    let angleRad = Double.pi * (1.0 - normalizedAngle)
                    let x = center.x + CGFloat(cos(angleRad)) * radius
                    let y = center.y - CGFloat(sin(angleRad)) * radius

                    Circle()
                        .fill(Color.white)
                        .overlay(Circle().strokeBorder(Color.primary, lineWidth: 3))
                        .frame(width: 16, height: 16)
                        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                        .position(x: x, y: y)
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: normalizedAngle)
                }

                VStack(spacing: 2) {
                    Text(String(format: "%.1f", bmi))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(statusLabel)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(KaloTheme.emerald)
                }
                .padding(.bottom, 6)
            }
            .frame(height: 122)

            HStack {
                Text("15").font(.caption2).foregroundStyle(.secondary)
                Spacer()
                Text(isElderly ? "23.0 Optimal" : "18.5 – 22.9 Ideal").font(.caption2.weight(.semibold)).foregroundStyle(KaloTheme.emerald)
                Spacer()
                Text("35").font(.caption2).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
        }
    }

    private func arcSegment(start: Double, end: Double, color: Color) -> some View {
        SemiCircleArc()
            .trim(from: start, to: end)
            .stroke(color, style: StrokeStyle(lineWidth: 11, lineCap: .round))
            .padding(10)
    }
}

private struct SemiCircleArc: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(rect.width / 2, rect.height)
        let center = CGPoint(x: rect.midX, y: rect.maxY - 6)
        path.addArc(center: center, radius: radius, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        return path
    }
}

/// 4-Segment Squircle-Arc Jade Reticle (differentiated from plain orange circle)
struct SquircleArcReticle: View {
    @State private var sweepDown = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 64, style: .continuous)
                .trim(from: 0.04, to: 0.21)
                .stroke(KaloTheme.brightJade, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            RoundedRectangle(cornerRadius: 64, style: .continuous)
                .trim(from: 0.29, to: 0.46)
                .stroke(KaloTheme.brightJade, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            RoundedRectangle(cornerRadius: 64, style: .continuous)
                .trim(from: 0.54, to: 0.71)
                .stroke(KaloTheme.brightJade, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            RoundedRectangle(cornerRadius: 64, style: .continuous)
                .trim(from: 0.79, to: 0.96)
                .stroke(KaloTheme.brightJade, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))

            // Glowing Emerald Scan Beam
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, KaloTheme.brightJade.opacity(0.85), .white, KaloTheme.brightJade.opacity(0.85), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 2.5)
                .shadow(color: KaloTheme.brightJade.opacity(0.9), radius: 10)
                .padding(.horizontal, 18)
                .offset(y: sweepDown ? 72 : -72)
                .animation(.easeInOut(duration: 2.1).repeatForever(autoreverses: true), value: sweepDown)
        }
        .onAppear { sweepDown = true }
    }
}

/// Docked Soft-Glass Bottom Bar with Raised Center Squircle-Round Jade Camera FAB (v1.3)
struct DockedCenterFABTabBar: View {
    @Binding var selectedTab: Int
    let onTapScan: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) {
                tabButton(tag: 0, title: "Menu", icon: "square.grid.2x2")
                tabButton(tag: 1, title: "Diet", icon: "leaf")
                Spacer().frame(width: 76)
                tabButton(tag: 2, title: "Target", icon: "chart.bar")
                tabButton(tag: 3, title: "Ideal", icon: "person")
            }
            .padding(.horizontal, 8)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(KaloTheme.card(scheme).opacity(0.96))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(KaloTheme.hairline(scheme))
                    .frame(height: 1)
            }

            // Center Protruding Squircle-Round Jade Camera Button (differentiated from round orange FAB)
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onTapScan()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(KaloTheme.emerald)
                        .frame(width: 58, height: 58)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(KaloTheme.card(scheme), lineWidth: 4)
                        )
                        .shadow(color: KaloTheme.emerald.opacity(0.38), radius: 14, x: 0, y: 6)

                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 23, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .offset(y: -22)
            .accessibilityLabel("Scan Foto Makanan")
        }
    }

    private func tabButton(tag: Int, title: String, icon: String) -> some View {
        let active = selectedTab == tag
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                selectedTab = tag
            }
            UISelectionFeedbackGenerator().selectionChanged()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: active ? "\(icon).fill" : icon)
                    .font(.system(size: 18, weight: active ? .bold : .medium))
                Text(title)
                    .font(.system(size: 10, weight: active ? .bold : .medium))
            }
            .foregroundStyle(active ? KaloTheme.emerald : .secondary)
            .frame(maxWidth: .infinity)
        }
    }
}

/// Fastic-inspired 270-degree Holistic Anti-Buncit Score Hero Arc Gauge (v1.4)
struct HolisticScoreArcGauge: View {
    let score: Int
    let subtitle: String
    @Environment(\.colorScheme) private var scheme

    private var progress: Double {
        min(1.0, max(0.05, Double(score) / 100.0))
    }

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0.125, to: 0.875)
                .stroke(KaloTheme.hairline(scheme), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(90))

            Circle()
                .trim(from: 0.125, to: 0.125 + 0.75 * progress)
                .stroke(
                    LinearGradient(
                        colors: [KaloTheme.emerald, KaloTheme.brightJade],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(90))
                .animation(.spring(response: 0.5, dampingFraction: 0.82), value: progress)

            VStack(spacing: 2) {
                Text("SKOR ANTI-BUNCIT")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Text("\(score)")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KaloTheme.emerald)
            }
        }
        .frame(width: 176, height: 176)
    }
}

/// 4-Pillar Color-Coded Tappable Mini Progress Ring (Fastic Score pattern, v1.4)
struct PillarMiniRingButton: View {
    let title: String
    let valueText: String
    let icon: String
    let progress: Double
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .stroke(tint.opacity(0.15), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: min(1.0, max(0.05, progress)))
                        .stroke(tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: progress)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(tint)
                }
                .frame(width: 46, height: 46)

                Text(title)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.primary)
                Text(valueText)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

/// 300-degree Fasting Timer Arc with Metabolic Milestone Icons pinned on the ring (Fastic Screenshot 2 pattern, v1.4)
struct FastingMilestoneRing: View {
    let progress: Double
    let primaryClock: String
    let topLabel: String
    let stageLabel: String
    let isFasting: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0.08, to: 0.92)
                .stroke(KaloTheme.hairline(scheme), style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(90))

            Circle()
                .trim(from: 0.08, to: 0.08 + 0.84 * min(1.0, max(isFasting ? 0.04 : 0.0, progress)))
                .stroke(
                    LinearGradient(
                        colors: [KaloTheme.emerald, KaloTheme.tealFasting],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 16, lineCap: .round)
                )
                .rotationEffect(.degrees(90))
                .animation(.spring(response: 0.5, dampingFraction: 0.82), value: progress)

            // 3 Metabolic Milestone Pins along the 300° ring (4h Stabil, 12h Bakar Lemak, 16h Pemulihan)
            milestoneBadge(fraction: 0.25, icon: "drop.fill", tint: KaloTheme.skyWater, reached: progress >= 0.25)
            milestoneBadge(fraction: 0.72, icon: "flame.fill", tint: KaloTheme.warmAmber, reached: progress >= 0.72)
            milestoneBadge(fraction: 0.98, icon: "sparkles", tint: KaloTheme.emerald, reached: progress >= 0.98)

            VStack(spacing: 4) {
                Text(topLabel.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Text(primaryClock)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text(stageLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isFasting ? KaloTheme.emerald : .secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
            }
        }
        .frame(width: 214, height: 214)
    }

    private func milestoneBadge(fraction: Double, icon: String, tint: Color, reached: Bool) -> some View {
        let angleDeg = 90.0 + (0.08 + 0.84 * fraction) * 360.0
        let angleRad = angleDeg * Double.pi / 180.0
        let radius: CGFloat = 107
        return ZStack {
            Circle()
                .fill(reached ? tint : KaloTheme.card(scheme))
                .frame(width: 26, height: 26)
                .overlay(Circle().strokeBorder(tint.opacity(0.6), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.10), radius: 4, y: 2)
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(reached ? .white : tint)
        }
        .offset(x: CGFloat(cos(angleRad)) * radius, y: CGFloat(sin(angleRad)) * radius)
    }
}

