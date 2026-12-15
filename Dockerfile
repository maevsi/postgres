# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

# PostGIS is compiled here instead of using `postgis/postgis`, which publishes no arm64 image.
# The build follows https://github.com/postgis/docker-postgis/blob/master/19-3.7/alpine/Dockerfile, without its regression tests.

########################
# Provide the base.

FROM postgres:19.0-alpine3.24@sha256:49d9f0e13889c07cc04f112a627f3a8804eaf61a01048f646de94e54eca54a04 AS base


########################
# Compile the extensions.

FROM base AS build

# renovate: datasource=github-tags depName=postgis/postgis
ENV POSTGIS_VERSION=3.7.0
# renovate: datasource=github-tags depName=pgvector/pgvector
ENV PGVECTOR_VERSION=v0.8.7

ADD https://github.com/postgis/postgis.git#${POSTGIS_VERSION} /usr/src/postgis
ADD https://github.com/pgvector/pgvector.git#${PGVECTOR_VERSION} /usr/src/pgvector

# renovate: datasource=repology depName=alpine_3_24/autoconf
ARG AUTOCONF_VERSION="2.73-r0"
# renovate: datasource=repology depName=alpine_3_24/automake
ARG AUTOMAKE_VERSION="1.18.1-r1"
# renovate: datasource=repology depName=alpine_3_24/bison
ARG BISON_VERSION="3.8.2-r3"
# renovate: datasource=repology depName=alpine_3_24/file
ARG FILE_VERSION="5.47-r2"
# renovate: datasource=repology depName=alpine_3_24/flex
ARG FLEX_VERSION="2.6.4-r8"
# renovate: datasource=repology depName=alpine_3_24/g++
ARG G___VERSION="15.2.0-r5"
# renovate: datasource=repology depName=alpine_3_24/gcc
ARG GCC_VERSION="15.2.0-r5"
# renovate: datasource=repology depName=alpine_3_24/gdal-dev
ARG GDAL_DEV_VERSION="3.13.3-r0"
# renovate: datasource=repology depName=alpine_3_24/geos-dev
ARG GEOS_DEV_VERSION="3.14.1-r0"
# renovate: datasource=repology depName=alpine_3_24/gettext-dev
ARG GETTEXT_DEV_VERSION="1.0-r0"
# renovate: datasource=repology depName=alpine_3_24/gmp-dev
ARG GMP_DEV_VERSION="6.3.0-r4"
# renovate: datasource=repology depName=alpine_3_24/json-c-dev
ARG JSON_C_DEV_VERSION="0.18-r1"
# renovate: datasource=repology depName=alpine_3_24/libtool
ARG LIBTOOL_VERSION="2.6.0-r1"
# renovate: datasource=repology depName=alpine_3_24/libxml2-dev
ARG LIBXML2_DEV_VERSION="2.13.9-r5"
# renovate: datasource=repology depName=alpine_3_24/make
ARG MAKE_VERSION="4.4.1-r4"
# renovate: datasource=repology depName=alpine_3_24/pcre2-dev
ARG PCRE2_DEV_VERSION="10.49-r0"
# renovate: datasource=repology depName=alpine_3_24/perl
ARG PERL_VERSION="5.42.3-r0"
# renovate: datasource=repology depName=alpine_3_24/proj-dev
ARG PROJ_DEV_VERSION="9.8.1-r0"
# renovate: datasource=repology depName=alpine_3_24/protobuf-c-dev
ARG PROTOBUF_C_DEV_VERSION="1.5.2-r2"
# renovate: datasource=repology depName=alpine_3_24/sfcgal-dev
ARG SFCGAL_DEV_VERSION="2.2.0-r0"

# `DOCKER_PG_LLVM_DEPS` names the clang and llvm versions that the base image's PostgreSQL was built with, which its JIT bitcode needs.
# A git checkout gives all files arbitrary modification times, so make may regenerate the committed parsers, which needs bison and flex.
# hadolint ignore=DL3018,SC2086
RUN apk add --no-cache \
      $DOCKER_PG_LLVM_DEPS \
      autoconf="${AUTOCONF_VERSION}" \
      automake="${AUTOMAKE_VERSION}" \
      bison="${BISON_VERSION}" \
      file="${FILE_VERSION}" \
      flex="${FLEX_VERSION}" \
      g++="${G___VERSION}" \
      gcc="${GCC_VERSION}" \
      gdal-dev="${GDAL_DEV_VERSION}" \
      geos-dev="${GEOS_DEV_VERSION}" \
      gettext-dev="${GETTEXT_DEV_VERSION}" \
      gmp-dev="${GMP_DEV_VERSION}" \
      json-c-dev="${JSON_C_DEV_VERSION}" \
      libtool="${LIBTOOL_VERSION}" \
      libxml2-dev="${LIBXML2_DEV_VERSION}" \
      make="${MAKE_VERSION}" \
      pcre2-dev="${PCRE2_DEV_VERSION}" \
      perl="${PERL_VERSION}" \
      proj-dev="${PROJ_DEV_VERSION}" \
      protobuf-c-dev="${PROTOBUF_C_DEV_VERSION}" \
      sfcgal-dev="${SFCGAL_DEV_VERSION}"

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

# renovate: datasource=repology depName=alpine_3_24/ca-certificates
ARG CA_CERTIFICATES_VERSION="20261020-r0"
# renovate: datasource=repology depName=alpine_3_24/gdal
ARG GDAL_VERSION="3.13.3-r0"
# renovate: datasource=repology depName=alpine_3_24/geos
ARG GEOS_VERSION="3.14.1-r0"
# renovate: datasource=repology depName=alpine_3_24/gmp
ARG GMP_VERSION="6.3.0-r4"
# renovate: datasource=repology depName=alpine_3_24/json-c
ARG JSON_C_VERSION="0.18-r1"
# renovate: datasource=repology depName=alpine_3_24/libstdc++
ARG LIBSTDC___VERSION="15.2.0-r5"
# renovate: datasource=repology depName=alpine_3_24/mimalloc2
ARG MIMALLOC2_VERSION="2.2.7-r0"
# renovate: datasource=repology depName=alpine_3_24/pcre2
ARG PCRE2_VERSION="10.49-r0"
# renovate: datasource=repology depName=alpine_3_24/proj
ARG PROJ_VERSION="9.8.1-r0"
# renovate: datasource=repology depName=alpine_3_24/protobuf-c
ARG PROTOBUF_C_VERSION="1.5.2-r2"
# renovate: datasource=repology depName=alpine_3_24/sfcgal
ARG SFCGAL_VERSION="2.2.0-r0"
RUN apk add --no-cache \
      ca-certificates="${CA_CERTIFICATES_VERSION}" \
      gdal="${GDAL_VERSION}" \
      geos="${GEOS_VERSION}" \
      gmp="${GMP_VERSION}" \
      json-c="${JSON_C_VERSION}" \
      libstdc++="${LIBSTDC___VERSION}" \
      mimalloc2="${MIMALLOC2_VERSION}" \
      pcre2="${PCRE2_VERSION}" \
      proj="${PROJ_VERSION}" \
      protobuf-c="${PROTOBUF_C_VERSION}" \
      sfcgal="${SFCGAL_VERSION}"

COPY --from=build /srv/extensions/usr/local /usr/local

# musl's allocator returns freed memory to the kernel after every row, so a query calling `ts_rank_cd` per row spends most of its time on page faults and runs over ten times slower than with glibc.
ENV LD_PRELOAD=/usr/lib/libmimalloc.so.2
