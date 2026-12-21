import AppIntents
import Foundation

/// Tlacitka v zive aktivite (predchozi, prehrat/pauza, dalsi). Soubor je
/// v aplikaci i v rozsireni NightwaveLive. Je to akce pro prehravani zvuku:
/// iOS ji spusti primo v aplikaci a dovoli ji zacit hrat i z pozadi, ale jen
/// dokud akce bezi. Proto akce ceka, az aplikace prikaz opravdu dokonci
/// (az radio hraje), nejdele 10 sekund.
@available(iOS 17.0, *)
struct NightwaveControlIntent: AudioPlaybackIntent {
  static let title: LocalizedStringResource = "Ovládání Nightwave"
  static let isDiscoverable: Bool = false

  @Parameter(title: "Příkaz")
  var command: String

  init() {}

  init(command: String) {
    self.command = command
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    let cmd = command
    await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
      let gate = NightwaveOnce()
      let done: () -> Void = {
        if gate.fire() {
          cont.resume()
        }
      }
      NotificationCenter.default.post(
        name: Notification.Name("NightwaveLiveCommand"),
        object: nil,
        userInfo: ["cmd": cmd, "done": done]
      )
      // Pojistka, kdyby aplikace neodpovedela.
      DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
        done()
      }
    }
    return .result()
  }
}

/// Pokracovani akce se smi zavolat jen jednou (odpoved aplikace, nebo pojistka).
final class NightwaveOnce {
  private var fired = false

  func fire() -> Bool {
    if fired { return false }
    fired = true
    return true
  }
}
