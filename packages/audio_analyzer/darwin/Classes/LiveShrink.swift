#if os(iOS)
import ActivityKit
import Foundation

/// Spusteni, prubeh a konec zive aktivity prevodu (zamcena obrazovka
/// a Dynamic Island). Aktualizuje se primo z aplikace, bez push notifikaci.
@available(iOS 16.2, *)
enum LiveShrink {
  static var activity: Activity<NightwaveShrinkAttributes>?

  static func state(_ a: [String: Any]) -> NightwaveShrinkAttributes.ContentState {
    return NightwaveShrinkAttributes.ContentState(
      done: (a["done"] as? Int) ?? 0,
      total: (a["total"] as? Int) ?? 0,
      current: (a["current"] as? String) ?? "",
      saved: (a["saved"] as? String) ?? "",
      finished: (a["finished"] as? Bool) ?? false,
      t: a["t"] as? [String: String]
    )
  }

  static func start(kind: String, args: [String: Any]) -> Bool {
    end(nil)
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
    do {
      activity = try Activity.request(
        attributes: NightwaveShrinkAttributes(kind: kind),
        content: ActivityContent(state: state(args), staleDate: nil),
        pushType: nil
      )
      return true
    } catch {
      return false
    }
  }

  static func update(_ args: [String: Any]) {
    guard let a = activity else { return }
    let content = ActivityContent(state: state(args), staleDate: nil)
    Task {
      await a.update(content)
    }
  }

  /// [args] nil: zmizi hned. Jinak ukaze konecny stav a zmizi za 5 minut.
  static func end(_ args: [String: Any]?) {
    activity = nil
    let content = args.map { ActivityContent(state: state($0), staleDate: nil) }
    let policy: ActivityUIDismissalPolicy = content == nil ? .immediate : .after(Date().addingTimeInterval(300))
    for a in Activity<NightwaveShrinkAttributes>.activities {
      Task {
        await a.end(content, dismissalPolicy: policy)
      }
    }
  }
}
#endif
