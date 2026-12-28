import SwiftUI
import WebKit
import UserNotifications
import AudioToolbox

@main
struct WorkoutApp: App {
    var body: some Scene {
        WindowGroup {
            ZStack {
                Color(red: 0.933, green: 0.941, blue: 0.961).ignoresSafeArea()
                WebScreen().ignoresSafeArea()
            }
            .preferredColorScheme(.light)
        }
    }
}

struct WebScreen: UIViewRepresentable {
    func makeCoordinator() -> Bridge { Bridge() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "app")
        // записи хранятся в настройках приложения и передаются странице при запуске
        if let saved = UserDefaults.standard.string(forKey: "db"),
           let data = try? JSONSerialization.data(withJSONObject: [saved]),
           let array = String(data: data, encoding: .utf8) {
            config.userContentController.addUserScript(WKUserScript(
                source: "window.__saved=\(array)[0];",
                injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        UNUserNotificationCenter.current().delegate = context.coordinator
        let view = WKWebView(frame: .zero, configuration: config)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        view.scrollView.contentInsetAdjustmentBehavior = .never
        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
}

final class Bridge: NSObject, WKScriptMessageHandler, UNUserNotificationCenterDelegate {
    private let restID = "rest"

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        let center = UNUserNotificationCenter.current()
        switch type {
        case "save":
            UserDefaults.standard.set(body["data"] as? String, forKey: "db")
        case "ask":
            center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        case "notify":
            guard let seconds = body["seconds"] as? Double, seconds >= 1 else { return }
            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                guard granted else { return }
                let content = UNMutableNotificationContent()
                content.title = "Отдых окончен"
                content.body = "Пора делать следующий подход"
                content.sound = .default
                let fire = Date().addingTimeInterval(seconds)
                let trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: max(1, fire.timeIntervalSinceNow), repeats: false)
                center.removePendingNotificationRequests(withIdentifiers: [self.restID])
                center.add(UNNotificationRequest(identifier: self.restID, content: content, trigger: trigger))
            }
        case "cancel":
            center.removePendingNotificationRequests(withIdentifiers: [restID])
        case "awake":
            UIApplication.shared.isIdleTimerDisabled = body["on"] as? Bool ?? false
        case "copy":
            UIPasteboard.general.string = body["data"] as? String
        case "fx":
            play(body["kind"] as? String ?? "")
        default:
            break
        }
    }

    private func play(_ kind: String) {
        switch kind {
        case "touch":
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case "tap":
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            AudioServicesPlaySystemSound(1104)
        case "rest":
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            AudioServicesPlayAlertSound(1005)
        case "win":
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            AudioServicesPlaySystemSound(1025)
        default:
            break
        }
    }

    // пока приложение открыто, сигнал подаёт сама страница, баннер не нужен
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([])
    }
}
