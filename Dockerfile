# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

# PostGIS is compiled here instead of using `postgis/postgis`, which publishes no arm64 image.
# The build follows https://github.com/postgis/docker-postgis/blob/master/19-3.7/alpine/Dockerfile, without its regression tests.

########################
# Provide the base.

FROM postgres:19.0-alpine3.24@sha256:aa5f1dbf672ed8bedc75f350272ce9614808adb0891aeed17ddcc7178b210cb4 AS base


########################
# Compile the extensions.

FROM base AS build

# renovate: datasource=github-tags depName=postgis/postgis
ENV POSTGIS_VERSION=3.7.0
# renovate: datasource=github-tags depName=pgvector/pgvector
ENV PGVECTOR_VERSION=v0.8.7

ADD https://github.com/postgis/postgis.git#${POSTGIS_VERSION} /usr/src/postgis
ADD https://github.com/pgvector/pgvector.git#${PGVECTOR_VERSION} /usr/src/pgvector

# `DOCKER_PG_LLVM_DEPS` names the clang and llvm versions that the base image's PostgreSQL was built with, which its JIT bitcode needs.
# A git checkout gives all files arbitrary modification times, so make may regenerate the committed parsers, which needs bison and flex.
RUN apk add --no-cache \
      $DOCKER_PG_LLVM_DEPS \
      autoconf \
      automake \
      bison \
      file \
      flex \
      g++ \
      gcc \
      gdal-dev \
      geos-dev \
      gettext-dev \
      gmp-dev \
      json-c-dev \
      libtool \
      libxml2-dev \
      make \
      pcre2-dev \
      perl \
      proj-dev \
      protobuf-c-dev \
      sfcgal-dev

WORKDIR /usr/src/postgis

RUN gettextize \
    && ./autogen.sh \
    && ./configure --enable-lto \
    && make -j"$(nproc)" \
    && make install DESTDIR=/srv/extensions

WORKDIR /usr/src/pgvector

# An empty `OPTFLAGS` drops `-march=native`, which would tie the build to the CPU of the machine building it.
RUN make OPTFLAGS="" \
    && make install DESTDIR=/srv/extensions


########################
# Serve the database.

FROM base AS production

RUN apk add --no-cache \
      ca-certificates \
      gdal \
      geos \
      gmp \
      json-c \
      libstdc++ \
      mimalloc2 \
      pcre2 \
      proj \
      protobuf-c \
      sfcgal

COPY --from=build /srv/extensions/usr/local /usr/local

# musl's allocator returns freed memory to the kernel after every row, so a query calling `ts_rank_cd` per row spends most of its time on page faults and runs over ten times slower than with glibc.
ENV LD_PRELOAD=/usr/lib/libmimalloc.so.2
