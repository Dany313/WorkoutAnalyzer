// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workout_log.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LoggedSet {
  int get reps;
  double get weight;
  double? get rpe;

  /// Create a copy of LoggedSet
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LoggedSetCopyWith<LoggedSet> get copyWith =>
      _$LoggedSetCopyWithImpl<LoggedSet>(this as LoggedSet, _$identity);

  /// Serializes this LoggedSet to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LoggedSet &&
            (identical(other.reps, reps) || other.reps == reps) &&
            (identical(other.weight, weight) || other.weight == weight) &&
            (identical(other.rpe, rpe) || other.rpe == rpe));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, reps, weight, rpe);

  @override
  String toString() {
    return 'LoggedSet(reps: $reps, weight: $weight, rpe: $rpe)';
  }
}

/// @nodoc
abstract mixin class $LoggedSetCopyWith<$Res> {
  factory $LoggedSetCopyWith(LoggedSet value, $Res Function(LoggedSet) _then) =
      _$LoggedSetCopyWithImpl;
  @useResult
  $Res call({int reps, double weight, double? rpe});
}

/// @nodoc
class _$LoggedSetCopyWithImpl<$Res> implements $LoggedSetCopyWith<$Res> {
  _$LoggedSetCopyWithImpl(this._self, this._then);

  final LoggedSet _self;
  final $Res Function(LoggedSet) _then;

  /// Create a copy of LoggedSet
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? reps = null,
    Object? weight = null,
    Object? rpe = freezed,
  }) {
    return _then(LoggedSet(
      reps: null == reps
          ? _self.reps
          : reps // ignore: cast_nullable_to_non_nullable
              as int,
      weight: null == weight
          ? _self.weight
          : weight // ignore: cast_nullable_to_non_nullable
              as double,
      rpe: freezed == rpe
          ? _self.rpe
          : rpe // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

/// Adds pattern-matching-related methods to [LoggedSet].
extension LoggedSetPatterns on LoggedSet {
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
    TResult Function(_LoggedSet value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LoggedSet() when $default != null:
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
    TResult Function(_LoggedSet value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LoggedSet():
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
    TResult? Function(_LoggedSet value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LoggedSet() when $default != null:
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
    TResult Function(int reps, double weight, double? rpe)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LoggedSet() when $default != null:
        return $default(_that.reps, _that.weight, _that.rpe);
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
    TResult Function(int reps, double weight, double? rpe) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LoggedSet():
        return $default(_that.reps, _that.weight, _that.rpe);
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
    TResult? Function(int reps, double weight, double? rpe)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LoggedSet() when $default != null:
        return $default(_that.reps, _that.weight, _that.rpe);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _LoggedSet implements LoggedSet {
  const _LoggedSet({required this.reps, required this.weight, this.rpe});
  factory _LoggedSet.fromJson(Map<String, dynamic> json) =>
      _$LoggedSetFromJson(json);

  @override
  final int reps;
  @override
  final double weight;
  @override
  final double? rpe;

  /// Create a copy of LoggedSet
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LoggedSetCopyWith<_LoggedSet> get copyWith =>
      __$LoggedSetCopyWithImpl<_LoggedSet>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$LoggedSetToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LoggedSet &&
            (identical(other.reps, reps) || other.reps == reps) &&
            (identical(other.weight, weight) || other.weight == weight) &&
            (identical(other.rpe, rpe) || other.rpe == rpe));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, reps, weight, rpe);

  @override
  String toString() {
    return 'LoggedSet(reps: $reps, weight: $weight, rpe: $rpe)';
  }
}

/// @nodoc
abstract mixin class _$LoggedSetCopyWith<$Res>
    implements $LoggedSetCopyWith<$Res> {
  factory _$LoggedSetCopyWith(
          _LoggedSet value, $Res Function(_LoggedSet) _then) =
      __$LoggedSetCopyWithImpl;
  @override
  @useResult
  $Res call({int reps, double weight, double? rpe});
}

/// @nodoc
class __$LoggedSetCopyWithImpl<$Res> implements _$LoggedSetCopyWith<$Res> {
  __$LoggedSetCopyWithImpl(this._self, this._then);

  final _LoggedSet _self;
  final $Res Function(_LoggedSet) _then;

  /// Create a copy of LoggedSet
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? reps = null,
    Object? weight = null,
    Object? rpe = freezed,
  }) {
    return _then(_LoggedSet(
      reps: null == reps
          ? _self.reps
          : reps // ignore: cast_nullable_to_non_nullable
              as int,
      weight: null == weight
          ? _self.weight
          : weight // ignore: cast_nullable_to_non_nullable
              as double,
      rpe: freezed == rpe
          ? _self.rpe
          : rpe // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

/// @nodoc
mixin _$WorkoutLog {
  String get id;
  String get exerciseId;
  String get exerciseName;
  String get planId;
  String get sessionId;

  /// Giorno dell'allenamento (solo data, ora a mezzanotte locale).
  DateTime get date;
  int get restSeconds;
  List<LoggedSet> get sets;
  String? get note;
  DateTime get createdAt;

  /// Esercizio della libreria (FR-04); null per i dati non ancora collegati.
  String? get definitionId;

  /// Allenamento a cui appartiene (FR-05); null per le registrazioni sciolte.
  String? get trainingId;

  /// Create a copy of WorkoutLog
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WorkoutLogCopyWith<WorkoutLog> get copyWith =>
      _$WorkoutLogCopyWithImpl<WorkoutLog>(this as WorkoutLog, _$identity);

  /// Serializes this WorkoutLog to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WorkoutLog &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.exerciseId, exerciseId) ||
                other.exerciseId == exerciseId) &&
            (identical(other.exerciseName, exerciseName) ||
                other.exerciseName == exerciseName) &&
            (identical(other.planId, planId) || other.planId == planId) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.date, date) || other.date == date) &&
            (identical(other.restSeconds, restSeconds) ||
                other.restSeconds == restSeconds) &&
            const DeepCollectionEquality().equals(other.sets, sets) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.definitionId, definitionId) ||
                other.definitionId == definitionId) &&
            (identical(other.trainingId, trainingId) ||
                other.trainingId == trainingId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      exerciseId,
      exerciseName,
      planId,
      sessionId,
      date,
      restSeconds,
      const DeepCollectionEquality().hash(sets),
      note,
      createdAt,
      definitionId,
      trainingId);

  @override
  String toString() {
    return 'WorkoutLog(id: $id, exerciseId: $exerciseId, exerciseName: $exerciseName, planId: $planId, sessionId: $sessionId, date: $date, restSeconds: $restSeconds, sets: $sets, note: $note, createdAt: $createdAt, definitionId: $definitionId, trainingId: $trainingId)';
  }
}

/// @nodoc
abstract mixin class $WorkoutLogCopyWith<$Res> {
  factory $WorkoutLogCopyWith(
          WorkoutLog value, $Res Function(WorkoutLog) _then) =
      _$WorkoutLogCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String exerciseId,
      String exerciseName,
      String planId,
      String sessionId,
      DateTime date,
      int restSeconds,
      List<LoggedSet> sets,
      String? note,
      DateTime createdAt,
      String? definitionId,
      String? trainingId});
}

/// @nodoc
class _$WorkoutLogCopyWithImpl<$Res> implements $WorkoutLogCopyWith<$Res> {
  _$WorkoutLogCopyWithImpl(this._self, this._then);

  final WorkoutLog _self;
  final $Res Function(WorkoutLog) _then;

  /// Create a copy of WorkoutLog
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? exerciseId = null,
    Object? exerciseName = null,
    Object? planId = null,
    Object? sessionId = null,
    Object? date = null,
    Object? restSeconds = null,
    Object? sets = null,
    Object? note = freezed,
    Object? createdAt = null,
    Object? definitionId = freezed,
    Object? trainingId = freezed,
  }) {
    return _then(WorkoutLog(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      exerciseId: null == exerciseId
          ? _self.exerciseId
          : exerciseId // ignore: cast_nullable_to_non_nullable
              as String,
      exerciseName: null == exerciseName
          ? _self.exerciseName
          : exerciseName // ignore: cast_nullable_to_non_nullable
              as String,
      planId: null == planId
          ? _self.planId
          : planId // ignore: cast_nullable_to_non_nullable
              as String,
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      date: null == date
          ? _self.date
          : date // ignore: cast_nullable_to_non_nullable
              as DateTime,
      restSeconds: null == restSeconds
          ? _self.restSeconds
          : restSeconds // ignore: cast_nullable_to_non_nullable
              as int,
      sets: null == sets
          ? _self.sets
          : sets // ignore: cast_nullable_to_non_nullable
              as List<LoggedSet>,
      note: freezed == note
          ? _self.note
          : note // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      definitionId: freezed == definitionId
          ? _self.definitionId
          : definitionId // ignore: cast_nullable_to_non_nullable
              as String?,
      trainingId: freezed == trainingId
          ? _self.trainingId
          : trainingId // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [WorkoutLog].
extension WorkoutLogPatterns on WorkoutLog {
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
    TResult Function(_WorkoutLog value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WorkoutLog() when $default != null:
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
    TResult Function(_WorkoutLog value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WorkoutLog():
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
    TResult? Function(_WorkoutLog value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WorkoutLog() when $default != null:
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
            String exerciseId,
            String exerciseName,
            String planId,
            String sessionId,
            DateTime date,
            int restSeconds,
            List<LoggedSet> sets,
            String? note,
            DateTime createdAt,
            String? definitionId,
            String? trainingId)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WorkoutLog() when $default != null:
        return $default(
            _that.id,
            _that.exerciseId,
            _that.exerciseName,
            _that.planId,
            _that.sessionId,
            _that.date,
            _that.restSeconds,
            _that.sets,
            _that.note,
            _that.createdAt,
            _that.definitionId,
            _that.trainingId);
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
            String exerciseId,
            String exerciseName,
            String planId,
            String sessionId,
            DateTime date,
            int restSeconds,
            List<LoggedSet> sets,
            String? note,
            DateTime createdAt,
            String? definitionId,
            String? trainingId)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WorkoutLog():
        return $default(
            _that.id,
            _that.exerciseId,
            _that.exerciseName,
            _that.planId,
            _that.sessionId,
            _that.date,
            _that.restSeconds,
            _that.sets,
            _that.note,
            _that.createdAt,
            _that.definitionId,
            _that.trainingId);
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
            String exerciseId,
            String exerciseName,
            String planId,
            String sessionId,
            DateTime date,
            int restSeconds,
            List<LoggedSet> sets,
            String? note,
            DateTime createdAt,
            String? definitionId,
            String? trainingId)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WorkoutLog() when $default != null:
        return $default(
            _that.id,
            _that.exerciseId,
            _that.exerciseName,
            _that.planId,
            _that.sessionId,
            _that.date,
            _that.restSeconds,
            _that.sets,
            _that.note,
            _that.createdAt,
            _that.definitionId,
            _that.trainingId);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _WorkoutLog extends WorkoutLog {
  const _WorkoutLog(
      {required this.id,
      required this.exerciseId,
      required this.exerciseName,
      required this.planId,
      required this.sessionId,
      required this.date,
      required this.restSeconds,
      required List<LoggedSet> sets,
      this.note,
      required this.createdAt,
      this.definitionId,
      this.trainingId})
      : _sets = sets,
        super._();
  factory _WorkoutLog.fromJson(Map<String, dynamic> json) =>
      _$WorkoutLogFromJson(json);

  @override
  final String id;
  @override
  final String exerciseId;
  @override
  final String exerciseName;
  @override
  final String planId;
  @override
  final String sessionId;

  /// Giorno dell'allenamento (solo data, ora a mezzanotte locale).
  @override
  final DateTime date;
  @override
  final int restSeconds;
  final List<LoggedSet> _sets;
  @override
  List<LoggedSet> get sets {
    if (_sets is EqualUnmodifiableListView) return _sets;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_sets);
  }

  @override
  final String? note;
  @override
  final DateTime createdAt;

  /// Esercizio della libreria (FR-04); null per i dati non ancora collegati.
  @override
  final String? definitionId;

  /// Allenamento a cui appartiene (FR-05); null per le registrazioni sciolte.
  @override
  final String? trainingId;

  /// Create a copy of WorkoutLog
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WorkoutLogCopyWith<_WorkoutLog> get copyWith =>
      __$WorkoutLogCopyWithImpl<_WorkoutLog>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$WorkoutLogToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WorkoutLog &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.exerciseId, exerciseId) ||
                other.exerciseId == exerciseId) &&
            (identical(other.exerciseName, exerciseName) ||
                other.exerciseName == exerciseName) &&
            (identical(other.planId, planId) || other.planId == planId) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.date, date) || other.date == date) &&
            (identical(other.restSeconds, restSeconds) ||
                other.restSeconds == restSeconds) &&
            const DeepCollectionEquality().equals(other._sets, _sets) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.definitionId, definitionId) ||
                other.definitionId == definitionId) &&
            (identical(other.trainingId, trainingId) ||
                other.trainingId == trainingId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      exerciseId,
      exerciseName,
      planId,
      sessionId,
      date,
      restSeconds,
      const DeepCollectionEquality().hash(_sets),
      note,
      createdAt,
      definitionId,
      trainingId);

  @override
  String toString() {
    return 'WorkoutLog(id: $id, exerciseId: $exerciseId, exerciseName: $exerciseName, planId: $planId, sessionId: $sessionId, date: $date, restSeconds: $restSeconds, sets: $sets, note: $note, createdAt: $createdAt, definitionId: $definitionId, trainingId: $trainingId)';
  }
}

/// @nodoc
abstract mixin class _$WorkoutLogCopyWith<$Res>
    implements $WorkoutLogCopyWith<$Res> {
  factory _$WorkoutLogCopyWith(
          _WorkoutLog value, $Res Function(_WorkoutLog) _then) =
      __$WorkoutLogCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String exerciseId,
      String exerciseName,
      String planId,
      String sessionId,
      DateTime date,
      int restSeconds,
      List<LoggedSet> sets,
      String? note,
      DateTime createdAt,
      String? definitionId,
      String? trainingId});
}

/// @nodoc
class __$WorkoutLogCopyWithImpl<$Res> implements _$WorkoutLogCopyWith<$Res> {
  __$WorkoutLogCopyWithImpl(this._self, this._then);

  final _WorkoutLog _self;
  final $Res Function(_WorkoutLog) _then;

  /// Create a copy of WorkoutLog
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? exerciseId = null,
    Object? exerciseName = null,
    Object? planId = null,
    Object? sessionId = null,
    Object? date = null,
    Object? restSeconds = null,
    Object? sets = null,
    Object? note = freezed,
    Object? createdAt = null,
    Object? definitionId = freezed,
    Object? trainingId = freezed,
  }) {
    return _then(_WorkoutLog(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      exerciseId: null == exerciseId
          ? _self.exerciseId
          : exerciseId // ignore: cast_nullable_to_non_nullable
              as String,
      exerciseName: null == exerciseName
          ? _self.exerciseName
          : exerciseName // ignore: cast_nullable_to_non_nullable
              as String,
      planId: null == planId
          ? _self.planId
          : planId // ignore: cast_nullable_to_non_nullable
              as String,
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      date: null == date
          ? _self.date
          : date // ignore: cast_nullable_to_non_nullable
              as DateTime,
      restSeconds: null == restSeconds
          ? _self.restSeconds
          : restSeconds // ignore: cast_nullable_to_non_nullable
              as int,
      sets: null == sets
          ? _self._sets
          : sets // ignore: cast_nullable_to_non_nullable
              as List<LoggedSet>,
      note: freezed == note
          ? _self.note
          : note // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      definitionId: freezed == definitionId
          ? _self.definitionId
          : definitionId // ignore: cast_nullable_to_non_nullable
              as String?,
      trainingId: freezed == trainingId
          ? _self.trainingId
          : trainingId // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
