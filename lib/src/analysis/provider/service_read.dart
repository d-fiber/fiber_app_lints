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
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';

/// A read of the generated class `Services`, from the identifier
/// `Services` to the end of the chain of members read on it, such as
/// `Services.network.isReachable.value`.
final class ServiceRead {
  /// The identifier `Services`.
  final SimpleIdentifier services;

  /// `Services`, with the prefix of its import when there is one, such as
  /// `gen.Services`.
  final Identifier start;

  /// The whole read: `Services` and the members read on it, up to the
  /// first call, which is part of it.
  final Expression chain;

  const ServiceRead._({required this.services, required this.start, required this.chain});

  /// Every read of `Services` inside [node], in the order of the code.
  static List<ServiceRead> allIn(AstNode node) {
    final reads = _ServiceReads();
    node.accept(reads);
    return reads.found;
  }

  /// The read that starts at [identifier], or `null` when [identifier] is
  /// not the generated `Services`.
  static ServiceRead? of(SimpleIdentifier identifier) {
    final element = identifier.element;
    if (element == null || !FlutterElement.isGeneratedServices(element)) {
      return null;
    }
    final prefixed = identifier.parent;
    final start = prefixed is PrefixedIdentifier && prefixed.identifier == identifier ? prefixed : identifier;
    Expression chain = start;
    while (true) {
      final parent = chain.parent;
      if (parent is PrefixedIdentifier && parent.prefix == chain) {
        chain = parent;
      } else if (parent is PropertyAccess && parent.target == chain) {
        chain = parent;
      } else if (parent is MethodInvocation && parent.target == chain) {
        chain = parent;
      } else {
        return ServiceRead._(services: identifier, start: start, chain: chain);
      }
    }
  }

  /// The names read after `Services`, in order: `network`, `isReachable`,
  /// `value`.
  List<String> get names {
    final names = <String>[];
    AstNode node = chain;
    while (node != start) {
      switch (node) {
        case PrefixedIdentifier(:final prefix, :final identifier):
          names.insert(0, identifier.name);
          node = prefix;
        case PropertyAccess(:final target?, :final propertyName):
          names.insert(0, propertyName.name);
          node = target;
        case MethodInvocation(:final target?, :final methodName):
          names.insert(0, methodName.name);
          node = target;
        default:
          return names;
      }
    }
    return names;
  }

  /// Whether the read ends with a call, such as `Services.tasks.task.add()`.
  bool get isCall => chain is MethodInvocation;

  /// Whether the read follows a stream, such as
  /// `Services.network.isReachable.stream`.
  bool get isReadingStream => names.contains('stream');
}

/// The reads of `Services` inside a node.
final class _ServiceReads extends RecursiveAstVisitor<void> {
  final List<ServiceRead> found = <ServiceRead>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final read = ServiceRead.of(node);
    if (read != null) {
      found.add(read);
    }
  }
}
