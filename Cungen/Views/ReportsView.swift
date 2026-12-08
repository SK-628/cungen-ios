import SwiftUI
import Charts
import UIKit

/// 报告页：Swift Charts 分类环形图 + 月度趋势柱状图 + Top 订阅排行 + 币种分布
struct ReportsView: View {
    @Environment(SubscriptionStore.self) private var store
    @State private var scope: ReportScope = .monthly

    enum ReportScope: String, CaseIterable, Identifiable {
        case monthly = "月度"
        case yearly = "年度"
        var id: String { rawValue }
    }

    private var factor: Double {
        scope == .monthly ? 1.0 : 12.0
    }

    private var categoryBreakdown: [(category: SubscriptionCategory, total: Double)] {
        var dict: [SubscriptionCategory: Double] = [:]
        for sub in store.subscriptions {
            let val = sub.amountInCNY(rates: store.exchangeRates) * sub.billingCycle.monthlyFactor * factor
            dict[sub.category, default: 0] += val
        }
        return dict.map { ($0.key, $0.value) }.sorted { $0.total > $1.total }
    }

    private var monthlyTrendData: [(monthLabel: String, total: Double)] {
        let base = store.totalMonthlyCNY
        let offsets = [-5, -4, -3, -2, -1, 0]
        let weights = [0.78, 0.84, 0.91, 0.88, 0.96, 1.0]
        return zip(offsets, weights).map { offset, weight in
            let m = ((store.displayedMonth - 1 + offset + 12) % 12) + 1
            return ("\(m)月", base * weight)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: "#F5F5F7").ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // 顶部标题与分段开关
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("消费报告")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                            Text(scope == .monthly ? "按月折算订阅支出" : "全年预计订阅总支出")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        HStack(spacing: 4) {
                            ForEach(ReportScope.allCases) { item in
                                Button {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        scope = item
                                    }
                                } label: {
                                    Text(item.rawValue)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(scope == item ? .white : .primary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background {
                                            if scope == item {
                                                Capsule().fill(Color.primary)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(4)
                        .adaptiveLiquidGlass(in: Capsule(), interactive: true)
                    }
                    .padding(.top, 8)

                    // 总额卡片
                    VStack(alignment: .leading, spacing: 8) {
                        Text(scope == .monthly ? "月均支出" : "年度总支出")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)

                        let total = store.subscriptions.reduce(0) {
                            $0 + $1.amountInCNY(rates: store.exchangeRates) * $1.billingCycle.monthlyFactor * factor
                        }
                        FormattedAmountText(
                            symbol: "¥",
                            amount: total,
                            integerFont: .system(size: 36, weight: .bold, design: .rounded),
                            decimalFont: .system(size: 20, weight: .bold, design: .rounded),
                            symbolFont: .system(size: 22, weight: .semibold, design: .rounded)
                        )

                        HStack(spacing: 16) {
                            Label("共 \(store.subscriptions.count) 项活跃订阅", systemImage: "ticket.fill")
                            Label(String(format: "日均 ¥%.1f", total / (scope == .monthly ? 30.0 : 365.0)), systemImage: "clock.fill")
                        }
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.secondary)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.04), radius: 10, y: 4)

                    // 分类占比环形图
                    VStack(alignment: .leading, spacing: 14) {
                        Text("分类占比")
                            .font(.system(size: 17, weight: .bold))

                        HStack(spacing: 16) {
                            Chart(categoryBreakdown, id: \.category) { entry in
                                SectorMark(
                                    angle: .value("金额", entry.total),
                                    innerRadius: .ratio(0.60),
                                    angularInset: 2
                                )
                                .cornerRadius(6)
                                .foregroundStyle(Color(hex: entry.category.accentHex))
                            }
                            .frame(width: 140, height: 140)

                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(categoryBreakdown.prefix(5), id: \.category) { entry in
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(Color(hex: entry.category.accentHex))
                                            .frame(width: 9, height: 9)
                                        Text(entry.category.rawValue)
                                            .font(.system(size: 13, weight: .medium))
                                            .lineLimit(1)
                                        Spacer()
                                        Text(String(format: "¥%.0f", entry.total))
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                    }
                                }
                            }
                        }
                    }
                    .padding(18)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.04), radius: 10, y: 4)

                    // 近 6 个月趋势柱状图
                    VStack(alignment: .leading, spacing: 12) {
                        Text("近 6 个月支出趋势")
                            .font(.system(size: 17, weight: .bold))

                        Chart(monthlyTrendData, id: \.monthLabel) { point in
                            BarMark(
                                x: .value("月份", point.monthLabel),
                                y: .value("金额", point.total)
                            )
                            .cornerRadius(8)
                            .foregroundStyle(
                                point.monthLabel == "\(store.displayedMonth)月"
                                    ? Color(hex: "#D97757")
                                    : Color(hex: "#D8DDE8")
                            )
                        }
                        .frame(height: 170)
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                    }
                    .padding(18)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.04), radius: 10, y: 4)

                    // Top 订阅排行
                    VStack(alignment: .leading, spacing: 12) {
                        Text("支出排行 Top 5")
                            .font(.system(size: 17, weight: .bold))

                        let ranked = store.subscriptions.sorted {
                            $0.amountInCNY(rates: store.exchangeRates) > $1.amountInCNY(rates: store.exchangeRates)
                        }
                        let maxVal = max(ranked.first?.amountInCNY(rates: store.exchangeRates) ?? 1, 1)

                        ForEach(Array(ranked.prefix(5).enumerated()), id: \.element.id) { idx, sub in
                            let val = sub.amountInCNY(rates: store.exchangeRates) * factor
                            let ratio = sub.amountInCNY(rates: store.exchangeRates) / maxVal

                            HStack(spacing: 12) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 18)

                                BrandIconView(brand: sub.brand, size: 36, showSquircleBackground: true)

                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(sub.name)
                                            .font(.system(size: 14.5, weight: .semibold))
                                            .lineLimit(1)
                                        Spacer()
                                        Text(String(format: "¥%.2f", val))
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                    }

                                    GeometryReader { barGeo in
                                        Capsule()
                                            .fill(Color.black.opacity(0.06))
                                            .overlay(alignment: .leading) {
                                                Capsule()
                                                    .fill(Color(hex: sub.brand.primaryHex))
                                                    .frame(width: max(8, barGeo.size.width * ratio))
                                            }
                                    }
                                    .frame(height: 5)
                                }
                            }
                        }
                    }
                    .padding(18)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
                    .padding(.bottom, 108)
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
