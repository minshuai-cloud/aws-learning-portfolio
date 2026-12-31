# Linux System Check（システム巡検スクリプト）

AWS 東京リージョンの一時的な EC2 インスタンス（Amazon Linux 2023、t3.micro）で、Linux のシステム点検スクリプトを作成・実行した記録です。2026-12-31 実施。

## 環境・技術

| 項目 | 内容 |
|---|---|
| リージョン | アジアパシフィック（東京）`ap-northeast-1` |
| AMI | Amazon Linux 2023 |
| インスタンスタイプ | `t3.micro` |
| 接続方法 | EC2 Instance Connect |
| 言語 | Bash |

## 目標

- サーバーの基本点検（ディスク、メモリ、プロセス、サービス状態）を手動コマンドで確認できるようになる
- 同じ確認を Shell スクリプトで自動化し、タイムスタンプ付きログを保存する
- エラーが出たときに、メッセージを読んで原因を特定できるようになる

## 実施内容

1. セキュリティグループを作成し、SSH（22番ポート）は EC2 Instance Connect のアドレス範囲のみ許可。HTTP は開けていない
2. Amazon Linux 2023 の t3.micro を起動し、EC2 Instance Connect で接続
3. まず手動で点検コマンドを実行し、出力の読み方を確認
4. スクリプト `system_check.sh` をターミナルで自分で入力して作成
5. `bash -n` で文法チェック、`chmod +x` で実行権限を付与して実行
6. 存在しないサービス名を渡して、スクリプトが異常終了しないことを確認
7. インスタンスを終了し、セキュリティグループを削除。不要なボリュームや Elastic IP が残っていないことを確認

## 使ったコマンド

| コマンド | 確認すること |
|---|---|
| `uname -a` | カーネルとアーキテクチャ |
| `cat /etc/os-release` | OS の種類とバージョン |
| `df -h` | ディスク使用率（ルート `/` が重要） |
| `free -h` | メモリ（`available` を見る） |
| `ps aux --sort=-%cpu \| head -n 11` | CPU 使用率の高いプロセス |
| `systemctl is-active <service>` | サービスが動いているか |
| `systemctl status <service> --no-pager` | サービスの詳細（存在しない場合も分かる） |
| `bash -n system_check.sh` | スクリプトを実行せず文法だけチェック |
| `grep -n '"' system_check.sh` | 引用符のある行を行番号付きで表示 |
| `tail -n 5 <log>` | ログの最後の5行を確認 |

## スクリプトの仕組み

- `LOG_FILE="logs/system-check-$(date '+%Y%m%d-%H%M%S').log"`：現在時刻からログファイル名を作る
- `{ ... } | tee "$LOG_FILE"`：点検結果を画面に表示しながら、同時にログファイルへ保存する
- `for service in "$@"`：実行時に渡したサービス名を順番に確認する
- `mkdir -p logs`：ログ用フォルダを作成する（既にあってもエラーにならない）
- サービス名を渡さずに実行すると、サービス確認の部分は空になる。現在のスクリプトにはデフォルトのサービス名がない
- `set -e` を使っていないため、存在しないサービス名を渡してもスクリプトは途中で止まらず、最後まで実行される

使い方：

```bash
chmod +x system_check.sh
./system_check.sh sshd crond
ls -lh logs/
```

## 検証結果（2026-12-31）

- ルートディスク使用率 20%、メモリ available 約 638Mi で正常
- `sshd: active`。`crond: inactive` だったが、`systemctl status crond` で このインスタンスには cron がインストールされていなかったことを確認（サービス停止ではなく未インストール）
- ログファイルが生成され、`tail` で内容が画面表示と一致することを確認
- 存在しないサービス名 `ssh` を渡しても `inactive` と表示され、スクリプトは最後まで実行された
- EC2 の時刻表示は UTC。ログを読むときはタイムゾーンに注意する
- インスタンスの稼働時間は約1時間、費用は約 US$0.02 と見積もった（請求額で要確認）。終了後にリソースをすべて片付けた

## つまずいた点と解決方法

1. **2つのコマンドを `/` でつないだ**：`systemctl is-active sshd / systemctl is-active crond` と入力し、後ろの単語すべてがサービス名として扱われた。コマンドは1行に1つ、または `;` で区切る
2. **スペルミス**：`is-activ`（e が不足）、`croud`（正しくは `crond`）。Tab キーの補完で防げる
3. **引用符の閉じ忘れ**：スクリプト3行目の末尾に `"` がなく、`bash -n` が `line 23: unexpected EOF while looking for matching '"'` と表示した。エラーの行番号は「探すのを諦めた位置」で、原因の行ではない。`grep -n '"'` で引用符が奇数個の行（3行目）を特定し、`sed -i '3s/$/"/' system_check.sh` で補って修正した

## まだやっていないこと

- ディスク使用率 80% 以上で警告を出す処理
- `journalctl` でのログ確認
- cron / systemd timer による定期実行
- スクリプトを何も見ずに再現すること（今回は説明を見ながら入力した。内容はおおむね理解できたが、暗記して再現する段階ではない）

## 日本語まとめ

AWSの東京リージョンで一時的なEC2インスタンス（Amazon Linux 2023）を起動し、Linuxのシステム点検スクリプトを作成しました。まず `df -h` でディスク、`free -h` でメモリ、`ps aux` でプロセス、`systemctl is-active` でサービスの状態を手動で確認しました。その後、同じ確認を自動で行い、タイムスタンプ付きのログを保存するシェルスクリプトを自分で入力しました。途中で引用符の閉じ忘れによる文法エラーが発生しましたが、`bash -n` と `grep -n` で原因を特定して修正しました。最後にインスタンスとセキュリティグループを削除し、不要なリソースが残っていないことを確認しました。

---

## 中文详细学习记录

以下为 2026-12-31 实操的详细记录，供自己复习。日语展示部分在上文。

### 巡检顺序与手动命令

巡检就是给服务器做体检，顺序是：它是谁 → 磁盘满没满 → 内存够不够 → 谁在占资源 → 关键服务活着没。

- `uname -a`：看内核与架构。本次为 Amazon Linux 2023、x86_64
- `cat /etc/os-release`：看发行版。不同发行版服务名不同，先确认再查服务
- `df -h`：看磁盘，重点是根目录 `/` 的 `Use%`。本次 20%
- `free -h`：看内存，重点是 `available` 而不是 `free`，因为 Linux 会用空闲内存做缓存。本次 available 约 638Mi
- `ps aux | head`：看进程。`|` 是管道，`head` 只取前 10 行。手动版按 PID 排序，脚本里用 `--sort=-%cpu` 按 CPU 占用排序
- `systemctl is-active sshd`：只回答服务活没活。`sshd` 为 active
- `systemctl status crond --no-pager`：`crond` 为 inactive，进一步查到 `Unit crond.service could not be found`，确认是这台实例没装 cron，不是服务停止。`inactive` 有两种可能：停了，或根本不存在

### 脚本符号拆解

- `#!/bin/bash`：shebang，告诉系统用 bash 执行
- `$(命令)`：先运行括号里的命令，把结果填进来，如 `$(hostname)`
- `$变量名`：取变量值；`LOG_FILE=...` 是存，`$LOG_FILE` 是取
- `"$@"`：运行脚本时传的所有参数，传几个服务名就循环查几个；不传则服务段为空
- `{ ... } | tee "$LOG_FILE"`：大括号内所有输出一边显示、一边写入日志。`Log saved to:` 那行在 tee 之外，不进日志文件
- `%Y%m%d`、`%H%M%S`：日期时间格式，拼进日志文件名
- `cat > system_check.sh <<'EOF'`：把接下来敲的内容原样写进文件，直到单独一行 `EOF`。引号让 `$` 先不执行，等脚本运行时再执行
- 没有 `set -e`，所以传错服务名脚本也不会中途退出

### 真实报错与修复

1. 两条命令用 `/` 连接：`systemctl is-active sshd / systemctl is-active crond`，`/` 是路径符号，systemctl 把后面每个词都当服务名。命令一条一行，或用 `;` 分隔
2. 拼写错误：`is-activ` 少了 e，报 `Unknown command verb`；`croud` 应为 `crond`（cron + d，d 是 daemon）。敲一半按 Tab 可补全
3. 脚本第 3 行漏写 closing 双引号：`bash -n system_check.sh` 报 `line 23: unexpected EOF while looking for matching '"'`。报错行号是它找配对引号找到文件尾放弃的位置，不是出错位置。排查方法：`grep -n '"' system_check.sh` 只看带引号的行，找引号个数为奇数的行；`cat -n` 带行号看全文。修复：`sed -i '3s/$/"/' system_check.sh` 给第 3 行末尾补引号，再跑 `bash -n` 无输出即语法通过

### 验证与清理

- `./system_check.sh sshd crond` 输出 Disk、Memory、Top Processes、Service Status 四段，`sshd: active`、`crond: inactive`，生成带时间戳日志并用 `tail -n 5` 核对与屏幕一致
- `./system_check.sh ssh`（Ubuntu 的服务名，本机不存在）返回 `ssh: inactive`，脚本未崩溃
- 日志时间是 UTC，EC2 默认时区不是北京时间，看日志先想时区
- 实例运行约 1 小时，费用估算约 US$0.02；终止实例、删除安全组、确认只剩旧卷、弹性 IP 为 0

### 掌握程度（如实记录）

本次是先讲清每条命令在看什么、再手动敲，脚本对着讲解逐行输入。大部分意思能懂，但默写还写不出来，不算独立掌握。下次实操先做骨架填空式主动回忆，再逐步撤掉提示，最后合上复现。核心命令 `df`、`free`、`ps`、`systemctl` 要练到不用想就能敲。

### 尚未完成

- 磁盘使用率 80% 警告、完整版脚本独立复现
- `journalctl` 日志查看
- cron / systemd timer 定时执行（需先装 cronie 或用 systemd timer）
