ARG version="stable-alpine"

# Étape 1 : récupération du site
FROM alpine:latest AS source
RUN apk add --no-cache git \
    && git clone --depth 1 https://github.com/diranetafen/static-website-example.git /site \
    && rm -rf /site/.git

# Étape 2 : image finale
FROM nginx:${version}
LABEL maintainer="Peterson MOUANDA"

RUN rm -rf /usr/share/nginx/html/*
COPY --from=source /site/ /usr/share/nginx/html/

EXPOSE 80