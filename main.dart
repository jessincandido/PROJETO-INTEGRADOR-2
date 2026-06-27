import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartLight Home',
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final String broker = 'broker.emqx.io';
  final int port = 1883;

  final String topicSubscribe =
      'casa/luminosidade';

  final String topicPublish =
      'casa/atuador';

  late MqttServerClient client;

  String luminosidade = "0%";

  bool isConectado = false;
  bool lampadaLigada = false;

  @override
  void initState() {
    super.initState();
    conectarMQTT();

  }

  Future<void> conectarMQTT() async {
    String clientId =
        'flutter_${DateTime.now().millisecondsSinceEpoch}';

    client = MqttServerClient.withPort(
      broker,
      clientId,
      port,
    );

    client.secure = false;
    client.autoReconnect = true;

    client.connectionMessage =
        MqttConnectMessage()
            .withClientIdentifier(clientId)
            .startClean();

    try {
      await client.connect();
    } catch (_) {
      client.disconnect();
      return;
    }

    if (client.connectionStatus?.state ==
        MqttConnectionState.connected) {
      setState(() {
        isConectado = true;
      });

      client.subscribe(
        topicSubscribe,
        MqttQos.atMostOnce,
      );

      client.updates!.listen(
        (List<MqttReceivedMessage<MqttMessage?>>
            messages) {
          final recMess =
              messages.first.payload
                  as MqttPublishMessage;

          final payload =
              MqttPublishPayload
                  .bytesToStringAsString(
            recMess.payload.message,
          );

          int? valorBruto =
              int.tryParse(payload);

          if (valorBruto != null) {
            int porcentagem =
                (100 -
                        ((valorBruto / 4095.0) *
                            100))
                    .round();

            setState(() {
              luminosidade =
                  "$porcentagem%";
            });
          }
        },
      );
    }
  }

  void enviarComando(String comando) {

    setState(() {
      lampadaLigada = comando == "1";
    });

    final builder = MqttClientPayloadBuilder();

    builder.addString(comando);

    client.publishMessage(
      topicPublish,
      MqttQos.atLeastOnce,
      builder.payload!,
    );
  }

  @override
  Widget build(BuildContext context) {
    int valor =
        int.tryParse(
              luminosidade.replaceAll(
                "%",
                "",
              ),
            ) ??
            0;

    bool claro = valor >= 50;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              "assets/images/background.png",
            ),
            fit: BoxFit.cover,
          ),
        ),

        child: SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,
                  children: [
                    const Text(
                      "SmartLight Home",
                      style: TextStyle(
                        color:
                            Colors.white,
                        fontSize: 28,
                        fontWeight:
                            FontWeight.bold,
                        shadows: [
                          Shadow(
                            blurRadius: 5,
                            color:
                                Colors.black,
                          )
                        ],
                      ),
                    ),

                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.home,
                        color:
                            Colors.white,
                        size: 35,
                      ),
                    )
                  ],
                ),

                const SizedBox(
                    height: 40),

                const Text(
                  "Dashboard",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(
                    height: 80),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .center,
                  children: [
                    Icon(
                      claro
                          ? Icons.wb_sunny
                          : Icons
                              .nightlight_round,
                      color:
                          Colors.white,
                      size: 40,
                    ),

                    const SizedBox(
                        width: 15),

                    Text(
                      claro
                          ? "Modo Claro"
                          : "Modo Escuro",
                      style:
                          const TextStyle(
                        color:
                            Colors.white,
                        fontSize: 28,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    )
                  ],
                ),

                const SizedBox(
                    height: 35),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .center,
                  children: [
                    const Icon(
                      Icons.lightbulb,
                      color:
                          Colors.white,
                      size: 40,
                    ),

                    const SizedBox(
                        width: 15),

                    Column(
                      children: [
                        const Text(
                          "Luminosidade",
                          style:
                              TextStyle(
                            color: Colors
                                .white,
                            fontSize:
                                28,
                            fontWeight:
                                FontWeight
                                    .bold,
                          ),
                        ),

                        Text(
                          luminosidade,
                          style:
                              const TextStyle(
                            color: Colors
                                .white,
                            fontSize:
                                34,
                            fontWeight:
                                FontWeight
                                    .bold,
                          ),
                        )
                      ],
                    )
                  ],
                ),

                const Spacer(),

                ElevatedButton(
                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        Colors.white,
                    foregroundColor:
                        Colors.teal,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ControleScreen(
                         onEnviar: enviarComando,
                           ligadaInicial: lampadaLigada,
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    "Controle da Lâmpada",
                  ),
                ),

                const SizedBox(
                    height: 30),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .center,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 14,
                      color: isConectado
                          ? Colors.green
                          : Colors.red,
                    ),

                    const SizedBox(
                        width: 8),

                    Text(
                      isConectado
                          ? "Conectado"
                          : "Desconectado",
                      style:
                          const TextStyle(
                        color:
                            Colors.white,
                      ),
                    )
                  ],
                ),

                const SizedBox(
                    height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ControleScreen extends StatefulWidget {
  final Function(String) onEnviar;
 final bool ligadaInicial;

  const ControleScreen({
    super.key,
    required this.onEnviar,
    required this.ligadaInicial,
  });

  @override
  State<ControleScreen> createState() =>
      _ControleScreenState();
}

class _ControleScreenState
    extends State<ControleScreen> {
 late bool ligada;

 @override
 void initState() {
   super.initState();
   ligada = widget.ligadaInicial;
   }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              "assets/images/background.png",
            ),
            fit: BoxFit.cover,
          ),
        ),

        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 60),

              const Text(
                "Painel de Controle",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 50),

              const Text(
                "Controle de Luz",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                ),
              ),

              const SizedBox(height: 70),

              const Text(
                "Lâmpada",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),

              const SizedBox(height: 20),

              Switch(
                value: ligada,
                onChanged: (valor) {
                  setState(() {
                    ligada = valor;
                  });

                  widget.onEnviar(
                    valor ? "1" : "0",
                  );
                },
              ),

              const SizedBox(height: 15),

              Text(
                ligada
                    ? "Desligar?"
                    : "Ligar?",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),

              const SizedBox(height: 15),

              Text(
                ligada
                    ? "Status: Ligada"
                    : "Status: Desligada",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),

              const SizedBox(height: 80),

              IconButton(
                icon: const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 50,
                ),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),

              const Text(
                "Voltar",
                style: TextStyle(
                  color: Colors.white,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}