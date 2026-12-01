# Focus

Aplicativo Flutter para registrar treinos de musculação e atividades aeróbicas, consultar o histórico e acompanhar o progresso semanal. Nesta versão, os dados são fornecidos por uma API Python e armazenados no PostgreSQL; o aplicativo não inclui bases JSON.

## Arquitetura

- Cliente mobile em Flutter e Dart.
- API REST em Python com FastAPI.
- Persistência PostgreSQL, com esquema versionado pelo Alembic.
- Serviço da API e banco em containers Docker Compose separados.
- Login com senha armazenada usando PBKDF2, sessão bearer revogável e acesso de visitante.
- Listagens paginadas na API e carregadas sob demanda pelo aplicativo.

## Requisitos

- Flutter SDK compatível com Dart 3.13.5 ou superior.
- Docker Engine e Docker Compose.
- Python 3.13 ou superior para executar os testes da API localmente.

## Inicialização

1. Crie o arquivo local de configuração:

   ```bash
   cp .env.example .env
   ```

2. Altere as senhas em `.env` antes de usar fora de uma máquina de desenvolvimento.

3. Inicie o PostgreSQL e a API:

   ```bash
   docker compose up --build
   ```

   O banco é inicializado com migrações Alembic e dados de demonstração. A conta de demonstração usa os valores de `DEMO_USERNAME` e `DEMO_PASSWORD` do arquivo `.env`; o exemplo contém `User` e `focus-demo-local`. O acesso de visitante também usa uma conta separada.

4. Instale as dependências Flutter e inicie o aplicativo:

   ```bash
   flutter pub get
   flutter run
   ```

   O endereço padrão da API é `http://127.0.0.1:8000/api/v1/`, adequado para execução local em Linux ou Web. Para emulador Android, use:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1/
   ```

   Em um dispositivo físico, substitua o endereço pelo IP local da máquina que executa o Docker.

5. Consulte `http://localhost:8000/docs` para a documentação interativa e `http://localhost:8000/health` para verificar a API.

Se a porta `8000` já estiver ocupada, defina `API_PORT` no `.env` e use o mesmo número no `API_BASE_URL` do aplicativo.

## Endpoints

| Método | Endpoint | Acesso |
| --- | --- | --- |
| `POST` | `/api/v1/auth/login` | Público |
| `POST` | `/api/v1/auth/guest` | Público |
| `POST` | `/api/v1/auth/logout` | Bearer |
| `GET` | `/api/v1/workouts?page=1&page_size=20` | Bearer |
| `GET` | `/api/v1/workouts/{id}` | Bearer |
| `POST` | `/api/v1/workouts` | Bearer |
| `GET` | `/api/v1/dashboard/summary?days=7` | Bearer |
| `GET` | `/api/v1/dashboard/activities?page=1&page_size=20` | Bearer |

As páginas retornam itens, total, número da página, tamanho da página e indicação de mais resultados. O cliente busca a próxima página quando a pessoa se aproxima do fim da lista.

## Testes

Testes do aplicativo:

```bash
flutter test
flutter analyze
```

Testes da API:

```bash
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r backend/requirements-dev.txt
PYTHONPATH=backend python -m pytest backend/tests
```

Os testes da API usam SQLite em memória para execução rápida e isolada. A execução normal com Docker usa PostgreSQL.

## Dados e credenciais

Os arquivos `assets/data/usuarios.json` e `assets/data/treinos.json` foram removidos do pacote Flutter. O serviço de inicialização cria no PostgreSQL a conta de demonstração, a conta de visitante e atividades de exemplo. As senhas e a URL de banco são configuradas pelo arquivo `.env`, que não deve ser enviado ao repositório.

As imagens, o tema e os demais recursos visuais do aplicativo permanecem no cliente Flutter. O material de referência da disciplina não faz parte deste repositório.
