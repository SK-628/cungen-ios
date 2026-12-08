import Foundation
import SwiftUI

struct PersistedState: Codable {
    var subscriptions: [SubscriptionItem]
    var wallets: [WalletAccount]
    var exchangeRates: [CurrencyCode: Double]
}

@Observable
@MainActor
final class SubscriptionStore {
    var subscriptions: [SubscriptionItem] = []
    var wallets: [WalletAccount] = []
    var exchangeRates: [CurrencyCode: Double] = [:]

    /// 当前选中的月份与年份
    var displayedYear: Int
    var displayedMonth: Int
    var selectedDay: Int

    private let saveURL: URL

    init() {
        let now = Date()
        let cal = Calendar.current
        self.displayedYear = cal.component(.year, from: now)
        self.displayedMonth = cal.component(.month, from: now)
        self.selectedDay = cal.component(.day, from: now)

        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.saveURL = docs.appendingPathComponent("cungen_store_v1.json")

        for code in CurrencyCode.allCases {
            exchangeRates[code] = code.defaultRateToCNY
        }

        if !loadFromDisk() {
            seedDemoData()
            saveToDisk()
        }
    }

    // MARK: - 统计计算

    var totalMonthlyCNY: Double {
        subscriptions.reduce(0) { $0 + $1.amountInCNY(rates: exchangeRates) }
    }

    var paidMonthlyCNY: Double {
        subscriptions.filter(\.isPaidThisMonth).reduce(0) { $0 + $1.amountInCNY(rates: exchangeRates) }
    }

    var pendingMonthlyCNY: Double {
        subscriptions.filter { !$0.isPaidThisMonth }.reduce(0) { $0 + $1.amountInCNY(rates: exchangeRates) }
    }

    var upcomingSorted: [SubscriptionItem] {
        let today = Calendar.current.component(.day, from: Date())
        return subscriptions.sorted { a, b in
            let da = daysUntil(billingDay: a.billingDay, from: today)
            let db = daysUntil(billingDay: b.billingDay, from: today)
            if da == db { return a.amountInCNY(rates: exchangeRates) > b.amountInCNY(rates: exchangeRates) }
            return da < db
        }
    }

    func daysUntil(billingDay: Int, from today: Int = Calendar.current.component(.day, from: Date())) -> Int {
        let daysInMonth = numberOfDaysInDisplayedMonth
        let clampedBill = min(max(billingDay, 1), daysInMonth)
        if clampedBill >= today {
            return clampedBill - today
        } else {
            return (daysInMonth - today) + clampedBill
        }
    }

    var numberOfDaysInDisplayedMonth: Int {
        var comps = DateComponents()
        comps.year = displayedYear
        comps.month = displayedMonth
        let cal = Calendar.current
        guard let date = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: date) else {
            return 30
        }
        return range.count
    }

    /// 当月第一天是周一为 0 ... 周日为 6
    var firstWeekdayOffsetMondayBased: Int {
        var comps = DateComponents()
        comps.year = displayedYear
        comps.month = displayedMonth
        comps.day = 1
        let cal = Calendar.current
        guard let date = cal.date(from: comps) else { return 0 }
        let weekday = cal.component(.weekday, from: date) // 1=Sun, 2=Mon...
        return (weekday + 5) % 7
    }

    func subscriptions(onDay day: Int) -> [SubscriptionItem] {
        subscriptions.filter { min($0.billingDay, numberOfDaysInDisplayedMonth) == day }
    }

    func weekdayString(forDay day: Int) -> String {
        var comps = DateComponents()
        comps.year = displayedYear
        comps.month = displayedMonth
        comps.day = day
        guard let date = Calendar.current.date(from: comps) else { return "" }
        let symbols = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let idx = Calendar.current.component(.weekday, from: date) - 1
        return symbols[max(0, min(idx, 6))]
    }

    func isToday(day: Int) -> Bool {
        let cal = Calendar.current
        let now = Date()
        return cal.component(.year, from: now) == displayedYear
            && cal.component(.month, from: now) == displayedMonth
            && cal.component(.day, from: now) == day
    }

    /// 计算某个账户的待扣缺口信息
    func shortfallInfo(for wallet: WalletAccount) -> (isInsufficient: Bool, firstShortfallDay: Int?, deficitCNY: Double) {
        let linkedPending = subscriptions
            .filter { $0.walletId == wallet.id && !$0.isPaidThisMonth }
            .sorted { $0.billingDay < $1.billingDay }

        var runningCNY = wallet.balanceInCNY(rates: exchangeRates)
        var firstDay: Int?
        for sub in linkedPending {
            runningCNY -= sub.amountInCNY(rates: exchangeRates)
            if runningCNY < 0 && firstDay == nil {
                firstDay = sub.billingDay
            }
        }
        if runningCNY < 0 {
            return (true, firstDay, abs(runningCNY))
        }
        return (false, nil, 0)
    }

    var insufficientWalletCount: Int {
        wallets.filter { shortfallInfo(for: $0).isInsufficient }.count
    }

    var totalDeficitCNY: Double {
        wallets.reduce(0) { $0 + shortfallInfo(for: $1).deficitCNY }
    }

    // MARK: - 增删改操作

    func addSubscription(_ item: SubscriptionItem) {
        subscriptions.append(item)
        saveToDisk()
        Task { await NotificationManager.shared.reconcileReminders(for: subscriptions) }
    }

    func updateSubscription(_ item: SubscriptionItem) {
        if let idx = subscriptions.firstIndex(where: { $0.id == item.id }) {
            subscriptions[idx] = item
            saveToDisk()
            Task { await NotificationManager.shared.reconcileReminders(for: subscriptions) }
        }
    }

    func deleteSubscription(id: UUID) {
        subscriptions.removeAll { $0.id == id }
        saveToDisk()
        Task { await NotificationManager.shared.reconcileReminders(for: subscriptions) }
    }

    func togglePaid(id: UUID) {
        guard let idx = subscriptions.firstIndex(where: { $0.id == id }) else { return }
        subscriptions[idx].isPaidThisMonth.toggle()
        if subscriptions[idx].isPaidThisMonth {
            subscriptions[idx].paidDateText = "\(displayedMonth).\(subscriptions[idx].billingDay)"
        } else {
            subscriptions[idx].paidDateText = nil
        }
        saveToDisk()
    }

    func addWallet(_ wallet: WalletAccount) {
        wallets.append(wallet)
        saveToDisk()
    }

    func updateWallet(_ wallet: WalletAccount) {
        if let idx = wallets.firstIndex(where: { $0.id == wallet.id }) {
            wallets[idx] = wallet
            saveToDisk()
        }
    }

    func peelFilm(walletId: UUID) {
        guard let idx = wallets.firstIndex(where: { $0.id == walletId }) else { return }
        wallets[idx].hasProtectiveFilm = false
        saveToDisk()
    }

    func resetAllFilms() {
        for i in wallets.indices {
            wallets[i].hasProtectiveFilm = true
        }
        saveToDisk()
    }

    func shiftMonth(by delta: Int) {
        var comps = DateComponents()
        comps.year = displayedYear
        comps.month = displayedMonth
        comps.day = 1
        if let current = Calendar.current.date(from: comps),
           let next = Calendar.current.date(byAdding: .month, value: delta, to: current) {
            displayedYear = Calendar.current.component(.year, from: next)
            displayedMonth = Calendar.current.component(.month, from: next)
            selectedDay = min(selectedDay, numberOfDaysInDisplayedMonth)
        }
    }

    // MARK: - 自然语言速记解析（AI 按钮功能）

    func parseQuickSubscription(from text: String) -> SubscriptionItem {
        let lower = text.lowercased()

        // 1. 匹配品牌
        let brand: BrandPreset
        if lower.contains("claude") { brand = .claude }
        else if lower.contains("gemini") { brand = .gemini }
        else if lower.contains("chatgpt") || lower.contains("openai") { brand = .chatgpt }
        else if lower.contains("youtube") || lower.contains("油管") { brand = .youtube }
        else if lower.contains("github") { brand = .github }
        else if lower.contains("spotify") { brand = .spotify }
        else if lower.contains("icloud") { brand = .icloud }
        else if lower.contains("cloudflare") { brand = .cloudflare }
        else if lower.contains("netflix") || lower.contains("奈飞") { brand = .netflix }
        else if lower.contains("cursor") { brand = .cursor }
        else if lower.contains("电信") { brand = .telecom }
        else if lower.contains("twitter") || lower.contains("x ") || lower.hasPrefix("x") { brand = .xTwitter }
        else { brand = .custom }

        // 2. 匹配币种
        let currency: CurrencyCode
        if lower.contains("美元") || lower.contains("美金") || lower.contains("$") || lower.contains("usd") {
            currency = .usd
        } else if lower.contains("里拉") || lower.contains("土耳其") || lower.contains("₺") || lower.contains("try") {
            currency = .tryLira
        } else if lower.contains("欧元") || lower.contains("€") || lower.contains("eur") {
            currency = .eur
        } else if lower.contains("日元") || lower.contains("jpy") {
            currency = .jpy
        } else if lower.contains("港币") || lower.contains("hkd") {
            currency = .hkd
        } else {
            currency = .cny
        }

        // 3. 提取日期（如 "10号" / "10日"）
        var billingDay = Calendar.current.component(.day, from: Date())
        if let dayMatch = text.range(of: #"(\d{1,2})\s*[号日]"#, options: .regularExpression) {
            let digits = text[dayMatch].filter(\.isNumber)
            if let d = Int(digits), (1...31).contains(d) {
                billingDay = d
            }
        }

        // 4. 提取金额（优先取浮点数或非日期数字）
        var amount = 30.0
        let ns = text as NSString
        if let regex = try? NSRegularExpression(pattern: #"(\d+(?:\.\d{1,2})?)"#) {
            let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
            let numbers = matches.compactMap { Double(ns.substring(with: $0.range)) }
            if let floatNum = numbers.first(where: { $0.truncatingRemainder(dividingBy: 1) != 0 }) {
                amount = floatNum
            } else if let candidate = numbers.last(where: { Int($0) != billingDay }) ?? numbers.first {
                amount = candidate
            }
        }

        let cycle: BillingCycle = lower.contains("年") ? .yearly : (lower.contains("季") ? .quarterly : .monthly)
        let isAppStore = lower.contains("美区") || lower.contains("美国区") || lower.contains("土区") || lower.contains("土耳其") || lower.contains("apple")
        let source = lower.contains("土") ? "土耳其区" : (lower.contains("美") ? "美国区" : "默认银行卡")

        let cleanName = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = brand == .custom ? (cleanName.isEmpty ? "新订阅" : String(cleanName.prefix(16))) : brand.displayName

        let category: SubscriptionCategory
        switch brand {
        case .claude, .gemini, .chatgpt: category = .ai
        case .youtube, .spotify, .netflix: category = .media
        case .icloud, .cloudflare: category = .cloud
        case .github, .cursor: category = .dev
        case .telecom, .unionpay: category = .telecom
        case .xTwitter: category = .social
        default: category = .other
        }

        return SubscriptionItem(
            name: title,
            subtitle: cleanName,
            brand: brand,
            category: category,
            amount: amount,
            currency: currency,
            billingDay: billingDay,
            billingCycle: cycle,
            walletId: wallets.first?.id,
            paymentSourceLabel: source,
            isAppStoreSource: isAppStore,
            isPaidThisMonth: false,
            paidDateText: nil,
            reminderDaysBefore: 1
        )
    }

    // MARK: - 持久化

    private func saveToDisk() {
        let state = PersistedState(
            subscriptions: subscriptions,
            wallets: wallets,
            exchangeRates: exchangeRates
        )
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: saveURL, options: .atomic)
        }
    }

    private func loadFromDisk() -> Bool {
        guard let data = try? Data(contentsOf: saveURL),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return false
        }
        self.subscriptions = state.subscriptions
        self.wallets = state.wallets
        if !state.exchangeRates.isEmpty {
            self.exchangeRates = state.exchangeRates
        }
        return true
    }

    // MARK: - 预置精美示例数据（还原参考图视觉氛围）

    private func seedDemoData() {
        let plasma = WalletAccount(
            name: "Plasma 卡",
            regionOrBank: "虚拟美元卡",
            currency: .usd,
            balance: 69.05,
            style: .deepIndigo,
            isAppStore: false,
            lastFourDigits: "8421",
            hasProtectiveFilm: true
        )
        let usStore = WalletAccount(
            name: "美国区",
            regionOrBank: "App Store 礼品卡",
            currency: .usd,
            balance: -133.03,
            style: .appStoreLavender,
            isAppStore: true,
            lastFourDigits: nil,
            hasProtectiveFilm: true
        )
        let trStore = WalletAccount(
            name: "土耳其区",
            regionOrBank: "App Store 土区",
            currency: .tryLira,
            balance: 420.00,
            style: .terracotta,
            isAppStore: true,
            lastFourDigits: nil,
            hasProtectiveFilm: true
        )
        let cmb = WalletAccount(
            name: "招行一卡通",
            regionOrBank: "招商银行储蓄卡",
            currency: .cny,
            balance: 3820.50,
            style: .pearlWhite,
            isAppStore: false,
            lastFourDigits: "6019",
            hasProtectiveFilm: true
        )

        self.wallets = [plasma, usStore, trStore, cmb]

        self.subscriptions = [
            SubscriptionItem(
                name: "中国电信宽带卡",
                subtitle: "家庭千兆宽带月租",
                brand: .telecom,
                category: .telecom,
                amount: 102.00,
                currency: .cny,
                billingDay: 1,
                billingCycle: .monthly,
                walletId: cmb.id,
                paymentSourceLabel: "招行储蓄卡",
                isAppStoreSource: false,
                isPaidThisMonth: true,
                paidDateText: "12.1",
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "X 订阅 · @turingou",
                subtitle: "X Premium 创作者订阅",
                brand: .xTwitter,
                category: .social,
                amount: 19.40,
                currency: .tryLira,
                billingDay: 4,
                billingCycle: .monthly,
                walletId: trStore.id,
                paymentSourceLabel: "土耳其区",
                isAppStoreSource: true,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "YouTube Premium",
                subtitle: "家庭组无广告会员",
                brand: .youtube,
                category: .media,
                amount: 159.99,
                currency: .tryLira,
                billingDay: 6,
                billingCycle: .monthly,
                walletId: trStore.id,
                paymentSourceLabel: "土耳其区",
                isAppStoreSource: true,
                isPaidThisMonth: true,
                paidDateText: "12.6",
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "Claude Max 5x",
                subtitle: "Anthropic 旗舰 AI 订阅",
                brand: .claude,
                category: .ai,
                amount: 124.99,
                currency: .usd,
                billingDay: 10,
                billingCycle: .monthly,
                walletId: plasma.id,
                paymentSourceLabel: "Plasma 卡",
                isAppStoreSource: false,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 2
            ),
            SubscriptionItem(
                name: "Cursor Pro",
                subtitle: "AI 编程编辑器",
                brand: .cursor,
                category: .dev,
                amount: 20.00,
                currency: .usd,
                billingDay: 20,
                billingCycle: .monthly,
                walletId: plasma.id,
                paymentSourceLabel: "Plasma 卡",
                isAppStoreSource: false,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "Gemini AI Ultra",
                subtitle: "Google One AI 高级版",
                brand: .gemini,
                category: .ai,
                amount: 19.99,
                currency: .usd,
                billingDay: 23,
                billingCycle: .monthly,
                walletId: usStore.id,
                paymentSourceLabel: "美国区",
                isAppStoreSource: true,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "Cloudflare Pro",
                subtitle: "域名加速与安全防护",
                brand: .cloudflare,
                category: .cloud,
                amount: 25.00,
                currency: .usd,
                billingDay: 25,
                billingCycle: .monthly,
                walletId: plasma.id,
                paymentSourceLabel: "Plasma 卡",
                isAppStoreSource: false,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "iCloud+ 2TB",
                subtitle: "苹果家庭云存储空间",
                brand: .icloud,
                category: .cloud,
                amount: 68.00,
                currency: .cny,
                billingDay: 26,
                billingCycle: .monthly,
                walletId: cmb.id,
                paymentSourceLabel: "Apple Pay",
                isAppStoreSource: true,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "Spotify Premium",
                subtitle: "个人音乐流媒体",
                brand: .spotify,
                category: .media,
                amount: 11.99,
                currency: .usd,
                billingDay: 28,
                billingCycle: .monthly,
                walletId: usStore.id,
                paymentSourceLabel: "美国区",
                isAppStoreSource: true,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 1
            ),
            SubscriptionItem(
                name: "GitHub Copilot",
                subtitle: "开发者代码补全",
                brand: .github,
                category: .dev,
                amount: 10.00,
                currency: .usd,
                billingDay: 29,
                billingCycle: .monthly,
                walletId: plasma.id,
                paymentSourceLabel: "Plasma 卡",
                isAppStoreSource: false,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: 1
            )
        ]
    }
}
