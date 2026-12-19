import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../theme/fitgo_theme.dart';
import 'demo_video_player_stub.dart';
import 'wireframe_primitives.dart';

Widget buildExerciseDemoVideoPane({
  required String exerciseCode,
  required String exerciseName,
  required String prescription,
  required String guideSummary,
  String? videoUrl,
  bool isWireframe = false,
}) {
  if (videoUrl == null || videoUrl.trim().isEmpty) {
    return AnimatedExerciseGuidePane(
      exerciseCode: exerciseCode,
      exerciseName: exerciseName,
      prescription: prescription,
      guideSummary: guideSummary,
      isWireframe: isWireframe,
    );
  }

  return _WebHtmlVideoGuide(
    exerciseCode: exerciseCode,
    exerciseName: exerciseName,
    prescription: prescription,
    guideSummary: guideSummary,
    videoUrl: videoUrl.trim(),
    isWireframe: isWireframe,
  );
}

class _WebHtmlVideoGuide extends StatefulWidget {
  const _WebHtmlVideoGuide({
    required this.exerciseCode,
    required this.exerciseName,
    required this.prescription,
    required this.guideSummary,
    required this.videoUrl,
    required this.isWireframe,
  });

  final String exerciseCode;
  final String exerciseName;
  final String prescription;
  final String guideSummary;
  final String videoUrl;
  final bool isWireframe;

  @override
  State<_WebHtmlVideoGuide> createState() => _WebHtmlVideoGuideState();
}

class _WebHtmlVideoGuideState extends State<_WebHtmlVideoGuide> {
  static int _nextViewCounter = 0;
  late String _viewType;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _registerVideoElement(widget.videoUrl);
  }

  @override
  void didUpdateWidget(covariant _WebHtmlVideoGuide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _failed = false;
      _registerVideoElement(widget.videoUrl);
    }
  }

  void _registerVideoElement(String url) {
    _nextViewCounter++;
    _viewType = 'fitgo-demo-video-$_nextViewCounter';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final video = web.document.createElement('video') as web.HTMLVideoElement;
      video.src = url;
      video.autoplay = true;
      video.muted = true;
      video.loop = true;
      video.playsInline = true;
      video.controls = false;
      video.style.width = '100%';
      video.style.height = '100%';
      video.style.objectFit = 'cover';
      video.style.display = 'block';
      video.style.backgroundColor = '#020617';
      video.style.pointerEvents = 'none';
      if (widget.isWireframe) {
        video.style.filter = 'grayscale(100%) contrast(85%)';
      }
      video.addEventListener(
        'error',
        ((web.Event _) {
          if (mounted && !_failed) {
            setState(() => _failed = true);
          }
        }).toJS,
      );
      try {
        video.play();
      } catch (_) {}
      return video;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return AnimatedExerciseGuidePane(
        exerciseCode: widget.exerciseCode,
        exerciseName: widget.exerciseName,
        prescription: widget.prescription,
        guideSummary: widget.guideSummary,
        isWireframe: widget.isWireframe,
      );
    }

    final isWf = widget.isWireframe;
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: const Color(0xFF020617),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColorFiltered(
              colorFilter: isWf
                  ? const ColorFilter.matrix(<double>[
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0, 0, 0, 1, 0,
                    ])
                  : const ColorFilter.mode(
                      Colors.transparent,
                      BlendMode.dst,
                    ),
              child: HtmlElementView(
                key: ValueKey(_viewType),
                viewType: _viewType,
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isWf
                    ? Colors.white.withValues(alpha: 0.92)
                    : const Color(0xCC0F172A),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isWf
                      ? WireframeColors.dashedBorder
                      : FitGoColors.emeraldFit.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.videocam_outlined,
                    size: 13,
                    color:
                        isWf ? WireframeColors.ink : FitGoColors.emeraldFit,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Video mẫu · ${widget.prescription}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isWf ? WireframeColors.ink : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
