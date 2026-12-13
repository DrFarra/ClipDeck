import Foundation

/// Identificador del App Group compartido entre la app y sus extensiones.
/// Cámbialo junto con los bundle IDs en project.yml si usas otro prefijo.
enum AppGroup {
    static let preferredID = "group.com.emilio.clipdeck"

    /// Los certificados de firma de pago reescriben los App Groups a IDs del
    /// equipo firmante, que no se pueden adivinar: se leen del perfil de la
    /// app (las extensiones no llevan perfil propio) y se usa el primero que
    /// el sistema conceda. En orden fijo, para que app y teclado coincidan.
    static let candidateIDs: [String] = [preferredID]
        + (provisionedGroups(in: appBundleURL) ?? []).sorted()
        + (1...5).map { "group.1339403ddeb57d8b.\($0)" }

    static let appBundleURL: URL = {
        let url = Bundle.main.bundleURL
        return url.pathExtension == "appex" ? url.deletingLastPathComponent().deletingLastPathComponent() : url
    }()

    static let resolvedID: String? = candidateIDs.first {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
    }

    /// App Groups que el perfil de firma concede al bundle dado. El perfil es
    /// un plist envuelto en CMS: se recorta el XML sin verificar la firma.
    static func provisionedGroups(in bundle: URL) -> [String]? {
        guard let data = try? Data(contentsOf: bundle.appendingPathComponent("embedded.mobileprovision")) else { return nil }
        return provisionedGroups(profile: data)
    }

    static func provisionedGroups(profile data: Data) -> [String]? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(from: data[start.lowerBound..<end.upperBound], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any] else { return nil }
        return entitlements["com.apple.security.application-groups"] as? [String] ?? []
    }

    /// URL del contenedor compartido. Si ningún App Group está aprovisionado,
    /// se usa Application Support local (la app funciona, sin compartir datos).
    static var containerURL: URL {
        if let id = resolvedID,
           let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) {
            return url
        }
        let fallback = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }

    /// Instancia única: `KbPrefs` la consulta en cada pulsación de tecla, y
    /// `UserDefaults(suiteName:)` construye un objeto nuevo en cada llamada.
    static let sharedDefaults: UserDefaults = {
        if let id = resolvedID, let defaults = UserDefaults(suiteName: id) {
            return defaults
        }
        return .standard
    }()
}
