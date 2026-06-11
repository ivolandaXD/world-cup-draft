# World Cup Draft

Jogo multiplayer de navegador: monte seu time com lendas das Copas do Mundo, dispute um snake draft com amigos e simule uma Copa completa em poucos minutos.

## Stack

- Ruby 3.3.10 / Rails 8.1.2
- PostgreSQL
- Redis
- Sidekiq
- Turbo + Stimulus + Importmap
- ActionCable (Turbo Streams)
- Docker

## Desenvolvimento local

### Pré-requisitos

- Ruby 3.3.10 (rbenv recomendado)
- PostgreSQL
- Redis

### Setup

```bash
bundle install
bin/rails db:prepare
bin/rails db:seed
redis-server   # em outro terminal, se não estiver rodando
bin/dev
```

Acesse http://localhost:3000

`bin/dev` sobe o servidor Rails e o Sidekiq via Foreman.

### Reset completo

```bash
bin/rails db:drop db:create db:migrate db:seed
```

### Docker Compose

```bash
docker compose up --build
```

Serviços:

- **web** — Rails em http://localhost:3000
- **sidekiq** — worker de jobs (draft: timeout e bot pick)
- **db** — PostgreSQL
- **redis** — Redis

## Testes

```bash
bundle exec rails test
```

Em ambiente de teste, o draft usa **4 times** e **1 segundo por pick** para acelerar a suíte. Torneios completos nos testes ainda usam 32 participantes (`Room::FULL_TOURNAMENT_SIZE`).

Subset rápido (sem simular torneio completo):

```bash
bin/rails test test/models test/services/room_service_test.rb test/services/formation_service_test.rb test/services/draft_service_test.rb test/integration/
```

## Seeds (jogadores históricos)

```bash
bin/rails db:seed
```

Os jogadores ficam em `db/seeds/football_players_data.rb`. O seed é idempotente — rodar várias vezes não duplica jogadores.

Console útil:

```ruby
FootballPlayer.count
FootballPlayer.goalkeepers.count
FootballPlayer.defenders.count
FootballPlayer.midfielders.count
FootballPlayer.attackers.count

room = Room.last
room.status
room.room_players.count
room.room_players.human.count
room.room_players.bot.count
room.tournament&.public_slug
```

## Fluxo do jogo

1. **Home** — criar sala ou entrar com código
2. **Lobby** — host inicia quando todos estiverem prontos
3. **Formação** — cada humano escolhe tática (4-3-3, 4-4-2, etc.)
4. **Draft** — snake draft de 11 jogadores; bots completam até 32 times
5. **Copa** — grupos + mata-mata simulados rodada a rodada (host avança)
6. **Resultado** — campeão, artilharia, MVP e link público compartilhável

Barra de progresso nas telas principais: Lobby → Formação → Draft → Copa → Resultado.

## Variáveis de ambiente

Copie `.env.example` para `.env` em desenvolvimento.

| Variável | Obrigatória em produção | Padrão local | Descrição |
|----------|-------------------------|--------------|-----------|
| `DATABASE_URL` | Sim | — | URL PostgreSQL (plataformas injetam automaticamente) |
| `REDIS_URL` | Sim | `redis://localhost:6379/0` | Cache, Sidekiq e ActionCable |
| `RAILS_MASTER_KEY` | Sim | — | Chave de `config/credentials.yml.enc` |
| `APP_HOST` | Sim | `localhost:3000` | Host público sem protocolo (`draft.example.com`) |
| `APP_PROTOCOL` | Não | `https` (prod) / `http` (dev) | Protocolo para URLs absolutas |
| `RAILS_SERVE_STATIC_FILES` | Não | — | `true` para servir assets sem CDN/proxy |
| `RAILS_LOG_TO_STDOUT` | Recomendado | — | Documentação PaaS (logs já vão para STDOUT) |
| `FORCE_SSL` | Não | `true` | Redireciona HTTP → HTTPS |
| `DATABASE_HOST` | Dev | `localhost` | Host PostgreSQL (dev sem `DATABASE_URL`) |
| `DATABASE_USERNAME` | Dev | — | Usuário do banco |
| `DATABASE_PASSWORD` | Dev | — | Senha do banco |

## Deploy

Preparação genérica para Render, Railway, Fly.io, Heroku ou VPS com Docker.

### Processos obrigatórios

O MVP precisa de **dois processos** em produção:

| Processo | Comando |
|----------|---------|
| Web | `bundle exec puma -C config/puma.rb` |
| Worker | `bundle exec sidekiq -C config/sidekiq.yml` |

Ou use o `Procfile` na raiz do projeto.

Sem o worker, **bot picks e auto pick do draft não funcionam**.

### Comandos de release (primeiro deploy)

```bash
RAILS_ENV=production bin/rails db:migrate
RAILS_ENV=production bin/rails db:seed
```

**Seeds são obrigatórios no primeiro deploy.** Sem jogadores históricos, o draft não funciona. O seed é idempotente e não apaga salas nem torneios.

### Assets

```bash
SECRET_KEY_BASE_DUMMY=1 RAILS_ENV=production bin/rails assets:precompile
```

O `Dockerfile` de produção já executa esse passo no build.

### Health check

```text
GET /up
```

Rota pública, sem sessão. Use na plataforma para verificar se o app está no ar.

### Docker (produção)

```bash
docker build -t world-cup-draft .
docker run -p 80:80 \
  -e RAILS_MASTER_KEY=... \
  -e DATABASE_URL=... \
  -e REDIS_URL=... \
  -e APP_HOST=draft.example.com \
  world-cup-draft
```

O container padrão sobe apenas o **web**. Rode Sidekiq em um segundo container com o mesmo image e comando `bundle exec sidekiq`.

### Checklist pós-deploy

- [ ] Definir `DATABASE_URL`
- [ ] Definir `REDIS_URL`
- [ ] Definir `RAILS_MASTER_KEY`
- [ ] Definir `APP_HOST` (e `APP_PROTOCOL` se necessário)
- [ ] Rodar migrations
- [ ] Rodar seeds (primeiro deploy)
- [ ] Subir processo web
- [ ] Subir processo worker (Sidekiq)
- [ ] Testar `GET /up`
- [ ] Criar sala e entrar com duas abas
- [ ] Testar formação em tempo real (Turbo Streams)
- [ ] Testar draft com timer / auto pick
- [ ] Testar link público de resultado (`/results/:slug`)

## Status das fases (MVP)

| Fase | Status |
|------|--------|
| 1 — Base (Rails, Docker, layout) | Concluída |
| 2 — Salas e lobby | Concluída |
| 3 — Formação | Concluída |
| 4 — Jogadores históricos | Concluída |
| 5 — Draft | Concluída |
| 6 — Torneio | Concluída |
| 7 — Resultado e compartilhamento | Concluída |
| 8 — Polimento e testes | Concluída |
| 9 — Validação final e testes | Concluída |
| 10 — Preparação para deploy | Concluída |

## Observações do MVP

- Sem login: identificação por sessão (`room_player_id`)
- Bots preenchem automaticamente até 32 participantes no draft
- Apenas o host inicia partida, draft, Copa e avança rodadas
- Página pública de resultado: `/results/:slug` (sem sessão)
- Resultado interno (participantes): `/rooms/:code/result`

## Fora do escopo (propositalmente)

Login, perfil, ranking global, temporadas, chat, mercado, cartas especiais, admin, upload de jogadores, integrações externas, pagamentos, analytics avançado.
