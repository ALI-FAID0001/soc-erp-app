import "../../data/datasources/remote/api_service.dart";

enum ChangePasswordFailure { wrongCurrentPassword, weakPassword, noConnection, serverError }

class ChangePasswordResult {
  final bool success;
  final ChangePasswordFailure? failure;
  ChangePasswordResult.success() : success = true, failure = null;
  ChangePasswordResult.failure(this.failure) : success = false;
}

class ChangePasswordUseCase {
  ChangePasswordUseCase(this._api);
  final ApiService _api;

  Future<ChangePasswordResult> execute({required String employeeId, required String currentPassword, required String newPassword}) async {
    if (newPassword.length < 6) return ChangePasswordResult.failure(ChangePasswordFailure.weakPassword);
    try {
      await _api.changePassword(employeeId: employeeId, currentPassword: currentPassword, newPassword: newPassword);
      return ChangePasswordResult.success();
    } on Exception catch (e) {
      final message = e.toString();
      if (message.contains("401") || message.contains("403")) return ChangePasswordResult.failure(ChangePasswordFailure.wrongCurrentPassword);
      if (message.contains("SocketException") || message.contains("timeout")) return ChangePasswordResult.failure(ChangePasswordFailure.noConnection);
      return ChangePasswordResult.failure(ChangePasswordFailure.serverError);
    }
  }
}
