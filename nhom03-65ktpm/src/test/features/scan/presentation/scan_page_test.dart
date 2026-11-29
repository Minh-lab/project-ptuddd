import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/error/failure.dart';
import 'package:smart_note/features/scan/domain/entities/scanned_image.dart';
import 'package:smart_note/features/scan/domain/repositories/scan_repository.dart';
import 'package:smart_note/features/scan/presentation/pages/scan_page.dart';

class StubScanRepository implements ScanRepository {
  ScannedImage? imageToReturn;
  Exception? errorToThrow;

  @override
  Future<ScannedImage?> captureFromCamera() async {
    if (errorToThrow != null) throw errorToThrow!;
    return imageToReturn;
  }

  @override
  Future<ScannedImage?> pickFromGallery() async {
    if (errorToThrow != null) throw errorToThrow!;
    return imageToReturn;
  }

  @override
  Future<ScannedImage> saveCroppedImage({
    required ScannedImage image,
    required Uint8List croppedBytes,
  }) async {
    return image.copyWith(croppedBytes: croppedBytes);
  }
}

void main() {
  // 1x1 valid PNG bytes
  final transparentPng = Uint8List.fromList(<int>[
    137,
    80,
    78,
    71,
    13,
    10,
    26,
    10,
    0,
    0,
    0,
    13,
    73,
    72,
    68,
    82,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    1,
    8,
    6,
    0,
    0,
    0,
    31,
    21,
    196,
    137,
    0,
    0,
    0,
    10,
    73,
    68,
    65,
    84,
    120,
    156,
    99,
    0,
    1,
    0,
    0,
    5,
    0,
    1,
    13,
    10,
    45,
    180,
    0,
    0,
    0,
    0,
    73,
    69,
    78,
    68,
    174,
    66,
    96,
    130,
  ]);

  late StubScanRepository repository;

  setUp(() {
    repository = StubScanRepository();
  });

  testWidgets('Hiển thị giao diện ban đầu với 2 nút chụp và chọn ảnh', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: ScanPage(scanRepository: repository)),
    );

    expect(find.text('Quét vở học tập'), findsOneWidget);
    expect(find.text('Số hóa trang vở bài học'), findsOneWidget);
    expect(find.text('Chụp ảnh bằng Camera'), findsOneWidget);
    expect(find.text('Chọn ảnh từ thư viện'), findsOneWidget);
  });

  testWidgets('Hiển thị ảnh và các nút chức năng khi đã có ảnh quét', (
    WidgetTester tester,
  ) async {
    final scannedImage = ScannedImage(
      id: 'img-1',
      originalPath: '/mock/path.png',
      originalBytes: transparentPng,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ScanPage(scanRepository: repository, initialImage: scannedImage),
      ),
    );

    expect(find.text('Ảnh gốc trang vở'), findsOneWidget);
    expect(find.text('Cắt ảnh / Căn viền'), findsOneWidget);
    expect(find.text('Tiếp tục OCR'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  for (final size in [const Size(320, 568), const Size(740, 240)]) {
    testWidgets('Chụp và đổi ảnh ở ${size.width}×${size.height}, chữ 2×', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      repository.imageToReturn = ScannedImage(
        id: 'captured',
        originalPath: '/mock/captured.png',
        originalBytes: transparentPng,
      );

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: ScanPage(scanRepository: repository),
        ),
      );

      final capture = find.text('Chụp ảnh bằng Camera');
      await tester.ensureVisible(capture);
      await tester.pumpAndSettle();
      await tester.tap(capture);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Image)).height, greaterThan(0));

      for (final label in ['Cắt ảnh / Căn viền', 'Tiếp tục OCR', 'Đổi ảnh']) {
        final action = find.text(label);
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);
      }

      await tester.tap(find.text('Đổi ảnh'));
      await tester.pumpAndSettle();
      final gallery = find.text('Chọn ảnh khác từ Thư viện');
      await tester.ensureVisible(gallery);
      await tester.pumpAndSettle();
      expect(gallery.hitTestable(), findsOneWidget);
    });
  }

  testWidgets('Hiển thị hộp thoại hướng dẫn khi bị từ chối quyền camera', (
    WidgetTester tester,
  ) async {
    repository.errorToThrow = const ScanFailure(
      'Ứng dụng chưa có quyền truy cập Camera.',
      isPermissionDenied: true,
    );

    await tester.pumpWidget(
      MaterialApp(home: ScanPage(scanRepository: repository)),
    );

    await tester.tap(find.text('Chụp ảnh bằng Camera'));
    await tester.pumpAndSettle();

    expect(find.text('Cần cấp quyền truy cập'), findsOneWidget);
    expect(
      find.text('Ứng dụng chưa có quyền truy cập Camera.'),
      findsOneWidget,
    );
  });
}
