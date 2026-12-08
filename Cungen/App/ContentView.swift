import SwiftUI

struct ContentView: View {
    @Environment(SubscriptionStore.self) private var store

    @State private var selectedTab: AppTab = .overview
    @State private var showingAddSubscription = false
    @State private var showingAIQuickAdd = false
    @State private var showingSearch = false
    @State private var editingSubscription: SubscriptionItem?

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .overview:
                    OverviewView(
                        onAddTap: { showingAddSubscription = true },
                        onAIQuickAddTap: { showingAIQuickAdd = true },
                        onEditSubscription: { editingSubscription = $0 },
                        onSwitchToWallet: {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                                selectedTab = .wallet
                            }
                        }
                    )
                case .calendar:
                    CalendarView(
                        onEditSubscription: { editingSubscription = $0 }
                    )
                case .reports:
                    ReportsView()
                case .wallet:
                    WalletView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            FloatingGlassTabBar(
                selectedTab: $selectedTab,
                onSearchTap: { showingSearch = true }
            )
        }
        .sheet(isPresented: $showingAddSubscription) {
            SubscriptionFormSheet(existing: nil)
        }
        .sheet(item: $editingSubscription) { item in
            SubscriptionFormSheet(existing: item)
        }
        .sheet(isPresented: $showingAIQuickAdd) {
            AIQuickAddSheet()
        }
        .sheet(isPresented: $showingSearch) {
            SearchSheet { item in
                editingSubscription = item
            }
        }
    }
}
