import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Int = 0
    @State private var showScannerFullScreen: Bool = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case 0:
                    DiscoverMenuView(
                        onOpenScanner: { showScannerFullScreen = true },
                        onOpenDietPlan: { selectedTab = 1 }
                    )
                case 1:
                    DietPlanView()
                case 2:
                    TargetAndSessionView(sectionMode: .sessionOnly)
                default:
                    TargetAndSessionView(sectionMode: .idealAndProfile)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(KaloTheme.canvas(scheme).ignoresSafeArea())

            DockedCenterFABTabBar(selectedTab: $selectedTab) {
                showScannerFullScreen = true
            }
        }
        .ignoresSafeArea(.keyboard)
        .fullScreenCover(isPresented: $showScannerFullScreen) {
            ScanView()
        }
    }
}
