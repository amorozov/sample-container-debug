# syntax=docker/dockerfile:1

FROM alpine:latest AS build-stage
RUN apk update && apk add --no-cache gcc musl-dev cmake ninja
RUN --mount=type=bind,source=.,target=/src <<EOF
set -ex
cmake -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo -S /src -B /build
cmake --build /build -j
mkdir -p /usr/lib/debug/app /buildroot/app /buildroot/usr/lib/debug/ /buildroot/src/
cp /build/sample-daemon /buildroot/app/
objcopy --only-keep-debug /buildroot/app/sample-daemon /usr/lib/debug/app/sample-daemon.debug
strip --strip-debug --strip-unneeded /buildroot/app/sample-daemon
objcopy --add-gnu-debuglink=/usr/lib/debug/app/sample-daemon.debug /buildroot/app/sample-daemon
cp -pr /usr/lib/debug/app /buildroot/usr/lib/debug/
find /src -type d -name 'build*' -prune -o -type f -name '*.[ch]' -exec install -D {} /buildroot/{} \;
EOF

FROM alpine:latest AS app
COPY --from=build-stage /buildroot/app /app/
CMD [ "/app/sample-daemon" ]

FROM alpine:latest AS debug
RUN apk update && apk add --no-cache procps-ng cgdb gdb vim less netcat-openbsd iproute2-ss
COPY --from=build-stage /buildroot/ /
CMD [ "/bin/sh" ]
