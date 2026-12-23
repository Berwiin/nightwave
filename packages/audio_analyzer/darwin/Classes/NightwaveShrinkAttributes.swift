#if os(iOS)
import ActivityKit
import Foundation

/// Ziva aktivita prevodu hudby (Uspora mista). Stejny soubor je i v rozsireni
/// NightwaveLive: ActivityKit paruje aplikaci a rozsireni podle nazvu typu.
@available(iOS 16.1, *)
public struct NightwaveShrinkAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    public var done: Int
    public var total: Int
    public var current: String
    public var saved: String
    public var finished: Bool
    /// Hotove texty v jazyku aplikace.
    public var t: [String: String]?

    public init(done: Int, total: Int, current: String, saved: String, finished: Bool, t: [String: String]? = nil) {
      self.done = done
      self.total = total
      self.current = current
      self.saved = saved
      self.finished = finished
      self.t = t
    }
  }

  /// RÁDIA nebo AUDIOKNIHY.
  public var kind: String

  public init(kind: String) {
    self.kind = kind
  }
}
#endif
