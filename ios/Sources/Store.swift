import Foundation
import StoreKit
import WebKit

/* Premium-Abo über Apple (StoreKit 2) – Brücke zur Nexus-Seite.
   Die Seite schickt: window.webkit.messageHandlers.nexus.postMessage({cmd: "products" | "status" | "buy" | "restore", ids, id})
   Die App antwortet mit window.nxIAPNative({type: "products" | "status" | "busy" | "error", ...}).
   Abo-Produkte (in App Store Connect anlegen, eine Abo-Gruppe „Nexus Premium“):
     de.hunterofskill.nexus.monthly  (0,99 € / Monat)
     de.hunterofskill.nexus.yearly   (9,99 € / Jahr) */
final class NexusStore: NSObject, WKScriptMessageHandler {
    static let defaultIDs = ["de.hunterofskill.nexus.monthly", "de.hunterofskill.nexus.yearly"]
    weak var webView: WKWebView?
    private var ids: [String] = NexusStore.defaultIDs
    private var products: [String: Product] = [:]
    private var updates: Task<Void, Never>?

    override init() {
        super.init()
        /* Käufe, die außerhalb der App passieren (Verlängerung, Kündigung, „Ask to Buy“), mitbekommen */
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.sendStatus(fresh: false)
            }
        }
    }
    deinit { updates?.cancel() }

    func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        if let list = body["ids"] as? [String], !list.isEmpty { ids = list }
        Task { @MainActor in
            switch cmd {
            case "products": await self.sendProducts()
            case "status": await self.sendStatus(fresh: false)
            case "buy": await self.buy(body["id"] as? String ?? "")
            case "restore": await self.restore()
            default: break
            }
        }
    }

    @MainActor private func send(_ obj: [String: Any]) {
        guard let wv = webView,
              let data = try? JSONSerialization.data(withJSONObject: obj),
              let json = String(data: data, encoding: .utf8) else { return }
        wv.evaluateJavaScript("window.nxIAPNative && window.nxIAPNative(\(json))", completionHandler: nil)
    }

    @MainActor private func loadProducts() async {
        if products.count == ids.count { return }
        do {
            let list = try await Product.products(for: ids)
            for p in list { products[p.id] = p }
        } catch { }
    }

    @MainActor private func sendProducts() async {
        await loadProducts()
        let arr: [[String: Any]] = ids.compactMap { id in
            guard let p = products[id] else { return nil }
            return ["id": p.id, "price": p.displayPrice, "name": p.displayName]
        }
        send(["type": "products", "products": arr])
    }

    /* Aktives Abo? (Apple prüft die Signatur der Käufe direkt auf dem Gerät) */
    @MainActor func sendStatus(fresh: Bool) async {
        var active = false, product = "", expires: Double = 0
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, ids.contains(t.productID), t.revocationDate == nil else { continue }
            if let e = t.expirationDate, e < Date() { continue }
            active = true; product = t.productID
            expires = max(expires, (t.expirationDate?.timeIntervalSince1970 ?? 0) * 1000)
        }
        send(["type": "status", "active": active, "product": product, "expires": expires, "fresh": fresh])
    }

    @MainActor private func buy(_ id: String) async {
        await loadProducts()
        guard let p = products[id] else {
            send(["type": "error", "msg": "Das Abo ist gerade nicht verfügbar. Bitte später nochmal versuchen."])
            return
        }
        send(["type": "busy", "on": true])
        defer { send(["type": "busy", "on": false]) }
        do {
            let r = try await p.purchase()
            switch r {
            case .success(let v):
                if case .verified(let t) = v { await t.finish(); await sendStatus(fresh: true) }
                else { send(["type": "error", "msg": "Der Kauf konnte nicht bestätigt werden."]) }
            case .pending:
                send(["type": "error", "msg": "Der Kauf wartet noch auf eine Bestätigung."])
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            send(["type": "error", "msg": error.localizedDescription])
        }
    }

    @MainActor private func restore() async {
        send(["type": "busy", "on": true])
        defer { send(["type": "busy", "on": false]) }
        do { try await AppStore.sync() } catch { }
        await sendStatus(fresh: true)
    }
}
