# syntax=docker/dockerfile:1.2-labs@sha256:600e5c62eedff338b3f7a0850beb7c05866e0ef27b2d2e8c02aa468e78496ff5

FROM --platform=${BUILDPLATFORM} docker.io/tonistiigi/xx:golang@sha256:03e312d98f8db5a7adbf403882347ee4cb620a97bd445b0cfdc8e6b47d3b319c AS xx
FROM --platform=${BUILDPLATFORM} golang:1.22-alpine@sha256:1699c10032ca2582ec89a24a1312d986a3f094aed3d5c1147b19880afe40e052 AS gobuild

RUN apk add --no-cache make

WORKDIR /src

COPY --from=xx / /
ARG TARGETPLATFORM
RUN --mount=target=. \
    --mount=type=cache,target=/go/pkg \
    --mount=type=cache,target=/root/.cache \
       CGO_ENABLED=0 make DEST=/out mobynit hostapp.test mobynit.test

FROM scratch AS final
COPY --from=gobuild /out/mobynit /

FROM docker:25-dind@sha256:b41d0183012e2334aacd4e0b8e339b89246c4fdb7eada6cc86b0355f41328549 AS testimage
RUN apk add --no-cache bash sudo util-linux
WORKDIR /src
VOLUME /var/lib/docker

COPY --from=gobuild /out/hostapp.test ./
COPY --from=gobuild /out/mobynit.test ./
COPY ./hostapp_test_setup.sh ./

CMD [ "sh", "-c", "./hostapp_test_setup.sh -n 5 -r /var/lib/docker && echo 'Running hostapp tests..' && ./hostapp.test -test.v -rootdir /var/lib/docker -repLabels 5 && echo 'Running mobynit tests..' && ./mobynit.test -test.v" ]
