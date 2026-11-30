import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class FaceService {
  static final FaceService _instance = FaceService._internal();
  factory FaceService() => _instance;
  FaceService._internal();

  Interpreter? _interpreter;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.15,
    ),
  );

  static const int _inputSize = 112; // Ukuran input MobileFaceNet: 112x112
  static const double _ambangBatas = 0.75; // Ambang mirip (cosine similarity)

  // Load model TFLite sekali saja (dipanggil di awal aplikasi)
  Future<void> loadModel() async {
    if (_interpreter != null) return;
    _interpreter = await Interpreter.fromAsset(
      'assets/models/mobilefacenet.tflite',
    );
  }

  // Deteksi wajah dari gambar (bytes file asli: jpg/png hasil download atau jepretan kamera)
  Future<Face?> deteksiWajah(Uint8List rawBytes) async {
    final tempDir = await getTemporaryDirectory();
    final tempFile = File(
      '${tempDir.path}/face_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await tempFile.writeAsBytes(rawBytes);

    try {
      final inputImage = InputImage.fromFilePath(tempFile.path);
      final daftarWajah = await _faceDetector.processImage(inputImage);
      if (daftarWajah.isEmpty) return null;

      // Ambil wajah dengan area terbesar (paling dekat ke kamera)
      daftarWajah.sort(
        (a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(
          a.boundingBox.width * a.boundingBox.height,
        ),
      );
      return daftarWajah.first;
    } finally {
      if (await tempFile.exists()) await tempFile.delete();
    }
  }

  // Crop area wajah dari gambar berdasarkan bounding box hasil deteksi
  img.Image cropWajah(img.Image gambar, Face wajah) {
    final box = wajah.boundingBox;
    final x = box.left.clamp(0, gambar.width - 1).toInt();
    final y = box.top.clamp(0, gambar.height - 1).toInt();
    final w = box.width.clamp(1, gambar.width - x).toInt();
    final h = box.height.clamp(1, gambar.height - y).toInt();

    final crop = img.copyCrop(gambar, x: x, y: y, width: w, height: h);
    return img.copyResize(crop, width: _inputSize, height: _inputSize);
  }

  // Generate embedding (192 angka) dari gambar wajah yang sudah di-crop
  List<double> generateEmbedding(img.Image wajahCrop) {
    if (_interpreter == null) {
      throw Exception('Model belum di-load. Panggil loadModel() dulu.');
    }

    // Normalisasi piksel ke rentang [-1, 1], bentuk input [1, 112, 112, 3]
    final input = List.generate(
      1,
      (_) => List.generate(
        _inputSize,
        (y) => List.generate(_inputSize, (x) {
          final pixel = wajahCrop.getPixel(x, y);
          return [
            (pixel.r / 127.5) - 1.0,
            (pixel.g / 127.5) - 1.0,
            (pixel.b / 127.5) - 1.0,
          ];
        }),
      ),
    );

    // Output MobileFaceNet standar: [1, 192]
    final output = List.generate(1, (_) => List.filled(192, 0.0));
    _interpreter!.run(input, output);
    return List<double>.from(output[0]);
  }

  // Hitung kemiripan 2 embedding (cosine similarity)
  double hitungKemiripan(List<double> a, List<double> b) {
    double dot = 0, normA = 0, normB = 0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    return dot / (sqrt(normA) * sqrt(normB));
  }

  bool apakahMirip(double skor) => skor >= _ambangBatas;

  double get ambangBatas => _ambangBatas;

  void dispose() {
    _faceDetector.close();
    _interpreter?.close();
  }
}