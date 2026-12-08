import SwiftUI
import UIKit

/// 新增 / 编辑订阅票根表单
struct SubscriptionFormSheet: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let existing: SubscriptionItem?

    @State private var name: String = ""
    @State private var subtitle: String = ""
    @State private var brand: BrandPreset = .claude
    @State private var category: SubscriptionCategory = .ai
    @State private var amountText: String = ""
    @State private var currency: CurrencyCode = .usd
    @State private var billingDay: Int = 10
    @State private var billingCycle: BillingCycle = .monthly
    @State private var selectedWalletId: UUID?
    @State private var paymentSourceLabel: String = "美国区"
    @State private var isAppStoreSource: Bool = true
    @State private var reminderDaysBefore: Int = 1

    var body: some View {
        NavigationStack {
            Form {
                Section("品牌图标") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(BrandPreset.allCases) { preset in
                                Button {
                                    brand = preset
                                    if name.isEmpty { name = preset.displayName }
                                } label: {
                                    VStack(spacing: 5) {
                                        BrandIconView(brand: preset, size: 46, showSquircleBackground: true)
                                            .overlay {
                                                if brand == preset {
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .strokeBorder(Color(hex: "#007AFF"), lineWidth: 2.2)
                                                }
                                            }
                                        Text(preset.displayName)
                                            .font(.system(size: 10.5, weight: brand == preset ? .bold : .regular))
                                            .foregroundStyle(brand == preset ? Color(hex: "#007AFF") : .secondary)
                                    }
                                    .padding(.vertical, 4)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }

                Section("基本信息") {
                    TextField("订阅名称（如 Claude Max 5x）", text: $name)
                    TextField("备注说明（可选）", text: $subtitle)
                    Picker("分类", selection: $category) {
                        ForEach(SubscriptionCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.sfSymbol).tag(cat)
                        }
                    }
                }

                Section("计费与扣款") {
                    HStack {
                        Picker("币种", selection: $currency) {
                            ForEach(CurrencyCode.allCases) { code in
                                Text("\(code.symbol) \(code.rawValue)").tag(code)
                            }
                        }
                        .labelsHidden()

                        TextField("金额", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    Picker("扣款周期", selection: $billingCycle) {
                        ForEach(BillingCycle.allCases) { cycle in
                            Text(cycle.rawValue).tag(cycle)
                        }
                    }

                    Stepper("每月 \(billingDay) 日扣款", value: $billingDay, in: 1...31)

                    Picker("扣款账户", selection: $selectedWalletId) {
                        Text("未绑定").tag(UUID?.none)
                        ForEach(store.wallets) { wallet in
                            Text(wallet.name).tag(UUID?.some(wallet.id))
                        }
                    }
                    .onChange(of: selectedWalletId) { _, newId in
                        if let w = store.wallets.first(where: { $0.id == newId }) {
                            paymentSourceLabel = w.name
                            isAppStoreSource = w.isAppStore
                        }
                    }

                    TextField("扣款来源标签", text: $paymentSourceLabel)
                    Toggle("显示 App Store 标识", isOn: $isAppStoreSource)
                    Stepper("提前 \(reminderDaysBefore) 天通知提醒", value: $reminderDaysBefore, in: 0...7)
                }

                if let existing {
                    Section {
                        Button(role: .destructive) {
                            store.deleteSubscription(id: existing.id)
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Text("删除此订阅")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(existing == nil ? "新增存根" : "编辑存根")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let item = existing {
                    name = item.name
                    subtitle = item.subtitle
                    brand = item.brand
                    category = item.category
                    amountText = String(format: "%.2f", item.amount)
                    currency = item.currency
                    billingDay = item.billingDay
                    billingCycle = item.billingCycle
                    selectedWalletId = item.walletId
                    paymentSourceLabel = item.paymentSourceLabel
                    isAppStoreSource = item.isAppStoreSource
                    reminderDaysBefore = item.reminderDaysBefore
                } else {
                    selectedWalletId = store.wallets.first?.id
                    if let first = store.wallets.first {
                        paymentSourceLabel = first.name
                        isAppStoreSource = first.isAppStore
                    }
                }
            }
        }
    }

    private func save() {
        let amount = Double(amountText) ?? 0
        if var updated = existing {
            updated.name = name.isEmpty ? brand.displayName : name
            updated.subtitle = subtitle
            updated.brand = brand
            updated.category = category
            updated.amount = amount
            updated.currency = currency
            updated.billingDay = billingDay
            updated.billingCycle = billingCycle
            updated.walletId = selectedWalletId
            updated.paymentSourceLabel = paymentSourceLabel
            updated.isAppStoreSource = isAppStoreSource
            updated.reminderDaysBefore = reminderDaysBefore
            store.updateSubscription(updated)
        } else {
            let item = SubscriptionItem(
                name: name.isEmpty ? brand.displayName : name,
                subtitle: subtitle,
                brand: brand,
                category: category,
                amount: amount,
                currency: currency,
                billingDay: billingDay,
                billingCycle: billingCycle,
                walletId: selectedWalletId,
                paymentSourceLabel: paymentSourceLabel,
                isAppStoreSource: isAppStoreSource,
                isPaidThisMonth: false,
                paidDateText: nil,
                reminderDaysBefore: reminderDaysBefore
            )
            store.addSubscription(item)
        }
        dismiss()
    }
}

/// 智能自然语言速记弹窗（对应概览页右上角 AI 按钮）
struct AIQuickAddSheet: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var inputText: String = ""

    private let examples = [
        "Claude Max 每月10号 124.99美元 美国区",
        "YouTube 会员 6号 159.99里拉 土耳其区",
        "Spotify 28日 11.99美元 美国区",
        "中国电信宽带 每月1号 102元"
    ]

    var body: some View {
        let preview = store.parseQuickSubscription(from: inputText)

        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("一句话识别生成存根")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)

                TextField("例如：Claude Max 每月10号 124.99美元 美国区", text: $inputText, axis: .vertical)
                    .lineLimit(2...4)
                    .padding(14)
                    .background(Color(hex: "#F2F3F6"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(examples, id: \.self) { ex in
                            Button {
                                inputText = ex
                            } label: {
                                Text(ex)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.black.opacity(0.05), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("实时票根预览")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)

                    TicketRowCard(item: preview)
                        .allowsHitTesting(false)
                }

                Spacer()

                Button {
                    guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                    store.addSubscription(preview)
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    dismiss()
                } label: {
                    Text("生成并加入存根")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(20)
            .navigationTitle("智能速记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 全局搜索弹窗（对应底部右侧独立液态玻璃搜索按钮）
struct SearchSheet: View {
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var onEditSubscription: (SubscriptionItem) -> Void

    @State private var query: String = ""

    private var filtered: [SubscriptionItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return store.subscriptions }
        return store.subscriptions.filter {
            $0.name.lowercased().contains(q)
            || $0.subtitle.lowercased().contains(q)
            || $0.paymentSourceLabel.lowercased().contains(q)
            || $0.category.rawValue.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if filtered.isEmpty {
                        ContentUnavailableView.search(text: query)
                            .padding(.top, 40)
                    } else {
                        ForEach(filtered) { item in
                            TicketRowCard(item: item) {
                                dismiss()
                                onEditSubscription(item)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(hex: "#F5F5F7"))
            .navigationTitle("搜索存根")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "搜索服务名、扣款区、分类...")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
