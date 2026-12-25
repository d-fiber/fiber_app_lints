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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';

/// A top-level declaration a fix moves elsewhere in its file, with the
/// comment that closes its last line.
///
/// Its text starts at the end of the line of the declaration before it, so
/// that a comment closing that line stays there:
///
/// ```dart
/// final moved = MovedDeclaration(content: content, declaration: group, previous: previous);
/// Deletion(moved.range); // what leaves its place
/// moved.text; // what is written at the top
/// ```
final class MovedDeclaration {
  /// The text of the file.
  final String content;

  /// The declaration that moves.
  final CompilationUnitMember declaration;

  /// The declaration written just before it.
  final CompilationUnitMember previous;

  /// [declaration] of [content], written after [previous].
  const MovedDeclaration({required this.content, required this.declaration, required this.previous});

  /// What leaves the place of the declaration.
  SourceRange get range => SourceRange(start, end - start);

  /// The text of the declaration, its comments and annotations included.
  String get text => content.substring(start, end).trim();

  /// The end of the line of [previous], or its end when the declaration
  /// shares that line.
  int get start {
    final newline = content.indexOf('\n', previous.end);
    if (newline == -1 || newline > declaration.offset) return previous.end;
    return newline > previous.end && content[newline - 1] == '\r' ? newline - 1 : newline;
  }

  /// The end of the declaration, a comment closing its line included.
  int get end {
    final newline = content.indexOf('\n', declaration.end);
    final lineEnd = newline == -1 ? content.length : newline;
    final rest = content.substring(declaration.end, lineEnd).trimRight();
    return rest.trimLeft().startsWith('//') ? declaration.end + rest.length : declaration.end;
  }
}
