import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../core/security/secure_storage_service.dart";
import "../../core/database/app_database.dart";

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? employeeId;

  const AuthState({this.isAuthenticated = false, this.isLoading = true, this.employeeId});

  AuthState copyWith({bool? isAuthenticated, bool? isLoading, String? employeeId}) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      employeeId: employeeId ?? this.employeeId,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final token = await SecureStorageService.getToken();
    final employeeId = await SecureStorageService.getEmployeeId();
    state = state.copyWith(isAuthenticated: token != null, isLoading: false, employeeId: employeeId);
  }

  void setAuthenticated(String employeeId) {
    state = state.copyWith(isAuthenticated: true, employeeId: employeeId, isLoading: false);
  }

  Future<void> logout(AppDatabase db) async {
    await SecureStorageService.clearSession();
    await db.clearAllData();
    state = const AuthState(isAuthenticated: false, isLoading: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());
