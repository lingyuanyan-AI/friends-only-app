import SwiftUI

struct SettingsView: View {
    @ObservedObject var browser: Browser
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingSignOut = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Reels posted by friends", isOn: $browser.switches.hideFeedReels)
                    Toggle("Explore and search", isOn: $browser.switches.blockSearch)
                    Toggle("Other people's profiles", isOn: $browser.switches.blockProfiles)
                } header: {
                    Text("Block")
                } footer: {
                    Text("The Reels tab and suggested posts are always blocked.")
                }

                #if LOCK
                LockSection()
                #else
                Section("Open this app instead of Instagram") {
                    Text("1. In Shortcuts, tap Automation, then +, then App.")
                    Text("2. Choose Instagram, Is Opened and Run Immediately.")
                    Text("3. Add the action Open App and choose Friends Only.")
                    if let shortcuts = URL(string: "shortcuts://") {
                        Link("Open Shortcuts", destination: shortcuts)
                    }
                }
                #endif

                Section {
                    Button("Sign out of Instagram", role: .destructive) { confirmingSignOut = true }
                } footer: {
                    Text("""
                    Friends Only collects nothing. Your login stays between this iPhone and Instagram.

                    Not made by, or connected with, Instagram or Meta.
                    """)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Sign out of Instagram?", isPresented: $confirmingSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) {
                    Task {
                        await browser.signOut()
                        dismiss()
                    }
                }
            }
        }
    }
}
