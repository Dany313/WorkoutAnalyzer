// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'training.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Training {
  String get id;
  String get planId;
  String get sessionId;

  /// Copia del nome, per lo storico se la seduta viene rinominata o eliminata.
  String get sessionName;
  DateTime get startedAt;

  /// null = in corso.
  DateTime? get endedAt;

  /// Partito da solo al primo esercizio salvato: la durata è approssimata.
  bool get autoStarted;

  /// Com'è andata: 1 😫, 2 😐, 3 🙂, 4 💪.
  int? get feeling;
  String? get note;

  /// Create a copy of Training
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TrainingCopyWith<Training> get copyWith =>
      _$TrainingCopyWithImpl<Training>(this as Training, _$identity);

  /// Serializes this Training to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Training &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.planId, planId) || other.planId == planId) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.sessionName, sessionName) ||
                other.sessionName == sessionName) &&
            (identical(other.startedAt, startedAt) ||
                other.startedAt == startedAt) &&
            (identical(other.endedAt, endedAt) || other.endedAt == endedAt) &&
            (identical(other.autoStarted, autoStarted) ||
                other.autoStarted == autoStarted) &&
            (identical(other.feeling, feeling) || other.feeling == feeling) &&
            (identical(other.note, note) || other.note == note));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, planId, sessionId,
      sessionName, startedAt, endedAt, autoStarted, feeling, note);

  @override
  String toString() {
    return 'Training(id: $id, planId: $planId, sessionId: $sessionId, sessionName: $sessionName, startedAt: $startedAt, endedAt: $endedAt, autoStarted: $autoStarted, feeling: $feeling, note: $note)';
  }
}

/// @nodoc
abstract mixin class $TrainingCopyWith<$Res> {
  factory $TrainingCopyWith(Training value, $Res Function(Training) _then) =
      _$TrainingCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String planId,
      String sessionId,
      String sessionName,
      DateTime startedAt,
      DateTime? endedAt,
      bool autoStarted,
      int? feeling,
      String? note});
}

/// @nodoc
class _$TrainingCopyWithImpl<$Res> implements $TrainingCopyWith<$Res> {
  _$TrainingCopyWithImpl(this._self, this._then);

  final Training _self;
  final $Res Function(Training) _then;

  /// Create a copy of Training
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? planId = null,
    Object? sessionId = null,
    Object? sessionName = null,
    Object? startedAt = null,
    Object? endedAt = freezed,
    Object? autoStarted = null,
    Object? feeling = freezed,
    Object? note = freezed,
  }) {
    return _then(Training(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      planId: null == planId
          ? _self.planId
          : planId // ignore: cast_nullable_to_non_nullable
              as String,
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      sessionName: null == sessionName
          ? _self.sessionName
          : sessionName // ignore: cast_nullable_to_non_nullable
              as String,
      startedAt: null == startedAt
          ? _self.startedAt
          : startedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      endedAt: freezed == endedAt
          ? _self.endedAt
          : endedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      autoStarted: null == autoStarted
          ? _self.autoStarted
          : autoStarted // ignore: cast_nullable_to_non_nullable
              as bool,
      feeling: freezed == feeling
          ? _self.feeling
          : feeling // ignore: cast_nullable_to_non_nullable
              as int?,
      note: freezed == note
          ? _self.note
          : note // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [Training].
extension TrainingPatterns on Training {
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

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_Training value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Training() when $default != null:
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_Training value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Training():
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_Training value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Training() when $default != null:
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            String id,
            String planId,
            String sessionId,
            String sessionName,
            DateTime startedAt,
            DateTime? endedAt,
            bool autoStarted,
            int? feeling,
            String? note)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Training() when $default != null:
        return $default(
            _that.id,
            _that.planId,
            _that.sessionId,
            _that.sessionName,
            _that.startedAt,
            _that.endedAt,
            _that.autoStarted,
            _that.feeling,
            _that.note);
      case _:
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

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            String id,
            String planId,
            String sessionId,
            String sessionName,
            DateTime startedAt,
            DateTime? endedAt,
            bool autoStarted,
            int? feeling,
            String? note)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Training():
        return $default(
            _that.id,
            _that.planId,
            _that.sessionId,
            _that.sessionName,
            _that.startedAt,
            _that.endedAt,
            _that.autoStarted,
            _that.feeling,
            _that.note);
      case _:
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

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            String id,
            String planId,
            String sessionId,
            String sessionName,
            DateTime startedAt,
            DateTime? endedAt,
            bool autoStarted,
            int? feeling,
            String? note)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Training() when $default != null:
        return $default(
            _that.id,
            _that.planId,
            _that.sessionId,
            _that.sessionName,
            _that.startedAt,
            _that.endedAt,
            _that.autoStarted,
            _that.feeling,
            _that.note);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Training extends Training {
  const _Training(
      {required this.id,
      required this.planId,
      required this.sessionId,
      required this.sessionName,
      required this.startedAt,
      this.endedAt,
      this.autoStarted = false,
      this.feeling,
      this.note})
      : super._();
  factory _Training.fromJson(Map<String, dynamic> json) =>
      _$TrainingFromJson(json);

  @override
  final String id;
  @override
  final String planId;
  @override
  final String sessionId;

  /// Copia del nome, per lo storico se la seduta viene rinominata o eliminata.
  @override
  final String sessionName;
  @override
  final DateTime startedAt;

  /// null = in corso.
  @override
  final DateTime? endedAt;

  /// Partito da solo al primo esercizio salvato: la durata è approssimata.
  @override
  @JsonKey()
  final bool autoStarted;

  /// Com'è andata: 1 😫, 2 😐, 3 🙂, 4 💪.
  @override
  final int? feeling;
  @override
  final String? note;

  /// Create a copy of Training
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$TrainingCopyWith<_Training> get copyWith =>
      __$TrainingCopyWithImpl<_Training>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$TrainingToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Training &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.planId, planId) || other.planId == planId) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.sessionName, sessionName) ||
                other.sessionName == sessionName) &&
            (identical(other.startedAt, startedAt) ||
                other.startedAt == startedAt) &&
            (identical(other.endedAt, endedAt) || other.endedAt == endedAt) &&
            (identical(other.autoStarted, autoStarted) ||
                other.autoStarted == autoStarted) &&
            (identical(other.feeling, feeling) || other.feeling == feeling) &&
            (identical(other.note, note) || other.note == note));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, planId, sessionId,
      sessionName, startedAt, endedAt, autoStarted, feeling, note);

  @override
  String toString() {
    return 'Training(id: $id, planId: $planId, sessionId: $sessionId, sessionName: $sessionName, startedAt: $startedAt, endedAt: $endedAt, autoStarted: $autoStarted, feeling: $feeling, note: $note)';
  }
}

/// @nodoc
abstract mixin class _$TrainingCopyWith<$Res>
    implements $TrainingCopyWith<$Res> {
  factory _$TrainingCopyWith(_Training value, $Res Function(_Training) _then) =
      __$TrainingCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String planId,
      String sessionId,
      String sessionName,
      DateTime startedAt,
      DateTime? endedAt,
      bool autoStarted,
      int? feeling,
      String? note});
}

/// @nodoc
class __$TrainingCopyWithImpl<$Res> implements _$TrainingCopyWith<$Res> {
  __$TrainingCopyWithImpl(this._self, this._then);

  final _Training _self;
  final $Res Function(_Training) _then;

  /// Create a copy of Training
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? planId = null,
    Object? sessionId = null,
    Object? sessionName = null,
    Object? startedAt = null,
    Object? endedAt = freezed,
    Object? autoStarted = null,
    Object? feeling = freezed,
    Object? note = freezed,
  }) {
    return _then(_Training(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      planId: null == planId
          ? _self.planId
          : planId // ignore: cast_nullable_to_non_nullable
              as String,
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      sessionName: null == sessionName
          ? _self.sessionName
          : sessionName // ignore: cast_nullable_to_non_nullable
              as String,
      startedAt: null == startedAt
          ? _self.startedAt
          : startedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      endedAt: freezed == endedAt
          ? _self.endedAt
          : endedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      autoStarted: null == autoStarted
          ? _self.autoStarted
          : autoStarted // ignore: cast_nullable_to_non_nullable
              as bool,
      feeling: freezed == feeling
          ? _self.feeling
          : feeling // ignore: cast_nullable_to_non_nullable
              as int?,
      note: freezed == note
          ? _self.note
          : note // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
