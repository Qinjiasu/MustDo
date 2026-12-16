import Combine
import Foundation
import StoreKit

/// StoreKit 2：一枚 $0.99 / ¥8.00 的终身买断，没有订阅、没有续费。
@MainActor
final class StoreManager: ObservableObject {
    static let shared = StoreManager()

    static let proLifetimeProductID = "com.qgg.mustdo.pro.lifetime"

    @Published private(set) var isPro: Bool = false
    @Published private(set) var proProduct: Product? = nil
    @Published var isPurchasing: Bool = false
    @Published var errorMessage: String? = nil

    private var transactionListener: Task<Void, Never>? = nil

    init() {
        transactionListener = listenForTransactions()
        Task {
            await loadProducts()
            await updatePurchasedStatus()
        }
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.proLifetimeProductID])
            proProduct = products.first { $0.id == Self.proLifetimeProductID }
        } catch {
            errorMessage = "加载内购商品失败：\(error.localizedDescription)"
        }
    }

    /// 商店本地化价格（国区显示 ¥8.00，美区显示 $0.99），拿不到时用兜底文案。
    var displayPrice: String {
        proProduct?.displayPrice ?? "¥8.00 / $0.99"
    }

    func purchasePro() async -> Bool {
        if proProduct == nil {
            await loadProducts()
        }
        guard let product = proProduct else {
            errorMessage = "没找到终身版商品信息，请稍后再试"
            return false
        }
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try Self.checkVerified(verification)
                await transaction.finish()
                isPro = true
                errorMessage = nil
                return true
            case .userCancelled:
                return false
            case .pending:
                errorMessage = "购买正在等待确认，通过后会自动解锁"
                return false
            @unknown default:
                return false
            }
        } catch {
            errorMessage = "购买失败：\(error.localizedDescription)"
            return false
        }
    }

    func restorePurchases() async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await updatePurchasedStatus()
            if !isPro {
                errorMessage = "这个 Apple ID 还没有买过 MustDo Pro"
            }
        } catch {
            errorMessage = "恢复购买失败：\(error.localizedDescription)"
        }
    }

    func updatePurchasedStatus() async {
        var purchased = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? Self.checkVerified(result) else { continue }
            if transaction.productID == Self.proLifetimeProductID {
                purchased = true
                break
            }
        }
        isPro = purchased
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task {
            for await result in Transaction.updates {
                guard let transaction = try? Self.checkVerified(result) else { continue }
                await transaction.finish()
                await self.updatePurchasedStatus()
            }
        }
    }

    nonisolated private static func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }
}
