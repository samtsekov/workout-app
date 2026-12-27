import SwiftUI

@main
struct WorkoutApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @AppStorage("count") private var count = 0

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "dumbbell.fill").font(.system(size: 64))
            Text("Тренировки").font(.largeTitle.bold())
            Text("Пробная установка прошла успешно")
            Button("Отметить тренировку: \(count)") { count += 1 }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
