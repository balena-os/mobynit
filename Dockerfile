# syntax=docker/dockerfile:1.2-labs

FROM --platform=${BUILDPLATFORM} docker.io/tonistiigi/xx:golang AS xx
FROM --platform=${BUILDPLATFORM} golang:1.22-alpine AS gobuild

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

FROM docker:27-dind@sha256:aa3df78ecf320f5fafdce71c659f1629e96e9de0968305fe1de670e0ca9176ce AS testimage
RUN apk add --no-cache bash sudo util-linux
WORKDIR /src
VOLUME /var/lib/docker

COPY --from=gobuild /out/hostapp.test ./
COPY --from=gobuild /out/mobynit.test ./
COPY ./hostapp_test_setup.sh ./

CMD [ "sh", "-c", "./hostapp_test_setup.sh -n 5 -r /var/lib/docker && echo 'Running hostapp tests..' && ./hostapp.test -test.v -rootdir /var/lib/docker -repLabels 5 && echo 'Running mobynit tests..' && ./mobynit.test -test.v" ]
