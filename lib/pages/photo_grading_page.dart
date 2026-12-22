import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../app/gemini_grading_service.dart';
import '../app/providers.dart';
import '../app/theme.dart';
import '../domain/grade_marks.dart';
import '../domain/page_rectify.dart';
import '../domain/training_record.dart';
import '../l10n/copy.dart';
import '../ui/kit.dart';
import '../ui/membership.dart';

const _correctInk = Color(0xFF2C6B48);
const _wrongInk = Color(0xFFA56A64);

/// Camera, page crop, Gemini grading, then file mistakes for this child.
class PhotoGradingPage extends ConsumerStatefulWidget {
  const PhotoGradingPage({super.key, required this.learnerId, this.grader});

  final String learnerId;
  final GeminiGradingService? grader;

  @override
  ConsumerState<PhotoGradingPage> createState() => _PhotoGradingPageState();
}

class _PhotoGradingPageState extends ConsumerState<PhotoGradingPage> {
  final _picker = ImagePicker();
  var _openedCamera = false;
  Uint8List? _photo;
  Size? _photoSize;
  List<GradedLine> _lines = const [];
  Uint8List? _gradedJpeg;
  var _busy = false;
  var _saved = false;
  int _elapsedMs = 0;

  /// Document corners as fractions of the photo, TL TR BR BL.
  final _corners = <Offset>[
    const Offset(0.08, 0.08),
    const Offset(0.92, 0.08),
    const Offset(0.92, 0.92),
    const Offset(0.08, 0.92),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _openedCamera) return;
      if (!membershipOpen(context)) {
        await promptMembershipUpgrade(
          context,
          Copy.of(context).photoGradeNeedsMembership,
        );
        if (mounted && context.canPop()) context.pop();
        return;
      }
      _openedCamera = true;
      await _take();
    });
  }

  Future<void> _take() async {
    try {
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 2000,
      );
      if (shot == null || !mounted) return;
      final raw = await shot.readAsBytes();
      final bytes = await compute(uprightHomeworkPhoto, raw);
      final size = await _imageSize(bytes);
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoSize = size;
        _lines = const [];
        _gradedJpeg = null;
        _saved = false;
        _corners
          ..clear()
          ..addAll(const [
            Offset(0.08, 0.08),
            Offset(0.92, 0.08),
            Offset(0.92, 0.92),
            Offset(0.08, 0.92),
          ]);
      });
    } on PlatformException catch (error) {
      final denied =
          error.code.contains('denied') ||
          error.code.contains('access') ||
          error.code == 'camera_access_denied';
      if (!mounted) return;
      final t = Copy.of(context);
      await _tell(context, denied ? t.cameraOff : t.cameraFailed);
    }
  }

  Future<void> _grade() async {
    final photo = _photo;
    final size = _photoSize;
    if (photo == null || size == null || _busy) return;
    final agreed = await _agreeToSend();
    if (!agreed || !mounted) return;
    setState(() => _busy = true);
    final watch = Stopwatch()..start();
    try {
      final jpeg = await compute(
        warpHomeworkPage,
        PageWarp(photo, [
          for (final corner in _corners) ...[
            corner.dx * size.width,
            corner.dy * size.height,
          ],
        ]),
      );
      final lines = await (widget.grader ?? GeminiGradingService()).grade(jpeg);
      if (kDebugMode) {
        debugPrint(
          'Photo grade lines=${lines.length} boxed=${lines.where((line) => line.box != null).length}',
        );
        for (final line in lines) {
          debugPrint(
            'Photo grade ${line.originalQuestion} ok=${line.isCorrect} box=${line.box?.left},${line.box?.top},${line.box?.right},${line.box?.bottom} answer=${line.answerBox?.left},${line.answerBox?.top},${line.answerBox?.right},${line.answerBox?.bottom}',
          );
        }
      }
      final marked = lines.isEmpty
          ? jpeg
          : await compute(markGradedPage, MarkedPage(jpeg, lines));
      watch.stop();
      try {
        await _collectMistakes(lines, watch.elapsedMilliseconds);
      } catch (error, stack) {
        debugPrint('Photo mistakes were not filed: $error\n$stack');
      }
      if (!mounted) return;
      setState(() {
        _gradedJpeg = marked;
        _lines = lines;
        _elapsedMs = watch.elapsedMilliseconds;
        _busy = false;
      });
      if (lines.isEmpty) {
        await _tell(context, Copy.of(context).noProblemsOnPhoto);
      }
    } on GeminiGradeException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      await _tell(context, _shownGradeMessage(context, error.message));
    } catch (error, stack) {
      debugPrint('Photo grading failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _busy = false);
      await _tell(context, Copy.of(context).photoGradeFailed);
    }
  }

  Future<bool> _agreeToSend() async {
    final app = ref.read(appProvider);
    if (app.settings.photoCheckAgreed) return true;
    final t = Copy.of(context);
    final cupertino =
        Theme.of(context).platform == TargetPlatform.iOS ||
        Theme.of(context).platform == TargetPlatform.macOS;
    final yes = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: Text(t.photoCheckConsentTitle),
        content: Text(
          t.photoCheckConsentBody,
          style: const TextStyle(height: 1.45),
        ),
        actions: [
          if (cupertino) ...[
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(context, true),
              child: Text(t.sendToGoogle),
            ),
          ] else ...[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(t.sendToGoogle),
            ),
          ],
        ],
      ),
    );
    final agreed = yes ?? false;
    if (agreed) {
      await app.updateSettings(app.settings.copyWith(photoCheckAgreed: true));
    }
    return agreed;
  }

  Future<void> _collectMistakes(List<GradedLine> lines, int elapsedMs) async {
    final usable = lines.where((line) => line.isCorrect != null).toList();
    if (usable.isEmpty || _saved) return;
    final app = ref.read(appProvider);
    if (app.activeLearnerId != widget.learnerId) {
      await app.enterChild(widget.learnerId);
    }
    await app.keepTraining(
      learnerId: widget.learnerId,
      type: 'photo',
      durationMs: elapsedMs,
      collectErrors: true,
      questions: [
        for (final line in usable)
          TrainingQuestion(
            question: line.originalQuestion,
            userAnswer: line.studentAnswer,
            rightAnswer: line.correctAnswer,
            isCorrect: line.isCorrect!,
          ),
      ],
    );
    _saved = true;
  }

  Future<void> _finish() async {
    if (_busy) return;
    try {
      await _collectMistakes(_lines, _elapsedMs);
    } catch (error, stack) {
      debugPrint('Photo mistakes were not filed: $error\n$stack');
    }
    if (!mounted) return;
    context.go('/child');
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final photo = _gradedJpeg ?? _photo;
    return PageFrame(
      title: t.photoGradeTitle,
      scroll: false,
      leading: IconButton(
        tooltip: t.back,
        onPressed: _busy ? null : _finish,
        icon: const Icon(Icons.arrow_back),
      ),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: photo == null
            ? AppButton(label: t.takePhoto, onPressed: _busy ? null : _take)
            : Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: _lines.isEmpty
                          ? t.gradeThisPage
                          : t.continuePhotoGrade,
                      secondary: _lines.isNotEmpty,
                      busy: _busy,
                      onPressed: _busy
                          ? null
                          : (_lines.isEmpty ? _grade : _take),
                    ),
                  ),
                  if (_lines.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        label: t.confirmPhotoGrade,
                        onPressed: _busy ? null : _finish,
                      ),
                    ),
                  ],
                ],
              ),
      ),
      body: photo == null
          ? const _EmptyGrade()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _lines.isEmpty
                      ? _CornerEditor(
                          bytes: photo,
                          imageSize: _photoSize ?? const Size(1, 1),
                          corners: _corners,
                          onMoved: (index, next) =>
                              setState(() => _corners[index] = next),
                        )
                      : _ResultView(bytes: photo, lines: _lines),
                ),
                if (_busy)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      children: [
                        const LinearProgressIndicator(),
                        const SizedBox(height: 8),
                        Text(t.gradingPage),
                      ],
                    ),
                  )
                else if (_lines.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      t.dragCorners,
                      style: const TextStyle(height: 1.4),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _EmptyGrade extends StatelessWidget {
  const _EmptyGrade();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_camera_outlined, size: 64, color: colors.accent),
          const SizedBox(height: 12),
          Text(
            Copy.of(context).takeHomeworkPhoto,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _CornerEditor extends StatelessWidget {
  const _CornerEditor({
    required this.bytes,
    required this.imageSize,
    required this.corners,
    required this.onMoved,
  });

  final Uint8List bytes;
  final Size imageSize;
  final List<Offset> corners;
  final void Function(int index, Offset next) onMoved;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final frame = _fitted(constraints.biggest, imageSize);
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(bytes, fit: BoxFit.contain),
            CustomPaint(
              painter: _CornerPainter(
                corners: corners,
                frame: frame,
                color: colors.accent,
              ),
            ),
            for (var i = 0; i < corners.length; i++)
              Positioned(
                left: frame.left + corners[i].dx * frame.width - 14,
                top: frame.top + corners[i].dy * frame.height - 14,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    final next = Offset(
                      ((corners[i].dx * frame.width + details.delta.dx) /
                              frame.width)
                          .clamp(0.0, 1.0),
                      ((corners[i].dy * frame.height + details.delta.dy) /
                              frame.height)
                          .clamp(0.0, 1.0),
                    );
                    onMoved(i, next);
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.accent, width: 3),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter({
    required this.corners,
    required this.frame,
    required this.color,
  });

  final List<Offset> corners;
  final Rect frame;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final corner in corners)
        Offset(
          frame.left + corner.dx * frame.width,
          frame.top + corner.dy * frame.height,
        ),
    ];
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(Path()..addPolygon(points, true), paint);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) => true;
}

Rect _fitted(Size canvas, Size image) {
  final scaleX = canvas.width / image.width;
  final scaleY = canvas.height / image.height;
  final scale = scaleX < scaleY ? scaleX : scaleY;
  final width = image.width * scale;
  final height = image.height * scale;
  return Rect.fromLTWH(
    (canvas.width - width) / 2,
    (canvas.height - height) / 2,
    width,
    height,
  );
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.bytes, required this.lines});

  final Uint8List bytes;
  final List<GradedLine> lines;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpace.rMd),
            child: Image.memory(bytes, fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppSpace.rLg),
              border: Border.all(color: colors.border),
              boxShadow: colors.cardShadow,
            ),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              itemCount: lines.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: colors.border),
              itemBuilder: (context, index) {
                final line = lines[index];
                final words = Copy.of(context);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: MathText(
                              text: photoGradeCaption(line),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ),
                      ),
                      Icon(
                        line.isCorrect == null
                            ? Icons.help_outline
                            : line.isCorrect!
                            ? Icons.check_rounded
                            : Icons.close_rounded,
                        color: line.isCorrect == null
                            ? colors.textMuted
                            : line.isCorrect!
                            ? _correctInk
                            : _wrongInk,
                      ),
                      if (line.isCorrect == false) ...[
                        const SizedBox(width: 8),
                        MathText(
                          text: words.lineRight(
                            line.correctAnswer.isEmpty
                                ? '—'
                                : restorePhotoMathText(line.correctAnswer),
                          ),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ] else if (line.isCorrect == null) ...[
                        const SizedBox(width: 8),
                        Text(
                          words.couldNotReadLine,
                          style: TextStyle(color: colors.textMuted),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

Future<Size> _imageSize(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final size = Size(
    frame.image.width.toDouble(),
    frame.image.height.toDouble(),
  );
  frame.image.dispose();
  return size;
}

String _shownGradeMessage(BuildContext context, String message) {
  final t = Copy.of(context);
  return switch (message) {
    photoGradeNetworkMessage => t.photoNeedsNetwork,
    'Photo grading is not set up on this device.' => t.photoNotSetUp,
    'The grading result could not be read. Try the photo again.' =>
      t.photoGradeUnreadable,
    'Photo grading could not finish. Try again.' => t.photoGradeFailed,
    _ => message,
  };
}

Future<void> _tell(BuildContext context, String message) {
  final cupertino =
      Theme.of(context).platform == TargetPlatform.iOS ||
      Theme.of(context).platform == TargetPlatform.macOS;
  return showAdaptiveDialog<void>(
    context: context,
    builder: (context) => AlertDialog.adaptive(
      content: Text(message, style: const TextStyle(height: 1.45)),
      actions: [
        if (cupertino)
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: Text(Copy.of(context).ok),
          )
        else
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(Copy.of(context).ok),
          ),
      ],
    ),
  );
}
