import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';

class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _sedangMemuat = true;
  bool _sedangMengambil = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  Future<void> _inisialisasiKamera() async {
    try {
      final daftarKamera = await availableCameras();
      if (daftarKamera.isEmpty) {
        if (!mounted) return;
        setState(() {
          _pesanError = 'Tidak ada kamera yang tersedia pada perangkat.';
          _sedangMemuat = false;
        });
        return;
      }

      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _sedangMemuat = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanError =
            'Izin kamera ditolak atau kamera gagal dibuka (${e.code}).';
        _sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Terjadi kesalahan saat memuat kamera.';
        _sedangMemuat = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_sedangMengambil) return;

    setState(() => _sedangMengambil = true);
    try {
      final XFile hasil = await controller.takePicture();
      if (!mounted) return;

      context
          .read<DokumentasiProvider>()
          .tambahFoto(FotoDokumentasi.dariPath(hasil.path));

      Navigator.of(context).pop(true);
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: ${e.description}')),
      );
    } finally {
      if (mounted) {
        setState(() => _sedangMengambil = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: _sedangMemuat
          ? const Center(child: CircularProgressIndicator())
          : _pesanError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _pesanError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(child: CameraPreview(_controller!)),
                    Positioned(
                      bottom: 32,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: FloatingActionButton.large(
                          onPressed: _sedangMengambil ? null : _ambilFoto,
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.deepPurple,
                          child: _sedangMengambil
                              ? const CircularProgressIndicator()
                              : const Icon(Icons.camera_alt),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}