FROM nginx:alpine
# Исправления Alpine, пока официальный nginx:alpine не пересобран (CVE в busybox, 05.12)
RUN apk upgrade --no-cache
COPY index.html /usr/share/nginx/html/index.html
COPY robots.txt /usr/share/nginx/html/robots.txt
COPY realip.conf /etc/nginx/conf.d/realip.conf
