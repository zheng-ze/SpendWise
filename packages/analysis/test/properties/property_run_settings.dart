import 'dart:io';

const _defaultSeed = 703;

int get propertySeed => _override('PROPERTY_SEED') ?? _defaultSeed;

int propertyRuns(int fallback) => _override('PROPERTY_RUNS') ?? fallback;

int? _override(String name) => int.tryParse(Platform.environment[name] ?? '');
