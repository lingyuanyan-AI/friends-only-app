import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The screen you see when you tap the locked Instagram app.
final class ShieldScreen: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        screen
    }

    override func configuration(
        shielding application: Application, in category: ActivityCategory
    ) -> ShieldConfiguration {
        screen
    }

    private var screen: ShieldConfiguration {
        // From iOS 26.5, the button can open Friends Only. Before that, it can only close the screen.
        var opensApp = false
        if #available(iOS 26.5, *) { opensApp = true }

        return ShieldConfiguration(
            backgroundColor: .systemBackground,
            title: .init(text: "Instagram is locked", color: .label),
            subtitle: .init(
                text: opensApp ? "See friends' posts without Reels." : "Open the Friends Only app instead.",
                color: .secondaryLabel),
            primaryButtonLabel: .init(text: opensApp ? "Open Friends Only" : "OK", color: .white),
            primaryButtonBackgroundColor: .systemIndigo)
    }
}
