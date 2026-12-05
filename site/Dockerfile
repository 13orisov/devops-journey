FROM nginx:alpine
# Исправления Alpine, пока официальный nginx:alpine не пересобран (CVE в busybox, 05.12)
RUN apk upgrade --no-cache
COPY index.html /usr/share/nginx/html/index.html
COPY robots.txt /usr/share/nginx/html/robots.txt
COPY realip.conf /etc/nginx/conf.d/realip.conf
# SHA коммита, из которого собран образ: снаружи видно, какая версия в проде
ARG GIT_SHA=unknown
RUN printf '%s\n' "$GIT_SHA" > /usr/share/nginx/html/version.txt
