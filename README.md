# API Clima

API REST em Dart que consulta dados meteorológicos em tempo real utilizando a [OpenWeatherMap API](https://openweathermap.org/api).

## Tecnologias

- **Dart** ^3.11.0
- **Shelf / Shelf Router** — servidor HTTP e roteamento
- **http** — requisições à API externa

## Funcionalidades

- Consulta de clima por nome de cidade
- Retorno em JSON com temperatura, sensação térmica, umidade, descrição e velocidade do vento
- Respostas em português (pt_br)
- Null Safety completo no parsing do JSON, com validação campo a campo
- API Key via variável de ambiente (sem exposição no código)
- Tratamento de erros com exceções personalizadas:
  - `CidadeNaoEncontradaException` — cidade não encontrada (404)
  - `ErroDeConexaoException` — falha de conexão
  - `RespostaInvalidaException` — status HTTP inesperado
  - `JsonInvalidoException` — campo obrigatório ausente ou nulo no JSON
  - `WeatherException` — API Key inválida (401), rate limit (429) e erros gerais

## Configuração

1. Obtenha uma chave gratuita em [openweathermap.org](https://openweathermap.org/api)
2. Copie o arquivo de exemplo e insira sua chave:

```bash
cp .env.example .env
```

3. Edite o `.env`:

```
API_KEY=sua_chave_aqui
```

## Como executar

```bash
# Instalar dependências
dart pub get

# Windows (PowerShell)
$env:API_KEY="sua_chave"; dart run bin/api_clima.dart

# Linux / macOS
export API_KEY=sua_chave && dart run bin/api_clima.dart
```

O servidor sobe em `http://localhost:8080`.

## Endpoint

### GET `/clima/<cidade>`

**Exemplo de requisição:**

```
GET http://localhost:8080/clima/Joinville
```

**Resposta (200):**

```json
{
  "cidade": "Joinville",
  "temperatura": 24.5,
  "sensacao_termica": 25.1,
  "umidade": 78,
  "descricao": "nublado",
  "vento": 3.2
}
```

**Erro — cidade não encontrada (404):**

```json
{
  "erro": "Cidade \"xyz\" não encontrada."
}
```

**Erro — campo ausente no JSON (500):**

```json
{
  "erro": "Campo obrigatório ausente ou nulo: \"main.temp\"."
}
```

**Erro — falha de conexão (500):**

```json
{
  "erro": "Sem conexão com a internet."
}
```

## Estrutura do projeto

```
api_clima/
├── bin/
│   └── api_clima.dart    # Servidor, modelo, service e exceções
├── .env                  # Variáveis de ambiente (não versionado)
├── .env.example          # Modelo do .env
├── .gitignore
├── pubspec.yaml
└── README.md
```

## Dependências

| Pacote       | Versão |
|--------------|--------|
| path         | ^1.9.0 |
| http         | ^1.6.0 |
| shelf        | ^1.4.2 |
| shelf_router | ^1.1.4 |

## Licença

Este projeto é de uso livre para fins de estudo.
