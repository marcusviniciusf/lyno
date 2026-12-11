import AppKit
import EntrelinhaCore

// Notify-only update check against GitHub Releases. Off unless the user opts in.
final class UpdateChecker {
    static let shared = UpdateChecker()

    struct Release {
        let tag: String
        let url: URL
    }

    private(set) var available: Release?
    private let lastCheckKey = "updates.lastCheck"
    private var task: URLSessionDataTask?

    func checkIfDue() {
        guard UserDefaults.standard.bool(forKey: "updates.enabled") else { return }
        if let last = UserDefaults.standard.object(forKey: lastCheckKey) as? Date,
           Date().timeIntervalSince(last) < 86_400 { return }
        fetch()
    }

    func checkNow() {
        fetch()
    }

    private func fetch() {
        guard let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              let current = SemanticVersion(version),
              let endpoint = URL(string: "https://api.github.com/repos/marcusviniciusf/entrelinha/releases/latest") else { return }
        var request = URLRequest(url: endpoint)
        request.timeoutInterval = 10
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        let session = URLSession(configuration: configuration)
        let task = session.dataTask(with: request) { [weak self] data, response, _ in
            guard let self else { return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            UserDefaults.standard.set(Date(), forKey: self.lastCheckKey)
            guard status == 200, let data,
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = object["tag_name"] as? String,
                  let link = object["html_url"] as? String, let url = URL(string: link),
                  let latest = SemanticVersion(tag) else {
                Trace.log("update status=\(status) newer=false")
                return
            }
            let newer = current < latest
            Trace.log("update status=\(status) newer=\(newer)")
            guard newer else { return }
            self.available = Release(tag: tag, url: url)
            DispatchQueue.main.async { NotificationCenter.default.post(name: .updateAvailable, object: nil) }
        }
        task.resume()
        self.task = task
    }
}
