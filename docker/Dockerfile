# syntax=docker/dockerfile:1.7

FROM python:3.10.18-slim-bookworm AS builder

ARG TARGETARCH
ARG LIGHTDOCK_VERSION=0.9.4
ARG LIGHTDOCK_TAG=0.9.4
ARG LIGHTDOCK_COMMIT=eaf05c7c39a3d8fbf715cb74a2dfe2857778107f
ARG LIGHTDOCK_SOURCE_URL=https://files.pythonhosted.org/packages/40/b9/284d03334b6852291f32b13733352094d426c0260cc9d61917e98ea77a2c/lightdock-0.9.4.tar.gz
ARG LIGHTDOCK_SOURCE_SHA256=9a11f2aeb7415011c4f2bf4ecb9c536312b1a039e9906924e7ec0f8261992863
ARG LIGHTDOCK_RECEPTOR_SHA256=fe5cf288e87f5ba5e280ffba90be6a50649b7a603730a00e80ea8bd6cc191d31
ARG LIGHTDOCK_LIGAND_SHA256=cb4604c39ed07a24126bc5cd505f47fcd85edafe7fd96bf7b8c69b927256bf4f

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN set -eux; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=3 update \
       && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
            build-essential \
            ca-certificates \
            curl \
            libopenmpi-dev \
            openmpi-bin; then \
        break; \
      fi; \
      if [ "${attempt}" = "5" ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 5; \
    done; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/lightdock-build

RUN set -eux; \
    curl --retry 8 --retry-delay 2 --retry-all-errors \
      --connect-timeout 20 --max-time 1800 -fsSL \
      "${LIGHTDOCK_SOURCE_URL}" -o lightdock.tar.gz; \
    echo "${LIGHTDOCK_SOURCE_SHA256}  lightdock.tar.gz" | sha256sum -c -; \
    mkdir lightdock-source; \
    tar --no-same-owner -xzf lightdock.tar.gz \
      -C lightdock-source --strip-components=1; \
    grep -Fx "CURRENT_VERSION = \"${LIGHTDOCK_VERSION}\"" \
      lightdock-source/lightdock/version.py >/dev/null; \
    grep -F 'license="GPLv3 License"' lightdock-source/setup.py >/dev/null; \
    python -m venv /opt/lightdock/venv; \
    /opt/lightdock/venv/bin/pip install \
      --no-cache-dir \
      --no-compile \
      "wheel==0.45.1" \
      "numpy==1.26.4" \
      "scipy==1.11.4" \
      "Cython==0.29.37" \
      "biopython==1.85" \
      "pyparsing==3.1.1"; \
    /opt/lightdock/venv/bin/pip install \
      --no-cache-dir \
      --no-compile \
      "ProDy==2.6.1" \
      "freesasa==2.2.1" \
      "mpi4py==4.1.2"; \
    /opt/lightdock/venv/bin/pip install \
      --no-cache-dir \
      --no-compile \
      --no-deps \
      --no-build-isolation \
      ./lightdock-source; \
    test "$(/opt/lightdock/venv/bin/python -c 'from lightdock.version import CURRENT_VERSION; print(CURRENT_VERSION)')" \
      = "${LIGHTDOCK_VERSION}"; \
    mkdir -p \
      /opt/lightdock/share/doc/lightdock \
      /opt/lightdock/share/licenses/lightdock \
      /opt/lightdock/share/licenses/python-packages \
      /opt/lightdock/share/provenance/lightdock \
      /opt/lightdock/share/source/lightdock \
      /opt/lightdock/share/testdata; \
    install -m 0644 \
      lightdock-source/README.md \
      lightdock-source/setup.py \
      /opt/lightdock/share/doc/lightdock/; \
    install -m 0644 lightdock-source/LICENSE \
      /opt/lightdock/share/licenses/lightdock/GPL-3.0.txt; \
    install -m 0644 lightdock.tar.gz \
      "/opt/lightdock/share/source/lightdock/lightdock-${LIGHTDOCK_VERSION}.tar.gz"; \
    install -m 0644 \
      lightdock-source/lightdock/test/bin/golden_data/regression_fastdfire_short/2UUY_rec.pdb \
      /opt/lightdock/share/testdata/2UUY_rec.pdb; \
    install -m 0644 \
      lightdock-source/lightdock/test/bin/golden_data/regression_fastdfire_short/2UUY_lig.pdb \
      /opt/lightdock/share/testdata/2UUY_lig.pdb; \
    echo "${LIGHTDOCK_RECEPTOR_SHA256}  /opt/lightdock/share/testdata/2UUY_rec.pdb" \
      | sha256sum -c -; \
    echo "${LIGHTDOCK_LIGAND_SHA256}  /opt/lightdock/share/testdata/2UUY_lig.pdb" \
      | sha256sum -c -; \
    site_packages=$(/opt/lightdock/venv/bin/python -c 'import sysconfig; print(sysconfig.get_paths()["purelib"])'); \
    for dist in "${site_packages}"/*.dist-info; do \
      test -d "${dist}" || continue; \
      name=$(basename "${dist}"); \
      destination="/opt/lightdock/share/licenses/python-packages/${name}"; \
      mkdir -p "${destination}"; \
      if test -d "${dist}/licenses"; then \
        cp -a "${dist}/licenses" "${destination}/"; \
      fi; \
      for license_file in \
        "${dist}"/LICENSE \
        "${dist}"/LICENSE.txt \
        "${dist}"/LICENSE.md \
        "${dist}"/COPYING \
        "${dist}"/COPYING.txt; do \
        if test -f "${license_file}"; then \
          install -m 0644 "${license_file}" \
            "${destination}/$(basename "${license_file}")"; \
        fi; \
      done; \
      if ! find "${destination}" -type f -print -quit | grep -q .; then \
        rmdir "${destination}"; \
      fi; \
    done; \
    /opt/lightdock/venv/bin/pip list --format=freeze \
      | sed 's/==/\t/' \
      | LC_ALL=C sort \
      > /opt/lightdock/share/provenance/lightdock/python-packages.tsv; \
    dpkg-query -W -f='${Package}\t${Version}\n' | sort \
      > /opt/lightdock/share/provenance/lightdock/build-packages.tsv; \
    { \
      printf 'upstream_name=LightDock\n'; \
      printf 'upstream_version=%s\n' "${LIGHTDOCK_VERSION}"; \
      printf 'upstream_tag=%s\n' "${LIGHTDOCK_TAG}"; \
      printf 'upstream_commit=%s\n' "${LIGHTDOCK_COMMIT}"; \
      printf 'source_url=%s\n' "${LIGHTDOCK_SOURCE_URL}"; \
      printf 'source_sha256=%s\n' "${LIGHTDOCK_SOURCE_SHA256}"; \
      printf 'fixture_receptor_sha256=%s\n' "${LIGHTDOCK_RECEPTOR_SHA256}"; \
      printf 'fixture_ligand_sha256=%s\n' "${LIGHTDOCK_LIGAND_SHA256}"; \
      printf 'build_arch=%s\n' "${TARGETARCH:-unknown}"; \
      printf 'python_runtime=CPython 3.10 with an app-specific virtual environment\n'; \
      printf 'included=all upstream command scripts, Python API, bundled scoring functions and data, multiprocessing, and MPI execution\n'; \
      printf 'network_boundary=no runtime download, database, model, remote API, or service is required\n'; \
      printf 'optional_external=site-specific multi-node MPI launcher configuration and user-defined scoring modules remain user responsibilities\n'; \
    } > /opt/lightdock/share/provenance/lightdock/source.txt; \
    find "${site_packages}" -depth -type d \
      \( -name test -o -name tests \) -exec rm -rf '{}' +; \
    rm -rf \
      "${site_packages}"/pip \
      "${site_packages}"/pip-*.dist-info \
      "${site_packages}"/setuptools \
      "${site_packages}"/setuptools-*.dist-info \
      "${site_packages}"/pkg_resources \
      "${site_packages}"/_distutils_hack \
      "${site_packages}"/wheel \
      "${site_packages}"/wheel-*.dist-info; \
    rm -f \
      /opt/lightdock/venv/bin/pip \
      /opt/lightdock/venv/bin/pip3 \
      /opt/lightdock/venv/bin/pip3.* \
      /opt/lightdock/venv/bin/wheel; \
    find /opt/lightdock/venv -type f \( -name '*.pyc' -o -name '*.a' \) -delete; \
    find /opt/lightdock/venv -type d -name '__pycache__' \
      -prune -exec rm -rf '{}' +; \
    chmod -R a+rX /opt/lightdock

FROM python:3.10.18-slim-bookworm

ARG TARGETARCH
ARG LIGHTDOCK_VERSION=0.9.4
ARG LIGHTDOCK_TAG=0.9.4
ARG LIGHTDOCK_COMMIT=eaf05c7c39a3d8fbf715cb74a2dfe2857778107f
ARG LIGHTDOCK_SOURCE_SHA256=9a11f2aeb7415011c4f2bf4ecb9c536312b1a039e9906924e7ec0f8261992863
ARG LIGHTDOCK_RECEPTOR_SHA256=fe5cf288e87f5ba5e280ffba90be6a50649b7a603730a00e80ea8bd6cc191d31
ARG LIGHTDOCK_LIGAND_SHA256=cb4604c39ed07a24126bc5cd505f47fcd85edafe7fd96bf7b8c69b927256bf4f

LABEL org.opencontainers.image.title="LightDock" \
      org.opencontainers.image.description="TAFFISH runtime for information-driven macromolecular docking with LightDock" \
      org.opencontainers.image.source="https://github.com/lightdock/lightdock" \
      org.opencontainers.image.licenses="GPL-3.0-only"

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN --mount=type=cache,id=taf-lightdock-apt-lists-${TARGETARCH},target=/var/lib/apt/lists,sharing=locked \
    --mount=type=cache,id=taf-lightdock-apt-archives-${TARGETARCH},target=/var/cache/apt,sharing=locked \
    set -eux; \
    rm -f /etc/apt/apt.conf.d/docker-clean; \
    printf 'Binary::apt::APT::Keep-Downloaded-Packages "true";\n' \
      > /etc/apt/apt.conf.d/keep-cache; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=3 update \
       && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
            bash \
            ca-certificates \
            coreutils \
            findutils \
            grep \
            libc-bin \
            libgfortran5 \
            libgomp1 \
            openmpi-bin; then \
        break; \
      fi; \
      if [ "${attempt}" = "5" ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 5; \
    done; \
    rm -rf \
      /var/lib/apt/lists/* \
      /var/cache/apt/* \
      /usr/local/bin/pip \
      /usr/local/bin/pip3 \
      /usr/local/bin/pip3.* \
      /usr/local/lib/python3.10/ensurepip \
      /usr/local/lib/python3.10/site-packages/pip \
      /usr/local/lib/python3.10/site-packages/pip-*.dist-info \
      /usr/local/lib/python3.10/site-packages/setuptools \
      /usr/local/lib/python3.10/site-packages/setuptools-*.dist-info \
      /usr/local/lib/python3.10/site-packages/pkg_resources \
      /usr/local/lib/python3.10/site-packages/_distutils_hack \
      /usr/share/doc/* \
      /usr/share/man/* \
      /usr/share/info/* \
      /usr/share/lintian/* \
      /usr/share/locale/*

COPY --from=builder /opt/lightdock /opt/lightdock
COPY docker/lightdock-smoke.sh /opt/lightdock/share/testdata/lightdock-smoke.sh

ENV PATH=/opt/lightdock/venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    PYTHONNOUSERSITE=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    OMPI_ALLOW_RUN_AS_ROOT=1 \
    OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1 \
    TAFFISH_ENV=TAFFISH \
    TAFFISH_NAME=lightdock \
    TAFFISH_VERSION=${LIGHTDOCK_VERSION} \
    TAFFISH_RELEASE=1

RUN set -eux; \
    chmod 0755 /opt/lightdock/share/testdata/lightdock-smoke.sh; \
    rm -f /opt/lightdock/venv/lib/python3.10/site-packages/distutils-precedence.pth; \
    /opt/lightdock/venv/bin/python -c 'import importlib.metadata as m; names=("biopython","Cython","freesasa","lightdock","mpi4py","numpy","ProDy","pyparsing","scipy"); print("\n".join(f"{name}\t{m.version(name)}" for name in names))' \
      > /opt/lightdock/share/provenance/lightdock/python-packages.tsv; \
    dpkg-query -W -f='${Package}\t${Version}\n' | sort \
      > /opt/lightdock/share/provenance/lightdock/runtime-packages.tsv; \
    /opt/lightdock/share/testdata/lightdock-smoke.sh buildtime; \
    : > /tmp/lightdock-ldd.txt; \
    find \
      /opt/lightdock/venv/lib/python3.10/site-packages/lightdock \
      /opt/lightdock/venv/lib/python3.10/site-packages/prody \
      -type f \( -name '*.so' -o -name '*.so.*' \) -print0 \
      | xargs -0 -r ldd >> /tmp/lightdock-ldd.txt 2>&1 || true; \
    find /opt/lightdock/venv/lib/python3.10/site-packages \
      -maxdepth 1 -type f -name 'freesasa*.so' -print0 \
      | xargs -0 -r ldd >> /tmp/lightdock-ldd.txt 2>&1 || true; \
    find /opt/lightdock/venv/lib/python3.10/site-packages/mpi4py \
      -type f -name '*openmpi*.so' -print0 \
      | xargs -0 -r ldd >> /tmp/lightdock-ldd.txt 2>&1 || true; \
    ldd "$(command -v mpirun)" >> /tmp/lightdock-ldd.txt 2>&1; \
    if grep -F 'not found' /tmp/lightdock-ldd.txt; then exit 1; fi; \
    echo "${LIGHTDOCK_SOURCE_SHA256}  /opt/lightdock/share/source/lightdock/lightdock-${LIGHTDOCK_VERSION}.tar.gz" \
      | sha256sum -c -; \
    echo "${LIGHTDOCK_RECEPTOR_SHA256}  /opt/lightdock/share/testdata/2UUY_rec.pdb" \
      | sha256sum -c -; \
    echo "${LIGHTDOCK_LIGAND_SHA256}  /opt/lightdock/share/testdata/2UUY_lig.pdb" \
      | sha256sum -c -; \
    grep -Fx "upstream_tag=${LIGHTDOCK_TAG}" \
      /opt/lightdock/share/provenance/lightdock/source.txt >/dev/null; \
    grep -Fx "upstream_commit=${LIGHTDOCK_COMMIT}" \
      /opt/lightdock/share/provenance/lightdock/source.txt >/dev/null; \
    rm -rf /tmp/taf-lightdock-* /tmp/lightdock-ldd.txt /root/.cache

WORKDIR /root
