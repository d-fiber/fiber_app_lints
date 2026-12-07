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

/// The name of a group of strings as the code writes it, in lowerCamelCase:
/// the group `sign_up` of the CSV file is `S.signUp`.
///
/// It is a [String] at run time. Reading a CSV file gives names that are
/// valid Dart members and not taken by `S` (see [isTakenByS]).
extension type const GroupName(String value) implements String {
  /// The members of the generated class `S` that a group cannot be named
  /// after, since its field would clash with them.
  static const List<GroupName> membersOfS = [
    GroupName('current'),
    GroupName('languages'),
    GroupName('delegate'),
    GroupName('of'),
    GroupName('languageOf'),
  ];

  /// The names of the Dart core library that the generated class `S` reads
  /// in its own code: a field of the same name would hide them inside `S`,
  /// and the generated file would not compile.
  static const List<GroupName> namesReadByS = [
    GroupName('int'),
    GroupName('identical'),
  ];

  /// Whether `S` already has a member of this name, or reads this name in
  /// its own code, so that the group cannot become a field of `S`.
  bool get isTakenByS =>
      membersOfS.contains(this) || namesReadByS.contains(this);
}
