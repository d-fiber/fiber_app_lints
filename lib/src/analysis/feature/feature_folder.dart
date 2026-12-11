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
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// The folders of the features of an app: a feature is a folder of
/// `lib/src/features/` that holds a view and its provider, next to its
/// `widgets/`.
///
/// ```dart
/// FeatureFolder.baseOf('add_task_view.dart'); // add_task
/// FeatureFolder.pathInPackage(file); // lib/src/features/tasks/tasks_view.dart
/// FeatureFolder.holdsFeature(folder); // a view or a provider is in it
/// ```
final class FeatureFolder {
  /// The folder of the features, from the package.
  static const String features = 'lib/src/features';

  /// The name of the folder of the widgets of a feature.
  static const String widgets = 'widgets';

  const FeatureFolder._();

  /// Whether the file at [path] is the view or the provider of a feature.
  static bool isFeatureFile(String path) => ViewFile.isView(path) || path.endsWith(ProviderFile.suffix);

  /// The name a view or a provider file gives its feature: `add_task` for
  /// `add_task_view.dart` and `add_task_provider.dart`, or `null`.
  static String? baseOf(String name) {
    for (final suffix in <String>[ViewFile.suffix, ProviderFile.suffix]) {
      if (name.endsWith(suffix)) {
        return name.substring(0, name.length - suffix.length);
      }
    }
    return null;
  }

  /// The class of [unit] named after its view or provider file [name],
  /// such as `TasksProvider` in `tasks_provider.dart`, or its first class
  /// when none is.
  static ClassDeclaration? declarationOf({required CompilationUnit unit, required String name}) {
    final classes = unit.declarations.whereType<ClassDeclaration>();
    final expected = ViewFile.viewNameOf(name) ?? ProviderFile.providerNameOf(name);
    return classes.where((type) => type.namePart.typeName.lexeme == expected).firstOrNull ?? classes.firstOrNull;
  }

  /// The folder of the package of [file]: the nearest one with a
  /// `pubspec.yaml`, or `null` outside a package.
  static Folder? packageOf(File file) {
    final context = file.provider.pathContext;
    for (var folder = file.parent; ; folder = folder.parent) {
      if (folder.provider.getFile(context.join(folder.path, 'pubspec.yaml')).exists) {
        return folder;
      }
      if (folder.isRoot) return null;
    }
  }

  /// The path of [file] from its package, with `/` between its folders on
  /// every system, such as `lib/src/features/tasks/tasks_view.dart`, or
  /// `null` outside a package.
  static String? pathInPackage(File file) {
    final package = packageOf(file);
    if (package == null) return null;
    final context = file.provider.pathContext;
    return context.split(context.relative(file.path, from: package.path)).join('/');
  }

  /// The folder of the features of the package of [file] when [file] is
  /// inside it, or `null`.
  static Folder? featuresOf(File file) {
    final package = packageOf(file);
    final path = pathInPackage(file);
    if (package == null || path == null || !path.startsWith('$features/')) {
      return null;
    }
    return file.provider.getFolder(file.provider.pathContext.joinAll(<String>[package.path, ...features.split('/')]));
  }

  /// The files of [folder] itself that are a view or a provider.
  static List<File> featureFilesOf(Folder folder) => <File>[
    for (final child in childrenOf(folder))
      if (child is File && isFeatureFile(child.path)) child,
  ];

  /// Whether [folder] itself holds a view or a provider.
  static bool holdsFeature(Folder folder) => featureFilesOf(folder).isNotEmpty;

  /// The folders between [features] and [folder], both left out, nearest
  /// first, or none when [folder] is not inside [features].
  static List<Folder> ancestorsOf({required Folder folder, required Folder features}) {
    if (!features.contains(folder.path)) return const <Folder>[];
    final ancestors = <Folder>[];
    for (var current = folder.parent; current.path != features.path && !current.isRoot; current = current.parent) {
      ancestors.add(current);
    }
    return ancestors;
  }

  /// The folders below [folder] that hold a view or a provider, the
  /// `widgets/` folders left out. A folder reached twice through a link is
  /// read once.
  static List<Folder> nestedFeaturesOf(Folder folder) =>
      _nestedFeaturesOf(folder: folder, seen: <String>{realPathOf(folder)});

  /// The children of [folder], or none when it cannot be read.
  static List<Resource> childrenOf(Folder folder) {
    try {
      return folder.getChildren();
    } on FileSystemException {
      return const <Resource>[];
    }
  }

  /// The Dart files of [folder] and its folders. A folder reached twice
  /// through a link is read once.
  static List<File> dartFilesOf(Folder folder) {
    final files = <File>[];
    final seen = <String>{};
    void visit(Folder current) {
      if (!seen.add(realPathOf(current))) return;
      for (final child in childrenOf(current)) {
        if (child is Folder) {
          visit(child);
        } else if (child is File && child.path.endsWith('.dart')) {
          files.add(child);
        }
      }
    }

    visit(folder);
    return files;
  }

  static List<Folder> _nestedFeaturesOf({required Folder folder, required Set<String> seen}) {
    final nested = <Folder>[];
    for (final child in childrenOf(folder)) {
      if (child is Folder && child.shortName != widgets && seen.add(realPathOf(child))) {
        if (holdsFeature(child)) {
          nested.add(child);
        }
        nested.addAll(_nestedFeaturesOf(folder: child, seen: seen));
      }
    }
    return nested;
  }

  /// The path of [folder] once its links are followed, so that a link
  /// back to a parent folder is not read forever.
  static String realPathOf(Folder folder) {
    try {
      return folder.resolveSymbolicLinksSync().path;
    } on FileSystemException {
      return folder.path;
    }
  }
}
