FROM python:slim-trixie as builder
ENV DEBIAN_FRONTEND=noninteractive

# install dependencies
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y git build-essential cmake

# add 32-bit ARM (armhf)
RUN dpkg --add-architecture armhf && \
    apt-get update && \
    apt install -y gcc-arm-linux-gnueabihf libc6:armhf libncurses5:armhf libstdc++6:armhf

# clone box86 git repo
RUN git clone https://github.com/ptitSeb/box86 && \
    cd box86 && \
    git checkout $(git describe --tags) && \
    mkdir /box86/build

# clone box64 git repo
RUN git clone https://github.com/ptitSeb/box64 && \
    cd box64 && \
    git checkout $(git describe --tags) && \
    mkdir /box64/build

# compile box86
WORKDIR /box86/build
RUN cmake .. -DRPI4ARM64=1 -DCMAKE_BUILD_TYPE=RelWithDebInfo
RUN make -j$(nproc)

# compile box64
WORKDIR /box64/build
RUN cmake .. -DRPI4ARM64=1 -DCMAKE_BUILD_TYPE=RelWithDebInfo
RUN make -j$(nproc)

# *********************************************************************
# container to install box86 and box64 in
FROM debian:trixie-slim

# install dependencies
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y make cmake

# add 32-bit ARM (armhf)
RUN dpkg --add-architecture armhf && \
    apt-get update && \
    apt install -y gcc-arm-linux-gnueabihf libc6:armhf libncurses5:armhf libstdc++6:armhf

RUN --mount=type=tmpfs,from=builder,source=/box86,target=/box86 \
    cd /box86/build && make install

RUN --mount=type=tmpfs,from=builder,source=/box64,target=/box64 \
    cd /box64/build && make install
