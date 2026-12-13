import Foundation
import SwiftData

enum ClipStore {
    static let schema = Schema([ClipItem.self, Pinboard.self, CaptureRule.self])

    static func makeContainer() -> ModelContainer {
        let url = AppGroup.containerURL.appendingPathComponent("ClipDeck.store")
        adoptLocalStore(at: url)
        do {
            let config = ModelConfiguration(schema: schema, url: url)
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Último recurso: contenedor en memoria para no bloquear la app.
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [config])
        }
    }
}

extension ClipStore {
    /// Mientras el App Group no se resolvía, el historial de la app quedó en
    /// su carpeta local: se lleva al grupo la primera vez que éste existe.
    // shortcut: si el teclado crea antes el almacén del grupo, el historial local no se mezcla; fusionar si alguien lo pierde.
    static func adoptLocalStore(at url: URL) {
        let fm = FileManager.default
        let local = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("ClipDeck.store")
        guard AppGroup.resolvedID != nil, Bundle.main.bundleURL.pathExtension == "app",
              !fm.fileExists(atPath: url.path), fm.fileExists(atPath: local.path) else { return }
        for suffix in ["", "-wal", "-shm"] {
            try? fm.copyItem(atPath: local.path + suffix, toPath: url.path + suffix)
        }
    }
}

/// Claves de ajustes de usuario.
///
/// Viven en el App Group, no en `UserDefaults.standard`: dentro de una
/// extensión `.standard` es un sandbox distinto, así que el teclado y la Share
/// Extension nunca verían lo que el usuario configuró en la app.
enum SettingsKeys {
    static let capturePaused        = "settings.capturePaused"
    static let moveReusedToTop      = "settings.moveReusedToTop"
    static let confirmDelete        = "settings.confirmDelete"
    static let saveImages           = "settings.saveImages"
    static let ocrEnabled           = "settings.ocrEnabled"
    static let sensitiveDetection   = "settings.sensitiveDetection"
    static let faceIDLock           = "settings.faceIDLock"
    static let blurInSwitcher       = "settings.blurInSwitcher"
    static let retentionDays        = "settings.retentionDays"   // 0 = ilimitado
    static let appearance           = "settings.appearance"       // system | light | dark
    static let hasOnboarded         = "settings.hasOnboarded"
    static let lastPasteboardChange = "capture.lastChangeCount"

    private static let migratedFlag = "settings.migratedToAppGroup"

    static let all = [capturePaused, moveReusedToTop, confirmDelete, saveImages,
                      ocrEnabled, sensitiveDetection, faceIDLock, blurInSwitcher,
                      retentionDays, appearance, hasOnboarded]

    /// Copia una sola vez al App Group lo que este proceso guardó en su
    /// `UserDefaults.standard` mientras el grupo no existía (ajustes en la
    /// app, palabras aprendidas en el teclado). No pisa lo que ya haya.
    @discardableResult
    static func migrateToSharedStoreIfNeeded() -> Bool {
        let shared = AppGroup.sharedDefaults, own = UserDefaults.standard
        guard shared !== own, !own.bool(forKey: migratedFlag),
              let id = Bundle.main.bundleIdentifier else { return false }
        for (key, value) in own.persistentDomain(forName: id) ?? [:] where shared.object(forKey: key) == nil {
            shared.set(value, forKey: key)
        }
        own.set(true, forKey: migratedFlag)
        return true
    }
}
