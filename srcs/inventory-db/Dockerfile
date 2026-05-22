FROM debian:12-slim

ENV PGDATA=/var/lib/postgresql/data

RUN apt-get update \
    && apt-get install -y --no-install-recommends postgresql postgresql-contrib \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 5432
CMD ["entrypoint.sh"]
