import 'models.dart';

/// Srdce "zivého" radia.
///
/// Kazda stanice hraje porad dokola, i kdyz ji nikdo neposloucha.
/// Pozice se pocita z realneho casu: (ted + pevny posun stanice) modulo delka.
/// Kdyz se tedy na stanici vratis za 5 minut, bude presne o 5 minut dal.
Duration livePosition(Station station, Duration length) {
  final total = length.inMilliseconds;
  if (total <= 0) return Duration.zero;
  final now = DateTime.now().millisecondsSinceEpoch;
  final ms = (now + station.seed) % total;
  return Duration(milliseconds: ms);
}
