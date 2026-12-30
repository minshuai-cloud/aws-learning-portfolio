# Project 1: EC2 Static Website

## 概要（最初の練習）

AWS学習の第一歩として、Amazon EC2を利用して簡単な静的Webサイトを作成しました。

- 使用サービス: Amazon EC2
- 使用技術: Linux / SSH / HTML / CSS
- 実施内容: EC2インスタンスを作成し、SSHでLinuxサーバーへ接続、HTMLファイルを編集してWebページを公開
- 学んだこと: クラウド上のサーバーへ接続し、Webサイトを公開する基本的な流れ

![EC2 Website](../ec2-website.png)

---

## 再実施記録（2026-12-29）

在 AWS 东京区域（`ap-northeast-1`）启动一台 Amazon Linux 2023 EC2 实例，配置安全组，安装 Nginx，发布一个静态网页，并完成验证与资源清理。

> 状态：第一次照清单完成（2026-12-29，约 80 分钟）。本地 `.pem` SSH 登录尚未跑通，本次通过 EC2 Instance Connect 完成服务器操作；第二次将合上清单独立复现并重点排查本地 SSH。

## 目标

- 理解 EC2、公有 IPv4、安全组、SSH 密钥、Nginx 与 HTTP 80 端口各自的作用
- 能从零启动实例、部署静态页面、验证访问，并在练习后彻底清理资源、控制费用

## 架构

```text
浏览器 ── HTTP 80 ──▶ 安全组 ──▶ EC2 (Amazon Linux 2023) ──▶ Nginx ──▶ index.html
管理员 ── SSH 22 ───▶ 安全组（仅允许指定来源）──▶ EC2
```

## 环境

| 项目 | 配置 |
|---|---|
| 区域 | 亚太地区（东京）`ap-northeast-1` |
| AMI | Amazon Linux 2023 |
| 实例类型 | `t3.micro` |
| 存储 | 8 GiB gp3 根卷，终止时删除 |
| 网络 | 默认 VPC、默认子网、自动分配公有 IPv4 |
| Web 服务器 | Nginx 1.30.8 |

## 安全组规则

| 类型 | 端口 | 来源 | 用途 |
|---|---|---|---|
| SSH | 22 | 我的 IP（`/32`） | 本地 SSH 登录 |
| SSH | 22 | `com.amazonaws.ap-northeast-1.ec2-instance-connect` 前缀列表 | EC2 Instance Connect 浏览器连接 |
| HTTP | 80 | `0.0.0.0/0` | 公开访问练习网页 |

出站规则保持默认：所有流量到 `0.0.0.0/0`，以便服务器下载系统更新和软件包。

要点：SSH 不能对全网开放；安全组记录的是当前网络的公网 IP，换网络或 VPN 出口变化后需要更新来源。

## 实施步骤

1. 确认区域为东京，检查遗留计费资源（已停止实例的 EBS 卷仍收费）。
2. 创建密钥对（RSA、`.pem`），私钥只下载一次，保存在本地固定文件夹，不上传、不公开。
3. 创建专用安全组，按上表配置入站规则。
4. 启动 EC2 实例：Amazon Linux 2023、`t3.micro`、选择密钥对与安全组、启用自动分配公有 IP。
5. 等待状态检查通过，记录公有 IPv4。
6. 登录服务器（本次使用 EC2 Instance Connect），确认身份与系统：

   ```bash
   whoami
   pwd
   cat /etc/os-release
   ```

7. 安装并启动 Nginx：

   ```bash
   sudo dnf update -y && sudo dnf install -y nginx
   sudo systemctl enable --now nginx
   sudo systemctl status nginx --no-pager
   ```

   `enable` 表示开机自启，`--now` 表示立即启动；状态应为 `active (running)`。

8. 写入静态页面：

   ```bash
   echo '<h1>Hello from EC2</h1><p>Zhang Wei practice web server</p>' | sudo tee /usr/share/nginx/html/index.html
   ```

## 验证

服务器本机验证（先排除 Nginx 与页面文件问题）：

```bash
curl http://localhost
```

公网验证：浏览器打开 `http://<公有IPv4>`，能看到 `Hello from EC2`。本次未配置 HTTPS 证书和 443 端口，浏览器显示“不安全”属预期，页面不含敏感信息。

## 故障排查记录

| 现象 | 原因与处理 |
|---|---|
| 本地 SSH `Connection timed out` | 请求无回应，尚未进入私钥验证阶段。可能与 VPN 导致出口 IP 与安全组来源不一致、本地网络或运营商对 22 端口的限制有关；安全组不放行时直接丢弃流量，表现为超时。本次跳过，第二次复现单独排查出口 IP、子网路由与 NACL。 |
| EC2 Instance Connect 首次连接失败 | 安全组未放行该服务。Instance Connect 由 AWS 服务从其地址段连入，需添加 SSH 22 来源为区域前缀列表 `com.amazonaws.ap-northeast-1.ec2-instance-connect`，而不是对全网开放 22 端口。 |
| 清理时误点“停止” | 停止只停计算费用，EBS 卷继续收费且可重新启动；练习结束应选择“终止”，实例与根卷一并删除。 |

本地 SSH 命令形式（第二次复现使用）：

```powershell
ssh -i "<私钥完整路径>\practice-ec2-tokyo.pem" ec2-user@<公有IPv4>
```

## 费用与清理

- 东京区域 `t3.micro`、公有 IPv4 与 8 GiB gp3 卷合计约 0.02 美元/小时；本次实例运行约 43 分钟，估算约 0.01–0.02 美元（以账单为准）。
- 清理顺序：终止实例 → 确认状态为已终止 → 检查卷无遗留 → 删除练习安全组 → 确认弹性 IP 为 0。
- 本次清理已全部完成；账号中原有的旧实例、旧卷与 Aurora 集群未在本次处理范围内。

## 学到的要点

- 安全组控制“谁能通过哪个端口连进来”；HTTP 80 对外公开，SSH 22 只放行可信来源。
- 没有 Nginx 时，即使安全组开放 80 端口，也没有程序回应浏览器。
- 先用 `curl localhost` 分层验证，再查公网路径，能快速区分服务问题与网络问题。
- 停止 ≠ 终止；EBS 卷和弹性 IP 是最容易遗忘的持续计费项。

## 日本語まとめ

EC2インスタンスを作成し、セキュリティグループでSSH（22番）とHTTP（80番）を許可しました。Amazon Linux 2023にNginxをインストールして静的ページを公開し、ブラウザからアクセスできることを確認しました。最後にインスタンスを終了し、ボリュームとセキュリティグループも削除しました。

## 下一步

- [ ] 第二次合上清单独立复现，30–45 分钟内完成
- [ ] 跑通本地 `.pem` SSH 登录并记录排查结论
- [ ] 能口头讲清公有 IP、安全组、SSH 密钥、Nginx、HTTP 80 的作用

---

## 独立复现记录（2026-12-30）

合上清单第二次独立复现：自建安全组，启动 Amazon Linux 2023 `t3.micro`，手动安装 Nginx 1.30.8 并设开机自启，用 `sudo nginx -T | grep root` 确认网站根目录后写入页面，本机 `curl` 与浏览器公网 HTTP 均验证成功。实例运行约半小时，费用估算约 0.01 美元；实例已终止、根卷已删、安全组已删、弹性 IP 为 0。

### 本次卡点与排查

| 现象 | 原因与处理 |
|---|---|
| EC2 Instance Connect 首次连接失败 | 安全组里选的前缀列表不对。补加东京区域 Instance Connect 地址段 `3.112.23.0/29` 的 SSH 规则后连入。 |
| 写入页面命令报 `command not found` | 漏写了 `tee` 和 `/index.html`，`sudo` 把路径当成命令。完整形式：`echo '...' \| sudo tee /usr/share/nginx/html/index.html`。 |
| 本地 `.pem` SSH 仍超时 | 对比发现浏览器与 PowerShell 出口 IP 不同：控制台“我的 IP”放行的是浏览器/VPN 出口，SSH 走宽带直连，来源不一致。手动放行 PowerShell 出口 IP `/32` 后直连仍超时，但 Instance Connect 可进入，证明实例 SSH 服务正常；切 VPN 全局 + 虚拟网卡（TUN）后 TCP 已建立，却未收到服务器 SSH 标识，判断为代理节点不转发 22 端口。结论：问题在本地网络路径，不在 AWS 配置；日常练习用 Instance Connect，本地 SSH 以后再处理。 |

### 状态更新

- [x] 第二次合上清单独立复现完成并清理
- [ ] 本地 `.pem` SSH 登录（已定位为本地网络/代理节点限制，暂缓）
- [x] 能讲清公有 IP、安全组、SSH 密钥、Nginx、HTTP 80 的作用

下一步：Linux 系统巡检脚本（在 EC2 上练习），随后 S3、IAM、VPC。

### 日本語まとめ（2026-12-30）

手順書を見ずに、もう一度EC2インスタンスを作成し、セキュリティグループを設定してNginxで静的ページを公開しました。最初はEC2 Instance Connectに接続できませんでしたが、セキュリティグループのルールが原因だと判断し、東京リージョンのアドレス範囲を追加して接続できました。ページを書き込むコマンドでは `tee` を書き忘れてエラーになりましたが、原因を確認して修正しました。最後にブラウザからページが表示されることを確認し、インスタンス、ボリューム、セキュリティグループをすべて削除しました。

ローカルPCからのSSH接続は、ブラウザとPowerShellで出口IPが異なること、プロキシ側で22番ポートが転送されていないことが原因だと分かりました。AWS側の設定に問題はないため、通常の練習ではEC2 Instance Connectを使います。
