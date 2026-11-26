import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  static const Color fondo = Color(0xFF0D0B2B);
  static const Color tarjeta = Color(0xFF1D1B45);
  static const Color morado = Color(0xFF9333EA);
  static const Color moradoClaro = Color(0xFFB366FF);

  static const String baseUrl = 'http://localhost:3000';

  final List<String> zonas = ['C', 'S1', 'S2'];

  final Map<String, Map<String, dynamic>> resultados = {};

  bool cargando = true;
  String? error;
  DateTime? ultimaActualizacion;

  @override
  void initState() {
    super.initState();
    cargarAlertas();
  }

  // CONSULTAR ALERTAS DEL BACKEND
  Future<void> cargarAlertas() async {
    if (!mounted) return;

    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final Map<String, Map<String, dynamic>> nuevosResultados = {};

      for (final zona in zonas) {
        final uri = Uri.parse(
          '$baseUrl/api/ia/recomendaciones/$zona',
        );

        final respuesta = await http.get(uri).timeout(
          const Duration(seconds: 10),
        );

        if (respuesta.statusCode != 200) {
          throw Exception(
            'No se pudieron obtener las alertas de la zona $zona',
          );
        }

        final datos = jsonDecode(respuesta.body);

        if (datos is! Map<String, dynamic>) {
          throw Exception(
            'Respuesta incorrecta del backend para la zona $zona',
          );
        }

        nuevosResultados[zona] = datos;
      }

      if (!mounted) return;

      setState(() {
        resultados
          ..clear()
          ..addAll(nuevosResultados);

        cargando = false;
        error = null;
        ultimaActualizacion = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
        error = 'No se pudieron cargar las alertas ambientales.';
      });

      debugPrint('Error al cargar alertas: $e');
    }
  }

  // OBTENER ALERTAS POR ZONA
  List<String> obtenerAlertas(String zona) {
    final datos = resultados[zona];

    if (datos == null) return [];

    final alertas = datos['alertas'];

    if (alertas is! List) return [];

    return alertas
        .map((alerta) {
          if (alerta is String) {
            return alerta;
          }

          if (alerta is Map) {
            return (alerta['mensaje'] ??
                    alerta['descripcion'] ??
                    alerta['texto'] ??
                    alerta.toString())
                .toString();
          }

          return alerta.toString();
        })
        .where((texto) => texto.trim().isNotEmpty)
        .toList();
  }

  // CONTAR ZONAS CON ALERTAS
  int contarZonasConAlertas() {
    int total = 0;

    for (final zona in zonas) {
      if (obtenerAlertas(zona).isNotEmpty) {
        total++;
      }
    }

    return total;
  }

  // CONTAR ALERTAS TOTALES
  int contarAlertasTotales() {
    int total = 0;

    for (final zona in zonas) {
      total += obtenerAlertas(zona).length;
    }

    return total;
  }

  // CONTAR ZONAS NORMALES
  int contarZonasNormales() {
    return zonas.length - contarZonasConAlertas();
  }

  // NOMBRE DE ZONA
  String nombreZona(String zona) {
    switch (zona) {
      case 'C':
        return 'Zona Central (C)';
      case 'S1':
        return 'Zona S1';
      case 'S2':
        return 'Zona S2';
      default:
        return 'Zona $zona';
    }
  }

  // COLOR SEGÚN ESTADO
  Color colorEstado(String zona) {
    return obtenerAlertas(zona).isNotEmpty
        ? Colors.orangeAccent
        : Colors.greenAccent;
  }

  // PUNTUACIÓN DE ZONA
  int obtenerPuntuacion(String zona) {
    final datos = resultados[zona] ?? {};
    final valor = datos['puntuacion'];

    if (valor is int) return valor;
    if (valor is double) return valor.toInt();

    return obtenerAlertas(zona).isEmpty ? 100 : 75;
  }

  // RECOMENDACIONES ORIENTATIVAS
  String recomendacionAlerta(String alerta) {
    final texto = alerta.toLowerCase();

    if (texto.contains('temperatura')) {
      return 'Revisa la ventilación y las condiciones térmicas del salón.';
    }

    if (texto.contains('humedad')) {
      return 'Verifica la ventilación y las condiciones de humedad.';
    }

    if (texto.contains('iluminación') ||
        texto.contains('iluminacion') ||
        texto.contains('luz')) {
      return 'Revisa las luminarias y la iluminación disponible.';
    }

    if (texto.contains('aire') ||
        texto.contains('co2') ||
        texto.contains('carbono')) {
      return 'Considera mejorar la ventilación del espacio.';
    }

    return 'Revisa las condiciones de la zona y toma las medidas necesarias.';
  }

  // FORMATO DE FECHA
  String formatoFecha(DateTime fecha) {
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');
    final segundo = fecha.second.toString().padLeft(2, '0');

    return '${fecha.day}/${fecha.month}/${fecha.year} '
        '$hora:$minuto:$segundo';
  }

  // PANTALLA PRINCIPAL
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fondo,

      appBar: AppBar(
        backgroundColor: fondo,
        foregroundColor: Colors.white,
        elevation: 0,

        title: const Text(
          'Centro de alertas',
          style: TextStyle(
            color: moradoClaro,
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Actualizar alertas',
            onPressed: cargando ? null : cargarAlertas,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        color: morado,
        onRefresh: cargarAlertas,

        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),

          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Alertas ambientales',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Supervisa las condiciones ambientales '
                    'y detecta zonas que requieren atención.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 15),

                  if (ultimaActualizacion != null && !cargando)
                    Row(
                      children: [
                        const Icon(
                          Icons.cloud_done_outlined,
                          color: Colors.greenAccent,
                          size: 18,
                        ),

                        const SizedBox(width: 8),

                        Expanded(
                          child: Text(
                            'Última actualización: '
                            '${formatoFecha(ultimaActualizacion!)}',
                            style: const TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 25),

                  if (cargando)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(
                          color: moradoClaro,
                        ),
                      ),
                    )
                  else if (error != null)
                    _tarjetaError()
                  else ...[
                    _resumenAlertas(),

                    const SizedBox(height: 25),

                    _estadisticas(),

                    const SizedBox(height: 30),

                    const Text(
                      'Estado por zona',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 15),

                    for (final zona in zonas) ...[
                      _tarjetaZona(zona),
                      const SizedBox(height: 18),
                    ],

                    const SizedBox(height: 10),

                    _avisoInformativo(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // RESUMEN GENERAL
  Widget _resumenAlertas() {
    final total = contarZonasConAlertas();
    final alertasTotales = contarAlertasTotales();
    final hayAlertas = total > 0;

    final Color colorEstado = hayAlertas
        ? Colors.orangeAccent
        : Colors.greenAccent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: tarjeta,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: colorEstado.withAlpha(150),
        ),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            hayAlertas
                ? Icons.warning_amber_rounded
                : Icons.check_circle_outline,
            color: colorEstado,
            size: 42,
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  hayAlertas
                      ? '$total de 3 zonas requieren atención'
                      : 'Todas las zonas están en estado normal',

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  hayAlertas
                      ? 'Se encontraron $alertasTotales alertas '
                          'ambientales. Consulta el detalle de cada zona.'
                      : 'No se registran alertas ambientales '
                          'en las zonas monitoreadas.',

                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ESTADÍSTICAS GENERALES
  Widget _estadisticas() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;

        final columnas = ancho < 500 ? 1 : 3;

        return GridView.count(
          crossAxisCount: columnas,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),

          crossAxisSpacing: 15,
          mainAxisSpacing: 15,

          childAspectRatio: columnas == 1 ? 3.3 : 1.5,

          children: [
            _tarjetaEstadistica(
              titulo: 'Alertas',
              valor: contarAlertasTotales().toString(),
              icono: Icons.warning_amber_rounded,
              color: Colors.orangeAccent,
            ),

            _tarjetaEstadistica(
              titulo: 'Zonas normales',
              valor: contarZonasNormales().toString(),
              icono: Icons.check_circle_outline,
              color: Colors.greenAccent,
            ),

            _tarjetaEstadistica(
              titulo: 'Zonas monitoreadas',
              valor: zonas.length.toString(),
              icono: Icons.location_on_outlined,
              color: moradoClaro,
            ),
          ],
        );
      },
    );
  }

  // TARJETA DE ESTADÍSTICA
  Widget _tarjetaEstadistica({
    required String titulo,
    required String valor,
    required IconData icono,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: tarjeta,
        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: color.withAlpha(90),
        ),
      ),

      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: color.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(
              icono,
              color: color,
              size: 28,
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  valor,
                  style: TextStyle(
                    color: color,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // TARJETA DE CADA ZONA
  Widget _tarjetaZona(String zona) {
    final datos = resultados[zona] ?? {};
    final alertas = obtenerAlertas(zona);

    final bool hayAlertas = alertas.isNotEmpty;

    final Color colorEstado = hayAlertas
        ? Colors.orangeAccent
        : Colors.greenAccent;

    final estado = datos['estado']?.toString() ?? '';
    final puntuacion = obtenerPuntuacion(zona);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: tarjeta,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: colorEstado.withAlpha(140),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(
                hayAlertas
                    ? Icons.notifications_active_outlined
                    : Icons.check_circle_outline,
                color: colorEstado,
                size: 30,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  nombreZona(zona),

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),

                decoration: BoxDecoration(
                  color: colorEstado.withAlpha(30),
                  borderRadius: BorderRadius.circular(30),
                ),

                child: Text(
                  hayAlertas ? 'Con alertas' : 'Normal',

                  style: TextStyle(
                    color: colorEstado,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // PUNTUACIÓN
          Row(
            children: [
              const Text(
                'Evaluación ambiental',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),

              const Spacer(),

              Text(
                '$puntuacion/100',

                style: TextStyle(
                  color: colorEstado,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),

            child: LinearProgressIndicator(
              value: (puntuacion.clamp(0, 100)) / 100,
              minHeight: 10,

              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(colorEstado),
            ),
          ),

          if (estado.isNotEmpty) ...[
            const SizedBox(height: 12),

            Text(
              'Estado: $estado',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ],

          const SizedBox(height: 20),

          // ESTADO NORMAL
          if (!hayAlertas)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),

              decoration: BoxDecoration(
                color: Colors.greenAccent.withAlpha(15),
                borderRadius: BorderRadius.circular(12),
              ),

              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: Colors.greenAccent,
                  ),

                  SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'No se detectaron alertas ambientales. '
                      'La zona se encuentra dentro de las '
                      'condiciones evaluadas.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            )

          // ALERTAS
          else ...[
            Text(
              'Alertas detectadas (${alertas.length})',

              style: const TextStyle(
                color: Colors.orangeAccent,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            for (final alerta in alertas)
              _detalleAlerta(alerta),
          ],
        ],
      ),
    );
  }

  // DETALLE DE ALERTA
  Widget _detalleAlerta(String alerta) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: Colors.orangeAccent.withAlpha(15),
        borderRadius: BorderRadius.circular(14),

        border: Border.all(
          color: Colors.orangeAccent.withAlpha(60),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orangeAccent,
                size: 22,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  alerta,

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              const Icon(
                Icons.lightbulb_outline,
                color: moradoClaro,
                size: 20,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  recomendacionAlerta(alerta),

                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ERROR DE CONEXIÓN
  Widget _tarjetaError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: tarjeta,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: Colors.redAccent.withAlpha(120),
        ),
      ),

      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: Colors.redAccent,
            size: 50,
          ),

          const SizedBox(height: 18),

          Text(
            error ?? 'Ocurrió un error.',
            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Verifica que el servidor backend esté '
            'funcionando correctamente.',
            textAlign: TextAlign.center,

            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 22),

          ElevatedButton.icon(
            onPressed: cargarAlertas,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),

            style: ElevatedButton.styleFrom(
              backgroundColor: morado,
              foregroundColor: Colors.white,

              padding: const EdgeInsets.symmetric(
                horizontal: 25,
                vertical: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // AVISO INFORMATIVO
  Widget _avisoInformativo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: tarjeta,
        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: morado.withAlpha(100),
        ),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.info_outline,
            color: moradoClaro,
            size: 24,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Las alertas se generan mediante el análisis '
              'de las mediciones ambientales de cada zona. '
              'Las recomendaciones mostradas son orientativas. '
              'Actualmente el sistema utiliza los datos '
              'proporcionados por el backend Node.js. '
              'La precisión del monitoreo depende de la '
              'disponibilidad y actualización de los sensores.',

              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}