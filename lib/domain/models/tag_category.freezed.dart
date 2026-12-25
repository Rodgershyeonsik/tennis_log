// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tag_category.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TagCategory {

 int get id; String get name;/// 작을수록 먼저 나온다.
 int get sortOrder;/// 통계에 보이기.
 bool get showInStats;
/// Create a copy of TagCategory
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TagCategoryCopyWith<TagCategory> get copyWith => _$TagCategoryCopyWithImpl<TagCategory>(this as TagCategory, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TagCategory;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TagCategory&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.showInStats, _this.showInStats) || other.showInStats == _this.showInStats));
}


@override
int get hashCode {
  final _this = this as TagCategory;
  return Object.hash(runtimeType,_this.id,_this.name,_this.sortOrder,_this.showInStats);
}

@override
String toString() {
  final _this = this as TagCategory;
  return 'TagCategory(id: ${_this.id}, name: ${_this.name}, sortOrder: ${_this.sortOrder}, showInStats: ${_this.showInStats})';
}


}

/// @nodoc
abstract mixin class $TagCategoryCopyWith<$Res>  {
  factory $TagCategoryCopyWith(TagCategory value, $Res Function(TagCategory) _then) = _$TagCategoryCopyWithImpl;
@useResult
$Res call({
 int id, String name, int sortOrder, bool showInStats
});




}
/// @nodoc
class _$TagCategoryCopyWithImpl<$Res>
    implements $TagCategoryCopyWith<$Res> {
  _$TagCategoryCopyWithImpl(this._self, this._then);

  final TagCategory _self;
  final $Res Function(TagCategory) _then;

/// Create a copy of TagCategory
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? sortOrder = null,Object? showInStats = null,}) {
  return _then(TagCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,showInStats: null == showInStats ? _self.showInStats : showInStats // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [TagCategory].
extension TagCategoryPatterns on TagCategory {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TagCategory value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TagCategory() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TagCategory value)  $default,){
final _that = this;
switch (_that) {
case _TagCategory():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TagCategory value)?  $default,){
final _that = this;
switch (_that) {
case _TagCategory() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  int sortOrder,  bool showInStats)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TagCategory() when $default != null:
return $default(_that.id,_that.name,_that.sortOrder,_that.showInStats);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  int sortOrder,  bool showInStats)  $default,) {final _that = this;
switch (_that) {
case _TagCategory():
return $default(_that.id,_that.name,_that.sortOrder,_that.showInStats);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  int sortOrder,  bool showInStats)?  $default,) {final _that = this;
switch (_that) {
case _TagCategory() when $default != null:
return $default(_that.id,_that.name,_that.sortOrder,_that.showInStats);case _:
  return null;

}
}

}

/// @nodoc


class _TagCategory implements TagCategory {
  const _TagCategory({required this.id, required this.name, required this.sortOrder, required this.showInStats});
  

@override final  int id;
@override final  String name;
/// 작을수록 먼저 나온다.
@override final  int sortOrder;
/// 통계에 보이기.
@override final  bool showInStats;

/// Create a copy of TagCategory
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TagCategoryCopyWith<_TagCategory> get copyWith => __$TagCategoryCopyWithImpl<_TagCategory>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TagCategory&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.showInStats, showInStats) || other.showInStats == showInStats));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,sortOrder,showInStats);
}

@override
String toString() {
    return 'TagCategory(id: $id, name: $name, sortOrder: $sortOrder, showInStats: $showInStats)';
}


}

/// @nodoc
abstract mixin class _$TagCategoryCopyWith<$Res> implements $TagCategoryCopyWith<$Res> {
  factory _$TagCategoryCopyWith(_TagCategory value, $Res Function(_TagCategory) _then) = __$TagCategoryCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, int sortOrder, bool showInStats
});




}
/// @nodoc
class __$TagCategoryCopyWithImpl<$Res>
    implements _$TagCategoryCopyWith<$Res> {
  __$TagCategoryCopyWithImpl(this._self, this._then);

  final _TagCategory _self;
  final $Res Function(_TagCategory) _then;

/// Create a copy of TagCategory
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? sortOrder = null,Object? showInStats = null,}) {
  return _then(_TagCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,showInStats: null == showInStats ? _self.showInStats : showInStats // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
