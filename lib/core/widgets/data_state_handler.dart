import 'package:flutter/material.dart';

/// Widget flexible para manejar estados de datos (cargando, error, vacío, contenido).
class DataStateHandler<T> extends StatelessWidget {
  final bool isLoading;
  final String? error;
  final T? data;
  final Widget Function(T data) contentBuilder;
  final Widget Function()? loadingBuilder;
  final Widget Function(String error)? errorBuilder;
  final Widget Function()? emptyBuilder;
  final bool Function(T? data)? isEmpty;

  const DataStateHandler({
    super.key,
    required this.isLoading,
    required this.error,
    required this.data,
    required this.contentBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.emptyBuilder,
    this.isEmpty,
  });

  @override
  Widget build(BuildContext context) {
    // Cargando
    if (isLoading) {
      return loadingBuilder?.call() ?? const Center(child: CircularProgressIndicator());
    }

    // Error
    if (error != null) {
      return errorBuilder?.call(error!) ?? _defaultErrorWidget(context, error!);
    }

    // Vacío
    final checkEmpty = isEmpty ?? _defaultIsEmpty;
    if (checkEmpty(data)) {
      return emptyBuilder?.call() ?? _defaultEmptyWidget(context);
    }

    // Contenido
    return contentBuilder(data as T);
  }

  bool _defaultIsEmpty(T? data) {
    if (data == null) return true;
    if (data is List) return (data as List).isEmpty;
    return false;
  }

  Widget _defaultErrorWidget(BuildContext context, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Ocurrió un error',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultEmptyWidget(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No hay datos disponibles',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
