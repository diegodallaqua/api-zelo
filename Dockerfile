# Imagem de produção da API (usada pelo Render, que não tem runtime Java nativo).

# --- Build: compila e gera o jar. Os testes já rodam na CI. ---
FROM eclipse-temurin:17-jdk AS build
WORKDIR /app

# Dependências primeiro, em camada própria: só são baixadas de novo quando o pom.xml muda.
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN chmod +x mvnw && ./mvnw -B -ntp dependency:go-offline

COPY src/ src/
RUN ./mvnw -B -ntp -DskipTests package && cp target/api-zelo-*.jar app.jar

# --- Execução: só o JRE e o jar, com usuário sem privilégios. ---
FROM eclipse-temurin:17-jre
WORKDIR /app

RUN useradd --system --uid 10001 --no-create-home zelo \
    && mkdir -p /app/uploads && chown zelo /app/uploads
COPY --from=build /app/app.jar app.jar
USER zelo

# Ajustado para instâncias pequenas (plano gratuito do Render: 512 MB e 0,1 CPU):
# heap em ~55% da memória do contêiner, GC serial, pilhas menores e só o compilador C1 (sobe mais rápido).
# Pode ser sobrescrito pela variável de ambiente JAVA_TOOL_OPTIONS no painel do Render.
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=55 -XX:+UseSerialGC -Xss512k -XX:TieredStopAtLevel=1"

# O Render informa a porta em PORT (lida pelo application.yml); 8080 é o padrão local.
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
