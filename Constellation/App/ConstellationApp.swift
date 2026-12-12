import SwiftUI

@main
struct ConstellationApp: App {
    @State private var store = ConstellationStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if store.group == nil {
                    OnboardingView()
                } else if store.permissionGuidePending {
                    PermissionGuideView()
                } else {
                    MapScreen()
                }
            }
            .environment(store)
            .tint(Nibiru.pink)
            .preferredColorScheme(.dark)
        }
    }
}

extension UUID: @retroactive Identifiable {
    public var id: UUID { self }
}
