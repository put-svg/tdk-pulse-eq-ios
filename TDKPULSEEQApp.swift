import SwiftUI

@main
struct TDKPULSEEQApp: App {
    @StateObject private var audio = AudioEngineManager()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(audio).preferredColorScheme(.dark)
        }
    }
}
