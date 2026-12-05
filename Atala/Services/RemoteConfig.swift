import Foundation

/// Which paywall is shown. Set remotely in the Supabase table `app_config`, key `paywall_variant`.
enum PaywallVariant: String {
    /// Yearly and monthly; the yearly plan shown per month, its yearly price under it.
    case a
    /// Yearly and monthly; each plan shows the amount it bills, in the largest type (App Review).
    case b
}

/// Which welcome gift is shown. Set remotely in `app_config`, key `gift_variant`.
enum GiftVariant: String {
    /// The price per week, large, and the yearly price under it.
    case a
    /// The yearly price, large (App Review).
    case b
}

/// Settings read from Supabase (`app_config`) so they can change without a new build. The last
/// values read are kept on the phone: a launch without a connection uses them, and a first launch
/// without a connection uses the defaults below.
@MainActor
final class RemoteConfig: ObservableObject {
    static let shared = RemoteConfig()

    static let defaultPaywall: PaywallVariant = .b
    static let defaultGift: GiftVariant = .b

    @Published private(set) var paywall: PaywallVariant
    @Published private(set) var gift: GiftVariant

    private static let paywallKey = "atala.config.paywallVariant"
    private static let giftKey = "atala.config.giftVariant"
    /// Debug builds only: a launch argument picks the variants, so each one can be looked at.
    private static var debugOverride: Bool = false

    private var lastFetch: Date?
    private var running: Task<Void, Never>?

    private init() {
        let defaults = UserDefaults.standard
        paywall = defaults.string(forKey: Self.paywallKey).flatMap(PaywallVariant.init(rawValue:)) ?? Self.defaultPaywall
        gift = defaults.string(forKey: Self.giftKey).flatMap(GiftVariant.init(rawValue:)) ?? Self.defaultGift
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-AtalaPaywallVariant"), index + 1 < arguments.count,
           let variant = PaywallVariant(rawValue: arguments[index + 1].lowercased()) {
            paywall = variant
            Self.debugOverride = true
        }
        if let index = arguments.firstIndex(of: "-AtalaGiftVariant"), index + 1 < arguments.count,
           let variant = GiftVariant(rawValue: arguments[index + 1].lowercased()) {
            gift = variant
            Self.debugOverride = true
        }
        #endif
    }

    /// Reads the settings again, at most once a minute. Quiet when offline: the kept values stay.
    func refresh() async {
        if Self.debugOverride { return }
        if let lastFetch, Date().timeIntervalSince(lastFetch) < 60 { return }
        if let running {
            await running.value
            return
        }
        let task = Task { @MainActor in
            await self.fetch()
        }
        running = task
        await task.value
        running = nil
    }

    private func fetch() async {
        guard let response = try? await SupabaseClient.send(
            path: "/rest/v1/app_config", method: "GET",
            query: [URLQueryItem(name: "select", value: "key,value")], timeout: 8),
              response.isSuccess else { return }
        lastFetch = Date()
        var values: [String: Any] = [:]
        for row in response.jsonRows {
            if let key = row["key"] as? String, let value = row["value"] { values[key] = value }
        }
        let defaults = UserDefaults.standard
        if let raw = values["paywall_variant"] as? String,
           let variant = PaywallVariant(rawValue: raw.lowercased()) {
            paywall = variant
            defaults.set(variant.rawValue, forKey: Self.paywallKey)
        }
        if let raw = values["gift_variant"] as? String,
           let variant = GiftVariant(rawValue: raw.lowercased()) {
            gift = variant
            defaults.set(variant.rawValue, forKey: Self.giftKey)
        }
    }
}
