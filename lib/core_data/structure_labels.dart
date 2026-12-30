String baseStructureTypeName(String typeName) {
  for (final suffix in const ['_lower', '_upper']) {
    if (typeName.endsWith(suffix)) {
      return typeName.substring(0, typeName.length - suffix.length);
    }
  }
  return typeName;
}
