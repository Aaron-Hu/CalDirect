//
//  SubscriptionService.swift
//  CalDirect2
//
//  订阅管理服务 - RevenueCat 集成
//

import Foundation
import RevenueCat

@MainActor
class SubscriptionService: ObservableObject {
    @Published var subscriptionStatus: SubscriptionStatus?
    @Published var isSubscribing = false
    @Published var error: Error?

    static let shared = SubscriptionService()

    private init() {
        // 注意：RevenueCat 配置已在 CalDirect2App.swift 中完成
    }

    // 配置 RevenueCat（应在 App 启动时调用）
    static func configure() {
        Purchases.configure(withAPIKey: AppConfig.revenueCatAPIKey)
        // 注意：新版本 RevenueCat 不再需要手动收集广告事件
    }

    // MARK: - 获取订阅状态

    func fetchSubscriptionStatus() async throws {
        let customerInfo = try await Purchases.shared.customerInfo()

        // 检查是否有活跃订阅
        let hasActiveSubscription = customerInfo.entitlements["premium"]?.isActive == true

        // 确定订阅层级
        let tier: AppUser.SubscriptionTier
        if hasActiveSubscription {
            tier = .premium
        } else {
            tier = .free
        }

        // 获取过期日期
        let expiresAt = customerInfo.entitlements["premium"]?.expirationDate

        // 检查是否会自动续订
        let willRenew = customerInfo.entitlements["premium"]?.willRenew ?? false

        subscriptionStatus = SubscriptionStatus(
            isActive: hasActiveSubscription,
            tier: tier,
            expiresAt: expiresAt,
            willRenew: willRenew
        )
    }

    // MARK: - 获取可用产品

    func fetchProducts() async throws -> [SubscriptionProduct] {
        let products = try await Purchases.shared.products(
            ["com.caldirect.premium.monthly",
             "com.caldirect.premium.yearly",
             "com.caldirect.lifetime"]
        )

        return products.map { product in
            let type: SubscriptionProduct.ProductType
            let duration: SubscriptionProduct.SubscriptionDuration

            switch product.productIdentifier {
            case "com.caldirect.premium.monthly":
                type = .monthly
                duration = .monthly
            case "com.caldirect.premium.yearly":
                type = .yearly
                duration = .yearly
            case "com.caldirect.lifetime":
                type = .lifetime
                duration = .lifetime
            default:
                type = .monthly
                duration = .monthly
            }

            let features: [String]
            switch type {
            case .monthly:
                features = ["无限日程数量", "30天历史记录"]
            case .yearly:
                features = ["无限日程数量", "永久历史记录", "高级自定义", "优先支持", "节省 33%"]
            case .lifetime:
                features = ["一次购买，永久使用", "所有高级功能", "专属客服支持"]
            }

            return SubscriptionProduct(
                id: product.productIdentifier,
                type: type,
                price: product.localizedPriceString,
                localizedPrice: product.localizedPriceString,
                duration: duration,
                features: features
            )
        }
    }

    // MARK: - 购买订阅

    func purchase(product: SubscriptionProduct) async throws -> SubscriptionResult {
        isSubscribing = true
        defer { isSubscribing = false }

        // 获取产品
        let products = try await Purchases.shared.products([
            "com.caldirect.premium.monthly",
            "com.caldirect.premium.yearly",
            "com.caldirect.lifetime"
        ])

        guard let storeProduct = products.first(where: { $0.productIdentifier == product.id }) else {
            return .failed(SubscriptionError.productNotFound)
        }

        // 执行购买
        let result = try await Purchases.shared.purchase(product: storeProduct)

        // 检查用户是否取消
        if result.userCancelled {
            return .cancelled
        }

        let customerInfo = result.customerInfo

        let isActive = customerInfo.entitlements["premium"]?.isActive ?? false
        let expiresAt = customerInfo.entitlements["premium"]?.expirationDate
        let willRenew = customerInfo.entitlements["premium"]?.willRenew ?? false

        let status = SubscriptionStatus(
            isActive: isActive,
            tier: isActive ? .premium : .free,
            expiresAt: expiresAt,
            willRenew: willRenew
        )

        subscriptionStatus = status
        return .success(status)
    }

    // MARK: - 恢复购买

    func restorePurchases() async throws {
        isSubscribing = true
        defer { isSubscribing = false }

        _ = try await Purchases.shared.restorePurchases()
        try await fetchSubscriptionStatus()
    }

    // MARK: - 验证订阅状态

    var hasPremiumAccess: Bool {
        guard let status = subscriptionStatus else { return false }
        return status.isActive && !status.isExpired
    }
}

// MARK: - Subscription Errors
enum SubscriptionError: LocalizedError {
    case productNotFound
    case purchasePending
    case purchaseFailed(Error)

    var errorDescription: String? {
        switch self {
        case .productNotFound:
            return "产品未找到"
        case .purchasePending:
            return "购买处理中"
        case .purchaseFailed(let error):
            return "购买失败: \(error.localizedDescription)"
        }
    }
}
