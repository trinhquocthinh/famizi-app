# Build tái lập digest (context là root repo):
# SOURCE_DATE_EPOCH=$(git log -1 --pretty=%ct) \
#   docker buildx build --no-cache --provenance=false \
#   --build-arg SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
#   --output type=oci,dest=/tmp/famizi-migrate.tar,rewrite-timestamp=true \
#   -f ops/docker/migrate.Dockerfile .

FROM node:22-slim@sha256:de170b39439eb0e5a3444ad7d60b015614a381e10fecae2e30ec9e735122f38d AS runtime

WORKDIR /app
ENV NODE_ENV=production \
    TZ=Asia/Ho_Chi_Minh

USER 10001:10001
# shortcut: chưa có drizzle-kit, thay ở E1
CMD ["node", "-e", "console.log('chưa có migration')"]
