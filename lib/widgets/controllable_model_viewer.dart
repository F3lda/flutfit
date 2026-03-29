import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Wraps model_viewer_plus's ModelViewer with play/pause/reset control
/// via the underlying WebViewController. No WebView reloads needed.
class ControllableModelViewer extends StatefulWidget {
  final String? animationName;

  /// Field of view in degrees (default model-viewer is 30deg).
  /// Use a larger value to zoom out.
  final String? fieldOfView;

  const ControllableModelViewer({
    super.key,
    this.animationName,
    this.fieldOfView,
  });

  @override
  State<ControllableModelViewer> createState() =>
      ControllableModelViewerState();
}

class ControllableModelViewerState extends State<ControllableModelViewer> {
  WebViewController? _webViewController;

  void _onWebViewCreated(WebViewController controller) {
    _webViewController = controller;
  }

  /// Play the current animation once (no loop).
  /// [speed] scales playback rate: 1.0 = normal, 2.0 = double speed, etc.
  Future<void> play({double speed = 1.0}) async {
    final name = widget.animationName;
    if (_webViewController == null || name == null) return;
    await _webViewController!.runJavaScript('''
      (function() {
        var mv = document.querySelector('model-viewer');
        if (mv) {
          mv.animationName = '$name';
          mv.timeScale = $speed;
          mv.currentTime = 0;
          mv.play();
          // Poll to stop at end of animation (prevents looping)
          clearInterval(window._animPoll);
          window._animPoll = setInterval(function() {
            if (mv.duration > 0 && mv.currentTime >= mv.duration - 0.05) {
              mv.currentTime = 0;
              mv.pause();
              clearInterval(window._animPoll);
            }
          }, 50);
        }
      })();
    ''');
  }

  /// Pause the animation at the current frame.
  Future<void> pause() async {
    if (_webViewController == null) return;
    await _webViewController!.runJavaScript('''
      (function() {
        var mv = document.querySelector('model-viewer');
        if (mv) { mv.pause(); }
      })();
    ''');
  }

  /// Reset to frame 0 and pause (standing pose).
  Future<void> resetToStart() async {
    if (_webViewController == null) return;
    await _webViewController!.runJavaScript('''
      (function() {
        clearInterval(window._animPoll);
        var mv = document.querySelector('model-viewer');
        if (mv) { mv.currentTime = 0; mv.pause(); }
      })();
    ''');
  }

  String get _relatedJs {
    final fov = widget.fieldOfView;
    return '''
      (function() {
        var mv = document.querySelector('model-viewer');
        if (!mv) return;
        // Pause animation on load so model stands still by default
        mv.addEventListener('load', function() { this.pause(); });
        ${fov != null ? "mv.setAttribute('field-of-view', '$fov');" : ''}
        ${fov != null ? "mv.setAttribute('min-field-of-view', '$fov');" : ''}
        ${fov != null ? "mv.setAttribute('max-field-of-view', '$fov');" : ''}
      })();
    ''';
  }

  @override
  Widget build(BuildContext context) {
    return ModelViewer(
      src: 'assets/models/humanoid.glb',
      alt: '3D exercise figure',
      animationName: widget.animationName,
      autoPlay: false,
      autoRotate: true,
      cameraControls: true,
      backgroundColor: const Color(0xFF16213E),
      relatedJs: _relatedJs,
      onWebViewCreated: _onWebViewCreated,
    );
  }
}
