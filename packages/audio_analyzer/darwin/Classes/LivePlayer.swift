#if os(iOS)
import ActivityKit
import Foundation

/// Ziva aktivita prehravani. Aktualizuje ji aplikace sama (asi jednou za
/// sekundu, kdyz hraje), tlacitka v ni spousti NightwaveControlIntent.
@available(iOS 16.2, *)
enum LivePlayer {
  static var activity: Activity<NightwavePlayerAttributes>?

  static func state(_ a: [String: Any]) -> NightwavePlayerAttributes.ContentState {
    return NightwavePlayerAttributes.ContentState(
      title: (a["title"] as? String) ?? "",
      subtitle: (a["subtitle"] as? String) ?? "",
      tag: (a["tag"] as? String) ?? "",
      playing: (a["playing"] as? Bool) ?? false,
      book: (a["book"] as? Bool) ?? false,
      progress: (a["progress"] as? Double) ?? 0,
      bars: (a["bars"] as? [Int]) ?? [],
      t: a["t"] as? [String: String]
    )
  }

  /// 1 = zobrazeno, 0 = ted nejde (zkusit pozdeji), -1 = uzivatel ji zavrel.
  static func update(_ args: [String: Any]) -> Int {
    let content = ActivityContent(state: state(args), staleDate: nil)
    if activity == nil {
      activity = Activity<NightwavePlayerAttributes>.activities.first
    }
    if let a = activity {
      switch a.activityState {
      case .active, .stale:
        Task {
          await a.update(content)
        }
        return 1
      case .dismissed:
        activity = nil
        return -1
      default:
        activity = nil
      }
    }
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return 0 }
    do {
      activity = try Activity.request(attributes: NightwavePlayerAttributes(), content: content, pushType: nil)
      return 1
    } catch {
      return 0
    }
  }

  static func end() {
    activity = nil
    for a in Activity<NightwavePlayerAttributes>.activities {
      Task {
        await a.end(nil, dismissalPolicy: .immediate)
      }
    }
  }
}
#endif
