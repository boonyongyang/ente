import "dart:convert";
import "dart:io";

import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:path_provider_platform_interface/path_provider_platform_interface.dart";
import "package:photos/core/configuration.dart";
import "package:photos/db/files_db.dart";
import "package:photos/models/file/file.dart";
import "package:photos/models/file/file_type.dart";
import "package:photos/models/metadata/file_magic.dart";
import "package:photos/services/search_service.dart";
import "package:photos/src/rust/frb_generated.dart";
import "package:shared_preferences/shared_preferences.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late PathProviderPlatform previousPathProvider;

  setUpAll(() async {
    EntePhotosRust.initMock(api: _PhotosRustApi());
    directory = await Directory.systemTemp.createTemp("search_service_");
    previousPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _PathProvider(directory.path);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({Configuration.userIDKey: 7});
    await Configuration.instance.init(await SharedPreferences.getInstance());
  });

  tearDownAll(() async {
    SearchService.instance.invalidateFileCaches();
    await (await FilesDB.instance.sqliteAsyncDB).close();
    PathProviderPlatform.instance = previousPathProvider;
    await directory.delete(recursive: true);
  });

  test("symbols in the query match literally", () async {
    const files = [
      ("IMG_0012 (1).jpg", null),
      ("IMG_0012.jpg", null),
      ("a.b.jpg", null),
      ("axb.jpg", "C++ meetup [day 1]"),
    ];
    await FilesDB.instance.insertMultiple([
      for (final (index, (name, caption)) in files.indexed)
        EnteFile()
          ..uploadedFileID = index + 1
          ..ownerID = 7
          ..collectionID = 10
          ..title = name
          ..pubMmdEncodedJson = jsonEncode({captionKey: ?caption})
          ..fileType = FileType.image
          ..creationTime = 100 + index
          ..modificationTime = 100,
    ]);

    for (final (query, matches) in [
      ("img_0012", ["IMG_0012 (1).jpg", "IMG_0012.jpg"]),
      ("IMG_0012 (1)", ["IMG_0012 (1).jpg"]),
      ("IMG_0012 (", ["IMG_0012 (1).jpg"]),
      ("a.b", ["a.b.jpg"]),
      ("c++", ["axb.jpg"]),
      ("[day 1]", ["axb.jpg"]),
      ("*", <String>[]),
    ]) {
      final results = await SearchService.instance.getCaptionAndNameResults(
        query,
      );
      expect(
        results.expand((result) => result.resultFiles()).map((f) => f.title),
        unorderedEquals(matches),
        reason: query,
      );
    }
  });
}

class _PhotosRustApi extends Fake implements EntePhotosRustApi {
  @override
  int crateApiMetadataApiPhotoLocalTime({
    required int creationTime,
    String? localDateTime,
    required int utcOffsetSeconds,
  }) => creationTime;
}

class _PathProvider extends PathProviderPlatform {
  _PathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;

  @override
  Future<String?> getApplicationSupportPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => path;
}
