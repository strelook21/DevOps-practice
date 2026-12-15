# Шаги сборки и проверки
1. Скопировать содержимое `.env.example` в `.env` и задать `POSTGRES_PASSWORD`
2. `docker compose up -d`
3. `curl -i localhost:80/health`

Для очистки данных хранилища использовать `docker compose down -v`
