import SwiftUI

@main
struct FriendsOnlyApp: App {
    @StateObject private var browser = Browser()
    @AppStorage("welcomed") private var welcomed = false

    var body: some Scene {
        WindowGroup {
            if welcomed {
                MainView(browser: browser)
            } else {
                WelcomeView { welcomed = true }
            }
        }
    }
}

struct MainView: View {
    @ObservedObject var browser: Browser

    var body: some View {
        ZStack {
            BrowserView(browser: browser)
                .ignoresSafeArea(.container, edges: .bottom)
            if let problem = browser.problem {
                ContentUnavailableView {
                    Label("Can't load Instagram", systemImage: "wifi.slash")
                } description: {
                    Text(problem)
                } actions: {
                    Button("Try again") { browser.reload() }
                        .buttonStyle(.borderedProminent)
                }
                .background(Color(.systemBackground))
            }
        }
        .sheet(isPresented: $browser.showingSettings) {
            SettingsView(browser: browser)
        }
    }
}

struct WelcomeView: View {
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Text("Instagram, just your friends")
                .font(.largeTitle.bold())
            Text("See friends' posts, stories and messages. Reels, Explore and suggested posts stay out of the way.")
            Text("You'll log in on Instagram's own page. This app never sees or saves your password.")
                .foregroundStyle(.secondary)
            Spacer()
            Button(action: done) {
                Text("Continue").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
    }
}
