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

import 'package:fiber_app_lints/strings.dart';
import 'package:test/test.dart';

import '../../../support/strings/refusals.dart';

void main() {
  test('normalizes the languages as BCP 47 tags', () {
    // Arrange
    const names = ['pt_br', 'EN', 'zh_hant'];

    // Act
    final tags = [for (final name in names) LanguageTag.parse(name)];

    // Assert
    expect(tags, ['pt-BR', 'en', 'zh-Hant']);
  });

  test('names each language as an enum value', () {
    // Arrange
    const names = ['pt-BR', 'en', 'is'];

    // Act
    final members = [for (final name in names) LanguageTag.parse(name).memberName];

    // Assert
    expect(members, ['ptBr', 'en', 'languageIs']);
  });

  test('splits a tag into the codes of a Locale', () {
    // Arrange
    final tag = LanguageTag.parse('zh_hant_tw');

    // Act
    final codes = [tag.languageCode, tag.scriptCode, tag.countryCode];

    // Assert
    expect(codes, ['zh', 'Hant', 'TW']);
  });

  test('a tag without script or region has no code for them', () {
    // Arrange
    final tag = LanguageTag.parse('es-419');

    // Act
    final codes = [tag.languageCode, tag.scriptCode, tag.countryCode];

    // Assert
    expect(codes, ['es', null, '419']);
  });

  test('refuses a name a Flutter Locale cannot hold', () {
    // Arrange
    const name = 'en-x-test';

    // Act
    LanguageTag parse() => LanguageTag.parse(name);

    // Assert
    expect(parse, throwsA(isRefusal<UnsupportedLanguageTag>(['"en-x-test"', 'BCP 47'])));
  });
}
