class PermissionHelper {
  PermissionHelper._();

  static bool can(
    String permissionSlug, {
    required bool isOwner,
    required bool isPlatformAdmin,
    required List<String> permissions,
  }) {
    if (isOwner || isPlatformAdmin) return true;
    return permissions.contains(permissionSlug);
  }
}
