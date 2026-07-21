//
//  Subscription.swift
//  interval
//

import Foundation
import Observation
import RevenueCat

@Observable
final class Subscription: NSObject, PurchasesDelegate {
    static let shared = Subscription()

    /// Публичный SDK-ключ RevenueCat — он и предназначен для зашивания в приложение.
    /// Секретные ключи (sk_…) в код класть нельзя.
    private static let apiKey = "appl_RuKEpwlHXZjuiaEPWTApfGPVXnB"
    private static let offeringID = "off.interval"
    private static let entitlementID = "ent.interval"

    /// Сколько слов можно выучить бесплатно.
    static let freeWordLimit = 25

    var isSubscribed = false
    var package: Package?
    var busy = false
    var errorText: String?

    private override init() { super.init() }

    func start() {
        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: Self.apiKey)
        Purchases.shared.delegate = self
        Task { await reload() }
    }

    // MARK: - Состояние

    func reload() async {
        async let info = try? await Purchases.shared.customerInfo()
        async let offerings = try? await Purchases.shared.offerings()

        if let info = await info { apply(info) }
        if let offerings = await offerings {
            let offering = offerings.offering(identifier: Self.offeringID) ?? offerings.current
            await MainActor.run { package = offering?.availablePackages.first }
        }
    }

    private func apply(_ info: CustomerInfo) {
        let active = info.entitlements[Self.entitlementID]?.isActive == true
        Task { @MainActor in isSubscribed = active }
    }

    // RevenueCat присылает обновления сам — например, когда подписка продлилась
    // или её отменили из настроек системы.
    func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        apply(customerInfo)
    }

    // MARK: - Покупка

    @MainActor
    func buy() async {
        guard let package, !busy else { return }
        busy = true
        errorText = nil
        defer { busy = false }

        do {
            let result = try await Purchases.shared.purchase(package: package)
            guard !result.userCancelled else { return }
            apply(result.customerInfo)
        } catch {
            errorText = error.localizedDescription
        }
    }

    @MainActor
    func restore() async {
        guard !busy else { return }
        busy = true
        errorText = nil
        defer { busy = false }

        do {
            let info = try await Purchases.shared.restorePurchases()
            apply(info)
            if info.entitlements[Self.entitlementID]?.isActive != true {
                errorText = "Активных покупок не нашлось."
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    // MARK: - Отображение цены

    /// «199 ₽ в неделю» — цена и период обязательны по правилам App Store.
    var priceLine: String? {
        guard let product = package?.storeProduct else { return nil }
        guard let period = product.subscriptionPeriod else { return product.localizedPriceString }
        return "\(product.localizedPriceString) \(Self.periodName(period))"
    }

    var periodOnly: String? {
        package?.storeProduct.subscriptionPeriod.map(Self.periodName)
    }

    /// Для фразы «продлевается автоматически …»: там нужен другой падеж,
    /// чем в ценнике («$2.99 в неделю» против «продлевается каждую неделю»).
    var renewalPhrase: String {
        guard let period = package?.storeProduct.subscriptionPeriod else { return "каждый период" }
        let n = period.value
        switch period.unit {
        case .day:   return n == 1 ? "каждый день" : "каждые \(n) дн."
        case .week:  return n == 1 ? "каждую неделю" : "каждые \(n) нед."
        case .month: return n == 1 ? "каждый месяц" : "каждые \(n) мес."
        case .year:  return n == 1 ? "каждый год" : "каждые \(n) г."
        @unknown default: return "каждый период"
        }
    }

    private static func periodName(_ period: SubscriptionPeriod) -> String {
        let n = period.value
        switch period.unit {
        case .day:   return n == 1 ? "в день" : "за \(n) дн."
        case .week:  return n == 1 ? "в неделю" : "за \(n) нед."
        case .month: return n == 1 ? "в месяц" : "за \(n) мес."
        case .year:  return n == 1 ? "в год" : "за \(n) г."
        @unknown default: return ""
        }
    }
}
