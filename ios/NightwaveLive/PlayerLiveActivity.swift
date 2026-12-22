import ActivityKit
import SwiftUI
import WidgetKit

/// Radio ruzove, audioknihy jantarove (jako logo v aplikaci).
func playerAccent(_ book: Bool) -> Color {
  book ? Color(red: 1.0, green: 0.66, blue: 0.22) : Color(red: 1.0, green: 0.36, blue: 0.66)
}

/// Svitici LED sloupce jako vizualizer v aplikaci. Kazdy sloupec ma nekolik
/// dilku, rozsviti se jich tolik, jak silne je pasmo; nejvyssi svitika
/// jsou skoro bila. Mezi aktualizacemi se dilky plynule prelijou.
struct LedBars: View {
  let bars: [Int]
  let color: Color
  var columns: Int = 16
  var rows: Int = 8
  var spacing: CGFloat = 3

  var body: some View {
    HStack(alignment: .bottom, spacing: spacing) {
      ForEach(0..<columns, id: \.self) { c in
        let lit = litCount(c)
        VStack(spacing: 2) {
          ForEach(0..<rows, id: \.self) { r in
            let level = rows - 1 - r
            RoundedRectangle(cornerRadius: 1.5)
              .fill(segmentColor(level: level, lit: level < lit))
          }
        }
      }
    }
    .animation(.easeOut(duration: 0.6), value: bars)
  }

  /// Kolik dilku sloupce sviti (0 az rows).
  func litCount(_ c: Int) -> Int {
    guard !bars.isEmpty else { return 0 }
    let i = min(bars.count - 1, c * bars.count / columns)
    let v = Double(max(0, min(100, bars[i]))) / 100
    return Int((v * Double(rows)).rounded())
  }

  func segmentColor(level: Int, lit: Bool) -> Color {
    guard lit else { return color.opacity(0.13) }
    let top = Double(level) / Double(max(1, rows - 1))
    return top > 0.8 ? Color.white.opacity(0.95) : color.opacity(0.65 + 0.35 * top)
  }
}

/// Jednoduche sloupce pro maly Dynamic Island.
struct PlayerBars: View {
  let bars: [Int]
  let color: Color
  var count: Int = 4
  var height: CGFloat = 14
  var width: CGFloat = 3

  var body: some View {
    HStack(alignment: .bottom, spacing: width * 0.6) {
      ForEach(0..<count, id: \.self) { i in
        let idx = bars.isEmpty ? 0 : min(bars.count - 1, i * bars.count / count)
        let v = bars.isEmpty ? 0 : Double(max(0, min(100, bars[idx]))) / 100
        RoundedRectangle(cornerRadius: width * 0.3)
          .fill(color.opacity(0.35 + 0.65 * v))
          .frame(width: width, height: max(3, height * v))
      }
    }
    .frame(height: height, alignment: .bottom)
    .animation(.easeInOut(duration: 0.8), value: bars)
  }
}

/// Vizualizer, nebo u audioknihy postup v kapitole.
struct PlayerMeter: View {
  let state: NightwavePlayerAttributes.ContentState
  let color: Color
  var rows: Int = 8

  var body: some View {
    if state.book {
      ProgressView(value: state.progress)
        .tint(color)
    } else {
      LedBars(bars: state.bars, color: color, rows: rows)
    }
  }
}

/// Zamcena obrazovka: co hraje a pod tim vizualizer pres celou sirku.
struct PlayerLockView: View {
  let state: NightwavePlayerAttributes.ContentState

  var color: Color { playerAccent(state.book) }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(state.book ? liveText(state.lang, "NIGHTWAVE · AUDIOKNIHA", "NIGHTWAVE · AUDIOBOOK") : "NIGHTWAVE FM")
          .font(.system(size: 11, weight: .bold, design: .monospaced))
          .foregroundColor(color)
        Spacer()
        Text(state.playing ? state.tag : liveText(state.lang, "POZASTAVENO", "PAUSED"))
          .font(.system(size: 11, weight: .bold, design: .monospaced))
          .foregroundColor(Color.white.opacity(0.6))
      }
      VStack(alignment: .leading, spacing: 3) {
        Text(state.title)
          .font(.system(size: 18, weight: .bold, design: .monospaced))
          .foregroundColor(Color.white)
          .lineLimit(1)
        Text(state.subtitle)
          .font(.system(size: 13, design: .monospaced))
          .foregroundColor(Color.white.opacity(0.65))
          .lineLimit(1)
      }
      if state.book {
        PlayerMeter(state: state, color: color)
      } else {
        PlayerMeter(state: state, color: color)
          .frame(height: 46)
      }
    }
    .padding(16)
  }
}

struct PlayerLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: NightwavePlayerAttributes.self) { context in
      PlayerLockView(state: context.state)
        .activityBackgroundTint(Color(red: 0.07, green: 0.07, blue: 0.08))
        .activitySystemActionForegroundColor(Color.white)
    } dynamicIsland: { context in
      let state = context.state
      let color = playerAccent(state.book)
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          VStack(alignment: .leading, spacing: 2) {
            Text(state.title)
              .font(.system(size: 15, weight: .bold, design: .monospaced))
              .foregroundColor(Color.white)
              .lineLimit(1)
            Text(state.subtitle)
              .font(.system(size: 11, design: .monospaced))
              .foregroundColor(Color.white.opacity(0.65))
              .lineLimit(1)
          }
          .padding(.leading, 4)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(state.playing ? state.tag : "PAUZA")
            .font(.system(size: 12, weight: .bold, design: .monospaced))
            .foregroundColor(color)
            .lineLimit(1)
            .padding(.trailing, 4)
        }
        DynamicIslandExpandedRegion(.bottom) {
          if state.book {
            PlayerMeter(state: state, color: color)
              .padding(.horizontal, 4)
          } else {
            PlayerMeter(state: state, color: color, rows: 5)
              .frame(height: 30)
              .padding(.horizontal, 4)
          }
        }
      } compactLeading: {
        Image(systemName: state.book ? "book.fill" : "radio.fill")
          .foregroundColor(color)
      } compactTrailing: {
        if state.book || state.bars.isEmpty || !state.playing {
          Image(systemName: state.playing ? "waveform" : "pause.fill")
            .foregroundColor(color)
        } else {
          PlayerBars(bars: state.bars, color: color)
        }
      } minimal: {
        Image(systemName: state.playing ? "waveform" : "pause.fill")
          .foregroundColor(color)
      }
    }
  }
}
