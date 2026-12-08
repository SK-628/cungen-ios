import SwiftUI
import UIKit

/// 日历页：Metal 水波日历 + 长按 0.2s 拖动选日 + 月/年切换 + 票根账单列表
struct CalendarView: View {
    @Environment(SubscriptionStore.self) private var store
    var onEditSubscription: (SubscriptionItem) -> Void

    @State private var isYearMode: Bool = false
    @State private var rippleOrigin: CGPoint = .zero
    @State private var rippleStartTime: Date = .distantPast
    @State private var rippleIntensity: Float = 0
    @State private var isScrubbingDays: Bool = false
    @State private var dayFrames: [Int: CGRect] = [:]

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        ZStack(alignment: .top) {
            // 顶部深灰雾感过渡到底部浅灰白（还原参考图日历页层次）
            LinearGradient(
                stops: [
                    .init(color: Color(hex: "#32353B"), location: 0.0),
                    .init(color: Color(hex: "#595D64"), location: 0.28),
                    .init(color: Color(hex: "#EAECEF"), location: 0.50),
                    .init(color: Color(hex: "#F5F5F7"), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    calendarHeader
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    if isYearMode {
                        yearOverviewGrid
                            .padding(.horizontal, 16)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    } else {
                        waterPoolCalendarCard
                            .padding(.horizontal, 16)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }

                    selectedDayListSection
                        .padding(.horizontal, 16)

                    monthlyAllListSection
                        .padding(.horizontal, 16)
                        .padding(.bottom, 108)
                }
            }
        }
    }

    // MARK: - 顶部月份与金额汇总

    private var calendarHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 10) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            store.shiftMonth(by: -1)
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.75))
                    }

                    Text(isYearMode ? "\(store.displayedYear)年" : "\(store.displayedMonth)月")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            store.shiftMonth(by: 1)
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }

                Spacer()

                Button {
                    lightImpact.impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        isYearMode.toggle()
                    }
                } label: {
                    Text(isYearMode ? "月" : "年")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 38)
                }
                .buttonStyle(.plain)
                .adaptiveLiquidGlass(in: Capsule(), interactive: true, tint: .white.opacity(0.14))
            }

            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(store.subscriptions.count) 笔")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))

                    FormattedAmountText(
                        symbol: "¥",
                        amount: store.totalMonthlyCNY,
                        integerFont: .system(size: 32, weight: .bold, design: .rounded),
                        decimalFont: .system(size: 18, weight: .bold, design: .rounded),
                        symbolFont: .system(size: 20, weight: .semibold, design: .rounded),
                        color: .white
                    )
                }

                Spacer()

                Text(String(format: "待扣 ¥%.2f", store.pendingMonthlyCNY))
                    .font(.system(size: 13.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                    .monospacedDigit()
            }
        }
    }

    // MARK: - Metal 水波日历面板

    private var waterPoolCalendarCard: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let now = timeline.date
            let elapsed = Float(now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600))
            let touchAge = Float(now.timeIntervalSince(rippleStartTime))

            GeometryReader { geo in
                let size = geo.size
                let leadingBlanks = store.firstWeekdayOffsetMondayBased
                let totalDays = store.numberOfDaysInDisplayedMonth
                let totalCells = leadingBlanks + totalDays
                let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)

                VStack(spacing: 10) {
                    // 星期标题
                    HStack(spacing: 8) {
                        ForEach(weekdays, id: \.self) { dayName in
                            Text(dayName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }

                    // 日期网格
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(0..<totalCells, id: \.self) { slot in
                            if slot < leadingBlanks {
                                Color.clear.frame(height: 44)
                            } else {
                                let day = slot - leadingBlanks + 1
                                dayCell(day: day)
                                    .background(
                                        GeometryReader { cellGeo in
                                            Color.clear
                                                .onAppear {
                                                    dayFrames[day] = cellGeo.frame(in: .named("WaterCalendarSpace"))
                                                }
                                                .onChange(of: store.displayedMonth) { _, _ in
                                                    dayFrames[day] = cellGeo.frame(in: .named("WaterCalendarSpace"))
                                                }
                                        }
                                    )
                            }
                        }
                    }
                }
                .padding(14)
                .coordinateSpace(name: "WaterCalendarSpace")
                .distortionEffect(
                    ShaderLibrary.waterPoolDistortion(
                        .float2(size),
                        .float(elapsed),
                        .float2(rippleOrigin),
                        .float(touchAge),
                        .float(rippleIntensity)
                    ),
                    maxSampleOffset: CGSize(width: 14, height: 14)
                )
                .contentShape(Rectangle())
                // 长按 0.2s 后拖动连续选日（对齐 v0.8.1 特性）
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.2)
                        .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named("WaterCalendarSpace")))
                        .onChanged { value in
                            switch value {
                            case .second(true, let drag):
                                isScrubbingDays = true
                                if let loc = drag?.location {
                                    triggerRipple(at: loc, intensity: 0.85)
                                    selectDay(at: loc)
                                }
                            default:
                                break
                            }
                        }
                        .onEnded { _ in
                            isScrubbingDays = false
                        }
                )
            }
            .frame(height: 316)
        }
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.white.opacity(0.62), .white.opacity(0.32)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(.white.opacity(0.65), lineWidth: 1)
                }
        )
        .shadow(color: .black.opacity(0.08), radius: 18, y: 8)
    }

    private func dayCell(day: Int) -> some View {
        let subs = store.subscriptions(onDay: day)
        let isSelected = store.selectedDay == day
        let isToday = store.isToday(day: day)

        return Button {
            if let frame = dayFrames[day] {
                triggerRipple(at: CGPoint(x: frame.midX, y: frame.midY), intensity: 1.0)
            }
            lightImpact.impactOccurred()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                store.selectedDay = day
            }
        } label: {
            ZStack {
                if subs.isEmpty {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isSelected ? Color.white.opacity(0.95) : Color.black.opacity(0.055))
                        .overlay {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Color(hex: "#007AFF").opacity(0.5), lineWidth: 1.5)
                            }
                        }

                    Text("\(day)")
                        .font(.system(size: 13.5, weight: isSelected ? .bold : .medium, design: .rounded))
                        .foregroundStyle(isSelected ? .primary : .secondary)
                        .monospacedDigit()
                } else {
                    // 多笔订阅叠放效果 + 单笔品牌图标
                    ZStack {
                        if subs.count > 1 {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(.white.opacity(0.85))
                                .rotationEffect(.degrees(-8))
                                .offset(x: -2, y: -1)
                                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
                        }
                        BrandIconView(brand: subs[0].brand, size: 42, showSquircleBackground: true)
                            .overlay {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.85), lineWidth: 1.8)
                                }
                            }
                    }
                }

                // 当天底部红色短横指示条（还原参考图 12月4日效果）
                if isToday {
                    VStack {
                        Spacer()
                        Capsule()
                            .fill(Color(hex: "#E53935"))
                            .frame(width: 16, height: 2.5)
                            .offset(y: 4)
                    }
                }
            }
            .frame(height: 44)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 年视图概览

    private var yearOverviewGrid: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
        return LazyVGrid(columns: cols, spacing: 10) {
            ForEach(1...12, id: \.self) { m in
                let isCurrent = m == store.displayedMonth
                Button {
                    lightImpact.impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        store.displayedMonth = m
                        isYearMode = false
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(m)月")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(isCurrent ? Color(hex: "#007AFF") : .primary)

                        Text(String(format: "¥%.0f", store.totalMonthlyCNY))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()

                        Text("\(store.subscriptions.count) 笔")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(isCurrent ? 0.98 : 0.82), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        if isCurrent {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Color(hex: "#007AFF").opacity(0.45), lineWidth: 1.5)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: - 选中日期的账单列表

    private var selectedDayListSection: some View {
        let daySubs = store.subscriptions(onDay: store.selectedDay)
        let dayTotal = daySubs.reduce(0) { $0 + $1.amountInCNY(rates: store.exchangeRates) }
        let weekday = store.weekdayString(forDay: store.selectedDay)
        let todaySuffix = store.isToday(day: store.selectedDay) ? " · 今天" : ""

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(store.displayedMonth)月\(store.selectedDay)日 \(weekday)\(todaySuffix)")
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(.primary)

                Spacer()

                Text(String(format: "¥%.2f", dayTotal))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 4)

            if daySubs.isEmpty {
                HStack {
                    Image(systemName: "water.waves")
                        .foregroundStyle(.secondary)
                    Text("这一天没有待扣账单，长按日历拖动可快速浏览其他日期")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                ForEach(daySubs) { item in
                    TicketRowCard(item: item) {
                        onEditSubscription(item)
                    }
                }
            }
        }
    }

    // MARK: - 当月全部账单

    private var monthlyAllListSection: some View {
        let sorted = store.subscriptions.sorted { $0.billingDay < $1.billingDay }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(store.displayedMonth)月")
                    .font(.system(size: 17, weight: .bold))
                Spacer()
                Text("\(sorted.count) 笔")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)
            .padding(.top, 6)

            Text(String(format: "已扣 ¥%.2f · 待扣 / 预计 ¥%.2f", store.paidMonthlyCNY, store.pendingMonthlyCNY))
                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, 2)

            ForEach(sorted) { item in
                TicketRowCard(item: item) {
                    onEditSubscription(item)
                }
            }
        }
    }

    private func triggerRipple(at point: CGPoint, intensity: Float) {
        rippleOrigin = point
        rippleStartTime = Date()
        rippleIntensity = intensity
    }

    private func selectDay(at point: CGPoint) {
        for (day, rect) in dayFrames {
            if rect.contains(point) {
                if store.selectedDay != day {
                    lightImpact.impactOccurred()
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.8)) {
                        store.selectedDay = day
                    }
                }
                break
            }
        }
    }
}
