class OperationResult<T> {
  final bool success;
  final String message;
  final T? data;
  final bool isDemoSimulation;

  const OperationResult({
    required this.success,
    required this.message,
    this.data,
    this.isDemoSimulation = true,
  });

  factory OperationResult.ok({
    required String message,
    T? data,
    bool isDemoSimulation = true,
  }) {
    return OperationResult(
      success: true,
      message: message,
      data: data,
      isDemoSimulation: isDemoSimulation,
    );
  }

  factory OperationResult.fail({
    required String message,
    T? data,
  }) {
    return OperationResult(
      success: false,
      message: message,
      data: data,
      isDemoSimulation: false,
    );
  }
}
