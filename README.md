# Focus

Aplicativo Flutter para registrar treinos de musculação e atividades aeróbicas, consultar o histórico e acompanhar o progresso semanal. Nesta versão, os dados são fornecidos por uma API Python e armazenados no PostgreSQL; o aplicativo não inclui bases JSON.

## Arquitetura

- Cliente Flutter e Dart.
- API REST em Python com FastAPI.
- Persistência PostgreSQL, com esquema versionado pelo Alembic.
- Aplicativo Flutter, API Python e banco PostgreSQL executados em containers Docker Compose separados.
- Login com senha armazenada usando PBKDF2, sessão bearer revogável e acesso de visitante.
- Listagens paginadas na API e carregadas sob demanda pelo aplicativo.

## Requisitos

- Docker Engine e Docker Compose.
- Python 3.13 ou superior para executar os testes da API localmente.

## Inicialização

1. Crie o arquivo local de configuração:

   ```bash
   cp .env.example .env
   ```

2. Altere as senhas em `.env` antes de usar fora de uma máquina de desenvolvimento.

3. Inicie o PostgreSQL, a API e o aplicativo Flutter:

   ```bash
   docker compose up --build
   ```

   O container `client` instala as dependências Flutter e inicia o servidor web automaticamente. O banco é inicializado com migrações Alembic e dados de demonstração. A conta de demonstração usa os valores de `DEMO_USERNAME` e `DEMO_PASSWORD` do arquivo `.env`; o exemplo contém `admin` e `admin123`. O acesso de visitante também usa uma conta separada. Altere a senha antes de usar fora de uma máquina de desenvolvimento.

4. Abra `http://localhost:8080`. Para acompanhar o início do cliente:

   ```bash
   docker compose logs -f client
   ```

   O SDK também está disponível para rodar `flutter test`, `flutter analyze` ou outros comandos no container.

5. Consulte `http://localhost:<API_PORT>/docs` para a documentação interativa e `http://localhost:<API_PORT>/health` para verificar a API, usando o valor de `API_PORT` definido no `.env` (8001 no exemplo).

Se as portas `8001` ou `8080` já estiverem ocupadas, altere `API_PORT` ou `CLIENT_PORT` no `.env`. O app usa `API_PORT` por padrão; no emulador Android, sobrescreva a URL usando `--dart-define=API_BASE_URL=http://10.0.2.2:<API_PORT>/api/v1/`.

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

As páginas retornam itens, total, número da página, tamanho da página e indicação de mais resultados. O cliente busca páginas adicionais conforme necessário. No dashboard, é possível selecionar um exercício e comparar a evolução de carga e repetições em gráficos; o histórico mais antigo também é paginado.

Endpoints de evolução: `GET /api/v1/dashboard/progress/exercises` lista os exercícios disponíveis; `GET /api/v1/dashboard/progress?exercise_name=Supino&page=1&page_size=20` retorna os registros de carga e repetições desse exercício.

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
