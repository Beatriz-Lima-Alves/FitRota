# FitRota

Aplicativo mobile desenvolvido em **Flutter** e **Dart** para rastreamento de trajetos (viagens de carro ou caminhadas), registrando rotas percorridas, distância total (km), tempo de deslocamento e velocidade média.

## Funcionalidades

* **Rastreamento de trajeto:** Monitoramento de deslocamento para modalidades de carro e caminhada.
* **Registro de rotas:** Armazenamento do percurso realizado.
* **Cálculo de métricas:** Exibição de distância percorrida (km), tempo total e velocidade média.

## Tecnologias

* **Framework / Linguagem:** Flutter, Dart
* **Recursos:** Geolocalização / GPS e cálculo de métricas de deslocamento

## Pré-requisitos

* [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado e configurado no ambiente.
* Emulador Android/iOS ou dispositivo físico com permissão de localização ativa.

## Como Executar Localmente

1. Clone o repositório:

   ```bash
   git clone [https://github.com/Beatriz-Lima-Alves/FitRota.git](https://github.com/Beatriz-Lima-Alves/FitRota.git)
   ```

2. Acesse o diretório do projeto e instale as dependências:

   ```bash
   cd FitRota
   flutter pub get
   ```

3. Execute o aplicativo:

   ```bash
   flutter run
   ```

## Estrutura do Projeto

```text
FitRota/
├── ios/            # Configurações nativas iOS
├── lib/            # Código-fonte principal (telas, serviços de localização e cálculos)
├── linux/          # Configurações nativas Linux
├── macos/          # Configurações nativas macOS
├── web/            # Configurações para execução Web
├── windows/        # Configurações nativas Windows
└── pubspec.yaml    # Dependências e configurações do projeto
```

## Status & Próximas Evoluções

Projeto desenvolvido originalmente como base de estudo prático de geolocalização e métricas em Flutter, com melhorias planejadas:

* Atualização das dependências e compatibilidade com as versões mais recentes do Flutter SDK.
* Exportação de histórico de rotas e visualização detalhada em mapa.
* Adição de testes unitários para os cálculos de distância e velocidade média.

## Capturas de Tela

| Tela Inicial | Rastreamento Ativo | Histórico de Rotas |
| :---: | :---: | :---: |
| ![Tela Inicial](docs/screenshots/tela-inicial.jpg) | ![Rastreamento Ativo](docs/screenshots/rastreamento-ativo.jpg) | ![Histórico de Rotas](docs/screenshots/historico-rotas.jpg) |
