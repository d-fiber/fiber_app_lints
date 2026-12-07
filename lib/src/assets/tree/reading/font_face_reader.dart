// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'dart:convert';
import 'dart:typed_data';

import 'package:fiber_app_lints/src/assets/tree/model/font_face.dart';
import 'package:path/path.dart' as p;

/// The face of the font file named [fileName], whose content is [bytes]:
/// its family, weight and style as the file itself says them, in its
/// `name`, `OS/2` and `head` tables.
///
/// A file that does not say one of them, or that cannot be read as a
/// TrueType or OpenType font, falls back on its name, the way font files
/// are usually named: `Poppins-BoldItalic.ttf` is Poppins, 700, italic.
///
/// ```dart
/// fontFaceOf(bytes: File(path).readAsBytesSync(), fileName: 'brand.ttf');
/// // Poppins 700, from the tables of the file
/// ```
FontFace fontFaceOf({required List<int> bytes, required String fileName}) {
  final byName = fontFaceOfName(fileName);
  final tables = _FontTables.of(Uint8List.fromList(bytes));
  if (tables == null) return byName;
  return FontFace(
    family: tables.family ?? byName.family,
    weight: tables.weight ?? byName.weight,
    isItalic: tables.isItalic ?? byName.isItalic,
  );
}

/// The face the font file [fileName] names: the part before the last `-`
/// is the family, the part after it the weight and the style.
///
/// ```dart
/// fontFaceOfName('Poppins-SemiBoldItalic.ttf'); // Poppins 600 italic
/// fontFaceOfName('Inter[wght].ttf'); // Inter 400
/// fontFaceOfName('Roboto_Mono-Light.otf'); // Roboto Mono 300
/// ```
FontFace fontFaceOfName(String fileName) {
  final stem = p
      .basenameWithoutExtension(fileName)
      .replaceAll(RegExp(r'\[[^\]]*\]'), '')
      .trim();
  final dash = stem.lastIndexOf('-');
  if (dash > 0) {
    final style = _styleOf(stem.substring(dash + 1));
    if (style != null) {
      return FontFace(
        family: _familyOf(stem.substring(0, dash)),
        weight: style.weight,
        isItalic: style.isItalic,
      );
    }
  }
  return FontFace(family: _familyOf(stem));
}

/// [text] as a family name: `Roboto_Mono` gives `Roboto Mono`.
String _familyOf(String text) =>
    text.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

/// The weight and the style that [text] names (`SemiBoldItalic`), or
/// `null` when it names something else.
_NamedStyle? _styleOf(String text) {
  var word = text.toLowerCase().replaceAll(RegExp('[ _]'), '');
  var isItalic = false;
  for (final slant in const ['italic', 'oblique']) {
    if (word.endsWith(slant)) {
      isItalic = true;
      word = word.substring(0, word.length - slant.length);
    }
  }
  if (word.isEmpty) {
    return isItalic ? const _NamedStyle(weight: 400, isItalic: true) : null;
  }
  final weight = _weightWords[word];
  return weight == null
      ? null
      : _NamedStyle(weight: weight, isItalic: isItalic);
}

/// The weight each usual word of a font file name stands for.
const Map<String, int> _weightWords = {
  'thin': 100,
  'hairline': 100,
  'extralight': 200,
  'ultralight': 200,
  'light': 300,
  'regular': 400,
  'normal': 400,
  'book': 400,
  'medium': 500,
  'semibold': 600,
  'demibold': 600,
  'bold': 700,
  'extrabold': 800,
  'ultrabold': 800,
  'black': 900,
  'heavy': 900,
};

/// The weight and the style a file name gives.
final class _NamedStyle {
  final int weight;
  final bool isItalic;

  const _NamedStyle({required this.weight, required this.isItalic});
}

/// What the tables of a TrueType or OpenType font say about its face, each
/// `null` when the font does not say it.
final class _FontTables {
  /// The `sfnt` versions of a TrueType font (`0x00010000`, `true`) and of
  /// an OpenType font with CFF outlines (`OTTO`).
  static const List<int> _versions = [0x00010000, 0x74727565, 0x4F54544F];

  /// The `name` record of the typographic family, which groups every
  /// weight (`Poppins` for Poppins SemiBold).
  static const int _typographicFamily = 16;

  /// The `name` record of the family, which holds the weight for the
  /// weights beyond regular and bold (`Poppins SemiBold`).
  static const int _legacyFamily = 1;

  final String? family;
  final int? weight;
  final bool? isItalic;

  const _FontTables({this.family, this.weight, this.isItalic});

  /// The tables of the font [bytes], or `null` when they are not those of
  /// a TrueType or OpenType font.
  static _FontTables? of(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    if (bytes.length < 12 || !_versions.contains(data.getUint32(0))) {
      return null;
    }
    final tables = <String, ByteData>{};
    final count = data.getUint16(4);
    for (var index = 0; index < count; index++) {
      final record = 12 + index * 16;
      if (record + 16 > bytes.length) return null;
      final tag = ascii.decode(
        bytes.sublist(record, record + 4),
        allowInvalid: true,
      );
      final offset = data.getUint32(record + 8);
      final length = data.getUint32(record + 12);
      if (offset + length > bytes.length) continue;
      tables[tag] = ByteData.sublistView(bytes, offset, offset + length);
    }
    final os2 = tables['OS/2'];
    final head = tables['head'];
    return _FontTables(
      family: switch (tables['name']) {
        final ByteData name =>
          _nameOf(table: name, id: _typographicFamily) ??
              _nameOf(table: name, id: _legacyFamily),
        null => null,
      },
      weight: os2 != null && os2.lengthInBytes >= 6
          ? _roundedWeight(os2.getUint16(4))
          : null,
      isItalic: os2 != null && os2.lengthInBytes >= 64
          ? (os2.getUint16(62) & 0x201) != 0
          : (head != null && head.lengthInBytes >= 46
                ? (head.getUint16(44) & 0x2) != 0
                : null),
    );
  }

  /// [weight] as Flutter takes it: the nearest hundred from 100 to 900.
  static int _roundedWeight(int weight) =>
      ((weight / 100).round() * 100).clamp(100, 900);

  /// The text of the record [id] of the `name` [table], in English when
  /// the font has it in several languages, or `null` when it has none.
  ///
  /// Windows and Unicode records hold UTF-16 text, Macintosh records
  /// one byte per letter.
  static String? _nameOf({required ByteData table, required int id}) {
    if (table.lengthInBytes < 6) return null;
    final count = table.getUint16(2);
    final strings = table.getUint16(4);
    String? fallback;
    for (var index = 0; index < count; index++) {
      final record = 6 + index * 12;
      if (record + 12 > table.lengthInBytes) return fallback;
      final platform = table.getUint16(record);
      final language = table.getUint16(record + 4);
      if (table.getUint16(record + 6) != id) continue;
      final length = table.getUint16(record + 8);
      final start = strings + table.getUint16(record + 10);
      if (start + length > table.lengthInBytes) continue;
      final text = platform == 1
          ? latin1.decode([
              for (var byte = 0; byte < length; byte++)
                table.getUint8(start + byte),
            ])
          : String.fromCharCodes([
              for (var unit = 0; unit + 1 < length; unit += 2)
                table.getUint16(start + unit),
            ]);
      if (text.trim().isEmpty) continue;
      if (platform == 3 && language == 0x409) return text.trim();
      fallback ??= text.trim();
    }
    return fallback;
  }
}
