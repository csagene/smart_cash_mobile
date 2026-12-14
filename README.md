# Smart Cash Mobile

Aplicação Flutter para gestão financeira.

## Arquitetura

O projecto segue uma arquitetura limpa orientada a funcionalidades:

- `lib/core`: configurações partilhadas, tema e recursos técnicos transversais.
- `lib/features/<feature>/domain`: entidades, contratos e casos de uso.
- `lib/features/<feature>/data`: implementações de repositórios e fontes de dados.
- `lib/features/<feature>/presentation`: páginas, widgets e controladores.

## Executar

```powershell
flutter pub get
flutter run
```

## Testar

```powershell
flutter test
flutter analyze
```
