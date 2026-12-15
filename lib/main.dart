import 'dart:async';
import 'dart:typed_data';
import 'dart:html' as html;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;

void main() => runApp(const GreaterHeightsApp());

const ink = Color(0xFF1B0808);
const wine = Color(0xFF390806);
const carolRed = Color(0xFFF20C08);
const candleGold = Color(0xFFE7B937);
const cream = Color(0xFFFFE6A0);

class GreaterHeightsApp extends StatelessWidget {
  const GreaterHeightsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'A Christmas Carol — 9941 Church',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: carolRed,
        brightness: Brightness.dark,
      ),
      fontFamily: 'Georgia',
      useMaterial3: true,
    ),
    home: const InvitationFlow(),
  );
}

class InvitationFlow extends StatefulWidget {
  const InvitationFlow({super.key});

  @override
  State<InvitationFlow> createState() => _InvitationFlowState();
}

class _InvitationFlowState extends State<InvitationFlow> {
  int page = 0;
  Uint8List? photo;
  String? photoName;
  String? photoUrl;
  int photoWidth = 1;
  int photoHeight = 1;
  double cropZoom = 1;
  Offset cropOffset = Offset.zero;

  @override
  void dispose() {
    if (photoUrl != null) html.Url.revokeObjectUrl(photoUrl!);
    super.dispose();
  }

  Future<void> choosePhoto() async {
    final picker = html.FileUploadInputElement()
      ..accept = 'image/*'
      ..multiple = false;
    final selection = Completer<void>();
    picker.onChange.listen((_) {
      if (!selection.isCompleted) selection.complete();
    });
    html.document.body?.append(picker);
    picker.click();
    await selection.future;
    final file = picker.files?.firstOrNull;
    picker.remove();
    if (file == null) return;
    try {
      final sourceUrl = html.Url.createObjectUrl(file);
      final element = html.ImageElement(src: sourceUrl);
      await element.onLoad.first;
      final sourceWidth = element.naturalWidth;
      final sourceHeight = element.naturalHeight;
      if (sourceWidth == 0 || sourceHeight == 0) {
        html.Url.revokeObjectUrl(sourceUrl);
        _message('Could not read this image. Please choose another photo.');
        return;
      }
      final scale =
          1600 / (sourceWidth > sourceHeight ? sourceWidth : sourceHeight);
      final width = (sourceWidth * (scale < 1 ? scale : 1)).round();
      final height = (sourceHeight * (scale < 1 ? scale : 1)).round();
      final canvas = html.CanvasElement(width: width, height: height);
      canvas.context2D.drawImageScaled(element, 0, 0, width, height);
      final jpegUrl = canvas.toDataUrl('image/jpeg', .82);
      final encoded = Uri.parse(jpegUrl).data;
      if (encoded == null) throw StateError('Image compression failed');
      final compressed = Uint8List.fromList(encoded.contentAsBytes());
      html.Url.revokeObjectUrl(sourceUrl);
      if (!mounted) return;
      if (photoUrl != null) html.Url.revokeObjectUrl(photoUrl!);
      final compressedBlob = html.Blob([compressed], 'image/jpeg');
      setState(() {
        photo = compressed;
        photoUrl = html.Url.createObjectUrlFromBlob(compressedBlob);
        photoName = file.name;
        photoWidth = width;
        photoHeight = height;
        cropZoom = 1;
        cropOffset = Offset.zero;
      });
    } catch (_) {
      _message('Could not load that image. Please try another photo.');
    }
  }

  Future<void> downloadCard() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (photo != null) {
      final uploadedCodec = await ui.instantiateImageCodec(photo!);
      final uploaded = await uploadedCodec.getNextFrame();
      const center = Offset(750, 675);
      const diameter = 550.0;
      final sourceW = uploaded.image.width.toDouble();
      final sourceH = uploaded.image.height.toDouble();
      // Inscribe the complete image rectangle in the circle before zooming.
      final fitScale =
          diameter /
          math.sqrt(sourceW * sourceW + sourceH * sourceH) *
          cropZoom;
      final drawW = sourceW * fitScale;
      final drawH = sourceH * fitScale;
      canvas.save();
      canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: center, radius: diameter / 2)),
      );
      canvas.drawImageRect(
        uploaded.image,
        Rect.fromLTWH(0, 0, sourceW, sourceH),
        Rect.fromCenter(
          center: center + cropOffset * (diameter / 220),
          width: drawW,
          height: drawH,
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
      canvas.restore();
      uploaded.image.dispose();
    }
    final templateData = await rootBundle.load(
      'assets/images/LAGOS CAROL WIILL BE ATTENDING@2x.png',
    );
    final templateCodec = await ui.instantiateImageCodec(
      templateData.buffer.asUint8List(),
    );
    final templateFrame = await templateCodec.getNextFrame();
    canvas.drawImageRect(
      templateFrame.image,
      Rect.fromLTWH(
        0,
        0,
        templateFrame.image.width.toDouble(),
        templateFrame.image.height.toDouble(),
      ),
      const Rect.fromLTWH(0, 0, 1200, 1500),
      Paint(),
    );
    templateFrame.image.dispose();
    final output = await recorder.endRecording().toImage(1200, 1500);
    final bytes = await output.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return;
    final blob = html.Blob([bytes.buffer.asUint8List()], 'image/png');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..download = 'king-in-you-carol-card.png'
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: page == 0
            ? _landing()
            : page == 1
            ? _form()
            : _download(),
      ),
    ),
  );

  Widget _landing() => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth > 760;
      return SingleChildScrollView(
        key: const ValueKey('landing'),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                wide ? 28 : 16,
                16,
                wide ? 28 : 16,
                38,
              ),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: candleGold.withValues(alpha: .55),
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/LAGOS CAROL DESIGN nn@2x.png',
                      fit: BoxFit.fitWidth,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: wide ? 420 : double.infinity,
                    height: 64,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: carolRed,
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: candleGold, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      onPressed: () => setState(() => page = 1),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'CREATE YOUR CAROL CARD',
                            style: TextStyle(
                              fontSize: 14,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 14),
                          Icon(Icons.arrow_forward),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  _eventCopy(wide),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _eventCopy(bool wide) {
    const paragraphs = [
      'Gather with us for a wonderful day of carols, worship and the wonder of Christmas.',
      'Celebrate the good news of Jesus through joyful songs, a timeless Christmas story and a warm community welcome.',
      'Bring your family and friends, share in the music, and make room for the hope and peace of the season.',
    ];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(wide ? 32 : 20),
      decoration: BoxDecoration(
        color: wine,
        border: Border.all(color: candleGold.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: carolRed.withValues(alpha: .15), blurRadius: 28),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'A CHRISTMAS CAROL SERVICE',
            style: TextStyle(
              color: candleGold,
              letterSpacing: 2,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 22),
          ...paragraphs.map(
            (paragraph) => Padding(
              padding: const EdgeInsets.only(bottom: 17),
              child: Text(
                paragraph,
                style: TextStyle(
                  fontFamily: 'Arial',
                  color: Colors.white.withValues(alpha: .9),
                  fontSize: wide ? 16 : 14,
                  height: 1.65,
                  fontWeight: paragraph.startsWith('WE ARE')
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form() => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth > 760;
      return SingleChildScrollView(
        key: const ValueKey('form'),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 46 : 24,
                vertical: 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => page = 0),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to the invitation'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Row(
                    children: [
                      Icon(
                        Icons.confirmation_number_outlined,
                        color: candleGold,
                        size: 18,
                      ),
                      SizedBox(width: 12),
                      Text(
                        'YOUR PLACE IN THE STORY',
                        style: TextStyle(
                          color: candleGold,
                          fontSize: 12,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 17),
                  Text(
                    'Be part of it.',
                    style: TextStyle(
                      fontSize: wide ? 48 : 38,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Add a photo to create your personal Christmas Carol “I will be attending” card. Adjust the crop so it fits the circular frame.',
                    style: TextStyle(
                      fontFamily: 'Arial',
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Your photo',
                    style: TextStyle(
                      fontFamily: 'Arial',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: choosePhoto,
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      height: MediaQuery.of(context).size.height * 0.35,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: candleGold.withValues(alpha: .65),
                        ),
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.white.withValues(alpha: .025),
                      ),
                      child: photo == null
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: candleGold,
                                  size: 32,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Choose a photo',
                                  style: TextStyle(
                                    fontFamily: 'Arial',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'A clear portrait works best',
                                  style: TextStyle(
                                    fontFamily: 'Arial',
                                    color: Colors.white60,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Center(child: _cropCircle(260)),
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: ink.withValues(alpha: .8),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        child: Text(
                                          photoName ?? 'Preview',
                                          style: const TextStyle(
                                            fontFamily: 'Arial',
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  if (photo != null) ...[
                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        'Drag to reposition · Zoom to adjust',
                        style: TextStyle(
                          color: Colors.white70,
                          fontFamily: 'Arial',
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Slider(
                      value: cropZoom,
                      min: 1,
                      max: 3,
                      activeColor: carolRed,
                      thumbColor: candleGold,
                      onChanged: (value) => setState(() => cropZoom = value),
                    ),
                  ],
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 62,
                    child: FilledButton(
                      onPressed: () {
                        if (photo == null) {
                          _message('Please choose a photo first.');
                          return;
                        }
                        setState(() => page = 2);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: carolRed,
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: candleGold, width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Preview my card',
                            style: TextStyle(
                              fontFamily: 'Arial',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(Icons.arrow_forward),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Center(
                    child: Text(
                      'Select a photo from your device. It appears in the card preview before download.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Arial',
                        color: Colors.white54,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _download() => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth > 760;
      return SingleChildScrollView(
        key: const ValueKey('download'),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 42 : 16,
                vertical: 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => page = 1),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Choose another photo'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Your card is ready.',
                    style: TextStyle(fontSize: 36),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your photo is in the open frame. Save and share your card.',
                    style: TextStyle(
                      fontFamily: 'Arial',
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: AspectRatio(
                        aspectRatio: 4 / 5,
                        child: _CardArtwork(
                          photoUrl: photoUrl,
                          cropZoom: cropZoom,
                          cropOffset: cropOffset,
                          photoWidth: photoWidth,
                          photoHeight: photoHeight,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: FilledButton.icon(
                      onPressed: downloadCard,
                      icon: const Icon(Icons.download),
                      label: const Text('Download my card'),
                      style: FilledButton.styleFrom(
                        backgroundColor: carolRed,
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: candleGold, width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => page = 0),
                      child: const Text(
                        'Back to the invitation',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text), backgroundColor: const Color(0xFF352017)),
  );

  Widget _cropCircle(double diameter) => GestureDetector(
    onPanUpdate: (details) => setState(() {
      cropOffset = Offset(
        (cropOffset.dx + details.delta.dx).clamp(
          -diameter * .65,
          diameter * .65,
        ),
        (cropOffset.dy + details.delta.dy).clamp(
          -diameter * .65,
          diameter * .65,
        ),
      );
    }),
    child: ClipOval(
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            if (photoUrl != null)
              Positioned(
                left:
                    diameter / 2 -
                    photoWidth *
                        (diameter /
                            math.sqrt(
                              photoWidth * photoWidth +
                                  photoHeight * photoHeight,
                            )) *
                        cropZoom /
                        2 +
                    cropOffset.dx,
                top:
                    diameter / 2 -
                    photoHeight *
                        (diameter /
                            math.sqrt(
                              photoWidth * photoWidth +
                                  photoHeight * photoHeight,
                            )) *
                        cropZoom /
                        2 +
                    cropOffset.dy,
                width:
                    photoWidth *
                    (diameter /
                        math.sqrt(
                          photoWidth * photoWidth + photoHeight * photoHeight,
                        )) *
                    cropZoom,
                height:
                    photoHeight *
                    (diameter /
                        math.sqrt(
                          photoWidth * photoWidth + photoHeight * photoHeight,
                        )) *
                    cropZoom,
                child: Image.network(
                  photoUrl!,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                ),
              ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(
                    BorderSide(color: candleGold, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CardArtwork extends StatelessWidget {
  const _CardArtwork({
    required this.photoUrl,
    required this.cropZoom,
    required this.cropOffset,
    required this.photoWidth,
    required this.photoHeight,
  });
  final String? photoUrl;
  final double cropZoom;
  final Offset cropOffset;
  final int photoWidth;
  final int photoHeight;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(5),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final sx = constraints.maxWidth / 1200;
              final sy = constraints.maxHeight / 1500;
              const templateDiameter = 550.0;
              final diameter = templateDiameter * sx;
              final offset = cropOffset * (templateDiameter / 220) * sx;
              final fitScale =
                  diameter /
                  math.sqrt(
                    photoWidth * photoWidth + photoHeight * photoHeight,
                  ) *
                  cropZoom;
              final imageW = photoWidth * fitScale;
              final imageH = photoHeight * fitScale;
              return Stack(
                children: [
                  if (photoUrl != null)
                    Positioned(
                      left: 750 * sx - diameter / 2,
                      top: 675 * sy - diameter / 2,
                      width: diameter,
                      height: diameter,
                      child: ClipOval(
                        child: Stack(
                          clipBehavior: Clip.hardEdge,
                          children: [
                            Positioned(
                              left: diameter / 2 - imageW / 2 + offset.dx,
                              top: diameter / 2 - imageH / 2 + offset.dy,
                              width: imageW,
                              height: imageH,
                              child: Image.network(
                                photoUrl!,
                                fit: BoxFit.fill,
                                gaplessPlayback: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/LAGOS CAROL WIILL BE ATTENDING@2x.png',
                      fit: BoxFit.fill,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
