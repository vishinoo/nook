import SwiftUI

@main
struct NookApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
                // the game draws its own screen; the top stays clear of the notch and Dynamic Island
                .ignoresSafeArea(edges: .bottom)
                .background(Color("LaunchBackground").ignoresSafeArea())
                .preferredColorScheme(.light)
        }
    }
}
