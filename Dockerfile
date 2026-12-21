#
# Copyright (c) 2026 IndustryFusion Foundation
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# Security baseline (ifx-docs 14.1, step 4): pinned Python 3.12 base, multi-stage
# build with a virtualenv, runs as a non-root user. Layout is unchanged: the app
# lives in /src and reads its config from ../resources (/resources) by default.

# ---- build stage ----
FROM python:3.12.16-slim-trixie AS builder

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt /
RUN pip install -r /requirements.txt && python -m pip uninstall -y pip

# ---- runtime stage ----
FROM python:3.12.16-slim-trixie
# Runtime: Debian security fixes newer than the base image (apt-get upgrade), and
# no pip. Nothing installs packages at runtime, so pip's own advisories stay out.
RUN apt-get update && apt-get upgrade -y --no-install-recommends \
    && apt-get clean && rm -rf /var/lib/apt/lists/* \
    && python -m pip uninstall -y pip

RUN useradd -m -u 10001 appuser

COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY . /
WORKDIR /src

# Non-root (uid 10001). The app only reads its files, so nothing needs chown.
USER 10001:10001

CMD [ "python3", "-u", "main.py" ]
