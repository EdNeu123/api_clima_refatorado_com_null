import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

// ─── Exceções ────────────────────────────────────────────────

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);

  @override
  String toString() => 'WeatherException: $message';
}

class CidadeNaoEncontradaException extends WeatherException {
  CidadeNaoEncontradaException(String cidade)
      : super('Cidade "$cidade" não encontrada.');
}

class ErroDeConexaoException extends WeatherException {
  ErroDeConexaoException() : super('Sem conexão com a internet.');
}

class RespostaInvalidaException extends WeatherException {
  RespostaInvalidaException(int statusCode)
      : super('Resposta inválida da API. Código: $statusCode');
}

class JsonInvalidoException extends WeatherException {
  JsonInvalidoException(String campo)
      : super('Campo obrigatório ausente ou nulo: "$campo".');
}

// ─── Modelo ──────────────────────────────────────────────────

class Clima {
  final String cidade;
  final double temperatura;
  final double sensacaoTermica;
  final int umidade;
  final String descricao;
  final double velocidadeVento;

  Clima({
    required this.cidade,
    required this.temperatura,
    required this.sensacaoTermica,
    required this.umidade,
    required this.descricao,
    required this.velocidadeVento,
  });

  factory Clima.fromJson(Map<String, dynamic> json) {
    final String cidade = json['name'] as String? ??
        (throw JsonInvalidoException('name'));

    final Map<String, dynamic>? main =
        json['main'] as Map<String, dynamic>?;
    if (main == null) throw JsonInvalidoException('main');

    final double temperatura =
        (main['temp'] as num?)?.toDouble() ??
        (throw JsonInvalidoException('main.temp'));

    final double sensacaoTermica =
        (main['feels_like'] as num?)?.toDouble() ??
        (throw JsonInvalidoException('main.feels_like'));

    final int umidade =
        main['humidity'] as int? ??
        (throw JsonInvalidoException('main.humidity'));

    final List<dynamic>? weatherList =
        json['weather'] as List<dynamic>?;
    if (weatherList == null || weatherList.isEmpty) {
      throw JsonInvalidoException('weather');
    }

    final Map<String, dynamic>? weatherItem =
        weatherList.first as Map<String, dynamic>?;
    final String descricao =
        weatherItem?['description'] as String? ??
        (throw JsonInvalidoException('weather[0].description'));

    final Map<String, dynamic>? wind =
        json['wind'] as Map<String, dynamic>?;
    final double velocidadeVento =
        (wind?['speed'] as num?)?.toDouble() ??
        (throw JsonInvalidoException('wind.speed'));

    return Clima(
      cidade: cidade,
      temperatura: temperatura,
      sensacaoTermica: sensacaoTermica,
      umidade: umidade,
      descricao: descricao,
      velocidadeVento: velocidadeVento,
    );
  }

  Map<String, dynamic> toJson() => {
        'cidade': cidade,
        'temperatura': temperatura,
        'sensacao_termica': sensacaoTermica,
        'umidade': umidade,
        'descricao': descricao,
        'vento': velocidadeVento,
      };
}

// ─── Service ─────────────────────────────────────────────────

class ClimaService {
  final String _apiKey;
  final String _baseUrl = 'https://api.openweathermap.org/data/2.5/weather';

  ClimaService(this._apiKey);

  Future<Clima> buscarClima(String cidade) async {
    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'q': cidade,
      'appid': _apiKey,
      'units': 'metric',
      'lang': 'pt_br',
    });

    try {
      final resposta = await http
          .get(uri)
          .timeout(const Duration(seconds: 10));

      switch (resposta.statusCode) {
        case 200:
          final decoded = jsonDecode(resposta.body);
          if (decoded is! Map<String, dynamic>) {
            throw WeatherException('Resposta da API não é um JSON válido.');
          }
          return Clima.fromJson(decoded);

        case 404:
          throw CidadeNaoEncontradaException(cidade);

        case 401:
          throw WeatherException('API Key inválida ou não autorizada.');

        case 429:
          throw WeatherException(
              'Limite de requisições atingido. Tente mais tarde.');

        default:
          throw RespostaInvalidaException(resposta.statusCode);
      }
    } on http.ClientException {
      throw ErroDeConexaoException();
    } on FormatException {
      throw WeatherException('Erro ao processar resposta da API.');
    } on WeatherException {
      rethrow;
    } catch (e) {
      throw WeatherException('Erro inesperado: $e');
    }
  }
}

// ─── Servidor ────────────────────────────────────────────────

void main() async {
  String? apiKey = Platform.environment['API_KEY'];

  // Se não achou no ambiente, tenta ler do .env
  if (apiKey == null || apiKey.isEmpty) {
    final envFile = File('.env');
    if (envFile.existsSync()) {
      for (final linha in envFile.readAsLinesSync()) {
        final trimmed = linha.trim();
        if (trimmed.startsWith('API_KEY=')) {
          apiKey = trimmed.substring('API_KEY='.length).trim();
          break;
        }
      }
    }
  }

  if (apiKey == null || apiKey.isEmpty) {
    print('Erro: defina API_KEY no arquivo .env ou como variável de ambiente.');
    return;
  }

  final service = ClimaService(apiKey);
  final router = Router();

  router.get('/clima/<cidade>', (Request req, String cidade) async {
    try {
      final clima = await service.buscarClima(cidade);

      return Response.ok(
        jsonEncode(clima.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on CidadeNaoEncontradaException catch (e) {
      return Response.notFound(
        jsonEncode({'erro': e.message}),
        headers: {'Content-Type': 'application/json'},
      );
    } on WeatherException catch (e) {
      return Response.internalServerError(
        body: jsonEncode({'erro': e.message}),
        headers: {'Content-Type': 'application/json'},
      );
    }
  });

  final server = await io.serve(router.call, 'localhost', 8080);
  print('Servidor rodando em http://${server.address.host}:${server.port}');
}
