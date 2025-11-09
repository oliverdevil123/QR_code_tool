import 'dart:io';
import 'dart:ui'; //
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        textTheme: GoogleFonts.interTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.teal.shade700,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const InfoInputPage(),
    );
  }
}

class InfoInputPage extends StatefulWidget {
  const InfoInputPage({super.key});

  @override
  State<InfoInputPage> createState() => _InfoInputPageState();
}

class _InfoInputPageState extends State<InfoInputPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  File? avatarFile;

  Future pickAvatar() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => avatarFile = File(image.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Hồ sơ cá nhân")),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            GestureDetector(
              onTap: pickAvatar,
              child: CircleAvatar(
                radius: 48,
                backgroundImage: avatarFile != null
                    ? FileImage(avatarFile!)
                    : null,
                child: avatarFile == null
                    ? Icon(
                        Icons.add_a_photo,
                        size: 32,
                        color: Colors.grey.shade700,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: "Họ và tên"),
            ),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: "Số điện thoại"),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: "Email"),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  final vcard =
                      """
BEGIN:VCARD
VERSION:3.0
FN:${nameController.text}
TEL:${phoneController.text}
EMAIL:${emailController.text}
END:VCARD
""";

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          QRDisplayPage(vcard: vcard, avatar: avatarFile),
                    ),
                  );
                },
                child: const Text("Tạo mã QR", style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QRDisplayPage extends StatelessWidget {
  final String vcard;
  final File? avatar;
  QRDisplayPage({super.key, required this.vcard, this.avatar});

  final GlobalKey qrKey = GlobalKey();

  Future saveQR() async {
    if (qrKey.currentContext == null) return;

    try {
      final boundary =
          qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

      if (boundary.debugNeedsPaint) {
        // Widget chưa được paint xong, đợi frame tiếp theo
        await Future.delayed(const Duration(milliseconds: 20));
        return saveQR(); // gọi lại sau
      }

      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      await ImageGallerySaverPlus.saveImage(pngBytes, name: "my_qr_code");
    } catch (e) {
      print("Lỗi khi lưu QR: $e");
    }
  }

  Future shareQR() async {
    if (qrKey.currentContext == null) return;

    try {
      final boundary =
          qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = (await image.toByteData(
        format: ImageByteFormat.png,
      ))!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File("${dir.path}/qr.png")..writeAsBytesSync(bytes);
      await Share.shareXFiles([XFile(file.path)]);
    } catch (e) {
      print("Lỗi khi chia sẻ QR: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Mã QR cá nhân")),
      body: Center(
        child: Column(
          children: [
            const SizedBox(height: 24),
            if (avatar != null)
              CircleAvatar(radius: 48, backgroundImage: FileImage(avatar!)),
            const SizedBox(height: 24),
            RepaintBoundary(
              key: qrKey,
              child: QrImageView(data: vcard, size: 240),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: saveQR,
              icon: const Icon(Icons.download),
              label: const Text("Lưu về máy"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
              ),
            ),
            ElevatedButton.icon(
              onPressed: shareQR,
              icon: const Icon(Icons.share),
              label: const Text("Chia sẻ"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
