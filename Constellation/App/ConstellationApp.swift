import SwiftUI

@main
struct ConstellationApp: App {
    var body: some Scene {
        WindowGroup {
            OnboardingView()
                .tint(Nibiru.pink)
        }
    }
}
