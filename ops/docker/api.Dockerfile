# Build tái lập digest (context là root repo):
# SOURCE_DATE_EPOCH=$(git log -1 --pretty=%ct) \
#   docker buildx build --no-cache --provenance=false \
#   --build-arg SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
#   --output type=oci,dest=/tmp/famizi-api.tar,rewrite-timestamp=true \
#   -f ops/docker/api.Dockerfile .
# Worker dùng chung image này và ghi đè CMD: node apps/worker/dist/index.js

FROM node:22-slim@sha256:de170b39439eb0e5a3444ad7d60b015614a381e10fecae2e30ec9e735122f38d AS build

WORKDIR /app
ENV YARN_ENABLE_SCRIPTS=false

RUN corepack enable

COPY package.json yarn.lock .yarnrc.yml tsconfig.json tsconfig.base.json ./
COPY apps/api/package.json apps/api/tsconfig.json ./apps/api/
COPY apps/worker/package.json apps/worker/tsconfig.json ./apps/worker/
COPY apps/app-web/package.json apps/app-web/tsconfig.json ./apps/app-web/
COPY modules/platform/package.json modules/platform/tsconfig.json ./modules/platform/
COPY modules/reminders/package.json modules/reminders/tsconfig.json ./modules/reminders/
COPY packages/contracts/package.json packages/contracts/tsconfig.json ./packages/contracts/
COPY packages/product-facts/package.json packages/product-facts/tsconfig.json ./packages/product-facts/
COPY packages/ui/package.json packages/ui/tsconfig.json ./packages/ui/

RUN yarn install --immutable

COPY apps ./apps
COPY modules ./modules
COPY packages ./packages

# Xoá file test khỏi src trước khi biên dịch và thay alias @src/* trong dist
RUN find apps modules packages -path '*/src/*' \( -name '*.test.ts' -o -name '*.test.tsx' \) -delete \
    && yarn tsc -b apps/api apps/worker \
    && yarn tsc-alias -p apps/api/tsconfig.json \
    && yarn tsc-alias -p apps/worker/tsconfig.json

FROM node:22-slim@sha256:de170b39439eb0e5a3444ad7d60b015614a381e10fecae2e30ec9e735122f38d AS prod-deps

WORKDIR /app
ENV YARN_ENABLE_SCRIPTS=false

RUN corepack enable

COPY package.json yarn.lock .yarnrc.yml ./
COPY apps/api/package.json ./apps/api/
COPY apps/worker/package.json ./apps/worker/
COPY apps/app-web/package.json ./apps/app-web/
COPY modules/platform/package.json ./modules/platform/
COPY modules/reminders/package.json ./modules/reminders/
COPY packages/contracts/package.json ./packages/contracts/
COPY packages/product-facts/package.json ./packages/product-facts/
COPY packages/ui/package.json ./packages/ui/

# Chỉ cài dependency production cho api và worker, bỏ tệp trạng thái Yarn
RUN yarn workspaces focus --production @famizi/api @famizi/worker \
    && mkdir -p node_modules \
    && rm -f node_modules/.yarn-state.yml \
    && chmod 0644 package.json apps/api/package.json apps/worker/package.json

FROM node:22-slim@sha256:de170b39439eb0e5a3444ad7d60b015614a381e10fecae2e30ec9e735122f38d AS runtime

WORKDIR /app
ENV NODE_ENV=production \
    TZ=Asia/Ho_Chi_Minh

COPY --from=prod-deps --chown=10001:10001 /app/package.json ./package.json
COPY --from=prod-deps --chown=10001:10001 /app/apps/api/package.json ./apps/api/package.json
COPY --from=prod-deps --chown=10001:10001 /app/apps/worker/package.json ./apps/worker/package.json
COPY --from=prod-deps --chown=10001:10001 /app/node_modules ./node_modules
COPY --from=build --chown=10001:10001 /app/apps/api/dist ./apps/api/dist
COPY --from=build --chown=10001:10001 /app/apps/worker/dist ./apps/worker/dist

USER 10001:10001
CMD ["node", "apps/api/dist/index.js"]
