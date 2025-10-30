import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:uuid/uuid.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Productos API',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ProductosPage(),
    );
  }
}

// Modelo Producto
class Producto {
  String id;
  String nombre;
  double precio;
  int existencia;
  String fechaRegistro;

  Producto({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.existencia,
    required this.fechaRegistro,
  });

  factory Producto.fromJson(Map<String, dynamic> json) => Producto(
        id: json['id'],
        nombre: json['nombre'],
        precio: (json['precio'] ?? 0).toDouble(),
        existencia: json['existencia'] ?? 0,
        fechaRegistro: json['fechaRegistro'],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "nombre": nombre,
        "precio": precio,
        "existencia": existencia,
        "fechaRegistro": fechaRegistro,
      };
}

// Servicio API
class ApiService {
  static const String baseUrl = "http://miapiunach.somee.com/api/Productos";

  Future<List<Producto>> getProductos() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data.map((e) => Producto.fromJson(e)).toList();
    } else {
      throw Exception("Error al obtener productos: ${response.statusCode}");
    }
  }

  Future<Producto> getProducto(String id) async {
    final response = await http.get(Uri.parse("$baseUrl/$id"));
    if (response.statusCode == 200) {
      return Producto.fromJson(json.decode(response.body));
    } else {
      throw Exception("Error al obtener producto: ${response.statusCode}");
    }
  }

  Future<void> addProducto(Producto producto) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {"Content-Type": "application/json"},
      body: json.encode(producto.toJson()),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception("Error al agregar producto: ${response.statusCode}");
    }
  }

  Future<void> updateProducto(Producto producto) async {
    final response = await http.put(
      Uri.parse("$baseUrl/${producto.id}"),
      headers: {"Content-Type": "application/json"},
      body: json.encode(producto.toJson()),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception("Error al actualizar producto: ${response.statusCode}");
    }
  }

  Future<void> deleteProducto(String id) async {
    final response = await http.delete(Uri.parse("$baseUrl/$id"));
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception("Error al eliminar producto: ${response.statusCode}");
    }
  }
}

// Página principal de productos
class ProductosPage extends StatefulWidget {
  const ProductosPage({super.key});

  @override
  State<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends State<ProductosPage> {
  final api = ApiService();
  late Future<List<Producto>> _productos;

  @override
  void initState() {
    super.initState();
    _productos = api.getProductos();
  }

  void _refresh() {
    setState(() => _productos = api.getProductos());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Productos")),
      body: FutureBuilder<List<Producto>>(
        future: _productos,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          final productos = snapshot.data!;
          if (productos.isEmpty) return const Center(child: Text("No hay productos"));
          return ListView.builder(
            itemCount: productos.length,
            itemBuilder: (context, i) {
              final p = productos[i];
              return ListTile(
                title: Text(p.nombre),
                subtitle: Text("Precio: \$${p.precio} | Existencia: ${p.existencia}"),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ProductoDetallePage(id: p.id)),
                  );
                  _refresh();
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductoFormPage()));
          _refresh();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Página de formulario para agregar producto
class ProductoFormPage extends StatefulWidget {
  const ProductoFormPage({super.key});

  @override
  State<ProductoFormPage> createState() => _ProductoFormPageState();
}

class _ProductoFormPageState extends State<ProductoFormPage> {
  final _formKey = GlobalKey<FormState>();
  final nombreCtrl = TextEditingController();
  final precioCtrl = TextEditingController();
  final existenciaCtrl = TextEditingController();
  final api = ApiService();

  void _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final precio = double.tryParse(precioCtrl.text);
    final existencia = int.tryParse(existenciaCtrl.text);
    if (precio == null || existencia == null) return;

    final nuevo = Producto(
      id: const Uuid().v4(),
      nombre: nombreCtrl.text,
      precio: precio,
      existencia: existencia,
      fechaRegistro: DateTime.now().toIso8601String(),
    );

    await api.addProducto(nuevo);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Nuevo Producto")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: "Nombre"),
                validator: (v) => v!.isEmpty ? "Campo requerido" : null,
              ),
              TextFormField(
                controller: precioCtrl,
                decoration: const InputDecoration(labelText: "Precio"),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => v!.isEmpty
                    ? "Campo requerido"
                    : double.tryParse(v) == null
                        ? "Valor no válido"
                        : null,
              ),
              TextFormField(
                controller: existenciaCtrl,
                decoration: const InputDecoration(labelText: "Existencia"),
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty
                    ? "Campo requerido"
                    : int.tryParse(v) == null
                        ? "Solo números enteros"
                        : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _guardar, child: const Text("Guardar")),
            ],
          ),
        ),
      ),
    );
  }
}

// Página de detalle y edición de producto
class ProductoDetallePage extends StatefulWidget {
  final String id;
  const ProductoDetallePage({super.key, required this.id});

  @override
  State<ProductoDetallePage> createState() => _ProductoDetallePageState();
}

class _ProductoDetallePageState extends State<ProductoDetallePage> {
  final api = ApiService();
  late Future<Producto> _producto;
  final nombreCtrl = TextEditingController();
  final precioCtrl = TextEditingController();
  final existenciaCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _producto = api.getProducto(widget.id);
  }

  void _actualizar(Producto p) async {
    if (!_formKey.currentState!.validate()) return;

    final actualizado = Producto(
      id: p.id,
      nombre: nombreCtrl.text,
      precio: double.parse(precioCtrl.text),
      existencia: int.parse(existenciaCtrl.text),
      fechaRegistro: p.fechaRegistro,
    );

    await api.updateProducto(actualizado);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Producto actualizado con éxito")));
    }
  }

  void _eliminar() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar Eliminación"),
        content: const Text("¿Estás seguro de que quieres eliminar este producto?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Eliminar", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await api.deleteProducto(widget.id);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error al eliminar: $e")));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Detalle del Producto"),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _eliminar,
          ),
        ],
      ),
      body: FutureBuilder<Producto>(
        future: _producto,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final p = snapshot.data!;
          if (nombreCtrl.text.isEmpty) {
            nombreCtrl.text = p.nombre;
            precioCtrl.text = p.precio.toString();
            existenciaCtrl.text = p.existencia.toString();
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: "Nombre"),
                    validator: (v) => v!.isEmpty ? "Campo requerido" : null,
                  ),
                  TextFormField(
                    controller: precioCtrl,
                    decoration: const InputDecoration(labelText: "Precio"),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => v!.isEmpty
                        ? "Campo requerido"
                        : double.tryParse(v) == null
                            ? "Valor no válido"
                            : null,
                  ),
                  TextFormField(
                    controller: existenciaCtrl,
                    decoration: const InputDecoration(labelText: "Existencia"),
                    keyboardType: TextInputType.number,
                    validator: (v) => v!.isEmpty
                        ? "Campo requerido"
                        : int.tryParse(v) == null
                            ? "Solo números enteros"
                            : null,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(onPressed: () => _actualizar(p), child: const Text("Actualizar")),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
