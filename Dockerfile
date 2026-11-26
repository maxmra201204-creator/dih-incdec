# Etapa 1: herramientas con versiones fijas; si una prueba falla, la imagen no se construye
FROM ubuntu:24.04 AS build
RUN apt-get update \
 && apt-get install -y --no-install-recommends nasm binutils gcc libc6-dev make \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY . .
RUN make test && make all

# Etapa 2: imagen para ejecutar las pruebas y mediciones
FROM ubuntu:24.04
WORKDIR /app
COPY --from=build /src/registros /src/prueba_identidad /src/medicion /src/contencion ./
CMD ["./registros"]
