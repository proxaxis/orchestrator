# AI Agent Isolated Development Environment

ホスト OS の環境を一切汚さずに、Devin CLI / Claude Code / Gemini CLI を自律実行モードで安全に稼働させるための隔離開発環境.

- OS: Ubuntu 26.04.1 LTS
- ネットワーク隔離: ユーザーごとの専用 Docker-in-Docker サイドカー構成 -> `network_mode: "service:dind"` で子コンテナと `localhost` を共有.
- サブネット分離: 使用ユーザごとに独立したブリッジサブネット `192.168.10.0/24` と `192.168.20.0/24` を割り当て.
- SSH ダイレクト接続: ホスト OS を経由せず、専用ポートからコンテナ内の `ubuntu` ユーザへ直接公開鍵認証でログイン可能.

## 全体構成とポート設計

| 接続先 | SSHポート | ネットワーク / サブネット | ログインユーザ |
| :--- | :--- | :--- | :--- |
| ホストOS | `49920` | ホストネットワーク | `me` / `im` |
| Container ME | `49921` | `192.168.10.0/24` (`192.168.10.10`) | `ubuntu` (`sudo` PW: `0000`) |
| Container IM | `49922` | `192.168.20.0/24` (`192.168.20.10`) | `ubuntu` (`sudo` PW: `0000`) |

## プリインストール済みの主要ツール

- AI エージェント CLI & エイリアス:
  - `devin` -> エイリアス `dvn` (`devin --permission-mode bypass`)
  - `claude` -> エイリアス `cld` (`claude --dangerously-skip-permissions`)
  - `gemini` -> エイリアス `gmn` (`gemini --yolo`)
- ランタイムとパッケージ管理:
  - Node.js `v26.13.1` / `npm`
  - Python 3 / `pip` / `venv` (`PIP_BREAK_SYSTEM_PACKAGES=1` 設定済み)
  - GitHub CLI (`gh`)
- ブラウザ自動化とメディア:
  - Playwright / Puppeteer + Chromium (日本語フォント、`xvfb`、`ffmpeg` 同梱)
- コンテナ操作:
  - `docker` / `docker compose` (`DOCKER_HOST=tcp://localhost:2375` 経由で専用 D-in-D に接続)

## GPU パススルー (オプション)

ホストの NVIDIA GPU を DinD 環境に割り当てると、agent コンテナ内から
`docker run --gpus all` で子コンテナに GPU を渡せる。
ローカル画像生成・GPU 版 TTS・LLM 推論などを動かせる。

前提 (ホスト側):

- NVIDIA ドライバが動作していること (`nvidia-smi` が通る)
- ホストに nvidia-container-toolkit がインストール済みであること

起動:

```bash
docker compose -f docker-compose.yml -f docker-compose.gpu.yml up -d --build
```

動作確認:

```bash
docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi
```

`dind` イメージ (`Dockerfile.dind`) は Ubuntu ベースで
nvidia-container-toolkit を同梱し、起動時に `/dev/nvidia*` を検出したら
nvidia ランタイムを dockerd に自動登録する (`dind-entrypoint.sh`)。
GPU がない環境では通常の docker compose up でそのまま使える。
