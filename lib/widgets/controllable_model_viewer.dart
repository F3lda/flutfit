import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// A controllable 3D model viewer that supports play/pause without
/// reloading the WebView. Uses Google's <model-viewer> web component
/// loaded from a Flutter asset HTML file.
class ControllableModelViewer extends StatefulWidget {
  final String? animationName;

  const ControllableModelViewer({
    super.key,
    this.animationName,
  });

  @override
  State<ControllableModelViewer> createState() =>
      ControllableModelViewerState();
}

class ControllableModelViewerState extends State<ControllableModelViewer> {
  late final WebViewController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF16213E))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          _ready = true;
          // Set the animation name if provided (but keep paused)
          if (widget.animationName != null) {
            _controller.runJavaScript(
              'document.getElementById("mv").animationName = "${widget.animationName}";',
            );
          }
        },
      ))
      ..loadFlutterAsset('assets/viewer.html');
  }

  /// Play the current animation.
  Future<void> play() async {
    if (!_ready) return;
    if (widget.animationName != null) {
      await _controller.runJavaScript(
        'playAnimation("${widget.animationName}");',
      );
    }
  }

  /// Pause the animation at the current frame.
  Future<void> pause() async {
    if (!_ready) return;
    await _controller.runJavaScript('pauseAnimation();');
  }

  /// Reset to frame 0 and pause (standing pose).
  Future<void> resetToStart() async {
    if (!_ready) return;
    await _controller.runJavaScript('resetAnimation();');
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
