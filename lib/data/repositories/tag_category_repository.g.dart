// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tag_category_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tagCategoryRepository)
final tagCategoryRepositoryProvider = TagCategoryRepositoryProvider._();

final class TagCategoryRepositoryProvider
    extends
        $FunctionalProvider<
          TagCategoryRepository,
          TagCategoryRepository,
          TagCategoryRepository
        >
    with $Provider<TagCategoryRepository> {
  TagCategoryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tagCategoryRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tagCategoryRepositoryHash();

  @$internal
  @override
  $ProviderElement<TagCategoryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TagCategoryRepository create(Ref ref) {
    return tagCategoryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TagCategoryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TagCategoryRepository>(value),
    );
  }
}

String _$tagCategoryRepositoryHash() =>
    r'befd26115ad97cb0ed4a1b96549b46dc9c5479f9';
