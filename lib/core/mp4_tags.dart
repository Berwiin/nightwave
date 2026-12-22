import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Zapise nazev, interpreta, album a obrazek do M4A. Pouziva se po zmenseni
/// hudby na Androidu a Windows (iPhone a Mac to delaji uz pri prevodu).
///
/// Stara hlavicka "moov" se jen oznaci jako volne misto a nova se prida na
/// konec, takze se nemusi prepocitavat, kde ve souboru lezi zvuk.
class Mp4Tags {
  static Future<bool> write(
    String path, {
    String? title,
    String? artist,
    String? album,
    Uint8List? picture,
  }) async {
    final items = BytesBuilder();
    void text(List<int> name, String? v) {
      if (v == null || v.trim().isEmpty) return;
      items.add(_box(name, _data(1, utf8.encode(v))));
    }

    text([0xA9, 0x6E, 0x61, 0x6D], title); // ©nam
    text([0xA9, 0x41, 0x52, 0x54], artist); // ©ART
    text([0xA9, 0x61, 0x6C, 0x62], album); // ©alb
    if (picture != null && picture.length > 8) {
      final png = picture[0] == 0x89 && picture[1] == 0x50;
      items.add(_box(ascii.encode('covr'), _data(png ? 14 : 13, picture)));
    }
    if (items.isEmpty) return true;

    final hdlr = _box(ascii.encode('hdlr'),
        [...List.filled(8, 0), ...ascii.encode('mdirappl'), ...List.filled(9, 0)]);
    final meta = _box(ascii.encode('meta'), [0, 0, 0, 0, ...hdlr, ..._box(ascii.encode('ilst'), items.toBytes())]);
    final udta = _box(ascii.encode('udta'), meta);

    final f = await File(path).open(mode: FileMode.append);
    try {
      final end = await f.length();
      var pos = 0;
      while (pos + 8 <= end) {
        await f.setPosition(pos);
        final head = await f.read(16);
        final d = ByteData.sublistView(head);
        var size = d.getUint32(0);
        final type = String.fromCharCodes(head, 4, 8);
        var header = 8;
        if (size == 1 && head.length == 16) {
          size = d.getUint64(8);
          header = 16;
        }
        if (size < header || pos + size > end) return false;
        if (type == 'moov') {
          await f.setPosition(pos + header);
          final body = await f.read(size - header);
          final moov = _box(ascii.encode('moov'), [..._without(body, 'udta'), ...udta]);
          await f.setPosition(end);
          await f.writeFrom(moov);
          await f.flush();
          await f.setPosition(pos + 4);
          await f.writeFrom(ascii.encode('free'));
          return true;
        }
        pos += size;
      }
      return false;
    } finally {
      await f.close();
    }
  }

  static Uint8List _box(List<int> type, List<int> body) {
    final b = Uint8List(8 + body.length);
    ByteData.sublistView(b).setUint32(0, b.length);
    b.setAll(4, type);
    b.setAll(8, body);
    return b;
  }

  static Uint8List _data(int kind, List<int> value) =>
      _box(ascii.encode('data'), [0, 0, 0, kind, 0, 0, 0, 0, ...value]);

  /// Obsah hlavicky bez casti [type].
  static List<int> _without(Uint8List body, String type) {
    final out = <int>[];
    final d = ByteData.sublistView(body);
    var p = 0;
    while (p + 8 <= body.length) {
      final size = d.getUint32(p);
      if (size < 8 || p + size > body.length) break;
      if (String.fromCharCodes(body, p + 4, p + 8) != type) out.addAll(body.sublist(p, p + size));
      p += size;
    }
    return out;
  }
}
