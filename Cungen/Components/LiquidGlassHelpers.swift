import SwiftUI
import UIKit

/// 兼容 iOS 26 原生 Liquid Glass 与 iOS 18 毛玻璃回退的修饰器
struct AdaptiveLiquidGlassModifier<S: InsettableShape>: ViewModifier {
    let shape: S
    var isInteractive: Bool = true
    var tintColor: Color? = nil

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if let tintColor {
                content
                    .glassEffect(
                        isInteractive ? .regular.tint(tintColor).interactive() : .regular.tint(tintColor),
                        in: shape
                    )
            } else {
                content
                    .glassEffect(
                        isInteractive ? .regular.interactive() : .regular,
                        in: shape
                    )
            }
        } else {
            fallbackGlass(content)
        }
        #else
        fallbackGlass(content)
        #endif
    }

    @ViewBuilder
    private func fallbackGlass(_ content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: shape)
            .overlay {
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.65), .white.opacity(0.15), .white.opacity(0.35)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
    }
}

extension View {
    func adaptiveLiquidGlass<S: InsettableShape>(
        in shape: S = Capsule(),
        interactive: Bool = true,
        tint: Color? = nil
    ) -> some View {
        modifier(AdaptiveLiquidGlassModifier(shape: shape, isInteractive: interactive, tintColor: tint))
    }
}

enum AppTab: Int, CaseIterable, Identifiable {
    case overview = 0
    case calendar = 1
    case reports = 2
    case wallet = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .overview: return "概览"
        case .calendar: return "日历"
        case .reports: return "报告"
        case .wallet: return "钱包"
        }
    }

    var sfSymbol: String {
        switch self {
        case .overview: return "list.bullet.rectangle.portrait"
        case .calendar: return "calendar"
        case .reports: return "chart.bar.fill"
        case .wallet: return "wallet.bifold"
        }
    }
}

/// 底部悬浮液态玻璃导航栏（支持按住横向滑动切换 Tab + 独立右侧搜索圆钮）
struct FloatingGlassTabBar: View {
    @Binding var selectedTab: AppTab
    var onSearchTap: () -> Void

    @Namespace private var tabHighlightNamespace
    @State private var isDraggingBar = false

    private let impactFeedback = UISelectionFeedbackGenerator()

    var body: some View {
        HStack(spacing: 12) {
            GeometryReader { geo in
                let tabWidth = geo.size.width / CGFloat(AppTab.allCases.count)

                HStack(spacing: 0) {
                    ForEach(AppTab.allCases) { tab in
                        let isSelected = selectedTab == tab
                        Button {
                            selectTab(tab)
                        } label: {
                            VStack(spacing: 3) {
                                Image(systemName: tab.sfSymbol)
                                    .font(.system(size: 18, weight: isSelected ? .semibold : .medium))
                                Text(tab.title)
                                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                            }
                            .foregroundStyle(isSelected ? Color(hex: "#007AFF") : Color.primary.opacity(0.75))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(Color.primary.opacity(0.08))
                                        .padding(4)
                                        .matchedGeometryEffect(id: "ActiveTabPill", in: tabHighlightNamespace)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .contentShape(Capsule())
                .simultaneousGesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { value in
                            isDraggingBar = true
                            let rawIndex = Int(floor(value.location.x / max(tabWidth, 1)))
                            let clamped = max(0, min(AppTab.allCases.count - 1, rawIndex))
                            if let target = AppTab(rawValue: clamped), target != selectedTab {
                                selectTab(target)
                            }
                        }
                        .onEnded { _ in
                            isDraggingBar = false
                        }
                )
            }
            .frame(height: 60)
            .adaptiveLiquidGlass(in: Capsule(), interactive: true)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onSearchTap()
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(width: 60, height: 60)
            }
            .buttonStyle(.plain)
            .adaptiveLiquidGlass(in: Circle(), interactive: true)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 6)
    }

    private func selectTab(_ tab: AppTab) {
        guard tab != selectedTab else { return }
        impactFeedback.selectionChanged()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            selectedTab = tab
        }
    }
}
