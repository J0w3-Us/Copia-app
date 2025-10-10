import 'package:flutter/material.dart';

/// Un widget genérico para manejar y mostrar estados comunes de datos (carga, error, éxito).
class DataStateView<T> extends StatelessWidget {
  /// El estado de carga. Si es true, muestra un CircularProgressIndicator.
  final bool isLoading;
  /// El mensaje de error. Si no es nulo, muestra un mensaje de error.
  final String? error;
  /// Los datos a mostrar. Se usa para verificar si la lista de contenido está vacía.
  final List<T> data;
  /// Una función que construye el widget a mostrar cuando hay datos y no hay errores.
  final Widget Function(List<T> data) contentBuilder;
  /// El mensaje a mostrar cuando la lista de datos está vacía.
  final String emptyMessage;

  const DataStateView({
    super.key,
    required this.isLoading,
    required this.error,
    required this.data,
    required this.contentBuilder,
    this.emptyMessage = 'No hay datos disponibles.',
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return Center(
        child: Text(
          'Ocurrió un error: $error',
          style: const TextStyle(color: Colors.red),
          textAlign: TextAlign.center,
        ),
      );
    }
    if (data.isEmpty) {
      return Center(child: Text(emptyMessage));
    }
    // Si todo está bien, construye el contenido principal.
    return contentBuilder(data);
  }
}