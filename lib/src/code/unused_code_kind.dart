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

/// What a declaration that `fiber code unused` lists is, and why it is
/// listed.
///
/// Each kind reads the whole app: a use in any other file keeps the
/// declaration, which a rule of the editor could not see, since it runs
/// again only on the file that changed.
enum UnusedCodeKind {
  /// A view no file opens through its route.
  route(reason: 'a view no file opens', isCleaned: false),

  /// A provider no view creates.
  provider(reason: 'a provider no view creates', isCleaned: false),

  /// A public member of a provider, of its state or of their named
  /// extensions that no view of its folder reads.
  providerMember(reason: 'public, but read by no view: make it private or remove it', isCleaned: false),

  /// A public widget of a `widgets/` folder no other file builds.
  widget(reason: 'a widget no screen builds', isCleaned: true),

  /// A public top-level constant of a view, a widget or a provider that no
  /// code reads.
  constant(reason: 'a constant no code reads', isCleaned: true),

  /// A public top-level constant of a view or a provider that only its own
  /// file reads.
  localConstant(reason: 'only read by its own file: make it private', isCleaned: true);

  /// Why the declaration is listed, after its name.
  final String reason;

  /// Whether `fiber code clean` changes it: removes the widget or the
  /// constant, or makes the constant private.
  final bool isCleaned;

  const UnusedCodeKind({required this.reason, required this.isCleaned});
}
