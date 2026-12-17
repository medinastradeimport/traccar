FROM node:22-alpine AS web
WORKDIR /app
COPY traccar-web/package*.json ./
RUN npm install
COPY traccar-web/ ./
RUN npm run build

FROM eclipse-temurin:21-jdk-alpine AS backend
WORKDIR /app
COPY . .
RUN ./gradlew assemble --no-daemon

FROM eclipse-temurin:21-alpine AS jdk
RUN jlink --add-modules java.se,jdk.charsets,jdk.crypto.ec,jdk.net,jdk.unsupported \
    --strip-debug --no-header-files --no-man-pages --compress=zip-6 --output /jre

FROM alpine
WORKDIR /opt/traccar

COPY --from=jdk /jre /opt/traccar/jre
COPY --from=backend /app/target/tracker-server.jar /opt/traccar/
COPY --from=backend /app/target/lib /opt/traccar/lib
COPY --from=backend /app/schema /opt/traccar/schema
COPY --from=backend /app/templates /opt/traccar/templates
COPY --from=backend /app/setup/default.xml /opt/traccar/conf/default.xml
COPY --from=backend /app/setup/traccar.xml /opt/traccar/conf/traccar.xml

COPY --from=web /app/build /opt/traccar/web

ENTRYPOINT ["/opt/traccar/jre/bin/java", "-XX:+ExitOnOutOfMemoryError"]
CMD ["-jar", "tracker-server.jar", "conf/traccar.xml"]
