# dsh-alarmd

[English](README.md) | **简体中文**

> 英文版为权威版本；译本如与英文不一致，以英文为准。

DSH Host 插件：把 `dsh-schedule` 接到
[`alarmd`](https://github.com/SpeechlessMatt/alarmd)，让 DSH 定时任务在
Android 容器 suspend 时也能按墙钟时间触发。

## 为什么需要它

DSH 的定时任务跑在 DSH 进程内的 timer 上。设备 suspend 后这些 timer 会停，
任务可能晚很久才执行，或者要等设备碰巧醒来。DSH 自己不是一个 wake source。

`alarmd` 负责内核 alarm timer 和 wake lock；这个插件是 DSH 侧的适配器：

1. 从 DSH 活跃的 scheduled task 里算出最近的墙钟 deadline；
2. 通过 alarmd 的**客户端 socket** 注册 `AT <wall_ms> notify`；
3. 收到 `DUE` 后调用 `ctx.schedule.runtime.requestDrive()`，并重新注册。

它不会注册 `exec` 或 `signal`；客户端 socket 本身也不允许。

`alarmd` 和 `dsh-alarmd` 是两个独立项目，分别版本化、分别发布。这个插件是
可选的，只是 alarmd 的一个客户端，不属于 alarmd 本体。

## 前提

- `alarmd` 已安装并以系统服务运行（`systemctl is-active alarmd`）；
- DSH 和 alarmd 在同一个容器里，`/run/alarmd/client.sock` 可达；
- DSH 以 uid 1000 运行，和 `/usr/local/etc/alarmd.conf` 里的
  `client_gid = 1000` 匹配。

已验证 DSH `0.2.2-rc.5` 和 alarmd `0.1.x`（0.1.0/0.1.1）。

## 安装

先安装 `alarmd`，然后在 DSH Web UI 里：

1. 打开 **Plugins → Add plugin**；
2. 输入 Git URL：
   ```text
   https://github.com/SpeechlessMatt/dsh-alarmd
   ```
3. 安装完成后按提示重启 DSH 用户服务：
   ```sh
   systemctl --user restart dsh
   ```

如果之前装过本地 link 版本，先卸载旧的，否则 DSH 可能提示 already installed。

开发时也可以用 **Add plugin** 选择本地 checkout 目录。

## 配置

`cordis.patch.yml` 会插入一行：

```yaml
- insert:
    - id: dsh-alarmd
      name: '@local/dsh-alarmd'
      config:
        socket: /run/alarmd/client.sock
        pollMs: 5000
```

可选配置：`socket`、`pollMs`、`reconnectMinMs`、`reconnectMaxMs`。

## 发布

推送 `v*` tag 会触发 [.github/workflows/release.yml](.github/workflows/release.yml)，
运行 Node 检查，并把 `dsh-alarmd-<version>.tar.gz` 和 `.sha256` 附到
GitHub Release。

本地：`VERSION=0.1.1 ./tools/release.sh`。详见
[skills/dsh-alarmd/references/releasing.md](skills/dsh-alarmd/references/releasing.md)。

## 验证

1. `systemctl is-active alarmd` → `active`。
2. 以 uid 1000 执行 `alarmctl -s /run/alarmd/client.sock list`，应该能看到
   `action=notify` 的 job，`next` 和下一个 DSH schedule 对齐。
3. 创建一个几分钟后的 DSH 定时任务，锁屏，确认任务在墙钟时间触发。
4. `journalctl --user -u dsh -n 50` 里应有 `[dsh-alarmd]` 日志。

### 为什么 `alarmctl list` 经常只有 `END`

`LIST` 是**活跃注册**的快照，不是历史。插件只在 DSH 有未来 deadline 时注册
一次性的 `notify` job；alarmd 在它触发后就删除。因此：

- 有未来任务时：
  ```
  JOB id=a1 kind=at next=... action=notify
  END
  ```
- 任务触发后（one-shot）：`END`。

客户端 socket 只显示 uid 1000 自己的 job。要看所有活跃 job，用
`sudo alarmctl -s /run/alarmd.sock list`。已完成的任务不会保留。

## 文档

- [skills/dsh-alarmd/SKILL.md](skills/dsh-alarmd/SKILL.md) — agent 入口
- [references/verification.md](skills/dsh-alarmd/references/verification.md) — mock、真实 alarmd 和端到端记录
- [references/releasing.md](skills/dsh-alarmd/references/releasing.md) — 本地与 CI 发布
- [TODO.md](TODO.md) — 路线图与开源清单

## 限制

- `requestDrive()` 是 DSH `0.2.2-rc.5` 的内部
  `ScheduleService.runtime` 方法。DSH 升级后可能改名；如果失效，插件会记录
  错误，DSH 会退回自己的 timer。
- 插件每 `pollMs`（默认 5 秒）轮询一次。提前量小于一个轮询周期的任务可能
  仍由 DSH 自己的 timer 处理。
- 只使用 `notify`，这个桥接不提供命令执行能力。

## License

Apache License 2.0，见 [LICENSE](LICENSE)。

Copyright 2026 the dsh-alarmd contributors.
