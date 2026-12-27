#if LOCK
import FamilyControls
import ManagedSettings
import SwiftUI

/// Locks the official Instagram app with Screen Time until you turn the lock off.
/// Apple never tells this app which apps you picked.
@MainActor
final class AppLock: ObservableObject {
    @Published var picked: FamilyActivitySelection {
        didSet {
            save()
            apply()
        }
    }
    @Published private(set) var isOn: Bool
    @Published var problem: String?

    private let store = ManagedSettingsStore()
    private static let pickedKey = "lock.picked"
    private static let onKey = "lock.on"

    init() {
        let saved = UserDefaults.standard.data(forKey: Self.pickedKey)
        picked = saved.flatMap { try? JSONDecoder().decode(FamilyActivitySelection.self, from: $0) }
            ?? FamilyActivitySelection()
        isOn = UserDefaults.standard.bool(forKey: Self.onKey)
    }

    /// Asks for Screen Time access. Returns false if it was refused.
    func getPermission() async -> Bool {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            problem = nil
            return true
        } catch {
            problem = "Screen Time access is needed to lock Instagram. \(error.localizedDescription)"
            return false
        }
    }

    func setOn(_ on: Bool) {
        isOn = on
        UserDefaults.standard.set(on, forKey: Self.onKey)
        apply()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(picked) {
            UserDefaults.standard.set(data, forKey: Self.pickedKey)
        }
    }

    private func apply() {
        let apps = picked.applicationTokens
        store.shield.applications = isOn && !apps.isEmpty ? apps : nil
    }
}

struct LockSection: View {
    @StateObject private var lock = AppLock()
    @State private var picking = false

    var body: some View {
        Section {
            Toggle("Lock the Instagram app", isOn: Binding(
                get: { lock.isOn },
                set: { on in on ? turnOn() : lock.setOn(false) }
            ))
            if lock.isOn {
                Button("Change locked apps") { picking = true }
            }
        } header: {
            Text("Official Instagram app")
        } footer: {
            Text(lock.problem ?? "Choose Instagram in the list. While it's locked, its notifications won't arrive.")
        }
        .familyActivityPicker(isPresented: $picking, selection: $lock.picked)
    }

    private func turnOn() {
        Task {
            guard await lock.getPermission() else { return }
            lock.setOn(true)
            if lock.picked.applicationTokens.isEmpty { picking = true }
        }
    }
}
#endif
