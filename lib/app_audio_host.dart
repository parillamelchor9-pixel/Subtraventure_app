import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app_audio.dart';

/// Settings and exit dialogs keep the underlying screen's music.
class AppAudioRouteObserver extends NavigatorObserver {
  final _routes = <Route<dynamic>>[];
  void _sync() {
    final pages = _routes.whereType<PageRoute<dynamic>>();
    final name = pages.isEmpty ? null : pages.last.settings.name;
    AppAudio.instance.selectScene(switch (name) {
      '/' || '/explorer' => AppMusic.main,
      '/map' => AppMusic.map,
      _ => AppMusic.none,
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    _sync();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _sync();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _sync();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0) {
      if (newRoute == null) {
        _routes.removeAt(index);
      } else {
        _routes[index] = newRoute;
      }
    }
    _sync();
  }
}

/// Owns audio playback without adding a global tap listener.
class AppAudioHost extends StatefulWidget {
  const AppAudioHost({super.key, required this.child});
  final Widget child;
  @override
  State<AppAudioHost> createState() => _AppAudioHostState();
}

class _AppAudioHostState extends State<AppAudioHost> {
  @override
  void initState() {
    super.initState();
    unawaited(AppAudio.instance.start());
  }

  @override
  void dispose() {
    unawaited(AppAudio.instance.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
