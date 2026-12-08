import SwiftUI
import UIKit

/// 钱包页：银行卡 & 外区账户管理 + 随卡面配色的可斜撕保护膜（对齐 v0.7.0-v0.8.1 特性）
struct WalletView: View {
    @Environment(SubscriptionStore.self) private var store
    @State private var showingAddWallet = false
    @State private var editingWallet: WalletAccount?

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: "#F5F5F7").ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // 顶部栏
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("钱包")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                            Text("从卡片右侧中间向左下斜撕可揭开保护膜")
                                .font(.system(size: 12.5))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        HStack(spacing: 10) {
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    store.resetAllFilms()
                                }
                            } label: {
                                Image(systemName: "sparkles.rectangle.stack")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.primary)
                                    .frame(width: 40, height: 40)
                            }
                            .buttonStyle(.plain)
                            .adaptiveLiquidGlass(in: Circle(), interactive: true)
                            .accessibilityLabel("重新贴上保护膜")

                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                showingAddWallet = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.primary)
                                    .frame(width: 40, height: 40)
                            }
                            .buttonStyle(.plain)
                            .adaptiveLiquidGlass(in: Circle(), interactive: true)
                        }
                    }
                    .padding(.top, 8)

                    // 净资产汇总条
                    let totalBalanceCNY = store.wallets.reduce(0) { $0 + $1.balanceInCNY(rates: store.exchangeRates) }
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("账户总余额（折合人民币）")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(.secondary)
                            FormattedAmountText(
                                symbol: "¥",
                                amount: totalBalanceCNY,
                                integerFont: .system(size: 28, weight: .bold, design: .rounded),
                                decimalFont: .system(size: 16, weight: .bold, design: .rounded),
                                symbolFont: .system(size: 18, weight: .semibold, design: .rounded)
                            )
                        }
                        Spacer()
                        if store.insufficientWalletCount > 0 {
                            VStack(alignment: .trailing, spacing: 3) {
                                Text("\(store.insufficientWalletCount) 张余额不足")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Color(hex: "#D94654"))
                                Text(String(format: "总缺口 ¥%.0f", store.totalDeficitCNY))
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(hex: "#D94654").opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.04), radius: 10, y: 4)

                    // 银行卡与账户卡片列表
                    ForEach(store.wallets) { wallet in
                        PeelableWalletCard(
                            wallet: wallet,
                            cnyBalance: wallet.balanceInCNY(rates: store.exchangeRates),
                            shortfall: store.shortfallInfo(for: wallet),
                            month: store.displayedMonth,
                            onPeelComplete: {
                                store.peelFilm(walletId: wallet.id)
                            },
                            onEditTap: {
                                editingWallet = wallet
                            }
                        )
                    }

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 16)
            }
        }
        .sheet(isPresented: $showingAddWallet) {
            WalletFormSheet(existing: nil)
        }
        .sheet(item: $editingWallet) { wallet in
            WalletFormSheet(existing: wallet)
        }
    }
}

/// 带「右侧中间可斜撕保护膜」与丝绸高光动效的实体质感钱包卡片
private struct PeelableWalletCard: View {
    let wallet: WalletAccount
    let cnyBalance: Double
    let shortfall: (isInsufficient: Bool, firstShortfallDay: Int?, deficitCNY: Double)
    let month: Int
    var onPeelComplete: () -> Void
    var onEditTap: () -> Void

    @State private var peelProgress: CGFloat = 0 // 0 = 完好贴膜, 1 = 完全撕除
    @State private var isDraggingFilm: Bool = false
    @State private var sheenPhase: Float = 0.2

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        let textColor: Color = wallet.style.isLightCard ? .primary : .white
        let subColor: Color = wallet.style.isLightCard ? .secondary : .white.opacity(0.76)

        ZStack {
            // 卡片本体
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let t = Float(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6.0) / 6.0)

                ZStack(alignment: .topLeading) {
                    LinearGradient(
                        colors: wallet.style.gradientHexes.map { Color(hex: $0) },
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    // 白卡微水波纹高光装饰
                    if wallet.style.isLightCard {
                        Circle()
                            .fill(.white.opacity(0.45))
                            .frame(width: 210, height: 210)
                            .blur(radius: 26)
                            .offset(x: 160, y: -60)
                    } else {
                        Circle()
                            .fill(.white.opacity(0.10))
                            .frame(width: 190, height: 190)
                            .blur(radius: 18)
                            .offset(x: 190, y: -50)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            HStack(spacing: 8) {
                                Image(systemName: wallet.isAppStore ? "a.circle.fill" : "creditcard.fill")
                                    .font(.system(size: 20))
                                    .foregroundStyle(wallet.style.isLightCard ? Color(hex: "#007AFF") : .white)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(wallet.name)
                                        .font(.system(size: 16.5, weight: .bold))
                                        .foregroundStyle(textColor)
                                    Text(wallet.regionOrBank)
                                        .font(.system(size: 12))
                                        .foregroundStyle(subColor)
                                }
                            }

                            Spacer()

                            if let digits = wallet.lastFourDigits, !digits.isEmpty {
                                Text("•••• \(digits)")
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(subColor)
                            }

                            Button {
                                onEditTap()
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(subColor)
                                    .padding(8)
                                    .background(textColor.opacity(0.08), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer(minLength: 4)

                        HStack(alignment: .lastTextBaseline) {
                            VStack(alignment: .leading, spacing: 4) {
                                FormattedAmountText(
                                    symbol: wallet.currency.symbol,
                                    amount: wallet.balance,
                                    integerFont: .system(size: 30, weight: .bold, design: .rounded),
                                    decimalFont: .system(size: 17, weight: .bold, design: .rounded),
                                    symbolFont: .system(size: 19, weight: .semibold, design: .rounded),
                                    color: textColor
                                )

                                let cnyText = String(format: "%@¥%.2f", cnyBalance < 0 ? "-" : "", abs(cnyBalance))
                                Text("折合 \(cnyText)")
                                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                    .foregroundStyle(subColor)
                            }

                            Spacer()

                            if shortfall.isInsufficient, let day = shortfall.firstShortfallDay {
                                Text("\(month)月\(day)日余额不足")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color(hex: "#D94654"), in: Capsule())
                            }
                        }
                    }
                    .padding(20)
                }
                .layerEffect(
                    ShaderLibrary.cardSheenEffect(.float2(340, 180), .float(t * 1.4 - 0.2)),
                    maxSampleOffset: .zero
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            // 可斜撕保护膜层（随卡面配色）
            if wallet.hasProtectiveFilm && peelProgress < 0.99 {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height

                    ZStack {
                        // 半透明雾面保护膜 + 随卡面配色光泽
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(hex: wallet.style.filmTintHex).opacity(0.24))
                            .background(.ultraThinMaterial.opacity(0.55), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay {
                                DiagonalStripesView(stripeColor: .white.opacity(0.14), spacing: 11, lineWidth: 1.5)
                                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .strokeBorder(.white.opacity(0.55), lineWidth: 1.2)
                            }
                            // 沿对角线斜撕裁剪
                            .mask {
                                DiagonalPeelMask(progress: peelProgress)
                            }

                        // 撕开的卷边反光折痕
                        if peelProgress > 0.02 {
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [.clear, .white.opacity(0.7), Color(hex: wallet.style.filmTintHex).opacity(0.45), .clear],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 26, height: h * 2.2)
                                .rotationEffect(.degrees(26))
                                .offset(x: (w * 0.5) - peelProgress * (w * 1.28))
                                .blur(radius: 1.5)
                        }

                        // 右侧中间斜撕拉手提示条
                        HStack {
                            Spacer()
                            VStack(spacing: 4) {
                                Image(systemName: "arrow.down.left")
                                    .font(.system(size: 11, weight: .bold))
                                Text("斜撕")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 7)
                            .background(Color(hex: wallet.style.filmTintHex).opacity(0.88), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                            .padding(.trailing, 8)
                            .opacity(Double(max(0, 1.0 - peelProgress * 2.8)))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { value in
                                // 从右侧中间向左下斜撕：负 X 与正 Y 推动撕膜进度
                                let dx = max(0, -value.translation.width)
                                let dy = max(0, value.translation.height)
                                let combined = (dx * 0.8 + dy * 0.45) / max(w * 0.85, 1)
                                let clamped = min(max(combined, 0), 1.0)
                                if abs(clamped - peelProgress) > 0.12 {
                                    lightImpact.impactOccurred()
                                }
                                peelProgress = clamped
                                isDraggingFilm = true
                            }
                            .onEnded { _ in
                                isDraggingFilm = false
                                if peelProgress > 0.42 {
                                    mediumImpact.impactOccurred()
                                    withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                                        peelProgress = 1.0
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                                        onPeelComplete()
                                        peelProgress = 0
                                    }
                                } else {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                        peelProgress = 0
                                    }
                                }
                            }
                    )
                }
            }
        }
        .frame(height: 184)
        .shadow(color: Color(hex: wallet.style.gradientHexes.first ?? "#000000").opacity(0.18), radius: 14, y: 6)
    }
}

/// 从右侧向左下斜角裁剪的保护膜遮罩
private struct DiagonalPeelMask: Shape {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let cutX = rect.maxX - progress * (rect.width + rect.height * 0.65)
        let skew = rect.height * 0.45
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: cutX + skew, y: rect.minY))
        p.addLine(to: CGPoint(x: cutX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// 添加 / 编辑钱包账户表单
private struct WalletFormSheet: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let existing: WalletAccount?

    @State private var name: String = ""
    @State private var regionOrBank: String = ""
    @State private var currency: CurrencyCode = .cny
    @State private var balanceText: String = ""
    @State private var style: WalletCardStyle = .deepIndigo
    @State private var isAppStore: Bool = false
    @State private var lastFour: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("账户信息") {
                    TextField("卡片/账户名称（如 Plasma 卡）", text: $name)
                    TextField("发卡行或区域说明", text: $regionOrBank)
                    Picker("币种", selection: $currency) {
                        ForEach(CurrencyCode.allCases) { c in
                            Text(c.displayName).tag(c)
                        }
                    }
                    TextField("当前余额（可填负数表示欠费）", text: $balanceText)
                        .keyboardType(.numbersAndPunctuation)
                    Toggle("App Store 区域账户", isOn: $isAppStore)
                    if !isAppStore {
                        TextField("卡号后四位（可选）", text: $lastFour)
                            .keyboardType(.numberPad)
                    }
                }

                Section("卡面配色") {
                    Picker("风格", selection: $style) {
                        ForEach(WalletCardStyle.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    .pickerStyle(.inline)
                }
            }
            .navigationTitle(existing == nil ? "添加账户" : "编辑账户")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let bal = Double(balanceText) ?? 0
                        if var updated = existing {
                            updated.name = name.isEmpty ? updated.name : name
                            updated.regionOrBank = regionOrBank
                            updated.currency = currency
                            updated.balance = bal
                            updated.style = style
                            updated.isAppStore = isAppStore
                            updated.lastFourDigits = lastFour.isEmpty ? nil : String(lastFour.prefix(4))
                            store.updateWallet(updated)
                        } else {
                            let newWallet = WalletAccount(
                                name: name.isEmpty ? "新账户" : name,
                                regionOrBank: regionOrBank.isEmpty ? "个人账户" : regionOrBank,
                                currency: currency,
                                balance: bal,
                                style: style,
                                isAppStore: isAppStore,
                                lastFourDigits: lastFour.isEmpty ? nil : String(lastFour.prefix(4)),
                                hasProtectiveFilm: true
                            )
                            store.addWallet(newWallet)
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let w = existing {
                    name = w.name
                    regionOrBank = w.regionOrBank
                    currency = w.currency
                    balanceText = String(format: "%.2f", w.balance)
                    style = w.style
                    isAppStore = w.isAppStore
                    lastFour = w.lastFourDigits ?? ""
                }
            }
        }
    }
}
