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

import 'package:fiber_app_lints/src/strings/csv/reading/csv_syntax_exception.dart';
import 'package:fiber_app_lints/src/strings/csv/rows/csv_row.dart';
import 'package:fiber_app_lints/src/strings/csv/rows/line_number.dart';

/// A reader of the rows of one CSV text, with the rules `parseCsv`
/// documents.
///
/// Call [read] once per reader.
final class CsvReader {
  /// The CSV text being read.
  final String _text;

  /// The rows read so far.
  final List<CsvRow> _rows = [];

  /// The cells of the row being read, before the cell being read.
  List<String> _cells = [];

  /// The cell being read, unquoted.
  final StringBuffer _cell = StringBuffer();

  /// The offset of the next code unit to read.
  int _offset = 0;

  /// The offset where the row being read starts.
  int _rowStart = 0;

  /// The line the row being read starts on.
  LineNumber _rowLine = LineNumber.first;

  /// The line of the next code unit to read.
  LineNumber _line = LineNumber.first;

  /// A reader of [_text].
  CsvReader(this._text);

  /// The rows of the text.
  ///
  /// Throws an [UnclosedQuote] or a [TextAfterClosingQuote] when the quoting
  /// is broken.
  List<CsvRow> read() {
    _skipByteOrderMark();
    while (!_isAtEnd) {
      _readNextUnit();
    }
    if (_cell.isNotEmpty || _cells.isNotEmpty) {
      _endRow();
    }
    return _rows;
  }

  /// Whether the whole text has been read.
  bool get _isAtEnd => _offset >= _text.length;

  /// The code unit at [_offset].
  int get _unit => _text.codeUnitAt(_offset);

  /// Whether [_offset] is on the quote that closes a quoted cell: a quote
  /// that is not doubled.
  bool get _isOnClosingQuote =>
      !_isAtEnd &&
      _unit == _quote &&
      (_offset + 1 >= _text.length || _text.codeUnitAt(_offset + 1) != _quote);

  /// Whether [_offset] is where a cell ends: a `;`, a line break or the end
  /// of the text.
  bool get _isAtCellEnd =>
      _isAtEnd ||
      switch (_unit) {
        _separator || _lineFeed || _carriageReturn => true,
        _ => false,
      };

  void _skipByteOrderMark() {
    if (_text.startsWith(_byteOrderMark)) {
      _offset = _byteOrderMark.length;
      _rowStart = _offset;
    }
  }

  /// Reads the code unit at [_offset], or the whole quoted cell it opens.
  void _readNextUnit() {
    if (_unit == _quote && _cell.isEmpty) {
      _readQuotedCell();
      return;
    }
    switch (_unit) {
      case _separator:
        _offset++;
        _endCell();
      case _lineFeed || _carriageReturn:
        _skipLineBreak();
        _endRow();
      case final unit:
        _cell.writeCharCode(unit);
        _offset++;
    }
  }

  /// Reads the quoted cell that opens at [_offset], up to the `;` or the
  /// line break after its closing quote.
  void _readQuotedCell() {
    final openingLine = _line;
    _offset++;
    while (!_isOnClosingQuote) {
      if (_isAtEnd) {
        throw UnclosedQuote(openingLine);
      }
      _readQuotedUnit();
    }
    _offset++;
    if (!_isAtCellEnd) {
      throw TextAfterClosingQuote(_line);
    }
  }

  /// Reads one character of a quoted cell: a doubled quote stands for one
  /// quote, and any line break is kept as `\n`.
  void _readQuotedUnit() {
    switch (_unit) {
      case _quote:
        _cell.writeCharCode(_quote);
        _offset += 2;
      case _lineFeed || _carriageReturn:
        _skipLineBreak();
        _line = _line.next;
        _cell.writeCharCode(_lineFeed);
      case final unit:
        _cell.writeCharCode(unit);
        _offset++;
    }
  }

  /// Moves past the line break at [_offset]: `\r\n` as one, else one code
  /// unit.
  void _skipLineBreak() {
    final isCarriageReturnLineFeed =
        _unit == _carriageReturn &&
        _offset + 1 < _text.length &&
        _text.codeUnitAt(_offset + 1) == _lineFeed;
    _offset += isCarriageReturnLineFeed ? 2 : 1;
  }

  void _endCell() {
    _cells.add(_cell.toString());
    _cell.clear();
  }

  void _endRow() {
    _endCell();
    _rows.add(
      CsvRow(cells: _cells, start: _rowStart, end: _offset, line: _rowLine),
    );
    _cells = [];
    _rowStart = _offset;
    _line = _line.next;
    _rowLine = _line;
  }
}

/// The byte order mark some editors write at the start of a UTF-8 file.
const String _byteOrderMark = '\u{FEFF}';

/// The code unit of `"`, which opens and closes a quoted cell.
const int _quote = 0x22;

/// The code unit of `;`, which ends a cell.
const int _separator = 0x3B;

/// The code unit of a line feed, which ends a row.
const int _lineFeed = 0x0A;

/// The code unit of a carriage return, which ends a row alone or before a
/// line feed.
const int _carriageReturn = 0x0D;
