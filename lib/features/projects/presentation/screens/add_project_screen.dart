import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
// import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../../../../domain/entities/project_entity.dart';
import '../providers/project_provider.dart';
import '../../../../core/widgets/custom_text_form_field.dart';
import '../../../../core/widgets/custom_date_picker_form_field.dart';

class AddProjectScreen extends StatefulWidget {
  const AddProjectScreen({super.key});

  @override
  State<AddProjectScreen> createState() => _AddProjectScreenState();
}

class _AddProjectScreenState extends State<AddProjectScreen> {
  // 1. Clave para identificar y validar nuestro formulario.
  final _formKey = GlobalKey<FormState>();

  // 2. Controladores para obtener el texto de los campos.
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  // 3. Función para mostrar el selector de fecha y actualizar el estado.

  // 4. Lógica para guardar el formulario.
  void _saveForm() {
    // 2. MODIFICAR esta función para usar `_formKey.currentState!.save()`
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!
          .save(); // Esto llamará a los 'onSaved' de cada campo.

      // Pequeña validación de fechas
      if (_endDate!.isBefore(_startDate!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'La fecha de fin no puede ser anterior a la de inicio.',
            ),
          ),
        );
        return;
      }

      final newProject = Project(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        location: _locationController.text,
        startDate: _startDate!,
        endDate: _endDate!,
      );

      context.read<ProjectProvider>().createProject(newProject).then((success) {
        if (success && mounted) {
          context.pop();
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 5. Escuchamos al provider para mostrar un indicador de carga si es necesario.
    final isLoading = context.watch<ProjectProvider>().isCreating;

    return Scaffold(
      appBar: MainAppBar(title: 'Añadir Nuevo Proyecto', showBack: true),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              CustomTextFormField(
                controller: _nameController,
                labelText: 'Nombre del Proyecto',
              ),
              CustomTextFormField(
                controller: _locationController,
                labelText: 'Ubicación',
              ),
              const SizedBox(height: 16),
              // 3. REEMPLAZAR los dos widgets 'Row' con nuestro nuevo widget.
              CustomDatePickerFormField(
                labelText: 'Fecha de Inicio',
                onSaved: (date) => _startDate = date,
              ),
              const SizedBox(height: 16),
              CustomDatePickerFormField(
                labelText: 'Fecha de Fin',
                onSaved: (date) => _endDate = date,
              ),
              const SizedBox(height: 30),
              isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _saveForm,
                      child: const Text('Guardar Proyecto'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
