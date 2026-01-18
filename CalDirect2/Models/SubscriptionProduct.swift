//
//  SubscriptionProduct.swift
//  CalDirect2
//
//  订阅产品模型 - RevenueCat 集成
//

import Foundation

struct SubscriptionProduct: Identifiable {
    let id: String
    let type: ProductType
    let price: String
    let localizedPrice: String
    let duration: SubscriptionDuration
    let features: [String]

    enum ProductType: String {
        case monthly = "com.caldirect.premium.monthly"
        case yearly = "com.caldirect.premium.yearly"
        case lifetime = "com.caldirect.lifetime"
    }

    enum SubscriptionDuration {
        case monthly
        case yearly
        case lifetime
    }
}

struct SubscriptionStatus {
    let isActive: Bool
    let tier: AppUser.SubscriptionTier
    let expiresAt: Date?
    let willRenew: Bool

    var isExpired: Bool {
        guard let expiresAt = expiresAt else { return false }
        return expiresAt < Date()
    }
}

// 订阅结果
enum SubscriptionResult {
    case success(SubscriptionStatus)
    case failed(Error)
    case cancelled
}
