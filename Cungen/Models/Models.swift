import Foundation
import SwiftUI

enum CurrencyCode: String, Codable, CaseIterable, Identifiable {
    case cny = "CNY"
    case usd = "USD"
    case tryLira = "TRY"
    case eur = "EUR"
    case jpy = "JPY"
    case hkd = "HKD"
    case gbp = "GBP"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .cny: return "¥"
        case .usd: return "$"
        case .tryLira: return "₺"
        case .eur: return "€"
        case .jpy: return "¥"
        case .hkd: return "HK$"
        case .gbp: return "£"
        }
    }

    var displayName: String {
        switch self {
        case .cny: return "人民币 (CNY)"
        case .usd: return "美元 (USD)"
        case .tryLira: return "土耳其里拉 (TRY)"
        case .eur: return "欧元 (EUR)"
        case .jpy: return "日元 (JPY)"
        case .hkd: return "港币 (HKD)"
        case .gbp: return "英镑 (GBP)"
        }
    }

    /// 默认对人民币参考汇率
    var defaultRateToCNY: Double {
        switch self {
        case .cny: return 1.0
        case .usd: return 6.675
        case .tryLira: return 0.1309
        case .eur: return 7.62
        case .jpy: return 0.047
        case .hkd: return 0.86
        case .gbp: return 8.95
        }
    }
}

enum BillingCycle: String, Codable, CaseIterable, Identifiable {
    case monthly = "每月"
    case quarterly = "每季"
    case yearly = "每年"
    case weekly = "每周"

    var id: String { rawValue }

    var monthlyFactor: Double {
        switch self {
        case .monthly: return 1.0
        case .quarterly: return 1.0 / 3.0
        case .yearly: return 1.0 / 12.0
        case .weekly: return 4.33
        }
    }
}

enum SubscriptionCategory: String, Codable, CaseIterable, Identifiable {
    case ai = "AI 工具"
    case media = "影音娱乐"
    case cloud = "云与存储"
    case dev = "开发工具"
    case telecom = "通信宽带"
    case social = "社交会员"
    case other = "其他"

    var id: String { rawValue }

    var sfSymbol: String {
        switch self {
        case .ai: return "sparkles"
        case .media: return "play.tv.fill"
        case .cloud: return "icloud.fill"
        case .dev: return "chevron.left.forwardslash.chevron.right"
        case .telecom: return "antenna.radiowaves.left.and.right"
        case .social: return "bubble.left.and.bubble.right.fill"
        case .other: return "square.grid.2x2.fill"
        }
    }

    var accentHex: String {
        switch self {
        case .ai: return "#D97757"
        case .media: return "#E53935"
        case .cloud: return "#2997FF"
        case .dev: return "#24292F"
        case .telecom: return "#1677FF"
        case .social: return "#111111"
        case .other: return "#6E6E73"
        }
    }
}

enum BrandPreset: String, Codable, CaseIterable, Identifiable {
    case claude
    case xTwitter
    case youtube
    case gemini
    case github
    case spotify
    case icloud
    case cloudflare
    case telecom
    case unionpay
    case chatgpt
    case netflix
    case cursor
    case appleOne
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .xTwitter: return "X"
        case .youtube: return "YouTube"
        case .gemini: return "Gemini"
        case .github: return "GitHub"
        case .spotify: return "Spotify"
        case .icloud: return "iCloud+"
        case .cloudflare: return "Cloudflare"
        case .telecom: return "中国电信"
        case .unionpay: return "宽带/缴费"
        case .chatgpt: return "ChatGPT"
        case .netflix: return "Netflix"
        case .cursor: return "Cursor"
        case .appleOne: return "Apple One"
        case .custom: return "自定义"
        }
    }

    var primaryHex: String {
        switch self {
        case .claude: return "#D97757"
        case .xTwitter: return "#18181B"
        case .youtube: return "#FF0033"
        case .gemini: return "#4C8BF5"
        case .github: return "#24292F"
        case .spotify: return "#1DB954"
        case .icloud: return "#3898FF"
        case .cloudflare: return "#F38020"
        case .telecom: return "#1677FF"
        case .unionpay: return "#1E90A8"
        case .chatgpt: return "#10A37F"
        case .netflix: return "#E50914"
        case .cursor: return "#1F2937"
        case .appleOne: return "#FA2D48"
        case .custom: return "#5856D6"
        }
    }

    /// 氛围渐变深色调（用于概览顶部背景）
    var ambientTopHex: String {
        switch self {
        case .claude: return "#4E2618"
        case .xTwitter: return "#23262C"
        case .youtube: return "#57171E"
        case .gemini: return "#1D2C56"
        case .github: return "#1F242C"
        case .spotify: return "#143D24"
        case .icloud: return "#17375E"
        case .cloudflare: return "#5B2E0D"
        case .telecom: return "#13325C"
        case .unionpay: return "#133B46"
        case .chatgpt: return "#113D31"
        case .netflix: return "#561116"
        case .cursor: return "#1E222B"
        case .appleOne: return "#541928"
        case .custom: return "#2A2952"
        }
    }

    var ambientMidHex: String {
        switch self {
        case .claude: return "#B26043"
        case .xTwitter: return "#4B505B"
        case .youtube: return "#B83B45"
        case .gemini: return "#4B6BBF"
        case .github: return "#495363"
        case .spotify: return "#277A48"
        case .icloud: return "#3C7CC4"
        case .cloudflare: return "#C46E2C"
        case .telecom: return "#3672C2"
        case .unionpay: return "#2D7B8E"
        case .chatgpt: return "#227D66"
        case .netflix: return "#A82A33"
        case .cursor: return "#444C5E"
        case .appleOne: return "#B83D58"
        case .custom: return "#5A58A6"
        }
    }

    /// 票根淡色底纹
    var ticketTintHex: String {
        switch self {
        case .claude: return "#F8E8E2"
        case .xTwitter: return "#ECEEF2"
        case .youtube: return "#FCE6E8"
        case .gemini: return "#E8EFFD"
        case .github: return "#EBECEF"
        case .spotify: return "#E4F6EA"
        case .icloud: return "#E6F2FF"
        case .cloudflare: return "#FDF0E4"
        case .telecom: return "#E3EEFF"
        case .unionpay: return "#E4F4F6"
        case .chatgpt: return "#E2F4EE"
        case .netflix: return "#FDE7E8"
        case .cursor: return "#EAECEF"
        case .appleOne: return "#FDE8ED"
        case .custom: return "#ECEBFA"
        }
    }

    var faviconDomain: String? {
        switch self {
        case .claude: return "claude.ai"
        case .xTwitter: return "x.com"
        case .youtube: return "youtube.com"
        case .gemini: return "gemini.google.com"
        case .github: return "github.com"
        case .spotify: return "spotify.com"
        case .icloud: return "icloud.com"
        case .cloudflare: return "cloudflare.com"
        case .chatgpt: return "chatgpt.com"
        case .netflix: return "netflix.com"
        case .cursor: return "cursor.com"
        default: return nil
        }
    }
}

struct SubscriptionItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var subtitle: String
    var brand: BrandPreset
    var category: SubscriptionCategory
    var amount: Double
    var currency: CurrencyCode
    var billingDay: Int // 1...31
    var billingCycle: BillingCycle
    var walletId: UUID?
    var paymentSourceLabel: String // e.g. "土耳其区", "美国区", "招行卡"
    var isAppStoreSource: Bool
    var isPaidThisMonth: Bool
    var paidDateText: String? // e.g. "12.1"
    var reminderDaysBefore: Int // 0 = 当天, 1 = 提前1天, 3 = 提前3天
    var notes: String = ""

    func amountInCNY(rates: [CurrencyCode: Double]) -> Double {
        let rate = rates[currency] ?? currency.defaultRateToCNY
        return amount * rate
    }
}

enum WalletCardStyle: String, Codable, CaseIterable, Identifiable {
    case deepIndigo = "深蓝星夜"
    case appStoreLavender = "美区冰蓝"
    case obsidian = "曜石黑金"
    case pearlWhite = "凝脂白卡"
    case emerald = "翡翠绿卡"
    case terracotta = "琥珀暖橙"

    var id: String { rawValue }

    var gradientHexes: [String] {
        switch self {
        case .deepIndigo: return ["#253E9E", "#3B56C4"]
        case .appStoreLavender: return ["#DCE8FF", "#EAE6FF"]
        case .obsidian: return ["#1B1D24", "#343947"]
        case .pearlWhite: return ["#F7F8FA", "#E9EDF5"]
        case .emerald: return ["#11644D", "#1E8F6E"]
        case .terracotta: return ["#B84F32", "#DC7856"]
        }
    }

    var isLightCard: Bool {
        self == .appStoreLavender || self == .pearlWhite
    }

    var filmTintHex: String {
        switch self {
        case .deepIndigo: return "#6E8BFF"
        case .appStoreLavender: return "#8BB4FF"
        case .obsidian: return "#8B95A8"
        case .pearlWhite: return "#B7C7E6"
        case .emerald: return "#4AD4AA"
        case .terracotta: return "#F5A082"
        }
    }
}

struct WalletAccount: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var regionOrBank: String
    var currency: CurrencyCode
    var balance: Double
    var style: WalletCardStyle
    var isAppStore: Bool
    var lastFourDigits: String?
    /// 卡片保护膜是否尚未撕除（v0.7.0 特色功能）
    var hasProtectiveFilm: Bool = true

    func balanceInCNY(rates: [CurrencyCode: Double]) -> Double {
        let rate = rates[currency] ?? currency.defaultRateToCNY
        return balance * rate
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (128, 128, 128)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}
