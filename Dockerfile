# syntax=docker/dockerfile:1.2-labs

FROM --platform=${BUILDPLATFORM} docker.io/tonistiigi/xx:golang AS xx
FROM --platform=${BUILDPLATFORM} golang:1.27-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS gobuild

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

FROM docker:25-dind AS testimage
RUN apk add --no-cache bash sudo util-linux
WORKDIR /src
VOLUME /var/lib/docker

COPY --from=gobuild /out/hostapp.test ./
COPY --from=gobuild /out/mobynit.test ./
COPY ./hostapp_test_setup.sh ./

CMD [ "sh", "-c", "./hostapp_test_setup.sh -n 5 -r /var/lib/docker && echo 'Running hostapp tests..' && ./hostapp.test -test.v -rootdir /var/lib/docker -repLabels 5 && echo 'Running mobynit tests..' && ./mobynit.test -test.v" ]
