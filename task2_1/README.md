# Сборка и проверка через Docker compose:
```
docker compose up -d
curl -i localhost:8080/health
```
# Сборка и проверка без compose:
```
docker build -t spring-guide-demo:1.0.0 .
docker run -p 8080:8080 spring-guide-demo:1.0.0
curl -i localhost:8080/health
```
# Исходники демо Spring Boot
https://github.com/spring-guides/gs-actuator-service
