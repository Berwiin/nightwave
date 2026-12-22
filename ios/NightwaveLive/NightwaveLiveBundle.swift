import ActivityKit
import SwiftUI
import WidgetKit

/// Rozsireni se zivymi aktivitami Nightwave: prehravani (ovladani a vizualizer)
/// a prubeh zmenseni hudby, na zamcene obrazovce a v Dynamic Islandu.
@main
struct NightwaveLiveBundle: WidgetBundle {
  var body: some Widget {
    PlayerLiveActivity()
    ShrinkLiveActivity()
  }
}

/// Text v jazyku, ktery ma nastaveny aplikace.
func liveText(_ lang: String?, _ cs: String, _ en: String) -> String {
  lang == "en" ? en : cs
}

extension NightwaveShrinkAttributes.ContentState {
  var fraction: Double {
    if finished { return 1 }
    return total > 0 ? min(1, Double(done) / Double(total)) : 0
  }

  var percent: Int { Int((fraction * 100).rounded()) }
}

/// Radia tyrkysove, audioknihy jantarove (jako v aplikaci).
func shrinkAccent(_ kind: String) -> Color {
  kind == "AUDIOKNIHY"
    ? Color(red: 1.0, green: 0.72, blue: 0.27)
    : Color(red: 0.37, green: 0.86, blue: 0.78)
}

struct ShrinkLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: NightwaveShrinkAttributes.self) { context in
      ShrinkLockView(kind: context.attributes.kind, state: context.state)
        .activityBackgroundTint(Color(red: 0.07, green: 0.07, blue: 0.08))
        .activitySystemActionForegroundColor(Color.white)
    } dynamicIsland: { context in
      let state = context.state
      let kind = context.attributes.kind
      let color = shrinkAccent(kind)
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Label(kind == "AUDIOKNIHY" ? liveText(state.lang, "AUDIOKNIHY", "AUDIOBOOKS") : liveText(state.lang, "RÁDIA", "RADIO"), systemImage: kind == "AUDIOKNIHY" ? "book.fill" : "radio.fill")
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundColor(color)
            .lineLimit(1)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(state.finished ? liveText(state.lang, "HOTOVO", "DONE") : "\(state.done)/\(state.total)")
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundColor(Color.white)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: state.fraction)
              .tint(color)
            HStack {
              Text(state.current)
                .lineLimit(1)
              Spacer()
              Text(liveText(state.lang, "ušetřeno \(state.saved)", "saved \(state.saved)"))
                .foregroundColor(color)
            }
            .font(.system(size: 13, design: .monospaced))
            .foregroundColor(Color.white.opacity(0.85))
          }
        }
      } compactLeading: {
        Image(systemName: kind == "AUDIOKNIHY" ? "book.fill" : "radio.fill")
          .foregroundColor(color)
      } compactTrailing: {
        Text(state.finished ? "OK" : "\(state.percent)%")
          .font(.system(size: 14, weight: .semibold, design: .monospaced))
          .foregroundColor(color)
      } minimal: {
        Gauge(value: state.fraction) {
          EmptyView()
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .tint(color)
      }
    }
  }
}

/// Zamcena obrazovka: nadpis, pocet souboru, ukazatel a usetrene misto.
struct ShrinkLockView: View {
  let kind: String
  let state: NightwaveShrinkAttributes.ContentState

  var color: Color { shrinkAccent(kind) }

  var title: String {
    let books = kind == "AUDIOKNIHY"
    if state.finished {
      return books
        ? liveText(state.lang, "Audioknihy zmenšeny", "Audiobooks shrunk")
        : liveText(state.lang, "Rádia zmenšena", "Stations shrunk")
    }
    return books
      ? liveText(state.lang, "Zmenšuji audioknihy", "Shrinking audiobooks")
      : liveText(state.lang, "Zmenšuji rádia", "Shrinking stations")
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(liveText(state.lang, "NIGHTWAVE · ÚSPORA MÍSTA", "NIGHTWAVE · SAVE SPACE"))
          .font(.system(size: 11, weight: .bold, design: .monospaced))
          .foregroundColor(Color.white.opacity(0.55))
        Spacer()
        Text("\(state.finished ? state.done : state.done + 1) \(liveText(state.lang, "z", "of")) \(state.total)")
          .font(.system(size: 13, weight: .bold, design: .monospaced))
          .foregroundColor(color)
      }
      Text(title)
        .font(.system(size: 19, weight: .bold, design: .monospaced))
        .foregroundColor(Color.white)
      ProgressView(value: state.fraction)
        .tint(color)
      HStack {
        Text(state.current)
          .lineLimit(1)
          .foregroundColor(Color.white.opacity(0.8))
        Spacer()
        Text(liveText(state.lang, "ušetřeno \(state.saved)", "saved \(state.saved)"))
          .foregroundColor(color)
      }
      .font(.system(size: 13, design: .monospaced))
    }
    .padding(16)
  }
}
