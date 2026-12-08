import SwiftUI
import UIKit

/// 概览页：氛围渐变 + 扇形票根轮播 + 红针刻度尺 + 已扣/待扣进度条 + 钱包缺口预警卡片
struct OverviewView: View {
    @Environment(SubscriptionStore.self) private var store
    var onAddTap: () -> Void
    var onAIQuickAddTap: () -> Void
    var onEditSubscription: (SubscriptionItem) -> Void
    var onSwitchToWallet: () -> Void

    @State private var focusedIndex: Int = 0
    @State private var dragOffsetX: CGFloat = 0
    private let selectionHaptic = UISelectionFeedbackGenerator()

    private var items: [SubscriptionItem] {
        store.upcomingSorted
    }

    private var currentItem: SubscriptionItem? {
        guard !items.isEmpty else { return nil }
        let safeIdx = max(0, min(focusedIndex, items.count - 1))
        return items[safeIdx]
    }

    var body: some View {
        let topHex = currentItem?.brand.ambientTopHex ?? "#4E2618"
        let midHex = currentItem?.brand.ambientMidHex ?? "#B26043"

        ZStack(alignment: .top) {
            // 随当前票根品牌色丝滑流转的氛围背景
            LinearGradient(
                stops: [
                    .init(color: Color(hex: topHex), location: 0.0),
                    .init(color: Color(hex: midHex), location: 0.48),
                    .init(color: Color(hex: "#F5F2F0"), location: 0.68),
                    .init(color: Color(hex: "#F6F5F3"), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.45), value: topHex)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    headerSection
                        .padding(.top, 10)
                        .padding(.horizontal, 20)

                    // 扇形票根轮播
                    fanTicketCarousel
                        .frame(height: 274)
                        .padding(.top, 12)

                    // 刻度尺滑块
                    rulerScrubber
                        .padding(.top, 4)
                        .padding(.bottom, 18)

                    // 底部汇总卡片面板
                    summarySheetSection
                        .padding(.horizontal, 14)
                        .padding(.bottom, 108)
                }
            }
        }
        .onChange(of: items.count) { _, newCount in
            if focusedIndex >= newCount {
                focusedIndex = max(0, newCount - 1)
            }
        }
    }

    // MARK: - 顶部倒计时与操作按钮

    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                if let item = currentItem {
                    let days = store.daysUntil(billingDay: item.billingDay)
                    Text(days == 0 ? "今天扣款" : "\(days) 天后")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())

                    Text("\(store.weekdayString(forDay: item.billingDay)) · \(store.displayedMonth)月\(item.billingDay)日")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.76))
                } else {
                    Text("暂无订阅")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("点击右上角 + 添加你的第一张存根")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }

            Spacer()

            HStack(spacing: 10) {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onAIQuickAddTap()
                } label: {
                    Image(systemName: "sparkles")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                }
                .buttonStyle(.plain)
                .adaptiveLiquidGlass(in: Circle(), interactive: true, tint: .white.opacity(0.12))

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onAddTap()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                }
                .buttonStyle(.plain)
                .adaptiveLiquidGlass(in: Circle(), interactive: true, tint: .white.opacity(0.12))
            }
        }
    }

    // MARK: - 扇形票根轮播

    private var fanTicketCarousel: some View {
        ZStack {
            if items.isEmpty {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.white.opacity(0.2))
                    .frame(width: 210, height: 240)
                    .overlay {
                        Text("轻点 + 添加订阅")
                            .foregroundStyle(.white.opacity(0.85))
                    }
            } else {
                let visibleOffsets = [-2, -1, 1, 2, 0] // 中心卡片最后绘制置于顶层
                ForEach(visibleOffsets, id: \.self) { relative in
                    let idx = focusedIndex + relative
                    if idx >= 0 && idx < items.count {
                        let item = items[idx]
                        let progress = CGFloat(relative) + (dragOffsetX / 150.0)
                        let angle = Double(progress) * 9.5
                        let xShift = progress * 44.0
                        let yShift = abs(progress) * 14.0
                        let scale = max(0.84, 1.0 - abs(progress) * 0.065)

                        FanTicketCardView(
                            item: item,
                            month: store.displayedMonth,
                            weekday: store.weekdayString(forDay: item.billingDay),
                            cnyAmount: item.amountInCNY(rates: store.exchangeRates),
                            isFocused: relative == 0
                        )
                        .scaleEffect(scale)
                        .rotationEffect(.degrees(angle), anchor: .bottom)
                        .offset(x: xShift, y: yShift)
                        .zIndex(relative == 0 ? 10 : Double(5 - abs(relative)))
                        .onTapGesture {
                            if relative == 0 {
                                onEditSubscription(item)
                            } else {
                                stepTo(idx)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 10)
                .onChanged { value in
                    dragOffsetX = value.translation.width
                }
                .onEnded { value in
                    let threshold: CGFloat = 45
                    var nextIndex = focusedIndex
                    if value.translation.width < -threshold {
                        nextIndex = min(items.count - 1, focusedIndex + 1)
                    } else if value.translation.width > threshold {
                        nextIndex = max(0, focusedIndex - 1)
                    }
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                        dragOffsetX = 0
                        if nextIndex != focusedIndex {
                            selectionHaptic.selectionChanged()
                            focusedIndex = nextIndex
                        }
                    }
                }
        )
    }

    // MARK: - 刻度尺滑块

    private var rulerScrubber: some View {
        let centerDay = currentItem?.billingDay ?? store.selectedDay
        let dayRange = (-4...4)

        return ZStack(alignment: .top) {
            VStack(spacing: 6) {
                HStack(spacing: 0) {
                    ForEach(dayRange, id: \.self) { offset in
                        let rawDay = centerDay + offset
                        let displayDay = ((rawDay - 1 + store.numberOfDaysInDisplayedMonth) % store.numberOfDaysInDisplayedMonth) + 1
                        let isCenter = offset == 0

                        VStack(spacing: 6) {
                            HStack(spacing: 7) {
                                Rectangle()
                                    .fill(Color.white.opacity(isCenter ? 0.0 : 0.65))
                                    .frame(width: 1.5, height: 14)
                                ForEach(0..<3, id: \.self) { _ in
                                    Rectangle()
                                        .fill(Color.white.opacity(0.32))
                                        .frame(width: 1, height: 7)
                                }
                            }
                            Text("\(displayDay)")
                                .font(.system(size: 11.5, weight: isCenter ? .bold : .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(isCenter ? 0.95 : 0.55))
                                .monospacedDigit()
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 12)
            }

            // 中央红色指针
            Capsule()
                .fill(Color(hex: "#E53935"))
                .frame(width: 2.5, height: 24)
                .shadow(color: Color(hex: "#E53935").opacity(0.45), radius: 4, y: 1)
                .offset(y: -4)
        }
        .frame(height: 44)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    let step = Int((-value.translation.width / 36.0).rounded())
                    if step != 0 {
                        let target = max(0, min(items.count - 1, focusedIndex + (step > 0 ? 1 : -1)))
                        if target != focusedIndex {
                            stepTo(target)
                        }
                    }
                }
        )
    }

    // MARK: - 底部汇总面板 + 钱包卡片

    private var summarySheetSection: some View {
        let total = max(store.totalMonthlyCNY, 0.01)
        let paidRatio = min(max(store.paidMonthlyCNY / total, 0.08), 0.92)

        return VStack(alignment: .leading, spacing: 14) {
            // 顶部小横条
            HStack {
                Spacer()
                Capsule()
                    .fill(Color.black.opacity(0.14))
                    .frame(width: 36, height: 4)
                Spacer()
            }
            .padding(.top, 2)

            // 月份与总额
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(store.displayedMonth)月")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.secondary)

                    FormattedAmountText(
                        symbol: "¥",
                        amount: store.totalMonthlyCNY,
                        integerFont: .system(size: 32, weight: .bold, design: .rounded),
                        decimalFont: .system(size: 18, weight: .bold, design: .rounded),
                        symbolFont: .system(size: 20, weight: .semibold, design: .rounded),
                        color: .primary
                    )
                }

                Spacer()

                Text("\(store.subscriptions.count) 笔")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            // 已扣 / 待扣 分割票根进度条
            GeometryReader { geo in
                let splitW = geo.size.width * paidRatio
                HStack(spacing: 0) {
                    // 已扣区
                    VStack(alignment: .leading, spacing: 2) {
                        Text("已扣")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.secondary)
                        Text(String(format: "¥%.2f", store.paidMonthlyCNY))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 12)
                    .frame(width: max(splitW, 96), height: 58, alignment: .leading)
                    .background(Color(hex: "#DCE4FA"))

                    // 待扣斜纹区
                    ZStack(alignment: .trailing) {
                        Color(hex: "#F1F2F6")
                        DiagonalStripesView()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("待扣")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.secondary)
                            Text(String(format: "¥%.2f", store.pendingMonthlyCNY))
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .padding(.horizontal, 12)
                    }
                    .frame(maxWidth: .infinity, minHeight: 58, maxHeight: 58)
                }
                .clipShape(HorizontalTicketShape(cornerRadius: 14, notchRadius: 6, notchPositionRatio: paidRatio))
            }
            .frame(height: 58)

            // 钱包余额 & 缺口卡片双列网格
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(store.wallets.prefix(2)) { wallet in
                    walletMiniCard(wallet)
                        .onTapGesture {
                            onSwitchToWallet()
                        }
                }
            }

            // 本周待扣 & 缺口提醒双列小卡
            HStack(spacing: 12) {
                let upcomingWeek = store.subscriptions.filter { !$0.isPaidThisMonth && store.daysUntil(billingDay: $0.billingDay) <= 7 }
                let weekTotal = upcomingWeek.reduce(0) { $0 + $1.amountInCNY(rates: store.exchangeRates) }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("本周待扣")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(upcomingWeek.count) 笔")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    FormattedAmountText(
                        symbol: "¥",
                        amount: weekTotal,
                        integerFont: .system(size: 22, weight: .bold, design: .rounded),
                        decimalFont: .system(size: 13, weight: .bold, design: .rounded),
                        symbolFont: .system(size: 14, weight: .semibold, design: .rounded)
                    )
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("资金缺口")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(store.insufficientWalletCount) 张不足")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(store.insufficientWalletCount > 0 ? Color(hex: "#D94654") : .secondary)
                    }
                    FormattedAmountText(
                        symbol: "¥",
                        amount: store.totalDeficitCNY,
                        integerFont: .system(size: 22, weight: .bold, design: .rounded),
                        decimalFont: .system(size: 13, weight: .bold, design: .rounded),
                        symbolFont: .system(size: 14, weight: .semibold, design: .rounded),
                        color: store.totalDeficitCNY > 0 ? Color(hex: "#D94654") : .primary
                    )
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onTapGesture {
                    onSwitchToWallet()
                }
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color(hex: "#FFF4EE").opacity(0.96), Color(hex: "#F8F7F5")],
                startPoint: .top,
                endPoint: .bottom
            ),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .shadow(color: .black.opacity(0.06), radius: 16, y: 4)
    }

    private func walletMiniCard(_ wallet: WalletAccount) -> some View {
        let info = store.shortfallInfo(for: wallet)
        let textColor: Color = wallet.style.isLightCard ? .primary : .white
        let subColor: Color = wallet.style.isLightCard ? .secondary : .white.opacity(0.75)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: wallet.isAppStore ? "a.circle.fill" : "creditcard.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(wallet.style.isLightCard ? Color(hex: "#007AFF") : .white.opacity(0.9))

                Text(wallet.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(textColor)
                    .lineLimit(1)
            }

            VStack(alignment: .leading, spacing: 3) {
                FormattedAmountText(
                    symbol: wallet.currency.symbol,
                    amount: wallet.balance,
                    integerFont: .system(size: 22, weight: .bold, design: .rounded),
                    decimalFont: .system(size: 13, weight: .bold, design: .rounded),
                    symbolFont: .system(size: 14, weight: .semibold, design: .rounded),
                    color: textColor
                )

                let cnyText = String(format: "%@¥%.2f", wallet.balance < 0 ? "-" : "", abs(wallet.balanceInCNY(rates: store.exchangeRates)))
                if info.isInsufficient, let day = info.firstShortfallDay {
                    Text("\(cnyText) · \(store.displayedMonth)月\(day)日不足")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(subColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } else {
                    Text(cnyText)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(subColor)
                        .lineLimit(1)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: wallet.style.gradientHexes.map { Color(hex: $0) },
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .shadow(color: Color(hex: wallet.style.gradientHexes.first ?? "#000000").opacity(0.18), radius: 10, y: 4)
    }

    private func stepTo(_ index: Int) {
        selectionHaptic.selectionChanged()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            focusedIndex = index
        }
    }
}

/// 单个扇形纵向票根卡片
private struct FanTicketCardView: View {
    let item: SubscriptionItem
    let month: Int
    let weekday: String
    let cnyAmount: Double
    let isFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                BrandIconView(brand: item.brand, size: 62, showSquircleBackground: true)
                    .padding(.top, 20)

                Text(item.name)
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .padding(.horizontal, 12)

                Text("\(month)月\(item.billingDay)日 \(weekday)")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 152)

            // 撕口虚线
            Line()
                .stroke(Color.black.opacity(0.14), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                .frame(height: 1)
                .padding(.horizontal, 18)

            VStack(spacing: 4) {
                FormattedAmountText(
                    symbol: "¥",
                    amount: cnyAmount,
                    integerFont: .system(size: 27, weight: .bold, design: .rounded),
                    decimalFont: .system(size: 15, weight: .bold, design: .rounded),
                    symbolFont: .system(size: 16, weight: .semibold, design: .rounded),
                    color: .primary
                )

                if item.currency != .cny {
                    Text(String(format: "%@%.2f", item.currency.symbol, item.amount))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 196, height: 244)
        .background(
            LinearGradient(
                colors: [.white, Color(hex: item.brand.ticketTintHex)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(VerticalTicketShape(cornerRadius: 24, notchRadius: 10, notchPositionRatio: 0.62))
        .shadow(color: .black.opacity(isFocused ? 0.18 : 0.10), radius: isFocused ? 18 : 8, y: isFocused ? 10 : 4)
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.width, y: rect.midY))
        return path
    }
}
