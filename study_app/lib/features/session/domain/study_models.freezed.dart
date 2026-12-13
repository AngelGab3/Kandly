// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'study_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BackendConfig {

 BackendMode get mode; String get localBaseUrl; String get supabaseUrl; String get supabaseAnonKey; String get supabaseAccessToken; String get supabaseRefreshToken; int get supabaseTokenExpiresAtMs; String get supabaseUserEmail; String get geminiApiKey; String get geminiModel;
/// Create a copy of BackendConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackendConfigCopyWith<BackendConfig> get copyWith => _$BackendConfigCopyWithImpl<BackendConfig>(this as BackendConfig, _$identity);

  /// Serializes this BackendConfig to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackendConfig&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.localBaseUrl, localBaseUrl) || other.localBaseUrl == localBaseUrl)&&(identical(other.supabaseUrl, supabaseUrl) || other.supabaseUrl == supabaseUrl)&&(identical(other.supabaseAnonKey, supabaseAnonKey) || other.supabaseAnonKey == supabaseAnonKey)&&(identical(other.supabaseAccessToken, supabaseAccessToken) || other.supabaseAccessToken == supabaseAccessToken)&&(identical(other.supabaseRefreshToken, supabaseRefreshToken) || other.supabaseRefreshToken == supabaseRefreshToken)&&(identical(other.supabaseTokenExpiresAtMs, supabaseTokenExpiresAtMs) || other.supabaseTokenExpiresAtMs == supabaseTokenExpiresAtMs)&&(identical(other.supabaseUserEmail, supabaseUserEmail) || other.supabaseUserEmail == supabaseUserEmail)&&(identical(other.geminiApiKey, geminiApiKey) || other.geminiApiKey == geminiApiKey)&&(identical(other.geminiModel, geminiModel) || other.geminiModel == geminiModel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,localBaseUrl,supabaseUrl,supabaseAnonKey,supabaseAccessToken,supabaseRefreshToken,supabaseTokenExpiresAtMs,supabaseUserEmail,geminiApiKey,geminiModel);

@override
String toString() {
  return 'BackendConfig(mode: $mode, localBaseUrl: $localBaseUrl, supabaseUrl: $supabaseUrl, supabaseAnonKey: $supabaseAnonKey, supabaseAccessToken: $supabaseAccessToken, supabaseRefreshToken: $supabaseRefreshToken, supabaseTokenExpiresAtMs: $supabaseTokenExpiresAtMs, supabaseUserEmail: $supabaseUserEmail, geminiApiKey: $geminiApiKey, geminiModel: $geminiModel)';
}


}

/// @nodoc
abstract mixin class $BackendConfigCopyWith<$Res>  {
  factory $BackendConfigCopyWith(BackendConfig value, $Res Function(BackendConfig) _then) = _$BackendConfigCopyWithImpl;
@useResult
$Res call({
 BackendMode mode, String localBaseUrl, String supabaseUrl, String supabaseAnonKey, String supabaseAccessToken, String supabaseRefreshToken, int supabaseTokenExpiresAtMs, String supabaseUserEmail, String geminiApiKey, String geminiModel
});




}
/// @nodoc
class _$BackendConfigCopyWithImpl<$Res>
    implements $BackendConfigCopyWith<$Res> {
  _$BackendConfigCopyWithImpl(this._self, this._then);

  final BackendConfig _self;
  final $Res Function(BackendConfig) _then;

/// Create a copy of BackendConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? localBaseUrl = null,Object? supabaseUrl = null,Object? supabaseAnonKey = null,Object? supabaseAccessToken = null,Object? supabaseRefreshToken = null,Object? supabaseTokenExpiresAtMs = null,Object? supabaseUserEmail = null,Object? geminiApiKey = null,Object? geminiModel = null,}) {
  return _then(_self.copyWith(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as BackendMode,localBaseUrl: null == localBaseUrl ? _self.localBaseUrl : localBaseUrl // ignore: cast_nullable_to_non_nullable
as String,supabaseUrl: null == supabaseUrl ? _self.supabaseUrl : supabaseUrl // ignore: cast_nullable_to_non_nullable
as String,supabaseAnonKey: null == supabaseAnonKey ? _self.supabaseAnonKey : supabaseAnonKey // ignore: cast_nullable_to_non_nullable
as String,supabaseAccessToken: null == supabaseAccessToken ? _self.supabaseAccessToken : supabaseAccessToken // ignore: cast_nullable_to_non_nullable
as String,supabaseRefreshToken: null == supabaseRefreshToken ? _self.supabaseRefreshToken : supabaseRefreshToken // ignore: cast_nullable_to_non_nullable
as String,supabaseTokenExpiresAtMs: null == supabaseTokenExpiresAtMs ? _self.supabaseTokenExpiresAtMs : supabaseTokenExpiresAtMs // ignore: cast_nullable_to_non_nullable
as int,supabaseUserEmail: null == supabaseUserEmail ? _self.supabaseUserEmail : supabaseUserEmail // ignore: cast_nullable_to_non_nullable
as String,geminiApiKey: null == geminiApiKey ? _self.geminiApiKey : geminiApiKey // ignore: cast_nullable_to_non_nullable
as String,geminiModel: null == geminiModel ? _self.geminiModel : geminiModel // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [BackendConfig].
extension BackendConfigPatterns on BackendConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackendConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackendConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackendConfig value)  $default,){
final _that = this;
switch (_that) {
case _BackendConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackendConfig value)?  $default,){
final _that = this;
switch (_that) {
case _BackendConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( BackendMode mode,  String localBaseUrl,  String supabaseUrl,  String supabaseAnonKey,  String supabaseAccessToken,  String supabaseRefreshToken,  int supabaseTokenExpiresAtMs,  String supabaseUserEmail,  String geminiApiKey,  String geminiModel)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackendConfig() when $default != null:
return $default(_that.mode,_that.localBaseUrl,_that.supabaseUrl,_that.supabaseAnonKey,_that.supabaseAccessToken,_that.supabaseRefreshToken,_that.supabaseTokenExpiresAtMs,_that.supabaseUserEmail,_that.geminiApiKey,_that.geminiModel);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( BackendMode mode,  String localBaseUrl,  String supabaseUrl,  String supabaseAnonKey,  String supabaseAccessToken,  String supabaseRefreshToken,  int supabaseTokenExpiresAtMs,  String supabaseUserEmail,  String geminiApiKey,  String geminiModel)  $default,) {final _that = this;
switch (_that) {
case _BackendConfig():
return $default(_that.mode,_that.localBaseUrl,_that.supabaseUrl,_that.supabaseAnonKey,_that.supabaseAccessToken,_that.supabaseRefreshToken,_that.supabaseTokenExpiresAtMs,_that.supabaseUserEmail,_that.geminiApiKey,_that.geminiModel);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( BackendMode mode,  String localBaseUrl,  String supabaseUrl,  String supabaseAnonKey,  String supabaseAccessToken,  String supabaseRefreshToken,  int supabaseTokenExpiresAtMs,  String supabaseUserEmail,  String geminiApiKey,  String geminiModel)?  $default,) {final _that = this;
switch (_that) {
case _BackendConfig() when $default != null:
return $default(_that.mode,_that.localBaseUrl,_that.supabaseUrl,_that.supabaseAnonKey,_that.supabaseAccessToken,_that.supabaseRefreshToken,_that.supabaseTokenExpiresAtMs,_that.supabaseUserEmail,_that.geminiApiKey,_that.geminiModel);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BackendConfig extends BackendConfig {
  const _BackendConfig({this.mode = BackendMode.localMac, this.localBaseUrl = '', this.supabaseUrl = '', this.supabaseAnonKey = '', this.supabaseAccessToken = '', this.supabaseRefreshToken = '', this.supabaseTokenExpiresAtMs = 0, this.supabaseUserEmail = '', this.geminiApiKey = '', this.geminiModel = 'gemini-2.5-flash'}): super._();
  factory _BackendConfig.fromJson(Map<String, dynamic> json) => _$BackendConfigFromJson(json);

@override@JsonKey() final  BackendMode mode;
@override@JsonKey() final  String localBaseUrl;
@override@JsonKey() final  String supabaseUrl;
@override@JsonKey() final  String supabaseAnonKey;
@override@JsonKey() final  String supabaseAccessToken;
@override@JsonKey() final  String supabaseRefreshToken;
@override@JsonKey() final  int supabaseTokenExpiresAtMs;
@override@JsonKey() final  String supabaseUserEmail;
@override@JsonKey() final  String geminiApiKey;
@override@JsonKey() final  String geminiModel;

/// Create a copy of BackendConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackendConfigCopyWith<_BackendConfig> get copyWith => __$BackendConfigCopyWithImpl<_BackendConfig>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BackendConfigToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackendConfig&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.localBaseUrl, localBaseUrl) || other.localBaseUrl == localBaseUrl)&&(identical(other.supabaseUrl, supabaseUrl) || other.supabaseUrl == supabaseUrl)&&(identical(other.supabaseAnonKey, supabaseAnonKey) || other.supabaseAnonKey == supabaseAnonKey)&&(identical(other.supabaseAccessToken, supabaseAccessToken) || other.supabaseAccessToken == supabaseAccessToken)&&(identical(other.supabaseRefreshToken, supabaseRefreshToken) || other.supabaseRefreshToken == supabaseRefreshToken)&&(identical(other.supabaseTokenExpiresAtMs, supabaseTokenExpiresAtMs) || other.supabaseTokenExpiresAtMs == supabaseTokenExpiresAtMs)&&(identical(other.supabaseUserEmail, supabaseUserEmail) || other.supabaseUserEmail == supabaseUserEmail)&&(identical(other.geminiApiKey, geminiApiKey) || other.geminiApiKey == geminiApiKey)&&(identical(other.geminiModel, geminiModel) || other.geminiModel == geminiModel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,localBaseUrl,supabaseUrl,supabaseAnonKey,supabaseAccessToken,supabaseRefreshToken,supabaseTokenExpiresAtMs,supabaseUserEmail,geminiApiKey,geminiModel);

@override
String toString() {
  return 'BackendConfig(mode: $mode, localBaseUrl: $localBaseUrl, supabaseUrl: $supabaseUrl, supabaseAnonKey: $supabaseAnonKey, supabaseAccessToken: $supabaseAccessToken, supabaseRefreshToken: $supabaseRefreshToken, supabaseTokenExpiresAtMs: $supabaseTokenExpiresAtMs, supabaseUserEmail: $supabaseUserEmail, geminiApiKey: $geminiApiKey, geminiModel: $geminiModel)';
}


}

/// @nodoc
abstract mixin class _$BackendConfigCopyWith<$Res> implements $BackendConfigCopyWith<$Res> {
  factory _$BackendConfigCopyWith(_BackendConfig value, $Res Function(_BackendConfig) _then) = __$BackendConfigCopyWithImpl;
@override @useResult
$Res call({
 BackendMode mode, String localBaseUrl, String supabaseUrl, String supabaseAnonKey, String supabaseAccessToken, String supabaseRefreshToken, int supabaseTokenExpiresAtMs, String supabaseUserEmail, String geminiApiKey, String geminiModel
});




}
/// @nodoc
class __$BackendConfigCopyWithImpl<$Res>
    implements _$BackendConfigCopyWith<$Res> {
  __$BackendConfigCopyWithImpl(this._self, this._then);

  final _BackendConfig _self;
  final $Res Function(_BackendConfig) _then;

/// Create a copy of BackendConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? localBaseUrl = null,Object? supabaseUrl = null,Object? supabaseAnonKey = null,Object? supabaseAccessToken = null,Object? supabaseRefreshToken = null,Object? supabaseTokenExpiresAtMs = null,Object? supabaseUserEmail = null,Object? geminiApiKey = null,Object? geminiModel = null,}) {
  return _then(_BackendConfig(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as BackendMode,localBaseUrl: null == localBaseUrl ? _self.localBaseUrl : localBaseUrl // ignore: cast_nullable_to_non_nullable
as String,supabaseUrl: null == supabaseUrl ? _self.supabaseUrl : supabaseUrl // ignore: cast_nullable_to_non_nullable
as String,supabaseAnonKey: null == supabaseAnonKey ? _self.supabaseAnonKey : supabaseAnonKey // ignore: cast_nullable_to_non_nullable
as String,supabaseAccessToken: null == supabaseAccessToken ? _self.supabaseAccessToken : supabaseAccessToken // ignore: cast_nullable_to_non_nullable
as String,supabaseRefreshToken: null == supabaseRefreshToken ? _self.supabaseRefreshToken : supabaseRefreshToken // ignore: cast_nullable_to_non_nullable
as String,supabaseTokenExpiresAtMs: null == supabaseTokenExpiresAtMs ? _self.supabaseTokenExpiresAtMs : supabaseTokenExpiresAtMs // ignore: cast_nullable_to_non_nullable
as int,supabaseUserEmail: null == supabaseUserEmail ? _self.supabaseUserEmail : supabaseUserEmail // ignore: cast_nullable_to_non_nullable
as String,geminiApiKey: null == geminiApiKey ? _self.geminiApiKey : geminiApiKey // ignore: cast_nullable_to_non_nullable
as String,geminiModel: null == geminiModel ? _self.geminiModel : geminiModel // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$RubricProposition {

 String get id; String get statement; bool get required; double get weight;
/// Create a copy of RubricProposition
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RubricPropositionCopyWith<RubricProposition> get copyWith => _$RubricPropositionCopyWithImpl<RubricProposition>(this as RubricProposition, _$identity);

  /// Serializes this RubricProposition to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RubricProposition&&(identical(other.id, id) || other.id == id)&&(identical(other.statement, statement) || other.statement == statement)&&(identical(other.required, required) || other.required == required)&&(identical(other.weight, weight) || other.weight == weight));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,statement,required,weight);

@override
String toString() {
  return 'RubricProposition(id: $id, statement: $statement, required: $required, weight: $weight)';
}


}

/// @nodoc
abstract mixin class $RubricPropositionCopyWith<$Res>  {
  factory $RubricPropositionCopyWith(RubricProposition value, $Res Function(RubricProposition) _then) = _$RubricPropositionCopyWithImpl;
@useResult
$Res call({
 String id, String statement, bool required, double weight
});




}
/// @nodoc
class _$RubricPropositionCopyWithImpl<$Res>
    implements $RubricPropositionCopyWith<$Res> {
  _$RubricPropositionCopyWithImpl(this._self, this._then);

  final RubricProposition _self;
  final $Res Function(RubricProposition) _then;

/// Create a copy of RubricProposition
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? statement = null,Object? required = null,Object? weight = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,statement: null == statement ? _self.statement : statement // ignore: cast_nullable_to_non_nullable
as String,required: null == required ? _self.required : required // ignore: cast_nullable_to_non_nullable
as bool,weight: null == weight ? _self.weight : weight // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [RubricProposition].
extension RubricPropositionPatterns on RubricProposition {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RubricProposition value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RubricProposition() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RubricProposition value)  $default,){
final _that = this;
switch (_that) {
case _RubricProposition():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RubricProposition value)?  $default,){
final _that = this;
switch (_that) {
case _RubricProposition() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String statement,  bool required,  double weight)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RubricProposition() when $default != null:
return $default(_that.id,_that.statement,_that.required,_that.weight);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String statement,  bool required,  double weight)  $default,) {final _that = this;
switch (_that) {
case _RubricProposition():
return $default(_that.id,_that.statement,_that.required,_that.weight);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String statement,  bool required,  double weight)?  $default,) {final _that = this;
switch (_that) {
case _RubricProposition() when $default != null:
return $default(_that.id,_that.statement,_that.required,_that.weight);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RubricProposition implements RubricProposition {
  const _RubricProposition({this.id = 'p', this.statement = '', this.required = true, this.weight = 0.33});
  factory _RubricProposition.fromJson(Map<String, dynamic> json) => _$RubricPropositionFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String statement;
@override@JsonKey() final  bool required;
@override@JsonKey() final  double weight;

/// Create a copy of RubricProposition
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RubricPropositionCopyWith<_RubricProposition> get copyWith => __$RubricPropositionCopyWithImpl<_RubricProposition>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RubricPropositionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RubricProposition&&(identical(other.id, id) || other.id == id)&&(identical(other.statement, statement) || other.statement == statement)&&(identical(other.required, required) || other.required == required)&&(identical(other.weight, weight) || other.weight == weight));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,statement,required,weight);

@override
String toString() {
  return 'RubricProposition(id: $id, statement: $statement, required: $required, weight: $weight)';
}


}

/// @nodoc
abstract mixin class _$RubricPropositionCopyWith<$Res> implements $RubricPropositionCopyWith<$Res> {
  factory _$RubricPropositionCopyWith(_RubricProposition value, $Res Function(_RubricProposition) _then) = __$RubricPropositionCopyWithImpl;
@override @useResult
$Res call({
 String id, String statement, bool required, double weight
});




}
/// @nodoc
class __$RubricPropositionCopyWithImpl<$Res>
    implements _$RubricPropositionCopyWith<$Res> {
  __$RubricPropositionCopyWithImpl(this._self, this._then);

  final _RubricProposition _self;
  final $Res Function(_RubricProposition) _then;

/// Create a copy of RubricProposition
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? statement = null,Object? required = null,Object? weight = null,}) {
  return _then(_RubricProposition(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,statement: null == statement ? _self.statement : statement // ignore: cast_nullable_to_non_nullable
as String,required: null == required ? _self.required : required // ignore: cast_nullable_to_non_nullable
as bool,weight: null == weight ? _self.weight : weight // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$AtomicRubric {

 List<RubricProposition> get propositions;@JsonKey(name: 'common_misconception') String get commonMisconception;
/// Create a copy of AtomicRubric
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AtomicRubricCopyWith<AtomicRubric> get copyWith => _$AtomicRubricCopyWithImpl<AtomicRubric>(this as AtomicRubric, _$identity);

  /// Serializes this AtomicRubric to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AtomicRubric&&const DeepCollectionEquality().equals(other.propositions, propositions)&&(identical(other.commonMisconception, commonMisconception) || other.commonMisconception == commonMisconception));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(propositions),commonMisconception);

@override
String toString() {
  return 'AtomicRubric(propositions: $propositions, commonMisconception: $commonMisconception)';
}


}

/// @nodoc
abstract mixin class $AtomicRubricCopyWith<$Res>  {
  factory $AtomicRubricCopyWith(AtomicRubric value, $Res Function(AtomicRubric) _then) = _$AtomicRubricCopyWithImpl;
@useResult
$Res call({
 List<RubricProposition> propositions,@JsonKey(name: 'common_misconception') String commonMisconception
});




}
/// @nodoc
class _$AtomicRubricCopyWithImpl<$Res>
    implements $AtomicRubricCopyWith<$Res> {
  _$AtomicRubricCopyWithImpl(this._self, this._then);

  final AtomicRubric _self;
  final $Res Function(AtomicRubric) _then;

/// Create a copy of AtomicRubric
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? propositions = null,Object? commonMisconception = null,}) {
  return _then(_self.copyWith(
propositions: null == propositions ? _self.propositions : propositions // ignore: cast_nullable_to_non_nullable
as List<RubricProposition>,commonMisconception: null == commonMisconception ? _self.commonMisconception : commonMisconception // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AtomicRubric].
extension AtomicRubricPatterns on AtomicRubric {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AtomicRubric value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AtomicRubric() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AtomicRubric value)  $default,){
final _that = this;
switch (_that) {
case _AtomicRubric():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AtomicRubric value)?  $default,){
final _that = this;
switch (_that) {
case _AtomicRubric() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<RubricProposition> propositions, @JsonKey(name: 'common_misconception')  String commonMisconception)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AtomicRubric() when $default != null:
return $default(_that.propositions,_that.commonMisconception);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<RubricProposition> propositions, @JsonKey(name: 'common_misconception')  String commonMisconception)  $default,) {final _that = this;
switch (_that) {
case _AtomicRubric():
return $default(_that.propositions,_that.commonMisconception);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<RubricProposition> propositions, @JsonKey(name: 'common_misconception')  String commonMisconception)?  $default,) {final _that = this;
switch (_that) {
case _AtomicRubric() when $default != null:
return $default(_that.propositions,_that.commonMisconception);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AtomicRubric implements AtomicRubric {
  const _AtomicRubric({final  List<RubricProposition> propositions = const [], @JsonKey(name: 'common_misconception') this.commonMisconception = ''}): _propositions = propositions;
  factory _AtomicRubric.fromJson(Map<String, dynamic> json) => _$AtomicRubricFromJson(json);

 final  List<RubricProposition> _propositions;
@override@JsonKey() List<RubricProposition> get propositions {
  if (_propositions is EqualUnmodifiableListView) return _propositions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_propositions);
}

@override@JsonKey(name: 'common_misconception') final  String commonMisconception;

/// Create a copy of AtomicRubric
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AtomicRubricCopyWith<_AtomicRubric> get copyWith => __$AtomicRubricCopyWithImpl<_AtomicRubric>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AtomicRubricToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AtomicRubric&&const DeepCollectionEquality().equals(other._propositions, _propositions)&&(identical(other.commonMisconception, commonMisconception) || other.commonMisconception == commonMisconception));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_propositions),commonMisconception);

@override
String toString() {
  return 'AtomicRubric(propositions: $propositions, commonMisconception: $commonMisconception)';
}


}

/// @nodoc
abstract mixin class _$AtomicRubricCopyWith<$Res> implements $AtomicRubricCopyWith<$Res> {
  factory _$AtomicRubricCopyWith(_AtomicRubric value, $Res Function(_AtomicRubric) _then) = __$AtomicRubricCopyWithImpl;
@override @useResult
$Res call({
 List<RubricProposition> propositions,@JsonKey(name: 'common_misconception') String commonMisconception
});




}
/// @nodoc
class __$AtomicRubricCopyWithImpl<$Res>
    implements _$AtomicRubricCopyWith<$Res> {
  __$AtomicRubricCopyWithImpl(this._self, this._then);

  final _AtomicRubric _self;
  final $Res Function(_AtomicRubric) _then;

/// Create a copy of AtomicRubric
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? propositions = null,Object? commonMisconception = null,}) {
  return _then(_AtomicRubric(
propositions: null == propositions ? _self._propositions : propositions // ignore: cast_nullable_to_non_nullable
as List<RubricProposition>,commonMisconception: null == commonMisconception ? _self.commonMisconception : commonMisconception // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$StudyCard {

 String get id; String get title; String get archetype; String get language; String get subjectArea; String get notebookTitle; String get promptLatex; String get formalSynthesisLatex; AtomicRubric get atomicRubric; List<String> get glossaryTerms; String? get frontSvgUrl; String? get backSvgUrl; String? get frontPngUrl; String? get backPngUrl; String? get graphicEngine; String get status; String? get due; double? get stability; double? get difficulty; int get reps; int get lapses; String? get notebookId; String? get pageId; int? get pageIndex; Map<String, double>? get anchorBbox;
/// Create a copy of StudyCard
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StudyCardCopyWith<StudyCard> get copyWith => _$StudyCardCopyWithImpl<StudyCard>(this as StudyCard, _$identity);

  /// Serializes this StudyCard to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StudyCard&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.archetype, archetype) || other.archetype == archetype)&&(identical(other.language, language) || other.language == language)&&(identical(other.subjectArea, subjectArea) || other.subjectArea == subjectArea)&&(identical(other.notebookTitle, notebookTitle) || other.notebookTitle == notebookTitle)&&(identical(other.promptLatex, promptLatex) || other.promptLatex == promptLatex)&&(identical(other.formalSynthesisLatex, formalSynthesisLatex) || other.formalSynthesisLatex == formalSynthesisLatex)&&(identical(other.atomicRubric, atomicRubric) || other.atomicRubric == atomicRubric)&&const DeepCollectionEquality().equals(other.glossaryTerms, glossaryTerms)&&(identical(other.frontSvgUrl, frontSvgUrl) || other.frontSvgUrl == frontSvgUrl)&&(identical(other.backSvgUrl, backSvgUrl) || other.backSvgUrl == backSvgUrl)&&(identical(other.frontPngUrl, frontPngUrl) || other.frontPngUrl == frontPngUrl)&&(identical(other.backPngUrl, backPngUrl) || other.backPngUrl == backPngUrl)&&(identical(other.graphicEngine, graphicEngine) || other.graphicEngine == graphicEngine)&&(identical(other.status, status) || other.status == status)&&(identical(other.due, due) || other.due == due)&&(identical(other.stability, stability) || other.stability == stability)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.reps, reps) || other.reps == reps)&&(identical(other.lapses, lapses) || other.lapses == lapses)&&(identical(other.notebookId, notebookId) || other.notebookId == notebookId)&&(identical(other.pageId, pageId) || other.pageId == pageId)&&(identical(other.pageIndex, pageIndex) || other.pageIndex == pageIndex)&&const DeepCollectionEquality().equals(other.anchorBbox, anchorBbox));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,title,archetype,language,subjectArea,notebookTitle,promptLatex,formalSynthesisLatex,atomicRubric,const DeepCollectionEquality().hash(glossaryTerms),frontSvgUrl,backSvgUrl,frontPngUrl,backPngUrl,graphicEngine,status,due,stability,difficulty,reps,lapses,notebookId,pageId,pageIndex,const DeepCollectionEquality().hash(anchorBbox)]);

@override
String toString() {
  return 'StudyCard(id: $id, title: $title, archetype: $archetype, language: $language, subjectArea: $subjectArea, notebookTitle: $notebookTitle, promptLatex: $promptLatex, formalSynthesisLatex: $formalSynthesisLatex, atomicRubric: $atomicRubric, glossaryTerms: $glossaryTerms, frontSvgUrl: $frontSvgUrl, backSvgUrl: $backSvgUrl, frontPngUrl: $frontPngUrl, backPngUrl: $backPngUrl, graphicEngine: $graphicEngine, status: $status, due: $due, stability: $stability, difficulty: $difficulty, reps: $reps, lapses: $lapses, notebookId: $notebookId, pageId: $pageId, pageIndex: $pageIndex, anchorBbox: $anchorBbox)';
}


}

/// @nodoc
abstract mixin class $StudyCardCopyWith<$Res>  {
  factory $StudyCardCopyWith(StudyCard value, $Res Function(StudyCard) _then) = _$StudyCardCopyWithImpl;
@useResult
$Res call({
 String id, String title, String archetype, String language, String subjectArea, String notebookTitle, String promptLatex, String formalSynthesisLatex, AtomicRubric atomicRubric, List<String> glossaryTerms, String? frontSvgUrl, String? backSvgUrl, String? frontPngUrl, String? backPngUrl, String? graphicEngine, String status, String? due, double? stability, double? difficulty, int reps, int lapses, String? notebookId, String? pageId, int? pageIndex, Map<String, double>? anchorBbox
});


$AtomicRubricCopyWith<$Res> get atomicRubric;

}
/// @nodoc
class _$StudyCardCopyWithImpl<$Res>
    implements $StudyCardCopyWith<$Res> {
  _$StudyCardCopyWithImpl(this._self, this._then);

  final StudyCard _self;
  final $Res Function(StudyCard) _then;

/// Create a copy of StudyCard
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? archetype = null,Object? language = null,Object? subjectArea = null,Object? notebookTitle = null,Object? promptLatex = null,Object? formalSynthesisLatex = null,Object? atomicRubric = null,Object? glossaryTerms = null,Object? frontSvgUrl = freezed,Object? backSvgUrl = freezed,Object? frontPngUrl = freezed,Object? backPngUrl = freezed,Object? graphicEngine = freezed,Object? status = null,Object? due = freezed,Object? stability = freezed,Object? difficulty = freezed,Object? reps = null,Object? lapses = null,Object? notebookId = freezed,Object? pageId = freezed,Object? pageIndex = freezed,Object? anchorBbox = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,archetype: null == archetype ? _self.archetype : archetype // ignore: cast_nullable_to_non_nullable
as String,language: null == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String,subjectArea: null == subjectArea ? _self.subjectArea : subjectArea // ignore: cast_nullable_to_non_nullable
as String,notebookTitle: null == notebookTitle ? _self.notebookTitle : notebookTitle // ignore: cast_nullable_to_non_nullable
as String,promptLatex: null == promptLatex ? _self.promptLatex : promptLatex // ignore: cast_nullable_to_non_nullable
as String,formalSynthesisLatex: null == formalSynthesisLatex ? _self.formalSynthesisLatex : formalSynthesisLatex // ignore: cast_nullable_to_non_nullable
as String,atomicRubric: null == atomicRubric ? _self.atomicRubric : atomicRubric // ignore: cast_nullable_to_non_nullable
as AtomicRubric,glossaryTerms: null == glossaryTerms ? _self.glossaryTerms : glossaryTerms // ignore: cast_nullable_to_non_nullable
as List<String>,frontSvgUrl: freezed == frontSvgUrl ? _self.frontSvgUrl : frontSvgUrl // ignore: cast_nullable_to_non_nullable
as String?,backSvgUrl: freezed == backSvgUrl ? _self.backSvgUrl : backSvgUrl // ignore: cast_nullable_to_non_nullable
as String?,frontPngUrl: freezed == frontPngUrl ? _self.frontPngUrl : frontPngUrl // ignore: cast_nullable_to_non_nullable
as String?,backPngUrl: freezed == backPngUrl ? _self.backPngUrl : backPngUrl // ignore: cast_nullable_to_non_nullable
as String?,graphicEngine: freezed == graphicEngine ? _self.graphicEngine : graphicEngine // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,due: freezed == due ? _self.due : due // ignore: cast_nullable_to_non_nullable
as String?,stability: freezed == stability ? _self.stability : stability // ignore: cast_nullable_to_non_nullable
as double?,difficulty: freezed == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as double?,reps: null == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int,lapses: null == lapses ? _self.lapses : lapses // ignore: cast_nullable_to_non_nullable
as int,notebookId: freezed == notebookId ? _self.notebookId : notebookId // ignore: cast_nullable_to_non_nullable
as String?,pageId: freezed == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String?,pageIndex: freezed == pageIndex ? _self.pageIndex : pageIndex // ignore: cast_nullable_to_non_nullable
as int?,anchorBbox: freezed == anchorBbox ? _self.anchorBbox : anchorBbox // ignore: cast_nullable_to_non_nullable
as Map<String, double>?,
  ));
}
/// Create a copy of StudyCard
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AtomicRubricCopyWith<$Res> get atomicRubric {
  
  return $AtomicRubricCopyWith<$Res>(_self.atomicRubric, (value) {
    return _then(_self.copyWith(atomicRubric: value));
  });
}
}


/// Adds pattern-matching-related methods to [StudyCard].
extension StudyCardPatterns on StudyCard {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StudyCard value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StudyCard() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StudyCard value)  $default,){
final _that = this;
switch (_that) {
case _StudyCard():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StudyCard value)?  $default,){
final _that = this;
switch (_that) {
case _StudyCard() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String archetype,  String language,  String subjectArea,  String notebookTitle,  String promptLatex,  String formalSynthesisLatex,  AtomicRubric atomicRubric,  List<String> glossaryTerms,  String? frontSvgUrl,  String? backSvgUrl,  String? frontPngUrl,  String? backPngUrl,  String? graphicEngine,  String status,  String? due,  double? stability,  double? difficulty,  int reps,  int lapses,  String? notebookId,  String? pageId,  int? pageIndex,  Map<String, double>? anchorBbox)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StudyCard() when $default != null:
return $default(_that.id,_that.title,_that.archetype,_that.language,_that.subjectArea,_that.notebookTitle,_that.promptLatex,_that.formalSynthesisLatex,_that.atomicRubric,_that.glossaryTerms,_that.frontSvgUrl,_that.backSvgUrl,_that.frontPngUrl,_that.backPngUrl,_that.graphicEngine,_that.status,_that.due,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.notebookId,_that.pageId,_that.pageIndex,_that.anchorBbox);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String archetype,  String language,  String subjectArea,  String notebookTitle,  String promptLatex,  String formalSynthesisLatex,  AtomicRubric atomicRubric,  List<String> glossaryTerms,  String? frontSvgUrl,  String? backSvgUrl,  String? frontPngUrl,  String? backPngUrl,  String? graphicEngine,  String status,  String? due,  double? stability,  double? difficulty,  int reps,  int lapses,  String? notebookId,  String? pageId,  int? pageIndex,  Map<String, double>? anchorBbox)  $default,) {final _that = this;
switch (_that) {
case _StudyCard():
return $default(_that.id,_that.title,_that.archetype,_that.language,_that.subjectArea,_that.notebookTitle,_that.promptLatex,_that.formalSynthesisLatex,_that.atomicRubric,_that.glossaryTerms,_that.frontSvgUrl,_that.backSvgUrl,_that.frontPngUrl,_that.backPngUrl,_that.graphicEngine,_that.status,_that.due,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.notebookId,_that.pageId,_that.pageIndex,_that.anchorBbox);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String archetype,  String language,  String subjectArea,  String notebookTitle,  String promptLatex,  String formalSynthesisLatex,  AtomicRubric atomicRubric,  List<String> glossaryTerms,  String? frontSvgUrl,  String? backSvgUrl,  String? frontPngUrl,  String? backPngUrl,  String? graphicEngine,  String status,  String? due,  double? stability,  double? difficulty,  int reps,  int lapses,  String? notebookId,  String? pageId,  int? pageIndex,  Map<String, double>? anchorBbox)?  $default,) {final _that = this;
switch (_that) {
case _StudyCard() when $default != null:
return $default(_that.id,_that.title,_that.archetype,_that.language,_that.subjectArea,_that.notebookTitle,_that.promptLatex,_that.formalSynthesisLatex,_that.atomicRubric,_that.glossaryTerms,_that.frontSvgUrl,_that.backSvgUrl,_that.frontPngUrl,_that.backPngUrl,_that.graphicEngine,_that.status,_that.due,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.notebookId,_that.pageId,_that.pageIndex,_that.anchorBbox);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StudyCard extends StudyCard {
  const _StudyCard({required this.id, required this.title, this.archetype = 'oral_synthesis', this.language = 'en', this.subjectArea = 'interdisciplinary', this.notebookTitle = '', this.promptLatex = '', this.formalSynthesisLatex = '', this.atomicRubric = const AtomicRubric(), final  List<String> glossaryTerms = const [], this.frontSvgUrl, this.backSvgUrl, this.frontPngUrl, this.backPngUrl, this.graphicEngine, this.status = 'active', this.due, this.stability, this.difficulty, this.reps = 0, this.lapses = 0, this.notebookId, this.pageId, this.pageIndex, final  Map<String, double>? anchorBbox}): _glossaryTerms = glossaryTerms,_anchorBbox = anchorBbox,super._();
  factory _StudyCard.fromJson(Map<String, dynamic> json) => _$StudyCardFromJson(json);

@override final  String id;
@override final  String title;
@override@JsonKey() final  String archetype;
@override@JsonKey() final  String language;
@override@JsonKey() final  String subjectArea;
@override@JsonKey() final  String notebookTitle;
@override@JsonKey() final  String promptLatex;
@override@JsonKey() final  String formalSynthesisLatex;
@override@JsonKey() final  AtomicRubric atomicRubric;
 final  List<String> _glossaryTerms;
@override@JsonKey() List<String> get glossaryTerms {
  if (_glossaryTerms is EqualUnmodifiableListView) return _glossaryTerms;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_glossaryTerms);
}

@override final  String? frontSvgUrl;
@override final  String? backSvgUrl;
@override final  String? frontPngUrl;
@override final  String? backPngUrl;
@override final  String? graphicEngine;
@override@JsonKey() final  String status;
@override final  String? due;
@override final  double? stability;
@override final  double? difficulty;
@override@JsonKey() final  int reps;
@override@JsonKey() final  int lapses;
@override final  String? notebookId;
@override final  String? pageId;
@override final  int? pageIndex;
 final  Map<String, double>? _anchorBbox;
@override Map<String, double>? get anchorBbox {
  final value = _anchorBbox;
  if (value == null) return null;
  if (_anchorBbox is EqualUnmodifiableMapView) return _anchorBbox;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of StudyCard
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StudyCardCopyWith<_StudyCard> get copyWith => __$StudyCardCopyWithImpl<_StudyCard>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StudyCardToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StudyCard&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.archetype, archetype) || other.archetype == archetype)&&(identical(other.language, language) || other.language == language)&&(identical(other.subjectArea, subjectArea) || other.subjectArea == subjectArea)&&(identical(other.notebookTitle, notebookTitle) || other.notebookTitle == notebookTitle)&&(identical(other.promptLatex, promptLatex) || other.promptLatex == promptLatex)&&(identical(other.formalSynthesisLatex, formalSynthesisLatex) || other.formalSynthesisLatex == formalSynthesisLatex)&&(identical(other.atomicRubric, atomicRubric) || other.atomicRubric == atomicRubric)&&const DeepCollectionEquality().equals(other._glossaryTerms, _glossaryTerms)&&(identical(other.frontSvgUrl, frontSvgUrl) || other.frontSvgUrl == frontSvgUrl)&&(identical(other.backSvgUrl, backSvgUrl) || other.backSvgUrl == backSvgUrl)&&(identical(other.frontPngUrl, frontPngUrl) || other.frontPngUrl == frontPngUrl)&&(identical(other.backPngUrl, backPngUrl) || other.backPngUrl == backPngUrl)&&(identical(other.graphicEngine, graphicEngine) || other.graphicEngine == graphicEngine)&&(identical(other.status, status) || other.status == status)&&(identical(other.due, due) || other.due == due)&&(identical(other.stability, stability) || other.stability == stability)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.reps, reps) || other.reps == reps)&&(identical(other.lapses, lapses) || other.lapses == lapses)&&(identical(other.notebookId, notebookId) || other.notebookId == notebookId)&&(identical(other.pageId, pageId) || other.pageId == pageId)&&(identical(other.pageIndex, pageIndex) || other.pageIndex == pageIndex)&&const DeepCollectionEquality().equals(other._anchorBbox, _anchorBbox));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,title,archetype,language,subjectArea,notebookTitle,promptLatex,formalSynthesisLatex,atomicRubric,const DeepCollectionEquality().hash(_glossaryTerms),frontSvgUrl,backSvgUrl,frontPngUrl,backPngUrl,graphicEngine,status,due,stability,difficulty,reps,lapses,notebookId,pageId,pageIndex,const DeepCollectionEquality().hash(_anchorBbox)]);

@override
String toString() {
  return 'StudyCard(id: $id, title: $title, archetype: $archetype, language: $language, subjectArea: $subjectArea, notebookTitle: $notebookTitle, promptLatex: $promptLatex, formalSynthesisLatex: $formalSynthesisLatex, atomicRubric: $atomicRubric, glossaryTerms: $glossaryTerms, frontSvgUrl: $frontSvgUrl, backSvgUrl: $backSvgUrl, frontPngUrl: $frontPngUrl, backPngUrl: $backPngUrl, graphicEngine: $graphicEngine, status: $status, due: $due, stability: $stability, difficulty: $difficulty, reps: $reps, lapses: $lapses, notebookId: $notebookId, pageId: $pageId, pageIndex: $pageIndex, anchorBbox: $anchorBbox)';
}


}

/// @nodoc
abstract mixin class _$StudyCardCopyWith<$Res> implements $StudyCardCopyWith<$Res> {
  factory _$StudyCardCopyWith(_StudyCard value, $Res Function(_StudyCard) _then) = __$StudyCardCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String archetype, String language, String subjectArea, String notebookTitle, String promptLatex, String formalSynthesisLatex, AtomicRubric atomicRubric, List<String> glossaryTerms, String? frontSvgUrl, String? backSvgUrl, String? frontPngUrl, String? backPngUrl, String? graphicEngine, String status, String? due, double? stability, double? difficulty, int reps, int lapses, String? notebookId, String? pageId, int? pageIndex, Map<String, double>? anchorBbox
});


@override $AtomicRubricCopyWith<$Res> get atomicRubric;

}
/// @nodoc
class __$StudyCardCopyWithImpl<$Res>
    implements _$StudyCardCopyWith<$Res> {
  __$StudyCardCopyWithImpl(this._self, this._then);

  final _StudyCard _self;
  final $Res Function(_StudyCard) _then;

/// Create a copy of StudyCard
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? archetype = null,Object? language = null,Object? subjectArea = null,Object? notebookTitle = null,Object? promptLatex = null,Object? formalSynthesisLatex = null,Object? atomicRubric = null,Object? glossaryTerms = null,Object? frontSvgUrl = freezed,Object? backSvgUrl = freezed,Object? frontPngUrl = freezed,Object? backPngUrl = freezed,Object? graphicEngine = freezed,Object? status = null,Object? due = freezed,Object? stability = freezed,Object? difficulty = freezed,Object? reps = null,Object? lapses = null,Object? notebookId = freezed,Object? pageId = freezed,Object? pageIndex = freezed,Object? anchorBbox = freezed,}) {
  return _then(_StudyCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,archetype: null == archetype ? _self.archetype : archetype // ignore: cast_nullable_to_non_nullable
as String,language: null == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String,subjectArea: null == subjectArea ? _self.subjectArea : subjectArea // ignore: cast_nullable_to_non_nullable
as String,notebookTitle: null == notebookTitle ? _self.notebookTitle : notebookTitle // ignore: cast_nullable_to_non_nullable
as String,promptLatex: null == promptLatex ? _self.promptLatex : promptLatex // ignore: cast_nullable_to_non_nullable
as String,formalSynthesisLatex: null == formalSynthesisLatex ? _self.formalSynthesisLatex : formalSynthesisLatex // ignore: cast_nullable_to_non_nullable
as String,atomicRubric: null == atomicRubric ? _self.atomicRubric : atomicRubric // ignore: cast_nullable_to_non_nullable
as AtomicRubric,glossaryTerms: null == glossaryTerms ? _self._glossaryTerms : glossaryTerms // ignore: cast_nullable_to_non_nullable
as List<String>,frontSvgUrl: freezed == frontSvgUrl ? _self.frontSvgUrl : frontSvgUrl // ignore: cast_nullable_to_non_nullable
as String?,backSvgUrl: freezed == backSvgUrl ? _self.backSvgUrl : backSvgUrl // ignore: cast_nullable_to_non_nullable
as String?,frontPngUrl: freezed == frontPngUrl ? _self.frontPngUrl : frontPngUrl // ignore: cast_nullable_to_non_nullable
as String?,backPngUrl: freezed == backPngUrl ? _self.backPngUrl : backPngUrl // ignore: cast_nullable_to_non_nullable
as String?,graphicEngine: freezed == graphicEngine ? _self.graphicEngine : graphicEngine // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,due: freezed == due ? _self.due : due // ignore: cast_nullable_to_non_nullable
as String?,stability: freezed == stability ? _self.stability : stability // ignore: cast_nullable_to_non_nullable
as double?,difficulty: freezed == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as double?,reps: null == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int,lapses: null == lapses ? _self.lapses : lapses // ignore: cast_nullable_to_non_nullable
as int,notebookId: freezed == notebookId ? _self.notebookId : notebookId // ignore: cast_nullable_to_non_nullable
as String?,pageId: freezed == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String?,pageIndex: freezed == pageIndex ? _self.pageIndex : pageIndex // ignore: cast_nullable_to_non_nullable
as int?,anchorBbox: freezed == anchorBbox ? _self._anchorBbox : anchorBbox // ignore: cast_nullable_to_non_nullable
as Map<String, double>?,
  ));
}

/// Create a copy of StudyCard
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AtomicRubricCopyWith<$Res> get atomicRubric {
  
  return $AtomicRubricCopyWith<$Res>(_self.atomicRubric, (value) {
    return _then(_self.copyWith(atomicRubric: value));
  });
}
}


/// @nodoc
mixin _$PropositionResult {

 String get id; String get status; String get note;
/// Create a copy of PropositionResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PropositionResultCopyWith<PropositionResult> get copyWith => _$PropositionResultCopyWithImpl<PropositionResult>(this as PropositionResult, _$identity);

  /// Serializes this PropositionResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PropositionResult&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,status,note);

@override
String toString() {
  return 'PropositionResult(id: $id, status: $status, note: $note)';
}


}

/// @nodoc
abstract mixin class $PropositionResultCopyWith<$Res>  {
  factory $PropositionResultCopyWith(PropositionResult value, $Res Function(PropositionResult) _then) = _$PropositionResultCopyWithImpl;
@useResult
$Res call({
 String id, String status, String note
});




}
/// @nodoc
class _$PropositionResultCopyWithImpl<$Res>
    implements $PropositionResultCopyWith<$Res> {
  _$PropositionResultCopyWithImpl(this._self, this._then);

  final PropositionResult _self;
  final $Res Function(PropositionResult) _then;

/// Create a copy of PropositionResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? status = null,Object? note = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PropositionResult].
extension PropositionResultPatterns on PropositionResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PropositionResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PropositionResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PropositionResult value)  $default,){
final _that = this;
switch (_that) {
case _PropositionResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PropositionResult value)?  $default,){
final _that = this;
switch (_that) {
case _PropositionResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String status,  String note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PropositionResult() when $default != null:
return $default(_that.id,_that.status,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String status,  String note)  $default,) {final _that = this;
switch (_that) {
case _PropositionResult():
return $default(_that.id,_that.status,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String status,  String note)?  $default,) {final _that = this;
switch (_that) {
case _PropositionResult() when $default != null:
return $default(_that.id,_that.status,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PropositionResult implements PropositionResult {
  const _PropositionResult({this.id = '', this.status = 'missing', this.note = ''});
  factory _PropositionResult.fromJson(Map<String, dynamic> json) => _$PropositionResultFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String status;
@override@JsonKey() final  String note;

/// Create a copy of PropositionResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PropositionResultCopyWith<_PropositionResult> get copyWith => __$PropositionResultCopyWithImpl<_PropositionResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PropositionResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PropositionResult&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,status,note);

@override
String toString() {
  return 'PropositionResult(id: $id, status: $status, note: $note)';
}


}

/// @nodoc
abstract mixin class _$PropositionResultCopyWith<$Res> implements $PropositionResultCopyWith<$Res> {
  factory _$PropositionResultCopyWith(_PropositionResult value, $Res Function(_PropositionResult) _then) = __$PropositionResultCopyWithImpl;
@override @useResult
$Res call({
 String id, String status, String note
});




}
/// @nodoc
class __$PropositionResultCopyWithImpl<$Res>
    implements _$PropositionResultCopyWith<$Res> {
  __$PropositionResultCopyWithImpl(this._self, this._then);

  final _PropositionResult _self;
  final $Res Function(_PropositionResult) _then;

/// Create a copy of PropositionResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? status = null,Object? note = null,}) {
  return _then(_PropositionResult(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$EvaluationResult {

 String get status;@JsonKey(name: 'proposition_results') List<PropositionResult> get propositionResults;@JsonKey(name: 'detected_errors') List<String> get detectedErrors; String get feedback;@JsonKey(name: 'socratic_question') String? get socraticQuestion;@JsonKey(name: 'suggested_rating') int get suggestedRating;@JsonKey(name: 'final_rating') int? get finalRating;@JsonKey(name: 'hypercorrection_triggered') bool get hypercorrectionTriggered;@JsonKey(name: 'formal_synthesis_latex') String? get formalSynthesisLatex;@JsonKey(name: 'next_due') String? get nextDue;@JsonKey(name: 'transcript_text') String? get transcriptText;@JsonKey(name: 'review_log_id') String? get reviewLogId; double? get stability; double? get difficulty; int? get reps; int? get lapses; bool get queuedOffline;
/// Create a copy of EvaluationResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EvaluationResultCopyWith<EvaluationResult> get copyWith => _$EvaluationResultCopyWithImpl<EvaluationResult>(this as EvaluationResult, _$identity);

  /// Serializes this EvaluationResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EvaluationResult&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.propositionResults, propositionResults)&&const DeepCollectionEquality().equals(other.detectedErrors, detectedErrors)&&(identical(other.feedback, feedback) || other.feedback == feedback)&&(identical(other.socraticQuestion, socraticQuestion) || other.socraticQuestion == socraticQuestion)&&(identical(other.suggestedRating, suggestedRating) || other.suggestedRating == suggestedRating)&&(identical(other.finalRating, finalRating) || other.finalRating == finalRating)&&(identical(other.hypercorrectionTriggered, hypercorrectionTriggered) || other.hypercorrectionTriggered == hypercorrectionTriggered)&&(identical(other.formalSynthesisLatex, formalSynthesisLatex) || other.formalSynthesisLatex == formalSynthesisLatex)&&(identical(other.nextDue, nextDue) || other.nextDue == nextDue)&&(identical(other.transcriptText, transcriptText) || other.transcriptText == transcriptText)&&(identical(other.reviewLogId, reviewLogId) || other.reviewLogId == reviewLogId)&&(identical(other.stability, stability) || other.stability == stability)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.reps, reps) || other.reps == reps)&&(identical(other.lapses, lapses) || other.lapses == lapses)&&(identical(other.queuedOffline, queuedOffline) || other.queuedOffline == queuedOffline));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(propositionResults),const DeepCollectionEquality().hash(detectedErrors),feedback,socraticQuestion,suggestedRating,finalRating,hypercorrectionTriggered,formalSynthesisLatex,nextDue,transcriptText,reviewLogId,stability,difficulty,reps,lapses,queuedOffline);

@override
String toString() {
  return 'EvaluationResult(status: $status, propositionResults: $propositionResults, detectedErrors: $detectedErrors, feedback: $feedback, socraticQuestion: $socraticQuestion, suggestedRating: $suggestedRating, finalRating: $finalRating, hypercorrectionTriggered: $hypercorrectionTriggered, formalSynthesisLatex: $formalSynthesisLatex, nextDue: $nextDue, transcriptText: $transcriptText, reviewLogId: $reviewLogId, stability: $stability, difficulty: $difficulty, reps: $reps, lapses: $lapses, queuedOffline: $queuedOffline)';
}


}

/// @nodoc
abstract mixin class $EvaluationResultCopyWith<$Res>  {
  factory $EvaluationResultCopyWith(EvaluationResult value, $Res Function(EvaluationResult) _then) = _$EvaluationResultCopyWithImpl;
@useResult
$Res call({
 String status,@JsonKey(name: 'proposition_results') List<PropositionResult> propositionResults,@JsonKey(name: 'detected_errors') List<String> detectedErrors, String feedback,@JsonKey(name: 'socratic_question') String? socraticQuestion,@JsonKey(name: 'suggested_rating') int suggestedRating,@JsonKey(name: 'final_rating') int? finalRating,@JsonKey(name: 'hypercorrection_triggered') bool hypercorrectionTriggered,@JsonKey(name: 'formal_synthesis_latex') String? formalSynthesisLatex,@JsonKey(name: 'next_due') String? nextDue,@JsonKey(name: 'transcript_text') String? transcriptText,@JsonKey(name: 'review_log_id') String? reviewLogId, double? stability, double? difficulty, int? reps, int? lapses, bool queuedOffline
});




}
/// @nodoc
class _$EvaluationResultCopyWithImpl<$Res>
    implements $EvaluationResultCopyWith<$Res> {
  _$EvaluationResultCopyWithImpl(this._self, this._then);

  final EvaluationResult _self;
  final $Res Function(EvaluationResult) _then;

/// Create a copy of EvaluationResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? propositionResults = null,Object? detectedErrors = null,Object? feedback = null,Object? socraticQuestion = freezed,Object? suggestedRating = null,Object? finalRating = freezed,Object? hypercorrectionTriggered = null,Object? formalSynthesisLatex = freezed,Object? nextDue = freezed,Object? transcriptText = freezed,Object? reviewLogId = freezed,Object? stability = freezed,Object? difficulty = freezed,Object? reps = freezed,Object? lapses = freezed,Object? queuedOffline = null,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,propositionResults: null == propositionResults ? _self.propositionResults : propositionResults // ignore: cast_nullable_to_non_nullable
as List<PropositionResult>,detectedErrors: null == detectedErrors ? _self.detectedErrors : detectedErrors // ignore: cast_nullable_to_non_nullable
as List<String>,feedback: null == feedback ? _self.feedback : feedback // ignore: cast_nullable_to_non_nullable
as String,socraticQuestion: freezed == socraticQuestion ? _self.socraticQuestion : socraticQuestion // ignore: cast_nullable_to_non_nullable
as String?,suggestedRating: null == suggestedRating ? _self.suggestedRating : suggestedRating // ignore: cast_nullable_to_non_nullable
as int,finalRating: freezed == finalRating ? _self.finalRating : finalRating // ignore: cast_nullable_to_non_nullable
as int?,hypercorrectionTriggered: null == hypercorrectionTriggered ? _self.hypercorrectionTriggered : hypercorrectionTriggered // ignore: cast_nullable_to_non_nullable
as bool,formalSynthesisLatex: freezed == formalSynthesisLatex ? _self.formalSynthesisLatex : formalSynthesisLatex // ignore: cast_nullable_to_non_nullable
as String?,nextDue: freezed == nextDue ? _self.nextDue : nextDue // ignore: cast_nullable_to_non_nullable
as String?,transcriptText: freezed == transcriptText ? _self.transcriptText : transcriptText // ignore: cast_nullable_to_non_nullable
as String?,reviewLogId: freezed == reviewLogId ? _self.reviewLogId : reviewLogId // ignore: cast_nullable_to_non_nullable
as String?,stability: freezed == stability ? _self.stability : stability // ignore: cast_nullable_to_non_nullable
as double?,difficulty: freezed == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as double?,reps: freezed == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int?,lapses: freezed == lapses ? _self.lapses : lapses // ignore: cast_nullable_to_non_nullable
as int?,queuedOffline: null == queuedOffline ? _self.queuedOffline : queuedOffline // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [EvaluationResult].
extension EvaluationResultPatterns on EvaluationResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EvaluationResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EvaluationResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EvaluationResult value)  $default,){
final _that = this;
switch (_that) {
case _EvaluationResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EvaluationResult value)?  $default,){
final _that = this;
switch (_that) {
case _EvaluationResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String status, @JsonKey(name: 'proposition_results')  List<PropositionResult> propositionResults, @JsonKey(name: 'detected_errors')  List<String> detectedErrors,  String feedback, @JsonKey(name: 'socratic_question')  String? socraticQuestion, @JsonKey(name: 'suggested_rating')  int suggestedRating, @JsonKey(name: 'final_rating')  int? finalRating, @JsonKey(name: 'hypercorrection_triggered')  bool hypercorrectionTriggered, @JsonKey(name: 'formal_synthesis_latex')  String? formalSynthesisLatex, @JsonKey(name: 'next_due')  String? nextDue, @JsonKey(name: 'transcript_text')  String? transcriptText, @JsonKey(name: 'review_log_id')  String? reviewLogId,  double? stability,  double? difficulty,  int? reps,  int? lapses,  bool queuedOffline)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EvaluationResult() when $default != null:
return $default(_that.status,_that.propositionResults,_that.detectedErrors,_that.feedback,_that.socraticQuestion,_that.suggestedRating,_that.finalRating,_that.hypercorrectionTriggered,_that.formalSynthesisLatex,_that.nextDue,_that.transcriptText,_that.reviewLogId,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.queuedOffline);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String status, @JsonKey(name: 'proposition_results')  List<PropositionResult> propositionResults, @JsonKey(name: 'detected_errors')  List<String> detectedErrors,  String feedback, @JsonKey(name: 'socratic_question')  String? socraticQuestion, @JsonKey(name: 'suggested_rating')  int suggestedRating, @JsonKey(name: 'final_rating')  int? finalRating, @JsonKey(name: 'hypercorrection_triggered')  bool hypercorrectionTriggered, @JsonKey(name: 'formal_synthesis_latex')  String? formalSynthesisLatex, @JsonKey(name: 'next_due')  String? nextDue, @JsonKey(name: 'transcript_text')  String? transcriptText, @JsonKey(name: 'review_log_id')  String? reviewLogId,  double? stability,  double? difficulty,  int? reps,  int? lapses,  bool queuedOffline)  $default,) {final _that = this;
switch (_that) {
case _EvaluationResult():
return $default(_that.status,_that.propositionResults,_that.detectedErrors,_that.feedback,_that.socraticQuestion,_that.suggestedRating,_that.finalRating,_that.hypercorrectionTriggered,_that.formalSynthesisLatex,_that.nextDue,_that.transcriptText,_that.reviewLogId,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.queuedOffline);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String status, @JsonKey(name: 'proposition_results')  List<PropositionResult> propositionResults, @JsonKey(name: 'detected_errors')  List<String> detectedErrors,  String feedback, @JsonKey(name: 'socratic_question')  String? socraticQuestion, @JsonKey(name: 'suggested_rating')  int suggestedRating, @JsonKey(name: 'final_rating')  int? finalRating, @JsonKey(name: 'hypercorrection_triggered')  bool hypercorrectionTriggered, @JsonKey(name: 'formal_synthesis_latex')  String? formalSynthesisLatex, @JsonKey(name: 'next_due')  String? nextDue, @JsonKey(name: 'transcript_text')  String? transcriptText, @JsonKey(name: 'review_log_id')  String? reviewLogId,  double? stability,  double? difficulty,  int? reps,  int? lapses,  bool queuedOffline)?  $default,) {final _that = this;
switch (_that) {
case _EvaluationResult() when $default != null:
return $default(_that.status,_that.propositionResults,_that.detectedErrors,_that.feedback,_that.socraticQuestion,_that.suggestedRating,_that.finalRating,_that.hypercorrectionTriggered,_that.formalSynthesisLatex,_that.nextDue,_that.transcriptText,_that.reviewLogId,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.queuedOffline);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EvaluationResult extends EvaluationResult {
  const _EvaluationResult({this.status = 'completed', @JsonKey(name: 'proposition_results') final  List<PropositionResult> propositionResults = const [], @JsonKey(name: 'detected_errors') final  List<String> detectedErrors = const [], this.feedback = '', @JsonKey(name: 'socratic_question') this.socraticQuestion, @JsonKey(name: 'suggested_rating') this.suggestedRating = 3, @JsonKey(name: 'final_rating') this.finalRating, @JsonKey(name: 'hypercorrection_triggered') this.hypercorrectionTriggered = false, @JsonKey(name: 'formal_synthesis_latex') this.formalSynthesisLatex, @JsonKey(name: 'next_due') this.nextDue, @JsonKey(name: 'transcript_text') this.transcriptText, @JsonKey(name: 'review_log_id') this.reviewLogId, this.stability, this.difficulty, this.reps, this.lapses, this.queuedOffline = false}): _propositionResults = propositionResults,_detectedErrors = detectedErrors,super._();
  factory _EvaluationResult.fromJson(Map<String, dynamic> json) => _$EvaluationResultFromJson(json);

@override@JsonKey() final  String status;
 final  List<PropositionResult> _propositionResults;
@override@JsonKey(name: 'proposition_results') List<PropositionResult> get propositionResults {
  if (_propositionResults is EqualUnmodifiableListView) return _propositionResults;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_propositionResults);
}

 final  List<String> _detectedErrors;
@override@JsonKey(name: 'detected_errors') List<String> get detectedErrors {
  if (_detectedErrors is EqualUnmodifiableListView) return _detectedErrors;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_detectedErrors);
}

@override@JsonKey() final  String feedback;
@override@JsonKey(name: 'socratic_question') final  String? socraticQuestion;
@override@JsonKey(name: 'suggested_rating') final  int suggestedRating;
@override@JsonKey(name: 'final_rating') final  int? finalRating;
@override@JsonKey(name: 'hypercorrection_triggered') final  bool hypercorrectionTriggered;
@override@JsonKey(name: 'formal_synthesis_latex') final  String? formalSynthesisLatex;
@override@JsonKey(name: 'next_due') final  String? nextDue;
@override@JsonKey(name: 'transcript_text') final  String? transcriptText;
@override@JsonKey(name: 'review_log_id') final  String? reviewLogId;
@override final  double? stability;
@override final  double? difficulty;
@override final  int? reps;
@override final  int? lapses;
@override@JsonKey() final  bool queuedOffline;

/// Create a copy of EvaluationResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EvaluationResultCopyWith<_EvaluationResult> get copyWith => __$EvaluationResultCopyWithImpl<_EvaluationResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EvaluationResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EvaluationResult&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other._propositionResults, _propositionResults)&&const DeepCollectionEquality().equals(other._detectedErrors, _detectedErrors)&&(identical(other.feedback, feedback) || other.feedback == feedback)&&(identical(other.socraticQuestion, socraticQuestion) || other.socraticQuestion == socraticQuestion)&&(identical(other.suggestedRating, suggestedRating) || other.suggestedRating == suggestedRating)&&(identical(other.finalRating, finalRating) || other.finalRating == finalRating)&&(identical(other.hypercorrectionTriggered, hypercorrectionTriggered) || other.hypercorrectionTriggered == hypercorrectionTriggered)&&(identical(other.formalSynthesisLatex, formalSynthesisLatex) || other.formalSynthesisLatex == formalSynthesisLatex)&&(identical(other.nextDue, nextDue) || other.nextDue == nextDue)&&(identical(other.transcriptText, transcriptText) || other.transcriptText == transcriptText)&&(identical(other.reviewLogId, reviewLogId) || other.reviewLogId == reviewLogId)&&(identical(other.stability, stability) || other.stability == stability)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.reps, reps) || other.reps == reps)&&(identical(other.lapses, lapses) || other.lapses == lapses)&&(identical(other.queuedOffline, queuedOffline) || other.queuedOffline == queuedOffline));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_propositionResults),const DeepCollectionEquality().hash(_detectedErrors),feedback,socraticQuestion,suggestedRating,finalRating,hypercorrectionTriggered,formalSynthesisLatex,nextDue,transcriptText,reviewLogId,stability,difficulty,reps,lapses,queuedOffline);

@override
String toString() {
  return 'EvaluationResult(status: $status, propositionResults: $propositionResults, detectedErrors: $detectedErrors, feedback: $feedback, socraticQuestion: $socraticQuestion, suggestedRating: $suggestedRating, finalRating: $finalRating, hypercorrectionTriggered: $hypercorrectionTriggered, formalSynthesisLatex: $formalSynthesisLatex, nextDue: $nextDue, transcriptText: $transcriptText, reviewLogId: $reviewLogId, stability: $stability, difficulty: $difficulty, reps: $reps, lapses: $lapses, queuedOffline: $queuedOffline)';
}


}

/// @nodoc
abstract mixin class _$EvaluationResultCopyWith<$Res> implements $EvaluationResultCopyWith<$Res> {
  factory _$EvaluationResultCopyWith(_EvaluationResult value, $Res Function(_EvaluationResult) _then) = __$EvaluationResultCopyWithImpl;
@override @useResult
$Res call({
 String status,@JsonKey(name: 'proposition_results') List<PropositionResult> propositionResults,@JsonKey(name: 'detected_errors') List<String> detectedErrors, String feedback,@JsonKey(name: 'socratic_question') String? socraticQuestion,@JsonKey(name: 'suggested_rating') int suggestedRating,@JsonKey(name: 'final_rating') int? finalRating,@JsonKey(name: 'hypercorrection_triggered') bool hypercorrectionTriggered,@JsonKey(name: 'formal_synthesis_latex') String? formalSynthesisLatex,@JsonKey(name: 'next_due') String? nextDue,@JsonKey(name: 'transcript_text') String? transcriptText,@JsonKey(name: 'review_log_id') String? reviewLogId, double? stability, double? difficulty, int? reps, int? lapses, bool queuedOffline
});




}
/// @nodoc
class __$EvaluationResultCopyWithImpl<$Res>
    implements _$EvaluationResultCopyWith<$Res> {
  __$EvaluationResultCopyWithImpl(this._self, this._then);

  final _EvaluationResult _self;
  final $Res Function(_EvaluationResult) _then;

/// Create a copy of EvaluationResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? propositionResults = null,Object? detectedErrors = null,Object? feedback = null,Object? socraticQuestion = freezed,Object? suggestedRating = null,Object? finalRating = freezed,Object? hypercorrectionTriggered = null,Object? formalSynthesisLatex = freezed,Object? nextDue = freezed,Object? transcriptText = freezed,Object? reviewLogId = freezed,Object? stability = freezed,Object? difficulty = freezed,Object? reps = freezed,Object? lapses = freezed,Object? queuedOffline = null,}) {
  return _then(_EvaluationResult(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,propositionResults: null == propositionResults ? _self._propositionResults : propositionResults // ignore: cast_nullable_to_non_nullable
as List<PropositionResult>,detectedErrors: null == detectedErrors ? _self._detectedErrors : detectedErrors // ignore: cast_nullable_to_non_nullable
as List<String>,feedback: null == feedback ? _self.feedback : feedback // ignore: cast_nullable_to_non_nullable
as String,socraticQuestion: freezed == socraticQuestion ? _self.socraticQuestion : socraticQuestion // ignore: cast_nullable_to_non_nullable
as String?,suggestedRating: null == suggestedRating ? _self.suggestedRating : suggestedRating // ignore: cast_nullable_to_non_nullable
as int,finalRating: freezed == finalRating ? _self.finalRating : finalRating // ignore: cast_nullable_to_non_nullable
as int?,hypercorrectionTriggered: null == hypercorrectionTriggered ? _self.hypercorrectionTriggered : hypercorrectionTriggered // ignore: cast_nullable_to_non_nullable
as bool,formalSynthesisLatex: freezed == formalSynthesisLatex ? _self.formalSynthesisLatex : formalSynthesisLatex // ignore: cast_nullable_to_non_nullable
as String?,nextDue: freezed == nextDue ? _self.nextDue : nextDue // ignore: cast_nullable_to_non_nullable
as String?,transcriptText: freezed == transcriptText ? _self.transcriptText : transcriptText // ignore: cast_nullable_to_non_nullable
as String?,reviewLogId: freezed == reviewLogId ? _self.reviewLogId : reviewLogId // ignore: cast_nullable_to_non_nullable
as String?,stability: freezed == stability ? _self.stability : stability // ignore: cast_nullable_to_non_nullable
as double?,difficulty: freezed == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as double?,reps: freezed == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int?,lapses: freezed == lapses ? _self.lapses : lapses // ignore: cast_nullable_to_non_nullable
as int?,queuedOffline: null == queuedOffline ? _self.queuedOffline : queuedOffline // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$OverrideRatingResult {

 bool get ok;@JsonKey(name: 'card_id') String get cardId;@JsonKey(name: 'review_log_id') String? get reviewLogId; int get rating;@JsonKey(name: 'hypercorrection_triggered') bool get hypercorrectionTriggered;@JsonKey(name: 'next_due') String? get nextDue; double? get stability; double? get difficulty; int get reps; int get lapses; bool get queuedOffline;
/// Create a copy of OverrideRatingResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OverrideRatingResultCopyWith<OverrideRatingResult> get copyWith => _$OverrideRatingResultCopyWithImpl<OverrideRatingResult>(this as OverrideRatingResult, _$identity);

  /// Serializes this OverrideRatingResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OverrideRatingResult&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.reviewLogId, reviewLogId) || other.reviewLogId == reviewLogId)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.hypercorrectionTriggered, hypercorrectionTriggered) || other.hypercorrectionTriggered == hypercorrectionTriggered)&&(identical(other.nextDue, nextDue) || other.nextDue == nextDue)&&(identical(other.stability, stability) || other.stability == stability)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.reps, reps) || other.reps == reps)&&(identical(other.lapses, lapses) || other.lapses == lapses)&&(identical(other.queuedOffline, queuedOffline) || other.queuedOffline == queuedOffline));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,cardId,reviewLogId,rating,hypercorrectionTriggered,nextDue,stability,difficulty,reps,lapses,queuedOffline);

@override
String toString() {
  return 'OverrideRatingResult(ok: $ok, cardId: $cardId, reviewLogId: $reviewLogId, rating: $rating, hypercorrectionTriggered: $hypercorrectionTriggered, nextDue: $nextDue, stability: $stability, difficulty: $difficulty, reps: $reps, lapses: $lapses, queuedOffline: $queuedOffline)';
}


}

/// @nodoc
abstract mixin class $OverrideRatingResultCopyWith<$Res>  {
  factory $OverrideRatingResultCopyWith(OverrideRatingResult value, $Res Function(OverrideRatingResult) _then) = _$OverrideRatingResultCopyWithImpl;
@useResult
$Res call({
 bool ok,@JsonKey(name: 'card_id') String cardId,@JsonKey(name: 'review_log_id') String? reviewLogId, int rating,@JsonKey(name: 'hypercorrection_triggered') bool hypercorrectionTriggered,@JsonKey(name: 'next_due') String? nextDue, double? stability, double? difficulty, int reps, int lapses, bool queuedOffline
});




}
/// @nodoc
class _$OverrideRatingResultCopyWithImpl<$Res>
    implements $OverrideRatingResultCopyWith<$Res> {
  _$OverrideRatingResultCopyWithImpl(this._self, this._then);

  final OverrideRatingResult _self;
  final $Res Function(OverrideRatingResult) _then;

/// Create a copy of OverrideRatingResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? cardId = null,Object? reviewLogId = freezed,Object? rating = null,Object? hypercorrectionTriggered = null,Object? nextDue = freezed,Object? stability = freezed,Object? difficulty = freezed,Object? reps = null,Object? lapses = null,Object? queuedOffline = null,}) {
  return _then(_self.copyWith(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,reviewLogId: freezed == reviewLogId ? _self.reviewLogId : reviewLogId // ignore: cast_nullable_to_non_nullable
as String?,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int,hypercorrectionTriggered: null == hypercorrectionTriggered ? _self.hypercorrectionTriggered : hypercorrectionTriggered // ignore: cast_nullable_to_non_nullable
as bool,nextDue: freezed == nextDue ? _self.nextDue : nextDue // ignore: cast_nullable_to_non_nullable
as String?,stability: freezed == stability ? _self.stability : stability // ignore: cast_nullable_to_non_nullable
as double?,difficulty: freezed == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as double?,reps: null == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int,lapses: null == lapses ? _self.lapses : lapses // ignore: cast_nullable_to_non_nullable
as int,queuedOffline: null == queuedOffline ? _self.queuedOffline : queuedOffline // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [OverrideRatingResult].
extension OverrideRatingResultPatterns on OverrideRatingResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OverrideRatingResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OverrideRatingResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OverrideRatingResult value)  $default,){
final _that = this;
switch (_that) {
case _OverrideRatingResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OverrideRatingResult value)?  $default,){
final _that = this;
switch (_that) {
case _OverrideRatingResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool ok, @JsonKey(name: 'card_id')  String cardId, @JsonKey(name: 'review_log_id')  String? reviewLogId,  int rating, @JsonKey(name: 'hypercorrection_triggered')  bool hypercorrectionTriggered, @JsonKey(name: 'next_due')  String? nextDue,  double? stability,  double? difficulty,  int reps,  int lapses,  bool queuedOffline)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OverrideRatingResult() when $default != null:
return $default(_that.ok,_that.cardId,_that.reviewLogId,_that.rating,_that.hypercorrectionTriggered,_that.nextDue,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.queuedOffline);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool ok, @JsonKey(name: 'card_id')  String cardId, @JsonKey(name: 'review_log_id')  String? reviewLogId,  int rating, @JsonKey(name: 'hypercorrection_triggered')  bool hypercorrectionTriggered, @JsonKey(name: 'next_due')  String? nextDue,  double? stability,  double? difficulty,  int reps,  int lapses,  bool queuedOffline)  $default,) {final _that = this;
switch (_that) {
case _OverrideRatingResult():
return $default(_that.ok,_that.cardId,_that.reviewLogId,_that.rating,_that.hypercorrectionTriggered,_that.nextDue,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.queuedOffline);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool ok, @JsonKey(name: 'card_id')  String cardId, @JsonKey(name: 'review_log_id')  String? reviewLogId,  int rating, @JsonKey(name: 'hypercorrection_triggered')  bool hypercorrectionTriggered, @JsonKey(name: 'next_due')  String? nextDue,  double? stability,  double? difficulty,  int reps,  int lapses,  bool queuedOffline)?  $default,) {final _that = this;
switch (_that) {
case _OverrideRatingResult() when $default != null:
return $default(_that.ok,_that.cardId,_that.reviewLogId,_that.rating,_that.hypercorrectionTriggered,_that.nextDue,_that.stability,_that.difficulty,_that.reps,_that.lapses,_that.queuedOffline);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OverrideRatingResult implements OverrideRatingResult {
  const _OverrideRatingResult({this.ok = true, @JsonKey(name: 'card_id') this.cardId = '', @JsonKey(name: 'review_log_id') this.reviewLogId, this.rating = 3, @JsonKey(name: 'hypercorrection_triggered') this.hypercorrectionTriggered = false, @JsonKey(name: 'next_due') this.nextDue, this.stability, this.difficulty, this.reps = 0, this.lapses = 0, this.queuedOffline = false});
  factory _OverrideRatingResult.fromJson(Map<String, dynamic> json) => _$OverrideRatingResultFromJson(json);

@override@JsonKey() final  bool ok;
@override@JsonKey(name: 'card_id') final  String cardId;
@override@JsonKey(name: 'review_log_id') final  String? reviewLogId;
@override@JsonKey() final  int rating;
@override@JsonKey(name: 'hypercorrection_triggered') final  bool hypercorrectionTriggered;
@override@JsonKey(name: 'next_due') final  String? nextDue;
@override final  double? stability;
@override final  double? difficulty;
@override@JsonKey() final  int reps;
@override@JsonKey() final  int lapses;
@override@JsonKey() final  bool queuedOffline;

/// Create a copy of OverrideRatingResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OverrideRatingResultCopyWith<_OverrideRatingResult> get copyWith => __$OverrideRatingResultCopyWithImpl<_OverrideRatingResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OverrideRatingResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OverrideRatingResult&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.reviewLogId, reviewLogId) || other.reviewLogId == reviewLogId)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.hypercorrectionTriggered, hypercorrectionTriggered) || other.hypercorrectionTriggered == hypercorrectionTriggered)&&(identical(other.nextDue, nextDue) || other.nextDue == nextDue)&&(identical(other.stability, stability) || other.stability == stability)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.reps, reps) || other.reps == reps)&&(identical(other.lapses, lapses) || other.lapses == lapses)&&(identical(other.queuedOffline, queuedOffline) || other.queuedOffline == queuedOffline));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,cardId,reviewLogId,rating,hypercorrectionTriggered,nextDue,stability,difficulty,reps,lapses,queuedOffline);

@override
String toString() {
  return 'OverrideRatingResult(ok: $ok, cardId: $cardId, reviewLogId: $reviewLogId, rating: $rating, hypercorrectionTriggered: $hypercorrectionTriggered, nextDue: $nextDue, stability: $stability, difficulty: $difficulty, reps: $reps, lapses: $lapses, queuedOffline: $queuedOffline)';
}


}

/// @nodoc
abstract mixin class _$OverrideRatingResultCopyWith<$Res> implements $OverrideRatingResultCopyWith<$Res> {
  factory _$OverrideRatingResultCopyWith(_OverrideRatingResult value, $Res Function(_OverrideRatingResult) _then) = __$OverrideRatingResultCopyWithImpl;
@override @useResult
$Res call({
 bool ok,@JsonKey(name: 'card_id') String cardId,@JsonKey(name: 'review_log_id') String? reviewLogId, int rating,@JsonKey(name: 'hypercorrection_triggered') bool hypercorrectionTriggered,@JsonKey(name: 'next_due') String? nextDue, double? stability, double? difficulty, int reps, int lapses, bool queuedOffline
});




}
/// @nodoc
class __$OverrideRatingResultCopyWithImpl<$Res>
    implements _$OverrideRatingResultCopyWith<$Res> {
  __$OverrideRatingResultCopyWithImpl(this._self, this._then);

  final _OverrideRatingResult _self;
  final $Res Function(_OverrideRatingResult) _then;

/// Create a copy of OverrideRatingResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ok = null,Object? cardId = null,Object? reviewLogId = freezed,Object? rating = null,Object? hypercorrectionTriggered = null,Object? nextDue = freezed,Object? stability = freezed,Object? difficulty = freezed,Object? reps = null,Object? lapses = null,Object? queuedOffline = null,}) {
  return _then(_OverrideRatingResult(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,reviewLogId: freezed == reviewLogId ? _self.reviewLogId : reviewLogId // ignore: cast_nullable_to_non_nullable
as String?,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int,hypercorrectionTriggered: null == hypercorrectionTriggered ? _self.hypercorrectionTriggered : hypercorrectionTriggered // ignore: cast_nullable_to_non_nullable
as bool,nextDue: freezed == nextDue ? _self.nextDue : nextDue // ignore: cast_nullable_to_non_nullable
as String?,stability: freezed == stability ? _self.stability : stability // ignore: cast_nullable_to_non_nullable
as double?,difficulty: freezed == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as double?,reps: null == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int,lapses: null == lapses ? _self.lapses : lapses // ignore: cast_nullable_to_non_nullable
as int,queuedOffline: null == queuedOffline ? _self.queuedOffline : queuedOffline // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$PencilRecognitionResult {

 String get latex;@JsonKey(name: 'display_latex') String get displayLatex; double get confidence;
/// Create a copy of PencilRecognitionResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PencilRecognitionResultCopyWith<PencilRecognitionResult> get copyWith => _$PencilRecognitionResultCopyWithImpl<PencilRecognitionResult>(this as PencilRecognitionResult, _$identity);

  /// Serializes this PencilRecognitionResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PencilRecognitionResult&&(identical(other.latex, latex) || other.latex == latex)&&(identical(other.displayLatex, displayLatex) || other.displayLatex == displayLatex)&&(identical(other.confidence, confidence) || other.confidence == confidence));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latex,displayLatex,confidence);

@override
String toString() {
  return 'PencilRecognitionResult(latex: $latex, displayLatex: $displayLatex, confidence: $confidence)';
}


}

/// @nodoc
abstract mixin class $PencilRecognitionResultCopyWith<$Res>  {
  factory $PencilRecognitionResultCopyWith(PencilRecognitionResult value, $Res Function(PencilRecognitionResult) _then) = _$PencilRecognitionResultCopyWithImpl;
@useResult
$Res call({
 String latex,@JsonKey(name: 'display_latex') String displayLatex, double confidence
});




}
/// @nodoc
class _$PencilRecognitionResultCopyWithImpl<$Res>
    implements $PencilRecognitionResultCopyWith<$Res> {
  _$PencilRecognitionResultCopyWithImpl(this._self, this._then);

  final PencilRecognitionResult _self;
  final $Res Function(PencilRecognitionResult) _then;

/// Create a copy of PencilRecognitionResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? latex = null,Object? displayLatex = null,Object? confidence = null,}) {
  return _then(_self.copyWith(
latex: null == latex ? _self.latex : latex // ignore: cast_nullable_to_non_nullable
as String,displayLatex: null == displayLatex ? _self.displayLatex : displayLatex // ignore: cast_nullable_to_non_nullable
as String,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [PencilRecognitionResult].
extension PencilRecognitionResultPatterns on PencilRecognitionResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PencilRecognitionResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PencilRecognitionResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PencilRecognitionResult value)  $default,){
final _that = this;
switch (_that) {
case _PencilRecognitionResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PencilRecognitionResult value)?  $default,){
final _that = this;
switch (_that) {
case _PencilRecognitionResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String latex, @JsonKey(name: 'display_latex')  String displayLatex,  double confidence)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PencilRecognitionResult() when $default != null:
return $default(_that.latex,_that.displayLatex,_that.confidence);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String latex, @JsonKey(name: 'display_latex')  String displayLatex,  double confidence)  $default,) {final _that = this;
switch (_that) {
case _PencilRecognitionResult():
return $default(_that.latex,_that.displayLatex,_that.confidence);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String latex, @JsonKey(name: 'display_latex')  String displayLatex,  double confidence)?  $default,) {final _that = this;
switch (_that) {
case _PencilRecognitionResult() when $default != null:
return $default(_that.latex,_that.displayLatex,_that.confidence);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PencilRecognitionResult implements PencilRecognitionResult {
  const _PencilRecognitionResult({this.latex = '', @JsonKey(name: 'display_latex') this.displayLatex = '', this.confidence = 0.9});
  factory _PencilRecognitionResult.fromJson(Map<String, dynamic> json) => _$PencilRecognitionResultFromJson(json);

@override@JsonKey() final  String latex;
@override@JsonKey(name: 'display_latex') final  String displayLatex;
@override@JsonKey() final  double confidence;

/// Create a copy of PencilRecognitionResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PencilRecognitionResultCopyWith<_PencilRecognitionResult> get copyWith => __$PencilRecognitionResultCopyWithImpl<_PencilRecognitionResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PencilRecognitionResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PencilRecognitionResult&&(identical(other.latex, latex) || other.latex == latex)&&(identical(other.displayLatex, displayLatex) || other.displayLatex == displayLatex)&&(identical(other.confidence, confidence) || other.confidence == confidence));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latex,displayLatex,confidence);

@override
String toString() {
  return 'PencilRecognitionResult(latex: $latex, displayLatex: $displayLatex, confidence: $confidence)';
}


}

/// @nodoc
abstract mixin class _$PencilRecognitionResultCopyWith<$Res> implements $PencilRecognitionResultCopyWith<$Res> {
  factory _$PencilRecognitionResultCopyWith(_PencilRecognitionResult value, $Res Function(_PencilRecognitionResult) _then) = __$PencilRecognitionResultCopyWithImpl;
@override @useResult
$Res call({
 String latex,@JsonKey(name: 'display_latex') String displayLatex, double confidence
});




}
/// @nodoc
class __$PencilRecognitionResultCopyWithImpl<$Res>
    implements _$PencilRecognitionResultCopyWith<$Res> {
  __$PencilRecognitionResultCopyWithImpl(this._self, this._then);

  final _PencilRecognitionResult _self;
  final $Res Function(_PencilRecognitionResult) _then;

/// Create a copy of PencilRecognitionResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? latex = null,Object? displayLatex = null,Object? confidence = null,}) {
  return _then(_PencilRecognitionResult(
latex: null == latex ? _self.latex : latex // ignore: cast_nullable_to_non_nullable
as String,displayLatex: null == displayLatex ? _self.displayLatex : displayLatex // ignore: cast_nullable_to_non_nullable
as String,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$SubjectMastery {

@JsonKey(name: 'subject_area') String get subjectArea;@JsonKey(name: 'total_cards') int get totalCards;@JsonKey(name: 'due_cards') int get dueCards;@JsonKey(name: 'avg_stability') double get avgStability;
/// Create a copy of SubjectMastery
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubjectMasteryCopyWith<SubjectMastery> get copyWith => _$SubjectMasteryCopyWithImpl<SubjectMastery>(this as SubjectMastery, _$identity);

  /// Serializes this SubjectMastery to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubjectMastery&&(identical(other.subjectArea, subjectArea) || other.subjectArea == subjectArea)&&(identical(other.totalCards, totalCards) || other.totalCards == totalCards)&&(identical(other.dueCards, dueCards) || other.dueCards == dueCards)&&(identical(other.avgStability, avgStability) || other.avgStability == avgStability));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,subjectArea,totalCards,dueCards,avgStability);

@override
String toString() {
  return 'SubjectMastery(subjectArea: $subjectArea, totalCards: $totalCards, dueCards: $dueCards, avgStability: $avgStability)';
}


}

/// @nodoc
abstract mixin class $SubjectMasteryCopyWith<$Res>  {
  factory $SubjectMasteryCopyWith(SubjectMastery value, $Res Function(SubjectMastery) _then) = _$SubjectMasteryCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'subject_area') String subjectArea,@JsonKey(name: 'total_cards') int totalCards,@JsonKey(name: 'due_cards') int dueCards,@JsonKey(name: 'avg_stability') double avgStability
});




}
/// @nodoc
class _$SubjectMasteryCopyWithImpl<$Res>
    implements $SubjectMasteryCopyWith<$Res> {
  _$SubjectMasteryCopyWithImpl(this._self, this._then);

  final SubjectMastery _self;
  final $Res Function(SubjectMastery) _then;

/// Create a copy of SubjectMastery
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? subjectArea = null,Object? totalCards = null,Object? dueCards = null,Object? avgStability = null,}) {
  return _then(_self.copyWith(
subjectArea: null == subjectArea ? _self.subjectArea : subjectArea // ignore: cast_nullable_to_non_nullable
as String,totalCards: null == totalCards ? _self.totalCards : totalCards // ignore: cast_nullable_to_non_nullable
as int,dueCards: null == dueCards ? _self.dueCards : dueCards // ignore: cast_nullable_to_non_nullable
as int,avgStability: null == avgStability ? _self.avgStability : avgStability // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [SubjectMastery].
extension SubjectMasteryPatterns on SubjectMastery {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubjectMastery value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubjectMastery() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubjectMastery value)  $default,){
final _that = this;
switch (_that) {
case _SubjectMastery():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubjectMastery value)?  $default,){
final _that = this;
switch (_that) {
case _SubjectMastery() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'subject_area')  String subjectArea, @JsonKey(name: 'total_cards')  int totalCards, @JsonKey(name: 'due_cards')  int dueCards, @JsonKey(name: 'avg_stability')  double avgStability)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubjectMastery() when $default != null:
return $default(_that.subjectArea,_that.totalCards,_that.dueCards,_that.avgStability);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'subject_area')  String subjectArea, @JsonKey(name: 'total_cards')  int totalCards, @JsonKey(name: 'due_cards')  int dueCards, @JsonKey(name: 'avg_stability')  double avgStability)  $default,) {final _that = this;
switch (_that) {
case _SubjectMastery():
return $default(_that.subjectArea,_that.totalCards,_that.dueCards,_that.avgStability);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'subject_area')  String subjectArea, @JsonKey(name: 'total_cards')  int totalCards, @JsonKey(name: 'due_cards')  int dueCards, @JsonKey(name: 'avg_stability')  double avgStability)?  $default,) {final _that = this;
switch (_that) {
case _SubjectMastery() when $default != null:
return $default(_that.subjectArea,_that.totalCards,_that.dueCards,_that.avgStability);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SubjectMastery implements SubjectMastery {
  const _SubjectMastery({@JsonKey(name: 'subject_area') required this.subjectArea, @JsonKey(name: 'total_cards') this.totalCards = 0, @JsonKey(name: 'due_cards') this.dueCards = 0, @JsonKey(name: 'avg_stability') this.avgStability = 0.0});
  factory _SubjectMastery.fromJson(Map<String, dynamic> json) => _$SubjectMasteryFromJson(json);

@override@JsonKey(name: 'subject_area') final  String subjectArea;
@override@JsonKey(name: 'total_cards') final  int totalCards;
@override@JsonKey(name: 'due_cards') final  int dueCards;
@override@JsonKey(name: 'avg_stability') final  double avgStability;

/// Create a copy of SubjectMastery
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubjectMasteryCopyWith<_SubjectMastery> get copyWith => __$SubjectMasteryCopyWithImpl<_SubjectMastery>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SubjectMasteryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubjectMastery&&(identical(other.subjectArea, subjectArea) || other.subjectArea == subjectArea)&&(identical(other.totalCards, totalCards) || other.totalCards == totalCards)&&(identical(other.dueCards, dueCards) || other.dueCards == dueCards)&&(identical(other.avgStability, avgStability) || other.avgStability == avgStability));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,subjectArea,totalCards,dueCards,avgStability);

@override
String toString() {
  return 'SubjectMastery(subjectArea: $subjectArea, totalCards: $totalCards, dueCards: $dueCards, avgStability: $avgStability)';
}


}

/// @nodoc
abstract mixin class _$SubjectMasteryCopyWith<$Res> implements $SubjectMasteryCopyWith<$Res> {
  factory _$SubjectMasteryCopyWith(_SubjectMastery value, $Res Function(_SubjectMastery) _then) = __$SubjectMasteryCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'subject_area') String subjectArea,@JsonKey(name: 'total_cards') int totalCards,@JsonKey(name: 'due_cards') int dueCards,@JsonKey(name: 'avg_stability') double avgStability
});




}
/// @nodoc
class __$SubjectMasteryCopyWithImpl<$Res>
    implements _$SubjectMasteryCopyWith<$Res> {
  __$SubjectMasteryCopyWithImpl(this._self, this._then);

  final _SubjectMastery _self;
  final $Res Function(_SubjectMastery) _then;

/// Create a copy of SubjectMastery
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? subjectArea = null,Object? totalCards = null,Object? dueCards = null,Object? avgStability = null,}) {
  return _then(_SubjectMastery(
subjectArea: null == subjectArea ? _self.subjectArea : subjectArea // ignore: cast_nullable_to_non_nullable
as String,totalCards: null == totalCards ? _self.totalCards : totalCards // ignore: cast_nullable_to_non_nullable
as int,dueCards: null == dueCards ? _self.dueCards : dueCards // ignore: cast_nullable_to_non_nullable
as int,avgStability: null == avgStability ? _self.avgStability : avgStability // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$HomeMetrics {

@JsonKey(name: 'due_count') int get dueCount;@JsonKey(name: 'active_total') int get activeTotal;@JsonKey(name: 'backlog_count') int get backlogCount;@JsonKey(name: 'released_today_count') int get releasedTodayCount;@JsonKey(name: 'streak_days') int get streakDays;@JsonKey(name: 'calibration_accuracy_c3') double? get calibrationAccuracyC3;@JsonKey(name: 'calibration_c3_total') int get calibrationC3Total;@JsonKey(name: 'pending_hypercorrections') int get pendingHypercorrections;@JsonKey(name: 'subject_breakdown') List<SubjectMastery> get subjectBreakdown;@JsonKey(name: 'calibration_matrix') Map<String, Map<String, int>> get calibrationMatrix;
/// Create a copy of HomeMetrics
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HomeMetricsCopyWith<HomeMetrics> get copyWith => _$HomeMetricsCopyWithImpl<HomeMetrics>(this as HomeMetrics, _$identity);

  /// Serializes this HomeMetrics to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeMetrics&&(identical(other.dueCount, dueCount) || other.dueCount == dueCount)&&(identical(other.activeTotal, activeTotal) || other.activeTotal == activeTotal)&&(identical(other.backlogCount, backlogCount) || other.backlogCount == backlogCount)&&(identical(other.releasedTodayCount, releasedTodayCount) || other.releasedTodayCount == releasedTodayCount)&&(identical(other.streakDays, streakDays) || other.streakDays == streakDays)&&(identical(other.calibrationAccuracyC3, calibrationAccuracyC3) || other.calibrationAccuracyC3 == calibrationAccuracyC3)&&(identical(other.calibrationC3Total, calibrationC3Total) || other.calibrationC3Total == calibrationC3Total)&&(identical(other.pendingHypercorrections, pendingHypercorrections) || other.pendingHypercorrections == pendingHypercorrections)&&const DeepCollectionEquality().equals(other.subjectBreakdown, subjectBreakdown)&&const DeepCollectionEquality().equals(other.calibrationMatrix, calibrationMatrix));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,dueCount,activeTotal,backlogCount,releasedTodayCount,streakDays,calibrationAccuracyC3,calibrationC3Total,pendingHypercorrections,const DeepCollectionEquality().hash(subjectBreakdown),const DeepCollectionEquality().hash(calibrationMatrix));

@override
String toString() {
  return 'HomeMetrics(dueCount: $dueCount, activeTotal: $activeTotal, backlogCount: $backlogCount, releasedTodayCount: $releasedTodayCount, streakDays: $streakDays, calibrationAccuracyC3: $calibrationAccuracyC3, calibrationC3Total: $calibrationC3Total, pendingHypercorrections: $pendingHypercorrections, subjectBreakdown: $subjectBreakdown, calibrationMatrix: $calibrationMatrix)';
}


}

/// @nodoc
abstract mixin class $HomeMetricsCopyWith<$Res>  {
  factory $HomeMetricsCopyWith(HomeMetrics value, $Res Function(HomeMetrics) _then) = _$HomeMetricsCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'due_count') int dueCount,@JsonKey(name: 'active_total') int activeTotal,@JsonKey(name: 'backlog_count') int backlogCount,@JsonKey(name: 'released_today_count') int releasedTodayCount,@JsonKey(name: 'streak_days') int streakDays,@JsonKey(name: 'calibration_accuracy_c3') double? calibrationAccuracyC3,@JsonKey(name: 'calibration_c3_total') int calibrationC3Total,@JsonKey(name: 'pending_hypercorrections') int pendingHypercorrections,@JsonKey(name: 'subject_breakdown') List<SubjectMastery> subjectBreakdown,@JsonKey(name: 'calibration_matrix') Map<String, Map<String, int>> calibrationMatrix
});




}
/// @nodoc
class _$HomeMetricsCopyWithImpl<$Res>
    implements $HomeMetricsCopyWith<$Res> {
  _$HomeMetricsCopyWithImpl(this._self, this._then);

  final HomeMetrics _self;
  final $Res Function(HomeMetrics) _then;

/// Create a copy of HomeMetrics
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? dueCount = null,Object? activeTotal = null,Object? backlogCount = null,Object? releasedTodayCount = null,Object? streakDays = null,Object? calibrationAccuracyC3 = freezed,Object? calibrationC3Total = null,Object? pendingHypercorrections = null,Object? subjectBreakdown = null,Object? calibrationMatrix = null,}) {
  return _then(_self.copyWith(
dueCount: null == dueCount ? _self.dueCount : dueCount // ignore: cast_nullable_to_non_nullable
as int,activeTotal: null == activeTotal ? _self.activeTotal : activeTotal // ignore: cast_nullable_to_non_nullable
as int,backlogCount: null == backlogCount ? _self.backlogCount : backlogCount // ignore: cast_nullable_to_non_nullable
as int,releasedTodayCount: null == releasedTodayCount ? _self.releasedTodayCount : releasedTodayCount // ignore: cast_nullable_to_non_nullable
as int,streakDays: null == streakDays ? _self.streakDays : streakDays // ignore: cast_nullable_to_non_nullable
as int,calibrationAccuracyC3: freezed == calibrationAccuracyC3 ? _self.calibrationAccuracyC3 : calibrationAccuracyC3 // ignore: cast_nullable_to_non_nullable
as double?,calibrationC3Total: null == calibrationC3Total ? _self.calibrationC3Total : calibrationC3Total // ignore: cast_nullable_to_non_nullable
as int,pendingHypercorrections: null == pendingHypercorrections ? _self.pendingHypercorrections : pendingHypercorrections // ignore: cast_nullable_to_non_nullable
as int,subjectBreakdown: null == subjectBreakdown ? _self.subjectBreakdown : subjectBreakdown // ignore: cast_nullable_to_non_nullable
as List<SubjectMastery>,calibrationMatrix: null == calibrationMatrix ? _self.calibrationMatrix : calibrationMatrix // ignore: cast_nullable_to_non_nullable
as Map<String, Map<String, int>>,
  ));
}

}


/// Adds pattern-matching-related methods to [HomeMetrics].
extension HomeMetricsPatterns on HomeMetrics {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HomeMetrics value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HomeMetrics() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HomeMetrics value)  $default,){
final _that = this;
switch (_that) {
case _HomeMetrics():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HomeMetrics value)?  $default,){
final _that = this;
switch (_that) {
case _HomeMetrics() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'due_count')  int dueCount, @JsonKey(name: 'active_total')  int activeTotal, @JsonKey(name: 'backlog_count')  int backlogCount, @JsonKey(name: 'released_today_count')  int releasedTodayCount, @JsonKey(name: 'streak_days')  int streakDays, @JsonKey(name: 'calibration_accuracy_c3')  double? calibrationAccuracyC3, @JsonKey(name: 'calibration_c3_total')  int calibrationC3Total, @JsonKey(name: 'pending_hypercorrections')  int pendingHypercorrections, @JsonKey(name: 'subject_breakdown')  List<SubjectMastery> subjectBreakdown, @JsonKey(name: 'calibration_matrix')  Map<String, Map<String, int>> calibrationMatrix)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HomeMetrics() when $default != null:
return $default(_that.dueCount,_that.activeTotal,_that.backlogCount,_that.releasedTodayCount,_that.streakDays,_that.calibrationAccuracyC3,_that.calibrationC3Total,_that.pendingHypercorrections,_that.subjectBreakdown,_that.calibrationMatrix);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'due_count')  int dueCount, @JsonKey(name: 'active_total')  int activeTotal, @JsonKey(name: 'backlog_count')  int backlogCount, @JsonKey(name: 'released_today_count')  int releasedTodayCount, @JsonKey(name: 'streak_days')  int streakDays, @JsonKey(name: 'calibration_accuracy_c3')  double? calibrationAccuracyC3, @JsonKey(name: 'calibration_c3_total')  int calibrationC3Total, @JsonKey(name: 'pending_hypercorrections')  int pendingHypercorrections, @JsonKey(name: 'subject_breakdown')  List<SubjectMastery> subjectBreakdown, @JsonKey(name: 'calibration_matrix')  Map<String, Map<String, int>> calibrationMatrix)  $default,) {final _that = this;
switch (_that) {
case _HomeMetrics():
return $default(_that.dueCount,_that.activeTotal,_that.backlogCount,_that.releasedTodayCount,_that.streakDays,_that.calibrationAccuracyC3,_that.calibrationC3Total,_that.pendingHypercorrections,_that.subjectBreakdown,_that.calibrationMatrix);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'due_count')  int dueCount, @JsonKey(name: 'active_total')  int activeTotal, @JsonKey(name: 'backlog_count')  int backlogCount, @JsonKey(name: 'released_today_count')  int releasedTodayCount, @JsonKey(name: 'streak_days')  int streakDays, @JsonKey(name: 'calibration_accuracy_c3')  double? calibrationAccuracyC3, @JsonKey(name: 'calibration_c3_total')  int calibrationC3Total, @JsonKey(name: 'pending_hypercorrections')  int pendingHypercorrections, @JsonKey(name: 'subject_breakdown')  List<SubjectMastery> subjectBreakdown, @JsonKey(name: 'calibration_matrix')  Map<String, Map<String, int>> calibrationMatrix)?  $default,) {final _that = this;
switch (_that) {
case _HomeMetrics() when $default != null:
return $default(_that.dueCount,_that.activeTotal,_that.backlogCount,_that.releasedTodayCount,_that.streakDays,_that.calibrationAccuracyC3,_that.calibrationC3Total,_that.pendingHypercorrections,_that.subjectBreakdown,_that.calibrationMatrix);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HomeMetrics implements HomeMetrics {
  const _HomeMetrics({@JsonKey(name: 'due_count') this.dueCount = 0, @JsonKey(name: 'active_total') this.activeTotal = 0, @JsonKey(name: 'backlog_count') this.backlogCount = 0, @JsonKey(name: 'released_today_count') this.releasedTodayCount = 0, @JsonKey(name: 'streak_days') this.streakDays = 0, @JsonKey(name: 'calibration_accuracy_c3') this.calibrationAccuracyC3, @JsonKey(name: 'calibration_c3_total') this.calibrationC3Total = 0, @JsonKey(name: 'pending_hypercorrections') this.pendingHypercorrections = 0, @JsonKey(name: 'subject_breakdown') final  List<SubjectMastery> subjectBreakdown = const [], @JsonKey(name: 'calibration_matrix') final  Map<String, Map<String, int>> calibrationMatrix = const {}}): _subjectBreakdown = subjectBreakdown,_calibrationMatrix = calibrationMatrix;
  factory _HomeMetrics.fromJson(Map<String, dynamic> json) => _$HomeMetricsFromJson(json);

@override@JsonKey(name: 'due_count') final  int dueCount;
@override@JsonKey(name: 'active_total') final  int activeTotal;
@override@JsonKey(name: 'backlog_count') final  int backlogCount;
@override@JsonKey(name: 'released_today_count') final  int releasedTodayCount;
@override@JsonKey(name: 'streak_days') final  int streakDays;
@override@JsonKey(name: 'calibration_accuracy_c3') final  double? calibrationAccuracyC3;
@override@JsonKey(name: 'calibration_c3_total') final  int calibrationC3Total;
@override@JsonKey(name: 'pending_hypercorrections') final  int pendingHypercorrections;
 final  List<SubjectMastery> _subjectBreakdown;
@override@JsonKey(name: 'subject_breakdown') List<SubjectMastery> get subjectBreakdown {
  if (_subjectBreakdown is EqualUnmodifiableListView) return _subjectBreakdown;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_subjectBreakdown);
}

 final  Map<String, Map<String, int>> _calibrationMatrix;
@override@JsonKey(name: 'calibration_matrix') Map<String, Map<String, int>> get calibrationMatrix {
  if (_calibrationMatrix is EqualUnmodifiableMapView) return _calibrationMatrix;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_calibrationMatrix);
}


/// Create a copy of HomeMetrics
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeMetricsCopyWith<_HomeMetrics> get copyWith => __$HomeMetricsCopyWithImpl<_HomeMetrics>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HomeMetricsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeMetrics&&(identical(other.dueCount, dueCount) || other.dueCount == dueCount)&&(identical(other.activeTotal, activeTotal) || other.activeTotal == activeTotal)&&(identical(other.backlogCount, backlogCount) || other.backlogCount == backlogCount)&&(identical(other.releasedTodayCount, releasedTodayCount) || other.releasedTodayCount == releasedTodayCount)&&(identical(other.streakDays, streakDays) || other.streakDays == streakDays)&&(identical(other.calibrationAccuracyC3, calibrationAccuracyC3) || other.calibrationAccuracyC3 == calibrationAccuracyC3)&&(identical(other.calibrationC3Total, calibrationC3Total) || other.calibrationC3Total == calibrationC3Total)&&(identical(other.pendingHypercorrections, pendingHypercorrections) || other.pendingHypercorrections == pendingHypercorrections)&&const DeepCollectionEquality().equals(other._subjectBreakdown, _subjectBreakdown)&&const DeepCollectionEquality().equals(other._calibrationMatrix, _calibrationMatrix));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,dueCount,activeTotal,backlogCount,releasedTodayCount,streakDays,calibrationAccuracyC3,calibrationC3Total,pendingHypercorrections,const DeepCollectionEquality().hash(_subjectBreakdown),const DeepCollectionEquality().hash(_calibrationMatrix));

@override
String toString() {
  return 'HomeMetrics(dueCount: $dueCount, activeTotal: $activeTotal, backlogCount: $backlogCount, releasedTodayCount: $releasedTodayCount, streakDays: $streakDays, calibrationAccuracyC3: $calibrationAccuracyC3, calibrationC3Total: $calibrationC3Total, pendingHypercorrections: $pendingHypercorrections, subjectBreakdown: $subjectBreakdown, calibrationMatrix: $calibrationMatrix)';
}


}

/// @nodoc
abstract mixin class _$HomeMetricsCopyWith<$Res> implements $HomeMetricsCopyWith<$Res> {
  factory _$HomeMetricsCopyWith(_HomeMetrics value, $Res Function(_HomeMetrics) _then) = __$HomeMetricsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'due_count') int dueCount,@JsonKey(name: 'active_total') int activeTotal,@JsonKey(name: 'backlog_count') int backlogCount,@JsonKey(name: 'released_today_count') int releasedTodayCount,@JsonKey(name: 'streak_days') int streakDays,@JsonKey(name: 'calibration_accuracy_c3') double? calibrationAccuracyC3,@JsonKey(name: 'calibration_c3_total') int calibrationC3Total,@JsonKey(name: 'pending_hypercorrections') int pendingHypercorrections,@JsonKey(name: 'subject_breakdown') List<SubjectMastery> subjectBreakdown,@JsonKey(name: 'calibration_matrix') Map<String, Map<String, int>> calibrationMatrix
});




}
/// @nodoc
class __$HomeMetricsCopyWithImpl<$Res>
    implements _$HomeMetricsCopyWith<$Res> {
  __$HomeMetricsCopyWithImpl(this._self, this._then);

  final _HomeMetrics _self;
  final $Res Function(_HomeMetrics) _then;

/// Create a copy of HomeMetrics
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dueCount = null,Object? activeTotal = null,Object? backlogCount = null,Object? releasedTodayCount = null,Object? streakDays = null,Object? calibrationAccuracyC3 = freezed,Object? calibrationC3Total = null,Object? pendingHypercorrections = null,Object? subjectBreakdown = null,Object? calibrationMatrix = null,}) {
  return _then(_HomeMetrics(
dueCount: null == dueCount ? _self.dueCount : dueCount // ignore: cast_nullable_to_non_nullable
as int,activeTotal: null == activeTotal ? _self.activeTotal : activeTotal // ignore: cast_nullable_to_non_nullable
as int,backlogCount: null == backlogCount ? _self.backlogCount : backlogCount // ignore: cast_nullable_to_non_nullable
as int,releasedTodayCount: null == releasedTodayCount ? _self.releasedTodayCount : releasedTodayCount // ignore: cast_nullable_to_non_nullable
as int,streakDays: null == streakDays ? _self.streakDays : streakDays // ignore: cast_nullable_to_non_nullable
as int,calibrationAccuracyC3: freezed == calibrationAccuracyC3 ? _self.calibrationAccuracyC3 : calibrationAccuracyC3 // ignore: cast_nullable_to_non_nullable
as double?,calibrationC3Total: null == calibrationC3Total ? _self.calibrationC3Total : calibrationC3Total // ignore: cast_nullable_to_non_nullable
as int,pendingHypercorrections: null == pendingHypercorrections ? _self.pendingHypercorrections : pendingHypercorrections // ignore: cast_nullable_to_non_nullable
as int,subjectBreakdown: null == subjectBreakdown ? _self._subjectBreakdown : subjectBreakdown // ignore: cast_nullable_to_non_nullable
as List<SubjectMastery>,calibrationMatrix: null == calibrationMatrix ? _self._calibrationMatrix : calibrationMatrix // ignore: cast_nullable_to_non_nullable
as Map<String, Map<String, int>>,
  ));
}


}

/// @nodoc
mixin _$SessionOutcome {

 int get totalReviewed; int get confidentCorrect; int get hypercorrectionsTriggered; List<String> get hypercorrectionTitles; List<String> get completedCardTitles;
/// Create a copy of SessionOutcome
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionOutcomeCopyWith<SessionOutcome> get copyWith => _$SessionOutcomeCopyWithImpl<SessionOutcome>(this as SessionOutcome, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionOutcome&&(identical(other.totalReviewed, totalReviewed) || other.totalReviewed == totalReviewed)&&(identical(other.confidentCorrect, confidentCorrect) || other.confidentCorrect == confidentCorrect)&&(identical(other.hypercorrectionsTriggered, hypercorrectionsTriggered) || other.hypercorrectionsTriggered == hypercorrectionsTriggered)&&const DeepCollectionEquality().equals(other.hypercorrectionTitles, hypercorrectionTitles)&&const DeepCollectionEquality().equals(other.completedCardTitles, completedCardTitles));
}


@override
int get hashCode => Object.hash(runtimeType,totalReviewed,confidentCorrect,hypercorrectionsTriggered,const DeepCollectionEquality().hash(hypercorrectionTitles),const DeepCollectionEquality().hash(completedCardTitles));

@override
String toString() {
  return 'SessionOutcome(totalReviewed: $totalReviewed, confidentCorrect: $confidentCorrect, hypercorrectionsTriggered: $hypercorrectionsTriggered, hypercorrectionTitles: $hypercorrectionTitles, completedCardTitles: $completedCardTitles)';
}


}

/// @nodoc
abstract mixin class $SessionOutcomeCopyWith<$Res>  {
  factory $SessionOutcomeCopyWith(SessionOutcome value, $Res Function(SessionOutcome) _then) = _$SessionOutcomeCopyWithImpl;
@useResult
$Res call({
 int totalReviewed, int confidentCorrect, int hypercorrectionsTriggered, List<String> hypercorrectionTitles, List<String> completedCardTitles
});




}
/// @nodoc
class _$SessionOutcomeCopyWithImpl<$Res>
    implements $SessionOutcomeCopyWith<$Res> {
  _$SessionOutcomeCopyWithImpl(this._self, this._then);

  final SessionOutcome _self;
  final $Res Function(SessionOutcome) _then;

/// Create a copy of SessionOutcome
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? totalReviewed = null,Object? confidentCorrect = null,Object? hypercorrectionsTriggered = null,Object? hypercorrectionTitles = null,Object? completedCardTitles = null,}) {
  return _then(_self.copyWith(
totalReviewed: null == totalReviewed ? _self.totalReviewed : totalReviewed // ignore: cast_nullable_to_non_nullable
as int,confidentCorrect: null == confidentCorrect ? _self.confidentCorrect : confidentCorrect // ignore: cast_nullable_to_non_nullable
as int,hypercorrectionsTriggered: null == hypercorrectionsTriggered ? _self.hypercorrectionsTriggered : hypercorrectionsTriggered // ignore: cast_nullable_to_non_nullable
as int,hypercorrectionTitles: null == hypercorrectionTitles ? _self.hypercorrectionTitles : hypercorrectionTitles // ignore: cast_nullable_to_non_nullable
as List<String>,completedCardTitles: null == completedCardTitles ? _self.completedCardTitles : completedCardTitles // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionOutcome].
extension SessionOutcomePatterns on SessionOutcome {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionOutcome value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionOutcome() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionOutcome value)  $default,){
final _that = this;
switch (_that) {
case _SessionOutcome():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionOutcome value)?  $default,){
final _that = this;
switch (_that) {
case _SessionOutcome() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int totalReviewed,  int confidentCorrect,  int hypercorrectionsTriggered,  List<String> hypercorrectionTitles,  List<String> completedCardTitles)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionOutcome() when $default != null:
return $default(_that.totalReviewed,_that.confidentCorrect,_that.hypercorrectionsTriggered,_that.hypercorrectionTitles,_that.completedCardTitles);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int totalReviewed,  int confidentCorrect,  int hypercorrectionsTriggered,  List<String> hypercorrectionTitles,  List<String> completedCardTitles)  $default,) {final _that = this;
switch (_that) {
case _SessionOutcome():
return $default(_that.totalReviewed,_that.confidentCorrect,_that.hypercorrectionsTriggered,_that.hypercorrectionTitles,_that.completedCardTitles);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int totalReviewed,  int confidentCorrect,  int hypercorrectionsTriggered,  List<String> hypercorrectionTitles,  List<String> completedCardTitles)?  $default,) {final _that = this;
switch (_that) {
case _SessionOutcome() when $default != null:
return $default(_that.totalReviewed,_that.confidentCorrect,_that.hypercorrectionsTriggered,_that.hypercorrectionTitles,_that.completedCardTitles);case _:
  return null;

}
}

}

/// @nodoc


class _SessionOutcome implements SessionOutcome {
  const _SessionOutcome({required this.totalReviewed, required this.confidentCorrect, required this.hypercorrectionsTriggered, final  List<String> hypercorrectionTitles = const [], final  List<String> completedCardTitles = const []}): _hypercorrectionTitles = hypercorrectionTitles,_completedCardTitles = completedCardTitles;
  

@override final  int totalReviewed;
@override final  int confidentCorrect;
@override final  int hypercorrectionsTriggered;
 final  List<String> _hypercorrectionTitles;
@override@JsonKey() List<String> get hypercorrectionTitles {
  if (_hypercorrectionTitles is EqualUnmodifiableListView) return _hypercorrectionTitles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_hypercorrectionTitles);
}

 final  List<String> _completedCardTitles;
@override@JsonKey() List<String> get completedCardTitles {
  if (_completedCardTitles is EqualUnmodifiableListView) return _completedCardTitles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_completedCardTitles);
}


/// Create a copy of SessionOutcome
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionOutcomeCopyWith<_SessionOutcome> get copyWith => __$SessionOutcomeCopyWithImpl<_SessionOutcome>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionOutcome&&(identical(other.totalReviewed, totalReviewed) || other.totalReviewed == totalReviewed)&&(identical(other.confidentCorrect, confidentCorrect) || other.confidentCorrect == confidentCorrect)&&(identical(other.hypercorrectionsTriggered, hypercorrectionsTriggered) || other.hypercorrectionsTriggered == hypercorrectionsTriggered)&&const DeepCollectionEquality().equals(other._hypercorrectionTitles, _hypercorrectionTitles)&&const DeepCollectionEquality().equals(other._completedCardTitles, _completedCardTitles));
}


@override
int get hashCode => Object.hash(runtimeType,totalReviewed,confidentCorrect,hypercorrectionsTriggered,const DeepCollectionEquality().hash(_hypercorrectionTitles),const DeepCollectionEquality().hash(_completedCardTitles));

@override
String toString() {
  return 'SessionOutcome(totalReviewed: $totalReviewed, confidentCorrect: $confidentCorrect, hypercorrectionsTriggered: $hypercorrectionsTriggered, hypercorrectionTitles: $hypercorrectionTitles, completedCardTitles: $completedCardTitles)';
}


}

/// @nodoc
abstract mixin class _$SessionOutcomeCopyWith<$Res> implements $SessionOutcomeCopyWith<$Res> {
  factory _$SessionOutcomeCopyWith(_SessionOutcome value, $Res Function(_SessionOutcome) _then) = __$SessionOutcomeCopyWithImpl;
@override @useResult
$Res call({
 int totalReviewed, int confidentCorrect, int hypercorrectionsTriggered, List<String> hypercorrectionTitles, List<String> completedCardTitles
});




}
/// @nodoc
class __$SessionOutcomeCopyWithImpl<$Res>
    implements _$SessionOutcomeCopyWith<$Res> {
  __$SessionOutcomeCopyWithImpl(this._self, this._then);

  final _SessionOutcome _self;
  final $Res Function(_SessionOutcome) _then;

/// Create a copy of SessionOutcome
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? totalReviewed = null,Object? confidentCorrect = null,Object? hypercorrectionsTriggered = null,Object? hypercorrectionTitles = null,Object? completedCardTitles = null,}) {
  return _then(_SessionOutcome(
totalReviewed: null == totalReviewed ? _self.totalReviewed : totalReviewed // ignore: cast_nullable_to_non_nullable
as int,confidentCorrect: null == confidentCorrect ? _self.confidentCorrect : confidentCorrect // ignore: cast_nullable_to_non_nullable
as int,hypercorrectionsTriggered: null == hypercorrectionsTriggered ? _self.hypercorrectionsTriggered : hypercorrectionsTriggered // ignore: cast_nullable_to_non_nullable
as int,hypercorrectionTitles: null == hypercorrectionTitles ? _self._hypercorrectionTitles : hypercorrectionTitles // ignore: cast_nullable_to_non_nullable
as List<String>,completedCardTitles: null == completedCardTitles ? _self._completedCardTitles : completedCardTitles // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
