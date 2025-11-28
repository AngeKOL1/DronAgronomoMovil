import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dron Agrónomo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const ListaTareasPage(),
    );
  }
}

class Tarea {
  final int idTarea;
  final String descripcion;
  final String estado;
  final String fechaInicial;
  final String fechaFinal;

  Tarea({
    required this.idTarea,
    required this.descripcion,
    required this.estado,
    required this.fechaInicial,
    required this.fechaFinal,
  });

  factory Tarea.fromJson(Map<String, dynamic> json) {
    return Tarea(
      idTarea: json['idTarea'],
      descripcion: json['descripcion'],
      estado: json['estado'],
      fechaInicial: json['fechaInicial'],
      fechaFinal: json['fechaFinal'],
    );
  }
}

class ApiService {
  static const String baseUrl = "http://192.168.100.8:3030";

  static const String bearerToken = "eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoiVFJBQkFKQURPUiIsImlkVXN1YXJpbyI6MSwic3ViIjoiYW5nZWxvLmNhYnJlcmEwMUBob3RtYWlsLmNvbSIsImlhdCI6MTc2NDI5ODg0MCwiZXhwIjoxNzY0MzE2ODQwfQ.8WSVtT9ZvkBym9Erj82Ux7rIKgOn1Tgd-pkjVN7oP0Y";

  static Future<List<Tarea>> obtenerTareas() async {
    final url = Uri.parse("$baseUrl/mobile/tareas/1");

    final res = await http.get(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $bearerToken",
      },
    );

    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => Tarea.fromJson(e)).toList();
    } else {
      throw Exception("Error al obtener tareas");
    }
  }

  static Future<bool> actualizarEstado(int idTarea, String estado) async {
    final url = Uri.parse("$baseUrl/mobile/tareas/$idTarea/estado");

    final res = await http.put(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $bearerToken",
      },
      body: jsonEncode({"nuevoEstado": estado}),
    );

    return res.statusCode == 200;
  }
}


class ListaTareasPage extends StatefulWidget {
  const ListaTareasPage({super.key});

  @override
  State<ListaTareasPage> createState() => _ListaTareasPageState();
}

class _ListaTareasPageState extends State<ListaTareasPage> {
  List<Tarea> tareas = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarTareas();
  }

  void cargarTareas() async {
    try {
      tareas = await ApiService.obtenerTareas();
    } catch (e) {
      print("ERROR: $e");
    }
    setState(() => cargando = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mis Tareas"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : tareas.isEmpty
          ? const Center(child: Text("No tienes tareas asignadas"))
          : ListView.builder(
        itemCount: tareas.length,
        itemBuilder: (context, i) {
          final t = tareas[i];
          return Card(
            margin: const EdgeInsets.all(10),
            child: ListTile(
              title: Text(t.descripcion),
              subtitle: Text("Estado: ${t.estado}"),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetalleTareaPage(tarea: t),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class DetalleTareaPage extends StatefulWidget {
  final Tarea tarea;

  const DetalleTareaPage({super.key, required this.tarea});

  @override
  State<DetalleTareaPage> createState() => _DetalleTareaPageState();
}

class _DetalleTareaPageState extends State<DetalleTareaPage> {
  String nuevoEstado = "EN_PROGRESO";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Tarea #${widget.tarea.idTarea}"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.tarea.descripcion,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),

            Text("Estado actual: ${widget.tarea.estado}"),
            const SizedBox(height: 25),

            const Text("Actualizar estado:", style: TextStyle(fontSize: 16)),
            DropdownButton<String>(
              value: nuevoEstado,
              items: const [
                DropdownMenuItem(
                    value: "EN_PROGRESO", child: Text("En Progreso")),
                DropdownMenuItem(value: "COMPLETADA", child: Text("Completada")),
                DropdownMenuItem(value: "RECHAZADA", child: Text("Rechazada")),
              ],
              onChanged: (v) => setState(() => nuevoEstado = v!),
            ),

            const Spacer(),

            ElevatedButton(
              onPressed: () async {
                bool ok = await ApiService.actualizarEstado(
                    widget.tarea.idTarea, nuevoEstado);

                if (ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Estado actualizado")),
                  );
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text("Guardar"),
            ),
          ],
        ),
      ),
    );
  }
}
