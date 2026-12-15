# Запуск и проверка
Перед началом нужно скопировать `.env.example` в `.env` и задать `POSTGRES_PASSWORD`. Далее нужно выполнить
```
kubectl apply -k .
kubectl -n spring-guide-stack get pods,svc,pvc # опционально чтобы убедиться в готовности подов
curl -i localhost:80/health
```
