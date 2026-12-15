FROM maven:3.10.2-eclipse-temurin-21-noble@sha256:cbe57b1c0f9547158d5111978cf029642a7c0cdbf454f6ffd60c743c8f79b2cb AS builder
WORKDIR /build

ADD --checksum=sha256:252e924395d6438f276a89058644822995133eefa578cde0313698dc733d9530 https://codeload.github.com/spring-guides/gs-actuator-service/tar.gz/788012e6cb679cb36bfd15c4debc3eeb88554dc1 /tmp/spring-guide.tar.gz
RUN --mount=type=cache,id=spring-guide-demo-maven,target=/root/.m2/repository,sharing=locked \
    tar -xzf /tmp/spring-guide.tar.gz --strip-components=1 && \
    mvn --batch-mode --no-transfer-progress --strict-checksums \
      -f complete/pom.xml -Dproject.build.outputTimestamp=2026-01-01T00:00:00Z verify

FROM docker.io/library/debian:trixie-20261123@sha256:3cda3ca472ce45507a5109c6a3907093e24d9ae67d55954c9a07a45665dafba2 AS base

FROM base AS node
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ca-certificates openssh-server python3 python3-apt supervisor && \
    rm -rf /var/lib/apt/lists/* && rm -f /etc/ssh/ssh_host_*_key*
COPY --chmod=0755 scripts/start-node.sh /usr/local/bin/start-node
COPY config/ssh.conf /etc/supervisor/conf.d/ssh.conf
ENTRYPOINT ["/usr/local/bin/start-node"]

FROM base AS master
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ansible-core openssh-client && rm -rf /var/lib/apt/lists/*
WORKDIR /ansible
COPY ansible.cfg inventory.ini site.yml ./
COPY roles/ ./roles/
COPY --chmod=0755 scripts/start-master.sh /usr/local/bin/start-master
COPY --from=builder /build/complete/target/actuator-service-initial-0.0.1-SNAPSHOT.jar /tmp/bundle/application.jar
COPY --from=builder /build/LICENSE.txt /tmp/bundle/LICENSE.txt
COPY --chmod=0755 scripts/healthcheck.sh /tmp/bundle/tools/healthcheck.sh
RUN tar -czf roles/app/files/spring-guide-demo.tar.gz -C /tmp/bundle application.jar LICENSE.txt tools && \
    rm -rf /tmp/bundle
ENTRYPOINT ["/usr/local/bin/start-master"]
