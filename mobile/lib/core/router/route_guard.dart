import 'package:flutter/material.dart';
import '../services/permissions_service.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';

class RouteGuard {
  /// Checks if the user has the required permission or role
  static String? checkAuthorization({
    required AuthState authState,
    required PermissionsService permissionsService,
    List<String>? requiredPermissions,
    List<String>? requiredRoles,
  }) {
    if (authState is! AuthAuthenticated) {
      return '/login';
    }

    final user = authState.user;

    // 1. Role-based check (Fast path)
    if (requiredRoles != null && requiredRoles.isNotEmpty) {
      if (requiredRoles.contains(user.role)) {
        return null; // Authorized
      }
    }

    // 2. Permission-based check
    if (requiredPermissions != null && requiredPermissions.isNotEmpty) {
      if (permissionsService.hasAnyPermission(requiredPermissions)) {
        return null; // Authorized
      }
    }

    // If roles/permissions are defined but none matched
    if ((requiredRoles != null && requiredRoles.isNotEmpty) || 
        (requiredPermissions != null && requiredPermissions.isNotEmpty)) {
      debugPrint('🚫 RouteGuard: Access denied for ${user.email} (Role: ${user.role})');
      return '/access-denied';
    }

    return null; // No guards defined, let it through
  }
}
