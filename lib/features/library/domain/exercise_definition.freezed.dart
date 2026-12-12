// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'exercise_definition.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ExerciseDefinition {
  String get id;
  String get name;
  List<String> get aliases;
  @JsonKey(unknownEnumValue: MuscleGroup.altro)
  MuscleGroup? get primaryMuscle;
  List<MuscleGroup> get secondaryMuscles;
  @JsonKey(unknownEnumValue: Equipment.altro)
  Equipment? get equipment;

  /// Nota fissa (FR-06): regolazioni, presa, attenzioni. Vale in tutte le schede.
  String? get note;

  /// Progressione (FR-03), valida in tutte le schede.
  double get weightIncrement;
  bool get progressionEnabled;

  /// Creato dall'utente (non dal catalogo).
  bool get isCustom;

  /// Eliminato o unito a un altro: non compare più nella libreria,
  /// ma resta per lo storico già registrato.
  bool get archived;

  /// Se è stato unito: l'esercizio che ne ha preso il posto.
  String? get mergedInto;

  /// Create a copy of ExerciseDefinition
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ExerciseDefinitionCopyWith<ExerciseDefinition> get copyWith =>
      _$ExerciseDefinitionCopyWithImpl<ExerciseDefinition>(
          this as ExerciseDefinition, _$identity);

  /// Serializes this ExerciseDefinition to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ExerciseDefinition &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            const DeepCollectionEquality().equals(other.aliases, aliases) &&
            (identical(other.primaryMuscle, primaryMuscle) ||
                other.primaryMuscle == primaryMuscle) &&
            const DeepCollectionEquality()
                .equals(other.secondaryMuscles, secondaryMuscles) &&
            (identical(other.equipment, equipment) ||
                other.equipment == equipment) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.weightIncrement, weightIncrement) ||
                other.weightIncrement == weightIncrement) &&
            (identical(other.progressionEnabled, progressionEnabled) ||
                other.progressionEnabled == progressionEnabled) &&
            (identical(other.isCustom, isCustom) ||
                other.isCustom == isCustom) &&
            (identical(other.archived, archived) ||
                other.archived == archived) &&
            (identical(other.mergedInto, mergedInto) ||
                other.mergedInto == mergedInto));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      name,
      const DeepCollectionEquality().hash(aliases),
      primaryMuscle,
      const DeepCollectionEquality().hash(secondaryMuscles),
      equipment,
      note,
      weightIncrement,
      progressionEnabled,
      isCustom,
      archived,
      mergedInto);

  @override
  String toString() {
    return 'ExerciseDefinition(id: $id, name: $name, aliases: $aliases, primaryMuscle: $primaryMuscle, secondaryMuscles: $secondaryMuscles, equipment: $equipment, note: $note, weightIncrement: $weightIncrement, progressionEnabled: $progressionEnabled, isCustom: $isCustom, archived: $archived, mergedInto: $mergedInto)';
  }
}

/// @nodoc
abstract mixin class $ExerciseDefinitionCopyWith<$Res> {
  factory $ExerciseDefinitionCopyWith(
          ExerciseDefinition value, $Res Function(ExerciseDefinition) _then) =
      _$ExerciseDefinitionCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String name,
      List<String> aliases,
      @JsonKey(unknownEnumValue: MuscleGroup.altro) MuscleGroup? primaryMuscle,
      List<MuscleGroup> secondaryMuscles,
      @JsonKey(unknownEnumValue: Equipment.altro) Equipment? equipment,
      String? note,
      double weightIncrement,
      bool progressionEnabled,
      bool isCustom,
      bool archived,
      String? mergedInto});
}

/// @nodoc
class _$ExerciseDefinitionCopyWithImpl<$Res>
    implements $ExerciseDefinitionCopyWith<$Res> {
  _$ExerciseDefinitionCopyWithImpl(this._self, this._then);

  final ExerciseDefinition _self;
  final $Res Function(ExerciseDefinition) _then;

  /// Create a copy of ExerciseDefinition
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? aliases = null,
    Object? primaryMuscle = freezed,
    Object? secondaryMuscles = null,
    Object? equipment = freezed,
    Object? note = freezed,
    Object? weightIncrement = null,
    Object? progressionEnabled = null,
    Object? isCustom = null,
    Object? archived = null,
    Object? mergedInto = freezed,
  }) {
    return _then(ExerciseDefinition(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      aliases: null == aliases
          ? _self.aliases
          : aliases // ignore: cast_nullable_to_non_nullable
              as List<String>,
      primaryMuscle: freezed == primaryMuscle
          ? _self.primaryMuscle
          : primaryMuscle // ignore: cast_nullable_to_non_nullable
              as MuscleGroup?,
      secondaryMuscles: null == secondaryMuscles
          ? _self.secondaryMuscles
          : secondaryMuscles // ignore: cast_nullable_to_non_nullable
              as List<MuscleGroup>,
      equipment: freezed == equipment
          ? _self.equipment
          : equipment // ignore: cast_nullable_to_non_nullable
              as Equipment?,
      note: freezed == note
          ? _self.note
          : note // ignore: cast_nullable_to_non_nullable
              as String?,
      weightIncrement: null == weightIncrement
          ? _self.weightIncrement
          : weightIncrement // ignore: cast_nullable_to_non_nullable
              as double,
      progressionEnabled: null == progressionEnabled
          ? _self.progressionEnabled
          : progressionEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      isCustom: null == isCustom
          ? _self.isCustom
          : isCustom // ignore: cast_nullable_to_non_nullable
              as bool,
      archived: null == archived
          ? _self.archived
          : archived // ignore: cast_nullable_to_non_nullable
              as bool,
      mergedInto: freezed == mergedInto
          ? _self.mergedInto
          : mergedInto // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [ExerciseDefinition].
extension ExerciseDefinitionPatterns on ExerciseDefinition {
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
    TResult Function(_ExerciseDefinition value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ExerciseDefinition() when $default != null:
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
    TResult Function(_ExerciseDefinition value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExerciseDefinition():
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
    TResult? Function(_ExerciseDefinition value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExerciseDefinition() when $default != null:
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
            String name,
            List<String> aliases,
            @JsonKey(unknownEnumValue: MuscleGroup.altro)
            MuscleGroup? primaryMuscle,
            List<MuscleGroup> secondaryMuscles,
            @JsonKey(unknownEnumValue: Equipment.altro) Equipment? equipment,
            String? note,
            double weightIncrement,
            bool progressionEnabled,
            bool isCustom,
            bool archived,
            String? mergedInto)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ExerciseDefinition() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.aliases,
            _that.primaryMuscle,
            _that.secondaryMuscles,
            _that.equipment,
            _that.note,
            _that.weightIncrement,
            _that.progressionEnabled,
            _that.isCustom,
            _that.archived,
            _that.mergedInto);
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
            String name,
            List<String> aliases,
            @JsonKey(unknownEnumValue: MuscleGroup.altro)
            MuscleGroup? primaryMuscle,
            List<MuscleGroup> secondaryMuscles,
            @JsonKey(unknownEnumValue: Equipment.altro) Equipment? equipment,
            String? note,
            double weightIncrement,
            bool progressionEnabled,
            bool isCustom,
            bool archived,
            String? mergedInto)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExerciseDefinition():
        return $default(
            _that.id,
            _that.name,
            _that.aliases,
            _that.primaryMuscle,
            _that.secondaryMuscles,
            _that.equipment,
            _that.note,
            _that.weightIncrement,
            _that.progressionEnabled,
            _that.isCustom,
            _that.archived,
            _that.mergedInto);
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
            String name,
            List<String> aliases,
            @JsonKey(unknownEnumValue: MuscleGroup.altro)
            MuscleGroup? primaryMuscle,
            List<MuscleGroup> secondaryMuscles,
            @JsonKey(unknownEnumValue: Equipment.altro) Equipment? equipment,
            String? note,
            double weightIncrement,
            bool progressionEnabled,
            bool isCustom,
            bool archived,
            String? mergedInto)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExerciseDefinition() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.aliases,
            _that.primaryMuscle,
            _that.secondaryMuscles,
            _that.equipment,
            _that.note,
            _that.weightIncrement,
            _that.progressionEnabled,
            _that.isCustom,
            _that.archived,
            _that.mergedInto);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ExerciseDefinition extends ExerciseDefinition {
  const _ExerciseDefinition(
      {required this.id,
      required this.name,
      List<String> aliases = const [],
      @JsonKey(unknownEnumValue: MuscleGroup.altro) this.primaryMuscle,
      List<MuscleGroup> secondaryMuscles = const [],
      @JsonKey(unknownEnumValue: Equipment.altro) this.equipment,
      this.note,
      this.weightIncrement = 2.5,
      this.progressionEnabled = true,
      this.isCustom = false,
      this.archived = false,
      this.mergedInto})
      : _aliases = aliases,
        _secondaryMuscles = secondaryMuscles,
        super._();
  factory _ExerciseDefinition.fromJson(Map<String, dynamic> json) =>
      _$ExerciseDefinitionFromJson(json);

  @override
  final String id;
  @override
  final String name;
  final List<String> _aliases;
  @override
  @JsonKey()
  List<String> get aliases {
    if (_aliases is EqualUnmodifiableListView) return _aliases;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_aliases);
  }

  @override
  @JsonKey(unknownEnumValue: MuscleGroup.altro)
  final MuscleGroup? primaryMuscle;
  final List<MuscleGroup> _secondaryMuscles;
  @override
  @JsonKey()
  List<MuscleGroup> get secondaryMuscles {
    if (_secondaryMuscles is EqualUnmodifiableListView)
      return _secondaryMuscles;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_secondaryMuscles);
  }

  @override
  @JsonKey(unknownEnumValue: Equipment.altro)
  final Equipment? equipment;

  /// Nota fissa (FR-06): regolazioni, presa, attenzioni. Vale in tutte le schede.
  @override
  final String? note;

  /// Progressione (FR-03), valida in tutte le schede.
  @override
  @JsonKey()
  final double weightIncrement;
  @override
  @JsonKey()
  final bool progressionEnabled;

  /// Creato dall'utente (non dal catalogo).
  @override
  @JsonKey()
  final bool isCustom;

  /// Eliminato o unito a un altro: non compare più nella libreria,
  /// ma resta per lo storico già registrato.
  @override
  @JsonKey()
  final bool archived;

  /// Se è stato unito: l'esercizio che ne ha preso il posto.
  @override
  final String? mergedInto;

  /// Create a copy of ExerciseDefinition
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ExerciseDefinitionCopyWith<_ExerciseDefinition> get copyWith =>
      __$ExerciseDefinitionCopyWithImpl<_ExerciseDefinition>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ExerciseDefinitionToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ExerciseDefinition &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            const DeepCollectionEquality().equals(other._aliases, _aliases) &&
            (identical(other.primaryMuscle, primaryMuscle) ||
                other.primaryMuscle == primaryMuscle) &&
            const DeepCollectionEquality()
                .equals(other._secondaryMuscles, _secondaryMuscles) &&
            (identical(other.equipment, equipment) ||
                other.equipment == equipment) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.weightIncrement, weightIncrement) ||
                other.weightIncrement == weightIncrement) &&
            (identical(other.progressionEnabled, progressionEnabled) ||
                other.progressionEnabled == progressionEnabled) &&
            (identical(other.isCustom, isCustom) ||
                other.isCustom == isCustom) &&
            (identical(other.archived, archived) ||
                other.archived == archived) &&
            (identical(other.mergedInto, mergedInto) ||
                other.mergedInto == mergedInto));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      name,
      const DeepCollectionEquality().hash(_aliases),
      primaryMuscle,
      const DeepCollectionEquality().hash(_secondaryMuscles),
      equipment,
      note,
      weightIncrement,
      progressionEnabled,
      isCustom,
      archived,
      mergedInto);

  @override
  String toString() {
    return 'ExerciseDefinition(id: $id, name: $name, aliases: $aliases, primaryMuscle: $primaryMuscle, secondaryMuscles: $secondaryMuscles, equipment: $equipment, note: $note, weightIncrement: $weightIncrement, progressionEnabled: $progressionEnabled, isCustom: $isCustom, archived: $archived, mergedInto: $mergedInto)';
  }
}

/// @nodoc
abstract mixin class _$ExerciseDefinitionCopyWith<$Res>
    implements $ExerciseDefinitionCopyWith<$Res> {
  factory _$ExerciseDefinitionCopyWith(
          _ExerciseDefinition value, $Res Function(_ExerciseDefinition) _then) =
      __$ExerciseDefinitionCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String name,
      List<String> aliases,
      @JsonKey(unknownEnumValue: MuscleGroup.altro) MuscleGroup? primaryMuscle,
      List<MuscleGroup> secondaryMuscles,
      @JsonKey(unknownEnumValue: Equipment.altro) Equipment? equipment,
      String? note,
      double weightIncrement,
      bool progressionEnabled,
      bool isCustom,
      bool archived,
      String? mergedInto});
}

/// @nodoc
class __$ExerciseDefinitionCopyWithImpl<$Res>
    implements _$ExerciseDefinitionCopyWith<$Res> {
  __$ExerciseDefinitionCopyWithImpl(this._self, this._then);

  final _ExerciseDefinition _self;
  final $Res Function(_ExerciseDefinition) _then;

  /// Create a copy of ExerciseDefinition
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? aliases = null,
    Object? primaryMuscle = freezed,
    Object? secondaryMuscles = null,
    Object? equipment = freezed,
    Object? note = freezed,
    Object? weightIncrement = null,
    Object? progressionEnabled = null,
    Object? isCustom = null,
    Object? archived = null,
    Object? mergedInto = freezed,
  }) {
    return _then(_ExerciseDefinition(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      aliases: null == aliases
          ? _self._aliases
          : aliases // ignore: cast_nullable_to_non_nullable
              as List<String>,
      primaryMuscle: freezed == primaryMuscle
          ? _self.primaryMuscle
          : primaryMuscle // ignore: cast_nullable_to_non_nullable
              as MuscleGroup?,
      secondaryMuscles: null == secondaryMuscles
          ? _self._secondaryMuscles
          : secondaryMuscles // ignore: cast_nullable_to_non_nullable
              as List<MuscleGroup>,
      equipment: freezed == equipment
          ? _self.equipment
          : equipment // ignore: cast_nullable_to_non_nullable
              as Equipment?,
      note: freezed == note
          ? _self.note
          : note // ignore: cast_nullable_to_non_nullable
              as String?,
      weightIncrement: null == weightIncrement
          ? _self.weightIncrement
          : weightIncrement // ignore: cast_nullable_to_non_nullable
              as double,
      progressionEnabled: null == progressionEnabled
          ? _self.progressionEnabled
          : progressionEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      isCustom: null == isCustom
          ? _self.isCustom
          : isCustom // ignore: cast_nullable_to_non_nullable
              as bool,
      archived: null == archived
          ? _self.archived
          : archived // ignore: cast_nullable_to_non_nullable
              as bool,
      mergedInto: freezed == mergedInto
          ? _self.mergedInto
          : mergedInto // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
