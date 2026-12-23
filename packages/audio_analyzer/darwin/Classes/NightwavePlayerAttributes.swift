#if os(iOS)
import ActivityKit
import Foundation

/// Ziva aktivita prehravani (radio nebo audiokniha) s ovladanim a vizualizerem.
/// Stejny soubor je i v rozsireni NightwaveLive, ActivityKit je paruje podle nazvu.
@available(iOS 16.1, *)
public struct NightwavePlayerAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    /// Stanice nebo kapitola.
    public var title: String
    /// Skupina radii, pisnicka u mixovanych radii, nebo nazev knihy.
    public var subtitle: String
    /// "FM 98.4" nebo "KAPITOLA 3/12".
    public var tag: String
    public var playing: Bool
    public var book: Bool
    /// Postup v kapitole 0 az 1 (jen audioknihy).
    public var progress: Double
    /// Sloupce vizualizeru 0 az 100 (prazdne = rozbor jeste neni).
    public var bars: [Int]
    /// Hotove texty v jazyku aplikace.
    public var t: [String: String]?

    public init(title: String, subtitle: String, tag: String, playing: Bool, book: Bool, progress: Double, bars: [Int], t: [String: String]? = nil) {
      self.title = title
      self.subtitle = subtitle
      self.tag = tag
      self.playing = playing
      self.book = book
      self.progress = progress
      self.bars = bars
      self.t = t
    }
  }

  public init() {}
}
#endif
