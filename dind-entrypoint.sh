#!/bin/sh
set -e

# GPU (/dev/nvidia*) が割り当てられている場合は nvidia ランタイムを登録する。
# 登録後は DinD 内で `docker run --gpus all ...` が使える。
if ls /dev/nvidia* >/dev/null 2>&1; then
  nvidia-ctk runtime configure --runtime=docker \
    --config=/etc/docker/daemon.json || true
  echo "[dind] NVIDIA GPU detected - nvidia runtime registered"
fi

# docker:xx-dind 相当の挙動: TLS なしで tcp:2375 と unix socket を両方 listen
exec dockerd \
  --host=tcp://0.0.0.0:2375 \
  --host=unix:///var/run/docker.sock \
  "$@"
