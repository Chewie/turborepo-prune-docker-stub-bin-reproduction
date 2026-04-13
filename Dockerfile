ARG NODE_VERSION=24.14.1-alpine3.22@sha256:4f33c7804fa7775b87875f512e25e515692210bfdeafd715eb8bc441c364e2f6

FROM node:${NODE_VERSION} AS base
RUN apk update && apk add --no-cache libc6-compat
ENV PNPM_HOME="/pnpm"
ENV PATH="${PNPM_HOME}:${PATH}"
RUN corepack enable
WORKDIR /app

FROM base AS prepare
RUN pnpm add -g turbo@2.9.7-canary.4
COPY . .
RUN turbo prune app --docker


FROM base AS build
COPY --from=prepare /app/out/json/ .

# Bit of a hack: pnpm will refuse to install the mytool bin in node_modules/.bin
# since the json folder only contains the package.json and no code is present,
# so we need to stub a fake file to make pnpm happy.

# Uncomment to make the docker build work
# RUN mkdir -p packages/build-tool/src && \
#   touch packages/build-tool/src/index.ts
RUN pnpm install --frozen-lockfile
COPY --from=prepare /app/out/full/ .
RUN pnpm exec turbo build

FROM base AS prod-deps
COPY --from=prepare /app/out/json/ .
RUN pnpm install --frozen-lockfile --prod --ignore-scripts


FROM base
WORKDIR /app/packages/app
USER 1000
EXPOSE 4000


COPY --from=prod-deps /app/node_modules /app/node_modules
COPY --from=prod-deps /app/packages/app/node_modules /app/packages/app/node_modules
COPY --from=build /app/packages/app/dist /app/packages/app/dist
COPY --from=build /app/packages/app/package.json /app/packages/app/package.json

CMD ["node", "dist/index.js"]
