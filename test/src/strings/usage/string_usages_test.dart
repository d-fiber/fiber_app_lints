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

void main() {
  final table = StringTable.parse(
    'group;id;en\n'
    'common;next;Next\n'
    'common;cancel;Cancel\n'
    'auth;sign_in;Sign in\n'
    'auth;sign_up;Sign up\n'
    'profile;edit;Edit\n',
  );

  List<String> unused(String source) =>
      (StringUsages()..addSource(source)).unusedIn(table).map((key) => '$key').toList();

  test('counts a getter and a whole group, not a comment', () {
    // Arrange
    const source = '''
final a = S.common.next.toUpperCase();
final b = S.auth;
// final c = S.profile.edit;
''';

    // Act
    final result = unused(source);

    // Assert
    expect(result, ['common.cancel', 'profile.edit']);
  });

  test('counts a longer chain, not a name that only starts the same', () {
    // Arrange
    const source = '''
final a = S.common.next.length;
final b = S.common.cancelled;
final c = S.auth.signIn;
final d = S.profile.edit.x.y;
''';

    // Act
    final result = unused(source);

    // Assert
    expect(result, ['common.cancel', 'auth.signUp']);
  });

  test('counts a whole group only when the chain stops at it', () {
    // Arrange
    const source = '''
final a = S.auth.other;
final b = S;
final c = S.common;
''';

    // Act
    final result = unused(source);

    // Assert
    expect(result, ['auth.signIn', 'auth.signUp', 'profile.edit']);
  });

  test('counts chains spread over lines and ignores other targets', () {
    // Arrange
    const source = '''
final a = S
    .profile
    .edit;
final b = T.common.next;
final c = s.common.cancel;
''';

    // Act
    final result = unused(source);

    // Assert
    expect(result, ['common.next', 'common.cancel', 'auth.signIn', 'auth.signUp']);
  });

  test('adds up the usages of several sources', () {
    // Arrange
    final usages = StringUsages()
      ..addSource('final a = S.common;')
      ..addSource('final b = S.auth.signUp;');

    // Act
    final result = usages.unusedIn(table).map((key) => '$key').toList();

    // Assert
    expect(result, ['auth.signIn', 'profile.edit']);
  });

  test('counts a string read through a null-aware access', () {
    // Arrange
    const source = 'final a = S.common?.next;\nfinal b = S.auth ?. signIn;\n';

    // Act
    final result = unused(source);

    // Assert
    expect(result, ['common.cancel', 'auth.signUp', 'profile.edit']);
  });

  test('counts a string read in one language through languageOf', () {
    // Arrange
    const source = '''
final a = S.languageOf(Language.fr).common.next;
final b = S.languageOf(languages.first).auth;
final c = strings.S.languageOf(pick(Language.fr)).profile.edit.length;
''';

    // Act
    final result = unused('import "x.dart" as strings;\n$source');

    // Assert
    expect(result, ['common.cancel']);
  });

  test('languageOf kept whole may read any string, so all are used', () {
    // Arrange
    const source = 'final french = S.languageOf(Language.fr);';

    // Act
    final result = unused(source);

    // Assert
    expect(result, isEmpty);
  });

  test('current and of are no groups, so they use nothing', () {
    // Arrange
    const source = 'final a = S.current.tag; final b = S.of(context);';

    // Act
    final result = unused(source);

    // Assert
    expect(result, hasLength(5));
  });

  test('a call of a string with variables uses that string, not its whole group', () {
    // Arrange
    const source = '''
final a = S.auth.signIn(3);
final b = S.languageOf(Language.fr).common.next(count: 2, name: 'Ana').length;
final c = strings.S.profile.edit(1).toUpperCase();
''';

    // Act
    final result = unused('import "strings.g.dart" as strings;\n$source');

    // Assert
    expect(result, ['common.cancel', 'auth.signUp']);
  });

  test('a call is renamed like a getter, its arguments kept', () {
    // Arrange
    const source = 'final a = S.tasks.title(3);\nfinal b = S.home.title(count: 2).length;\nfinal c = S.home;\n';
    final renames = {
      StringKey(group: GroupName('tasks'), id: StringId('title')): StringKey(
        group: GroupName('common'),
        id: StringId('heading'),
      ),
      StringKey(group: GroupName('home'), id: StringId('title')): StringKey(
        group: GroupName('common'),
        id: StringId('heading'),
      ),
    };

    // Act
    final chains = StringChains.of(source);

    // Assert
    expect(chains.chains.map((chain) => source.substring(chain.offset, chain.offset + chain.length)), [
      'S.tasks.title',
      'S.home.title(count: 2).length',
      'S.home',
    ]);
    expect(
      chains.renamed(renames),
      'final a = S.common.heading(3);\nfinal b = S.common.heading(count: 2).length;\nfinal c = S.home;\n',
    );
  });
}
