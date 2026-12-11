# Build tái lập digest (context là root repo):
# SOURCE_DATE_EPOCH=$(git log -1 --pretty=%ct) \
#   docker buildx build --no-cache --provenance=false \
#   --build-arg SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
#   --output type=oci,dest=/tmp/famizi-web.tar,rewrite-timestamp=true \
#   -f ops/docker/web.Dockerfile .

FROM nginx:1.30.9-alpine@sha256:f4d899d80aace5e118306956588eb256be0a1bcac97058d98e4788cd1c9082d5 AS runtime

ENV TZ=Asia/Ho_Chi_Minh

COPY --chmod=0644 ops/docker/nginx.conf /etc/nginx/nginx.conf
# shortcut: phục vụ HTML giữ chỗ cho mốc M0, sẽ thay bằng build Vite ở E8
COPY --chown=10001:10001 --chmod=0644 ops/docker/web-placeholder/index.html /usr/share/nginx/html/index.html

USER 10001:10001
ENTRYPOINT []
CMD ["nginx", "-g", "daemon off;"]
