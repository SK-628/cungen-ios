import Foundation
import UserNotifications

actor NotificationManager {
    static let shared = NotificationManager()

    func requestAuthorizationIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        default:
            return false
        }
    }

    /// 每次启动应用时核对账单提醒，系统中缺失的提醒会重新安排（对齐 v0.8.1 特性）
    func reconcileReminders(for subscriptions: [SubscriptionItem]) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let existingIds = Set(pending.map(\.identifier))

        let desiredIds = Set(subscriptions.map { "cungen.bill.\($0.id.uuidString)" })

        // 移除已删除订阅的提醒
        let staleIds = existingIds.filter { $0.hasPrefix("cungen.bill.") && !desiredIds.contains($0) }
        if !staleIds.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: Array(staleIds))
        }

        // 补齐缺失的账单提醒
        for sub in subscriptions {
            let identifier = "cungen.bill.\(sub.id.uuidString)"
            guard !existingIds.contains(identifier) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "账单提醒 · \(sub.name)"
            let amountText = String(format: "%@%.2f", sub.currency.symbol, sub.amount)
            content.body = sub.reminderDaysBefore > 0
                ? "\(sub.reminderDaysBefore) 天后将扣款 \(amountText)（\(sub.paymentSourceLabel)）"
                : "今日将扣款 \(amountText)（\(sub.paymentSourceLabel)）"
            content.sound = .default

            var triggerDay = sub.billingDay - sub.reminderDaysBefore
            if triggerDay < 1 { triggerDay = max(1, 28 + triggerDay) }

            var dateComps = DateComponents()
            dateComps.day = min(triggerDay, 28)
            dateComps.hour = 9
            dateComps.minute = 30

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComps, repeats: true)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
