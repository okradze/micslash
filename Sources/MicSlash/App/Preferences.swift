import Foundation

@MainActor
final class Preferences {
    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        store.register(defaults: ["showHUD": true])
    }

    var shortcut: Shortcut {
        get {
            guard let data = store.data(forKey: "shortcut") else { return .standard }

            return (try? JSONDecoder().decode(Shortcut.self, from: data)) ?? .standard
        }
        set { store.set(try? JSONEncoder().encode(newValue), forKey: "shortcut") }
    }

    var showHUD: Bool {
        get { store.bool(forKey: "showHUD") }
        set { store.set(newValue, forKey: "showHUD") }
    }

    var sound: Bool {
        get { store.bool(forKey: "sound") }
        set { store.set(newValue, forKey: "sound") }
    }

    var hasLaunched: Bool {
        get { store.bool(forKey: "hasLaunched") }
        set { store.set(newValue, forKey: "hasLaunched") }
    }

    var wasMuted: Bool {
        get { store.bool(forKey: "wasMuted") }
        set { store.set(newValue, forKey: "wasMuted") }
    }

    var excluded: Set<String> {
        get { Set(store.stringArray(forKey: "excluded") ?? []) }
        set { store.set(newValue.sorted(), forKey: "excluded") }
    }
}
