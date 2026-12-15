FROM node:22-alpine AS build-stage
WORKDIR /app
COPY package*.json ./
COPY .npmrc ./
COPY npm-shrinkwrap.json ./
RUN npm ci --ignore-scripts

# Now manually run only needed scripts
COPY public ./public
COPY src ./src
COPY scripts ./scripts
COPY *.js ./
COPY *.yml ./
COPY *.ts ./
COPY *.npmrc ./
COPY *.mjs ./
COPY *.cjs ./
COPY *.conf ./
COPY *.json ./
COPY *.quasar ./
COPY index.html ./index.html


RUN npm run convert

RUN npm run build

# nginx as uid 101 on port 8080. The digest pins the content of the tag.
FROM nginx/nginx-unprivileged:stable-alpine-slim@sha256:2f4941bde3c236817a85477f838e0a327cca4f221a20d01bcd49d5b34153636f AS production-stage

# The alpine base lags the package repository of Alpine: take every fixed package.
USER root
# entrypoint.sh is a bash script, and it writes into /app at start.
RUN apk upgrade --no-cache && apk add --no-cache bash && mkdir /app && chown 101:101 /app
USER 101

COPY nginx.conf /etc/nginx/nginx.conf
COPY --chown=101:101 --from=build-stage /app/dist/spa /app
COPY --chown=101:101 --from=build-stage /app/src/assets/data/data.csv /app/src/assets/data/data.csv
EXPOSE 8080

COPY --chown=101:101 entrypoint.sh /app/entrypoint.sh
ENTRYPOINT ["/app/entrypoint.sh"]

CMD ["nginx", "-g", "daemon off;"]
