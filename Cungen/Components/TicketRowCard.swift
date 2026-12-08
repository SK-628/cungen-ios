import SwiftUI
import UIKit

/// 横向票根账单行卡片（用于日历页与搜索结果，还原参考图撕口 + 印章 + 右侧副券金额）
struct TicketRowCard: View {
    @Environment(SubscriptionStore.self) private var store
    let item: SubscriptionItem
    var onEdit: (() -> Void)? = nil

    var body: some View {
        let cnyAmount = item.amountInCNY(rates: store.exchangeRates)
        let weekday = store.weekdayString(forDay: item.billingDay)

        GeometryReader { geo in
            let splitX = geo.size.width * 0.70

            ZStack(alignment: .leading) {
                // 左侧白色主券 + 右侧品牌淡色副券
                HStack(spacing: 0) {
                    Color.white
                        .frame(width: splitX)
                    Color(hex: item.brand.ticketTintHex)
                        .frame(maxWidth: .infinity)
                }

                // 撕口虚线分割
                Path { path in
                    path.move(to: CGPoint(x: splitX, y: 10))
                    path.addLine(to: CGPoint(x: splitX, y: geo.size.height - 10))
                }
                .stroke(Color.black.opacity(0.08), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                HStack(spacing: 0) {
                    // 左侧主体信息
                    HStack(spacing: 12) {
                        BrandIconView(brand: item.brand, size: 42, showSquircleBackground: true)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name)
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)

                            HStack(spacing: 5) {
                                Text("\(store.displayedMonth)月\(item.billingDay)日 \(weekday)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)

                                if item.isAppStoreSource {
                                    Image(systemName: "a.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color(hex: "#007AFF"))
                                } else {
                                    Image(systemName: "creditcard.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color(hex: "#D94654"))
                                }

                                Text(item.paymentSourceLabel)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer(minLength: 4)

                        if item.isPaidThisMonth {
                            PaidStampView(dateText: item.paidDateText ?? "\(store.displayedMonth).\(item.billingDay)", size: 44)
                                .padding(.trailing, 6)
                                .transition(.scale(scale: 1.35).combined(with: .opacity))
                        }
                    }
                    .padding(.leading, 14)
                    .padding(.trailing, 8)
                    .frame(width: splitX)

                    // 右侧副券金额
                    VStack(alignment: .center, spacing: 2) {
                        Text(String(format: "¥%.2f", cnyAmount))
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                            .minimumScaleFactor(0.75)
                            .lineLimit(1)

                        if item.currency != .cny {
                            Text(String(format: "%@%.2f", item.currency.symbol, item.amount))
                                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 6)
                }
            }
            .clipShape(HorizontalTicketShape(cornerRadius: 18, notchRadius: 7, notchPositionRatio: 0.70))
            .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
        }
        .frame(height: 78)
        .contentShape(Rectangle())
        .onTapGesture {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                store.togglePaid(id: item.id)
            }
        }
        .contextMenu {
            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                    store.togglePaid(id: item.id)
                }
            } label: {
                Label(item.isPaidThisMonth ? "标记为待扣" : "盖章标记已扣", systemImage: item.isPaidThisMonth ? "arrow.uturn.backward" : "checkmark.seal.fill")
            }

            if let onEdit {
                Button {
                    onEdit()
                } label: {
                    Label("编辑订阅", systemImage: "pencil")
                }
            }

            Button(role: .destructive) {
                withAnimation {
                    store.deleteSubscription(id: item.id)
                }
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }
}
