FROM node:24.24.0-alpine3.25@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f AS builder
RUN apk --no-cache add python3 build-base pkgconf cairo-dev pango-dev jpeg-dev giflib-dev
WORKDIR /home/app/crafatar
COPY package.json package-lock.json ./
RUN npm ci
COPY . .

FROM builder AS test
RUN apk --no-cache add redis
RUN --network=none node test/cache-recovery.js && node test/image-processing.js && node test/http-cache-recovery.js
RUN npm prune --omit=dev

FROM node:24.24.0-alpine3.25@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f
# The busybox packages of the pinned image have CVE-2026-124747 (HIGH); upgrade them until the image ships the fix.
RUN apk --no-cache add --upgrade cairo pango jpeg giflib busybox busybox-binsh ssl_client && rm -rf /usr/local/lib/node_modules/npm /opt/yarn* /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/yarn /usr/local/bin/yarnpkg
WORKDIR /home/app/crafatar
COPY --chown=node:node --from=test /home/app/crafatar/node_modules/ node_modules/
COPY --chown=node:node package.json www.js config.js ./
COPY --chown=node:node lib/ lib/
RUN mkdir -p images/faces images/helms images/skins images/renders images/capes && chown -R node:node images
USER node
ENV NODE_ENV=production
ENTRYPOINT ["node", "www.js"]
EXPOSE 3000
