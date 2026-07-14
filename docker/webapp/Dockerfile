# Web application deployed as a Podman container on the Azure Linux VM.
# The image is self-contained: it ships the static content, a self-signed
# X.509 certificate and the Basic Auth credentials file, so no manual
# configuration step is required once the container is running (Ansible
# only needs to pull and start it).

FROM nginx:1.27-alpine

# openssl -> generate the self-signed certificate
# apache2-utils -> provides htpasswd to generate the Basic Auth credentials file
RUN apk add --no-cache openssl apache2-utils

# Static content shown by the web server (free choice per the assignment).
COPY html/ /usr/share/nginx/html/

# Virtual host configuration: TLS + Basic Auth.
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Default demo credentials. Override at build time (--build-arg) if a
# different password is desired, e.g. injected from a CI secret.
ARG BASIC_AUTH_USER=student
ARG BASIC_AUTH_PASSWORD=CasoPractico2!

RUN mkdir -p /etc/nginx/certs && \
    openssl req -x509 -nodes -newkey rsa:2048 \
      -keyout /etc/nginx/certs/server.key \
      -out /etc/nginx/certs/server.crt \
      -days 365 \
      -subj "/C=ES/ST=LaRioja/L=Logrono/O=UNIR/OU=CasoPractico2/CN=casopractico2.local" && \
    htpasswd -bc /etc/nginx/.htpasswd "${BASIC_AUTH_USER}" "${BASIC_AUTH_PASSWORD}" && \
    chmod 644 /etc/nginx/certs/server.crt /etc/nginx/.htpasswd && \
    chmod 600 /etc/nginx/certs/server.key

EXPOSE 443

# The base nginx image already runs "nginx -g daemon off;" as CMD.
