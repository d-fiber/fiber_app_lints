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

/// The keys every Lottie animation has at the top of its JSON: its
/// version, frame rate, first and last frames, and layers.
const List<String> lottieKeys = ['v', 'fr', 'ip', 'op', 'layers'];

/// Whether the JSON [text] is a Lottie animation rather than data: an
/// object holding each of [lottieKeys].
///
/// A text that is not valid JSON is not an animation: it stays a data file,
/// whose `get()` names the line at fault.
///
/// ```dart
/// isLottieAnimation('{"v":"5.7.4","fr":30,"ip":0,"op":60,"layers":[]}'); // true
/// isLottieAnimation('[{"id": 1}]'); // false
/// ```
bool isLottieAnimation(String text) => switch (_decoded(text)) {
  final Map<String, Object?> object => lottieKeys.every(object.containsKey),
  _ => false,
};

/// [text] decoded, or `null` when it is not valid JSON.
Object? _decoded(String text) {
  try {
    return jsonDecode(text);
  } on FormatException {
    return null;
  }
}
