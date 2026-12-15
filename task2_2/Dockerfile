FROM maven:3.10.2-eclipse-temurin-21-noble@sha256:cbe57b1c0f9547158d5111978cf029642a7c0cdbf454f6ffd60c743c8f79b2cb AS builder
WORKDIR /build

ADD --checksum=sha256:252e924395d6438f276a89058644822995133eefa578cde0313698dc733d9530 https://codeload.github.com/spring-guides/gs-actuator-service/tar.gz/788012e6cb679cb36bfd15c4debc3eeb88554dc1 /tmp/spring-guide.tar.gz
RUN --mount=type=cache,id=spring-guide-demo-maven,target=/root/.m2/repository,sharing=locked \
    tar -xzf /tmp/spring-guide.tar.gz --strip-components=1 && \
    mvn --batch-mode --no-transfer-progress --strict-checksums \
      -f complete/pom.xml -Dproject.build.outputTimestamp=2026-01-01T00:00:00Z verify

FROM eclipse-temurin:21.0.13.1_2-jre-alpine-3.24@sha256:5d7689f47d670aca766b9503a70bccc2d73b4eb9221ae8f714ae958313c4ce70 AS runtime
WORKDIR /app
COPY --from=builder --chmod=0444 /build/complete/target/actuator-service-initial-0.0.1-SNAPSHOT.jar ./application.jar
COPY --from=builder --chmod=0444 /build/LICENSE.txt ./LICENSE.txt

ENV SERVER_ADDRESS=0.0.0.0 \
    SERVER_PORT=8080 \
    MANAGEMENT_SERVER_PORT=8080 \
    MANAGEMENT_ENDPOINTS_WEB_BASEPATH=/ \
    MANAGEMENT_ENDPOINTS_WEB_EXPOSURE_INCLUDE=health \
    MANAGEMENT_ENDPOINT_HEALTH_PROBES_ENABLED=false \
    MANAGEMENT_ENDPOINT_HEALTH_SHOWDETAILS=never \
    MANAGEMENT_ENDPOINT_HEALTH_SHOWCOMPONENTS=never
EXPOSE 8080/tcp
USER 10001:10001
HEALTHCHECK --interval=10s --timeout=3s --start-period=20s --retries=3 \
    CMD ["/bin/sh", "-c", "exec wget -q -O /dev/null \"http://127.0.0.1:${SERVER_PORT:-8080}/health\""]
ENTRYPOINT ["java", "-jar", "/app/application.jar"]
