FROM node:26.15.1-alpine3.25@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33 AS builder
RUN apk --no-cache add python3 build-base pkgconf cairo-dev pango-dev jpeg-dev giflib-dev
WORKDIR /home/app/crafatar
COPY package.json package-lock.json ./
RUN npm ci
COPY . .

FROM builder AS test
RUN apk --no-cache add redis
RUN --network=none node test/cache-recovery.js && node test/image-processing.js && node test/http-cache-recovery.js
RUN npm prune --omit=dev

FROM node:26.15.1-alpine3.25@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33
# Patches newer than the pinned image. CI sets OS_PATCHES to the date so that no older cached layer is reused.
ARG OS_PATCHES
RUN apk --no-cache upgrade && apk --no-cache add cairo pango jpeg giflib && rm -rf /usr/local/lib/node_modules/npm /opt/yarn* /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/yarn /usr/local/bin/yarnpkg
WORKDIR /home/app/crafatar
COPY --chown=node:node --from=test /home/app/crafatar/node_modules/ node_modules/
COPY --chown=node:node package.json www.js config.js ./
COPY --chown=node:node lib/ lib/
RUN mkdir -p images/faces images/helms images/skins images/renders images/capes && chown -R node:node images
USER node
ENV NODE_ENV=production
ENTRYPOINT ["node", "www.js"]
EXPOSE 3000
