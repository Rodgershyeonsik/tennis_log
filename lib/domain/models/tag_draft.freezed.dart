// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tag_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TagDraft {

/// null이면 새 태그다.
 int? get id; String get name; int get categoryId; int? get parentTagId; List<TagAlias> get aliases; List<String> get exclusions;
/// Create a copy of TagDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TagDraftCopyWith<TagDraft> get copyWith => _$TagDraftCopyWithImpl<TagDraft>(this as TagDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TagDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TagDraft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.parentTagId, _this.parentTagId) || other.parentTagId == _this.parentTagId)&&const DeepCollectionEquality().equals(other.aliases, _this.aliases)&&const DeepCollectionEquality().equals(other.exclusions, _this.exclusions));
}


@override
int get hashCode {
  final _this = this as TagDraft;
  return Object.hash(runtimeType,_this.id,_this.name,_this.categoryId,_this.parentTagId,const DeepCollectionEquality().hash(_this.aliases),const DeepCollectionEquality().hash(_this.exclusions));
}

@override
String toString() {
  final _this = this as TagDraft;
  return 'TagDraft(id: ${_this.id}, name: ${_this.name}, categoryId: ${_this.categoryId}, parentTagId: ${_this.parentTagId}, aliases: ${_this.aliases}, exclusions: ${_this.exclusions})';
}


}

/// @nodoc
abstract mixin class $TagDraftCopyWith<$Res>  {
  factory $TagDraftCopyWith(TagDraft value, $Res Function(TagDraft) _then) = _$TagDraftCopyWithImpl;
@useResult
$Res call({
 int? id, String name, int categoryId, int? parentTagId, List<TagAlias> aliases, List<String> exclusions
});




}
/// @nodoc
class _$TagDraftCopyWithImpl<$Res>
    implements $TagDraftCopyWith<$Res> {
  _$TagDraftCopyWithImpl(this._self, this._then);

  final TagDraft _self;
  final $Res Function(TagDraft) _then;

/// Create a copy of TagDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? categoryId = null,Object? parentTagId = freezed,Object? aliases = null,Object? exclusions = null,}) {
  return _then(TagDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as int,parentTagId: freezed == parentTagId ? _self.parentTagId : parentTagId // ignore: cast_nullable_to_non_nullable
as int?,aliases: null == aliases ? _self.aliases : aliases // ignore: cast_nullable_to_non_nullable
as List<TagAlias>,exclusions: null == exclusions ? _self.exclusions : exclusions // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [TagDraft].
extension TagDraftPatterns on TagDraft {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TagDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TagDraft() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TagDraft value)  $default,){
final _that = this;
switch (_that) {
case _TagDraft():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TagDraft value)?  $default,){
final _that = this;
switch (_that) {
case _TagDraft() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  String name,  int categoryId,  int? parentTagId,  List<TagAlias> aliases,  List<String> exclusions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TagDraft() when $default != null:
return $default(_that.id,_that.name,_that.categoryId,_that.parentTagId,_that.aliases,_that.exclusions);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  String name,  int categoryId,  int? parentTagId,  List<TagAlias> aliases,  List<String> exclusions)  $default,) {final _that = this;
switch (_that) {
case _TagDraft():
return $default(_that.id,_that.name,_that.categoryId,_that.parentTagId,_that.aliases,_that.exclusions);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  String name,  int categoryId,  int? parentTagId,  List<TagAlias> aliases,  List<String> exclusions)?  $default,) {final _that = this;
switch (_that) {
case _TagDraft() when $default != null:
return $default(_that.id,_that.name,_that.categoryId,_that.parentTagId,_that.aliases,_that.exclusions);case _:
  return null;

}
}

}

/// @nodoc


class _TagDraft implements TagDraft {
  const _TagDraft({this.id, required this.name, required this.categoryId, this.parentTagId,  List<TagAlias> aliases = const [],  List<String> exclusions = const []}): _aliases = aliases,_exclusions = exclusions;
  

/// null이면 새 태그다.
@override final  int? id;
@override final  String name;
@override final  int categoryId;
@override final  int? parentTagId;
 final  List<TagAlias> _aliases;
@override@JsonKey() List<TagAlias> get aliases {
  if (_aliases is EqualUnmodifiableListView) return _aliases;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_aliases);
}

 final  List<String> _exclusions;
@override@JsonKey() List<String> get exclusions {
  if (_exclusions is EqualUnmodifiableListView) return _exclusions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_exclusions);
}


/// Create a copy of TagDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TagDraftCopyWith<_TagDraft> get copyWith => __$TagDraftCopyWithImpl<_TagDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TagDraft&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.parentTagId, parentTagId) || other.parentTagId == parentTagId)&&const DeepCollectionEquality().equals(other.aliases, _aliases)&&const DeepCollectionEquality().equals(other.exclusions, _exclusions));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,categoryId,parentTagId,const DeepCollectionEquality().hash(_aliases),const DeepCollectionEquality().hash(_exclusions));
}

@override
String toString() {
    return 'TagDraft(id: $id, name: $name, categoryId: $categoryId, parentTagId: $parentTagId, aliases: $aliases, exclusions: $exclusions)';
}


}

/// @nodoc
abstract mixin class _$TagDraftCopyWith<$Res> implements $TagDraftCopyWith<$Res> {
  factory _$TagDraftCopyWith(_TagDraft value, $Res Function(_TagDraft) _then) = __$TagDraftCopyWithImpl;
@override @useResult
$Res call({
 int? id, String name, int categoryId, int? parentTagId, List<TagAlias> aliases, List<String> exclusions
});




}
/// @nodoc
class __$TagDraftCopyWithImpl<$Res>
    implements _$TagDraftCopyWith<$Res> {
  __$TagDraftCopyWithImpl(this._self, this._then);

  final _TagDraft _self;
  final $Res Function(_TagDraft) _then;

/// Create a copy of TagDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = null,Object? categoryId = null,Object? parentTagId = freezed,Object? aliases = null,Object? exclusions = null,}) {
  return _then(_TagDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as int,parentTagId: freezed == parentTagId ? _self.parentTagId : parentTagId // ignore: cast_nullable_to_non_nullable
as int?,aliases: null == aliases ? _self._aliases : aliases // ignore: cast_nullable_to_non_nullable
as List<TagAlias>,exclusions: null == exclusions ? _self._exclusions : exclusions // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
