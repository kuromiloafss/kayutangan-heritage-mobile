import 'package:flutter/widgets.dart';

import 'app_language.dart';

/// Membangun ulang seluruh subtree (termasuk halaman yang sedang berada di
/// stack navigator) ketika bahasa berubah, tanpa me-reset state navigasi.
///
/// Pergantian bahasa jarang terjadi sehingga deep-rebuild ini tidak
/// berdampak pada performa saat penggunaan normal.
class LanguageRebuildScope extends StatefulWidget {
  final Widget child;

  const LanguageRebuildScope({super.key, required this.child});

  @override
  State<LanguageRebuildScope> createState() => _LanguageRebuildScopeState();
}

class _LanguageRebuildScopeState extends State<LanguageRebuildScope> {
  @override
  void initState() {
    super.initState();
    AppLanguage.currentLocale.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    AppLanguage.currentLocale.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
