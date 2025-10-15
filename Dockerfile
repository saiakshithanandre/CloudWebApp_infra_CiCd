FROM eclipse-temurin:21-jre
WORKDIR /app

# Copy the built jar into the image
COPY target/Aws_Docker-1.0.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
