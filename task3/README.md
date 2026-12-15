# Запуск и проверка
```
docker compose up -d
docker compose logs -f master
```
После строки `RECAP`
```
curl -i localhost/health
```

# Используемые исходники
https://github.com/spring-guides/gs-actuator-service
https://hub.docker.com/_/debian
https://sources.debian.org/src/ansible-core
https://sources.debian.org/src/nginx
