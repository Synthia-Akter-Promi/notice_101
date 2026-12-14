// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mock_notices_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(mockNoticesApi)
final mockNoticesApiProvider = MockNoticesApiProvider._();

final class MockNoticesApiProvider
    extends $FunctionalProvider<MockNoticesApi, MockNoticesApi, MockNoticesApi>
    with $Provider<MockNoticesApi> {
  MockNoticesApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mockNoticesApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mockNoticesApiHash();

  @$internal
  @override
  $ProviderElement<MockNoticesApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MockNoticesApi create(Ref ref) {
    return mockNoticesApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MockNoticesApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MockNoticesApi>(value),
    );
  }
}

String _$mockNoticesApiHash() => r'7cce19b5597ddb7a7fecf14c18e7f8066d760aa3';

@ProviderFor(mockDio)
final mockDioProvider = MockDioProvider._();

final class MockDioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  MockDioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mockDioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mockDioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return mockDio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$mockDioHash() => r'79cd1154dc514dae00fdc9fecd4d0477689d1ea9';

@ProviderFor(mockNoticesRepository)
final mockNoticesRepositoryProvider = MockNoticesRepositoryProvider._();

final class MockNoticesRepositoryProvider
    extends
        $FunctionalProvider<
          NoticesRepository,
          NoticesRepository,
          NoticesRepository
        >
    with $Provider<NoticesRepository> {
  MockNoticesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mockNoticesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mockNoticesRepositoryHash();

  @$internal
  @override
  $ProviderElement<NoticesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NoticesRepository create(Ref ref) {
    return mockNoticesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NoticesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NoticesRepository>(value),
    );
  }
}

String _$mockNoticesRepositoryHash() =>
    r'6dbb2ce2797505c15c686d4d2a918544d9197ca0';
