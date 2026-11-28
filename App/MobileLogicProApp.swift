import SwiftUI

@main
struct MobileLogicProApp: App {
    @State private var audio = AudioEngine()

    var body: some Scene {
        WindowGroup {
            ContentView(audio: audio)
                .preferredColorScheme(.dark)
        }
    }
}
