######################################
# Stage: nodejs dependencies and build
FROM node:26.13.0-alpine3.24@sha256:c6ad9e9c1d80f6eb607c26b4b0a132ff7a2344fad1c78ea3baa2a7d4c8de6d94 AS builder

WORKDIR /webapp
ADD package.json .
ADD package-lock.json .
# use clean-modules on the same line as npm ci to be lighter in the cache
RUN npm ci
# Adding server files
ADD server server
ADD eslint.config.js .

# Check quality
ADD .gitignore .gitignore
RUN npm run lint

# Cleanup node_modules so it can be copied by next stage
RUN ./node_modules/.bin/clean-modules --yes && \
    npm prune --production && \
    rm -rf node_modules/.cache

##################################
# Stage: main nodejs service stage
FROM builder
MAINTAINER "contact@koumoul.com"

WORKDIR /webapp

RUN apk add --no-cache dumb-init

# We could copy /webapp whole, but this is better for layering / efficient cache use
COPY --from=builder /webapp/node_modules /webapp/node_modules
ADD server server
ADD config config

# Adding licence, manifests, etc.
ADD package.json .
ADD README.md BUILD.json* ./
ADD LICENSE .
ADD nodemon.json .

# configure node webapp environment
ENV NODE_ENV production
EXPOSE 9090

CMD ["dumb-init", "node", "server"]
