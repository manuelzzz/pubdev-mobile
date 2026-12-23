# pub.dev Mobile

[![CI](https://github.com/manuelzzz/pubdev-mobile/actions/workflows/ci.yaml/badge.svg)](https://github.com/manuelzzz/pubdev-mobile/actions/workflows/ci.yaml)

Aplicativo Flutter para explorar pacotes Dart e Flutter diretamente do [pub.dev](https://pub.dev).

## Funcionalidades (MVP)

- **Início**: seções curadas (*Flutter Favorites*, *Populares em Flutter*, *Populares em Dart* e *Atualizados recentemente*).
- **Busca avançada**: debounce, filtros por SDK (`flutter` / `dart`), *Flutter Favorite*, plataformas, ordenação e paginação infinita.
- **Detalhes do pacote**: comando copiável (`flutter pub add` / `dart pub add`), métricas (*Likes*, *Pub Points*, *Downloads 30d*), abas **README**, **Changelog** (Markdown com `flutter_markdown_plus`), **Versões** e **Info** (links e dependências navegáveis).
- **Favoritos**: salvos localmente via `SharedPreferences`.
- **Tema claro/escuro**: Material 3 com alternância persistida.

## Stack

- **Flutter** & **Dart** (Android e iOS)
- **Riverpod** (`flutter_riverpod`)
- **GoRouter** (`go_router`)
- **Dio** (`dio`)
- **flutter_markdown_plus**
- **SharedPreferences** (`shared_preferences`)

## Como executar

```bash
flutter pub get
flutter run
```

## Testes e análise

```bash
flutter analyze
flutter test
```

## Roadmap (Pós-MVP)

- [ ] **Meus pacotes / Analytics do publicador (somente leitura)**: permitir que o usuário acompanhe a publicação dos seus próprios pacotes no `pub.dev` e visualize métricas e analytics (downloads, likes, *Pub Points*, status e histórico de versões), sem necessidade de publicar ou atualizar pacotes pelo app.
