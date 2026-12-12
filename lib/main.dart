import 'dart:async';
import 'dart:typed_data';
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;

void main() => runApp(const GreaterHeightsApp());

const ink = Color(0xFF080B22);
const gold = Color(0xFFE9B92F);
const scarlet = Color(0xFFED1011);
const electricBlue = Color(0xFF0725DB);
const cyan = Color(0xFF04C6ED);

class GreaterHeightsApp extends StatelessWidget {
  const GreaterHeightsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Greater Things — 9941 Church',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: electricBlue,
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

  @override
  void dispose() {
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
      });
    } catch (_) {
      _message('Could not load that image. Please try another photo.');
    }
  }

  Future<void> downloadCard() async {
    final data = await rootBundle.load('assets/images/greater-heights.png');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final image = frame.image;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      const Rect.fromLTWH(0, 0, 1200, 1500),
      Paint(),
    );
    image.dispose();
    if (photo != null) {
      final uploadedCodec = await ui.instantiateImageCodec(photo!);
      final uploaded = await uploadedCodec.getNextFrame();
      final srcW = uploaded.image.width.toDouble();
      final srcH = uploaded.image.height.toDouble();
      // The template's visible photo opening is inset in the blue frame.
      // Keep the photo within that opening (not across the top of the artwork).
      const opening = Rect.fromLTWH(537, 90, 523, 778);
      final scale = (opening.width / srcW > opening.height / srcH)
          ? opening.width / srcW
          : opening.height / srcH;
      final cropW = opening.width / scale;
      final cropH = opening.height / scale;
      canvas.drawImageRect(
        uploaded.image,
        Rect.fromLTWH((srcW - cropW) / 2, (srcH - cropH) / 2, cropW, cropH),
        opening,
        Paint()..filterQuality = FilterQuality.high,
      );
      uploaded.image.dispose();
    }
    final output = await recorder.endRecording().toImage(1200, 1500);
    final bytes = await output.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return;
    final blob = html.Blob([bytes.buffer.asUint8List()], 'image/png');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..download = 'greater-things-attending-card.png'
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
                      border: Border.all(color: cyan.withValues(alpha: .55)),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/9941-CHURCH-GREATER-THING-IG.jpg',
                      fit: BoxFit.fitWidth,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: wide ? 420 : double.infinity,
                    height: 64,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: electricBlue,
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: cyan, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      onPressed: () => setState(() => page = 1),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'CREATE YOUR ATTENDING CARD',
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
      'Some ENCOUNTERS are not ACCIDENTAL; they are DIVINELY ORCHESTRATED and STRATEGICALLY ARRANGED by God to USHER us into NEW DIMENSIONS of HIS POWER, PURPOSE and GLORY!',
      'We are prophetically stepping into HIGHER DIMENSIONS OF EXPLOITS OF GREATER THINGS! 🔥',
      "Get ready for a powerful APOSTOLIC VISITATION this Sunday by 9AM as God's servant, the Spiritual Father over this commission, Apostle Sunday Popoola launches us through God's Word and prophetic utterances into this Greater Dimensions Encounter.",
      'This is more than another Sunday service; it is a divinely orchestrated moment for supernatural encounters, impartation and new beginnings!',
      '📍9941CHURCH\nTHE EVENTS CENTER LTD,\nBESIDE NEW AFRIKA SHRINE\nAGIDINGBI',
      "Don't come alone.\nInvite your friends and family",
      "Someone's next chapter could begin with this encounter!",
      'WE ARE IN THE DAYS OF GOD\'S POWER! 🔥',
      '#9941Church #GreaterDimensions',
    ];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(wide ? 32 : 20),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1744),
        border: Border.all(color: cyan.withValues(alpha: .45)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: electricBlue.withValues(alpha: .18), blurRadius: 28),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'A GREATER DIMENSIONS ENCOUNTER',
            style: TextStyle(
              color: cyan,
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
                  color: paragraph.startsWith('#')
                      ? cyan
                      : Colors.white.withValues(alpha: .9),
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
                        color: gold,
                        size: 18,
                      ),
                      SizedBox(width: 12),
                      Text(
                        'YOUR PLACE IN THE STORY',
                        style: TextStyle(
                          color: gold,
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
                    'Choose your photo to make a personal “I will be attending” card.',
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
                      height: 155,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: cyan.withValues(alpha: .65)),
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.white.withValues(alpha: .025),
                      ),
                      child: photo == null
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: gold,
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
                                  Image.network(
                                    photoUrl!,
                                    fit: BoxFit.contain,
                                    gaplessPlayback: true,
                                    errorBuilder: (context, error, stack) =>
                                        const Center(
                                          child: Text(
                                            'Could not display photo',
                                          ),
                                        ),
                                  ),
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
                        backgroundColor: electricBlue,
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: cyan, width: 1.4),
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
                        child: _CardArtwork(photo: photo),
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
                        backgroundColor: electricBlue,
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: cyan, width: 1.4),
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
}

class _CardArtwork extends StatelessWidget {
  const _CardArtwork({required this.photo});
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(5),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/images/greater-heights.png', fit: BoxFit.cover),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 1,
          child: Container(color: gold.withValues(alpha: .9)),
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final sx = constraints.maxWidth / 1200;
              final sy = constraints.maxHeight / 1500;
              return Stack(
                children: [
                  Positioned(
                    left: 537 * sx,
                    top: 90 * sy,
                    width: 523 * sx,
                    height: 778 * sy,
                    child: photo == null
                        ? const ColoredBox(color: Color(0xFFE2F5FC))
                        : Image.memory(
                            photo!,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            errorBuilder: (context, error, stack) =>
                                const ColoredBox(color: Color(0xFFE2F5FC)),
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
