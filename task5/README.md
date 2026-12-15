# Сборка и деплой Spring Health в Jenkins

`application/` содержит Maven-приложение, тест `/health` и `Jenkinsfile` сборки. `deployment/` содержит `ansible/Jenkinsfile`, инвентарь, playbook и его роли. Каждый каталог используйте как корень отдельного Git-репозитория. `site.yml` ссылается на обе роли, а Jenkins ограничивает запуск группой `application`.

## Настройка

1. Добавьте в Jenkins плагины Pipeline, Git, Pipeline: Build Step, Credentials Binding, JUnit, Allure и SonarQube Scanner for Jenkins. Настройте инструменты `jdk21` (JDK 21), `maven` и `allure2` (Allure 2 Commandline).
2. Назначьте Linux-агентам ярлыки `linux-build` и `linux-deploy`. Для сборки нужны Git, curl и `sha256sum`. Агенту деплоя также нужны GNU tar, gzip, OpenSSH и `ansible-playbook`. Можно назначить оба ярлыка одному агенту.
3. Создайте в Nexus репозиторий `raw (hosted)` с именем `spring-health-builds` и политикой **Disable redeploy**. Задайте в глобальном окружении Jenkins `NEXUS_URL`. Добавьте credentials `nexus_cred` типа **Username with password** с правами загрузки и чтения.
4. Создайте проект SonarQube с ключом `spring-health`. Добавьте в Jenkins сервер `sonarqube` с токеном анализа типа **Secret text**. Настройте webhook `<JENKINS_URL>/sonarqube-webhook/`. Если SonarQube отклоняет приватный адрес Jenkins, добавьте его IP в **Allowed addresses** в версиях, где доступна эта настройка.
5. Добавьте в Jenkins `ansible_ssh` типа **SSH Username with private key** с ключом без парольной фразы и `ansible_known_hosts` типа **Secret file** с проверенным ключом хоста.

Создайте две **Pipeline job** с настройкой **Pipeline script from SCM**, Git-URL соответствующего репозитория и веткой `*/main`. Для закрытых репозиториев задайте Git credentials в настройках SCM.

| Job | Корень репозитория | Script Path |
| --- | --- | --- |
| `spring-health-build` | `application/` | `Jenkinsfile` |
| `spring-health-deploy` | `deployment/` | `ansible/Jenkinsfile` |

Перед первым автоматическим запуском деплоя задайте в `spring-health-deploy` строковые параметры `ARTIFACT_PATH` и `ARTIFACT_SHA256` с пустыми значениями по умолчанию. Если jobы находятся в папке Jenkins, укажите полный путь задания деплоя в `DEPLOY_JOB` файла `application/Jenkinsfile`, например `/devops/spring-health-deploy`.

## Запуск

Запустите `spring-health-build`. По умолчанию включены `RUN_TESTS`, `RUN_SONAR` и `RUN_DEPLOY`. Jenkins публикует JUnit и Allure, ждёт Quality Gate, загружает JAR в Nexus и запускает `spring-health-deploy`. Деплой сверяет SHA‑256, упаковывает JAR для роли `app` и запускает `site.yml` по SSH.

Для сборки с публикацией JAR снимите `RUN_DEPLOY`. Для повторного деплоя передайте `ARTIFACT_PATH` и `ARTIFACT_SHA256` из консоли нужной сборки напрямую в `spring-health-deploy`.
